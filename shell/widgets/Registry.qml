pragma Singleton
// Lista widgetów pulpitu i siatka, na której leżą. Nowy widget = nowy wpis tutaj + plik w widgets/.
// Plik widgetu: korzeń WidgetCard, czyta `size` (ustawia go WidgetHost).
import Quickshell
import Quickshell.Io
import QtQuick
import ".."

Singleton {
    id: root

    // siatka jak w macOS: kratka 76 px, odstęp 12 px; small 2x2, medium 4x2, large 4x4 kratki
    readonly property int cell: 76
    readonly property int gap: 12
    readonly property var spans: ({ small: [2, 2], medium: [4, 2], large: [4, 4] })

    function cols(size) { return (spans[size] || spans.small)[0] }
    function rows(size) { return (spans[size] || spans.small)[1] }
    // wymiar w pikselach dla n kratek
    function px(n) { return n * cell + (n - 1) * gap }
    function width(size) { return px(cols(size)) }
    function height(size) { return px(rows(size)) }
    function sizeName(size) {
        return { small: I18n.t("Mały", "Small"), medium: I18n.t("Średni", "Medium"), large: I18n.t("Duży", "Large") }[size] || size
    }

    // id, nazwa w galerii, plik w widgets/, dozwolone rozmiary (pierwszy = domyślny), ikona galerii
    readonly property var widgets: [
        { id: "clock",      name: I18n.t("Zegar", "Clock"),                file: "ClockWidget.qml",      sizes: ["small", "medium"], icon: "widget-clock.svg" },
        { id: "calendar",   name: I18n.t("Kalendarz", "Calendar"),         file: "CalendarWidget.qml",   sizes: ["small"],           icon: "widget-calendar.svg" },
        { id: "weather",    name: I18n.t("Pogoda", "Weather"),             file: "WeatherWidget.qml",    sizes: ["small", "medium"], icon: "widget-weather.svg" },
        { id: "reminders",  name: I18n.t("Przypomnienia", "Reminders"),    file: "RemindersWidget.qml",  sizes: ["small", "medium"], icon: "widget-reminders.svg" },
        { id: "nowplaying", name: I18n.t("Teraz odtwarzane", "Now Playing"), file: "NowPlayingWidget.qml", sizes: ["medium"],        icon: "widget-nowplaying.svg" },
        { id: "signal",     name: "SIGNAL/01",                             file: "SignalWidget.qml",     sizes: ["large"],           icon: "widget-signal.svg" },
        { id: "battery",    name: I18n.t("Baterie", "Batteries"),          file: "BatteryWidget.qml",    sizes: ["small", "medium"], icon: "widget-battery.svg" },
        { id: "system",     name: I18n.t("System", "System"),              file: "SystemWidget.qml",     sizes: ["medium"],          icon: "widget-system.svg" },
        { id: "photo",      name: I18n.t("Zdjęcie", "Photo"),              file: "PhotoWidget.qml",      sizes: ["medium", "small", "large"], icon: "widget-photo.svg" },
        { id: "terminal",   name: I18n.t("Terminal", "Terminal"),          file: "TerminalWidget.qml",   sizes: ["medium", "large"], icon: "widget-terminal.svg" }
    ]

    function byId(id) { return widgets.find(w => w.id === id) || null }

    // Które pliki widgetów już istnieją (inni dopisują je równolegle). Brak pliku = widget się nie pokazuje
    // i nie ma go w galerii, bez błędów w logu; nowy plik łapany co kilka sekund.
    property var present: ({})
    function available(id) { return present[id] === true }
    function setPresent(id, on) {
        if ((present[id] === true) === on) return
        const p = Object.assign({}, present); p[id] = on; present = p
    }
    Variants {
        id: probes
        model: root.widgets
        FileView {
            required property var modelData
            path: Quickshell.shellPath("widgets/" + modelData.file)
            printErrors: false
            onLoaded: root.setPresent(modelData.id, true)
            onLoadFailed: root.setPresent(modelData.id, false)
        }
    }
    Timer {
        interval: 4000; running: true; repeat: true
        onTriggered: { for (const f of probes.instances) if (!root.available(f.modelData.id)) f.reload() }
    }
    function fileUrl(id) { const w = byId(id); return w ? Qt.resolvedUrl(w.file) : "" }
    function iconUrl(id) { const w = byId(id); return w ? Qt.resolvedUrl("../assets/icons/" + w.icon) : "" }
    function allows(id, size) { const w = byId(id); return !!w && w.sizes.includes(size) }
    function defaultSize(id) { const w = byId(id); return w ? w.sizes[0] : "small" }

    // układ startowy (brak ~/.config/macland/widgets.json): lewa kolumna jak ref 04, prawa góra: Teraz odtwarzane.
    // x, y w kratkach; x < 0 liczy się od prawej krawędzi siatki.
    readonly property var defaultLayout: [
        { id: "clock",      size: "small",  x: 0,  y: 0 },
        { id: "calendar",   size: "small",  x: 2,  y: 0 },
        { id: "weather",    size: "medium", x: 0,  y: 2 },
        { id: "reminders",  size: "medium", x: 0,  y: 4 },
        { id: "nowplaying", size: "medium", x: -4, y: 0 }
    ]
}
