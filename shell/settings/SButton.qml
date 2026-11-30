// Przycisk tekstowy (opcjonalnie z ikoną). primary = wypełniony akcentem.
import QtQuick
import ".."

Rectangle {
    id: root
    property string text
    property string icon
    property bool primary: false
    signal clicked()

    implicitWidth: row.implicitWidth + 20
    implicitHeight: 26
    radius: Theme.radiusSmall
    opacity: enabled ? 1 : 0.4
    color: primary ? Settings.accent : (mouse.containsMouse || activeFocus ? Theme.glassFillStrong : Qt.rgba(1, 1, 1, 0.08))
    border.width: 1
    border.color: activeFocus ? Theme.glassHighlight : Theme.glassStroke
    activeFocusOnTab: true
    Keys.onReturnPressed: root.clicked()
    Keys.onSpacePressed: root.clicked()

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 5
        SIcon { visible: root.icon !== ""; name: root.icon; size: 14; anchors.verticalCenter: parent.verticalCenter }
        SText { visible: root.text !== ""; text: root.text; anchors.verticalCenter: parent.verticalCenter }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
