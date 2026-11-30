// Centrum powiadomień: szklany panel z prawej pod paskiem. Grupy po apkach, „Wyczyść”, Nie przeszkadzać.
// Otwiera: klik w datę w pasku → IPC `notifications center` (albo NotifStore.centerOpen = true).
// Zamyka: klik poza panelem, Esc, ponowny klik w datę.
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import QtQuick
import ".."

PanelWindow {
    id: win
    readonly property bool open: NotifStore.centerOpen
    property bool shown: false
    readonly property int pad: 14

    WlrLayershell.namespace: "tl-popup"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    anchors { top: true; right: true; bottom: true }
    margins { top: 8; right: 10; bottom: 10 }
    exclusiveZone: 0
    implicitWidth: 380
    color: "transparent"
    visible: shown

    onOpenChanged: {
        if (open) { shown = true; NotifStore.hideAllPopups(); }
        else hideTimer.restart();
    }
    // okno tworzy LazyLoader w Notifications.qml przy otwarciu; `entered` daje klatkę na wjazd z animacją
    property bool entered: false
    Component.onCompleted: {
        shown = open;
        if (open) NotifStore.hideAllPopups();
        Qt.callLater(() => win.entered = true);
    }
    Timer { id: hideTimer; interval: Theme.anim; onTriggered: if (!win.open) win.shown = false }

    HyprlandFocusGrab {
        active: win.open
        windows: [win]
        onCleared: NotifStore.centerOpen = false
    }

    // panel ma wysokość treści (do wysokości ekranu), reszta okna przepuszcza kliki
    mask: Region { item: panel }

    Item {
        id: panel
        anchors { top: parent.top; left: parent.left; right: parent.right }
        height: Math.min(parent.height, header.height + list.contentHeight + win.pad * 3 + (empty.visible ? empty.height : 0))
        focus: true
        Keys.onEscapePressed: NotifStore.centerOpen = false

        opacity: win.open && win.entered ? 1 : 0
        transform: Translate { x: win.open && win.entered ? 0 : 30; Behavior on x { NumberAnimation { duration: Theme.anim; easing.type: Theme.animEasing } } }
        Behavior on opacity { NumberAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }
        Behavior on height { NumberAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }

        GlassPanel { anchors.fill: parent; radius: Theme.radius; fill: Theme.barFill }

        // --- nagłówek: tytuł, Wyczyść, Nie przeszkadzać ---
        Column {
            id: header
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: win.pad }
            spacing: 10

            Item {
                width: parent.width
                height: titleText.implicitHeight
                Text {
                    id: titleText
                    text: I18n.t("Powiadomienia", "Notifications")
                    color: Theme.text
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeLarge
                    font.weight: Font.DemiBold
                }
                Text {
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    visible: NotifStore.count > 0
                    text: I18n.t("Wyczyść wszystko", "Clear All")
                    color: clearMa.containsMouse ? Theme.text : Theme.textDim
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSmall
                    MouseArea { id: clearMa; anchors { fill: parent; margins: -4 } hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: NotifStore.clearAll() }
                }
            }

            // Nie przeszkadzać: wiersz z przełącznikiem
            Rectangle {
                width: parent.width
                height: 36
                radius: Theme.radiusSmall
                color: dndMa.containsMouse ? Theme.glassFillStrong : Theme.glassFill
                Behavior on color { ColorAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }
                Column {
                    anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
                    Text {
                        text: I18n.t("Nie przeszkadzać", "Do Not Disturb")
                        color: Theme.text
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize
                    }
                }
                Text {
                    anchors { right: sw.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    visible: NotifStore.dnd
                    text: I18n.t("dymki wyciszone", "banners muted")
                    color: Theme.textDim
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSmall
                }
                Rectangle {
                    id: sw
                    anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    width: 34; height: 20; radius: 10
                    color: NotifStore.dnd ? Theme.text : Theme.glassFillStrong
                    Behavior on color { ColorAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }
                    Rectangle {
                        y: 2; width: 16; height: 16; radius: 8
                        x: NotifStore.dnd ? parent.width - width - 2 : 2
                        color: NotifStore.dnd ? Theme.textOnLight : Theme.text
                        Behavior on x { NumberAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }
                    }
                }
                MouseArea { id: dndMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: NotifStore.dnd = !NotifStore.dnd }
            }
        }

        // --- pusto / serwer nieaktywny ---
        Text {
            id: empty
            visible: NotifStore.count === 0
            anchors { left: parent.left; right: parent.right; top: header.bottom; topMargin: win.pad; leftMargin: win.pad; rightMargin: win.pad }
            height: implicitHeight + 8
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            text: NotifStore.inactiveReason === "busy"
                  ? I18n.t("Powiadomienia obsługuje inny program w tej sesji, więc MacLand ich nie przejmuje.",
                           "Another notification daemon runs in this session, so MacLand leaves it alone.")
                  : NotifStore.inactiveReason === "off" ? I18n.t("Powiadomienia wyłączone (MACLAND_NOTIFICATIONS=off).", "Notifications are off (MACLAND_NOTIFICATIONS=off).")
                  : I18n.t("Brak powiadomień", "No Notifications")
            color: Theme.textDim
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
        }

        // --- grupy po apkach ---
        ListView {
            id: list
            anchors { left: parent.left; right: parent.right; top: header.bottom; bottom: parent.bottom; margins: win.pad }
            clip: true
            spacing: 14
            model: NotifStore.groups
            boundsBehavior: Flickable.StopAtBounds
            delegate: Column {
                id: group
                required property var modelData
                width: ListView.view.width
                spacing: 6

                Item {
                    width: parent.width
                    height: gName.implicitHeight
                    Text {
                        id: gName
                        anchors { left: parent.left; leftMargin: 4; right: gClear.left; rightMargin: 8 }
                        elide: Text.ElideRight
                        text: group.modelData.app + (group.modelData.items.length > 1 ? "  " + group.modelData.items.length : "")
                        color: Theme.textDim
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSmall
                        font.weight: Font.DemiBold
                    }
                    Text {
                        id: gClear
                        anchors { right: parent.right; rightMargin: 4 }
                        text: I18n.t("Wyczyść", "Clear")
                        color: gMa.containsMouse ? Theme.text : Theme.textDim
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSmall
                        MouseArea { id: gMa; anchors { fill: parent; margins: -4 } hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: NotifStore.clearApp(group.modelData.app) }
                    }
                }
                Repeater {
                    model: group.modelData.items
                    NotifCard {
                        required property var modelData
                        width: group.width
                        entry: modelData
                        showApp: false
                        onCloseClicked: NotifStore.dismiss(modelData.n)
                    }
                }
            }
        }
    }
}
