-- Pull in the wezterm API
local wezterm = require("wezterm")

-- This will hold the configuration
local config = wezterm.config_builder()

-- Here you have to apply your config choices
config.color_scheme = "Tokyo Night"
config.enable_scroll_bar = false
config.font = wezterm.font({
	family = "Hack Nerd Font Mono",
})
config.font_size = 14.0
config.window_background_opacity = 0.86
config.macos_window_background_blur = 50

-- Tokyo Night palette
local tn = {
	bg = "#1a1b26",
	bg_dark = "#16161e",
	bg_highlight = "#292e42",
	border = "#3b4261",
	fg = "#c0caf5",
	fg_dark = "#a9b1d6",
	comment = "#565f89",
	blue = "#7aa2f7",
	cyan = "#7dcfff",
	magenta = "#bb9af7",
	green = "#9ece6a",
	yellow = "#e0af68",
	red = "#f7768e",
}

config.colors = {
	background = tn.bg,
	tab_bar = {
		background = tn.bg_dark,
		active_tab = {
			bg_color = tn.blue,
			fg_color = tn.bg,
			intensity = "Bold",
		},
		inactive_tab = {
			bg_color = tn.bg_highlight,
			fg_color = tn.fg_dark,
		},
		inactive_tab_hover = {
			bg_color = tn.border,
			fg_color = tn.fg,
			italic = true,
		},
		new_tab = {
			bg_color = tn.bg_dark,
			fg_color = tn.blue,
		},
		new_tab_hover = {
			bg_color = tn.bg_highlight,
			fg_color = tn.cyan,
		},
	},
}

config.use_fancy_tab_bar = false
config.enable_tab_bar = true
config.hide_tab_bar_if_only_one_tab = false
config.show_new_tab_button_in_tab_bar = true
config.tab_bar_at_bottom = true
config.tab_max_width = 32
config.inactive_pane_hsb = {
	saturation = 0.9,
	brightness = 0.7,
}
config.window_decorations = "RESIZE"
config.max_fps = 120

-- keys config
config.keys = {
	{
		key = "d",
		mods = "CMD",
		action = wezterm.action.SplitHorizontal({ domain = "CurrentPaneDomain" }),
	},
	{
		key = "Enter",
		mods = "SHIFT",
		action = wezterm.action({ SendString = "\x1b\r" }),
	},
	{
		key = "d",
		mods = "CMD|SHIFT",
		action = wezterm.action.SplitVertical({ domain = "CurrentPaneDomain" }),
	},
	{
		key = "e",
		mods = "CMD|ALT",
		action = wezterm.action({ ActivatePaneDirection = "Prev" }),
	},
	{
		key = "r",
		mods = "CMD|ALT",
		action = wezterm.action({ ActivatePaneDirection = "Next" }),
	},
	{
		key = "k",
		mods = "CMD",
		action = wezterm.action({ ClearScrollback = "ScrollbackAndViewport" }),
	},
	{
		mods = "CMD",
		key = "h",
		action = wezterm.action.SendKey({ mods = "ALT", key = "b" }),
	},
	{
		mods = "CMD",
		key = "l",
		action = wezterm.action.SendKey({ mods = "ALT", key = "f" }),
	},
	{
		mods = "CMD",
		key = "y",
		action = wezterm.action.SendKey({ mods = "CTRL", key = "a" }),
	},
	{
		mods = "CMD",
		key = "o",
		action = wezterm.action.SendKey({ mods = "CTRL", key = "e" }),
	},
	{
		mods = "CMD",
		key = "Backspace",
		action = wezterm.action.SendKey({ mods = "CTRL", key = "u" }),
	},
	-- Workspaces (tmux-session equivalents)
	{
		key = "s",
		mods = "CMD",
		action = wezterm.action.ShowLauncherArgs({ flags = "FUZZY|WORKSPACES" }),
	},
	{
		key = "[",
		mods = "CMD|ALT",
		action = wezterm.action.SwitchWorkspaceRelative(-1),
	},
	{
		key = "]",
		mods = "CMD|ALT",
		action = wezterm.action.SwitchWorkspaceRelative(1),
	},
	{
		key = "n",
		mods = "CMD|SHIFT",
		action = wezterm.action.PromptInputLine({
			description = wezterm.format({
				{ Attribute = { Intensity = "Bold" } },
				{ Foreground = { AnsiColor = "Fuchsia" } },
				{ Text = "Enter name for new workspace" },
			}),
			action = wezterm.action_callback(function(window, pane, line)
				if line and line ~= "" then
					window:perform_action(wezterm.action.SwitchToWorkspace({ name = line }), pane)
				end
			end),
		}),
	},
}

-- tab title: "  1: title [Z] "
wezterm.on("format-tab-title", function(tab, tabs, panes, conf, hover, max_width)
	local title = tab.active_pane.title
	if tab.tab_title and #tab.tab_title > 0 then
		title = tab.tab_title
	end
	local idx = tab.tab_index + 1
	local zoom = tab.active_pane.is_zoomed and " [Z]" or ""
	local text = string.format("  %d: %s%s  ", idx, title, zoom)
	if #text > max_width then
		text = wezterm.truncate_right(text, max_width - 1) .. "…"
	end
	return { { Text = text } }
end)

-- status bar
wezterm.on("update-right-status", function(window, pane)
	local date = wezterm.strftime("%a %b %-d %H:%M ")

	window:set_right_status(wezterm.format({
		{ Foreground = { Color = tn.magenta } },
		{ Attribute = { Intensity = "Bold" } },
		{ Text = " [" .. window:active_workspace() .. "] " },
		{ Attribute = { Intensity = "Normal" } },
		{ Foreground = { Color = tn.fg_dark } },
		{ Text = date },
	}))
end)

return config
