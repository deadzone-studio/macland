pragma Singleton
// Czy Launchpad jest otwarty. Przełączają go: ikona w docku, IPC `launchpad`, Esc/klik w tło w samym Launchpadzie.
import Quickshell
import Quickshell.Hyprland
import QtQuick

Singleton {
    property bool open: false
    // ekran, na którym się otwiera: ten z fokusem w chwili otwarcia (jak macOS); zapamiętany, żeby nie skakał
    property string screenName: ""
    function toggle() {
        if (!open) screenName = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "";
        open = !open;
    }
}
