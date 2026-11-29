// Pasek górny jak menu bar MacBooka (liquid glass). Okno + trzy strefy; strefy w bar/.
import Quickshell
import Quickshell.Wayland
import QtQuick
import "bar"

PanelWindow {
    WlrLayershell.namespace: "tl-bar"
    anchors { top: true; left: true; right: true }
    implicitHeight: Theme.barHeight
    color: "transparent"

    GlassPanel { anchors.fill: parent; radius: 0; fill: Theme.barFill }

    BarLeft   { id: left; anchors { left: parent.left; verticalCenter: parent.verticalCenter; leftMargin: 10 } }
    BarIsland {
        anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter }
        // wyspa jest na środku: mieści się w podwójnej mniejszej odległości od środka do BarLeft/BarRight, z odstępem 12px
        maxWidth: Math.max(0, 2 * Math.min(parent.width / 2 - (left.x + left.width), right.x - parent.width / 2) - 24)
    }
    BarRight  { id: right; anchors { right: parent.right; verticalCenter: parent.verticalCenter; rightMargin: 10 } }
}
