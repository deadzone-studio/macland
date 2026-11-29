// Jeden tytuł w lewej części paska (logo, nazwa apki, pozycja menu).
// Podświetlenie: zaokrąglone szkło, gdy kursor nad nim albo gdy jego menu jest otwarte.
// Własną zawartość (np. logo) wkłada się jako dzieci i ustawia implicitWidth.
import QtQuick
import ".."

Item {
    id: root
    property string text: ""
    property bool bold: false
    property bool open: false
    readonly property bool hovered: mouse.containsMouse
    signal clicked()
    signal entered()

    implicitWidth: label.width + 18
    implicitHeight: Theme.barHeight - 8

    Rectangle {
        anchors.fill: parent
        radius: Theme.radiusSmall
        color: Theme.glassFillStrong
        opacity: root.open || mouse.containsMouse ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }
    }

    Text {
        id: label
        anchors.centerIn: parent
        text: root.text
        color: Theme.text
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        font.weight: root.bold ? Font.Bold : Font.Normal
        elide: Text.ElideRight
        width: Math.min(implicitWidth, 220)
    }

    MouseArea {
        id: mouse
        z: 1
        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.clicked()
        onEntered: root.entered()
    }
}
