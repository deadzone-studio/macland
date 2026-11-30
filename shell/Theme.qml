pragma Singleton
// Wspólne tokeny liquid glass. Każdy komponent bierze kolory/rozmiary STĄD, nie wpisuje własnych.
import Quickshell
import QtQuick

Singleton {
    // szkło (alfa wypełnienia MUSI być > 0.01, inaczej plugin hyprglass uzna panel za pusty i zniknie rozmycie)
    readonly property color glassFill: Qt.rgba(1, 1, 1, Settings.glassAlpha)       // wypełnienie panelu (blur robi Hyprland)
    readonly property color glassFillStrong: Qt.rgba(1, 1, 1, 0.14) // hover / aktywny element
    readonly property color glassStroke: Qt.rgba(1, 1, 1, 0.22)     // obwódka 1px
    readonly property color glassHighlight: Qt.rgba(1, 1, 1, 0.55)  // połysk na górnej krawędzi
    readonly property color barFill: Qt.rgba(0, 0, 0, 0.30)          // pasek: przyciemnione szkło, żeby tekst był czytelny na jasnej tapecie
    readonly property color glassShade: Qt.rgba(0, 0, 0, 0.18)      // przyciemnienie dołu panelu
    readonly property color island: "#000000"                        // wyspa w środku paska jest czarna jak notch

    // tekst
    readonly property color text: "#ffffff"
    readonly property color textDim: Qt.rgba(1, 1, 1, 0.62)
    readonly property color textFaint: Qt.rgba(1, 1, 1, 0.30)   // przygaszone (dni spoza miesiąca, nieaktywne)
    readonly property color textOnLight: "#000000"            // tekst na białym (dziś w kalendarzu)
    readonly property color accent: Settings.accent        // jedyny akcent: czerwona kropka (logo F., nagrywanie)
    readonly property color dot: "#ff9f0a"           // pomarańczowa kropka w pasku

    // pismo
    readonly property string font: "Inter"
    readonly property string mono: "JetBrains Mono"
    readonly property int fontSize: 13      // tekst paska
    readonly property int fontSizeSmall: 11
    readonly property int fontSizeLarge: 17 // tytuły w popupach
    readonly property int fontSizeDisplay: 36 // duże liczby w widgetach (temperatura, godzina)

    // wymiary
    readonly property int barHeight: 32
    readonly property int dockIcon: 48
    readonly property int dockHeight: 68
    readonly property int radius: 18        // panele (dock, popupy)
    readonly property int radiusSmall: 8    // podświetlenie elementu w pasku

    // ruch: jedna krzywa dla wszystkiego
    readonly property int anim: 180
    readonly property int animEasing: Easing.OutCubic

    // tapeta (podmień plik w assets/)
    readonly property url wallpaper: Settings.wallpaperSource
}
