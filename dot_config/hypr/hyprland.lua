local HOME = os.getenv("HOME")
package.path = HOME .. "/.config/hypr/?.lua;" .. HOME .. "/scripts/lua/?.lua;" .. package.path
local util = require("util")
print = function(str)
	hl.notification.create({ text = tostring(str), timeout = 5000 })
end
hl.g = {}
local im = require("fcitx")
local SHELL = require("wmux.shell")
local proxy = require("generated_proxy")
local monitor = require("monitor")
monitor.setup()
-- hl.monitor({
-- 	output = "",
-- 	-- mode = "3840x2160@60",
-- 	mode = "preferred",
-- 	-- position = "0x0",
-- 	scale = 2.5,
-- })
hl.config({
	render = {
		-- Avoid fullscreen black flashes caused by automatic HDR mode switches.
		-- https://github.com/hyprwm/Hyprland/discussions/16848
		-- https://github.com/hyprwm/Hyprland/discussions/16945
		cm_auto_hdr = 0,
	},
	xwayland = {
		force_zero_scaling = true,
	},
	binds = {
		drag_threshold = 10,
	},
	ecosystem = { enforce_permissions = false },
	general = {
		gaps_in = 1,
		gaps_out = 1,
		border_size = 2,
		resize_on_border = false,
		allow_tearing = false,
		col = {
			active_border = { colors = { "rgba(33ccffee)", "rgba(00ff99ee)" }, angle = 45 },
			inactive_border = "rgba(595959aa)",
		},
		layout = "dwindle",
	},

	decoration = {
		rounding = 0,
		rounding_power = 1,
		-- Change transparency of focused and unfocused windows
		active_opacity = 1.0,
		inactive_opacity = 0.95,
		shadow = {
			enabled = true,
			range = 4,
			render_power = 3,
			color = "rgba(1a1a1aee)",
		},
		-- https://wiki.hypr.land/Configuring/Variables/#blur
		blur = {
			enabled = true,
			size = 3,
			passes = 1,
			vibrancy = 0.1696,
		},
	},
	animations = {
		enabled = true,
	},
	dwindle = {
		-- pseudotile = true -- Master switch for pseudotiling.
		-- Enabling is bound to mainMod + P in the keybinds section below
		preserve_split = true, -- You probably want this
	},
	-- See https://wiki.hypr.land/Configuring/Master-Layout/ for more
	master = {
		new_status = "master",
	},
	-- https://wiki.hypr.land/Configuring/Variables/#misc
	misc = {
		force_default_wallpaper = -1, -- Set to 0 or 1 to disable the anime mascot wallpapers
		disable_hyprland_logo = true, -- If true disables the random hyprland logo / anime girl background :(
		focus_on_activate = true,
		-- mouse_move_enables_dpms = true
		-- key_press_enables_dpms = true,
		-- new_window_takes_over_fullscreen = 2
	},
})
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })
local terminal = "kitty"
local browser = "zen || zen-browser"

local function has_path(path)
	local file = io.open(path, "r")
	if file then
		file:close()
		return true
	end
	return false
end

-- local function command_ok(cmd)
-- 	local ok = os.execute(cmd)
-- 	return ok == true or ok == 0
-- end
--
local function has_nvidia()
	return has_path("/proc/driver/nvidia/version") or has_path("/sys/module/nvidia")
end

-- local function has_proxy()
-- 	if not proxy.enabled then
-- 		return false
-- 	end
-- 	return command_ok(("timeout 1 bash -c '</dev/tcp/%s/%s' >/dev/null 2>&1"):format(proxy.host, proxy.port))
-- end
--
local env_table = {
	["QT_QPA_PLATFORMTHEME"] = "qt6ct",
	["XCURSOR_SIZE"] = "24",
	["HYPRCURSOR_SIZE"] = "24",
	["ELECTRON_OZONE_PLATFORM_HINT"] = "auto",
	["GTK_USE_PORTAL"] = "1",
	["XMODIFIERS"] = "@im=fcitx",
	["QT_QPA_PLATFORM"] = "wayland;xcb",
	["QT_SCALE_FACTOR"] = "1",
	["GDK_SCALE"] = "1",
}
if has_nvidia() then
	env_table["LIBVA_DRIVER_NAME"] = "nvidia"
	env_table["__GLX_VENDOR_LIBRARY_NAME"] = "nvidia"
	env_table["NVD_BACKEND"] = "direct"
	env_table["WLR_DRM_NO_ATOMIC"] = "1"
	env_table["GBM_BACKEND"] = "nvidia-drm"
