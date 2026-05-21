# 🧠 Nemo

**Osobisty asystent AI na pasku menu Maca.** Mówisz mu w jednym z **16 języków** (polski, angielski, niemiecki, rosyjski, ukraiński, francuski, hiszpański, włoski, czeski, holenderski, bułgarski, litewski, szwedzki, norweski, chiński, japoński), czego potrzebujesz — on robi resztę. Wysyła maile, sprawdza kalendarz, otwiera aplikacje, gra muzykę, znajduje pliki, steruje WiFi/Bluetooth, planuje przypomnienia i jeszcze ~120 innych rzeczy.

Napędzany przez Google Gemini (3.1 Flash Lite w trybie domyślnym; przełączasz między **Eco** / **Standard** / **Pro** jednym kliknięciem). Wszystko działa lokalnie na twoim Macu — klucz API zostaje na dysku, prompty lecą bezpośrednio do Google.

---

## ⚡ Instalacja (1 polecenie)

Otwórz Terminal i wklej:

```bash
curl -fsSL https://raw.githubusercontent.com/Gerotorwiok338902/Nemo-project/main/install.sh | bash
```

To wszystko. Po ~3 minutach (Python, paczki, build aplikacji) zobaczysz ikonę mózgu 🧠 na górze ekranu i automatycznie otworzy się kreator.

> **Wymagania:** macOS 14+ (Sonoma lub nowszy), ~500 MB miejsca na dysku, internet.
> Instalator sam doinstaluje Pythona przez Homebrew, jeśli go nie masz.

---

## 🪄 Pierwsze uruchomienie

Kreator przeprowadzi cię przez 5 ekranów:

### 1. Wybór języka
Wybierz jeden z **16 języków**: 🇵🇱 Polski, 🇬🇧 English, 🇩🇪 Deutsch, 🇷🇺 Русский, 🇺🇦 Українська, 🇫🇷 Français, 🇪🇸 Español, 🇮🇹 Italiano, 🇨🇿 Čeština, 🇳🇱 Nederlands, 🇧🇬 Български, 🇱🇹 Lietuvių, 🇸🇪 Svenska, 🇳🇴 Norsk, 🇨🇳 中文, 🇯🇵 日本語.

Cały interfejs i odpowiedzi Nemo będą w wybranym języku — możesz to zmienić później.

### 2. Powitanie
Krótkie wprowadzenie kim jest Nemo.

