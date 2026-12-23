# FFmpeg binaries

Binários do FFmpeg são baixados por `tool/fetch_ffmpeg.sh` e **não** são
versionados (ver `.gitignore`). Eles **não** são embarcados como assets do
Flutter: nos pacotes de release são copiados para **ao lado do executável**
(`usr/bin/ffmpeg` no AppImage e `{app}\ffmpeg.exe` no instalador Windows).

Estrutura esperada após `bash tool/fetch_ffmpeg.sh`:

```
assets/ffmpeg/
  linux/ffmpeg        # Linux x64 (FFmpeg-Builds)
  windows/ffmpeg.exe  # Windows x64 (FFmpeg-Builds)
```

No **Android** a conversão usa o plugin `ffmpeg_kit_flutter_new` (libs
nativas via Gradle), então nenhum binário é necessário.

O app procura o FFmpeg nesta ordem: variável `YD_FFMPEG_PATH`, arquivo ao
lado do executável, `assets/ffmpeg/<plataforma>/` (desenvolvimento) e,
por último, asset embarcado.