end
if proxy.enabled then
	env_table["http_proxy"] = "http://" .. proxy.address
	env_table["https_proxy"] = "http://" .. proxy.address
	env_table["all_proxy"] = "socks5://" .. proxy.address
end
for key, value in pairs(env_table) do
	hl.env(key, value)
end

hl.on("hyprland.start", function()
	hl.exec_cmd("dbus-update-activation-environment --systemd --all")
	hl.exec_cmd("fcitx5-remote")
	hl.exec_cmd("nm-applet")
	hl.exec_cmd("~/.config/hypr/scripts/randomize_wallpaper_links; sleep 1; systemctl --user restart hyprpaper")
	hl.exec_cmd("sleep 1;systemctl --user restart udisken")
	hl.exec_cmd("sleep 1;systemctl --user restart waybar")
	hl.exec_cmd("sleep 1;systemctl --user restart hypridle")
	hl.exec_cmd("mkdir -p ~/Pictures/Screenshots")
	hl.exec_cmd(terminal)
	hl.exec_cmd(browser)
	hl.g.is_start = true
end)
hl.on("config.reloaded", function()
	hl.exec_cmd('gsettings set org.gnome.desktop.interface color-scheme "prefer-dark"')
	hl.exec_cmd('gsettings set org.gnome.desktop.interface gtk-theme "adw-gtk3"')
end)
local windowrules = {
	{
		name = "tile sioyek",
		match = {
			class = "sioyek",
		},
		tile = true,
		focus_on_activate = true,
	},
	{
		name = "fullscreen mpv",
		match = {
			class = "mpv",
		},
		fullscreen = true,
	},
	{
		name = "fix some dragging issues with xwayland",
		no_initial_focus = true,
		match = {
			class = "^$",
			title = "^$",
			float = 1,
			fullscreen = 0,
			pin = 0,
		},
	},
	{
		name = "sb tencent",
		float = true,
		center = true,
		min_size = { 1, 1 },
		match = {
			class = "QQ|wechat",
		},
	},
	{
		name = "float some thing",
		float = true,
		match = {
			class = "ddcui|org.openrgb.OpenRGB|org.fcitx.fcitx5-config-qt|org.pulseaudio.pavucontrol",
		},
	},
	{
		name = "float and stay focused for yazi",
		float = true,
		match = {
			class = "termfilechooser|system_menu|yazi|xdg-desktop-portal-gtk",
		},
	},
}
for _, rule in ipairs(windowrules) do
	hl.window_rule(rule)
end
hl.layer_rule({
	name = "blur waybar",
	match = {
		namespace = "waybar",
	},
	blur = true,
	ignore_alpha = 0.2,
})

---@type keybinder
local wmux = require("wmux")
local kmap = wmux.keybinder
local wm = wmux.wm
local SHIFT = kmap.modifier.SHIFT
local CTRL = kmap.modifier.CTRL
local ALT = kmap.modifier.ALT
local SUPER = kmap.modifier.SUPER

