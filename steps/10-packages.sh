#!/usr/bin/env bash
# Installs everything from packages/*.txt, and bootstraps yay if it is absent.
head1 "packages"

read_list() { grep -vE '^\s*#|^\s*$' "$1" 2>/dev/null || true; }

mapfile -t want < <(read_list "$REPO_ROOT/packages/pacman.txt")
missing=()
for p in "${want[@]}"; do
    pacman -Qq "$p" >/dev/null 2>&1 || missing+=("$p")
done

if [ ${#missing[@]} -eq 0 ]; then
    have "${#want[@]} pacman packages already present"
else
    ok "installing ${#missing[@]} of ${#want[@]}: ${missing[*]}"
    need_sudo "pacman -S"
    run sudo pacman -S --needed --noconfirm "${missing[@]}" || err "pacman failed"
fi

# ------------------------------------------------------------------------ yay
# Built from source once, since an AUR helper cannot come from the AUR.
if ! have_cmd yay; then
    if confirm "build yay from the AUR? (needed for $(read_list "$REPO_ROOT/packages/aur.txt" | wc -l) AUR packages)"; then
        tmp="$(mktemp -d)"
        if run git clone -q https://aur.archlinux.org/yay-bin.git "$tmp/yay-bin" \
           && run bash -c "cd '$tmp/yay-bin' && makepkg -si --noconfirm"; then
            ok "yay built"
        else
            err "yay build failed — AUR packages skipped"
        fi
        rm -rf "$tmp"
    else
        warn "yay declined — AUR packages skipped"
    fi
else
    have "yay"
fi

# ------------------------------------------------------------------------ AUR
if have_cmd yay; then
    mapfile -t aur < <(read_list "$REPO_ROOT/packages/aur.txt")
    aur_missing=()
    for p in "${aur[@]}"; do
        pacman -Qq "$p" >/dev/null 2>&1 || aur_missing+=("$p")
    done
    if [ ${#aur_missing[@]} -eq 0 ]; then
        have "${#aur[@]} AUR packages already present"
    else
        ok "installing from AUR: ${aur_missing[*]}"
        run yay -S --needed --noconfirm "${aur_missing[@]}" || err "yay failed"
    fi
fi
