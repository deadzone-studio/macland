pragma Singleton
// Uruchamianie apki z DesktopEntry: wspólne dla docka, Launchpada (i Spotlighta, jeśli zechce: import "../dock").
// W labie (THEME_LAB) przez dbus-run-session (własny bus, żeby apka nie aktywowała się w głównej sesji usera),
// a Firefox dodatkowo z --no-remote i świeżym profilem w /tmp. Poza labem zwykłe entry.execute().
import Quickshell
import QtQuick

Singleton {
    function launch(entry) {
        if (!entry) return;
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
}
