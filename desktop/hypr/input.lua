-- Touchpad, matching Omarchy's default/hypr/input.lua.
--
-- Worth knowing what is NOT here: Omarchy never sets disable_while_typing or
-- tap-to-click. Both are already true by default in Hyprland, on Omarchy and
-- here alike — so neither is what made the difference. Its touchpad block
-- differs from a bare Hyprland in exactly two values, and those are the two
-- below.
--
-- clickfinger_behavior replaces libinput's software button areas — the bottom
-- strip of the pad reserved for left/right click — with finger-count clicking:
-- one finger left, two right, three middle. On a pad this size those bottom
-- zones sit right where a palm lands while typing.
--
-- scroll_factor damps two-finger scroll to 40%, so a stray brush nudges the
-- page instead of throwing it.
--
-- Keyboard, from the same Omarchy file — a much snappier repeat than
-- Hyprland's 25/600 default.
--
-- kb_options diverges from Omarchy on one item, deliberately. Its set is
-- "compose:caps,shift:both_capslock_cancel", and compose:caps claims Caps Lock
-- as the Compose key — the same key you want as Escape. Escape wins, so compose
-- is dropped rather than silently moved: putting Compose on Right Alt would take
-- away AltGr, which you likely want for accented characters. If you do want
-- Compose back, add compose:menu or compose:ralt to the list below.
--
-- caps:escape is a keymap-level remap, so it holds in every application without
-- a keybind in the loop. Verified with:
--   xkbcli compile-keymap --layout us --options caps:escape | grep -A3 "key <CAPS>"
--   ->  key <CAPS> { type= "ONE_LEVEL", symbols[1]= [ Escape ] };
hl.config({
    input = {
        repeat_rate  = 40,
        repeat_delay = 250,
        kb_options   = "caps:escape,shift:both_capslock_cancel",

        touchpad = {
            -- Explicit even though true is already the default, because this is
            -- the setting people reach for and it is worth showing it is not the
            -- problem: dwt cannot engage until libinput has an INTERNAL keyboard
            -- to pair with, which is what /etc/libinput/local-overrides.quirks
            -- fixes on this machine. See ~/apple-spi-keyboard.quirks.
            disable_while_typing = true,
            natural_scroll       = false,
            clickfinger_behavior = true,
            scroll_factor        = 0.4,
        },
    },
})

-- 0.4 makes terminals crawl, so Omarchy gives them the factor back.
hl.window_rule({
    name            = "terminal-scroll",
    match           = { class = "^(Alacritty|kitty|foot)$" },
    scroll_touchpad = 1.5,
})

hl.window_rule({
    name            = "ghostty-scroll",
    match           = { class = "^(com.mitchellh.ghostty)$" },
    scroll_touchpad = 0.2,
})
