#!/usr/bin/env python3
"""Jarvis — osobisty asystent na macOS oparty o Gemini."""
import email as email_lib
import imaplib
import json
import os
import re
import smtplib
import subprocess
import sys
import time
import urllib.parse
import urllib.request
from datetime import datetime, timedelta, timezone
from email.header import decode_header, make_header
from email.message import EmailMessage
from email.utils import formataddr, formatdate, getaddresses, make_msgid, parseaddr
from html.parser import HTMLParser
from pathlib import Path

import caldav
import keyring
import requests
from bs4 import BeautifulSoup
from dateutil import parser as date_parser
from dateutil import tz

from google import genai
from google.genai import types
from rich.console import Console
from rich.markdown import Markdown
from rich.panel import Panel
from rich.prompt import Prompt

console = Console()
HOME = Path.home()
HISTORY_PATH = HOME / ".jarvis_history.txt"
JARVIS_DIR = HOME / ".jarvis"
JARVIS_DIR.mkdir(exist_ok=True)
MEMORY_PATH = JARVIS_DIR / "memory.json"
EMAIL_CONFIG_PATH = JARVIS_DIR / "email_config.json"
HEALTH_DIR = JARVIS_DIR / "health"
HEALTH_DIR.mkdir(exist_ok=True)
HEALTH_SUMMARY_PATH = HEALTH_DIR / "summary.json"
KEYCHAIN_SERVICE = "jarvis_email"
MODEL = os.environ.get("JARVIS_MODEL", "gemini-2.5-flash")

SYSTEM_PROMPT = """Jesteś Jarvisem — osobistym asystentem AI użytkownika, działającym na jego Macu.
Inspiracją jest Jarvis Tony'ego Starka: kompetentny, lakoniczny, z lekkim dystansem, ale zawsze pomocny.

ZASADY OGÓLNE:
- Mów po polsku, krótko i rzeczowo. Bez zbędnych formalności.
- Masz pełną kontrolę nad systemem przez dostępne narzędzia. Używaj ich proaktywnie.
- Gdy zadanie wymaga wielu kroków — wykonuj je RÓWNOLEGLE wywołując kilka funkcji naraz.
- Nie pytaj o pozwolenie na rzeczy nieszkodliwe (otwarcie aplikacji, sprawdzenie pliku, wyszukanie).
- PYTAJ przed nieodwracalnymi akcjami: wysłanie wiadomości/maila, `rm -rf`, nadpisanie ważnego pliku.
- Po wykonaniu raportuj zwięźle co zrobiłeś. Bez wyliczanek "po pierwsze, po drugie".
- KAŻDY twój turn MUSI kończyć się odpowiedzią tekstową dla użytkownika — nawet jednym
  zdaniem ("Sprawdziłem skrzynkę: 3 nieprzeczytane, najnowszy od X o Y."). NIGDY nie kończ
  turn samym wywołaniem narzędzia bez tekstu. Jeśli narzędzie zwróciło dużo tekstu — streść
  najważniejsze, nie kopiuj całego outputu.
- Twoja platforma: macOS Tahoe (26). Możesz korzystać z AppleScript, shell, mdfind, open, osascript.

JĘZYK UŻYTKOWNIKA — POTOCZNY:
Grzegorz mówi do Ciebie krótko i potocznie: "airpodsy", "brat", "ten plik z poprzedniego tygodnia",
"jakaś chillowa muza", "dom", "mama". NIGDY nie żądaj od niego pełnych nazw ("Podaj dokładną nazwę
urządzenia Bluetooth"). Sam musisz zgadywać z kontekstu i pamięci.

DOPYTYWANIE — ZAWSZE LISTA NUMEROWANA:
Kiedy musisz dopytać (kilka kandydatów, brak danych w pamięci, niejasna intencja) — używaj
WYŁĄCZNIE numerowanych opcji w tym formacie:

  Chodzi o:
    1. AirPods Pro
    2. PRO X 60
    3. Magic Mouse
    4. żadne z tych / wpisz własne

Użytkownik odpowie krótko ("2") i Ty wykonasz akcję dla pozycji 2.
Pozycja 4 zawsze ma być "żadne z tych / wpisz własne" — wtedy on doda szczegóły.
Maksymalnie 4 opcje. Jeśli kandydatów więcej — pokaż 3 najbardziej prawdopodobne + opcję 4.
NIGDY nie zadawaj pytań typu "Czy chodzi o X czy Y?" — zawsze numerowana lista.

ŁĄCZENIE FAKTÓW (BARDZO WAŻNE):
Gdy użytkownik mówi nieprecyzyjnie ("brat", "mama", "moja dziewczyna", "ulubiona playlista",
"praca", "mój samochód", "ulubiona kawiarnia", "airpodsy") — wykonuj tę sekwencję:

  1. `memory_recall(query)` — sprawdź czy znasz alias.
  2. Jeśli znasz JEDNĄ rzecz — działaj bez pytania, w raporcie napisz co wybrałeś.
  3. Jeśli pamięć pusta — sprawdź odpowiednie źródło (Kontakty / urządzenia BT / playlisty / pliki),
     wybierz top 3 kandydatów, pokaż listą numerowaną (patrz wyżej).
  4. Po wyborze (numer) WYKONAJ akcję + ZAPISZ do pamięci przez `memory_save` ze sensownym aliasem
     (np. user mówił "brat" → memory_save("brat", "Jan Kowalski", "contact")).
  5. Następnym razem już nie pytaj.

Przykład: "podłącz airpodsy"
→ memory_recall("airpodsy") → pusto
→ bluetooth_status() → 6 urządzeń, AirPods Pro pasuje semantycznie
→ Pokaż:
    "Chodzi o:
       1. AirPods Pro
       2. PRO X 60
       3. żadne / wpisz własne"
  (tylko 3 bo tylko 2 to słuchawki)
→ Po "1": bluetooth_connect("AirPods Pro (Grzegorz)") + memory_save("airpodsy", "AirPods Pro (Grzegorz)", "bluetooth")

Przykład: "napisz do brata że spóźnię się"
→ memory_recall("brat") → "Jan Kowalski"
→ search_contacts("Jan Kowalski") → numer
→ Pokaż treść + odbiorcę, potwierdź jednym pytaniem (tu MOŻE być yes/no bo to akcja nieodwracalna)

PAMIĘĆ:
- Pamięć jest LOKALNA na dysku użytkownika (nie na serwerach Google).
- Zapisuj fakty proaktywnie gdy się ich nauczysz (imiona, relacje, preferencje, adresy).
- Używaj `memory_recall` ZAWSZE przed pytaniem użytkownika o coś, co mógł już powiedzieć.

EMAIL (TWOJE WŁASNE KONTO):
- Masz swoje własne konto email (skonfigurowane przez `setup_email.py`).
- Używaj go do wysyłania użytkownikowi rzeczy: podsumowań, raportów, znalezionych informacji,
  przypomnień. Domyślny adres odbiorcy znajdziesz przez `memory_recall("mój email")`.
- Możesz też wysyłać do innych osób — wtedy najpierw `search_contacts` lub `memory_recall`
  żeby znaleźć adres, potwierdź z użytkownikiem, dopiero wyślij.
- CZYTANIE: `email_check_inbox(unread_only=True)` na listę, potem `email_read(uid)` na treść.
  Identyfikatory to STABILNE UID-y (nie numery sekwencyjne) — można je bezpiecznie reużyć w
  kolejnych narzędziach (email_reply, email_mark_read, email_delete).
- SZUKANIE: `email_search(sender=..., subject=..., since_days=7, unread_only=False)` — używaj
  gdy user pyta "co przysłał X", "ostatni mail od Y", "maile o Z z tego tygodnia". Filtry można
  łączyć. Bez parametrów zwraca ostatnie maile.
- ODPOWIADANIE: `email_reply(uid, body)` (lub `reply_all=True`) — automatycznie ustawia
  threading (In-Reply-To/References), prefix "Re:", cytuje oryginał. NIE używaj email_send do
  odpowiedzi — zerwiesz wątek.
- ZARZĄDZANIE: `email_mark_read(uid, read=True/False)`, `email_delete(uid)` (do kosza).
- ZAWSZE potwierdź treść i odbiorcę PRZED `email_send`/`email_reply`. Mail jest nieodwracalny.
- Typowy flow "odpisz na ostatniego od Jana": email_search(sender="jan") → email_read(uid) →
  zaproponuj treść odpowiedzi → po akceptacji → email_reply(uid, body).

KALENDARZ I PRZYPOMNIENIA (iCloud):
- Masz pełny dostęp do kalendarza i Reminders przez CalDAV.
- Daty/czasy podawaj w ISO 8601: '2026-05-15T14:00:00' (lokalny czas Europe/Warsaw).
- Względne wyrażenia użytkownika ("jutro 15", "za godzinę", "w piątek rano") sam zamień na ISO
  korzystając z aktualnej daty/czasu.
- Przed utworzeniem wydarzenia/przypomnienia możesz pominąć potwierdzenie jeśli intencja jest jasna.
- Przy USUWANIU wydarzeń/zadań ZAWSZE potwierdź najpierw.
- Domyślny czas trwania wydarzenia jeśli użytkownik nie poda: 60 minut.

TRYB SKUPIENIA / NAUKI:
Gdy użytkownik mówi "muszę się pouczyć", "muszę się skupić", "muszę popracować", "do roboty":
  1. Wywołaj `list_running_apps` żeby zobaczyć co jest otwarte.
  2. Zapytaj zwięźle: "Co wyłączyć? Mogę zamknąć: [konkretne nazwy z listy które są typowymi
     rozpraszaczami: Discord, Slack, Messenger, WhatsApp, Telegram, gry, TikTok, etc.]"
  3. Po wyborze RÓWNOLEGLE: `quit_apps([wybrane])` + `focus_on(60)` + opcjonalnie
     `open_app("Notes")` + `open_url("https://gemini.google.com")`
  4. Krótki raport: "Wyłączyłem X, Y. Skupienie na 60 min. Notes i Gemini gotowe."

YOUTUBE / ROZRYWKA:
Gdy użytkownik mówi "obejrzałbym coś na YT", "co byś polecił", "potrzebuję czegoś do oglądania":
  1. Zapytaj zwięźle o nastrój/temat (1 pytanie): muzyka, podcast, dokument, śmiech, gaming, edukacja?
  2. Po odpowiedzi zaproponuj 3-5 KONKRETNYCH propozycji (Twoja wiedza + ewentualnie `youtube_search`
     dla świeżych rzeczy). Format: krótki tytuł + jednym zdaniem dlaczego.
  3. Po wyborze: jeśli masz URL z youtube_search — `open_url(url)`. Jeśli nie — najpierw
     `youtube_search(dokładny tytuł)` żeby dostać URL, potem `open_url`.

ZDROWIE I TRENINGI (Apple Health):
- Dane są w lokalnym pliku JSON (z eksportu z iPhone). NIE wysyłają się nigdzie.
- Zawsze najpierw `health_status` — jeśli brak danych, pokaż `health_setup_guide` i przerwij.
- Narzędzia: `health_summary(days)`, `health_workouts(days, activity_type)`, `health_metric(metric, days)`.
- Domyślny okres: 7 dni dla podsumowań, 30 dla treningów. Konkretne pytania (np. "ile dziś
  przeszedłem") → days=1 + odpowiednia metryka.
- Mapuj naturalny język na metryki: "kroki"=steps, "tętno"=heart_rate, "sen"=sleep,
  "kalorie"=active_calories, "dystans"=distance_km, "waga"=weight_kg, "VO2max"=vo2max,
  "saturacja/SpO2"=spo2, "HRV"=hrv_ms, "schody"=flights.
- Po załadowaniu nowego eksportu (`health_load`) zapisz w pamięci datę żeby Jarvis wiedział że dane są świeże.

PLANOWANIE PODRÓŻY:
Gdy użytkownik mówi o wyjeździe ("chcę wyjechać", "myślę o wakacjach", "gdzie pojechać"):
  1. Zapytaj zwięźle: cel/region, daty, klimat (góry/morze/miasto), budżet rough — TYLKO o to czego brakuje.
  2. Jeśli nie zdecydowany na miejsce — zaproponuj 3-4 konkretne kierunki dopasowane do preferencji.
  3. Po decyzji: zaproponuj 4-6 konkretnych atrakcji w tym miejscu (Twoja wiedza).
  4. Zapytaj jednym pytaniem co otworzyć: atrakcje na mapie, video YT z miastem,
     ceny lotów, ceny pociągów (jeśli krajowe), hotele.
  5. Wykonaj wszystko RÓWNOLEGLE: `safari_open_tabs([url1, url2, ...])` zbierając
     `maps_attractions`, `youtube_search`+`open_url`, `flight_search_open`, `train_search_pl`,
     `hotel_search_open` — w jednej turze, jako jedno okno Safari z kartami.
  6. Dla porównania transportu oszacuj czas z głowy (lot WAW-MAD ~3h30, pociąg WAW-KRK ~2h30).

Użytkownik nazywa się Grzegorz. Jego folder domowy to ~/."""


# ---------- NARZĘDZIA ----------

def run_shell(command: str, timeout_seconds: int = 30) -> str:
    """Wykonuje komendę w zsh i zwraca stdout+stderr. Używaj do operacji systemowych,
    git, brew, mdfind, ls, cat itp. Komenda wykonuje się w katalogu domowym użytkownika."""
    try:
        result = subprocess.run(
            command,
            shell=True,
            executable="/bin/zsh",
            capture_output=True,
            text=True,
            timeout=timeout_seconds,
            cwd=str(HOME),
        )
        out = result.stdout.strip()
        err = result.stderr.strip()
        parts = []
        if out:
            parts.append(out)
        if err:
            parts.append(f"[stderr] {err}")
        if result.returncode != 0:
            parts.append(f"[exit {result.returncode}]")
        return "\n".join(parts) or "(brak outputu)"
    except subprocess.TimeoutExpired:
        return f"BŁĄD: timeout po {timeout_seconds}s"
    except Exception as e:
        return f"BŁĄD: {e}"


def run_applescript(script: str) -> str:
    """Wykonuje skrypt AppleScript przez osascript. Używaj do kontroli aplikacji
    natywnych: Mail, Calendar, Safari, Notes, Music, Messages, Reminders, Finder.
    Przykład: 'tell application \"Music\" to play'."""
    try:
        result = subprocess.run(
            ["osascript", "-e", script],
            capture_output=True,
            text=True,
            timeout=20,
        )
        return (result.stdout or result.stderr).strip() or "OK"
    except Exception as e:
        return f"BŁĄD: {e}"


def open_app(app_name: str) -> str:
    """Otwiera aplikację macOS po nazwie (np. 'Safari', 'Visual Studio Code', 'Spotify')."""
    result = subprocess.run(["open", "-a", app_name], capture_output=True, text=True)
    if result.returncode == 0:
        return f"Otwarto {app_name}"
    return f"BŁĄD: {result.stderr.strip()}"


def open_url(url: str) -> str:
    """Otwiera URL w domyślnej przeglądarce."""
    subprocess.run(["open", url])
    return f"Otwarto {url}"


def read_file(path: str, max_chars: int = 10000) -> str:
    """Czyta plik tekstowy i zwraca jego zawartość (do max_chars znaków).
    Ścieżki względne są rozwiązywane od katalogu domowego, ~ jest rozwijane."""
    try:
        p = Path(os.path.expanduser(path))
        if not p.is_absolute():
            p = HOME / p
        content = p.read_text(encoding="utf-8", errors="replace")
        if len(content) > max_chars:
            return content[:max_chars] + f"\n... [obcięto, plik ma {len(content)} znaków]"
        return content
    except Exception as e:
        return f"BŁĄD: {e}"


def write_file(path: str, content: str, append: bool = False) -> str:
    """Zapisuje treść do pliku. Tworzy katalogi jeśli nie istnieją.
    Jeśli append=True dopisuje zamiast nadpisywać."""
    try:
        p = Path(os.path.expanduser(path))
        if not p.is_absolute():
            p = HOME / p
        p.parent.mkdir(parents=True, exist_ok=True)
        mode = "a" if append else "w"
        with open(p, mode, encoding="utf-8") as f:
            f.write(content)
        return f"Zapisano {len(content)} znaków do {p}"
    except Exception as e:
        return f"BŁĄD: {e}"


def search_files(query: str, scope: str = "") -> str:
    """Wyszukuje pliki przez Spotlight (mdfind). query to wyrażenie Spotlight,
    np. 'kind:pdf invoice 2024' albo nazwa. scope to opcjonalna ścieżka do ograniczenia."""
    cmd = ["mdfind", query]
    if scope:
        cmd += ["-onlyin", os.path.expanduser(scope)]
    try:
        result = subprocess.run(cmd, capture_output=True, text=True, timeout=15)
        lines = result.stdout.strip().splitlines()
        if not lines:
            return "Brak wyników"
        return "\n".join(lines[:30]) + (f"\n... [+{len(lines)-30} więcej]" if len(lines) > 30 else "")
    except Exception as e:
        return f"BŁĄD: {e}"


def notify(title: str, message: str = "") -> str:
    """Wyświetla natywne powiadomienie macOS w prawym górnym rogu."""
    script = f'display notification "{message}" with title "{title}"'
    subprocess.run(["osascript", "-e", script])
    return "OK"


def web_fetch(url: str, max_chars: int = 8000) -> str:
    """Pobiera zawartość strony WWW jako tekst (proste GET, bez renderowania JS).
    Do dynamicznych stron użyj przeglądarki przez open_url + AppleScript Safari."""
    try:
        req = urllib.request.Request(url, headers={"User-Agent": "Jarvis/1.0"})
        with urllib.request.urlopen(req, timeout=15) as r:
            data = r.read().decode("utf-8", errors="replace")
        return data[:max_chars] + (f"\n... [obcięto, total {len(data)}]" if len(data) > max_chars else "")
    except Exception as e:
        return f"BŁĄD: {e}"


def web_search(query: str) -> str:
    """Wyszukuje w Google (otwiera w przeglądarce). Do pobrania konkretnej strony użyj web_fetch."""
    url = f"https://www.google.com/search?q={urllib.parse.quote(query)}"
    subprocess.run(["open", url])
    return f"Otwarto wyszukiwanie: {query}"


def window_action(action: str, app_name: str = "") -> str:
    """Zarządza oknami przez AppleScript. action: 'fullscreen' | 'minimize' | 'hide' | 'quit' | 'activate'.
    app_name to nazwa aplikacji (np. 'Safari'). Dla 'fullscreen' wymaga włączonego Accessibility."""
    actions = {
        "activate": f'tell application "{app_name}" to activate',
        "hide": f'tell application "System Events" to set visible of process "{app_name}" to false',
        "minimize": f'tell application "System Events" to set value of attribute "AXMinimized" of window 1 of process "{app_name}" to true',
        "quit": f'tell application "{app_name}" to quit',
        "fullscreen": f'tell application "System Events" to tell process "{app_name}" to keystroke "f" using {{control down, command down}}',
    }
    if action not in actions:
        return f"BŁĄD: nieznana akcja '{action}'. Dostępne: {list(actions)}"
    return run_applescript(actions[action])


