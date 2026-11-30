// Pogoda: miasto z geokodowania Open-Meteo. Wpisz nazwę, Enter, wybierz z listy. Na górze bieżąca lokalizacja z temperaturą.
import QtQuick
import ".."

SPage {
    id: page
    title: I18n.t("Pogoda", "Weather")

    property var results: []
    property string phase: "idle"     // idle | loading | done | error
    property string nowText: ""

    function search() {
        const q = field.text.trim()
        if (q.length < 2) return
        phase = "loading"
        const xhr = new XMLHttpRequest()
        xhr.onreadystatechange = function () {
            if (xhr.readyState !== XMLHttpRequest.DONE) return
            if (xhr.status !== 200) { page.phase = "error"; page.results = []; return }
            try {
                page.results = JSON.parse(xhr.responseText).results || []
                page.phase = "done"
            } catch (e) { page.phase = "error"; page.results = [] }
        }
        xhr.open("GET", "https://geocoding-api.open-meteo.com/v1/search?count=8&format=json&language=" + I18n.lang + "&name=" + encodeURIComponent(q))
        xhr.send()
    }
    function pick(r) {
        Settings.weatherPlace = r.name
        Settings.weatherLat = Math.round(r.latitude * 100) / 100
        Settings.weatherLon = Math.round(r.longitude * 100) / 100
        results = []
        phase = "idle"
        field.text = ""
    }
    // temperatura w wybranym miejscu, żeby od razu było widać, że lokalizacja działa
    function refreshNow() {
        nowText = ""
        const xhr = new XMLHttpRequest()
        xhr.onreadystatechange = function () {
            if (xhr.readyState !== XMLHttpRequest.DONE) return
            if (xhr.status !== 200) { page.nowText = I18n.t("brak połączenia", "offline"); return }
            try { page.nowText = Math.round(JSON.parse(xhr.responseText).current.temperature_2m) + "°C" } catch (e) { page.nowText = "" }
        }
        xhr.open("GET", "https://api.open-meteo.com/v1/forecast?current=temperature_2m&latitude=" + Settings.weatherLat + "&longitude=" + Settings.weatherLon)
        xhr.send()
    }
    Connections {
        target: Settings
        function onWeatherLatChanged() { page.refreshNow() }
        function onWeatherLonChanged() { page.refreshNow() }
    }
    onVisibleChanged: if (visible) refreshNow()
    Component.onCompleted: { refreshNow(); field.focusInput() }

    SGroup {
        title: I18n.t("Lokalizacja", "Location")
        SRow {
            label: Settings.weatherPlace
            sub: Settings.weatherLat.toFixed(2) + ", " + Settings.weatherLon.toFixed(2)
            SText { text: page.nowText; mono: true; font.pixelSize: Theme.fontSizeLarge }
        }
    }

    SGroup {
        title: I18n.t("Zmień miasto", "Change city")
        note: I18n.t("Dane: Open-Meteo. Pogoda w pasku odświeża się co 15 minut.", "Data: Open-Meteo. The menu bar weather refreshes every 15 minutes.")
        SRow {
            label: ""
            Row {
                spacing: 8
                SField {
                    id: field
                    width: 300
                    searchIcon: true
                    placeholder: I18n.t("Nazwa miasta, np. Kraków", "City name, e.g. London")
                    onAccepted: page.search()
                }
                SButton { text: I18n.t("Szukaj", "Search"); enabled: field.text.trim().length >= 2 && page.phase !== "loading"; onClicked: page.search() }
            }
        }
        SRow {
            visible: page.phase === "loading" || page.phase === "error" || (page.phase === "done" && page.results.length === 0)
            label: page.phase === "loading" ? I18n.t("Szukam…", "Searching…")
                 : page.phase === "error" ? I18n.t("Brak połączenia z Open-Meteo. Spróbuj ponownie.", "Can't reach Open-Meteo. Try again.")
                 : I18n.t("Nie znaleziono takiego miejsca.", "No matching place found.")
        }
        Repeater {
            model: page.results
            SRow {
                required property var modelData
                label: modelData.name
                sub: [modelData.admin1, modelData.country].filter(x => x).join(", ")
                Row {
                    spacing: 10
                    SText { mono: true; dim: true; text: modelData.latitude.toFixed(2) + ", " + modelData.longitude.toFixed(2); anchors.verticalCenter: parent.verticalCenter }
                    SButton { text: I18n.t("Wybierz", "Select"); onClicked: page.pick(modelData) }
                }
            }
        }
    }
}
