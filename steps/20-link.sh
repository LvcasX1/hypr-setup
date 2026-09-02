#!/usr/bin/env bash
# Deploys everything in manifest.conf into $HOME / $XDG_CONFIG_HOME.
head1 "configs"

MANIFEST="$REPO_ROOT/manifest.conf"
[ -f "$MANIFEST" ] || die "manifest not found: $MANIFEST"

target_for() {
    case "$1" in
        home/*)              printf '%s/%s' "$HOME" "${1#home/}" ;;
        config/*)            printf '%s/%s' "$XDG_CONFIG_HOME" "${1#config/}" ;;
        desktop/hypr/*)      printf '%s/hypr/%s' "$XDG_CONFIG_HOME" "${1#desktop/hypr/}" ;;
        desktop/quickshell/*) printf '%s/quickshell/%s' "$XDG_CONFIG_HOME" "${1#desktop/quickshell/}" ;;
        desktop/alacritty/*) printf '%s/alacritty/%s' "$XDG_CONFIG_HOME" "${1#desktop/alacritty/}" ;;
        desktop/dunst/*)     printf '%s/dunst/%s' "$XDG_CONFIG_HOME" "${1#desktop/dunst/}" ;;
        *)                   return 1 ;;
    esac
}

# render <src> <dest> — copy with @HOME@ substituted.
render() {
    local src="$REPO_ROOT/$1" dest="$2" pretty="${2/#$HOME/\~}"
    run mkdir -p "$(dirname "$dest")"
    if [ "$DRY_RUN" -eq 1 ]; then
        printf '  %sdry%s    render %s\n' "$C_DIM" "$C_RESET" "$pretty"; return 0
    fi
    if [ -e "$dest" ] && [ ! -L "$dest" ] && sed "s|@HOME@|$HOME|g" "$src" | cmp -s - "$dest"; then
        have "$pretty"; return 0
    fi
    [ -L "$dest" ] && rm -f "$dest"   # was a link in a previous layout
    if sed "s|@HOME@|$HOME|g" "$src" > "$dest"; then ok "$pretty (rendered)"; else err "$pretty"; fi
}

while read -r path mode _; do
    [ -z "$path" ] && continue
    dest="$(target_for "$path")" || { warn "$path: unknown prefix"; continue; }
    case "${mode:-link}" in
        link)   link "$path" "$dest" ;;
        render) render "$path" "$dest" ;;
        once)
            if [ -e "$dest" ]; then
                have "${dest/#$HOME/\~} (kept — yours)"
            else
                render "$path" "$dest"
            fi
            ;;
        *) warn "$path: unknown mode '$mode'" ;;
    esac
done < <(grep -vE '^\s*#|^\s*$' "$MANIFEST")

# monitors.lua is written by the bar's Display panel and required by
# hyprland.lua, so it has to exist before Hyprland first reads the config.
mon="$XDG_CONFIG_HOME/hypr/monitors.lua"
if [ ! -e "$mon" ]; then
    run mkdir -p "$(dirname "$mon")"
    if [ "$DRY_RUN" -eq 0 ]; then
        printf 'hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })\n' > "$mon"
    fi
    ok "${mon/#$HOME/\~} (seeded — the Display panel rewrites it)"
else
    have "${mon/#$HOME/\~}"
fi

# backgrounds/ is a directory of images the wallpaper configs point into.
link backgrounds "$XDG_CONFIG_HOME/hypr/backgrounds"
