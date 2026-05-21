import Foundation

/// Persistowany przez wizarda pierwszego uruchomienia.
/// Plik: ~/.nemo/config.json. Daemon (jarvis_server.py) czyta to samo źródło.
struct NemoConfig: Codable, Equatable {
    var apiKey: String
    var language: String       // "pl" | "en" | "de" | "ru" | "uk" | ...
    var tier: String           // "eco" | "standard" | "pro" — model dobiera daemon na podstawie tieru
    var enabledCategories: [String]

    static let `default` = NemoConfig(
        apiKey: "",
        language: "en",
        tier: "standard",
        enabledCategories: ToolCatalog.defaultEnabledIDs
    )

    init(apiKey: String, language: String, tier: String, enabledCategories: [String]) {
        self.apiKey = apiKey
        self.language = language
        self.tier = tier
        self.enabledCategories = enabledCategories
    }

    enum CodingKeys: String, CodingKey { case apiKey, language, tier, enabledCategories }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.apiKey = try c.decode(String.self, forKey: .apiKey)
        self.language = (try? c.decode(String.self, forKey: .language)) ?? "en"
        self.tier = (try? c.decode(String.self, forKey: .tier)) ?? "standard"
        self.enabledCategories = (try? c.decode([String].self, forKey: .enabledCategories))
            ?? ToolCatalog.defaultEnabledIDs
    }
}

enum ConfigPaths {
    static var nemoDir: URL {
        URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent(".nemo")
    }
    static var configFile: URL { nemoDir.appendingPathComponent("config.json") }

    /// Stary plik klucza — utrzymujemy dla wstecznej kompatybilności z launchd plist.
    static var legacyKeyFile: URL {
        URL(fileURLWithPath: NSHomeDirectory())
            .appendingPathComponent(".jarvis")
            .appendingPathComponent("api_key")
    }
}

final class NemoConfigStore {
    static let shared = NemoConfigStore()
    private init() {}

