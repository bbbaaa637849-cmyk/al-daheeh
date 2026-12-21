[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [string]$Email
)

$ErrorActionPreference = 'Stop'
$repositoryRoot = Split-Path -Parent $PSScriptRoot
$apiProject = Join-Path $repositoryRoot 'services/api'
$env:UV_CACHE_DIR = Join-Path $repositoryRoot '.tools/uv-cache'

New-Item -ItemType Directory -Force -Path $env:UV_CACHE_DIR | Out-Null
uv run --project $apiProject python (Join-Path $apiProject 'scripts/grant_admin.py') $Email
if ($LASTEXITCODE -ne 0) {
    throw "Granting the local admin role failed with exit code $LASTEXITCODE."
}
