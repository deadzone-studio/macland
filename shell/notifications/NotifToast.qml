// Dymek: NotifCard z licznikiem znikania. Kursor nad dymkiem zatrzymuje licznik, krytyczne nie znikają same.
import Quickshell.Services.Notifications
import QtQuick
import ".."

Item {
    id: root
    required property var n
    readonly property var entry: NotifStore.entryOf(n)
    implicitHeight: card.implicitHeight
    width: parent ? parent.width : 340

    // czas: z powiadomienia (sekundy), inaczej 5 s; krytyczne bez limitu
    readonly property real timeoutMs: n.urgency === NotificationUrgency.Critical ? 0
                                    : (n.expireTimeout > 0 ? n.expireTimeout * 1000 : 5000)

    // wjazd z prawej
    property real slide: 1
    Component.onCompleted: slide = 0
    Behavior on slide { NumberAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }
    opacity: 1 - slide
    transform: Translate { x: root.slide * 40 }

    Timer {
        running: root.timeoutMs > 0 && !card.hovered
        interval: root.timeoutMs
        onTriggered: NotifStore.hidePopup(root.n)
    }

    NotifCard {
        id: card
        width: parent.width
        entry: root.entry
        toast: true
        onCloseClicked: NotifStore.dismiss(root.n)
    }
}
