-- Hyprland. The shortcuts are the old CachyOS ones, as far as the programs exist here.
-- A description "Group: text" puts a shortcut in the Super+/ list; "Group: text: keys" also names the keys.

local home = os.getenv("HOME")
local bin = home .. "/.local/bin/"
local run = hl.dsp.exec_cmd
local island = function(what) return hl.dsp.global("island:" .. what) end

hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })

hl.env("AMD_PRIORITY", "0")                  -- the high-priority GPU queue hung this Radeon 610M
hl.env("XCURSOR_THEME", "Banana")
hl.env("XCURSOR_SIZE", "24")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")
hl.env("MOZ_ENABLE_WAYLAND", "1")

hl.on("hyprland.start", function ()

    hl.exec_cmd("dbus-update-activation-environment WAYLAND_DISPLAY DISPLAY XDG_CURRENT_DESKTOP XDG_SESSION_TYPE HYPRLAND_INSTANCE_SIGNATURE QT_QPA_PLATFORMTHEME XCURSOR_THEME XCURSOR_SIZE")
    -- sound: Gentoo (OpenRC) starts PipeWire here; on systemd distros (Arch) socket activation already does it
    hl.exec_cmd("command -v gentoo-pipewire-launcher >/dev/null && exec gentoo-pipewire-launcher restart")
    hl.exec_cmd(bin .. "island")                -- bar, launcher, notifications, everything on top
    hl.exec_cmd("hypridle")                     -- lock when idle and before sleep
end)

-- ---------------------------------------------------------------- look
-- The wallpaper's colours, written by the island. No live blur, no shadows: both cost a lot on this GPU.
local tint = { accent = "8fd6bd", raised = "2e404d", bg = "1d2a33" }
local cf = io.open(home .. "/.config/island/colors.json")
if cf then
    local text = cf:read("a") or ""
    cf:close()
    for k in pairs(tint) do tint[k] = text:match('"' .. k .. '":"#(%x%x%x%x%x%x)"') or tint[k] end
end

-- Dimming below the backlight's minimum, kept across a reload (see ~/.local/bin/bright)
local dim = ""
local df = io.open((os.getenv("XDG_RUNTIME_DIR") or "/tmp") .. "/bright/shader")
if df then dim = df:read("l") or ""; df:close() end

hl.config({
    general = {
        gaps_in = 4, gaps_out = { top = 4, right = 10, bottom = 10, left = 10 }, border_size = 2,
        col = { active_border = "rgb(" .. tint.accent .. ")", inactive_border = "rgb(" .. tint.raised .. ")" },
        resize_on_border = true, extend_border_grab_area = 12, layout = "dwindle",
    },
    decoration = { screen_shader = dim, rounding = 14, rounding_power = 2.4, dim_special = 0.35, blur = { enabled = false }, shadow = { enabled = false } },
    animations = { enabled = true },
    dwindle = { preserve_split = true },
    input = { kb_layout = "us", follow_mouse = 1, touchpad = { natural_scroll = false, tap_to_click = true, disable_while_typing = true } },
    misc = {
        disable_hyprland_logo = true, disable_splash_rendering = true, force_default_wallpaper = 0,
        background_color = "rgb(" .. tint.bg .. ")", focus_on_activate = true, middle_click_paste = false,
        key_press_enables_dpms = true, mouse_move_enables_dpms = true,
    },
    ecosystem = { no_update_news = true, no_donation_nag = true },
})

hl.curve("soft", { type = "bezier", points = { {0.2, 0.8}, {0.2, 1} } })
hl.curve("give", { type = "spring", mass = 1, stiffness = 420, dampening = 34 })
hl.animation({ leaf = "global",           enabled = true, speed = 2.5, bezier = "soft" })
hl.animation({ leaf = "windows",          enabled = true, speed = 3,   spring = "give", style = "popin 90%" })
hl.animation({ leaf = "windowsOut",       enabled = true, speed = 1.5, bezier = "soft", style = "popin 94%" })
hl.animation({ leaf = "workspaces",       enabled = true, speed = 3,   bezier = "soft", style = "slidefade 18%" })
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 2.5, bezier = "soft", style = "slidevert" })
hl.animation({ leaf = "layers",           enabled = true, speed = 1.5, bezier = "soft", style = "fade" })

