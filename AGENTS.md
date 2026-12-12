# Ultimate Media Downloader para Windows

- A solução em `UltimateMediaDownloader/` usa .NET 10 e WPF. A interface fica em `src/UMD.App`, o motor em `src/UMD.Core` e a sandbox em `test/UMD.Sandbox`, todos dentro dessa pasta.
- Leia `UltimateMediaDownloader/CHANGELOG.md` para retomar o estado do projeto. As instruções de compilação e publicação ficam no README da solução.
- O app invoca yt-dlp, FFmpeg e Deno como processos externos. Os pacotes de distribuição incluem binários da arquitetura de destino.
- Para mudanças nos nomes de download, rode `dotnet run --project UltimateMediaDownloader/test/UMD.Sandbox -- --test-instagram-names` a partir da raiz Git.
