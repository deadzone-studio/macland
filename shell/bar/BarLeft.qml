// Lewa strona paska jak menu bar Maca: logo „F.”, nazwa aktywnej apki (bold), menu tekstowe.
// Menu działają na aktywnym oknie Hyprlanda; skróty po prawej to bindy z hypr/hyprland.lua (ALT).
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Io
import QtQuick
import ".."

Row {
    id: root
    spacing: 0

    // --- aktywne okno -------------------------------------------------------
    // Gdy menu bierze klawiaturę, Hyprland zgłasza brak aktywnego okna. Dlatego na czas otwartego menu
    // trzymamy okno z chwili otwarcia (frozen) — menu i nazwa apki dotyczą tego okna.
    property var frozen: null
    readonly property var win: openKey !== "" ? frozen : liveWin
    readonly property var liveWin: {
        // Hyprland.activeToplevel bywa pusty (np. shell wstał po tym, jak okno dostało fokus) — wtedy okno
        // aktywne wg protokołu Wayland, dopasowane do okna Hyprlanda
        let t = Hyprland.activeToplevel
        if (!t && ToplevelManager.activeToplevel)
            t = Hyprland.toplevels.values.find(h => h.wayland === ToplevelManager.activeToplevel) || null
        const ws = Hyprland.focusedWorkspace
        if (!t) return null
        if (t.workspace && ws && t.workspace.id !== ws.id) return null
        return t
    }
    readonly property var ipc: win ? win.lastIpcObject : ({})
    readonly property string appId: win ? (win.wayland ? win.wayland.appId : (ipc.class ?? "")) : ""
    // Okna samego MacLand (FloatingWindow z Quickshella) mają klasę org.quickshell; nazywamy je po ludzku po tytule,
    // a wpis „Quickshell” z DesktopEntry pomijamy (inaczej „Nowe okno” odpalałoby drugi quickshell).
    readonly property bool ownWindow: /^org\.quickshell$/i.test(appId)
    function ownName(title) {
        const t = (title || "").trim()
        if (/^(Ustawienia|Settings)\b/.test(t)) return I18n.t("Ustawienia systemowe", "System Settings")
        return t !== "" ? t : "MacLand"
    }
    readonly property var entry: appId !== "" && !ownWindow ? DesktopEntries.heuristicLookup(appId) : null
    readonly property string appName: {
        if (!win) return I18n.t("Pulpit", "Desktop")
        if (ownWindow) return ownName(win.title)
        if (entry && entry.name) return entry.name
        if (appId === "") return win.title || I18n.t("Okno", "Window")
        const base = appId.split(".").pop()
        return base.charAt(0).toUpperCase() + base.slice(1)
    }
    readonly property bool terminal: /kitty|alacritty|foot|wezterm|terminal|konsole|ghostty/i.test(appId)

    // --- dispatch: Hyprland 0.57 z configiem Lua przyjmuje wyrażenia hl.dsp.*, starszy — stare nazwy ---
    function dsp(lua, legacy) { Hyprland.dispatch(Hyprland.usingLua ? lua : legacy) }
    function keys(combo) {
        // wtype wysyła skrót do aktywnego okna, po zamknięciu menu i powrocie fokusu
        const mods = combo.slice(0, -1), key = combo[combo.length - 1]
        const args = ["wtype"]
        mods.forEach(m => args.push("-M", m))
        args.push(key)
        mods.forEach(m => args.push("-m", m))
        Quickshell.execDetached(["sh", "-c", "sleep 0.15; exec \"$@\"", "sh"].concat(args))
    }
    // okno Ustawień MacLand siedzi w shell.qml bez id, więc przez jego IPC. Celujemy w TEN quickshell po PID
    // ($PPID procesu z Process to my), a nie po ścieżce — przy kilku labach ścieżka trafiałaby w cudzy shell.
    function settings(section) {
        settingsProc.command = ["sh", "-c", "exec qs ipc --pid $PPID call settings open \"$1\"", "sh", section]
        settingsProc.running = true
    }
    Process { id: settingsProc }
    function copyKeys(k) { return root.terminal ? ["ctrl", "shift", k] : ["ctrl", k] }
    function copyHint(k) { return root.terminal ? "Ctrl+Shift+" + k.toUpperCase() : "Ctrl+" + k.toUpperCase() }

    // --- zawartość menu ---------------------------------------------------
    function menuFor(key) {
        const has = !!root.win
        switch (key) {
        case "logo": return [
            { label: I18n.t("O tym komputerze", "About This Computer"), run: () => root.settings("about") },
            { sep: true },
            { label: I18n.t("Ustawienia systemowe…", "System Settings…"), run: () => root.settings("") },
            { sep: true },
            { label: I18n.t("Zablokuj ekran", "Lock Screen"), run: () => Quickshell.execDetached(["hyprlock"]) },
            { label: I18n.t("Wyloguj ", "Log Out ") + (Quickshell.env("USER") || "") + "…", run: () => root.dsp("hl.dsp.exit()", "exit") }
        ]
        case "Plik": return [
            { label: I18n.t("Nowe okno", "New Window"), hint: root.entry ? "" : "Alt+Enter", enabled: !root.ownWindow,
              run: () => root.entry ? root.entry.execute() : Quickshell.execDetached(["kitty"]) },
            { label: I18n.t("Nowy terminal", "New Terminal"), hint: "Alt+Enter", run: () => Quickshell.execDetached(["kitty"]) },
            { sep: true },
            { label: I18n.t("Zamknij okno", "Close Window"), hint: "Alt+Q", enabled: has, run: () => root.dsp("hl.dsp.window.close()", "killactive") }
        ]
        case "Edycja": return [
            { label: I18n.t("Cofnij", "Undo"), hint: "Ctrl+Z", enabled: has, run: () => root.keys(["ctrl", "z"]) },
            { sep: true },
            { label: I18n.t("Wytnij", "Cut"), hint: "Ctrl+X", enabled: has && !root.terminal, run: () => root.keys(["ctrl", "x"]) },
            { label: I18n.t("Kopiuj", "Copy"), hint: root.copyHint("c"), enabled: has, run: () => root.keys(root.copyKeys("c")) },
            { label: I18n.t("Wklej", "Paste"), hint: root.copyHint("v"), enabled: has, run: () => root.keys(root.copyKeys("v")) },
            { label: I18n.t("Zaznacz wszystko", "Select All"), hint: "Ctrl+A", enabled: has && !root.terminal, run: () => root.keys(["ctrl", "a"]) }
        ]
        case "Widok": return [
            { label: I18n.t("Pełny ekran", "Full Screen"), hint: "Alt+F", enabled: has, checked: (ipc.fullscreen ?? 0) > 0,
              run: () => root.dsp("hl.dsp.window.fullscreen()", "fullscreen 0") },
            { label: I18n.t("Pływające", "Floating"), hint: "Alt+V", enabled: has, checked: ipc.floating === true,
              run: () => root.dsp('hl.dsp.window.float({ action = "toggle" })', "togglefloating") },
            { label: I18n.t("Przypnij na wszystkich pulpitach", "Pin to All Desktops"), enabled: has && ipc.floating === true, checked: ipc.pinned === true,
              run: () => root.dsp("hl.dsp.window.pin()", "pin") }
        ]
        case "Idź": {
            const cur = Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : -1
            const ids = Hyprland.workspaces.values.map(w => w.id).filter(id => id > 0)
            for (let i = 1; i <= 4; i++) if (!ids.includes(i)) ids.push(i)
            ids.sort((a, b) => a - b)
            return ids.map(id => ({
                label: I18n.t("Pulpit ", "Desktop ") + id, hint: id <= 9 ? "Alt+" + id : "", checked: id === cur,
                run: () => root.dsp("hl.dsp.focus({ workspace = " + id + " })", "workspace " + id)
            }))
        }
        case "Okno": {
            const wins = Hyprland.toplevels.values.filter(t => t.wayland)
            const list = wins.map(t => ({
                label: (/^org\.quickshell$/i.test(t.wayland.appId) ? root.ownName(t.title) : (t.title || t.wayland.appId || I18n.t("Okno", "Window"))) + (t.workspace ? "  ·  " + t.workspace.id : ""),
                checked: t === root.win,
                run: () => t.wayland.activate()
            }))
            return [
                { label: I18n.t("Wyśrodkuj", "Center"), enabled: has && ipc.floating === true, run: () => root.dsp("hl.dsp.window.center()", "centerwindow") },
                { label: I18n.t("Zamknij okno", "Close Window"), hint: "Alt+Q", enabled: has, run: () => root.dsp("hl.dsp.window.close()", "killactive") },
                { sep: true }
            ].concat(list.length ? list : [{ label: I18n.t("Brak otwartych okien", "No Open Windows"), enabled: false }])
        }
        }
        return []
    }

    // --- stan otwartego menu -------------------------------------------------
    property string openKey: ""
    property Item openItem: null
    function toggle(key, item) {
        if (openKey === key && openItem === item) { openKey = ""; return }
        show(key, item)
    }
    function show(key, item) {
        if (openKey === "") frozen = liveWin
        Hyprland.refreshToplevels()
        Hyprland.refreshWorkspaces()
        openItem = item
        openKey = key
    }

    // Menu tworzone przy otwarciu i niszczone przy zamknięciu; ekran paska dostaje raz, przy tworzeniu
    // (bez QWindow::setScreen na żywym oknie — to wywracało quickshella przy przeładowaniu i zmianie ekranów).
    LazyLoader {
        id: menuLoader
        active: root.openKey !== ""
        LeftMenu {
            screen: root.QsWindow.window ? root.QsWindow.window.screen : null
            barWindow: root.QsWindow.window
            menuX: root.openItem ? root.openItem.mapToItem(null, 0, 0).x : 0
            entries: root.openKey !== "" ? root.menuFor(root.openKey) : []
            onDismiss: root.openKey = ""
            onChosen: run => { root.pending = run; runLater.restart() }
        }
    }
    readonly property var menu: menuLoader.item
    // akcja z menu po jego zamknięciu, gdy klawiatura i aktywne okno wróciły do apki (dispatch działa na aktywnym oknie)
    property var pending: null
    Timer { id: runLater; interval: Theme.anim; onTriggered: { const f = root.pending; root.pending = null; if (f) f() } }

    // --- pasek -----------------------------------------------------------------
    LeftTitle {
        id: logo
        implicitWidth: 34
        open: root.openKey === "logo"
        onClicked: root.toggle("logo", logo)
        onEntered: if (root.openKey !== "") root.show("logo", logo)

        Text {
            id: f
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: -2
            text: "F"
            color: Theme.text
            font.family: Theme.font
            font.pixelSize: Theme.fontSize + 4
            font.weight: Font.Black
        }
        Rectangle {
            width: 4; height: 4; radius: 2
            color: Theme.accent
            x: f.x + f.width + 1
            y: f.y + f.height - f.font.pixelSize * 0.32
        }
    }

    LeftTitle {
        id: app
        text: root.appName
        bold: true
        open: root.openItem === app && root.openKey !== ""
        onClicked: root.toggle("Okno", app)
        onEntered: if (root.openKey !== "") root.show("Okno", app)
    }

    // --- sterowanie testowe: qs ipc -p <shell> call barleft open|close|state --------------------
    // Idzie tą samą ścieżką co mysz: open = kliknięcie w tytuł, close = Esc / klik poza menu.
    // klucze menu zostają polskie (też w IPC), angielskie nazwy przyjmowane jako aliasy
    readonly property var titlesEn: ({ "Plik": "File", "Edycja": "Edit", "Widok": "View", "Idź": "Go", "Okno": "Window" })
    function titleText(key) { return I18n.t(key, titlesEn[key] || key) }
    function titleFor(key) {
        for (const pl in titlesEn) if (titlesEn[pl] === key) key = pl
        if (key === "F" || key === "logo") return logo
        if (key === "app") return app
        for (let i = 0; i < titles.count; i++)
            if (titles.itemAt(i).modelData === key) return titles.itemAt(i)
        return null
    }
    function stateText() {
        if (openKey === "") return "zamkniete"
        const k = openKey === "logo" ? "F" : (openItem === app ? "app" : openKey)
        if (!menu) return k + ": …"
        const cur = menu.entries[menu.current]
        return k + ": " + menu.entries.filter(e => !e.sep).map(e => e.label).join(" | ")
            + " [wybrane: " + (cur ? cur.label : "-") + "]"
    }
    // sterowanie testowe (qs ipc ... call barleft ...): IpcHandler jest raz w Bar.qml i woła te funkcje
    // na pasku głównego ekranu — przy kilku ekranach każdy pasek ma swoje BarLeft.
    function ipcOpen(key) {
        const t = root.titleFor(key)
        if (!t) return "nieznane menu: " + key + " (F, app, Plik/File, Edycja/Edit, Widok/View, Idź/Go, Okno/Window)"
        if (!t.open) t.clicked()
        return root.stateText()
    }
    function ipcClose() { if (menu) menu.dismiss(); return root.stateText() }
    // n-ta pozycja otwartego menu (od 0, bez separatorów, jak w state()) — jak strzałki + Enter
    function ipcPick(i) {
        if (!menu) return "menu zamkniete"
        const e = menu.entries.filter(e => !e.sep)[i]
        if (!e) return "brak pozycji " + i
        if (e.enabled === false) return "wylaczone: " + e.label
        const label = e.label
        menu.pick(i)
        return "wybrano: " + label
    }

    Repeater {
        id: titles
        model: ["Plik", "Edycja", "Widok", "Idź", "Okno"]
        LeftTitle {
            id: t
            required property string modelData
            text: root.titleText(modelData)
            open: root.openKey === modelData && root.openItem === t
            onClicked: root.toggle(modelData, t)
            onEntered: if (root.openKey !== "") root.show(modelData, t)
        }
    }
}
