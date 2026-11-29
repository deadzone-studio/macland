// Element prawej strony paska: przezroczysty, na hover zaokrąglone podświetlenie szkłem.
// Treść wkłada się do środka (default property), szerokość liczy się sama.
import QtQuick
import ".."

Item {
    id: root
    default property alias content: inner.data
    property int padding: 6
    property bool active: false            // np. otwarty popup: podświetlenie zostaje
    readonly property bool hovered: mouse.containsMouse
    signal clicked(var mouse)

    implicitWidth: inner.childrenRect.width + padding * 2
    implicitHeight: 24

    Rectangle {
        anchors.fill: parent
        radius: Theme.radiusSmall
        color: (root.hovered || root.active) ? Theme.glassFillStrong : "transparent"
        Behavior on color { ColorAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }
    }

    Item {
        id: inner
        x: root.padding
        width: childrenRect.width
        height: parent.height
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: m => root.clicked(m)
    }
}
