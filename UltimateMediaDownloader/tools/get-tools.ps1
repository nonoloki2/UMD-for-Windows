param(
    [ValidateSet('win-x64', 'win-arm64')]
    [string]$Arquitetura = 'win-x64'
)

$ErrorActionPreference = 'Stop'
$destino = Join-Path $PSScriptRoot $Arquitetura
if (Test-Path -LiteralPath $destino -PathType Container) {
    Write-Host "Ferramentas disponiveis em $destino"
    return
}

$arm = $Arquitetura -eq 'win-arm64'
$ytDlpArquivo = if ($arm) { 'yt-dlp_arm64.exe' } else { 'yt-dlp.exe' }
$denoAlvo = if ($arm) { 'aarch64' } else { 'x86_64' }
$ffmpegAlvo = if ($arm) { 'winarm64' } else { 'win64' }

$temporario = Join-Path $PSScriptRoot ('.download-' + [Guid]::NewGuid().ToString('N'))
$arquivos = Join-Path $temporario 'tools'
New-Item -ItemType Directory -Path $arquivos | Out-Null
try {
    $ytDlpUrl = "https://github.com/yt-dlp/yt-dlp/releases/latest/download/$ytDlpArquivo"
    $denoUrl = "https://github.com/denoland/deno/releases/latest/download/deno-$denoAlvo-pc-windows-msvc.zip"
    $ffmpegUrl = "https://github.com/FFmpeg-Builds/FFmpeg-Builds/releases/download/latest/ffmpeg-n8.1-latest-$ffmpegAlvo-lgpl-shared-8.1.zip"
    Invoke-WebRequest -UseBasicParsing $ytDlpUrl -OutFile (Join-Path $arquivos 'yt-dlp.exe')

    foreach ($pacote in @{ deno = $denoUrl; ffmpeg = $ffmpegUrl }.GetEnumerator()) {
        $zip = Join-Path $temporario "$($pacote.Key).zip"
        $extraido = Join-Path $temporario $pacote.Key
        Invoke-WebRequest -UseBasicParsing $pacote.Value -OutFile $zip
        Expand-Archive -LiteralPath $zip -DestinationPath $extraido
    }
    Copy-Item -LiteralPath (Join-Path $temporario 'deno\deno.exe') -Destination $arquivos

    $ffmpeg = Get-ChildItem -LiteralPath (Join-Path $temporario 'ffmpeg') -Recurse -Filter 'ffmpeg.exe' -File |
        Select-Object -First 1
    if (-not $ffmpeg) { throw 'ffmpeg.exe ausente no ZIP.' }
    Get-ChildItem -LiteralPath $ffmpeg.DirectoryName -File |
        Where-Object { $_.Extension -eq '.dll' -or $_.Name -in 'ffmpeg.exe', 'ffprobe.exe' } |
        Copy-Item -Destination $arquivos
    Get-ChildItem -LiteralPath $ffmpeg.Directory.Parent.FullName -File |
        Where-Object { $_.Name -match '^(LICENSE|COPYING|README|VERSION)' } |
        Copy-Item -Destination $arquivos

    Invoke-WebRequest -UseBasicParsing 'https://raw.githubusercontent.com/denoland/deno/main/LICENSE.md' -OutFile (Join-Path $arquivos 'LICENSE-deno.md')
    Invoke-WebRequest -UseBasicParsing 'https://raw.githubusercontent.com/yt-dlp/yt-dlp/master/LICENSE' -OutFile (Join-Path $arquivos 'LICENSE-yt-dlp.txt')
    @(
        "yt-dlp: $ytDlpUrl",
        "Deno: $denoUrl",
        "FFmpeg (LGPL, shared): $ffmpegUrl",
        'FFmpeg 8.1 source: https://ffmpeg.org/releases/ffmpeg-8.1.tar.xz',
        'FFmpeg build scripts and patches: https://github.com/FFmpeg-Builds/FFmpeg-Builds'
    ) | Set-Content -LiteralPath (Join-Path $arquivos 'SOURCES.txt') -Encoding UTF8

    [IO.Directory]::Move($arquivos, $destino)
    Write-Host "Ferramentas disponiveis em $destino"
} finally {
    $pasta = (Resolve-Path -LiteralPath $temporario).ProviderPath
    if ((Split-Path $pasta -Parent) -eq (Resolve-Path -LiteralPath $PSScriptRoot).ProviderPath -and
        (Split-Path $pasta -Leaf) -match '^\.download-[0-9a-f]{32}$') {
        Remove-Item -LiteralPath $pasta -Recurse -Force
    }
}
