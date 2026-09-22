#!/usr/bin/env bash
# Paints Zen in the Solitude palette.
#
# Not a manifest entry: Firefox profile directories carry a random prefix
# (jy3xo4a5.Default (release)), so the target cannot be written down ahead of
# time — it has to be read out of the profile index at install time.
head1 "zen"

ZEN_DIR="$XDG_CONFIG_HOME/zen"

# The live profile, in the order Zen itself resolves it: the install's own
# Default line first, then a profile flagged Default=1, then the first one
# listed. Parsed rather than globbed because a profile directory that Zen has
# never opened has no prefs.js and is not the one to theme.
zen_profile() {
    local ini="$ZEN_DIR/installs.ini" prof="$ZEN_DIR/profiles.ini" path=""

    [ -f "$ini" ] && path="$(sed -n 's/^Default=//p' "$ini" | head -1)"

    if [ -z "$path" ] && [ -f "$prof" ]; then
        path="$(awk -F= '
            /^\[Profile/       { p=""; d=0 }
            /^Path=/           { p=substr($0,6) }
            /^Default=1[[:space:]]*$/ { d=1 }
            d && p             { print p; exit }
        ' "$prof")"
    fi
    [ -z "$path" ] && [ -f "$prof" ] && path="$(sed -n 's/^Path=//p' "$prof" | head -1)"

    [ -n "$path" ] && printf '%s/%s' "$ZEN_DIR" "$path"
}

if ! have_cmd zen-browser; then
    warn "zen not installed — skipping"
else
    # On a fresh machine Zen has been installed but never started, so there is
    # no profile to link into and the theme would sit in the repo doing
    # nothing until someone noticed. Starting it headless makes it do its
    # first-run setup and exit: --screenshot is what forces that exit, since
    # --headless on its own would sit there serving about:blank forever.
    if [ -z "$(zen_profile)" ]; then
        if [ "$DRY_RUN" -eq 1 ]; then
            printf '  %sdry%s    seed the zen profile (headless first run)\n' "$C_DIM" "$C_RESET"
        else
            timeout 60 zen-browser --headless --screenshot /dev/null about:blank >/dev/null 2>&1
            [ -n "$(zen_profile)" ] && ok "seeded a zen profile"
        fi
    fi

    PROFILE="$(zen_profile)"
    if [ -z "$PROFILE" ] || [ ! -d "$PROFILE" ]; then
        warn "no zen profile — start zen once, then: ./install.sh --only 45"
    else
        run mkdir -p "$PROFILE/chrome"
        link config/zen/userChrome.css "$PROFILE/chrome/userChrome.css"
        link config/zen/user.js        "$PROFILE/user.js"
        ok "${PROFILE/#$HOME/\~}"
        printf '  %s→%s     restart zen for the chrome to repaint\n' "$C_DIM" "$C_RESET"
    fi
fi
