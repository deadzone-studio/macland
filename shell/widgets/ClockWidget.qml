// Widget zegara (id: clock). small: tarcza analogowa (ref 04). medium: tarcza + dzień, godzina cyfrowo (mono), numer tygodnia.
import Quickshell
import QtQuick
import ".."

WidgetCard {
    id: root
    readonly property bool medium: size === "medium"

    SystemClock { id: clock; precision: SystemClock.Seconds }

    // numer tygodnia wg ISO 8601 (poniedziałek, tydzień z pierwszym czwartkiem)
    function isoWeek(d) {
        const t = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()))
        const day = t.getUTCDay() || 7
        t.setUTCDate(t.getUTCDate() + 4 - day)
        const y0 = new Date(Date.UTC(t.getUTCFullYear(), 0, 1))
        return Math.ceil(((t - y0) / 86400000 + 1) / 7)
    }

    ClockDial {
        id: dial
        anchors.verticalCenter: parent.verticalCenter
        width: root.contentHeight
        height: width
        time: clock.date
    }

    Column {
        visible: root.medium
        anchors { left: dial.right; leftMargin: 18; right: parent.right; rightMargin: 2; verticalCenter: parent.verticalCenter }
        spacing: 2

        Text {
            width: parent.width
            // pl „poniedziałek, 30 lis”, en „Monday, Nov 30”
            text: I18n.locale.toString(clock.date, I18n.lang === "en" ? "dddd, MMM d" : "dddd, d MMM")
            elide: Text.ElideRight
            color: Theme.textDim
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
        }
        Row {
            spacing: 6
            Text {
                id: bigTime
                // 24h/12h z Ustawień. „h” bez „AP” w tym samym formacie Qt liczy po 24h, więc bierzemy całość i odcinamy AM/PM
                text: Settings.clock24h ? I18n.locale.toString(clock.date, "HH:mm")
                                        : I18n.locale.toString(clock.date, "h:mm AP").split(" ")[0]
                color: Theme.text
                font.family: Theme.mono
                font.pixelSize: Theme.fontSizeDisplay
                font.weight: Font.Medium
            }
            Text {
                visible: !Settings.clock24h
                anchors.baseline: bigTime.baseline
                text: I18n.locale.toString(clock.date, "AP")
                color: Theme.text
                font.family: Theme.mono
                font.pixelSize: Theme.fontSizeLarge
            }
        }
        Text {
            text: I18n.t("Tydzień ", "Week ") + root.isoWeek(clock.date)
            color: Theme.textDim
            font.family: Theme.font
            font.pixelSize: Theme.fontSizeSmall
        }
    }
}
