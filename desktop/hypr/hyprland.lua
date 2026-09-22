-- Entry point, rewritten from the repo on every install.sh run — edits here do
-- not survive one. Anything machine-local belongs in monitors.lua, which the
-- installer only seeds. Everything required below is a symlink into the repo.
--
-- Lua, not .conf: Hyprland 0.56 deprecated the old format and 0.57 removes it.
-- Hyprland seeds a starter hyprland.conf beside this file on a machine it has
-- run on before, so install.sh moves that one into the backup tree rather than
-- leave two entry points here to disagree.
require("solitude")

-- Per-monitor overrides the Display panel writes. Must come after the line
-- above: the more specific output selector wins.
require("monitors")

-- MacBook function row.
require("keys")

-- Touchpad, from Omarchy's input.lua.
require("input")