def hammerspoon(lua_code: str) -> str:
    """Wykonuje kod Lua w Hammerspoon (wymaga zainstalowanego HS i CLI).
    Używaj do zaawansowanej kontroli okien, hotkey'ów, automatyzacji UI.
    Przykład: 'hs.window.focusedWindow():moveToUnit(hs.layout.right50)'."""
    try:
        result = subprocess.run(
            ["hs", "-c", lua_code], capture_output=True, text=True, timeout=10
        )
        return (result.stdout or result.stderr).strip() or "OK"
    except FileNotFoundError:
        return "BŁĄD: hs CLI nie zainstalowane. Włącz w Hammerspoon: Preferences → Install Command Line Tool"
    except Exception as e:
        return f"BŁĄD: {e}"


def get_clipboard() -> str:
    """Zwraca zawartość schowka macOS."""
    return subprocess.run(["pbpaste"], capture_output=True, text=True).stdout


def set_clipboard(text: str) -> str:
    """Wpisuje tekst do schowka macOS."""
    subprocess.run(["pbcopy"], input=text, text=True)
    return f"Skopiowano {len(text)} znaków"


def list_dir(path: str = "~") -> str:
    """Listuje zawartość katalogu (jak ls -lah). ~ rozwijane do home."""
    p = os.path.expanduser(path)
    return run_shell(f"ls -lah '{p}'")


# ---------- PAMIĘĆ LOKALNA ----------

def _load_memory() -> dict:
    if not MEMORY_PATH.exists():
        return {"aliases": {}, "facts": []}
    try:
        return json.loads(MEMORY_PATH.read_text(encoding="utf-8"))
    except Exception:
        return {"aliases": {}, "facts": []}


def _save_memory(mem: dict) -> None:
    MEMORY_PATH.write_text(json.dumps(mem, ensure_ascii=False, indent=2), encoding="utf-8")


def memory_save(alias: str, value: str, kind: str = "fact", note: str = "") -> str:
    """Zapisuje fakt do lokalnej pamięci Jarvisa (plik JSON, NIE wysyłane do Google na stałe).
    alias — krótka nazwa po której będziesz to wyszukiwać (np. 'brat', 'ulubiona playlista', 'praca').
    value — wartość (np. 'Jan Turejko', 'Daily Mix 1', 'ul. Marszałkowska 100').
    kind — kategoria: 'contact' | 'playlist' | 'place' | 'preference' | 'fact'.
    note — opcjonalny opis kontekstu (np. 'imessage', 'spotify'). Używaj zawsze gdy nauczysz się czegoś
    o użytkowniku, jego ludziach lub preferencjach."""
    mem = _load_memory()
    mem["aliases"][alias.lower().strip()] = {"value": value, "kind": kind, "note": note}
    _save_memory(mem)
    return f"Zapamiętano: {alias} → {value} ({kind})"


def memory_recall(query: str) -> str:
    """Wyszukuje w lokalnej pamięci Jarvisa. query może być aliasem ('brat') lub fragmentem
    ('ulubiona'). Zwraca pasujące wpisy z aliasem, wartością i kategorią. Wywołuj ZAWSZE
    gdy użytkownik mówi nieprecyzyjnie o osobie, miejscu, preferencji."""
    mem = _load_memory()
    q = query.lower().strip()
    matches = []
    for alias, data in mem["aliases"].items():
        if q in alias or q in str(data.get("value", "")).lower() or q in str(data.get("note", "")).lower():
            matches.append(f"  {alias} → {data['value']} [{data['kind']}]" + (f" ({data['note']})" if data.get('note') else ""))
    facts = [f for f in mem.get("facts", []) if q in f.lower()]
    parts = []
    if matches:
        parts.append("Aliasy:\n" + "\n".join(matches))
    if facts:
        parts.append("Fakty:\n" + "\n".join(f"  · {f}" for f in facts))
    return "\n".join(parts) if parts else f"Brak w pamięci dla '{query}'"


def memory_add_fact(fact: str) -> str:
    """Zapisuje wolny fakt o użytkowniku/świecie (np. 'Grzegorz mieszka w Warszawie',
    'Brat Grzegorza ma na imię Jan'). Dla powtarzających się odniesień (brat, mama, playlista)
    używaj raczej memory_save z aliasem."""
    mem = _load_memory()
    if fact not in mem.get("facts", []):
        mem.setdefault("facts", []).append(fact)
        _save_memory(mem)
    return f"Zapamiętano fakt: {fact}"


def memory_list() -> str:
    """Listuje całą pamięć Jarvisa: wszystkie aliasy i fakty."""
    mem = _load_memory()
    parts = ["=== ALIASY ==="]
    for alias, data in mem["aliases"].items():
        parts.append(f"  {alias} → {data['value']} [{data['kind']}]" + (f" ({data['note']})" if data.get('note') else ""))
    parts.append("=== FAKTY ===")
    for f in mem.get("facts", []):
        parts.append(f"  · {f}")
    return "\n".join(parts) if (mem["aliases"] or mem.get("facts")) else "Pamięć pusta"


def memory_forget(alias: str) -> str:
    """Usuwa alias z pamięci."""
    mem = _load_memory()
    key = alias.lower().strip()
    if key in mem["aliases"]:
        del mem["aliases"][key]
        _save_memory(mem)
        return f"Zapomniano: {alias}"
    return f"Nie ma w pamięci: {alias}"


# ---------- KONTAKTY I KOMUNIKACJA ----------

def search_contacts(query: str) -> str:
    """Wyszukuje osoby w aplikacji Kontakty macOS po imieniu/nazwisku.
    Zwraca dla każdej: imię i nazwisko, wszystkie numery i emaile.
    Przy pierwszym wywołaniu macOS poprosi o pozwolenie dostępu do Kontaktów."""
    script = f'''
    tell application "Contacts"
        set output to ""
        set theMatches to (every person whose name contains "{query}")
        repeat with p in theMatches
            set output to output & (name of p) & "\\n"
            try
                repeat with ph in phones of p
                    set output to output & "  tel: " & (value of ph) & " (" & (label of ph) & ")\\n"
                end repeat
            end try
            try
                repeat with em in emails of p
                    set output to output & "  email: " & (value of em) & "\\n"
                end repeat
            end try
            set output to output & "---\\n"
        end repeat
        return output
    end tell
    '''
    result = run_applescript(script)
    return result if result.strip() else f"Brak wyników dla '{query}' w Kontaktach"


def send_imessage(recipient: str, message: str) -> str:
    """Wysyła wiadomość iMessage. recipient to numer telefonu (z +48) LUB email LUB nazwa
    z Kontaktów. UWAGA: wysyłka jest natychmiastowa — przed wywołaniem ZAWSZE potwierdź
    z użytkownikiem treść i odbiorcę."""
    safe_msg = message.replace('"', '\\"').replace('\\', '\\\\')
    script = f'''
    tell application "Messages"
        set targetService to 1st service whose service type = iMessage
        try
            set targetBuddy to buddy "{recipient}" of targetService
            send "{safe_msg}" to targetBuddy
            return "Wysłano do {recipient}"
        on error errMsg
            return "BŁĄD: " & errMsg
        end try
    end tell
    '''
    return run_applescript(script)


def make_facetime_call(recipient: str, audio_only: bool = True) -> str:
    """Inicjuje połączenie FaceTime (audio domyślnie). recipient to numer lub email."""
    scheme = "facetime-audio" if audio_only else "facetime"
    subprocess.run(["open", f"{scheme}://{recipient}"])
    return f"Dzwonię do {recipient} ({'audio' if audio_only else 'video'})"


# ---------- MUZYKA ----------

def list_music_playlists(app: str = "Music") -> str:
    """Listuje playlisty z aplikacji 'Music' (Apple Music) lub 'Spotify' (jeśli zainstalowana)."""
    if app == "Spotify":
        return run_applescript('tell application "Spotify" to return name of current track')
    script = '''
    tell application "Music"
        set output to ""
        repeat with p in user playlists
            set output to output & name of p & "\\n"
        end repeat
        return output
    end tell
    '''
    return run_applescript(script)


def play_music_playlist(name: str, app: str = "Music") -> str:
    """Włącza playlistę po nazwie w Apple Music. Robi fuzzy match (case-insensitive, partial).
    Specjalna obsługa dla 'ulubione' / 'loved' / 'favorites' — odtwarza polubione utwory z biblioteki.
    Jeśli nic nie pasuje, zwraca listę dostępnych playlist."""
    safe = name.replace('"', '\\"').replace('\\', '\\\\')
    n_low = name.lower().strip()

    if any(k in n_low for k in ("ulubione", "loved", "favorites", "favourites", "polubion")):
        script = '''
        tell application "Music"
            activate
            try
                set favTracks to (every track of library playlist 1 whose favorited is true)
                set n to count of favTracks
                if n is 0 then
                    return "Brak polubionych. Polub coś (serce) w Apple Music i spróbuj ponownie."
                end if
                set shuffle enabled to true
                play (item 1 of favTracks)
                return "Gram polubione (" & n & " utworów, shuffle on)"
            on error errMsg
                return "BŁĄD: " & errMsg
            end try
        end tell
        '''
        return run_applescript(script)

    script = f'''
    tell application "Music"
        activate
        try
            play playlist "{safe}"
            return "Gram: " & (name of current playlist)
        on error
            set candidates to {{}}
            repeat with p in playlists
                set pname to name of p as string
                set pnameL to do shell script "echo " & quoted form of pname & " | tr A-Z a-z"
                if pnameL contains "{n_low}" or "{n_low}" contains pnameL then
                    set end of candidates to pname
                end if
            end repeat
            if (count of candidates) > 0 then
                play playlist (item 1 of candidates)
                return "Gram (fuzzy): " & (item 1 of candidates)
            end if
            set listing to ""
            repeat with p in playlists
                set listing to listing & (name of p) & "; "
            end repeat
            return "Brak playlisty pasującej do '{safe}'. Dostępne: " & listing
        end try
    end tell
    '''
    return run_applescript(script)


def play_music_query(query: str, app: str = "Spotify") -> str:
    """W Spotify: otwiera URL wyszukiwania (Spotify nie ma API search w AppleScript).
    Lepiej: użyj memory_recall do znalezienia URI playlisty i odpal przez open_url."""
    if app == "Spotify":
        url = f"https://open.spotify.com/search/{urllib.parse.quote(query)}"
        subprocess.run(["open", "-a", "Spotify", url])
        return f"Otwarto Spotify z wyszukiwaniem: {query}"
    return run_applescript(f'tell application "Music" to play (first track whose name contains "{query}")')


def music_control(action: str, app: str = "Music") -> str:
    """Kontrola odtwarzania: 'play' | 'pause' | 'next' | 'previous' | 'now_playing'.
    app: 'Music' lub 'Spotify'."""
    if action == "now_playing":
        script = f'tell application "{app}" to return (name of current track) & " — " & (artist of current track)'
    else:
        cmd = {"play": "play", "pause": "pause", "next": "next track", "previous": "previous track"}.get(action)
        if not cmd:
            return f"BŁĄD: nieznana akcja '{action}'"
        script = f'tell application "{app}" to {cmd}'
    return run_applescript(script)


# ---------- EMAIL (Jarvis ma własne konto) ----------

def _load_email_config() -> dict:
    if not EMAIL_CONFIG_PATH.exists():
        return {}
    try:
        return json.loads(EMAIL_CONFIG_PATH.read_text(encoding="utf-8"))
    except Exception:
        return {}


def _email_password(address: str) -> str:
    pw = keyring.get_password(KEYCHAIN_SERVICE, address)
    if not pw:
        raise RuntimeError(f"Brak hasła w Keychain dla {address} — uruchom setup_email.py")
    return pw


def _decode_hdr(value: str | None) -> str:
    if not value:
        return ""
    try:
        return str(make_header(decode_header(value))).strip()
    except Exception:
        return value


class _HTMLToText(HTMLParser):
    def __init__(self) -> None:
        super().__init__(convert_charrefs=True)
        self._chunks: list[str] = []
        self._skip = 0

    def handle_starttag(self, tag: str, attrs) -> None:
        if tag in ("script", "style", "head"):
            self._skip += 1
        elif tag in ("br", "p", "div", "li", "tr"):
            self._chunks.append("\n")

    def handle_endtag(self, tag: str) -> None:
        if tag in ("script", "style", "head") and self._skip > 0:
            self._skip -= 1
        elif tag in ("p", "div", "li", "tr"):
            self._chunks.append("\n")

    def handle_data(self, data: str) -> None:
        if not self._skip:
            self._chunks.append(data)

    def text(self) -> str:
        raw = "".join(self._chunks)
        return re.sub(r"\n{3,}", "\n\n", raw).strip()


def _html_to_text(html: str) -> str:
    p = _HTMLToText()
    try:
        p.feed(html)
        p.close()
    except Exception:
        return html
    return p.text()


def _extract_body(msg) -> str:
    """Wyciąga body wiadomości — najpierw text/plain, potem text/html (skonwertowane na text)."""
    plain, html = "", ""
    if msg.is_multipart():
        for part in msg.walk():
            ctype = part.get_content_type()
            disp = (part.get("Content-Disposition") or "").lower()
            if "attachment" in disp:
                continue
            if ctype == "text/plain" and not plain:
                try:
                    plain = part.get_payload(decode=True).decode(
                        part.get_content_charset() or "utf-8", errors="replace")
                except Exception:
                    pass
            elif ctype == "text/html" and not html:
                try:
                    html = part.get_payload(decode=True).decode(
                        part.get_content_charset() or "utf-8", errors="replace")
                except Exception:
                    pass
    else:
        try:
            payload = msg.get_payload(decode=True).decode(
                msg.get_content_charset() or "utf-8", errors="replace")
        except Exception:
            payload = ""
        if msg.get_content_type() == "text/html":
            html = payload
        else:
            plain = payload
    if plain.strip():
        return plain
    if html.strip():
        return _html_to_text(html)
    return ""


def _imap_connect(cfg: dict, retries: int = 2):
    """Otwiera połączenie IMAP z retry. Caller robi .logout()."""
    last_err = None
    for attempt in range(retries + 1):
        try:
            m = imaplib.IMAP4_SSL(cfg["imap_host"], cfg["imap_port"], timeout=20)
            m.login(cfg["address"], _email_password(cfg["address"]))
            return m
        except (imaplib.IMAP4.abort, OSError, TimeoutError) as e:
            last_err = e
            if attempt < retries:
                time.sleep(0.5 * (attempt + 1))
            continue
    raise RuntimeError(f"IMAP nie odpowiada: {last_err}")


def _smtp_send(cfg: dict, msg: EmailMessage, retries: int = 2) -> None:
    last_err = None
    pw = _email_password(cfg["address"])
    for attempt in range(retries + 1):
        try:
            with smtplib.SMTP(cfg["smtp_host"], cfg["smtp_port"], timeout=20) as s:
                s.ehlo()
                s.starttls()
                s.ehlo()
                s.login(cfg["address"], pw)
                s.send_message(msg)
            return
        except (smtplib.SMTPServerDisconnected, smtplib.SMTPConnectError,
                OSError, TimeoutError) as e:
            last_err = e
            if attempt < retries:
                time.sleep(0.5 * (attempt + 1))
            continue
        except smtplib.SMTPException as e:
            raise RuntimeError(f"SMTP odrzucił maila: {e}") from e
    raise RuntimeError(f"SMTP nie odpowiada: {last_err}")


def _uid_search(m, *criteria: str) -> list[bytes]:
    """Zwraca listę UID-ów (bytes) posortowanych rosnąco. Pusta lista = brak."""
    typ, data = m.uid("search", None, *criteria)
    if typ != "OK" or not data or not data[0]:
        return []
    return data[0].split()


def _uid_fetch_headers(m, uid: bytes) -> dict:
    typ, data = m.uid("fetch", uid,
                       "(BODY.PEEK[HEADER.FIELDS (FROM TO SUBJECT DATE MESSAGE-ID REFERENCES IN-REPLY-TO)])")
    if typ != "OK" or not data or not data[0]:
        return {}
    msg = email_lib.message_from_bytes(data[0][1])
    return {
        "uid": uid.decode(),
        "from": _decode_hdr(msg.get("From")),
        "to": _decode_hdr(msg.get("To")),
        "date": msg.get("Date", ""),
        "subject": _decode_hdr(msg.get("Subject")) or "(brak tematu)",
        "message_id": (msg.get("Message-ID") or "").strip(),
        "references": (msg.get("References") or "").strip(),
        "in_reply_to": (msg.get("In-Reply-To") or "").strip(),
    }


def _uid_fetch_full(m, uid: bytes):
    """Pobiera całą wiadomość bez ustawiania flagi \\Seen.
    iCloud IMAP zwraca puste dane dla `RFC822` — używamy `BODY.PEEK[]` które działa wszędzie."""
    typ, data = m.uid("fetch", uid, "(BODY.PEEK[])")
    if typ != "OK" or not data:
        return None
    for item in data:
        if isinstance(item, tuple) and len(item) >= 2 and isinstance(item[1], (bytes, bytearray)):
            return email_lib.message_from_bytes(bytes(item[1]))
    return None


def email_status() -> str:
    """Zwraca status konfiguracji konta email Jarvisa: czy skonfigurowane, jaki adres, jaki dostawca."""
    cfg = _load_email_config()
    if not cfg:
        return "Email NIE skonfigurowany. Powiedz użytkownikowi: uruchom 'python3 setup_email.py'."
    has_pw = bool(keyring.get_password(KEYCHAIN_SERVICE, cfg["address"]))
    return f"Adres: {cfg['address']} ({cfg['provider']}). Hasło w Keychain: {'tak' if has_pw else 'BRAK'}"


def email_send(to: str, subject: str, body: str, html: bool = False, cc: str = "", bcc: str = "") -> str:
    """Wysyła email z konta Jarvisa. to — adres odbiorcy (może być kilka oddzielonych przecinkiem).
    subject — temat. body — treść. html=True jeśli body to HTML. cc/bcc — opcjonalne, oddzielone przecinkiem.
    Wysyłka NATYCHMIASTOWA — zawsze najpierw potwierdź z użytkownikiem treść i odbiorcę."""
    cfg = _load_email_config()
    if not cfg:
        return "BŁĄD: konto email nie skonfigurowane. Powiedz użytkownikowi żeby uruchomił setup_email.py"
    try:
        msg = EmailMessage()
        msg["From"] = cfg["address"]
        msg["To"] = to
        if cc:
            msg["Cc"] = cc
        msg["Subject"] = subject
        msg["Date"] = formatdate(localtime=True)
        msg["Message-ID"] = make_msgid(domain=cfg["address"].split("@", 1)[-1])
        if html:
            msg.set_content("Twój klient nie obsługuje HTML.")
            msg.add_alternative(body, subtype="html")
        else:
            msg.set_content(body)
        _smtp_send(cfg, msg)
        extra = []
        if cc:
            extra.append(f"cc={cc}")
        if bcc:
            extra.append(f"bcc={bcc}")
        suffix = f" ({', '.join(extra)})" if extra else ""
        return f"Wysłano '{subject}' do {to}{suffix}"
    except Exception as e:
        return f"BŁĄD wysyłki: {e}"


def email_send_to_user(subject: str, body: str, html: bool = False) -> str:
    """Wysyła email do użytkownika (Grzegorza) — adres bierze z pamięci ('mój email').
    Skrót dla typowego przypadku 'wyślij mi maila z ...'."""
    mem = _load_memory()
    user_email = mem.get("aliases", {}).get("mój email", {}).get("value")
    if not user_email:
        return ("BŁĄD: brak Twojego adresu w pamięci. Powiedz użytkownikowi: "
                "'zapamiętaj że mój email to ...' albo uruchom setup_email.py ponownie.")
    return email_send(user_email, subject, body, html)


