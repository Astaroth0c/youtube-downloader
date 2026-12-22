# FFmpeg binaries

Binários estáticos do FFmpeg são baixados por `tool/fetch_ffmpeg.sh` e **não**
são versionados (ver `.gitignore`).

Estrutura esperada:

```
assets/ffmpeg/
  linux/ffmpeg        # Linux x64 (estático, johnvansickle)
  windows/ffmpeg.exe  # Windows x64 (estático, BtbN FFmpeg-Builds)
```

No **Android** a conversão usa FFmpegKit via Gradle (sem binário em assets);
os binários de desktop são excluídos do APK pelo `build.gradle.kts`.

Execução local:

```bash
bash tool/fetch_ffmpeg.sh
```
