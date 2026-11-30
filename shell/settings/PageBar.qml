// Pasek menu: zegar (24h, sekundy) i co widać po prawej. Na górze podgląd zegara tak, jak pokaże go pasek.
import Quickshell
import QtQuick
import ".."

SPage {
    id: page
    title: I18n.t("Pasek menu", "Menu Bar")

    property date now: new Date()
    Timer { interval: 1000; running: page.visible; repeat: true; triggeredOnStart: true; onTriggered: page.now = new Date() }
    // ten sam format, którego ma użyć RightClock po podpięciu
    readonly property string clockFormat: (I18n.lang === "en" ? "ddd MMM d  " : "ddd d MMM  ") + (Settings.clock24h ? "HH:mm" : "h:mm") + (Settings.showSeconds ? ":ss" : "") + (Settings.clock24h ? "" : " AP")

    SGroup {
        title: I18n.t("Zegar", "Clock")
        Item {
            width: parent.width
            height: 56
            Rectangle {
                anchors.centerIn: parent
                width: preview.implicitWidth + 28
                height: 28
                radius: Theme.radiusSmall
                color: Theme.barFill
                border.width: 1
                border.color: Theme.glassStroke
                SText {
                    id: preview
                    anchors.centerIn: parent
                    mono: true
                    font.pixelSize: Theme.fontSize
                    text: I18n.locale.toString(page.now, page.clockFormat)
                }
            }
        }
        SRow {
            label: I18n.t("Zegar 24-godzinny", "24-hour clock")
            SToggle { checked: Settings.clock24h; onToggled: v => Settings.clock24h = v }
        }
        SRow {
            label: I18n.t("Pokazuj sekundy", "Show seconds")
            SToggle { checked: Settings.showSeconds; onToggled: v => Settings.showSeconds = v }
        }
    }

    SGroup {
        title: I18n.t("Prawa strona paska", "Right side of the menu bar")
        SRow {
            label: I18n.t("Pogoda", "Weather")
            sub: Settings.weatherPlace
            SToggle { checked: Settings.barShowWeather; onToggled: v => Settings.barShowWeather = v }
        }
        SRow {
            label: I18n.t("Użytkownik", "User")
            sub: Quickshell.env("USER") || ""
            SToggle { checked: Settings.barShowUser; onToggled: v => Settings.barShowUser = v }
        }
    }
}
