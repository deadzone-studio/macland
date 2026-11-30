// Pogoda w pigułce: ikona + „8°C”. Dane z widgets/WeatherData (Open-Meteo, co 15 min, miasto tam).
// Brak danych/sieci = ukryta. Po najechaniu wysuwa się opis.
import QtQuick
import ".."
import "../widgets"

Item {
    id: root
    readonly property int temp: WeatherData.temp
    readonly property int code: WeatherData.code
    readonly property bool day: WeatherData.day
    readonly property bool ok: WeatherData.ok && !WeatherData.failed && Settings.barShowWeather   // Ustawienia > Pasek
    function iconFor(c, isDay) { return WeatherData.iconFor(c, isDay) }
    function describe(c) { return WeatherData.describe(c) }

    visible: ok
    implicitWidth: ok ? pill.width : 0
    implicitHeight: 22

    Rectangle {
        id: pill
        anchors.verticalCenter: parent.verticalCenter
        width: row.width + 16
        height: parent.height
        radius: height / 2
        color: Theme.glassFill
        border.width: 1
        border.color: Theme.glassStroke
        HoverHandler { id: hover }

        Row {
            id: row
            anchors.centerIn: parent
            spacing: 5
            RightIcon {
                anchors.verticalCenter: parent.verticalCenter
                name: root.iconFor(root.code, root.day)
                size: 14
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.temp + "°C"
                color: Theme.text
                font.family: Theme.mono
                font.pixelSize: Theme.fontSizeSmall + 1
            }
            // opis pogody wysuwa się po najechaniu
            Item {
                anchors.verticalCenter: parent.verticalCenter
                height: desc.height
                width: hover.hovered && desc.text ? desc.implicitWidth : 0
                visible: width > 0   // zwinięty nie dokłada odstępu Row
                clip: true
                Behavior on width { NumberAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }
                Text {
                    id: desc
                    text: root.describe(root.code)
                    color: Theme.textDim
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSmall
                }
            }
        }
    }
}
