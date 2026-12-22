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
mkdir -p "$APP/usr/bin" "$APP/usr/lib" "$DIST"

cp "$BUNDLE/youtube_downloader" "$APP/usr/bin/"
cp -r "$BUNDLE/flutter_assets" "$APP/usr/bin/"
cp "$BUNDLE"/lib/* "$APP/usr/lib/"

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

curl -sL --fail -o "$WORK/linuxdeploy.AppImage" \
  https://github.com/linuxdeploy/linuxdeploy/releases/download/continuous/linuxdeploy-x86_64.AppImage
chmod +x "$WORK/linuxdeploy.AppImage"

cd "$WORK"
APPIMAGE_EXTRACT_AND_RUN=1 "$WORK/linuxdeploy.AppImage" \
  --appdir "$APP" --output appimage

mv ./*.AppImage "$DIST/"
echo "==> AppImage gerado em $DIST"
