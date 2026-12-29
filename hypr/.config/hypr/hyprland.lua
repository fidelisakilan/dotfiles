local host = {}
do
	local f = io.open("/proc/sys/kernel/hostname")
	local name = f and f:read("l") or ""
	if f then
		f:close()
	end
	local path = os.getenv("HOME") .. "/.config/hypr/hosts/" .. name .. ".lua"
	local h = io.open(path)
	if h then
		h:close()
		host = dofile(path)
	end
end

------------------
---- MONITORS ----
------------------

hl.monitor({
	output = "",
	mode = host.mode or "preferred",
	position = "auto",
	scale = host.scale or "2",
	cm = host.cm or "dp3",
	bitdepth = host.bitdepth,
	vrr = host.vrr,
})

hl.config({
	-- Don't upscale XWayland apps (blurry at scale 2); they scale themselves instead
	xwayland = {
		force_zero_scaling = true,
		use_nearest_neighbor = false,
	},
	-- Don't flip the monitor into HDR when a fullscreen app asks; HDR looks dull on the ~450-nit AOC
	render = {
		cm_auto_hdr = 0,
	},
})

---------------------
---- MY PROGRAMS ----
---------------------

local scripts = "~/.config/hypr/scripts/"

-------------------
---- AUTOSTART ----
-------------------

-- See https://wiki.hypr.land/Configuring/Basics/Autostart/

-- Autostart necessary processes (like notifications daemons, status bars, etc.)
-- Or execute your favorite apps at launch like this:
--
hl.on("hyprland.start", function()
	hl.exec_cmd(
		"dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP PATH && systemctl --user restart xdg-desktop-portal xdg-desktop-portal-gtk"
	)
	hl.exec_cmd("awww-daemon") -- wallpaper; restores the last image, set by theme.sh
	hl.exec_cmd("echo Xft.dpi: " .. (host.dpi or 192) .. " | xrdb -merge") -- DPI for XWayland apps (pairs with xwayland.force_zero_scaling)
	hl.exec_cmd(scripts .. "notifications.sh") -- dunst
	hl.exec_cmd("hypridle") -- screensaver, lock and displays off when idle: hypridle.conf
	hl.exec_cmd("rm -f $XDG_RUNTIME_DIR/nightlight-toggled; hyprsunset") -- night light: schedule in hyprsunset.conf
	hl.exec_cmd(scripts .. "password-prompt.py") -- admin password prompts, in fuzzel
	hl.exec_cmd("handy --start-hidden") -- dictation app
end)

-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------

-- See https://wiki.hypr.land/Configuring/Advanced-and-Cool/Environment-variables/

hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("QT_QPA_PLATFORMTHEME", "kde")
hl.env("EDITOR", "nvim")
hl.env("VISUAL", "nvim")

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
-- Border colors, sizes and gaps, written by theme.sh (without them Hyprland uses its own)
local ok, theme = pcall(dofile, os.getenv("HOME") .. "/.local/state/theme/current/hyprland.lua")
if not ok then
	theme = {}
end

local GAPS_IN = theme.gaps_in or 8 -- these three are set in theme.sh
local GAPS_OUT = theme.gaps_out or 16
local BORDER_SIZE = theme.border_size or 2

hl.config({
	general = {
		gaps_in = GAPS_IN,
		gaps_out = GAPS_OUT,
		border_size = BORDER_SIZE,
		col = {
			active_border = theme.active_border,
			inactive_border = theme.inactive_border,
		},

		resize_on_border = false,

		-- Please see https://wiki.hypr.land/Configuring/Advanced-and-Cool/Tearing/ before you turn this on
		allow_tearing = false,
		layout = "dwindle",
	},

	decoration = {
		active_opacity = 1.0,
		inactive_opacity = 1.0,
		shadow = {
			enabled = false,
		},
		blur = {
			enabled = false,
		},
	},
})

-- Animations, see https://wiki.hypr.land/Configuring/Advanced-and-Cool/Animations/
hl.curve("easeOutQuint", { type = "bezier", points = { { 0.23, 1 }, { 0.32, 1 } } })
hl.curve("linear", { type = "bezier", points = { { 0, 0 }, { 1, 1 } } })
hl.curve("almostLinear", { type = "bezier", points = { { 0.5, 0.5 }, { 0.75, 1 } } })
hl.curve("quick", { type = "bezier", points = { { 0.15, 0 }, { 0.1, 1 } } })

