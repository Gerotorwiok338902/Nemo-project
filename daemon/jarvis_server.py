#!/usr/bin/env python3
"""Jarvis backend server — wystawia HTTP API na localhost.
Uruchamiany przez launchd (~/Library/LaunchAgents/com.jarvis.server.plist).
Klient: jarvis_cli.py albo dowolny inny (curl, Hammerspoon, Shortcuts...).

Konfiguracja runtime: ~/.nemo/config.json
{
  "apiKey": "AIza...",
  "model": "gemini-2.5-flash" | "gemini-2.5-pro",
  "enabledCategories": ["files", "web", ...]
}
Po edycji configu wyślij POST /reload-config żeby przebudować klienta na żywo.
"""
import json
import os
import re
import sys
import time
from contextlib import asynccontextmanager
from pathlib import Path

import uvicorn
from fastapi import FastAPI, HTTPException
from pydantic import BaseModel

sys.path.insert(0, str(Path(__file__).parent))
from google import genai
from google.genai import types

import jarvis as J
from jarvis import MODEL as DEFAULT_MODEL, SYSTEM_PROMPT, build_tools, TOOL_CATEGORIES

PORT = int(os.environ.get("JARVIS_PORT", "8765"))
NEMO_CONFIG = Path.home() / ".nemo" / "config.json"
LEGACY_KEY = Path.home() / ".jarvis" / "api_key"

# Eco/Standard/Pro — "tier" mocy AI (nie mylić z user-defined mode_set/mode_list w jarvis.py).
# Konfigurowalne przez ~/.nemo/config.json:
#   {"tier": "eco" | "standard" | "pro"}
# Można też nadpisać konkretny model polem "model" (wygrywa nad domyślnym z tieru).
TIER_PROFILES: dict[str, dict] = {
    "eco": {
        "model": "gemini-2.5-flash-lite",
        "max_calls": 5,
        "temperature": 0.5,
        "local_shortcuts": True,
        "prompt_addon": "\n\nDziałasz w TRYBIE ECO — bądź zwięzły, minimalizuj wywołania narzędzi, jedno-dwa zdania jeśli to wystarczy.",
    },
    "standard": {
        "model": "gemini-3.1-flash-lite",
        "max_calls": 15,
        "temperature": 0.7,
        "local_shortcuts": False,
        "prompt_addon": "",
    },
    "pro": {
        "model": "gemini-3.1-pro-preview",
        "max_calls": 40,
        "temperature": 0.9,
        "local_shortcuts": False,
        "prompt_addon": "\n\nDziałasz w TRYBIE PRO. Możesz prowadzić długi research, planować wieloetapowo, wywołać wiele narzędzi sekwencyjnie. Nie pytaj jak prostsza wersja — działaj autonomicznie, kompleksowo i z wyobraźnią.",
    },
}
DEFAULT_TIER = "standard"

# Język wybierany przez użytkownika w wizardzie (krok 0).
# Wartość = kod ISO ("pl","en","de","ru","uk","fr","es","it","cs","nl","bg","lt","sv","no","zh","ja").
LANGUAGE_NAMES = {
    "pl": "Polish", "en": "English", "de": "German", "ru": "Russian",
    "uk": "Ukrainian", "fr": "French", "es": "Spanish", "it": "Italian",
    "cs": "Czech", "nl": "Dutch", "bg": "Bulgarian", "lt": "Lithuanian",
    "sv": "Swedish", "no": "Norwegian", "zh": "Chinese", "ja": "Japanese",
}
DEFAULT_LANG = "en"

state: dict = {
    "client": None, "chat": None, "afc_len": 0,
    "model": DEFAULT_MODEL, "categories": None, "tools_count": 0,
    "tier": DEFAULT_TIER, "language": DEFAULT_LANG,
}


def _load_config() -> dict:
    if NEMO_CONFIG.exists():
        try:
            return json.loads(NEMO_CONFIG.read_text())
        except Exception as e:
            print(f"[config] {NEMO_CONFIG} nieczytelny: {e}", file=sys.stderr)
    return {}


def _resolve_api_key(cfg: dict) -> str | None:
    key = (cfg.get("apiKey") or "").strip()
    if key:
        return key
    if LEGACY_KEY.exists():
        try:
            v = LEGACY_KEY.read_text().strip()
            if v:
                return v
        except Exception:
            pass
    return os.environ.get("GOOGLE_API_KEY") or os.environ.get("GEMINI_API_KEY")