-- ---------------------------------------------------------------- windows
hl.window_rule({ name = "no-self-maximize", match = { class = ".*" }, suppress_event = "maximize" })
hl.window_rule({ name = "fix-xwayland-drags", match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false }, no_focus = true })
-- small helper windows float in the middle
for _, m in ipairs({
    { class = "^(hyprpwcenter|qt6ct|org\\.kde\\.keditfiletype|xdg-desktop-portal-gtk|hyprland-share-picker)$" },
    { title = "^(Open|Open File|Save As|File Upload|Choose Files|Authentication Required|Properties.*|Configure.*)$" },
    { class = "^(org\\.kde\\.dolphin)$", title = "^(Copying.*|Moving.*|Deleting.*|Progress.*|Extract.*|Compress.*|Create New.*|Choose Application.*)$" },
}) do hl.window_rule({ match = m, float = true, center = true }) end
hl.window_rule({ match = { class = "^(com\\.interversehq\\.qView|satty|com\\.gabm\\.satty)$" }, float = true, center = true, size = { "monitor_w*0.86", "monitor_h*0.84" }, dim_around = true })
hl.window_rule({ match = { class = "^(btop)$" }, float = true, center = true, size = { "monitor_w*0.8", "monitor_h*0.8" } })
hl.window_rule({ match = { title = "^([Pp]icture[-\\s]?[Ii]n[-\\s]?[Pp]icture)(.*)$" }, float = true, pin = true, keep_aspect_ratio = true, size = { "monitor_w*0.28", "monitor_h*0.28" }, move = { "monitor_w*0.71", "monitor_h*0.69" } })
hl.layer_rule({ name = "island-scene", match = { namespace = "^island-scene$" }, no_anim = true })
hl.layer_rule({ name = "island", match = { namespace = "^island$" }, no_anim = true })     -- it moves by itself

-- ---------------------------------------------------------------- shortcuts
hl.bind("SUPER + SUPER_L", island("apps"), { release = true, description = "Island: Apps, sums, web: tap Super" })
hl.bind("SUPER + SUPER_R", island("apps"), { release = true })
hl.bind("SUPER + Space", island("apps"))
hl.bind("ALT + Tab", island("tab"), { repeating = true, description = "Island: Switch window" })
hl.bind("ALT + SHIFT + Tab", island("tab-back"), { repeating = true })
hl.bind("ALT + ALT_L", island("tab-done"), { release = true, transparent = true, non_consuming = true })
hl.bind("ALT + SHIFT + ALT_L", island("tab-done"), { release = true, transparent = true, non_consuming = true })
hl.bind("SUPER + Tab", island("space"), { repeating = true, description = "Island: Switch workspace" })
hl.bind("SUPER + SHIFT + Tab", island("space-back"), { repeating = true })
hl.bind("SUPER + SUPER_L", island("space-done"), { release = true, transparent = true, non_consuming = true })
hl.bind("SUPER + SHIFT + SUPER_L", island("space-done"), { release = true, transparent = true, non_consuming = true })
hl.bind("SUPER + N", island("settings"), { description = "Island: Settings, music: Super + N, I, M" })
for _, k in ipairs({ "I", "Z", "M" }) do hl.bind("SUPER + " .. k, island("settings")) end
hl.bind("SUPER + A", island("notes"), { description = "Island: Notifications" })
hl.bind("SUPER + B", island("style"), { description = "Island: Next bar style" })
hl.bind("CTRL + SUPER + T", island("wallpaper"), { description = "Island: Wallpaper" })
hl.bind("SUPER + SHIFT + W", island("wallpaper"))
hl.bind("CTRL + ALT + Delete", island("power"), { description = "Island: Power menu" })
hl.bind("SUPER + ALT + C", island("power"))
-- its own script may start it again by itself, so only start one when none answers
hl.bind("CTRL + SUPER + R", run("quickshell kill -c island; sleep 2.5; quickshell ipc -c island call island state || exec " .. bin .. "island"), { description = "Island: Restart the island" })
hl.bind("SUPER + Slash", island("shortcuts"), { description = "Island: This list" })

