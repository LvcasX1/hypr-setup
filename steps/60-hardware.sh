#!/usr/bin/env bash
# MacBookPro14,x fixes: suspend, NVMe resume, keyboard backlight, wifi, lid.
#
# Gated on the model, and asked for besides — none of it is meaningful on
# other hardware and some of it (the NVMe quirk) is specific enough to be
# worth not applying blind.
head1 "hardware"

MODEL="$(cat /sys/class/dmi/id/product_name 2>/dev/null || echo unknown)"
SCRIPT="$REPO_ROOT/scripts/macbook-suspend-fix.sh"

case "$MODEL" in
    MacBookPro14,*)
        if [ ! -x "$SCRIPT" ]; then
            warn "$SCRIPT missing"
        else
            ok "detected $MODEL"
            if confirm "apply the MacBook suspend/power fixes?"; then
                need_sudo "hardware fixes"
                run sudo "$SCRIPT" || err "hardware fixes failed"
            else
                warn "skipped — run scripts/macbook-suspend-fix.sh later"
            fi
        fi
        ;;
    *)
        have "not a MacBookPro14 ($MODEL) — skipping"
        ;;
esac
