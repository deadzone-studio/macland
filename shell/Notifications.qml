// Powiadomienia MacLand: dymki w prawym górnym rogu + centrum powiadomień. Stan w notifications/NotifStore.
// Serwer D-Bus startuje tylko przy wolnej nazwie org.freedesktop.Notifications (patrz NotifStore).
// IPC: qs ipc -p <shell> call notifications center | dnd on|off|toggle | clear | state
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import "notifications"

Scope {
    // --- dymki ---
    PanelWindow {
        id: toasts
        WlrLayershell.namespace: "tl-popup"
        WlrLayershell.layer: WlrLayer.Overlay
        anchors { top: true; right: true }
        margins { top: 8; right: 10 }
        exclusiveZone: 0
        implicitWidth: 356
        implicitHeight: Math.max(1, stack.implicitHeight)
        color: "transparent"
        visible: NotifStore.popups.length > 0
        mask: Region { item: stack }

        Column {
            id: stack
            width: parent.width
            spacing: 8
            move: Transition { NumberAnimation { properties: "y"; duration: Theme.anim; easing.type: Theme.animEasing } }
            Repeater {
                // najwyżej 4 naraz; reszta czeka w centrum
                // ScriptModel trzyma delegaty po obiekcie powiadomienia: nowe nie restartuje liczników starych
                model: ScriptModel { values: NotifStore.popups.slice(0, 4).map(e => e.n) }
                NotifToast {
                    required property var modelData
                    n: modelData
                }
            }
        }
    }

    NotifCenter {}

    IpcHandler {
        target: "notifications"
        function center(): void { NotifStore.centerOpen = !NotifStore.centerOpen; }
        function dnd(mode: string): string {
            NotifStore.dnd = mode === "toggle" ? !NotifStore.dnd : mode === "on";
            return NotifStore.dnd ? "on" : "off";
        }
        function clear(): void { NotifStore.clearAll(); }
        function state(): string {
            return JSON.stringify({
                active: NotifStore.active,
                reason: NotifStore.inactiveReason,
                count: NotifStore.count,
                popups: NotifStore.popups.length,
                dnd: NotifStore.dnd,
                center: NotifStore.centerOpen,
                apps: NotifStore.groups.map(g => g.app + ":" + g.items.length)
            });
        }
    }
}
