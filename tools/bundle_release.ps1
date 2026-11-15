$ErrorActionPreference = 'Stop'
$gameRoot = Split-Path -Parent $PSScriptRoot
$workspaceRoot = Split-Path -Parent $gameRoot
$packageRoot = Join-Path $workspaceRoot 'distribuicao\Horizontes-0.8'
$archivePath = Join-Path $workspaceRoot 'distribuicao\Horizontes-0.8-amigos.zip'
Copy-Item -LiteralPath (Join-Path $gameRoot 'docs\verificacao-0.8.md') -Destination (Join-Path $packageRoot 'Verificacao.md')
$manifest = Get-ChildItem -LiteralPath $packageRoot -Recurse -File | Where-Object { $_.Name -ne 'SHA256SUMS.txt' } | ForEach-Object {
    $relative = [IO.Path]::GetRelativePath($packageRoot, $_.FullName).Replace('\', '/')
    '{0}  {1}' -f (Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash, $relative
}
$manifest | Set-Content -LiteralPath (Join-Path $packageRoot 'SHA256SUMS.txt') -Encoding utf8
Compress-Archive -LiteralPath $packageRoot -DestinationPath $archivePath -CompressionLevel Optimal -Force
$archive = [IO.Compression.ZipFile]::OpenRead($archivePath)
try {
    foreach ($entry in $archive.Entries) {
        if ($entry.FullName.EndsWith('/')) { continue }
        $relative = $entry.FullName.Substring('Horizontes-0.8/'.Length)
        $localPath = Join-Path $packageRoot $relative
        $expected = (Get-FileHash -LiteralPath $localPath -Algorithm SHA256).Hash
        $stream = $entry.Open()
        $algorithm = [Security.Cryptography.SHA256]::Create()
        try { $actual = [Convert]::ToHexString($algorithm.ComputeHash($stream)) }
        finally { $stream.Dispose(); $algorithm.Dispose() }
        if ($expected -ne $actual) { throw "Hash divergente: $relative" }
    }
} finally { $archive.Dispose() }
$desktop = [Environment]::GetFolderPath('Desktop')
$desktopArchive = Join-Path $desktop 'Horizontes-0.8-amigos.zip'
Copy-Item -LiteralPath $archivePath -Destination $desktopArchive
if ((Get-FileHash -LiteralPath $desktopArchive -Algorithm SHA256).Hash -ne (Get-FileHash -LiteralPath $archivePath -Algorithm SHA256).Hash) { throw 'A copia do ZIP para a area de trabalho divergiu.' }
$shortcutPath = Join-Path $desktop 'Horizontes 0.8.lnk'
$wsh = New-Object -ComObject WScript.Shell
$shortcut = $wsh.CreateShortcut($shortcutPath)
$shortcut.TargetPath = Join-Path $packageRoot 'Horizontes.exe'
$shortcut.Arguments = '--main-pack "' + (Join-Path $packageRoot 'Horizontes.pck') + '"'
$shortcut.WorkingDirectory = $packageRoot
$shortcut.Description = 'Horizontes 0.8 — base jogável'
$shortcut.Save()
Write-Output "ZIP verificado: $archivePath"
Write-Output "Atalho: $shortcutPath"
Write-Output "Enviar aos amigos: $desktopArchive"
Get-Item -LiteralPath $archivePath | Select-Object Name,Length
