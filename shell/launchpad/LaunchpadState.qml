pragma Singleton
// Czy Launchpad jest otwarty. Przełączają go: ikona w docku, IPC `launchpad`, Esc/klik w tło w samym Launchpadzie.
import Quickshell
import QtQuick

Singleton {
    property bool open: false
    function toggle() { open = !open }
}
