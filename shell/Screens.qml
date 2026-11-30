pragma Singleton
// Ekrany jak w macOS: tapeta i pasek na każdym, dock i widgety tylko na głównym.
// Główny = Settings.mainScreen (nazwa wyjścia, np. "HDMI-A-1"), a gdy puste albo takiego ekranu nie ma:
// ekran z fokusem przy starcie shella, a jeśli Hyprland go nie podał — pierwszy z listy.
//
// Okna na głównym ekranie robimy przez Variants { model: Screens.mainModel } i `screen: modelData`:
// zmiana ekranu = nowe okno, stare niszczone. Nigdy nie przestawiamy `screen` żywego okna
// (QWindow::setScreen w trakcie przeładowania / zmiany wyjść wywracał quickshella).
import Quickshell
import Quickshell.Hyprland
import QtQuick

Singleton {
    id: root

    // nazwa ekranu z fokusem, zapamiętana raz przy starcie (dock nie skacze za fokusem)
    property string startName: ""
    // gotowe, gdy znamy ustawienia i ekran startowy (albo minął czas oczekiwania); potem już zawsze true
    property bool ready: false
    function capture() {
        if (ready || startName !== "") return
        if (Hyprland.focusedMonitor && Hyprland.focusedMonitor.name) startName = Hyprland.focusedMonitor.name
        check()
    }
    function check() {
        if (!ready && Settings.ready && (startName !== "" || !waitStart.running)) ready = true
    }
    Component.onCompleted: capture()
    Connections {
        target: Hyprland
        enabled: !root.ready
        function onFocusedMonitorChanged() { root.capture() }
    }
    Connections {
        target: Settings
        enabled: !root.ready
        function onReadyChanged() { root.check() }
    }
    Timer { id: waitStart; interval: 1000; running: true; onTriggered: root.check() }

    function byName(name) { return name ? (Quickshell.screens.find(s => s.name === name) || null) : null }
    readonly property var main: !ready ? null : (byName(Settings.mainScreen) || byName(startName) || Quickshell.screens[0] || null)
    readonly property string mainName: main ? main.name : ""
    // model dla Variants: [] dopóki nie gotowe, potem [główny ekran]
    readonly property var mainModel: main ? [main] : []
    function isMain(screen) { return !!screen && !!main && screen.name === main.name }
}
