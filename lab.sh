#!/usr/bin/env bash
# Odpala czysty Hyprland z naszym Quickshellem w oknie na obecnym pulpicie.
cd "$(dirname "$(readlink -f "$0")")"
export THEME_LAB="$PWD"
# laby działają na wspólnym D-Bus sesji: nie przejmujemy powiadomień prawdziwej sesji (testy pod dbus-run-session z =force)
export MACLAND_MOD=ALT
export MACLAND_NOTIFICATIONS="${MACLAND_NOTIFICATIONS:-off}"
# Czyste środowisko: nie dziedziczymy instancji głównego Hyprlanda
unset HYPRLAND_INSTANCE_SIGNATURE QT_QPA_PLATFORMTHEME
exec Hyprland -c "$PWD/hypr/hyprland.lua" "$@"
