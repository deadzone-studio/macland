// Dock jak na Macu w liquid glass: szklana belka, ikony powiększane falą pod kursorem,
// kropka pod uruchomionymi apkami, klik = uruchom albo przełącz na okno. Po separatorze kosz.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import ".."
import "../launchpad"

Item {
    id: dock

    // Przypięte apki: Settings.dockPinned (id DesktopEntry), pusta lista = domyślne. Gdy id nie ma w systemie,
    // próbujemy zamienników z tej samej grupy (np. spotify → spotify-launcher, Nautilus ↔ Dolphin); brak = pominięta.
    // `classes` to klasy okien (appId), gdy różnią się od id wpisu.
    readonly property var defaultPinned: ["firefox", "kitty", "org.gnome.Nautilus", "discord", "spotify"]
    readonly property var groups: [
        { ids: ["firefox"], classes: ["firefox"] },
        { ids: ["kitty"], classes: ["kitty"] },
        { ids: ["org.gnome.Nautilus", "org.kde.dolphin"], classes: ["org.gnome.nautilus", "org.kde.dolphin"], files: true },
        { ids: ["discord", "vesktop"], classes: ["discord", "vesktop"] },
        { ids: ["spotify", "spotify-launcher"], classes: ["spotify"] }
    ]

    // geometria: rozmiar ikony i powiększenie z Ustawień, reszta to proporcje względem ikony
    readonly property real iconSize: Settings.dockIconSize
    readonly property real barHeight: iconSize + (Theme.dockHeight - Theme.dockIcon) // wysokość belki
    readonly property real gap: 6                                       // odstęp między ikonami
    readonly property real pad: (barHeight - iconSize) / 2              // margines ikon w belce
    readonly property real slot: iconSize + gap
    readonly property real sepW: 1 + 2 * gap
    readonly property real grow: Settings.dockMagnify ? Math.max(0, Settings.dockMagnifyScale - 1) : 0 // +x pod kursorem
    readonly property real reach: slot * 2.5                            // zasięg fali
    readonly property real headroom: Math.max(0, iconSize * grow - pad) + 4
    readonly property real bottomGap: 6
    readonly property real reservedHeight: barHeight + bottomGap        // exclusiveZone okna docka

    // przypięte, rozwiązane na DesktopEntry; Launchpad zaraz po menedżerze plików (jak w macOS po Finderze),
    // bez menedżera plików na początku; Ustawienia na końcu przypiętych
    readonly property var pinned: {
        DesktopEntries.applications.values; // przelicz, gdy lista wpisów się zmieni
        const ids = Settings.dockPinned && Settings.dockPinned.length > 0 ? Settings.dockPinned : defaultPinned;
        const out = [];
        const used = {};
        let launchpadAt = 0;
        for (const id of ids) {
            const g = groups.find(x => x.ids.includes(id));
            const tries = g ? [id].concat(g.ids.filter(x => x !== id)) : [id];
            for (const t of tries) {
                const e = DesktopEntries.byId(t);
                if (!e || used[e.id]) continue;
                used[e.id] = true;
                const cls = (g ? g.classes : []).map(c => c.toLowerCase());
                cls.push(e.id.toLowerCase());
                if (e.startupClass) cls.push(e.startupClass.toLowerCase());
                out.push({ entry: e, classes: cls });
                if (g && g.files && launchpadAt === 0) launchpadAt = out.length;
                break;
            }
        }
        out.splice(launchpadAt, 0, { launchpad: true, entry: null, classes: [] });
        out.push({ settings: true, entry: null, classes: [] });
        return out;
    }

    // Ustawienia MacLand: okno ma IPC `settings`, wołamy je w tej samej instancji quickshella (po pid)
    function openSettings() { settingsCall.running = true }
    Process {
        id: settingsCall
        command: ["qs", "ipc", "--pid", String(Quickshell.processId), "call", "settings", "open", ""]
        stderr: StdioCollector { onStreamFinished: if (text.trim() !== "") console.warn("dock: settings open:", text.trim()) }
    }

    // uruchomione, ale nieprzypięte (jak na Macu stoją za przypiętymi)
    readonly property var extras: {
        const seen = {};
        const out = [];
        for (const t of ToplevelManager.toplevels.values) {
            const id = (t.appId || "").toLowerCase();
            if (!id || seen[id]) continue;
            seen[id] = true;
            if (pinned.some(p => p.classes.includes(id))) continue;
            const e = DesktopEntries.heuristicLookup(t.appId);
            out.push({ entry: e, classes: [id], appId: t.appId });
        }
        return out;
    }

    function windowsOf(classes) {
        return ToplevelManager.toplevels.values.filter(t => classes.includes((t.appId || "").toLowerCase()));
    }
    function isFocused(classes) {
        const a = ToplevelManager.activeToplevel;
        return a !== null && classes.includes((a.appId || "").toLowerCase());
    }
    // klik: brak okien albo środkowy przycisk = nowa instancja; inaczej przełącz (kolejne kliknięcia przechodzą po oknach)
    function launchOrFocus(item, button) {
        const wins = windowsOf(item.classes);
        if (wins.length === 0 || button === Qt.MiddleButton) {
            if (item.entry) launch(item.entry);
            return;
        }
        const i = wins.findIndex(w => w.activated);
        wins[(i + 1) % wins.length].activate();
    }

    // układ bez powiększenia, z niego liczona fala (bez pętli: powiększenie nie przesuwa punktów odniesienia)
    readonly property int count: pinned.length + extras.length + 1
    readonly property real baseRowW: count * slot + sepW
    readonly property real baseX: (width - baseRowW) / 2
    function baseCenter(i) { return baseX + i * slot + slot / 2 + (i >= count - 1 ? sepW : 0) }
    // największe poszerzenie przy fali, żeby okno nie musiało zmieniać szerokości w ruchu
    readonly property real extraMax: {
        let s = 0;
        for (let k = -3; k <= 3; k++) {
            const d = Math.abs(k * slot);
            if (d < reach) s += (1 + Math.cos(Math.PI * d / reach)) / 2;
        }
        return dock.iconSize * grow * s;
    }

    implicitWidth: baseRowW + extraMax + 2 * pad
    implicitHeight: dock.barHeight + headroom + bottomGap

    // kursor: pozycja w układzie docka, 0..1 jak bardzo powiększać (jedna krzywa z Theme)
    property var mx: null
    readonly property bool overDock: ipcHover >= 0 || (hh.hovered
        && hh.point.position.y >= height - bottomGap - dock.barHeight - headroom
        && hh.point.position.x >= baseX - pad && hh.point.position.x <= baseX + baseRowW + pad)
    property real hover: overDock ? 1 : 0
    Behavior on hover { NumberAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }

    HoverHandler {
        id: hh
        onPointChanged: if (dock.overDock) dock.mx = point.position.x
    }

    // Uruchomienie apki. W labie (THEME_LAB) przez dbus-run-session (własny bus, żeby apka nie aktywowała się
    // w głównej sesji usera), a Firefox dodatkowo z --no-remote i świeżym profilem w /tmp.
    function launch(entry) { AppLaunch.launch(entry) }

    // Kosz w menedżerze plików. W labie (THEME_LAB) gio/D-Bus otworzyłby okno w głównej sesji usera (wspólny bus),
    // więc odpalamy menedżer jako nowy proces z własnym busem (dbus-run-session): okno trafia na WAYLAND_DISPLAY labu.
    function openTrash() {
        if (Quickshell.env("THEME_LAB")) {
            Quickshell.execDetached(["dbus-run-session", "sh", "-c",
                "if command -v dolphin >/dev/null; then exec dolphin --new-window trash:/; else exec nautilus --new-window trash:///; fi"]);
        } else {
            Quickshell.execDetached(["gio", "open", "trash:///"]);
        }
    }

    // kosz: pełny/pusty z ~/.local/share/Trash/files
    property bool trashFull: false
    Process {
        id: trashCheck
        command: ["sh", "-c", "ls -A \"$HOME/.local/share/Trash/files\" 2>/dev/null | head -c 1"]
        stdout: StdioCollector { onStreamFinished: dock.trashFull = text.length > 0 }
    }
    Timer { interval: 5000; repeat: true; running: true; triggeredOnStart: true; onTriggered: trashCheck.running = true }

    // obszar klikalny dla maski okna: belka, a przy powiększeniu też zapas nad nią (żeby fala nie gasła na wystającej ikonie)
    readonly property Item hitArea: hit
    Item {
        id: hit
        anchors { bottom: glass.bottom; left: glass.left; right: glass.right }
        height: dock.barHeight + (dock.overDock ? dock.headroom : 0)
    }

    GlassPanel {
        id: glass
        anchors { bottom: parent.bottom; bottomMargin: dock.bottomGap; horizontalCenter: parent.horizontalCenter }
        width: row.width + 2 * dock.pad - dock.gap
        height: dock.barHeight
    }

    Row {
        id: row
        anchors { bottom: glass.bottom; horizontalCenter: parent.horizontalCenter }
        height: dock.barHeight + dock.headroom

        Repeater {
            model: dock.pinned
            DockIcon {
                required property var modelData
                required property int index
                host: dock
                baseCenter: dock.baseCenter(index)
                iconName: modelData.entry ? modelData.entry.icon : (modelData.settings ? "preferences-system" : "")
                iconSource: modelData.launchpad ? Qt.resolvedUrl("../assets/icons/launchpad.svg") : ""
                label: modelData.launchpad ? "Launchpad" : modelData.settings ? I18n.t("Ustawienia", "Settings") : modelData.entry.name
                running: dock.windowsOf(modelData.classes).length > 0
                focused: dock.isFocused(modelData.classes)
                onActivated: button => modelData.launchpad ? LaunchpadState.toggle()
                    : modelData.settings ? dock.openSettings() : dock.launchOrFocus(modelData, button)
            }
        }

        Repeater {
            model: dock.extras
            DockIcon {
                required property var modelData
                required property int index
                host: dock
                baseCenter: dock.baseCenter(dock.pinned.length + index)
                iconName: modelData.entry ? modelData.entry.icon : modelData.appId
                label: modelData.entry ? modelData.entry.name : modelData.appId
                running: true
                focused: dock.isFocused(modelData.classes)
                onActivated: button => dock.launchOrFocus(modelData, button)
            }
        }

        // separator
        Item {
            width: dock.sepW
            height: row.height
            Rectangle {
                anchors { bottom: parent.bottom; bottomMargin: dock.pad + dock.iconSize * 0.125; horizontalCenter: parent.horizontalCenter }
                width: 1
                height: dock.iconSize * 0.75
                color: Theme.glassStroke
            }
        }

        DockIcon {
            id: trash
            host: dock
            baseCenter: dock.baseCenter(dock.count - 1)
            // lab nie ustawia motywu ikon (sam hicolor), wtedy bierzemy kosz z Papirusa
            readonly property string trashName: dock.trashFull ? "user-trash-full" : "user-trash"
            iconSource: Quickshell.iconPath(trashName, true) || ("file:///usr/share/icons/Papirus/64x64/places/" + trashName + ".svg")
            label: I18n.t("Kosz", "Trash")
            onActivated: dock.openTrash()
        }
    }

    // dymek z nazwą nad ikoną pod kursorem
    readonly property Item hoveredIcon: {
        const all = icons();
        if (ipcHover >= 0) return all[ipcHover] || null;
        for (const c of all) if (c.hovered) return c;
        return null;
    }
    DockTooltip {
        target: dock.hoveredIcon ? dock.hoveredIcon.iconItem : null
        text: dock.hoveredIcon ? dock.hoveredIcon.label : ""
    }

    // ikony w kolejności na ekranie (przypięte, uruchomione, kosz); separator pomijamy
    function icons() {
        const out = [];
        for (let i = 0; i < row.children.length; i++) {
            const c = row.children[i];
            if (c.iconItem !== undefined) out.push(c);
        }
        return out;
    }

    // Sterowanie testowe: qs ipc -p <shell> call dock click|hover|list. Idzie tą samą ścieżką co mysz
    // (sygnał activated ikony, ta sama fala i dymek), tylko indeks zamiast kursora.
    property int ipcHover: -1
    Component.onCompleted: DockOwner.claim(dock)
    Component.onDestruction: DockOwner.release(dock)
    IpcHandler {
        target: "dock"
        enabled: DockOwner.owner === dock
        function click(i: int): string {
            const c = dock.icons()[i];
            if (!c) return "brak ikony " + i;
            c.activated(Qt.LeftButton);
            return "klik: " + c.label;
        }
        function hover(i: int): string {
            const c = dock.icons()[i];
            if (i < 0 || !c) { dock.ipcHover = -1; return "hover: brak"; }
            dock.mx = c.baseCenter;
            dock.ipcHover = i;
            return "hover: " + c.label;
        }
        function list(): string {
            return dock.icons().map((c, i) => i + "\t" + c.label + "\t" + (c.running ? "uruchomiona" : "-")).join("\n");
        }
    }
}
