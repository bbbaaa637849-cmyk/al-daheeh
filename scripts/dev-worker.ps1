[CmdletBinding()]
param(
    [switch]$SkipDatabase,
    [switch]$Once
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

$arguments = @('run', '--project', $apiProject, 'python', '-m', 'app.workers.rag')
if ($Once) {
    $arguments += '--once'
}
uv @arguments
if ($LASTEXITCODE -ne 0) {
    throw "RAG worker exited with code $LASTEXITCODE."
}
