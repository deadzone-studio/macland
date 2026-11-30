pragma Singleton
// Stan jedynego Spotlight w shellu (okno w shell.qml): czy otwarty i na którym ekranie.
// Lupa w pasku otwiera go na ekranie swojego paska, IPC i skrót na ekranie z fokusem (kursorem).
import Quickshell
import Quickshell.Hyprland
import QtQuick

Singleton {
    id: root
    property bool open: false
    property var screen: null

    function focusedScreen() {
        const m = Hyprland.focusedMonitor
        return (m && Quickshell.screens.find(s => s.name === m.name)) || Quickshell.screens[0] || null
    }
    // otwórz na danym ekranie; drugi raz na tym samym ekranie zamyka, na innym przenosi
    function toggle(onScreen) {
        const s = onScreen || focusedScreen()
        if (open && screen === s) { open = false; return }
        screen = s
        open = true
    }
}
