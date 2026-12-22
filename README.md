# YouTube Downloader

Aplicação multi-plataforma (Windows, Linux e Android) para baixar vídeos, playlists e canais do YouTube, com conversão de formato.

Base de código única em **Flutter/Dart**.

## Funcionalidades (v1)

- Download de vídeo avulso, playlist ou canal a partir de URL
- Qualidade até 1080p + melhor áudio disponível
- Formatos de saída: vídeo **MP4, MKV, WebM**; áudio **MP3, M4A**
- Modo "somente áudio"
- Fila de downloads com progresso e cancelamento
- Downloads em primeiro plano
- Interface em Português (BR) e English

## Plataformas

- **Android**: APK nativo (arm64), Android 10+ (minSdk 29). Salvamento em
  `Movies/YoutubeDownloader` ou `Music/YoutubeDownloader` via MediaStore,
  sem permissão especial. Conversão via **FFmpegKit** (dependência Gradle).
- **Windows**: executável + instalador Inno Setup (`tool/installer.iss`).
- **Linux**: AppImage (`tool/package_appimage.sh`).

## Estrutura

- `lib/data` — extração YouTube (`youtube_explode_dart`), download HTTP,
  conversão (FFmpeg) e storage (settings, salvamento)
- `lib/domain` — modelos, roteador de URLs, fila de downloads e interfaces
  de serviço
- `lib/presentation` — telas (Download, Fila, Configurações) e i18n PT/EN

## Desenvolvimento

```bash
flutter pub get
bash tool/fetch_ffmpeg.sh     # baixa FFmpeg estático para desktop (linux/windows)
flutter run                   # desktop ou Android conectado
```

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

## Limitações conhecida da v1

- A extração YouTube (`youtube_explode_dart`) decifra desafios JavaScript do
  YouTube usando **Deno** quando o executável `deno` está no PATH (desktop).
  Sem Deno, alguns vídeos podem falhar ao resolver streams.
- Downloads ocorrem apenas com o app em primeiro plano.
- Legendas, tagging automático, subset de playlist, filtros e downloads em
  segundo plano ficam para versões futuras.
