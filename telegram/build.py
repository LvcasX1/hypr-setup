#!/usr/bin/env python3
"""Generate the Solitude palette for Telegram Desktop.

Telegram's palette is 586 named colours. Hand-writing that is not a design
exercise, it is data entry, so this builds it from two upstream files and a
small table of decisions:

  colors.palette          lib_ui, the authoritative name list, the order, and
                          the derivation graph (`windowFgOver: windowFg;`).
                          References are copied through untouched, so every
                          colour defined in terms of another follows whatever
                          this file does to its parent.
  night.tdesktop-theme    tdesktop's own dark theme, used only as the *source*
                          colour for each name. Starting from the light default
                          and inverting it gets the semantics wrong — a dark
                          theme is not a light theme upside down — so the
                          lightness relationships come from a palette that was
                          already designed dark.

Every source colour is then pushed into Solitude's slate: hue locked, chroma
collapsed onto the curve the theme's own tokens describe, lightness remapped so
night's window background and window text land on Solitude's. On top of that
sits OVERRIDES, the ~70 colours where a token means something specific and a
transform should not be guessing.

    python3 build.py            # writes solitude.tdesktop-palette + .tdesktop-theme
    python3 build.py --audit    # contrast report, no files written
"""

import colorsys
import io
import re
import sys
import urllib.request
import zipfile
from pathlib import Path

HERE = Path(__file__).resolve().parent

PALETTE_URL = ("https://raw.githubusercontent.com/desktop-app/lib_ui/"
               "master/ui/colors.palette")
NIGHT_URL = ("https://raw.githubusercontent.com/telegramdesktop/tdesktop/"
             "dev/Telegram/Resources/night.tdesktop-theme")

# Chat wallpaper, relative to this file. Solitude's backgrounds are dark and
# low-contrast, which is the only reason a photo can sit behind message bubbles
# at all. Set to None for a flat windowBg.
BACKGROUND = HERE.parent / "backgrounds" / "1-on-pole.jpg"

# --------------------------------------------------------------- the palette
BG          = "#101315"   # background        bar slabs, window backgrounds
BG_DARK     = "#0c0e10"   # dark_background   sits behind the base
BG_DARKER   = "#080a0b"   # darker_background
FG          = "#cacccc"   # foreground        all bar text and glyphs
FG_LIGHT    = "#cbc2be"   # light_foreground
FG_BRIGHT   = "#a5aeb4"   # bright_foreground cursors, selected text
ACCENT      = "#798186"   # accent            gradient start, selected chrome
SELECTION   = "#343d41"   # selection         selected rows
MUTED       = "#4b4e55"   # muted             dimmed text
URGENT      = "#de6145"   # urgent            the one warm colour in the theme
BORDER_OFF  = "#1e1e1e"   # inactive border   unfocused window edge

# Two steps the desktop theme never needed a name for, because Hyprland gets
# hover out of opacity and Quickshell gets it out of `selection`. Telegram wants
# a row that lifts under the pointer without becoming the selected row, so these
# interpolate background -> selection at a third and a half.
BG_OVER     = "#1a1f22"
BG_RIPPLE   = "#232a2e"

# The slate ramp from the terminal block: the theme's own answer to "I need
# several colours that are all this colour". Used where a set has to stay
# countable — group member names, chart lines — and hue is not available.
RAMP = ["#565d60", "#9fa5a9", "#d9dbdc", "#798186", "#aeaeae", "#707070",
        "#cacccc", "#4b4e55", "#343d41", "#c9c2b4", "#5d6367", "#9a9a9a",
        "#a5aeb4"]

SOLITUDE_HUE = 202 / 360.0   # mean hue of BG, ACCENT and SELECTION

# Chroma read off the theme's own tokens: (lightness, saturation) for
# BG, SELECTION, MUTED, ACCENT and FG, with the ends pinned. Solitude is most
# saturated where it is darkest, which is what keeps the near-blacks from
# reading as flat grey.
CHROMA_CURVE = [(0.00, 0.140), (0.0725, 0.135), (0.229, 0.111),
                (0.314, 0.063), (0.500, 0.051), (0.796, 0.019), (1.00, 0.000)]

