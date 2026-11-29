// Centrum sterowania: szklany popup pod prawym rogiem paska. Na razie głośność i mikrofon (wpctl)
// oraz informacja, kto używa mikrofonu/kamery. Zamyka się kliknięciem obok albo Esc.
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import QtQuick
import ".."

PanelWindow {
    id: popup
    property bool open: false
    property var rec                    // RightRecWatch
    property real closedAt: 0           // kiedy zamknięty (żeby klik w przycisk nie otwierał od razu ponownie)

    function toggle() {
        if (open) open = false
        else if (Date.now() - closedAt > 250) open = true
    }
    onOpenChanged: {
        if (open) { sink.reload(); source.reload() }
        else closedAt = Date.now()
    }

    WlrLayershell.namespace: "tl-popup"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; right: true }
    margins { top: Theme.barHeight + 6; right: 10 }
    implicitWidth: 300
    implicitHeight: body.implicitHeight + 28
    color: "transparent"
    visible: open || panel.opacity > 0

    HyprlandFocusGrab {
        windows: [popup]
        active: popup.open
        onCleared: popup.open = false
    }

    Item {
        id: panel
        anchors.fill: parent
        opacity: popup.open ? 1 : 0
        transform: Translate { y: popup.open ? 0 : -6; Behavior on y { NumberAnimation { duration: Theme.anim; easing.type: Theme.animEasing } } }
        Behavior on opacity { NumberAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }
        focus: true
        Keys.onEscapePressed: popup.open = false

        GlassPanel { anchors.fill: parent; radius: Theme.radius }

        Column {
            id: body
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
            spacing: 14

            RightVolumeRow {
                id: sink
                width: parent.width
                target: "@DEFAULT_AUDIO_SINK@"
                label: I18n.t("Dźwięk", "Sound")
                icon: "speaker"
                iconMuted: "speaker-muted"
            }

            Rectangle { width: parent.width; height: 1; color: Theme.glassStroke }

            RightVolumeRow {
                id: source
                width: parent.width
                target: "@DEFAULT_AUDIO_SOURCE@"
                label: I18n.t("Mikrofon", "Microphone")
                icon: "mic"
                iconMuted: "mic-muted"
            }

            // kto teraz nagrywa (ta sama informacja co pomarańczowa kropka w pasku)
            Row {
                visible: popup.rec && popup.rec.active
                width: parent.width
                spacing: 8
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 6; height: 6; radius: 3
                    color: Theme.dot
                }
                Text {
                    width: parent.width - 14
                    text: I18n.t("Nagrywa: ", "Recording: ") + (popup.rec ? popup.rec.apps.join(", ") : "")
                    elide: Text.ElideRight
                    color: Theme.textDim
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSmall
                }
            }
        }
    }
}
