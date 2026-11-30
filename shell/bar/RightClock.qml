// Data i godzina: pl „ndz 29 lis 19:53”, en „Sun Nov 29 7:53 PM”. Godzina mono.
// Po polsku własne skróty (pl_PL w Qt daje „niedz.”, a pasek ma krótkie jak w macOS), po angielsku I18n.locale.
import Quickshell
import QtQuick
import ".."

Row {
    id: root
    spacing: 6
    readonly property var days: ["ndz", "pon", "wt", "śr", "czw", "pt", "sob"]
    readonly property var months: ["sty", "lut", "mar", "kwi", "maj", "cze", "lip", "sie", "wrz", "paź", "lis", "gru"]
    readonly property bool en: I18n.lang === "en"

    SystemClock { id: clock; precision: Settings.showSeconds ? SystemClock.Seconds : SystemClock.Minutes }

    // godzina wg Ustawień: 24h („15:40”) albo 12h („3:40 PM”), opcjonalnie z sekundami
    readonly property string timeFormat: (Settings.clock24h ? "HH:mm" : "h:mm") + (Settings.showSeconds ? ":ss" : "")
                                         + (Settings.clock24h ? "" : " AP")

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: {
            const d = clock.date
            if (root.en) return I18n.locale.toString(d, "ddd MMM d")
            return root.days[d.getDay()] + " " + d.getDate() + " " + root.months[d.getMonth()]
        }
        color: Theme.text
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: I18n.locale.toString(clock.date, root.timeFormat)
        color: Theme.text
        font.family: Theme.mono
        font.pixelSize: Theme.fontSize
    }
}
