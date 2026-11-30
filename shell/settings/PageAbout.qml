// O tym komputerze: host, system, CPU, GPU, RAM, wersje Hyprland/Quickshell i MacLand.
import Quickshell
import Quickshell.Io
import QtQuick
import ".."

SPage {
    id: page
    title: I18n.t("O tym komputerze", "About This Computer")

    readonly property string version: "0.1"
    readonly property string shellDir: decodeURIComponent(Qt.resolvedUrl("..").toString().replace("file://", ""))
    property var info: ({})

    Process {
        id: probe
        running: true
        command: ["sh", "-c", [
            "echo host=$(cat /etc/hostname 2>/dev/null || uname -n)",
            ". /etc/os-release 2>/dev/null; echo os=$PRETTY_NAME",
            "echo kernel=$(uname -r)",
            "echo cpu=$(sed -n 's/^model name[[:space:]]*: //p' /proc/cpuinfo | head -1)",
            "echo cores=$(nproc)",
            "echo gpu=$(lspci 2>/dev/null | grep -Ei 'vga|3d|display' | sed -E 's/^[0-9a-f:.]+ [^:]+: //; s/ \\(rev .*\\)//' | paste -sd ';')",
            "echo ram=$(awk '/MemTotal/ {print $2}' /proc/meminfo)",
            "echo hypr=$(hyprctl version 2>/dev/null | sed -n 's/^Hyprland \\([^ ]*\\).*/\\1/p' | head -1)",
            "echo qs=$(qs --version 2>/dev/null | awk '{print $2}' | head -1)",
            "echo git=$(git -C \"$1\" rev-parse --short HEAD 2>/dev/null)"
        ].join("; "), "sh", page.shellDir]
        stdout: StdioCollector {
            onStreamFinished: {
                const o = {}
                for (const l of text.split("\n")) {
                    const i = l.indexOf("=")
                    if (i > 0) o[l.slice(0, i)] = l.slice(i + 1).trim()
                }
                page.info = o
            }
        }
    }
    function val(k) { return page.info[k] ? page.info[k] : (probe.running ? "…" : I18n.t("nieznane", "unknown")) }
    // „NVIDIA Corporation AD106 [GeForce RTX 4060]” → „NVIDIA GeForce RTX 4060”
    function gpus() {
        if (!page.info.gpu) return val("gpu")
        return page.info.gpu.split(";").map(g => {
            const m = /^(\S+).*\[([^\]]+)\]/.exec(g)
            return m ? m[1] + " " + m[2] : g
        }).join("\n")
    }
    function ram() {
        const kb = parseInt(page.info.ram)
        if (!kb) return val("ram")
        return (kb / 1048576).toLocaleString(I18n.locale, "f", 1) + " GB"
    }

    // nagłówek: logo MacLand, nazwa hosta i wersja
    Row {
        spacing: 18
        Image {
            width: 64; height: 64
            sourceSize: Qt.size(128, 128)
            source: Qt.resolvedUrl("../assets/logo-f.svg")
            fillMode: Image.PreserveAspectFit
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4
            SText { text: page.val("host"); font.pixelSize: Theme.fontSizeLarge; font.weight: Font.Bold }
            SText { text: "MacLand " + page.version + (page.info.git ? " (" + page.info.git + ")" : ""); dim: true; font.pixelSize: Theme.fontSize }
        }
    }

    SGroup {
        SRow { label: I18n.t("System", "OS"); SText { text: page.val("os") } }
        SRow { label: I18n.t("Jądro", "Kernel"); SText { mono: true; text: page.val("kernel") } }
        SRow { label: I18n.t("Procesor", "Processor"); SText { width: 380; horizontalAlignment: Text.AlignRight; text: page.val("cpu") + (page.info.cores ? "  ·  " + page.info.cores + I18n.t(" wątków", " threads") : "") } }
        SRow { label: I18n.t("Grafika", "Graphics"); SText { width: 380; horizontalAlignment: Text.AlignRight; text: page.gpus(); elide: Text.ElideNone; wrapMode: Text.WordWrap } }
        SRow { label: I18n.t("Pamięć", "Memory"); SText { mono: true; text: page.ram() } }
    }

    SGroup {
        title: I18n.t("Oprogramowanie", "Software")
        SRow { label: "Hyprland"; SText { mono: true; text: page.val("hypr") } }
        SRow { label: "Quickshell"; SText { mono: true; text: page.val("qs") } }
        SRow { label: "MacLand"; SText { mono: true; text: page.version + (page.info.git ? " · " + page.info.git : "") } }
        SRow { label: I18n.t("Plik ustawień", "Settings file"); SText { mono: true; dim: true; text: Settings.path.replace(Quickshell.env("HOME"), "~") } }
    }
}
