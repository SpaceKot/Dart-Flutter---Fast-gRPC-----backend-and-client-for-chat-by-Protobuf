# Local backend only (Docker). Flutter chat does not use this by default.
$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot

if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
    Write-Error "Docker is not installed or not in PATH."
}

$dockerInfo = docker info 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Error @"
Docker daemon is not running. Start Docker Desktop, wait until it is ready, then run:
    cd my_backend
    .\run_backend.ps1
"@
}

if (-not (Test-Path ".env")) {
    Write-Error "Missing my_backend.env - copy from course materials or create from the template in .env comments."
}

docker compose up --build
