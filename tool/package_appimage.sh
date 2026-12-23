#!/usr/bin/env bash
# Empacota o build Linux do Flutter como AppImage usando linuxdeploy.
# Pré-requisito: flutter build linux --release já executado.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUNDLE="$ROOT/build/linux/x64/release/bundle"
DIST="$ROOT/dist"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

test -d "$BUNDLE" || { echo "Bundle não encontrado: $BUNDLE"; exit 1; }

APP="$WORK/AppDir"
mkdir -p "$APP/usr/bin" "$DIST"

# Replica o bundle inteiro preservando a estrutura relativa (executável,
# lib/ e assets), pois o layout muda entre versões do Flutter.
cp -r "$BUNDLE/." "$APP/usr/bin/"

# FFmpeg vai ao lado do executável (não é embarcado como asset Flutter).
if [ -f "$ROOT/assets/ffmpeg/linux/ffmpeg" ]; then
  cp "$ROOT/assets/ffmpeg/linux/ffmpeg" "$APP/usr/bin/ffmpeg"
  chmod +x "$APP/usr/bin/ffmpeg"
fi

if [ -f "$ROOT/assets/deno/linux/deno" ]; then
  cp "$ROOT/assets/deno/linux/deno" "$APP/usr/bin/deno"
  chmod +x "$APP/usr/bin/deno"
fi

cat > "$APP/youtube_downloader.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=YouTube Downloader
Exec=youtube_downloader
Icon=youtube_downloader
Categories=AudioVideo;
EOF

cp "$ROOT/android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png" \
  "$APP/youtube_downloader.png"

cat > "$APP/AppRun" <<'EOF'
#!/bin/sh
HERE="$(dirname "$(readlink -f "$0")")"
exec "$HERE/usr/bin/youtube_downloader" "$@"
EOF
chmod +x "$APP/AppRun"

curl -sL --fail -o "$WORK/linuxdeploy.AppImage" \
  https://github.com/linuxdeploy/linuxdeploy/releases/download/continuous/linuxdeploy-x86_64.AppImage
chmod +x "$WORK/linuxdeploy.AppImage"

cd "$WORK"
APPIMAGE_EXTRACT_AND_RUN=1 "$WORK/linuxdeploy.AppImage" \
  --appdir "$APP" --output appimage

find . -maxdepth 1 -name '*.AppImage' ! -name 'linuxdeploy.AppImage' \
  -exec mv -t "$DIST" {} +
echo "==> AppImage gerado em $DIST"
