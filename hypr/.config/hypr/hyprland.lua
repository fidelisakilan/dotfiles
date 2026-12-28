-- Per-machine settings: hosts/<hostname>.lua returns a table that overrides the
-- defaults below (browser, files, scale, cm, dpi) and may have a setup() run at the end.
local host = {}
do
  local f = io.open("/proc/sys/kernel/hostname")
  local name = f and f:read("l") or ""
  if f then f:close() end
  local path = os.getenv("HOME") .. "/.config/hypr/hosts/" .. name .. ".lua"
  local h = io.open(path)
  if h then h:close(); host = dofile(path) end
end

hl.monitor({
    output   = "",
    mode     = host.mode or "preferred",
    position = "auto",
    scale    = host.scale or "2",
    cm       = host.cm or "dp3",
    bitdepth = host.bitdepth,
})


---------------------
---- MY PROGRAMS ----
---------------------

-- Set programs that you use
local terminal = "ghostty"
local browser = host.browser or "helium-browser"
local files = host.files or "nautilus --new-window"

-- The Quickshell shell (bar, menu, notifications, OSD, lock, idle, polkit)
-- lives in ~/.config/quickshell; its shell-* commands go first on PATH.
do
  local bin_dir, kept = os.getenv("HOME") .. "/.config/quickshell/bin", {}
  for entry in (os.getenv("PATH") or "/usr/local/bin:/usr/bin"):gmatch("[^:]+") do
    if entry ~= bin_dir then table.insert(kept, entry) end
  end
  table.insert(kept, 1, bin_dir)
  hl.env("PATH", table.concat(kept, ":"))
end

-- Shortcuts the shell registers (~/.config/quickshell/shortcuts)
local function shell(name) return hl.dsp.global("shell:" .. name) end


-------------------
---- AUTOSTART ----
-------------------

-- See https://wiki.hypr.land/Configuring/Basics/Autostart/

-- Autostart necessary processes (like notifications daemons, status bars, etc.)
-- Or execute your favorite apps at launch like this:
--
hl.on("hyprland.start", function ()
  hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP PATH && systemctl --user restart xdg-desktop-portal xdg-desktop-portal-gtk")
  hl.exec_cmd("awww-daemon")  -- wallpaper; restores the last image, set by toggle-theme.sh
  hl.exec_cmd("echo Xft.dpi: " .. (host.dpi or 192) .. " | xrdb -merge")  -- DPI for XWayland apps (pairs with xwayland.force_zero_scaling)
  hl.exec_cmd("qs")  -- shell: bar, menu, notifications, OSD, lock, idle, polkit
  hl.exec_cmd("shell-toggle-nightlight --sync")  -- night light: hyprsunset on the 7:00/18:00 schedule in that script
  hl.exec_cmd("handy --start-hidden")  -- dictation app
end)

-- satty editor floats like a dialog
hl.window_rule({
    name  = "float-satty",
    match = { class = "com.gabm.satty" },
    float = true,
})

-- nnn (file manager) opens floating and centered
hl.window_rule({
    name   = "float-nnn",
    match  = { class = "^local\\.nnn$" },
    float  = true,
    size   = "800 600",
    center = true,
})

-- GNOME Files (Nautilus) opens floating and centered
hl.window_rule({
    name   = "float-nautilus",
    match  = { class = "^org\\.gnome\\.Nautilus$" },
    float  = true,
    size   = "800 600",
    center = true,
})

-- File pickers open landscape and centered instead of tall and narrow
hl.window_rule({
    name   = "file-picker-portal",
    match  = { class = "^xdg-desktop-portal-(gtk|kde|gnome)$" },
    float  = true,
    size   = "800 600",
    center = true,
})
hl.window_rule({
    name   = "file-picker-inapp",
    match  = { title = "^(Open File|Open Files|Open Folder|Save File|Save As|File Upload|Enter name of file to save to).*" },
    float  = true,
    size   = "800 600",
    center = true,
})

-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------

-- See https://wiki.hypr.land/Configuring/Advanced-and-Cool/Environment-variables/

hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("QT_QPA_PLATFORMTHEME", "kde")


-----------------------
----- PERMISSIONS -----
-----------------------