def _resolve_tier(cfg: dict) -> tuple[str, dict]:
    tier = (cfg.get("tier") or DEFAULT_TIER).lower().strip()
    if tier not in TIER_PROFILES:
        tier = DEFAULT_TIER
    return tier, TIER_PROFILES[tier]


def _resolve_language(cfg: dict) -> str:
    lang = (cfg.get("language") or DEFAULT_LANG).lower().strip()
    return lang if lang in LANGUAGE_NAMES else DEFAULT_LANG


def _language_addon(lang_code: str) -> str:
    """System prompt addon — wymusza odpowiedzi w wybranym języku."""
    name = LANGUAGE_NAMES.get(lang_code, "English")
    return (
        f"\n\n==========================================\n"
        f"CRITICAL OUTPUT LANGUAGE RULE — HIGHEST PRIORITY:\n"
        f"You MUST respond ONLY in {name} ({lang_code}).\n"
        f"This rule overrides every other instruction in this prompt, including\n"
        f"any examples written in other languages. Your text output, summaries,\n"
        f"clarifying questions, error messages and numbered choices — all in {name}.\n"
        f"If you respond in any other language, the user will not understand you.\n"
        f"=========================================="
    )


def _language_prefix(lang_code: str) -> str:
    """Te same instrukcje, ale na samym początku promptu — flash-lite słabo
    instruction-follows na końcu długiego promptu."""
    name = LANGUAGE_NAMES.get(lang_code, "English")
    return (
        f"OUTPUT LANGUAGE: {name} ({lang_code}). All your responses MUST be in {name} "
        f"regardless of the language used in the rest of this system prompt or by the user.\n\n"
    )


def _build_chat():
    cfg = _load_config()
    api_key = _resolve_api_key(cfg)
    if not api_key:
        raise RuntimeError("Brak klucza API — uruchom Nemo.app i przejdź wizard, "
                           "albo wklej klucz do ~/.nemo/config.json")
    tier, prof = _resolve_tier(cfg)
    lang = _resolve_language(cfg)
    # explicit "model" w configu wygrywa nad domyślnym z tieru
    model = (cfg.get("model") or "").strip() or prof["model"]
    categories = cfg.get("enabledCategories")
    tools = build_tools(categories)
    sys_prompt = _language_prefix(lang) + SYSTEM_PROMPT + prof["prompt_addon"] + _language_addon(lang)

    client = genai.Client(api_key=api_key)
    chat = client.chats.create(
        model=model,
        config=types.GenerateContentConfig(
            system_instruction=sys_prompt,
            tools=tools,
            temperature=prof["temperature"],
            automatic_function_calling=types.AutomaticFunctionCallingConfig(
                maximum_remote_calls=prof["max_calls"],
            ),
        ),
    )
    state["client"] = client
    state["chat"] = chat
    state["afc_len"] = 0
    state["model"] = model
    state["tier"] = tier
    state["language"] = lang
    state["categories"] = categories or list(TOOL_CATEGORIES.keys())
    state["tools_count"] = len(tools)
    print(f"[init] lang={lang} tier={tier} model={model} max_calls={prof['max_calls']} "
          f"tools={len(tools)} categories={state['categories']}", file=sys.stderr)
    return chat


@asynccontextmanager
async def lifespan(app: FastAPI):
    try:
        _build_chat()
    except Exception as e:
        print(f"[lifespan] init chat failed: {e}", file=sys.stderr)
    yield


app = FastAPI(title="Jarvis backend", lifespan=lifespan)


# ---------- Lokalne skróty (tylko tier=eco) ----------
# Dopasowuje krótkie, jednoznaczne komendy do funkcji z `jarvis.py`. Skip AI = brak kosztu tokenów.
# Każdy wpis: (compiled regex, handler(match, original_msg) -> str).
# Wzorce są celowo wąskie — jeśli coś nie pasuje, idziemy do modelu Eco-Lite.
def _vol(n: int) -> str:
    return J.volume_set(max(0, min(100, n)))


