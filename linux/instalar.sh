#!/bin/sh
# Instala o Frames só para o usuário atual e o põe no menu de aplicativos.
# Uso, dentro da pasta extraída: ./instalar.sh
set -eu
aqui=$(cd "$(dirname "$0")" && pwd)
dados="${XDG_DATA_HOME:-$HOME/.local/share}"
destino="$dados/frames-app"
mkdir -p "$destino" "$dados/applications" "$dados/icons/hicolor/256x256/apps"
cp -r "$aqui/." "$destino/"
cp "$destino/data/flutter_assets/assets/icone/marca.png" "$dados/icons/hicolor/256x256/apps/frames.png"
sed "s|@PASTA@/frames|\"$destino/frames\"|" "$destino/frames.desktop" > "$dados/applications/frames.desktop"
command -v update-desktop-database >/dev/null && update-desktop-database "$dados/applications" || true
echo "Frames instalado. Procure por Frames no menu."

# CBR, CB7 e RAR são abertos pelo bsdtar, que muitas distribuições não trazem.
command -v bsdtar >/dev/null || echo "Para abrir CBR, CB7 e RAR, instale o pacote libarchive-tools (ou libarchive)."