hl.bind("SUPER + Return", run("foot"), { description = "Apps: Terminal: Super + Enter, T" })
hl.bind("SUPER + T", run("foot"))
hl.bind("CTRL + ALT + T", run("foot"))
hl.bind("SUPER + K", run("foot --working-directory=" .. home .. " " .. bin .. "claude"), { description = "Apps: Claude Code" })
hl.bind("SUPER + C", run("foot nvim"), { description = "Apps: Editor (Neovim): Super + C, X" })
hl.bind("SUPER + X", run("foot nvim"))
hl.bind("CTRL + SUPER + V", run("hyprpwcenter"), { description = "Apps: Volume mixer" })
hl.bind("SUPER + W", run("firefox"), { description = "Apps: Firefox" })
hl.bind("SUPER + E", run("dolphin"), { description = "Apps: Files" })
hl.bind("CTRL + SHIFT + Escape", run("foot --app-id=btop btop"), { description = "Apps: System monitor" })

-- An app with an open dialog ignores "close" for its main window, so Super+Q would seem dead.
-- If the window is still there after a moment, go to that dialog: the next Super+Q closes it.
-- It only moves the focus, so it can never close a window you did not mean.
local function others(w)
    local list = {}
    for _, o in ipairs(hl.get_windows()) do
        if o.pid == w.pid and o.address ~= w.address and o.mapped and o.workspace and w.workspace and o.workspace.id == w.workspace.id then list[o.address] = o end
    end
    return list
end
hl.bind("SUPER + Q", function()
    local w = hl.get_active_window()
    if not w then return end
    local address, before = w.address, others(w)
    hl.dispatch(hl.dsp.window.close())
    if not next(before) then return end
    hl.timer(function()
        local a = hl.get_active_window()
        if not a or a.address ~= address then return end             -- closed, or you went on
        local dialog
        for k, o in pairs(others(a)) do
            if not before[k] then return end                         -- it is asking something, like "Save?"
            if o.floating and (not dialog or o.focus_history_id < dialog.focus_history_id) then dialog = o end
        end
        if not dialog then return end
        hl.dispatch(hl.dsp.focus({ window = "address:" .. dialog.address }))
        hl.dispatch(hl.dsp.window.bring_to_top())
    end, { timeout = 400, type = "oneshot" })
end, { description = "Windows: Close" })
hl.bind("SUPER + F", hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }), { description = "Windows: Full screen" })
hl.bind("SUPER + D", hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }), { description = "Windows: Maximize" })
hl.bind("SUPER + ALT + F", hl.dsp.window.fullscreen_state({ internal = 0, client = 3, action = "toggle" }), { description = "Windows: Fake full screen" })
hl.bind("SUPER + ALT + Space", hl.dsp.window.float({ action = "toggle" }), { description = "Windows: Float" })
hl.bind("SUPER + P", hl.dsp.window.pin(), { description = "Windows: Pin everywhere" })
hl.bind("SUPER + ALT + J", hl.dsp.layout("togglesplit"), { description = "Windows: Turn the split" })
hl.bind("SUPER + Semicolon", hl.dsp.layout("splitratio -0.1"), { repeating = true, description = "Windows: Split size: Super + ; '" })
hl.bind("SUPER + Apostrophe", hl.dsp.layout("splitratio +0.1"), { repeating = true })
hl.bind("CTRL + SUPER + Backslash", hl.dsp.window.resize({ x = 640, y = 480, "exact" }), { description = "Windows: Make it 640 x 480: Ctrl + Super + \\" })
hl.bind("SUPER + SHIFT + ALT + Q", run("hyprctl kill"), { description = "Windows: Force quit" })
hl.bind("SUPER + BracketLeft", hl.dsp.focus({ direction = "l" }))
hl.bind("SUPER + BracketRight", hl.dsp.focus({ direction = "r" }))
for key, dir in pairs({ Left = "l", Right = "r", Up = "u", Down = "d" }) do
    hl.bind("SUPER + " .. key, hl.dsp.focus({ direction = dir }), key == "Left" and { description = "Windows: Look around: Super + arrows" } or {})
    hl.bind("SUPER + SHIFT + " .. key, hl.dsp.window.move({ direction = dir }), key == "Left" and { description = "Windows: Move: Super + Shift + arrows" } or {})
