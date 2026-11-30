// Okno Spotlight: szklane pole na środku górnej 1/3 ekranu, wyniki pod nim. Tworzy je i niszczy Spotlight.qml
// (LazyLoader), ekran dostaje raz, przy tworzeniu (SpotlightState.screen), nigdy nie zmienia go na żywo.
// Strzałki wybierają, Tab skacze do następnej grupy, Enter otwiera, Esc zamyka.
import Quickshell
import Quickshell.Wayland
import QtQuick
import ".."

PanelWindow {
    id: win
    // pojawia się po utworzeniu (animacja otwarcia), znika z SpotlightState.open (animacja zamknięcia)
    property bool shown: false
    readonly property bool open: SpotlightState.open && shown
    property int current: 0
    property point lastMouse: Qt.point(-1, -1)

    function close() { SpotlightState.hide() }
    // dla IPC (Spotlight.qml)
    function setQuery(t) { field.text = t }
    readonly property string query: field.text
    readonly property var engine_: engine
    Component.onCompleted: { shown = true; field.forceActiveFocus() }

    WlrLayershell.namespace: "tl-popup"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"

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
                source: Qt.resolvedUrl("../assets/icons/search.svg")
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
}
