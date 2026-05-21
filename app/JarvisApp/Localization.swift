import SwiftUI

// MARK: - Wspierane języki

enum Lang: String, CaseIterable, Identifiable, Codable {
    case pl, en, de, ru, uk, fr, es, it, cs, nl, bg, lt, sv, no, zh, ja

    var id: String { rawValue }

    /// Nazwa języka W JEGO WŁASNYM JĘZYKU (na karcie wyboru).
    var native: String {
        switch self {
        case .pl: return "Polski"
        case .en: return "English"
        case .de: return "Deutsch"
        case .ru: return "Русский"
        case .uk: return "Українська"
        case .fr: return "Français"
        case .es: return "Español"
        case .it: return "Italiano"
        case .cs: return "Čeština"
        case .nl: return "Nederlands"
        case .bg: return "Български"
        case .lt: return "Lietuvių"
        case .sv: return "Svenska"
        case .no: return "Norsk"
        case .zh: return "中文"
        case .ja: return "日本語"
        }
    }

    /// Emoji flagi.
    var flag: String {
        switch self {
        case .pl: return "🇵🇱"
        case .en: return "🇬🇧"
        case .de: return "🇩🇪"
        case .ru: return "🇷🇺"
        case .uk: return "🇺🇦"
        case .fr: return "🇫🇷"
        case .es: return "🇪🇸"
        case .it: return "🇮🇹"
        case .cs: return "🇨🇿"
        case .nl: return "🇳🇱"
        case .bg: return "🇧🇬"
        case .lt: return "🇱🇹"
        case .sv: return "🇸🇪"
        case .no: return "🇳🇴"
        case .zh: return "🇨🇳"
        case .ja: return "🇯🇵"
        }
    }

    /// Nazwa po angielsku — używana w system prompt addon dla Gemini.
    var englishName: String {
        switch self {
        case .pl: return "Polish"
        case .en: return "English"
        case .de: return "German"
        case .ru: return "Russian"
        case .uk: return "Ukrainian"
        case .fr: return "French"
        case .es: return "Spanish"
        case .it: return "Italian"
        case .cs: return "Czech"
        case .nl: return "Dutch"
        case .bg: return "Bulgarian"
        case .lt: return "Lithuanian"
        case .sv: return "Swedish"
        case .no: return "Norwegian"
        case .zh: return "Chinese"
        case .ja: return "Japanese"
        }
    }
}

// MARK: - Localizer

@MainActor
final class Localizer: ObservableObject {
    static let shared = Localizer()

    @Published var current: Lang

    init() {
        if let cfg = NemoConfigStore.shared.load(),
           let l = Lang(rawValue: cfg.language) {
            self.current = l
        } else {
            let code = String(Locale.current.identifier.prefix(2)).lowercased()
            self.current = Lang(rawValue: code) ?? .en
        }
    }

    func tr(_ key: String, default fallback: String? = nil) -> String {
        // Najpierw główny słownik, potem słownik kategorii narzędzi.
        if let val = Localizer.dict[key]?[current] { return val }
        if let val = Localizer.categoriesDict[key]?[current] { return val }
        if let val = Localizer.dict[key]?[.en] { return val }
        if let val = Localizer.categoriesDict[key]?[.en] { return val }
        return fallback ?? key
    }

    func set(_ lang: Lang) { current = lang }
}

// MARK: - Słownik tłumaczeń
// Kompaktowy zapis: każdy klucz mapuje na 16 wariantów.

private func L16(
    _ pl: String, _ en: String, _ de: String, _ ru: String,
    _ uk: String, _ fr: String, _ es: String, _ it: String,
    _ cs: String, _ nl: String, _ bg: String, _ lt: String,
    _ sv: String, _ no: String, _ zh: String, _ ja: String
) -> [Lang: String] {
    [.pl: pl, .en: en, .de: de, .ru: ru, .uk: uk, .fr: fr, .es: es,
     .it: it, .cs: cs, .nl: nl, .bg: bg, .lt: lt, .sv: sv, .no: no,
     .zh: zh, .ja: ja]
}

