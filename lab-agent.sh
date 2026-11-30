#!/usr/bin/env bash
# Niewidoczny lab dla agentów (headless 1920x1080). Wypisuje swoją sygnaturę i WAYLAND_DISPLAY do .lab-agent.env.
cd "$(dirname "$(readlink -f "$0")")"
export THEME_LAB="$PWD"
# laby działają na wspólnym D-Bus sesji: nie przejmujemy powiadomień prawdziwej sesji (testy pod dbus-run-session z =force)
export MACLAND_MOD=ALT
export MACLAND_NOTIFICATIONS="${MACLAND_NOTIFICATIONS:-off}"
unset HYPRLAND_INSTANCE_SIGNATURE QT_QPA_PLATFORMTHEME
# osobny konfig na każdy lab (widgets.json, settings.json, reminders.json) — nie ruszamy ~/.config/macland usera
envname=$(basename "${LAB_ENV:-.lab-agent.env}" .env)
export XDG_CONFIG_HOME="$PWD/.lab-config/${envname#.lab-}"
mkdir -p "$XDG_CONFIG_HOME"
before=$(ls /run/user/1000/hypr)
setsid Hyprland -c "$PWD/hypr/agent.lua" >/dev/null 2>&1 &
for i in $(seq 1 40); do
  sig=$(comm -13 <(echo "$before") <(ls /run/user/1000/hypr) | head -1)
  [ -n "$sig" ] && [ -S "/run/user/1000/hypr/$sig/.socket.sock" ] && break
  sleep 0.25
done
sleep 2
wl=$(HYPRLAND_INSTANCE_SIGNATURE=$sig hyprctl -j instances 2>/dev/null | python3 -c "import json,sys;print(next(i['wl_socket'] for i in json.load(sys.stdin) if i['instance']=='$sig'))")
printf 'export HYPRLAND_INSTANCE_SIGNATURE=%s\nexport WAYLAND_DISPLAY=%s\n' "$sig" "$wl" > "${LAB_ENV:-.lab-agent.env}"
cat >> "${LAB_ENV:-.lab-agent.env}" <<'FN'
# PID quickshella tego labu (po WAYLAND_DISPLAY), np. qs log --pid $(labqs)
labqs() { for p in $(pgrep -f 'quickshell -p .*/(theme-lab|macland)/shell'); do tr '\0' '\n' < /proc/$p/environ 2>/dev/null | grep -qx "WAYLAND_DISPLAY=$WAYLAND_DISPLAY" && echo $p; done | head -1; }
FN
cat "${LAB_ENV:-.lab-agent.env}"