hl.animation({ leaf = "global", enabled = true, speed = 10, bezier = "default" })
hl.animation({ leaf = "border", enabled = true, speed = 5.39, bezier = "easeOutQuint" })
hl.animation({ leaf = "windows", enabled = true, speed = 4.79, bezier = "easeOutQuint" })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 3, bezier = "easeOutQuint", style = "popin 87%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.49, bezier = "linear", style = "popin 87%" })
hl.animation({ leaf = "fadeIn", enabled = true, speed = 1.73, bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut", enabled = true, speed = 1.46, bezier = "almostLinear" })
hl.animation({ leaf = "fade", enabled = true, speed = 3.03, bezier = "quick" })
hl.animation({ leaf = "layers", enabled = false, speed = 3.81, bezier = "easeOutQuint" })
hl.animation({ leaf = "fadeLayersIn", enabled = false, speed = 1.79, bezier = "almostLinear" })
hl.animation({ leaf = "fadeLayersOut", enabled = false, speed = 1.39, bezier = "almostLinear" })
hl.animation({ leaf = "workspaces", enabled = false, speed = 1.94, bezier = "almostLinear", style = "fade" })
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 3, bezier = "easeOutQuint", style = "slidevert" })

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
		force_split = 2, -- new windows open left (value meaning appears flipped in 0.56)
	},
})

-- See https://wiki.hypr.land/Configuring/Layouts/Master-Layout/ for more
-- See https://wiki.hypr.land/Configuring/Layouts/Scrolling-Layout/ for more

----------------
----  MISC  ----
----------------

hl.config({
	misc = {
		force_default_wallpaper = -1, -- Set to 0 or 1 to disable the anime mascot wallpapers
		disable_hyprland_logo = true, -- If true disables the random hyprland logo / anime girl background. :(
		allow_session_lock_restore = true,
		key_press_enables_dpms = true,
		mouse_move_enables_dpms = false,
	},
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
		kb_layout = "us",
		sensitivity = 0, -- -1.0 - 1.0, 0 means no modification
		accel_profile = "flat",
	},
})

------------------
---- FLOATING ----
------------------

-- Floating windows share one remembered size and open beside each other.
-- Windows floated here get a tag, so dialogs and file pickers never count.
local toggle_float, toggle_column
do
	local TAG = "userfloat"
	local COLUMN = "column" -- made tall by toggle_column; its size is not remembered
	local GAP = 2 * (GAPS_IN + BORDER_SIZE) -- between windows, borders included
	local EDGE = GAPS_OUT + BORDER_SIZE -- to the screen edge: gaps_out + border_size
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

	local function is_floating_as(w, wanted)
		if not (w and w.floating) then
			return false
		end
		for _, tag in pairs(w.tags) do
			if tag == wanted then
				return true
			end
		end
		return false
	end

	local function is_ours(w)
		return is_floating_as(w, TAG)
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
			if
				o.address ~= w.address
				and o.workspace
				and w.workspace
				and o.workspace.id == w.workspace.id
				and is_ours(o)
			then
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
				if x < o.at.x + o.size.x and o.at.x < x + width and y < o.at.y + o.size.y and o.at.y < y + height then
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

	-- The part of a monitor that windows may cover
	local function usable_area(m)
		return {
			left = m.position.x + m.reserved.left + EDGE,
			top = m.position.y + m.reserved.top + EDGE,
			right = m.position.x + m.width / m.scale - m.reserved.right - EDGE,
			bottom = m.position.y + m.height / m.scale - m.reserved.bottom - EDGE,
		}
	end

	local function float_window(w)
		local m = w.monitor or hl.get_active_monitor()
		if not m then
			return
		end
		remember_last()

		local mon_w, mon_h = m.width / m.scale, m.height / m.scale
		local area = usable_area(m)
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
			hl.dispatch(hl.dsp.window.tag({ tag = "-" .. COLUMN, window = window }))
			hl.dispatch(hl.dsp.window.float({ action = "disable", window = window }))
		else
			float_window(w)
			last = w.address
			hl.dispatch(hl.dsp.focus({ window = window }))
		end
	end

	-- Tall window, half the monitor wide and centered; again to tile it
	function toggle_column(w)
		local m = w and (w.monitor or hl.get_active_monitor())
		if not m or (w.fullscreen or 0) ~= 0 then
			return
		end
		if is_floating_as(w, COLUMN) then
			toggle_float(w)
			return
		end
		remember(w)
		local area = usable_area(m)
		local width = math.floor((area.right - area.left - GAP) / 2)
		local height = math.floor(area.bottom - area.top)
		local x = math.floor((area.left + area.right - width) / 2)
		local window = "address:" .. w.address
		hl.dispatch(hl.dsp.window.tag({ tag = "-" .. TAG, window = window }))
		hl.dispatch(hl.dsp.window.tag({ tag = "+" .. COLUMN, window = window }))
		hl.dispatch(hl.dsp.window.float({ action = "enable", window = window }))
		hl.dispatch(hl.dsp.window.resize({ x = width, y = height, window = window }))
		hl.dispatch(hl.dsp.window.move({ x = x, y = math.floor(area.top), window = window }))
		hl.dispatch(hl.dsp.focus({ window = window }))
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
		if w and w.class == "local.yazi" then
			float_window(w)
			return
		end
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

