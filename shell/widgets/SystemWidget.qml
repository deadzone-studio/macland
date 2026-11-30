// System (medium): procesor, karta graficzna, pamięć jak karta „Alterius Core” z ref 03, tylko w liquid glass.
// Każdy wiersz: co to (szare), nazwa (duża), szczegóły (mono), obciążenie na żywo (% i cienka kreska).
// Dane: /proc/cpuinfo, /proc/stat, /proc/meminfo, lspci; VRAM i obciążenie GPU z nvidia-smi albo sysfs amdgpu.
import QtQuick
import Quickshell
import Quickshell.Io
import ".."

WidgetCard {
    id: root
    size: "medium"

    // statyczne (raz na start)
    property string cpuName: ""
    property int cores: 0
    property int threads: 0
    property string gpuName: ""
    property real vramMiB: 0
    property string gpuKind: ""         // nvidia | amd | "" (brak odczytu obciążenia)
    property bool infoDone: false

    // na żywo (-1 = brak danych)
    property real cpuLoad: -1
    property real gpuLoad: -1
    property real memTotal: 0           // KiB
    property real memUsed: 0            // KiB
    property var lastStat: null

    // polska odmiana: 1 rdzeń, 4 rdzenie, 20 rdzeni (12–14 zawsze „rdzeni”)
    function plural(n, one, few, many) {
        const w = n === 1 ? one : (n % 10 >= 2 && n % 10 <= 4 && (n % 100 < 12 || n % 100 > 14)) ? few : many;
        return n + " " + w;
    }
    function gib(kib) { return kib / 1048576 }
    function fmtGB(gb) { return (gb >= 10 ? gb.toFixed(0) : gb.toFixed(1)).replace(".", I18n.lang === "pl" ? "," : ".") + " GB" }
    // MemTotal jest trochę mniejszy niż zamontowane kości; pokazujemy pełne GB jak w „Ten komputer”
    function installedGB(kib) { const g = gib(kib); return Math.ceil(g / 2) * 2 }

    Process {
        id: info
        running: true
        command: ["sh", "-c", [
            "export LC_ALL=C",
            "echo \"cpu=$(grep -m1 'model name' /proc/cpuinfo | cut -d: -f2- | sed 's/^ *//')\"",
            "echo \"cores=$(lscpu -p=core 2>/dev/null | grep -v '^#' | sort -u | wc -l)\"",
            "echo \"threads=$(nproc)\"",
            "g=$(lspci 2>/dev/null | grep -iE 'vga|3d controller' | head -1 | cut -d: -f3-)",
            "echo \"gpu=$g\"",
            "if command -v nvidia-smi >/dev/null && nvidia-smi -L >/dev/null 2>&1; then echo kind=nvidia; echo \"vram=$(nvidia-smi --query-gpu=memory.total --format=csv,noheader,nounits | head -1)\";",
            "else f=$(ls /sys/class/drm/card*/device/mem_info_vram_total 2>/dev/null | head -1); if [ -n \"$f\" ]; then echo kind=amd; echo \"vram=$(( $(cat $f) / 1048576 ))\"; fi; fi"
        ].join("\n")]
        stdout: SplitParser {
            onRead: line => {
                const i = line.indexOf("=");
                if (i < 0) return;
                const k = line.substring(0, i), v = line.substring(i + 1).trim();
                if (k === "cpu") root.cpuName = root.cleanCpu(v);
                else if (k === "cores") root.cores = parseInt(v) || 0;
                else if (k === "threads") root.threads = parseInt(v) || 0;
                else if (k === "gpu") root.gpuName = root.cleanGpu(v);
                else if (k === "kind") root.gpuKind = v;
                else if (k === "vram") root.vramMiB = parseFloat(v) || 0;
            }
        }
        onExited: root.infoDone = true
    }

    // „Intel(R) Core(TM) i7-14700F” → „Intel Core i7-14700F”; „AMD Ryzen 5 5600 6-Core Processor” → „AMD Ryzen 5 5600”
    function cleanCpu(s) {
        return s.replace(/\((R|TM)\)/gi, "").replace(/\s+CPU\s+@.*$/i, "").replace(/\s+\d+-Core Processor$/i, "")
            .replace(/\s+Processor$/i, "").replace(/\s+/g, " ").trim();
    }
    // „NVIDIA Corporation AD106 [GeForce RTX 4060] (rev a1)” → „GeForce RTX 4060”
    function cleanGpu(s) {
        const m = s.match(/\[([^\]]+)\]/g);
        if (m && m.length) return m[m.length - 1].slice(1, -1);
        return s.replace(/\(rev [^)]*\)/, "").replace(/Corporation|Advanced Micro Devices, Inc\.|Intel Corporation/g, "").trim();
    }

    // obciążenie CPU z różnicy /proc/stat, RAM z /proc/meminfo
    FileView { id: stat; path: "/proc/stat"; blockLoading: true; printErrors: false }
    FileView { id: meminfo; path: "/proc/meminfo"; blockLoading: true; printErrors: false }
    Process {
        id: gpuPoll
        command: root.gpuKind === "nvidia"
            ? ["nvidia-smi", "--query-gpu=utilization.gpu", "--format=csv,noheader,nounits"]
            : ["sh", "-c", "cat $(ls /sys/class/drm/card*/device/gpu_busy_percent 2>/dev/null | head -1)"]
        stdout: StdioCollector {
            onStreamFinished: { const v = parseFloat(text); root.gpuLoad = isNaN(v) ? -1 : v / 100 }
        }
    }

    function sample() {
        stat.reload();
        const l = (stat.text() || "").split("\n")[0].trim().split(/\s+/).slice(1).map(Number);
        if (l.length >= 4) {
            const idle = l[3] + (l[4] || 0);
            const total = l.reduce((a, b) => a + b, 0);
            if (lastStat) {
                const dt = total - lastStat.total;
                cpuLoad = dt > 0 ? 1 - (idle - lastStat.idle) / dt : cpuLoad;
            }
            lastStat = { idle: idle, total: total };
        }
        meminfo.reload();
        const m = {};
        for (const line of (meminfo.text() || "").split("\n")) {
            const p = line.match(/^(\w+):\s+(\d+)/);
            if (p) m[p[1]] = Number(p[2]);
        }
        if (m.MemTotal) { memTotal = m.MemTotal; memUsed = m.MemTotal - (m.MemAvailable || 0) }
        if (gpuKind !== "" && !gpuPoll.running) gpuPoll.running = true;
    }
    Timer { interval: 2000; repeat: true; running: root.visible; triggeredOnStart: true; onTriggered: root.sample() }

    Column {
        anchors.fill: parent
        spacing: 0

        SystemRow {
            width: parent.width; height: parent.height / 3
            label: I18n.t("Procesor", "Processor")
            value: root.cpuName || "—"
            detail: root.threads > 0
                ? (root.cores > 0 ? I18n.t(root.plural(root.cores, "rdzeń", "rdzenie", "rdzeni"), root.cores + " cores") + " · " : "")
                  + I18n.t(root.plural(root.threads, "wątek", "wątki", "wątków"), root.threads + " threads")
                : ""
            load: root.cpuLoad
        }
        SystemRow {
            width: parent.width; height: parent.height / 3
            label: I18n.t("Grafika", "Graphics")
            value: root.gpuName || (root.infoDone ? I18n.t("Nie wykryto", "Not detected") : "—")
            detail: root.vramMiB > 0 ? I18n.t(Math.round(root.vramMiB / 1024) + " GB pamięci wideo", Math.round(root.vramMiB / 1024) + " GB video memory") : ""
            load: root.gpuLoad
        }
        SystemRow {
            width: parent.width; height: parent.height / 3
            label: I18n.t("Pamięć", "Memory")
            value: root.memTotal > 0 ? root.installedGB(root.memTotal) + " GB" : "—"
            detail: root.memTotal > 0 ? I18n.t("zajęte ", "used ") + root.fmtGB(root.gib(root.memUsed)) : ""
            load: root.memTotal > 0 ? root.memUsed / root.memTotal : -1
        }
    }
}
