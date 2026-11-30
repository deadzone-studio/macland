// Jedna karta powiadomienia (dymek i centrum): ikona, apka, czas, tytuł, treść, akcje.
// Klik w kartę = akcja „default” apki; krzyżyk na hoverze zamyka.
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications
import QtQuick
import ".."

Item {
    id: root
    required property var entry          // { n, time, popup }
    property bool toast: false           // dymek: krótsza treść, mocniejsze szkło
    property bool showApp: true          // w grupie centrum nazwa apki jest w nagłówku grupy
    readonly property var n: entry.n
    readonly property bool hovered: hover.hovered
    readonly property int pad: 12
    signal closeClicked()

    implicitHeight: col.implicitHeight + pad * 2

    GlassPanel {
        anchors.fill: parent
        radius: Theme.radius
        fill: root.toast ? Theme.barFill : Theme.glassFillStrong
    }

    HoverHandler { id: hover }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: NotifStore.activate(root.n)
    }

    // ikona: obrazek/ikona apki, inaczej pierwsza litera
    ClippingRectangle {
        id: icon
        x: root.pad; y: root.pad
        width: 32; height: 32
        radius: Theme.radiusSmall
        color: Theme.glassFillStrong
        Text {
            anchors.centerIn: parent
            visible: img.status !== Image.Ready
            text: (root.n.appName || "?").charAt(0).toUpperCase()
            color: Theme.text
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            font.weight: Font.DemiBold
        }
        Image {
            id: img
            anchors.fill: parent
            source: NotifStore.iconFor(root.n)
            sourceSize: Qt.size(64, 64)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }
    }

    Column {
        id: col
        anchors { left: icon.right; leftMargin: 10; right: parent.right; rightMargin: root.pad; top: parent.top; topMargin: root.pad }
        spacing: 2

        Item {
            width: parent.width
            height: appText.implicitHeight
            Text {
                id: appText
                anchors { left: parent.left; right: when.left; rightMargin: 8 }
                elide: Text.ElideRight
                text: root.showApp ? NotifStore.appKey(root.n) : ""
                color: Theme.textDim
                font.family: Theme.font
                font.pixelSize: Theme.fontSizeSmall
            }
            Text {
                id: when
                anchors.right: parent.right
                visible: !root.hovered
                text: NotifStore.ago(root.entry.time)
                color: Theme.textDim
                font.family: Theme.font
                font.pixelSize: Theme.fontSizeSmall
            }
            // zamknij: zamiast czasu, gdy kursor jest nad kartą
            Rectangle {
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                visible: root.hovered
                width: 18; height: 18; radius: 9
                color: xMa.containsMouse ? Theme.text : Theme.glassFillStrong
                Repeater {
                    model: [45, -45]
                    Rectangle {
                        required property int modelData
                        anchors.centerIn: parent
                        width: 8; height: 1.5; radius: 1
                        rotation: modelData
                        color: xMa.containsMouse ? Theme.textOnLight : Theme.text
                    }
                }
                MouseArea {
                    id: xMa
                    anchors { fill: parent; margins: -3 }
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.closeClicked()
                }
            }
        }

        Text {
            width: parent.width
            visible: text !== ""
            elide: Text.ElideRight
            maximumLineCount: 2
            wrapMode: Text.Wrap
            text: root.n.summary
            color: Theme.text
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            font.weight: Font.DemiBold
        }
        Text {
            width: parent.width
            visible: text !== ""
            elide: Text.ElideRight
            maximumLineCount: root.toast ? 3 : 6
            wrapMode: Text.Wrap
            textFormat: Text.StyledText
            text: root.n.body
            color: Theme.textDim
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
        }

        // akcje apki (bez „default” — ta jest pod kliknięciem w kartę)
        Flow {
            readonly property var acts: Array.prototype.filter.call(root.n.actions, a => a.identifier !== "default")
            visible: acts.length > 0
            width: parent.width
            topPadding: 6
            spacing: 6
            Repeater {
                model: parent.acts
                Rectangle {
                    id: act
                    required property var modelData
                    width: Math.min(actText.implicitWidth + 20, col.width)
                    height: 24
                    radius: Theme.radiusSmall
                    color: actMa.containsMouse ? Theme.text : Theme.glassFillStrong
                    Behavior on color { ColorAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }
                    Text {
                        id: actText
                        anchors.centerIn: parent
                        width: Math.min(implicitWidth, col.width - 20)
                        elide: Text.ElideRight
                        text: act.modelData.text
                        color: actMa.containsMouse ? Theme.textOnLight : Theme.text
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSmall
                        font.weight: Font.Medium
                    }
                    MouseArea {
                        id: actMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            act.modelData.invoke();
                            if (!root.n.resident) NotifStore.dismiss(root.n);
                        }
                    }
                }
            }
        }
    }
}
