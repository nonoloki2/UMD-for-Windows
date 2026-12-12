# Ultimate Media Downloader para Windows (.NET 10 + WPF)

Porte do [UMD](https://codeberg.org/nk2552003/umd) (Python/CLI, Linux) para uma
aplicação Windows nativa.

## Download e publicação

Na [página de releases](https://github.com/nonoloki2/UMD-for-Windows/releases), escolha `win-arm64` para Windows em processador ARM64 ou `win-x64` para Windows em processador x64. Cada release tem um instalador (`setup.exe`) e um ZIP portátil. Para usar o ZIP, extraia a pasta completa e abra `UltimateMediaDownloader.exe`.

Para gerar os pacotes localmente, entre nesta pasta com PowerShell, .NET 10 SDK e Inno Setup 6.3 ou posterior. O primeiro script busca as ferramentas para a arquitetura escolhida.

```powershell
.\tools\get-tools.ps1 -Arquitetura win-arm64
.\publicar.ps1 -Arquitetura win-arm64 -Versao 1.0.1 -ExigirInstalador
```

Para x64, use `win-x64` nos dois comandos. Os artefatos saem em `dist/`. Para publicar os dois releases no GitHub, use **Actions → Releases Windows → Run workflow** e informe a versão. Consulte o [histórico de alterações](CHANGELOG.md).

## Estrutura do motor

O que já existe neste repositório:

| Arquivo | Substitui no original | Papel |
|---|---|---|
| `Engine/YtDlpEngine.cs` | `ultimate_downloader.py` (núcleo) | Executa o yt-dlp, lê progresso e resultado |
| `Engine/FormatSelector.cs` | `_get_format_selector()` | Monta a string de formato do yt-dlp |
| `Engine/ProgressParser.cs` | `progress_hook` | Lê o progresso do processo externo |
| `Models/MediaInfo.cs` | dicionário `info_dict` | Metadados tipados |
| `Models/DownloadRequest.cs` | 13 parâmetros soltos | Pedido de download |
| `Platforms/PlatformDetector.cs` | `utils/platform_utils.py` | Detecta a plataforma pela URL |
| `Queue/DownloadQueue.cs` | `download_batch_optimized()` | Fila com downloads simultâneos |
| `Tools/ToolManager.cs` | `scripts/install.sh` | Localiza yt-dlp.exe e ffmpeg.exe |
| `Configuration/AppSettings.cs` | `config.json` | Configurações em `%APPDATA%` |

A interface gráfica WPF está em `src/UMD.App`. O projeto `test/UMD.Sandbox` exercita o motor em separado.

## Como compilar

Pré-requisitos: .NET 10 SDK.

```powershell
cd UltimateMediaDownloader
dotnet build
```

O SDK pode baixar pacotes de publicação do .NET durante a restauração.

## Como testar o motor

Execute a sandbox existente:

```powershell
dotnet run --project test/UMD.Sandbox
dotnet run --project test/UMD.Sandbox -- --test-instagram-names
```

E em `Program.cs`:

```csharp
using UMD.Core.Configuration;
using UMD.Core.Engine;
using UMD.Core.Models;
using UMD.Core.Tools;

var tools = new ToolManager();
Console.WriteLine(tools.CheckAll().Describe());
Console.WriteLine($"yt-dlp: {await tools.GetYtDlpVersionAsync()}");

var engine = new YtDlpEngine(tools);

// 1. Ler metadados
var info = await engine.GetInfoAsync("https://www.youtube.com/watch?v=aqz-KE-bpKQ");
Console.WriteLine($"{info?.Title} | {info?.FormatDuration()} | {info?.Formats.Count} formatos");

// 2. Baixar com progresso
var settings = AppSettings.Load();
var request = settings.CreateRequest(
    "https://www.youtube.com/watch?v=aqz-KE-bpKQ",
    audioOnly: false,
    quality: VideoQuality.Q720p);

var progress = new Progress<DownloadProgress>(p =>
    Console.Write($"\r{p.Percent:0.0}% — {p.FormatSpeed()} — ETA {p.FormatEta()}   "));

var result = await engine.DownloadAsync(request, progress);
Console.WriteLine();
Console.WriteLine(result.Success
    ? $"OK: {string.Join(", ", result.FilePaths)}"
    : $"Falhou: {result.ErrorMessage}");
```

### Binários necessários

O script `tools/get-tools.ps1` instala yt-dlp, FFmpeg e Deno em `tools/<arquitetura>/` para a compilação. Os pacotes publicados já incluem essas ferramentas em `tools/` ao lado do executável.

## Roadmap

**Fase 1 — motor (concluída)**
Execução do yt-dlp, metadados, seleção de formato, progresso, fila, configuração.

**Fase 2 — interface WPF**
Janela principal, campo de URL, seleção de qualidade e formato, lista da fila com
barras de progresso, pasta de saída, tela de configurações. Tema Fluent via WPF-UI.

**Fase 3 — qualidade de mídia**
Metadados e capa de álbum com TagLibSharp, conversão de formato, seleção de faixa
de áudio por idioma, legendas, seleção manual de formato.

**Fase 4 — plataformas de música**
Spotify, Apple Music, Amazon Music: leitura de metadados e busca do equivalente no
YouTube. Inclui o porte do `youtube_scorer.py` (1.138 linhas), que é o algoritmo
que escolhe o melhor resultado da busca.

**Fase 5 — scrapers próprios**
Plataformas que exigem raspagem de HTML própria, com AngleSharp no lugar do
BeautifulSoup. É a parte mais frágil do original e a que mais quebra quando os
sites mudam.

**Fase 6 — empacotamento**
Publicação self-contained em executável único, auto-atualização do yt-dlp,
instalador.

## Decisões de arquitetura

**Por que o yt-dlp roda como processo externo e não é reimplementado.**
O yt-dlp tem mais de 1.800 extractors mantidos por centenas de pessoas e é
atualizado quase toda semana para acompanhar mudanças nos sites. Reimplementar
isso em C# seria refazer um trabalho impossível de manter. O executável é
autocontido, roda no Windows sem Python instalado e pode ser atualizado sem
recompilar o app.

**Por que o progresso usa `--progress-template`.**
O original usava `progress_hook`, um callback Python chamado de dentro do
processo. Como aqui o yt-dlp é outro processo, a alternativa ingênua seria
extrair números da barra de progresso colorida, o que quebra a cada mudança de
formatação. O `--progress-template` faz o yt-dlp imprimir uma linha estruturada
feita para ser lida por máquina.

**Por que `ProcessStartInfo.ArgumentList` em vez de uma string única.**
Montar a linha de comando concatenando strings quebra com títulos que contenham
aspas ou espaços, e abre espaço para injeção de comando. O `ArgumentList` escapa
cada argumento individualmente.

## Licença

Apache 2.0, herdada do projeto original. Veja `LICENSE` e `NOTICE`.
