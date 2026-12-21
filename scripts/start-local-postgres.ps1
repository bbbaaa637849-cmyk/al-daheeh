[CmdletBinding()]
param(
    [string]$PostgresRoot,
    [string]$DataDirectory,
    [int]$Port = 5432,
    [string]$Database = 'student_learning',
    [string]$Username = 'student_app',
    [string]$Password = 'student_dev_password'
)

$ErrorActionPreference = 'Stop'
$repositoryRoot = Split-Path -Parent $PSScriptRoot

if ([string]::IsNullOrWhiteSpace($PostgresRoot)) {
    $PostgresRoot = Join-Path $repositoryRoot '.tools/postgresql/pgsql'
}
if ([string]::IsNullOrWhiteSpace($DataDirectory)) {
    $DataDirectory = Join-Path $repositoryRoot '.tools/postgres-data'
}

$binDirectory = Join-Path $PostgresRoot 'bin'
$initDb = Join-Path $binDirectory 'initdb.exe'
$pgControl = Join-Path $binDirectory 'pg_ctl.exe'
$pgIsReady = Join-Path $binDirectory 'pg_isready.exe'
$createdb = Join-Path $binDirectory 'createdb.exe'
$psql = Join-Path $binDirectory 'psql.exe'
$passwordFile = Join-Path $repositoryRoot '.tools/postgres-password.tmp'
$logFile = Join-Path $repositoryRoot '.tools/postgres.log'

foreach ($executable in @($initDb, $pgControl, $pgIsReady, $createdb, $psql)) {
    if (-not (Test-Path -LiteralPath $executable)) {
        throw "PostgreSQL executable not found: $executable"
    }
}

if (-not (Test-Path -LiteralPath (Join-Path $DataDirectory 'PG_VERSION'))) {
    New-Item -ItemType Directory -Force -Path $DataDirectory | Out-Null
    Set-Content -LiteralPath $passwordFile -Value $Password -NoNewline
    try {
        & $initDb --pgdata $DataDirectory --username $Username --pwfile $passwordFile --auth=scram-sha-256 --encoding=UTF8 --locale=C
        if ($LASTEXITCODE -ne 0) {
            throw "initdb failed with exit code $LASTEXITCODE"
        }
    }
    finally {
        Remove-Item -LiteralPath $passwordFile -Force -ErrorAction SilentlyContinue
    }
}

& $pgIsReady --host localhost --port $Port --username $Username | Out-Null
if ($LASTEXITCODE -ne 0) {
    & $pgControl --pgdata $DataDirectory --log $logFile --options "-p $Port" start
    if ($LASTEXITCODE -ne 0) {
        throw "pg_ctl failed with exit code $LASTEXITCODE"
    }
}

$env:PGPASSWORD = $Password
try {
    # Connecting is a reliable, idempotent existence check. An expected connection
    # failure must not become a terminating PowerShell NativeCommandError.
    $previousErrorActionPreference = $ErrorActionPreference
    try {
        $ErrorActionPreference = 'Continue'
        & $psql --host localhost --port $Port --username $Username --dbname $Database `
            --no-psqlrc --tuples-only --no-align --command 'SELECT 1' 2>$null | Out-Null
        $databaseExists = $LASTEXITCODE -eq 0
    }
    finally {
        $ErrorActionPreference = $previousErrorActionPreference
    }

    if (-not $databaseExists) {
        & $createdb --host localhost --port $Port --username $Username $Database
        if ($LASTEXITCODE -ne 0) {
            throw "Could not create database '$Database'."
        }
    }
}
finally {
    Remove-Item Env:PGPASSWORD -ErrorAction SilentlyContinue
}

Write-Output "PostgreSQL is ready on localhost:$Port/$Database"
