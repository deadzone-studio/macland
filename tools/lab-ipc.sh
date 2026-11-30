#!/usr/bin/env bash
# Woła IPC (albo restartuje) quickshella MacLand z TEGO labu, czyli z tym samym WAYLAND_DISPLAY.
# Użycie: tools/lab-ipc.sh <target> <funkcja> [arg]   |   tools/lab-ipc.sh --restart
root="$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)"
pid=""
for p in $(pgrep -f 'quickshell -p .*/(theme-lab|macland)/shell$'); do
  tr '\0' '\n' < /proc/$p/environ 2>/dev/null | grep -qx "WAYLAND_DISPLAY=$WAYLAND_DISPLAY" && { pid=$p; break; }
done
if [ "$1" = "--restart" ]; then
  [ -n "$pid" ] && kill "$pid"
  exec quickshell -p "$root/shell"
fi
[ -n "$pid" ] || { echo "brak quickshella MacLand na $WAYLAND_DISPLAY" >&2; exit 1; }
exec qs ipc --pid "$pid" call "$@"