LOCAL_PATTERNS: list[tuple[re.Pattern, callable]] = [
    # czas / data
    (re.compile(r"^\s*(która|jaka)\s+(jest\s+)?godzina\??\s*$", re.I),
        lambda m, msg: J.current_datetime()),
    (re.compile(r"^\s*godzina\??\s*$", re.I),
        lambda m, msg: J.current_datetime()),
    (re.compile(r"^\s*(jaki|jaka)\s+(jest\s+)?(dziś|dzisiaj)?\s*(dzień|data)\??\s*$", re.I),
        lambda m, msg: J.current_datetime()),
    (re.compile(r"^\s*data\??\s*$", re.I),
        lambda m, msg: J.current_datetime()),

    # głośność
    (re.compile(r"\bgłośność\s+(?:na\s+|do\s+)?(\d{1,3})\b", re.I),
        lambda m, msg: _vol(int(m.group(1)))),
    (re.compile(r"\bustaw\s+głośność\s+(\d{1,3})\b", re.I),
        lambda m, msg: _vol(int(m.group(1)))),
    (re.compile(r"^\s*(wycisz|mute|wyłącz dźwięk)\s*$", re.I),
        lambda m, msg: J.volume_mute(True)),
    (re.compile(r"^\s*(odcisz|unmute|włącz dźwięk)\s*$", re.I),
        lambda m, msg: J.volume_mute(False)),
    (re.compile(r"^\s*(stan|jaka)\s+głośnoś(ć|c)\??\s*$", re.I),
        lambda m, msg: J.volume_status()),

    # bateria
    (re.compile(r"^\s*(stan|ile)\s+(baterii|baterja|battery)\s*\??\s*$", re.I),
        lambda m, msg: J.battery_status()),
    (re.compile(r"^\s*bateria\??\s*$", re.I),
        lambda m, msg: J.battery_status()),

    # wifi
    (re.compile(r"\b(wyłącz|wylacz)\s+wifi\b", re.I),
        lambda m, msg: J.wifi_toggle("off")),
    (re.compile(r"\b(włącz|wlacz)\s+wifi\b", re.I),
        lambda m, msg: J.wifi_toggle("on")),
    (re.compile(r"^\s*(stan|status)\s+wifi\s*\??\s*$", re.I),
        lambda m, msg: J.wifi_status()),
    (re.compile(r"^\s*wifi\??\s*$", re.I),
        lambda m, msg: J.wifi_status()),

    # bluetooth
    (re.compile(r"\b(wyłącz|wylacz)\s+(bluetooth|bt)\b", re.I),
        lambda m, msg: J.bluetooth_toggle("off")),
    (re.compile(r"\b(włącz|wlacz)\s+(bluetooth|bt)\b", re.I),
        lambda m, msg: J.bluetooth_toggle("on")),
    (re.compile(r"^\s*(stan|status)\s+(bluetooth|bt)\s*\??\s*$", re.I),
        lambda m, msg: J.bluetooth_status()),

    # sieć
    (re.compile(r"^\s*(network|sieć|adres ip|ip)\s*\??\s*$", re.I),
        lambda m, msg: J.network_info()),

    # muzyka (Apple Music = domyślne)
    (re.compile(r"^\s*(pauza|pauzuj|zatrzymaj)(\s+(muzyk|odtwarzanie))?\s*\??\s*$", re.I),
        lambda m, msg: J.music_control("pause")),
    (re.compile(r"^\s*(graj|wznów|wznow|play|odtwarzaj)\s*\??\s*$", re.I),
        lambda m, msg: J.music_control("play")),
    (re.compile(r"^\s*(następ(n|na|ny)|next|kolejn(y|a))(\s+(utw|piosen|trac|kawałek))?\s*\??\s*$", re.I),
        lambda m, msg: J.music_control("next")),
    (re.compile(r"^\s*(poprzedn(i|ia|ie)|prev|previous|wstecz)(\s+(utw|piosen|trac))?\s*\??\s*$", re.I),
        lambda m, msg: J.music_control("previous")),

    # jasność
    (re.compile(r"^\s*(jaśniej|jasniej|brighter)\s*\??\s*$", re.I),
        lambda m, msg: J.brightness_change(2)),
    (re.compile(r"^\s*(ciemniej|dimmer)\s*\??\s*$", re.I),
        lambda m, msg: J.brightness_change(-2)),

    # ekran / system
    (re.compile(r"^\s*(uśpij|wyłącz)\s+ekran\s*\??\s*$", re.I),
        lambda m, msg: J.screen_sleep()),
    (re.compile(r"^\s*(zablokuj|lock)\s+ekran\s*\??\s*$", re.I),
        lambda m, msg: J.screen_lock()),
    (re.compile(r"^\s*(uśpij|sleep)\s+(mac|maca|system)\s*\??\s*$", re.I),
        lambda m, msg: J.system_sleep()),

    # focus
    (re.compile(r"^\s*(włącz|wlacz)\s+(tryb\s+)?(skupienia|focus|dnd)\s*\??\s*$", re.I),
        lambda m, msg: J.focus_on()),
    (re.compile(r"^\s*(wyłącz|wylacz)\s+(tryb\s+)?(skupienia|focus|dnd)\s*\??\s*$", re.I),
        lambda m, msg: J.focus_off()),

    # schowek
    (re.compile(r"^\s*(co|pokaż)\s+(jest\s+)?(w\s+)?schowku\s*\??\s*$", re.I),
        lambda m, msg: f"Schowek: {J.get_clipboard()}"),

    # otwórz aplikację
    (re.compile(r"^\s*otwórz\s+([\w .+\-]+?)\s*\??\s*$", re.I),
        lambda m, msg: J.open_app(m.group(1).strip())),
]


