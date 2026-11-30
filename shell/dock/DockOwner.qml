pragma Singleton
// Który dock obsługuje IPC `dock`. Przy zmianie głównego ekranu przez chwilę żyją dwa docki:
// ostatnio utworzony przejmuje target, a stary oddaje go przy usunięciu, więc target się nie dubluje.
import Quickshell
import QtQuick

Singleton {
    property var owner: null
    function claim(d) { owner = d }
    function release(d) { if (owner === d) owner = null }
}