# Lightness remap, anchored on the two colours that define a theme's range:
# night's windowBg -> Solitude's, night's windowFg -> Solitude's.
L_FROM = (0.129, 0.961)
L_TO = (0.0725, 0.796)


# ------------------------------------------------------------------- colour
def parse_hex(v):
    v = v.strip().lstrip("#")
    if len(v) in (3, 4):
        v = "".join(c * 2 for c in v)
    r, g, b = (int(v[i:i + 2], 16) for i in (0, 2, 4))
    a = int(v[6:8], 16) if len(v) == 8 else None
    return r, g, b, a


def to_hex(r, g, b, a):
    out = "#%02x%02x%02x" % (max(0, min(255, round(r))),
                             max(0, min(255, round(g))),
                             max(0, min(255, round(b))))
    return out + ("%02x" % a if a is not None else "")


def chroma_for(lightness):
    pts = CHROMA_CURVE
    for (l0, s0), (l1, s1) in zip(pts, pts[1:]):
        if l0 <= lightness <= l1:
            t = 0 if l1 == l0 else (lightness - l0) / (l1 - l0)
            return s0 + t * (s1 - s0)
    return pts[-1][1]


def solitudize(value, chroma=1.0, keep_hue=0.0):
    """Push one colour into Solitude's slate.

    chroma    multiplier on the curve. 1.0 is full collapse; a family that has
              to stay countable gets more.
    keep_hue  0 rotates all the way to Solitude's hue, 1 leaves the source hue
              alone. Fractional values leave a trace of the original, which at
              this chroma is a hint rather than a colour.
    """
    r, g, b, a = parse_hex(value)
    h, l, s = colorsys.rgb_to_hls(r / 255, g / 255, b / 255)

    l0, l1 = L_FROM
    t0, t1 = L_TO
    l = t0 + (l - l0) * (t1 - t0) / (l1 - l0)
    l = max(0.0, min(1.0, l))

    # Shortest way round the wheel, so a red does not sweep through green.
    if keep_hue > 0:
        d = ((h - SOLITUDE_HUE) + 0.5) % 1.0 - 0.5
        h = (SOLITUDE_HUE + d * keep_hue) % 1.0
    else:
        h = SOLITUDE_HUE

    # A source with no colour in it stays with no colour in it: greys and
    # blacks must not acquire a tint they never had.
    s = chroma_for(l) * chroma * min(1.0, s / 0.12)

    r, g, b = colorsys.hls_to_rgb(h, l, s)
    return to_hex(r * 255, g * 255, b * 255, a)


def mix(c1, c2, t):
    a = parse_hex(c1)
    b = parse_hex(c2)
    return to_hex(*[a[i] + (b[i] - a[i]) * t for i in range(3)], None)


def alpha(c, aa):
    r, g, b, _ = parse_hex(c)
    return to_hex(r, g, b, round(aa * 255))


def luminance(c):
    r, g, b, _ = parse_hex(c)
    def lin(v):
        v /= 255
        return v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4
    return 0.2126 * lin(r) + 0.7152 * lin(g) + 0.0722 * lin(b)


def contrast(fg, bg):
    a, b = luminance(fg), luminance(bg)
    hi, lo = max(a, b), min(a, b)
    return (hi + 0.05) / (lo + 0.05)


# ---------------------------------------------------------------- families
# Names matched here take a transform other than the default full collapse.
# Order matters: first match wins.
FAMILIES = [
    # The one warm colour. Everything that means "this went wrong" or "this
    # cannot be undone" is urgent, and nothing else is.
    (re.compile(r"attention|Error|Danger|destructive|Delete|MutedIcon"
                r"|ForceMuted|mapPointDrop|outdatedBg|LeaveBg|CancelBg"), "urgent"),
    # Sets that have to stay countable. Hue is the only thing telling eight
    # group members apart, so they keep a trace of it at a chroma low enough
    # to still read as this theme. Charts get more: ten lines crossing each
    # other need more separation than eight names in a margin do.
    (re.compile(r"historyPeer\dNameFg"), "countable"),
    (re.compile(r"historyPeer\dUserpicBg"), "userpic"),
    (re.compile(r"statisticsChartLine"), "chart"),
    # Decorative gradients — premium, credits, the settings icon grid. Nothing
    # is distinguished by these, so they go all the way to slate and separate
    # on lightness alone.
    (re.compile(r"premium|credits|settingsIconBg|stickerPanPremium"), "ramp"),
]

