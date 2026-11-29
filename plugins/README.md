# plugins/

Hyprland plugins built locally, loaded only by the Hyprland that `lab.sh` starts. Their code is not in this repository
(`.gitignore: plugins/*/`).

## hyprglass

- Source: https://github.com/hyprnux/hyprglass, branch `hyprland-0.57` (BSD-3-Clause)
- Tested with commit `309fffbbbbaac5f1c32791594d4e6e2d73d4ceca` (2026-11-26)
- Build: `git clone -b hyprland-0.57 https://github.com/hyprnux/hyprglass plugins/hyprglass && make -C plugins/hyprglass`
  (no hyprpm, no sudo, nothing is installed)
- Loaded by `hypr/glass.lua`. Without `plugins/hyprglass/hyprglass.so` the lab starts with Hyprland's blur only.
- Read its code before you build it: it hooks Hyprland's private layer rendering, so a Hyprland update can break it.
