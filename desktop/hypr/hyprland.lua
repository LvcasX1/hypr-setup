-- Entry point. Seeded once by install.sh and then yours: this is the one hypr
-- file the installer will not overwrite on a re-run, so machine-local lines
-- belong here. Everything it requires is a symlink into the repo.
--
-- Lua, not .conf: Hyprland 0.56 deprecated the old format and 0.57 removes it.
-- A hyprland.lua here wins over a hyprland.conf beside it, with no flag to set.
require("solitude")

-- Per-monitor overrides the Display panel writes. Must come after the line
-- above: the more specific output selector wins.
require("monitors")

-- MacBook function row.
require("keys")

-- Touchpad, from Omarchy's input.lua.
require("input")
