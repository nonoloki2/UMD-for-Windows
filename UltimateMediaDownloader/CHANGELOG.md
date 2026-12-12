# Histórico de alterações

## 1.0.1

- Instagram: os nomes de saída incluem o ID da mídia e o índice do item no carrossel, quando disponível. Isso distingue vídeos com o mesmo título. O yt-dlp também recebe `--no-overwrites` para preservar arquivos já existentes. O motor aplica a correção tanto para o modelo de nome padrão quanto para modelos de nome já gravados nas configurações.
- Publicação: o script aceita `win-x64` e `win-arm64` e confere a arquitetura PE do aplicativo e das ferramentas. Cada compilação tem uma pasta de saída própria e gera um ZIP portátil e, com Inno Setup, um instalador. O Windows ARM64 recebe yt-dlp, FFmpeg e Deno nativos.
- GitHub: o workflow prepara as duas arquiteturas a partir do mesmo commit e publica os pacotes em dois releases. As tags desta versão são `v1.0.1-win-x64` e `v1.0.1-win-arm64`.
- Validação: o teste da sandbox cobre o modelo padrão, um modelo salvo com subpasta, a proteção de arquivos existentes e o comportamento para uma URL do YouTube.