    var isConfigured: Bool {
        guard let c = load() else { return false }
        return !c.apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    func load() -> NemoConfig? {
        guard let data = try? Data(contentsOf: ConfigPaths.configFile) else { return nil }
        return try? JSONDecoder().decode(NemoConfig.self, from: data)
    }

    func save(_ config: NemoConfig) throws {
        try FileManager.default.createDirectory(
            at: ConfigPaths.nemoDir, withIntermediateDirectories: true
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(config)
        try data.write(to: ConfigPaths.configFile, options: .atomic)
        try? FileManager.default.createDirectory(
            at: ConfigPaths.legacyKeyFile.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try? config.apiKey.write(
            to: ConfigPaths.legacyKeyFile, atomically: true, encoding: .utf8
        )
    }
}

// MARK: - Katalog narzędzi (musi być spójny z jarvis.py TOOL_CATEGORIES)

struct ToolCategory: Identifiable, Hashable {
    let id: String
    let title: String
    let icon: String
    let summary: String
    let access: String
    let defaultOn: Bool
}

enum ToolCatalog {
    static let defaultModel = "gemini-2.5-flash"

    static let models: [ModelOption] = [
        ModelOption(
            id: "gemini-2.5-flash",
            title: "Flash 2.5",
            tag: "ZALECANY",
            blurb: "Szybki, tani, świetnie radzi sobie z 95% codziennych zadań.",
            price: "Tanio · ~$0.30 / mln tokenów wejścia"
        ),
        ModelOption(
            id: "gemini-2.5-pro",
            title: "Pro 2.5",
            tag: "DLA EKSPERTÓW",
            blurb: "Wolniejszy, ale lepiej radzi sobie z trudnym kodem i dłuższym rozumowaniem.",
            price: "Drożej · ~$1.25 / mln tokenów wejścia (×4 vs Flash)"
        ),
    ]

    static let categories: [ToolCategory] = [
        ToolCategory(
            id: "files", title: "Pliki i pulpit", icon: "folder.fill",
            summary: "Czytanie, zapisywanie, wyszukiwanie plików; schowek.",
            access: "Twoje pliki na dysku.",
            defaultOn: true
        ),
        ToolCategory(
            id: "web", title: "Internet i przeglądarka", icon: "globe",
            summary: "Wyszukiwanie w Google, otwieranie stron, klikanie w Safari, YouTube.",
            access: "Otwarte połączenie z internetem, kontrola Safari.",
            defaultOn: true
        ),
        ToolCategory(
            id: "system", title: "Sterowanie systemem", icon: "terminal.fill",
            summary: "Otwieranie aplikacji, komendy shell, AppleScript, powiadomienia, okna.",
            access: "Może uruchamiać dowolne polecenia jak ty w terminalu.",
            defaultOn: true
        ),
        ToolCategory(
            id: "memory", title: "Pamięć Nemo", icon: "brain.head.profile",
            summary: "Zapamiętuje fakty o tobie i twoich preferencjach między rozmowami.",
            access: "Lokalny plik ~/.jarvis/memory.json.",
            defaultOn: true
        ),
        ToolCategory(
            id: "messages", title: "Wiadomości i kontakty", icon: "message.fill",
            summary: "Wysyłanie iMessage, FaceTime, wyszukiwanie kontaktów.",
            access: "Twoja Książka adresowa i app Wiadomości.",
            defaultOn: false
        ),
        ToolCategory(
            id: "music", title: "Apple Music / Spotify", icon: "music.note",
            summary: "Odtwarzanie playlist, sterowanie pauzą/następnym, wyszukiwanie utworów.",
            access: "App Music albo Spotify.",
            defaultOn: false
        ),
        ToolCategory(
            id: "email", title: "Email iCloud", icon: "envelope.fill",
            summary: "Czytanie skrzynki, wysyłanie wiadomości.",
            access: "Twój iCloud email (hasło app-specific w Pęku kluczy).",
            defaultOn: false
        ),
        ToolCategory(
            id: "calendar", title: "Kalendarz i przypomnienia", icon: "calendar",
            summary: "Tworzenie wydarzeń, zadań, listowanie nadchodzących spotkań.",
            access: "iCloud Calendar i Reminders (CalDAV).",
            defaultOn: true
        ),
        ToolCategory(
            id: "notes", title: "Notatki Apple", icon: "note.text",
            summary: "Czytanie, tworzenie i wyszukiwanie notatek.",
            access: "App Notatki.",
            defaultOn: true
        ),
        ToolCategory(
            id: "hardware", title: "Sprzęt: dźwięk, ekran, WiFi, Bluetooth", icon: "switch.2",
            summary: "Głośność, jasność, dark mode, sieć, bluetooth, bateria.",
            access: "Ustawienia systemowe Maca.",
            defaultOn: true
        ),
        ToolCategory(
            id: "travel", title: "Podróże", icon: "airplane",
            summary: "Loty, hotele, pociągi PKP, atrakcje na mapach.",
            access: "Tylko otwiera linki w przeglądarce.",
            defaultOn: false
        ),
        ToolCategory(
            id: "focus", title: "Skupienie i tryby", icon: "moon.fill",
            summary: "Włącza/wyłącza Do Not Disturb, własne tryby pracy.",
            access: "Tryby Skupienia macOS.",
            defaultOn: false
        ),
        ToolCategory(
            id: "health", title: "Apple Health", icon: "heart.fill",
            summary: "Podsumowanie kroków, treningów, snu z eksportu Zdrowia.",
            access: "Plik export.zip wyeksportowany z app Zdrowie (ręcznie).",
            defaultOn: false
        ),
        ToolCategory(
            id: "briefing", title: "Briefingi (poranne podsumowania)", icon: "newspaper.fill",
            summary: "Zaplanowane podsumowanie dnia o określonej godzinie.",
            access: "Pisze do logów, ewentualnie wysyła email.",
            defaultOn: false
        ),
        ToolCategory(
            id: "time", title: "Time tracking", icon: "stopwatch.fill",
            summary: "Mierzy czas spędzony na zadaniach, raporty dzienne.",
            access: "Lokalny plik czasów.",
            defaultOn: false
        ),
        ToolCategory(
            id: "scheduler", title: "Harmonogramy i timery", icon: "alarm.fill",
            summary: "Pojedyncze i powtarzane zadania (np. „o 19 przypomnij mi…”).",
            access: "Tworzy launchd timery.",
            defaultOn: true
        ),
        ToolCategory(
            id: "shortcuts", title: "Apple Shortcuts", icon: "square.stack.3d.up.fill",
            summary: "Wywołanie twoich istniejących Skrótów po nazwie.",
            access: "App Skróty.",
            defaultOn: false
        ),
        ToolCategory(
            id: "iphone", title: "Komunikacja z iPhonem", icon: "iphone",
            summary: "Push przez ntfy, otwieranie URL-i, schowek przez Skróty.",
            access: "Wymaga jednorazowej konfiguracji w app Skróty na iPhonie.",
            defaultOn: false
        ),
    ]

    static var defaultEnabledIDs: [String] {
        categories.filter { $0.defaultOn }.map(\.id)
    }
}

struct ModelOption: Identifiable, Hashable {
    let id: String
    let title: String
    let tag: String
    let blurb: String
    let price: String
}
