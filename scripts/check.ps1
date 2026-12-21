[CmdletBinding()]
param(
    [switch]$SkipDatabase
)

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
$flutter = Get-Command flutter -ErrorAction SilentlyContinue
$dart = Get-Command dart -ErrorAction SilentlyContinue

New-Item -ItemType Directory -Force -Path $env:UV_CACHE_DIR, $env:PUB_CACHE | Out-Null

function Assert-LastExitCode {
    param([Parameter(Mandatory)][string]$Operation)

    if ($LASTEXITCODE -ne 0) {
        throw "$Operation failed with exit code $LASTEXITCODE."
    }
}

if ($null -eq $flutter) {
    $flutterExecutable = Join-Path $repositoryRoot '.tools/flutter/bin/flutter.bat'
}
else {
    $flutterExecutable = $flutter.Source
}
if ($null -eq $dart) {
    $dartExecutable = Join-Path $repositoryRoot '.tools/flutter/bin/dart.bat'
}
else {
    $dartExecutable = $dart.Source
}

if (-not (Test-Path -LiteralPath $flutterExecutable)) {
    throw 'Flutter was not found on PATH or in .tools/flutter.'
}
if (-not (Test-Path -LiteralPath $dartExecutable)) {
    throw 'Dart was not found on PATH or in .tools/flutter.'
}

if (-not $SkipDatabase) {
    & (Join-Path $PSScriptRoot 'start-db.ps1')
}

& (Join-Path $PSScriptRoot 'migrate.ps1')

uv run --project $apiProject alembic `
    -c (Join-Path $apiProject 'alembic.ini') check
Assert-LastExitCode 'Migration drift check'
uv run --project $apiProject ruff format --check $apiProject
Assert-LastExitCode 'Backend formatting'
uv run --project $apiProject ruff check $apiProject
Assert-LastExitCode 'Backend lint'
uv run --project $apiProject mypy `
    --config-file (Join-Path $apiProject 'pyproject.toml') `
    (Join-Path $apiProject 'app')
Assert-LastExitCode 'Backend type checking'
uv run --project $apiProject pytest -p no:cacheprovider `
    --basetemp (Join-Path $repositoryRoot '.tools/pytest') `
    (Join-Path $apiProject 'tests')
Assert-LastExitCode 'Backend tests'

& $dartExecutable format --output=none --set-exit-if-changed `
    (Join-Path $calculatorProject 'lib') `
    (Join-Path $calculatorProject 'test') `
    (Join-Path $apiClientProject 'lib') `
    (Join-Path $apiClientProject 'test') `
    (Join-Path $designSystemProject 'lib') `
    (Join-Path $designSystemProject 'test') `
    (Join-Path $mobileProject 'lib') `
    (Join-Path $mobileProject 'test') `
    (Join-Path $adminProject 'lib') `
    (Join-Path $adminProject 'test')
Assert-LastExitCode 'Dart formatting'

Push-Location $designSystemProject
try {
    & $flutterExecutable analyze --no-pub
    Assert-LastExitCode 'Design system analysis'
    & $flutterExecutable test --no-pub
    Assert-LastExitCode 'Design system tests'
}
finally {
    Pop-Location
}

Push-Location $calculatorProject
try {
    & $dartExecutable analyze
    Assert-LastExitCode 'Calculator engine analysis'
    & $dartExecutable test
    Assert-LastExitCode 'Calculator engine tests'
}
finally {
    Pop-Location
}

Push-Location $apiClientProject
try {
    & $dartExecutable analyze
    Assert-LastExitCode 'API client analysis'
    & $dartExecutable test
    Assert-LastExitCode 'API client tests'
}
finally {
    Pop-Location
}

Push-Location $mobileProject
try {
    & $flutterExecutable analyze --no-pub
    Assert-LastExitCode 'Flutter analysis'
    & $flutterExecutable test --no-pub
    Assert-LastExitCode 'Flutter tests'
}
finally {
    Pop-Location
}

Push-Location $adminProject
try {
    & $flutterExecutable analyze --no-pub
    Assert-LastExitCode 'Admin Flutter analysis'
    & $flutterExecutable test --no-pub
    Assert-LastExitCode 'Admin Flutter tests'
    & $flutterExecutable build web --no-pub
    Assert-LastExitCode 'Admin Flutter Web build'
}
finally {
    Pop-Location
}

Write-Output 'All project checks passed.'
