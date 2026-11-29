-- Liquid glass z pluginu hyprnux/hyprglass, TYLKO w labie (zagniezdzony Hyprland).
-- Plugin budowany lokalnie w plugins/hyprglass (patrz plugins/README.md). Brak .so = lab startuje bez szkla.
local root = os.getenv("THEME_LAB") or (os.getenv("HOME") .. "/Projekty/macland")
local so = root .. "/plugins/hyprglass/hyprglass.so"

local f = io.open(so, "r")
if not f then return end
f:close()

hl.plugin.load(so)
if not hl.plugin.hyprglass then return end
local hg = hl.plugin.hyprglass

hg.config({
    enabled = false,               -- okna bez szkla, tylko warstwy shella
    default_theme = "dark",
    default_preset = "clear",
    -- prog maski ponizej Theme.glassFill (4% bieli), inaczej plugin uznaje srodek panelu za pusty i nie rysuje tam szkla
    layers = { enabled = true, mask_threshold = 0.01 },
})

-- Presety theme-lab: soczewka na brzegu (edge_height), maly blur, zeby tlo bylo widac i zginalo sie przy krawedzi.
-- Bazuja na wbudowanym "pomme" (Apple Liquid Glass). Na prawie czarnej tapecie efekt widac glownie na jasnych ksztaltach.
hg.preset("tl-lens", {
    inherits = "pomme",
    edge_thickness_px = 20, edge_height = 32,     -- szeroka, ostra soczewka na brzegu docka/popupow
    refraction_strength = 1.5, chromatic_aberration = 0.3,
    fresnel_reflection = 0.3, blur_strength = 0.4, lens_distortion = 0.2,
})
hg.preset("tl-barlens", {
    inherits = "pomme",
    edge_thickness_px = 10, edge_height = 14,     -- pasek ma tylko 32 px
    refraction_strength = 1.5, chromatic_aberration = 0.3,
    blur_strength = 0.35, lens_distortion = 0.2,
})

-- Popupy jak w Apple: tlo mocno rozmyte (tekst okna pod spodem nieczytelny), delikatna soczewka tylko na brzegu.
hg.preset("tl-frost", {
    inherits = "pomme",
    edge_thickness_px = 12, edge_height = 16,
    refraction_strength = 1.0, chromatic_aberration = 0.2,
    blur_strength = 3.0, blur_iterations = 4,     -- ok. 36 px promienia
    noise_strength = 0.12,                        -- matowe ziarno jak blur Hyprlanda
})

-- Warstwy theme-lab. Pigulka wyspy jest czarna, wiec bez szkla.
hg.layer("tl-bar",    { preset = "tl-barlens" })
hg.layer("tl-dock",   { preset = "tl-lens" })
hg.layer("tl-popup",  { preset = "tl-frost" })
hg.layer("tl-island", { exclude = true })

-- Plugin ma wlasny blur: zdejmujemy blur Hyprlanda z tych warstw (inaczej podwojne rozmycie).
for _, ns in ipairs({ "tl-bar", "tl-dock", "tl-popup" }) do
    hl.layer_rule({ name = ns .. "-noblur", match = { namespace = ns }, blur = false })
end
