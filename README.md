# YouTube Downloader

Aplicação multi-plataforma (Windows, Linux e Android) para baixar vídeos, playlists e canais do YouTube, com conversão de formato.

Base de código única em **Flutter/Dart**.

## Funcionalidades

- Download de vídeo avulso, playlist ou canal a partir de URL
- Qualidade até 1080p + melhor áudio disponível
- Formatos de saída: vídeo **MP4, MKV, WebM**; áudio **MP3, M4A**
- Modo "somente áudio"
- **Legendas**: download de legendas do YouTube — embutidas no vídeo
  **MP4/MKV** ou salvas como `.vtt` lateral em WebM
- **Tagging automático**: metadados (título, artista, álbum, gênero) gravados
  via FFmpeg a partir do título do vídeo
- Fila de downloads com progresso, cancelamento e **retry** de itens falhos
- **Temas** claro/escuro/sistema e interface em Português (BR) e English
- **Abrir pasta de destino** ao concluir (desktop)
- Downloads em primeiro plano

## Plataformas

- **Android**: APK nativo (arm64), Android 10+ (minSdk 29). Salvamento em
  `Movies/YoutubeDownloader` ou `Music/YoutubeDownloader` via MediaStore,
  sem permissão especial. Conversão via plugin **ffmpeg_kit_flutter_new**
  (FFmpeg 9.1 full GPL, libs nativas pré-compiladas).
- **Windows**: executável + instalador Inno Setup (`tool/installer.iss`).
- **Linux**: AppImage (`tool/package_appimage.sh`).

## Estrutura

- `lib/data` — extração YouTube (`youtube_explode_dart`), download HTTP,
  conversão (FFmpeg) e storage (settings, salvamento)
- `third_party/youtube_explode_dart` — cópia vendorizada da biblioteca com
  um patch que ignora streams com URL inválida/vazia (corrige erro
  `No host specified in URI` no download)
- `lib/domain` — modelos, roteador de URLs, fila de downloads e interfaces
  de serviço
- `lib/presentation` — telas (Download, Fila, Configurações) e i18n PT/EN

## Desenvolvimento

```bash
flutter pub get
bash tool/fetch_ffmpeg.sh     # baixa FFmpeg para desktop (linux/windows)
bash tool/fetch_deno.sh       # opcional: Deno local para desenvolvimento offline
flutter run                   # desktop ou Android conectado
```

No desktop, o **Deno é baixado sob demanda** pelo app no primeiro uso
(zip oficial, cacheado no diretório temporário), para decifrar os
challenges JS do YouTube sem aumentar o instalador.

No desktop, o FFmpeg é usado de `assets/ffmpeg/<plataforma>/` em
desenvolvimento e é copiado **ao lado do executável** nos pacotes de
release (AppImage e instalador Windows). Você também pode definir a
variável de ambiente `YD_FFMPEG_PATH` para apontar um binário externe.

Testes e análise:

```bash
flutter analyze
flutter test                  # inclui testes de conversão FFmpeg reais (Linux)
```

## Build de releases

O GitHub Actions (`.github/workflows/build.yml`) roda testes e gera:

- APK Android (runner Linux)
- AppImage Linux (runner Linux)
- Instalador Windows via Inno Setup (runner Windows)

Push de uma tag `v*` publica os artefatos em uma release do GitHub.

## Limitações conhecidas

- No **desktop**, o Deno é baixado automaticamente sob demanda (requer
  internet no primeiro uso); sem ele, alguns vídeos podem falhar ao
  decifrar streams. No **Android** não há Deno, então a extração pode ser
  limitada em alguns vídeos.
- Downloads ocorrem apenas com o app em primeiro plano.
- Legendas em WebM são salvas como `.vtt` lateral (WebM não suporta stream
  de legendas); em MP4/MKV elas são embutidas no vídeo.
- Subset de playlist, filtros por duração e downloads em segundo plano
  ficam para versões futuras.
