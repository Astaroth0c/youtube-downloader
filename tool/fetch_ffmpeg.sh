#!/usr/bin/env bash
# Baixa binários do FFmpeg para desktop a partir de assets pinados e
# imutáveis das releases do FFmpeg-Builds no GitHub, e os coloca em
# assets/ffmpeg/<plataforma>/. Sem chamadas à API do GitHub (evita rate
# limit de runners de CI).
# No Android a conversão usa FFmpegKit (dependência Gradle), então nenhum
# binário é necessário.
#
# Para atualizar o FFmpeg, troque TAG/ASSETS abaixo por assets de uma tag
# autobuild mais recente (mesma tag para linux e windows).
#
# Uso: bash tool/fetch_ffmpeg.sh [linux|windows|all]  (padrão: all)
set -euo pipefail

PLATFORM="${1:-all}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEST="$ROOT/assets/ffmpeg"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

PYTHON="$(command -v python3 || command -v python)"

TAG="autobuild-2026-12-22-12-44"
BASE="https://github.com/FFmpeg-Builds/FFmpeg-Builds/releases/download/$TAG"
LINUX_ASSET="ffmpeg-n8.1.4-43-gfc652537fd-linux64-gpl-8.1.tar.xz"
WINDOWS_ASSET="ffmpeg-n8.1.4-43-gfc652537fd-win64-gpl-8.1.zip"

fetch_linux() {
  echo "==> Linux x64 (FFmpeg $LINUX_ASSET)"
  mkdir -p "$DEST/linux"
  curl -sL --fail --retry 3 -o "$WORK/ffmpeg-linux.tar.xz" "$BASE/$LINUX_ASSET"
  "$PYTHON" - "$WORK/ffmpeg-linux.tar.xz" <<'PY'
import sys
path = sys.argv[1]
with open(path, 'rb') as f:
    magic = f.read(6)
if magic != b'\xfd7zXZ\x00':
    sys.exit('Download inválido: arquivo não é um archive xz (magic=%r)' % magic)
PY
  "$PYTHON" - "$WORK/ffmpeg-linux.tar.xz" "$WORK" <<'PY'
import sys, tarfile
archive, dest = sys.argv[1], sys.argv[2]
with tarfile.open(archive, 'r:xz') as t:
    t.extractall(dest, filter='data')
PY
  FF="$(find "$WORK" -type f -path '*/bin/ffmpeg' | head -1)"
  test -n "$FF" || { echo "ffmpeg não encontrado no archive"; exit 1; }
  cp "$FF" "$DEST/linux/ffmpeg"
  chmod +x "$DEST/linux/ffmpeg"
  "$DEST/linux/ffmpeg" -version | head -1
}

fetch_windows() {
  echo "==> Windows x64 (FFmpeg $WINDOWS_ASSET)"
  mkdir -p "$DEST/windows"
  curl -sL --fail --retry 3 -o "$WORK/ffmpeg-windows.zip" "$BASE/$WINDOWS_ASSET"
  "$PYTHON" - "$WORK/ffmpeg-windows.zip" "$DEST/windows/ffmpeg.exe" <<'PY'
import sys, zipfile
archive, target = sys.argv[1], sys.argv[2]
with open(archive, 'rb') as f:
    if f.read(2) != b'PK':
        sys.exit('Download inválido: arquivo não é um zip')
with zipfile.ZipFile(archive) as z:
    name = next(n for n in z.namelist() if n.endswith('/bin/ffmpeg.exe'))
    with z.open(name) as src, open(target, 'wb') as dst:
        dst.write(src.read())
PY
  case "$OSTYPE" in
    msys*|cygwin*|win*) "$DEST/windows/ffmpeg.exe" -version | head -1 ;;
  esac
}

case "$PLATFORM" in
  linux) fetch_linux ;;
  windows) fetch_windows ;;
  all) fetch_linux; fetch_windows ;;
  *) echo "Plataforma inválida: $PLATFORM (use linux|windows|all)"; exit 1 ;;
esac

echo "==> OK"
find "$DEST" -type f -name 'ffmpeg*' -exec ls -lh {} \;
