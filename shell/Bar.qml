// Pasek górny jak menu bar MacBooka (liquid glass). Okno + trzy strefy; strefy w bar/.
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import "bar"

// Pasek na KAŻDYM ekranie (jak macOS). `primary` = pasek głównego ekranu (Screens.main): tylko tam działają
// IpcHandlery stref, żeby kilka pasków nie rejestrowało tego samego celu (barleft: jeden handler niżej).
Scope {
    id: barScope
    // jeden handler na shell, woła BarLeft paska głównego ekranu (albo pierwszego, gdy głównego brak)
    function primaryLeft() {
        const bars = bars_.instances
        const b = bars.find(w => w.primary) || bars[0]
        return b ? b.leftZone : null
    }
    IpcHandler {
        target: "barleft"
        function open(key: string): string { const l = barScope.primaryLeft(); return l ? l.ipcOpen(key) : "brak paska" }
        function close(): string { const l = barScope.primaryLeft(); return l ? l.ipcClose() : "brak paska" }
        function state(): string { const l = barScope.primaryLeft(); return l ? l.stateText() : "brak paska" }
        function pick(i: int): string { const l = barScope.primaryLeft(); return l ? l.ipcPick(i) : "brak paska" }
    }
    // wyspa: tak samo jeden handler, na pasku głównego ekranu
    function primaryIsland() {
        const bars = bars_.instances
        const b = bars.find(w => w.primary) || bars[0]
        return b ? b.islandZone : null
    }
    IpcHandler {
        target: "island"
        function toggle(): string { const i = barScope.primaryIsland(); if (!i) return "brak paska"; i.toggle(); return i.popupOpen ? "open" : "closed" }
        function tab(name: string): string { const i = barScope.primaryIsland(); if (!i) return "brak paska"; i.ipcTab(name); return name }
        function state(): string { const i = barScope.primaryIsland(); return i ? i.stateText() : "brak paska" }
    }
Variants {
id: bars_
model: Quickshell.screens
PanelWindow {
    required property var modelData
    screen: modelData
    readonly property bool primary: Screens.isMain(modelData)
    readonly property Item leftZone: left
    readonly property Item islandZone: island
    WlrLayershell.namespace: "tl-bar"
    anchors { top: true; left: true; right: true }
    implicitHeight: Theme.barHeight
    color: "transparent"

    GlassPanel { anchors.fill: parent; radius: 0; fill: Theme.barFill }

    BarLeft   { id: left; anchors { left: parent.left; verticalCenter: parent.verticalCenter; leftMargin: 10 } }
    BarIsland {
        id: island
        barScreen: modelData   // ekran od razu, przy tworzeniu paska
        anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter }
        // wyspa jest na środku: mieści się w podwójnej mniejszej odległości od środka do BarLeft/BarRight, z odstępem 12px
        maxWidth: Math.max(0, 2 * Math.min(parent.width / 2 - (left.x + left.width), right.x - parent.width / 2) - 24)
    }
    BarRight  { id: right; anchors { right: parent.right; verticalCenter: parent.verticalCenter; rightMargin: 10 } }
}
}
}
