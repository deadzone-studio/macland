// Tarcza zegara analogowego: cyfry 1–12, kreski minut, wskazówki. Sekundnik w kolorze akcentu (czerwona kropka „F.”).
import QtQuick
import ".."

Item {
    id: root
    property date time: new Date()
    readonly property real r: Math.min(width, height) / 2
    readonly property real cx: width / 2
    readonly property real cy: height / 2

    readonly property real hourAngle: ((time.getHours() % 12) + time.getMinutes() / 60) * 30
    readonly property real minuteAngle: (time.getMinutes() + time.getSeconds() / 60) * 6
    readonly property real secondAngle: time.getSeconds() * 6

    // kreski minut (co 5 min dłuższe), na brzegu tarczy
    Repeater {
        model: 60
        Rectangle {
            required property int index
            readonly property bool major: index % 5 === 0
            width: 1
            height: major ? root.r * 0.08 : root.r * 0.04
            x: root.cx - width / 2
            y: root.cy - root.r + root.r * 0.02
            color: major ? Theme.textDim : Theme.textFaint
            transform: Rotation { origin.x: 0.5; origin.y: root.r - root.r * 0.02; angle: index * 6 }
        }
    }

    // cyfry
    Repeater {
        model: 12
        Text {
            required property int index
            readonly property real a: (index + 1) * 30 * Math.PI / 180
            readonly property real dist: root.r * 0.72
            text: index + 1
            x: root.cx + Math.sin(a) * dist - width / 2
            y: root.cy - Math.cos(a) * dist - height / 2
            color: Theme.text
            font.family: Theme.font
            font.pixelSize: Math.max(Theme.fontSizeSmall - 1, root.r * 0.16)
            font.weight: Font.Medium
        }
    }

    component Hand: Rectangle {
        id: hand
        property real handAngle
        property real length
        property real tail: 0
        x: root.cx - width / 2
        y: root.cy - length
        height: length + tail
        radius: width / 2
        antialiasing: true
        transform: Rotation { origin.x: hand.width / 2; origin.y: hand.length; angle: hand.handAngle }
    }

    Hand { width: Math.max(3, root.r * 0.055); length: root.r * 0.48; handAngle: root.hourAngle; color: Theme.text }
    Hand { width: Math.max(2, root.r * 0.04); length: root.r * 0.74; handAngle: root.minuteAngle; color: Theme.text }
    Hand { width: 1.2; length: root.r * 0.82; tail: root.r * 0.14; handAngle: root.secondAngle; color: Theme.accent }

    Rectangle {
        width: Math.max(5, root.r * 0.07); height: width; radius: width / 2
        x: root.cx - width / 2; y: root.cy - height / 2
        color: Theme.accent
    }
}
