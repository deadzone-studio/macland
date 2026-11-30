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
        photoFolder: ""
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
}
