#!/usr/bin/env bash
# Удаление ASCII Music из домашнего профиля. Конфиг и кэш не трогаются.
set -euo pipefail

BIN_DIR="${XDG_BIN_HOME:-$HOME/.local/bin}"
DATA_DIR="${XDG_DATA_HOME:-$HOME/.local/share}"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
PLASMOID_NAME="org.kde.ascii.music"
PLASMOID_DIR="$DATA_DIR/plasma/plasmoids/$PLASMOID_NAME"

if command -v systemctl >/dev/null 2>&1; then
  systemctl --user disable --now ascii-music.service >/dev/null 2>&1 || true
fi

rm -f "$BIN_DIR/ascii-music"
rm -f "$DATA_DIR/applications/ascii-music.desktop"
rm -f "$DATA_DIR/icons/hicolor/scalable/apps/ascii-music.svg"
rm -f "$CONFIG_HOME/systemd/user/ascii-music.service"

if command -v kpackagetool6 >/dev/null 2>&1; then
  kpackagetool6 --type Plasma/Applet --remove "$PLASMOID_NAME" >/dev/null 2>&1 || rm -rf "$PLASMOID_DIR"
else
  rm -rf "$PLASMOID_DIR"
fi

command -v systemctl >/dev/null 2>&1 && systemctl --user daemon-reload >/dev/null 2>&1 || true
command -v update-desktop-database >/dev/null 2>&1 && update-desktop-database "$DATA_DIR/applications" >/dev/null 2>&1 || true

echo "ASCII Music удалён."
echo "Конфиг (~/.config/ascii-music) и кэш (~/.cache/ascii-music) сохранены;"
echo "удалите их вручную, если они больше не нужны."
