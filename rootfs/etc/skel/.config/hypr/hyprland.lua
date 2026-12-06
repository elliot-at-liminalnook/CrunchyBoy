-- CrunchyBoy Hyprland config. Reloads live when saved.
-- Reference: https://wiki.hypr.land/configuring/
-- The stock example lives at /usr/share/hypr/hyprland.lua

local terminal    = "ghostty"
local fileManager = "thunar"
local browser     = "firefox"
-- The launcher is part of the Quickshell config (~/.config/quickshell).
local menu        = "qs ipc call launcher toggle"

-- Tokyo Night
local c = {
    bg     = "rgba(1a1b26ff)",
    blue   = "rgba(7aa2f7ee)",
    purple = "rgba(bb9af7ee)",
    dim    = "rgba(414868aa)",
}

hl.monitor({ output = "", mode = "highrr", position = "auto", scale = 1 })

hl.on("hyprland.start", function()
    hl.exec_cmd("qs")
    hl.exec_cmd("hypridle")
    hl.exec_cmd("systemctl --user start hyprpolkitagent")
    hl.exec_cmd("wl-paste --watch cliphist store")            -- clipboard history
    hl.exec_cmd("udiskie --automount --notify --no-tray")     -- mount USB drives
    hl.exec_cmd("hyprsunset")                                 -- night light, see hyprsunset.conf
end)

hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")

hl.config({
    general = {
        gaps_in     = 4,
        gaps_out    = 8,
        border_size = 2,
        col = {
            active_border   = { colors = { c.blue, c.purple }, angle = 45 },
            inactive_border = c.dim,
        },
        layout = "dwindle",
        -- Lets fullscreen games skip the compositor's frame pacing for the
        -- lowest input latency (applied by the window rule further down).
        allow_tearing = true,
    },
    decoration = {
        rounding = 8,
        shadow   = { enabled = false },
        blur     = { enabled = true, size = 3, passes = 1 },
    },
    animations = { enabled = true },
    dwindle    = { preserve_split = true },
    misc = {
        force_default_wallpaper = 0,
        disable_hyprland_logo   = true,
        background_color        = 0x1a1b26,
        vrr                     = 2, -- variable refresh rate for fullscreen apps
    },
    input = {
        kb_layout    = "us",
        follow_mouse = 1,
        sensitivity  = 0,
        accel_profile = "flat",
    },
})

-- Animations: quick but soft. Windows pop in on a spring, workspaces slide.
hl.curve("easeOutQuint", { type = "bezier", points = { { 0.23, 1 }, { 0.32, 1 } } })
hl.curve("almostLinear", { type = "bezier", points = { { 0.5, 0.5 }, { 0.75, 1 } } })
hl.curve("quick",        { type = "bezier", points = { { 0.15, 0 }, { 0.1, 1 } } })
hl.curve("easy",         { type = "spring", mass = 1, stiffness = 238.1191, damping = 24.21279333 })

hl.animation({ leaf = "global",     enabled = true, speed = 8,    bezier = "default" })
hl.animation({ leaf = "border",     enabled = true, speed = 5.4,  bezier = "easeOutQuint" })
hl.animation({ leaf = "windows",    enabled = true, speed = 4.8,  spring = "easy" })
hl.animation({ leaf = "windowsIn",  enabled = true, speed = 4.1,  spring = "easy",         style = "popin 87%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.5,  bezier = "almostLinear", style = "popin 87%" })
hl.animation({ leaf = "fade",       enabled = true, speed = 3,    bezier = "quick" })
hl.animation({ leaf = "layers",     enabled = true, speed = 3.8,  bezier = "easeOutQuint" })
hl.animation({ leaf = "layersIn",   enabled = true, speed = 4,    bezier = "easeOutQuint", style = "fade" })
hl.animation({ leaf = "layersOut",  enabled = true, speed = 1.5,  bezier = "almostLinear", style = "fade" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 3.5,  bezier = "easeOutQuint", style = "slide" })

---------------------------------------------------------------- keybindings
local mod = "SUPER"

hl.bind(mod .. " + Return", hl.dsp.exec_cmd(terminal))
hl.bind(mod .. " + Space",  hl.dsp.exec_cmd(menu))
hl.bind(mod .. " + B",      hl.dsp.exec_cmd(browser))
hl.bind(mod .. " + E",      hl.dsp.exec_cmd(fileManager))
hl.bind(mod .. " + Q",      hl.dsp.window.close())
hl.bind(mod .. " + F",      hl.dsp.window.fullscreen())
hl.bind(mod .. " + V",      hl.dsp.window.float({ action = "toggle" }))
hl.bind(mod .. " + J",      hl.dsp.layout("togglesplit"))
hl.bind(mod .. " + L",      hl.dsp.exec_cmd("hyprlock"))
hl.bind(mod .. " + SHIFT + E", hl.dsp.exit())
hl.bind("Print", hl.dsp.exec_cmd("grim -g \"$(slurp)\" - | wl-copy"))
hl.bind(mod .. " + SHIFT + S", hl.dsp.exec_cmd("grim -g \"$(slurp)\" - | satty --filename -"))
hl.bind(mod .. " + R",         hl.dsp.exec_cmd("crunchyboy-record"))
hl.bind(mod .. " + P",         hl.dsp.exec_cmd("hyprpicker --autocopy"))
hl.bind(mod .. " + SHIFT + N", hl.dsp.exec_cmd("crunchyboy-nightlight"))

-- Panels drawn by Quickshell (~/.config/quickshell). Super+/ lists every key.
hl.bind(mod .. " + C",         hl.dsp.exec_cmd("qs ipc call clipboard toggle"))
hl.bind(mod .. " + N",         hl.dsp.exec_cmd("qs ipc call wifi toggle"))
hl.bind(mod .. " + SHIFT + B", hl.dsp.exec_cmd("qs ipc call bluetooth toggle"))
hl.bind(mod .. " + Escape",    hl.dsp.exec_cmd("qs ipc call power toggle"))
hl.bind(mod .. " + slash",     hl.dsp.exec_cmd("qs ipc call keys toggle"))

for _, dir in ipairs({ "left", "right", "up", "down" }) do
    hl.bind(mod .. " + " .. dir,          hl.dsp.focus({ direction = dir }))
    hl.bind(mod .. " + SHIFT + " .. dir,  hl.dsp.window.move({ direction = dir }))
end

for i = 1, 10 do
    local key = i % 10
    hl.bind(mod .. " + " .. key,          hl.dsp.focus({ workspace = i }))
    hl.bind(mod .. " + SHIFT + " .. key,  hl.dsp.window.move({ workspace = i }))
end

hl.bind(mod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))
hl.bind(mod .. " + mouse:272",  hl.dsp.window.drag(),   { mouse = true })
hl.bind(mod .. " + mouse:273",  hl.dsp.window.resize(), { mouse = true })

hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      { locked = true, repeating = true })
hl.bind("XF86AudioPlay",        hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioNext",        hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPrev",        hl.dsp.exec_cmd("playerctl previous"),   { locked = true })
hl.bind("XF86AudioMute",        hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     { locked = true })

----------------------------------------------------------------- window rules
hl.window_rule({
    name  = "suppress-maximize-events",
    match = { class = ".*" },
    suppress_event = "maximize",
})

hl.window_rule({
    name  = "fix-xwayland-drags",
    match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
    no_focus = true,
})

hl.window_rule({
    name  = "games-tear",
    match = { class = "^(steam_app_.*|gamescope)$" },
    immediate = true,
})
