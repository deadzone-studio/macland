-- Lab dla agentów: ten sam config, ale obraz na wirtualnym monitorze (headless), który rysuje się zawsze,
-- także gdy nikt go nie ogląda. Okno na pulpicie usera jest wyłączone.
local root = os.getenv("THEME_LAB") or (os.getenv("HOME") .. "/Projekty/macland")
dofile(root .. "/hypr/hyprland.lua")
hl.monitor({ output = "WAYLAND-1", disabled = true })
hl.monitor({ output = "LAB", mode = "1920x1080@60", position = "0x0", scale = 1 })
hl.on("hyprland.start", function()
    hl.exec_cmd("hyprctl output create headless LAB")
end)
