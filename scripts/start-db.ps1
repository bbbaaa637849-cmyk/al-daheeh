[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$repositoryRoot = Split-Path -Parent $PSScriptRoot

if (Get-Command docker -ErrorAction SilentlyContinue) {
    docker compose --env-file (Join-Path $repositoryRoot '.env') -f (Join-Path $repositoryRoot 'infra/compose.yaml') up -d --wait db
    return
}

$portablePostgres = Join-Path $repositoryRoot '.tools/postgresql/pgsql/bin/pg_ctl.exe'
if (Test-Path -LiteralPath $portablePostgres) {
    & (Join-Path $PSScriptRoot 'start-local-postgres.ps1')
    return
}

throw 'Docker Compose or the workspace-local PostgreSQL binaries are required.'
