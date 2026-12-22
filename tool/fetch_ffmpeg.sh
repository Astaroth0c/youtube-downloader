#!/usr/bin/env bash
# Baixa binários estáticos do FFmpeg para desktop e os coloca em
# assets/ffmpeg/<plataforma>/. No Android a conversão usa FFmpegKit
# (dependência Gradle), então nenhum binário é necessário.
#
# Uso: bash tool/fetch_ffmpeg.sh [linux|windows|all]  (padrão: all)
set -euo pipefail

PLATFORM="${1:-all}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEST="$ROOT/assets/ffmpeg"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

PYTHON="$(command -v python3 || command -v python)"

fetch_linux() {
  echo "==> Linux x64 (johnvansickle static)"
  mkdir -p "$DEST/linux"
  curl -sL --fail -o "$WORK/ffmpeg-linux.tar.xz" \
    https://johnvansickle.com/ffmpeg/releases/ffmpeg-release-amd64-static.tar.xz
  "$PYTHON" - "$WORK/ffmpeg-linux.tar.xz" "$WORK" <<'PY'
import sys, tarfile
archive, dest = sys.argv[1], sys.argv[2]
with tarfile.open(archive, 'r:xz') as t:
    t.extractall(dest, filter='data')
PY
  LINUX_DIR="$(find "$WORK" -maxdepth 1 -type d -name 'ffmpeg-*-static' | head -1)"
  cp "$LINUX_DIR/ffmpeg" "$DEST/linux/ffmpeg"
  chmod +x "$DEST/linux/ffmpeg"
}

fetch_windows() {
  echo "==> Windows x64 (BtbN FFmpeg-Builds)"
  mkdir -p "$DEST/windows"
  URL="$(curl -sL --fail https://api.github.com/repos/BtbN/FFmpeg-Builds/releases/latest \
    | "$PYTHON" -c "import json,sys; d=json.load(sys.stdin); print(next(a['browser_download_url'] for a in d['assets'] if a['name'].endswith('win64-gpl.zip')))")"
  curl -sL --fail -o "$WORK/ffmpeg-windows.zip" "$URL"
  "$PYTHON" - "$WORK/ffmpeg-windows.zip" "$DEST/windows/ffmpeg.exe" <<'PY'
import sys, zipfile
archive, target = sys.argv[1], sys.argv[2]
with zipfile.ZipFile(archive) as z:
    name = next(n for n in z.namelist() if n.endswith('/bin/ffmpeg.exe'))
    with z.open(name) as src, open(target, 'wb') as dst:
        dst.write(src.read())
PY
}

case "$PLATFORM" in
  linux) fetch_linux ;;
  windows) fetch_windows ;;
  all) fetch_linux; fetch_windows ;;
  *) echo "Plataforma inválida: $PLATFORM (use linux|windows|all)"; exit 1 ;;
esac

echo "==> OK"
find "$DEST" -type f -name 'ffmpeg*' -exec ls -lh {} \;
