#!/usr/bin/env bash
# Baixa o Deno (usado pelo youtube_explode_dart para decifrar desafios JS
# do YouTube no desktop) para assets/deno/<plataforma>/. Nos pacotes de
# release é copiado para ao lado do executável, assim como o FFmpeg.
# No Android não há Deno; a extração fica limitada nesses dispositivos.
#
# Uso: bash tool/fetch_deno.sh [linux|windows|all]  (padrão: all)
set -euo pipefail

PLATFORM="${1:-all}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEST="$ROOT/assets/deno"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

PYTHON="$(command -v python3 || command -v python)"
VERSION="v2.9.10"
BASE="https://github.com/denoland/deno/releases/download/$VERSION"
LINUX_ASSET="deno-x86_64-unknown-linux-gnu.zip"
WINDOWS_ASSET="deno-x86_64-pc-windows-msvc.zip"

extract_deno() {
  # $1 = zip baixado, $2 = destino, $3 = nome do binário no zip
  "$PYTHON" - "$1" "$2" "$3" <<'PY'
import sys, zipfile
archive, target, binary = sys.argv[1], sys.argv[2], sys.argv[3]
with open(archive, 'rb') as f:
    if f.read(2) != b'PK':
        sys.exit('Download inválido: arquivo não é um zip')
with zipfile.ZipFile(archive) as z:
    names = z.namelist()
    name = next((n for n in names if n == binary or n.endswith('/' + binary)), None)
    if name is None:
        sys.exit('Binário %s não encontrado no zip' % binary)
    with z.open(name) as src, open(target, 'wb') as dst:
        dst.write(src.read())
PY
}

fetch_linux() {
  echo "==> Linux x64 (Deno $VERSION)"
  mkdir -p "$DEST/linux"
  curl -sL --fail --retry 3 -o "$WORK/deno-linux.zip" "$BASE/$LINUX_ASSET"
  extract_deno "$WORK/deno-linux.zip" "$DEST/linux/deno" "deno"
  chmod +x "$DEST/linux/deno"
  "$DEST/linux/deno" --version | head -1
}

fetch_windows() {
  echo "==> Windows x64 (Deno $VERSION)"
  mkdir -p "$DEST/windows"
  curl -sL --fail --retry 3 -o "$WORK/deno-windows.zip" "$BASE/$WINDOWS_ASSET"
  extract_deno "$WORK/deno-windows.zip" "$DEST/windows/deno.exe" "deno.exe"
  case "$OSTYPE" in
    msys*|cygwin*|win*) "$DEST/windows/deno.exe" --version | head -1 ;;
  esac
}

case "$PLATFORM" in
  linux) fetch_linux ;;
  windows) fetch_windows ;;
  all) fetch_linux; fetch_windows ;;
  *) echo "Plataforma inválida: $PLATFORM (use linux|windows|all)"; exit 1 ;;
esac

echo "==> OK"
find "$DEST" -type f -name 'deno*' -exec ls -lh {} \;
