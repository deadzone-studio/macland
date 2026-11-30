// Baza każdego widgetu pulpitu: szklana karta w rozmiarze z siatki Registry.
// Użycie w widgecie:
//   WidgetCard {
//       title: I18n.t("Pogoda", "Weather")       // opcjonalny nagłówek (pusty = brak)
//       status: ok ? "ok" : "error"              // "ok" | "loading" | "empty" | "error"
//       message: I18n.t("Brak sieci", "Offline")  // tekst dla stanów innych niż "ok"
//       Text { ... }                              // treść: dzieci trafiają do obszaru pod nagłówkiem
//   }
// `size` ustawia WidgetHost; w treści czytaj `size`, `compact` (small) i wymiary `contentWidth/contentHeight`.
import QtQuick
import ".."

Item {
    id: root
    property string size: "small"
    property string title: ""
    property string status: "ok"
    property string message: ""
    property bool retryable: false          // przy "error": pokazuje „Spróbuj ponownie” i emituje retry()
    property color fill: Theme.barFill       // przyciemnione szkło, jak pasek: tekst czytelny na jasnej tapecie
    property int padding: 14
    property bool editing: false             // ustawia WidgetHost; w edycji treść nie łapie myszy

    readonly property bool compact: size === "small"
    readonly property real contentWidth: body.width
    readonly property real contentHeight: body.height
    default property alias content: body.data
    signal retry()

    implicitWidth: Registry.width(size)
    implicitHeight: Registry.height(size)
    width: implicitWidth
    height: implicitHeight

    Behavior on width { NumberAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }
    Behavior on height { NumberAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }

    GlassPanel {
        anchors.fill: parent
        radius: Theme.radius
        fill: root.fill
    }

    Text {
        id: head
        visible: root.title !== ""
        x: root.padding; y: root.padding - 2
        width: parent.width - root.padding * 2
        text: root.title
        elide: Text.ElideRight
        color: Theme.textDim
        font.family: Theme.font
        font.pixelSize: Theme.fontSizeSmall
        font.weight: Font.DemiBold
    }

    Item {
        id: body
        x: root.padding
        y: head.visible ? head.y + head.height + 6 : root.padding
        width: parent.width - root.padding * 2
        height: parent.height - y - root.padding
        visible: root.status === "ok"
        enabled: !root.editing
        clip: true
    }

    // stany: ładowanie, pusto, błąd — zamiast treści, w miejscu treści
    Column {
        visible: root.status !== "ok"
        anchors.centerIn: body
        width: body.width
        spacing: 6

        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            maximumLineCount: root.compact ? 3 : 2
            elide: Text.ElideRight
            text: root.message !== "" ? root.message
                : root.status === "loading" ? I18n.t("Wczytywanie…", "Loading…")
                : root.status === "error" ? I18n.t("Nie udało się wczytać", "Couldn’t load")
                : I18n.t("Nic tu jeszcze nie ma", "Nothing here yet")
            color: Theme.textDim
            font.family: Theme.font
            font.pixelSize: Theme.fontSizeSmall
        }
        Text {
            visible: root.status === "error" && root.retryable
            anchors.horizontalCenter: parent.horizontalCenter
            text: I18n.t("Spróbuj ponownie", "Try Again")
            color: Theme.text
            font.family: Theme.font
            font.pixelSize: Theme.fontSizeSmall
            font.underline: retryMouse.containsMouse
            MouseArea {
                id: retryMouse
                anchors.fill: parent
                anchors.margins: -4
                hoverEnabled: true
                enabled: !root.editing
                cursorShape: Qt.PointingHandCursor
                onClicked: root.retry()
            }
        }
    }
}
