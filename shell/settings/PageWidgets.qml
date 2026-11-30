// Widgety na pulpicie: widoczność i wejście w tryb edycji (IPC „widgets” tej samej instancji quickshella).
import Quickshell
import Quickshell.Io
import QtQuick
import ".."

SPage {
    id: page
    title: I18n.t("Widgety", "Widgets")

    // $PPID procesu sh to quickshell, który go uruchomił: trafiamy w tę instancję, nie w inny lab
    Process {
        id: edit
        command: ["sh", "-c", "qs ipc --pid $PPID call widgets edit true"]
        stderr: StdioCollector { onStreamFinished: page.err = text.trim() }
        onStarted: page.err = ""
    }
    property string err: ""

    Process {
        id: folderPicker
        command: ["zenity", "--file-selection", "--directory", "--title=" + I18n.t("Folder ze zdjęciami", "Photos Folder")]
        stdout: StdioCollector { onStreamFinished: { const p = text.trim(); if (p) Settings.photoFolder = p } }
    }

    SGroup {
        title: I18n.t("Pulpit", "Desktop")
        note: I18n.t("Układ widgetów zapisuje się w ~/.config/macland/widgets.json.",
                     "Widget layout is saved in ~/.config/macland/widgets.json.")
        SRow {
            label: I18n.t("Pokazuj widgety na pulpicie", "Show widgets on desktop")
            SToggle { checked: Settings.widgetsVisible; onToggled: v => Settings.widgetsVisible = v }
        }
        SRow {
            label: I18n.t("Dodawanie, usuwanie i układ", "Add, remove and arrange")
            sub: page.err !== "" ? I18n.t("Tryb edycji niedostępny w tej instancji.", "Edit mode is not available in this instance.") : ""
            SButton {
                text: I18n.t("Edytuj widgety…", "Edit Widgets…")
                enabled: Settings.widgetsVisible && !edit.running
                onClicked: edit.running = true
            }
        }
    }

    SGroup {
        title: I18n.t("Zdjęcia", "Photos")
        note: I18n.t("Pusty = $MACLAND_PHOTOS, potem ~/Obrazy albo ~/Pictures.", "Empty = $MACLAND_PHOTOS, then ~/Obrazy or ~/Pictures.")
        SRow {
            label: I18n.t("Folder widgetu Zdjęcia", "Photos widget folder")
            sub: Settings.photoFolder ? Settings.photoFolder.replace(Quickshell.env("HOME"), "~") : I18n.t("domyślny", "default")
            Row {
                spacing: 6
                SButton { visible: Settings.photoFolder !== ""; text: I18n.t("Domyślny", "Default"); onClicked: Settings.photoFolder = "" }
                SButton { text: I18n.t("Wybierz folder…", "Choose Folder…"); enabled: !folderPicker.running; onClicked: folderPicker.running = true }
            }
        }
    }
}
