pragma Singleton
// Stan Launchpada. Przełączają go: ikona w docku, IPC `launchpad`, Esc/klik w tło w samym Launchpadzie.
// `alive` = okno istnieje (otwarte albo w trakcie zamykania), `screen` = ekran ustalony raz przy otwarciu.
// Ekran żywego okna nigdy się nie zmienia (setScreen wywracał quickshella): inny ekran = najpierw usuń okno.
import Quickshell
import Quickshell.Hyprland
import QtQuick
import ".."

Singleton {
    id: root
    property bool open: false
    property bool alive: false
    property var screen: null

    // ekran z fokusem w chwili otwarcia (jak macOS), inaczej główny
    function focusedScreen() {
        const name = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "";
        return Quickshell.screens.find(s => s.name === name) || Screens.main || Quickshell.screens[0] || null;
    }
    function show() {
        const s = focusedScreen();
        if (!s) return;
        if (screen !== null && screen !== s) {
            // inny ekran niż ostatnio: najpierw usuń stare okno (mogło się jeszcze zamykać albo czekać na usunięcie),
            // ekran zmień dopiero, gdy go nie ma
            alive = false;
            pending.target = s;
            pending.restart();
            return;
        }
        screen = s;
        alive = true;
        open = true;
    }
    Timer {
        id: pending
        property var target: null
        interval: 30
        onTriggered: { if (Quickshell.screens.indexOf(target) < 0) return; root.screen = target; root.alive = true; root.open = true }
    }
    function hide() { open = false }                // okno po animacji woła finished()
    function finished() { if (!open) alive = false }
    // otwieranie na innym ekranie czeka chwilę (pending): drugi toggle w tym czasie je anuluje
    readonly property bool opening: pending.running
    function toggle() { if (pending.running) { pending.stop(); return } open ? hide() : show() }

    // ekran, na którym jest okno, zniknął: zamknij od razu (nie przenosimy okna na inny ekran)
    Connections {
        target: Quickshell
        function onScreensChanged() {
            if (root.alive && Quickshell.screens.indexOf(root.screen) < 0) { root.open = false; root.alive = false }
        }
    }
}
