// Logika Spotlight: z frazy robi listę wyników w grupach (kalkulator, aplikacje, akcje, pliki).
// Wynik: { group, title, subtitle, icon, hint, run() }. Pliki przychodzą asynchronicznie z fd.
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtQuick
import ".."

Item {
    id: root
    property string query: ""
    signal launched()                     // po uruchomieniu wyniku (Spotlight się zamyka)

    readonly property string q: norm(query.trim())
    readonly property string home: Quickshell.env("HOME")

    // ostatnio uruchamiane apki: [id, ...] (najnowsze pierwsze). W katalogu konfigu MacLand, bo laby agentów
    // mają własny XDG_CONFIG_HOME i nie mieszają usera listy ostatnich.
    property var recent: []
    FileView {
        id: recentFile
        path: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/macland/spotlight-recent.json"
        printErrors: false
        onLoaded: { try { root.recent = JSON.parse(text()) } catch (e) { root.recent = [] } }
        onLoadFailed: root.recent = []
    }
    function remember(id) {
        const r = [id].concat(recent.filter(x => x !== id)).slice(0, 20)
        recent = r
        recentFile.setText(JSON.stringify(r))
    }

    // --- dopasowanie ---------------------------------------------------------
    // małe litery bez polskich ogonków: „ustaw” trafia w „Ustawienia”, „zolw” w „żółw”
    function norm(s) {
        return (s || "").toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "").replace(/ł/g, "l")
    }
    // wynik 0 = brak; wyżej = lepiej. Początek > początek słowa > środek > litery po kolei (tylko gdy fuzzy,
    // od 3 znaków i bez dużych przerw, żeby „kit” nie łapał „pakietów”)
    function score(q, text, fuzzy) {
        const t = norm(text)
        if (!q || !t) return 0
        if (t.startsWith(q)) return 100 - Math.min(20, t.length - q.length)
        if (t.split(/[\s\-_.]+/).some(w => w.startsWith(q))) return 75
        if (t.indexOf(q) >= 0) return 55
        if (!fuzzy || q.length < 3) return 0
        let i = 0, gaps = 0, last = -1
        for (let c = 0; c < t.length && i < q.length; c++) {
            if (t[c] === q[i]) { if (last >= 0) gaps += c - last - 1; last = c; i++ }
        }
        return i === q.length && gaps <= q.length ? 35 - gaps * 3 : 0
    }

    // --- uruchamianie (jak dock: w labie własny D-Bus, żeby nie otwierać okien w sesji usera) ---
    function launch(entry) {
        remember(entry.id)
        if (!Quickshell.env("THEME_LAB")) { entry.execute(); return }
        const cmd = entry.command.filter(a => !/^%[a-zA-Z]$/.test(a))
        if (cmd.length === 0) return
        const isFirefox = entry.id === "firefox" || cmd[0].split("/").pop() === "firefox"
        if (isFirefox) for (let i = cmd.length - 1; i > 0; i--) {
            if (cmd[i] === "--marionette") cmd.splice(i, 1)
            else if (cmd[i] === "--remote-debugging-port") cmd.splice(i, i + 1 < cmd.length ? 2 : 1)
        }
        const script = isFirefox ? "p=$(mktemp -d /tmp/tl-firefox.XXXXXX); exec \"$@\" --no-remote --profile \"$p\"" : "exec \"$@\""
        Quickshell.execDetached(["dbus-run-session", "--", "sh", "-c", script, "sh"].concat(cmd))
    }
    function openPath(p) {
        if (Quickshell.env("THEME_LAB")) Quickshell.execDetached(["dbus-run-session", "--", "xdg-open", p])
        else Quickshell.execDetached(["xdg-open", p])
    }
    function icon(name, fallback) { return Quickshell.iconPath(name, fallback || "application-x-executable") }

    // --- kalkulator ----------------------------------------------------------
    // tylko cyfry, operatory i nawiasy, więc eval nie dostanie nic innego niż arytmetyki
    readonly property var calc: {
        const s = query.trim().replace(/^=/, "")
        if (!/^[\d\s+\-*/%^().,]+$/.test(s) || !/\d/.test(s) || !/[+\-*/%^]/.test(s.replace(/^\s*-/, ""))) return null
        try {
            const v = Function('"use strict"; return (' + s.replace(/,/g, ".").replace(/\^/g, "**") + ")")()
            if (typeof v !== "number" || !isFinite(v)) return null
            const out = Number.isInteger(v) ? String(v) : String(parseFloat(v.toPrecision(12)))
            return I18n.lang === "en" ? out : out.replace(".", ",")
        } catch (e) { return null }
    }

    // --- aplikacje -----------------------------------------------------------
    readonly property var apps: {
        const all = DesktopEntries.applications.values.filter(e => !e.noDisplay)
        if (!q) {
            // pusta fraza: ostatnio uruchamiane
            return recent.map(id => all.find(e => e.id === id)).filter(e => !!e).slice(0, 5)
        }
        const scored = []
        for (const e of all) {
            let s = Math.max(score(q, e.name, true), score(q, e.id) * 0.8, score(q, e.genericName) * 0.7,
                             ...(e.keywords || []).map(k => score(q, k) * 0.6))
            if (s <= 0) continue
            const r = recent.indexOf(e.id)
            if (r >= 0) s += 30 - Math.min(r, 15)           // ostatnio uruchamiane wyżej
            scored.push({ e, s })
        }
        scored.sort((a, b) => b.s - a.s || a.e.name.localeCompare(b.e.name))
        return scored.slice(0, 6).map(x => x.e)
    }

    // --- akcje systemu ------------------------------------------------------
    readonly property var actionList: [
        { pl: "Zablokuj ekran", en: "Lock Screen", keys: "lock zablokuj blokada", icon: "system-lock-screen",
          run: () => Quickshell.execDetached(["hyprlock"]) },
        { pl: "Wyloguj", en: "Log Out", keys: "logout wyloguj exit wyjdz", icon: "system-log-out",
          run: () => Hyprland.dispatch(Hyprland.usingLua ? "hl.dsp.exit()" : "exit") },
        { pl: "Ustawienia MacLand", en: "MacLand Settings", keys: "settings ustawienia preferencje preferences",
          icon: "preferences-system",
          run: () => Quickshell.execDetached(["qs", "ipc", "-p", Quickshell.shellDir, "call", "settings", "open", ""]) }
    ]
    readonly property var actions: {
        if (!q) return []
        return actionList.map(a => ({ a, s: Math.max(score(q, a.pl), score(q, a.en), ...a.keys.split(" ").map(k => score(q, k) * 0.9)) }))
                         .filter(x => x.s >= 50).sort((x, y) => y.s - x.s).map(x => x.a)
    }

    // --- pliki (fd, ~ do 2 poziomów, od 3 znaków, z limitem) ------------------
    property var files: []
    property string filesFor: ""
    Timer {
        id: fileDebounce
        interval: 160
        onTriggered: {
            const t = root.query.trim()
            if (t.length < 3 || root.calc !== null) { root.files = []; return }
            fd.running = false
            fd.want = t
            fd.command = ["fd", "--max-depth", "2", "--fixed-strings", "--ignore-case", "--max-results", "6",
                          "--absolute-path", "--", t, root.home]
            fd.running = true
        }
    }
    onQueryChanged: { if (query.trim().length < 3) { files = []; filesFor = "" } fileDebounce.restart() }
    Process {
        id: fd
        property string want
        stdout: StdioCollector {
            onStreamFinished: {
                if (fd.want !== root.query.trim()) return     // fraza zmieniła się w międzyczasie
                root.files = text.split("\n").filter(l => l.length > 0)
                root.filesFor = fd.want
            }
        }
    }

    // --- wynik końcowy --------------------------------------------------------
    readonly property var results: {
        const out = []
        if (calc !== null) {
            const v = calc
            out.push({ group: "calc", title: v, subtitle: query.trim().replace(/^=/, "") + " =",
                       icon: icon("accessories-calculator"), hint: I18n.t("Kopiuj", "Copy"),
                       run: () => { Quickshell.clipboardText = v } })
        }
        for (const e of apps) {
            const entry = e
            out.push({ group: q ? "apps" : "recent", title: e.name, subtitle: e.genericName || e.comment || "",
                       icon: icon(e.icon), hint: I18n.t("Otwórz", "Open"), run: () => root.launch(entry) })
        }
        for (const a of actions) {
            const act = a
            out.push({ group: "actions", title: I18n.t(a.pl, a.en), subtitle: I18n.t("Akcja systemu", "System action"),
                       icon: icon(a.icon), hint: I18n.t("Wykonaj", "Run"), run: act.run })
        }
        for (const f of files) {
            const path = f.replace(/\/$/, ""), isDir = f.endsWith("/")
            const name = path.split("/").pop()
            out.push({ group: "files", title: name, subtitle: "~" + path.slice(root.home.length),
                       icon: icon(isDir ? "folder" : "text-x-generic"), hint: I18n.t("Otwórz", "Open"),
                       run: () => root.openPath(path) })
        }
        return out
    }
    readonly property bool searchingFiles: fd.running || fileDebounce.running

    function groupName(g) {
        return { calc: I18n.t("Kalkulator", "Calculator"), apps: I18n.t("Aplikacje", "Applications"),
                 recent: I18n.t("Ostatnio używane", "Recently Used"), actions: I18n.t("Akcje", "Actions"),
                 files: I18n.t("Pliki", "Files") }[g] || g
    }

    function activate(i) {
        const r = results[i]
        if (!r) return
        r.run()
        launched()
    }
}
