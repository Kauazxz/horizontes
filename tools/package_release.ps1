$ErrorActionPreference = 'Stop'
$gameRoot = Split-Path -Parent $PSScriptRoot
$workspaceRoot = Split-Path -Parent $gameRoot
$packageRoot = Join-Path $workspaceRoot 'distribuicao\Horizontes-0.8'
$engineRoot = Join-Path $workspaceRoot 'horizontes\tools\godot'
$exportLog = Join-Path $gameRoot 'captures\release-export.log'
New-Item -ItemType Directory -Force -Path $packageRoot | Out-Null
& (Join-Path $engineRoot 'Godot_v4.6-stable_win64_console.exe') --headless --path $gameRoot --export-pack 'Windows Portable' (Join-Path $packageRoot 'Horizontes.pck') *> $exportLog
if ($LASTEXITCODE -ne 0 -or (Get-Content -LiteralPath $exportLog -Raw) -match 'SCRIPT ERROR|ERROR:|Parse Error') {
    throw "Exportacao falhou. Consulte $exportLog"
}
Copy-Item -LiteralPath (Join-Path $engineRoot 'Godot_v4.6-stable_win64.exe') -Destination (Join-Path $packageRoot 'Horizontes.exe')
@'
@echo off
start "Horizontes 0.8" "%~dp0Horizontes.exe" --main-pack "%~dp0Horizontes.pck"
'@ | Set-Content -LiteralPath (Join-Path $packageRoot 'Jogar.cmd') -Encoding ascii
Copy-Item -LiteralPath (Join-Path $gameRoot 'README.md') -Destination (Join-Path $packageRoot 'Leia-me.md')
Copy-Item -LiteralPath (Join-Path $gameRoot 'docs\multiplayer.md') -Destination (Join-Path $packageRoot 'Jogar com amigos.md')
Copy-Item -LiteralPath (Join-Path $gameRoot 'docs\catalogo-0.5.md') -Destination (Join-Path $packageRoot 'Catalogo de eras e unidades.md')
Copy-Item -LiteralPath (Join-Path $gameRoot 'docs\verificacao-0.8.md') -Destination (Join-Path $packageRoot 'Verificacao.md')
$packageDocs = Join-Path $packageRoot 'docs'
New-Item -ItemType Directory -Force -Path $packageDocs | Out-Null
foreach ($doc in @('verificacao-0.8.md','multiplayer.md','PLANO-0.8.md')) {
    Copy-Item -LiteralPath (Join-Path $gameRoot "docs\$doc") -Destination $packageDocs
}
$licenseRoot = Join-Path $packageRoot 'Licencas'
$visualRoot = Join-Path $packageRoot 'Visuais'
New-Item -ItemType Directory -Force -Path $licenseRoot, $visualRoot | Out-Null
Get-ChildItem -LiteralPath (Join-Path $gameRoot 'assets') -Filter 'LICENSE-*' | ForEach-Object {
    Copy-Item -LiteralPath $_.FullName -Destination $licenseRoot
}
Copy-Item -LiteralPath (Join-Path $gameRoot 'assets\epoch-art-sources.json') -Destination $licenseRoot
Copy-Item -LiteralPath (Join-Path $gameRoot 'assets\NATURAL-EARTH-LICENSE.md') -Destination $licenseRoot
foreach ($preview in @('07-menu', '07-game', '07-draft', '07-progress', '07-mars', '07-journeys', '07-goal', '07-roles')) {
    Copy-Item -LiteralPath (Join-Path $gameRoot "captures\$preview.png") -Destination $visualRoot
}
Write-Host "Pacote preparado: $packageRoot"
