// Widget „Teraz odtwarzane” (medium 4x2): okładka, tytuł, wykonawca, sterowanie, fala z audio, postęp.
// Dane: MediaState (MPRIS + cava). Bez odtwarzacza: stan pusty z podpowiedzią, fala płaska.
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Mpris
import QtQuick
import ".."
import "../bar"

WidgetCard {
    id: root
    size: "medium"

    readonly property MprisPlayer player: MediaState.player
    readonly property bool hasPlayer: player !== null

    Component.onCompleted: MediaState.users++
    Component.onDestruction: MediaState.users--

    // pozycja z MPRIS nie odświeża się sama
    Timer {
        running: root.visible && MediaState.canReadPos && MediaState.playing
        interval: 1000
        repeat: true
        onTriggered: if (MediaState.canReadPos) root.player.positionChanged()
    }

    Item {
        id: body
        anchors.fill: parent

        // --- góra: okładka, opis, sterowanie ---
        Item {
            id: top
            anchors { left: parent.left; right: parent.right; top: parent.top }
            height: 56

            ClippingRectangle {
                id: cover
                width: 56; height: 56
                radius: Theme.radiusSmall
                color: Theme.glassFillStrong
                // brak okładki: nuta z dwóch kresek, bez ikon z fontów
                Item {
                    anchors.centerIn: parent
                    visible: art.status !== Image.Ready
                    width: 16; height: 18
                    Rectangle { x: 10; y: 0; width: 2; height: 14; color: Theme.textDim }
                    Rectangle { x: 4; y: 11; width: 8; height: 7; radius: 3.5; color: Theme.textDim }
                }
                Image {
                    id: art
                    anchors.fill: parent
                    source: root.hasPlayer ? root.player.trackArtUrl : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    sourceSize: Qt.size(112, 112)
                }
            }

            Column {
                // bez odtwarzacza przyciski znikają, a tekst dostaje całą szerokość
                anchors { left: cover.right; leftMargin: 12; right: root.hasPlayer ? controls.left : parent.right; rightMargin: root.hasPlayer ? 8 : 0; verticalCenter: parent.verticalCenter }
                spacing: 2
                Text {
                    width: parent.width
                    elide: Text.ElideRight
                    text: root.hasPlayer ? root.player.identity : I18n.t("Teraz odtwarzane", "Now Playing")
                    color: Theme.textDim
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSmall
                }
                Text {
                    width: parent.width
                    elide: Text.ElideRight
                    text: root.hasPlayer ? (root.player.trackTitle || I18n.t("Bez tytułu", "Untitled"))
                                         : I18n.t("Nic nie gra", "Not Playing")
                    color: Theme.text
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                    font.weight: Font.DemiBold
                }
                Text {
                    width: parent.width
                    elide: Text.ElideRight
                    wrapMode: root.hasPlayer ? Text.NoWrap : Text.Wrap
                    maximumLineCount: root.hasPlayer ? 1 : 2
                    text: root.hasPlayer ? root.player.trackArtist
                                         : I18n.t("Włącz coś w odtwarzaczu", "Play something in any player")
                    color: Theme.textDim
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSmall
                }
            }

            Row {
                id: controls
                visible: root.hasPlayer
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                spacing: 4
                Repeater {
                    model: [{ act: "prev", big: false }, { act: "toggle", big: true }, { act: "next", big: false }]
                    Rectangle {
                        id: btn
                        required property var modelData
                        readonly property bool ok: root.hasPlayer && (
                            modelData.act === "prev" ? root.player.canGoPrevious :
                            modelData.act === "next" ? root.player.canGoNext : root.player.canTogglePlaying)
                        anchors.verticalCenter: parent.verticalCenter
                        width: modelData.big ? 34 : 28
                        height: width
                        radius: width / 2
                        color: modelData.big || btnMa.containsMouse ? Theme.glassFillStrong : "transparent"
                        opacity: ok ? 1 : 0.35
                        Behavior on color { ColorAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }
                        IslandIcon {
                            anchors.centerIn: parent
                            width: btn.modelData.big ? 13 : 11
                            height: width
                            kind: btn.modelData.act === "toggle" ? (MediaState.playing ? "pause" : "play") : btn.modelData.act
                        }
                        MouseArea {
                            id: btnMa
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: btn.ok
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                const a = btn.modelData.act;
                                if (a === "prev") root.player.previous();
                                else if (a === "next") root.player.next();
                                else root.player.togglePlaying();
                            }
                        }
                    }
                }
            }
        }

        // --- fala: dwie linie, amplituda z pasm audio ---
        Canvas {
            id: wave
            anchors { left: parent.left; right: parent.right; top: top.bottom; topMargin: 6; bottom: progress.visible ? progress.top : parent.bottom; bottomMargin: progress.visible ? 6 : 0 }
            renderStrategy: Canvas.Cooperative
            property real phase: 0
            readonly property bool moving: root.visible && (MediaState.playing || MediaState.level > 0.01)

            Timer {
                running: wave.moving
                interval: 33
                repeat: true
                onTriggered: { wave.phase += 0.09; wave.requestPaint(); }
            }
            Connections { target: MediaState; function onPlayingChanged() { wave.requestPaint(); } }
            onWidthChanged: requestPaint()

            function amp(f) {
                const b = MediaState.bands, n = b.length;
                if (n === 0) return 0;
                const x = f * (n - 1), i = Math.floor(x), t = x - i;
                const v = (b[i] || 0) * (1 - t) + (b[Math.min(n - 1, i + 1)] || 0) * t;
                // brzegi wygaszone, żeby linia wchodziła i wychodziła płasko
                return Math.min(1, v * 1.5) * Math.sin(Math.PI * f);
            }
            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                const w = width, h = height, mid = h / 2;
                const lines = [
                    { color: "rgba(255,255,255,0.45)", k: 0.045, sh: 1.7, a: 0.7 },
                    { color: "rgba(255,255,255,1)", k: 0.032, sh: 0, a: 1.0 }
                ];
                // pauza / brak odtwarzacza: jedna przygaszona linia
                if (!MediaState.playing && MediaState.level < 0.01) lines.splice(1, 1), lines[0].color = "rgba(255,255,255,0.3)";
                for (const L of lines) {
                    ctx.beginPath();
                    ctx.strokeStyle = L.color;
                    ctx.lineWidth = 1.5;
                    for (let x = 0; x <= w; x += 3) {
                        const f = x / w;
                        const y = mid + Math.sin(x * L.k + phase + L.sh) * amp(f) * (mid - 2) * L.a;
                        if (x === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y);
                    }
                    ctx.stroke();
                }
            }
        }

        // --- postęp: czas | pasek | długość ---
        Item {
            id: progress
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: 14
            readonly property bool known: root.hasPlayer && root.player.lengthSupported && root.player.length > 0
            readonly property real len: known ? root.player.length : 0
            readonly property real pos: seekMa.pressed ? seekMa.dragPos : (MediaState.canReadPos && root.player ? root.player.position : 0)
            readonly property real frac: len > 0 ? Math.max(0, Math.min(1, pos / len)) : 0
            // bez odtwarzacza pasek znika (fala zajmuje miejsce); bez długości utworu: „-:--” przygaszone
            visible: root.hasPlayer
            opacity: known ? 1 : 0.6

            Text {
                id: tPos
                anchors.verticalCenter: parent.verticalCenter
                width: 34
                text: progress.known ? MediaState.fmt(progress.pos) : "-:--"
                color: Theme.textDim
                font.family: Theme.mono
                font.pixelSize: Theme.fontSizeSmall
            }
            Item {
                id: track
                anchors { left: tPos.right; right: tLen.left; leftMargin: 6; rightMargin: 6; verticalCenter: parent.verticalCenter }
                height: 12
                Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 3; radius: 1.5; color: Theme.glassFillStrong }
                Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width * progress.frac; height: 3; radius: 1.5; color: Theme.text }
                Rectangle {
                    visible: progress.known && root.player.canSeek
                    anchors.verticalCenter: parent.verticalCenter
                    x: parent.width * progress.frac - width / 2
                    width: seekMa.containsMouse || seekMa.pressed ? 10 : 6
                    height: width; radius: width / 2
                    color: Theme.text
                    Behavior on width { NumberAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }
                }
                MouseArea {
                    id: seekMa
                    property real dragPos: 0
                    anchors { fill: parent; topMargin: -4; bottomMargin: -4 }
                    hoverEnabled: true
                    enabled: progress.known && root.player.canSeek
                    cursorShape: Qt.PointingHandCursor
                    function at(x) { return Math.max(0, Math.min(1, x / width)) * progress.len; }
                    onPressed: mouse => dragPos = at(mouse.x)
                    onPositionChanged: mouse => { if (pressed) dragPos = at(mouse.x); }
                    onReleased: mouse => { if (MediaState.canReadPos) root.player.position = at(mouse.x); }
                }
            }
            Text {
                id: tLen
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                width: 34
                horizontalAlignment: Text.AlignRight
                text: progress.known ? MediaState.fmt(progress.len) : "-:--"
                color: Theme.textDim
                font.family: Theme.mono
                font.pixelSize: Theme.fontSizeSmall
            }
        }
    }
}