-- See https://wiki.hypr.land/Configuring/Advanced-and-Cool/Permissions/
-- Please note permission changes here require a Hyprland restart and are not applied on-the-fly
-- for security reasons

-- hl.config({
--   ecosystem = {
--     enforce_permissions = true,
--   },
-- })

-- hl.permission("/usr/(bin|local/bin)/grim", "screencopy", "allow")
-- hl.permission("/usr/(lib|libexec|lib64)/xdg-desktop-portal-hyprland", "screencopy", "allow")
-- hl.permission("/usr/(bin|local/bin)/hyprpm", "plugin", "allow")


-----------------------
---- LOOK AND FEEL ----
-----------------------

-- Refer to https://wiki.hypr.land/Configuring/Basics/Variables/
local themes = {
    dark = {  -- Catppuccin Mocha
        active_border   = "rgba(89b4faff)",
        inactive_border = "rgba(45475aff)",
        shadow          = 0xee11111b,
    },
    light = {  -- Catppuccin Latte
        active_border   = "rgba(1e66f5ff)",
        inactive_border = "rgba(bcc0ccaa)",
        shadow          = 0xeebcc0cc,
    },
}

local theme
do
  local f = io.open(os.getenv("HOME") .. "/.config/hypr/.theme")  -- dark or light, written by toggle-theme.sh
  local mode = f and f:read("l") or "dark"
  if f then f:close() end
  theme = themes[mode]
end

hl.config({
    general = {
        gaps_in  = 4,
        gaps_out = 8,
        border_size = 2,

        col = {
            active_border   = theme.active_border,
            inactive_border = theme.inactive_border,
        },

        -- Set to true to enable resizing windows by clicking and dragging on borders and gaps
        resize_on_border = false,

        -- Please see https://wiki.hypr.land/Configuring/Advanced-and-Cool/Tearing/ before you turn this on
        allow_tearing = false,

        layout = "dwindle",
    },

    decoration = {
        rounding       = 0,
        rounding_power = 1.0,

        -- Change transparency of focused and unfocused windows
        active_opacity   = 1.0,
        inactive_opacity = 1.0,

        shadow = {
            enabled      = false,
            range        = 4,
            render_power = 3,
            color        = theme.shadow,
        },

        blur = {
            enabled   = true,
            size      = 3,
            passes    = 1,
            vibrancy  = 0.1696,
        },
    },

    animations = {
        enabled = true,
    },
})

-- Animations, see https://wiki.hypr.land/Configuring/Advanced-and-Cool/Animations/
hl.curve("easeOutQuint",   { type = "bezier", points = { {0.23, 1},    {0.32, 1}    } })
hl.curve("linear",         { type = "bezier", points = { {0, 0},       {1, 1}       } })
hl.curve("almostLinear",   { type = "bezier", points = { {0.5, 0.5},   {0.75, 1}    } })
hl.curve("quick",          { type = "bezier", points = { {0.15, 0},    {0.1, 1}     } })

