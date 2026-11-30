#!/usr/bin/env bash
# MacLand jako prawdziwy pulpit (zamiast DarkShadow). Startuje z ~/.config/hypr/macland.lua.
#   session.sh start   zatrzymuje DarkShadow (rice-desktop stop) i trzyma MacLand przy życiu (restart po crashu, max 4 na 2 min)
#   session.sh stop    zamyka MacLand i wraca do DarkShadow
root="$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)"
log="${XDG_CACHE_HOME:-$HOME/.cache}/macland/session.log"; mkdir -p "$(dirname "$log")"
mine() { for p in $(pgrep -x quickshell); do tr '\0' '\n' < /proc/$p/environ 2>/dev/null | grep -qx MACLAND_SESSION=1 && echo $p; done; }
case "$1" in
  start)
    # DarkShadow startuje z tego samego hyprland.start: czekamy chwilę, aż wstanie, i zatrzymujemy go
    for i in $(seq 1 20); do pgrep -f "quickshell/rice-desktop" >/dev/null && break; sleep 0.5; done
    # blokada: skrypty DarkShadow (launcher, tapety...) wołają `rice-desktop ensure`; z tym plikiem nic nie wstaje
    mkdir -p "${XDG_CONFIG_HOME:-$HOME/.config}/macland" && : > "${XDG_CONFIG_HOME:-$HOME/.config}/macland/session-active"
    [ -x "$HOME/.local/bin/rice-desktop" ] && "$HOME/.local/bin/rice-desktop" stop
    command -v awww >/dev/null && awww kill >/dev/null 2>&1   # tapetę rysuje MacLand
    [ -n "$(mine)" ] && exit 0
    export MACLAND_SESSION=1 MACLAND_MOD=SUPER THEME_LAB="$root"
    n=0; t0=$(date +%s)
    while :; do
      echo "--- $(date '+%F %T') MacLand startuje" >>"$log"
      quickshell -p "$root/shell" >>"$log" 2>&1
      c=$?; case "$c" in 0|130|143) break ;; esac
      now=$(date +%s); [ $((now - t0)) -gt 120 ] && { n=0; t0=$now; }
      n=$((n + 1)); [ "$n" -gt 4 ] && { notify-send "MacLand" "Shell ciągle się wysypuje, wracam do DarkShadow. Log: $log"; "$0" stop; break; }
      sleep 1
    done ;;
  stop)
    rm -f "${XDG_CONFIG_HOME:-$HOME/.config}/macland/session-active"
    for p in $(mine); do kill "$p"; done
    sleep 1
    [ -x "$HOME/.local/bin/rice-walls" ] && setsid -f "$HOME/.local/bin/rice-walls" awww >/dev/null 2>&1
    [ -x "$HOME/.local/bin/rice-desktop" ] && "$HOME/.local/bin/rice-desktop" start ;;
  *) echo "użycie: $0 start|stop" >&2; exit 1 ;;
esac
