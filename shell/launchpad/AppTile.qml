// Kafelek apki w Launchpadzie: duża ikona, nazwa pod spodem (ucięta), podświetlenie przy najechaniu / wyborze klawiaturą.
import QtQuick
import Quickshell
import ".."

Item {
    id: tile
    property var entry
    property bool selected: false
    signal activated()

    readonly property real iconSize: Theme.dockIcon * 1.5

    Rectangle {
        anchors.centerIn: icon
        width: tile.iconSize + 20
        height: tile.iconSize + 20
        radius: Theme.radius
        color: Theme.glassFillStrong
        opacity: tile.selected || area.containsMouse ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }
    }

    Image {
        id: icon
        anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 12 }
        width: tile.iconSize
        height: tile.iconSize
        sourceSize: Qt.size(tile.iconSize * 2, tile.iconSize * 2)
        source: {
            const e = tile.entry;
            const p = e && e.icon ? Quickshell.iconPath(e.icon, true) : "";
            return p !== "" ? p : Quickshell.iconPath("application-x-executable", true);
        }
        visible: status !== Image.Error && source.toString() !== ""
        asynchronous: true
        smooth: true
        mipmap: true
        scale: area.pressed ? 0.92 : 1
        Behavior on scale { NumberAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }
    }
    // brak ikony: kółko z pierwszą literą (jak w docku)
    Rectangle {
        anchors.fill: icon
        visible: !icon.visible
        radius: width / 2
        color: Theme.glassFillStrong
        border.width: 1
        border.color: Theme.glassStroke
        Text {
            anchors.centerIn: parent
            text: tile.entry && tile.entry.name ? tile.entry.name.charAt(0).toUpperCase() : "?"
            color: Theme.text
            font { family: Theme.font; pixelSize: Math.round(parent.height * 0.42); weight: Font.DemiBold }
        }
    }

    Text {
        anchors { top: icon.bottom; topMargin: 8; left: parent.left; right: parent.right; leftMargin: 6; rightMargin: 6 }
        horizontalAlignment: Text.AlignHCenter
        text: tile.entry ? tile.entry.name : ""
        elide: Text.ElideRight
        color: Theme.text
        font { family: Theme.font; pixelSize: Theme.fontSize }
    }

    MouseArea {
        id: area
        anchors { fill: icon; margins: -10 }
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: tile.activated()
    }
}
