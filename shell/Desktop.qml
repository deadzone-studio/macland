// Pulpit z widgetami: warstwa Bottom (nad tapetą, pod oknami), cały ekran pod paskiem.
// Klikalne tylko karty, nagłówek i pusty stan (maska); w edycji całe okno, żeby przeciągać i mieć panel.
// Układ: ~/.config/macland/widgets.json  { "widgets": [ { id, size, x, y } ] }, x/y w kratkach Registry.
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Shapes
import "widgets"

// Widgety tylko na głównym ekranie. Okno kluczowane ekranem (Variants po Screens.mainModel): zmiana głównego
// ekranu tworzy nowe okno, stare znika — `screen` żywego okna nigdy się nie zmienia.
Scope {
Variants {
model: Screens.mainModel
PanelWindow {
    id: desk
    required property var modelData
    screen: modelData
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "tl-widgets"
    // OnDemand: pole „Dodaj przypomnienie” i inne TextInput w widgetach dostają klawiaturę po kliknięciu
    // widget z otwartym polem tekstowym (Przypomnienia) ustawia keyboardWanted: wtedy klawiatura na wyłączność,
    // także gdy otwarte jest okno aplikacji; poza tym OnDemand (klawiatura po kliknięciu)
    property bool keyboardWanted: false
    WlrLayershell.keyboardFocus: keyboardWanted ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    visible: Settings.widgetsVisible       // Ustawienia → Widgety → Pokazuj widgety

    property bool editing: false
    property string selectedId: ""
    property var layout: []            // znormalizowany: x >= 0, w siatce, bez nakładania
    property var raw: null             // wczytany z pliku (albo domyślny), zanim okno zna swój rozmiar

    // --- siatka ---------------------------------------------------------------
    readonly property int step: Registry.cell + Registry.gap
    readonly property int originX: 24
    readonly property int originY: 64                     // pod nagłówkiem „Widgety”
    readonly property int bottomReserve: Theme.dockHeight + 24
    readonly property int cols: Math.max(4, Math.floor((width - originX * 2 + Registry.gap) / step))
    readonly property int rows: Math.max(4, Math.floor((height - originY - bottomReserve + Registry.gap) / step))

    function copy(l) { return l.map(e => ({ id: e.id, size: e.size, x: e.x, y: e.y })) }
    function fits(l, x, y, size, exceptId) {
        const w = Registry.cols(size), h = Registry.rows(size)
        if (x < 0 || y < 0 || x + w > cols || y + h > rows) return false
        return !l.some(e => e.id !== exceptId
            && x < e.x + Registry.cols(e.size) && e.x < x + w
            && y < e.y + Registry.rows(e.size) && e.y < y + h)
    }
    // pierwsze wolne miejsce: kolumnami od lewej, w kolumnie od góry (jak układ ref 04)
    function findSpot(l, size, exceptId) {
        for (let x = 0; x < cols; x++)
            for (let y = 0; y < rows; y++)
                if (fits(l, x, y, size, exceptId)) return { x: x, y: y }
        return null
    }
    function normalize(src) {
        const out = []
        for (const e0 of src) {
            if (!e0 || !Registry.byId(e0.id) || out.some(o => o.id === e0.id)) continue
            const size = Registry.allows(e0.id, e0.size) ? e0.size : Registry.defaultSize(e0.id)
            let x = Math.round(e0.x ?? 0), y = Math.round(e0.y ?? 0)
            if (x < 0) x = cols + x                     // od prawej krawędzi siatki
            const e = { id: e0.id, size: size, x: x, y: y }
            if (!fits(out, e.x, e.y, e.size, e.id)) {
                const s = findSpot(out, e.size, e.id)
                if (!s) continue                         // nie mieści się na tym ekranie
                e.x = s.x; e.y = s.y
            }
            out.push(e)
        }
        return out
    }
    function apply() {
        if (raw === null || width <= 0 || height <= 0) return
        layout = normalize(raw)
    }
    // karty w ListModel po id: ruch i zmiana rozmiaru nie tworzą widgetu od nowa (zostaje jego stan)
    ListModel { id: cards }
    onLayoutChanged: {
        const ids = layout.map(e => e.id)
        for (let i = cards.count - 1; i >= 0; i--) if (!ids.includes(cards.get(i).wid)) cards.remove(i)
        for (const id of ids) {
            let have = false
            for (let i = 0; i < cards.count; i++) if (cards.get(i).wid === id) have = true
            if (!have) cards.append({ wid: id })
        }
    }
    function entryOf(id) { return layout.find(e => e.id === id) || { id: id, size: "small", x: 0, y: 0 } }
    onWidthChanged: apply()
    onHeightChanged: apply()

    // --- zapis ------------------------------------------------------------------
    readonly property string configDir: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/macland"
    FileView {
        id: file
        path: desk.configDir + "/widgets.json"
        printErrors: false
        onLoaded: {
            try {
                const j = JSON.parse(text())
                desk.raw = Array.isArray(j.widgets) ? j.widgets : Registry.defaultLayout
            } catch (e) {
                console.warn("widgets.json: zły JSON, biorę układ domyślny")
                desk.raw = Registry.defaultLayout
            }
            desk.apply()
        }
        onLoadFailed: { desk.raw = Registry.defaultLayout; desk.apply() }
    }
    function commit(l) {
        layout = l
        raw = copy(l)
        Quickshell.execDetached(["mkdir", "-p", configDir])
        file.setText(JSON.stringify({ widgets: copy(l) }, null, 2) + "\n")
    }

    // --- operacje (wspólne dla myszy i IPC) ---------------------------------------------
    function add(id, size) {
        if (!Registry.byId(id)) return "nieznany widget: " + id
        if (!Registry.available(id)) return "brak pliku widgetu: " + Registry.byId(id).file
        if (layout.some(e => e.id === id)) return "już jest: " + id
        // pusty rozmiar = domyślny; niedozwolony odrzucamy (jak resize), zamiast po cichu zmieniać
        if (size && !Registry.allows(id, size)) return "rozmiar niedozwolony: " + size + " (" + Registry.byId(id).sizes.join(", ") + ")"
        const sz = size || Registry.defaultSize(id)
        const s = findSpot(layout, sz, "")
        if (!s) return "brak miejsca na " + id + " " + sz
        const l = copy(layout); l.push({ id: id, size: sz, x: s.x, y: s.y })
        commit(l); selectedId = id
        return "ok"
    }
    function remove(id) {
        if (!layout.some(e => e.id === id)) return "nie ma: " + id
        commit(copy(layout).filter(e => e.id !== id))
        if (selectedId === id) selectedId = ""
        return "ok"
    }
    function moveTo(id, x, y) {
        const e = layout.find(e => e.id === id)
        if (!e) return "nie ma: " + id
        if (!fits(layout, x, y, e.size, id)) return "zajęte albo poza siatką: " + x + "," + y
        commit(copy(layout).map(o => o.id === id ? { id: o.id, size: o.size, x: x, y: y } : o))
        return "ok"
    }
    function resize(id, size) {
        const e = layout.find(e => e.id === id)
        if (!e) return "nie ma: " + id
        if (!Registry.allows(id, size)) return "rozmiar niedozwolony: " + size
        let x = e.x, y = e.y
        if (!fits(layout, x, y, size, id)) {
            const s = findSpot(layout, size, id)
            if (!s) return "brak miejsca na " + size
            x = s.x; y = s.y
        }
        commit(copy(layout).map(o => o.id === id ? { id: o.id, size: size, x: x, y: y } : o))
        return "ok"
    }
    // upuszczenie myszą: najbliższa kratka; zajęta = karta wraca na miejsce
    function drop(id, px, py) {
        moveTo(id, Math.round((px - originX) / step), Math.round((py - originY) / step))
    }
    function setEditing(on) { editing = on; if (!on) selectedId = "" }

    IpcHandler {
        target: "widgets"
        function edit(on: bool): string { desk.setEditing(on); return desk.editing ? "edycja" : "pulpit" }
        function add(id: string, size: string): string { return desk.add(id, size) }
        function remove(id: string): string { return desk.remove(id) }
        function move(id: string, x: int, y: int): string { return desk.moveTo(id, x, y) }
        function resize(id: string, size: string): string { return desk.resize(id, size) }
        function list(): string {
            return (desk.editing ? "[edycja] " : "") + "siatka " + desk.cols + "x" + desk.rows + ": "
                + (desk.layout.length ? desk.layout.map(e => e.id + " " + e.size + " " + e.x + "," + e.y).join("; ") : "pusto")
        }
    }

    // --- maska wejścia: poza edycją tylko karty, nagłówek, pusty stan ---------------------------
    mask: desk.editing ? null : inputMask
    Region {
        id: inputMask
        regions: [headerRegion, emptyRegion].concat(cardRegions.instances)
    }
    Region { id: headerRegion; item: header }
    Region { id: emptyRegion; item: emptyFrame.visible ? emptyFrame : null }
    Variants {
        id: cardRegions
        model: desk.layout.filter(e => Registry.available(e.id))
        Region {
            required property var modelData
            x: desk.originX + modelData.x * desk.step - 10
            y: desk.originY + modelData.y * desk.step - 10
            width: Registry.width(modelData.size) + 20
            height: Registry.height(modelData.size) + 20
        }
    }

    // --- widok --------------------------------------------------------------------------
    // klik w tło w edycji zdejmuje zaznaczenie
    MouseArea {
        anchors.fill: parent
        enabled: desk.editing
        onClicked: desk.selectedId = ""
    }

    Row {
        id: header
        x: desk.originX; y: 22
        spacing: 12
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: I18n.t("Widgety", "Widgets")
            color: Theme.text
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            font.weight: Font.DemiBold
        }
        // w edycji „Gotowe” jest w panelu na dole, tu przycisk znika
        Rectangle {
            visible: !desk.editing
            anchors.verticalCenter: parent.verticalCenter
            width: editText.implicitWidth + 24; height: 26
            radius: 13
            color: editMouse.containsMouse ? Theme.glassFillStrong : Theme.barFill
            border.width: 1
            border.color: Theme.glassStroke
            Text {
                id: editText
                anchors.centerIn: parent
                text: I18n.t("Edytuj widgety", "Edit Widgets")
                color: Theme.text
                font.family: Theme.font
                font.pixelSize: Theme.fontSizeSmall
            }
            MouseArea { id: editMouse; anchors.fill: parent; hoverEnabled: true; onClicked: desk.setEditing(!desk.editing) }
        }
    }

    // pusty pulpit (ref 06): przerywana ramka w miejscu pierwszego widgetu
    Item {
        id: emptyFrame
        visible: desk.raw !== null && !desk.layout.some(e => Registry.available(e.id)) && !desk.editing
        x: desk.originX; y: desk.originY
        width: Registry.width("medium"); height: Registry.height("small")
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: emptyMouse.containsMouse ? Theme.text : Theme.glassHighlight
                strokeWidth: 1
                strokeStyle: ShapePath.DashLine
                dashPattern: [4, 3]
                fillColor: "transparent"
                PathRectangle { x: 0.5; y: 0.5; width: emptyFrame.width - 1; height: emptyFrame.height - 1; radius: Theme.radius }
            }
        }
        Column {
            anchors.centerIn: parent
            spacing: 4
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "+"
                color: Theme.text
                font.family: Theme.font
                font.pixelSize: Theme.fontSizeLarge + 6
                font.weight: Font.Light
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: I18n.t("Miejsce na twój dzień.", "A little space for your day.")
                color: Theme.text
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: I18n.t("Dodaj widgety", "Add widgets")
                color: Theme.textDim
                font.family: Theme.font
                font.pixelSize: Theme.fontSizeSmall
            }
        }
        MouseArea { id: emptyMouse; anchors.fill: parent; hoverEnabled: true; onClicked: desk.setEditing(true) }
    }

    Repeater {
        model: cards
        WidgetHost {
            required property string wid
            entry: desk.entryOf(wid)
            originX: desk.originX
            originY: desk.originY
            editing: desk.editing
            selected: desk.selectedId === wid
            onMoveRequested: (id, px, py) => desk.drop(id, px, py)
            onRemoveRequested: id => desk.remove(id)
            onSelectRequested: id => desk.selectedId = id
        }
    }

    // panel edycji w osobnej warstwie NAD widgetami (tl-popup, Top): widget na dolnych wierszach nie wchodzi
    // na panel, tylko jest pod nim rozmyty; dolne wiersze siatki zostają do użytku
    LazyLoader {
    active: desk.editing && desk.visible
    PanelWindow {
        id: editWin
        screen: desk.modelData
        WlrLayershell.namespace: "tl-popup"
        WlrLayershell.layer: WlrLayer.Top
        anchors { bottom: true }
        margins { bottom: 16 }
        exclusiveZone: 0
        color: "transparent"
        implicitWidth: panel.implicitWidth
        implicitHeight: panel.implicitHeight

        EditPanel {
            id: panel
            anchors.fill: parent
            maxWidth: desk.width - 32
            placed: desk.layout.map(e => e.id)
            selectedId: desk.selectedId
            selectedSize: (desk.layout.find(e => e.id === desk.selectedId) || {}).size || ""
            onAddRequested: id => desk.add(id, "")
            onResizeRequested: (id, size) => desk.resize(id, size)
            onDoneRequested: desk.setEditing(false)
        }
    }
    }
}
}
}