def try_local_handle(message: str) -> str | None:
    """Dla tier=eco: szybka, deterministyczna obsługa prostych komend bez wywołania modelu."""
    msg = (message or "").strip()
    if not msg or len(msg) > 120:
        print(f"[local] skip (empty or too long {len(msg)}ch): {msg[:40]!r}", file=sys.stderr)
        return None
    for pat, fn in LOCAL_PATTERNS:
        m = pat.search(msg)
        if not m:
            continue
        try:
            result = fn(m, msg)
            if result is None:
                print(f"[local] HIT {pat.pattern!r} -> None (fallthrough to AI)", file=sys.stderr)
                return None
            text = str(result)
            preview = text.replace("\n", " ")[:80]
            print(f"[local] HIT {pat.pattern!r} -> {preview!r}", file=sys.stderr)
            return text
        except Exception as e:
            print(f"[local] {pat.pattern!r} failed: {e}", file=sys.stderr)
            return None
    print(f"[local] no match for: {msg!r} (fallthrough to AI)", file=sys.stderr)
    return None


class ChatReq(BaseModel):
    message: str


class ChatResp(BaseModel):
    text: str
    tools_called: list[str]


@app.get("/health")
def health():
    return {
        "status": "ok",
        "model": state["model"],
        "tier": state["tier"],
        "language": state["language"],
        "tools": state["tools_count"],
        "categories": state["categories"],
        "ready": state["chat"] is not None,
    }


class LanguageReq(BaseModel):
    language: str


@app.get("/language")
def get_language():
    return {"language": state["language"], "available": list(LANGUAGE_NAMES.keys())}


@app.post("/language")
def set_language(req: LanguageReq):
    code = (req.language or "").lower().strip()
    if code not in LANGUAGE_NAMES:
        raise HTTPException(400, f"nieznany język '{code}' — dozwolone: {list(LANGUAGE_NAMES.keys())}")
    cfg = _load_config()
    cfg["language"] = code
    NEMO_CONFIG.parent.mkdir(parents=True, exist_ok=True)
    NEMO_CONFIG.write_text(json.dumps(cfg, indent=2))
    try:
        _build_chat()
    except Exception as e:
        raise HTTPException(500, f"language set ale rebuild failed: {e}")
    return {"status": "ok", "language": state["language"], "model": state["model"]}


class TierReq(BaseModel):
    tier: str


@app.get("/tier")
def get_tier():
    return {"tier": state["tier"], "available": list(TIER_PROFILES.keys()),
            "model": state["model"]}


@app.post("/tier")
def set_tier(req: TierReq):
    t = (req.tier or "").lower().strip()
    if t not in TIER_PROFILES:
        raise HTTPException(400, f"nieznany tier '{t}' — dozwolone: {list(TIER_PROFILES.keys())}")
    cfg = _load_config()
    cfg["tier"] = t
    # gdy user wcześniej ustawił "model" ręcznie — czyszczę, żeby tier zadziałał.
    cfg.pop("model", None)
    NEMO_CONFIG.parent.mkdir(parents=True, exist_ok=True)
    NEMO_CONFIG.write_text(json.dumps(cfg, indent=2))
    try:
        _build_chat()
    except Exception as e:
        raise HTTPException(500, f"tier set ale rebuild failed: {e}")
    return {"status": "ok", "tier": state["tier"], "model": state["model"],
            "tools": state["tools_count"]}


