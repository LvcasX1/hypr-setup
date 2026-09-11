#!/usr/bin/env bash
# Internal microphone fix for a MacBookPro14,1 running Arch.
#
#     sudo bash macbook-audio-fix.sh              # do it
#     sudo bash macbook-audio-fix.sh --dry-run    # check everything, change nothing
#     sudo bash macbook-audio-fix.sh --revert     # back to the stock driver
#
# Idempotent: safe to run repeatedly, and it refuses to run on other hardware.
#
# ---------------------------------------------------------------------------
# THE BUG
#
# Two bugs wearing one coat, which is what made this confusing.
#
# Reported symptom: plug headphones into the jack and audio plays fine, but the
# built-in microphone goes dead, and it stays dead until the headphones come out
# AND the browser is restarted.
#
# Actual symptom by the time it was measured: the microphone was dead in every
# state, headphones or not. Recording 8 seconds of loud speech produced a
# perfectly flat -79.4 dBFS, stddev 0.05 dB, 18 distinct sample values in
# -10..+8. Not an attenuated mic — a dead input path leaking a DC-biased dither.
#
# THE CAUSE
#
# 1. THE DRIVER WAS NOT INSTALLED.
#
#    The loaded snd-hda-codec-cs8409 was stock Arch, not the patched
#    snd_hda_macbookpro one. Proof: zero hits for `intmike`/`cs42l83` in the
#    .ko, 49 hits for mainline's `cs42l42`, and the only models it knows are
#    Dell codenames — bullseye, warlock, cyborg, odin. No MacBook anywhere.
#    Mainline never programs the CS8409's DMIC/ASP path on Apple hardware, so
#    the internal mic simply does not work.
#
#    Why it vanished: the patched module had been built for 7.1.9-arch1-2 and
#    installed over the IN-TREE path. The 2026-09-02 upgrade to 7.2.2-arch1-1
#    put pacman's own module back and orphaned the build. dkms was not even
#    installed, and there were no pacman hooks, so nothing rebuilt it. Silent
#    revert, no error, months of a working mic then nothing.
#
#    This is why the install below goes through dkms (AUTOINSTALL=yes) into
#    updates/dkms/ rather than over the in-tree module.
#
# 2. THE PATCHED DRIVER HAS ITS OWN BUG, and it is exactly the reported symptom.
#
#    In patch_cirrus/patch_cirrus_new84.h, cs_8409_pcm_capture_pre_prepare_hook
#    picked the capture path from JACK PRESENCE instead of from which ADC was
#    being captured:
#
#        if (spec->jack_present) {
#            if (spec->have_mike) { ...headset capture setup... }
#            // I think this is impossible - this would say we tried to capture
#            // using a headset without mike
#        } else
#            cs_8409_capture_setup(codec);      // internal mike
#
#    Plug 3-pole headphones (headphone only, no mic): jack_present=1 and
#    have_mike=0, so NEITHER branch runs and the internal mic is never
#    programmed. The author's comment calls that case impossible; it is the
#    common one — headphones on, laptop mic for a call. The cleanup hook had the
#    mirror flaw, leaving the path half-initialised, which is why the browser
#    needed a restart: nothing re-prepared the stream.
#
#    So the original report was real, and was this. Reinstalling the driver
#    alone would have reproduced it.
#
# Worth knowing: the jack pins expose no presence-detect capability, so ALSA
# builds *phantom* jacks and PipeWire reports every port "availability unknown"
# in synthetic Legacy groups. Plugging and unplugging produced BYTE-IDENTICAL
# state across codec pin-ctls, all 33 kcontrols, and every PipeWire port —
# nothing in the stack could see the jack at all. With the patched driver
# (built -DAPPLE_PINSENSE_FIXUP) `Headphone Jack` and `Mic Jack` become real
# jacks instead of Phantom, which is what lets WirePlumber re-route on plug.
#
# THE FIX
#
#   1. install dkms, so kernel upgrades rebuild the driver instead of
#      silently reverting it (this is the part that actually stays fixed)
#   2. patch the two capture hooks to select the path by ADC nid, not by
#      jack presence
#   3. build and install through dkms, into updates/dkms/
#
# cs_8409_capture_real()/cs_8409_capturestop_real() touch only input nodes, so
# routing the mic-less-headphone case through them cannot regress headphone
# output. See cs8409-capture-path.diff for the patch on its own.
#
# Requires linux-headers to stay installed, now and for every future rebuild.

