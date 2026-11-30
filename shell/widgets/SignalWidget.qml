// Widget SIGNAL/01 (large 4x4): okrągła kropkowa matryca 23x23 sterowana muzyką.
// Tryby: TWARZ (oczy i usta reagują na bas/środek, mruga), PULS (tarcza rośnie z basem, iskry z góry),
// FALA (kręgi rozchodzą się na każde uderzenie basu albo klik), ZEGAR (HH:MM z kropek, sekundnik po obwodzie).
// Dźwięk: MediaState (cava, a bez niej symulacja ze stanu odtwarzania — podpisane w nagłówku jako SYM).
import Quickshell
import QtQuick
import ".."

WidgetCard {
    id: root
    size: "large"
    readonly property string name: "SIGNAL/01"

    property string mode: "face"     // face | pulse | ripple | clock
    readonly property int n: 23      // kropek w rzędzie
    readonly property real c: (n - 1) / 2
    readonly property real rMax: c + 0.4

    Component.onCompleted: MediaState.users++
    Component.onDestruction: MediaState.users--

    // --- stan animacji ---
    property real t: 0
    property real sLow: 0
    property real sMid: 0
    property real sHigh: 0
    property real blinkUntil: 0
    property real nextBlink: 3
    property var rings: []
    property int lastBeat: 0
    property real lastRing: 0

    readonly property bool needFast: root.visible && (MediaState.playing || sLow + sMid > 0.02
                                     || rings.length > 0 || t < blinkUntil)
    Timer {
        running: root.visible
        interval: root.needFast ? 33 : (root.mode === "clock" ? 500 : 120)
        repeat: true
        onTriggered: root.step(interval / 1000)
    }

    function step(dt) {
        t += dt;
        const k = Math.min(1, dt * 10);
        sLow += (MediaState.low - sLow) * k;
        sMid += (MediaState.mid - sMid) * k;
        sHigh += (MediaState.high - sHigh) * k;
        if (t > nextBlink) { blinkUntil = t + 0.16; nextBlink = t + 2.5 + Math.random() * 4; }
        if (MediaState.beatCount !== lastBeat) {
            lastBeat = MediaState.beatCount;
            if (MediaState.playing) poke();
        }
        // FALA: poza uderzeniami basu kręgi idą też w rytmie głośności, żeby cicha muzyka nie była martwa
        if (mode === "ripple" && MediaState.playing && t - lastRing > 1.1 - Math.min(0.8, MediaState.level * 1.2)) poke();
        if (rings.length > 0) rings = rings.filter(r => (t - r) * 9 < rMax + 1);
        matrix.requestPaint();
    }
    // klik w matrycę albo uderzenie basu
    function poke() {
        if (rings.length < 6 && t - lastRing > 0.15) { rings = rings.concat([t]); lastRing = t; }
        if (mode === "face") blinkUntil = t + 0.12;
    }

    // --- czcionka 3x5 do zegara ---
    readonly property var digits: [
        "111101101101111", "010110010010111", "111001111100111", "111001111001111", "101101111001001",
        "111100111001111", "111100111101111", "111001010010010", "111101111101111", "111101111001111"]

    // wartość kropki: 0..1 jasności, ujemna = czerwona (akcent)
    function dot(i, j, clock) {
        const dx = i - c, dy = j - c, r = Math.sqrt(dx * dx + dy * dy);
        const on = MediaState.player !== null;
        if (mode === "face") {
            // oczy 5 szer., wysokość z basu; zamknięte przy pauzie, braku odtwarzacza i mrugnięciu
            const closed = !MediaState.playing || t < blinkUntil;
            const eyeH = closed ? 1 : Math.round(3 + sLow * 3);
            const eyeTop = c - 2 - eyeH + 1;
            for (const ex of [c - 5, c + 5]) {
                if (Math.abs(i - ex) <= 2 && j >= eyeTop && j <= c - 2) {
                    const corner = Math.abs(i - ex) === 2 && j === eyeTop && eyeH > 2;
                    if (corner) return 0;
                    // źrenica: ciemna kropka wędrująca z górą pasma
                    const px = ex + Math.round(Math.sin(t * 0.7) * (1 + sHigh));
                    if (!closed && i === px && j === c - 3) return 0.12;
                    return on ? 1 : 0.35;
                }
            }
            if (j === c + 1 && (i === c - 7 || i === c - 6 || i === c + 6 || i === c + 7)) return on ? -1 : 0;
            const mw = MediaState.playing ? 1 + Math.round(sMid * 3) : 1;
            const mh = MediaState.playing && sMid > 0.45 ? 2 : 1;
            if (Math.abs(i - c) <= mw && j >= c + 4 && j < c + 4 + mh) return on ? 0.9 : 0.3;
            return 0;
        }
        if (mode === "pulse") {
            const R = 2 + sLow * 8;
            if (r <= R) return 0.35 + 0.65 * Math.pow(r / R, 2);
            // iskry z wysokich tonów: deterministyczny „szum” na kratkę i klatkę
            const h = Math.abs(Math.sin(i * 12.99 + j * 78.23 + Math.floor(t * 12) * 3.7)) % 1;
            return h < sHigh * 0.18 ? 0.5 : 0;
        }
        if (mode === "ripple") {
            let v = r < 1 ? (MediaState.playing ? 0.9 : 0.35) : 0;
            for (const r0 of rings) {
                const rr = (t - r0) * 9;
                if (Math.abs(r - rr) < 0.55) v = Math.max(v, 1 - rr / (rMax + 1));
            }
            return v;
        }
        // zegar: godzina na środku (24h albo 12h wg Settings.clock24h, jak pasek), dwukropek miga co sekundę,
        // czerwona sekunda po obwodzie; w 12h pod godziną litera A/P z kropek
        const h24 = Settings.clock24h;
        const H = clock.getHours(), mm = clock.getMinutes(), ss = clock.getSeconds();
        const hh = h24 ? H : (H % 12 || 12);
        // -1 = pusta cyfra (12h bez zera wiodącego)
        const ds = [h24 || hh >= 10 ? Math.floor(hh / 10) : -1, hh % 10, Math.floor(mm / 10), mm % 10];
        const xs = [c - 8, c - 4, c + 2, c + 6];
        const y0 = c - 2;
        if (j >= y0 && j < y0 + 5) {
            for (let d = 0; d < 4; d++) {
                const x = i - xs[d];
                if (x >= 0 && x < 3) return ds[d] >= 0 && digits[ds[d]][(j - y0) * 3 + x] === "1" ? 1 : 0;
            }
            if (i === c && (j === y0 + 1 || j === y0 + 3)) return ss % 2 === 0 ? 1 : 0.15;
        }
        const a = ss / 60 * Math.PI * 2 - Math.PI / 2;
        if (Math.round(c + Math.cos(a) * (rMax - 1)) === i && Math.round(c + Math.sin(a) * (rMax - 1)) === j) return -1;
        if (!h24 && j >= c + 4 && j < c + 9 && Math.abs(i - c) <= 1) {
            const L = H < 12 ? "010101111101101" : "110101110100100";
            return L[(j - c - 4) * 3 + (i - c + 1)] === "1" ? 0.6 : 0;
        }
        // poziom muzyki jako cienki łuk na dole tarczy (w 12h niżej, pod literą A/P)
        if (j === (h24 ? c + 6 : c + 10) && Math.abs(i - c) <= Math.round(MediaState.level * 6)) return 0.45;
        return 0;
    }

    // --- nagłówek: nazwa + źródło dźwięku ---
    Item {
        id: header
        anchors { left: parent.left; right: parent.right; top: parent.top }
        height: 16
        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 6; height: 6; radius: 3
                color: MediaState.playing ? Theme.accent : Theme.glassFillStrong
            }
            Text {
                text: root.name
                color: Theme.text
                font.family: Theme.mono
                font.pixelSize: Theme.fontSizeSmall
                font.weight: Font.Bold
            }
        }
        Text {
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            text: MediaState.live ? "CAVA · LIVE"
                : MediaState.playing ? I18n.t("SYM · bez cava", "SIM · no cava")
                : MediaState.player ? I18n.t("PAUZA", "PAUSED") : "—"
            color: Theme.textDim
            font.family: Theme.mono
            font.pixelSize: Theme.fontSizeSmall
        }
    }

    // --- zakładki trybów ---
    Row {
        id: tabs
        anchors { left: parent.left; top: header.bottom; topMargin: 8 }
        spacing: 4
        Repeater {
            model: [
                { id: "face", pl: "TWARZ", en: "FACE" },
                { id: "pulse", pl: "PULS", en: "PULSE" },
                { id: "ripple", pl: "FALA", en: "RIPPLE" },
                { id: "clock", pl: "ZEGAR", en: "CLOCK" }
            ]
            Rectangle {
                id: chip
                required property var modelData
                readonly property bool active: root.mode === modelData.id
                width: label.implicitWidth + 12
                height: 18
                radius: Theme.radiusSmall / 2
                color: active ? Theme.text : (chipMa.containsMouse ? Theme.glassFillStrong : "transparent")
                Behavior on color { ColorAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }
                Text {
                    id: label
                    anchors.centerIn: parent
                    text: I18n.t(chip.modelData.pl, chip.modelData.en)
                    color: chip.active ? Theme.island : Theme.textDim
                    font.family: Theme.mono
                    font.pixelSize: Theme.fontSizeSmall
                }
                MouseArea {
                    id: chipMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { root.mode = chip.modelData.id; matrix.requestPaint(); }
                }
            }
        }
    }

    // --- tarcza z kropkami ---
    Item {
        id: disc
        anchors { top: tabs.bottom; topMargin: 10; bottom: footer.top; bottomMargin: 10; horizontalCenter: parent.horizontalCenter }
        width: height

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: Qt.rgba(0, 0, 0, 0.45)
            border.width: 1
            border.color: Theme.glassStroke
        }
        Canvas {
            id: matrix
            anchors.fill: parent
            renderStrategy: Canvas.Cooperative
            onWidthChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                const step = width / (root.n + 1);
                const rad = step * 0.32;
                const now = new Date();
                const red = String(Theme.accent);
                for (let j = 0; j < root.n; j++) {
                    for (let i = 0; i < root.n; i++) {
                        const dx = i - root.c, dy = j - root.c;
                        if (dx * dx + dy * dy > root.rMax * root.rMax) continue;
                        const v = root.dot(i, j, now);
                        ctx.beginPath();
                        if (v < 0) ctx.fillStyle = red;
                        else ctx.fillStyle = "rgba(255,255,255," + (0.07 + 0.93 * Math.min(1, v)).toFixed(3) + ")";
                        ctx.arc(step * (i + 1), step * (j + 1), v !== 0 ? rad * 1.15 : rad * 0.8, 0, Math.PI * 2);
                        ctx.fill();
                    }
                }
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.poke()
            }
        }
    }

    // --- stopka: co gra + czas ---
    Item {
        id: footer
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: 16
        Text {
            anchors { left: parent.left; right: time.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
            elide: Text.ElideRight
            text: "> " + (MediaState.player
                  ? [MediaState.player.trackTitle, MediaState.player.trackArtist].filter(s => s).join(" · ") || MediaState.player.identity
                  : I18n.t("nic nie gra", "nothing playing"))
            color: MediaState.player ? Theme.text : Theme.textDim
            font.family: Theme.mono
            font.pixelSize: Theme.fontSizeSmall
        }
        Text {
            id: time
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            text: I18n.locale.toString(clock.date, Settings.clock24h ? "HH:mm" : "h:mm AP")
            color: Theme.textDim
            font.family: Theme.mono
            font.pixelSize: Theme.fontSizeSmall
        }
    }

    SystemClock { id: clock; precision: SystemClock.Minutes }
}
