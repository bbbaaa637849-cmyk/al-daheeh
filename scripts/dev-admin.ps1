[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$repositoryRoot = Split-Path -Parent $PSScriptRoot
$adminProject = Join-Path $repositoryRoot 'apps/admin'
$env:PUB_CACHE = Join-Path $repositoryRoot '.tools/pub-cache'
$env:FLUTTER_SUPPRESS_ANALYTICS = 'true'
$flutter = Get-Command flutter -ErrorAction SilentlyContinue
$flutterExecutable = if ($null -eq $flutter) {
    Join-Path $repositoryRoot '.tools/flutter/bin/flutter.bat'
}
else {
    $flutter.Source
}

if (-not (Test-Path -LiteralPath $flutterExecutable)) {
    throw 'Flutter was not found on PATH or in .tools/flutter.'
}

Push-Location $adminProject
try {
    & $flutterExecutable run -d web-server `
        --web-hostname 127.0.0.1 `
        --web-port 8080 `
        --dart-define API_BASE_URL=http://127.0.0.1:8000/api/v1
    if ($LASTEXITCODE -ne 0) {
        throw "Admin development server exited with code $LASTEXITCODE."
    }
}
finally {
    Pop-Location
}
