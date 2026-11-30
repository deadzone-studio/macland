// Język i region: język interfejsu (pl/en) i podgląd, jak wyglądają daty i liczby.
import QtQuick
import ".."

SPage {
    id: page
    title: I18n.t("Język i region", "Language & Region")

    property date now: new Date()
    Timer { interval: 1000; running: page.visible; repeat: true; triggeredOnStart: true; onTriggered: page.now = new Date() }

    SGroup {
        title: I18n.t("Język", "Language")
        note: I18n.t("Zmiana działa od razu we wszystkich częściach MacLand.", "Takes effect immediately across MacLand.")
        SRow {
            label: I18n.t("Język interfejsu", "Interface language")
            SSegmented {
                options: [{ value: "pl", label: "Polski" }, { value: "en", label: "English" }]
                current: I18n.lang      // bieżący (qs ipc … macland lang zmienia go bez zapisu)
                onPicked: v => { Settings.lang = v; I18n.lang = v }
            }
        }
    }

    SGroup {
        title: I18n.t("Podgląd formatów", "Format preview")
        SRow {
            label: I18n.t("Data", "Date")
            SText { mono: true; text: I18n.locale.toString(page.now, I18n.lang === "en" ? "dddd, MMMM d, yyyy" : "dddd, d MMMM yyyy") }
        }
        SRow {
            label: I18n.t("Pasek menu", "Menu bar")
            SText { mono: true; text: I18n.locale.toString(page.now, (I18n.lang === "en" ? "ddd MMM d " : "ddd d MMM ") + (Settings.clock24h ? "HH:mm" : "h:mm AP")) }
        }
        SRow {
            label: I18n.t("Liczby", "Numbers")
            SText { mono: true; text: Number(1234567.89).toLocaleString(I18n.locale, "f", 2) }
        }
        SRow {
            label: I18n.t("Pierwszy dzień tygodnia", "First day of week")
            SText { text: I18n.locale.dayName(I18n.locale.firstDayOfWeek % 7, 0) }
        }
    }
}