extension Localizer {
    static let dict: [String: [Lang: String]] = [

        // ---------- Wizard: nagłówki kroków ----------
        "wizard.title.lang": L16(
            "Język",
            "Language",
            "Sprache",
            "Язык",
            "Мова",
            "Langue",
            "Idioma",
            "Lingua",
            "Jazyk",
            "Taal",
            "Език",
            "Kalba",
            "Språk",
            "Språk",
            "语言",
            "言語"
        ),
        "wizard.title.welcome": L16(
            "Witaj", "Welcome", "Willkommen", "Добро пожаловать", "Ласкаво просимо",
            "Bienvenue", "Bienvenido", "Benvenuto", "Vítej", "Welkom",
            "Добре дошъл", "Sveiki", "Välkommen", "Velkommen", "欢迎", "ようこそ"
        ),
        "wizard.title.apikey": L16(
            "Klucz Gemini API", "Gemini API key", "Gemini API-Schlüssel", "Ключ Gemini API", "Ключ Gemini API",
            "Clé API Gemini", "Clave API de Gemini", "Chiave API Gemini", "Klíč Gemini API", "Gemini API-sleutel",
            "Gemini API ключ", "Gemini API raktas", "Gemini API-nyckel", "Gemini API-nøkkel", "Gemini API 密钥", "Gemini API キー"
        ),
        "wizard.title.tier": L16(
            "Wybierz tryb działania", "Choose a mode", "Modus wählen", "Выберите режим", "Виберіть режим",
            "Choisir le mode", "Elegir modo", "Scegli modalità", "Zvolit režim", "Modus kiezen",
            "Изберете режим", "Pasirinkite režimą", "Välj läge", "Velg modus", "选择模式", "モードを選択"
        ),
        "wizard.title.tools": L16(
            "Co Nemo może robić", "What Nemo can do", "Was Nemo darf", "Что Nemo может делать", "Що Nemo може робити",
            "Ce que Nemo peut faire", "Lo que Nemo puede hacer", "Cosa può fare Nemo", "Co Nemo umí", "Wat Nemo mag doen",
            "Какво може Nemo", "Ką Nemo gali daryti", "Vad Nemo kan göra", "Hva Nemo kan", "Nemo 能做什么", "Nemo にできること"
        ),

        // ---------- Wizard: przyciski ----------
        "btn.back": L16(
            "Wstecz", "Back", "Zurück", "Назад", "Назад",
            "Retour", "Atrás", "Indietro", "Zpět", "Terug",
            "Назад", "Atgal", "Tillbaka", "Tilbake", "返回", "戻る"
        ),
        "btn.next": L16(
            "Dalej", "Next", "Weiter", "Далее", "Далі",
            "Suivant", "Siguiente", "Avanti", "Dál", "Volgende",
            "Напред", "Toliau", "Nästa", "Neste", "下一步", "次へ"
        ),
        "btn.finish": L16(
            "Zapisz i uruchom Nemo", "Save and launch Nemo", "Speichern und Nemo starten",
            "Сохранить и запустить Nemo", "Зберегти й запустити Nemo",
            "Enregistrer et lancer Nemo", "Guardar y abrir Nemo", "Salva e avvia Nemo",
            "Uložit a spustit Nemo", "Opslaan en Nemo starten",
            "Запази и стартирай Nemo", "Išsaugoti ir paleisti Nemo",
            "Spara och starta Nemo", "Lagre og start Nemo",
            "保存并启动 Nemo", "保存して Nemo を起動"
        ),

        // ---------- Lang step ----------
        "lang.headline": L16(
            "W jakim języku ma mówić Nemo?",
            "Which language should Nemo speak?",
            "In welcher Sprache soll Nemo sprechen?",
            "На каком языке должен говорить Nemo?",
            "Якою мовою має говорити Nemo?",
            "Dans quelle langue Nemo doit-il parler ?",
            "¿En qué idioma debe hablar Nemo?",
            "In quale lingua deve parlare Nemo?",
            "Jakým jazykem má Nemo mluvit?",
            "Welke taal moet Nemo spreken?",
            "На какъв език да говори Nemo?",
            "Kokia kalba turėtų kalbėti Nemo?",
            "Vilket språk ska Nemo prata?",
            "Hvilket språk skal Nemo snakke?",
            "Nemo 应该说哪种语言？",
            "Nemo は何語で話しますか？"
        ),
        "lang.subtitle": L16(
            "Po wyborze cały interfejs i odpowiedzi Nemo będą w tym języku. Możesz to zmienić później w ustawieniach.",
            "After your choice the entire interface and Nemo's replies will be in this language. You can change it later in settings.",
            "Nach der Auswahl wird die gesamte Oberfläche und Nemos Antworten in dieser Sprache sein. Du kannst sie später in den Einstellungen ändern.",
            "После выбора весь интерфейс и ответы Nemo будут на этом языке. Это можно изменить позже в настройках.",
            "Після вибору весь інтерфейс і відповіді Nemo будуть цією мовою. Це можна змінити пізніше в налаштуваннях.",
            "Après votre choix, toute l'interface et les réponses de Nemo seront dans cette langue. Vous pourrez la changer plus tard dans les paramètres.",
            "Tras tu elección toda la interfaz y las respuestas de Nemo estarán en este idioma. Puedes cambiarlo más tarde en ajustes.",
            "Dopo la scelta tutta l'interfaccia e le risposte di Nemo saranno in questa lingua. Puoi cambiarla più tardi nelle impostazioni.",
            "Po výběru bude celé rozhraní a odpovědi Nemo v tomto jazyce. Můžeš to později změnit v nastavení.",
            "Na je keuze zijn de hele interface en Nemo's antwoorden in deze taal. Je kunt dit later wijzigen in instellingen.",
            "След избора целият интерфейс и отговорите на Nemo ще са на този език. Можеш да го промениш по-късно в настройките.",
            "Po pasirinkimo visa sąsaja ir Nemo atsakymai bus šia kalba. Galite tai pakeisti vėliau nustatymuose.",
            "Efter ditt val är hela gränssnittet och Nemos svar på detta språk. Du kan ändra det senare i inställningarna.",
            "Etter valget vil hele grensesnittet og Nemos svar være på dette språket. Du kan endre det senere i innstillingene.",
            "选择后整个界面和 Nemo 的回答都将使用此语言。您可以稍后在设置中更改。",
            "選択後、すべてのインターフェースと Nemo の返答はこの言語になります。後で設定から変更できます。"
        ),

        // ---------- Welcome step ----------
        "welcome.title": L16(
            "Cześć! Jestem Nemo.",
            "Hi! I'm Nemo.",
            "Hallo! Ich bin Nemo.",
            "Привет! Я Nemo.",
            "Привіт! Я Nemo.",
            "Salut ! Je suis Nemo.",
            "¡Hola! Soy Nemo.",
            "Ciao! Sono Nemo.",
            "Ahoj! Já jsem Nemo.",
            "Hoi! Ik ben Nemo.",
            "Здравей! Аз съм Nemo.",
            "Sveiki! Aš esu Nemo.",
            "Hej! Jag är Nemo.",
            "Hei! Jeg er Nemo.",
            "你好！我是 Nemo。",
            "こんにちは！私は Nemo です。"
        ),
        "welcome.subtitle": L16(
            "Twój osobisty asystent AI, który mieszka na pasku menu Maca. Pomogę ci z plikami, mailem, kalendarzem, muzyką, systemem i wieloma innymi rzeczami — wystarczy, że napiszesz lub powiesz, czego potrzebujesz.",
            "Your personal AI assistant living in your Mac's menu bar. I can help with files, mail, calendar, music, system and many other things — just write or speak what you need.",
            "Dein persönlicher KI-Assistent in der Menüleiste deines Macs. Ich helfe dir mit Dateien, Mail, Kalender, Musik, System und vielem mehr — schreib oder sprich einfach, was du brauchst.",
            "Твой личный ИИ-ассистент в строке меню Mac. Помогу с файлами, почтой, календарём, музыкой, системой и многим другим — просто напиши или скажи, что нужно.",
            "Твій особистий ШІ-асистент у рядку меню Mac. Допоможу з файлами, поштою, календарем, музикою, системою та багатьом іншим — просто напиши або скажи, що потрібно.",
            "Votre assistant IA personnel installé dans la barre des menus du Mac. Je peux gérer fichiers, e-mails, agenda, musique, système et bien plus — écris ou dis simplement ce qu'il te faut.",
            "Tu asistente personal de IA en la barra de menús del Mac. Te ayudo con archivos, correo, calendario, música, sistema y mucho más — solo escribe o di lo que necesitas.",
            "Il tuo assistente IA personale nella barra dei menu del Mac. Ti aiuto con file, mail, calendario, musica, sistema e molto altro — basta scrivere o dire cosa serve.",
            "Tvůj osobní AI asistent v liště nabídek Macu. Pomůžu se soubory, mailem, kalendářem, hudbou, systémem a mnohým dalším — stačí napsat nebo říct, co potřebuješ.",
            "Je persoonlijke AI-assistent in de menubalk van je Mac. Ik help met bestanden, e-mail, agenda, muziek, systeem en veel meer — schrijf of zeg gewoon wat je nodig hebt.",
            "Твоят личен AI асистент в лентата с менюта на Mac. Помагам с файлове, поща, календар, музика, система и още много — просто напиши или кажи какво ти трябва.",
            "Tavo asmeninis AI asistentas Mac meniu juostoje. Padėsiu su failais, paštu, kalendoriumi, muzika, sistema ir daugeliu kitų dalykų — tiesiog parašyk arba pasakyk, ko reikia.",
            "Din personliga AI-assistent i Macens menyrad. Jag hjälper dig med filer, mejl, kalender, musik, system och mycket mer — bara skriv eller säg vad du behöver.",
            "Din personlige KI-assistent i menylinjen på Mac-en. Jeg hjelper med filer, e-post, kalender, musikk, system og mye mer — bare skriv eller si hva du trenger.",
            "您的个人 AI 助手，常驻 Mac 菜单栏。我可以帮你处理文件、邮件、日历、音乐、系统等众多事项 — 直接告诉我你需要什么。",
            "Mac のメニューバーに常駐する、あなた専用の AI アシスタント。ファイル、メール、カレンダー、音楽、システムなど、必要なことを書くか話すだけで対応します。"
        ),
        "welcome.bullet1": L16(
            "Wkleisz swój klucz Gemini (pokażę ci, gdzie go wziąć).",
            "Paste your Gemini key (I'll show you where to get it).",
            "Du fügst deinen Gemini-Schlüssel ein (ich zeige dir wo).",
            "Вставишь свой ключ Gemini (покажу, где его взять).",
            "Вставиш свій ключ Gemini (покажу, де його взяти).",
            "Tu colles ta clé Gemini (je t'indique où la trouver).",
            "Pegarás tu clave de Gemini (te muestro dónde obtenerla).",
            "Incolli la tua chiave Gemini (ti mostro dove prenderla).",
            "Vložíš svůj klíč Gemini (ukážu ti kde ho získat).",
            "Je plakt je Gemini-sleutel (ik laat zien waar je hem haalt).",
            "Поставяш Gemini ключа си (ще ти покажа откъде да го вземеш).",
            "Įklijuosi savo Gemini raktą (parodysiu kur jį gauti).",
            "Klistrar in din Gemini-nyckel (jag visar var du får den).",
            "Limer inn Gemini-nøkkelen din (jeg viser hvor du henter den).",
            "粘贴你的 Gemini 密钥（我会告诉你在哪里获取）。",
            "Gemini キーを貼り付ける（取得先を案内します）。"
        ),
        "welcome.bullet2": L16(
            "Wybierzesz tryb działania: Eco, Standard albo Pro.",
            "Pick a mode: Eco, Standard, or Pro.",
            "Wählst einen Modus: Eco, Standard oder Pro.",
            "Выберешь режим: Eco, Standard или Pro.",
            "Вибереш режим: Eco, Standard або Pro.",
            "Choisis un mode : Eco, Standard ou Pro.",
            "Eliges un modo: Eco, Standard o Pro.",
            "Scegli una modalità: Eco, Standard o Pro.",
            "Vybereš režim: Eco, Standard nebo Pro.",
            "Kies een modus: Eco, Standard of Pro.",
            "Избираш режим: Eco, Standard или Pro.",
            "Pasirinksi režimą: Eco, Standard arba Pro.",
            "Välj ett läge: Eco, Standard eller Pro.",
            "Velg en modus: Eco, Standard eller Pro.",
            "选择模式：Eco、Standard 或 Pro。",
            "モードを選択：Eco、Standard、または Pro。"
        ),
        "welcome.bullet3": L16(
            "Zaznaczysz, do czego mam mieć dostęp — masz pełną kontrolę.",
            "Choose what I can access — you're in full control.",
            "Du bestimmst worauf ich Zugriff habe — du behältst die volle Kontrolle.",
            "Отметишь, к чему мне иметь доступ — у тебя полный контроль.",
            "Позначиш, до чого мені мати доступ — у тебе повний контроль.",
            "Tu coches ce à quoi j'ai accès — tu gardes le contrôle complet.",
            "Marcas a qué puedo acceder — tienes el control total.",
            "Scegli a cosa posso accedere — hai il controllo completo.",
            "Označíš, k čemu mám mít přístup — máš plnou kontrolu.",
            "Je vinkt aan waar ik toegang toe heb — jij houdt de controle.",
            "Маркираш до какво да имам достъп — ти държиш контрола.",
            "Pažymėsi, prie ko galiu prieiti — turi visišką kontrolę.",
            "Du kryssar i vad jag får komma åt — du har full kontroll.",
            "Du krysser av hva jeg får tilgang til — du har full kontroll.",
            "勾选我可以访问的内容 — 你掌握全部控制权。",
            "私がアクセスできる範囲を選択 — あなたが完全にコントロールします。"
        ),

        // ---------- API key step ----------
        "api.howto": L16(
            "Skąd wziąć klucz?", "Where do I get a key?", "Wo bekomme ich den Schlüssel?",
            "Где взять ключ?", "Де взяти ключ?",
            "Où trouver la clé ?", "¿Dónde consigo la clave?", "Dove ottenere la chiave?",
            "Kde získat klíč?", "Waar haal ik een sleutel?",
            "Откъде да взема ключ?", "Kur gauti raktą?",
            "Var hittar jag nyckeln?", "Hvor får jeg nøkkelen?",
            "在哪里获取密钥？", "キーの取得先"
        ),
        "api.step1": L16(
            "Wejdź na:", "Go to:", "Gehe zu:", "Перейди на:", "Перейди на:",
            "Va sur :", "Ve a:", "Vai su:", "Jdi na:", "Ga naar:",
            "Отиди на:", "Eik į:", "Gå till:", "Gå til:", "前往：", "次のページへ："
        ),
        "api.step2": L16(
            "Zaloguj się kontem Google.", "Sign in with your Google account.",
            "Melde dich mit deinem Google-Konto an.", "Войди с аккаунтом Google.",
            "Увійди обліковим записом Google.", "Connecte-toi avec ton compte Google.",
            "Inicia sesión con tu cuenta Google.", "Accedi con il tuo account Google.",
            "Přihlas se účtem Google.", "Log in met je Google-account.",
            "Влез с акаунта си в Google.", "Prisijunkite Google paskyra.",
            "Logga in med ditt Google-konto.", "Logg inn med Google-kontoen.",
            "使用 Google 账号登录。", "Google アカウントでサインイン。"
        ),
        "api.step3": L16(
            "Kliknij „Create API key” i skopiuj wygenerowany ciąg.",
            "Click \"Create API key\" and copy the generated string.",
            "Klick auf „Create API key“ und kopiere die Zeichenkette.",
            "Нажми «Create API key» и скопируй ключ.",
            "Натисни «Create API key» і скопіюй ключ.",
            "Clique sur « Create API key » et copie la chaîne générée.",
            "Haz clic en \"Create API key\" y copia la cadena generada.",
            "Clicca su \"Create API key\" e copia la stringa generata.",
            "Klikni na „Create API key“ a zkopíruj vygenerovaný řetězec.",
            "Klik op \"Create API key\" en kopieer de gegenereerde sleutel.",
            "Натисни „Create API key“ и копирай низа.",
            "Spustelėk „Create API key“ ir nukopijuok eilutę.",
            "Klicka på \"Create API key\" och kopiera strängen.",
            "Klikk «Create API key» og kopier strengen.",
            "点击 \"Create API key\" 并复制生成的密钥。",
            "「Create API key」をクリックして生成された文字列をコピー。"
        ),
        "api.step4": L16(
            "Wklej go poniżej.", "Paste it below.", "Füge ihn unten ein.",
            "Вставь его ниже.", "Встав його нижче.",
            "Colle-la ci-dessous.", "Pégalo abajo.", "Incollala qui sotto.",
            "Vlož ho níže.", "Plak hem hieronder.",
            "Постави го по-долу.", "Įklijuok jį žemiau.",
            "Klistra in den nedan.", "Lim den inn under.",
            "粘贴到下方。", "下に貼り付け。"
        ),
        "api.label": L16(
            "Twój klucz Gemini API", "Your Gemini API key", "Dein Gemini-API-Schlüssel",
            "Твой ключ Gemini API", "Твій ключ Gemini API",
            "Votre clé API Gemini", "Tu clave API de Gemini", "La tua chiave API Gemini",
            "Tvůj klíč Gemini API", "Jouw Gemini API-sleutel",
            "Твоят ключ за Gemini API", "Tavo Gemini API raktas",
            "Din Gemini API-nyckel", "Din Gemini API-nøkkel",
            "你的 Gemini API 密钥", "あなたの Gemini API キー"
        ),
        "btn.paste": L16(
            "Wklej", "Paste", "Einfügen", "Вставить", "Вставити",
            "Coller", "Pegar", "Incolla", "Vložit", "Plakken",
            "Постави", "Įklijuoti", "Klistra in", "Lim inn", "粘贴", "貼り付け"
        ),
        "api.security": L16(
            "Klucz zapisuję tylko lokalnie w `~/.nemo/config.json`. Nigdzie go nie wysyłam poza Google.",
            "I save the key locally only in `~/.nemo/config.json`. I never send it anywhere except Google.",
            "Ich speichere den Schlüssel nur lokal in `~/.nemo/config.json`. Er geht nirgendwohin außer zu Google.",
            "Ключ сохраняю только локально в `~/.nemo/config.json`. Никуда не отправляю кроме Google.",
            "Ключ зберігаю лише локально в `~/.nemo/config.json`. Нікуди не надсилаю окрім Google.",
            "J'enregistre la clé uniquement en local dans `~/.nemo/config.json`. Elle ne va nulle part sauf chez Google.",
            "Guardo la clave solo localmente en `~/.nemo/config.json`. No la envío a ningún sitio salvo Google.",
            "Salvo la chiave solo localmente in `~/.nemo/config.json`. Non la invio da nessuna parte tranne Google.",
            "Klíč ukládám pouze lokálně do `~/.nemo/config.json`. Nikam ho neposílám kromě Googlu.",
            "Ik sla de sleutel alleen lokaal op in `~/.nemo/config.json`. Ik stuur hem nergens heen behalve Google.",
            "Запазвам ключа само локално в `~/.nemo/config.json`. Не го изпращам никъде освен на Google.",
            "Raktą saugau tik vietoje `~/.nemo/config.json`. Niekur jo nesiunčiu išskyrus Google.",
            "Jag sparar nyckeln endast lokalt i `~/.nemo/config.json`. Den skickas ingen annanstans än till Google.",
            "Jeg lagrer nøkkelen kun lokalt i `~/.nemo/config.json`. Den sendes ingen andre steder enn til Google.",
            "密钥仅本地保存在 `~/.nemo/config.json`，绝不外发给除 Google 之外的任何方。",
            "キーは `~/.nemo/config.json` にローカル保存のみ。Google 以外には送信しません。"
        ),
        "api.warn": L16(
            "AI Studio ma darmowy limit, potem płacisz Google.",
            "AI Studio has a free quota; after that Google charges.",
            "AI Studio hat ein Freikontingent, danach zahlt man bei Google.",
            "У AI Studio есть бесплатный лимит, потом платишь Google.",
            "В AI Studio є безкоштовний ліміт, потім платиш Google.",
            "AI Studio a un quota gratuit, ensuite Google facture.",
            "AI Studio tiene un límite gratuito, después pagas a Google.",
            "AI Studio ha una quota gratuita, poi paghi Google.",
            "AI Studio má bezplatný limit, pak platíš Googlu.",
            "AI Studio heeft een gratis quotum; daarna betaal je Google.",
            "AI Studio има безплатен лимит, после плащаш на Google.",
            "AI Studio turi nemokamą limitą, paskui mokate Google.",
            "AI Studio har en gratiskvot, sedan tar Google betalt.",
            "AI Studio har en gratiskvote, så fakturerer Google.",
            "AI Studio 有免费额度，超出后由 Google 收费。",
            "AI Studio には無料枠があり、超過後は Google から課金されます。"
        ),
        "api.warn.spend": L16(
            "Limit miesięczny ustawisz w „Spending caps”: ai.studio/spend.",
            "Set a monthly cap in \"Spending caps\": ai.studio/spend.",
            "Monatslimit setzt du unter „Spending caps“: ai.studio/spend.",
            "Месячный лимит установи в «Spending caps»: ai.studio/spend.",
            "Місячний ліміт встанови в «Spending caps»: ai.studio/spend.",
            "Définis un plafond mensuel dans « Spending caps » : ai.studio/spend.",
            "Define un tope mensual en \"Spending caps\": ai.studio/spend.",
            "Imposta un tetto mensile in \"Spending caps\": ai.studio/spend.",
            "Měsíční strop nastavíš v „Spending caps“: ai.studio/spend.",
            "Stel een maandlimiet in onder \"Spending caps\": ai.studio/spend.",
            "Месечен лимит се задава в „Spending caps“: ai.studio/spend.",
            "Mėnesinę ribą nustatyk skiltyje „Spending caps“: ai.studio/spend.",
            "Sätt månadstak i \"Spending caps\": ai.studio/spend.",
            "Sett månedstak i «Spending caps»: ai.studio/spend.",
            "在 \"Spending caps\" 设置月度上限：ai.studio/spend。",
            "「Spending caps」で月額上限を設定：ai.studio/spend。"
        ),

        // ---------- Tier step ----------
        "tier.q": L16(
            "Jak intensywnie ma działać Nemo?",
            "How intensively should Nemo work?",
            "Wie intensiv soll Nemo arbeiten?",
            "Насколько интенсивно Nemo должен работать?",
            "Наскільки інтенсивно Nemo має працювати?",
            "Avec quelle intensité Nemo doit-il fonctionner ?",
            "¿Con qué intensidad debe trabajar Nemo?",
            "Quanto intensamente deve lavorare Nemo?",
            "Jak intenzivně má Nemo pracovat?",
            "Hoe intensief moet Nemo werken?",
            "Колко интензивно да работи Nemo?",
            "Kaip intensyviai turėtų dirbti Nemo?",
            "Hur intensivt ska Nemo arbeta?",
            "Hvor intensivt skal Nemo jobbe?",
            "Nemo 应该多么积极地工作？",
            "Nemo はどの程度集中的に動作すべきですか？"
        ),
        "tier.info": L16(
            "Tryb określa którego modelu AI używamy i jak wiele narzędzi może wywołać na jedno polecenie. Możesz go zmieniać w każdej chwili — trzy przyciski na górze okna czatu.",
            "Mode picks which AI model we use and how many tools it can call per request. You can switch anytime — three buttons at the top of the chat window.",
            "Der Modus legt das AI-Modell und die maximale Anzahl Tool-Aufrufe pro Anfrage fest. Du kannst jederzeit wechseln — drei Schalter oben im Chatfenster.",
            "Режим определяет какую модель ИИ используем и сколько инструментов вызывается на запрос. Меняй когда хочешь — три кнопки наверху окна чата.",
            "Режим визначає, яку модель ШІ використовуємо і скільки інструментів викликається на запит. Можеш міняти будь-коли — три кнопки вгорі вікна чату.",
            "Le mode détermine le modèle d'IA utilisé et le nombre d'outils appelés par requête. Tu peux changer à tout moment — trois boutons en haut du chat.",
            "El modo determina qué modelo de IA usamos y cuántas herramientas se llaman por petición. Puedes cambiar cuando quieras — tres botones arriba del chat.",
            "La modalità decide quale modello IA usare e quanti strumenti chiamare per richiesta. Puoi cambiare quando vuoi — tre pulsanti in alto nel chat.",
            "Režim určuje, jaký AI model používáme a kolik nástrojů se volá na požadavek. Můžeš měnit kdykoli — tři tlačítka nahoře v okně chatu.",
            "De modus bepaalt welk AI-model we gebruiken en hoeveel tools per opdracht worden aangeroepen. Je kunt altijd wisselen — drie knoppen bovenin het chatvenster.",
            "Режимът избира кой AI модел да ползваме и колко инструмента се извикват за заявка. Можеш да сменяш по всяко време — три бутона горе в чата.",
            "Režimas pasirenka, kurį AI modelį naudoti ir kiek įrankių iškviečiama vienai užklausai. Gali keisti bet kada — trys mygtukai pokalbio lango viršuje.",
            "Läget avgör vilken AI-modell vi använder och hur många verktyg som anropas per förfrågan. Du kan byta när som helst — tre knappar högst upp i chatten.",
            "Modus bestemmer hvilken AI-modell vi bruker og hvor mange verktøy som kalles per forespørsel. Du kan bytte når som helst — tre knapper øverst i chatten.",
            "模式决定使用哪个 AI 模型，以及每次请求最多调用多少工具。随时可在聊天窗口顶部的三个按钮中切换。",
            "モードで使用する AI モデルとリクエストごとに呼び出せるツール数が決まります。チャット画面上部の 3 つのボタンでいつでも切り替え可能。"
        ),
        "tier.tip": L16(
            "Zacznij od **Standard** — to dobry kompromis. Eco gdy chcesz oszczędzać, Pro gdy potrzebujesz najmocniejszego rozumowania.",
            "Start with **Standard** — a good compromise. Eco when you want to save, Pro when you need the strongest reasoning.",
            "Beginne mit **Standard** — guter Kompromiss. Eco zum Sparen, Pro für stärkste Argumentation.",
            "Начни со **Standard** — хороший компромисс. Eco для экономии, Pro для сильнейшего рассуждения.",
            "Почни зі **Standard** — добрий компроміс. Eco для економії, Pro для найсильнішого мислення.",
            "Commence par **Standard** — bon compromis. Eco pour économiser, Pro pour le raisonnement le plus puissant.",
            "Empieza con **Standard** — buen compromiso. Eco para ahorrar, Pro para razonamiento más potente.",
            "Inizia con **Standard** — buon compromesso. Eco per risparmiare, Pro per il ragionamento più potente.",
            "Začni se **Standardem** — dobrý kompromis. Eco pro úspory, Pro pro nejsilnější uvažování.",
            "Begin met **Standard** — goed compromis. Eco om te besparen, Pro voor sterkste redenering.",
            "Започни със **Standard** — добър компромис. Eco за пестене, Pro за най-силно разсъждение.",
            "Pradėk nuo **Standard** — geras kompromisas. Eco taupymui, Pro stipriausiam mąstymui.",
            "Börja med **Standard** — bra kompromiss. Eco för att spara, Pro när du behöver starkast resonemang.",
            "Start med **Standard** — godt kompromiss. Eco for å spare, Pro for sterkest resonnering.",
            "建议从 **Standard** 开始 — 平衡选择。Eco 用于省钱，Pro 用于最强推理。",
            "まず **Standard** から — バランスの良い選択。節約は Eco、最強の推論は Pro。"
        ),
        "tier.eco.title": L16("Eco","Eco","Eco","Eco","Eco","Eco","Eco","Eco","Eco","Eco","Eco","Eco","Eco","Eco","Eco","Eco"),
        "tier.std.title": L16("Standard","Standard","Standard","Standard","Standard","Standard","Standard","Standard","Standard","Standard","Standard","Standard","Standard","Standard","Standard","Standard"),
        "tier.pro.title": L16("Pro","Pro","Pro","Pro","Pro","Pro","Pro","Pro","Pro","Pro","Pro","Pro","Pro","Pro","Pro","Pro"),
        "tier.eco.tag": L16(
            "OSZCZĘDNIE","ECONOMY","SPARSAM","ЭКОНОМ","ЕКОНОМ","ÉCONOMIE","AHORRO","RISPARMIO","ÚSPORNĚ","ZUINIG","ИКОНОМИЯ","TAUPUS","SPARSAMT","SPARSOMT","经济","エコ"
        ),
        "tier.std.tag": L16(
            "ZALECANY","RECOMMENDED","EMPFOHLEN","РЕКОМЕНДУЕМ","РЕКОМЕНДОВАНО","RECOMMANDÉ","RECOMENDADO","CONSIGLIATO","DOPORUČENO","AANBEVOLEN","ПРЕПОРЪЧВАНО","REKOMENDUOJAMA","REKOMMENDERAS","ANBEFALT","推荐","推奨"
        ),
        "tier.pro.tag": L16(
            "MAKSIMUM","MAXIMUM","MAXIMUM","МАКСИМУМ","МАКСИМУМ","MAXIMUM","MÁXIMO","MASSIMO","MAXIMUM","MAXIMUM","МАКСИМУМ","MAKSIMUMAS","MAXIMUM","MAKSIMUM","最强","最強"
        ),
        "tier.eco.blurb": L16(
            "Najtańszy tryb. Część prostych poleceń (czas, głośność, WiFi, muzyka, jasność, bateria) wykonam lokalnie — bez wywoływania AI.",
            "Cheapest mode. Simple commands (time, volume, WiFi, music, brightness, battery) run locally — no AI calls.",
            "Günstigster Modus. Einfache Befehle (Zeit, Lautstärke, WLAN, Musik, Helligkeit, Akku) laufen lokal — ohne AI-Aufruf.",
            "Самый дешёвый режим. Простые команды (время, громкость, WiFi, музыка, яркость, батарея) выполняю локально — без вызова ИИ.",
            "Найдешевший режим. Прості команди (час, гучність, WiFi, музика, яскравість, акумулятор) виконую локально — без виклику ШІ.",
            "Mode le moins cher. Les commandes simples (heure, volume, WiFi, musique, luminosité, batterie) s'exécutent localement — sans appeler l'IA.",
            "Modo más barato. Comandos simples (hora, volumen, WiFi, música, brillo, batería) los ejecuto localmente — sin llamar a la IA.",
            "Modalità più economica. I comandi semplici (ora, volume, WiFi, musica, luminosità, batteria) vengono eseguiti localmente — senza chiamare l'IA.",
            "Nejlevnější režim. Jednoduché příkazy (čas, hlasitost, WiFi, hudba, jas, baterie) vyřizuju lokálně — bez volání AI.",
            "Goedkoopste modus. Eenvoudige opdrachten (tijd, volume, WiFi, muziek, helderheid, batterij) draaien lokaal — zonder AI-aanroep.",
            "Най-евтиният режим. Простите команди (час, звук, WiFi, музика, яркост, батерия) изпълнявам локално — без AI извикване.",
            "Pigiausias režimas. Paprastas komandas (laikas, garsumas, WiFi, muzika, ryškumas, baterija) atlieku vietoje — be AI iškvietimo.",
            "Billigaste läget. Enkla kommandon (tid, volym, WiFi, musik, ljusstyrka, batteri) körs lokalt — utan AI-anrop.",
            "Den billigste modusen. Enkle kommandoer (tid, volum, WiFi, musikk, lysstyrke, batteri) kjøres lokalt — uten å kalle AI.",
            "最便宜的模式。简单命令（时间、音量、WiFi、音乐、亮度、电量）本地执行 — 不调用 AI。",
            "最も安価なモード。簡単なコマンド（時刻、音量、WiFi、音楽、明るさ、バッテリー）はローカルで実行 — AI を呼びません。"
        ),
        "tier.eco.perk1": L16(
            "Lokalne skróty dla 30+ częstych komend (zero kosztów tokenów).",
            "Local shortcuts for 30+ common commands (zero token cost).",
            "Lokale Kürzel für 30+ gängige Befehle (null Token-Kosten).",
            "Локальные ярлыки для 30+ частых команд (ноль токенов).",
            "Локальні скорочення для 30+ частих команд (нуль токенів).",
            "Raccourcis locaux pour 30+ commandes courantes (coût en tokens zéro).",
            "Atajos locales para 30+ comandos comunes (cero coste de tokens).",
            "Scorciatoie locali per 30+ comandi comuni (zero costi di token).",
            "Lokální zkratky pro 30+ častých příkazů (nulové náklady na tokeny).",
            "Lokale snelkoppelingen voor 30+ veelvoorkomende opdrachten (nul tokenkosten).",
            "Локални преки пътища за 30+ чести команди (нулева цена в токени).",
            "Vietiniai trumpiniai 30+ dažnoms komandoms (nulinė tokenų kaina).",
            "Lokala genvägar för 30+ vanliga kommandon (noll tokenkostnad).",
            "Lokale snarveier for 30+ vanlige kommandoer (null tokenkostnad).",
            "30+ 常用命令的本地快捷方式（零 token 消耗）。",
            "30+ の頻出コマンドにローカルショートカット（トークン消費ゼロ）。"
        ),
        "tier.eco.perk2": L16(
            "Krótkie, zwięzłe odpowiedzi.",
            "Short, concise replies.",
            "Kurze, prägnante Antworten.",
            "Краткие, лаконичные ответы.",
            "Короткі, лаконічні відповіді.",
            "Réponses courtes et concises.",
            "Respuestas cortas y concisas.",
            "Risposte brevi e concise.",
            "Krátké, stručné odpovědi.",
            "Korte, beknopte antwoorden.",
            "Кратки, ясни отговори.",
            "Trumpi, glausti atsakymai.",
            "Korta, koncisa svar.",
            "Korte, konsise svar.",
            "简短精炼的回答。",
            "短く簡潔な返答。"
        ),
        "tier.eco.perk3": L16(
            "Idealny do sterowania Macem na co dzień.",
            "Ideal for daily Mac control.",
            "Ideal für die tägliche Mac-Steuerung.",
            "Идеален для повседневного управления Mac.",
            "Ідеальний для щоденного керування Mac.",
            "Idéal pour piloter le Mac au quotidien.",
            "Ideal para controlar el Mac a diario.",
            "Ideale per il controllo quotidiano del Mac.",
            "Ideální pro každodenní ovládání Macu.",
            "Ideaal voor dagelijkse Mac-bediening.",
            "Идеален за ежедневно управление на Mac.",
            "Idealu kasdieniam Mac valdymui.",
            "Perfekt för dagligt Mac-styre.",
            "Perfekt for daglig Mac-styring.",
            "适合日常控制 Mac。",
            "Mac の日常操作に最適。"
        ),
        "tier.eco.price": L16(
            "Bardzo tanio · model lite + dużo bez AI",
            "Very cheap · lite model + much without AI",
            "Sehr günstig · Lite-Modell + viel ohne AI",
            "Очень дёшево · модель lite + много без ИИ",
            "Дуже дешево · модель lite + багато без ШІ",
            "Très bon marché · modèle lite + beaucoup sans IA",
            "Muy barato · modelo lite + mucho sin IA",
            "Molto economico · modello lite + molto senza IA",
            "Velmi levné · lite model + hodně bez AI",
            "Erg goedkoop · lite-model + veel zonder AI",
            "Много евтино · lite модел + много без AI",
            "Labai pigu · lite modelis + daug be AI",
            "Mycket billigt · lite-modell + mycket utan AI",
            "Veldig billig · lite-modell + mye uten AI",
            "非常便宜 · lite 模型 + 大量无 AI 执行",
            "とても安価 · lite モデル + AI なしで多数処理"
        ),
        "tier.std.blurb": L16(
            "Codzienny tryb na 95% spraw. Szybki, sprytny, świetnie radzi sobie z mailami, kalendarzem, notatkami, plikami i ogarnianiem życia.",
            "Everyday mode for 95% of needs. Fast, smart, great with mail, calendar, notes, files and getting life sorted.",
            "Alltagsmodus für 95% der Fälle. Schnell, clever, super mit Mail, Kalender, Notizen, Dateien und Alltag.",
            "Повседневный режим для 95% дел. Быстрый, умный, отлично с почтой, календарём, заметками, файлами и жизнью.",
            "Щоденний режим для 95% справ. Швидкий, розумний, чудово з поштою, календарем, нотатками, файлами та життям.",
            "Mode quotidien pour 95% des cas. Rapide, intelligent, excellent avec mails, agenda, notes, fichiers et la vie en général.",
            "Modo diario para el 95% de los casos. Rápido, listo, genial con correo, calendario, notas, archivos y organizar la vida.",
            "Modalità quotidiana per il 95% delle cose. Veloce, intelligente, ottimo con mail, calendario, note, file e gestione vita.",
            "Každodenní režim na 95% věcí. Rychlý, chytrý, skvělý s mailem, kalendářem, poznámkami, soubory a životem.",
            "Dagelijkse modus voor 95% van de taken. Snel, slim, top met mail, agenda, notities, bestanden en het regelen van het leven.",
            "Ежедневен режим за 95% от задачите. Бърз, умен, страхотен с поща, календар, бележки, файлове и подреждане на живота.",
            "Kasdienis režimas 95% atvejų. Greitas, protingas, puikiai tvarko paštą, kalendorių, užrašus, failus ir gyvenimą.",
            "Vardagsläge för 95% av uppgifterna. Snabb, smart, utmärkt på mejl, kalender, anteckningar, filer och vardagslogistik.",
            "Hverdagsmodus for 95% av oppgavene. Rask, smart, glimrende på e-post, kalender, notater, filer og hverdagslogistikk.",
            "适合 95% 日常事务。快速、聪明，擅长邮件、日历、笔记、文件和日常打理。",
            "95% の日常用途に最適。素早く賢く、メール・カレンダー・メモ・ファイル・生活管理が得意。"
        ),
        "tier.std.perk1": L16(
            "Pełen dostęp do AI dla każdego polecenia.",
            "Full AI for every command.",
            "Volle KI-Power für jeden Befehl.",
            "Полный доступ к ИИ для каждой команды.",
            "Повний доступ до ШІ для кожної команди.",
            "Accès complet à l'IA pour chaque commande.",
            "Acceso completo a la IA para cada comando.",
            "Accesso completo all'IA per ogni comando.",
            "Plný přístup k AI pro každý příkaz.",
            "Volledige AI-toegang voor elke opdracht.",
            "Пълен достъп до AI за всяка команда.",
            "Pilna AI prieiga kiekvienai komandai.",
            "Full AI för varje kommando.",
            "Full AI for hver kommando.",
            "每条命令都使用完整 AI。",
            "全コマンドで AI フル活用。"
        ),
        "tier.std.perk2": L16(
            "Do 15 wywołań narzędzi w jednej odpowiedzi.",
            "Up to 15 tool calls per reply.",
            "Bis zu 15 Tool-Aufrufe pro Antwort.",
            "До 15 вызовов инструментов на ответ.",
            "До 15 викликів інструментів на відповідь.",
            "Jusqu'à 15 appels d'outils par réponse.",
            "Hasta 15 llamadas a herramientas por respuesta.",
            "Fino a 15 chiamate a strumenti per risposta.",
            "Až 15 volání nástrojů na odpověď.",
            "Tot 15 tool-aanroepen per antwoord.",
            "До 15 извиквания на инструменти на отговор.",
            "Iki 15 įrankių iškvietimų per atsakymą.",
            "Upp till 15 verktygsanrop per svar.",
            "Opptil 15 verktøyanrop per svar.",
            "每次回复最多 15 次工具调用。",
            "1 回の応答で最大 15 回ツール呼び出し。"
        ),
        "tier.std.perk3": L16(
            "Zbalansowany koszt vs. moc.",
            "Balanced cost vs power.",
            "Ausgewogenes Verhältnis Kosten/Power.",
            "Сбалансированный баланс цены и мощности.",
            "Збалансоване співвідношення ціна-потужність.",
            "Équilibre coût/puissance.",
            "Equilibrio coste vs potencia.",
            "Equilibrio costo/potenza.",
            "Vyvážený poměr cena/výkon.",
            "Gebalanceerd kosten-vermogen.",
            "Балансиран баланс цена/мощност.",
            "Subalansuotas kainos ir galios santykis.",
            "Balanserad kostnad mot kraft.",
            "Balansert kostnad mot kraft.",
            "成本与性能的平衡。",
            "コストと性能のバランス。"
        ),
        "tier.std.price": L16(
            "Tanio · domyślny tryb",
            "Cheap · default mode",
            "Günstig · Standardmodus",
            "Дёшево · режим по умолчанию",
            "Дешево · режим за замовчуванням",
            "Bon marché · mode par défaut",
            "Barato · modo por defecto",
            "Economico · modalità predefinita",
            "Levné · výchozí režim",
            "Goedkoop · standaardmodus",
            "Евтино · режим по подразбиране",
            "Pigu · numatytasis režimas",
            "Billigt · standardläge",
            "Billig · standardmodus",
            "便宜 · 默认模式",
            "安価 · デフォルトモード"
        ),
        "tier.pro.blurb": L16(
            "Najmocniejszy agent. Prowadzi długi research, planuje wieloetapowo, kombinuje wiele narzędzi pod rząd, „myśli” przed odpowiedzią. Drogi.",
            "Strongest agent. Long research, multi-step planning, combines many tools, \"thinks\" before answering. Expensive.",
            "Stärkster Agent. Lange Recherche, mehrstufige Planung, kombiniert viele Tools, „denkt“ vor der Antwort. Teuer.",
            "Самый мощный агент. Длительное исследование, многоэтапное планирование, комбинирует много инструментов, «думает» перед ответом. Дорого.",
            "Найпотужніший агент. Тривале дослідження, багатоетапне планування, комбінує багато інструментів, «думає» перед відповіддю. Дорого.",
            "Agent le plus puissant. Recherches longues, planification en plusieurs étapes, combine de nombreux outils, « réfléchit » avant de répondre. Cher.",
            "Agente más potente. Investigación larga, planificación de varios pasos, combina muchas herramientas, \"piensa\" antes de responder. Caro.",
            "L'agente più potente. Ricerche lunghe, pianificazione multi-step, combina molti strumenti, \"pensa\" prima di rispondere. Costoso.",
            "Nejmocnější agent. Dlouhý research, plánování ve více krocích, kombinuje hodně nástrojů, „myslí“ před odpovědí. Drahé.",
            "Sterkste agent. Lang onderzoek, planning in meerdere stappen, combineert veel tools, \"denkt\" voor het antwoorden. Duur.",
            "Най-мощният агент. Дълъг research, многоетапно планиране, комбинира много инструменти, „мисли“ преди отговор. Скъпо.",
            "Galingiausias agentas. Ilgas tyrimas, daugiapakopis planavimas, derina daug įrankių, „mąsto“ prieš atsakydamas. Brangu.",
            "Starkaste agenten. Lång research, planering i flera steg, kombinerar många verktyg, \"tänker\" före svar. Dyrt.",
            "Sterkeste agent. Lang research, flerstegs planlegging, kombinerer mange verktøy, \"tenker\" før svar. Dyrt.",
            "最强代理。深度研究、多步规划、组合多种工具、回答前先\"思考\"。昂贵。",
            "最強のエージェント。長時間調査・多段階計画・多数ツール連携・回答前に「考察」。高価。"
        ),
        "tier.pro.perk1": L16(
            "Do 40 wywołań narzędzi w jednej odpowiedzi.",
            "Up to 40 tool calls per reply.",
            "Bis zu 40 Tool-Aufrufe pro Antwort.",
            "До 40 вызовов инструментов на ответ.",
            "До 40 викликів інструментів на відповідь.",
            "Jusqu'à 40 appels d'outils par réponse.",
            "Hasta 40 llamadas a herramientas por respuesta.",
            "Fino a 40 chiamate a strumenti per risposta.",
            "Až 40 volání nástrojů na odpověď.",
            "Tot 40 tool-aanroepen per antwoord.",
            "До 40 извиквания на инструменти на отговор.",
            "Iki 40 įrankių iškvietimų per atsakymą.",
            "Upp till 40 verktygsanrop per svar.",
            "Opptil 40 verktøyanrop per svar.",
            "每次回复最多 40 次工具调用。",
            "1 回の応答で最大 40 回ツール呼び出し。"
        ),
        "tier.pro.perk2": L16(
            "Rozszerzony system prompt — działa autonomicznie.",
            "Extended system prompt — acts autonomously.",
            "Erweiterter Systemprompt — handelt autonom.",
            "Расширенный системный prompt — действует автономно.",
            "Розширений системний prompt — діє автономно.",
            "Invite système étendue — agit de manière autonome.",
            "System prompt extendido — actúa con autonomía.",
            "System prompt esteso — agisce in autonomia.",
            "Rozšířený systémový prompt — pracuje autonomně.",
            "Uitgebreide system prompt — werkt autonoom.",
            "Разширен system prompt — действа автономно.",
            "Išplėstas sistemos raginimas — veikia autonomiškai.",
            "Utökad systemprompt — agerar autonomt.",
            "Utvidet systemprompt — handler autonomt.",
            "扩展的系统提示 — 自主行动。",
            "拡張システムプロンプト — 自律的に動作。"
        ),
        "tier.pro.perk3": L16(
            "Najlepszy do trudnych zadań: code review, analizy, dłuższe pisanie.",
            "Best for hard tasks: code review, analysis, longer writing.",
            "Top für schwere Aufgaben: Code-Review, Analysen, längere Texte.",
            "Лучший для сложного: code review, анализы, длинные тексты.",
            "Найкращий для складного: code review, аналітика, довгі тексти.",
            "Le meilleur pour les tâches difficiles : revues de code, analyses, longs textes.",
            "El mejor para tareas difíciles: code review, análisis, escritura larga.",
            "Il migliore per compiti difficili: code review, analisi, scrittura lunga.",
            "Nejlepší na těžké úkoly: code review, analýzy, delší psaní.",
            "Beste voor moeilijke taken: code review, analyses, langere teksten.",
            "Най-добрият за трудни задачи: code review, анализи, дълги текстове.",
            "Geriausias sunkioms užduotims: code review, analizė, ilgesni tekstai.",
            "Bäst för svåra uppgifter: code review, analys, längre skrivande.",
            "Best for vanskelige oppgaver: code review, analyser, lengre tekster.",
            "适合高难度任务：代码审查、分析、长文写作。",
            "難しいタスクに最適：コードレビュー、分析、長文執筆。"
        ),
        "tier.pro.price": L16(
            "Drogo · ~×10 vs Eco. Używaj świadomie.",
            "Expensive · ~×10 vs Eco. Use mindfully.",
            "Teuer · ~×10 vs Eco. Bewusst einsetzen.",
            "Дорого · ~×10 vs Eco. Используй осознанно.",
            "Дорого · ~×10 vs Eco. Використовуй усвідомлено.",
            "Cher · ~×10 vs Eco. Utilise consciemment.",
            "Caro · ~×10 vs Eco. Úsalo con conciencia.",
            "Costoso · ~×10 vs Eco. Usa con consapevolezza.",
            "Drahé · ~×10 vs Eco. Používej uvážlivě.",
            "Duur · ~×10 vs Eco. Gebruik bewust.",
            "Скъпо · ~×10 vs Eco. Използвай съзнателно.",
            "Brangu · ~×10 vs Eco. Naudok sąmoningai.",
            "Dyrt · ~×10 vs Eco. Använd medvetet.",
            "Dyrt · ~×10 vs Eco. Bruk bevisst.",
            "昂贵 · 约为 Eco 的 10 倍。请谨慎使用。",
            "高価 · Eco の約 10 倍。意識的に使用してください。"
        ),

        // ---------- Tools step ----------
        "tools.q": L16(
            "Do czego Nemo ma mieć dostęp?",
            "What can Nemo access?",
            "Worauf darf Nemo zugreifen?",
            "К чему у Nemo должен быть доступ?",
            "До чого Nemo має мати доступ?",
            "À quoi Nemo a-t-il accès ?",
            "¿A qué puede acceder Nemo?",
            "A cosa può accedere Nemo?",
            "K čemu má mít Nemo přístup?",
            "Waar krijgt Nemo toegang toe?",
            "До какво да има достъп Nemo?",
            "Prie ko Nemo gali prieiti?",
            "Vad får Nemo komma åt?",
            "Hva får Nemo tilgang til?",
            "Nemo 可以访问什么？",
            "Nemo は何にアクセスできますか？"
        ),
        "tools.info": L16(
            "Możesz to zmienić w każdej chwili. Im więcej włączysz, tym więcej rzeczy zrobi za ciebie — ale i tym więcej ma uprawnień.",
            "You can change this anytime. The more you enable, the more it can do — and the more permissions it gets.",
            "Du kannst das jederzeit ändern. Je mehr du aktivierst, desto mehr macht es für dich — und desto mehr Rechte hat es.",
            "Можешь поменять в любой момент. Чем больше включишь, тем больше сделает — и тем больше прав получит.",
            "Можеш змінити будь-коли. Чим більше ввімкнеш, тим більше зробить — і тим більше прав отримає.",
            "Tu peux changer à tout moment. Plus tu en actives, plus il en fait — et plus il a de permissions.",
            "Puedes cambiarlo cuando quieras. Cuanto más actives, más hará — y más permisos tendrá.",
            "Puoi cambiare quando vuoi. Più attivi, più fa — e più permessi ha.",
            "Můžeš to kdykoli změnit. Čím víc povolíš, tím víc udělá — a tím víc oprávnění má.",
            "Je kunt dit altijd wijzigen. Hoe meer je inschakelt, hoe meer hij doet — en hoe meer rechten hij krijgt.",
            "Можеш да го промениш по всяко време. Колкото повече включиш, толкова повече ще прави — и толкова повече права получава.",
            "Gali pakeisti bet kada. Kuo daugiau įjungsi, tuo daugiau atliks — ir tuo daugiau leidimų gaus.",
            "Du kan ändra detta när som helst. Ju mer du aktiverar, desto mer kan den göra — och desto fler behörigheter får den.",
            "Du kan endre dette når som helst. Jo mer du slår på, jo mer kan den gjøre — og jo flere rettigheter får den.",
            "随时可以更改。启用越多功能越强 — 同时拥有的权限也越多。",
            "いつでも変更可能。有効化するほど多くのことができ、同時に権限も増えます。"
        ),
        "tools.btn.all": L16(
            "Wszystko","All","Alles","Все","Все","Tout","Todo","Tutto","Vše","Alles","Всичко","Visi","Allt","Alt","全部","すべて"
        ),
        "tools.btn.safe": L16(
            "Tylko bezpieczne","Safe only","Nur sicher","Только безопасное","Лише безпечне",
            "Sécurisé seulement","Solo seguro","Solo sicuri","Jen bezpečné","Alleen veilig",
            "Само безопасни","Tik saugu","Endast säkert","Bare trygt","仅安全","安全のみ"
        ),
        "tools.access": L16(
            "Dostęp","Access","Zugriff","Доступ","Доступ","Accès","Acceso","Accesso","Přístup","Toegang",
            "Достъп","Prieiga","Åtkomst","Tilgang","权限","アクセス"
        ),

        // ---------- ChatView ----------
        "chat.placeholder": L16(
            "napisz coś...","write something...","schreib etwas...","напиши что-нибудь...","напиши щось...",
            "écris quelque chose...","escribe algo...","scrivi qualcosa...","napiš něco...","schrijf iets...",
            "напиши нещо...","parašyk ką nors...","skriv något...","skriv noe...","写点什么...","何か入力..."
        ),
        "chat.empty.online": L16(
            "Cześć, sir. Co dzisiaj robimy?\nNp. 'ile baterii', 'podłącz airpodsy', 'ustaw timer 5 min'.",
            "Hi, sir. What are we doing today?\nE.g. 'battery left?', 'connect airpods', 'set 5 min timer'.",
            "Hallo, Sir. Was machen wir heute?\nZ.B. 'wie viel Akku', 'AirPods verbinden', 'Timer 5 Min'.",
            "Привет, сэр. Чем займёмся?\nНапр. 'сколько батареи', 'подключи airpods', 'таймер 5 мин'.",
            "Привіт, сер. Що сьогодні робимо?\nНапр. 'скільки акумулятора', 'підключи airpods', 'таймер 5 хв'.",
            "Bonjour monsieur. Que fait-on aujourd'hui ?\nP. ex. 'batterie restante', 'connecter airpods', 'minuteur 5 min'.",
            "Hola, señor. ¿Qué hacemos hoy?\nP. ej. 'batería', 'conecta airpods', 'temporizador 5 min'.",
            "Salve signore. Cosa facciamo oggi?\nEs. 'batteria', 'collega airpods', 'timer 5 min'.",
            "Dobrý den, pane. Co dnes děláme?\nNapř. 'kolik baterie', 'připoj airpods', 'timer 5 min'.",
            "Hallo, meneer. Wat doen we vandaag?\nBijv. 'hoeveel batterij', 'verbind airpods', 'timer 5 min'.",
            "Здравейте, сър. Какво ще правим днес?\nНапр. 'колко батерия', 'свържи airpods', 'таймер 5 мин'.",
            "Sveiki, pone. Ką šiandien darome?\nPvz. 'kiek baterijos', 'prijunk airpods', 'taimeris 5 min'.",
            "Hej, sir. Vad gör vi idag?\nT.ex. 'hur mycket batteri', 'anslut airpods', 'timer 5 min'.",
            "Hei, sir. Hva gjør vi i dag?\nF.eks. 'hvor mye batteri', 'koble til airpods', 'timer 5 min'.",
            "你好，先生。今天做什么？\n例如：'电量还剩多少'、'连接 airpods'、'设置 5 分钟计时器'。",
            "こんにちは、サー。今日は何をしますか？\n例：「バッテリー残量」「AirPods に接続」「5 分タイマー」。"
        ),
        "chat.empty.offline": L16(
            "Backend offline. Sprawdzam połączenie...",
            "Backend offline. Checking connection...",
            "Backend offline. Verbindung wird geprüft...",
            "Бэкенд offline. Проверяю соединение...",
            "Бекенд offline. Перевіряю з'єднання...",
            "Backend hors ligne. Vérification de la connexion...",
            "Backend offline. Verificando conexión...",
            "Backend offline. Verifico connessione...",
            "Backend offline. Kontroluji připojení...",
            "Backend offline. Verbinding controleren...",
            "Backend офлайн. Проверявам връзката...",
            "Backend offline. Tikrinu ryšį...",
            "Backend offline. Kollar anslutning...",
            "Backend offline. Sjekker tilkobling...",
            "后端离线。正在检查连接...",
            "バックエンドがオフラインです。接続を確認中..."
        ),
        "chat.thinking": L16(
            "myślę...","thinking...","denke...","думаю...","думаю...",
            "je réfléchis...","pensando...","sto pensando...","přemýšlím...","ik denk na...",
            "мисля...","galvoju...","tänker...","tenker...","思考中...","考えています..."
        ),
        "chat.tip.refresh": L16(
            "Odśwież status","Refresh status","Status aktualisieren","Обновить статус","Оновити статус",
            "Actualiser le statut","Actualizar estado","Aggiorna stato","Aktualizovat stav","Status vernieuwen",
            "Опресни статуса","Atnaujinti būseną","Uppdatera status","Oppdater status","刷新状态","ステータスを更新"
        ),
        "chat.tip.clear": L16(
            "Wyczyść kontekst","Clear context","Kontext löschen","Очистить контекст","Очистити контекст",
            "Effacer le contexte","Borrar contexto","Pulisci contesto","Vymazat kontext","Context wissen",
            "Изчисти контекста","Išvalyti kontekstą","Rensa kontext","Tøm kontekst","清空上下文","コンテキストを消去"
        ),
        "chat.tier.eco": L16(
            "Eco — Gemini 2.5 Flash Lite, proste komendy bez AI",
            "Eco — Gemini 2.5 Flash Lite, simple commands without AI",
            "Eco — Gemini 2.5 Flash Lite, einfache Befehle ohne AI",
            "Eco — Gemini 2.5 Flash Lite, простые команды без ИИ",
            "Eco — Gemini 2.5 Flash Lite, прості команди без ШІ",
            "Eco — Gemini 2.5 Flash Lite, commandes simples sans IA",
            "Eco — Gemini 2.5 Flash Lite, comandos simples sin IA",
            "Eco — Gemini 2.5 Flash Lite, comandi semplici senza IA",
            "Eco — Gemini 2.5 Flash Lite, jednoduché příkazy bez AI",
            "Eco — Gemini 2.5 Flash Lite, eenvoudige opdrachten zonder AI",
            "Eco — Gemini 2.5 Flash Lite, прости команди без AI",
            "Eco — Gemini 2.5 Flash Lite, paprastos komandos be AI",
            "Eco — Gemini 2.5 Flash Lite, enkla kommandon utan AI",
            "Eco — Gemini 2.5 Flash Lite, enkle kommandoer uten AI",
            "Eco — Gemini 2.5 Flash Lite，简单命令无 AI",
            "Eco — Gemini 2.5 Flash Lite、簡単なコマンドは AI なし"
        ),
        "chat.tier.std": L16(
            "Standard — Gemini 3.1 Flash Lite","Standard — Gemini 3.1 Flash Lite",
            "Standard — Gemini 3.1 Flash Lite","Standard — Gemini 3.1 Flash Lite",
            "Standard — Gemini 3.1 Flash Lite","Standard — Gemini 3.1 Flash Lite",
            "Standard — Gemini 3.1 Flash Lite","Standard — Gemini 3.1 Flash Lite",
            "Standard — Gemini 3.1 Flash Lite","Standard — Gemini 3.1 Flash Lite",
            "Standard — Gemini 3.1 Flash Lite","Standard — Gemini 3.1 Flash Lite",
            "Standard — Gemini 3.1 Flash Lite","Standard — Gemini 3.1 Flash Lite",
            "Standard — Gemini 3.1 Flash Lite","Standard — Gemini 3.1 Flash Lite"
        ),
        "chat.tier.pro": L16(
            "Pro — Gemini 3.1 Pro, rozszerzony agent (drogi)",
            "Pro — Gemini 3.1 Pro, extended agent (expensive)",
            "Pro — Gemini 3.1 Pro, erweiterter Agent (teuer)",
            "Pro — Gemini 3.1 Pro, расширенный агент (дорого)",
            "Pro — Gemini 3.1 Pro, розширений агент (дорого)",
            "Pro — Gemini 3.1 Pro, agent étendu (cher)",
            "Pro — Gemini 3.1 Pro, agente extendido (caro)",
            "Pro — Gemini 3.1 Pro, agente esteso (costoso)",
            "Pro — Gemini 3.1 Pro, rozšířený agent (drahé)",
            "Pro — Gemini 3.1 Pro, uitgebreide agent (duur)",
            "Pro — Gemini 3.1 Pro, разширен агент (скъпо)",
            "Pro — Gemini 3.1 Pro, išplėstas agentas (brangu)",
            "Pro — Gemini 3.1 Pro, utökad agent (dyrt)",
            "Pro — Gemini 3.1 Pro, utvidet agent (dyrt)",
            "Pro — Gemini 3.1 Pro，扩展代理（昂贵）",
            "Pro — Gemini 3.1 Pro、拡張エージェント（高価）"
        ),
        "status.connecting": L16(
            "łączę...","connecting...","verbinde...","подключаюсь...","з'єдную...",
            "connexion...","conectando...","connessione...","připojuji...","verbinden...",
            "свързвам...","jungiamasi...","ansluter...","kobler til...","正在连接...","接続中..."
        ),
        "status.offline": L16(
            "backend offline","backend offline","Backend offline","бэкенд офлайн","бекенд офлайн",
            "backend hors ligne","backend desconectado","backend offline","backend offline","backend offline",
            "backend офлайн","backend neprisijungęs","backend offline","backend offline","后端离线","バックエンドオフライン"
        ),
        "status.toolsFmt": L16(
            "%d narzędzi · %@","%d tools · %@","%d Tools · %@","%d инструментов · %@","%d інструментів · %@",
            "%d outils · %@","%d herramientas · %@","%d strumenti · %@","%d nástrojů · %@","%d tools · %@",
            "%d инструмента · %@","%d įrankiai · %@","%d verktyg · %@","%d verktøy · %@","%d 个工具 · %@","%d ツール · %@"
        ),

        // ---------- Menu (right-click) ----------
        "menu.settings": L16(
            "Ustawienia (klucz, tryb, narzędzia)…",
            "Settings (key, mode, tools)…",
            "Einstellungen (Schlüssel, Modus, Tools)…",
            "Настройки (ключ, режим, инструменты)…",
            "Налаштування (ключ, режим, інструменти)…",
            "Réglages (clé, mode, outils)…",
            "Ajustes (clave, modo, herramientas)…",
            "Impostazioni (chiave, modalità, strumenti)…",
            "Nastavení (klíč, režim, nástroje)…",
            "Instellingen (sleutel, modus, tools)…",
            "Настройки (ключ, режим, инструменти)…",
            "Nustatymai (raktas, režimas, įrankiai)…",
            "Inställningar (nyckel, läge, verktyg)…",
            "Innstillinger (nøkkel, modus, verktøy)…",
            "设置（密钥、模式、工具）…",
            "設定（キー、モード、ツール）…"
        ),
        "menu.restart": L16(
            "Restart backendu","Restart backend","Backend neu starten","Перезапустить бэкенд","Перезапустити бекенд",
            "Redémarrer le backend","Reiniciar backend","Riavvia backend","Restartovat backend","Backend herstarten",
            "Рестарт на backend","Iš naujo paleisti backend","Starta om backend","Start backend på nytt","重启后端","バックエンド再起動"
        ),
        "menu.logs": L16(
            "Pokaż logi","Show logs","Logs anzeigen","Показать логи","Показати логи",
            "Afficher les logs","Mostrar registros","Mostra log","Zobrazit logy","Logs tonen",
            "Покажи логовете","Rodyti žurnalus","Visa loggar","Vis logger","显示日志","ログを表示"
        ),
        "menu.quit": L16(
            "Zakończ Nemo","Quit Nemo","Nemo beenden","Закрыть Nemo","Закрити Nemo",
            "Quitter Nemo","Salir de Nemo","Esci da Nemo","Ukončit Nemo","Nemo afsluiten",
            "Изход от Nemo","Išeiti iš Nemo","Avsluta Nemo","Avslutt Nemo","退出 Nemo","Nemo を終了"
        ),

        // ---------- Errors ----------
        "err.saveConfig": L16(
            "Nie udało się zapisać konfiguracji: %@",
            "Failed to save configuration: %@",
            "Konfiguration konnte nicht gespeichert werden: %@",
            "Не удалось сохранить конфигурацию: %@",
            "Не вдалося зберегти конфігурацію: %@",
            "Échec de l'enregistrement de la configuration : %@",
            "No se pudo guardar la configuración: %@",
            "Impossibile salvare la configurazione: %@",
            "Konfiguraci se nepodařilo uložit: %@",
            "Configuratie opslaan mislukt: %@",
            "Запазването на конфигурацията се провали: %@",
            "Nepavyko išsaugoti konfigūracijos: %@",
            "Det gick inte att spara konfigurationen: %@",
            "Klarte ikke å lagre konfigurasjonen: %@",
            "无法保存配置：%@",
            "設定の保存に失敗しました：%@"
        ),
    ]
}
