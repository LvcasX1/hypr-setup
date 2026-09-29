#!/usr/bin/env bash
# MacBookPro14,x fixes: the libinput keyboard override, then suspend, NVMe
# resume, keyboard backlight, wifi, lid, then the internal microphone. On the
# Yoga Slim 7 (82AB), the software-volume rule that lets the keys reach the
# bass speakers.
#
# The suspend set is gated on the model, and asked for besides — none of it is
# meaningful on other hardware and some of it (the NVMe quirk) is specific
# enough to be worth not applying blind. The audio fix is gated and asked for
# the same way, and for a stronger reason: it builds a kernel module.
#
# scripts/macbook-bluetooth-fix.sh is deliberately NOT run here. It recovers a
# controller that failed its HCI setup, which is a fault to be repaired when it
# happens, not a state to assert at install time.
#
# The libinput override is gated on the device rather than the model, and is not
# asked for: it is one additive file that can only ever match an Apple SPI
# keyboard, and without it disable_while_typing in input.lua is inert. See the
# file itself for why the stock Apple quirks do not cover this keyboard.
head1 "hardware"

MODEL="$(cat /sys/class/dmi/id/product_name 2>/dev/null || echo unknown)"
SCRIPT="$REPO_ROOT/scripts/macbook-suspend-fix.sh"
AUDIO_SCRIPT="$REPO_ROOT/scripts/macbook-audio-fix.sh"
YOGA_MIXER="config/wireplumber/wireplumber.conf.d/51-yoga-soft-mixer.conf"
SND_SRC="$HOME/snd_hda_macbookpro"
SND_REPO_URL="https://github.com/davidjo/snd_hda_macbookpro.git"
QUIRKS_SRC="$REPO_ROOT/etc/libinput/local-overrides.quirks"
QUIRKS_DEST="/etc/libinput/local-overrides.quirks"

# ---------------------------------------------------------- libinput: dwt
# libinput loads quirks when it adds a device, so this lands on the next login
# rather than immediately.
if ! grep -q "Apple SPI Keyboard" /proc/bus/input/devices 2>/dev/null; then
    have "no Apple SPI keyboard — libinput override not needed"
elif [ ! -f "$QUIRKS_SRC" ]; then
    warn "$QUIRKS_SRC missing"
elif cmp -s "$QUIRKS_SRC" "$QUIRKS_DEST" 2>/dev/null; then
    have "$QUIRKS_DEST"
else
    need_sudo "install the libinput override"
    if run sudo install -Dm644 "$QUIRKS_SRC" "$QUIRKS_DEST"; then
        ok "$QUIRKS_DEST (dwt pairs on the next login)"
    else
        err "$QUIRKS_DEST"
    fi
fi
echo

# ------------------------------------------------------- nouveau: atomic
# Gated on the driver rather than the model, like the override above: any
# machine where nouveau drives a display needs it, and it is inert elsewhere.
# The kms hook puts nouveau in the initramfs and modconf copies modprobe.d in
# with it, so the image has to be rebuilt for the option to reach boot.
NOUVEAU_SRC="$REPO_ROOT/etc/modprobe.d/nouveau-atomic.conf"
NOUVEAU_DEST="/etc/modprobe.d/nouveau-atomic.conf"
if [ ! -d /sys/module/nouveau ]; then
    have "nouveau not loaded — atomic option not needed"
elif cmp -s "$NOUVEAU_SRC" "$NOUVEAU_DEST" 2>/dev/null; then
    have "$NOUVEAU_DEST"
else
    need_sudo "enable nouveau atomic modesetting"
    if run sudo install -Dm644 "$NOUVEAU_SRC" "$NOUVEAU_DEST" &&
       run sudo mkinitcpio -P; then
        ok "$NOUVEAU_DEST (external monitors on the NVIDIA card, after a reboot)"
    else
        err "$NOUVEAU_DEST"
    fi
fi
echo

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
        echo

        # ------------------------------------------------ internal microphone
        # Mainline's cs8409 knows only Dell platforms, so on a MacBook the
        # internal mike is dead until the patched driver is built. The script
        # goes through dkms precisely so a kernel upgrade cannot silently undo
        # it, which is how this broke in the first place.
        if [ ! -x "$AUDIO_SCRIPT" ]; then
            warn "$AUDIO_SCRIPT missing — internal mike fix skipped"
        elif dkms status 2>/dev/null | grep -q snd_hda_macbookpro; then
            have "patched cs8409 driver (dkms)"
        else
            # The driver source is cloned here rather than in 15-checkouts: no
            # config depends on it, and a MacBook kernel driver is worth not
            # fetching on other hardware.
            if [ -d "$SND_SRC/.git" ]; then
                have "snd_hda_macbookpro"
            elif run git clone --depth 1 -q "$SND_REPO_URL" "$SND_SRC"; then
                ok "snd_hda_macbookpro"
            else
                err "snd_hda_macbookpro ($SND_REPO_URL)"
            fi

            if [ ! -d "$SND_SRC/.git" ]; then
                warn "no driver checkout — internal mike fix skipped"
            elif confirm "build the patched cs8409 driver for the internal mike?"; then
                need_sudo "the cs8409 driver"
                if run sudo "$AUDIO_SCRIPT"; then
                    ok "cs8409 driver installed — reboot to load it"
                else
                    err "cs8409 driver failed"
                fi
            else
                warn "skipped — run scripts/macbook-audio-fix.sh later"
            fi
        fi
        ;;
    82AB)
        # ------------------------------------------------ speaker volume
        # Not in manifest.conf: the rule is meaningless off this codec, and a
        # file linked everywhere is a file someone has to reason about
        # everywhere. The file itself says why the amps need it.
        ok "detected Yoga Slim 7 ($MODEL)"
        link "$YOGA_MIXER" "$XDG_CONFIG_HOME/${YOGA_MIXER#config/}"
        # Soft-mixer leaves the codec alone, so its controls have to sit at
        # full for PipeWire's level to be the only one. alsa-restore keeps them.
        if run amixer -q -c sofhdadsp set Master 100% unmute &&
           run amixer -q -c sofhdadsp set 'Bass Speaker' 100% unmute; then
            ok "speaker amps at full — restart wireplumber to pick up the rule"
        else
            err "could not set the speaker amps (amixer -c sofhdadsp)"
        fi
        ;;
    *)
        have "no hardware fixes for $MODEL — skipping"
        ;;
esac
