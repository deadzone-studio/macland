// Skróty klawiszowe MacLand: lista akcji, klik w skrót = nagrywanie następnej kombinacji.
// Esc anuluje, Backspace wyłącza skrót. Zapis do keybinds.lua + hyprctl reload robi Settings.
import Quickshell
import QtQuick
import ".."

SPage {
    id: page
    title: I18n.t("Skróty klawiszowe", "Keyboard Shortcuts")

    readonly property var names: ({
        spotlight: [I18n.t("Wyszukiwanie (Spotlight)", "Spotlight Search"), I18n.t("Szukaj aplikacji i plików", "Find apps and files")],
        launchpad: ["Launchpad", I18n.t("Wszystkie aplikacje", "All applications")],
        settings: [I18n.t("Ustawienia", "Settings"), I18n.t("To okno", "This window")],
        notifications: [I18n.t("Centrum powiadomień", "Notification Center"), ""],
        widgets: [I18n.t("Edycja widgetów", "Edit Widgets"), ""],
        terminal: [I18n.t("Terminal", "Terminal"), "kitty"],
        close: [I18n.t("Zamknij okno", "Close Window"), ""],
        fullscreen: [I18n.t("Pełny ekran", "Full Screen"), ""],
        float: [I18n.t("Okno pływające", "Floating Window"), ""],
        restart: [I18n.t("Uruchom ponownie MacLand", "Restart MacLand"), I18n.t("Przeładowuje pasek, dock i widgety", "Reloads menu bar, Dock and widgets")]
    })

    property string recording: ""        // akcja, której skrót nagrywamy
    property string pending: ""          // nagrane klawisze czekające na decyzję przy konflikcie
    property string pendingFor: ""
    readonly property string conflictWith: pending ? Settings.shortcutConflict(pendingFor, pending) : ""

    // Qt.Key -> nazwa klawisza w Hyprlandzie (xkb)
    readonly property var keyNames: {
        const m = {}
        m[Qt.Key_Space] = "SPACE"; m[Qt.Key_Return] = "RETURN"; m[Qt.Key_Enter] = "RETURN"; m[Qt.Key_Tab] = "TAB"
        m[Qt.Key_Comma] = "COMMA"; m[Qt.Key_Period] = "PERIOD"; m[Qt.Key_Slash] = "SLASH"; m[Qt.Key_Minus] = "MINUS"
        m[Qt.Key_Equal] = "EQUAL"; m[Qt.Key_Semicolon] = "SEMICOLON"; m[Qt.Key_Apostrophe] = "APOSTROPHE"
        m[Qt.Key_BracketLeft] = "BRACKETLEFT"; m[Qt.Key_BracketRight] = "BRACKETRIGHT"; m[Qt.Key_Backslash] = "BACKSLASH"
        m[Qt.Key_QuoteLeft] = "GRAVE"; m[Qt.Key_Left] = "LEFT"; m[Qt.Key_Right] = "RIGHT"; m[Qt.Key_Up] = "UP"; m[Qt.Key_Down] = "DOWN"
        m[Qt.Key_Home] = "HOME"; m[Qt.Key_End] = "END"; m[Qt.Key_PageUp] = "PRIOR"; m[Qt.Key_PageDown] = "NEXT"
        m[Qt.Key_Delete] = "DELETE"; m[Qt.Key_Insert] = "INSERT"; m[Qt.Key_Print] = "PRINT"
        // cyfry z Shiftem przychodzą jako znaki
        const shifted = [Qt.Key_ParenRight, Qt.Key_Exclam, Qt.Key_At, Qt.Key_NumberSign, Qt.Key_Dollar, Qt.Key_Percent,
                         Qt.Key_AsciiCircum, Qt.Key_Ampersand, Qt.Key_Asterisk, Qt.Key_ParenLeft]
        for (let i = 0; i < 10; i++) { m[Qt.Key_0 + i] = String(i); m[shifted[i]] = String(i) }
        for (let i = 0; i < 26; i++) m[Qt.Key_A + i] = String.fromCharCode(65 + i)
        for (let i = 1; i <= 12; i++) m[Qt.Key_F1 + i - 1] = "F" + i
        return m
    }
    // wygląd jak w macOS: osobne klawisze, czytelne nazwy
    readonly property var labels: ({ SUPER: "Super", CTRL: "Ctrl", ALT: "Alt", SHIFT: "Shift", SPACE: I18n.t("Spacja", "Space"),
        RETURN: "Enter", TAB: "Tab", COMMA: ",", PERIOD: ".", SLASH: "/", MINUS: "-", EQUAL: "=", SEMICOLON: ";",
        APOSTROPHE: "'", BRACKETLEFT: "[", BRACKETRIGHT: "]", BACKSLASH: "\\", GRAVE: "`", LEFT: "←", RIGHT: "→",
        UP: "↑", DOWN: "↓", PRIOR: "PgUp", NEXT: "PgDn", DELETE: "Del", INSERT: "Ins", PRINT: "PrtSc" })
    function caps(keys) { return keys ? keys.split(" + ").map(k => labels[k] || k) : [] }
    function nameOf(a) { return names[a] ? names[a][0] : a }

    function startRecording(a) { pending = ""; recording = a; catcher.forceActiveFocus() }
    function stopRecording() { recording = "" }

    // Hyprland zjada kombinacje, które ma przypisane (np. Alt+Q), więc okno by ich nie zobaczyło. Na czas nagrywania
    // przełączamy go na pustą submapę (definiowaną w locie; Esc w niej wraca do zwykłej, gdyby shell padł).
    onRecordingChanged: {
        hint = false
        if (recording) Quickshell.execDetached(["sh", "-c",
            "hyprctl dispatch '(function() hl.define_submap(\"macland_record\", function() hl.bind(\"ESCAPE\", hl.dsp.submap(\"reset\"), { non_consuming = true }) end) end)' >/dev/null"
            + " && hyprctl dispatch 'hl.dsp.submap(\"macland_record\")' >/dev/null"])
        else Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.submap(\"reset\")"])
    }
    Component.onDestruction: if (recording) Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.submap(\"reset\")"])
    function commit(action, keys) {
        if (Settings.shortcutConflict(action, keys)) { pending = keys; pendingFor = action; return }
        Settings.setShortcut(action, keys)
    }

    // łapie klawisze w trybie nagrywania
    Item {
        id: catcher
        width: 0; height: 0
        Keys.onPressed: e => {
            if (!page.recording) return
            e.accepted = true
            if (e.key === Qt.Key_Escape) { page.stopRecording(); return }
            const a = page.recording
            if (e.key === Qt.Key_Backspace && !(e.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))) {
                page.stopRecording(); Settings.setShortcut(a, ""); return
            }
            const k = page.keyNames[e.key]
            if (!k) return                                // sam modyfikator albo nieznany klawisz: czekamy dalej
            const mods = []
            if (e.modifiers & Qt.MetaModifier) mods.push("SUPER")
            if (e.modifiers & Qt.ControlModifier) mods.push("CTRL")
            if (e.modifiers & Qt.AltModifier) mods.push("ALT")
            if (e.modifiers & Qt.ShiftModifier) mods.push("SHIFT")
            if (mods.length === 0 && !/^F\d+$/.test(k)) { page.hint = true; return }   // bez modyfikatora tylko F1–F12
            page.hint = false
            page.stopRecording()
            page.commit(a, mods.concat([k]).join(" + "))
        }
        onActiveFocusChanged: if (!activeFocus) page.recording = ""
    }
    property bool hint: false

    // konflikt: te klawisze ma już inna akcja
    SGroup {
        visible: page.conflictWith !== ""
        title: I18n.t("Konflikt", "Conflict")
        SRow {
            label: I18n.t("„" + page.caps(page.pending).join(" + ") + "” ma już „" + page.nameOf(page.conflictWith) + "”.",
                          "“" + page.caps(page.pending).join(" + ") + "” is already used by “" + page.nameOf(page.conflictWith) + "”.")
            sub: I18n.t("Zamiana: „" + page.nameOf(page.conflictWith) + "” dostanie obecny skrót „" + page.nameOf(page.pendingFor) + "”.",
                        "Swap: “" + page.nameOf(page.conflictWith) + "” gets the current shortcut of “" + page.nameOf(page.pendingFor) + "”.")
            Row {
                spacing: 6
                SButton { text: I18n.t("Anuluj", "Cancel"); onClicked: page.pending = "" }
                SButton { text: I18n.t("Zamień", "Swap"); primary: true; onClicked: { Settings.swapShortcut(page.pendingFor, page.pending); page.pending = "" } }
            }
        }
    }

    SGroup {
        title: I18n.t("Skróty MacLand", "MacLand shortcuts")
        note: page.recording !== ""
              ? (page.hint ? I18n.t("Dodaj modyfikator (Super, Ctrl, Alt, Shift). Bez niego działa tylko F1–F12.", "Add a modifier (Super, Ctrl, Alt, Shift). Only F1–F12 work without one.")
                           : I18n.t("Naciśnij nową kombinację. Esc anuluje, Backspace wyłącza skrót.", "Press the new shortcut. Esc cancels, Backspace turns it off."))
              : I18n.t("Kliknij skrót, żeby go zmienić. Domyślny modyfikator: ", "Click a shortcut to change it. Default modifier: ") + page.labels[Settings.shortcutMod]

        Repeater {
            model: Settings.shortcutActions
            SRow {
                id: row
                required property string modelData
                readonly property string keys: Settings.shortcut(modelData)
                readonly property bool changed: Settings.shortcutOverrides[modelData] !== undefined
                label: page.nameOf(modelData)
                sub: page.names[modelData] ? page.names[modelData][1] : ""
                Row {
                    spacing: 8
                    SButton {
                        visible: row.changed && page.recording !== row.modelData
                        anchors.verticalCenter: parent.verticalCenter
                        text: I18n.t("Domyślny", "Default")
                        onClicked: Settings.setShortcut(row.modelData, "default")
                    }
                    // pole skrótu: klawisze albo stan nagrywania
                    Rectangle {
                        readonly property bool rec: page.recording === row.modelData
                        activeFocusOnTab: true
                        Keys.onReturnPressed: page.startRecording(row.modelData)
                        Keys.onSpacePressed: page.startRecording(row.modelData)
                        width: Math.max(150, capsRow.implicitWidth + 16)
                        height: 28
                        radius: Theme.radiusSmall
                        color: rec ? Qt.rgba(1, 1, 1, 0.10) : (m.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(0, 0, 0, 0.2))
                        border.width: 1
                        border.color: rec ? Settings.accent : (activeFocus ? Theme.glassHighlight : Theme.glassStroke)
                        Row {
                            id: capsRow
                            anchors.centerIn: parent
                            spacing: 4
                            visible: !parent.rec
                            SText { visible: row.keys === ""; text: I18n.t("wyłączony", "off"); dim: true; anchors.verticalCenter: parent.verticalCenter }
                            Repeater {
                                model: page.caps(row.keys)
                                Rectangle {
                                    required property string modelData
                                    width: Math.max(22, t.implicitWidth + 10)
                                    height: 20
                                    radius: 5
                                    color: Theme.glassFillStrong
                                    border.width: 1
                                    border.color: Theme.glassStroke
                                    SText { id: t; anchors.centerIn: parent; text: modelData; mono: true }
                                }
                            }
                        }
                        SText {
                            visible: parent.rec
                            anchors.centerIn: parent
                            text: I18n.t("Naciśnij skrót…", "Type shortcut…")
                            dim: true
                        }
                        MouseArea {
                            id: m
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: parent.rec ? page.stopRecording() : page.startRecording(row.modelData)
                        }
                    }
                }
            }
        }
    }

    SGroup {
        note: Settings.shortcutError !== "" ? Settings.shortcutError
              : I18n.t("Zapis: ", "Saved to: ") + Settings.keybindsPath.replace(Quickshell.env("HOME"), "~") + I18n.t(", potem Hyprland przeładowuje skróty.", ", then Hyprland reloads its bindings.")
        SRow {
            label: I18n.t("Przywróć wszystkie domyślne", "Restore all defaults")
            SButton {
                text: I18n.t("Przywróć domyślne", "Restore Defaults")
                enabled: Object.keys(Settings.shortcutOverrides).length > 0
                onClicked: Settings.resetShortcuts()
            }
        }
    }
}
