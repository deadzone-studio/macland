// Przypomnienia (small/medium): lista do odhaczania, dodawanie w miejscu, zapis w ~/.config/macland/reminders.json.
// Odhaczone znika po chwili (jak w macOS), w pliku zostaje z done: true.
import QtQuick
import Quickshell
import Quickshell.Io
import ".."

WidgetCard {
    id: root
    size: "medium"
    // nagłówek z licznikiem rysujemy sami (duża liczba jak w ref 04), więc bez title karty
    status: error !== "" ? "error" : (loaded ? "ok" : "loading")
    message: error !== "" ? error + " (" + path.replace(Quickshell.env("HOME"), "~") + ")" : ""

    readonly property string path: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/macland/reminders.json"

    // stan: items = [{ id, text, done, created }]
    property var items: []
    property bool loaded: false
    property string error: ""          // plik jest, ale nie da się go przeczytać: wtedy nic nie zapisujemy
    readonly property var open: items.filter(r => !r.done)

    function save() {
        if (error !== "") return;
        file.setText(JSON.stringify({ version: 1, items: items }, null, 2) + "\n");
    }
    function add(text) {
        const t = text.trim();
        if (t === "") return;
        items = items.concat([{ id: Date.now().toString(36), text: t, done: false, created: new Date().toISOString() }]);
        save();
    }
    function setDone(id, done) {
        items = items.map(r => r.id === id ? Object.assign({}, r, { done: done }) : r);
        save();
    }
    function remove(id) {
        items = items.filter(r => r.id !== id);
        save();
    }

    function startAdding() { input.visible = true; input.forceActiveFocus() }

    // do testów (wtype): reminders focus → pole dodawania bierze klawiaturę; reminders add "tekst" → dodaje od razu
    Component.onCompleted: RemindersOwner.claim(root)
    Component.onDestruction: RemindersOwner.release(root)
    IpcHandler {
        target: "reminders"
        enabled: RemindersOwner.owner === root
        function focus(): string { root.startAdding(); return input.activeFocus ? "focus" : "no focus" }
        function add(text: string): string { root.add(text); return root.open.length + "" }
        function list(): string { return root.open.map(r => r.text).join("\n") }
    }

    Process { id: mkdir; running: true; command: ["mkdir", "-p", root.path.substring(0, root.path.lastIndexOf("/"))] }

    FileView {
        id: file
        path: root.path
        watchChanges: true
        atomicWrites: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                const j = JSON.parse(text());
                root.items = Array.isArray(j) ? j : (j.items || []);
                root.error = "";
            } catch (e) {
                root.error = I18n.t("Nie da się odczytać pliku przypomnień", "Can't read the reminders file");
            }
            root.loaded = true;
        }
        onLoadFailed: err => {
            // brak pliku = pusta lista, plik powstanie przy pierwszym dodaniu
            root.items = [];
            root.error = "";
            root.loaded = true;
        }
    }

    readonly property int rowH: 22
    readonly property int hidden: Math.max(0, open.length - listArea.fit)

    Column {
        anchors.fill: parent
        spacing: 4

        // nagłówek: nazwa i liczba otwartych
        Item {
            id: head
            width: parent.width
            height: 26
            Text {
                anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                text: I18n.t("Przypomnienia", "Reminders")
                color: Theme.text
                font { family: Theme.font; pixelSize: Theme.fontSize; weight: Font.DemiBold }
            }
            Text {
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                text: root.open.length
                visible: root.error === ""
                color: Theme.text
                font { family: Theme.font; pixelSize: 26; weight: Font.Light }
            }
        }


        // lista: tylko pełne wiersze, które się mieszczą; reszta jako „+N więcej” obok dodawania (jak w macOS)
        Item {
            id: listArea
            visible: root.error === ""
            width: parent.width
            height: parent.height - head.height - addRow.height - 2 * parent.spacing
            clip: true
            readonly property int fit: Math.max(1, Math.floor(height / root.rowH))
            Column {
                width: parent.width
                Repeater {
                    model: root.open.slice(0, listArea.fit)
                    ReminderRow {
                        required property var modelData
                        width: listArea.width
                        height: root.rowH
                        reminder: modelData
                        onCompleted: root.setDone(modelData.id, true)
                        onRemoved: root.remove(modelData.id)
                    }
                }
            }

            // pusto: konkret zamiast pustej plamy
            Text {
                anchors.centerIn: parent
                visible: root.loaded && root.open.length === 0 && !input.visible
                text: root.items.length > 0 ? I18n.t("Wszystko zrobione", "All done") : I18n.t("Brak przypomnień", "No reminders")
                color: Theme.textDim
                font { family: Theme.font; pixelSize: Theme.fontSize }
            }
        }

        // dodawanie: klik w wiersz zamienia go w pole tekstowe, Enter zapisuje, Esc anuluje
        Item {
            id: addRow
            visible: root.error === ""
            width: parent.width
            height: root.rowH

            Text {
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                visible: root.hidden > 0 && !input.visible
                text: "+" + root.hidden + " " + I18n.t("więcej", "more")
                color: Theme.textDim
                font { family: Theme.mono; pixelSize: Theme.fontSizeSmall }
            }

            Row {
                visible: !input.visible
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8
                Text {
                    text: "+"
                    color: addArea.containsMouse ? Theme.text : Theme.textDim
                    font { family: Theme.font; pixelSize: 16 }
                    anchors.verticalCenter: parent.verticalCenter
                }
                Text {
                    text: root.size === "small" ? I18n.t("Dodaj", "Add") : I18n.t("Dodaj przypomnienie", "Add a reminder")
                    color: addArea.containsMouse ? Theme.text : Theme.textDim
                    font { family: Theme.font; pixelSize: Theme.fontSize }
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
            MouseArea {
                id: addArea
                anchors.fill: parent
                visible: !input.visible
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.startAdding()
            }

            Rectangle {
                anchors.fill: parent
                visible: input.visible
                radius: Theme.radiusSmall
                color: Theme.glassFillStrong
                border.width: 1
                border.color: Theme.glassStroke
            }
            TextInput {
                id: input
                visible: false
                anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                verticalAlignment: TextInput.AlignVCenter
                color: Theme.text
                selectionColor: Theme.glassFillStrong
                font { family: Theme.font; pixelSize: Theme.fontSize }
                clip: true
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: input.text === ""
                    text: I18n.t("Nowe przypomnienie", "New reminder")
                    color: Theme.textDim
                    font: input.font
                }
                Keys.onReturnPressed: { root.add(text); text = ""; visible = false }
                Keys.onEnterPressed: { root.add(text); text = ""; visible = false }
                Keys.onEscapePressed: { text = ""; visible = false }
                onActiveFocusChanged: if (!activeFocus && text === "") visible = false
                // okno pulpitu ma klawiaturę OnDemand (dopiero po kliknięciu); na czas pisania prosimy o nią wprost,
                // jeśli Desktop.qml ma `keyboardWanted` (inaczej działa samo kliknięcie w pole)
                onVisibleChanged: {
                    const w = QsWindow.window;
                    if (w && w.keyboardWanted !== undefined) w.keyboardWanted = visible;
                }
            }
        }
    }

}
