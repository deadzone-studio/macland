// Wiersz w grupie: etykieta (i opis) po lewej, kontrolka po prawej (dzieci wiersza). Linia nad wierszem poza pierwszym.
import QtQuick
import ".."

Item {
    id: root
    property string label
    property string sub
    default property alias control: slot.data
    property real controlWidth: slot.childrenRect.width
    width: parent ? parent.width : 400
    implicitHeight: Math.max(40, texts.implicitHeight + 16, slot.childrenRect.height + 12)

    Rectangle {
        visible: root.parent && root.parent.children[0] !== root
        anchors { top: parent.top; left: parent.left; right: parent.right; leftMargin: 12; rightMargin: 12 }
        height: 1
        color: Qt.rgba(1, 1, 1, 0.08)
    }
    Column {
        id: texts
        anchors { left: parent.left; leftMargin: 12; right: parent.right; rightMargin: slot.width + 24; verticalCenter: parent.verticalCenter }
        spacing: 2
        SText { width: parent.width; text: root.label }
        SText { visible: root.sub !== ""; width: parent.width; text: root.sub; dim: true; wrapMode: Text.WordWrap; elide: Text.ElideNone }
    }
    // bez etykiety kontrolka stoi od lewej (np. pole wyszukiwania)
    Item {
        id: slot
        x: root.label === "" ? 12 : root.width - width - 12
        anchors.verticalCenter: parent.verticalCenter
        width: childrenRect.width
        height: childrenRect.height
    }
}
