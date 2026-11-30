// Widget „Terminal” (medium/large): kropkowy terminal-widget w duchu „familiar-tty”, ale nasz.
// Zakładki: 1 info (dane systemu, logo „F.” i zegar z kropek), 2 audio (wizualizer z cava przez MediaState),
// 3 life (gra w życie na kropkach; klik w planszę = nowe losowanie). Mono font, jedyny akcent: czerwona kropka.
import Quickshell
import Quickshell.Io
import QtQuick
import ".."

WidgetCard {
    id: root
    size: "medium"
    padding: 12

    property int tab: 0                       // 0 info, 1 audio, 2 life
    readonly property var tabNames: ["info", "audio", I18n.t("życie", "life")]
    readonly property bool large: size === "large"
    readonly property color off: Theme.glassFillStrong   // zgaszona kropka
    readonly property int fs: Theme.fontSizeSmall

    // cava liczy się tylko, gdy zakładka audio jest otwarta
    property bool audioUser: false
    function syncAudioUser() {
        const want = tab === 1 && visible;
        if (want === audioUser) return;
        audioUser = want;
        MediaState.users += want ? 1 : -1;
    }
    onTabChanged: syncAudioUser()
    onVisibleChanged: syncAudioUser()
    Component.onDestruction: if (audioUser) MediaState.users--

    // ---------- kropki ----------
    // Siatka kropek z wierszy tekstu: "1" jasna, "r" czerwona, inne znaki zgaszone.
    component DotGrid: Canvas {
        id: grid
        property var rows: []
        property real step: 8
        property real dot: 5
        property bool ghost: true          // rysuj zgaszone kropki
        readonly property int cols: rows.length > 0 ? rows[0].length : 0
        width: cols * step
        height: rows.length * step
        onRowsChanged: requestPaint()
        onDotChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const r = dot / 2, o = step / 2;
            if (!(r > 0)) return;
            for (let y = 0; y < rows.length; y++) {
                const row = rows[y];
                for (let x = 0; x < row.length; x++) {
                    const c = row[x];
                    if (!ghost && c !== "1" && c !== "r") continue;
                    ctx.fillStyle = c === "1" ? Theme.text : c === "r" ? Theme.accent : root.off;
                    ctx.beginPath();
                    ctx.arc(x * step + o, y * step + o, c === "1" || c === "r" ? r : r * 0.6, 0, Math.PI * 2);
                    ctx.fill();
                }
            }
        }
    }

    // logo „F.” 9x7: litera F i czerwony kwadrat 2x2 jako kropka
    readonly property var logoRows: [
        "11111....",
        "1........",
        "1........",
        "1111.....",
        "1........",
        "1......rr",
        "1......rr"
    ]

    // cyfry 3x5 do zegara z kropek
    readonly property var glyphs: ({
        "0": ["111", "101", "101", "101", "111"], "1": ["010", "110", "010", "010", "111"],
        "2": ["111", "001", "111", "100", "111"], "3": ["111", "001", "111", "001", "111"],
        "4": ["101", "101", "111", "001", "001"], "5": ["111", "100", "111", "001", "111"],
        "6": ["111", "100", "111", "101", "111"], "7": ["111", "001", "001", "010", "010"],
        "8": ["111", "101", "111", "101", "111"], "9": ["111", "101", "111", "001", "111"],
        ":": ["0", "1", "0", "1", "0"]
    })
    function textRows(str) {
        const out = ["", "", "", "", ""];
        for (let i = 0; i < str.length; i++) {
            const g = glyphs[str[i]] || glyphs["0"];
            for (let y = 0; y < 5; y++) out[y] += (i > 0 ? "." : "") + g[y];
        }
        return out;
    }

    // zegar 24h albo 12h z AM/PM, jak pasek (Settings.clock24h)
    readonly property bool h24: Settings.clock24h !== false
    readonly property string ampm: h24 ? "" : I18n.locale.toString(clock.date, "AP")
    // Qt liczy „h” jako 1–12 tylko, gdy w tym samym formacie jest „AP”
    function clockText(withSec) {
        const f = (h24 ? "HH:mm" : "h:mm") + (withSec ? ":ss" : "");
        return h24 ? I18n.locale.toString(clock.date, f) : I18n.locale.toString(clock.date, f + " AP").split(" ")[0];
    }
    SystemClock { id: clock; precision: root.large ? SystemClock.Seconds : SystemClock.Minutes }

    // ---------- dane systemu ----------
    property var sys: ({})
    property real uptimeSec: 0
    property string mem: ""
    Process {
        id: fetch
        running: true
        command: ["sh", "-c",
            "printf 'user\\t%s\\n' \"$USER\"; " +
            "printf 'host\\t%s\\n' \"$(cat /etc/hostname 2>/dev/null || uname -n)\"; " +
            "( . /etc/os-release 2>/dev/null; printf 'os\\t%s\\n' \"${PRETTY_NAME:-$NAME}\" ); " +
            "printf 'kernel\\t%s\\n' \"$(uname -r)\"; " +
            "printf 'shell\\t%s\\n' \"$(basename \"${SHELL:-sh}\")\"; " +
            "printf 'wm\\t%s\\n' \"${XDG_CURRENT_DESKTOP:-${HYPRLAND_INSTANCE_SIGNATURE:+Hyprland}}\"; " +
            "printf 'pkgs\\t%s\\n' \"$(pacman -Qq 2>/dev/null | wc -l)\"; " +
            "printf 'cpu\\t%s\\n' \"$(grep -m1 'model name' /proc/cpuinfo | cut -d: -f2 | sed 's/([^)]*)//g; s/ CPU.*//; s/ [0-9]*-Core Processor//; s/  */ /g; s/^ //')\"; " +
            "command -v cava >/dev/null && printf 'cava\\t1\\n' || printf 'cava\\t0\\n'"]
        stdout: StdioCollector {
            onStreamFinished: {
                const o = {};
                this.text.split("\n").forEach(l => {
                    const i = l.indexOf("\t");
                    if (i > 0) o[l.substring(0, i)] = l.substring(i + 1).trim();
                });
                root.sys = o;
            }
        }
    }
    FileView { id: uptimeFile; path: "/proc/uptime"; blockLoading: true; printErrors: false }
    FileView { id: memFile; path: "/proc/meminfo"; blockLoading: true; printErrors: false }
    function readProc() {
        uptimeFile.reload(); memFile.reload();
        uptimeSec = parseFloat(uptimeFile.text()) || 0;
        const m = memFile.text(), kb = k => { const r = new RegExp("^" + k + ":\\s+(\\d+)", "m").exec(m); return r ? parseInt(r[1]) : 0; };
        const total = kb("MemTotal"), used = total - kb("MemAvailable");
        mem = total > 0 ? (used / 1048576).toFixed(1) + " / " + (total / 1048576).toFixed(1) + " GiB" : "";
    }
    Component.onCompleted: readProc()
    Timer { running: root.visible; interval: 30000; repeat: true; onTriggered: root.readProc() }

    function fmtUptime(s) {
        const d = Math.floor(s / 86400), h = Math.floor(s % 86400 / 3600), m = Math.floor(s % 3600 / 60);
        return (d > 0 ? d + "d " : "") + (d > 0 || h > 0 ? h + "h " : "") + m + "m";
    }
    readonly property bool cavaMissing: sys.cava === "0" || MediaState.cavaMissing

    // ---------- układ ----------
    // pasek tytułu: trzy kropki okna, user@host, numer zakładki
    Item {
        id: head
        width: parent.width
        height: 16
        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 5
            Repeater {
                model: 3
                Rectangle { width: 8; height: 8; radius: 4; color: index === 0 ? Theme.accent : root.off }
            }
        }
        Text {
            anchors.centerIn: parent
            width: parent.width - 100
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideMiddle
            text: (root.sys.user || "user") + "@" + (root.sys.host || "macland") + ": ~ — "
                  + ["fetch", "cava", "life"][root.tab]
            color: Theme.textDim
            font.family: Theme.mono
            font.pixelSize: root.fs
        }
        Text {
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            text: root.tab === 2 ? "gen " + life.gen : (root.tab + 1) + "/3"
            color: Theme.textDim
            font.family: Theme.mono
            font.pixelSize: root.fs
        }
    }

    // stopka: zakładki i czas pracy
    Item {
        id: foot
        width: parent.width
        height: 18
        anchors.bottom: parent.bottom
        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4
            Repeater {
                model: root.tabNames
                Rectangle {
                    required property int index
                    required property string modelData
                    readonly property bool on: root.tab === index
                    width: lbl.implicitWidth + 10
                    height: 16
                    radius: 4
                    color: on ? Theme.text : tabMouse.containsMouse ? root.off : "transparent"
                    Behavior on color { ColorAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }
                    Text {
                        id: lbl
                        anchors.centerIn: parent
                        text: (index + 1) + " " + modelData
                        color: parent.on ? "#000000" : Theme.textDim
                        font.family: Theme.mono
                        font.pixelSize: root.fs
                    }
                    MouseArea {
                        id: tabMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.tab = index
                    }
                }
            }
        }
        Text {
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            text: "up " + root.fmtUptime(root.uptimeSec)
            color: Theme.textDim
            font.family: Theme.mono
            font.pixelSize: root.fs
        }
    }

    Item {
        id: screen
        anchors { top: head.bottom; bottom: foot.top; topMargin: 8; bottomMargin: 6 }
        width: parent.width

        // ---------- 1: info ----------
        Item {
            anchors.fill: parent
            visible: root.tab === 0

            Column {
                id: left
                spacing: root.large ? 0 : 8
                DotGrid {
                    rows: root.logoRows
                    step: root.large ? 12 : 8
                    dot: root.large ? 8 : 5.5
                }
                // medium: zegar pod logo; w 12h AM/PM tekstem obok (mniejszy krok, żeby się zmieściło)
                Row {
                    visible: !root.large
                    spacing: 3
                    DotGrid {
                        id: smallClock
                        rows: root.textRows(root.clockText(false))
                        step: root.h24 ? 4.2 : 3.8
                        dot: root.h24 ? 3.4 : 3.1
                        ghost: false
                    }
                    Text {
                        visible: !root.h24
                        anchors.bottom: smallClock.bottom
                        anchors.bottomMargin: -2
                        text: root.ampm
                        color: Theme.textDim
                        font.family: Theme.mono
                        font.pixelSize: root.fs - 2
                    }
                }
            }

            Column {
                id: info
                anchors { left: left.right; leftMargin: root.large ? 20 : 16; right: parent.right; top: parent.top }
                spacing: 1
                Text {
                    text: (root.sys.user || "user") + "@" + (root.sys.host || "macland")
                    color: Theme.text
                    font.family: Theme.mono
                    font.pixelSize: root.fs
                    font.weight: Font.Bold
                }
                Repeater {
                    // medium: tyle wierszy, ile się zmieści
                    model: {
                        const all = [
                            [I18n.t("System", "OS"), root.sys.os],
                            [I18n.t("Jądro", "Kernel"), root.sys.kernel],
                            [I18n.t("Czas", "Uptime"), root.fmtUptime(root.uptimeSec)],
                            ["WM", root.sys.wm],
                            [I18n.t("Powłoka", "Shell"), root.sys.shell],
                            [I18n.t("Pamięć", "Memory"), root.mem],
                            [I18n.t("Pakiety", "Packages"), root.sys.pkgs && root.sys.pkgs !== "0" ? root.sys.pkgs + " (pacman)" : ""],
                            ["CPU", root.sys.cpu]
                        ].filter(r => r[1]);
                        return all.slice(0, root.large ? all.length : 5);
                    }
                    Row {
                        required property var modelData
                        spacing: 6
                        Text {
                            width: 58
                            text: modelData[0]
                            color: Theme.textDim
                            font.family: Theme.mono
                            font.pixelSize: root.fs
                        }
                        Text {
                            width: info.width - 64
                            text: modelData[1]
                            elide: Text.ElideRight
                            color: Theme.text
                            font.family: Theme.mono
                            font.pixelSize: root.fs
                        }
                    }
                }
            }

            // large: duży zegar z kropek i paleta jak w fetchu
            Column {
                visible: root.large
                anchors { left: parent.left; bottom: parent.bottom }
                spacing: 14
                Row {
                    spacing: 6
                    DotGrid {
                        id: bigClock
                        rows: root.textRows(root.clockText(true))
                        step: root.h24 ? 10.5 : 9.5
                        dot: root.h24 ? 7 : 6.4
                    }
                    Text {
                        visible: !root.h24
                        anchors.bottom: bigClock.bottom
                        anchors.bottomMargin: -3
                        text: root.ampm
                        color: Theme.textDim
                        font.family: Theme.mono
                        font.pixelSize: Theme.fontSize
                    }
                }
                Row {
                    spacing: 3
                    Repeater {
                        model: 8
                        Rectangle { width: 12; height: 12; radius: 2; color: Qt.rgba(1, 1, 1, 0.08 + index * 0.12) }
                    }
                    Rectangle { width: 12; height: 12; radius: 2; color: Theme.accent }
                }
            }
        }

        // ---------- 2: audio ----------
        Item {
            id: audio
            anchors.fill: parent
            visible: root.tab === 1
            readonly property bool idle: !MediaState.playing && MediaState.level < 0.01

            Text {
                id: audioHead
                text: root.cavaMissing ? "cava: " + I18n.t("nie znaleziono", "not found")
                    : MediaState.bandCount + I18n.t(" pasm", " bars") + " · "
                      + (MediaState.live ? "live" : audio.idle ? I18n.t("cisza", "silence") : I18n.t("symulacja", "simulated"))
                color: Theme.textDim
                font.family: Theme.mono
                font.pixelSize: root.fs
            }

            Canvas {
                id: viz
                anchors { top: audioHead.bottom; topMargin: 6; left: parent.left; right: parent.right; bottom: parent.bottom }
                visible: !root.cavaMissing
                readonly property int cols: MediaState.bandCount
                readonly property real step: width / cols
                // w pionie gęściej niż w poziomie, żeby medium miało dość rzędów
                readonly property int rowsN: Math.max(3, Math.floor(height / Math.min(step, 9)))
                readonly property real stepY: height / rowsN
                Connections {
                    target: MediaState
                    enabled: audio.visible
                    function onBandsChanged() { viz.requestPaint() }
                }
                onVisibleChanged: requestPaint()
                onPaint: {
                    const ctx = getContext("2d");
                    ctx.reset();
                    const b = MediaState.bands, s = step, sy = stepY, r = Math.min(s, sy) * 0.34;
                    if (!(r > 0) || !isFinite(r)) return;   // płótno bez wymiarów (np. w trakcie zmiany rozmiaru)
                    let peak = -1, pv = 0.05;
                    for (let i = 0; i < cols; i++) if ((b[i] || 0) > pv) { pv = b[i]; peak = i; }
                    for (let x = 0; x < cols; x++) {
                        // dolny rząd zawsze świeci: linia zera
                        const lit = Math.max(1, Math.round((b[x] || 0) * rowsN));
                        for (let y = 0; y < rowsN; y++) {
                            const fromBottom = rowsN - y;
                            const on = fromBottom <= lit;
                            ctx.fillStyle = on && x === peak && fromBottom === lit ? Theme.accent : on ? Theme.text : root.off;
                            ctx.beginPath();
                            ctx.arc(x * s + s / 2, y * sy + sy / 2, on ? r : r * 0.6, 0, Math.PI * 2);
                            ctx.fill();
                        }
                    }
                }
            }

            // bez cava: płaska linia i podpowiedź
            Column {
                visible: root.cavaMissing
                anchors.centerIn: viz
                width: parent.width
                spacing: 6
                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: "$ cava"
                    color: Theme.text
                    font.family: Theme.mono
                    font.pixelSize: root.fs
                }
                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    text: I18n.t("Brak cava. Zainstaluj ją, żeby zobaczyć dźwięk.", "cava isn’t installed. Install it to see your audio.")
                    color: Theme.textDim
                    font.family: Theme.mono
                    font.pixelSize: root.fs
                }
            }
        }

        // ---------- 3: gra w życie ----------
        Canvas {
            id: life
            anchors.fill: parent
            visible: root.tab === 2
            readonly property real step: root.large ? 9 : 8
            readonly property int cols: Math.max(4, Math.floor(width / step))
            readonly property int rowsN: Math.max(4, Math.floor(height / step))
            property var cells: []
            property int gen: 0
            property var seen: []          // ostatnie stany: zapętlenie = nowe losowanie

            function seed() {
                const a = [];
                for (let i = 0; i < cols * rowsN; i++) a.push(Math.random() < 0.28 ? 1 : 0);
                cells = a; gen = 0; seen = [];
                requestPaint();
            }
            function tick() {
                if (cells.length !== cols * rowsN) { seed(); return; }
                const n = [], c = cells, w = cols, h = rowsN;
                let pop = 0;
                for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
                    let k = 0;
                    for (let dy = -1; dy <= 1; dy++) for (let dx = -1; dx <= 1; dx++) {
                        if (dx || dy) k += c[((y + dy + h) % h) * w + (x + dx + w) % w];
                    }
                    const alive = c[y * w + x] ? (k === 2 || k === 3) : k === 3;
                    n.push(alive ? 1 : 0);
                    pop += alive ? 1 : 0;
                }
                const key = n.join("");
                if (pop < 4 || seen.indexOf(key) >= 0 || gen > 800) { seed(); return; }
                seen = seen.concat([key]).slice(-6);
                cells = n; gen++;
                requestPaint();
            }

            onWidthChanged: seed()
            onHeightChanged: seed()
            Timer {
                running: life.visible && root.visible
                interval: 140
                repeat: true
                onTriggered: life.tick()
            }
            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                const s = step, r = s * 0.34, ox = (width - cols * s) / 2;
                if (!(width > 0) || !(height > 0)) return;
                for (let y = 0; y < rowsN; y++) for (let x = 0; x < cols; x++) {
                    const on = cells[y * cols + x] === 1;
                    ctx.fillStyle = on ? Theme.text : root.off;
                    ctx.beginPath();
                    ctx.arc(ox + x * s + s / 2, y * s + s / 2, on ? r : r * 0.55, 0, Math.PI * 2);
                    ctx.fill();
                }
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: life.seed()
            }
        }
    }
}
