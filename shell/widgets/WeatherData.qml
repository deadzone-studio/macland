pragma Singleton
// Jedno źródło pogody dla paska (bar/RightWeather) i widgetu (widgets/WeatherWidget).
// Open-Meteo, odświeżanie co 15 min. Lokalizacja z Ustawień (Settings.weatherPlace/Lat/Lon).
import Quickshell
import QtQuick
import ".."

Singleton {
    id: root
    // Lokalizacja z Ustawień. Domyślna Warszawa ma też nazwę angielską; inne miasta jak wpisane.
    readonly property var place: ({ lat: Settings.weatherLat, lon: Settings.weatherLon })
    readonly property string city: Settings.weatherPlace === "Warszawa" ? I18n.t("Warszawa", "Warsaw") : Settings.weatherPlace

    // zmiana miejsca: stare dane nie pasują, pobierz od razu (z małym opóźnieniem, gdy lat i lon zmieniają się po kolei)
    onPlaceChanged: { ok = false; failed = false; loading = true; hours = []; placeDelay.restart() }
    Timer { id: placeDelay; interval: 300; onTriggered: root.refresh() }

    // stan
    property bool ok: false          // są dane
    property bool loading: true      // pierwsze pobieranie trwa
    property bool failed: false      // ostatnia próba się nie udała (brak sieci)
    property date updated

    // teraz
    property int temp: 0
    property int code: -1
    property bool day: true
    property int high: 0
    property int low: 0
    // najbliższe godziny: [{ time: Date, temp, code, day }]
    property var hours: []

    function iconFor(c, isDay) {
        if (c === 0) return isDay ? "w-sun" : "w-moon"
        if (c === 1 || c === 2) return isDay ? "w-cloud-sun" : "w-cloud-moon"
        if (c === 3) return "w-cloud"
        if (c === 45 || c === 48) return "w-fog"
        if ((c >= 71 && c <= 77) || c === 85 || c === 86) return "w-snow"
        if (c >= 95) return "w-storm"
        if (c >= 51) return "w-rain"
        return "w-cloud"
    }

    function describe(c) {
        if (c === 0) return I18n.t("Bezchmurnie", "Clear")
        if (c === 1) return I18n.t("Przeważnie pogodnie", "Mostly Clear")
        if (c === 2) return I18n.t("Częściowe zachmurzenie", "Partly Cloudy")
        if (c === 3) return I18n.t("Pochmurno", "Cloudy")
        if (c === 45 || c === 48) return I18n.t("Mgła", "Fog")
        if (c >= 51 && c <= 57) return I18n.t("Mżawka", "Drizzle")
        if (c === 66 || c === 67) return I18n.t("Marznący deszcz", "Freezing Rain")
        if (c >= 61 && c <= 65) return I18n.t("Deszcz", "Rain")
        if ((c >= 71 && c <= 77) || c === 85 || c === 86) return I18n.t("Śnieg", "Snow")
        if (c >= 80 && c <= 82) return I18n.t("Przelotne opady", "Showers")
        if (c >= 95) return I18n.t("Burza", "Thunderstorm")
        return ""
    }

    function refresh() {
        const xhr = new XMLHttpRequest()
        const url = "https://api.open-meteo.com/v1/forecast?latitude=" + place.lat + "&longitude=" + place.lon
                  + "&current=temperature_2m,weather_code,is_day"
                  + "&hourly=temperature_2m,weather_code,is_day&forecast_hours=7"
                  + "&daily=temperature_2m_max,temperature_2m_min&forecast_days=1"
                  + "&timezone=auto&timeformat=unixtime"
        xhr.onreadystatechange = function () {
            if (xhr.readyState !== XMLHttpRequest.DONE) return
            root.loading = false
            if (xhr.status !== 200) { root.failed = true; return }
            try {
                const j = JSON.parse(xhr.responseText)
                const cur = j.current
                root.temp = Math.round(cur.temperature_2m)
                root.code = cur.weather_code
                root.day = cur.is_day === 1
                root.high = Math.round(j.daily.temperature_2m_max[0])
                root.low = Math.round(j.daily.temperature_2m_min[0])
                const h = j.hourly, out = []
                const now = Date.now() / 1000
                for (let i = 0; i < h.time.length && out.length < 5; i++) {
                    if (h.time[i] + 3600 <= now) continue          // ta godzina już minęła
                    out.push({ time: new Date(h.time[i] * 1000), temp: Math.round(h.temperature_2m[i]),
                               code: h.weather_code[i], day: h.is_day[i] === 1 })
                }
                root.hours = out
                root.updated = new Date()
                root.ok = true
                root.failed = false
            } catch (e) {
                root.failed = true
                console.warn("WeatherData: zła odpowiedź Open-Meteo:", e)
            }
        }
        xhr.open("GET", url)
        xhr.send()
    }

    // po błędzie (np. brak sieci) próbuj co minutę, aż wróci
    Timer {
        interval: 60 * 1000
        running: root.failed
        repeat: true
        onTriggered: root.refresh()
    }

    Timer {
        interval: 15 * 60 * 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }
}