set -euo pipefail

REPO="${SND_REPO:-}"
if [ -z "$REPO" ]; then
    _home="$(getent passwd "${SUDO_USER:-${USER:-root}}" 2>/dev/null | cut -d: -f6)"
    REPO="${_home:-$HOME}/snd_hda_macbookpro"
fi

HDR="$REPO/patch_cirrus/patch_cirrus_new84.h"
BAK="$HDR.orig-before-capture-fix"
MARK="the capture path must be chosen from the adc we are actually"
UNAME_R="$(uname -r)"
DRY=0
REVERT=0

for a in "$@"; do
    case "$a" in
        --dry-run) DRY=1 ;;
        --revert)  REVERT=1 ;;
        *) echo "unknown option: $a" >&2; exit 2 ;;
    esac
done

say()  { printf '\n\033[1;34m==>\033[0m %s\n' "$*"; }
ok()   { printf '    \033[1;32mok\033[0m   %s\n' "$*"; }
warn() { printf '    \033[1;33mwarn\033[0m %s\n' "$*"; }
die()  { printf '\n\033[1;31merror:\033[0m %s\n' "$*" >&2; exit 1; }
run()  { if [ "$DRY" = 1 ]; then printf '    \033[2m[dry-run] %s\033[0m\n' "$*"; else eval "$@"; fi; }

[ "$(id -u)" = 0 ] || die "run this with sudo"

# ------------------------------------------------------------ refuse other hw
say "Checking the machine"
MODEL="$(cat /sys/class/dmi/id/product_name 2>/dev/null || echo unknown)"
case "$MODEL" in
    MacBookPro14,*) ok "model: $MODEL" ;;
    *) die "this is for MacBookPro14,x, found '$MODEL' — refusing" ;;
esac
ok "kernel: $UNAME_R"

grep -q 'Cirrus Logic CS8409' /proc/asound/card0/codec#0 2>/dev/null \
    || die "CS8409 codec not found on card0"
ok "codec: Cirrus Logic CS8409"

[ -d "$REPO" ] || die "driver repo not found at $REPO (set SND_REPO= to override)"
[ -f "$HDR" ]  || die "driver source not found at $HDR"
ok "driver repo: $REPO"

[ -f "/usr/lib/modules/$UNAME_R/build/Makefile" ] \
    || die "kernel headers missing for $UNAME_R — pacman -S linux-headers"
ok "kernel headers present"

# ------------------------------------------------------------------- revert
if [ "$REVERT" = 1 ]; then
    say "Reverting to the stock driver"
    if command -v dkms >/dev/null && dkms status 2>/dev/null | grep -q snd_hda_macbookpro; then
        run "cd '$REPO' && bash dkms.sh -r"
        ok "dkms module removed (stock module restored)"
    else
        warn "no dkms module registered, nothing to remove"
    fi
    if [ -f "$BAK" ]; then
        run "cp -a '$BAK' '$HDR'"
        ok "restored original $(basename "$HDR")"
    else
        warn "no backup at $BAK, source left as-is"
    fi
    run "depmod -a '$UNAME_R'"
    say "Done — reboot to load the stock driver"
    exit 0
fi

# --------------------------------------------------------------------- dkms
say "Ensuring dkms is installed"
if command -v dkms >/dev/null; then
    ok "dkms already installed ($(dkms --version 2>/dev/null | head -1))"
else
    warn "dkms missing — installing"
    run "pacman -S --needed --noconfirm dkms"
fi