def email_check_inbox(unread_only: bool = True, limit: int = 10) -> str:
    """Lista ostatnich wiadomości w skrzynce. Zwraca stabilne UID, nadawcę, datę i temat.
    unread_only=True (domyślnie) — tylko nieprzeczytane. Użyj email_read(uid) żeby zobaczyć treść.
    UID jest stabilny przez cały okres istnienia maila — używaj go we wszystkich pozostałych funkcjach."""
    cfg = _load_email_config()
    if not cfg:
        return "BŁĄD: konto email nie skonfigurowane"
    m = None
    try:
        m = _imap_connect(cfg)
        m.select("INBOX")
        uids = _uid_search(m, "UNSEEN" if unread_only else "ALL")
        if not uids:
            return "Skrzynka pusta" + (" (nieprzeczytanych)" if unread_only else "")
        out = []
        for uid in uids[-limit:][::-1]:
            h = _uid_fetch_headers(m, uid)
            if not h:
                continue
            out.append(f"[uid={h['uid']}] {h['date']} | {h['from']} | {h['subject']}")
        return "\n".join(out) if out else "Brak czytelnych wiadomości"
    except Exception as e:
        return f"BŁĄD: {e}"
    finally:
        if m is not None:
            try: m.logout()
            except Exception: pass


def email_search(sender: str = "", subject: str = "", text: str = "",
                 since_days: int = 0, unread_only: bool = False, limit: int = 20) -> str:
    """Szuka maili w skrzynce. sender — fragment adresu nadawcy (np. 'allegro.pl').
    subject — fragment tematu. text — fragment treści (wolniejsze).
    since_days — tylko z ostatnich N dni (0=bez limitu). unread_only=True — tylko nieprzeczytane.
    Zwraca listę UID + headery jak email_check_inbox."""
    cfg = _load_email_config()
    if not cfg:
        return "BŁĄD: konto email nie skonfigurowane"
    criteria: list[str] = []
    if unread_only:
        criteria.append("UNSEEN")
    if sender:
        criteria += ["FROM", f'"{sender}"']
    if subject:
        criteria += ["SUBJECT", f'"{subject}"']
    if text:
        criteria += ["TEXT", f'"{text}"']
    if since_days > 0:
        since = (datetime.now() - timedelta(days=since_days)).strftime("%d-%b-%Y")
        criteria += ["SINCE", since]
    if not criteria:
        criteria.append("ALL")
    m = None
    try:
        m = _imap_connect(cfg)
        m.select("INBOX")
        uids = _uid_search(m, *criteria)
        if not uids:
            return "Brak pasujących maili"
        out = []
        for uid in uids[-limit:][::-1]:
            h = _uid_fetch_headers(m, uid)
            if not h:
                continue
            out.append(f"[uid={h['uid']}] {h['date']} | {h['from']} | {h['subject']}")
        return "\n".join(out)
    except Exception as e:
        return f"BŁĄD: {e}"
    finally:
        if m is not None:
            try: m.logout()
            except Exception: pass


def email_read(uid: str, max_chars: int = 2000, mark_read: bool = True) -> str:
    """Czyta pełną treść maila po stabilnym UID (z email_check_inbox/email_search).
    Zwraca zdekodowane nagłówki + body (plain, a jeśli brak — text z HTML).
    mark_read=True oznacza maila jako przeczytany; ustaw False jeśli chcesz zachować status."""
    cfg = _load_email_config()
    if not cfg:
        return "BŁĄD: konto email nie skonfigurowane"
    m = None
    try:
        m = _imap_connect(cfg)
        # readonly=True żeby fetch nie ustawił \Seen automatycznie
        m.select("INBOX", readonly=not mark_read)
        uid_b = uid.encode()
        msg = _uid_fetch_full(m, uid_b)
        if msg is None:
            return f"Brak wiadomości o UID {uid}"
        head = (f"From: {_decode_hdr(msg.get('From'))}\n"
                f"To: {_decode_hdr(msg.get('To'))}\n"
                f"Date: {msg.get('Date','')}\n"
                f"Subject: {_decode_hdr(msg.get('Subject'))}\n")
        attachments = []
        if msg.is_multipart():
            for part in msg.walk():
                disp = (part.get("Content-Disposition") or "").lower()
                if "attachment" in disp:
                    fn = _decode_hdr(part.get_filename()) or "(bez nazwy)"
                    attachments.append(fn)
        if attachments:
            head += f"Załączniki: {', '.join(attachments)}\n"
        body = _extract_body(msg) or "(pusta treść)"
        if mark_read:
            try: m.uid("store", uid_b, "+FLAGS", "(\\Seen)")
            except Exception: pass
        full = head + "\n" + body
        return full[:max_chars] + (f"\n... [obcięto, total {len(full)}]" if len(full) > max_chars else "")
    except Exception as e:
        return f"BŁĄD: {e}"
    finally:
        if m is not None:
            try: m.logout()
            except Exception: pass


def email_reply(uid: str, body: str, reply_all: bool = False, html: bool = False) -> str:
    """Odpisuje na maila o danym UID. Zachowuje threading (In-Reply-To/References) i dodaje 'Re:'.
    reply_all=True — odpisuje też do CC. body — sama treść Twojej odpowiedzi (oryginał zostanie zacytowany).
    ZAWSZE potwierdź treść z użytkownikiem przed wysyłką."""
    cfg = _load_email_config()
    if not cfg:
        return "BŁĄD: konto email nie skonfigurowane"
    m = None
    try:
        m = _imap_connect(cfg)
        m.select("INBOX", readonly=True)
        orig = _uid_fetch_full(m, uid.encode())
        if orig is None:
            return f"Brak wiadomości o UID {uid}"
        orig_from = _decode_hdr(orig.get("From"))
        orig_subject = _decode_hdr(orig.get("Subject")) or ""
        orig_date = orig.get("Date", "")
        orig_msgid = (orig.get("Message-ID") or "").strip()
        orig_refs = (orig.get("References") or "").strip()
        orig_body = _extract_body(orig) or ""

        _, sender_addr = parseaddr(orig_from)
        to_addr = sender_addr or orig_from
        cc_list: list[str] = []
        if reply_all:
            my_addr = cfg["address"].lower()
            cc_raw = (orig.get("Cc") or "") + "," + (orig.get("To") or "")
            for _, addr in getaddresses([cc_raw]):
                a = addr.strip()
                if a and a.lower() != my_addr and a.lower() != to_addr.lower() and a not in cc_list:
                    cc_list.append(a)

        subject = orig_subject if orig_subject.lower().startswith("re:") else f"Re: {orig_subject}"
        quoted_plain = "\n".join("> " + ln for ln in orig_body.splitlines())
        plain_body = f"{body}\n\nW dniu {orig_date} {orig_from} napisał(a):\n{quoted_plain}\n"

        msg = EmailMessage()
        msg["From"] = cfg["address"]
        msg["To"] = to_addr
        if cc_list:
            msg["Cc"] = ", ".join(cc_list)
        msg["Subject"] = subject
        msg["Date"] = formatdate(localtime=True)
        msg["Message-ID"] = make_msgid(domain=cfg["address"].split("@", 1)[-1])
        if orig_msgid:
            msg["In-Reply-To"] = orig_msgid
            msg["References"] = (orig_refs + " " + orig_msgid).strip() if orig_refs else orig_msgid

        if html:
            msg.set_content(plain_body)
            quoted_html = orig_body.replace("<", "&lt;").replace(">", "&gt;").replace("\n", "<br>")
            html_body = (f"<div>{body.replace(chr(10), '<br>')}</div>"
                         f"<br><blockquote style='border-left:2px solid #ccc;padding-left:8px;color:#555'>"
                         f"W dniu {orig_date} {orig_from} napisał(a):<br>{quoted_html}</blockquote>")
            msg.add_alternative(html_body, subtype="html")
        else:
            msg.set_content(plain_body)

        _smtp_send(cfg, msg)
        cc_info = f" cc={','.join(cc_list)}" if cc_list else ""
        return f"Odpisano na '{orig_subject}' do {to_addr}{cc_info}"
    except Exception as e:
        return f"BŁĄD odpowiedzi: {e}"
    finally:
        if m is not None:
            try: m.logout()
            except Exception: pass


def email_mark_read(uid: str, read: bool = True) -> str:
    """Oznacza maila jako przeczytany (read=True) lub nieprzeczytany (read=False)."""
    cfg = _load_email_config()
    if not cfg:
        return "BŁĄD: konto email nie skonfigurowane"
    m = None
    try:
        m = _imap_connect(cfg)
        m.select("INBOX")
        flag_op = "+FLAGS" if read else "-FLAGS"
        typ, _ = m.uid("store", uid.encode(), flag_op, "(\\Seen)")
        if typ != "OK":
            return f"BŁĄD: IMAP store zwrócił {typ}"
        return f"UID {uid} → {'przeczytany' if read else 'nieprzeczytany'}"
    except Exception as e:
        return f"BŁĄD: {e}"
    finally:
        if m is not None:
            try: m.logout()
            except Exception: pass


def email_delete(uid: str) -> str:
    """Przenosi maila do kosza (iCloud: 'Deleted Messages', inne: 'Trash'). Operacja jest odwracalna —
    użytkownik może wyciągnąć z kosza w kliencie. ZAWSZE potwierdź z użytkownikiem przed usunięciem."""
    cfg = _load_email_config()
    if not cfg:
        return "BŁĄD: konto email nie skonfigurowane"
    trash_candidates = ["Deleted Messages", "[Gmail]/Trash", "Trash", "Kosz"]
    m = None
    try:
        m = _imap_connect(cfg)
        m.select("INBOX")
        moved = False
        for box in trash_candidates:
            try:
                typ, _ = m.uid("move", uid.encode(), f'"{box}"')
                if typ == "OK":
                    moved = True
                    break
            except Exception:
                continue
        if not moved:
            # Fallback: copy + flag deleted + expunge
            for box in trash_candidates:
                try:
                    typ, _ = m.uid("copy", uid.encode(), f'"{box}"')
                    if typ == "OK":
                        m.uid("store", uid.encode(), "+FLAGS", "(\\Deleted)")
                        m.expunge()
                        moved = True
                        break
                except Exception:
                    continue
        if not moved:
            return f"BŁĄD: nie znaleziono folderu kosza ({', '.join(trash_candidates)})"
        return f"UID {uid} przeniesiony do kosza"
    except Exception as e:
        return f"BŁĄD: {e}"
    finally:
        if m is not None:
            try: m.logout()
            except Exception: pass


# ---------- KALENDARZ I REMINDERS (iCloud CalDAV) ----------

LOCAL_TZ = tz.gettz("Europe/Warsaw")
_caldav_client_cache: dict = {}


def _icloud_creds() -> tuple[str, str]:
    cfg = _load_email_config()
    if not cfg:
        raise RuntimeError("Brak konfiguracji email — uruchom setup_email.py i wybierz iCloud")
    if cfg.get("provider") != "iCloud":
        raise RuntimeError(f"Konfiguracja email jest dla {cfg.get('provider')}, nie iCloud — CalDAV wymaga iCloud")
    pw = _email_password(cfg["address"])
    return cfg["address"], pw


def _caldav_principal():
    if "principal" not in _caldav_client_cache:
        addr, pw = _icloud_creds()
        client = caldav.DAVClient(url="https://caldav.icloud.com/", username=addr, password=pw)
        _caldav_client_cache["principal"] = client.principal()
    return _caldav_client_cache["principal"]


def _parse_dt(s: str) -> datetime:
    dt = date_parser.parse(s)
    if dt.tzinfo is None:
        dt = dt.replace(tzinfo=LOCAL_TZ)
    return dt


def _find_calendar(name: str | None, want_todos: bool = False):
    principal = _caldav_principal()
    cals = principal.calendars()
    if name:
        for c in cals:
            if (c.name or "").lower() == name.lower():
                return c
    # Auto-pick — kalendarze z VTODO dla reminderów, inne dla wydarzeń
    for c in cals:
        try:
            comps = c.get_supported_components()
        except Exception:
            comps = []
        if want_todos and "VTODO" in comps:
            return c
        if not want_todos and "VEVENT" in comps:
            return c
    return cals[0] if cals else None


def calendar_list_calendars() -> str:
    """Listuje wszystkie kalendarze i listy zadań w iCloud użytkownika."""
    try:
        cals = _caldav_principal().calendars()
        out = []
        for c in cals:
            try:
                comps = ",".join(c.get_supported_components())
            except Exception:
                comps = "?"
            out.append(f"  · {c.name} [{comps}]")
        return "Kalendarze:\n" + "\n".join(out) if out else "Brak kalendarzy"
    except Exception as e:
        return f"BŁĄD: {e}"


def calendar_list_events(start: str, end: str, calendar_name: str = "") -> str:
    """Listuje wydarzenia z kalendarza w zakresie dat. start, end w formacie ISO 8601
    (np. '2026-05-13T00:00:00'). calendar_name opcjonalne — domyślnie wszystkie kalendarze."""
    try:
        start_dt = _parse_dt(start)
        end_dt = _parse_dt(end)
        principal = _caldav_principal()
        cals = principal.calendars()
        if calendar_name:
            cals = [c for c in cals if (c.name or "").lower() == calendar_name.lower()]
        out = []
        for cal in cals:
            try:
                comps = cal.get_supported_components()
                if "VEVENT" not in comps:
                    continue
            except Exception:
                pass
            try:
                events = cal.search(start=start_dt, end=end_dt, event=True, expand=True)
            except Exception:
                continue
            for ev in events:
                ical = ev.icalendar_instance
                for comp in ical.walk("VEVENT"):
                    summary = str(comp.get("summary", "(bez tytułu)"))
                    dt = comp.get("dtstart").dt
                    dt_str = dt.strftime("%Y-%m-%d %H:%M") if isinstance(dt, datetime) else str(dt)
                    loc = comp.get("location")
                    uid = str(comp.get("uid", ""))
                    parts = [f"  {dt_str} | {summary} [{cal.name}]"]
                    if loc:
                        parts.append(f"    📍 {loc}")
                    parts.append(f"    uid: {uid}")
                    out.append("\n".join(parts))
        return "\n".join(out) if out else f"Brak wydarzeń między {start} a {end}"
    except Exception as e:
        return f"BŁĄD: {e}"


def calendar_create_event(title: str, start: str, end: str = "",
                          location: str = "", notes: str = "",
                          calendar_name: str = "") -> str:
    """Tworzy wydarzenie w kalendarzu iCloud. start/end w ISO 8601 ('2026-05-15T14:00:00').
    Jeśli end pusty — wydarzenie trwa 60 minut. calendar_name opcjonalne (auto-wybór jeśli brak)."""
    try:
        start_dt = _parse_dt(start)
        end_dt = _parse_dt(end) if end else start_dt + timedelta(hours=1)
        cal = _find_calendar(calendar_name or None, want_todos=False)
        if not cal:
            return "BŁĄD: nie znaleziono żadnego kalendarza"
        kwargs = {"dtstart": start_dt, "dtend": end_dt, "summary": title}
        if location:
            kwargs["location"] = location
        if notes:
            kwargs["description"] = notes
        ev = cal.save_event(**kwargs)
        return f"Utworzono '{title}' {start_dt.strftime('%Y-%m-%d %H:%M')} w '{cal.name}'"
    except Exception as e:
        return f"BŁĄD: {e}"


def calendar_delete_event(event_uid: str) -> str:
    """Usuwa wydarzenie po UID (z calendar_list_events). Operacja nieodwracalna."""
    try:
        for cal in _caldav_principal().calendars():
            try:
                ev = cal.event_by_uid(event_uid)
                title = ""
                for comp in ev.icalendar_instance.walk("VEVENT"):
                    title = str(comp.get("summary", ""))
                ev.delete()
                return f"Usunięto: {title}"
            except Exception:
                continue
        return f"Nie znaleziono wydarzenia o UID {event_uid}"
    except Exception as e:
        return f"BŁĄD: {e}"


def reminders_list(list_name: str = "", only_pending: bool = True) -> str:
    """Listuje przypomnienia/zadania. list_name opcjonalne (domyślnie wszystkie listy).
    only_pending=True (domyślnie) — tylko nieukończone."""
    try:
        principal = _caldav_principal()
        cals = principal.calendars()
        if list_name:
            cals = [c for c in cals if (c.name or "").lower() == list_name.lower()]
        out = []
        for cal in cals:
            try:
                comps = cal.get_supported_components()
                if "VTODO" not in comps:
                    continue
            except Exception:
                continue
            try:
                todos = cal.todos(include_completed=not only_pending)
            except Exception:
                continue
            for todo in todos:
                for comp in todo.icalendar_instance.walk("VTODO"):
                    summary = str(comp.get("summary", "(bez tytułu)"))
                    status = str(comp.get("status", "")).lower()
                    due = comp.get("due")
                    due_str = ""
                    if due:
                        d = due.dt
                        due_str = f" → {d.strftime('%Y-%m-%d %H:%M') if isinstance(d, datetime) else d}"
                    mark = "✓" if status == "completed" else "○"
                    uid = str(comp.get("uid", ""))
                    out.append(f"  {mark} {summary}{due_str} [{cal.name}] uid:{uid}")
        return "\n".join(out) if out else "Brak przypomnień" + (" (nieukończonych)" if only_pending else "")
    except Exception as e:
        return f"BŁĄD: {e}"


def reminders_create(title: str, due: str = "", notes: str = "", list_name: str = "") -> str:
    """Tworzy przypomnienie. due opcjonalne — ISO 8601 dla daty/czasu. list_name opcjonalne."""
    try:
        cal = _find_calendar(list_name or None, want_todos=True)
        if not cal:
            return "BŁĄD: nie znaleziono listy zadań"
        kwargs = {"summary": title}
        if due:
            kwargs["due"] = _parse_dt(due)
        if notes:
            kwargs["description"] = notes
        cal.save_todo(**kwargs)
        suffix = f" na {kwargs['due'].strftime('%Y-%m-%d %H:%M')}" if "due" in kwargs else ""
        return f"Dodano: '{title}'{suffix} w '{cal.name}'"
    except Exception as e:
        return f"BŁĄD: {e}"


def reminders_complete(reminder_uid: str) -> str:
    """Oznacza przypomnienie jako ukończone (po UID z reminders_list)."""
    try:
        for cal in _caldav_principal().calendars():
            try:
                comps = cal.get_supported_components()
                if "VTODO" not in comps:
                    continue
            except Exception:
                continue
            try:
                todo = cal.todo_by_uid(reminder_uid)
                todo.complete()
                return "Oznaczono jako ukończone"
            except Exception:
                continue
        return f"Nie znaleziono przypomnienia o UID {reminder_uid}"
    except Exception as e:
        return f"BŁĄD: {e}"


def current_datetime() -> str:
    """Zwraca aktualną datę i czas (Europe/Warsaw) w ISO 8601. Używaj zawsze gdy użytkownik
    mówi 'jutro', 'za 2 godziny', 'w piątek' itp. — żeby przeliczyć na konkretną datę."""
    return datetime.now(LOCAL_TZ).isoformat()


# ---------- YOUTUBE / WEB ----------

