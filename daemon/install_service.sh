#!/bin/zsh
# Instalacja Jarvis backend service jako launchd LaunchAgent.
# Uruchom RAZ: bash ~/jarvis-daemon/install_service.sh
# UWAGA: katalog musi być POZA iCloud Drive (~/Desktop jest iCloud-managed
# i fileprovider ewakuuje pliki venv → ImportError w runtime).
set -euo pipefail

JARVIS_DIR="$HOME/jarvis-daemon"
TEMPLATE="$JARVIS_DIR/com.jarvis.server.plist"
LAUNCH_AGENT="$HOME/Library/LaunchAgents/com.jarvis.server.plist"
PYTHON="$JARVIS_DIR/.venv/bin/python3"
SERVER="$JARVIS_DIR/jarvis_server.py"

mkdir -p "$HOME/Library/LaunchAgents" "$HOME/.jarvis"

# Sprawdź że pliki istnieją
[[ -f "$PYTHON" ]] || { echo "❌ brak $PYTHON — odbuduj venv"; exit 1; }
[[ -f "$SERVER" ]] || { echo "❌ brak $SERVER"; exit 1; }
[[ -f "$TEMPLATE" ]] || { echo "❌ brak $TEMPLATE"; exit 1; }

# API key z ~/.zshrc
KEY=$(zsh -c 'source ~/.zshrc 2>/dev/null; printf "%s" "$GOOGLE_API_KEY"')
if [[ -z "$KEY" ]]; then
    echo "❌ brak GOOGLE_API_KEY w ~/.zshrc"
    echo "   Dodaj: export GOOGLE_API_KEY='twój-klucz' do ~/.zshrc i zrób source"
    exit 1
fi

# Wygeneruj plist z prawidłowymi ścieżkami
sed \
    -e "s|__PYTHON__|$PYTHON|g" \
    -e "s|__SERVER__|$SERVER|g" \
    -e "s|__JARVIS_DIR__|$JARVIS_DIR|g" \
    -e "s|__HOME__|$HOME|g" \
    -e "s|__API_KEY__|$KEY|g" \
    "$TEMPLATE" > "$LAUNCH_AGENT"

# Załaduj — najpierw unload na wypadek wcześniejszej wersji
launchctl unload "$LAUNCH_AGENT" 2>/dev/null || true
launchctl load -w "$LAUNCH_AGENT"

# Czekaj aż serwer się obudzi (do 10s)
echo "⏳ Czekam na start serwera..."
for i in {1..10}; do
    if curl -s -o /dev/null -w "%{http_code}" http://127.0.0.1:8765/health 2>/dev/null | grep -q "200"; then
        echo ""
        echo "✓ Jarvis backend działa na http://127.0.0.1:8765"
        echo "✓ Autostart przy logowaniu włączony"
        echo ""
        curl -s http://127.0.0.1:8765/health | python3 -m json.tool
        echo ""
        echo "Test:    curl -s -X POST http://127.0.0.1:8765/chat -H 'Content-Type: application/json' -d '{\"message\":\"hej\"}'"
        echo "Klient:  $PYTHON $JARVIS_DIR/jarvis_cli.py"
        echo "Logi:    tail -f ~/.jarvis/server.log"
        echo "Stop:    launchctl unload ~/Library/LaunchAgents/com.jarvis.server.plist"
        exit 0
    fi
    sleep 1
done

echo "⚠ Serwer nie odpowiada po 10s. Sprawdź logi:"
echo "   tail ~/.jarvis/server.err.log"
exit 1
