// Tekst okna ustawień: Inter, kolor z Theme. dim = szary opis, mono = liczby/ścieżki
import QtQuick
import ".."

Text {
    property bool dim: false
    property bool mono: false
    color: dim ? Theme.textDim : Theme.text
    font.family: mono ? Theme.mono : Theme.font
    font.pixelSize: dim || mono ? Theme.fontSizeSmall : Theme.fontSize
    elide: Text.ElideRight
}
