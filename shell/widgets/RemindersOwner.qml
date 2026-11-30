pragma Singleton
// Który widget Przypomnień obsługuje IPC `reminders`. Przy przenoszeniu pulpitu między ekranami przez chwilę żyją
// dwa widgety: ostatnio utworzony przejmuje target, a stary go oddaje, więc target nigdy się nie dubluje.
import Quickshell
import QtQuick

Singleton {
    property var owner: null
    function claim(w) { owner = w }
    function release(w) { if (owner === w) owner = null }
}
