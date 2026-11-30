// Widget pogody. small: miasto, duża temperatura, opis, maks./min. medium: do tego 5 najbliższych godzin.
// Dane z WeatherData (to samo miasto co pasek). Stany: ładowanie, brak sieci, dane nieaktualne. Klik = odśwież.
// Id: weather. Ładowanie i brak sieci pokazuje WidgetCard (status), „Spróbuj ponownie” odświeża od razu.
import QtQuick
import ".."

WidgetCard {
    id: root
    readonly property bool medium: size === "medium"
    readonly property var w: WeatherData

    status: w.ok ? "ok" : (w.failed ? "error" : "loading")
    message: w.failed ? I18n.t("Brak połączenia. Ponawiam co minutę.", "No connection. Retrying every minute.") : ""
    retryable: true
    onRetry: WeatherData.refresh()

    MouseArea {
        anchors.fill: parent
        onClicked: WeatherData.refresh()
    }

    // --- dane ---
    Item {
        id: now
        visible: root.w.ok
        anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
        width: Registry.width("small") - root.padding * 2

        Row {
            id: top
            width: parent.width
            Text {
                width: parent.width - icon.width
                text: root.w.city
                elide: Text.ElideRight
                color: Theme.text
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
                font.weight: Font.DemiBold
            }
            Image {
                id: icon
                source: Qt.resolvedUrl("../assets/icons/" + root.w.iconFor(root.w.code, root.w.day) + ".svg")
                sourceSize: Qt.size(22, 22)
            }
        }
        Text {
            anchors { top: top.bottom; topMargin: 2 }
            text: root.w.temp + "°"
            color: Theme.text
            font.family: Theme.font
            font.pixelSize: Theme.fontSizeDisplay
            font.weight: Font.Light
        }
        Column {
            anchors.bottom: parent.bottom
            width: parent.width
            spacing: 1
            Text {
                width: parent.width
                text: root.w.describe(root.w.code)
                elide: Text.ElideRight
                color: Theme.text
                font.family: Theme.font
                font.pixelSize: Theme.fontSizeSmall
            }
            Text {
                width: parent.width
                text: root.w.failed
                      ? I18n.t("Nieaktualne · ", "Outdated · ") + I18n.locale.toString(root.w.updated, I18n.lang === "en" ? "h:mm AP" : "HH:mm")
                      : I18n.t("Maks. ", "H:") + root.w.high + "°  " + I18n.t("Min. ", "L:") + root.w.low + "°"
                elide: Text.ElideRight
                color: Theme.textDim
                font.family: Theme.mono
                font.pixelSize: Theme.fontSizeSmall - 1
            }
        }
    }

    // najbliższe godziny (medium)
    Rectangle {
        visible: root.medium && root.w.ok
        anchors { left: now.right; leftMargin: 12; top: parent.top; bottom: parent.bottom; topMargin: 4; bottomMargin: 4 }
        width: 1
        color: Theme.glassStroke
    }
    Row {
        visible: root.medium && root.w.ok
        anchors { left: now.right; leftMargin: 14; right: parent.right; verticalCenter: parent.verticalCenter }
        Repeater {
            model: root.w.hours
            Column {
                required property var modelData
                required property int index
                width: (root.contentWidth - now.width - 14) / 5
                spacing: 8
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: index === 0 ? I18n.t("Teraz", "Now")
                                      : I18n.locale.toString(modelData.time, I18n.lang === "en" ? "hAP" : "HH")
                    color: Theme.textDim
                    font.family: index === 0 ? Theme.font : Theme.mono
                    font.pixelSize: Theme.fontSizeSmall - 1
                }
                Image {
                    anchors.horizontalCenter: parent.horizontalCenter
                    source: Qt.resolvedUrl("../assets/icons/" + root.w.iconFor(modelData.code, modelData.day) + ".svg")
                    sourceSize: Qt.size(18, 18)
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: modelData.temp + "°"
                    color: Theme.text
                    font.family: Theme.mono
                    font.pixelSize: Theme.fontSizeSmall + 1
                }
            }
        }
    }
}
