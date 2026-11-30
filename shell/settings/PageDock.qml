// Dock: rozmiar ikon, powiększanie, przypięte aplikacje (kolejność, usuwanie, dodawanie z listy DesktopEntry).
import Quickshell
import QtQuick
import ".."

SPage {
    id: page
    title: "Dock"

    // lista apek wczytuje się asynchronicznie; odwołanie do apps odświeża nazwy i ikony, gdy się pojawi
    readonly property var apps: DesktopEntries.applications.values
    function entry(id) { return apps.length >= 0 ? (DesktopEntries.byId(id) || DesktopEntries.heuristicLookup(id)) : null }
    function iconOf(id) { const e = entry(id); return Quickshell.iconPath(e ? e.icon : id, "application-x-executable") }
    function nameOf(id) { const e = entry(id); return e ? e.name : id }
    function move(i, d) {
        const l = Settings.dockPinned.slice()
        const j = i + d
        if (j < 0 || j >= l.length) return
        const t = l[i]; l[i] = l[j]; l[j] = t
        Settings.dockPinned = l
    }
    function removeAt(i) { const l = Settings.dockPinned.slice(); l.splice(i, 1); Settings.dockPinned = l }
    function add(id) { if (Settings.dockPinned.indexOf(id) < 0) Settings.dockPinned = Settings.dockPinned.concat([id]) }

    SGroup {
        title: I18n.t("Rozmiar i powiększanie", "Size and magnification")
        // podgląd: przypięte ikony w wybranym rozmiarze, środkowa powiększona
        Item {
            width: parent.width
            height: Settings.dockIconSize * (Settings.dockMagnify ? Settings.dockMagnifyScale : 1) + 28
            Behavior on height { NumberAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }
            clip: true
            Rectangle {
                id: bar
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 10 }
                width: icons.width + 16
                height: Settings.dockIconSize + 12
                radius: Theme.radius
                color: Theme.glassFill
                border.width: 1
                border.color: Theme.glassStroke
            }
            Row {
                id: icons
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 16 }
                spacing: 6
                Repeater {
                    model: Settings.dockPinned.slice(0, 7)
                    Image {
                        required property string modelData
                        required property int index
                        readonly property real k: Settings.dockMagnify && index === Math.floor(Math.min(7, Settings.dockPinned.length) / 2) ? Settings.dockMagnifyScale
                                                : Settings.dockMagnify && Math.abs(index - Math.floor(Math.min(7, Settings.dockPinned.length) / 2)) === 1 ? 1 + (Settings.dockMagnifyScale - 1) * 0.4 : 1
                        anchors.bottom: parent.bottom
                        width: Settings.dockIconSize * k
                        height: width
                        source: page.iconOf(modelData)
                        sourceSize: Qt.size(128, 128)
                        Behavior on width { NumberAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }
                    }
                }
            }
        }
        SRow {
            label: I18n.t("Rozmiar ikon", "Icon size")
            Row {
                spacing: 10
                SSlider {
                    width: 200
                    anchors.verticalCenter: parent.verticalCenter
                    from: 36; to: 72; step: 2
                    value: Settings.dockIconSize
                    onMoved: v => Settings.dockIconSize = v
                }
                SText { width: 40; mono: true; horizontalAlignment: Text.AlignRight; text: Settings.dockIconSize + " px"; anchors.verticalCenter: parent.verticalCenter }
            }
        }
        SRow {
            label: I18n.t("Powiększanie pod kursorem", "Magnification")
            SToggle { checked: Settings.dockMagnify; onToggled: v => Settings.dockMagnify = v }
        }
        SRow {
            label: I18n.t("Siła powiększenia", "Magnification amount")
            enabled: Settings.dockMagnify
            Row {
                spacing: 10
                SSlider {
                    width: 200
                    anchors.verticalCenter: parent.verticalCenter
                    from: 1.2; to: 2.0; step: 0.1
                    value: Settings.dockMagnifyScale
                    onMoved: v => Settings.dockMagnifyScale = Math.round(v * 10) / 10
                }
                SText { width: 40; mono: true; horizontalAlignment: Text.AlignRight; text: "×" + Settings.dockMagnifyScale.toFixed(1); anchors.verticalCenter: parent.verticalCenter }
            }
        }
    }

    SGroup {
        title: I18n.t("Przypięte aplikacje", "Pinned apps")
        note: Settings.dockPinned.length === 0 ? I18n.t("Nic nie jest przypięte: dock pokaże tylko uruchomione aplikacje i kosz.",
                                                      "Nothing pinned: the Dock shows only running apps and Trash.")
                                              : I18n.t("Kolejność jak w docku, od lewej.", "Same order as in the Dock, left to right.")
        Repeater {
            model: Settings.dockPinned
            SRow {
                required property string modelData
                required property int index
                label: page.nameOf(modelData)
                sub: page.entry(modelData) ? modelData : I18n.t(modelData + " — nie ma w systemie, dock pominie", modelData + " — not installed, Dock will skip it")
                Row {
                    spacing: 4
                    SButton { icon: "up"; enabled: index > 0; onClicked: page.move(index, -1); implicitWidth: 26 }
                    SButton { icon: "down"; enabled: index < Settings.dockPinned.length - 1; onClicked: page.move(index, 1); implicitWidth: 26 }
                    SButton { icon: "minus"; onClicked: page.removeAt(index); implicitWidth: 26 }
                }
            }
        }
        SRow {
            label: I18n.t("Dodaj aplikację", "Add app")
            SButton { icon: "plus"; text: I18n.t("Dodaj…", "Add…"); onClicked: { adder.visible = !adder.visible; if (adder.visible) filter.focusInput() } }
        }
    }

    // lista aplikacji do przypięcia
    SGroup {
        id: adder
        visible: false
        title: I18n.t("Aplikacje", "Applications")
        SRow {
            label: ""
            SField { id: filter; width: 260; searchIcon: true; placeholder: I18n.t("Szukaj aplikacji", "Search apps") }
        }
        Repeater {
            model: {
                const q = filter.text.toLowerCase()
                return page.apps
                    .filter(e => !e.noDisplay && Settings.dockPinned.indexOf(e.id) < 0 && (!q || e.name.toLowerCase().includes(q) || e.id.toLowerCase().includes(q)))
                    .sort((a, b) => a.name.localeCompare(b.name))
                    .slice(0, 30)
            }
            SRow {
                required property var modelData
                label: modelData.name
                sub: modelData.id
                Row {
                    spacing: 10
                    Image { width: 24; height: 24; sourceSize: Qt.size(48, 48); source: Quickshell.iconPath(modelData.icon, "application-x-executable"); anchors.verticalCenter: parent.verticalCenter }
                    SButton { icon: "plus"; implicitWidth: 26; onClicked: page.add(modelData.id) }
                }
            }
        }
    }
}
