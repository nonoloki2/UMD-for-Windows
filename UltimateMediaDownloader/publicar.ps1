<#
Gera o ZIP portatil e, se o Inno Setup 6.3+ estiver instalado, o instalador.
Use -ComRuntime para distribuir um pacote que exige .NET 10 Desktop Runtime.
#>
param(
    [ValidateSet('win-x64', 'win-arm64')]
    [string]$Arquitetura = 'win-x64',
    [ValidatePattern('^\d+\.\d+\.\d+$')]
    [string]$Versao = '1.0.1',
    [switch]$ComRuntime,
    [switch]$ExigirInstalador
)

$ErrorActionPreference = 'Stop'
$projeto = Join-Path $PSScriptRoot 'src\UMD.App\UMD.App.csproj'
$toolsOrigem = Join-Path $PSScriptRoot "tools\$Arquitetura"
$machine = if ($Arquitetura -eq 'win-arm64') { 0xAA64 } else { 0x8664 }

function Confirmar-Arquitetura([string]$Caminho) {
    $reader = [IO.BinaryReader]::new([IO.File]::OpenRead($Caminho))
    try {
        if ($reader.ReadUInt16() -ne 0x5A4D) { throw "Binario invalido: $Caminho" }
        $reader.BaseStream.Position = 0x3C
        $reader.BaseStream.Position = $reader.ReadInt32()
        if ($reader.ReadUInt32() -ne 0x4550 -or $reader.ReadUInt16() -ne $machine) {
            throw "O binario $Caminho nao corresponde a $Arquitetura."
        }
    } finally {
        $reader.Dispose()
    }
}

foreach ($nome in @('yt-dlp.exe', 'ffmpeg.exe', 'deno.exe')) {
    $binario = Join-Path $toolsOrigem $nome
    if (-not (Test-Path -LiteralPath $binario -PathType Leaf)) {
        throw "Ferramenta ausente: $binario. Rode tools\get-tools.ps1 -Arquitetura $Arquitetura."
    }
}
Get-ChildItem -LiteralPath $toolsOrigem -File | Where-Object { $_.Extension -in '.exe', '.dll' } |
    ForEach-Object { Confirmar-Arquitetura $_.FullName }

$iscc = @(
    (Join-Path ([Environment]::GetFolderPath('ProgramFilesX86')) 'Inno Setup 6\ISCC.exe'),
    "$env:ProgramFiles\Inno Setup 6\ISCC.exe"
) | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
if (-not $iscc) { $iscc = (Get-Command ISCC.exe -ErrorAction SilentlyContinue).Source }
if ($ExigirInstalador -and -not $iscc) { throw 'Inno Setup 6.3+ nao encontrado.' }

$nomePacote = "UltimateMediaDownloader-$Versao-$Arquitetura"
if ($ComRuntime) { $nomePacote += '-com-runtime' }

$execucao = [Guid]::NewGuid().ToString('N').Substring(0, 8)
$dist = Join-Path $PSScriptRoot "dist\release-$Versao-$Arquitetura-$execucao"
$saida = Join-Path $dist 'UltimateMediaDownloader'
$toolsDestino = Join-Path $saida 'tools'
New-Item -ItemType Directory -Path $toolsDestino -Force | Out-Null

$autonomo = (-not $ComRuntime).ToString().ToLowerInvariant()
$argumentos = @(
    'publish', $projeto, '-c', 'Release', '-r', $Arquitetura,
    '--self-contained', $autonomo, '-o', $saida,
    "-p:Version=$Versao", "-p:FileVersion=$Versao.0", '-p:PublishReadyToRun=false', '--nologo'
)
& dotnet @argumentos
if ($LASTEXITCODE -ne 0) { throw "Falha ao publicar $Arquitetura." }
Confirmar-Arquitetura (Join-Path $saida 'UltimateMediaDownloader.exe')

Copy-Item -Path (Join-Path $toolsOrigem '*') -Destination $toolsDestino -Recurse
foreach ($nome in @('LICENSE', 'NOTICE')) {
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot $nome) -Destination $saida
}
Get-ChildItem -LiteralPath $saida -Filter '*.pdb' -Recurse -File | Remove-Item -Force

$zip = Join-Path $dist "$nomePacote-portable.zip"
Compress-Archive -Path (Join-Path $saida '*') -DestinationPath $zip -CompressionLevel Optimal

if ($iscc) {
    $iss = Join-Path $PSScriptRoot 'instalador.iss'
    $arquiteturaInno = if ($Arquitetura -eq 'win-arm64') { 'arm64' } else { 'x64compatible' }
    $argumentosInno = @(
        "/DMyAppVersion=$Versao", "/DMyArchitecture=$arquiteturaInno",
        "/DMySourceDir=$saida", "/O$dist", "/F$nomePacote-setup", $iss
    )
    & $iscc @argumentosInno
    if ($LASTEXITCODE -ne 0) { throw "Falha ao gerar o instalador $Arquitetura." }
} else {
    Write-Host 'Inno Setup 6.3+ nao encontrado. ZIP portatil gerado.'
}

Write-Host "Artefatos em $dist"