# Arch's dkms package ships the pacman hooks that rebuild modules for a new
# kernel. Without them a kernel upgrade silently reverts to the stock driver,
# which is exactly what happened on 2026-09-02.
if compgen -G "/usr/share/libalpm/hooks/*dkms*" >/dev/null; then
    ok "pacman dkms hooks present — upgrades will rebuild automatically"
else
    warn "pacman dkms hooks NOT found — upgrades may not rebuild the driver"
fi

# ---------------------------------------------------------------- the patch
say "Applying the capture-path fix"
if grep -qF "$MARK" "$HDR"; then
    ok "fix already applied, skipping"
else
    if [ ! -f "$BAK" ]; then
        run "cp -a '$HDR' '$BAK'"
        ok "backed up original to $(basename "$BAK")"
    else
        ok "backup already exists"
    fi

    if [ "$DRY" = 1 ]; then
        ok "would rewrite the two capture hooks in $(basename "$HDR")"
    else
        python3 - "$HDR" <<'PYEOF'
import sys
p = sys.argv[1]
s = open(p, newline='').read()

old1 = """\t\t\t// for the moment have junky test here
\t\t\tif (spec->jack_present) {
\t\t\t\tspec->block_unsol = 1;
\t\t\t\tif (spec->have_mike)
\t\t\t\t{
\t\t\t\t\t// so it seems if we have a headset mike we always enable the
\t\t\t\t\t// headphones even if just capturing
\t\t\t\t\tif (spec->headset_play_format_setup_needed)
\t\t\t\t\t{
\t\t\t\t\t\tcs_8409_headplay_setup(codec);
\t\t\t\t\t\tspec->headset_play_format_setup_needed = 0;
\t\t\t\t\t}
\t\t\t\t\tif (spec->headset_capture_format_setup_needed)
\t\t\t\t\t{
\t\t\t\t\t\tcs_8409_headcapture_setup(codec);
\t\t\t\t\t\tspec->headset_capture_format_setup_needed = 0;
\t\t\t\t\t}
\t\t\t\t}
\t\t\t\t// I think this is impossible - this would say we tried to capture
\t\t\t\t// using a headset without mike
\t\t\t\t// NOTE - still not fixed linein/lineout working - this may need
\t\t\t\t// changing here
\t\t\t}
\t\t\telse
\t\t\t\tcs_8409_capture_setup(codec);
"""

new1 = """\t\t\t// the capture path must be chosen from the adc we are actually
\t\t\t// capturing from, not from jack presence - plugging mic-less (3 pole)
\t\t\t// headphones sets jack_present with have_mike clear, which used to skip
\t\t\t// both branches and leave the internal mike unprogrammed ie silent
\t\t\tif (spec->jack_present && spec->have_mike)
\t\t\t{
\t\t\t\tspec->block_unsol = 1;
\t\t\t\t// so it seems if we have a headset mike we always enable the
\t\t\t\t// headphones even if just capturing
\t\t\t\tif (spec->headset_play_format_setup_needed)
\t\t\t\t{
\t\t\t\t\tcs_8409_headplay_setup(codec);
\t\t\t\t\tspec->headset_play_format_setup_needed = 0;
\t\t\t\t}
\t\t\t}

\t\t\tif (spec->jack_present && spec->have_mike && hinfo->nid == 0x1a)
\t\t\t{
\t\t\t\tif (spec->headset_capture_format_setup_needed)
\t\t\t\t{
\t\t\t\t\tcs_8409_headcapture_setup(codec);
\t\t\t\t\tspec->headset_capture_format_setup_needed = 0;
\t\t\t\t}
\t\t\t}
\t\t\telse
\t\t\t\tcs_8409_capture_setup(codec);
"""

old2 = """\t\t\tspec->block_unsol = 1;
\t\t\tif (spec->headset_capture_format_setup_needed == 0)
\t\t\t{
\t\t\t\tcs_8409_headcapture_cleanup(codec);
\t\t\t\tspec->headset_capture_format_setup_needed = 1;
\t\t\t}
\t\t\tif (!spec->playing)
"""

