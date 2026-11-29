// Ikony sterowania muzyką rysowane wektorowo (bez fontów z glifami): prev, next, play, pause.
import QtQuick
import QtQuick.Shapes
import ".."

Item {
    id: root
    property string kind: "play"   // play | pause | prev | next
    property color color: Theme.text
    implicitWidth: 14
    implicitHeight: 14

    readonly property real w: width
    readonly property real h: height

    // pauza: dwie belki
    Row {
        visible: root.kind === "pause"
        anchors.centerIn: parent
        spacing: root.w * 0.22
        Repeater {
            model: 2
            Rectangle { width: root.w * 0.22; height: root.h * 0.86; radius: width / 2; color: root.color }
        }
    }

    Shape {
        visible: root.kind !== "pause"
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: 0
            strokeColor: "transparent"
            fillColor: root.color
            // play: trójkąt w prawo; prev/next: trójkąt + belka
            startX: root.kind === "prev" ? root.w * 0.86 : root.w * 0.18
            startY: root.h * 0.10
            PathLine {
                x: root.kind === "prev" ? root.w * 0.26 : (root.kind === "next" ? root.w * 0.74 : root.w * 0.90)
                y: root.h * 0.50
            }
            PathLine {
                x: root.kind === "prev" ? root.w * 0.86 : root.w * 0.18
                y: root.h * 0.90
            }
            PathLine {
                x: root.kind === "prev" ? root.w * 0.86 : root.w * 0.18
                y: root.h * 0.10
            }
        }
    }
    Rectangle {
        visible: root.kind === "prev" || root.kind === "next"
        x: root.kind === "prev" ? root.w * 0.10 : root.w * 0.76
        y: root.h * 0.10
        width: root.w * 0.14
        height: root.h * 0.80
        radius: width / 2
        color: root.color
    }
}
