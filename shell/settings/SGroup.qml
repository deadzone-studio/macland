// Grupa wierszy jak w Ustawieniach macOS: nagłówek nad, w środku wiersze rozdzielone linią (SRow sam rysuje linię).
import QtQuick
import ".."

Column {
    id: root
    property string title
    property string note        // szary opis pod grupą
    default property alias rows: box.data
    width: parent ? parent.width : 400
    spacing: 6

    SText {
        visible: root.title !== ""
        leftPadding: 4
        text: root.title
        font.weight: Font.DemiBold
    }
    Rectangle {
        width: parent.width
        height: box.implicitHeight
        radius: Theme.radiusSmall + 2
        color: Qt.rgba(1, 1, 1, 0.05)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.09)
        Column {
            id: box
            width: parent.width
        }
    }
    SText {
        visible: root.note !== ""
        width: parent.width
        leftPadding: 4
        text: root.note
        dim: true
        wrapMode: Text.WordWrap
    }
}
