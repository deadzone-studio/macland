// Pierścień baterii: tor + łuk z poziomem, ikona urządzenia w środku, % pod spodem (medium) lub bez (small).
// Poniżej 20% bez ładowania łuk w Theme.accent: to jedyny sygnał, który warto zauważyć.
import QtQuick
import QtQuick.Shapes
import Quickshell
import ".."

Column {
    id: ring
    property var device
    property real value: 0          // 0..1
    property bool charging: false
    property string icon: ""
    property string label: ""
    property bool compact: false

    readonly property real d: compact ? 44 : 50
    readonly property bool low: value < 0.2 && !charging
    spacing: compact ? 3 : 6

    Item {
        width: ring.d
        height: ring.d
        anchors.horizontalCenter: parent.horizontalCenter

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            // tor
            ShapePath {
                strokeColor: Theme.glassFillStrong
                strokeWidth: 3
                fillColor: Qt.rgba(1, 1, 1, 0.06)
                capStyle: ShapePath.RoundCap
                PathAngleArc { centerX: ring.d / 2; centerY: ring.d / 2; radiusX: ring.d / 2 - 2; radiusY: ring.d / 2 - 2; startAngle: 0; sweepAngle: 360 }
            }
            // poziom
            ShapePath {
                strokeColor: ring.low ? Theme.accent : Theme.text
                strokeWidth: 3
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                PathAngleArc {
                    centerX: ring.d / 2; centerY: ring.d / 2
                    radiusX: ring.d / 2 - 2; radiusY: ring.d / 2 - 2
                    startAngle: -90
                    sweepAngle: 360 * Math.max(0, Math.min(1, ring.value))
                    Behavior on sweepAngle { NumberAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }
                }
            }
        }

        Image {
            anchors.centerIn: parent
            width: 20; height: 20
            sourceSize: Qt.size(40, 40)
            source: Quickshell.iconPath(ring.icon, "battery-symbolic")
            opacity: 0.9
        }

        // ładowanie: mała błyskawica-kropka w prawym dolnym rogu zamiast ikony ozdobnej
        Rectangle {
            visible: ring.charging
            anchors { right: parent.right; bottom: parent.bottom }
            width: 8; height: 8; radius: 4
            color: Theme.text
        }
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        text: Math.round(ring.value * 100) + "%"
        color: Theme.text
        font { family: Theme.mono; pixelSize: Theme.fontSizeSmall }
    }

    Text {
        visible: !ring.compact
        width: ring.d + 16
        anchors.horizontalCenter: parent.horizontalCenter
        horizontalAlignment: Text.AlignHCenter
        text: ring.label
        elide: Text.ElideRight
        color: Theme.textDim
        font { family: Theme.font; pixelSize: Theme.fontSizeSmall }
    }
}
