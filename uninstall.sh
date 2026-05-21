#!/bin/bash
# Nemo — odinstalator. Bez argumentów = pyta o potwierdzenie.
# bash uninstall.sh --keep-config  -> zostawia ~/.nemo/config.json i ~/.jarvis/
# bash uninstall.sh --yes          -> wszystko bez pytania
set -euo pipefail

KEEP_CONFIG=0
ASSUME_YES=0
for arg in "$@"; do
    case "$arg" in
        --keep-config) KEEP_CONFIG=1 ;;
        --yes|-y) ASSUME_YES=1 ;;
    esac
done

B="\033[1m"; G="\033[32m"; Y="\033[33m"; R="\033[31m"; N="\033[0m"

echo -e "${B}Odinstalowywanie Nemo${N}"
echo "  • /Applications/Nemo.app"
echo "  • ~/Library/LaunchAgents/com.jarvis.server.plist"
echo "  • ~/jarvis-daemon/ (backend + venv)"
echo "  • Login Item"
[[ $KEEP_CONFIG -eq 1 ]] && echo "  • [zachowuję] ~/.nemo/ i ~/.jarvis/" || echo "  • ~/.nemo/ i ~/.jarvis/ (config, klucz, pamięć)"

if [[ $ASSUME_YES -eq 0 ]]; then
    read -p "Kontynuować? [t/N] " yn
    [[ "$yn" == "t" || "$yn" == "T" || "$yn" == "y" || "$yn" == "Y" ]] || { echo "Anulowano."; exit 0; }
fi

launchctl bootout "gui/$(id -u)/com.jarvis.server" 2>/dev/null || true
rm -f "$HOME/Library/LaunchAgents/com.jarvis.server.plist"

osascript -e 'tell application "System Events" to delete (every login item whose name is "Nemo" or name is "JarvisApp")' 2>/dev/null || true

osascript -e 'tell application "Nemo" to quit' 2>/dev/null || true
sleep 1
pkill -f "Nemo.app/Contents/MacOS" 2>/dev/null || true

rm -rf "/Applications/Nemo.app"
rm -rf "$HOME/jarvis-daemon"

if [[ $KEEP_CONFIG -eq 0 ]]; then
    rm -rf "$HOME/.nemo" "$HOME/.jarvis"
fi

echo -e "${G}✓ Odinstalowano${N}"
