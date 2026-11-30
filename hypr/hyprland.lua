-- Czysty Hyprland do testowania theme'u (odpalany w oknie przez ./lab.sh)
local root = os.getenv("THEME_LAB") or (os.getenv("HOME") .. "/Projekty/macland")
local terminal = "kitty"

hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })

hl.on("hyprland.start", function()
    hl.exec_cmd("quickshell -p " .. root .. "/shell")
end)

hl.config({
    general = {
        gaps_in = 4, gaps_out = 8, border_size = 1,
        col = { active_border = "rgba(ffffff40)", inactive_border = "rgba(ffffff15)" },
        layout = "dwindle",
    },
    decoration = { rounding = 8, shadow = { enabled = true, range = 12, render_power = 3, color = 0x66000000 },
                   blur = { enabled = true, size = 6, passes = 2 } },
    animations = { enabled = true },
    misc = { disable_watchdog_warning = true, force_default_wallpaper = 0, disable_hyprland_logo = true, disable_splash_rendering = true },
    input = { kb_layout = "pl", follow_mouse = 1 },
})

-- ALT zamiast SUPER: SUPER łapie główny Hyprland, zanim dojdzie do okna
local mod = "ALT"
hl.bind(mod .. " + Return", hl.dsp.exec_cmd(terminal))
hl.bind(mod .. " + Q", hl.dsp.window.close())
hl.bind(mod .. " + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mod .. " + F", hl.dsp.window.fullscreen and hl.dsp.window.fullscreen() or hl.dsp.window.float({ action = "toggle" }))
hl.bind(mod .. " + R", hl.dsp.exec_cmd("pkill -f \"quickshell -p " .. root .. "/shell\"; quickshell -p " .. root .. "/shell"))
hl.bind(mod .. " + SPACE", hl.dsp.exec_cmd("qs ipc -p " .. root .. "/shell call spotlight toggle"))   -- Spotlight
hl.bind(mod .. " + L", hl.dsp.exec_cmd("qs ipc -p " .. root .. "/shell call launchpad toggle"))   -- Launchpad
for i = 1, 9 do
    hl.bind(mod .. " + " .. i, hl.dsp.focus({ workspace = i }))
    hl.bind(mod .. " + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }))
end
hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Liquid glass: Hyprland rozmywa tło pod warstwami shella (namespace "tl-*", bez tapety)
hl.config({ decoration = { blur = { enabled = true, size = 8, passes = 3, noise = 0.02, contrast = 1.0, brightness = 1.0, vibrancy = 0.2, popups = true } } })
for _, ns in ipairs({ "tl-bar", "tl-dock", "tl-island", "tl-popup" }) do
    hl.layer_rule({ name = ns .. "-blur", match = { namespace = ns }, blur = true, ignore_alpha = 0.05 })
end

-- Plugin liquid glass (opcjonalny, tylko lab): patrz hypr/glass.lua
dofile(root .. "/hypr/glass.lua")
