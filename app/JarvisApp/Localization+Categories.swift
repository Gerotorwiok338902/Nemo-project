import Foundation

// 18 kategorii narzędzi × 3 pola (title, summary, access) × 16 języków.
// Klucze: cat.<id>.title, cat.<id>.summary, cat.<id>.access
// Używane w wizardzie krok "Tools" (ostatni).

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
    static let categoriesDict: [String: [Lang: String]] = [

        // ===== files =====
        "cat.files.title": L16(
            "Pliki i pulpit","Files & desktop","Dateien & Desktop","Файлы и рабочий стол","Файли та робочий стіл",
            "Fichiers & bureau","Archivos y escritorio","File e scrivania","Soubory a plocha","Bestanden en bureaublad",
            "Файлове и работен плот","Failai ir darbalaukis","Filer & skrivbord","Filer og skrivebord","文件与桌面","ファイルとデスクトップ"
        ),
        "cat.files.summary": L16(
            "Czytanie, zapisywanie, wyszukiwanie plików; schowek.",
            "Read, write, search files; clipboard.",
            "Dateien lesen, schreiben, suchen; Zwischenablage.",
            "Чтение, запись, поиск файлов; буфер обмена.",
            "Читання, запис, пошук файлів; буфер обміну.",
            "Lire, écrire, chercher des fichiers ; presse-papiers.",
            "Leer, escribir, buscar archivos; portapapeles.",
            "Lettura, scrittura, ricerca file; appunti.",
            "Čtení, zápis, hledání souborů; schránka.",
            "Lezen, schrijven, zoeken van bestanden; klembord.",
            "Четене, запис, търсене на файлове; клипборд.",
            "Failų skaitymas, rašymas, paieška; iškarpinė.",
            "Läs, skriv, sök filer; urklipp.",
            "Les, skriv, søk filer; utklippstavle.",
            "读取、写入、搜索文件；剪贴板。",
            "ファイルの読み書き・検索、クリップボード。"
        ),
        "cat.files.access": L16(
            "Twoje pliki na dysku.","Your files on disk.","Deine Dateien auf der Platte.","Твои файлы на диске.","Твої файли на диску.",
            "Tes fichiers sur le disque.","Tus archivos en el disco.","I tuoi file su disco.","Tvoje soubory na disku.","Je bestanden op schijf.",
            "Твоите файлове на диска.","Tavo failai diske.","Dina filer på disken.","Filene dine på disken.","你磁盘上的文件。","ディスク上のファイル。"
        ),

        // ===== web =====
        "cat.web.title": L16(
            "Internet i przeglądarka","Internet & browser","Internet & Browser","Интернет и браузер","Інтернет і браузер",
            "Internet & navigateur","Internet y navegador","Internet e browser","Internet a prohlížeč","Internet en browser",
            "Интернет и браузър","Internetas ir naršyklė","Internet & webbläsare","Internett og nettleser","互联网与浏览器","インターネットとブラウザ"
        ),
        "cat.web.summary": L16(
            "Wyszukiwanie w Google, otwieranie stron, klikanie w Safari, YouTube.",
            "Google search, opening pages, clicking in Safari, YouTube.",
            "Google-Suche, Seiten öffnen, Safari-Klicks, YouTube.",
            "Поиск Google, открытие страниц, клики в Safari, YouTube.",
            "Пошук Google, відкривання сторінок, кліки у Safari, YouTube.",
            "Recherche Google, ouverture de pages, clics dans Safari, YouTube.",
            "Búsqueda en Google, abrir páginas, hacer clic en Safari, YouTube.",
            "Ricerca Google, apertura pagine, click in Safari, YouTube.",
            "Vyhledávání Google, otevírání stránek, klikání v Safari, YouTube.",
            "Google zoeken, pagina's openen, klikken in Safari, YouTube.",
            "Google търсене, отваряне на страници, клик в Safari, YouTube.",
            "Google paieška, puslapių atvėrimas, paspaudimai Safari, YouTube.",
            "Google-sökning, öppna sidor, klick i Safari, YouTube.",
            "Google-søk, åpne sider, klikk i Safari, YouTube.",
            "Google 搜索、打开网页、在 Safari 中点击、YouTube。",
            "Google 検索、ページを開く、Safari でクリック、YouTube。"
        ),
        "cat.web.access": L16(
            "Otwarte połączenie z internetem, kontrola Safari.",
            "Open internet connection, control of Safari.",
            "Internetzugang, Safari-Steuerung.",
            "Открытое подключение к интернету, управление Safari.",
            "Відкрите підключення до інтернету, керування Safari.",
            "Connexion Internet ouverte, contrôle de Safari.",
            "Conexión a internet abierta, control de Safari.",
            "Connessione internet aperta, controllo di Safari.",
            "Otevřené připojení k internetu, ovládání Safari.",
            "Open internetverbinding, controle over Safari.",
            "Отворена интернет връзка, контрол над Safari.",
            "Atviras interneto ryšys, Safari valdymas.",
            "Öppen internetanslutning, styrning av Safari.",
            "Åpen internettforbindelse, styring av Safari.",
            "开放的互联网连接、控制 Safari。",
            "インターネット接続、Safari の制御。"
        ),

        // ===== system =====
        "cat.system.title": L16(
            "Sterowanie systemem","System control","Systemsteuerung","Управление системой","Керування системою",
            "Contrôle système","Control del sistema","Controllo sistema","Ovládání systému","Systeembesturing",
            "Контрол на системата","Sistemos valdymas","Systemstyrning","Systemkontroll","系统控制","システム制御"
        ),
        "cat.system.summary": L16(
            "Otwieranie aplikacji, komendy shell, AppleScript, powiadomienia, okna.",
            "Opening apps, shell commands, AppleScript, notifications, windows.",
            "Apps öffnen, Shell-Befehle, AppleScript, Mitteilungen, Fenster.",
            "Открытие приложений, команды shell, AppleScript, уведомления, окна.",
            "Відкривання застосунків, команди shell, AppleScript, сповіщення, вікна.",
            "Ouverture d'apps, commandes shell, AppleScript, notifications, fenêtres.",
            "Abrir apps, comandos shell, AppleScript, notificaciones, ventanas.",
            "Apertura app, comandi shell, AppleScript, notifiche, finestre.",
            "Otevírání aplikací, shellové příkazy, AppleScript, oznámení, okna.",
            "Apps openen, shell-commando's, AppleScript, meldingen, vensters.",
            "Отваряне на приложения, shell команди, AppleScript, известия, прозорци.",
            "Programų atvėrimas, shell komandos, AppleScript, pranešimai, langai.",
            "Öppna appar, shell-kommandon, AppleScript, aviseringar, fönster.",
            "Åpne apper, shell-kommandoer, AppleScript, varsler, vinduer.",
            "打开应用、shell 命令、AppleScript、通知、窗口管理。",
            "アプリ起動、シェルコマンド、AppleScript、通知、ウィンドウ操作。"
        ),
        "cat.system.access": L16(
            "Może uruchamiać dowolne polecenia jak ty w terminalu.",
            "Can run any command, just like you in the terminal.",
            "Kann beliebige Befehle ausführen, wie du im Terminal.",
            "Может выполнять любые команды, как ты в терминале.",
            "Може виконувати будь-які команди, як ти в терміналі.",
            "Peut exécuter n'importe quelle commande, comme toi au terminal.",
            "Puede ejecutar cualquier comando, como tú en la terminal.",
            "Può eseguire qualsiasi comando come tu nel terminale.",
            "Může spouštět libovolné příkazy jako ty v terminálu.",
            "Kan elke opdracht uitvoeren, net als jij in de terminal.",
            "Може да изпълнява всякакви команди, като теб в терминала.",
            "Gali vykdyti bet kokias komandas, kaip ir tu terminale.",
            "Kan köra vilket kommando som helst, precis som du i terminalen.",
            "Kan kjøre hvilken som helst kommando, akkurat som du i terminalen.",
            "可执行任何命令，与你在终端中无异。",
            "ターミナルと同じく任意のコマンドを実行可能。"
        ),

        // ===== memory =====
        "cat.memory.title": L16(
            "Pamięć Nemo","Nemo memory","Nemo-Gedächtnis","Память Nemo","Пам'ять Nemo",
            "Mémoire Nemo","Memoria de Nemo","Memoria di Nemo","Paměť Nemo","Nemo-geheugen",
            "Памет на Nemo","Nemo atmintis","Nemos minne","Nemos minne","Nemo 记忆","Nemo の記憶"
        ),
        "cat.memory.summary": L16(
            "Zapamiętuje fakty o tobie i twoich preferencjach między rozmowami.",
            "Remembers facts about you and your preferences across conversations.",
            "Merkt sich Fakten über dich und deine Vorlieben über Gespräche hinweg.",
            "Запоминает факты о тебе и твоих предпочтениях между разговорами.",
            "Запам'ятовує факти про тебе та твої вподобання між розмовами.",
            "Mémorise des faits sur toi et tes préférences entre les conversations.",
            "Recuerda hechos sobre ti y tus preferencias entre conversaciones.",
            "Ricorda fatti su di te e le tue preferenze tra le conversazioni.",
            "Pamatuje si fakta o tobě a tvých preferencích mezi rozhovory.",
            "Onthoudt feiten over jou en je voorkeuren tussen gesprekken door.",
            "Запомня факти за теб и предпочитанията ти между разговорите.",
            "Įsimena faktus apie tave ir tavo nuostatas tarp pokalbių.",
            "Kommer ihåg fakta om dig och dina preferenser mellan samtal.",
            "Husker fakta om deg og preferansene dine på tvers av samtaler.",
            "在对话之间记住你和你的偏好。",
            "会話をまたいで、あなたや好みについての情報を記憶します。"
        ),
        "cat.memory.access": L16(
            "Lokalny plik ~/.jarvis/memory.json.","Local file ~/.jarvis/memory.json.","Lokale Datei ~/.jarvis/memory.json.","Локальный файл ~/.jarvis/memory.json.","Локальний файл ~/.jarvis/memory.json.",
            "Fichier local ~/.jarvis/memory.json.","Archivo local ~/.jarvis/memory.json.","File locale ~/.jarvis/memory.json.","Lokální soubor ~/.jarvis/memory.json.","Lokaal bestand ~/.jarvis/memory.json.",
            "Локален файл ~/.jarvis/memory.json.","Vietinis failas ~/.jarvis/memory.json.","Lokal fil ~/.jarvis/memory.json.","Lokal fil ~/.jarvis/memory.json.","本地文件 ~/.jarvis/memory.json。","ローカルファイル ~/.jarvis/memory.json。"
        ),

        // ===== messages =====
        "cat.messages.title": L16(
            "Wiadomości i kontakty","Messages & contacts","Nachrichten & Kontakte","Сообщения и контакты","Повідомлення та контакти",
            "Messages & contacts","Mensajes y contactos","Messaggi e contatti","Zprávy a kontakty","Berichten en contacten",
            "Съобщения и контакти","Žinutės ir kontaktai","Meddelanden & kontakter","Meldinger og kontakter","信息与联系人","メッセージと連絡先"
        ),
        "cat.messages.summary": L16(
            "Wysyłanie iMessage, FaceTime, wyszukiwanie kontaktów.",
            "Sending iMessage, FaceTime, searching contacts.",
            "iMessage senden, FaceTime, Kontakte suchen.",
            "Отправка iMessage, FaceTime, поиск контактов.",
            "Надсилання iMessage, FaceTime, пошук контактів.",
            "Envoi d'iMessage, FaceTime, recherche de contacts.",
            "Enviar iMessage, FaceTime, buscar contactos.",
            "Inviare iMessage, FaceTime, cercare contatti.",
            "Posílání iMessage, FaceTime, hledání kontaktů.",
            "iMessage versturen, FaceTime, contacten zoeken.",
            "Изпращане на iMessage, FaceTime, търсене на контакти.",
            "iMessage siuntimas, FaceTime, kontaktų paieška.",
            "Skicka iMessage, FaceTime, sök kontakter.",
            "Sende iMessage, FaceTime, søke kontakter.",
            "发送 iMessage、FaceTime、搜索联系人。",
            "iMessage 送信、FaceTime、連絡先検索。"
        ),
        "cat.messages.access": L16(
            "Twoja Książka adresowa i app Wiadomości.",
            "Your Address Book and Messages app.",
            "Dein Adressbuch und die Nachrichten-App.",
            "Твоя Адресная книга и приложение Сообщения.",
            "Твоя Адресна книга та застосунок Повідомлення.",
            "Ton carnet d'adresses et l'app Messages.",
            "Tu Agenda y la app Mensajes.",
            "La tua Rubrica e l'app Messaggi.",
            "Tvůj Adresář a aplikace Zprávy.",
            "Je adresboek en de Berichten-app.",
            "Твоят адресник и приложението Messages.",
            "Tavo adresų knyga ir programa Žinutės.",
            "Din adressbok och appen Meddelanden.",
            "Adresseboken din og Meldinger-appen.",
            "你的通讯录和「信息」应用。",
            "あなたの連絡先と「メッセージ」アプリ。"
        ),

        // ===== music =====
        "cat.music.title": L16(
            "Apple Music / Spotify","Apple Music / Spotify","Apple Music / Spotify","Apple Music / Spotify","Apple Music / Spotify",
            "Apple Music / Spotify","Apple Music / Spotify","Apple Music / Spotify","Apple Music / Spotify","Apple Music / Spotify",
            "Apple Music / Spotify","Apple Music / Spotify","Apple Music / Spotify","Apple Music / Spotify","Apple Music / Spotify","Apple Music / Spotify"
        ),
        "cat.music.summary": L16(
            "Odtwarzanie playlist, sterowanie pauzą/następnym, wyszukiwanie utworów.",
            "Play playlists, pause/next control, search tracks.",
            "Playlists abspielen, Pause/Weiter, Tracks suchen.",
            "Воспроизведение плейлистов, пауза/следующий, поиск треков.",
            "Відтворення плейлистів, пауза/наступний, пошук треків.",
            "Lecture de playlists, pause/suivant, recherche de morceaux.",
            "Reproducir playlists, pausa/siguiente, buscar canciones.",
            "Riproduzione playlist, pausa/successivo, ricerca brani.",
            "Přehrávání playlistů, pauza/další, hledání skladeb.",
            "Afspelen van playlists, pauze/volgende, nummers zoeken.",
            "Възпроизвеждане на плейлисти, пауза/следваща, търсене на песни.",
            "Grojaraščių paleidimas, pauzė/kitas, dainų paieška.",
            "Spela spellistor, paus/nästa, sök låtar.",
            "Spille spillelister, pause/neste, søke spor.",
            "播放播放列表、暂停/下一首、搜索歌曲。",
            "プレイリスト再生、一時停止／次へ、曲検索。"
        ),
        "cat.music.access": L16(
            "App Music albo Spotify.","Music app or Spotify.","App Musik oder Spotify.","Приложение Музыка или Spotify.","Застосунок Музика або Spotify.",
            "App Musique ou Spotify.","App Música o Spotify.","App Musica o Spotify.","Aplikace Hudba nebo Spotify.","App Muziek of Spotify.",
            "Приложение Music или Spotify.","Music programa arba Spotify.","Music-appen eller Spotify.","Musikk-appen eller Spotify.","「音乐」应用或 Spotify。","「ミュージック」アプリまたは Spotify。"
        ),

        // ===== email =====
        "cat.email.title": L16(
            "Email iCloud","iCloud Email","iCloud-E-Mail","Почта iCloud","Пошта iCloud",
            "E-mail iCloud","Correo iCloud","Email iCloud","iCloud Email","iCloud-mail",
            "iCloud имейл","iCloud paštas","iCloud-mejl","iCloud e-post","iCloud 邮件","iCloud メール"
        ),
        "cat.email.summary": L16(
            "Czytanie skrzynki, wysyłanie wiadomości.",
            "Read inbox, send messages.",
            "Postfach lesen, Nachrichten senden.",
            "Чтение почты, отправка писем.",
            "Читання пошти, надсилання повідомлень.",
            "Lire la boîte, envoyer des messages.",
            "Leer bandeja, enviar mensajes.",
            "Lettura casella, invio messaggi.",
            "Čtení schránky, odesílání zpráv.",
            "Inbox lezen, berichten verzenden.",
            "Четене на пощата, изпращане на съобщения.",
            "Pašto skaitymas, žinučių siuntimas.",
            "Läs inkorgen, skicka meddelanden.",
            "Les innboksen, send meldinger.",
            "读取收件箱、发送邮件。",
            "受信箱の確認、メール送信。"
        ),
        "cat.email.access": L16(
            "Twój iCloud email (hasło app-specific w Pęku kluczy).",
            "Your iCloud email (app-specific password in Keychain).",
            "Deine iCloud-E-Mail (app-spezifisches Passwort im Schlüsselbund).",
            "Твоя iCloud почта (app-specific пароль в Связке ключей).",
            "Твоя iCloud пошта (app-specific пароль у В'язці ключів).",
            "Ton e-mail iCloud (mot de passe app-specific dans Trousseau).",
            "Tu correo iCloud (contraseña específica de app en Llavero).",
            "Tua email iCloud (password app-specific in Portachiavi).",
            "Tvůj iCloud email (app-specific heslo v Klíčence).",
            "Je iCloud-mail (app-specifiek wachtwoord in Sleutelhanger).",
            "Твоят iCloud имейл (app-specific парола в Keychain).",
            "Tavo iCloud paštas (app-specific slaptažodis Keychain).",
            "Din iCloud-mejl (app-specifikt lösenord i Nyckelring).",
            "Din iCloud e-post (app-spesifikt passord i Nøkkelring).",
            "你的 iCloud 邮箱（钥匙串中的应用专用密码）。",
            "あなたの iCloud メール（キーチェーンの App 専用パスワード）。"
        ),

        // ===== calendar =====
        "cat.calendar.title": L16(
            "Kalendarz i przypomnienia","Calendar & Reminders","Kalender & Erinnerungen","Календарь и напоминания","Календар і нагадування",
            "Calendrier & rappels","Calendario y recordatorios","Calendario e promemoria","Kalendář a připomínky","Agenda en herinneringen",
            "Календар и напомняния","Kalendorius ir priminimai","Kalender & påminnelser","Kalender og påminnelser","日历与提醒事项","カレンダーとリマインダー"
        ),
        "cat.calendar.summary": L16(
            "Tworzenie wydarzeń, zadań, listowanie nadchodzących spotkań.",
            "Create events, tasks, list upcoming meetings.",
            "Termine und Aufgaben erstellen, anstehende Meetings auflisten.",
            "Создание событий, задач, список ближайших встреч.",
            "Створення подій, завдань, список найближчих зустрічей.",
            "Création d'événements, tâches, liste des prochaines réunions.",
            "Crear eventos, tareas, listar próximas reuniones.",
            "Creazione eventi, attività, elenco prossimi incontri.",
            "Tvorba událostí, úkolů, výpis nadcházejících schůzek.",
            "Afspraken/taken maken, komende vergaderingen tonen.",
            "Създаване на събития, задачи, списък с предстоящи срещи.",
            "Įvykių, užduočių kūrimas, artimiausių susitikimų sąrašas.",
            "Skapa händelser, uppgifter, lista kommande möten.",
            "Opprette hendelser, oppgaver, liste kommende møter.",
            "创建事件、任务，列出即将到来的会议。",
            "イベント・タスクの作成、今後の予定一覧。"
        ),
        "cat.calendar.access": L16(
            "iCloud Calendar i Reminders (CalDAV).",
            "iCloud Calendar and Reminders (CalDAV).",
            "iCloud Kalender und Erinnerungen (CalDAV).",
            "iCloud Calendar и Reminders (CalDAV).",
            "iCloud Calendar і Reminders (CalDAV).",
            "iCloud Calendrier et Rappels (CalDAV).",
            "iCloud Calendar y Recordatorios (CalDAV).",
            "iCloud Calendar e Promemoria (CalDAV).",
            "iCloud Calendar a Reminders (CalDAV).",
            "iCloud Calendar en Herinneringen (CalDAV).",
            "iCloud Calendar и Reminders (CalDAV).",
            "iCloud Calendar ir Reminders (CalDAV).",
            "iCloud Calendar och Påminnelser (CalDAV).",
            "iCloud Calendar og Påminnelser (CalDAV).",
            "iCloud 日历和提醒事项（CalDAV）。",
            "iCloud カレンダーとリマインダー（CalDAV）。"
        ),

        // ===== notes =====
        "cat.notes.title": L16(
            "Notatki Apple","Apple Notes","Apple Notizen","Заметки Apple","Нотатки Apple",
            "Apple Notes","Notas de Apple","Note di Apple","Apple Poznámky","Apple Notities",
            "Apple Бележки","Apple Užrašai","Apple Anteckningar","Apple Notater","Apple 备忘录","Apple メモ"
        ),
        "cat.notes.summary": L16(
            "Czytanie, tworzenie i wyszukiwanie notatek.",
            "Read, create and search notes.",
            "Notizen lesen, anlegen und suchen.",
            "Чтение, создание и поиск заметок.",
            "Читання, створення та пошук нотаток.",
            "Lire, créer et rechercher des notes.",
            "Leer, crear y buscar notas.",
            "Lettura, creazione e ricerca note.",
            "Čtení, vytváření a hledání poznámek.",
            "Notities lezen, maken en zoeken.",
            "Четене, създаване и търсене на бележки.",
            "Užrašų skaitymas, kūrimas ir paieška.",
            "Läs, skapa och sök anteckningar.",
            "Les, lag og søk notater.",
            "读取、创建和搜索备忘录。",
            "メモの読み取り、作成、検索。"
        ),
        "cat.notes.access": L16(
            "App Notatki.","Notes app.","Notizen-App.","Приложение Заметки.","Застосунок Нотатки.",
            "App Notes.","App Notas.","App Note.","Aplikace Poznámky.","Notities-app.",
            "Приложение Бележки.","Užrašų programa.","Anteckningar-appen.","Notater-appen.","「备忘录」应用。","「メモ」アプリ。"
        ),

        // ===== hardware =====
        "cat.hardware.title": L16(
            "Sprzęt: dźwięk, ekran, WiFi, Bluetooth",
            "Hardware: audio, screen, WiFi, Bluetooth",
            "Hardware: Ton, Bildschirm, WLAN, Bluetooth",
            "Железо: звук, экран, WiFi, Bluetooth",
            "Залізо: звук, екран, WiFi, Bluetooth",
            "Matériel : son, écran, WiFi, Bluetooth",
            "Hardware: sonido, pantalla, WiFi, Bluetooth",
            "Hardware: audio, schermo, WiFi, Bluetooth",
            "Hardware: zvuk, obrazovka, WiFi, Bluetooth",
            "Hardware: geluid, scherm, WiFi, Bluetooth",
            "Хардуер: звук, екран, WiFi, Bluetooth",
            "Aparatūra: garsas, ekranas, WiFi, Bluetooth",
            "Hårdvara: ljud, skärm, WiFi, Bluetooth",
            "Maskinvare: lyd, skjerm, WiFi, Bluetooth",
            "硬件：音频、屏幕、WiFi、蓝牙",
            "ハードウェア：音声、画面、Wi-Fi、Bluetooth"
        ),
        "cat.hardware.summary": L16(
            "Głośność, jasność, dark mode, sieć, bluetooth, bateria.",
            "Volume, brightness, dark mode, network, Bluetooth, battery.",
            "Lautstärke, Helligkeit, Dark Mode, Netzwerk, Bluetooth, Akku.",
            "Громкость, яркость, тёмный режим, сеть, Bluetooth, батарея.",
            "Гучність, яскравість, темна тема, мережа, Bluetooth, акумулятор.",
            "Volume, luminosité, mode sombre, réseau, Bluetooth, batterie.",
            "Volumen, brillo, modo oscuro, red, Bluetooth, batería.",
            "Volume, luminosità, modalità scura, rete, Bluetooth, batteria.",
            "Hlasitost, jas, tmavý režim, síť, Bluetooth, baterie.",
            "Volume, helderheid, donkere modus, netwerk, Bluetooth, batterij.",
            "Сила на звука, яркост, тъмен режим, мрежа, Bluetooth, батерия.",
            "Garsumas, ryškumas, tamsus režimas, tinklas, Bluetooth, baterija.",
            "Volym, ljusstyrka, mörkt läge, nätverk, Bluetooth, batteri.",
            "Volum, lysstyrke, mørk modus, nettverk, Bluetooth, batteri.",
            "音量、亮度、深色模式、网络、蓝牙、电量。",
            "音量、輝度、ダークモード、ネットワーク、Bluetooth、バッテリー。"
        ),
        "cat.hardware.access": L16(
            "Ustawienia systemowe Maca.","Mac System Settings.","Systemeinstellungen des Mac.","Системные настройки Mac.","Системні налаштування Mac.",
            "Réglages système du Mac.","Ajustes del sistema del Mac.","Impostazioni di sistema del Mac.","Systémová nastavení Macu.","Mac systeeminstellingen.",
            "Системни настройки на Mac.","Mac sistemos nustatymai.","Macens systeminställningar.","Mac systeminnstillinger.","Mac 系统设置。","Mac のシステム設定。"
        ),

        // ===== travel =====
        "cat.travel.title": L16(
            "Podróże","Travel","Reisen","Путешествия","Подорожі",
            "Voyages","Viajes","Viaggi","Cestování","Reizen",
            "Пътуване","Kelionės","Resor","Reiser","旅行","旅行"
        ),
        "cat.travel.summary": L16(
            "Loty, hotele, pociągi PKP, atrakcje na mapach.",
            "Flights, hotels, trains, map attractions.",
            "Flüge, Hotels, Züge, Sehenswürdigkeiten auf Karten.",
            "Авиабилеты, отели, поезда, достопримечательности на картах.",
            "Авіаквитки, готелі, потяги, визначні місця на мапах.",
            "Vols, hôtels, trains, attractions sur carte.",
            "Vuelos, hoteles, trenes, atracciones en mapas.",
            "Voli, hotel, treni, attrazioni sulla mappa.",
            "Lety, hotely, vlaky, atrakce na mapách.",
            "Vluchten, hotels, treinen, attracties op kaarten.",
            "Полети, хотели, влакове, забележителности на карти.",
            "Skrydžiai, viešbučiai, traukiniai, lankytinos vietos žemėlapyje.",
            "Flyg, hotell, tåg, sevärdheter på kartor.",
            "Flyvninger, hoteller, tog, attraksjoner på kart.",
            "航班、酒店、火车、地图上的景点。",
            "フライト、ホテル、列車、地図上の観光地。"
        ),
        "cat.travel.access": L16(
            "Tylko otwiera linki w przeglądarce.","Only opens links in the browser.","Öffnet nur Links im Browser.","Только открывает ссылки в браузере.","Тільки відкриває посилання в браузері.",
            "Ouvre uniquement des liens dans le navigateur.","Solo abre enlaces en el navegador.","Apre solo link nel browser.","Pouze otevírá odkazy v prohlížeči.","Opent alleen links in de browser.",
            "Само отваря връзки в браузъра.","Tik atveria nuorodas naršyklėje.","Öppnar bara länkar i webbläsaren.","Åpner bare lenker i nettleseren.","仅在浏览器中打开链接。","ブラウザでリンクを開くだけ。"
        ),

        // ===== focus =====
        "cat.focus.title": L16(
            "Skupienie i tryby","Focus & modes","Fokus & Modi","Фокусирование и режимы","Зосередження та режими",
            "Focus & modes","Concentración y modos","Focus e modalità","Soustředění a režimy","Focus en modi",
            "Фокус и режими","Fokusas ir režimai","Fokus & lägen","Fokus og moduser","专注与模式","集中モードとモード"
        ),
        "cat.focus.summary": L16(
            "Włącza/wyłącza Do Not Disturb, własne tryby pracy.",
            "Toggles Do Not Disturb, custom work modes.",
            "Schaltet „Nicht stören“ ein/aus, eigene Arbeitsmodi.",
            "Включает/выключает «Не беспокоить», свои рабочие режимы.",
            "Вмикає/вимикає «Не турбувати», власні режими роботи.",
            "Active/désactive « Ne pas déranger », modes de travail personnalisés.",
            "Activa/desactiva No molestar, modos de trabajo propios.",
            "Attiva/disattiva Non disturbare, modalità di lavoro personali.",
            "Zapíná/vypíná Nerušit, vlastní pracovní režimy.",
            "Zet Niet storen aan/uit, eigen werkmodi.",
            "Включва/изключва Не безпокойте, потребителски работни режими.",
            "Įjungia/išjungia Netrukdyti, savus darbo režimus.",
            "Slår på/av Stör ej, egna arbetslägen.",
            "Slår på/av Ikke forstyrr, egne arbeidsmoduser.",
            "开/关「勿扰」，自定义工作模式。",
            "「おやすみモード」のオン／オフ、独自の作業モード。"
        ),
        "cat.focus.access": L16(
            "Tryby Skupienia macOS.","macOS Focus modes.","macOS Fokus-Modi.","Режимы Фокусирования macOS.","Режими Фокусування macOS.",
            "Modes Concentration macOS.","Modos de Concentración de macOS.","Modalità Concentrazione di macOS.","Režimy Soustředění v macOS.","macOS Focus-modi.",
            "Режими на Фокус в macOS.","macOS Fokuso režimai.","macOS Fokuslägen.","macOS Fokus-moduser.","macOS 专注模式。","macOS の集中モード。"
        ),

        // ===== health =====
        "cat.health.title": L16(
            "Apple Health","Apple Health","Apple Health","Apple Health","Apple Health",
            "Apple Health","Apple Health","Apple Health","Apple Health","Apple Health",
            "Apple Health","Apple Health","Apple Health","Apple Health","Apple 健康","Apple ヘルスケア"
        ),
        "cat.health.summary": L16(
            "Podsumowanie kroków, treningów, snu z eksportu Zdrowia.",
            "Steps, workouts and sleep summary from Health export.",
            "Schritte, Workouts, Schlaf — Zusammenfassung aus dem Health-Export.",
            "Сводка шагов, тренировок, сна из экспорта Health.",
            "Підсумок кроків, тренувань, сну з експорту Health.",
            "Résumé des pas, entraînements et sommeil depuis l'export Santé.",
            "Resumen de pasos, entrenamientos y sueño desde la exportación de Salud.",
            "Riassunto di passi, allenamenti e sonno dall'esportazione Salute.",
            "Souhrn kroků, tréninků a spánku z exportu Health.",
            "Samenvatting van stappen, workouts en slaap uit Health-export.",
            "Обобщение на стъпки, тренировки и сън от експорт на Health.",
            "Žingsnių, treniruočių, miego apžvalga iš Health eksporto.",
            "Sammanfattning av steg, träning och sömn från Hälso-exporten.",
            "Sammendrag av skritt, treninger og søvn fra Helse-eksporten.",
            "从「健康」导出汇总步数、训练和睡眠。",
            "「ヘルスケア」エクスポートから歩数・運動・睡眠を集計。"
        ),
        "cat.health.access": L16(
            "Plik export.zip wyeksportowany z app Zdrowie (ręcznie).",
            "export.zip file manually exported from Health app.",
            "Manuell aus Health exportierte Datei export.zip.",
            "Файл export.zip, экспортированный из приложения Health (вручную).",
            "Файл export.zip, експортований із застосунку Health (вручну).",
            "Fichier export.zip exporté manuellement depuis Santé.",
            "Archivo export.zip exportado manualmente desde Salud.",
            "File export.zip esportato manualmente da Salute.",
            "Soubor export.zip ručně exportovaný z aplikace Health.",
            "export.zip-bestand handmatig geëxporteerd uit Health-app.",
            "Файл export.zip, ръчно експортиран от Health.",
            "Failas export.zip, rankiniu būdu eksportuotas iš Health.",
            "export.zip-fil manuellt exporterad från Hälsa-appen.",
            "export.zip-fil manuelt eksportert fra Helse-appen.",
            "从「健康」应用手动导出的 export.zip 文件。",
            "「ヘルスケア」アプリから手動でエクスポートした export.zip ファイル。"
        ),

        // ===== briefing =====
        "cat.briefing.title": L16(
            "Briefingi (poranne podsumowania)","Briefings (morning summaries)","Briefings (Morgenüberblick)","Брифинги (утренние сводки)","Брифінги (ранкові підсумки)",
            "Briefings (résumés du matin)","Briefings (resúmenes matutinos)","Briefing (riepiloghi mattutini)","Briefingy (ranní souhrny)","Briefings (ochtendsamenvattingen)",
            "Брифинги (сутрешни обобщения)","Brifingai (rytinė apžvalga)","Briefingar (morgonsammanfattningar)","Briefinger (morgenoppsummeringer)","简报（每日早间总结）","ブリーフィング（朝のまとめ）"
        ),
        "cat.briefing.summary": L16(
            "Zaplanowane podsumowanie dnia o określonej godzinie.",
            "Scheduled daily summary at a chosen hour.",
            "Geplante Tageszusammenfassung zu festgelegter Uhrzeit.",
            "Запланированная сводка дня в выбранное время.",
            "Запланований підсумок дня у вибраний час.",
            "Résumé quotidien planifié à une heure choisie.",
            "Resumen diario programado a una hora elegida.",
            "Riassunto quotidiano programmato a un orario scelto.",
            "Naplánovaný denní souhrn ve zvolený čas.",
            "Geplande dagelijkse samenvatting op een gekozen tijd.",
            "Планирано дневно обобщение в избран час.",
            "Suplanuota dienos santrauka pasirinktu laiku.",
            "Schemalagd daglig sammanfattning vid vald tid.",
            "Planlagt daglig sammendrag på valgt tidspunkt.",
            "在指定时间生成的每日总结。",
            "指定時刻に生成される日次サマリー。"
        ),
        "cat.briefing.access": L16(
            "Pisze do logów, ewentualnie wysyła email.",
            "Writes to logs, optionally sends email.",
            "Schreibt in Logs, optional E-Mail-Versand.",
            "Пишет в логи, опционально отправляет email.",
            "Пише в логи, за бажанням надсилає email.",
            "Écrit dans les logs, envoie éventuellement un e-mail.",
            "Escribe en los registros, opcionalmente envía correo.",
            "Scrive nei log, opzionalmente invia email.",
            "Zapisuje do logů, případně odesílá email.",
            "Schrijft naar logs, optioneel mail.",
            "Записва в логове, евентуално изпраща имейл.",
            "Rašo į žurnalus, pasirinktinai siunčia el. paštą.",
            "Skriver till loggar, kan skicka mejl.",
            "Skriver til logger, kan sende e-post.",
            "写入日志，可选发送邮件。",
            "ログに記録、必要に応じてメール送信。"
        ),

        // ===== time =====
        "cat.time.title": L16(
            "Time tracking","Time tracking","Zeiterfassung","Учёт времени","Облік часу",
            "Suivi du temps","Seguimiento de tiempo","Time tracking","Sledování času","Tijdregistratie",
            "Отчитане на време","Laiko sekimas","Tidsregistrering","Tidsregistrering","时间追踪","タイムトラッキング"
        ),
        "cat.time.summary": L16(
            "Mierzy czas spędzony na zadaniach, raporty dzienne.",
            "Measures time spent on tasks, daily reports.",
            "Misst die Zeit für Aufgaben, Tagesberichte.",
            "Измеряет время на задачи, ежедневные отчёты.",
            "Вимірює час на завдання, щоденні звіти.",
            "Mesure le temps passé sur les tâches, rapports quotidiens.",
            "Mide el tiempo en tareas, informes diarios.",
            "Misura il tempo sulle attività, report giornalieri.",
            "Měří čas strávený úkoly, denní reporty.",
            "Meet tijd besteed aan taken, dagrapporten.",
            "Измерва времето по задачи, дневни отчети.",
            "Matuoja laiką užduotims, dieninės ataskaitos.",
            "Mäter tid på uppgifter, dagliga rapporter.",
            "Måler tid brukt på oppgaver, daglige rapporter.",
            "记录任务耗时，生成每日报告。",
            "タスクの所要時間を計測、日次レポート。"
        ),
        "cat.time.access": L16(
            "Lokalny plik czasów.","Local time-tracking file.","Lokale Zeitdatei.","Локальный файл времени.","Локальний файл часу.",
            "Fichier local de temps.","Archivo local de tiempos.","File locale dei tempi.","Lokální soubor časů.","Lokaal tijdsbestand.",
            "Локален файл с времена.","Vietinis laikų failas.","Lokal tidsfil.","Lokal tidsfil.","本地时间记录文件。","ローカルの時間記録ファイル。"
        ),

        // ===== scheduler =====
        "cat.scheduler.title": L16(
            "Harmonogramy i timery","Schedules & timers","Zeitpläne & Timer","Расписания и таймеры","Розклади та таймери",
            "Plannings & minuteurs","Programaciones y temporizadores","Pianificazioni e timer","Plány a časovače","Schema's en timers",
            "График и таймери","Tvarkaraščiai ir laikmačiai","Schemaläggning & timers","Planlegging og tidsur","计划与计时器","スケジュールとタイマー"
        ),
        "cat.scheduler.summary": L16(
            "Pojedyncze i powtarzane zadania (np. „o 19 przypomnij mi…”).",
            "One-off and recurring tasks (e.g. \"remind me at 7pm…\").",
            "Einmalige und wiederkehrende Aufgaben (z. B. „erinnere mich um 19 Uhr…“).",
            "Разовые и повторяющиеся задачи (например, «в 19:00 напомни мне…»).",
            "Одноразові та повторювані завдання (наприклад, «о 19 нагадай мені…»).",
            "Tâches uniques et récurrentes (ex. « rappelle-moi à 19 h… »).",
            "Tareas únicas y recurrentes (p. ej. \"recuérdame a las 19:00…\").",
            "Compiti singoli e ricorrenti (es. \"alle 19 ricordami…\").",
            "Jednorázové a opakované úlohy (např. „v 19 mi připomeň…“).",
            "Eenmalige en terugkerende taken (bijv. \"herinner me om 19u…\").",
            "Еднократни и повтарящи се задачи (напр. „в 19:00 ми напомни…“).",
            "Vienkartinės ir pasikartojančios užduotys (pvz. „19 val. priminkit…“).",
            "Engångs- och återkommande uppgifter (t.ex. \"påminn mig kl 19…\").",
            "Enkeltstående og gjentakende oppgaver (f.eks. «minn meg kl 19…»).",
            "一次性和重复任务（例如「19 点提醒我…」）。",
            "単発・繰り返しタスク（例：「19 時にリマインド…」）。"
        ),
        "cat.scheduler.access": L16(
            "Tworzy launchd timery.","Creates launchd timers.","Erstellt launchd-Timer.","Создаёт launchd таймеры.","Створює launchd таймери.",
            "Crée des timers launchd.","Crea timers launchd.","Crea timer launchd.","Vytváří launchd timery.","Maakt launchd-timers aan.",
            "Създава launchd таймери.","Kuria launchd laikmačius.","Skapar launchd-timers.","Lager launchd-tidsur.","创建 launchd 计时器。","launchd タイマーを作成。"
        ),

        // ===== shortcuts =====
        "cat.shortcuts.title": L16(
            "Apple Shortcuts","Apple Shortcuts","Apple Kurzbefehle","Apple Команды","Apple Команди",
            "Raccourcis Apple","Atajos de Apple","Comandi rapidi Apple","Apple Zkratky","Apple Opdrachten",
            "Apple Shortcuts","Apple Shortcuts","Apple Genvägar","Apple Snarveier","Apple 快捷指令","Apple ショートカット"
        ),
        "cat.shortcuts.summary": L16(
            "Wywołanie twoich istniejących Skrótów po nazwie.",
            "Run your existing Shortcuts by name.",
            "Bestehende Kurzbefehle per Name ausführen.",
            "Запуск твоих существующих Команд по имени.",
            "Запуск твоїх існуючих Команд за іменем.",
            "Lancer tes raccourcis existants par nom.",
            "Ejecutar tus atajos existentes por nombre.",
            "Esegue i tuoi Comandi rapidi esistenti per nome.",
            "Spuštění tvých existujících Zkratek podle názvu.",
            "Voer je bestaande Opdrachten uit op naam.",
            "Изпълнение на съществуващи Shortcuts по име.",
            "Vykdo esamus Shortcuts pagal pavadinimą.",
            "Kör dina befintliga genvägar via namn.",
            "Kjør eksisterende Snarveier på navn.",
            "按名称运行你现有的快捷指令。",
            "既存のショートカットを名前で実行。"
        ),
        "cat.shortcuts.access": L16(
            "App Skróty.","Shortcuts app.","Kurzbefehle-App.","Приложение Команды.","Застосунок Команди.",
            "App Raccourcis.","App Atajos.","App Comandi rapidi.","Aplikace Zkratky.","Opdrachten-app.",
            "Приложение Shortcuts.","Shortcuts programa.","Genvägar-appen.","Snarveier-appen.","「快捷指令」应用。","「ショートカット」アプリ。"
        ),

        // ===== iphone =====
        "cat.iphone.title": L16(
            "Komunikacja z iPhonem","iPhone integration","iPhone-Integration","Связь с iPhone","Зв'язок з iPhone",
            "Intégration iPhone","Integración con iPhone","Integrazione iPhone","Komunikace s iPhone","iPhone-integratie",
            "Връзка с iPhone","iPhone integracija","iPhone-integration","iPhone-integrasjon","与 iPhone 通信","iPhone との連携"
        ),
        "cat.iphone.summary": L16(
            "Push przez ntfy, otwieranie URL-i, schowek przez Skróty.",
            "Push via ntfy, opening URLs, clipboard via Shortcuts.",
            "Push über ntfy, URLs öffnen, Zwischenablage via Kurzbefehle.",
            "Push через ntfy, открытие URL, буфер через Команды.",
            "Push через ntfy, відкривання URL, буфер через Команди.",
            "Push via ntfy, ouverture d'URLs, presse-papiers via Raccourcis.",
            "Push vía ntfy, abrir URLs, portapapeles vía Atajos.",
            "Push via ntfy, apertura URL, appunti tramite Comandi rapidi.",
            "Push přes ntfy, otevírání URL, schránka přes Zkratky.",
            "Push via ntfy, URL's openen, klembord via Opdrachten.",
            "Push чрез ntfy, отваряне на URL, клипборд чрез Shortcuts.",
            "Push per ntfy, URL atvėrimas, iškarpinė per Shortcuts.",
            "Push via ntfy, öppna URL, urklipp via Genvägar.",
            "Push via ntfy, åpne URL, utklippstavle via Snarveier.",
            "通过 ntfy 推送、打开 URL、通过快捷指令同步剪贴板。",
            "ntfy でプッシュ、URL を開く、ショートカット経由でクリップボード。"
        ),
        "cat.iphone.access": L16(
            "Wymaga jednorazowej konfiguracji w app Skróty na iPhonie.",
            "Requires one-time setup in the Shortcuts app on iPhone.",
            "Erfordert einmalige Einrichtung in der Kurzbefehle-App auf dem iPhone.",
            "Требует разовой настройки в приложении Команды на iPhone.",
            "Потребує одноразового налаштування в застосунку Команди на iPhone.",
            "Nécessite une configuration unique dans l'app Raccourcis sur l'iPhone.",
            "Requiere configuración única en la app Atajos del iPhone.",
            "Richiede configurazione singola in Comandi rapidi su iPhone.",
            "Vyžaduje jednorázové nastavení v aplikaci Zkratky na iPhonu.",
            "Vereist eenmalige setup in de Opdrachten-app op iPhone.",
            "Изисква еднократна настройка в Shortcuts на iPhone.",
            "Reikia vienkartinio nustatymo Shortcuts programoje iPhone.",
            "Kräver engångsuppsättning i Genvägar-appen på iPhone.",
            "Krever engangsoppsett i Snarveier-appen på iPhone.",
            "需在 iPhone 的「快捷指令」中进行一次性配置。",
            "iPhone のショートカットアプリで一度だけ初期設定が必要。"
        ),
    ]
}