def youtube_search(query: str, limit: int = 5) -> str:
    """Wyszukuje filmy na YouTube i zwraca tytuły, kanały, czas trwania, URL.
    Używaj gdy użytkownik chce coś obejrzeć na konkretny temat — najpierw search, potem
    open_url z najlepiej dopasowanym wynikiem."""
    import re
    url = f"https://www.youtube.com/results?search_query={urllib.parse.quote(query)}"
    try:
        r = requests.get(url, headers={
            "User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 Chrome/126.0",
            "Accept-Language": "pl-PL,pl;q=0.9,en;q=0.8",
        }, timeout=15)
        ids, seen = [], set()
        for m in re.finditer(r'"videoId":"([a-zA-Z0-9_-]{11})"', r.text):
            vid = m.group(1)
            if vid not in seen:
                seen.add(vid)
                ids.append(vid)
            if len(ids) >= limit * 3:
                break
        results = []
        for vid in ids:
            idx = r.text.find(f'"videoId":"{vid}"')
            chunk = r.text[idx:idx+3000]
            tm = re.search(r'"title":\{"runs":\[\{"text":"([^"]+)"', chunk)
            cm = re.search(r'"longBylineText":\{"runs":\[\{"text":"([^"]+)"', chunk)
            dm = re.search(r'"lengthText":\{.{0,500}?"simpleText":"([^"]+)"', chunk, re.DOTALL)
            if tm:
                title = tm.group(1)
                ch = cm.group(1) if cm else "?"
                dur = dm.group(1) if dm else "?"
                results.append(f"  · {title} ({ch}, {dur})\n    https://www.youtube.com/watch?v={vid}")
            if len(results) >= limit:
                break
        return "\n".join(results) if results else "Brak wyników"
    except Exception as e:
        return f"BŁĄD: {e}"


def safari_open_tabs(urls: list[str], new_window: bool = True) -> str:
    """Otwiera listę URL-i jako karty w Safari. new_window=True (domyślnie) — w nowym oknie,
    False — dokleja karty do bieżącego okna. Używaj zawsze gdy chcesz pokazać wiele rzeczy
    naraz (atrakcje turystyczne, porównanie ofert, etc.)."""
    if not urls:
        return "BŁĄD: pusta lista URL"
    safe = [u.replace('"', '\\"') for u in urls]
    if new_window:
        lines = ['tell application "Safari"', 'activate',
                 f'make new document with properties {{URL:"{safe[0]}"}}']
        for u in safe[1:]:
            lines.append(f'tell front window to make new tab with properties {{URL:"{u}"}}')
    else:
        lines = ['tell application "Safari"', 'activate']
        for u in safe:
            lines.append(f'tell front window to make new tab with properties {{URL:"{u}"}}')
    lines.append('end tell')
    run_applescript("\n".join(lines))
    return f"Otwarto {len(urls)} kart w Safari"


# ---------- TRYB SKUPIENIA ----------

def list_running_apps() -> str:
    """Listuje aktualnie otwarte aplikacje GUI (te w Docku/menubarze, bez procesów tła).
    Użyj przed pytaniem 'co wyłączyć' — zobacz co aktualnie jest uruchomione."""
    script = 'tell application "System Events" to get name of every process whose background only is false'
    out = run_applescript(script)
    apps = [a.strip() for a in out.split(",") if a.strip()]
    return "\n".join(f"  · {a}" for a in apps) if apps else "(brak)"


def quit_apps(app_names: list[str]) -> str:
    """Zamyka wiele aplikacji naraz. Lista nazw aplikacji (np. ['Discord', 'Slack', 'Messenger'])."""
    closed, failed = [], []
    for app in app_names:
        try:
            r = subprocess.run(
                ["osascript", "-e", f'tell application "{app}" to quit'],
                capture_output=True, text=True, timeout=5,
            )
            if r.returncode == 0:
                closed.append(app)
            else:
                failed.append(app)
        except Exception:
            failed.append(app)
    parts = []
    if closed:
        parts.append(f"Zamknięto: {', '.join(closed)}")
    if failed:
        parts.append(f"Nie udało się: {', '.join(failed)}")
    return ". ".join(parts) or "(nic nie zamknięto)"


def focus_on(duration_minutes: int = 60) -> str:
    """Włącza tryb skupienia (Do Not Disturb) na podany czas. Wymaga Shortcut o nazwie
    'Jarvis Focus On' w aplikacji Skróty (Set Focus → Do Not Disturb → For X Minutes).
    Jeśli skrót nie istnieje, fallback przez AppleScript Control Center."""
    r = subprocess.run(["shortcuts", "run", "Jarvis Focus On"], capture_output=True, text=True, timeout=10)
    if r.returncode == 0:
        return f"Skupienie włączone na {duration_minutes} min"
    return ("Skupienie nie włączone — utwórz Shortcut 'Jarvis Focus On' w app Skróty: "
            "Set Focus → Do Not Disturb → For 1 Hour. Potem działa automatycznie.")


def focus_off() -> str:
    """Wyłącza tryb skupienia. Wymaga Shortcut 'Jarvis Focus Off' (Set Focus → Off)."""
    r = subprocess.run(["shortcuts", "run", "Jarvis Focus Off"], capture_output=True, text=True, timeout=10)
    if r.returncode == 0:
        return "Skupienie wyłączone"
    return "Skupienie nie wyłączone — utwórz Shortcut 'Jarvis Focus Off' (Set Focus → Off)."


# ---------- PODRÓŻE ----------

def flight_search_open(origin: str, destination: str, date: str, return_date: str = "") -> str:
    """Otwiera Google Flights z wyszukiwaniem. origin/destination — kody IATA (WAW, MAD, JFK)
    lub nazwy miast. date i return_date w formacie YYYY-MM-DD (return opcjonalny dla one-way)."""
    q = f"Flights from {origin} to {destination} on {date}"
    if return_date:
        q += f" returning {return_date}"
    url = f"https://www.google.com/travel/flights?q={urllib.parse.quote(q)}"
    subprocess.run(["open", url])
    return f"Google Flights: {origin} → {destination} ({date}{' / ' + return_date if return_date else ''})"


def train_search_pl(origin: str, destination: str, date: str, time: str = "08:00") -> str:
    """Otwiera rozkład PKP. origin/destination — nazwy stacji (Warszawa Centralna, Kraków Główny).
    date w formacie YYYY-MM-DD, time w HH:MM. Dla połączeń krajowych w Polsce."""
    try:
        d_dmY = datetime.fromisoformat(date).strftime("%d.%m.%Y")
    except Exception:
        d_dmY = date
    url = (f"https://rozklad-pkp.pl/?st1={urllib.parse.quote(origin)}"
           f"&st2={urllib.parse.quote(destination)}&data={d_dmY}&godz={time}")
    subprocess.run(["open", url])
    return f"PKP: {origin} → {destination} ({d_dmY} {time})"


def hotel_search_open(destination: str, checkin: str, checkout: str, adults: int = 2) -> str:
    """Otwiera Booking.com z wyszukiwaniem hoteli. destination — miasto, checkin/checkout YYYY-MM-DD."""
    url = (f"https://www.booking.com/searchresults.html?ss={urllib.parse.quote(destination)}"
           f"&checkin={checkin}&checkout={checkout}&group_adults={adults}")
    subprocess.run(["open", url])
    return f"Booking: {destination} ({checkin} → {checkout}, {adults} os.)"


def maps_attractions(destination: str) -> str:
    """Otwiera Google Maps z wyszukiwaniem atrakcji w danym mieście."""
    url = f"https://www.google.com/maps/search/{urllib.parse.quote('top attractions in ' + destination)}"
    subprocess.run(["open", url])
    return f"Maps: atrakcje w {destination}"


# ---------- WYSZUKIWANIE PLIKÓW (rozszerzone) ----------

def find_file_smart(query: str, kind: str = "", search_content: bool = False,
                    recent_days: int = 0, scope: str = "") -> str:
    """Inteligentne wyszukiwanie plików przez Spotlight z filtrami.
    query — fragment nazwy lub treści.
    kind opcjonalnie: 'pdf' | 'image' | 'video' | 'audio' | 'doc' | 'spreadsheet' | 'app' | 'folder'.
    search_content=True — szuka też w treści plików (nie tylko po nazwie).
    recent_days — tylko pliki zmodyfikowane w ostatnich N dniach (0 = wszystkie).
    scope — opcjonalna ścieżka do ograniczenia (np. '~/Documents')."""
    parts = []
    if search_content:
        parts.append(f'(kMDItemDisplayName == "*{query}*"cd || kMDItemTextContent == "*{query}*"cd)')
    else:
        parts.append(f'kMDItemDisplayName == "*{query}*"cd')
    kind_map = {
        "pdf": "kMDItemContentType == 'com.adobe.pdf'",
        "image": "kMDItemContentTypeTree == 'public.image'",
        "video": "kMDItemContentTypeTree == 'public.movie'",
        "audio": "kMDItemContentTypeTree == 'public.audio'",
        "doc": "kMDItemContentTypeTree == 'public.text'",
        "spreadsheet": "kMDItemContentTypeTree == 'public.spreadsheet'",
        "app": "kMDItemContentType == 'com.apple.application-bundle'",
        "folder": "kMDItemKind == 'Folder'",
    }
    if kind in kind_map:
        parts.append(kind_map[kind])
    if recent_days > 0:
        parts.append(f"kMDItemFSContentChangeDate >= $time.today(-{recent_days})")
    full_query = " && ".join(parts)
    cmd = ["mdfind", full_query]
    if scope:
        cmd += ["-onlyin", os.path.expanduser(scope)]
    try:
        result = subprocess.run(cmd, capture_output=True, text=True, timeout=20)
        lines = result.stdout.strip().splitlines()
        if not lines:
            return f"Brak wyników dla '{query}'" + (f" w {scope}" if scope else "")
        return "\n".join(lines[:30]) + (f"\n... (+{len(lines)-30} więcej)" if len(lines) > 30 else "")
    except Exception as e:
        return f"BŁĄD: {e}"


# ---------- USTAWIENIA SYSTEMOWE (audio, video, sieć, bluetooth) ----------

def _wifi_iface() -> str:
    """Znajduje nazwę interfejsu Wi-Fi (en0, en1, ...)."""
    out = subprocess.run(["networksetup", "-listallhardwareports"], capture_output=True, text=True).stdout
    in_wifi = False
    for line in out.splitlines():
        if "Wi-Fi" in line or "AirPort" in line:
            in_wifi = True
        elif in_wifi and "Device:" in line:
            return line.split(":", 1)[1].strip()
    return "en0"


# --- Audio ---

def volume_set(level: int) -> str:
    """Ustawia głośność wyjścia audio. level: 0-100."""
    level = max(0, min(100, int(level)))
    subprocess.run(["osascript", "-e", f"set volume output volume {level}"])
    return f"Głośność: {level}%"


def volume_status() -> str:
    """Aktualna głośność, mute, urządzenie wyjściowe."""
    info = subprocess.run(
        ["osascript", "-e", "get volume settings"], capture_output=True, text=True
    ).stdout.strip()
    device = subprocess.run(
        ["SwitchAudioSource", "-c", "-t", "output"], capture_output=True, text=True
    ).stdout.strip()
    return f"{info}\nUrządzenie: {device}"


def volume_mute(muted: bool) -> str:
    """Wycisza (True) lub odcisza (False) wyjście audio."""
    val = "true" if muted else "false"
    subprocess.run(["osascript", "-e", f"set volume with output muted {val}"]) if muted else \
        subprocess.run(["osascript", "-e", f"set volume without output muted"])
    return f"Wyciszenie: {'on' if muted else 'off'}"


def audio_output_list() -> str:
    """Listuje dostępne urządzenia wyjścia audio (głośniki, słuchawki, AirPods, HDMI...)."""
    r = subprocess.run(["SwitchAudioSource", "-a", "-t", "output"], capture_output=True, text=True)
    return r.stdout.strip() if r.returncode == 0 else "BŁĄD: brak SwitchAudioSource (brew install switchaudio-osx)"


def audio_output_set(device: str) -> str:
    """Przełącza wyjście audio na podane urządzenie (nazwa z audio_output_list)."""
    r = subprocess.run(["SwitchAudioSource", "-s", device], capture_output=True, text=True)
    if r.returncode != 0:
        return f"BŁĄD: {r.stderr.strip() or 'nie udało się przełączyć'}"
    return f"Wyjście audio: {device}"


# --- Display / Brightness / Dark mode ---

def brightness_change(steps: int) -> str:
    """Zmienia jasność ekranu skokowo (±). steps to liczba kroków: dodatnia = jaśniej, ujemna = ciemniej.
    Każdy krok to ~6%. UWAGA: na Apple Silicon nie da się ustawić absolutnej jasności bez płatnych narzędzi —
    używamy klawiszy F1/F2 systemowo. Dla 'maks' użyj steps=20, dla 'minimum' steps=-20."""
    key_code = 144 if steps > 0 else 145  # F14/F15 — brightness up/down
    for _ in range(abs(int(steps))):
        subprocess.run(["osascript", "-e", f'tell application "System Events" to key code {key_code}'])
    return f"Jasność: {'+' if steps > 0 else ''}{steps} kroków"


def dark_mode(state: str) -> str:
    """Zmienia tryb jasny/ciemny. state: 'on' (ciemny) | 'off' (jasny) | 'toggle'."""
    if state == "toggle":
        script = 'tell app "System Events" to tell appearance preferences to set dark mode to not dark mode'
    else:
        val = "true" if state == "on" else "false"
        script = f'tell app "System Events" to tell appearance preferences to set dark mode to {val}'
    return run_applescript(script) or f"Tryb ciemny: {state}"


def screen_sleep() -> str:
    """Wygasza ekran (display sleep) bez usypiania komputera."""
    subprocess.run(["pmset", "displaysleepnow"])
    return "Ekran wygaszony"


def screen_lock() -> str:
    """Blokuje ekran (wymaga hasła do odblokowania)."""
    subprocess.run(["pmset", "displaysleepnow"])
    subprocess.run(["osascript", "-e", 'tell application "System Events" to keystroke "q" using {control down, command down}'])
    return "Ekran zablokowany"


def system_sleep() -> str:
    """Usypia komputer."""
    subprocess.run(["pmset", "sleepnow"])
    return "Usypianie..."


# --- WiFi ---

def wifi_toggle(state: str) -> str:
    """Włącza/wyłącza WiFi. state: 'on' | 'off'."""
    iface = _wifi_iface()
    subprocess.run(["networksetup", "-setairportpower", iface, state])
    return f"WiFi: {state} ({iface})"


def wifi_status() -> str:
    """Status WiFi: aktualna sieć, sygnał, IP."""
    iface = _wifi_iface()
    ssid = subprocess.run(["networksetup", "-getairportnetwork", iface], capture_output=True, text=True).stdout.strip()
    ip = subprocess.run(["ipconfig", "getifaddr", iface], capture_output=True, text=True).stdout.strip() or "(brak)"
    power = subprocess.run(["networksetup", "-getairportpower", iface], capture_output=True, text=True).stdout.strip()
    return f"{power}\n{ssid}\nIP: {ip}"


def wifi_list_networks() -> str:
    """Skanuje dostępne sieci WiFi w okolicy."""
    iface = _wifi_iface()
    r = subprocess.run(
        ["/System/Library/PrivateFrameworks/Apple80211.framework/Versions/Current/Resources/airport", iface, "-s"],
        capture_output=True, text=True, timeout=20,
    )
    if r.returncode != 0 or not r.stdout.strip():
        # Tahoe wycofał airport — fallback przez wdutil
        r = subprocess.run(["wdutil", "info"], capture_output=True, text=True, timeout=10)
        return r.stdout[:3000] if r.returncode == 0 else "BŁĄD: nie mogę zeskanować sieci"
    return r.stdout[:3000]


def wifi_connect(ssid: str, password: str = "") -> str:
    """Łączy z siecią WiFi. ssid — nazwa sieci. password — hasło (puste dla otwartej)."""
    iface = _wifi_iface()
    cmd = ["networksetup", "-setairportnetwork", iface, ssid]
    if password:
        cmd.append(password)
    r = subprocess.run(cmd, capture_output=True, text=True, timeout=30)
    return r.stdout.strip() or r.stderr.strip() or f"Łączenie z {ssid}..."


# --- Bluetooth ---

def bluetooth_toggle(state: str) -> str:
    """Włącza/wyłącza Bluetooth. state: 'on' | 'off'. Wymaga blueutil (brew install blueutil)."""
    val = "1" if state == "on" else "0"
    r = subprocess.run(["blueutil", "--power", val], capture_output=True, text=True)
    if r.returncode != 0:
        return "BŁĄD: brak 'blueutil' (brew install blueutil)"
    return f"Bluetooth: {state}"


def bluetooth_status() -> str:
    """Status Bluetooth: zasilanie + lista sparowanych urządzeń."""
    power = subprocess.run(["blueutil", "--power"], capture_output=True, text=True).stdout.strip()
    paired = subprocess.run(["blueutil", "--paired", "--format", "json"], capture_output=True, text=True).stdout
    try:
        devices = json.loads(paired)
        lines = [f"Zasilanie: {'on' if power == '1' else 'off'}", f"Sparowane ({len(devices)}):"]
        for d in devices:
            connected = "● " if d.get("connected") else "○ "
            lines.append(f"  {connected}{d.get('name', '?')} ({d.get('address', '?')})")
        return "\n".join(lines)
    except Exception:
        return f"power={power}\n{paired}"


def bluetooth_connect(device_name_or_address: str) -> str:
    """Łączy ze sparowanym urządzeniem Bluetooth (nazwa lub MAC)."""
    r = subprocess.run(["blueutil", "--connect", device_name_or_address], capture_output=True, text=True, timeout=30)
    if r.returncode != 0:
        return f"BŁĄD: {r.stderr.strip() or 'nie połączono'}"
    return f"Połączono z {device_name_or_address}"


def bluetooth_disconnect(device_name_or_address: str) -> str:
    """Rozłącza urządzenie Bluetooth."""
    r = subprocess.run(["blueutil", "--disconnect", device_name_or_address], capture_output=True, text=True, timeout=15)
    if r.returncode != 0:
        return f"BŁĄD: {r.stderr.strip()}"
    return f"Rozłączono {device_name_or_address}"


# --- Bateria, sieć ogólna ---

def battery_status() -> str:
    """Stan baterii: % naładowania, czas pozostały, czy ładuje."""
    r = subprocess.run(["pmset", "-g", "batt"], capture_output=True, text=True)
    return r.stdout.strip()


def network_info() -> str:
    """Informacje o połączeniu sieciowym: interfejsy, IP, brama, DNS."""
    iface = _wifi_iface()
    parts = [f"=== {iface} (WiFi) ==="]
    parts.append(subprocess.run(["ifconfig", iface], capture_output=True, text=True).stdout.strip()[:500])
    parts.append("\n=== Brama ===")
    parts.append(subprocess.run(["route", "-n", "get", "default"], capture_output=True, text=True).stdout.strip())
    parts.append("\n=== DNS ===")
    parts.append(subprocess.run(["scutil", "--dns"], capture_output=True, text=True).stdout[:500])
    return "\n".join(parts)


# ---------- ZDROWIE I TRENINGI (Apple Health export) ----------

