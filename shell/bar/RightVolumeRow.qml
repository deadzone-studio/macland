// Wiersz głośności przez wpctl: ikona (klik = wycisz), nazwa urządzenia, suwak, procent (mono).
import Quickshell
import Quickshell.Io
import QtQuick
import ".."

Item {
    id: root
    property string target: "@DEFAULT_AUDIO_SINK@"
    property string label: I18n.t("Dźwięk", "Sound")
    property string icon: "speaker"
    property string iconMuted: "speaker-muted"

    property real volume: 0          // 0..1 (wpctl pozwala >1, tu przycinamy do 1)
    property bool muted: false
    property string device: ""
    property bool ok: false

    implicitWidth: 260
    implicitHeight: 52

    function reload() { reader.running = true }
    Component.onCompleted: reload()

    Process {
        id: reader
        command: ["sh", "-c", "wpctl get-volume " + root.target + " && wpctl inspect " + root.target
                  + " | sed -n 's/.*node\\.description = \"\\(.*\\)\"/\\1/p' | head -1"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n")
                const m = /Volume:\s*([\d.]+)(.*)/.exec(lines[0] || "")
                root.ok = !!m
                if (!m) return
                if (!drag.pressed) root.volume = Math.min(1, parseFloat(m[1]))
                root.muted = m[2].indexOf("MUTED") >= 0
                root.device = (lines[1] || "").trim()
            }
        }
    }
    Process { id: writer }
    Process { id: muter; onExited: root.reload() }

    // ustawianie co najwyżej co 50 ms przy przeciąganiu
    property real pending: -1
    Timer {
        id: throttle
        interval: 50
        onTriggered: {
            if (root.pending < 0) return
            writer.command = ["wpctl", "set-volume", root.target, Math.round(root.pending * 100) + "%"]
            writer.running = true
            root.pending = -1
        }
    }
    function setVolume(v) {
        root.volume = Math.max(0, Math.min(1, v))
        root.pending = root.volume
        if (!throttle.running) throttle.start()
    }

    Column {
        anchors.fill: parent
        spacing: 8

        Row {
            width: parent.width
            spacing: 6
            Text {
                text: root.label
                color: Theme.text
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
                font.weight: Font.DemiBold
            }
            Text {
                width: parent.width - x
                text: root.ok ? root.device : I18n.t("brak urządzenia", "no device")
                elide: Text.ElideRight
                color: Theme.textDim
                font.family: Theme.font
                font.pixelSize: Theme.fontSizeSmall
                anchors.baseline: parent.children[0].baseline
            }
        }

        Row {
            width: parent.width
            spacing: 10
            enabled: root.ok
            opacity: root.ok ? 1 : 0.4

            RightButton {
                anchors.verticalCenter: parent.verticalCenter
                padding: 3
                active: root.muted
                onClicked: {
                    muter.command = ["wpctl", "set-mute", root.target, "toggle"]
                    muter.running = true
                }
                RightIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    name: root.muted ? root.iconMuted : root.icon
                    size: 16
                }
            }

            Item {
                id: track
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - x - pct.width - parent.spacing
                height: 18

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
                        color: root.muted ? Theme.textDim : Theme.text
                    }
                }
                Rectangle {
                    id: knob
                    anchors.verticalCenter: parent.verticalCenter
                    width: 14
                    height: 14
                    radius: 7
                    x: root.volume * (track.width - width)
                    color: Theme.text
                    border.width: 1
                    border.color: Theme.glassStroke
                }
                MouseArea {
                    id: drag
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    function apply(mx) { root.setVolume((mx - knob.width / 2) / (track.width - knob.width)) }
                    onPressed: m => apply(m.x)
                    onPositionChanged: m => { if (pressed) apply(m.x) }
                    onWheel: w => root.setVolume(root.volume + (w.angleDelta.y > 0 ? 0.05 : -0.05))
                }
            }

            Text {
                id: pct
                anchors.verticalCenter: parent.verticalCenter
                width: 34
                horizontalAlignment: Text.AlignRight
                text: Math.round(root.volume * 100) + "%"
                color: Theme.textDim
                font.family: Theme.mono
                font.pixelSize: Theme.fontSizeSmall
            }
        }
    }
}
