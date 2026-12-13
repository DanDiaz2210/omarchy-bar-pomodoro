#!/usr/bin/env bash
set -euo pipefail

DEST_DIR="$HOME/.config/omarchy/bar/modules"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

mkdir -p "$DEST_DIR"
cp "$SCRIPT_DIR/pomodoro.qml" "$DEST_DIR/pomodoro.qml"
echo "✓ Copiado pomodoro.qml en $DEST_DIR/pomodoro.qml"

if ! command -v notify-send >/dev/null 2>&1; then
  echo "! Aviso: 'notify-send' no está instalado. Instálalo con: sudo pacman -S --needed libnotify"
fi

cat <<'EOF'

Siguiente paso:
1. Agrega el módulo en ~/.config/omarchy/shell.json dentro de bar.layout.right:

   {
     "id": "pomodoro",
     "type": "qml"
   }

2. Recarga la barra ejecutando:

   omarchy-restart-shell
EOF
