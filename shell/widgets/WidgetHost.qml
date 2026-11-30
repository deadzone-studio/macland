// Jeden widget na pulpicie: ładuje plik z Registry, ustawia rozmiar, w edycji trzęsie się, ma przerywaną
// obwódkę, „–” do usunięcia i przeciąganie z przyciąganiem do kratki (decyzję o miejscu podejmuje Desktop).
import QtQuick
import QtQuick.Shapes
import ".."

Item {
    id: root
    required property var entry          // { id, size, x, y } — x, y już w kratkach od lewej
    required property int index
    property bool editing: false
    property bool selected: false
    property real originX: 0
    property real originY: 0
    signal moveRequested(string id, real px, real py)   // upuszczony w pikselach (lewy górny róg), Desktop przyciąga
    signal removeRequested(string id)
    signal selectRequested(string id)

    readonly property bool dragging: dragArea.drag.active
    readonly property real homeX: originX + entry.x * (Registry.cell + Registry.gap)
    readonly property real homeY: originY + entry.y * (Registry.cell + Registry.gap)

    readonly property bool available: Registry.available(entry.id)
    visible: available
    width: Registry.width(entry.size)
    height: Registry.height(entry.size)
    x: homeX
    y: homeY
    z: dragging ? 10 : 0

    Behavior on x { enabled: !root.dragging; NumberAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }
    Behavior on y { enabled: !root.dragging; NumberAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }

    // po upuszczeniu wraca do homeX/homeY (nowych, jeśli Desktop przyjął ruch)
    function home() { x = Qt.binding(() => homeX); y = Qt.binding(() => homeY) }

    Item {
        id: wobble
        anchors.fill: parent
        transformOrigin: Item.Center

        // drgnięcie w edycji jak w macOS: małe, przesunięte w fazie między kartami
        SequentialAnimation on rotation {
            running: root.editing && !root.dragging
            loops: Animation.Infinite
            PauseAnimation { duration: Math.max(0, ((root.index || 0) * 47) % 120) }
            NumberAnimation { to: 0.7; duration: 120; easing.type: Theme.animEasing }
            NumberAnimation { to: -0.7; duration: 240; easing.type: Theme.animEasing }
            NumberAnimation { to: 0; duration: 120; easing.type: Theme.animEasing }
            onRunningChanged: if (!running) wobble.rotation = 0
        }

        Loader {
            id: loader
            anchors.fill: parent
            active: root.available
            source: root.available ? Registry.fileUrl(root.entry.id) : ""
            onLoaded: {
                item.size = Qt.binding(() => root.entry.size)
                if (item.editing !== undefined) item.editing = Qt.binding(() => root.editing)
            }
        }

        // plik widgetu jeszcze nie istnieje albo ma błąd: karta z komunikatem zamiast dziury
        WidgetCard {
            visible: root.available && loader.status === Loader.Error   // plik jest, ale ma błąd
            size: root.entry.size
            title: Registry.byId(root.entry.id) ? Registry.byId(root.entry.id).name : root.entry.id
            status: "error"
            message: I18n.t("Brak widgetu ", "Missing widget ") + (Registry.byId(root.entry.id) ? Registry.byId(root.entry.id).file : root.entry.id)
        }

        // przerywana obwódka w edycji, mocniejsza przy zaznaczonym
        Shape {
            anchors.fill: parent
            visible: root.editing
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: root.selected ? Theme.text : Theme.glassHighlight
                strokeWidth: root.selected ? 1.5 : 1
                strokeStyle: ShapePath.DashLine
                dashPattern: [4, 3]
                fillColor: "transparent"
                PathRectangle { x: -3; y: -3; width: root.width + 6; height: root.height + 6; radius: Theme.radius + 3 }
            }
        }

        MouseArea {
            id: dragArea
            anchors.fill: parent
            enabled: root.editing
            cursorShape: dragArea.drag.active ? Qt.ClosedHandCursor : Qt.OpenHandCursor
            drag.target: root
            drag.threshold: 4
            onPressed: root.selectRequested(root.entry.id)
            onReleased: {
                if (dragArea.drag.active || root.x !== root.homeX || root.y !== root.homeY)
                    root.moveRequested(root.entry.id, root.x, root.y)
                root.home()
            }
        }

        // „–” w lewym górnym rogu
        Rectangle {
            visible: root.editing
            width: 22; height: 22; radius: 11
            x: -8; y: -8
            color: removeMouse.containsMouse ? Theme.glassFillStrong : Theme.barFill
            border.width: 1
            border.color: Theme.glassStroke
            Rectangle { anchors.centerIn: parent; width: 10; height: 2; radius: 1; color: Theme.text }
            MouseArea {
                id: removeMouse
                anchors.fill: parent
                anchors.margins: -4
                hoverEnabled: true
                onClicked: root.removeRequested(root.entry.id)
            }
        }
    }
}