### 3. Klucz Gemini API
**Skąd go wziąć:**
1. Wejdź na **[aistudio.google.com/apikey](https://aistudio.google.com/apikey)**
2. Zaloguj się kontem Google
3. Kliknij „**Create API key**"
4. Skopiuj wygenerowany ciąg (zaczyna się od `AIzaSy…`)
5. Wklej w okno Nemo

Klucz zapisuje się **tylko lokalnie** w `~/.nemo/config.json`. Nemo nie wysyła go nigdzie poza Google.

> ⚠️ Google ma darmowy limit (kilkaset zapytań dziennie). Po przekroczeniu — zaczynają liczyć grosze. Limit miesięczny ustawisz w [ai.studio/spend](https://aistudio.google.com/spend).

### 4. Tryb działania
Wybierasz jak mocno (i drogo) ma działać Nemo. Każdy tryb dobiera model Gemini i ustawia limit wywołań narzędzi w jednej odpowiedzi.

| Tryb | Model | Limit narzędzi | Dla kogo |
|------|-------|----------------|----------|
| 🌱 **Eco** | Gemini 2.5 Flash Lite | 5 | Codzienne sterowanie Macem. Najtańszy. 30+ prostych komend (czas, głośność, WiFi, BT, bateria, muzyka, jasność…) wykonuje **lokalnie, bez AI**. |
| ⚡ **Standard** *(zalecany)* | Gemini 3.1 Flash Lite | 15 | Większość spraw: maile, kalendarz, notatki, pliki, research. Najlepszy balans cena/moc. |
| 💎 **Pro** | Gemini 3.1 Pro | 40 | Najmocniejszy agent. Długi research, planowanie wieloetapowe, trudne analizy. Drogi — używaj świadomie. |

Tryb przełączysz w każdej chwili **trzema przyciskami** w górnej części okna czatu (Eco | Std | Pro).

### 5. Uprawnienia
Lista 18 kategorii narzędzi — zaznacz, do czego Nemo ma mieć dostęp:

| Kategoria | Co robi | Domyślnie |
|-----------|---------|-----------|
| Pliki i pulpit | czyta/zapisuje pliki, schowek | ✅ |
| Internet i przeglądarka | wyszukuje, klika w Safari, YouTube | ✅ |
| Sterowanie systemem | komendy shell, AppleScript, aplikacje | ✅ |
| Pamięć Nemo | pamięta fakty o tobie między rozmowami | ✅ |
| Wiadomości i kontakty | iMessage, FaceTime, Książka adresowa | — |
| Apple Music / Spotify | gra muzykę, sterowanie | — |
| Email iCloud | czyta i wysyła maile | — |
| Kalendarz i przypomnienia | iCloud Calendar + Reminders | ✅ |
| Notatki Apple | tworzy, czyta, szuka notatek | ✅ |
| Sprzęt | głośność, ekran, WiFi, Bluetooth, bateria | ✅ |
| Podróże | szuka lotów, hoteli, pociągów PKP | — |
| Skupienie i tryby | Do Not Disturb, własne tryby | — |
| Apple Health | podsumowuje kroki, treningi, sen | — |
| Briefingi | poranne podsumowania dnia | — |
| Time tracking | mierzy czas spędzony na zadaniach | — |
| Harmonogramy i timery | „przypomnij mi o 19” | ✅ |
| Apple Shortcuts | wywołuje twoje istniejące Skróty | — |
| iPhone | push przez ntfy, schowek między urządzeniami | — |

Możesz w każdej chwili zmienić w **Ustawieniach** (prawy klik → Ustawienia).

---

## 💬 Jak rozmawiać z Nemo

**Klik w mózg** → otwiera się okno chatu. Pisz po polsku, normalnie:

- *„podłącz airpodsy"* — sam znajdzie urządzenie i połączy
- *„o czym był mail od mamy?"* — sprawdzi skrzynkę i streści
- *„o 19 przypomnij mi o lekach"* — założy timer
- *„włącz jakąś chillową muzę"* — wybierze playlistę i puści
- *„ile godzin spałem w tym tygodniu?"* — wyciągnie z Apple Health
- *„znajdź ten plik od księgowej z marca"* — przeszuka dysk

Kiedy nie jest pewny, pyta numerowaną listą — odpowiadasz krótko („2") i wykonuje.

---

## 🔧 Codzienne komendy

```bash
# Logi backendu (gdy coś nie działa)
tail -f ~/.jarvis/server.log

# Restart backendu (bez zamykania aplikacji)
launchctl kickstart -k gui/$(id -u)/com.jarvis.server

# Edycja configu ręcznie
open ~/.nemo/config.json

# Sprawdź czy backend żyje
curl -s http://127.0.0.1:8765/health
```

---

## 🗑️ Odinstalowanie

```bash
curl -fsSL https://raw.githubusercontent.com/Gerotorwiok338902/Nemo-project/main/uninstall.sh | bash
```

Albo lokalnie: `bash uninstall.sh`. Flagi:
- `--keep-config` — zostawia twój klucz i pamięć
- `--yes` — bez pytania o potwierdzenie

---

## 🛠️ Architektura (dla ciekawskich)

```
┌──────────────────┐       HTTP            ┌────────────────────┐
│   Nemo.app       │  ───────────────▶     │  jarvis_server.py  │
│   (SwiftUI       │   POST /chat          │  (FastAPI)         │
│    menubar)      │  ◀───────────────     │                    │
│                  │                       │  + Google Gemini   │
└──────────────────┘                       │  + 90+ narzędzi    │
        ▲                                  └────────────────────┘
        │                                            ▲
        │ czyta                                      │ czyta
        ▼                                            ▼
   ~/.nemo/config.json  ◀── jedna i ta sama konfiguracja ──▶
```

- **Aplikacja Swift** (`Nemo.app`): minimalny menubar UI + kreator pierwszego uruchomienia
- **Daemon Python** (`~/jarvis-daemon/`): FastAPI na `localhost:8765`, uruchamiany przez `launchd` przy logowaniu
- **Konfiguracja**: `~/.nemo/config.json` (klucz, model, włączone kategorie) + `~/.jarvis/` (pamięć, logi)

Daemon nasłuchuje **tylko na 127.0.0.1** — nikt z zewnątrz się nie dobije.

---

## 🐛 Problemy

**„Ikona mózgu się nie pojawia"**
Mac potrafi schować ikony w pasku menu. Sprawdź czy nie są przykryte — alt+drag w bok przesunie inne.

**„Backend offline"**
```bash
launchctl list | grep jarvis    # powinno pokazać PID
tail ~/.jarvis/server.err.log   # ostatnie błędy
```

**„Error 1011 / spending cap exceeded"**
Wyczerpany darmowy limit Gemini. Idź na [ai.studio/spend](https://aistudio.google.com/spend) i podnieś limit.

**„Mam Maca Intel"**
Działa, ale Homebrew jest w `/usr/local/` zamiast `/opt/homebrew/`. Instalator sam wykryje.

---

## 📜 Licencja

MIT. Rób z tym co chcesz.

---

**Made with ❤️ in Poland.** Pytania → [issues](https://github.com/Gerotorwiok338902/Nemo-project/issues).
