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

    RightRecWatch { id: rec }
    // pasek, w którym siedzi ta strefa (Bar.qml: pasek na każdym ekranie, `primary` = główny ekran)
    readonly property var barWindow: QsWindow.window
    readonly property var barScreen: barWindow ? barWindow.screen : null

    RightControlPopup { id: controlPopup; rec: rec; screen: root.barScreen }

    function toggleCenter() { NotifStore.centerOpen = !NotifStore.centerOpen }
    function nextLayout() { Quickshell.execDetached(["hyprctl", "switchxkblayout", "main", "next"]) }

    // sterowanie testowe: qs ipc -p <shell> call barright <funkcja> — te same funkcje co kliknięcia
    IpcHandler {
        target: "barright"
        enabled: !!root.barWindow && !!root.barWindow.primary   // tylko pasek głównego ekranu
        function control(): void { controlPopup.toggle() }
        function tray(): void { trayRow.toggle() }
        function layout(): void { root.nextLayout() }
        function clock(): void { root.toggleCenter() }
        function state(): string {
            return JSON.stringify({
                control: controlPopup.open,
                tray: trayRow.expanded,
                trayItems: trayRow.items.length,
                layout: keyboard.code,
                weather: weather.ok ? weather.temp + "°C " + weather.describe(weather.code) : null,
                lang: I18n.lang,
                center: NotifStore.centerOpen,
                dnd: NotifStore.dnd,
                recording: rec.apps,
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
        visible: rec.active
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
        active: controlPopup.open
        onClicked: controlPopup.toggle()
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