TRANSFORMS = {
    "default":   dict(chroma=1.0, keep_hue=0.0),
    "countable": dict(chroma=2.6, keep_hue=0.55),
    "userpic":   dict(chroma=2.6, keep_hue=0.55),
    "chart":     dict(chroma=3.4, keep_hue=0.70),
    "ramp":      dict(chroma=1.0, keep_hue=0.0),
}

URGENT_H, URGENT_L, URGENT_S = colorsys.rgb_to_hls(*[c / 255 for c in parse_hex(URGENT)[:3]])


def urgentize(value):
    """Recolour onto `urgent`, keeping how light or dark the source was.

    A theme with one warm colour still needs more than one shade of it — a
    filled hangup button and a line of error text are not the same weight — so
    the source's lightness is remapped the same way everything else is and only
    the hue and chroma are replaced.
    """
    r, g, b, a = parse_hex(value)
    _, l, s = colorsys.rgb_to_hls(r / 255, g / 255, b / 255)
    l0, l1 = L_FROM
    t0, t1 = L_TO
    l = max(0.0, min(1.0, t0 + (l - l0) * (t1 - t0) / (l1 - l0)))
    # Pull toward urgent's own lightness so the common case lands on the token
    # itself rather than near it.
    l = l + (URGENT_L - l) * 0.5
    r, g, b = colorsys.hls_to_rgb(URGENT_H, l, URGENT_S * min(1.0, s / 0.35))
    return to_hex(r * 255, g * 255, b * 255, a)


# Where each spread family is allowed to sit. Names are read against the
# message background and have to clear 4.5:1, so they live in the top half;
# avatar circles carry white initials and have to stay well under it.
LIGHTNESS_BANDS = {"countable": (0.52, 0.86), "userpic": (0.24, 0.46)}


def family_of(name):
    for pattern, fam in FAMILIES:
        if pattern.search(name):
            return fam
    return "default"


