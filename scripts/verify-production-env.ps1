[CmdletBinding()]
param(
    [switch]$CheckAndroidSigning
)

$ErrorActionPreference = 'Stop'
$repositoryRoot = Split-Path -Parent $PSScriptRoot
$failures = [System.Collections.Generic.List[string]]::new()

function Require-Env {
    param([string]$Name)
    $val = [Environment]::GetEnvironmentVariable($Name)
    if ([string]::IsNullOrWhiteSpace($val)) {
        $failures.Add("Missing required environment variable: $Name")
    }
}

Require-Env 'APP_ENV'
Require-Env 'DATABASE_URL'
Require-Env 'JWT_PRIVATE_KEY_PATH'
Require-Env 'JWT_PUBLIC_KEY_PATH'
Require-Env 'LOCAL_STORAGE_ROOT'

if ([Environment]::GetEnvironmentVariable('APP_ENV') -ne 'production') {
    $failures.Add("APP_ENV must be 'production' for release verification.")
}
if ([Environment]::GetEnvironmentVariable('ADMIN_COOKIE_SECURE') -ne 'true') {
    $failures.Add("ADMIN_COOKIE_SECURE must be 'true' in production.")
}
if ([Environment]::GetEnvironmentVariable('AUTH_RATE_LIMIT_BACKEND') -ne 'database') {
    $failures.Add("AUTH_RATE_LIMIT_BACKEND should be 'database' for multi-worker production deployments.")
}

$dbUrl = [Environment]::GetEnvironmentVariable('DATABASE_URL')
if ($dbUrl -and $dbUrl -match 'student_dev_password') {
    $failures.Add('DATABASE_URL must not use the development default password.')
}

foreach ($keyVar in @('JWT_PRIVATE_KEY_PATH', 'JWT_PUBLIC_KEY_PATH')) {
    $keyPath = [Environment]::GetEnvironmentVariable($keyVar)
    if ($keyPath) {
        $resolved = if ([System.IO.Path]::IsPathRooted($keyPath)) { $keyPath } else { Join-Path $repositoryRoot $keyPath }
        if (-not (Test-Path -LiteralPath $resolved)) {
            $failures.Add("$keyVar points to a missing file.")
        }
    }
}

if ($CheckAndroidSigning) {
    foreach ($signingVar in @('ANDROID_KEYSTORE_PATH', 'ANDROID_KEYSTORE_PASSWORD', 'ANDROID_KEY_ALIAS', 'ANDROID_KEY_PASSWORD')) {
        Require-Env $signingVar
    }
}

if ($failures.Count -gt 0) {
    foreach ($item in $failures) {
        Write-Error $item
    }
    exit 1
}

Write-Output 'Production environment verification passed.'
