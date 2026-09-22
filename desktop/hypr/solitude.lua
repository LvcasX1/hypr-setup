-- Solitude look'n'feel for a vanilla Hyprland (tested on 0.56.2).
-- Require it from your own config:  require("solitude")

-- The 45° gradient toward the foreground. The bar reuses this exact pair as
-- its island stroke, which is what makes bar and windows read as one set.
local activeBorder   = { colors = { "rgba(798186ee)", "rgba(caccccee)" }, angle = 45 }
local inactiveBorder = "rgb(1e1e1e)"

hl.config({
    general = {
        gaps_in     = 5,
        gaps_out    = 10,
        border_size = 2,

        col = {
            active_border   = activeBorder,
            inactive_border = inactiveBorder,
        },

        layout           = "dwindle",
        resize_on_border = false,
    },

    group = {
        col = {
            border_active   = activeBorder,
            border_inactive = inactiveBorder,
        },
    },

    decoration = {
        rounding       = 6,
        rounding_power = 3,

        -- Flat and matte. Solitude's contrast is already low; blur and shadow
        -- muddy it and cost frames for nothing.
        blur   = { enabled = false },
        shadow = { enabled = false },
    },

    dwindle = {
        preserve_split = true,
        force_split    = 2,
    },

    animations = { enabled = true },
})

-- Opacity is a window rule, not decoration.active_opacity — that way an app
-- that needs to be fully opaque can drop the tag instead of fighting a global.
--
-- In Lua the matcher is a `match` table and the effect is a sibling key, so the
-- 0.56 hyprlang trap (`match:class ^(.*)$` needing a space, not a colon) is
-- gone: a typo here is a Lua error at load, not a rule silently dropped.
hl.window_rule({
    name  = "solitude-opacity-tag",
    match = { class = "^(.*)$" },
    tag   = "+solitude-opacity",
})

hl.window_rule({
    name    = "solitude-opacity",
    match   = { tag = "solitude-opacity" },
    opacity = "0.985 0.96",
})

-- Quick, short, no bounce. easeOutQuint carries the weight.
hl.curve("easeOutQuint", { type = "bezier", points = { { 0.23, 1 },   { 0.32, 1 } } })
hl.curve("linear",       { type = "bezier", points = { { 0, 0 },      { 1, 1 } } })
hl.curve("almostLinear", { type = "bezier", points = { { 0.5, 0.5 },  { 0.75, 1 } } })
hl.curve("quick",        { type = "bezier", points = { { 0.15, 0 },   { 0.1, 1 } } })

hl.animation({ leaf = "border",           enabled = true,  speed = 5.39, bezier = "easeOutQuint" })
hl.animation({ leaf = "windows",          enabled = true,  speed = 3.79, bezier = "easeOutQuint" })
hl.animation({ leaf = "windowsIn",        enabled = true,  speed = 4.1,  bezier = "easeOutQuint", style = "popin 87%" })
hl.animation({ leaf = "windowsOut",       enabled = true,  speed = 1.49, bezier = "linear",       style = "popin 87%" })
hl.animation({ leaf = "fadeIn",           enabled = true,  speed = 1.73, bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut",          enabled = true,  speed = 1.46, bezier = "almostLinear" })
hl.animation({ leaf = "fade",             enabled = true,  speed = 3.03, bezier = "quick" })
hl.animation({ leaf = "layers",           enabled = true,  speed = 3.81, bezier = "easeOutQuint" })
hl.animation({ leaf = "layersIn",         enabled = true,  speed = 4,    bezier = "easeOutQuint", style = "fade" })
hl.animation({ leaf = "layersOut",        enabled = true,  speed = 1.5,  bezier = "linear",       style = "fade" })
hl.animation({ leaf = "workspaces",       enabled = false })
hl.animation({ leaf = "specialWorkspace", enabled = true,  speed = 3,    bezier = "easeOutQuint", style = "slidevert" })

-- 12px type on a 1.6-scaled display. GDK_SCALE is integer-only, so GTK apps
-- take 2 and the compositor scales the surface back down.
hl.env("GDK_SCALE", "2")
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1.6 })

hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")

-- GTK apps default to a light theme and would sit in the dark palette like a
-- hole. gsettings is the authority under Wayland; the env var covers toolkits
-- that don't read it.
hl.env("QT_QPA_PLATFORMTHEME", "gtk3")

hl.on("hyprland.start", function()
    -- Without these two nothing of the theme is on screen: no bar, no wallpaper.
    hl.exec_cmd("hyprpaper")
    hl.exec_cmd("quickshell")

    -- polkitd alone cannot ask anyone for a password: the prompt is a separate
    -- authentication agent, and with none registered pkexec falls back to a
    -- textual one and fails outright for want of a controlling terminal. The
    -- package was always installed and never started. The bar's Tailscale panel
    -- needs it for "Authorize Tailscale operator"; so does anything else here
    -- that asks for privilege.
    hl.exec_cmd("/usr/lib/polkit-kde-authentication-agent-1")

    hl.exec_cmd("gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'")
    hl.exec_cmd("gsettings set org.gnome.desktop.interface gtk-theme    'Adwaita-dark'")
    -- Needs yaru-icon-theme (packages/aur.txt). Naming a theme that is not
    -- installed is not an error, it just falls through to hicolor and picks up
    -- whatever light-panel icon happens to be there — dark marks on a dark bar.
    -- Nothing the bar draws itself depends on this any more (shell.qml keeps
    -- nm-applet out of the tray); it is for GTK apps and for tray icons from
    -- apps that publish an icon name rather than a pixmap.
    hl.exec_cmd("gsettings set org.gnome.desktop.interface icon-theme   'Yaru-sage-dark'")
end)

-- --------------------------------------------------------------------------
-- Keybindings — the minimum to drive the desktop, not the full set. These are
-- the omarchy bindings that carry no omarchy dependency; everything it binds
-- to its own helper scripts is left out.
-- --------------------------------------------------------------------------
local mod = "SUPER"

hl.bind(mod .. " + Return", hl.dsp.exec_cmd("alacritty"))
hl.bind(mod .. " + W",      hl.dsp.window.close())
hl.bind(mod .. " + F",      hl.dsp.window.fullscreen({ mode = "fullscreen" }))
hl.bind(mod .. " + T",      hl.dsp.window.float())
hl.bind(mod .. " + J",      hl.dsp.layout("togglesplit"))

local directions = { Left = "left", Right = "right", Up = "up", Down = "down" }
for key, dir in pairs(directions) do
    hl.bind(mod .. " + " .. key,           hl.dsp.focus({ direction = dir }))
    hl.bind(mod .. " + SHIFT + " .. key,   hl.dsp.window.swap({ direction = dir }))
end

hl.bind(mod .. " + Tab",         hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mod .. " + SHIFT + Tab", hl.dsp.focus({ workspace = "e-1" }))
hl.bind("ALT + Tab",             hl.dsp.window.cycle_next())
hl.bind(mod .. " + S",           hl.dsp.workspace.toggle_special("scratchpad"))
-- movetoworkspacesilent: follow = false is what makes it silent.
hl.bind(mod .. " + ALT + S",     hl.dsp.window.move({ workspace = "special:scratchpad", follow = false }))

for i = 1, 10 do
    local key = i % 10 -- workspace 10 sits on the 0 key
    hl.bind(mod .. " + " .. key,           hl.dsp.focus({ workspace = i }))
    hl.bind(mod .. " + SHIFT + " .. key,   hl.dsp.window.move({ workspace = i, follow = true }))
end

hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })
