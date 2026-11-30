pragma Singleton
// Stan powiadomień MacLand: serwer org.freedesktop.Notifications, lista, dymki, tryb Nie przeszkadzać.
// Serwer startuje TYLKO, gdy nazwy na D-Bus nikt nie trzyma (sprawdzane przy starcie/przeładowaniu):
// w sesji usera działa jego własny shell i jego powiadomień nie zabieramy.
// MACLAND_NOTIFICATIONS=off wyłącza serwer, =force pomija sprawdzanie (np. pod dbus-run-session).
// Pasek może czytać stąd `dnd`, `count`, `active` (import "../notifications").
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import QtQuick
import ".."

Singleton {
    id: root

    // --- czy ten shell jest serwerem powiadomień ---
    readonly property string mode: Quickshell.env("MACLAND_NOTIFICATIONS") || "auto"
    property bool nameFree: false
    property bool checked: false
    readonly property bool active: mode === "force" || (mode !== "off" && checked && nameFree)
    // dlaczego nie działa (pokazywane w centrum zamiast pustej listy)
    readonly property string inactiveReason: mode === "off" ? "off" : (!checked ? "checking" : (nameFree ? "" : "busy"))

    Process {
        id: ownerCheck
        running: root.mode === "auto"
        command: ["dbus-send", "--session", "--print-reply", "--dest=org.freedesktop.DBus", "/org/freedesktop/DBus",
                  "org.freedesktop.DBus.NameHasOwner", "string:org.freedesktop.Notifications"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.nameFree = this.text.indexOf("boolean false") >= 0;
                root.checked = true;
            }
        }
        // bez dbus-send nie wiemy, czy ktoś trzyma nazwę: bezpieczniej nie startować
        onExited: code => { if (code !== 0) { root.nameFree = false; root.checked = true; } }
    }

    LazyLoader {
        active: root.active
        NotificationServer {
            keepOnReload: true
            bodySupported: true
            bodyMarkupSupported: true
            bodyHyperlinksSupported: false
            bodyImagesSupported: false
            actionsSupported: true
            imageSupported: true
            persistenceSupported: true
            onNotification: n => root.add(n)
        }
    }

    // --- lista: najnowsze na początku; wpis = { n, time, popup } ---
    property var items: []
    readonly property int count: items.length
    readonly property var popups: items.filter(e => e.popup)
    property bool dnd: false
    property bool centerOpen: false
    // zmienia się co minutę, żeby „5 min temu” się odświeżało
    property date now: clock.date
    SystemClock { id: clock; precision: SystemClock.Minutes }

    function add(n) {
        n.tracked = true;
        const critical = n.urgency === NotificationUrgency.Critical;
        // podmiana (replaces_id): ten sam obiekt wraca, przenosimy go na górę
        const rest = items.filter(e => e.n !== n);
        // dymek: nie w trybie Nie przeszkadzać (chyba że krytyczne) i nie, gdy centrum jest otwarte
        const entry = { n: n, time: new Date(), popup: (!dnd || critical) && !centerOpen };
        items = [entry].concat(rest);
        n.closed.connect(() => root.forget(n));
    }
    function entryOf(n) { return items.find(e => e.n === n) || { n: n, time: new Date(), popup: false }; }
    function forget(n) { items = items.filter(e => e.n !== n); }
    // dymek znika (czas minął / zamknięty), powiadomienie zostaje w centrum
    function hidePopup(n) {
        items = items.map(e => e.n === n ? { n: e.n, time: e.time, popup: false } : e);
    }
    function dismiss(n) { if (n) n.dismiss(); forget(n); }
    function clearApp(app) { for (const e of items.filter(e => appKey(e.n) === app)) e.n.dismiss(); items = items.filter(e => appKey(e.n) !== app); }
    function clearAll() { for (const e of items) e.n.dismiss(); items = []; }
    function hideAllPopups() { items = items.map(e => ({ n: e.n, time: e.time, popup: false })); }

    // klik w dymek/kartę: akcja „default”, jeśli apka ją dała
    function activate(n) {
        const def = Array.prototype.find.call(n.actions, a => a.identifier === "default");
        if (def) def.invoke();
        if (!n.resident) dismiss(n);
    }

    function appKey(n) { return n.appName || n.desktopEntry || I18n.t("Inne", "Other"); }
    // grupy dla centrum: [{ app, items: [...] }], kolejność wg najnowszego w grupie
    readonly property var groups: {
        const map = {}, order = [];
        for (const e of items) {
            const k = appKey(e.n);
            if (!map[k]) { map[k] = []; order.push(k); }
            map[k].push(e);
        }
        return order.map(k => ({ app: k, items: map[k] }));
    }

    function ago(t) {
        const min = Math.floor((root.now - t) / 60000);
        if (min < 1) return I18n.t("teraz", "now");
        if (min < 60) return I18n.t(min + " min temu", min + "m ago");
        const h = Math.floor(min / 60);
        if (h < 24) return I18n.t(h + " godz. temu", h + "h ago");
        return I18n.locale.toString(t, I18n.t("d MMM, HH:mm", "MMM d, h:mm AP"));
    }

    // ikona: obrazek z powiadomienia, ścieżka/URL ikony apki, nazwa z motywu, wpis .desktop
    function iconFor(n) {
        if (n.image) return n.image;
        const ic = n.appIcon || "";
        if (ic.startsWith("/")) return "file://" + ic;
        if (ic.indexOf("://") > 0) return ic;
        return Quickshell.iconPath(ic || n.desktopEntry || "", true) || Quickshell.iconPath((n.appName || "").toLowerCase(), true) || "";
    }
}
