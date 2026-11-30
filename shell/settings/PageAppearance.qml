// Wygląd: tapeta (z shell/assets albo własny plik), mleczność szkła, kolor akcentu.
import Quickshell
import Quickshell.Io
import QtQuick
import Qt.labs.folderlistmodel
import ".."

SPage {
    id: page
    title: I18n.t("Wygląd", "Appearance")

    readonly property string assetsDir: decodeURIComponent(Qt.resolvedUrl("../assets").toString().replace("file://", ""))
    readonly property var accents: [
        { c: "#ff3b30", pl: "Czerwony", en: "Red" }, { c: "#ff9f0a", pl: "Pomarańczowy", en: "Orange" },
        { c: "#ffd60a", pl: "Żółty", en: "Yellow" }, { c: "#30d158", pl: "Zielony", en: "Green" },
        { c: "#0a84ff", pl: "Niebieski", en: "Blue" }, { c: "#bf5af2", pl: "Fioletowy", en: "Purple" },
        { c: "#ff375f", pl: "Różowy", en: "Pink" }, { c: "#8e8e93", pl: "Grafitowy", en: "Graphite" }
    ]
    function fileName(p) { return p ? p.split("/").pop() : I18n.t("wbudowana", "built-in") }

    FolderListModel {
        id: walls
        folder: Qt.resolvedUrl("../assets")
        nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp"]
        showDirs: false
    }
    // tapeta wybrana spoza assets: dokładamy ją jako dodatkowy kafelek
    readonly property bool customWall: Settings.wallpaper !== "" && !Settings.wallpaper.startsWith(assetsDir + "/")

    Process {
        id: picker
        command: ["zenity", "--file-selection", "--title=" + I18n.t("Wybierz tapetę", "Choose Wallpaper"),
                  "--file-filter=" + I18n.t("Obrazy", "Images") + " | *.jpg *.jpeg *.png *.webp"]
        stdout: StdioCollector {
            onStreamFinished: { const p = text.trim(); if (p) Settings.wallpaper = p }
        }
    }
    Process {
        id: hasZenity
        property bool ok: false
        command: ["sh", "-c", "command -v zenity"]
        running: true
        onExited: code => ok = code === 0
    }

    SGroup {
        title: I18n.t("Tapeta", "Wallpaper")
        note: I18n.t("Bieżąca: ", "Current: ") + page.fileName(Settings.wallpaper)

        Item {
            width: parent.width
            height: grid.height + 24
            Flow {
                id: grid
                x: 12; y: 12
                width: parent.width - 24
                spacing: 10
                Repeater {
                    model: walls
                    delegate: WallTile {
                        required property string filePath
                        required property url fileUrl
                        src: fileUrl
                        path: filePath
                        // pusta ścieżka w ustawieniach = wallpaper.jpg
                        selected: Settings.wallpaper === filePath || (Settings.wallpaper === "" && filePath.endsWith("/wallpaper.jpg"))
                        onPicked: Settings.wallpaper = filePath.endsWith("/wallpaper.jpg") ? "" : filePath
                    }
                }
                WallTile {
                    visible: page.customWall
                    src: page.customWall ? "file://" + Settings.wallpaper : ""
                    path: Settings.wallpaper
                    selected: true
                }
            }
        }
        SRow {
            label: I18n.t("Własny obraz", "Custom Image")
            sub: hasZenity.ok ? "" : I18n.t("Brak zenity: ustaw ścieżkę przez qs ipc … settings set wallpaper <plik>",
                                            "zenity not found: set a path with qs ipc … settings set wallpaper <file>")
            SButton {
                text: I18n.t("Wybierz plik…", "Choose File…")
                enabled: hasZenity.ok && !picker.running
                onClicked: picker.running = true
            }
        }
    }

    SGroup {
        title: I18n.t("Szkło", "Glass")
        note: I18n.t("Dotyczy paneli MacLand: paska, docka, popupów i tego okna.",
                     "Applies to MacLand panels: menu bar, Dock, popovers and this window.")
        SRow {
            label: I18n.t("Mleczność", "Frosting")
            Row {
                spacing: 10
                SText { text: I18n.t("Przejrzyste", "Clear"); dim: true; anchors.verticalCenter: parent.verticalCenter }
                SSlider {
                    width: 200
                    anchors.verticalCenter: parent.verticalCenter
                    value: Settings.glassTint
                    step: 0.05
                    onMoved: v => Settings.glassTint = v
                }
                SText { text: I18n.t("Mleczne", "Frosted"); dim: true; anchors.verticalCenter: parent.verticalCenter }
                SText { width: 34; mono: true; horizontalAlignment: Text.AlignRight; text: Math.round(Settings.glassTint * 100) + "%"; anchors.verticalCenter: parent.verticalCenter }
            }
        }
    }

    SGroup {
        title: I18n.t("Akcent", "Accent")
        note: I18n.t("Kropka przy logo, przełączniki, zaznaczenie.", "Logo dot, switches, selection.")
        SRow {
            label: page.accentName(Settings.accent)
            Row {
                spacing: 8
                Repeater {
                    model: page.accents
                    Rectangle {
                        required property var modelData
                        readonly property bool on: Settings.accent.toLowerCase() === modelData.c
                        width: 22; height: 22; radius: 11
                        color: modelData.c
                        border.width: on ? 2 : 1
                        border.color: on ? Theme.text : Qt.rgba(0, 0, 0, 0.3)
                        Rectangle {
                            visible: parent.on
                            anchors.centerIn: parent
                            width: 6; height: 6; radius: 3
                            color: Theme.text
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Settings.accent = modelData.c
                        }
                    }
                }
            }
        }
    }
    function accentName(c) {
        const a = accents.find(x => x.c === c.toLowerCase())
        return a ? I18n.t(a.pl, a.en) : c
    }

    component WallTile: Rectangle {
        id: tile
        property url src
        property string path
        property bool selected: false
        signal picked()
        width: 128; height: 72
        radius: Theme.radiusSmall
        color: Qt.rgba(0, 0, 0, 0.3)
        border.width: selected ? 2 : 1
        border.color: selected ? Settings.accent : (tm.containsMouse ? Theme.glassHighlight : Theme.glassStroke)
        Image {
            anchors.fill: parent
            anchors.margins: tile.selected ? 3 : 1
            source: tile.src
            sourceSize: Qt.size(256, 144)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }
        Rectangle {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: tile.selected ? 3 : 1 }
            height: 18
            color: Qt.rgba(0, 0, 0, 0.5)
            SText { anchors.fill: parent; anchors.leftMargin: 6; verticalAlignment: Text.AlignVCenter; text: page.fileName(tile.path); dim: true }
        }
        MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: tile.picked() }
    }
}
