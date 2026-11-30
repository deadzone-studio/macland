pragma Singleton
// Stan jedynego Spotlight w shellu: czy otwarty i na którym ekranie.
// Lupa w pasku otwiera go na ekranie swojego paska, IPC i skrót na ekranie z fokusem (kursorem).
//
// Okno (spotlight/SpotlightWindow) istnieje tylko, gdy `alive`, i dostaje ekran raz, przy tworzeniu.
// `screen` zmienia się wyłącznie, gdy okna nie ma: zmiana ekranu żywego okna (QWindow::setScreen)
// wywracała quickshella (SIGSEGV). Przeniesienie na inny ekran = zniszcz okno, potem utwórz na nowym.
import Quickshell
import Quickshell.Hyprland
import QtQuick
import ".."

Singleton {
    id: root
    property bool open: false        // widoczny dla użytkownika (steruje animacją)
    property bool alive: false       // okno istnieje (LazyLoader w Spotlight.qml)
    property var screen: null        // ekran okna; zmieniany tylko przy alive === false

    function focusedScreen() {
        const m = Hyprland.focusedMonitor
        return (m && Quickshell.screens.find(s => s.name === m.name)) || Quickshell.screens[0] || null
    }

    function show(s) {
        if (!s) return
        if (alive && screen !== s) {
            // inny ekran: najpierw zniszcz okno, a w następnym obiegu utwórz na nowym ekranie
            open = false
            alive = false
            Qt.callLater(() => { root.screen = s; root.alive = true; root.open = true })
            return
        }
        if (!alive) screen = s
        alive = true
        open = true
        reaper.stop()
    }
    function hide() {
        if (!open) return
        open = false
        reaper.restart()            // okno znika po animacji zamknięcia
    }
    // otwórz na danym ekranie; drugi raz na tym samym ekranie zamyka, na innym przenosi
    function toggle(onScreen) {
        const s = onScreen || focusedScreen()
        if (open && screen === s) hide()
        else show(s)
    }

    Timer {
        id: reaper
        interval: Theme.anim + 60
        onTriggered: if (!root.open) root.alive = false
    }

    // ekran zniknął (odłączony monitor): zamknij od razu, zanim okno zostałoby przeniesione na inny
    Connections {
        target: Quickshell
        function onScreensChanged() {
            if (root.screen && Quickshell.screens.indexOf(root.screen) < 0) {
                root.open = false
                root.alive = false
            }
        }
    }
}
