// Launchpad: pełny ekran nad wszystkim, rozmyte i przyciemnione tło, siatka wszystkich apek w stronach,
// szukanie u góry, kropki stron na dole. Klik = uruchom i zamknij; Esc / klik w tło = zamknij.
// Otwierają go: ikona w docku, IPC `launchpad toggle`. Otwarcie: przenikanie + lekkie przybliżenie, jedna krzywa z Theme.
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import "launchpad"
import "dock"

// Okno istnieje tylko, gdy Launchpad jest otwarty albo się zamyka (LazyLoader), a ekran dostaje raz, przy tworzeniu:
// zmiana ekranu żywego okna (QWindow::setScreen) wywracała quickshella. Otwarcie na innym ekranie = nowe okno.
Scope {
LazyLoader {
    id: loader
    active: LaunchpadState.alive
PanelWindow {
    id: lp
    WlrLayershell.namespace: "tl-popup"
    screen: LaunchpadState.screen
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: LaunchpadState.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"

    // 0 przy tworzeniu, potem idzie za stanem: Behavior animuje i otwarcie, i zamknięcie;
    // po zamknięciu (0) okno oddaje się LaunchpadState.finished() i LazyLoader je usuwa
    property real shown: 0
    Behavior on shown { NumberAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }
    onShownChanged: if (shown <= 0 && !LaunchpadState.open) LaunchpadState.finished()
    Component.onCompleted: { shown = Qt.binding(() => LaunchpadState.open ? 1 : 0); reset() }
    visible: true

    // apki: wszystkie widoczne wpisy, alfabetycznie w języku interfejsu
    readonly property var apps: {
        const list = DesktopEntries.applications.values.filter(e => !e.noDisplay && e.name);
        const seen = {};
        return list.filter(e => seen[e.id] ? false : (seen[e.id] = true))
            .sort((a, b) => a.name.localeCompare(b.name, I18n.lang));
    }

    property string query: ""
    // szukanie: nazwa zaczyna się od frazy > słowo w nazwie zaczyna się od frazy > fraza w nazwie > w nazwie ogólnej/słowach kluczowych
    readonly property var results: {
        const q = query.trim().toLowerCase();
        if (q === "") return apps;
        const scored = [];
        for (const e of apps) {
            const n = e.name.toLowerCase();
            let s = -1;
            if (n.startsWith(q)) s = 0;
            else if (n.split(/[\s\-_.]+/).some(w => w.startsWith(q))) s = 1;
            else if (n.includes(q)) s = 2;
            else if ((e.genericName || "").toLowerCase().includes(q)
                     || (e.keywords || []).some(k => k.toLowerCase().includes(q))) s = 3;
            if (s >= 0) scored.push({ e: e, s: s });
        }
        scored.sort((a, b) => a.s - b.s);
        return scored.map(x => x.e);
    }

    // siatka: tyle kolumn i wierszy, ile się mieści (max 7x5 jak w macOS)
    readonly property int cols: Math.max(3, Math.min(7, Math.floor(pages.width / 150)))
    readonly property int rows: Math.max(2, Math.min(5, Math.floor(pages.height / 140)))
    readonly property int perPage: cols * rows
    readonly property int pageCount: Math.max(1, Math.ceil(results.length / perPage))
    property int selected: -1           // wybór klawiaturą (indeks w results), -1 = brak

    function close() { LaunchpadState.open = false }
    function launch(e) { AppLaunch.launch(e); close() }
    function goPage(p) { pages.currentIndex = Math.max(0, Math.min(pageCount - 1, p)) }
    function select(i) {
        if (results.length === 0) { selected = -1; return }
        selected = Math.max(0, Math.min(results.length - 1, i));
        goPage(Math.floor(selected / perPage));
    }

    function reset() {
        lp.query = "";
        searchInput.text = "";
        lp.selected = -1;
        pages.positionViewAtBeginning();
        pages.currentIndex = 0;
        searchInput.forceActiveFocus();
    }
    // ponowne otwarcie w trakcie zamykania (to samo okno): od nowa
    Connections {
        target: LaunchpadState
        function onOpenChanged() { if (LaunchpadState.open) lp.reset() }
    }
    function setSearch(q) { searchInput.text = q; return results.length }
    readonly property int page: pages.currentIndex
    onQueryChanged: { selected = results.length > 0 && query !== "" ? 0 : -1; pages.currentIndex = 0 }

    // tło: przyciemnione szkło (rozmycie robi Hyprland dla tl-popup); klik w nie zamyka
    Rectangle {
        anchors.fill: parent
        color: Theme.barFill
        opacity: lp.shown
        MouseArea { anchors.fill: parent; onClicked: lp.close() }
    }

    Item {
        id: content
        anchors.fill: parent
        opacity: lp.shown
        scale: 1.06 - 0.06 * lp.shown
        transformOrigin: Item.Center

        // kółko myszy: strona w przód/tył (z przerwą, żeby jeden ruch nie przeskakiwał kilku stron)
        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: ev => {
                if (cooldown.running) return;
                const d = Math.abs(ev.angleDelta.y) >= Math.abs(ev.angleDelta.x) ? ev.angleDelta.y : ev.angleDelta.x;
                if (Math.abs(d) < 30) return;
                lp.goPage(pages.currentIndex + (d < 0 ? 1 : -1));
                cooldown.restart();
            }
        }
        Timer { id: cooldown; interval: 350 }

        // pole szukania
        GlassPanel {
            id: searchBox
            anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 56 }
            width: 260
            height: 32
            radius: height / 2
            fill: Theme.glassFillStrong
            highlight: false

            Image {
                id: lens
                anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                width: 14; height: 14
                sourceSize: Qt.size(28, 28)
                source: Qt.resolvedUrl("assets/icons/search.svg")
                opacity: 0.7
            }
            TextInput {
                id: searchInput
                anchors { left: lens.right; leftMargin: 8; right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                color: Theme.text
                selectionColor: Theme.glassFillStrong
                font { family: Theme.font; pixelSize: Theme.fontSize }
                clip: true
                onTextChanged: lp.query = text
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: searchInput.text === ""
                    text: I18n.t("Szukaj", "Search")
                    color: Theme.textDim
                    font: searchInput.font
                }
                Keys.onPressed: ev => {
                    const k = ev.key;
                    if (k === Qt.Key_Escape) { if (searchInput.text !== "") searchInput.text = ""; else lp.close(); ev.accepted = true }
                    else if (k === Qt.Key_Return || k === Qt.Key_Enter) {
                        const e = lp.results[lp.selected >= 0 ? lp.selected : 0];
                        if (e) lp.launch(e);
                        ev.accepted = true;
                    }
                    else if (k === Qt.Key_Right) { lp.selected < 0 ? lp.goPage(pages.currentIndex + 1) : lp.select(lp.selected + 1); ev.accepted = true }
                    else if (k === Qt.Key_Left) { lp.selected < 0 ? lp.goPage(pages.currentIndex - 1) : lp.select(lp.selected - 1); ev.accepted = true }
                    else if (k === Qt.Key_Down) { lp.select(lp.selected < 0 ? pages.currentIndex * lp.perPage : lp.selected + lp.cols); ev.accepted = true }
                    else if (k === Qt.Key_Up) { if (lp.selected >= 0) lp.select(lp.selected - lp.cols); ev.accepted = true }
                    else if (k === Qt.Key_PageDown) { lp.goPage(pages.currentIndex + 1); ev.accepted = true }
                    else if (k === Qt.Key_PageUp) { lp.goPage(pages.currentIndex - 1); ev.accepted = true }
                }
            }
        }

        // strony z siatką apek
        ListView {
            id: pages
            anchors { top: searchBox.bottom; topMargin: 40; bottom: dots.top; bottomMargin: 24; left: parent.left; right: parent.right; leftMargin: 96; rightMargin: 96 }
            orientation: ListView.Horizontal
            snapMode: ListView.SnapOneItem
            highlightRangeMode: ListView.StrictlyEnforceRange
            highlightMoveDuration: Theme.anim * 2
            boundsBehavior: Flickable.StopAtBounds
            clip: true
            model: lp.pageCount
            delegate: Item {
                id: page
                required property int index
                width: pages.width
                height: pages.height
                // klik w pustą część strony = klik w tło
                MouseArea { anchors.fill: parent; onClicked: lp.close() }
                // od lewej jak w macOS: niepełny ostatni rząd nie jest wyśrodkowany
                Grid {
                    anchors.left: parent.left
                    columns: lp.cols
                    Repeater {
                        model: lp.results.slice(page.index * lp.perPage, (page.index + 1) * lp.perPage)
                        AppTile {
                            required property var modelData
                            required property int index
                            width: pages.width / lp.cols
                            height: pages.height / lp.rows
                            entry: modelData
                            selected: lp.selected === page.index * lp.perPage + index
                            onActivated: lp.launch(modelData)
                        }
                    }
                }
            }
        }

        // nic nie pasuje
        Text {
            anchors.centerIn: pages
            visible: lp.results.length === 0
            text: lp.apps.length === 0 ? I18n.t("Brak aplikacji", "No apps")
                : I18n.t("Brak wyników dla „" + lp.query.trim() + "”", "No results for “" + lp.query.trim() + "”")
            color: Theme.textDim
            font { family: Theme.font; pixelSize: Theme.fontSizeLarge }
        }

        // kropki stron
        Row {
            id: dots
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: Theme.dockHeight + 40 }
            spacing: 10
            height: 8
            opacity: lp.pageCount > 1 ? 1 : 0
            Repeater {
                model: lp.pageCount
                Rectangle {
                    required property int index
                    width: 8; height: 8; radius: 4
                    color: pages.currentIndex === index ? Theme.text : Theme.textFaint
                    Behavior on color { ColorAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }
                    MouseArea { anchors { fill: parent; margins: -5 } onClicked: lp.goPage(parent.index) }
                }
            }
        }
    }

}
}

IpcHandler {
    target: "launchpad"
    function toggle(): string { LaunchpadState.toggle(); return LaunchpadState.open || LaunchpadState.opening ? "open" : "closed" }
    // do testów: wpisz frazę, przejdź na stronę, stan (okno istnieje tylko przy otwartym)
    function search(q: string): string { const w = loader.item; return w ? w.setSearch(q) + "" : "closed" }
    function page(n: int): string { const w = loader.item; if (!w) return "closed"; w.goPage(n); return w.page + "/" + w.pageCount }
    function state(): string {
        const w = loader.item;
        if (!w) return (LaunchpadState.open ? "open" : "closed") + " window=none";
        return (LaunchpadState.open ? "open" : "closed") + " screen=" + (w.screen ? w.screen.name : "?")
            + " apps=" + w.apps.length + " results=" + w.results.length
            + " page=" + w.page + "/" + w.pageCount + " grid=" + w.cols + "x" + w.rows
    }
}
}
