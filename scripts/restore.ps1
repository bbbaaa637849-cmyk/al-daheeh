[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$BackupDirectory,
    [string]$ContainerName = 'student-learning-platform-db-1',
    [string]$PostgresUser = 'student_app',
    [string]$PostgresDb = 'student_learning',
    [switch]$Force
)

$ErrorActionPreference = 'Stop'
$repositoryRoot = Split-Path -Parent $PSScriptRoot
$manifestPath = Join-Path $BackupDirectory 'manifest.json'

if (-not (Test-Path -LiteralPath $manifestPath)) {
    throw "Manifest not found at $manifestPath."
}

$manifest = Get-Content -LiteralPath $manifestPath -Raw -Encoding UTF8 | ConvertFrom-Json
foreach ($entry in $manifest.files) {
    $filePath = Join-Path $BackupDirectory $entry.name
    if (-not (Test-Path -LiteralPath $filePath)) {
        throw "Backup artifact missing: $filePath"
    }
    $actual = (Get-FileHash -Algorithm SHA256 -LiteralPath $filePath).Hash.ToLowerInvariant()
    if ($actual -ne $entry.sha256) {
        throw "Checksum mismatch for $($entry.name): expected $($entry.sha256), got $actual."
    }
}
Write-Output "Manifest checksums verified (Alembic revision: $($manifest.alembic_revision))."

if (-not $Force) {
    throw 'Pass -Force to overwrite the target PostgreSQL database and local file storage.'
}

$dumpPath = Join-Path $BackupDirectory 'database.sql'
Write-Output "Restoring PostgreSQL database '$PostgresDb'..."
Get-Content -LiteralPath $dumpPath -Raw -Encoding UTF8 |
    docker exec -i $ContainerName psql -v ON_ERROR_STOP=1 -U $PostgresUser -d $PostgresDb
if ($LASTEXITCODE -ne 0) {
    throw "Database restore failed with exit code $LASTEXITCODE."
}

if ($manifest.storage_included) {
    $storageArchive = Join-Path $BackupDirectory 'storage.zip'
    $storageRoot = Join-Path $repositoryRoot 'var/storage'
    $stagingRoot = Join-Path $repositoryRoot ("var/storage-restore-" + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Force -Path $stagingRoot | Out-Null
    Expand-Archive -LiteralPath $storageArchive -DestinationPath $stagingRoot -Force
    if (Test-Path -LiteralPath $storageRoot) {
        Remove-Item -LiteralPath $storageRoot -Recurse -Force
    }
    Move-Item -LiteralPath $stagingRoot -Destination $storageRoot
    Write-Output "Restored private storage to $storageRoot."
}

Write-Output 'Backup restoration completed successfully.'