# --------------------------------------------------------------- overrides
# Where a name means something specific, say so rather than let the transform
# guess. Everything here is a palette token or derived from two of them.
OVERRIDES = {
    # basic -----------------------------------------------------------------
    "windowBg": BG,
    "windowFg": FG,
    "windowBgOver": BG_OVER,
    "windowBgRipple": BG_RIPPLE,
    "windowFgOver": FG,
    # Secondary text is `accent`, not `muted`, and the reason is contrast:
    # muted on background is 2.2:1, which is fine for a dividing line and not
    # fine for a line of text you are expected to read. muted keeps the things
    # that are genuinely decoration — dividers, disabled controls, placeholders.
    "windowSubTextFg": ACCENT,
    "windowSubTextFgOver": FG_BRIGHT,
    "windowBoldFg": FG,
    "windowBoldFgOver": FG,
    "windowBgActive": ACCENT,
    "windowFgActive": BG,
    # Links and online status. Brighter than accent so they read as live
    # without reaching for a colour.
    "windowActiveTextFg": FG_BRIGHT,
    "windowShadowFg": "#000000",
    "windowShadowFgFallback": BG,
    "shadowFg": "#00000059",

    # chrome ----------------------------------------------------------------
    "titleBg": BG_DARK,
    "titleBgActive": BG,
    "titleShadow": alpha("#000000", 0.30),
    "titleButtonFg": ACCENT,
    "titleButtonBgOver": BG_OVER,
    "titleButtonFgOver": FG,
    "titleButtonCloseBgOver": URGENT,
    "titleButtonCloseFgOver": BG,
    "titleFg": ACCENT,
    "titleFgActive": FG,

    # surfaces --------------------------------------------------------------
    # Solitude has no lighter surface token, only two darker ones, so depth is
    # built downward: side bar and chat area sit *behind* the base, panels and
    # bubbles sit at it. That is the same move the desktop makes, where the bar
    # island is the base and the wallpaper is what is behind it.
    "boxBg": BG,
    "menuBg": BG,
    "menuBgOver": BG_OVER,
    "menuBgRipple": BG_RIPPLE,
    "sideBarBg": BG_DARKER,
    "sideBarBgActive": BG,
    "sideBarTextFg": ACCENT,
    "sideBarTextFgActive": FG,
    "sideBarIconFg": ACCENT,
    "sideBarIconFgActive": FG,
    "sideBarBadgeBg": ACCENT,
    "sideBarBadgeFg": BG,
    "sideBarBadgeBgMuted": MUTED,

    # dividers and outlines. This is where muted earns its keep.
    "boxDividerBg": BG_DARK,
    "boxDividerFg": MUTED,
    "inputBorderFg": MUTED,
    "activeLineFg": ACCENT,
    "activeLineFgError": URGENT,

    # chat list -------------------------------------------------------------
    "dialogsBg": BG,
    "dialogsBgOver": BG_OVER,
    # The launcher's active row: `selection` fill, foreground text. Not the
    # accent — a full-width accent bar is the loudest thing on screen, and the
    # chat list always has one.
    "dialogsBgActive": SELECTION,
    "dialogsNameFg": FG,
    "dialogsNameFgOver": FG,
    "dialogsNameFgActive": FG,
    "dialogsTextFg": ACCENT,
    "dialogsTextFgOver": FG_BRIGHT,
    "dialogsTextFgActive": FG_BRIGHT,
    "dialogsDateFg": ACCENT,
    "dialogsDateFgOver": FG_BRIGHT,
    "dialogsDateFgActive": FG_BRIGHT,
    "dialogsUnreadBg": ACCENT,
    "dialogsUnreadFg": BG,
    "dialogsUnreadBgMuted": MUTED,
    "dialogsUnreadBgActive": FG,
    "dialogsUnreadFgActive": SELECTION,
    "dialogsRippleBg": BG_RIPPLE,
    "dialogsOnlineBadgeFg": FG,
    "dialogsOnlineBadgeFgActive": FG,
    "dialogsVerifiedIconBg": ACCENT,
    "dialogsVerifiedIconFg": BG,

    # messages --------------------------------------------------------------
    # Incoming is the base slab, outgoing is the selected one. Two steps, both
    # tokens, and the pair reads at a glance without either being coloured.
    "msgInBg": BG,
    "msgInBgSelected": mix(BG, SELECTION, 0.55),
    "msgOutBg": SELECTION,
    "msgOutBgSelected": mix(SELECTION, ACCENT, 0.30),
    "msgInDateFg": ACCENT,
    "msgOutDateFg": FG_BRIGHT,
    "msgInServiceFg": FG_BRIGHT,
    "msgOutServiceFg": FG_BRIGHT,
    "msgServiceBg": alpha(BG_DARKER, 0.66),
    "msgServiceFg": FG_BRIGHT,
    "msgSelectOverlay": alpha(ACCENT, 0.28),
    "msgInReplyBarColor": ACCENT,
    "msgOutReplyBarColor": FG_BRIGHT,
    "msgWaveformInActive": ACCENT,
    "msgWaveformInInactive": MUTED,
    "msgWaveformOutActive": FG,
    "msgWaveformOutInactive": ACCENT,
    "historyTextInFg": FG,
    "historyTextOutFg": FG,
    "historyLinkInFg": FG_BRIGHT,
    "historyLinkOutFg": FG,
    "historyComposeAreaBg": BG,
    "historyComposeAreaFg": FG,
    "historyComposeIconFg": ACCENT,
    "historyComposeIconFgOver": FG,
    "historySendIconFg": ACCENT,
    "historySendIconFgOver": FG,
    "historyScrollBg": alpha(ACCENT, 0.30),
    "historyScrollBgOver": alpha(ACCENT, 0.45),
    "historyScrollBarBg": alpha(FG, 0.22),
    "historyScrollBarBgOver": alpha(FG, 0.34),
    "historyPeerSavedMessagesBg": ACCENT,
    "historyPeerArchiveUserpicBg": MUTED,

    # buttons ---------------------------------------------------------------
    "activeButtonBg": ACCENT,
    "activeButtonBgOver": mix(ACCENT, FG, 0.18),
    "activeButtonBgRipple": mix(ACCENT, FG, 0.32),
    "activeButtonFg": BG,
    "activeButtonFgOver": BG,
    "activeButtonSecondaryFg": mix(BG, ACCENT, 0.35),
    "lightButtonBg": BG,
    "lightButtonBgOver": BG_OVER,
    "lightButtonBgRipple": BG_RIPPLE,
    "lightButtonFg": FG_BRIGHT,
    "lightButtonFgOver": FG,
    "attentionButtonFg": URGENT,
    "attentionButtonFgOver": URGENT,
    "attentionButtonBgOver": alpha(URGENT, 0.14),
    "attentionButtonBgRipple": alpha(URGENT, 0.24),

    # inputs ----------------------------------------------------------------
    "filterInputBorderFg": ACCENT,
    "filterInputInactiveBg": BG_DARK,
    "filterInputActiveBg": BG_OVER,
    "placeholderFg": "#5d6367",   # terminal slot 12: dimmer than
                                  # accent, still legible at 3.1:1
    "placeholderFgActive": ACCENT,
    # bright_foreground is described as "cursors, selected text". It is used
    # here for exactly that.

    "checkboxFg": MUTED,

    # scrollbars ------------------------------------------------------------
    "scrollBg": alpha(ACCENT, 0.20),
    "scrollBgOver": alpha(ACCENT, 0.32),
    "scrollBarBg": alpha(FG, 0.22),
    "scrollBarBgOver": alpha(FG, 0.34),

    # notifications ---------------------------------------------------------
    # The desktop's notifications are dunst, at #101315 inside a 2px stroke.
    # Telegram's own popups match those rather than the app.
    "notificationBg": BG,

    # calls -----------------------------------------------------------------
    "callBg": BG_DARKER,
    "callNameFg": FG,
    "callStatusFg": ACCENT,
    "callIconFg": FG,
    "callAnswerBg": ACCENT,
    "callAnswerRipple": mix(ACCENT, FG, 0.25),
    "callHangupBg": URGENT,
    "callHangupRipple": mix(URGENT, "#000000", 0.20),
    "callBarBg": SELECTION,
    "callBarBgMuted": MUTED,
    "callBarFg": FG,
    "groupCallBg": BG_DARKER,
    "groupCallMembersBg": BG,
    "groupCallMembersFg": FG,
    "groupCallIconFg": FG,

    # search highlight ------------------------------------------------------
    # The only place a match marker can be: bright slate fill, dark ink. The
    # current match takes urgent, because "this one, of all of them" is exactly
    # what the warm colour is for.
    "searchedTextMatchBg": ACCENT,
    "searchedTextMatchFg": BG,
    "searchedTextCurrentMatchBg": URGENT,
    "searchedTextCurrentMatchFg": BG,

    # images / media viewer -------------------------------------------------
    "imageBg": BG_DARKER,
    "mediaviewBg": alpha(BG_DARKER, 0.94),
    "mediaviewControlBg": alpha(BG_DARKER, 0.50),
    "mediaviewControlFg": FG,
    "mediaviewCaptionBg": alpha(BG_DARKER, 0.66),
    "mediaviewCaptionFg": FG,
    "mediaviewTextLinkFg": FG_BRIGHT,
    "mediaviewPlaybackActive": FG,
    "mediaviewPlaybackInactive": MUTED,
    "mediaviewPlaybackProgressFg": FG,

    # misc ------------------------------------------------------------------
    "emojiPanHeaderFg": ACCENT,
    "stickerPanDeleteBg": alpha(BG_DARKER, 0.50),
    "overviewCheckBg": alpha(BG_DARKER, 0.50),
    "overviewCheckBgActive": ACCENT,
    "photoCropFadeBg": alpha(BG_DARKER, 0.70),
    "profileVerifiedCheckBg": ACCENT,
    "profileVerifiedCheckFg": BG,
    "mainMenuCoverBg": BG_DARK,
    "mainMenuBg": BG,
    "outdatedFg": BG,
    "outdateSoonBg": URGENT,
    "layerBg": alpha("#000000", 0.45),
}

