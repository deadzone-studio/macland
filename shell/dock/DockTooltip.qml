// Szklany dymek z nazwą nad ikoną docka. Popup warstwy tl-dock, więc Hyprland go rozmywa (blur.popups).
import QtQuick
import Quickshell
import ".."

PopupWindow {
    id: tip
    property Item target: null
    property string text: ""

    visible: target !== null && text !== ""
    color: "transparent"
    implicitWidth: label.implicitWidth + 20
    implicitHeight: label.implicitHeight + 10

    anchor.item: target
    anchor.rect.x: target ? target.width / 2 : 0
    anchor.rect.y: -8
    anchor.edges: Edges.Top
    anchor.gravity: Edges.Top

    // ikona rośnie pod kursorem, dymek ma za nią nadążać
    onTargetChanged: anchor.updateAnchor()
    Connections {
        target: tip.target
        function onHeightChanged() { tip.anchor.updateAnchor() }
    }

    GlassPanel { anchors.fill: parent; radius: Theme.radiusSmall; highlight: false }

    Text {
        id: label
        anchors.centerIn: parent
        text: tip.text
        color: Theme.text
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
    }
}
