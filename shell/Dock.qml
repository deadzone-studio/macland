// Dock na dole (liquid glass). Szczegóły w dock/.
// Okno bierze rozmiar z DockContent (z zapasem na powiększone ikony), a maska ogranicza kliknięcia do belki,
// żeby przezroczysty zapas nad nią nie zasłaniał okien pod spodem.
import Quickshell
import Quickshell.Wayland
import QtQuick
import "dock"

PanelWindow {
    // dock tylko na głównym ekranie (Screens.main: ustawienie albo ekran z fokusem przy starcie)
    screen: Screens.main
    WlrLayershell.namespace: "tl-dock"
    // cała szerokość ekranu: warstwa nie zmienia szerokości w locie (dochodzące apki i powiększenie by się ucinały),
    // a i tak klika się tylko w belkę (maska), rozmycie jest tylko pod nieprzezroczystymi pikselami
    anchors { bottom: true; left: true; right: true }
    implicitHeight: content.implicitHeight
    // jak na Macu: okna kończą się nad belką (bez zapasu na powiększone ikony, ten może wystawać nad okna)
    exclusiveZone: content.reservedHeight
    color: "transparent"
    mask: Region { item: content.hitArea }

    DockContent {
        id: content
        anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter }
    }
}