# Ramp families are assigned by index rather than transformed, so a set of ten
# never lands on ten neighbouring greys by accident.
RAMP_SETS = [
    ("settingsIconBg", RAMP),
    ("premiumButtonBg", RAMP),
    ("premiumIconBg", RAMP),
    ("stickerPanPremium", RAMP),
    ("creditsBg", RAMP),
    ("groupCallLive", RAMP),
    ("groupCallMuted", RAMP),
]


# ------------------------------------------------------------------- build
def fetch(url, cache):
    p = HERE / ".cache" / cache
    if p.exists():
        return p.read_bytes()
    p.parent.mkdir(exist_ok=True)
    data = urllib.request.urlopen(url, timeout=60).read()
    p.write_bytes(data)
    return data


def parse_palette(text):
    values, order, comments = {}, [], {}
    for raw in text.split("\n"):
        comment = ""
        m = re.search(r"//(.*)$", raw)
        if m:
            comment = m.group(1).strip()
        line = re.sub(r"//.*$", "", raw).strip()
        m = re.match(r"^([A-Za-z][A-Za-z0-9_]*)\s*:\s*([^;]+);", line)
        if m:
            name, value = m.group(1), m.group(2).strip()
            if name not in values:
                order.append(name)
            values[name] = value
            if comment:
                comments[name] = comment
    return values, order, comments


