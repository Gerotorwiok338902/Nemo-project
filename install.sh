#!/bin/bash
# Nemo — instalator dla macOS (Apple Silicon / Intel)
# Użycie z GitHuba:
#   curl -fsSL https://raw.githubusercontent.com/<user>/nemo/main/install.sh | bash
# Albo lokalnie z rozpakowanego repo:
#   bash install.sh

set -euo pipefail

# --- Konfiguracja (możesz zmienić REPO_URL na swojego forka) ----------
REPO_URL="${NEMO_REPO_URL:-https://github.com/Gerotorwiok338902/Nemo-project.git}"
DAEMON_DIR="$HOME/jarvis-daemon"
APP_PATH="/Applications/Nemo.app"
PLIST_PATH="$HOME/Library/LaunchAgents/com.jarvis.server.plist"
TMP_REPO="/tmp/nemo-install-$$"

# --- Kolory ---------------------------------------------------------
B="\033[1m"; G="\033[32m"; Y="\033[33m"; R="\033[31m"; D="\033[2m"; N="\033[0m"
step() { echo -e "\n${B}▸ $*${N}"; }
ok()   { echo -e "  ${G}✓${N} $*"; }
warn() { echo -e "  ${Y}⚠${N} $*"; }
die()  { echo -e "  ${R}✗ $*${N}" >&2; exit 1; }

# --- Pre-flight -----------------------------------------------------
step "Sprawdzam środowisko"

[[ "$(uname)" == "Darwin" ]] || die "To jest instalator macOS. Jesteś na: $(uname)"
ok "macOS $(sw_vers -productVersion)"

# Wybierz najnowszego Pythona ≥ 3.11
PYTHON=""
for v in 3.14 3.13 3.12 3.11; do
    if command -v "python$v" >/dev/null 2>&1; then PYTHON="python$v"; break; fi
done
if [[ -z "$PYTHON" ]]; then
    if command -v brew >/dev/null 2>&1; then
        warn "Brak Pythona ≥ 3.11 — instaluję przez Homebrew"
        brew install python@3.13
        PYTHON="python3.13"
    else
        die "Brak Pythona ≥ 3.11 i Homebrew. Zainstaluj: https://brew.sh — potem uruchom ponownie."
    fi
fi
ok "Python: $($PYTHON --version)"

command -v git >/dev/null 2>&1 || die "Brak gita. Zainstaluj: 'xcode-select --install' lub https://git-scm.com"
ok "git: $(git --version | awk '{print $3}')"

# --- Pobranie repo (jeśli odpalono curl|bash) -----------------------
SCRIPT_PATH="${BASH_SOURCE[0]:-$0}"
SCRIPT_DIR="$(cd "$(dirname "$SCRIPT_PATH")" 2>/dev/null && pwd || true)"
if [[ -f "$SCRIPT_DIR/daemon/jarvis_server.py" ]]; then
    REPO_DIR="$SCRIPT_DIR"
    ok "Używam lokalnego repo: $REPO_DIR"
else
    step "Pobieram Nemo z GitHuba"
    rm -rf "$TMP_REPO"
    git clone --depth 1 "$REPO_URL" "$TMP_REPO" >/dev/null 2>&1 \
        || die "Nie udało się sklonować $REPO_URL"
    REPO_DIR="$TMP_REPO"
    ok "Pobrano do $REPO_DIR"
fi

# --- Daemon ---------------------------------------------------------
step "Instaluję backend (Python) w $DAEMON_DIR"

# Ostrzeżenie iCloud
if [[ "$DAEMON_DIR" == *"/Desktop/"* ]] || [[ "$DAEMON_DIR" == *"/Documents/"* ]]; then
    warn "UWAGA: $DAEMON_DIR jest w katalogu synchronizowanym z iCloud."
    warn "iCloud potrafi ewakuować pliki z .venv co psuje daemon. Przenieś go poza iCloud."
fi

mkdir -p "$DAEMON_DIR"
cp -R "$REPO_DIR/daemon/"* "$DAEMON_DIR/"
ok "Pliki skopiowane"

cd "$DAEMON_DIR"
if [[ ! -x ".venv/bin/python3" ]]; then
    echo -e "  ${D}Tworzę virtualenv (~1 min)...${N}"
    $PYTHON -m venv .venv
fi
echo -e "  ${D}Instaluję zależności (~2 min, ~80 paczek)...${N}"
.venv/bin/pip install --upgrade pip -q
.venv/bin/pip install -r requirements.txt -q
ok "venv gotowy"

