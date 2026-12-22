#!/usr/bin/env bash
# Gera o instalador Windows (Inno Setup) a partir do build do Flutter.
# Pré-requisitos: flutter build windows --release e Inno Setup (iscc) instalado.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

if command -v iscc >/dev/null 2>&1; then
  ISCC="iscc"
elif [ -x "/c/Program Files (x86)/Inno Setup 6/ISCC.exe" ]; then
  ISCC="/c/Program Files (x86)/Inno Setup 6/ISCC.exe"
else
  echo "Inno Setup (iscc) não encontrado. Instale com: choco install innosetup -y"
  exit 1
fi

"$ISCC" tools/installer.iss
echo "==> Instalador gerado em $ROOT/dist"
