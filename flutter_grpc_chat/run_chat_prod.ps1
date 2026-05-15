# Prod mode — course server 188.120.225.54:8500 (not your local backend).
$ErrorActionPreference = "Stop"
$Source = $PSScriptRoot
$RunDir = "C:\dev\flutter_grpc_chat"

New-Item -ItemType Directory -Path (Split-Path $RunDir) -Force | Out-Null
robocopy $Source $RunDir /E /XD build .dart_tool /NFL /NDL /NJH /NJS /nc /ns /np | Out-Null

Set-Location $RunDir
flutter pub get
flutter run -t lib/targets/main_prod.dart -d windows
