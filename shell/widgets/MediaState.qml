pragma Singleton
// Wspólny stan muzyki dla widgetów NowPlaying i SIGNAL: wybrany odtwarzacz MPRIS + poziomy audio.
// Poziomy z cava (pipewire, surowe ASCII na stdout), gdy jest zainstalowana i coś gra;
// bez cava poziomy są symulowane ze stanu odtwarzania (live = false), żeby widgety dalej żyły.
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import QtQuick

Singleton {
    id: root

    // --- odtwarzacz: ten, który gra, inaczej pierwszy (jak wyspa w pasku) ---
    readonly property var players: Mpris.players.values
    readonly property MprisPlayer player: {
        const list = root.players;
        for (let i = 0; i < list.length; i++)
            if (list[i].isPlaying) return list[i];
        return list.length > 0 ? list[0] : null;
    }
    readonly property bool playing: player !== null && player.isPlaying
    // pozycję czytamy tylko z żywego odtwarzacza (zniknięty sypie WARN-ami D-Bus)
    readonly property bool canReadPos: player !== null && players.indexOf(player) >= 0
                                       && player.positionSupported
                                       && player.playbackState !== MprisPlaybackState.Stopped

    // --- poziomy audio ---
    readonly property int bandCount: 24
    property var bands: zeros()          // 0..1, od basu do góry
    property real low: 0                  // średnie pasm: bas / środek / góra
    property real mid: 0
    property real high: 0
    property real level: 0                // ogólna głośność
    property bool beat: false             // skok basu w tej klatce
    property int beatCount: 0
    readonly property bool live: cava.running && cavaFrames > 0
    property int cavaFrames: 0
    property bool cavaMissing: false

    // widgety zgłaszają się tu, żeby cava nie chodziła, gdy nikt nie patrzy
    property int users: 0
    readonly property bool wanted: users > 0 && playing

    function zeros() { const a = []; for (let i = 0; i < bandCount; i++) a.push(0); return a; }

    function setBands(arr) {
        let l = 0, m = 0, h = 0, n = arr.length;
        const a = Math.floor(n / 4), b = Math.floor(n * 0.6);
        for (let i = 0; i < n; i++) {
            if (i < a) l += arr[i]; else if (i < b) m += arr[i]; else h += arr[i];
        }
        const newLow = a > 0 ? l / a : 0;
        root.beat = newLow - root.low > 0.18 && newLow > 0.35;
        if (root.beat) root.beatCount++;
        root.low = newLow;
        root.mid = b - a > 0 ? m / (b - a) : 0;
        root.high = n - b > 0 ? h / (n - b) : 0;
        root.level = (root.low + root.mid + root.high) / 3;
        root.bands = arr;
    }

    readonly property string cavaConf: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/macland-cava.conf"

    Process {
        id: cava
        command: ["sh", "-c",
            "command -v cava >/dev/null || exit 127; " +
            "printf '[general]\\nbars = " + root.bandCount + "\\nframerate = 30\\nsleep_timer = 0\\n" +
            "[output]\\nmethod = raw\\nraw_target = /dev/stdout\\ndata_format = ascii\\nascii_max_range = 100\\n" +
            "bar_delimiter = 59\\nframe_delimiter = 10\\n' > \"$1\" && exec cava -p \"$1\"",
            "sh", root.cavaConf]
        stdout: SplitParser {
            onRead: line => {
                const parts = line.split(";");
                const arr = [];
                for (let i = 0; i < parts.length && arr.length < root.bandCount; i++)
                    if (parts[i] !== "") arr.push(Math.min(1, parseInt(parts[i]) / 100));
                if (arr.length === root.bandCount) { root.cavaFrames++; root.setBands(arr); }
            }
        }
        onExited: code => {
            if (code === 127) root.cavaMissing = true;
            root.cavaFrames = 0;
            if (!root.playing) root.setBands(root.zeros());
        }
    }

    // cava sterowana ręcznie: po wyjściu procesu wiązanie `running` by się zerwało, a chcemy ją wznawiać
    onWantedChanged: syncCava()
    function syncCava() {
        const want = root.wanted && !root.cavaMissing;
        if (want !== cava.running) cava.running = want;
    }
    Timer { running: root.wanted && !root.cavaMissing && !cava.running; interval: 2000; repeat: true; onTriggered: root.syncCava() }

    // symulacja bez cava: miękki szum z „biciem” ~120 BPM, gdy gra; wygaszanie przy pauzie
    property real simT: 0
    Timer {
        running: root.users > 0 && !root.live && (root.playing || root.level > 0.01)
        interval: 33
        repeat: true
        onTriggered: {
            root.simT += 0.033;
            const t = root.simT, arr = [];
            const kick = root.playing ? Math.pow(Math.max(0, Math.cos(t * Math.PI * 2)), 6) : 0;
            for (let i = 0; i < root.bandCount; i++) {
                const f = i / root.bandCount;
                let v = 0;
                if (root.playing) {
                    v = 0.55 * (1 - f) * (0.5 + 0.5 * Math.sin(t * 3.1 + i * 0.7))
                      + 0.25 * Math.sin(t * 7.3 + i * 1.9) * Math.sin(t * 1.3 + i) + kick * (1 - f) * 0.6;
                    v = Math.max(0, Math.min(1, v + 0.15));
                } else {
                    v = root.bands[i] * 0.85;
                }
                arr.push(v);
            }
            root.setBands(arr);
        }
    }

    function fmt(sec) {
        if (!isFinite(sec) || sec < 0) sec = 0;
        const s = Math.floor(sec);
        return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0");
    }
}