local mainMod = "SUPER"

-- Apps
hl.bind(mainMod .. " + Return", hl.dsp.exec_cmd("ghostty"))
hl.bind(mainMod .. " + SHIFT + Return", hl.dsp.exec_cmd("helium-browser"))
hl.bind(mainMod .. " + SHIFT + B", hl.dsp.exec_cmd("helium-browser"))
hl.bind(mainMod .. " + SHIFT + F", hl.dsp.exec_cmd("ghostty --class=local.yazi -e yazi"))
hl.bind(mainMod .. " + SPACE", hl.dsp.exec_cmd(scripts .. "launcher.sh")) -- app launcher

-- Windows
local closeWindowBind = hl.bind(mainMod .. " + W", hl.dsp.window.close())
hl.bind(mainMod .. " + T", function()
	toggle_float(hl.get_active_window())
end)
hl.bind(mainMod .. " + F", hl.dsp.window.fullscreen())
-- Fake fullscreen: window stays tiled, the app thinks it's fullscreen
hl.bind(mainMod .. " + CTRL + F", hl.dsp.window.fullscreen_state({ internal = 0, client = 2, action = "toggle" }))
-- Maximize: fills the screen but keeps the gaps
hl.bind(mainMod .. " + M", hl.dsp.window.fullscreen({ mode = "maximized" }))
hl.bind(mainMod .. " + Backspace", hl.dsp.window.set_prop({ prop = "opaque", value = "toggle" }))
hl.bind(mainMod .. " + V", hl.dsp.layout("togglesplit")) -- dwindle only
-- Tall half-width column instead of the full width, and back
hl.bind(mainMod .. " + SHIFT + V", function()
	toggle_column(hl.get_active_window())
end)
-- Move/resize windows with mainMod + LMB/RMB and dragging
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Move focus with mainMod + arrow keys / hjkl
hl.bind(mainMod .. " + left", hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + up", hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + down", hl.dsp.focus({ direction = "down" }))
hl.bind(mainMod .. " + H", hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + L", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + K", hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + J", hl.dsp.focus({ direction = "down" }))
-- Cycle focus through the workspace's windows, floating and tiled alike
hl.bind(mainMod .. " + Tab", function()
	hl.dispatch(hl.dsp.window.cycle_next())
	hl.dispatch(hl.dsp.window.bring_to_top())
end)
hl.bind(mainMod .. " + SHIFT + Tab", function()
	hl.dispatch(hl.dsp.window.cycle_next({ next = false }))
	hl.dispatch(hl.dsp.window.bring_to_top())
end)

-- Move windows with mainMod + SHIFT + arrow keys / hjkl
hl.bind(mainMod .. " + SHIFT + left", hl.dsp.window.move({ direction = "left" }))
hl.bind(mainMod .. " + SHIFT + right", hl.dsp.window.move({ direction = "right" }))
hl.bind(mainMod .. " + SHIFT + up", hl.dsp.window.move({ direction = "up" }))
hl.bind(mainMod .. " + SHIFT + down", hl.dsp.window.move({ direction = "down" }))
hl.bind(mainMod .. " + SHIFT + H", hl.dsp.window.move({ direction = "left" }))
hl.bind(mainMod .. " + SHIFT + L", hl.dsp.window.move({ direction = "right" }))
hl.bind(mainMod .. " + SHIFT + K", hl.dsp.window.move({ direction = "up" }))
hl.bind(mainMod .. " + SHIFT + J", hl.dsp.window.move({ direction = "down" }))

-- Switch workspaces with mainMod + [0-9]
-- Move active window to a workspace with mainMod + SHIFT + [0-9]
for i = 1, 10 do
	local key = i % 10 -- 10 maps to key 0
	hl.bind(mainMod .. " + " .. key, hl.dsp.focus({ workspace = i }))
	hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

-- Example special workspace (scratchpad)
hl.bind(mainMod .. " + S", hl.dsp.workspace.toggle_special("magic"))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }))

