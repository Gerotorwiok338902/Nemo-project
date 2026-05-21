#!/usr/bin/env python3
"""Klient CLI do gadania z lokalnym jarvis_server.
Tryby:
  jarvis                — interaktywny REPL (jak dawne jarvis.py)
  jarvis "co masz"      — one-shot
  jarvis /reset         — czyści kontekst
  jarvis /tools         — lista narzędzi
  jarvis /health        — status serwera"""
import json
import os
import sys
import urllib.error
import urllib.request

PORT = int(os.environ.get("JARVIS_PORT", "8765"))
URL = f"http://127.0.0.1:{PORT}"


def _post(path, data=None):
    body = json.dumps(data or {}).encode()
    req = urllib.request.Request(
        f"{URL}{path}", data=body, headers={"Content-Type": "application/json"}, method="POST"
    )
    with urllib.request.urlopen(req, timeout=180) as r:
        return json.loads(r.read())


def _get(path):
    with urllib.request.urlopen(f"{URL}{path}", timeout=10) as r:
        return json.loads(r.read())


def _check_server():
    try:
        return _get("/health")
    except Exception as e:
        print(f"❌ Backend offline na {URL}: {e}", file=sys.stderr)
        print("   Uruchom: launchctl load ~/Library/LaunchAgents/com.jarvis.server.plist")
        print("   Albo:    bash ~/Desktop/jarvis/install_service.sh")
        sys.exit(1)


def repl():
    h = _check_server()
    print(f"Jarvis · {h['model']} · {h['tools']} narzędzi · {URL}")
    print("Komendy: /quit, /reset, /tools, /health")
    while True:
        try:
            msg = input("\n› ").strip()
        except (EOFError, KeyboardInterrupt):
            print()
            break
        if not msg:
            continue
        if msg in ("/quit", "/q", "/exit"):
            break
        if msg == "/reset":
            _post("/reset")
            print("↻ kontekst wyczyszczony")
            continue
        if msg == "/health":
            print(json.dumps(_get("/health"), indent=2))
            continue
        if msg == "/tools":
            for t in _get("/tools"):
                print(f"  · {t['name']:30s} {t['doc'][:60]}")
            continue
        try:
            r = _post("/chat", {"message": msg})
            if r["tools_called"]:
                print(f"  → {' · '.join(r['tools_called'])}")
            print(r["text"])
        except urllib.error.HTTPError as e:
            print(f"❌ HTTP {e.code}: {e.read().decode()[:300]}")
        except Exception as e:
            print(f"❌ {e}")


def one_shot(args):
    _check_server()
    if args[0] == "/reset":
        _post("/reset")
        print("↻ reset")
        return
    if args[0] == "/health":
        print(json.dumps(_get("/health"), indent=2))
        return
    if args[0] == "/tools":
        for t in _get("/tools"):
            print(f"{t['name']:30s} {t['doc'][:60]}")
        return
    msg = " ".join(args)
    r = _post("/chat", {"message": msg})
    if r["tools_called"]:
        print(f"→ {' · '.join(r['tools_called'])}", file=sys.stderr)
    print(r["text"])


if __name__ == "__main__":
    if len(sys.argv) > 1:
        one_shot(sys.argv[1:])
    else:
        repl()
