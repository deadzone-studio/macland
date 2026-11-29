#!/usr/bin/env bash
# Odpala czysty Hyprland z naszym Quickshellem w oknie na obecnym pulpicie.
cd "$(dirname "$(readlink -f "$0")")"
export THEME_LAB="$PWD"
# Czyste środowisko: nie dziedziczymy instancji głównego Hyprlanda
unset HYPRLAND_INSTANCE_SIGNATURE QT_QPA_PLATFORMTHEME
exec Hyprland -c "$PWD/hypr/hyprland.lua" "$@"