-- Scroll through existing workspaces with mainMod + scroll
-- hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
-- hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))

-- Notifications
hl.bind(mainMod .. " + comma", hl.dsp.exec_cmd("dunstctl close"))
hl.bind(mainMod .. " + CTRL + comma", hl.dsp.exec_cmd(scripts .. "notifications.sh silence")) -- silence
hl.bind(mainMod .. " + grave", hl.dsp.exec_cmd(scripts .. "status.sh")) -- time and battery

-- Toggles
hl.bind(mainMod .. " + CTRL + I", hl.dsp.exec_cmd(scripts .. "stay-awake.sh"))
hl.bind(mainMod .. " + CTRL + N", hl.dsp.exec_cmd(scripts .. "nightlight.sh"))
hl.bind(mainMod .. " + CTRL + P", hl.dsp.exec_cmd(scripts .. "theme.sh toggle")) -- dark/light
hl.bind(mainMod .. " + CTRL + SHIFT + P", hl.dsp.exec_cmd(scripts .. "theme.sh pick"))
hl.bind(mainMod .. " + CTRL + SHIFT + F", hl.dsp.exec_cmd(scripts .. "theme.sh font"))

-- Lock screen
hl.bind(mainMod .. " + CTRL + L", hl.dsp.exec_cmd(scripts .. "lock.sh"))
local blankOnRelease = false
hl.bind("Escape", function()
	local monitor = hl.get_monitors()[1]
	blankOnRelease = monitor ~= nil and monitor.dpms_status
end, { locked = true, non_consuming = true })
hl.bind("Escape", function()
	if blankOnRelease then
		hl.exec_cmd([[pidof hyprlock && hyprctl dispatch 'hl.dsp.dpms({ action = "disable" })']])
	end
	blankOnRelease = false
end, { locked = true, non_consuming = true, transparent = true, release = true })

-- Screenshots (grim + slurp + satty)
local shot = scripts .. "screenshot.sh"
hl.bind("Print", hl.dsp.exec_cmd(shot))
hl.bind("SHIFT + Print", hl.dsp.exec_cmd(shot .. " output"))

-- Dictation (Handy): hold F9 to talk and release to paste, or tap F9 to start and tap again to stop.
-- Handy only has a toggle command, so the binds time the key: released within 300 ms = tap.
local dictation = { locked = false, stopping = false, held = false, press = 0 }
local function toggleDictation()
	hl.exec_cmd("handy --toggle-transcription")
end
hl.bind("F9", function()
	toggleDictation()
	dictation.stopping = dictation.locked -- this press ends a tapped recording, so its release does nothing
	dictation.locked = false
	dictation.held = false
	dictation.press = dictation.press + 1
	local press = dictation.press
	hl.timer(function()
		if press == dictation.press then
			dictation.held = true
		end
	end, { timeout = 300, type = "oneshot" })
end)
hl.bind("F9", function()
	if dictation.stopping then
		dictation.stopping = false
	elseif dictation.held then
		toggleDictation()
	else
		dictation.locked = true
	end
end, { release = true, transparent = true })

-- Volume, brightness (DDC on external monitors) and media keys. ALT: steps of 1
local locked = { locked = true }
local repeating = { locked = true, repeating = true }
local function volume(step) -- "5%+" or "5%-"; also unmutes
	return hl.dsp.exec_cmd(scripts .. "volume.sh " .. step)
end
local function brightness(step)
	return hl.dsp.exec_cmd(scripts .. "brightness.sh " .. step)