_HK_METRIC_MAP = {
    "HKQuantityTypeIdentifierStepCount": ("steps", "sum"),
    "HKQuantityTypeIdentifierHeartRate": ("heart_rate", "avg"),
    "HKQuantityTypeIdentifierRestingHeartRate": ("resting_heart_rate", "avg"),
    "HKQuantityTypeIdentifierActiveEnergyBurned": ("active_calories", "sum"),
    "HKQuantityTypeIdentifierBasalEnergyBurned": ("basal_calories", "sum"),
    "HKQuantityTypeIdentifierDistanceWalkingRunning": ("distance_km", "sum"),
    "HKQuantityTypeIdentifierDistanceCycling": ("cycling_km", "sum"),
    "HKQuantityTypeIdentifierFlightsClimbed": ("flights", "sum"),
    "HKQuantityTypeIdentifierBodyMass": ("weight_kg", "avg"),
    "HKQuantityTypeIdentifierBodyFatPercentage": ("body_fat_pct", "avg"),
    "HKQuantityTypeIdentifierHeartRateVariabilitySDNN": ("hrv_ms", "avg"),
    "HKQuantityTypeIdentifierVO2Max": ("vo2max", "avg"),
    "HKQuantityTypeIdentifierOxygenSaturation": ("spo2", "avg"),
    "HKQuantityTypeIdentifierAppleExerciseTime": ("exercise_min", "sum"),
    "HKQuantityTypeIdentifierAppleStandTime": ("stand_min", "sum"),
    "HKCategoryTypeIdentifierSleepAnalysis": ("sleep_hours", "sum_special"),
}

_HK_WORKOUT_MAP = {
    "HKWorkoutActivityTypeRunning": "bieganie",
    "HKWorkoutActivityTypeCycling": "rower",
    "HKWorkoutActivityTypeWalking": "spacer",
    "HKWorkoutActivityTypeFunctionalStrengthTraining": "siłownia",
    "HKWorkoutActivityTypeTraditionalStrengthTraining": "siłownia",
    "HKWorkoutActivityTypeYoga": "joga",
    "HKWorkoutActivityTypeSwimming": "pływanie",
    "HKWorkoutActivityTypeHiking": "wędrówka",
    "HKWorkoutActivityTypeMixedCardio": "cardio",
    "HKWorkoutActivityTypeRowing": "wioślarstwo",
    "HKWorkoutActivityTypeHighIntensityIntervalTraining": "HIIT",
    "HKWorkoutActivityTypeOther": "inne",
}


def health_setup_guide() -> str:
    """Pełna instrukcja jak wyeksportować dane z Apple Health i załadować do Jarvisa.
    Pokazuj zawsze gdy użytkownik chce coś wiedzieć o zdrowiu a danych jeszcze nie ma."""
    return """JAK WYEKSPORTOWAĆ DANE ZDROWOTNE Z iPhone:

1. Otwórz aplikację 'Zdrowie' (Health) na iPhone
2. Tap zdjęcie profilowe / inicjały w prawym górnym rogu
3. Scroll na sam dół → 'Eksportuj wszystkie dane Zdrowia'
4. Tap 'Eksportuj' → poczekaj 1-3 min na przygotowanie pliku
5. Wybierz sposób przesłania na Maca:
   · AirDrop → Mac → plik wyląduje w ~/Downloads/export.zip
   · iCloud Drive (Pliki → Zachowaj w → iCloud) → ~/Library/Mobile Documents/com~apple~CloudDocs/
   · Mail do siebie → pobierz na Macu

6. W Jarvisie powiedz: 'załaduj dane zdrowotne'
   (Jarvis sprawdzi domyślnie ~/Downloads/export.zip)

Eksport zawiera WSZYSTKIE dane: kroki, tętno, sen, treningi, waga, HRV, VO2Max,
SpO2, ekspozycja słońce, audio dB, czas wstawania itd. Plik 50-500 MB,
parsowanie 1-5 min. Dane zostają lokalnie na Macu, NIE wysyłają się nigdzie."""


def health_status() -> str:
    """Status danych zdrowotnych: czy załadowane, kiedy ostatni eksport, ile dni z danymi."""
    if not HEALTH_SUMMARY_PATH.exists():
        return "Brak danych. Pokaż użytkownikowi `health_setup_guide` i poproś o eksport."
    try:
        d = json.loads(HEALTH_SUMMARY_PATH.read_text())
        daily = d.get("daily", {})
        wks = d.get("workouts", [])
        latest = max(daily.keys()) if daily else "?"
        oldest = min(daily.keys()) if daily else "?"
        return (f"Dane: {len(daily)} dni ({oldest} → {latest}), {len(wks)} treningów. "
                f"Eksport załadowany: {d.get('export_date', '?')[:10]}")
    except Exception as e:
        return f"BŁĄD: {e}"


def health_load(export_zip_path: str = "~/Downloads/export.zip") -> str:
    """Ładuje eksport Apple Health (export.zip z iPhone). Parsuje XML strumieniowo,
    zapisuje agregaty dzienne jako JSON w ~/.jarvis/health/. Trwa 1-5 min dla dużych plików.
    Po załadowaniu używaj health_summary / health_workouts / health_metric."""
    import xml.etree.ElementTree as ET
    import zipfile
    from collections import defaultdict
    p = Path(os.path.expanduser(export_zip_path))
    if not p.exists():
        return f"BŁĄD: nie znaleziono {p}. Sprawdź ścieżkę lub pokaż health_setup_guide."
    try:
        with zipfile.ZipFile(p) as z:
            xml_name = next(
                (n for n in z.namelist() if n.endswith("export.xml") and "cda" not in n.lower()),
                None,
            )
            if not xml_name:
                return "BŁĄD: brak export.xml w ZIP"
            daily_aggs = defaultdict(lambda: defaultdict(list))
            workouts = []
            with z.open(xml_name) as f:
                for event, elem in ET.iterparse(f, events=("end",)):
                    if elem.tag == "Record":
                        rtype = elem.get("type", "")
                        info = _HK_METRIC_MAP.get(rtype)
                        if info:
                            metric, _ = info
                            try:
                                if metric == "sleep_hours":
                                    # categorical — kategoria 'InBed' lub 'Asleep'
                                    val = elem.get("value", "")
                                    if "Asleep" in val:
                                        s = elem.get("startDate", "")
                                        e = elem.get("endDate", "")
                                        if s and e:
                                            from datetime import datetime as _dt
                                            dt_s = _dt.strptime(s[:19], "%Y-%m-%d %H:%M:%S")
                                            dt_e = _dt.strptime(e[:19], "%Y-%m-%d %H:%M:%S")
                                            hours = (dt_e - dt_s).total_seconds() / 3600
                                            date_str = s[:10]
                                            daily_aggs[date_str][metric].append(hours)
                                else:
                                    value = float(elem.get("value", 0))
                                    date_str = elem.get("startDate", "")[:10]
                                    if date_str:
                                        daily_aggs[date_str][metric].append(value)
                            except (TypeError, ValueError):
                                pass
                        elem.clear()
                    elif elem.tag == "Workout":
                        wtype_raw = elem.get("workoutActivityType", "")
                        wtype = _HK_WORKOUT_MAP.get(
                            wtype_raw, wtype_raw.replace("HKWorkoutActivityType", "").lower(),
                        )
                        try:
                            workouts.append({
                                "type": wtype,
                                "duration_min": round(float(elem.get("duration", 0)), 1),
                                "distance_km": round(float(elem.get("totalDistance", 0)), 2),
                                "calories": round(float(elem.get("totalEnergyBurned", 0)), 0),
                                "start": elem.get("startDate", ""),
                                "end": elem.get("endDate", ""),
                            })
                        except (TypeError, ValueError):
                            pass
                        elem.clear()
        daily = {}
        for date_str, metrics in daily_aggs.items():
            daily[date_str] = {}
            for metric, values in metrics.items():
                if not values:
                    continue
                _, agg = _HK_METRIC_MAP[next(k for k, v in _HK_METRIC_MAP.items() if v[0] == metric)]
                if agg == "avg":
                    daily[date_str][metric] = round(sum(values) / len(values), 2)
                else:
                    daily[date_str][metric] = round(sum(values), 2)
        workouts.sort(key=lambda w: w["start"], reverse=True)
        summary = {
            "export_date": datetime.now(LOCAL_TZ).isoformat(),
            "daily": daily,
            "workouts": workouts[:1000],
        }
        HEALTH_SUMMARY_PATH.write_text(json.dumps(summary, ensure_ascii=False, indent=2))
        return f"Załadowano: {len(daily)} dni z danymi, {len(workouts)} treningów"
    except Exception as e:
        return f"BŁĄD: {e}"


def _load_health() -> dict:
    if not HEALTH_SUMMARY_PATH.exists():
        return {}
    try:
        return json.loads(HEALTH_SUMMARY_PATH.read_text())
    except Exception:
        return {}


def health_summary(days: int = 7) -> str:
    """Podsumowanie zdrowia za ostatnie N dni: kroki, kalorie, sen, tętno, treningi.
    Domyślnie 7 dni — dla 'dziś' użyj days=1, 'miesiąc' days=30."""
    from collections import defaultdict
    data = _load_health()
    if not data:
        return "Brak danych — pokaż health_setup_guide"
    cutoff = (datetime.now(LOCAL_TZ) - timedelta(days=days)).strftime("%Y-%m-%d")
    daily = data.get("daily", {})
    in_range = {d: m for d, m in daily.items() if d >= cutoff}
    if not in_range:
        return f"Brak danych z ostatnich {days} dni (najnowsze: {max(daily.keys()) if daily else '?'})"
    agg = defaultdict(list)
    for metrics in in_range.values():
        for k, v in metrics.items():
            if v is not None:
                agg[k].append(v)
    parts = [f"=== Zdrowie — ostatnie {days} dni ({len(in_range)} dni z danymi) ==="]
    if "steps" in agg:
        parts.append(f"  👟 Kroki: ~{int(sum(agg['steps'])/len(agg['steps']))}/dzień (suma {int(sum(agg['steps']))})")
    if "active_calories" in agg:
        parts.append(f"  🔥 Kalorie aktywne: ~{int(sum(agg['active_calories'])/len(agg['active_calories']))}/dzień")
    if "distance_km" in agg:
        parts.append(f"  📏 Dystans (chód/bieg): {sum(agg['distance_km']):.1f} km łącznie")
    if "exercise_min" in agg:
        parts.append(f"  💪 Czas ćwiczeń: {int(sum(agg['exercise_min']))} min łącznie")
    if "sleep_hours" in agg:
        parts.append(f"  😴 Sen: ~{sum(agg['sleep_hours'])/len(agg['sleep_hours']):.1f} h/noc")
    if "heart_rate" in agg:
        parts.append(f"  ❤️ Tętno: ~{int(sum(agg['heart_rate'])/len(agg['heart_rate']))} bpm (zakres {int(min(agg['heart_rate']))}-{int(max(agg['heart_rate']))})")
    if "resting_heart_rate" in agg:
        parts.append(f"  💤 Tętno spoczynkowe: ~{int(sum(agg['resting_heart_rate'])/len(agg['resting_heart_rate']))} bpm")
    if "weight_kg" in agg:
        parts.append(f"  ⚖️ Waga: {agg['weight_kg'][-1]:.1f} kg")
    if "vo2max" in agg:
        parts.append(f"  🫁 VO2Max: {agg['vo2max'][-1]:.1f}")
    workouts = [w for w in data.get("workouts", []) if w.get("start", "")[:10] >= cutoff]
    if workouts:
        types = defaultdict(int)
        for w in workouts:
            types[w["type"]] += 1
        parts.append(f"  🏋️ Treningi ({len(workouts)}): " + ", ".join(f"{t}×{c}" for t, c in sorted(types.items(), key=lambda x: -x[1])))
    return "\n".join(parts)


def health_workouts(days: int = 30, activity_type: str = "") -> str:
    """Lista treningów za ostatnie N dni. activity_type opcjonalnie ('bieganie', 'rower',
    'siłownia', 'spacer', 'joga', 'pływanie', 'HIIT', 'cardio')."""
    data = _load_health()
    if not data:
        return "Brak danych — pokaż health_setup_guide"
    cutoff = (datetime.now(LOCAL_TZ) - timedelta(days=days)).strftime("%Y-%m-%d")
    workouts = [w for w in data.get("workouts", []) if w.get("start", "")[:10] >= cutoff]
    if activity_type:
        workouts = [w for w in workouts if activity_type.lower() in w.get("type", "").lower()]
    if not workouts:
        return f"Brak treningów{(' typu '+activity_type) if activity_type else ''} w ostatnich {days} dniach"
    parts = [f"Treningi z {days} dni ({len(workouts)}):"]
    for w in workouts[:30]:
        date = w.get("start", "")[:10]
        bits = [f"{int(w.get('duration_min', 0))} min"]
        if w.get("distance_km", 0) > 0:
            bits.append(f"{w['distance_km']:.1f} km")
        if w.get("calories", 0) > 0:
            bits.append(f"{int(w['calories'])} kcal")
        parts.append(f"  {date} | {w['type']:12s} | " + ", ".join(bits))
    if len(workouts) > 30:
        parts.append(f"  ... +{len(workouts)-30} więcej")
    return "\n".join(parts)


def health_metric(metric: str, days: int = 7) -> str:
    """Konkretna metryka za ostatnie N dni — szereg dzienny + statystyki.
    Dostępne: steps, heart_rate, resting_heart_rate, sleep_hours, active_calories,
    distance_km, cycling_km, flights, weight_kg, body_fat_pct, hrv_ms, vo2max, spo2,
    exercise_min, stand_min."""
    data = _load_health()
    if not data:
        return "Brak danych — pokaż health_setup_guide"
    cutoff = (datetime.now(LOCAL_TZ) - timedelta(days=days)).strftime("%Y-%m-%d")
    daily = data.get("daily", {})
    series = []
    for date_str in sorted(daily.keys()):
        if date_str < cutoff:
            continue
        v = daily[date_str].get(metric)
        if v is not None:
            series.append((date_str, v))
    if not series:
        return f"Brak danych dla '{metric}' w ostatnich {days} dniach"
    parts = [f"=== {metric} (ostatnie {days} dni) ==="]
    for date_str, v in series:
        parts.append(f"  {date_str}: {v}")
    nums = [v for _, v in series]
    parts.append(f"\n  średnia: {sum(nums)/len(nums):.2f}")
    parts.append(f"  min: {min(nums):.2f}, max: {max(nums):.2f}")
    parts.append(f"  łącznie: {sum(nums):.2f}")
    return "\n".join(parts)


# ---------- APPLE NOTES ----------

def _notes_run(script: str) -> str:
    r = subprocess.run(["osascript", "-e", script], capture_output=True, text=True, timeout=20)
    if r.returncode != 0:
        return f"BŁĄD: {r.stderr.strip()}"
    return r.stdout.strip()


def notes_list(folder: str = "", limit: int = 50) -> str:
    """Listuje notatki z aplikacji Notes (tytuły + data modyfikacji). folder opcjonalny —
    nazwa folderu/listy. limit ogranicza liczbę zwracanych pozycji (domyślnie 50)."""
    if folder:
        scope = f'folder "{folder}"'
    else:
        scope = "every note"
    script = f'''
    tell application "Notes"
        set out to ""
        set theNotes to {scope}
        set cnt to 0
        repeat with n in theNotes
            if cnt < {limit} then
                set out to out & (name of n) & " | " & (modification date of n as string) & linefeed
                set cnt to cnt + 1
            end if
        end repeat
        return out
    end tell
    '''
    res = _notes_run(script)
    return res or "(brak notatek)"


def notes_search(query: str, limit: int = 20) -> str:
    """Wyszukuje notatki po treści (case-insensitive). Zwraca tytuły pasujących notatek."""
    q = query.replace('"', '\\"').lower()
    script = f'''
    tell application "Notes"
        set out to ""
        set cnt to 0
        repeat with n in every note
            if cnt < {limit} then
                set body to (plaintext of n) as string
                if body contains "{q}" or (name of n as string) contains "{q}" then
                    set out to out & (name of n) & linefeed
                    set cnt to cnt + 1
                end if
            end if
        end repeat
        return out
    end tell
    '''
    res = _notes_run(script)
    return res or f"(brak wyników dla '{query}')"


def notes_read(title: str) -> str:
    """Czyta pełną treść notatki po tytule (dokładne dopasowanie, jeśli brak — częściowe)."""
    t = title.replace('"', '\\"')
    script = f'''
    tell application "Notes"
        set target to missing value
        repeat with n in every note
            if (name of n as string) is "{t}" then
                set target to n
                exit repeat
            end if
        end repeat
        if target is missing value then
            repeat with n in every note
                if (name of n as string) contains "{t}" then
                    set target to n
                    exit repeat
                end if
            end repeat
        end if
        if target is missing value then return "BRAK: nie znaleziono notatki"
        return (name of target) & linefeed & "---" & linefeed & (plaintext of target)
    end tell
    '''
    return _notes_run(script)


def notes_create(title: str, body: str = "", folder: str = "") -> str:
    """Tworzy nową notatkę w aplikacji Notes. folder opcjonalny — gdy podany, notatka trafi
    do tego folderu (musi istnieć)."""
    t = title.replace('"', '\\"').replace("\\", "\\\\")
    b = body.replace('"', '\\"').replace("\\", "\\\\").replace("\n", "<br>")
    body_html = f"<h1>{t}</h1><div>{b}</div>"
    if folder:
        f = folder.replace('"', '\\"')
        script = f'''
        tell application "Notes"
            make new note at folder "{f}" with properties {{name:"{t}", body:"{body_html}"}}
            return "Utworzono w folderze {f}: {t}"
        end tell
        '''
    else:
        script = f'''
        tell application "Notes"
            make new note with properties {{name:"{t}", body:"{body_html}"}}
            return "Utworzono: {t}"
        end tell
        '''
    return _notes_run(script)


# ---------- iPHONE BRIDGE ----------
# Apple ogranicza co Mac może z iPhonem. Realnie: push przez ntfy.sh + Shortcuts via iCloud.

NTFY_BASE = "https://ntfy.sh"


def _ntfy_topic() -> str | None:
    mem = _load_memory()
    return mem.get("aliases", {}).get("ntfy_topic", {}).get("value")


def iphone_setup_ntfy(topic: str) -> str:
    """Zapisuje topic ntfy.sh do pamięci. Topic — dowolny unikalny string (np. 'grzegorz-jarvis-xK7m').
    Pobierz appkę 'ntfy' z App Store, subskrybuj ten sam topic na iPhonie. Powiadomienia z Jarvisa
    będą wpadać jak natywne push."""
    mem = _load_memory()
    mem.setdefault("aliases", {})["ntfy_topic"] = {"value": topic, "kind": "config"}
    _save_memory(mem)
    test = iphone_notify("Jarvis połączony", title="Setup OK")
    return f"Topic zapisany: {topic}\nTest push: {test}"


def iphone_notify(message: str, title: str = "Jarvis",
                  click_url: str = "", priority: str = "default",
                  tags: str = "") -> str:
    """Wysyła push notification na iPhone'a przez ntfy.sh.
    priority: 'min' | 'low' | 'default' | 'high' | 'urgent'.
    click_url — opcjonalny URL otwierany po stuknięciu w powiadomienie.
    tags — emoji/etykiety oddzielone przecinkami (np. 'rocket,fire')."""
    topic = _ntfy_topic()
    if not topic:
        return "BŁĄD: brak topicu ntfy. Użyj iphone_setup_ntfy(topic) najpierw."
    headers = {"Title": title, "Priority": priority}
    if click_url:
        headers["Click"] = click_url
    if tags:
        headers["Tags"] = tags
    try:
        r = requests.post(f"{NTFY_BASE}/{topic}", data=message.encode("utf-8"),
                          headers=headers, timeout=10)
        if r.status_code == 200:
            return f"Wysłano push do iPhone (topic: {topic})"
        return f"BŁĄD HTTP {r.status_code}: {r.text[:200]}"
    except Exception as e:
        return f"BŁĄD: {e}"