@app.get("/tools")
def tools_list():
    cfg = _load_config()
    tools = build_tools(cfg.get("enabledCategories"))
    return [
        {"name": t.__name__,
         "doc": (t.__doc__ or "").strip().splitlines()[0] if t.__doc__ else ""}
        for t in tools
    ]


@app.get("/config")
def get_config():
    cfg = _load_config()
    masked = dict(cfg)
    if masked.get("apiKey"):
        masked["apiKey"] = masked["apiKey"][:6] + "…" + masked["apiKey"][-4:]
    return {"config": masked, "available_categories": list(TOOL_CATEGORIES.keys())}


@app.post("/reload-config")
def reload_config():
    try:
        _build_chat()
        return {"status": "reloaded", "model": state["model"],
                "tools": state["tools_count"], "categories": state["categories"]}
    except Exception as e:
        raise HTTPException(500, f"reload failed: {e}")


@app.post("/reset")
def reset():
    _build_chat()
    return {"status": "reset"}


@app.post("/chat", response_model=ChatResp)
def chat(req: ChatReq):
    # tier=eco: spróbuj obsłużyć lokalnie (bez AI) — zero kosztu, natychmiastowa odpowiedź.
    if TIER_PROFILES.get(state["tier"], {}).get("local_shortcuts"):
        local = try_local_handle(req.message)
        if local:
            return ChatResp(text=local, tools_called=["[local]"])

    if not state["chat"]:
        try:
            _build_chat()
        except Exception as e:
            raise HTTPException(503, f"init failed: {e}")

    # Wzmocnienie: jeśli user wybrał język inny niż polski (w którym jest pisany
    # SYSTEM_PROMPT) — doklejamy krótką instrukcję językową do user message.
    lang = state.get("language") or DEFAULT_LANG
    if lang != "pl":
        lang_name = LANGUAGE_NAMES.get(lang, "English")
        message_to_send = f"[Respond in {lang_name} ({lang}).]\n\n{req.message}"
    else:
        message_to_send = req.message

    last_err = None
    for attempt in range(3):
        try:
            resp = state["chat"].send_message(message_to_send)
            break
        except Exception as e:
            last_err = e
            msg = str(e)
            transient = any(c in msg for c in ("503", "UNAVAILABLE", "429", "RESOURCE_EXHAUSTED", "500", "INTERNAL"))
            if transient and attempt < 2:
                time.sleep(2 ** attempt)
                continue
            raise HTTPException(500, f"Gemini error: {e}")
    else:
        raise HTTPException(503, f"Gemini niedostępny: {last_err}")

    full = resp.automatic_function_calling_history or []
    new_calls = full[state["afc_len"]:]
    state["afc_len"] = len(full)
    called = []
    for c in new_calls:
        for p in (c.parts or []):
            if p.function_call:
                called.append(p.function_call.name)

    text = (resp.text or "").strip()
    # Gemini bywa zwraca pusty content (parts=None, finish_reason=STOP) — szczególnie po
    # AFC chain albo przy pierwszym turn z dużym promptem. Wymuszamy follow-up.
    if not text:
        if called:
            follow_prompt = (
                "Podsumuj po polsku w 1–3 zdaniach to, co przed chwilą wykonałeś — "
                "tak by użytkownik wiedział co znaleziono/zrobiono. Bez kolejnych wywołań narzędzi."
            )
        else:
            follow_prompt = (
                f"Wykonaj ponownie polecenie użytkownika: \"{req.message}\". "
                "Wywołaj odpowiednie narzędzia jeśli trzeba i napisz tekst odpowiedzi po polsku."
            )
        for _ in range(2):
            try:
                follow = state["chat"].send_message(follow_prompt)
            except Exception as e:
                print(f"[chat] follow-up failed: {e}", file=sys.stderr)
                break
            full2 = follow.automatic_function_calling_history or []
            new_calls2 = full2[state["afc_len"]:]
            state["afc_len"] = len(full2)
            for c in new_calls2:
                for p in (c.parts or []):
                    if p.function_call:
                        called.append(p.function_call.name)
            text = (follow.text or "").strip()
            if text:
                break

    if not text:
        text = (f"(wywołałem: {', '.join(called)} — ale model nie wygenerował tekstu)"
                if called else "(brak odpowiedzi)")
    return ChatResp(text=text, tools_called=called)


if __name__ == "__main__":
    uvicorn.run(app, host="127.0.0.1", port=PORT, log_level="info")
