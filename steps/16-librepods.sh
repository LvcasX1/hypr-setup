#!/usr/bin/env bash
# The AirPods daemon behind the bar's AirPods module.
#
# BlueZ exposes no battery for AirPods, so per-pod level, the listening modes,
# Conversation Awareness, One-Bud ANC and ear detection can only come from a
# daemon speaking Apple's AAP protocol. librepods does — but neither upstream
# nor the AUR package publishes any of it to a reader: no status file, no
# `status` verb, and none of the `ca:`, `onebud:`, `adaptive:` or `ear:` verbs
# the panel sends. The fork in thisisgm/omarchy-pods adds exactly those, so it
# is built here rather than installed from a package.
#
# Built from a checkout, like deja in 15-checkouts, so the binary and the
# source cannot drift.
head1 "librepods"

PODS_REPO="https://github.com/thisisgm/omarchy-pods.git"
PODS_REF="v1.3.6"
PODS_SRC="$HOME/.local/src/omarchy-pods"
PODS_BIN="$HOME/.local/bin/librepods"

# Ninja where it is installed, make where it is not: the daemon builds the same
# either way, and a missing generator is not a reason to leave the bar's AirPods
# module without a daemon.
if have_cmd ninja; then
    PODS_GEN="Ninja"
else
    PODS_GEN="Unix Makefiles"
fi

if ! have_cmd cmake || { ! have_cmd ninja && ! have_cmd make; }; then
    warn "cmake, and ninja or make, missing — librepods skipped"
elif ! have_cmd git; then
    warn "git missing — librepods skipped"
else
    # The AUR package puts its own librepods on PATH ahead of nothing in
    # particular, and a pacman upgrade would silently swap the daemon for the
    # one that publishes no status file.
    if pacman -Qq librepods >/dev/null 2>&1; then
        warn "the AUR librepods package is installed and shadows this build — sudo pacman -Rns librepods"
    fi

    if [ -d "$PODS_SRC/.git" ]; then
        have "omarchy-pods checkout"
    else
        run mkdir -p "$(dirname "$PODS_SRC")"
        if run git clone -q --branch "$PODS_REF" --depth 1 "$PODS_REPO" "$PODS_SRC"; then
            ok "omarchy-pods $PODS_REF"
        else
            err "omarchy-pods clone failed"
        fi
    fi

    # A checkout already here may sit on an older tag, so the ref is asserted
    # every run rather than only at clone time.
    if [ -d "$PODS_SRC/.git" ] && [ "$DRY_RUN" -eq 0 ]; then
        at="$(git -C "$PODS_SRC" describe --tags --exact-match 2>/dev/null || echo "")"
        if [ "$at" != "$PODS_REF" ]; then
            if run git -C "$PODS_SRC" fetch -q --depth 1 origin "refs/tags/$PODS_REF:refs/tags/$PODS_REF" \
               && run git -C "$PODS_SRC" checkout -q "$PODS_REF"; then
                ok "omarchy-pods -> $PODS_REF"
                rm -rf "$PODS_SRC/daemon/build"   # a stale build tree would win
            else
                warn "could not move the checkout to $PODS_REF"
            fi
        fi
    fi

    if [ ! -d "$PODS_SRC/daemon" ]; then
        warn "no daemon/ in the checkout — nothing to build"
    elif [ -x "$PODS_BIN" ] && [ "$PODS_BIN" -nt "$PODS_SRC/daemon/main.cpp" ]; then
        have "librepods binary"
    else
        # A build tree remembers the generator it was made with and refuses to
        # be reconfigured with another, so installing ninja later means starting
        # over. Checked here rather than above so a run that builds nothing
        # leaves the tree it found alone.
        cache="$PODS_SRC/daemon/build/CMakeCache.txt"
        if [ -f "$cache" ] && ! grep -q "CMAKE_GENERATOR:INTERNAL=$PODS_GEN\$" "$cache"; then
            run rm -rf "$PODS_SRC/daemon/build"
            ok "build tree reset for $PODS_GEN"
        fi

        if run cmake -S "$PODS_SRC/daemon" -B "$PODS_SRC/daemon/build" -G "$PODS_GEN" -DBUILD_TESTING=OFF >/dev/null \
           && run cmake --build "$PODS_SRC/daemon/build" >/dev/null \
           && run cmake --install "$PODS_SRC/daemon/build" --prefix "$HOME/.local" >/dev/null; then
            # The install also drops a unit in ~/.local/share/systemd/user. The
            # one this repo links into ~/.config/systemd/user takes precedence,
            # which is the point: the unit is ours, the binary is theirs.
            ok "librepods -> ~/.local/bin (30-services enables the unit)"
            # A build links against what was installed at build time, and
            # removing the old AUR package with -Rns takes qt6-connectivity with
            # it. The daemon then exits 127, which systemd reports as a restart
            # loop and nothing reports as a missing library.
            if [ "$DRY_RUN" -eq 0 ] && ldd "$PODS_BIN" 2>/dev/null | grep -q "not found"; then
                warn "librepods is missing a shared library:"
                ldd "$PODS_BIN" 2>/dev/null | grep "not found" | sed 's/^/         /'
            fi
            run systemctl --user daemon-reload 2>/dev/null
            systemctl --user is-active librepods.service >/dev/null 2>&1 \
                && run systemctl --user restart librepods.service
        else
            err "librepods build failed (needs qt6-connectivity, qt6-declarative, libpulse)"
        fi
    fi
fi