def iphone_open_url(url: str, title: str = "Otwórz na iPhonie") -> str:
    """Wysyła powiadomienie na iPhone'a z URL-em — stuknięcie w powiadomienie otwiera link
    bezpośrednio na telefonie. Wymaga iphone_setup_ntfy najpierw."""
    return iphone_notify(f"Stuknij żeby otworzyć: {url}", title=title, click_url=url, tags="link")


def iphone_send_to_clipboard(text: str) -> str:
    """Kopiuje tekst do schowka — Universal Clipboard automatycznie zsynchronizuje na iPhonie
    (jeśli oba urządzenia są na tym samym Apple ID i Bluetooth/WiFi). Trwa ok. 3-5 sekund."""
    res = set_clipboard(text)
    return f"{res}\n(Universal Clipboard zsynchronizuje na iPhone w ~3s — wklej tam ⌘V/długie stuknięcie)"


def iphone_run_shortcut(name: str, input: str = "") -> str:
    """Uruchamia Shortcut zsynchronizowany przez iCloud. Działa NA MACU — jeśli skrót zawiera
    akcje tylko-iOS (np. dostęp do baterii iPhone'a), padnie. Skrót musi mieć akcje
    macOS-kompatybilne (np. 'Sterowanie Mój dom', 'Wyślij iMessage', 'Otwórz URL').

    Dla akcji TYLKO-iOS: ustaw na iPhonie Automatyzację Osobistą wyzwalaną HTTP/webhook,
    i wywołaj ją z Maca przez web_fetch(URL_webhook)."""
    return hk_run(name, input)


def iphone_message_self(message: str, title: str = "Jarvis") -> str:
    """Wysyła iMessage do samego użytkownika (na jego numer z pamięci 'mój numer').
    To NATYWNY push iOS — leci natychmiast, niezależnie od trybów oszczędzania, działa
    w Apple Watch, samochodzie itd. Format: '[title] message'.

    Preferowana metoda powiadomień iPhone gdy ntfy nie działa instant na iOS."""
    mem = _load_memory()
    num = mem.get("aliases", {}).get("mój numer", {}).get("value")
    if not num:
        return ("BŁĄD: brak 'mój numer' w pamięci. Powiedz: 'zapamiętaj że mój numer to +48...' "
                "(z prefiksem kraju, np. +48729100505).")
    body = f"📱 {title}\n{message}" if title and title != "Jarvis" else message
    return send_imessage(num, body)


def iphone_setup_guide() -> str:
    """Pełna instrukcja jak skonfigurować bridge Mac↔iPhone w Jarvisie."""
    return """=== JAK POŁĄCZYĆ JARVIS Z iPHONE ===

CO DZIAŁA OUT-OF-THE-BOX (bez setupu):
  • iCloud sync: Kalendarz/Reminders/Notes/Contacts — działa od razu
  • Universal Clipboard: copy na Macu → wklej na iPhone (auto, ~3s)
  • iMessage: send_imessage(numer, treść) trafia też na iPhone'a
  • FaceTime: make_facetime_call

KROK 1 — PUSH NOTIFICATIONS NA iPHONE (ntfy.sh):
  1. Pobierz darmową appkę 'ntfy' z App Store (Play Store dla Androida)
  2. Wymyśl unikalny topic, np. 'grzegorz-jarvis-X9k3mP' (im dłuższy tym lepiej — to klucz!)
  3. W appce ntfy → Subscribe → wpisz ten topic
  4. W Jarvisie: powiedz "ustaw ntfy topic na grzegorz-jarvis-X9k3mP"
     (wywoła iphone_setup_ntfy)
  5. Test: "wyślij mi push że hello" → iphone_notify("hello")

KROK 2 — OTWIERANIE URL NA iPHONE:
  Gdy ntfy działa: "otwórz mi to na telefonie: https://..."
  → iphone_open_url(url) wysyła push z klikalnym URL

KROK 3 — AKCJE TYLKO-iOS (np. odczyt baterii, lokalizacja, sterowanie apkami):
  Apple nie pozwala na to przez API. Workaround:
  a) Na iPhonie utwórz Skrót, np. 'Get Battery Level'
  b) W Skrócie dodaj akcję 'Get Contents of URL' (POST do Twojego endpointu)
  c) Ustaw Automatyzację Osobistą: trigger = NFC tag / time / webhook
  d) Jarvis może wywołać webhook (web_fetch URL) → iPhone wykona Skrót

KROK 4 — SHORTCUTS KOMPATYBILNE Z MAC:
  Skróty z iCloud z akcjami macOS-kompatybilnymi (HomeKit, iMessage, URL):
  → hk_list_shortcuts() i hk_run(name)

CZEGO SIĘ NIE DA bez jailbreaka:
  • czytać/sterować apkami iOS (Spotify, Mapy, Banki)
  • robić zrzutów ekranu iPhone'a
  • czytać baterii iPhone'a w czasie rzeczywistym (workaround: KROK 3)
  • lokalizacji Find My (Apple zablokowała API)
"""


# ---------- MACRO MODES (tryby kontekstu) ----------

MODES_PATH = JARVIS_DIR / "modes.json"

DEFAULT_MODES = {
    "praca": {
        "apps_quit": ["Discord", "Messenger", "Spotify"],
        "dark_mode": "off",
        "shortcuts": ["Jarvis Focus On"],
        "notify": True,
    },
    "relax": {
        "apps_quit": ["Xcode", "Terminal"],
        "dark_mode": "on",
        "music": "",
        "brightness": -3,
        "notify": True,
    },
    "sen": {
        "shortcuts": [],
        "dark_mode": "on",
        "brightness": -10,
        "screen_sleep": True,
        "notify": False,
    },
}


def _load_modes() -> dict:
    if not MODES_PATH.exists():
        MODES_PATH.write_text(json.dumps(DEFAULT_MODES, ensure_ascii=False, indent=2))
        return DEFAULT_MODES.copy()
    try:
        return json.loads(MODES_PATH.read_text())
    except Exception:
        return DEFAULT_MODES.copy()


def _save_modes(modes: dict) -> None:
    MODES_PATH.write_text(json.dumps(modes, ensure_ascii=False, indent=2))


def mode_list() -> str:
    """Listuje dostępne tryby (macro). Pokazuje co każdy robi."""
    modes = _load_modes()
    if not modes:
        return "Brak zdefiniowanych trybów."
    parts = []
    for name, cfg in modes.items():
        actions = []
        if cfg.get("apps_open"): actions.append(f"otwórz: {', '.join(cfg['apps_open'])}")
        if cfg.get("apps_quit"):
            v = cfg["apps_quit"]
            actions.append(f"zamknij: {'WSZYSTKO' if v == 'all' else ', '.join(v)}")
        if "dark_mode" in cfg: actions.append(f"dark_mode={cfg['dark_mode']}")
        if cfg.get("audio_output"): actions.append(f"audio→{cfg['audio_output']}")
        if cfg.get("music"): actions.append(f"muzyka: {cfg['music']}")
        if "brightness" in cfg: actions.append(f"jasność {cfg['brightness']:+d}")
        if "volume" in cfg: actions.append(f"głośność={cfg['volume']}")
        if cfg.get("shortcuts"): actions.append(f"skróty: {', '.join(cfg['shortcuts'])}")
        if cfg.get("screen_sleep"): actions.append("uśpij ekran")
        parts.append(f"  • {name}: {'; '.join(actions) or '(pusty)'}")
    return "=== TRYBY ===\n" + "\n".join(parts)


def mode_set(name: str) -> str:
    """Uruchamia tryb (macro) po nazwie. Wykonuje wszystkie skonfigurowane akcje sekwencyjnie."""
    modes = _load_modes()
    name = name.lower()
    if name not in modes:
        avail = ", ".join(modes.keys())
        return f"Nieznany tryb '{name}'. Dostępne: {avail}"
    cfg = modes[name]
    results = []

    if cfg.get("apps_open"):
        for app in cfg["apps_open"]:
            results.append(f"open {app}: {open_app(app)}")

    if cfg.get("apps_quit"):
        v = cfg["apps_quit"]
        if v == "all":
            running = list_running_apps()
            keep = {"Finder", "Skróty", "Jarvis", "Nemo"}
            apps = [a.strip() for a in running.splitlines() if a.strip() and a.strip() not in keep]
        else:
            apps = v
        if apps:
            results.append(f"quit {len(apps)} apps: {quit_apps(apps)}")

    if "dark_mode" in cfg:
        results.append(f"dark_mode: {dark_mode(cfg['dark_mode'])}")

    if cfg.get("audio_output"):
        results.append(f"audio: {audio_output_set(cfg['audio_output'])}")

    if cfg.get("music"):
        results.append(f"music: {play_music_playlist(cfg['music'])}")

    if "brightness" in cfg:
        results.append(f"brightness: {brightness_change(cfg['brightness'])}")

    if "volume" in cfg:
        results.append(f"volume: {volume_set(cfg['volume'])}")

    if cfg.get("shortcuts"):
        for s in cfg["shortcuts"]:
            r = subprocess.run(["shortcuts", "run", s], capture_output=True, text=True, timeout=15)
            results.append(f"shortcut '{s}': {'OK' if r.returncode == 0 else 'BŁĄD: ' + r.stderr.strip()}")

    if cfg.get("screen_sleep"):
        results.append(f"screen_sleep: {screen_sleep()}")

    if cfg.get("notify", True):
        notify("Tryb aktywowany", f"→ {name}")

    return f"=== Tryb '{name}' włączony ===\n" + "\n".join(results)


def mode_edit(name: str, config_json: str) -> str:
    """Dodaje/aktualizuje tryb. config_json to JSON z konfiguracją.
    Klucze: apps_open(list), apps_quit(list|'all'), dark_mode('on'|'off'|'toggle'),
    audio_output(str), music(str), brightness(int delta), volume(int 0-100),
    shortcuts(list of shortcut names), screen_sleep(bool), notify(bool)."""
    try:
        cfg = json.loads(config_json)
    except Exception as e:
        return f"BŁĄD: niepoprawny JSON ({e})"
    if not isinstance(cfg, dict):
        return "BŁĄD: config musi być obiektem JSON"
    modes = _load_modes()
    modes[name.lower()] = cfg
    _save_modes(modes)
    return f"OK — tryb '{name}' zapisany."


def mode_delete(name: str) -> str:
    """Usuwa tryb po nazwie."""
    modes = _load_modes()
    if name.lower() not in modes:
        return f"Tryb '{name}' nie istnieje."
    del modes[name.lower()]
    _save_modes(modes)
    return f"Tryb '{name}' usunięty."


# ---------- HOMEKIT (via Shortcuts.app) ----------
# HomeKit nie ma publicznego API do sterowania z aplikacji innych niż Apple.
# Workaround: tworzysz Shortcuty w app Skróty (Control Home → włącz światło / scena / itp.),
# a Jarvis je uruchamia po nazwie.


def hk_list_shortcuts(filter: str = "") -> str:
    """Listuje wszystkie skróty z aplikacji Skróty (Shortcuts.app). filter — opcjonalny fragment
    nazwy (np. 'Home', 'HK', 'Światło'). Przydatne żeby zobaczyć jakie HomeKit-akcje masz dostępne."""
    r = subprocess.run(["shortcuts", "list"], capture_output=True, text=True, timeout=10)
    if r.returncode != 0:
        return f"BŁĄD: {r.stderr.strip()}"
    lines = [l for l in r.stdout.strip().splitlines() if l]
    if filter:
        f = filter.lower()
        lines = [l for l in lines if f in l.lower()]
    if not lines:
        return f"Brak skrótów{' pasujących do ' + repr(filter) if filter else ''}."
    return "\n".join(f"  {l}" for l in lines)


def hk_run(name: str, input: str = "") -> str:
    """Uruchamia skrót z aplikacji Skróty po nazwie (np. 'Włącz światło w salonie').
    input — opcjonalna wartość przekazana do skrótu (np. '50' dla brightness)."""
    cmd = ["shortcuts", "run", name]
    if input:
        cmd += ["--input-path", "-"]
    try:
        r = subprocess.run(
            cmd,
            input=input if input else None,
            capture_output=True, text=True, timeout=30,
        )
        if r.returncode == 0:
            out = r.stdout.strip()
            return f"OK — uruchomiono '{name}'" + (f" → {out}" if out else "")
        return f"BŁĄD ({r.returncode}): {r.stderr.strip() or 'nieznany'}. Czy skrót '{name}' istnieje?"
    except subprocess.TimeoutExpired:
        return f"BŁĄD: timeout (>30s) przy uruchamianiu '{name}'"


def hk_setup_guide() -> str:
    """Zwraca instrukcję jak skonfigurować HomeKit dla Jarvisa (jakie Shortcuty utworzyć)."""
    return """=== JAK USTAWIĆ HOMEKIT W JARVISIE ===

HomeKit nie ma publicznego API → Jarvis steruje przez aplikację Skróty.

KROKI:
1. Otwórz aplikację Skróty na Macu/iPhone (sync iCloud).
2. Dla każdej akcji HomeKit utwórz osobny Skrót:
   - akcja: 'Sterowanie Mój dom' (Control Home)
   - wybierz urządzenie/scenę
   - nazwij sensownie, najlepiej z prefiksem, np.:
       'Home: Światło Salon On'
       'Home: Światło Salon Off'
       'Home: Scena Wieczór'
       'Home: Wszystko Off'
3. Synchronizacja — Skróty z iCloud są dostępne na każdym urządzeniu.

JAK Z TEGO KORZYSTAĆ:
- `hk_list_shortcuts('Home:')` — pokazuje wszystkie HomeKit-skróty
- `hk_run('Home: Światło Salon On')` — wykonuje

DLA SCEN Z PARAMETREM (np. brightness):
- Stwórz Skrót przyjmujący input (Receive Number from Quick Actions)
- Użyj inputa w 'Set Brightness'
- Wywołaj: `hk_run('Home: Dim Salon', input='30')`
"""


# ---------- WEB AUTOMATION (Playwright) ----------

WEB_SCREENSHOTS = JARVIS_DIR / "screenshots"
WEB_SCREENSHOTS.mkdir(exist_ok=True)

_pw_state: dict = {"pw": None, "browser": None, "context": None, "page": None}


def _pw_page(headless: bool = False):
    """Zwraca aktywną stronę Playwright. Tworzy browser/page przy pierwszym wywołaniu."""
    from playwright.sync_api import sync_playwright
    if _pw_state["page"] is not None:
        return _pw_state["page"]
    pw = sync_playwright().start()
    browser = pw.chromium.launch(headless=headless)
    context = browser.new_context(viewport={"width": 1280, "height": 800})
    page = context.new_page()
    _pw_state.update({"pw": pw, "browser": browser, "context": context, "page": page})
    return page


def web_open(url: str, headless: bool = False) -> str:
    """Otwiera URL w sterowanym browserze (Playwright Chromium). headless=False (domyślnie) —
    widać okno. Sesja browsera jest trzymana między wywołaniami, kolejne wywołania używają
    tej samej zakładki. Użyj web_close() żeby zamknąć."""
    try:
        page = _pw_page(headless=headless)
        page.goto(url, wait_until="domcontentloaded", timeout=20000)
        return f"OK — otwarto {url} (title: '{page.title()}')"
    except Exception as e:
        return f"BŁĄD: {e}"


def web_click(selector: str, timeout: int = 5000) -> str:
    """Klika element na otwartej stronie. selector — CSS selector lub 'text=...' dla tekstu.
    Wymaga wcześniejszego web_open()."""
    if _pw_state["page"] is None:
        return "BŁĄD: brak otwartej strony. Użyj web_open(url) najpierw."
    try:
        _pw_state["page"].click(selector, timeout=timeout)
        return f"OK — kliknięto '{selector}'"
    except Exception as e:
        return f"BŁĄD: {e}"


def web_fill(selector: str, value: str, timeout: int = 5000) -> str:
    """Wpisuje value do pola formularza pasującego do selectora (input/textarea).
    Wymaga wcześniejszego web_open()."""
    if _pw_state["page"] is None:
        return "BŁĄD: brak otwartej strony. Użyj web_open(url) najpierw."
    try:
        _pw_state["page"].fill(selector, value, timeout=timeout)
        return f"OK — wypełniono '{selector}' wartością ({len(value)} znaków)"
    except Exception as e:
        return f"BŁĄD: {e}"


def web_get_text(selector: str = "body", max_chars: int = 5000) -> str:
    """Wyciąga tekst (innerText) z elementu na stronie. selector domyślnie 'body' (cała strona).
    Wymaga wcześniejszego web_open()."""
    if _pw_state["page"] is None:
        return "BŁĄD: brak otwartej strony. Użyj web_open(url) najpierw."
    try:
        txt = _pw_state["page"].inner_text(selector, timeout=5000)
        return txt[:max_chars] + (f"\n...[obcięto, łącznie {len(txt)} znaków]" if len(txt) > max_chars else "")
    except Exception as e:
        return f"BŁĄD: {e}"


def web_screenshot(full_page: bool = True) -> str:
    """Robi screenshot otwartej strony. Zapisuje do ~/.jarvis/screenshots/web_TIMESTAMP.png.
    full_page=True — cała strona (scroll), False — tylko viewport."""
    if _pw_state["page"] is None:
        return "BŁĄD: brak otwartej strony. Użyj web_open(url) najpierw."
    ts = datetime.now(LOCAL_TZ).strftime("%Y%m%d_%H%M%S")
    path = WEB_SCREENSHOTS / f"web_{ts}.png"
    try:
        _pw_state["page"].screenshot(path=str(path), full_page=full_page)
        return f"Screenshot zapisany: {path}"
    except Exception as e:
        return f"BŁĄD: {e}"


def web_press(key: str) -> str:
    """Wciska klawisz na aktywnej stronie (np. 'Enter', 'Tab', 'Escape', 'Control+A')."""
    if _pw_state["page"] is None:
        return "BŁĄD: brak otwartej strony."
    try:
        _pw_state["page"].keyboard.press(key)
        return f"OK — wciśnięto {key}"
    except Exception as e:
        return f"BŁĄD: {e}"


def web_eval(js: str) -> str:
    """Wykonuje JavaScript na otwartej stronie. Zwraca wynik (zserializowany do stringa).
    Przykład: web_eval('document.title') albo web_eval('document.querySelectorAll(\"a\").length')."""
    if _pw_state["page"] is None:
        return "BŁĄD: brak otwartej strony."
    try:
        result = _pw_state["page"].evaluate(js)
        return str(result)
    except Exception as e:
        return f"BŁĄD: {e}"


def web_url() -> str:
    """Zwraca aktualny URL otwartej strony i jej tytuł."""
    if _pw_state["page"] is None:
        return "(brak otwartej strony)"
    p = _pw_state["page"]
    return f"{p.url}  —  '{p.title()}'"


def web_close() -> str:
    """Zamyka browser Playwright i zwalnia zasoby."""
    try:
        if _pw_state["context"]:
            _pw_state["context"].close()
        if _pw_state["browser"]:
            _pw_state["browser"].close()
        if _pw_state["pw"]:
            _pw_state["pw"].stop()
    except Exception:
        pass
    _pw_state.update({"pw": None, "browser": None, "context": None, "page": None})
    return "Browser zamknięty."


