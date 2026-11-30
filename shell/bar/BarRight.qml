// Prawa strona paska jak w menu barze Maca. Od lewej: lupa (Spotlight), tray za „^”, kropka nagrywania,
// centrum sterowania, pogoda, układ klawiatury, awatar + nick, data i godzina.
import Quickshell
import Quickshell.Io
import QtQuick
import ".."
import "../notifications"
import "../spotlight"

Row {
    id: root
    spacing: 4

    RightRecWatch { id: recWatch }
    // pasek, w którym siedzi ta strefa (Bar.qml: pasek na każdym ekranie, `primary` = główny ekran)
    readonly property var barWindow: QsWindow.window
    readonly property var barScreen: barWindow ? barWindow.screen : null

    // centrum sterowania: okno istnieje tylko, gdy otwarte (i chwilę na animację zamknięcia), ekran paska dostaje raz
    property bool controlOpen: false
    property bool controlAlive: false
    property real controlClosedAt: 0        // klik w przycisk tuż po zamknięciu kliknięciem obok nie otwiera od razu
    function toggleControl() {
        if (controlOpen) closeControl()
        else if (root.barScreen && Date.now() - controlClosedAt > 250) { controlKill.stop(); controlAlive = true; controlOpen = true }
    }
    function closeControl() {
        if (!controlOpen) return
        controlOpen = false
        controlClosedAt = Date.now()
        controlKill.restart()
    }
    Timer { id: controlKill; interval: Theme.anim + 60; onTriggered: if (!root.controlOpen) root.controlAlive = false }
    LazyLoader {
        active: root.controlAlive && !!root.barScreen
        RightControlPopup {
            screen: root.barScreen
            rec: recWatch
            want: root.controlOpen
            onDismiss: root.closeControl()
        }
    }

    function toggleCenter() { NotifStore.centerOpen = !NotifStore.centerOpen }
    function nextLayout() { Quickshell.execDetached(["hyprctl", "switchxkblayout", "main", "next"]) }

    // sterowanie testowe: qs ipc -p <shell> call barright <funkcja> — te same funkcje co kliknięcia
    IpcHandler {
        target: "barright"
        enabled: !!root.barWindow && !!root.barWindow.primary   // tylko pasek głównego ekranu
        function control(): void { root.toggleControl() }
        function tray(): void { trayRow.toggle() }
        function layout(): void { root.nextLayout() }
        function clock(): void { root.toggleCenter() }
        function state(): string {
            return JSON.stringify({
                control: root.controlOpen,
                tray: trayRow.expanded,
                trayItems: trayRow.items.length,
                layout: keyboard.code,
                weather: weather.ok ? weather.temp + "°C " + weather.describe(weather.code) : null,
                lang: I18n.lang,
                center: NotifStore.centerOpen,
                dnd: NotifStore.dnd,
                recording: recWatch.apps,
            })
        }
    }

    // lupa: Spotlight (jedno okno w shell.qml) na ekranie tego paska
    RightButton {
        anchors.verticalCenter: parent.verticalCenter
        active: SpotlightState.open && SpotlightState.screen === root.barScreen
        onClicked: SpotlightState.toggle(root.barScreen)
        RightIcon { anchors.verticalCenter: parent.verticalCenter; name: "search"; size: 15 }
    }

    RightTray { id: trayRow; anchors.verticalCenter: parent.verticalCenter }

    // pomarańczowa kropka: coś używa mikrofonu/kamery
    Item {
        anchors.verticalCenter: parent.verticalCenter
        visible: recWatch.active
        width: 14
        height: 24
        Rectangle {
            anchors.centerIn: parent
            width: 7; height: 7; radius: 3.5
            color: Theme.dot
        }
    }

    RightButton {
        anchors.verticalCenter: parent.verticalCenter
        active: root.controlOpen
        onClicked: root.toggleControl()
        RightIcon { anchors.verticalCenter: parent.verticalCenter; name: "sliders"; size: 16 }
    }

    RightWeather { id: weather; anchors.verticalCenter: parent.verticalCenter }

    // klik = następny układ
    RightButton {
        anchors.verticalCenter: parent.verticalCenter
        onClicked: root.nextLayout()
        RightKeyboard { id: keyboard; anchors.verticalCenter: parent.verticalCenter }
    }

    RightButton {
        anchors.verticalCenter: parent.verticalCenter
        visible: Settings.barShowUser          // Ustawienia > Pasek
        RightUser { anchors.verticalCenter: parent.verticalCenter }
    }

    // data i godzina: klik = centrum powiadomień; księżyc przed datą, gdy włączone Nie przeszkadzać (jak w macOS)
    RightButton {
        anchors.verticalCenter: parent.verticalCenter
        active: NotifStore.centerOpen
        onClicked: root.toggleCenter()
        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            RightIcon {
                anchors.verticalCenter: parent.verticalCenter
                visible: NotifStore.dnd
                name: "w-moon"
                size: 13
            }
            RightClock { anchors.verticalCenter: parent.verticalCenter }
        }
    }
}
