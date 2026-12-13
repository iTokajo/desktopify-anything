#!/bin/sh
# Installs __APP_NAME__ for the current user (no root needed).
set -e
cd "$(dirname "$0")"
mkdir -p "$HOME/.local/bin" "$HOME/.local/share/applications" "$HOME/.local/share/icons/hicolor/256x256/apps"
install -m 755 __CRATE__ "$HOME/.local/bin/__CRATE__"
install -m 644 __CRATE__.png "$HOME/.local/share/icons/hicolor/256x256/apps/__CRATE__.png"
sed "s|^Exec=.*|Exec=$HOME/.local/bin/__CRATE__|" __CRATE__.desktop > "$HOME/.local/share/applications/__CRATE__.desktop"
command -v update-desktop-database >/dev/null && update-desktop-database "$HOME/.local/share/applications" || true
echo "Installed. Find \"__APP_NAME__\" in your app menu."