end
hl.bind("SUPER + mouse:272", hl.dsp.window.drag(), { mouse = true, description = "Windows: Drag" })
hl.bind("SUPER + mouse:274", hl.dsp.window.drag(), { mouse = true })
hl.bind("SUPER + mouse:273", hl.dsp.window.resize(), { mouse = true, description = "Windows: Resize" })

local numpad = { 87, 88, 89, 83, 84, 85, 79, 80, 81, 90 }
for i = 1, 10 do
    local key = i % 10
    hl.bind("SUPER + " .. key, hl.dsp.focus({ workspace = i }), i == 1 and { description = "Workspaces: Go to: Super + 1 to 0" } or {})
    hl.bind("SUPER + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }), i == 1 and { description = "Workspaces: Take window: Super + Shift + 1 to 0" } or {})
    hl.bind("SUPER + ALT + " .. key, hl.dsp.window.move({ workspace = i, follow = false }), i == 1 and { description = "Workspaces: Send window: Super + Alt + 1 to 0" } or {})
    hl.bind("SUPER + code:" .. numpad[i], hl.dsp.focus({ workspace = i }))
    hl.bind("SUPER + ALT + code:" .. numpad[i], hl.dsp.window.move({ workspace = i, follow = false }))
end
-- While the cube is open, Super + scroll turns the cube instead of switching workspaces behind it
local function scroll(where, turn)
    return function()
        for _, l in ipairs(hl.get_layers()) do
            if l.namespace == "island-scene" then hl.dispatch(island(turn)); return end
        end
        hl.dispatch(hl.dsp.focus({ workspace = where }))
    end
end
hl.bind("SUPER + mouse_down", scroll("e+1", "scroll-down"), { description = "Workspaces: Next, previous: Super + scroll" })
hl.bind("SUPER + mouse_up", scroll("e-1", "scroll-up"))
-- one workspace back or on; with Shift the window comes along
for _, k in ipairs({ "CTRL + SUPER + Left", "SUPER + Page_Up", "CTRL + SUPER + Page_Up", "CTRL + SUPER + BracketLeft", "CTRL + SUPER + mouse_up" }) do
    hl.bind(k, hl.dsp.focus({ workspace = "r-1" }), k == "CTRL + SUPER + Left" and { description = "Workspaces: Previous, next: Ctrl + Super + ← →" } or {})
end
for _, k in ipairs({ "CTRL + SUPER + Right", "SUPER + Page_Down", "CTRL + SUPER + Page_Down", "CTRL + SUPER + BracketRight", "CTRL + SUPER + mouse_down" }) do
    hl.bind(k, hl.dsp.focus({ workspace = "r+1" }))
end
for _, k in ipairs({ "CTRL + SUPER + SHIFT + Left", "SUPER + SHIFT + Page_Up", "SUPER + ALT + Page_Up", "SUPER + SHIFT + mouse_up", "SUPER + ALT + mouse_up" }) do
    hl.bind(k, hl.dsp.window.move({ workspace = "r-1" }), k == "CTRL + SUPER + SHIFT + Left" and { description = "Workspaces: Same, with window: Ctrl Super Shift ← →" } or {})
end
for _, k in ipairs({ "CTRL + SUPER + SHIFT + Right", "SUPER + SHIFT + Page_Down", "SUPER + ALT + Page_Down", "SUPER + SHIFT + mouse_down", "SUPER + ALT + mouse_down" }) do
    hl.bind(k, hl.dsp.window.move({ workspace = "r+1" }))
end
hl.bind("CTRL + SUPER + Up", hl.dsp.focus({ workspace = "r-5" }), { description = "Workspaces: Five back, on: Ctrl + Super + ↑ ↓" })
hl.bind("CTRL + SUPER + Down", hl.dsp.focus({ workspace = "r+5" }))
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })
hl.bind("SUPER + S", hl.dsp.workspace.toggle_special("magic"), { description = "Workspaces: Hidden workspace" })
hl.bind("CTRL + SUPER + S", hl.dsp.workspace.toggle_special("magic"))
hl.bind("SUPER + mouse:275", hl.dsp.workspace.toggle_special("magic"))
hl.bind("SUPER + ALT + S", hl.dsp.window.move({ workspace = "special:magic", follow = false }), { description = "Workspaces: Send window there" })

