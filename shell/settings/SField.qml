// Pole tekstowe z opcjonalną lupą. Enter = accepted.
import QtQuick
import ".."

Rectangle {
    id: root
    property alias text: input.text
    property string placeholder
    property bool searchIcon: false
    signal accepted()
    function focusInput() { input.forceActiveFocus() }

    implicitWidth: 220
    implicitHeight: 28
    radius: Theme.radiusSmall
    color: Qt.rgba(0, 0, 0, 0.22)
    border.width: 1
    border.color: input.activeFocus ? Settings.accent : Theme.glassStroke

    SIcon {
        id: lupa
        visible: root.searchIcon
        name: "search"
        size: 14
        opacity: 0.7
        anchors { left: parent.left; leftMargin: 8; verticalCenter: parent.verticalCenter }
    }
    TextInput {
        id: input
        anchors { left: root.searchIcon ? lupa.right : parent.left; right: parent.right; leftMargin: 8; rightMargin: 8; verticalCenter: parent.verticalCenter }
        color: Theme.text
        selectionColor: Settings.accent
        selectedTextColor: Theme.text
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        clip: true
        onAccepted: root.accepted()
        Keys.onEscapePressed: event => { if (text) { text = ""; event.accepted = true } else event.accepted = false }
    }
    SText {
        anchors.fill: input
        verticalAlignment: Text.AlignVCenter
        visible: !input.text && !input.preeditText
        text: root.placeholder
        dim: true
        font.pixelSize: Theme.fontSize
    }
}
