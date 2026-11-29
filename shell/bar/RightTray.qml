// Tray za strzałką „^”: zwinięty pokazuje samą strzałkę, rozwinięty wysuwa ikony w lewo.
// Lewy klik = aktywuj (albo menu, gdy apka ma tylko menu), prawy = menu apki.
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.SystemTray
import QtQuick
import ".."

Row {
    id: root
    property bool expanded: false
    readonly property var items: SystemTray.items.values
    visible: items.length > 0
    function toggle() { expanded = !expanded }
    spacing: 2

    Item {
        id: clip
        anchors.verticalCenter: parent.verticalCenter
        height: 24
        width: root.expanded ? icons.implicitWidth : 0
        clip: true
        Behavior on width { NumberAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }

        Row {
            id: icons
            anchors.right: parent.right
            height: parent.height
            spacing: 2
            opacity: root.expanded ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }

            Repeater {
                model: SystemTray.items
                RightButton {
                    id: btn
                    required property SystemTrayItem modelData
                    anchors.verticalCenter: parent.verticalCenter
                    padding: 4
                    onClicked: m => {
                        const p = btn.mapToItem(null, 0, btn.height + 4)
                        if (m.button === Qt.RightButton || modelData.onlyMenu) {
                            if (modelData.hasMenu) modelData.display(QsWindow.window, p.x, p.y)
                        } else {
                            modelData.activate()
                        }
                    }
                    IconImage {
                        anchors.verticalCenter: parent.verticalCenter
                        implicitSize: 16
                        source: btn.modelData.icon
                    }
                }
            }
        }
    }

    RightButton {
        anchors.verticalCenter: parent.verticalCenter
        padding: 4
        active: root.expanded
        onClicked: root.toggle()
        RightIcon {
            anchors.verticalCenter: parent.verticalCenter
            name: "chevron-up"
            size: 14
            rotation: root.expanded ? 90 : 0   // rozwinięty: strzałka w prawo = „zwiń”
            Behavior on rotation { NumberAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }
        }
    }
}
