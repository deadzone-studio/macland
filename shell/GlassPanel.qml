// Prostokąt liquid glass. Rozmycie tła robi Hyprland (layer rule blur dla namespace'ów "tl-*"),
// tu jest wypełnienie, połysk u góry, cień u dołu i cienka obwódka.
import QtQuick

Item {
    id: root
    property real radius: Theme.radius
    property color fill: Theme.glassFill
    property bool highlight: true

    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: root.fill
        border.width: 1
        border.color: Theme.glassStroke
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, root.fill.a + 0.03) }
            GradientStop { position: 0.55; color: root.fill }
            GradientStop { position: 1.0; color: Qt.tint(root.fill, Theme.glassShade) }
        }
    }
    // połysk górnej krawędzi, zanika przy brzegach jak odbicie światła
    Rectangle {
        visible: root.highlight
        anchors { top: parent.top; topMargin: 1; horizontalCenter: parent.horizontalCenter }
        width: parent.width - root.radius * 2
        height: 1
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: "transparent" }
            GradientStop { position: 0.5; color: Theme.glassHighlight }
            GradientStop { position: 1.0; color: "transparent" }
        }
    }
}
