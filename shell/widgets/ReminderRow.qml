// Wiersz przypomnienia: kółko do odhaczenia, tekst, „×” przy najechaniu. Odhaczenie: kółko się wypełnia,
// tekst przekreśla, po chwili wiersz znika (sygnał completed), w tym czasie drugi klik cofa.
import QtQuick
import ".."

Item {
    id: row
    property var reminder
    signal completed()
    signal removed()

    property bool checking: false
    height: 24

    Timer { id: settle; interval: 1200; onTriggered: row.completed() }

    Rectangle {
        id: box
        anchors { left: parent.left; verticalCenter: parent.verticalCenter }
        width: 14; height: 14; radius: 7
        color: row.checking ? Theme.text : "transparent"
        border.width: 1
        border.color: row.checking ? Theme.text : Theme.textDim
        Behavior on color { ColorAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }
    }

    Text {
        anchors { left: box.right; leftMargin: 8; right: del.left; rightMargin: 6; verticalCenter: parent.verticalCenter }
        text: row.reminder ? row.reminder.text : ""
        elide: Text.ElideRight
        color: row.checking ? Theme.textDim : Theme.text
        font { family: Theme.font; pixelSize: Theme.fontSize; strikeout: row.checking }
    }

    MouseArea {
        anchors { left: parent.left; right: del.left; top: parent.top; bottom: parent.bottom }
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            row.checking = !row.checking;
            if (row.checking) settle.restart(); else settle.stop();
        }
    }

    Text {
        id: del
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        text: "×"
        visible: hover.hovered
        color: delArea.containsMouse ? Theme.text : Theme.textDim
        font { family: Theme.font; pixelSize: 16 }
        MouseArea {
            id: delArea
            anchors { fill: parent; margins: -4 }
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: row.removed()
        }
    }

    HoverHandler { id: hover }
}
