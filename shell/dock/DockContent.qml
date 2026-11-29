// Dock jak na Macu w liquid glass: szklana belka, ikony powiększane falą pod kursorem,
// kropka pod uruchomionymi apkami, klik = uruchom albo przełącz na okno. Po separatorze kosz.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import ".."

Item {
    id: dock

    // Przypięte apki, jedyne miejsce do zmiany. Z każdej grupy bierzemy pierwszy DesktopEntry, który jest w systemie;
    // brak żadnego = pozycja pominięta. `classes` to klasy okien (appId), gdy różnią się od id wpisu.
    readonly property var pinnedSpec: [
        { ids: ["firefox"], classes: ["firefox"] },
        { ids: ["kitty"], classes: ["kitty"] },
        { ids: ["org.kde.dolphin", "org.gnome.Nautilus"], classes: ["org.kde.dolphin", "org.gnome.nautilus"] },
        { ids: ["discord", "vesktop"], classes: ["discord", "vesktop"] },
        { ids: ["spotify", "spotify-launcher"], classes: ["spotify"] }
    ]

    // geometria (z Theme; reszta to proporcje względem ikony)
    readonly property real gap: 6                                       // odstęp między ikonami
    readonly property real pad: (Theme.dockHeight - Theme.dockIcon) / 2 // margines ikon w belce
    readonly property real slot: Theme.dockIcon + gap
    readonly property real sepW: 1 + 2 * gap
    readonly property real grow: 0.5                                    // ikona pod kursorem +50%
    readonly property real reach: slot * 2.5                            // zasięg fali
    readonly property real headroom: Math.max(0, Theme.dockIcon * grow - pad) + 4
    readonly property real bottomGap: 6
    readonly property real reservedHeight: Theme.dockHeight + bottomGap // exclusiveZone okna docka

    // przypięte, rozwiązane na DesktopEntry
    readonly property var pinned: {
        DesktopEntries.applications.values; // przelicz, gdy lista wpisów się zmieni
        const out = [];
        for (const spec of pinnedSpec) {
            for (const id of spec.ids) {
                const e = DesktopEntries.byId(id);
                if (!e) continue;
                const cls = spec.classes.map(c => c.toLowerCase());
                cls.push(e.id.toLowerCase());
                if (e.startupClass) cls.push(e.startupClass.toLowerCase());
                out.push({ entry: e, classes: cls });
                break;
            }
        }
        return out;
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
        return Theme.dockIcon * grow * s;
    }

    implicitWidth: baseRowW + extraMax + 2 * pad
    implicitHeight: Theme.dockHeight + headroom + bottomGap

    // kursor: pozycja w układzie docka, 0..1 jak bardzo powiększać (jedna krzywa z Theme)
    property var mx: null
    readonly property bool overDock: ipcHover >= 0 || (hh.hovered
        && hh.point.position.y >= height - bottomGap - Theme.dockHeight - headroom
        && hh.point.position.x >= baseX - pad && hh.point.position.x <= baseX + baseRowW + pad)
    property real hover: overDock ? 1 : 0
    Behavior on hover { NumberAnimation { duration: Theme.anim; easing.type: Theme.animEasing } }

    HoverHandler {
        id: hh
        onPointChanged: if (dock.overDock) dock.mx = point.position.x
    }

    // Uruchomienie apki. W labie (THEME_LAB) przez dbus-run-session (własny bus, żeby apka nie aktywowała się
    // w głównej sesji usera), a Firefox dodatkowo z --no-remote i świeżym profilem w /tmp.
    function launch(entry) {
        if (!Quickshell.env("THEME_LAB")) { entry.execute(); return; }
        const cmd = entry.command.filter(a => !/^%[a-zA-Z]$/.test(a));
        if (cmd.length === 0) return;
        const isFirefox = entry.id === "firefox" || cmd[0].split("/").pop() === "firefox";
        // wpis usera ma --marionette/--remote-debugging-port do jego Firefoksa; w labie bez tego (nie zajmujemy portu)
        if (isFirefox) for (let i = cmd.length - 1; i > 0; i--) {
            if (cmd[i] === "--marionette") cmd.splice(i, 1);
            else if (cmd[i] === "--remote-debugging-port") cmd.splice(i, i + 1 < cmd.length ? 2 : 1);
        }
        const script = isFirefox
            ? "p=$(mktemp -d /tmp/tl-firefox.XXXXXX); exec \"$@\" --no-remote --profile \"$p\""
            : "exec \"$@\"";
        Quickshell.execDetached(["dbus-run-session", "--", "sh", "-c", script, "sh"].concat(cmd));
    }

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
        height: Theme.dockHeight + (dock.overDock ? dock.headroom : 0)
    }

    GlassPanel {
        id: glass
        anchors { bottom: parent.bottom; bottomMargin: dock.bottomGap; horizontalCenter: parent.horizontalCenter }
        width: row.width + 2 * dock.pad - dock.gap
        height: Theme.dockHeight
    }

    Row {
        id: row
        anchors { bottom: glass.bottom; horizontalCenter: parent.horizontalCenter }
        height: Theme.dockHeight + dock.headroom

        Repeater {
            model: dock.pinned
            DockIcon {
                required property var modelData
                required property int index
                host: dock
                baseCenter: dock.baseCenter(index)
                iconName: modelData.entry.icon
                label: modelData.entry.name
                running: dock.windowsOf(modelData.classes).length > 0
                focused: dock.isFocused(modelData.classes)
                onActivated: button => dock.launchOrFocus(modelData, button)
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
                anchors { bottom: parent.bottom; bottomMargin: dock.pad + Theme.dockIcon * 0.125; horizontalCenter: parent.horizontalCenter }
                width: 1
                height: Theme.dockIcon * 0.75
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
    IpcHandler {
        target: "dock"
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