def build():
    base_text = fetch(PALETTE_URL, "colors.palette").decode()
    night_zip = fetch(NIGHT_URL, "night.tdesktop-theme")
    with zipfile.ZipFile(io.BytesIO(night_zip)) as z:
        night_text = z.read("colors.tdesktop-theme").decode()

    base, order, comments = parse_palette(base_text)
    night, _, _ = parse_palette(night_text)

    ramp_index = {}
    for prefix, ramp in RAMP_SETS:
        n = 0
        for name in order:
            if name.startswith(prefix) and re.match(rf"^{prefix}\d+$", name):
                ramp_index[name] = ramp[n % len(ramp)]
                n += 1

    unknown = sorted(set(OVERRIDES) - set(order))
    if unknown:
        raise SystemExit("build.py: these override no colour that exists in "
                         "this version of the palette:\n  " + "\n  ".join(unknown))
    empty = [p for p, _ in RAMP_SETS if not any(k.startswith(p) for k in ramp_index)]
    if empty:
        raise SystemExit("build.py: ramp sets matched nothing: " + ", ".join(empty))

    out = {}
    for name in order:
        if name in OVERRIDES:
            out[name] = OVERRIDES[name]
            continue
        if name in ramp_index:
            out[name] = ramp_index[name]
            continue

        # A reference is left alone: whatever its parent became, it follows.
        base_value = base[name]
        source = night.get(name, base_value)
        if not source.startswith("#"):
            out[name] = source
            continue

        fam = family_of(name)
        if fam == "urgent":
            out[name] = urgentize(source)
        elif fam in ("countable", "userpic"):
            # Eight speakers in a margin, and only lightness plus a trace of
            # the original hue to tell them apart. Night's own eight are spread
            # across the wheel, not across lightness, so collapsing the hue
            # leaves them nearly identical — the spread has to be rebuilt.
            #
            # The band is bounded at both ends and the two ends matter: below
            # it a name stops clearing 4.5:1 on the message background, above
            # it every name is white. `* 5 % 8` walks the band in fifths, so
            # two speakers with adjacent numbers do not land on adjacent greys.
            lo, hi = LIGHTNESS_BANDS[fam]
            idx = int(re.search(r"\d", name).group())
            spread = lo + (hi - lo) * ((idx * 5) % 8) / 7
            r, g, b, a = parse_hex(solitudize(source, **TRANSFORMS[fam]))
            h, _, sat = colorsys.rgb_to_hls(r / 255, g / 255, b / 255)
            r, g, b = colorsys.hls_to_rgb(h, spread, sat)
            out[name] = to_hex(r * 255, g * 255, b * 255, a)
        else:
            out[name] = solitudize(source, **TRANSFORMS[fam])

    return out, order, comments


