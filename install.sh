#!/usr/bin/env bash
# Установка ASCII Music в домашний профиль пользователя (без root).
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN_DIR="${XDG_BIN_HOME:-$HOME/.local/bin}"
DATA_DIR="${XDG_DATA_HOME:-$HOME/.local/share}"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
APP_DIR="$DATA_DIR/applications"
ICON_DIR="$DATA_DIR/icons/hicolor/scalable/apps"
PLASMOID_NAME="org.kde.ascii.music"
PLASMOID_DIR="$DATA_DIR/plasma/plasmoids/$PLASMOID_NAME"
UNIT_DIR="$CONFIG_HOME/systemd/user"
ENABLE_SERVICE=0
INSTALL_PLASMOID=1
INSTALL_SERVICE=1

for arg in "$@"; do
  case "$arg" in
    --enable-service) ENABLE_SERVICE=1 ;;
    --no-plasmoid) INSTALL_PLASMOID=0 ;;
    --no-service) INSTALL_SERVICE=0 ;;
    -h|--help)
      echo "Использование: ./install.sh [--enable-service] [--no-plasmoid] [--no-service]"
      echo "  --enable-service  включить и запустить пользовательский systemd-сервис"
      echo "  --no-plasmoid     не устанавливать Plasma-виджет"
      echo "  --no-service      не создавать systemd-юнит"
      exit 0 ;;
    *) echo "Неизвестный аргумент: $arg" >&2; exit 2 ;;
  esac
done

echo "→ Установка ASCII Music в $BIN_DIR"
install -d "$BIN_DIR"
install -m 0755 "$REPO_DIR/ascii-music" "$BIN_DIR/ascii-music"

echo "→ Ярлык в меню приложений и иконка"
install -d "$APP_DIR" "$ICON_DIR"
python3 - "$REPO_DIR" "$BIN_DIR/ascii-music" "$APP_DIR/ascii-music.desktop" <<'PY'
import sys
repo, exe, out = sys.argv[1:4]
tpl = open(repo + "/packaging/ascii-music.desktop.in").read()
open(out, "w").write(tpl.replace("@EXEC@", exe))
PY
install -m 0644 "$REPO_DIR/packaging/ascii-music.svg" "$ICON_DIR/ascii-music.svg"
command -v update-desktop-database >/dev/null 2>&1 && update-desktop-database "$APP_DIR" >/dev/null 2>&1 || true
command -v gtk-update-icon-cache >/dev/null 2>&1 && gtk-update-icon-cache -q "$DATA_DIR/icons/hicolor" >/dev/null 2>&1 || true

if [ "$INSTALL_PLASMOID" = 1 ]; then
  echo "→ Plasma-виджет $PLASMOID_NAME"
  if command -v kpackagetool6 >/dev/null 2>&1; then
    kpackagetool6 --type Plasma/Applet --upgrade "$REPO_DIR/plasmoid/$PLASMOID_NAME" >/dev/null 2>&1 || \
      kpackagetool6 --type Plasma/Applet --install "$REPO_DIR/plasmoid/$PLASMOID_NAME" >/dev/null 2>&1 || {
        echo "  kpackagetool6 не смог установить виджет, копирую вручную"
        rm -rf "$PLASMOID_DIR"; install -d "$DATA_DIR/plasma/plasmoids"
        cp -r "$REPO_DIR/plasmoid/$PLASMOID_NAME" "$PLASMOID_DIR"
      }
  else
    rm -rf "$PLASMOID_DIR"; install -d "$DATA_DIR/plasma/plasmoids"
    cp -r "$REPO_DIR/plasmoid/$PLASMOID_NAME" "$PLASMOID_DIR"
  fi
fi

if [ "$INSTALL_SERVICE" = 1 ]; then
  echo "→ Пользовательский systemd-юнит"
  install -d "$UNIT_DIR"
  python3 - "$REPO_DIR" "$BIN_DIR/ascii-music" "$UNIT_DIR/ascii-music.service" <<'PY'
import os, sys
repo, exe, out = sys.argv[1:4]
tpl = open(repo + "/packaging/ascii-music.service.in").read()
uid = os.getuid()
vals = {
    "@EXEC@": exe,
    "@HOME@": os.path.expanduser("~"),
    "@XDG_RUNTIME_DIR@": os.environ.get("XDG_RUNTIME_DIR") or f"/run/user/{uid}",
    "@DBUS_SESSION_BUS_ADDRESS@": os.environ.get("DBUS_SESSION_BUS_ADDRESS") or f"unix:path=/run/user/{uid}/bus",
    "@DISPLAY@": os.environ.get("DISPLAY", ":0"),
    "@WAYLAND_DISPLAY@": os.environ.get("WAYLAND_DISPLAY", "wayland-0"),
    "@XDG_SESSION_TYPE@": os.environ.get("XDG_SESSION_TYPE", "wayland"),
}
for k, v in vals.items():
    tpl = tpl.replace(k, v)
open(out, "w").write(tpl)
PY
  if command -v systemctl >/dev/null 2>&1; then
    systemctl --user daemon-reload >/dev/null 2>&1 || true
    if [ "$ENABLE_SERVICE" = 1 ]; then
      systemctl --user enable --now ascii-music.service
      echo "  сервис включён и запущен: systemctl --user status ascii-music"
    else
      echo "  чтобы включить автозапуск: systemctl --user enable --now ascii-music.service"
    fi
  fi
fi

echo
echo "Проверка зависимостей:"
python3 - <<'PY'
mods = [("PyQt6", "PyQt6"), ("requests", "requests"), ("gi", "PyGObject"), ("mutagen", "mutagen"), ("dbus", "dbus-python")]
for mod, pkg in mods:
    try:
        __import__(mod)
        print(f"  ✓ {pkg}")
    except Exception:
        print(f"  — {pkg} не найден (установите: pip install --user {pkg} или пакет из репозитория ОС)")
PY
for bin in gst-inspect-1.0 ffmpeg yt-dlp qdbus6 kpackagetool6; do
  if command -v "$bin" >/dev/null 2>&1; then echo "  ✓ $bin"; else echo "  — $bin отсутствует"; fi
done
echo
echo "Готово. Запуск: ascii-music  (или через меню приложений)"
echo "Токен Яндекс Музыки: приложение найдёт его автоматически в ~/.config/YandexMusic,"
echo "либо укажите \"yandex_token\" в ~/.config/ascii-music/config.json или переменную ASCII_MUSIC_TOKEN."