-- This laptop's PrtSc key sends Super+Shift+S
hl.bind("SUPER + SHIFT + S", run(bin .. "shot"), { description = "Screen: Screenshot: PrtSc" })
hl.bind("Print", run(bin .. "shot"))
hl.bind("SUPER + Print", run(bin .. "shot"))
hl.bind("SUPER + SHIFT + ALT + S", run(bin .. "shot full"), { description = "Screen: Whole screen: Alt + PrtSc" })
hl.bind("ALT + Print", run(bin .. "shot full"))
hl.bind("SUPER + SHIFT + CTRL + S", run(bin .. "shot edit"), { description = "Screen: Draw on one: Ctrl + PrtSc" })
hl.bind("CTRL + Print", run(bin .. "shot edit"))
hl.bind("SUPER + ALT + R", run(bin .. "rec"), { description = "Screen: Record, stop" })
hl.bind("SUPER + SHIFT + C", run(bin .. "pick-colour"), { description = "Screen: Pick a colour" })
hl.bind("SUPER + L", run(bin .. "lock-screen"), { description = "Screen: Lock" })
hl.bind("SUPER + SHIFT + L", run(bin .. "lock-screen suspend"), { description = "Screen: Lock and sleep" })
hl.bind("CTRL + SHIFT + ALT + SUPER + Delete", run("command -v systemctl >/dev/null && exec systemctl poweroff || exec loginctl poweroff"))          -- at once, without asking
local function zoom(step)
    return function()
        local z = hl.get_config("cursor:zoom_factor") + step
        hl.config({ cursor = { zoom_factor = math.max(1.0, math.min(3.0, z)) } })
    end
end
hl.bind("SUPER + Equal", zoom(0.3), { repeating = true, description = "Screen: Zoom in, out: Super + = -" })
hl.bind("SUPER + Minus", zoom(-0.3), { repeating = true })
hl.bind("SUPER + code:86", zoom(0.3), { repeating = true })
hl.bind("SUPER + code:82", zoom(-0.3), { repeating = true })

