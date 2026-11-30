import Quickshell
import Quickshell.Wayland
import QtQuick

// Tapeta na każdym ekranie.
Scope {
Variants {
model: Quickshell.screens
PanelWindow {
    required property var modelData
    screen: modelData
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "tl-wallpaper"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "#111"
    Image {
        anchors.fill: parent
        source: Theme.wallpaper
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
    }
}
}
}
