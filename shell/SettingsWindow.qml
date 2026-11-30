// Okno „Ustawienia” MacLand (jak Ustawienia systemowe w macOS): sekcje po lewej, treść po prawej.
// Otwieranie: qs ipc ... call settings open [appearance|bar|dock|widgets|shortcuts|weather|language|about]
import Quickshell
import Quickshell.Io
import QtQuick
import "settings"

Scope {
    id: root
    property bool open: false
    property string section: "appearance"

    readonly property var sections: [
        { id: "appearance", icon: "appearance", pl: "Wygląd", en: "Appearance" },
        { id: "bar", icon: "bar", pl: "Pasek menu", en: "Menu Bar" },
        { id: "dock", icon: "dock", pl: "Dock", en: "Dock" },
        { id: "widgets", icon: "widgets", pl: "Widgety", en: "Widgets" },
        { id: "weather", icon: "weather", pl: "Pogoda", en: "Weather" },
        { id: "shortcuts", icon: "keyboard", pl: "Skróty", en: "Keyboard Shortcuts" },
        { id: "language", icon: "language", pl: "Język i region", en: "Language & Region" },
        { id: "about", icon: "about", pl: "O tym komputerze", en: "About" }
    ]
    readonly property var pages: ({
        appearance: "settings/PageAppearance.qml", bar: "settings/PageBar.qml", dock: "settings/PageDock.qml",
        widgets: "settings/PageWidgets.qml", shortcuts: "settings/PageShortcuts.qml", weather: "settings/PageWeather.qml", language: "settings/PageLanguage.qml",
        about: "settings/PageAbout.qml"
    })

    IpcHandler {
        target: "settings"
        function open(section: string): string {
            if (section && root.pages[section]) root.section = section
            root.open = true
            return root.section
        }
        function close(): void { root.open = false }
        function toggle(): bool { root.open = !root.open; return root.open }
        function set(key: string, value: string): string {
            return Settings.set(key, value) ? JSON.stringify(Settings.get(key)) : "unknown key or bad value: " + key
        }
        // skróty: klawisze "ALT + K", "" = wyłącz, "default" = domyślny
        function shortcut(action: string, keys: string): string {
            const k = keys === "" || keys === "default" ? keys : Settings.normalizeKeys(keys)
            const other = k ? Settings.shortcutConflict(action, k) : ""
            if (other) return "conflict: " + k + " is used by " + other
            return Settings.setShortcut(action, keys) ? Settings.shortcut(action) : "unknown action or bad keys: " + action
        }
        function resetShortcuts(): string { Settings.resetShortcuts(); return JSON.stringify(Settings.allShortcuts()) }
        function shortcuts(): string { return JSON.stringify(Settings.allShortcuts()) }
        function get(key: string): string {
            if (!key) {
                const o = {}
                for (const k of Settings.keys.concat(Settings.readOnlyKeys)) o[k] = Settings.get(k)
                return JSON.stringify(o)
            }
            const v = Settings.get(key)
            return v === undefined ? "unknown key: " + key : JSON.stringify(v)
        }
    }

    LazyLoader {
        active: root.open
        FloatingWindow {
            id: win
            title: I18n.t("Ustawienia", "Settings")
            // stały rozmiar: Hyprland traktuje takie okno jak dialog i robi je pływającym
            implicitWidth: 780
            implicitHeight: 540
            minimumSize: Qt.size(780, 540)
            maximumSize: Qt.size(780, 540)
            color: "transparent"
            visible: true
            onVisibleChanged: if (!visible) root.open = false

            // tło okna: szkło (blur robi Hyprland), mleczność z ustawień
            Rectangle {
                anchors.fill: parent
                color: Qt.rgba(0.11, 0.11, 0.13, 0.50 + 0.42 * Settings.glassTint)
                border.width: 1
                border.color: Theme.glassStroke
            }

            Item {
                anchors.fill: parent
                focus: true
                Keys.onEscapePressed: root.open = false
                Keys.onPressed: e => {
                    // Ctrl+Tab / Ctrl+Shift+Tab, Ctrl+W
                    const i = root.sections.findIndex(s => s.id === root.section)
                    if (e.modifiers & Qt.ControlModifier && e.key === Qt.Key_W) { root.open = false; e.accepted = true }
                    else if (e.modifiers & Qt.ControlModifier && (e.key === Qt.Key_Tab || e.key === Qt.Key_Backtab)) {
                        const d = (e.key === Qt.Key_Backtab || e.modifiers & Qt.ShiftModifier) ? -1 : 1
                        root.section = root.sections[(i + d + root.sections.length) % root.sections.length].id
                        e.accepted = true
                    }
                }

                // pasek boczny
                Rectangle {
                    id: side
                    width: 210
                    anchors { top: parent.top; bottom: parent.bottom; left: parent.left }
                    color: Qt.rgba(0, 0, 0, 0.16)
                    Rectangle { anchors { top: parent.top; bottom: parent.bottom; right: parent.right } width: 1; color: Theme.glassStroke }

                    // użytkownik na górze, jak konto Apple w macOS
                    Row {
                        id: who
                        x: 14; y: 16
                        spacing: 10
                        Rectangle {
                            width: 32; height: 32; radius: 16
                            color: Theme.glassFillStrong
                            border.width: 1
                            border.color: Theme.glassStroke
                            SText { anchors.centerIn: parent; text: (Quickshell.env("USER") || "?").charAt(0).toUpperCase(); font.weight: Font.DemiBold }
                        }
                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            SText { text: Quickshell.env("USER") || ""; font.weight: Font.DemiBold; width: 140 }
                            SText { text: "MacLand"; dim: true }
                        }
                    }

                    Column {
                        anchors { top: who.bottom; topMargin: 18; left: parent.left; right: parent.right; leftMargin: 8; rightMargin: 9 }
                        spacing: 2
                        Repeater {
                            model: root.sections
                            Rectangle {
                                required property var modelData
                                required property int index
                                readonly property bool on: root.section === modelData.id
                                width: parent.width
                                height: 30
                                radius: Theme.radiusSmall
                                color: on ? Theme.glassFillStrong : (m.containsMouse ? Qt.rgba(1, 1, 1, 0.06) : "transparent")
                                Row {
                                    anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
                                    spacing: 10
                                    SIcon { name: modelData.icon; size: 16; anchors.verticalCenter: parent.verticalCenter; opacity: parent.parent.on ? 1 : 0.8 }
                                    SText { text: I18n.t(modelData.pl, modelData.en); font.weight: parent.parent.on ? Font.DemiBold : Font.Normal; anchors.verticalCenter: parent.verticalCenter }
                                }
                                Rectangle {
                                    visible: parent.on
                                    anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                                    width: 3; height: 14; radius: 1.5
                                    color: Settings.accent
                                }
                                MouseArea {
                                    id: m
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.section = modelData.id
                                }
                            }
                        }
                    }

                    SText {
                        anchors { left: parent.left; bottom: parent.bottom; margins: 14 }
                        text: "Ctrl+Tab · Esc"
                        mono: true
                        dim: true
                    }
                }

                // treść sekcji
                Loader {
                    id: content
                    anchors { top: parent.top; bottom: parent.bottom; left: side.right; right: parent.right }
                    source: root.pages[root.section] || root.pages.appearance
                    opacity: status === Loader.Ready ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }
                }
            }
        }
    }
}
