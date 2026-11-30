// Wiersz widgetu System: etykieta po lewej, nazwa + szczegóły, po prawej % na żywo, pod spodem cienka kreska obciążenia.
import QtQuick
import ".."

Item {
    id: r
    property string label
    property string value
    property string detail
    property real load: -1        // 0..1, -1 = brak odczytu (kreski i % nie pokazujemy)

    Text {
        id: lab
        anchors { left: parent.left; top: name.top; topMargin: 2 }
        width: 72
        text: r.label
        color: Theme.textDim
        font { family: Theme.font; pixelSize: Theme.fontSizeSmall }
        elide: Text.ElideRight
    }

    Text {
        id: name
        anchors { left: lab.right; right: pct.left; rightMargin: 8; top: parent.top; topMargin: 1 }
        text: r.value
        color: Theme.text
        font { family: Theme.font; pixelSize: 15; weight: Font.DemiBold }
        elide: Text.ElideRight
    }
    Text {
        anchors { left: name.left; right: name.right; top: name.bottom; topMargin: 1 }
        text: r.detail
        color: Theme.textDim
        font { family: Theme.mono; pixelSize: Theme.fontSizeSmall }
        elide: Text.ElideRight
    }

    Text {
        id: pct
        anchors { right: parent.right; baseline: name.baseline }
        width: 40
        horizontalAlignment: Text.AlignRight
        visible: r.load >= 0
        text: Math.round(r.load * 100) + "%"
        color: Theme.text
        font { family: Theme.mono; pixelSize: Theme.fontSize }
    }

    // kreska obciążenia pod całym wierszem (od nazwy do prawej)
    Rectangle {
        anchors { left: name.left; right: parent.right; bottom: parent.bottom; bottomMargin: 1 }
        height: 2
        radius: 1
        color: Theme.glassFill
        visible: r.load >= 0
        Rectangle {
            height: parent.height
            radius: 1
            width: parent.width * Math.max(0, Math.min(1, r.load))
            color: r.load > 0.9 ? Theme.accent : Theme.text
            opacity: 0.85
            Behavior on width { NumberAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }
        }
    }
}
