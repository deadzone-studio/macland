# MacLand

A macOS-style desktop for Hyprland, built with Quickshell: a menu bar, a music island, a dock and widgets, all in liquid glass.

![The MacLand desktop: menu bar, music island and dock over a chrome wallpaper](docs/img/desktop.png)

> **Early days.** The menu bar and the dock work. Widgets and a Settings window are being built right now.
> Expect things to move.

## What is there

| Part | What it does | State |
|---|---|---|
| Menu bar | Logo menu, the focused app's name, File / Edit / View / Go / Window menus that act on the focused window, keyboard navigation | works |
| Music island | A black pill in the middle of the bar with the cover, title and moving bars; click for a player with tabs for music and devices (MPRIS) | works |
| Status area | Search, tray, a dot while a mic or camera is in use, sound and microphone sliders, weather (Open-Meteo), keyboard layout, user, date | works |
| Dock | Pinned and running apps, magnification under the cursor, dots under running apps, Trash | works |
| Glass | Blur from Hyprland, real refraction at the edges with the optional [hyprglass](https://github.com/hyprnux/hyprglass) plugin | works |
| Languages | English and Polish, switched live | works |
| Widgets | Clock, calendar, weather, reminders, now playing, batteries, system, photo, terminal, with an edit mode | in progress |
| Settings | A System Settings window: appearance, dock, weather place, language | in progress |

<p>
  <img src="docs/img/menu.png" alt="The logo menu: About This Computer, Settings, Lock Screen, Log Out" width="49%">
  <img src="docs/img/music.png" alt="The music player opened from the island" width="49%">
</p>

![The dock with the Files icon magnified and its name above it](docs/img/dock.png)

## Try it without touching your setup

MacLand runs in its own Hyprland inside a window on your current desktop, with its own config. Nothing in `~/.config/hypr`
is read or changed.

```bash
git clone https://github.com/deadzone-studio/macland
cd macland
./lab.sh
```

Inside that window the modifier is <kbd>Alt</kbd>, so your own <kbd>Super</kbd> bindings keep working:
<kbd>Alt</kbd>+<kbd>Enter</kbd> terminal, <kbd>Alt</kbd>+<kbd>Q</kbd> close, <kbd>Alt</kbd>+<kbd>1</kbd>…<kbd>9</kbd> desktops,
<kbd>Alt</kbd>+<kbd>R</kbd> restart the shell. Quickshell reloads by itself when a file in `shell/` changes.

English: `MACLAND_LANG=en ./lab.sh`, or live with `qs ipc -p shell call macland lang en`.

## Needs

- Hyprland 0.57 or newer (the config is Lua)
- Quickshell 0.3
- Fonts: Inter, JetBrains Mono. Icons: Papirus-Dark
- `wpctl` (PipeWire) for the sound sliders
- Optional, for refraction: the hyprglass plugin, built by hand into `plugins/hyprglass` (see [plugins/README.md](plugins/README.md)).
  Without it you get Hyprland's blur.

## Layout

```
hypr/        Hyprland config for the window (hyprland.lua) and the glass plugin (glass.lua)
shell/       the Quickshell config: Theme.qml (colors, sizes, motion), GlassPanel.qml, bar/, dock/, widgets/, settings/
docs/img/    the pictures in this file
tools/       the generator of the default wallpaper
```

All colors, sizes and timings live in `shell/Theme.qml`. One rule there matters: the glass fill must stay above 1% opacity,
or the refraction plugin treats the panel as empty.

## License

GPL-3.0. The hyprglass plugin is not part of this repository and keeps its own BSD-3-Clause license.

Made by [Deadzone Studio](https://github.com/deadzone-studio).
