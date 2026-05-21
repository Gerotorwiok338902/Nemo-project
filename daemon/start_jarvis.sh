#!/bin/bash
# Wymaga GOOGLE_API_KEY w środowisku (np. w ~/.zshrc: export GOOGLE_API_KEY='...').
# NIGDY nie wpisuj klucza bezpośrednio do tego pliku.
if [ -z "${GOOGLE_API_KEY:-}" ]; then
    echo "❌ Brak zmiennej GOOGLE_API_KEY. Dodaj do ~/.zshrc:"
    echo "   export GOOGLE_API_KEY='twój-klucz'"
    exit 1
fi

JARVIS_DIR="${JARVIS_DIR:-$HOME/jarvis-daemon}"
source "$JARVIS_DIR/.venv/bin/activate"
python3 "$JARVIS_DIR/jarvis_server.py"
