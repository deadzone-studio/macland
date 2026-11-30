// Spotlight jak w macOS. Jeden na cały shell (shell.qml). Okno (spotlight/SpotlightWindow) powstaje przy otwarciu
// na ekranie z SpotlightState.screen i znika po zamknięciu: lupa w pasku = ekran tego paska,
// IPC/skrót (`tools/lab-ipc.sh spotlight toggle`) = ekran z fokusem.
import Quickshell
import Quickshell.Io
import QtQuick
import "spotlight"

Scope {
    id: root

    LazyLoader {
        id: loader
        active: SpotlightState.alive
        SpotlightWindow { screen: SpotlightState.screen }
    }
    readonly property var win: loader.item

    // sterowanie i testy: tools/lab-ipc.sh spotlight toggle | search <tekst> | key down|up|tab|enter|esc | state
    IpcHandler {
        target: "spotlight"
        function toggle(): bool { SpotlightState.toggle(null); return SpotlightState.open }
        function search(text: string): void {
            if (!SpotlightState.open) SpotlightState.show(SpotlightState.focusedScreen())
            Qt.callLater(() => { if (root.win) root.win.setQuery(text) })
        }
        function key(k: string): void {
            const w = root.win
            if (!w) return
            const n = w.engine_.results.length
            if (k === "down" && n) w.current = (w.current + 1) % n
            else if (k === "up" && n) w.current = (w.current - 1 + n) % n
            else if (k === "tab") w.groupJump(1)
            else if (k === "enter") w.engine_.activate(w.current)
            else if (k === "esc") w.close()
        }
        function state(): string {
            const w = root.win
            return JSON.stringify({ open: SpotlightState.open, alive: SpotlightState.alive,
                                    screen: SpotlightState.screen ? SpotlightState.screen.name : "",
                                    query: w ? w.query : "", current: w ? w.current : 0,
                                    files: w ? w.engine_.searchingFiles : false,
                                    results: w ? w.engine_.results.map(r => r.group + ": " + r.title) : [] })
        }
    }
}