end
hl.bind("XF86AudioRaiseVolume", volume("5%+"), repeating)
hl.bind("XF86AudioLowerVolume", volume("5%-"), repeating)
hl.bind("ALT + XF86AudioRaiseVolume", volume("1%+"), repeating)
hl.bind("ALT + XF86AudioLowerVolume", volume("1%-"), repeating)
hl.bind("XF86AudioMute", hl.dsp.exec_cmd(scripts .. "volume.sh mute"), locked)
hl.bind("SHIFT + XF86AudioMute", hl.dsp.exec_cmd(scripts .. "audio-switch.sh"), locked)
hl.bind(
	"XF86AudioMicMute",
	hl.dsp.exec_cmd(
		'wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle; notify-send -t 1500 -h string:x-dunst-stack-tag:mic Microphone "$(wpctl get-volume @DEFAULT_AUDIO_SOURCE@)"'
	),
	locked
)
hl.bind("XF86MonBrightnessUp", brightness("+5"), repeating)
hl.bind("XF86MonBrightnessDown", brightness("-5"), repeating)
hl.bind("ALT + XF86MonBrightnessUp", brightness("+1"), repeating)
hl.bind("ALT + XF86MonBrightnessDown", brightness("-1"), repeating)
hl.bind("SHIFT + XF86MonBrightnessUp", brightness("100"), locked)
hl.bind("SHIFT + XF86MonBrightnessDown", brightness("1"), locked)
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), locked)
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), locked)
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), locked)
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), locked)

--------------------------------
---- WINDOWS AND WORKSPACES ----
--------------------------------

-- See https://wiki.hypr.land/Configuring/Basics/Window-Rules/
-- and https://wiki.hypr.land/Configuring/Basics/Workspace-Rules/

-- File pickers open landscape and centered instead of tall and narrow
-- 1200x800, or 80% x 85% of the monitor where that doesn't fit (silver)
local picker_size = "min(1200,monitor_w*0.8) min(800,monitor_h*0.85)"
hl.window_rule({
	name = "file-picker-portal",
	match = { class = "^xdg-desktop-portal-(gtk|kde|gnome)$" },
	float = true,
	size = picker_size,
	center = true,
})
hl.window_rule({
	name = "file-picker-inapp",
	match = {
		title = "^(Open File|Open Files|Open Folder|Save File|Save As|File Upload|Enter name of file to save to).*",
	},
	float = true,
	size = picker_size,
	center = true,
})

-- Example window rules that are useful

hl.window_rule({
	name = "yazi",
	match = { class = "^local\\.yazi$" },
	float = true,
})

hl.window_rule({
	name = "satty",
	match = { class = "^com\\.gabm\\.satty$" },
	float = true,
	size = picker_size,
	center = true,
})

hl.window_rule({
	name = "ghostty-focus",
	match = { class = "^com\\.mitchellh\\.ghostty$" },
	focus_on_activate = true,
})

local suppressMaximizeRule = hl.window_rule({
	-- Ignore maximize requests from all apps. You'll probably like this.
	name = "suppress-maximize-events",
	match = { class = ".*" },

	suppress_event = "maximize",
})
-- suppressMaximizeRule:set_enabled(false)

hl.window_rule({
	-- Fix some dragging issues with XWayland
	name = "fix-xwayland-drags",
	match = {
		class = "^$",
		title = "^$",
		xwayland = true,
		float = true,
		fullscreen = false,
		pin = false,
	},

	no_focus = true,
})

hl.window_rule({
	-- Don't idle-lock while any window is fullscreen
	name = "idle-inhibit-fullscreen",
	match = { class = ".*" },

	idle_inhibit = "fullscreen",
})

hl.window_rule({
	name = "terminal-opacity",
	match = { class = "^(com\\.mitchellh\\.ghostty|local\\.yazi)$" },
	opacity = string.format("%s override %s override 1.0 override", theme.opacity or 1.0, theme.opacity or 1.0),
})

hl.window_rule({
	-- The screensaver (scripts/screensaver.sh) fills the screen but must not hold off the idle lock
	name = "screensaver",
	match = { class = "shell.screensaver" },

	fullscreen = true,
	idle_inhibit = "none",
})

if host.setup then
	host.setup()
end