PAIRS = [
    ("windowFg", "windowBg"), ("windowSubTextFg", "windowBg"),
    ("windowFgActive", "windowBgActive"), ("dialogsNameFg", "dialogsBg"),
    ("dialogsTextFg", "dialogsBg"), ("dialogsNameFgActive", "dialogsBgActive"),
    ("dialogsTextFgActive", "dialogsBgActive"),
    ("dialogsUnreadFg", "dialogsUnreadBg"),
    ("historyTextInFg", "msgInBg"), ("historyTextOutFg", "msgOutBg"),
    ("msgInDateFg", "msgInBg"), ("msgOutDateFg", "msgOutBg"),
    ("historyLinkInFg", "msgInBg"), ("historyLinkOutFg", "msgOutBg"),
    ("activeButtonFg", "activeButtonBg"), ("lightButtonFg", "lightButtonBg"),
    ("attentionButtonFg", "windowBg"), ("boxTextFg", "boxBg"),
    ("windowFg", "menuBg"), ("sideBarTextFg", "sideBarBg"),
    ("searchedTextMatchFg", "searchedTextMatchBg"),
    ("searchedTextCurrentMatchFg", "searchedTextCurrentMatchBg"),
    ("placeholderFg", "windowBg"), ("windowFg", "notificationBg"),
] + [("historyPeer%dNameFg" % i, "msgInBg") for i in range(1, 9)]


def resolve(values, name, seen=None):
    seen = seen or set()
    v = values[name]
    while not v.startswith("#"):
        if v in seen:
            return "#000000"
        seen.add(v)
        v = values[v]
    return v


def audit(values):
    print("%-34s %-24s %s" % ("foreground", "on background", "contrast"))
    print("-" * 74)
    worst = []
    for fg, bg in PAIRS:
        if fg not in values or bg not in values:
            continue
        f, b = resolve(values, fg), resolve(values, bg)
        c = contrast(f, b)
        flag = "  " if c >= 4.5 else ("AA-" if c >= 3.0 else "LOW")
        print("%-24s %-9s %-15s %-8s %5.2f:1 %s" % (fg, f, bg, b, c, flag))
        if c < 4.5:
            worst.append((c, fg, bg))
    print()
    for c, fg, bg in sorted(worst):
        print("  under 4.5:1  %-28s on %-24s %.2f:1" % (fg, bg, c))
    if not worst:
        print("  every audited pair is at or above 4.5:1")


def validate(values, order):
    """A palette Telegram refuses is worse than an ugly one.

    Two ways this file can be wrong that the audit would not catch: a value
    that is neither a colour nor a name, and a reference chain that never
    reaches a literal — either because it points at nothing, or because two
    colours point at each other.
    """
    known = set(order)
    for name in order:
        v = values[name]
        if v.startswith("#"):
            if not re.fullmatch(r"#[0-9a-fA-F]{6}([0-9a-fA-F]{2})?", v):
                raise SystemExit("build.py: %s is not a colour: %s" % (name, v))
            continue
        if v not in known:
            raise SystemExit("build.py: %s refers to %s, which does not exist"
                             % (name, v))
        seen, cur = {name}, v
        while not values[cur].startswith("#"):
            if cur in seen:
                raise SystemExit("build.py: reference cycle at %s" % name)
            seen.add(cur)
            cur = values[cur]


def write(values, order, comments):
    validate(values, order)
    lines = [
        "// Solitude for Telegram Desktop.",
        "//",
        "// Generated by build.py from lib_ui's colors.palette (names, order and",
        "// the derivation graph) and tdesktop's night.tdesktop-theme (the dark",
        "// source colours). Edit build.py, not this file.",
        "//",
        "// background #101315   foreground #cacccc   accent  #798186",
        "// selection  #343d41   muted      #4b4e55   urgent  #de6145",
        "",
    ]
    for name in order:
        c = comments.get(name, "")
        lines.append("%s: %s;%s" % (name, values[name], " // " + c if c else ""))
    text = "\n".join(lines) + "\n"

    pal = HERE / "solitude.tdesktop-palette"
    pal.write_text(text)
    print("wrote %s  (%d colours)" % (pal.name, len(order)))

    theme = HERE / "solitude.tdesktop-theme"
    with zipfile.ZipFile(theme, "w", zipfile.ZIP_DEFLATED) as z:
        z.writestr("colors.tdesktop-theme", text)
        if BACKGROUND and BACKGROUND.exists():
            z.write(BACKGROUND, "background.jpg")
    print("wrote %s (%s)" % (theme.name,
          "with background.jpg" if BACKGROUND and BACKGROUND.exists() else "palette only"))


if __name__ == "__main__":
    values, order, comments = build()
    if "--audit" in sys.argv:
        audit(values)
    else:
        write(values, order, comments)
        print()
        audit(values)
