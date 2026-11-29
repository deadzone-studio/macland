// Aktywny układ klawiatury („PL”). Start: hyprctl devices -j; potem event activelayout z Hyprlanda.
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtQuick
import ".."

Text {
    id: root
    property string code: ""
    visible: code !== ""
    text: code
    color: Theme.text
    font.family: Theme.font
    font.pixelSize: Theme.fontSizeSmall
    font.weight: Font.DemiBold
    font.letterSpacing: 0.6

    Process {
        id: devices
        command: ["hyprctl", "devices", "-j"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const kbs = JSON.parse(text).keyboards || []
                    const kb = kbs.find(k => k.main) || kbs[0]
                    if (!kb) return
                    const layouts = (kb.layout || "").split(",")
                    const l = layouts[kb.active_layout_index] || layouts[0] || ""
                    root.code = l.trim().toUpperCase()
                } catch (e) {
                    console.warn("RightKeyboard: nie czytam hyprctl devices:", e)
                }
            }
        }
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "activelayout") devices.running = true
        }
    }
}
