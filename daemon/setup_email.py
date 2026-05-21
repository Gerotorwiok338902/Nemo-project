#!/usr/bin/env python3
"""Interaktywny konfigurator konta email Jarvisa.
Hasło trafia do macOS Keychain, konfiguracja do ~/.jarvis/email_config.json."""
import getpass
import json
import smtplib
import sys
from pathlib import Path

import keyring

JARVIS_DIR = Path.home() / ".jarvis"
JARVIS_DIR.mkdir(exist_ok=True)
CONFIG_PATH = JARVIS_DIR / "email_config.json"
KEYCHAIN_SERVICE = "jarvis_email"

PRESETS = {
    "1": ("Gmail",   "smtp.gmail.com",          587, "imap.gmail.com",          993),
    "2": ("iCloud",  "smtp.mail.me.com",        587, "imap.mail.me.com",        993),
    "3": ("Outlook", "smtp-mail.outlook.com",   587, "imap-mail.outlook.com",   993),
    "4": ("Yahoo",   "smtp.mail.yahoo.com",     587, "imap.mail.yahoo.com",     993),
    "5": ("Inny",    None, None, None, None),
}


def main() -> None:
    print("\n=== Konfiguracja konta email Jarvisa ===\n")
    print("Wybierz dostawcę poczty:")
    for k, (name, *_) in PRESETS.items():
        print(f"  {k}. {name}")
    choice = input("\nNumer [1]: ").strip() or "1"
    if choice not in PRESETS:
        print(f"Nieznany wybór: {choice}")
        sys.exit(1)

    provider, smtp_h, smtp_p, imap_h, imap_p = PRESETS[choice]
    if provider == "Inny":
        smtp_h = input("SMTP host (np. smtp.example.com): ").strip()
        smtp_p = int(input("SMTP port [587]: ").strip() or "587")
        imap_h = input("IMAP host (np. imap.example.com): ").strip()
        imap_p = int(input("IMAP port [993]: ").strip() or "993")

    if provider == "Gmail":
        print("\n⚠️  Gmail wymaga 'hasła aplikacji' (nie zwykłego hasła do konta).")
        print("   1. Włącz 2FA: https://myaccount.google.com/security")
        print("   2. Wygeneruj hasło: https://myaccount.google.com/apppasswords")
        print("   3. Skopiuj 16-znakowe hasło bez spacji.\n")
    elif provider == "iCloud":
        print("\n⚠️  iCloud wymaga 'hasła specyficznego dla aplikacji'.")
        print("   Wygeneruj na https://account.apple.com → Sign-In and Security → App-Specific Passwords.\n")

    address = input(f"Adres email Jarvisa (np. jarvis.assistant@gmail.com): ").strip()
    if not address or "@" not in address:
        print("Niepoprawny adres.")
        sys.exit(1)

    password = getpass.getpass("Hasło (NIE wyświetli się): ").strip()
    if not password:
        print("Hasło puste — przerywam.")
        sys.exit(1)

    print("\nTestuję połączenie SMTP...")
    try:
        with smtplib.SMTP(smtp_h, smtp_p, timeout=15) as s:
            s.starttls()
            s.login(address, password)
        print("✓ SMTP login OK")
    except Exception as e:
        print(f"✗ Błąd SMTP: {e}")
        if input("\nZapisać mimo błędu? [t/N]: ").strip().lower() != "t":
            sys.exit(1)

    keyring.set_password(KEYCHAIN_SERVICE, address, password)
    config = {
        "address": address,
        "provider": provider,
        "smtp_host": smtp_h,
        "smtp_port": smtp_p,
        "imap_host": imap_h,
        "imap_port": imap_p,
    }
    CONFIG_PATH.write_text(json.dumps(config, indent=2, ensure_ascii=False))
    print(f"\n✓ Konfiguracja zapisana: {CONFIG_PATH}")
    print(f"✓ Hasło bezpiecznie w macOS Keychain (service: {KEYCHAIN_SERVICE}, account: {address})")

    user_email = input("\nTwój główny email (na który Jarvis ma wysyłać domyślnie) [Enter = pomiń]: ").strip()
    if user_email:
        memory_path = JARVIS_DIR / "memory.json"
        mem = json.loads(memory_path.read_text()) if memory_path.exists() else {"aliases": {}, "facts": []}
        mem["aliases"]["mój email"] = {"value": user_email, "kind": "contact", "note": "główny email użytkownika"}
        memory_path.write_text(json.dumps(mem, indent=2, ensure_ascii=False))
        print(f"✓ Twój email zapisany w pamięci Jarvisa")

    print("\nGotowe. Restart Jarvisa i spróbuj: 'wyślij mi maila testowego'")


if __name__ == "__main__":
    main()