local held, once = { locked = true, repeating = true }, { locked = true }
hl.bind("XF86AudioRaiseVolume", run("wpctl set-mute @DEFAULT_AUDIO_SINK@ 0; wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), held)
hl.bind("XF86AudioLowerVolume", run("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), held)
hl.bind("XF86AudioMute", run("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), once)
hl.bind("XF86AudioMicMute", run("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), once)
hl.bind("XF86MonBrightnessUp", run(bin .. "bright up"), held)
hl.bind("XF86MonBrightnessDown", run(bin .. "bright down"), held)          -- backlight, then a dimming shader; never fully dark
hl.bind("XF86MonBrightnessUp", island("bright"), held)
hl.bind("XF86MonBrightnessDown", island("bright"), held)
hl.bind("XF86AudioPlay", island("play"), once)
hl.bind("XF86AudioPause", island("play"), once)
hl.bind("XF86AudioNext", island("next"), once)
hl.bind("XF86AudioPrev", island("previous"), once)
hl.bind("SUPER + SHIFT + P", island("play"), { locked = true, description = "Sound: Play, pause" })
hl.bind("SUPER + SHIFT + N", island("next"), { locked = true, description = "Sound: Next, previous: Super + Shift + N, B" })
hl.bind("SUPER + SHIFT + B", island("previous"), once)
hl.bind("SUPER + ALT + U", island("sounds"), { description = "Sound: Desktop sounds on, off" })
hl.bind("Caps_Lock", island("caps"), { non_consuming = true, locked = true })
hl.bind("SUPER + SHIFT + M", run("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true, description = "Sound: Mute" })
hl.bind("SUPER + ALT + M", run("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), { locked = true, description = "Sound: Mute the microphone" })
hl.bind("ALT + XF86AudioMute", run("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), once)

-- Esc closes the picture viewer and still reaches every other app
hl.bind("Escape", function()
    local w = hl.get_active_window()
    if w and w.class == "com.interversehq.qView" then hl.dispatch(hl.dsp.window.close()) end
end, { non_consuming = true })

-- ---------------------------------------------------------------- Keyguard
-- Keyguard lives on its own hidden layer (special:keyguard): first press opens it, later presses hide / show it.
local kgLayer, kgStarted = "special:keyguard", 0
local function isKeyguard(w) return w and w.class and w.class:find("^com%-artemchep%-keyguard") ~= nil end
local function kgShown()
    local ws = hl.get_active_special_workspace()
    return ws ~= nil and ws.name == kgLayer
end
hl.bind("SUPER + SHIFT + K", function()
    for _, w in ipairs(hl.get_windows()) do
        if isKeyguard(w) and w.initial_title == "Keyguard" then
            if w.workspace and w.workspace.name ~= kgLayer then
                hl.dispatch(hl.dsp.window.move({ workspace = kgLayer, follow = false, window = "address:" .. w.address }))
                if kgShown() then return end
            end
            hl.dispatch(hl.dsp.workspace.toggle_special("keyguard"))
            return
        end
    end
    if os.time() - kgStarted < 6 then return end   -- still starting
    kgStarted = os.time()
    hl.dispatch(run(bin .. "keyguard"))
end, { description = "Apps: Keyguard" })
-- Anything else that opens while Keyguard is showing (a link in the browser) goes to the normal workspace...
hl.on("window.open", function(w)
    if not w or isKeyguard(w) or not w.workspace or w.workspace.name ~= kgLayer then return end
    local ws = hl.get_active_workspace()
    if ws then hl.dispatch(hl.dsp.window.move({ workspace = tostring(ws.id), window = "address:" .. w.address })) end
end)
-- ...and Keyguard steps aside as soon as another window gets focus.
hl.on("window.active", function(w)
    if w and not isKeyguard(w) and w.workspace and not w.workspace.special and kgShown() then
        hl.dispatch(hl.dsp.workspace.toggle_special("keyguard"))
    end
end)
-- Keyguard (password manager): prompts float centered; the main window also gets a fixed size
hl.window_rule({ match = { class = "^(com-artemchep-keyguard-.*)$" }, float = true, center = true })
hl.window_rule({ match = { class = "^(com-artemchep-keyguard-.*)$", title = "^(Keyguard)$" }, size = { "monitor_w*0.72", "monitor_h*0.8" }, workspace = "special:keyguard" })
