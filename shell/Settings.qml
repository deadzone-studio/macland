pragma Singleton
// Ustawienia MacLand zapisane w ~/.config/macland/settings.json (brak pliku = wartości domyślne).
// Czytanie: Settings.dockIconSize, Settings.weatherLat itd. Zapis: Settings.set("klucz", wartość) albo zwykłe przypisanie.
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    readonly property string dir: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/macland"
    readonly property string path: dir + "/settings.json"

    // domyślne wartości (te same co w JsonAdapter niżej); służą do „Przywróć domyślne” i walidacji
    readonly property var defaults: ({
        lang: "pl",
        weatherPlace: "Warszawa", weatherLat: 52.23, weatherLon: 21.01,
        wallpaper: "",
        glassTint: 0.07,
        accent: "#ff3b30",
        dockIconSize: 48, dockMagnify: true, dockMagnifyScale: 1.6,
        dockPinned: ["firefox", "kitty", "org.gnome.Nautilus", "discord", "spotify"],
        clock24h: true, showSeconds: false,
        barShowWeather: true, barShowUser: true,
        widgetsVisible: true,
        photoFolder: "",
        mainScreen: ""
    })

    // --- pola (aliasy na JsonAdapter, więc każda zmiana trafia do pliku) ---
    property alias lang: json.lang
    property alias weatherPlace: json.weatherPlace
    property alias weatherLat: json.weatherLat
    property alias weatherLon: json.weatherLon
    property alias wallpaper: json.wallpaper               // pusta = tapeta wbudowana (shell/assets/wallpaper.jpg)
    property alias glassTint: json.glassTint               // 0 = przezroczyste szkło, 1 = mleczne
    property alias accent: json.accent
    property alias dockIconSize: json.dockIconSize         // 36..72
    property alias dockMagnify: json.dockMagnify
    property alias dockMagnifyScale: json.dockMagnifyScale // 1.2..2.0
    property alias dockPinned: json.dockPinned             // id DesktopEntry
    property alias clock24h: json.clock24h
    property alias showSeconds: json.showSeconds
    property alias barShowWeather: json.barShowWeather
    property alias barShowUser: json.barShowUser
    property alias widgetsVisible: json.widgetsVisible
    property alias mainScreen: json.mainScreen             // główny ekran (dock, widgety): nazwa wyjścia; pusta = automatycznie
    property alias photoFolder: json.photoFolder           // widget Zdjęcia; pusta = $MACLAND_PHOTOS / ~/Obrazy / ~/Pictures

    // alfa wypełnienia szkła z mleczności: min. 0.02 (poniżej 0.01 hyprglass uznaje panel za pusty i rozmycie znika)
    readonly property real glassAlpha: 0.02 + 0.28 * glassTint

    // gotowe źródło dla Image (tapeta)
    readonly property url wallpaperSource: wallpaper ? ("file://" + wallpaper) : Qt.resolvedUrl("assets/wallpaper.jpg")
    property bool ready: false   // plik wczytany (albo stwierdzono jego brak)

    readonly property var keys: Object.keys(defaults)

    // zapis z IPC/okna: sprawdza klucz i typ, przycina zakresy; zwraca nową wartość albo "" gdy klucz nieznany
    function set(key, value) {
        if (keys.indexOf(key) < 0) return false
        const d = defaults[key]
        let v = value
        if (typeof d === "number") {
            v = Number(value)
            if (isNaN(v)) return false
            if (key === "dockIconSize") v = Math.round(Math.max(36, Math.min(72, v)))
            if (key === "dockMagnifyScale") v = Math.max(1.2, Math.min(2.0, v))
            if (key === "glassTint") v = Math.max(0, Math.min(1, v))
            if (key === "weatherLat") v = Math.max(-90, Math.min(90, v))
            if (key === "weatherLon") v = Math.max(-180, Math.min(180, v))
        } else if (typeof d === "boolean") {
            v = (value === true || value === "true" || value === "1" || value === 1)
        } else if (Array.isArray(d)) {
            if (typeof value === "string") {
                // JSON albo lista po spacjach/przecinkach („qs ipc” dzieli argumenty po przecinkach, więc z CLI: "kitty firefox")
                try { v = JSON.parse(value) } catch (e) { v = value.split(/[\s,]+/).filter(s => s) }
            }
            if (!Array.isArray(v)) return false
        } else {
            v = String(value)
            if (key === "lang" && v !== "pl" && v !== "en") return false
            if (key === "accent" && !/^#[0-9a-fA-F]{6}$/.test(v)) return false
        }
        json[key] = v
        return true
    }
    // pola tylko do odczytu, które też zwraca get (IPC)
    readonly property var readOnlyKeys: ["glassAlpha", "wallpaperSource"]
    function get(key) {
        if (readOnlyKeys.indexOf(key) >= 0) return key === "wallpaperSource" ? root.wallpaperSource.toString() : root[key]
        if (keys.indexOf(key) < 0) return undefined
        return json[key]
    }
    function reset(key) { json[key] = defaults[key] }

    // język interfejsu idzie za ustawieniem. W drugą stronę nie: „qs ipc … macland lang en” zmienia język tylko
    // w tej instancji i niczego nie zapisuje (inaczej test w labie agentów przełączałby też lab usera przez wspólny plik).
    onLangChanged: if (root.ready) I18n.lang = lang

    FileView {
        id: file
        path: root.path
        watchChanges: true
        printErrors: false          // brak pliku przy pierwszym starcie to normalny stan, nie błąd w logu
        // zmiana z zewnątrz (druga instancja, ręczna edycja). Własny zapis też budzi watcher: wtedy nie czytamy,
        // inaczej stary plik nadpisałby pola ustawione chwilę po sobie (np. miasto + lat + lon).
        onFileChanged: if (!saveTimer.running && Date.now() - saveTimer.lastSave > 500) reload()
        // zapis po zmianie pola: kilka zmian naraz idzie jednym zapisem
        onAdapterUpdated: saveTimer.restart()
        // język z pliku tylko przy pierwszym wczytaniu; potem zmiany lang przychodzą przez onLangChanged
        onLoaded: { if (!root.ready) I18n.lang = json.lang; root.ready = true }
        onLoadFailed: err => {
            // brak pliku: tworzymy katalog i zapisujemy domyślne
            root.ready = true
            if (err === FileViewError.FileNotFound) mkdir.running = true
            else console.warn("Settings: nie można odczytać", root.path, err)
        }
        // zapis nie wyszedł (np. ktoś usunął katalog): tworzymy katalog i próbujemy raz jeszcze
        onSaveFailed: err => {
            if (mkdir.retried) { console.warn("Settings: zapis nieudany", root.path, err); return }
            mkdir.retried = true
            mkdir.running = true
        }
        onSaved: { mkdir.retried = false; saveTimer.lastSave = Date.now() }

        JsonAdapter {
            id: json
            property string lang: "pl"
            property string weatherPlace: "Warszawa"
            property real weatherLat: 52.23
            property real weatherLon: 21.01
            property string wallpaper: ""
            property real glassTint: 0.07
            property string accent: "#ff3b30"
            property int dockIconSize: 48
            property bool dockMagnify: true
            property real dockMagnifyScale: 1.6
            property var dockPinned: ["firefox", "kitty", "org.gnome.Nautilus", "discord", "spotify"]
            property bool clock24h: true
            property bool showSeconds: false
            property bool barShowWeather: true
            property bool barShowUser: true
            property bool widgetsVisible: true
            property string photoFolder: ""
            property string mainScreen: ""
        }
    }

    Timer {
        id: saveTimer
        property real lastSave: 0
        interval: 60
        onTriggered: { lastSave = Date.now(); file.writeAdapter() }
    }

    Process {
        id: mkdir
        property bool retried: false
        command: ["mkdir", "-p", root.dir]
        onExited: file.writeAdapter()
    }

    // ===== Skróty klawiszowe =====
    // Hyprland czyta <dir>/keybinds.lua (hypr/macland-binds.lua): tabela akcja -> "MOD + KLAWISZ", "" = wyłączony,
    // brak akcji = domyślny. Tu trzymamy tylko nadpisania; po zapisie `hyprctl reload`.
    readonly property string keybindsPath: dir + "/keybinds.lua"
    readonly property string shortcutMod: (Quickshell.env("MACLAND_MOD") || "SUPER").toUpperCase()
    readonly property var shortcutActions: ["spotlight", "launchpad", "settings", "notifications", "widgets",
                                            "terminal", "close", "fullscreen", "float", "restart"]
    // domyślne jak w hypr/macland-binds.lua: na prawdziwym pulpicie (SUPER) inne, żeby nie nadpisać skrótów usera;
    // w labach (ALT) pełny zestaw. "" = domyślnie wyłączony.
    readonly property var shortcutDefaults: shortcutMod === "SUPER" ? ({
        spotlight: "SUPER + SPACE", launchpad: "SUPER + D", settings: "SUPER + COMMA",
        notifications: "SUPER + SHIFT + N", widgets: "SUPER + SHIFT + W",
        terminal: "", close: "", fullscreen: "", float: "", restart: ""
    }) : ({
        spotlight: shortcutMod + " + SPACE", launchpad: shortcutMod + " + L", settings: shortcutMod + " + COMMA",
        notifications: shortcutMod + " + N", widgets: shortcutMod + " + W", terminal: shortcutMod + " + RETURN",
        close: shortcutMod + " + Q", fullscreen: shortcutMod + " + F", float: shortcutMod + " + V",
        restart: shortcutMod + " + SHIFT + R"
    })
    property var shortcutOverrides: ({})          // akcja -> klawisze (tylko zmienione)
    property string shortcutError: ""             // ostatni błąd zapisu/przeładowania (do pokazania na stronie)

    function shortcut(action) {
        return shortcutOverrides[action] !== undefined ? shortcutOverrides[action] : (shortcutDefaults[action] || "")
    }
    function allShortcuts() {
        const o = {}
        for (const a of shortcutActions) o[a] = shortcut(a)
        return o
    }
    // „ALT + shift +k” -> „ALT + SHIFT + K”; modyfikatory w stałej kolejności; null = niepoprawne
    function normalizeKeys(keys) {
        const parts = String(keys).toUpperCase().split("+").map(x => x.trim()).filter(x => x)
        if (parts.length === 0) return ""
        if (!parts.every(x => /^[A-Z0-9_]+$/.test(x))) return null
        const order = ["SUPER", "CTRL", "ALT", "SHIFT"]
        const mods = order.filter(m => parts.indexOf(m) >= 0)
        const rest = parts.filter(x => order.indexOf(x) < 0)
        if (rest.length !== 1) return null
        return mods.concat(rest).join(" + ")
    }
    // akcja, która ma już te klawisze (inna niż podana), albo ""
    function shortcutConflict(action, keys) {
        if (!keys) return ""
        for (const a of shortcutActions) if (a !== action && shortcut(a) === keys) return a
        return ""
    }
    // keys: "" = wyłącz, "default" = domyślny; zwraca true, gdy zapisano
    function setShortcut(action, keys) {
        if (shortcutActions.indexOf(action) < 0) return false
        const o = Object.assign({}, shortcutOverrides)
        if (keys === "default") delete o[action]
        else {
            const k = normalizeKeys(keys)
            if (k === null) return false
            if (k === shortcutDefaults[action]) delete o[action]
            else o[action] = k
        }
        shortcutOverrides = o
        writeKeybinds()
        return true
    }
    // zamiana: akcja dostaje klawisze, a ta, która je miała, dostaje stare klawisze akcji
    function swapShortcut(action, keys) {
        const other = shortcutConflict(action, keys)
        const old = shortcut(action)
        const o = Object.assign({}, shortcutOverrides)
        o[action] = keys
        if (other) o[other] = old
        for (const a of [action, other]) if (a && o[a] === shortcutDefaults[a]) delete o[a]
        shortcutOverrides = o
        writeKeybinds()
    }
    function resetShortcuts() { shortcutOverrides = ({}); writeKeybinds() }

    function writeKeybinds() {
        let t = "-- Zapisane przez Ustawienia MacLand (Skróty klawiszowe). Pusty string = skrót wyłączony.\n"
              + "-- Brakująca akcja = skrót domyślny z hypr/macland-binds.lua.\nreturn {\n"
        for (const a of shortcutActions) {
            const k = shortcutOverrides[a]
            if (k === undefined || !/^[A-Z0-9_+ ]*$/.test(k)) continue     // tylko znane akcje i bezpieczne znaki
            t += "    " + a + " = \"" + k + "\",\n"
        }
        t += "}\n"
        root.shortcutError = ""
        kbMkdir.text = t
        kbMkdir.running = true
    }
    function parseKeybinds(text) {
        const o = {}
        const re = /^\s*([a-z_]+)\s*=\s*"([A-Z0-9_+ ]*)"/
        for (const l of text.split("\n")) {
            const m = re.exec(l)
            if (m && shortcutActions.indexOf(m[1]) >= 0) o[m[1]] = m[2]
        }
        return o
    }

    FileView {
        id: kbFile
        path: root.keybindsPath
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.shortcutOverrides = root.parseKeybinds(text())
        onLoadFailed: root.shortcutOverrides = ({})
        onSaved: reloadHypr.running = true
        onSaveFailed: err => root.shortcutError = I18n.t("Nie udało się zapisać ", "Could not save ") + root.keybindsPath
    }
    Process {
        id: kbMkdir
        property string text
        command: ["mkdir", "-p", root.dir]
        onExited: kbFile.setText(text)
    }
    Process {
        id: reloadHypr
        command: ["hyprctl", "reload"]
        stdout: StdioCollector {
            onStreamFinished: if (text.trim() !== "" && text.trim() !== "ok") root.shortcutError = "hyprctl reload: " + text.trim()
        }
        onExited: code => { if (code !== 0) root.shortcutError = "hyprctl reload: " + code }
    }
}
