// Słupki audio w wyspie: gdy gra, skaczą (pseudolosowo, jedna krzywa z Theme); gdy pauza, stoją jako kropki.
import QtQuick
import ".."

Row {
    id: root
    property bool playing: false
    property color color: Theme.text
    readonly property int maxH: 12
    spacing: 2
    height: maxH

    Repeater {
        model: 4
        Rectangle {
            id: bar
            required property int index
            property real level: 0.3
            anchors.verticalCenter: parent.verticalCenter
            width: 3
            radius: 1.5
            color: root.color
            height: root.playing ? Math.max(width, root.maxH * level) : width
            Behavior on height { NumberAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }

            Timer {
                running: root.playing
                repeat: true
                // każdy słupek w swoim tempie, żeby nie skakały równo
                interval: Theme.anim + bar.index * 37
                onTriggered: bar.level = 0.25 + Math.random() * 0.75
            }
        }
    }
}
