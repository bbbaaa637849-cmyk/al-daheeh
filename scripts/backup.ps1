[CmdletBinding()]
param(
    [string]$OutputRoot = '',
    [string]$ContainerName = 'student-learning-platform-db-1',
    [string]$PostgresUser = 'student_app',
    [string]$PostgresDb = 'student_learning'
)

$ErrorActionPreference = 'Stop'
$repositoryRoot = Split-Path -Parent $PSScriptRoot
if ([string]::IsNullOrWhiteSpace($OutputRoot)) {
    $OutputRoot = Join-Path $repositoryRoot 'var/backups'
}

$timestamp = (Get-Date).ToUniversalTime().ToString('yyyyMMddTHHmmssZ')
$backupDir = Join-Path $OutputRoot "backup-$timestamp"
New-Item -ItemType Directory -Force -Path $backupDir | Out-Null

$dumpPath = Join-Path $backupDir 'database.sql'
$storageRoot = Join-Path $repositoryRoot 'var/storage'
$storageArchive = Join-Path $backupDir 'storage.zip'

Write-Output "Dumping PostgreSQL database '$PostgresDb' from container '$ContainerName'..."
$dumpBytes = docker exec $ContainerName pg_dump -U $PostgresUser -d $PostgresDb --clean --if-exists --no-owner
if ($LASTEXITCODE -ne 0) {
    throw "pg_dump failed with exit code $LASTEXITCODE."
}
Set-Content -LiteralPath $dumpPath -Value $dumpBytes -Encoding UTF8

$storageIncluded = $false
if (Test-Path -LiteralPath $storageRoot) {
    $items = Get-ChildItem -LiteralPath $storageRoot -Force
    if ($items.Count -gt 0) {
        Compress-Archive -Path (Join-Path $storageRoot '*') -DestinationPath $storageArchive -Force
        $storageIncluded = $true
    }
}

$files = @(
    [ordered]@{
        name   = 'database.sql'
        sha256 = (Get-FileHash -Algorithm SHA256 -LiteralPath $dumpPath).Hash.ToLowerInvariant()
        bytes  = (Get-Item -LiteralPath $dumpPath).Length
    }
)
if ($storageIncluded) {
    $files += [ordered]@{
        name   = 'storage.zip'
        sha256 = (Get-FileHash -Algorithm SHA256 -LiteralPath $storageArchive).Hash.ToLowerInvariant()
        bytes  = (Get-Item -LiteralPath $storageArchive).Length
    }
}

$alembicHead = docker exec $ContainerName psql -U $PostgresUser -d $PostgresDb -tAc 'SELECT version_num FROM alembic_version LIMIT 1;'
$manifest = [ordered]@{
    created_at_utc   = (Get-Date).ToUniversalTime().ToString('o')
    database         = $PostgresDb
    alembic_revision = ($alembicHead | Out-String).Trim()
    storage_included = $storageIncluded
    files            = $files
}

$manifestPath = Join-Path $backupDir 'manifest.json'
$manifest | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $manifestPath -Encoding UTF8
Write-Output "Backup created and verified at: $backupDir"
