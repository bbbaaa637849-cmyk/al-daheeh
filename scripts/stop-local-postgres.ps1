[CmdletBinding()]
param(
    [string]$PostgresRoot,
    [string]$DataDirectory
)

$ErrorActionPreference = 'Stop'
$repositoryRoot = Split-Path -Parent $PSScriptRoot

if ([string]::IsNullOrWhiteSpace($PostgresRoot)) {
    $PostgresRoot = Join-Path $repositoryRoot '.tools/postgresql/pgsql'
}
if ([string]::IsNullOrWhiteSpace($DataDirectory)) {
    $DataDirectory = Join-Path $repositoryRoot '.tools/postgres-data'
}

$pgControl = Join-Path $PostgresRoot 'bin/pg_ctl.exe'
if ((Test-Path -LiteralPath $pgControl) -and (Test-Path -LiteralPath (Join-Path $DataDirectory 'PG_VERSION'))) {
    & $pgControl --pgdata $DataDirectory stop --mode fast
}

