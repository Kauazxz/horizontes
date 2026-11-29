param([switch]$Long)
$ErrorActionPreference = 'Stop'
$gameRoot = Split-Path -Parent $PSScriptRoot
$engine = Join-Path (Split-Path -Parent $gameRoot) 'horizontes\tools\godot\Godot_v4.6-stable_win64_console.exe'
$tests = @('test_epochs', 'test_epoch_systems', 'test_epoch_roster', 'test_release_systems', 'test_earth08', 'test_progression08', 'test_expansion', 'test_expansion_balance', 'test_expansion_ui', 'test_expansion_network', 'test_expansion_economy', 'test_version_notice', 'test_extraction09', 'test_classic_hud', 'test_match09', 'test_civ09')
if ($Long) { $tests += 'test_campaign08' }
foreach ($testName in $tests) {
    $testLog = Join-Path $gameRoot "captures\$testName-release.log"
    & $engine --headless --path $gameRoot --script "res://tests/$testName.gd" *> $testLog
    $testExit = $LASTEXITCODE
    $testOutput = Get-Content -LiteralPath $testLog -Raw
    if ($testExit -ne 0 -or $testOutput -match 'SCRIPT ERROR|ERROR:|FAIL:|Parse Error' -or $testOutput -notmatch 'failures[:=; ]+0|0 failures') {
        Write-Host $testOutput
        throw "Falha em $testName. Consulte $testLog"
    }
    Write-Host "$testName : OK"
}
Write-Host 'Verificacao da versao 0.9 concluida.'
