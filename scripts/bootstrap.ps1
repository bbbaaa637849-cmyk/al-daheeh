[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$repositoryRoot = Split-Path -Parent $PSScriptRoot
$apiProject = Join-Path $repositoryRoot 'services/api'
$mobileProject = Join-Path $repositoryRoot 'apps/mobile'
$adminProject = Join-Path $repositoryRoot 'apps/admin'
$apiClientProject = Join-Path $repositoryRoot 'packages/api_client'
$calculatorProject = Join-Path $repositoryRoot 'packages/calculator_engine'
$designSystemProject = Join-Path $repositoryRoot 'packages/design_system'
$env:UV_CACHE_DIR = Join-Path $repositoryRoot '.tools/uv-cache'
$env:PUB_CACHE = Join-Path $repositoryRoot '.tools/pub-cache'
$env:FLUTTER_SUPPRESS_ANALYTICS = 'true'

New-Item -ItemType Directory -Force -Path $env:UV_CACHE_DIR, $env:PUB_CACHE | Out-Null

if (-not (Test-Path -LiteralPath (Join-Path $repositoryRoot '.env'))) {
    Copy-Item -LiteralPath (Join-Path $repositoryRoot '.env.example') -Destination (Join-Path $repositoryRoot '.env')
}

if (-not (Get-Command uv -ErrorAction SilentlyContinue)) {
    throw 'uv is required. Install uv or add it to PATH.'
}

$flutter = Get-Command flutter -ErrorAction SilentlyContinue
if ($null -eq $flutter) {
    $localFlutter = Join-Path $repositoryRoot '.tools/flutter/bin/flutter.bat'
    if (-not (Test-Path -LiteralPath $localFlutter)) {
        throw 'Flutter is required. Install Flutter, add it to PATH, or extract it to .tools/flutter.'
    }
    $flutterExecutable = $localFlutter
}
else {
    $flutterExecutable = $flutter.Source
}
$dartExecutable = Join-Path (Split-Path -Parent $flutterExecutable) 'dart.bat'

uv sync --project $apiProject --extra dev
if ($LASTEXITCODE -ne 0) {
    throw "Backend dependency installation failed with exit code $LASTEXITCODE."
}

uv run --project $apiProject python (Join-Path $apiProject 'scripts/generate_dev_keys.py')
if ($LASTEXITCODE -ne 0) {
    throw "Development JWT key generation failed with exit code $LASTEXITCODE."
}

& $dartExecutable pub get --directory $apiClientProject
if ($LASTEXITCODE -ne 0) {
    throw "API client dependency installation failed with exit code $LASTEXITCODE."
}

& $dartExecutable pub get --directory $calculatorProject
if ($LASTEXITCODE -ne 0) {
    throw "Calculator engine dependency installation failed with exit code $LASTEXITCODE."
}

& $flutterExecutable pub get --directory $designSystemProject
if ($LASTEXITCODE -ne 0) {
    throw "Design system dependency installation failed with exit code $LASTEXITCODE."
}

& $flutterExecutable pub get --directory $mobileProject
if ($LASTEXITCODE -ne 0) {
    throw "Flutter dependency installation failed with exit code $LASTEXITCODE."
}

& $flutterExecutable pub get --directory $adminProject
if ($LASTEXITCODE -ne 0) {
    throw "Admin dependency installation failed with exit code $LASTEXITCODE."
}

Write-Output 'Local dependencies are ready.'