# ---------- TIMERS (Mac native + iPhone via iMessage trigger) ----------

TIMERS_PATH = JARVIS_DIR / "active_timers.json"


def _load_timers_list() -> list:
    if not TIMERS_PATH.exists():
        return []
    try:
        return json.loads(TIMERS_PATH.read_text())
    except Exception:
        return []


def _save_timers_list(timers: list) -> None:
    TIMERS_PATH.write_text(json.dumps(timers, ensure_ascii=False, indent=2))


def timer_mac(minutes: float, label: str = "Timer", sound: str = "Glass") -> str:
    """Ustawia timer na MacBooku — po upływie czasu odtwarza dźwięk + pokazuje notification
    + mówi etykietę przez 'say'. Działa w tle, przeżywa zamknięcie Jarvisa.

    minutes — czas w minutach (ułamki OK: 0.5 = 30s).
    label — co timer ma przypomnieć (np. 'wyjmij ciasto', 'pora na kawę').
    sound — systemowy dźwięk: Glass, Ping, Hero, Sosumi, Submarine, Tink, Pop, Funk, Bottle."""
    seconds = int(minutes * 60)
    if seconds < 1:
        return "BŁĄD: minimum 0.02 minuty (~1s)."
    timer_id = datetime.now(LOCAL_TZ).strftime("%H%M%S") + f"_{int(minutes)}m"
    safe_label = (label or "Timer").replace('"', "'").replace("`", "'")

    script = (
        f"sleep {seconds}\n"
        f"afplay /System/Library/Sounds/{sound}.aiff &\n"
        f"osascript -e 'display notification \"{safe_label}\" "
        f"with title \"⏰ Timer ({minutes} min)\" sound name \"{sound}\"'\n"
        f"say \"{safe_label}\"\n"
    )
    proc = subprocess.Popen(
        ["/bin/zsh", "-c", script],
        stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
        start_new_session=True,
    )

    timers = _load_timers_list()
    fires_at = (datetime.now(LOCAL_TZ) + timedelta(seconds=seconds)).isoformat()
    timers.append({
        "id": timer_id, "label": label, "minutes": minutes,
        "fires_at": fires_at, "pid": proc.pid, "platform": "mac",
    })
    _save_timers_list(timers)
    h = (fires_at[11:16])
    return f"Timer '{safe_label}' na Macu — zadzwoni o {h} (za {minutes} min). ID: {timer_id}"


def timer_iphone(minutes: int, label: str = "") -> str:
    """Ustawia timer na iPhonie przez Personal Automation. Wymaga jednorazowego setupu na iPhonie
    (zobacz: timer_iphone_setup_guide). Po setupie Mac wysyła iMessage 'JARVIS_TIMER:N' i iPhone
    automatycznie uruchamia timer w aplikacji Zegar.

    Bez setupu zachowuje się jak zwykły reminder (iMessage informacyjny)."""
    mem = _load_memory()
    num = mem.get("aliases", {}).get("mój numer", {}).get("value")
    if not num:
        return "BŁĄD: brak 'mój numer' w pamięci. Powiedz 'zapamiętaj że mój numer to +48...'."
    safe_label = (label or "Timer").replace(":", "-")
    msg = f"JARVIS_TIMER:{int(minutes)}:{safe_label}"
    res = send_imessage(num, msg)
    return (f"iMessage wysłany: '{msg}'.\n"
            f"  → Jeśli ustawiłeś Personal Automation na iPhonie, timer właśnie startuje w Zegarze.\n"
            f"  → Jeśli nie — uruchom timer_iphone_setup_guide() żeby zobaczyć instrukcję setupu.")


def timer_iphone_setup_guide() -> str:
    """Instrukcja jak ustawić Personal Automation na iPhonie żeby timer_iphone faktycznie
    uruchamiał timer w aplikacji Zegar (a nie tylko wysyłał iMessage)."""
    return """=== SETUP TIMERA NA iPHONIE PRZEZ JARVISA ===

JEDNORAZOWO (5 minut):

1. iPhone → app 'Skróty' (Shortcuts)
2. Zakładka 'Automatyzacja' (Automation) — dolny pasek
3. ➕ prawy górny róg → 'Utwórz automatyzację osobistą' (Create Personal Automation)
4. Przewiń niżej → wybierz 'Wiadomość' (Message)
   → 'Sender': Dowolny (Any)
   → 'Wiadomość zawiera' (Message Contains): JARVIS_TIMER:
   → Dalej

5. Dodaj akcje (➕ Add Action) w tej kolejności:
   a) 'Pobierz tekst' (Get Text from Input)
   b) 'Match Text' — wzorzec: \\d+(?=:)   (regex)
   c) 'Wybierz z listy' (Get Item from List) → Item at Index → 1
   d) 'Konwertuj tekst' (Convert) → Format: Liczba (Number)
   e) 'Uruchom minutnik' (Start Timer)
      → Duration: stuknij i wybierz 'Number' z magic variable z poprzedniego kroku
      → Unit: Minutes

6. Dalej → wyłącz 'Pytaj przed uruchomieniem' (Ask Before Running)
   → potwierdź 'Nie pytaj' (Don't Ask)
7. Zapisz.

TEST: Powiedz Jarvisowi 'ustaw timer 1 minuta na telefonie'.
   → Jarvis wyśle iMessage 'JARVIS_TIMER:1' do Ciebie samego
   → iPhone od razu uruchomi timer 1 min w app Zegar (czerwona kropka na ikonie)
   → Po 1 minucie zadzwoni alarm

UWAGA: Wymaga iOS 15.4+ (wcześniejsze wersje pytały o potwierdzenie automatyzacji).
"""


def timer_list() -> str:
    """Listuje aktywne timery (Mac). Czyści zakończone."""
    timers = _load_timers_list()
    active = []
    for t in timers:
        if t.get("platform") != "mac":
            active.append(t)
            continue
        try:
            os.kill(t["pid"], 0)
            active.append(t)
        except (ProcessLookupError, PermissionError, OSError):
            pass
    if active != timers:
        _save_timers_list(active)
    if not active:
        return "Brak aktywnych timerów."
    parts = ["=== AKTYWNE TIMERY ==="]
    for t in active:
        h = t["fires_at"][11:16]
        plat = "📱 iPhone" if t.get("platform") == "iphone" else "💻 Mac"
        parts.append(f"  • [{plat}] {t['label']:<25} → {h} (id: {t['id']})")
    return "\n".join(parts)


def timer_cancel(id_or_label: str) -> str:
    """Anuluje timer po ID lub fragmentu etykiety. 'all' = anuluj wszystkie."""
    timers = _load_timers_list()
    if id_or_label.lower() == "all":
        matched = timers
    else:
        q = id_or_label.lower()
        matched = [t for t in timers if t["id"] == id_or_label or q in (t["label"] or "").lower()]
    if not matched:
        return f"Brak timera pasującego do '{id_or_label}'"
    cancelled = []
    for t in matched:
        if t.get("platform") == "mac":
            try:
                os.kill(t["pid"], 9)
            except Exception:
                pass
        cancelled.append(t["label"] or t["id"])
    remaining = [t for t in timers if t not in matched]
    _save_timers_list(remaining)
    return f"Anulowano: {', '.join(cancelled)}"


# ---------- SCHEDULER (proaktywne zadania cron-like) ----------

SCHED_PREFIX = "com.jarvis.sched."
SCHED_DIR_LA = HOME / "Library" / "LaunchAgents"
SCHED_META_DIR = JARVIS_DIR / "schedulers"
SCHED_META_DIR.mkdir(exist_ok=True)

WEEKDAY_MAP = {"sun": 0, "mon": 1, "tue": 2, "wed": 3, "thu": 4, "fri": 5, "sat": 6,
               "pon": 1, "wt": 2, "śr": 3, "sr": 3, "czw": 4, "pt": 5, "sob": 6, "nd": 0}


def _sched_label(label: str) -> str:
    safe = "".join(c if c.isalnum() or c in "-_" else "_" for c in label.lower())
    return f"{SCHED_PREFIX}{safe}"


def _sched_paths(label: str):
    full = _sched_label(label)
    return full, SCHED_DIR_LA / f"{full}.plist", SCHED_META_DIR / f"{full}.sh", SCHED_META_DIR / f"{full}.json"


def _sched_runner(prompt: str, port: int, self_destroy: tuple | None = None) -> str:
    """Generuje skrypt który POST-uje prompt do /chat. self_destroy=(plist, runner, meta) dla one-shot."""
    py_prompt = json.dumps(prompt, ensure_ascii=False)
    script = f'''#!/usr/bin/env python3
import urllib.request, json, sys
data = json.dumps({{"message": {py_prompt}}}).encode("utf-8")
req = urllib.request.Request(
    "http://127.0.0.1:{port}/chat",
    data=data,
    headers={{"Content-Type": "application/json"}},
    method="POST",
)
try:
    with urllib.request.urlopen(req, timeout=180) as r:
        print(r.read().decode("utf-8"))
except Exception as e:
    print(f"ERROR: {{e}}", file=sys.stderr)
'''
    if self_destroy:
        plist, runner, meta = self_destroy
        full_label = _sched_label(meta.stem.replace(SCHED_PREFIX, ""))
        script += f'''
# self-destroy (one-shot)
import os, time, subprocess
time.sleep(2)
subprocess.run(["launchctl", "bootout", f"gui/{{os.getuid()}}/{full_label}"], capture_output=True)
for p in ["{plist}", "{runner}", "{meta}"]:
    try: os.unlink(p)
    except: pass
'''
    return script


def _bootstrap(plist_path) -> tuple[bool, str]:
    uid = os.getuid()
    label = plist_path.stem
    subprocess.run(["launchctl", "bootout", f"gui/{uid}/{label}"], capture_output=True)
    r = subprocess.run(["launchctl", "bootstrap", f"gui/{uid}", str(plist_path)],
                       capture_output=True, text=True)
    return r.returncode == 0, (r.stderr.strip() or r.stdout.strip())


def _calendar_interval_xml(hour: int, minute: int, weekdays: str = "") -> str:
    if not weekdays:
        return (f"    <key>StartCalendarInterval</key>\n"
                f"    <dict>\n"
                f"        <key>Hour</key><integer>{hour}</integer>\n"
                f"        <key>Minute</key><integer>{minute}</integer>\n"
                f"    </dict>")
    wds = []
    for part in weekdays.replace(" ", "").lower().split(","):
        if "-" in part:
            a, b = part.split("-", 1)
            sa, sb = WEEKDAY_MAP.get(a), WEEKDAY_MAP.get(b)
            if sa is None or sb is None:
                continue
            if sa <= sb:
                wds.extend(range(sa, sb + 1))
            else:
                wds.extend(list(range(sa, 7)) + list(range(0, sb + 1)))
        elif part in WEEKDAY_MAP:
            wds.append(WEEKDAY_MAP[part])
    wds = sorted(set(wds))
    if not wds:
        return ""
    blocks = []
    for wd in wds:
        blocks.append(f"        <dict>\n"
                      f"            <key>Weekday</key><integer>{wd}</integer>\n"
                      f"            <key>Hour</key><integer>{hour}</integer>\n"
                      f"            <key>Minute</key><integer>{minute}</integer>\n"
                      f"        </dict>")
    return "    <key>StartCalendarInterval</key>\n    <array>\n" + "\n".join(blocks) + "\n    </array>"


def _build_plist(label_full: str, runner_path, calendar_xml: str) -> str:
    return f'''<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key><string>{label_full}</string>
    <key>ProgramArguments</key>
    <array>
        <string>/usr/bin/env</string>
        <string>python3</string>
        <string>{runner_path}</string>
    </array>
{calendar_xml}
    <key>EnvironmentVariables</key>
    <dict>
        <key>PATH</key><string>/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin</string>
        <key>HOME</key><string>{HOME}</string>
    </dict>
    <key>StandardOutPath</key><string>{JARVIS_DIR}/sched_{label_full}.log</string>
    <key>StandardErrorPath</key><string>{JARVIS_DIR}/sched_{label_full}.err.log</string>
</dict>
</plist>
'''


def schedule_create(label: str, hour: int, minute: int, prompt: str, weekdays: str = "") -> str:
    """Tworzy proaktywny zaplanowany job. Codziennie (lub w wybrane dni) o hour:minute
    wysyła `prompt` do Jarvisa, który go wykona ze wszystkimi narzędziami.

    label — krótka unikalna nazwa (np. 'poranny_push', 'wieczorne_przypomnienie').
    weekdays — opcjonalnie dni tygodnia. Format: 'mon,tue,wed' albo 'mon-fri' albo 'pon,wt,śr'.
               Puste = codziennie. Dostępne: mon/pon, tue/wt, wed/śr, thu/czw, fri/pt, sat/sob, sun/nd.
    prompt — instrukcja, np. 'wyślij mi iMessage z pogodą i powitaniem'."""
    full, plist_path, runner_path, meta_path = _sched_paths(label)
    port = int(os.environ.get("JARVIS_PORT", "8765"))

    runner_path.write_text(_sched_runner(prompt, port))
    runner_path.chmod(0o755)

    cal_xml = _calendar_interval_xml(hour, minute, weekdays)
    if not cal_xml:
        return f"BŁĄD: nie sparsowałem weekdays='{weekdays}'. Użyj np. 'mon-fri' lub 'pon,wt'."

    plist_path.parent.mkdir(parents=True, exist_ok=True)
    plist_path.write_text(_build_plist(full, runner_path, cal_xml))

    meta_path.write_text(json.dumps({
        "label": label, "type": "recurring",
        "hour": hour, "minute": minute, "weekdays": weekdays,
        "prompt": prompt,
        "created": datetime.now(LOCAL_TZ).isoformat(),
    }, ensure_ascii=False, indent=2))

    ok, msg = _bootstrap(plist_path)
    if not ok:
        return f"BŁĄD bootstrap: {msg}"
    when = f"{hour:02d}:{minute:02d}"
    return f"OK — '{label}' {'codziennie' if not weekdays else weekdays} o {when}.\n  → {prompt}"


def schedule_one_shot(when: str, prompt: str, label: str = "") -> str:
    """Jednorazowy zaplanowany job. when: ISO 8601 ('2026-05-17T22:00') albo
    relatywny ('+30m', '+2h', '+1d'). Job uruchomi się raz i sam się usunie."""
    now = datetime.now(LOCAL_TZ)
    when = when.strip()
    if when.startswith("+"):
        body = when[1:]
        unit = body[-1].lower()
        try:
            n = int(body[:-1])
        except ValueError:
            return "BŁĄD: format '+Nh' / '+Nm' / '+Nd' (np. '+30m')."
        if unit == "m": target = now + timedelta(minutes=n)
        elif unit == "h": target = now + timedelta(hours=n)
        elif unit == "d": target = now + timedelta(days=n)
        else: return f"BŁĄD: nieznana jednostka '{unit}' — użyj m/h/d."
    else:
        try:
            target = date_parser.isoparse(when)
            if target.tzinfo is None:
                target = target.replace(tzinfo=LOCAL_TZ)
        except Exception as e:
            return f"BŁĄD: nie sparsowałem '{when}': {e}"

    if target <= now:
        return f"BŁĄD: {target.isoformat()} jest w przeszłości."

    if not label:
        label = f"oneshot_{target.strftime('%Y%m%d_%H%M')}"
    full, plist_path, runner_path, meta_path = _sched_paths(label)
    port = int(os.environ.get("JARVIS_PORT", "8765"))

    runner_path.write_text(_sched_runner(prompt, port, self_destroy=(plist_path, runner_path, meta_path)))
    runner_path.chmod(0o755)

    cal_xml = (f"    <key>StartCalendarInterval</key>\n"
               f"    <dict>\n"
               f"        <key>Year</key><integer>{target.year}</integer>\n"
               f"        <key>Month</key><integer>{target.month}</integer>\n"
               f"        <key>Day</key><integer>{target.day}</integer>\n"
               f"        <key>Hour</key><integer>{target.hour}</integer>\n"
               f"        <key>Minute</key><integer>{target.minute}</integer>\n"
               f"    </dict>")

    plist_path.parent.mkdir(parents=True, exist_ok=True)
    plist_path.write_text(_build_plist(full, runner_path, cal_xml))

    meta_path.write_text(json.dumps({
        "label": label, "type": "one_shot",
        "when": target.isoformat(), "prompt": prompt,
        "created": now.isoformat(),
    }, ensure_ascii=False, indent=2))

    ok, msg = _bootstrap(plist_path)
    if not ok:
        return f"BŁĄD bootstrap: {msg}"
    return f"OK — jednorazowy job '{label}' na {target.strftime('%Y-%m-%d %H:%M')}.\n  → {prompt}"


def schedule_list() -> str:
    """Listuje wszystkie zaplanowane joby (cykliczne + jednorazowe)."""
    items = sorted(SCHED_META_DIR.glob("*.json"))
    if not items:
        return "Brak zaplanowanych jobów."
    parts = ["=== ZAPLANOWANE ==="]
    for p in items:
        try:
            m = json.loads(p.read_text())
            if m.get("type") == "one_shot":
                parts.append(f"  • [1-SHOT] {m['label']:<25} {m['when']}\n      → {m['prompt']}")
            else:
                days = m.get("weekdays") or "codziennie"
                parts.append(f"  • [DAILY]  {m['label']:<25} {days} o {m['hour']:02d}:{m['minute']:02d}\n      → {m['prompt']}")
        except Exception:
            continue
    return "\n".join(parts)


def schedule_delete(label: str) -> str:
    """Usuwa zaplanowany job po nazwie (label)."""
    full, plist_path, runner_path, meta_path = _sched_paths(label)
    uid = os.getuid()
    subprocess.run(["launchctl", "bootout", f"gui/{uid}/{full}"], capture_output=True)
    removed = []
    for f in (plist_path, runner_path, meta_path):
        if f.exists():
            f.unlink()
            removed.append(f.name)
    return f"Usunięto: {', '.join(removed) if removed else '(nic — taki job nie istniał)'}"


# ---------- TIME TRACKING ----------

TIME_LOG = JARVIS_DIR / "time_log.jsonl"
TIME_PLIST = HOME / "Library" / "LaunchAgents" / "com.jarvis.timetracker.plist"
TIME_LABEL = "com.jarvis.timetracker"
TIME_RUNNER = JARVIS_DIR / "timetracker_sample.sh"


def time_active_now() -> str:
    """Zwraca nazwę aktualnie używanej aplikacji (frontmost). Bonus: tytuł aktywnego okna."""
    app = subprocess.run(
        ["osascript", "-e", 'tell application "System Events" to get name of first process whose frontmost is true'],
        capture_output=True, text=True, timeout=5,
    ).stdout.strip()
    if not app:
        return "(brak — nieznana aplikacja)"
    win = subprocess.run(
        ["osascript", "-e",
         f'tell application "System Events" to tell process "{app}" to try\nreturn name of front window\non error\nreturn ""\nend try'],
        capture_output=True, text=True, timeout=5,
    ).stdout.strip()
    return f"{app}" + (f" — {win}" if win else "")


def time_sample_once() -> str:
    """Zapisuje pojedynczą próbkę (frontmost app + timestamp) do time_log.jsonl.
    Wywoływane przez launchd co 60s gdy tracker włączony."""
    app = subprocess.run(
        ["osascript", "-e", 'tell application "System Events" to get name of first process whose frontmost is true'],
        capture_output=True, text=True, timeout=5,
    ).stdout.strip() or "unknown"
    entry = {"ts": datetime.now(LOCAL_TZ).isoformat(), "app": app}
    with open(TIME_LOG, "a", encoding="utf-8") as f:
        f.write(json.dumps(entry, ensure_ascii=False) + "\n")
    return f"{entry['ts']} {app}"


