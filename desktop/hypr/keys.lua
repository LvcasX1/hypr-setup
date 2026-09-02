-- MacBook function row. Required from hyprland.lua so solitude.lua stays a
-- verbatim copy of the repo's.
--
-- The driver already does the right thing: applespi's fnmode defaults to 1
-- ("fkeyslast"), so F1-F12 emit the media/brightness keys and Fn+F1..F12 give
-- real function keys. Nothing was bound to those keysyms, which is the only
-- reason the row appeared dead. To flip it — plain F-keys first, media behind
-- Fn — write fnmode=2:
--     echo 'options applespi fnmode=2' | sudo tee /etc/modprobe.d/applespi.conf
--
-- Flags: `locked` = keeps working while the screen is locked (old `l`),
-- `repeating` = repeats while held (old `e`).
--
-- Brightness goes through osd.sh, which sets the value and then pushes it to
-- the bar's HUD. Volume does not need that: the shell watches PipeWire itself.

local lockedRepeat = { locked = true, repeating = true }
local locked       = { locked = true }

-- ----------------------------------------------------------------- F1 / F2
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("~/.config/hypr/osd.sh brightness-down"), lockedRepeat)
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("~/.config/hypr/osd.sh brightness-up"),   lockedRepeat)

-- ----------------------------------------------------------------- F3
-- The shell's own launcher (see bar.qml) — not wofi, which was only ever a
-- stopgap. Escape or a click outside closes it.
hl.bind("SUPER + Space", hl.dsp.exec_cmd("quickshell ipc call launcher toggle"))

-- F3 (Mission Control on macOS) is left unbound. It emits XF86LaunchA, so if you
-- want something there:
--   hl.bind("XF86LaunchA", hl.dsp.exec_cmd("<command>"), { locked = true })

-- ----------------------------------------------------------------- F5 / F6
-- Keyboard backlight. This LED is a flat 0-255 with no perceptual curve, so
-- fixed steps of 16 give the 16 levels macOS exposes. `-c leds` is required:
-- without it brightnessctl would target the display instead.
hl.bind("XF86KbdBrightnessDown", hl.dsp.exec_cmd("~/.config/hypr/osd.sh kbd-down"), lockedRepeat)
hl.bind("XF86KbdBrightnessUp",   hl.dsp.exec_cmd("~/.config/hypr/osd.sh kbd-up"),   lockedRepeat)

-- Some layouts send a single toggle key instead of a pair. brightnessctl has no
-- toggle of its own, so this reads the level and flips it.
hl.bind("XF86KbdLightOnOff", hl.dsp.exec_cmd(
    '[ "$(brightnessctl -d spi::kbd_backlight -c leds g)" -gt 0 ]' ..
    ' && brightnessctl -d spi::kbd_backlight -c leds set 0' ..
    ' || brightnessctl -d spi::kbd_backlight -c leds set 128'), locked)

-- ----------------------------------------------------------------- F7 / F8 / F9
-- Needs playerctl:  sudo pacman -S playerctl
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"),   locked)
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), locked)
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"),       locked)

-- ----------------------------------------------------------------- F10 / F11 / F12
-- -l 1 caps the raise at 100%, otherwise wpctl will happily overdrive the sink.
hl.bind("XF86AudioMute",        hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),      locked)
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),       lockedRepeat)
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"),  lockedRepeat)
hl.bind("XF86AudioMicMute",     hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),    locked)
