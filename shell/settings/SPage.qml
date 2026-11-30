// Strona sekcji: tytuł na górze i przewijana kolumna grup.
import QtQuick
import ".."

Flickable {
    id: root
    property string title
    default property alias content: col.data
    contentHeight: col.implicitHeight + 72
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    SText {
        id: head
        x: 24
        y: 18
        text: root.title
        font.pixelSize: Theme.fontSizeLarge
        font.weight: Font.Bold
    }
    Column {
        id: col
        x: 24
        y: 56
        width: root.width - 48
        spacing: 22
    }
}
