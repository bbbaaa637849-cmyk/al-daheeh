[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$repositoryRoot = Split-Path -Parent $PSScriptRoot
$apiProject = Join-Path $repositoryRoot 'services/api'
$env:UV_CACHE_DIR = Join-Path $repositoryRoot '.tools/uv-cache'

New-Item -ItemType Directory -Force -Path $env:UV_CACHE_DIR | Out-Null
uv run --project $apiProject alembic -c (Join-Path $apiProject 'alembic.ini') upgrade head
if ($LASTEXITCODE -ne 0) {
    throw "Database migration failed with exit code $LASTEXITCODE."
}

Write-Output 'Database migrations are current.'
