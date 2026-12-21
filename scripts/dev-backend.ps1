[CmdletBinding()]
param(
    [switch]$SkipDatabase
)

$ErrorActionPreference = 'Stop'
$repositoryRoot = Split-Path -Parent $PSScriptRoot
$apiProject = Join-Path $repositoryRoot 'services/api'
$env:UV_CACHE_DIR = Join-Path $repositoryRoot '.tools/uv-cache'

New-Item -ItemType Directory -Force -Path $env:UV_CACHE_DIR | Out-Null

if (-not $SkipDatabase) {
    & (Join-Path $PSScriptRoot 'start-db.ps1')
}

& (Join-Path $PSScriptRoot 'migrate.ps1')

uv run --project $apiProject uvicorn app.main:app --app-dir $apiProject --reload --host 127.0.0.1 --port 8000
if ($LASTEXITCODE -ne 0) {
    throw "Backend development server exited with code $LASTEXITCODE."
}
