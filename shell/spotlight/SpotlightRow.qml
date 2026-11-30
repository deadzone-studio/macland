// Jeden wynik Spotlight: ikona, tytuł, podtytuł; zaznaczony ma podświetlenie i podpowiedź „↵ Otwórz”.
import Quickshell
import Quickshell.Widgets
import QtQuick
import ".."

Item {
    id: row
    property var item
    property bool current: false
    property string header: ""             // nazwa grupy nad pierwszym wynikiem grupy
    signal picked()
    signal hovered(point global)      // pozycja kursora w oknie: Spotlight sprawdza, czy mysz naprawdę się ruszyła

    height: 40 + (header !== "" ? headText.height : 0)

    Text {
        id: headText
        visible: row.header !== ""
        leftPadding: 10
        topPadding: 8
        bottomPadding: 3
        text: row.header.toUpperCase()
        color: Theme.textDim
        font.family: Theme.font
        font.pixelSize: Theme.fontSizeSmall - 1
        font.weight: Font.DemiBold
        font.letterSpacing: 0.5
    }

    Item {
        id: body
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: 40

        Rectangle {
            anchors.fill: parent
            radius: Theme.radiusSmall
            color: row.current ? Theme.glassFillStrong : "transparent"
            Behavior on color { ColorAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }
        }

        IconImage {
            id: ico
            anchors { left: parent.left; leftMargin: 8; verticalCenter: parent.verticalCenter }
            implicitSize: 26
            source: row.item ? row.item.icon : ""
        }

        Column {
            anchors { left: ico.right; leftMargin: 10; right: hint.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
            Text {
                width: parent.width
                text: row.item ? row.item.title : ""
                elide: Text.ElideRight
                color: Theme.text
                font.family: row.item && row.item.group === "calc" ? Theme.mono : Theme.font
                font.pixelSize: Theme.fontSize
                font.weight: Font.Medium
            }
        Text {
            width: parent.width
            visible: text !== ""
            text: row.item ? row.item.subtitle : ""
            elide: Text.ElideMiddle
            color: Theme.textDim
            font.family: row.item && row.item.group === "calc" ? Theme.mono : Theme.font
            font.pixelSize: Theme.fontSizeSmall
        }
    }

    Text {
        id: hint
        anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
        visible: row.current
        text: "↵ " + (row.item ? row.item.hint : "")
        color: Theme.textDim
        font.family: Theme.font
        font.pixelSize: Theme.fontSizeSmall
    }
    }

    MouseArea {
        anchors.fill: body
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPositionChanged: m => row.hovered(mapToItem(null, m.x, m.y))
        onClicked: row.picked()
    }
}
