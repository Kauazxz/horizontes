$ErrorActionPreference = 'Stop'
$projectDirectory = Split-Path -Parent $PSScriptRoot
$pythonRuntime = 'C:\Users\kauaa\.cache\codex-runtimes\codex-primary-runtime\dependencies\python\python.exe'
$entries = & $pythonRuntime -c "import ast,json,pathlib; t=ast.parse(pathlib.Path(r'$PSScriptRoot\fetch_epoch_art.py').read_text()); print(json.dumps(next(ast.literal_eval(n.value) for n in t.body if isinstance(n,ast.Assign) and any(isinstance(x,ast.Name) and x.id=='assets' for x in n.targets))))" | ConvertFrom-Json
$assetDirectory = Join-Path $projectDirectory 'assets\models\epochs'
$manifest = @()
$previousManifest = @()
$manifestPath = Join-Path $projectDirectory 'assets\epoch-art-sources.json'
if (Test-Path -LiteralPath $manifestPath) { $previousManifest = Get-Content -LiteralPath $manifestPath -Raw | ConvertFrom-Json }
foreach ($entry in $entries.PSObject.Properties) {
    $source = 'https://poly.pizza/m/' + $entry.Value[0]
    $target = Join-Path $assetDirectory ($entry.Name + '.glb')
    $previous = $previousManifest | Where-Object { $_.source -eq $source -and $_.file -eq ('models/epochs/' + $entry.Name + '.glb') }
    if ((Test-Path -LiteralPath $target) -and $null -ne $previous) { $manifest += $previous; continue }
    $page = (Invoke-WebRequest -Uri $source -UseBasicParsing).Content
    $expectedLicense = if ($entry.Value[2] -eq 'CC0 1.0') { 'CC0' } else { 'Attribution' }
    if (-not $page.Contains($expectedLicense)) { throw "License missing: $source" }
    $model = [regex]::Match($page, 'https://static\.poly\.pizza/[^"<> &]+\.glb').Value
    if ($model -eq '') { throw "Model missing: $source" }
    if (-not (Test-Path -LiteralPath $target)) { Invoke-WebRequest -Uri $model -OutFile $target -UseBasicParsing }
    $manifest += [ordered]@{ file = ('models/epochs/' + $entry.Name + '.glb'); source = $source; author = $entry.Value[1]; license = $entry.Value[2]; changes = 'Normalized scale and original compositions.' }
    Write-Output $entry.Name
}
$manifest | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath (Join-Path $projectDirectory 'assets\epoch-art-sources.json') -Encoding UTF8
$credits = @('# Modelos adicionais das eras', '', 'CC0: https://creativecommons.org/publicdomain/zero/1.0/ ; CC-BY: https://creativecommons.org/licenses/by/3.0/', '', 'Modelos normalizados em escala e usados em composições originais.', '')
foreach ($entry in $manifest) { $credits += '- ' + $entry.file + ': ' + $entry.author + ', ' + $entry.license + '. ' + $entry.source }
$credits | Set-Content -LiteralPath (Join-Path $projectDirectory 'assets\LICENSE-epoch-art.md') -Encoding UTF8
