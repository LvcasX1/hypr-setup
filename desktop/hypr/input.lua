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
-- away AltGr, which the accents below depend on. If you do want Compose back,
-- add compose:menu — not compose:ralt, which would cost you the accents.
--
-- caps:escape is a keymap-level remap, so it holds in every application without
-- a keybind in the loop. Verified with:
--   xkbcli compile-keymap --layout us --options caps:escape | grep -A3 "key <CAPS>"
--   ->  key <CAPS> { type= "ONE_LEVEL", symbols[1]= [ Escape ] };
--
-- Spanish accents, close to macOS: kb_variant = "altgr-intl" hangs them off the
-- third level of the same us layout, reached with Right Alt — the right Option
-- key on this keyboard.
--
--   rOption + a e i o u   ->  a e i o u acute     (Shift for the capitals)
--   rOption + n           ->  n tilde             (Shift for the capital)
--   rOption + /           ->  inverted question mark
--   rOption + Shift + 1   ->  inverted exclamation mark
--   rOption + Shift + '   ->  dead diaeresis, so a following u gives u umlaut
--
-- One press each, where macOS wants a dead-key pair (Option+e then e). The
-- exception is the diaeresis: level 3 of the u key is already u-acute, so there
-- is no direct u-umlaut and that one stays a two-key sequence. Reproducing
-- macOS exactly would take a custom symbols file shipped in this repo; the
-- stock variant is used instead, so it survives xkeyboard-config updates.
--
-- Only the RIGHT Option key changes meaning. altgr-intl compiles <RALT> to
-- ISO_Level3_Shift and leaves <LALT> as Alt_L in Mod1, which is what keeps
-- ALT + Tab and SUPER + ALT + S (solitude.lua) working. Verified with:
--   xkbcli compile-keymap --layout us --variant altgr-intl | grep -A3 "key <RALT>"
--   ->  key <RALT> { type= "ONE_LEVEL", symbols[1]= [ ISO_Level3_Shift ] };
--
-- kb_layout is spelled out rather than left to its default, because a variant
-- with no layout beside it is a silent no-op.
hl.config({
    input = {
        repeat_rate  = 40,
        repeat_delay = 250,
        kb_layout    = "us",
        kb_variant   = "altgr-intl",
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
