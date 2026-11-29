// Awatar (~/.face) + nick ($USER). Brak zdjęcia = kółko z inicjałem.
import Quickshell
import Quickshell.Widgets
import QtQuick
import ".."

Row {
    id: root
    spacing: 6
    readonly property string nick: Quickshell.env("USER") || "?"
    readonly property int avatar: 20

    Item {
        anchors.verticalCenter: parent.verticalCenter
        width: root.avatar
        height: root.avatar

        ClippingRectangle {
            id: photo
            anchors.fill: parent
            radius: width / 2
            color: "transparent"
            visible: face.status === Image.Ready
            Image {
                id: face
                anchors.fill: parent
                source: "file://" + Quickshell.env("HOME") + "/.face"
                sourceSize: Qt.size(root.avatar * 2, root.avatar * 2)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
            }
        }
        // zastępstwo bez zdjęcia
        Rectangle {
            anchors.fill: parent
            radius: width / 2
            visible: !photo.visible
            color: Theme.glassFillStrong
            border.width: 1
            border.color: Theme.glassStroke
            Text {
                anchors.centerIn: parent
                text: root.nick.charAt(0).toUpperCase()
                color: Theme.text
                font.family: Theme.font
                font.pixelSize: Theme.fontSizeSmall
                font.weight: Font.DemiBold
            }
        }
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: root.nick
        color: Theme.text
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
    }
}