local winmod = SUPER
local sysmod = SUPER + CTRL
kmap.bind("backspace", winmod, wm.move_to_space(11))
kmap.bind("backspace", winmod + SHIFT, wm.move_win_to_space(11))
hl.bind("SUPER + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind("SUPER + mouse:273", hl.dsp.window.resize(), { mouse = true })
hl.bind("SUPER + mouse:272", hl.dsp.window.fullscreen(), { click = true })
hl.bind("SUPER + mouse:273", hl.dsp.window.float(), { click = true })
hl.bind("SUPER + p", hl.dsp.window.pin())
hl.bind("XF86AudioRaiseVolume", function()
	require("volume").accelerate_raise()
end)
hl.bind("XF86AudioLowerVolume", function()
	require("volume").accelerate_lower()
end)
hl.bind("CTRL + SUPER + m", function()
	hl.exec_cmd("~/.config/hypr/scripts/volume.sh output mute")
end)
local sys_keymap = {
	s = SHELL.new("shutdown"),
	r = SHELL.new("reboot"),
	w = SHELL.new("sudo grub-reboot 2 && reboot"),
	d = function()
		hl.timer(function()
			hl.exec_cmd("ddcutil setvcp 62 75")
			hl.exec_cmd("openrgb -p off")
			hl.dispatch(hl.dsp.dpms({ action = "off" }))
		end, { timeout = 1000, type = "oneshot" })
	end,
	c = function()
		if hl.sunshine then
			hl.sunshine.wake_physical()
		end
		hl.dispatch(hl.dsp.dpms({ action = "on" }))
		hl.exec_cmd("ddcutil setvcp 62 100")
	end,
}
for key, cmd in pairs(sys_keymap) do
	kmap.bind(key, sysmod, cmd, nil, nil, { release = true })
end
local shortcuts = require("shortcuts")
shortcuts.bind_navigation(kmap, wm)
for _, key in ipairs({ "a", "c", "v", "x" }) do
	shortcuts.bind_primary(kmap, key, ALT)
end
shortcuts.bind_terminal_primary(kmap, "n", ALT)
local im_state = {
	kitty = false,
	wofi = false,
	QQ = true,
}
local restore_repeat_rate = 0
hl.on("window.open", function(win)
	local class = win.class or ""
	if im_state[class] then
		im.active()
	end
end)
hl.on("window.active", function(win)
	local class = win and win.class or ""
	if class:match("^steam_app") then
		if restore_repeat_rate == 0 then
			restore_repeat_rate = hl.get_config("input.repeat_rate")
			hl.config({ input = { repeat_rate = 0 } })
		else
			return
		end
	else
		if restore_repeat_rate == 0 then
			return
		else
			hl.config({ input = { repeat_rate = restore_repeat_rate } })
			restore_repeat_rate = 0
		end
	end
end)
hl.on(
	"workspace.active",
	util.debounce(function(space)
		local id = space and space.id
		if id then
			hl.exec_cmd("hyprctl hyprpaper wallpaper ,~/wallpaper/wallpaper" .. tostring(id) .. ".JPG")
		end
	end, 200, true)
)
require("window_focus_guard")
-- example: foot --app-id=window-bg -o colors.alpha=0.0 [path-to-script]
-- example: kitty --class=window-bg -o background_opacity=0.0 [path-to-script]
-- example: xterm -class window-bg [path-to-script]
-- any program will work, use `hyprctl clients` to discover your window's class/title

-- class is an EXACT match and NOT a regex! Use `hyprctl clients` to find it.
-- You may match on `class` and/or `title`. pos_*/size_* are percentages.
if hl.plugin.hyprwinwrap then
	hl.plugin.hyprwinwrap.window({
		class = "window-bg",
		title = "window-bg",
		layer = 0,
		pos_x = 0,
		pos_y = 0,
		size_x = 100,
		size_y = 100,
	})
	-- Second bg window sitting in the centre on top of the first,
	-- useful for showing a visualizer only on a portion of the screen.
	hl.plugin.hyprwinwrap.window({
		class = "window-bg2",
		title = "window-bg2",
		layer = 1,
		pos_x = 25,
		pos_y = 25,
		size_x = 50,
		size_y = 50,
	})
	hl.bind("SUPER + B", function()
		hl.plugin.hyprwinwrap.focus("window-bg")
	end)
end
