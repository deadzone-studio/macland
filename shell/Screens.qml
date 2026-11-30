pragma Singleton
// Ekrany jak w macOS: tapeta i pasek na każdym, dock i widgety tylko na głównym.
// Główny = Settings.mainScreen (nazwa wyjścia, np. "HDMI-A-1"), a gdy puste albo takiego ekranu nie ma:
// ekran z fokusem przy starcie shella, a jeśli Hyprland jeszcze go nie podał — pierwszy z listy.
import Quickshell
import Quickshell.Hyprland
import QtQuick

Singleton {
    id: root

    // nazwa ekranu z fokusem zapamiętana raz, przy starcie (dock nie skacze za fokusem)
    property string startName: ""
    function capture() {
        if (startName === "" && Hyprland.focusedMonitor && Hyprland.focusedMonitor.name)
            startName = Hyprland.focusedMonitor.name
    }
    Component.onCompleted: capture()
    Connections {
        target: Hyprland
        enabled: root.startName === ""
        function onFocusedMonitorChanged() { root.capture() }
    }

    function byName(name) { return name ? (Quickshell.screens.find(s => s.name === name) || null) : null }
    readonly property var main: byName(Settings.mainScreen) || byName(startName) || Quickshell.screens[0] || null
    readonly property string mainName: main ? main.name : ""
    function isMain(screen) { return !!screen && !!main && screen.name === main.name }
}
