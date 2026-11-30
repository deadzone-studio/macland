// Przełącznik jak w macOS. Włączony = kolor akcentu z ustawień.
import QtQuick
import ".."

Item {
    id: root
    property bool checked: false
    signal toggled(bool value)

    implicitWidth: 38
    implicitHeight: 22
    opacity: enabled ? 1 : 0.4
    activeFocusOnTab: true
    Keys.onSpacePressed: root.toggled(!root.checked)

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.checked ? Settings.accent : Theme.glassFillStrong
        border.width: 1
        border.color: root.activeFocus ? Theme.glassHighlight : Theme.glassStroke
        Behavior on color { ColorAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }
    }
    Rectangle {
        width: parent.height - 4
        height: width
        radius: width / 2
        y: 2
        x: root.checked ? parent.width - width - 2 : 2
        color: Theme.text
        Behavior on x { NumberAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled(!root.checked)
    }
}
