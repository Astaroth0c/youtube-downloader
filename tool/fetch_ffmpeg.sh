#!/usr/bin/env bash
# Baixa binários do FFmpeg para desktop a partir das releases do BtbN
# (FFmpeg-Builds no GitHub) e os coloca em assets/ffmpeg/<plataforma>/.
# No Android a conversão usa FFmpegKit (dependência Gradle), então nenhum
# binário é necessário.
#
# Uso: bash tool/fetch_ffmpeg.sh [linux|windows|all]  (padrão: all)
set -euo pipefail

PLATFORM="${1:-all}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEST="$ROOT/assets/ffmpeg"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

PYTHON="$(command -v python3 || command -v python)"
RELEASE_JSON="$WORK/release.json"

fetch_release_metadata() {
  if curl -sL --fail --retry 3 \
      https://api.github.com/repos/BtbN/FFmpeg-Builds/releases/latest \
      -o "$RELEASE_JSON" 2>/dev/null; then
    return 0
  fi
  if command -v gh >/dev/null 2>&1; then
    echo "==> API via curl indisponível, usando gh api" >&2
    gh api repos/BtbN/FFmpeg-Builds/releases/latest > "$RELEASE_JSON"
    return 0
  fi
  echo "Falha ao consultar a release do BtbN (curl e gh indisponíveis)" >&2
  return 1
}

release_asset_url() {
  # $1 = trecho do nome do asset (ex.: linux64-gpl, win64-gpl)
  # $2 = extensão do asset (ex.: .tar.xz, .zip)
  fetch_release_metadata
  "$PYTHON" - "$RELEASE_JSON" "$1" "$2" <<'PY'
import json, sys
path, needle, ext = sys.argv[1], sys.argv[2], sys.argv[3]
with open(path) as f:
    data = json.load(f)
assets = [
    a for a in data.get('assets', [])
    if a['name'].startswith('ffmpeg-n')
    and needle in a['name']
    and 'shared' not in a['name']
    and a['name'].endswith(ext)
]
if not assets:
    sys.exit('Asset não encontrado: %s%s' % (needle, ext))
print(assets[0]['browser_download_url'])
PY
}

fetch_linux() {
  echo "==> Linux x64 (BtbN FFmpeg-Builds)"
  mkdir -p "$DEST/linux"
  URL="$(release_asset_url linux64-gpl .tar.xz)"
  curl -sL --fail --retry 3 -o "$WORK/ffmpeg-linux.tar.xz" "$URL"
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
  echo "==> Windows x64 (BtbN FFmpeg-Builds)"
  mkdir -p "$DEST/windows"
  URL="$(release_asset_url win64-gpl .zip)"
  curl -sL --fail --retry 3 -o "$WORK/ffmpeg-windows.zip" "$URL"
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
  "$DEST/windows/ffmpeg.exe" -version | head -1
}

case "$PLATFORM" in
  linux) fetch_linux ;;
  windows) fetch_windows ;;
  all) fetch_linux; fetch_windows ;;
  *) echo "Plataforma inválida: $PLATFORM (use linux|windows|all)"; exit 1 ;;
esac

echo "==> OK"
find "$DEST" -type f -name 'ffmpeg*' -exec ls -lh {} \;