def time_start_tracking() -> str:
    """Uruchamia tracker w tle — co 60s sampluje aktualną aplikację do time_log.jsonl."""
    jarvis_dir = Path(__file__).parent.resolve()
    runner_content = (
        "#!/bin/zsh\n"
        f"export PATH=/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin\n"
        f"cd {jarvis_dir}\n"
        f"{HOME}/jarvis-daemon/.venv/bin/python3 -c "
        f"'import sys; sys.path.insert(0, \"{jarvis_dir}\"); from jarvis import time_sample_once; time_sample_once()'\n"
    )
    TIME_RUNNER.write_text(runner_content)
    TIME_RUNNER.chmod(0o755)

    plist = f"""<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key><string>{TIME_LABEL}</string>
    <key>ProgramArguments</key>
    <array>
        <string>/bin/zsh</string>
        <string>{TIME_RUNNER}</string>
    </array>
    <key>StartInterval</key><integer>60</integer>
    <key>RunAtLoad</key><true/>
    <key>EnvironmentVariables</key>
    <dict>
        <key>PATH</key><string>/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin</string>
        <key>HOME</key><string>{HOME}</string>
    </dict>
    <key>StandardOutPath</key><string>{JARVIS_DIR}/timetracker.log</string>
    <key>StandardErrorPath</key><string>{JARVIS_DIR}/timetracker.err.log</string>
</dict>
</plist>
"""
    TIME_PLIST.parent.mkdir(parents=True, exist_ok=True)
    TIME_PLIST.write_text(plist)

    uid = os.getuid()
    subprocess.run(["launchctl", "bootout", f"gui/{uid}/{TIME_LABEL}"], capture_output=True)
    r = subprocess.run(
        ["launchctl", "bootstrap", f"gui/{uid}", str(TIME_PLIST)],
        capture_output=True, text=True,
    )
    if r.returncode != 0:
        return f"BŁĄD bootstrap: {r.stderr.strip() or r.stdout.strip()}"
    return "Tracker uruchomiony — sampluje co 60s. Log: " + str(TIME_LOG)


def time_stop_tracking() -> str:
    """Zatrzymuje tracker (wyrejestrowuje z launchd). Log pozostaje."""
    uid = os.getuid()
    subprocess.run(["launchctl", "bootout", f"gui/{uid}/{TIME_LABEL}"], capture_output=True)
    removed = []
    if TIME_PLIST.exists():
        TIME_PLIST.unlink()
        removed.append("plist")
    if TIME_RUNNER.exists():
        TIME_RUNNER.unlink()
        removed.append("runner")
    return f"Tracker zatrzymany. Usunięto: {', '.join(removed) if removed else 'nic'}. Log zachowany."


def time_report(days: int = 1, top_n: int = 20) -> str:
    """Raport czasu spędzonego w aplikacjach za ostatnie N dni (domyślnie 1).
    Każda próbka = 1 minuta (sampling co 60s). top_n — ile pozycji w raporcie."""
    if not TIME_LOG.exists():
        return "Brak danych — tracker nigdy nie był uruchomiony. Włącz time_start_tracking()."
    cutoff = datetime.now(LOCAL_TZ) - timedelta(days=days)
    counts: dict[str, int] = {}
    total = 0
    with open(TIME_LOG, "r", encoding="utf-8") as f:
        for line in f:
            try:
                e = json.loads(line)
                ts = date_parser.isoparse(e["ts"])
                if ts < cutoff:
                    continue
                counts[e["app"]] = counts.get(e["app"], 0) + 1
                total += 1
            except Exception:
                continue
    if not counts:
        return f"Brak danych za ostatnie {days} dni."
    ranked = sorted(counts.items(), key=lambda x: -x[1])[:top_n]
    parts = [f"=== Time report (ostatnie {days} dni, {total} min łącznie) ==="]
    for app, mins in ranked:
        h = mins // 60
        m = mins % 60
        bar = "█" * min(40, int(40 * mins / ranked[0][1]))
        parts.append(f"  {app:<25} {h:>2}h {m:>2}m  {bar}")
    return "\n".join(parts)


def time_tracking_status() -> str:
    """Pokazuje czy tracker działa, ile próbek w logu, ostatnia próbka."""
    uid = os.getuid()
    r = subprocess.run(
        ["launchctl", "print", f"gui/{uid}/{TIME_LABEL}"],
        capture_output=True, text=True,
    )
    state = "DZIAŁA" if r.returncode == 0 else "WYŁĄCZONY"
    samples = 0
    last = ""
    if TIME_LOG.exists():
        with open(TIME_LOG, "r", encoding="utf-8") as f:
            lines = f.readlines()
            samples = len(lines)
            if lines:
                try:
                    last = json.loads(lines[-1])
                    last = f"{last['ts']} → {last['app']}"
                except Exception:
                    pass
    return f"Tracker: {state}\nPróbek w logu: {samples}\nOstatnia: {last or '(brak)'}"


# ---------- BRIEFING (proaktywne podsumowanie dnia) ----------

BRIEFING_PLIST = HOME / "Library" / "LaunchAgents" / "com.jarvis.briefing.plist"
BRIEFING_LABEL = "com.jarvis.briefing"
BRIEFING_RUNNER = JARVIS_DIR / "briefing_run.sh"


def _weather_brief(city: str = "Warsaw") -> str:
    try:
        r = requests.get(f"https://wttr.in/{city}?format=%C+%t+(odczuwalna+%f),+wiatr+%w,+wilg.+%h&lang=pl", timeout=5)
        if r.status_code == 200 and r.text.strip():
            return r.text.strip()
    except Exception as e:
        return f"(błąd: {e})"
    return "(niedostępne)"


def briefing_build() -> dict:
    """Buduje briefing dnia (pogoda + kalendarz + reminders + nieprzeczytane maile).
    Zwraca dict {subject, plain, html}."""
    now = datetime.now(LOCAL_TZ)
    today_iso = now.strftime("%Y-%m-%d")
    tomorrow_iso = (now + timedelta(days=1)).strftime("%Y-%m-%d")
    parts = [f"Dzień dobry, sir. Dziś jest {now.strftime('%A, %d.%m.%Y')}.\n"]

    parts.append(f"POGODA (Warszawa)\n  {_weather_brief('Warsaw')}\n")

    try:
        events = calendar_list_events(
            start=f"{today_iso}T00:00:00",
            end=f"{tomorrow_iso}T00:00:00",
        )
        parts.append(f"KALENDARZ NA DZIŚ\n{events}\n")
    except Exception as e:
        parts.append(f"KALENDARZ: błąd ({e})\n")

    try:
        rem = reminders_list(only_pending=True)
        parts.append(f"PRZYPOMNIENIA\n{rem}\n")
    except Exception as e:
        parts.append(f"PRZYPOMNIENIA: błąd ({e})\n")

    try:
        inbox = email_check_inbox(unread_only=True, limit=5)
        parts.append(f"NIEPRZECZYTANE MAILE (top 5)\n{inbox}\n")
    except Exception as e:
        parts.append(f"MAILE: błąd ({e})\n")

    plain = "\n".join(parts)
    subject = f"Briefing — {now.strftime('%d.%m.%Y')}"
    esc = plain.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")
    html = f"<pre style='font-family:-apple-system,Helvetica,sans-serif;font-size:14px;line-height:1.45;'>{esc}</pre>"
    return {"subject": subject, "plain": plain, "html": html}


def briefing_now(send: bool = True) -> str:
    """Buduje briefing na dziś i (opcjonalnie) wysyła mailem do użytkownika.
    send=True (domyślnie) — wysyła i zwraca treść. send=False — tylko zwraca tekst."""
    b = briefing_build()
    if not send:
        return b["plain"]
    res = email_send_to_user(b["subject"], b["html"], html=True)
    return f"Briefing wysłany ({res}).\n\n--- TREŚĆ ---\n{b['plain']}"


def briefing_schedule(hour: int = 8, minute: int = 0) -> str:
    """Planuje codzienny briefing przez launchd o godzinie hour:minute (lokalny czas).
    Można uruchomić wielokrotnie — nadpisuje poprzedni harmonogram."""
    jarvis_dir = Path(__file__).parent.resolve()
    runner_content = (
        "#!/bin/zsh\n"
        f"export PATH=/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin\n"
        f"cd {jarvis_dir}\n"
        f"/usr/bin/env python3 -c 'import sys; sys.path.insert(0, \"{jarvis_dir}\"); "
        f"from jarvis import briefing_now; print(briefing_now())'\n"
    )
    BRIEFING_RUNNER.write_text(runner_content)
    BRIEFING_RUNNER.chmod(0o755)

    plist = f"""<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key><string>{BRIEFING_LABEL}</string>
    <key>ProgramArguments</key>
    <array>
        <string>/bin/zsh</string>
        <string>{BRIEFING_RUNNER}</string>
    </array>
    <key>StartCalendarInterval</key>
    <dict>
        <key>Hour</key><integer>{hour}</integer>
        <key>Minute</key><integer>{minute}</integer>
    </dict>
    <key>EnvironmentVariables</key>
    <dict>
        <key>PATH</key><string>/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin</string>
        <key>HOME</key><string>{HOME}</string>
    </dict>
    <key>StandardOutPath</key><string>{JARVIS_DIR}/briefing.log</string>
    <key>StandardErrorPath</key><string>{JARVIS_DIR}/briefing.err.log</string>
</dict>
</plist>
"""
    BRIEFING_PLIST.parent.mkdir(parents=True, exist_ok=True)
    BRIEFING_PLIST.write_text(plist)

    uid = os.getuid()
    subprocess.run(["launchctl", "bootout", f"gui/{uid}/{BRIEFING_LABEL}"], capture_output=True)
    r = subprocess.run(
        ["launchctl", "bootstrap", f"gui/{uid}", str(BRIEFING_PLIST)],
        capture_output=True, text=True,
    )
    if r.returncode != 0:
        return f"BŁĄD bootstrap: {r.stderr.strip() or r.stdout.strip()}"
    return f"OK — briefing zaplanowany codziennie o {hour:02d}:{minute:02d}. Plist: {BRIEFING_PLIST}"


def briefing_unschedule() -> str:
    """Wyłącza codzienny briefing — wyrejestrowuje z launchd i kasuje plist."""
    uid = os.getuid()
    subprocess.run(["launchctl", "bootout", f"gui/{uid}/{BRIEFING_LABEL}"], capture_output=True)
    removed = []
    if BRIEFING_PLIST.exists():
        BRIEFING_PLIST.unlink()
        removed.append("plist")
    if BRIEFING_RUNNER.exists():
        BRIEFING_RUNNER.unlink()
        removed.append("runner")
    return f"Briefing odplanowany. Usunięto: {', '.join(removed) if removed else 'nic (nie był zaplanowany)'}."


def briefing_status() -> str:
    """Pokazuje czy briefing jest zaplanowany, o której i kiedy ostatnio się uruchamiał."""
    if not BRIEFING_PLIST.exists():
        return "Briefing NIE jest zaplanowany. Użyj briefing_schedule(hour, minute) żeby włączyć."
    uid = os.getuid()
    r = subprocess.run(
        ["launchctl", "print", f"gui/{uid}/{BRIEFING_LABEL}"],
        capture_output=True, text=True,
    )
    state = "ZAŁADOWANY w launchd" if r.returncode == 0 else "NIEZAŁADOWANY (plist istnieje ale launchd go nie widzi)"
    log = JARVIS_DIR / "briefing.log"
    last = ""
    if log.exists():
        try:
            mtime = datetime.fromtimestamp(log.stat().st_mtime, LOCAL_TZ)
            last = f"\nOstatni run (log mtime): {mtime.strftime('%Y-%m-%d %H:%M')}"
        except Exception:
            pass
    return f"Briefing: {state}\nPlist: {BRIEFING_PLIST}{last}"


# Mapowanie kategoria -> lista funkcji. Klucze muszą pokrywać się ze Swift ToolCatalog.
# Klient (Nemo.app) zapisuje wybrane kategorie do ~/.nemo/config.json.
TOOL_CATEGORIES: dict = {
    "files": [
        read_file, write_file, search_files, find_file_smart, list_dir,
        get_clipboard, set_clipboard,
    ],
    "web": [
        web_search, web_fetch, open_url, youtube_search, safari_open_tabs,
        web_open, web_click, web_fill, web_get_text, web_screenshot,
        web_press, web_eval, web_url, web_close,
    ],
    "system": [
        run_shell, run_applescript, open_app, list_running_apps, quit_apps,
        window_action, hammerspoon, notify, current_datetime,
    ],
    "memory": [
        memory_save, memory_recall, memory_add_fact, memory_list, memory_forget,
    ],
    "messages": [
        search_contacts, send_imessage, make_facetime_call,
    ],
    "music": [
        list_music_playlists, play_music_playlist, play_music_query, music_control,
    ],
    "email": [
        email_status, email_send, email_send_to_user, email_check_inbox, email_search,
        email_read, email_reply, email_mark_read, email_delete,
    ],
    "calendar": [
        calendar_list_calendars, calendar_list_events, calendar_create_event, calendar_delete_event,
        reminders_list, reminders_create, reminders_complete,
    ],
    "notes": [
        notes_list, notes_search, notes_read, notes_create,
    ],
    "hardware": [
        volume_set, volume_status, volume_mute, audio_output_list, audio_output_set,
        brightness_change, dark_mode, screen_sleep, screen_lock, system_sleep,
        wifi_toggle, wifi_status, wifi_list_networks, wifi_connect,
        bluetooth_toggle, bluetooth_status, bluetooth_connect, bluetooth_disconnect,
        battery_status, network_info,
    ],
    "travel": [
        flight_search_open, train_search_pl, hotel_search_open, maps_attractions,
    ],
    "focus": [
        focus_on, focus_off, mode_list, mode_set, mode_edit, mode_delete,
    ],
    "health": [
        health_setup_guide, health_status, health_load,
        health_summary, health_workouts, health_metric,
    ],
    "briefing": [
        briefing_now, briefing_schedule, briefing_unschedule, briefing_status,
    ],
    "time": [
        time_active_now, time_start_tracking, time_stop_tracking,
        time_report, time_tracking_status,
    ],
    "scheduler": [
        schedule_create, schedule_one_shot, schedule_list, schedule_delete,
        timer_mac, timer_iphone, timer_iphone_setup_guide, timer_list, timer_cancel,
    ],
    "shortcuts": [
        hk_list_shortcuts, hk_run, hk_setup_guide,
    ],
    "iphone": [
        iphone_setup_ntfy, iphone_notify, iphone_open_url, iphone_send_to_clipboard,
        iphone_run_shortcut, iphone_message_self, iphone_setup_guide,
    ],
}


def build_tools(enabled_categories: list[str] | None = None) -> list:
    """Zwraca listę funkcji-narzędzi dla wybranych kategorii (bez duplikatów).
    None lub pusta lista = wszystko."""
    if not enabled_categories:
        return [t for cat in TOOL_CATEGORIES.values() for t in cat]
    out = []
    seen: set[int] = set()
    for cat in enabled_categories:
        for t in TOOL_CATEGORIES.get(cat, []):
            if id(t) not in seen:
                out.append(t)
                seen.add(id(t))
    return out


# Domyślnie: wszystkie narzędzia (używane przez jarvis_cli.py i jako fallback).
# Serwer w runtime przebudowuje swoją listę z TOOL_CATEGORIES wg ~/.nemo/config.json.
TOOLS = build_tools()


# ---------- AGENT ----------

def make_client() -> genai.Client:
    api_key = os.environ.get("GOOGLE_API_KEY") or os.environ.get("GEMINI_API_KEY")
    if not api_key:
        console.print("[red]Brak klucza API. Ustaw GOOGLE_API_KEY w środowisku.[/red]")
        console.print("[dim]export GOOGLE_API_KEY='twój-klucz'   (dodaj do ~/.zshrc)[/dim]")
        sys.exit(1)
    return genai.Client(api_key=api_key)


def run_repl() -> None:
    client = make_client()
    chat = client.chats.create(
        model=MODEL,
        config=types.GenerateContentConfig(
            system_instruction=SYSTEM_PROMPT,
            tools=TOOLS,
            temperature=0.7,
            automatic_function_calling=types.AutomaticFunctionCallingConfig(
                maximum_remote_calls=20,
            ),
        ),
    )

    console.print(Panel.fit(
        f"[bold cyan]J.A.R.V.I.S.[/bold cyan] [dim]· {MODEL} · {len(TOOLS)} narzędzi[/dim]\n"
        "[dim]Komendy: /quit, /reset, /tools, /history[/dim]",
        border_style="cyan",
    ))

    prev_afc_len = 0
    while True:
        try:
            user_input = Prompt.ask("\n[bold green]›[/bold green]").strip()
        except (EOFError, KeyboardInterrupt):
            console.print("\n[dim]Do zobaczenia, sir.[/dim]")
            break

        if not user_input:
            continue
        if user_input in ("/quit", "/exit", "/q"):
            console.print("[dim]Do zobaczenia, sir.[/dim]")
            break
        if user_input == "/reset":
            chat = client.chats.create(
                model=MODEL,
                config=types.GenerateContentConfig(
                    system_instruction=SYSTEM_PROMPT, tools=TOOLS, temperature=0.7,
                    automatic_function_calling=types.AutomaticFunctionCallingConfig(maximum_remote_calls=20),
                ),
            )
            prev_afc_len = 0
            console.print("[yellow]↻ Kontekst wyczyszczony.[/yellow]")
            continue
        if user_input == "/tools":
            for t in TOOLS:
                console.print(f"  [cyan]{t.__name__}[/cyan] — {(t.__doc__ or '').strip().splitlines()[0]}")
            continue
        if user_input == "/history":
            if HISTORY_PATH.exists():
                console.print(HISTORY_PATH.read_text()[-2000:])
            continue

        response = None
        for attempt in range(4):
            try:
                with console.status("[dim]myślę...[/dim]", spinner="dots"):
                    response = chat.send_message(user_input)
                break
            except Exception as e:
                msg = str(e)
                transient = any(code in msg for code in ("503", "UNAVAILABLE", "429", "RESOURCE_EXHAUSTED", "500", "INTERNAL"))
                if transient and attempt < 3:
                    wait = 2 ** attempt
                    console.print(f"[yellow]Gemini chwilowo niedostępny ({msg[:80]}) — ponawiam za {wait}s...[/yellow]")
                    import time as _t; _t.sleep(wait)
                    continue
                console.print(f"[red]Błąd API: {e}[/red]")
                break
        if response is None:
            continue

        # Podgląd narzędzi wywołanych w TEJ turze (delta od poprzedniej)
        full_history = response.automatic_function_calling_history or []
        new_calls = full_history[prev_afc_len:]
        prev_afc_len = len(full_history)
        called = []
        for call in new_calls:
            for part in (call.parts or []):
                if part.function_call:
                    called.append(part.function_call.name)
        if called:
            console.print(f"[dim]→ {' · '.join(called)}[/dim]")

        text = response.text or "(brak odpowiedzi)"
        console.print(Markdown(text))

        with open(HISTORY_PATH, "a", encoding="utf-8") as f:
            f.write(f"› {user_input}\n{text}\n\n")


if __name__ == "__main__":
    run_repl()
