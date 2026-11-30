// Suwak jak głośność w centrum sterowania: pasek 4px, gałka 14px. Wartość from..to, krok step.
import QtQuick
import ".."

Item {
    id: root
    property real from: 0
    property real to: 1
    property real step: 0
    property real value: 0
    readonly property bool pressed: drag.pressed
    signal moved(real value)

    implicitWidth: 200
    implicitHeight: 18
    opacity: enabled ? 1 : 0.4
    activeFocusOnTab: true

    readonly property real frac: (value - from) / (to - from)
    function emitAt(f) {
        let v = from + Math.max(0, Math.min(1, f)) * (to - from)
        if (step > 0) v = Math.round(v / step) * step
        root.moved(Math.max(from, Math.min(to, v)))
    }
    Keys.onLeftPressed: emitAt(frac - (step > 0 ? step / (to - from) : 0.05))
    Keys.onRightPressed: emitAt(frac + (step > 0 ? step / (to - from) : 0.05))

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: 4
        radius: 2
        color: Theme.glassFillStrong
        Rectangle {
            width: knob.x + knob.width / 2
            height: parent.height
            radius: 2
            color: Theme.text
        }
    }
    Rectangle {
        id: knob
        anchors.verticalCenter: parent.verticalCenter
        width: 14
        height: 14
        radius: 7
        x: root.frac * (root.width - width)
        color: Theme.text
        border.width: 1
        border.color: root.activeFocus ? Settings.accent : Theme.glassStroke
    }
    MouseArea {
        id: drag
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        function apply(mx) { root.emitAt((mx - knob.width / 2) / (root.width - knob.width)) }
        onPressed: m => { root.forceActiveFocus(); apply(m.x) }
        onPositionChanged: m => { if (pressed) apply(m.x) }
        onWheel: w => root.emitAt(root.frac + (w.angleDelta.y > 0 ? 1 : -1) * (root.step > 0 ? root.step / (root.to - root.from) : 0.05))
    }
}
