//@ pragma IconTheme Papirus-Dark
// Punkt wejścia Quickshella. Quickshell sam przeładowuje się po zapisie pliku.
import Quickshell
import Quickshell.Io
import QtQuick

ShellRoot {
    Wallpaper {}
    Bar {}
    Dock {}
    Desktop {}
    Launchpad {}
    Notifications {}
    SettingsWindow {}
    Spotlight {}

    // bez dymka „Config reloaded” przy każdym zapisie pliku
    Connections {
        target: Quickshell
        function onReloadCompleted() { Quickshell.inhibitReloadPopup() }
    }

    IpcHandler {
        target: "macland"
        function lang(l: string): string { I18n.lang = (l === "en" ? "en" : "pl"); return I18n.lang }
    }
}
