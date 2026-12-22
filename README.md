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

- **Android**: APK nativo (arm64)
- **Windows**: executável + instalador
- **Linux**: AppImage

## Estrutura

- `lib/data` — extração YouTube, download, conversão (FFmpeg) e storage
- `lib/domain` — gerenciador de downloads (fila, progresso)
- `lib/presentation` — telas e widgets

## Desenvolvimento

```bash
flutter pub get
flutter run          # desktop (Windows/Linux) ou Android
```
