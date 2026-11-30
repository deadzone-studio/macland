// Popup muzyki pod wyspą (ref 12): zakładki Muzyka/Urządzenia, okładka, sterowanie, postęp, data.
// Otwiera go BarIsland. Zamyka: klik poza nim (HyprlandFocusGrab), Esc, krzyżyk.
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import Quickshell.Services.Mpris
import QtQuick
import "bar"

PanelWindow {
    id: win
    property MprisPlayer player: null
    property var players: []
    property bool open: false
    property var grabWith: []
    signal closeRequested()
    signal playerChosen(var p)

    property string tab: "music"   // music | devices
    property bool shown: false
    readonly property int pad: 18

    WlrLayershell.namespace: "tl-popup"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    anchors.top: true
    margins.top: 10
    exclusiveZone: 0
    implicitWidth: 360
    // wysokość panelu animowana przy zmianie zakładki; okno trzyma większy rozmiar do końca animacji,
    // żeby nie zmieniać rozmiaru warstwy w każdej klatce przy zwijaniu
    readonly property real targetH: body.implicitHeight + pad * 2
    property real panelH: targetH
    property real holdH: 0
    Behavior on panelH { NumberAnimation { id: hAnim; duration: Theme.anim; easing.type: Theme.animEasing } }
    onTargetHChanged: holdH = Math.max(holdH, panelH, targetH)
    Connections { target: hAnim; function onRunningChanged() { if (!hAnim.running) win.holdH = 0; } }
    implicitHeight: Math.ceil(hAnim.running ? Math.max(holdH, targetH) : targetH)
    mask: Region { item: frame }
    color: "transparent"
    visible: shown

    onOpenChanged: {
        if (open) { tab = "music"; shown = true; }
        else hideTimer.restart();
    }
    // okno powstaje (LazyLoader w BarIsland) już otwarte: `entered` daje klatkę na wjazd z animacją
    property bool entered: false
    Component.onCompleted: { shown = open; Qt.callLater(() => win.entered = true); }
    // okno znika dopiero po animacji zwijania
    Timer { id: hideTimer; interval: Theme.anim; onTriggered: if (!win.open) win.shown = false }

    HyprlandFocusGrab {
        active: win.open
        windows: [win].concat(win.grabWith)
        onCleared: win.closeRequested()
    }

    // pozycję czytamy tylko z żywego odtwarzacza, który ją obsługuje, i tylko przy otwartym popupie:
    // po zamknięciu apki (np. Zen) obiekt MPRIS chwilę jeszcze istnieje, a zapytanie D-Bus o Position sypie WARN-ami
    readonly property bool playerAlive: player !== null && players.indexOf(player) >= 0
    readonly property bool canReadPos: open && playerAlive && player.positionSupported
                                       && player.playbackState !== MprisPlaybackState.Stopped

    // pozycja z MPRIS nie odświeża się sama
    Timer {
        running: win.canReadPos && win.player.isPlaying
        interval: 1000
        repeat: true
        onTriggered: if (win.canReadPos) win.player.positionChanged()
    }

    // klik w zakładkę i IpcHandler w BarIsland idą tędy
    function selectTab(t) { win.tab = t; }

    function fmt(sec) {
        if (!isFinite(sec) || sec < 0) sec = 0;
        const s = Math.floor(sec);
        return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0");
    }

    Item {
        id: frame
        anchors { left: parent.left; right: parent.right; top: parent.top }
        height: win.panelH
        clip: true
        focus: true
        Keys.onEscapePressed: win.closeRequested()

        opacity: win.open && win.entered ? 1 : 0
        scale: win.open && win.entered ? 1 : 0.94
        transformOrigin: Item.Top
        Behavior on opacity { NumberAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }
        Behavior on scale { NumberAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }

        GlassPanel { anchors.fill: parent; radius: Theme.radius }

        Column {
            id: body
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: win.pad }
            spacing: 16

            // nagłówek: zakładki + zamknij
            Item {
                width: parent.width
                height: 24
                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 14
                    Repeater {
                        model: [{ id: "music", label: I18n.t("Muzyka", "Music") }, { id: "devices", label: I18n.t("Urządzenia", "Devices") }]
                        Text {
                            required property var modelData
                            text: modelData.label
                            color: win.tab === modelData.id ? Theme.text : Theme.textDim
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize
                            font.weight: win.tab === modelData.id ? Font.DemiBold : Font.Normal
                            MouseArea {
                                anchors.fill: parent
                                anchors.margins: -4
                                cursorShape: Qt.PointingHandCursor
                                onClicked: win.selectTab(parent.modelData.id)
                            }
                        }
                    }
                }
                Rectangle {
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    width: 24; height: 24; radius: 12
                    color: closeMa.containsMouse ? Theme.glassFillStrong : "transparent"
                    Behavior on color { ColorAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }
                    Repeater {
                        model: [45, -45]
                        Rectangle {
                            required property int modelData
                            anchors.centerIn: parent
                            width: 10; height: 1.5; radius: 1
                            rotation: modelData
                            color: Theme.textDim
                        }
                    }
                    MouseArea { id: closeMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.closeRequested() }
                }
            }

            // --- Muzyka ---
            Column {
                visible: win.tab === "music"
                width: parent.width
                spacing: 14

                Row {
                    width: parent.width
                    spacing: 16

                    ClippingRectangle {
                        id: cover
                        width: 96; height: 96
                        radius: Theme.radiusSmall
                        color: Theme.glassFillStrong
                        Text {
                            anchors.centerIn: parent
                            visible: art.status !== Image.Ready
                            text: win.player ? win.player.identity.charAt(0).toUpperCase() : ""
                            color: Theme.textDim
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize
                            font.weight: Font.DemiBold
                        }
                        Image {
                            id: art
                            anchors.fill: parent
                            source: win.player ? win.player.trackArtUrl : ""
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            sourceSize: Qt.size(192, 192)
                        }
                    }

                    Column {
                        width: parent.width - cover.width - parent.spacing
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 3

                        Item {
                            width: parent.width
                            height: appName.implicitHeight
                            Text {
                                id: appName
                                width: parent.width - eq.width - 8
                                elide: Text.ElideRight
                                text: win.player ? win.player.identity : ""
                                color: Theme.textDim
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSizeSmall
                            }
                            IslandBars {
                                id: eq
                                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                                playing: win.open && win.player !== null && win.player.isPlaying
                            }
                        }
                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            maximumLineCount: 2
                            wrapMode: Text.WordWrap
                            text: win.player ? (win.player.trackTitle || I18n.t("Bez tytułu", "Untitled")) : I18n.t("Nic nie gra", "Not Playing")
                            color: Theme.text
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSizeLarge
                            font.weight: Font.DemiBold
                        }
                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            visible: text.length > 0
                            text: win.player ? win.player.trackArtist : ""
                            color: Theme.textDim
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize
                        }

                        Row {
                            topPadding: 6
                            spacing: 10
                            Repeater {
                                model: [
                                    { act: "prev", big: false },
                                    { act: "toggle", big: true },
                                    { act: "next", big: false }
                                ]
                                Rectangle {
                                    id: btn
                                    required property var modelData
                                    readonly property bool enabledNow: win.player !== null && (
                                        modelData.act === "prev" ? win.player.canGoPrevious :
                                        modelData.act === "next" ? win.player.canGoNext : win.player.canTogglePlaying)
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: modelData.big ? 38 : 30
                                    height: width
                                    radius: width / 2
                                    color: modelData.big || btnMa.containsMouse ? Theme.glassFillStrong : "transparent"
                                    opacity: enabledNow ? 1 : 0.35
                                    Behavior on color { ColorAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }
                                    IslandIcon {
                                        anchors.centerIn: parent
                                        width: btn.modelData.big ? 14 : 12
                                        height: width
                                        kind: btn.modelData.act === "toggle"
                                              ? (win.player && win.player.isPlaying ? "pause" : "play")
                                              : btn.modelData.act
                                    }
                                    MouseArea {
                                        id: btnMa
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        enabled: btn.enabledNow
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            const a = btn.modelData.act;
                                            if (a === "prev") win.player.previous();
                                            else if (a === "next") win.player.next();
                                            else win.player.togglePlaying();
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // postęp (tylko gdy odtwarzacz zna długość utworu)
                Column {
                    id: progress
                    width: parent.width
                    spacing: 6
                    visible: win.player !== null && win.player.lengthSupported && win.player.length > 0
                    readonly property real len: win.player ? win.player.length : 0
                    readonly property real pos: seekMa.pressed ? seekMa.dragPos : (win.canReadPos ? win.player.position : 0)
                    readonly property real frac: len > 0 ? Math.max(0, Math.min(1, pos / len)) : 0

                    Item {
                        width: parent.width
                        height: 12
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width; height: 3; radius: 1.5
                            color: Theme.glassFillStrong
                        }
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width * progress.frac; height: 3; radius: 1.5
                            color: Theme.text
                        }
                        Rectangle {
                            visible: win.player !== null && win.player.canSeek
                            anchors.verticalCenter: parent.verticalCenter
                            x: parent.width * progress.frac - width / 2
                            width: seekMa.containsMouse || seekMa.pressed ? 12 : 8
                            height: width; radius: width / 2
                            color: Theme.text
                            Behavior on width { NumberAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }
                        }
                        MouseArea {
                            id: seekMa
                            property real dragPos: 0
                            anchors.fill: parent
                            anchors.topMargin: -4; anchors.bottomMargin: -4
                            hoverEnabled: true
                            enabled: win.player !== null && win.player.canSeek
                            cursorShape: Qt.PointingHandCursor
                            function at(x) { return Math.max(0, Math.min(1, x / width)) * progress.len; }
                            onPressed: mouse => dragPos = at(mouse.x)
                            onPositionChanged: mouse => { if (pressed) dragPos = at(mouse.x); }
                            onReleased: mouse => { if (win.playerAlive) win.player.position = at(mouse.x); }
                        }
                    }
                    Item {
                        width: parent.width
                        height: posText.implicitHeight
                        Text {
                            id: posText
                            text: win.fmt(progress.pos)
                            color: Theme.textDim
                            font.family: Theme.mono
                            font.pixelSize: Theme.fontSizeSmall
                        }
                        Text {
                            anchors.right: parent.right
                            text: win.fmt(progress.len)
                            color: Theme.textDim
                            font.family: Theme.mono
                            font.pixelSize: Theme.fontSizeSmall
                        }
                    }
                }
            }

            // --- Urządzenia: odtwarzacze MPRIS, klik = steruj tym ---
            Column {
                visible: win.tab === "devices"
                width: parent.width
                spacing: 2

                Text {
                    visible: win.players.length === 0
                    text: I18n.t("Żaden odtwarzacz nie jest uruchomiony", "No media players running")
                    color: Theme.textDim
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                }

                Repeater {
                    model: win.players
                    Rectangle {
                        id: row
                        required property var modelData
                        readonly property bool current: modelData === win.player
                        width: parent.width
                        height: 44
                        radius: Theme.radiusSmall
                        color: current || rowMa.containsMouse ? Theme.glassFillStrong : "transparent"
                        Behavior on color { ColorAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }

                        Column {
                            anchors { left: parent.left; right: rowEq.left; leftMargin: 10; rightMargin: 10; verticalCenter: parent.verticalCenter }
                            spacing: 2
                            Text {
                                width: parent.width
                                elide: Text.ElideRight
                                text: row.modelData.identity
                                color: Theme.text
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize
                                font.weight: row.current ? Font.DemiBold : Font.Normal
                            }
                            Text {
                                width: parent.width
                                elide: Text.ElideRight
                                text: [row.modelData.trackTitle, row.modelData.trackArtist].filter(s => s).join(" · ") || I18n.t("Zatrzymany", "Stopped")
                                color: Theme.textDim
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSizeSmall
                            }
                        }
                        IslandBars {
                            id: rowEq
                            anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                            playing: win.open && row.modelData.isPlaying
                        }
                        MouseArea {
                            id: rowMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: { win.playerChosen(row.modelData); win.selectTab("music"); }
                        }
                    }
                }
            }

            // stopka: data
            Text {
                text: I18n.locale.toString(clock.date, I18n.t("dddd, d MMMM", "dddd, MMMM d"))
                color: Theme.textDim
                font.family: Theme.font
                font.pixelSize: Theme.fontSizeSmall
            }
        }
    }

    SystemClock { id: clock; precision: SystemClock.Minutes }
}