new2 = """\t\t\tspec->block_unsol = 1;
\t\t\t// only tear the headset capture path down if we actually set it up -
\t\t\t// with mic-less headphones we captured from the internal mike instead
\t\t\tif (spec->headset_capture_format_setup_needed == 0)
\t\t\t{
\t\t\t\tcs_8409_headcapture_cleanup(codec);
\t\t\t\tspec->headset_capture_format_setup_needed = 1;
\t\t\t}
\t\t\telse
\t\t\t\tcs_8409_capture_cleanup(codec);
\t\t\tif (!spec->playing)
"""

for name, o, n in (("pre-prepare hook", old1, new1), ("cleanup hook", old2, new2)):
    c = s.count(o)
    if c != 1:
        sys.exit(f"refusing to patch: {name} matched {c} times, expected 1")
    s = s.replace(o, n)

open(p, 'w', newline='').write(s)
print("    ok   rewrote both capture hooks")
PYEOF
    fi
fi

# ------------------------------------------------------------ build + install
say "Building and installing through dkms"

stale="/lib/modules/$UNAME_R/updates/codecs/cirrus/snd-hda-codec-cs8409.ko"
if [ -e "$stale" ]; then
    run "rm -f '$stale'"
    ok "removed stale non-dkms module"
fi

if command -v dkms >/dev/null && dkms status 2>/dev/null | grep -q snd_hda_macbookpro; then
    run "cd '$REPO' && bash dkms.sh -r || true"
    ok "removed previous dkms registration"
fi

if [ "$DRY" = 1 ]; then
    ok "would run: cd $REPO && ./install.cirrus.driver.sh -i"
else
    ( cd "$REPO" && ./install.cirrus.driver.sh -i )
fi

# ------------------------------------------------------------------- verify
say "Verifying"
if [ "$DRY" = 1 ]; then
    ok "dry run — nothing installed"
    echo
    echo "    Everything checks out. Re-run without --dry-run to apply."
    exit 0
fi

depmod -a "$UNAME_R"

# ask modprobe which file it would actually load — authoritative, and catches
# the stock in-tree module still shadowing the dkms one
built="$(modinfo -k "$UNAME_R" -n snd_hda_codec_cs8409 2>/dev/null || true)"
[ -n "$built" ] || die "modinfo cannot resolve snd_hda_codec_cs8409 for $UNAME_R"
ok "module that will load: $built"
case "$built" in
    */kernel/sound/*) die "the STOCK in-tree module still wins — dkms install did not take" ;;
esac

tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
case "$built" in
    *.zst) zstd -dcq "$built" > "$tmp/m.ko" ;;
    *)     cp "$built" "$tmp/m.ko" ;;
esac

vm="$(modinfo "$tmp/m.ko" 2>/dev/null | awk '/^vermagic:/{print $2}')"
if [ "$vm" = "$UNAME_R" ]; then ok "vermagic matches running kernel: $vm"
else warn "vermagic '$vm' != running kernel '$UNAME_R'"; fi

n_int="$(strings "$tmp/m.ko" | grep -ic intmike  || true)"
n_l83="$(strings "$tmp/m.ko" | grep -ic cs42l83 || true)"
if [ "$n_int" -gt 0 ] && [ "$n_l83" -gt 0 ]; then
    ok "patched driver confirmed (intmike x$n_int, cs42l83 x$n_l83)"
else
    die "installed module looks like the STOCK driver (intmike=$n_int cs42l83=$n_l83)"
fi

say "Done"
cat <<EOF

    Installed for kernel $UNAME_R and registered with dkms, so future kernel
    upgrades rebuild it automatically while linux-headers stays installed.

    REBOOT to load it — hot-swapping the codec module is unreliable while the
    card is in use.

    After rebooting, these should read "Headphone Jack" and "Mic Jack" rather
    than "... Phantom Jack", which is what lets WirePlumber follow the jack:

        amixer -c0 controls | grep -i jack

    If anything is worse than before:

        sudo bash $(basename "$0") --revert

EOF
