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
}
