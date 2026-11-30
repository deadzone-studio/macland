// Przełącznik kilku opcji w jednej belce (jak „Jasny / Ciemny” w macOS). options: [{ value, label }]
import QtQuick
import ".."

Rectangle {
    id: root
    property var options: []
    property var current
    signal picked(var value)

    implicitWidth: row.implicitWidth + 4
    implicitHeight: 26
    radius: Theme.radiusSmall
    color: Qt.rgba(0, 0, 0, 0.2)
    border.width: 1
    border.color: Theme.glassStroke

    Row {
        id: row
        anchors.centerIn: parent
        Repeater {
            model: root.options
            Rectangle {
                required property var modelData
                readonly property bool on: modelData.value === root.current
                width: Math.max(64, label.implicitWidth + 22)
                height: root.height - 4
                radius: Theme.radiusSmall - 2
                color: on ? Theme.glassFillStrong : (m.containsMouse ? Qt.rgba(1, 1, 1, 0.06) : "transparent")
                Behavior on color { ColorAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }
                SText {
                    id: label
                    anchors.centerIn: parent
                    text: modelData.label
                    font.weight: parent.on ? Font.DemiBold : Font.Normal
                }
                MouseArea {
                    id: m
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.picked(modelData.value)
                }
            }
        }
    }
}
