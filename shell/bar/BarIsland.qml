// Środek paska: czarna wyspa jak notch (okładka, tytuł, słupki audio). Klik otwiera MusicPopup.
// Wyspa ma własne okno warstwy (tl-island) nad paskiem, bo wystaje w dół poza jego 32px.
// Bez odtwarzacza wyspa się zwija i znika (godzina jest już po prawej stronie paska).
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Services.Mpris
import QtQuick
import ".."

Item {
    id: root
    implicitWidth: 0
    implicitHeight: Theme.barHeight

    // odtwarzacz: wybrany ręcznie w zakładce Urządzenia, inaczej ten, który gra, inaczej pierwszy
    readonly property var players: Mpris.players.values
    property MprisPlayer chosen: null
    readonly property MprisPlayer player: {
        const list = root.players;
        if (root.chosen && list.indexOf(root.chosen) >= 0) return root.chosen;
        for (let i = 0; i < list.length; i++)
            if (list[i].isPlaying) return list[i];
        return list.length > 0 ? list[0] : null;
    }
    readonly property bool hasPlayer: player !== null
    property bool popupOpen: false
    onHasPlayerChanged: if (!hasPlayer) popupOpen = false
    function toggle() { root.popupOpen = !root.popupOpen; }

    readonly property int pillHeight: Theme.barHeight + 4   // wystaje 4px pod pasek
    readonly property int pad: 8

    // wolne miejsce na środku paska (liczy Bar.qml z BarLeft/BarRight); wyspa się w nim mieści
    property real maxWidth: 420
    readonly property int coverSize: 22
    readonly property int gap: 8
    // okładka + słupki, bez tytułu
    readonly property int baseWidth: pad * 2 + coverSize + gap + bars.width
    readonly property real titleRoom: Math.min(200, Math.floor(maxWidth) - baseWidth - gap)
    readonly property bool showTitle: titleRoom >= 48     // poniżej tego zostaje sama okładka + słupki
    readonly property bool fits: maxWidth >= baseWidth   // nawet to się nie mieści: wyspa znika
    readonly property bool shown: hasPlayer && fits

    // ekran paska, w którym siedzi wyspa: wyspa i popup wychodzą na tym samym ekranie
    readonly property var barScreen: root.QsWindow.window ? root.QsWindow.window.screen : null

    PanelWindow {
        id: islandWin
        screen: root.barScreen
        WlrLayershell.namespace: "tl-island"
        WlrLayershell.layer: WlrLayer.Overlay
        exclusionMode: ExclusionMode.Ignore
        anchors.top: true
        implicitWidth: Math.max(root.baseWidth, Math.min(420, Math.floor(root.maxWidth)))
        // ukryta wyspa nie ma okna, więc nie łapie kliknięć ani hovera na pasku
        visible: root.shown || pill.width > 0
        implicitHeight: root.pillHeight
        color: "transparent"
        // kliki poza pigułką idą do paska pod spodem
        mask: Region { item: pill }

        Rectangle {
            id: pill
            anchors { top: parent.top; horizontalCenter: parent.horizontalCenter }
            height: root.pillHeight
            width: root.shown ? content.implicitWidth + root.pad * 2 : 0
            opacity: root.shown ? 1 : 0
            radius: height / 2
            color: Theme.island
            clip: true
            Behavior on width { NumberAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }
            Behavior on opacity { NumberAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }

            // płaska góra: wyspa „wyrasta” z górnej krawędzi ekranu
            Rectangle {
                anchors { top: parent.top; left: parent.left; right: parent.right }
                height: parent.height / 2
                color: Theme.island
            }

            Row {
                id: content
                // treść w części pod paskiem nie ucieka: środek w pionie całej pigułki
                anchors { left: parent.left; leftMargin: root.pad; verticalCenter: parent.verticalCenter }
                spacing: root.gap

                ClippingRectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: root.coverSize
                    height: root.coverSize
                    radius: Theme.radiusSmall / 2
                    color: Theme.glassFillStrong
                    Image {
                        anchors.fill: parent
                        source: root.player ? root.player.trackArtUrl : ""
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        sourceSize: Qt.size(64, 64)
                    }
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: root.showTitle
                    width: Math.min(implicitWidth, Math.max(0, root.titleRoom))
                    elide: Text.ElideRight
                    text: root.player ? (root.player.trackTitle || root.player.identity) : ""
                    color: Theme.text
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                    font.weight: Font.Medium
                }

                IslandBars {
                    id: bars
                    anchors.verticalCenter: parent.verticalCenter
                    playing: root.player ? root.player.isPlaying : false
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                onClicked: mouse => {
                    // środkowy przycisk: pauza bez otwierania popupu
                    if (mouse.button === Qt.MiddleButton) {
                        if (root.player && root.player.canTogglePlaying) root.player.togglePlaying();
                    } else {
                        root.toggle();
                    }
                }
            }
        }
    }

    MusicPopup {
        id: popup
        screen: root.barScreen
        player: root.player
        players: root.players
        open: root.popupOpen
        grabWith: [islandWin]
        onCloseRequested: root.popupOpen = false
        onPlayerChosen: p => root.chosen = p
    }

    // sterowanie testowe: jeden IpcHandler „island” w Bar.qml woła te funkcje na wyspie paska głównego ekranu
    function ipcTab(name) {
        const n = name.toLowerCase();
        if (n === "muzyka" || n === "music") popup.selectTab("music");
        else if (n === "urządzenia" || n === "urzadzenia" || n === "devices") popup.selectTab("devices");
    }
    function stateText() {
        return JSON.stringify({
                screen: root.barScreen ? root.barScreen.name : null,
                open: root.popupOpen,
                tab: popup.tab,
                shown: root.shown,
                maxWidth: Math.round(root.maxWidth),
                pillWidth: Math.round(pill.width),
                showTitle: root.showTitle,
                player: root.player ? root.player.identity : null,
                playing: root.player ? root.player.isPlaying : false,
                title: root.player ? root.player.trackTitle : null
        });
    }
}