hl.animation({ leaf = "global",        enabled = true,  speed = 10,   bezier = "default" })
hl.animation({ leaf = "border",        enabled = true,  speed = 5.39, bezier = "easeOutQuint" })
hl.animation({ leaf = "windows",       enabled = true,  speed = 4.79, bezier = "easeOutQuint" })
hl.animation({ leaf = "windowsIn",     enabled = true,  speed = 3,    bezier = "easeOutQuint", style = "popin 87%" })
hl.animation({ leaf = "windowsOut",    enabled = true,  speed = 1.49, bezier = "linear",       style = "popin 87%" })
hl.animation({ leaf = "fadeIn",        enabled = true,  speed = 1.73, bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut",       enabled = true,  speed = 1.46, bezier = "almostLinear" })
hl.animation({ leaf = "fade",          enabled = true,  speed = 3.03, bezier = "quick" })
hl.animation({ leaf = "layers",        enabled = false, speed = 3.81, bezier = "easeOutQuint" })
hl.animation({ leaf = "layersIn",      enabled = false, speed = 4,    bezier = "easeOutQuint", style = "fade" })
hl.animation({ leaf = "layersOut",     enabled = false, speed = 1.5,  bezier = "linear",       style = "fade" })
hl.animation({ leaf = "fadeLayersIn",  enabled = false, speed = 1.79, bezier = "almostLinear" })
hl.animation({ leaf = "fadeLayersOut", enabled = false, speed = 1.39, bezier = "almostLinear" })
hl.animation({ leaf = "workspaces",    enabled = false, speed = 1.94, bezier = "almostLinear", style = "fade" })
hl.animation({ leaf = "workspacesIn",  enabled = false, speed = 1.21, bezier = "almostLinear", style = "fade" })
hl.animation({ leaf = "workspacesOut", enabled = false, speed = 1.94, bezier = "almostLinear", style = "fade" })
hl.animation({ leaf = "specialWorkspace", enabled = true,  speed = 3,    bezier = "easeOutQuint", style = "slidevert" })

-- Ref https://wiki.hypr.land/Configuring/Basics/Workspace-Rules/
-- "Smart gaps" / "No gaps when only"
-- hl.workspace_rule({ workspace = "w[tv1]", gaps_out = 0, gaps_in = 0 })
-- hl.workspace_rule({ workspace = "f[1]",   gaps_out = 0, gaps_in = 0 })
-- hl.window_rule({
--     name  = "no-gaps-wtv1",
--     match = { float = false, workspace = "w[tv1]" },
--     border_size = 0,
--     rounding    = 0,
-- })
-- hl.window_rule({
--     name  = "no-gaps-f1",
--     match = { float = false, workspace = "f[1]" },
--     border_size = 0,
--     rounding    = 0,
-- })

-- See https://wiki.hypr.land/Configuring/Layouts/Dwindle-Layout/ for more
hl.config({
    dwindle = {
        preserve_split = true, -- You probably want this
        force_split    = 2,    -- new windows open left (value meaning appears flipped in 0.56)
    },
})

-- See https://wiki.hypr.land/Configuring/Layouts/Master-Layout/ for more
hl.config({
    master = {
        new_status = "master",
    },
})

-- See https://wiki.hypr.land/Configuring/Layouts/Scrolling-Layout/ for more
hl.config({
    scrolling = {
        fullscreen_on_one_column = true,
    },
})

-- Don't upscale XWayland apps (blurry at scale 2); they scale themselves instead
hl.config({
    xwayland = {
        force_zero_scaling = true,
        use_nearest_neighbor = false,
    },
})

-- Don't flip the monitor into HDR when a fullscreen app asks; HDR looks dull on the ~450-nit AOC
hl.config({
    render = {
        cm_auto_hdr = 0,
    },
})

----------------
----  MISC  ----
----------------

hl.config({
    misc = {
        force_default_wallpaper = -1,    -- Set to 0 or 1 to disable the anime mascot wallpapers
        disable_hyprland_logo   = false, -- If true disables the random hyprland logo / anime girl background. :(
        -- Lets a restarted shell take over a lock its old instance left behind
        allow_session_lock_restore = true,
    },
})

hl.config({
    cursor = {
        inactive_timeout = 3, -- Hide the cursor after 3 s without mouse movement
        hide_on_key_press = true, -- Hide the cursor while typing
    },
})


---------------
---- INPUT ----
---------------

hl.config({
    input = {
        kb_layout  = "us",
        kb_variant = "",
        kb_model   = "",
        kb_options = "",
        kb_rules   = "",

        follow_mouse = 1,

        sensitivity = -0.5, -- -1.0 - 1.0; G304 at 1600 DPI, so -0.5 keeps the 800 DPI speed with half-size steps
        accel_profile = "flat",

        touchpad = {
            natural_scroll = false,
        },
    },
})

hl.gesture({
    fingers = 3,
    direction = "horizontal",
    action = "workspace"
})

-- Example per-device config
-- See https://wiki.hypr.land/Configuring/Advanced-and-Cool/Devices/ for more
hl.device({
    name        = "epic-mouse-v1",
    sensitivity = -0.5,
})


------------------
---- FLOATING ----
------------------

-- Floating windows share one remembered size and open beside each other.
-- Windows floated here get a tag, so dialogs and file pickers never count.
local toggle_float
do
	local TAG = "userfloat"
	local GAP = 16 -- between windows, borders included
	local EDGE = 11 -- to the screen edge: gaps_out + border_size
	local OFFSET = 40 -- cascade step when nothing fits beside
	local state = (os.getenv("XDG_STATE_HOME") or os.getenv("HOME") .. "/.local/state") .. "/hypr-float-size"

	local size -- last floating size, { w, h }
	local last -- address of the last focused floating window
	do
		local f = io.open(state)
		if f then
			local w, h = f:read("n", "n")
			f:close()
			if w and h then
				size = { w = w, h = h }
			end
		end
	end

	local function is_ours(w)
		if not (w and w.floating) then
			return false
		end
		for _, tag in pairs(w.tags) do
			if tag == TAG then
				return true
			end
		end
		return false
	end

	local function remember(w)
		if not is_ours(w) or (w.fullscreen or 0) ~= 0 then
			return
		end
		local width, height = math.floor(w.size.x), math.floor(w.size.y)
		if width < 100 or height < 100 or (size and size.w == width and size.h == height) then
			return
		end
		size = { w = width, h = height }
		local f = io.open(state, "w")
		if f then
			f:write(width, " ", height, "\n")
			f:close()
		end
	end

	local function remember_last()
		if last then
			remember(hl.get_window("address:" .. last))
		end
	end

	-- Our other floating windows on w's workspace, most recently used first
	local function neighbours(w)
		local found = {}
		for _, o in ipairs(hl.get_windows({ floating = true })) do
			if o.address ~= w.address and o.workspace and w.workspace and o.workspace.id == w.workspace.id and is_ours(o) then
				found[#found + 1] = o
			end
		end
		table.sort(found, function(a, b)
			return a.focus_history_id < b.focus_history_id
		end)
		return found
	end

	local function clamp(v, low, high)
		return math.max(low, math.min(v, high))
	end

	-- Top left corner for a width x height window
	local function find_spot(others, area, width, height)
		local max_x, max_y = area.right - width, area.bottom - height
		local function is_free(x, y)
			for _, o in ipairs(others) do
				if
					x < o.at.x + o.size.x
					and o.at.x < x + width
					and y < o.at.y + o.size.y
					and o.at.y < y + height
				then
					return false
				end
			end
			return true
		end

		-- Beside a window, on its roomier side first, top edges lined up
		for _, o in ipairs(others) do
			local right, left = o.at.x + o.size.x + GAP, o.at.x - GAP - width
			local sides = { right, left }
			if left - area.left > max_x - right then
				sides = { left, right }
			end
			local y = clamp(o.at.y, area.top, max_y)
			for _, x in ipairs(sides) do
				if x >= area.left and x <= max_x and is_free(x, y) then
					return x, y
				end
			end
		end

		if #others == 0 then
			return (area.left + max_x) / 2, (area.top + max_y) / 2
		end

		-- No room: step away from the last used window until no other one starts there
		local function is_taken(x, y)
			for _, o in ipairs(others) do
				if math.abs(o.at.x - x) < OFFSET / 2 and math.abs(o.at.y - y) < OFFSET / 2 then
					return true
				end
			end
			return false
		end
		local from = others[1].at
		for step = 1, 10 do
			for _, dir in ipairs({ { 1, 1 }, { -1, 1 }, { -1, -1 }, { 1, -1 } }) do
				local x = clamp(from.x + dir[1] * step * OFFSET, area.left, max_x)
				local y = clamp(from.y + dir[2] * step * OFFSET, area.top, max_y)
				if not is_taken(x, y) then
					return x, y
				end
			end
		end
		return clamp(from.x, area.left, max_x), clamp(from.y, area.top, max_y)
	end

	local function float_window(w)
		local m = w.monitor or hl.get_active_monitor()
		if not m then
			return
		end
		remember_last()

		local mon_w, mon_h = m.width / m.scale, m.height / m.scale
		local area = {
			left = m.position.x + m.reserved.left + EDGE,
			top = m.position.y + m.reserved.top + EDGE,
			right = m.position.x + mon_w - m.reserved.right - EDGE,
			bottom = m.position.y + mon_h - m.reserved.bottom - EDGE,
		}
		-- Until a size is remembered: 1800x1200, or 80% x 85% of the monitor where that doesn't fit (silver)
		local want = size or { w = math.min(1800, mon_w * 0.8), h = math.min(1200, mon_h * 0.85) }
		local width = math.floor(math.min(want.w, area.right - area.left))
		local height = math.floor(math.min(want.h, area.bottom - area.top))
		local x, y = find_spot(neighbours(w), area, width, height)

		local window = "address:" .. w.address
		hl.dispatch(hl.dsp.window.float({ action = "enable", window = window }))
		hl.dispatch(hl.dsp.window.tag({ tag = "+" .. TAG, window = window }))
		hl.dispatch(hl.dsp.window.resize({ x = width, y = height, window = window }))
		hl.dispatch(hl.dsp.window.move({ x = math.floor(x), y = math.floor(y), window = window }))
	end

	function toggle_float(w)
		if not w then
			return
		end
		local window = "address:" .. w.address
		if w.floating then
			remember(w)
			hl.dispatch(hl.dsp.window.tag({ tag = "-" .. TAG, window = window }))
			hl.dispatch(hl.dsp.window.float({ action = "disable", window = window }))
		else
			float_window(w)
			last = w.address
			hl.dispatch(hl.dsp.focus({ window = window }))
		end
	end

	hl.on("window.active", function(w)
		remember_last()
		if is_ours(w) then
			last = w.address
		end
	end)
	hl.on("window.close", function(w)
		if w and w.address == last then
			remember(w)
			last = nil
		end
	end)

	-- A program with a floating window on this workspace opens its next one floating too
	hl.on("window.open", function(w)
		if not w or w.floating or w.class == "" or (w.fullscreen or 0) ~= 0 then
			return
		end
		for _, o in ipairs(neighbours(w)) do
			if o.class == w.class then
				float_window(w)
				return
			end
		end
	end)
end

---------------------
---- KEYBINDINGS ----
---------------------

local mainMod = "SUPER" -- Sets "Windows" key as main modifier

-- Example binds, see https://wiki.hypr.land/Configuring/Basics/Binds/ for more
hl.bind(mainMod .. " + Return", hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + SHIFT + Return", hl.dsp.exec_cmd(browser))
hl.bind(mainMod .. " + ALT + Return", hl.dsp.exec_cmd(terminal .. " --class=local.floatterm"))
hl.bind(mainMod .. " + SHIFT + B", hl.dsp.exec_cmd(browser))
hl.bind(mainMod .. " + SHIFT + F", hl.dsp.exec_cmd(files))
local closeWindowBind = hl.bind(mainMod .. " + W", hl.dsp.window.close())
-- closeWindowBind:set_enabled(false)
-- hl.bind(mainMod .. " + M", hl.dsp.exec_cmd("command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'"))
hl.bind("CTRL + " .. mainMod .. " + P", hl.dsp.exec_cmd("~/.config/hypr/scripts/toggle-theme.sh"))
-- Toggles
hl.bind("CTRL + " .. mainMod .. " + N",     hl.dsp.exec_cmd("shell-toggle-nightlight"))
hl.bind("CTRL + " .. mainMod .. " + comma", hl.dsp.exec_cmd("shell-toggle-notification-silencing"))

-- Shell: notifications, menu, panels
hl.bind(mainMod .. " + comma",               shell("ipc.notifications.dismissOne"))
hl.bind(mainMod .. " + ESCAPE",              hl.dsp.exec_cmd("shell-ipc shell.power toggle"))  -- power menu
hl.bind("XF86PowerOff",                      hl.dsp.exec_cmd("shell-ipc shell.power toggle"), { locked = true })
hl.bind("CTRL + " .. mainMod .. " + S",      shell("panel.shell.audio"))
hl.bind("CTRL + " .. mainMod .. " + B",      shell("panel.shell.bluetooth"))
hl.bind("CTRL + " .. mainMod .. " + W",      shell("panel.shell.network"))
hl.bind("CTRL + " .. mainMod .. " + D",      shell("panel.shell.display"))
hl.bind(mainMod .. " + SHIFT + SPACE",       hl.dsp.exec_cmd("shell-toggle-bar"))
hl.bind("CTRL + " .. mainMod .. " + I",     hl.dsp.exec_cmd("shell-toggle-idle"))  -- stay awake

-- Lock screen
hl.bind("CTRL + " .. mainMod .. " + L", hl.dsp.exec_cmd("shell-system-lock"))

-- Screenshots (grim + slurp + satty)
local shot = "~/.config/hypr/scripts/screenshot.sh"
hl.bind("Print",           hl.dsp.exec_cmd(shot))
hl.bind("SHIFT + Print",   hl.dsp.exec_cmd(shot .. " clip"))
hl.bind("CTRL + Print",    hl.dsp.exec_cmd(shot .. " output"))
-- For keyboards without Print: 3 whole screen, 4 region, 5 region to clipboard
hl.bind("CTRL + " .. mainMod .. " + 3", hl.dsp.exec_cmd(shot .. " output"))
hl.bind("CTRL + " .. mainMod .. " + 4", hl.dsp.exec_cmd(shot))
hl.bind("CTRL + " .. mainMod .. " + 5", hl.dsp.exec_cmd(shot .. " clip"))

-- Dictation (Handy): hold F9 to talk and release to paste, or tap F9 to start and tap again to stop.
-- Handy only has a toggle command, so the binds time the key: released within 300 ms = tap.
-- local dictation = { locked = false, stopping = false, held = false, press = 0 }
-- local function toggleDictation() hl.exec_cmd("handy --toggle-transcription") end
-- hl.bind("F9", function ()
--   toggleDictation()
--   dictation.stopping = dictation.locked  -- this press ends a tapped recording, so its release does nothing
--   dictation.locked = false
--   dictation.held = false
--   dictation.press = dictation.press + 1
--   local press = dictation.press
--   hl.timer(function ()
--     if press == dictation.press then dictation.held = true end
--   end, { timeout = 300, type = "oneshot" })
-- end)
-- hl.bind("F9", function ()
--   if dictation.stopping then
--     dictation.stopping = false
--   elseif dictation.held then
--     toggleDictation()
--   else
--     dictation.locked = true
--   end
-- end, { release = true })

hl.bind("CTRL + " .. mainMod .. " + A", hl.dsp.exec_cmd(terminal .. " -e ~/.local/bin/claude"))
hl.bind(mainMod .. " + T", function()
	toggle_float(hl.get_active_window())
end)
hl.bind(mainMod .. " + F", hl.dsp.window.fullscreen())
-- Fake fullscreen: window stays tiled, the app thinks it's fullscreen
hl.bind(mainMod .. " + CTRL + F", hl.dsp.window.fullscreen_state({ internal = 0, client = 2, action = "toggle" }))
-- Maximize: fills the screen but keeps the bar and gaps
hl.bind(mainMod .. " + M", hl.dsp.window.fullscreen({ mode = "maximized" }))
hl.bind(mainMod .. " + SPACE", hl.dsp.exec_cmd("shell-ipc shell.apps toggle"))  -- app launcher
hl.bind(mainMod .. " + V", hl.dsp.layout("togglesplit"))    -- dwindle only

-- Move focus with mainMod + arrow keys / hjkl
hl.bind(mainMod .. " + left",  hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + up",    hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + down",  hl.dsp.focus({ direction = "down" }))
hl.bind(mainMod .. " + H",     hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + L",     hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + K",     hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + J",     hl.dsp.focus({ direction = "down" }))
-- Cycle focus through the workspace's windows, floating and tiled alike
hl.bind(mainMod .. " + Tab",   hl.dsp.window.cycle_next())
hl.bind(mainMod .. " + SHIFT + Tab", hl.dsp.window.cycle_next({ next = false }))

-- Move windows with mainMod + SHIFT + hjkl
hl.bind(mainMod .. " + SHIFT + H", hl.dsp.window.move({ direction = "left" }))
hl.bind(mainMod .. " + SHIFT + L", hl.dsp.window.move({ direction = "right" }))
hl.bind(mainMod .. " + SHIFT + K", hl.dsp.window.move({ direction = "up" }))
hl.bind(mainMod .. " + SHIFT + J", hl.dsp.window.move({ direction = "down" }))

-- Switch workspaces with mainMod + [0-9]
-- Move active window to a workspace with mainMod + SHIFT + [0-9]
for i = 1, 10 do
    local key = i % 10 -- 10 maps to key 0
    hl.bind(mainMod .. " + " .. key,             hl.dsp.focus({ workspace = i}))
    hl.bind(mainMod .. " + SHIFT + " .. key,     hl.dsp.window.move({ workspace = i }))
end

-- Example special workspace (scratchpad)
hl.bind(mainMod .. " + S",         hl.dsp.workspace.toggle_special("magic"))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }))

-- Scroll through existing workspaces with mainMod + scroll
-- hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
-- hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))

-- Move/resize windows with mainMod + LMB/RMB and dragging
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Laptop multimedia keys for volume and LCD brightness
-- Volume, brightness (DDC on external monitors) and media keys
hl.bind("XF86AudioRaiseVolume",        shell("audio.raise"),       { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume",        shell("audio.lower"),       { locked = true, repeating = true })
hl.bind("XF86AudioMute",               shell("audio.mute-toggle"), { locked = true })
hl.bind("SHIFT + XF86AudioMute",       hl.dsp.exec_cmd("shell-audio-output-switch"), { locked = true })
hl.bind("XF86AudioMicMute",            hl.dsp.exec_cmd("shell-audio-input-mute"), { locked = true })
hl.bind("ALT + XF86AudioRaiseVolume",  hl.dsp.exec_cmd("shell-audio-output-volume +1"), { locked = true, repeating = true })
hl.bind("ALT + XF86AudioLowerVolume",  hl.dsp.exec_cmd("shell-audio-output-volume -1"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessUp",         shell("brightness.raise"),  { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown",       shell("brightness.lower"),  { locked = true, repeating = true })
hl.bind("SHIFT + XF86MonBrightnessUp", hl.dsp.exec_cmd("shell-brightness-display 100%"), { locked = true, repeating = true })
hl.bind("SHIFT + XF86MonBrightnessDown", hl.dsp.exec_cmd("shell-brightness-display 1%"), { locked = true, repeating = true })
hl.bind("ALT + XF86MonBrightnessUp",   hl.dsp.exec_cmd("shell-brightness-display +1%"), { locked = true, repeating = true })
hl.bind("ALT + XF86MonBrightnessDown", hl.dsp.exec_cmd("shell-brightness-display 1%-"), { locked = true, repeating = true })
hl.bind("XF86AudioNext",  shell("ipc.media.next"),      { locked = true })
hl.bind("XF86AudioPause", shell("ipc.media.playPause"), { locked = true })
hl.bind("XF86AudioPlay",  shell("ipc.media.playPause"), { locked = true })
hl.bind("XF86AudioPrev",  shell("ipc.media.previous"),  { locked = true })


--------------------------------
---- WINDOWS AND WORKSPACES ----
--------------------------------

-- See https://wiki.hypr.land/Configuring/Basics/Window-Rules/
-- and https://wiki.hypr.land/Configuring/Basics/Workspace-Rules/

-- Example window rules that are useful

local suppressMaximizeRule = hl.window_rule({
    -- Ignore maximize requests from all apps. You'll probably like this.
    name  = "suppress-maximize-events",
    match = { class = ".*" },

    suppress_event = "maximize",
})
-- suppressMaximizeRule:set_enabled(false)

hl.window_rule({
    -- Fix some dragging issues with XWayland
    name  = "fix-xwayland-drags",
    match = {
        class      = "^$",
        title      = "^$",
        xwayland   = true,
        float      = true,
        fullscreen = false,
        pin        = false,
    },

    no_focus = true,
})

hl.window_rule({
    -- Don't idle-lock while any window is fullscreen
    name  = "idle-inhibit-fullscreen",
    match = { class = ".*" },

    idle_inhibit = "fullscreen",
})

hl.window_rule({
    -- The screensaver (shell-screensaver-launch) fills the screen but must not hold off the idle lock
    name  = "screensaver",
    match = { class = "shell.screensaver" },

    fullscreen   = true,
    idle_inhibit = "none",
})

-- Layer rules also return a handle.
-- local overlayLayerRule = hl.layer_rule({
--     name  = "no-anim-overlay",
--     match = { namespace = "^my-overlay$" },
--     no_anim = true,
-- })
-- overlayLayerRule:set_enabled(false)

-- Hyprland-run windowrule
hl.window_rule({
    name  = "move-hyprland-run",
    match = { class = "hyprland-run" },

    move  = "20 monitor_h-120",
    float = true,
})

if host.setup then host.setup() end
