-- Skróty MacLand. Ustawienia zapisują $XDG_CONFIG_HOME/macland/keybinds.lua (tabela akcja -> klawisze);
-- czego tam nie ma, bierze się z domyślnych niżej. Po zapisie Ustawienia robią `hyprctl reload`.
-- Użycie: dofile(root .. "/hypr/macland-binds.lua")(root, "SUPER", { launchpad = "SUPER + D", close = "" })
--   drugi argument: modyfikator domyślnych skrótów, trzeci (opcjonalny): inne domyślne ("" = bez skrótu)
-- Profil SUPER (prawdziwy pulpit): tylko klawisze wolne w typowym configu Hyprlanda, okienkowe zostają użytkownika.
-- Ustawienia > Skróty pokazują te same domyślne (PageShortcuts.qml ma tę samą tabelę) — zmieniasz tu, zmień i tam.
local SUPER_DEFAULTS = {
    spotlight = "SUPER + SPACE", launchpad = "SUPER + D", settings = "SUPER + COMMA",
    notifications = "SUPER + SHIFT + N", widgets = "SUPER + SHIFT + W",
    terminal = "", close = "", fullscreen = "", float = "", restart = "",
}
return function(root, mod, defaults)
    defaults = defaults or (mod == "SUPER" and SUPER_DEFAULTS) or {}
    local ipc = root .. "/tools/lab-ipc.sh "

    -- akcja -> { domyślne klawisze, dispatcher }
    local actions = {
        spotlight     = { mod .. " + SPACE", hl.dsp.exec_cmd(ipc .. "spotlight toggle") },
        launchpad     = { mod .. " + L",     hl.dsp.exec_cmd(ipc .. "launchpad toggle") },
        settings      = { mod .. " + COMMA", hl.dsp.exec_cmd(ipc .. "settings toggle") },
        notifications = { mod .. " + N",     hl.dsp.exec_cmd(ipc .. "notifications center") },
        widgets       = { mod .. " + W",     hl.dsp.exec_cmd(ipc .. "widgets edit true") },
        terminal      = { mod .. " + RETURN", hl.dsp.exec_cmd("kitty") },
        close         = { mod .. " + Q",     hl.dsp.window.close() },
        fullscreen    = { mod .. " + F",     hl.dsp.window.fullscreen and hl.dsp.window.fullscreen() or hl.dsp.window.float({ action = "toggle" }) },
        float         = { mod .. " + V",     hl.dsp.window.float({ action = "toggle" }) },
        restart       = { mod .. " + SHIFT + R", hl.dsp.exec_cmd(ipc .. "--restart") },
    }

    local user = {}
    local cfg = (os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")) .. "/macland/keybinds.lua"
    local f = io.open(cfg, "r")
    if f then
        f:close()
        local ok, t = pcall(dofile, cfg)
        if ok and type(t) == "table" then user = t end
    end

    for name, a in pairs(actions) do
        local keys = user[name]
        if keys == nil then keys = defaults[name] end
        if keys == nil then keys = a[1] end
        if keys ~= "" and keys ~= false then      -- "" = skrót wyłączony
            pcall(hl.unbind, keys)                 -- zdejmuje to, co było na tych klawiszach (np. stary launcher)
            hl.bind(keys, a[2])
        end
    end
end
