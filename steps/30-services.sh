#!/usr/bin/env bash
# Enables the units the desktop needs. Nothing here is started, only enabled:
# sddm in particular would take over the VT you are installing from.
head1 "services"

SYSTEM_UNITS=(
    NetworkManager.service       # iwd below is its wifi backend
    iwd.service
    bluetooth.service
    power-profiles-daemon.service
    fstrim.timer
    tailscaled.service           # the bar's Tailscale module talks to this
    sddm.service                 # display manager — starts on next boot
)

USER_UNITS=(
    hypridle.service             # idle -> lock; config in desktop/hypr
)

# librepods only exists once 16-librepods has built it; skip quietly otherwise.
[ -x "$HOME/.local/bin/librepods" ] && USER_UNITS+=(librepods.service)

# Taildrop receiver. The unit is ConditionPathExists on the CLI, so it costs
# nothing on a machine where the tailscale package was skipped.
have_cmd tailscale && USER_UNITS+=(tailscale-receive.service)

if ! have_cmd systemctl; then
    warn "no systemd — skipping"
else
    pending=()
    for u in "${SYSTEM_UNITS[@]}"; do
        case "$(systemctl is-enabled "$u" 2>/dev/null)" in
            enabled|enabled-runtime|static|indirect) have "$u" ;;
            *) pending+=("$u") ;;
        esac
    done

    if [ ${#pending[@]} -gt 0 ]; then
        need_sudo "systemctl enable"
        for u in "${pending[@]}"; do
            if run sudo systemctl enable "$u" >/dev/null 2>&1; then ok "$u"; else err "$u"; fi
        done
    fi

    # A unit 20-link just symlinked in is invisible until this runs.
    run systemctl --user daemon-reload 2>/dev/null

    for u in "${USER_UNITS[@]}"; do
        case "$(systemctl --user is-enabled "$u" 2>/dev/null)" in
            enabled|enabled-runtime|static|indirect) have "$u (user)" ;;
            *)
                if run systemctl --user enable "$u" >/dev/null 2>&1; then ok "$u (user)"
                else warn "$u (user) — not available yet"; fi
                ;;
        esac
    done
fi
