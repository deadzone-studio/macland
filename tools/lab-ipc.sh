#!/usr/bin/env bash
# Woła IPC (albo restartuje) quickshella MacLand z TEGO labu, czyli z tym samym WAYLAND_DISPLAY.
# Użycie: tools/lab-ipc.sh <target> <funkcja> [arg]   |   tools/lab-ipc.sh --restart
root="$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)"
pid=""; fallback=""
# quickshell MacLand na tym samym WAYLAND_DISPLAY. Po crashu quickshell uruchamia się sam od nowa jako
# "/usr/bin/quickshell" (bez -p), więc oprócz linii poleceń patrzymy też na środowisko (THEME_LAB / MACLAND_SESSION).
for p in $(pgrep -x quickshell); do
  env=$( { tr '\0' '\n' < /proc/$p/environ; } 2>/dev/null) || continue
  grep -qx "WAYLAND_DISPLAY=$WAYLAND_DISPLAY" <<<"$env" || continue
  cmd=$( { tr '\0' ' ' < /proc/$p/cmdline; } 2>/dev/null)
  if [[ "$cmd" =~ /(theme-lab|macland)/shell\ ?$ ]]; then pid=$p; break; fi
  grep -qE '^(MACLAND_SESSION=1|THEME_LAB=)' <<<"$env" && [ -z "$fallback" ] && fallback=$p
done
[ -n "$pid" ] || pid=$fallback
if [ "$1" = "--restart" ]; then
  [ -n "$pid" ] && kill "$pid"
  exec quickshell -p "$root/shell"
fi
[ -n "$pid" ] || { echo "brak quickshella MacLand na $WAYLAND_DISPLAY" >&2; exit 1; }
exec qs ipc --pid "$pid" call "$@"
