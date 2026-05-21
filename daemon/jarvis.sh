#!/bin/zsh
# Launcher Jarvisa — uruchamia REPL w nowym oknie iTerm2 lub Terminal
# Podpięcie hotkeya: w Hammerspoon, Karabiner, lub Raycast wskaż ten plik.

JARVIS_DIR="${0:A:h}"
VENV="$JARVIS_DIR/.venv"

# Aktywuj venv jeśli istnieje
if [[ -d "$VENV" ]]; then
  source "$VENV/bin/activate"
fi

# Wczytaj API key z ~/.zshrc (jeśli ustawiony tam)
[[ -f "$HOME/.zshrc" ]] && source "$HOME/.zshrc" 2>/dev/null

# Uruchom w nowym oknie terminala
if [[ "$1" == "--inline" ]]; then
  exec python3 "$JARVIS_DIR/jarvis.py"
else
  osascript <<EOF
tell application "Terminal"
  activate
  do script "cd '$JARVIS_DIR' && '$JARVIS_DIR/jarvis.sh' --inline"
end tell
EOF
fi
