// Spotlight jak w macOS: szklane pole na środku górnej 1/3 ekranu, wyniki od razu pod nim.
// Źródła w spotlight/SpotlightSearch.qml. Strzałki wybierają, Tab skacze do następnej grupy, Enter otwiera, Esc zamyka.
// Jedno okno na cały shell (shell.qml), otwiera się na ekranie z SpotlightState.screen:
// lupa w pasku = ekran tego paska, IPC/skrót (`tools/lab-ipc.sh spotlight toggle`) = ekran z fokusem.
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import "spotlight"

PanelWindow {
    id: win
    readonly property bool open: SpotlightState.open
    property int current: 0
    property point lastMouse: Qt.point(-1, -1)

    function toggle() { SpotlightState.toggle(null) }
    function close() { SpotlightState.open = false }
    onOpenChanged: {
        if (open) {
            field.text = ""
            current = 0
            lastMouse = Qt.point(-1, -1)
            field.forceActiveFocus()
        }
    }
    onScreenChanged: if (open) field.forceActiveFocus()

    screen: SpotlightState.screen

    WlrLayershell.namespace: "tl-popup"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    visible: open || panel.opacity > 0

    SpotlightSearch {
        id: engine
        query: field.text
        onLaunched: win.close()
        onResultsChanged: win.current = Math.min(win.current, Math.max(0, results.length - 1))
    }

    // indeks pierwszego wyniku następnej/poprzedniej grupy (Tab / Shift+Tab)
    function groupJump(dir) {
        const r = engine.results
        if (r.length === 0) return
        let i = current
        const g = r[i].group
        if (dir > 0) { while (i < r.length && r[i].group === g) i++; current = i < r.length ? i : 0 }
        else {
            while (i > 0 && r[i - 1].group === g) i--          // początek bieżącej grupy
            if (i === current) { i = i > 0 ? i - 1 : r.length - 1; const g2 = r[i].group; while (i > 0 && r[i - 1].group === g2) i-- }
            current = i
        }
    }

    // klik obok panelu zamyka
    MouseArea {
        anchors.fill: parent
        enabled: win.open
        onClicked: win.close()
    }

    Item {
        id: panel
        width: Math.min(640, parent.width - 32)
        height: field.height + 24 + (list.count > 0 || empty.visible ? listBox.height + 1 : 0)
        x: (parent.width - width) / 2
        y: Math.round(parent.height / 3) - 70
        opacity: win.open ? 1 : 0
        scale: win.open ? 1 : 0.97
        Behavior on opacity { NumberAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }
        Behavior on scale { NumberAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }
        Behavior on height { NumberAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }
        clip: true

        MouseArea { anchors.fill: parent }      // klik w panel nie zamyka

        GlassPanel { anchors.fill: parent; radius: Theme.radius; fill: Theme.barFill }

        // pole wyszukiwania
        Item {
            id: fieldBox
            width: parent.width
            height: field.height + 24
            Image {
                id: lens
                anchors { left: parent.left; leftMargin: 18; verticalCenter: parent.verticalCenter }
                source: Qt.resolvedUrl("assets/icons/search.svg")
                sourceSize: Qt.size(20, 20)
                opacity: 0.7
            }
            TextInput {
                id: field
                anchors { left: lens.right; leftMargin: 12; right: spin.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                color: Theme.text
                selectionColor: Theme.glassFillStrong
                font.family: Theme.font
                font.pixelSize: Theme.fontSizeLarge + 5
                clip: true
                focus: true
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: field.text === ""
                    text: I18n.t("Szukaj w Spotlight", "Spotlight Search")
                    color: Theme.textDim
                    font: field.font
                }
                Keys.onPressed: e => {
                    const n = engine.results.length
                    if (e.key === Qt.Key_Escape) { win.close(); e.accepted = true }
                    else if (e.key === Qt.Key_Down) { if (n) win.current = (win.current + 1) % n; e.accepted = true }
                    else if (e.key === Qt.Key_Up) { if (n) win.current = (win.current - 1 + n) % n; e.accepted = true }
                    else if (e.key === Qt.Key_Tab) { win.groupJump(1); e.accepted = true }
                    else if (e.key === Qt.Key_Backtab) { win.groupJump(-1); e.accepted = true }
                    else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { engine.activate(win.current); e.accepted = true }
                }
                onTextChanged: win.current = 0
            }
            // szukanie plików w toku: trzy kropki pulsują jedną krzywą
            Row {
                id: spin
                anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter }
                spacing: 3
                opacity: engine.searchingFiles ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }
                Repeater {
                    model: 3
                    Rectangle {
                        required property int index
                        width: 4; height: 4; radius: 2
                        color: Theme.textDim
                        SequentialAnimation on opacity {
                            running: engine.searchingFiles
                            loops: Animation.Infinite
                            PauseAnimation { duration: index * 120 }
                            NumberAnimation { to: 0.2; duration: Theme.anim * 2; easing.type: Theme.animEasing }
                            NumberAnimation { to: 1; duration: Theme.anim * 2; easing.type: Theme.animEasing }
                        }
                    }
                }
            }
        }

        Rectangle {
            anchors.top: fieldBox.bottom
            width: parent.width
            height: 1
            color: Theme.glassStroke
            visible: list.count > 0 || empty.visible
        }

        // wyniki
        Item {
            id: listBox
            anchors { top: fieldBox.bottom; topMargin: 1 }
            width: parent.width
            height: empty.visible ? 56 : Math.min(list.contentHeight, 420) + 12

            ListView {
                id: list
                anchors { fill: parent; margins: 6 }
                clip: true
                model: engine.results
                currentIndex: win.current
                boundsBehavior: Flickable.StopAtBounds
                highlightMoveDuration: Theme.anim
                delegate: SpotlightRow {
                    required property var modelData
                    required property int index
                    width: ListView.view.width
                    item: modelData
                    header: index === 0 || engine.results[index - 1].group !== modelData.group
                            ? engine.groupName(modelData.group) : ""
                    current: index === win.current
                    // Qt wysyła ruch myszy także, gdy wiersze przesuwają się pod stojącym kursorem: wybór tylko przy prawdziwym ruchu
                    onHovered: p => {
                        if (win.lastMouse.x === p.x && win.lastMouse.y === p.y) return
                        if (win.lastMouse.x >= 0) win.current = index
                        win.lastMouse = p
                    }
                    onPicked: engine.activate(index)
                }
            }

            // nic nie znaleziono (pliki już przeszukane albo fraza za krótka na pliki)
            Text {
                id: empty
                anchors.centerIn: parent
                visible: field.text.trim() !== "" && engine.results.length === 0 && !engine.searchingFiles
                text: I18n.t("Brak wyników dla „", "No results for “") + field.text.trim() + I18n.t("”", "”")
                color: Theme.textDim
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
            }
        }
    }

    // sterowanie i testy: qs ipc -p <shell> call spotlight toggle | search <tekst> | key down|up|tab|enter|esc | state
    IpcHandler {
        target: "spotlight"
        function toggle(): bool { win.toggle(); return win.open }
        function search(text: string): void { if (!win.open) win.toggle(); field.text = text }
        function key(k: string): void {
            const n = engine.results.length
            if (k === "down" && n) win.current = (win.current + 1) % n
            else if (k === "up" && n) win.current = (win.current - 1 + n) % n
            else if (k === "tab") win.groupJump(1)
            else if (k === "enter") engine.activate(win.current)
            else if (k === "esc") win.close()
        }
        function state(): string {
            return JSON.stringify({ open: win.open, screen: win.screen ? win.screen.name : "", query: field.text, current: win.current, files: engine.searchingFiles,
                                    results: engine.results.map(r => r.group + ": " + r.title) })
        }
    }
}
