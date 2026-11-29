pragma Singleton
// Język interfejsu. Domyślnie z MACLAND_LANG (pl/en), w locie: qs ipc ... call macland lang en
import Quickshell
import QtQuick

Singleton {
    property string lang: (Quickshell.env("MACLAND_LANG") || "pl") === "en" ? "en" : "pl"
    // użycie: I18n.t("Plik", "File")
    function t(pl, en) { return lang === "en" ? en : pl }
    // daty i godziny: locale.toString(date, "ddd d MMM")
    readonly property var locale: Qt.locale(lang === "en" ? "en_US" : "pl_PL")
}
