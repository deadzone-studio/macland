// Szklane menu rozwijane spod lewej części paska (jedno okno na wszystkie menu).
// Pozycja: { label, hint, checked, enabled, run } albo { sep: true }.
// Zamyka się: klik w pozycję, Esc, klik poza paskiem i menu (HyprlandFocusGrab).
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import QtQuick
import ".."

PanelWindow {
    id: win
    property var entries: []
    property real menuX: 0
    property var barWindow: null
    property bool open: false
    signal dismiss()

    visible: open
    screen: barWindow ? barWindow.screen : null   // menu na tym ekranie, na którego pasku kliknięto
    WlrLayershell.namespace: "tl-popup"
    WlrLayershell.layer: WlrLayer.Top
    // Otwarte menu bierze klawiaturę (Esc, strzałki, Enter) niezależnie od tego, czy otworzyła je mysz, czy IPC.
    // Okno istnieje tylko gdy menu jest otwarte, więc Exclusive nie trzyma fokusu na stałe.
    WlrLayershell.keyboardFocus: win.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    anchors { top: true; left: true }
    margins { top: 4; left: Math.max(4, menuX) }
    exclusiveZone: 0
    color: "transparent"
    implicitWidth: Math.max(220, list.naturalW + 12)
    implicitHeight: list.implicitHeight + 12

    property int current: -1

    function trigger(i) {
        const e = entries[i]
        if (!e || e.sep || e.enabled === false) return
        win.dismiss()
        // akcja po zamknięciu menu, gdy klawiatura i aktywne okno wróciły do apki (dispatch działa na aktywnym oknie)
        if (e.run) { pending = e.run; runLater.restart() }
    }
    property var pending: null
    Timer { id: runLater; interval: Theme.anim; onTriggered: { const f = win.pending; win.pending = null; if (f) f() } }
    function step(d) {
        if (entries.length === 0) return
        let i = current
        for (let n = 0; n < entries.length; n++) {
            i = (i + d + entries.length) % entries.length
            const e = entries[i]
            if (!e.sep && e.enabled !== false) { current = i; return }
        }
    }

    onOpenChanged: {
        current = -1
        if (open) { body.opacity = 0; body.y = -4; appear.restart(); armGrab.restart() }
        else { armGrab.stop(); grab.active = false }
    }
    onEntriesChanged: current = -1

    // Grab włączony od razu po pokazaniu zrywa się (okno jeszcze nie zmapowane), więc czekamy chwilę.
    // Fokus i grab dopiero po zmapowaniu okna: wcześniej Hyprland zrywa grab, a fokus klawiatury trafia w próżnię.
    Timer { id: armGrab; interval: 60; onTriggered: { grab.active = win.open; win.focusKeys() } }
    onVisibleChanged: if (visible) Qt.callLater(focusKeys)
    function focusKeys() { if (win.open) { win.requestActivate && win.requestActivate(); keys.forceActiveFocus() } }
    // wybór n-tej pozycji (bez separatorów), ta sama droga co Enter
    function pick(n) {
        let k = -1
        for (let i = 0; i < entries.length; i++) if (!entries[i].sep && ++k === n) { current = i; trigger(i); return true }
        return false
    }
    HyprlandFocusGrab {
        id: grab
        // kolejność ważna: Hyprland daje klawiaturę OSTATNIEMU oknu z listy, a ma ją mieć menu, nie pasek
        windows: win.barWindow ? [win.barWindow, win] : [win]
        onCleared: if (win.open) win.dismiss()
    }

    Item {
        id: body
        width: parent.width
        height: parent.height

        ParallelAnimation {
            id: appear
            NumberAnimation { target: body; property: "opacity"; to: 1; duration: Theme.anim; easing.type: Theme.animEasing }
            NumberAnimation { target: body; property: "y"; to: 0; duration: Theme.anim; easing.type: Theme.animEasing }
        }

        GlassPanel { anchors.fill: parent; radius: Theme.radiusSmall + 6 }

        Item {
            id: keys
            anchors.fill: parent
            focus: true
            Keys.onEscapePressed: win.dismiss()
            Keys.onUpPressed: win.step(-1)
            Keys.onDownPressed: win.step(1)
            Keys.onReturnPressed: win.trigger(win.current)
            Keys.onEnterPressed: win.trigger(win.current)
        }

        Column {
            id: list
            x: 6; y: 6
            width: parent.width - 12
            readonly property real naturalW: {
                let w = 0
                for (let i = 0; i < rows.count; i++) {
                    const r = rows.itemAt(i)
                    if (r) w = Math.max(w, r.naturalWidth)
                }
                return w
            }

            Repeater {
                id: rows
                model: win.entries

                Item {
                    id: row
                    required property var modelData
                    required property int index
                    readonly property bool sep: modelData.sep === true
                    readonly property bool enabled_: !sep && modelData.enabled !== false
                    readonly property bool lit: enabled_ && win.current === index
                    readonly property real naturalWidth: sep ? 0 : 22 + name.implicitWidth + 24 + hint.implicitWidth + 10

                    width: list.width
                    height: sep ? 9 : Theme.barHeight - 8

                    Rectangle {
                        visible: row.sep
                        anchors.verticalCenter: parent.verticalCenter
                        x: 10; width: parent.width - 20; height: 1
                        color: Theme.glassStroke
                    }

                    Rectangle {
                        visible: !row.sep
                        anchors.fill: parent
                        radius: Theme.radiusSmall
                        color: Theme.glassFillStrong
                        opacity: row.lit ? 1 : 0
                    }

                    Text {
                        visible: !row.sep && row.modelData.checked === true
                        x: 8; anchors.verticalCenter: parent.verticalCenter
                        text: "✓"
                        color: Theme.text
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSmall
                    }

                    Text {
                        id: name
                        visible: !row.sep
                        x: 22; anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(implicitWidth, row.width - x - hint.implicitWidth - 24)
                        text: row.modelData.label ?? ""
                        elide: Text.ElideRight
                        color: row.enabled_ ? Theme.text : Theme.textDim
                        opacity: row.enabled_ ? 1 : 0.6
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize
                    }

                    Text {
                        id: hint
                        visible: !row.sep && text !== ""
                        anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                        text: row.modelData.hint ?? ""
                        color: Theme.textDim
                        font.family: Theme.mono
                        font.pixelSize: Theme.fontSizeSmall
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled: !row.sep
                        hoverEnabled: true
                        onEntered: if (row.enabled_) win.current = row.index
                        onExited: if (win.current === row.index) win.current = -1
                        onClicked: win.trigger(row.index)
                    }
                }
            }
        }
    }
}