# --- LaunchAgent ----------------------------------------------------
step "Konfiguruję autostart backendu (launchd)"
mkdir -p "$HOME/Library/LaunchAgents" "$HOME/.jarvis" "$HOME/.nemo"

sed -e "s|__PYTHON__|$DAEMON_DIR/.venv/bin/python3|g" \
    -e "s|__SERVER__|$DAEMON_DIR/jarvis_server.py|g" \
    -e "s|__JARVIS_DIR__|$DAEMON_DIR|g" \
    -e "s|__HOME__|$HOME|g" \
    "$DAEMON_DIR/com.jarvis.server.plist" > "$PLIST_PATH"

# Modern bootstrap/bootout (Tahoe-friendly)
launchctl bootout "gui/$(id -u)/com.jarvis.server" 2>/dev/null || true
launchctl bootstrap "gui/$(id -u)" "$PLIST_PATH"
ok "LaunchAgent zainstalowany — backend wystartuje po wpisaniu klucza w aplikacji"

# --- Aplikacja ------------------------------------------------------
step "Instaluję Nemo.app w /Applications"

if [[ -d "$REPO_DIR/Nemo.app" ]]; then
    rm -rf "$APP_PATH"
    cp -R "$REPO_DIR/Nemo.app" "$APP_PATH"
    ok "Skopiowano gotową aplikację"
elif [[ -d "$REPO_DIR/app" ]]; then
    echo -e "  ${D}Buduję Nemo.app ze źródeł...${N}"
    if ! command -v xcodegen >/dev/null 2>&1; then
        command -v brew >/dev/null 2>&1 || die "Brak xcodegen i brew. Zainstaluj Homebrew albo użyj prebuiltu z release."
        brew install xcodegen >/dev/null
    fi
    command -v xcodebuild >/dev/null 2>&1 || die "Brak xcodebuild. Zainstaluj Xcode lub Command Line Tools: 'xcode-select --install'"

    BUILD_DIR="/tmp/nemo-app-build-$$"
    pushd "$REPO_DIR/app" >/dev/null
    xcodegen generate >/dev/null
    xcodebuild -project JarvisApp.xcodeproj -scheme JarvisApp -configuration Release \
        -derivedDataPath "$BUILD_DIR" \
        CODE_SIGN_IDENTITY="-" CODE_SIGNING_REQUIRED=NO ENABLE_HARDENED_RUNTIME=NO \
        -quiet build
    popd >/dev/null

    BUILT_APP="$BUILD_DIR/Build/Products/Release/JarvisApp.app"
    [[ -d "$BUILT_APP" ]] || die "Build się nie udał — sprawdź logi powyżej"
    rm -rf "$APP_PATH"
    cp -R "$BUILT_APP" "$APP_PATH"
    rm -rf "$BUILD_DIR"
    ok "Zbudowano i zainstalowano"
else
    die "Brak Nemo.app i brak źródeł w repo — nieoczekiwany stan"
fi

# Usuń xattr fileprovidera, gdyby się przykleiły
xattr -cr "$APP_PATH" 2>/dev/null || true

# --- Login Item -----------------------------------------------------
step "Dodaję Nemo do uruchamiania przy starcie Maca"
osascript -e "tell application \"System Events\" to delete (every login item whose name is \"Nemo\" or name is \"JarvisApp\")" 2>/dev/null || true
osascript -e "tell application \"System Events\" to make login item at end with properties {path:\"$APP_PATH\", hidden:true}" >/dev/null
ok "Nemo będzie startował automatycznie przy logowaniu"

# --- Sprzątanie -----------------------------------------------------
if [[ "$REPO_DIR" == "$TMP_REPO" ]]; then
    rm -rf "$TMP_REPO"
fi

# --- Uruchom --------------------------------------------------------
step "Otwieram Nemo — pojawi się ikona mózgu w pasku menu na górze ekranu"
open "$APP_PATH"

cat <<EOF

${G}${B}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${N}
${G}${B}  ✓ Nemo zainstalowany${N}

Co dalej:
  1) Zobacz ${B}ikonę mózgu${N} 🧠 w pasku menu (góra po prawej, koło zegara).
  2) Kliknij ją — pojawi się kreator pierwszego uruchomienia.
  3) Wklej klucz Gemini, wybierz model i zaznacz uprawnienia.

Pomocne polecenia:
  ${D}Logi backendu:${N}        tail -f ~/.jarvis/server.log
  ${D}Restart backendu:${N}     launchctl kickstart -k gui/\$(id -u)/com.jarvis.server
  ${D}Edycja config:${N}        open ~/.nemo/config.json
  ${D}Odinstaluj:${N}           bash $REPO_DIR/uninstall.sh
${G}${B}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${N}

EOF
