# Solitude — design reference

How the desktop is put together: the palette, the geometry, and the reasoning
behind each choice. For getting it onto a machine see [the README](../README.md).

Paths here are given as they sit in this repo. `install.sh` links them into
place — `desktop/hypr/solitude.lua` becomes `~/.config/hypr/solitude.lua`, and
so on; see [manifest.conf](../manifest.conf) for the full mapping.

## Palette

Near-monochrome slate. Only `urgent` carries hue, which is what makes an alert
read instantly against everything else.

| Role | Hex | Used for |
| --- | --- | --- |
| background | `#101315` | bar slabs, window backgrounds |
| foreground | `#cacccc` | all bar text and glyphs |
| accent | `#798186` | gradient start, selected chrome |
| selection | `#343d41` | selected rows |
| muted | `#4b4e55` | dimmed text |
| urgent | `#de6145` | the one warm color in the theme |
| inactive border | `#1e1e1e` | unfocused window edge |

Secondary surfaces, for anything that needs to sit behind or in front of the
base background: `dark_background #0c0e10`, `darker_background #080a0b`,
`light_foreground #cbc2be`, `bright_foreground #a5aeb4` (cursors, selected
text).

Font is **JetBrainsMono Nerd Font at 12px** everywhere — bar, terminal,
groupbar. `desktop/quickshell/shell.qml` names the family directly; if you would rather drive it
from fontconfig's `monospace` alias, change the one `fontFamily` line.

### Terminal

```
background #101315   foreground #cacccc   cursor #a5aeb4
selection  #343d41 on #a5aeb4

  0 #101315   1 #565d60   2 #9fa5a9   3 #d9dbdc
  4 #798186   5 #aeaeae   6 #707070   7 #cacccc
  8 #4b4e55   9 #de6145  10 #343d41  11 #c9c2b4
 12 #5d6367  13 #9a9a9a  14 #707070  15 #a5aeb4
```

Already wired up in [`alacritty.toml`](alacritty.toml); for any other
terminal these are the values to set. Note what this palette does *not* do: 1/9 are the only slots carrying real hue,
and 9 (`#de6145`) is the same warm tone as `urgent`. Everything else is the
slate ramp at different lightness. Syntax highlighting comes out as texture
rather than color, which is the point.

## Windows

Full config in [`desktop/hypr/solitude.lua`](../desktop/hypr/solitude.lua). Hyprland 0.56 deprecated the
`.conf` format and 0.57 removes it, so this is Lua: a `desktop/hypr/solitude.lua` in
`~/.config/hypr` takes precedence over a `hyprland.conf` sitting beside it, with
no flag to set. `desktop/hypr/solitude.lua` is kept for anyone still on an
older Hyprland and is no longer updated. The shape of it:

- gaps 5 inner / 10 outer, border **2px**
- rounding **6** with `rounding_power 3` — a superellipse, not a circular arc.
  The corner stays flatter for longer and only turns at the very end, which is
  what keeps a 6px radius from looking like a bubble.
- active border: **45° gradient `rgba(798186ee)` → `rgba(caccccee)`**, i.e.
  accent → foreground, both at 93% alpha. Inactive: flat `rgb(1e1e1e)`.
- opacity `0.985` focused / `0.96` unfocused, applied as a window rule so an
  app can opt out by dropping the tag
- **no blur, no shadow, no dim.** Solitude's contrast is already narrow; blur
  muddies it and buys nothing.
- animations are quick and short — `easeOutQuint` at speed 3.79 for windows,
  `popin 87%` on open, workspace switching not animated at all

The same file also carries the things without which none of this is on screen:
an `hl.on("hyprland.start", …)` block starting `hyprpaper` and `quickshell`, the
`gsettings` calls that put GTK apps into `Adwaita-dark` + `Yaru-sage-dark` so
they don't sit in the dark palette like a hole, `XCURSOR_SIZE 24`, and a
minimum set of keybindings —
`SUPER+Return` for a terminal, `SUPER+W` to close, arrows to move, digits for
workspaces. Those bindings are the subset of Omarchy's that call no Omarchy
script; the rest is yours to bring.

## Bar

Three rounded slabs floating in a transparent 26px strip, stroked with the
*same* gradient Hyprland paints around the focused window. That shared edge is
the whole idea: bar and windows read as one set of surfaces.

| Token | Value | Why |
| --- | --- | --- |
| strip height | `26` | |
| island radius | `10` | Rounder than the window's 6 — a 20px slab needs more curve to read as the same shape. |
| island stroke | `1.5` | Hyprland's `border_size 2` reads heavy at this scale. Keep it fractional; an int truncates to 1 and the stroke loses its softness. |
| island fill | `#101315` at `0.96` | The unfocused window opacity. The bar is ambient chrome, never the focused surface. |
| island inset | `3` | Cross-axis, so the slab floats inside the strip rather than butting the screen edge. |
| island padding | `6` | Slab edge → first widget. |
| edge margin | `8` | Outer slabs → screen edge. |

Two behaviors worth keeping: an empty section reports a zero span and its slab
disappears rather than floating there blank, and the whole slab layer should be
droppable in one switch — that "transparent" mode is how you check what the
wallpaper actually looks like.

Qt has no gradient border, so [`desktop/quickshell/shell.qml`](bar.qml) stacks two rounded
rectangles: the outer one is the stroke, the inner insets by the stroke width.

One deliberate divergence: that stroke runs **horizontally**, not at Hyprland's
45°, because Qt has no rotated-gradient primitive short of a shader. Across a
20px-tall slab the two are indistinguishable — but it is an approximation, not
a match, and on a vertical bar it would show.

### Modules

Left · center · right, with the clock pinned to the exact screen center and the
other center modules flanking it.

| Section | Module | Glyphs |
| --- | --- | --- |
| left | Arch menu | `U+F303` at 1.03× — its ink box is 62px against the 64px of a normal logo glyph, so it needs the nudge to sit at the same optical height |

#### Arch menu

`U+F303` at 1.03× — its ink box is 62px against the 64px of a normal logo
glyph, so it needs the nudge to sit at the same optical height.

Clicking it opens `omarchy-menu`'s shape, drawn with this file's tokens: a flat
top level whose rows either run something or descend one level, with the heading
doubling as the way back. Rows are data in `archPages`, so a new one is a line of
JSON plus a case in `archRun()`.

| Page | Rows |
| --- | --- |
| root | Apps `U+F003B` · Setup `U+F0493` · System `U+F0426` |
| Setup | Network `U+F05A9` · Bluetooth `U+F00AF` · Audio `U+F057E` · Brightness `U+F00DF` · Battery `U+F0079` · Lid `U+F0322` |
| Lid | Suspend `U+F04B2` · Stay awake `U+F04B3` |
| System | Lock `U+F033E` · Suspend `U+F04B2` · Log out `U+F0343` · Restart `U+F0709` · Shut down `U+F0425` |

Apps hands off to the launcher; the Setup rows open the panel each right-hand
glyph already owns, so no module is duplicated. The three session-ending rows go
`urgent` under the pointer and are two clicks deep, which is the only guard —
as in Omarchy, there is no confirmation step.

A panel reached this way is centred rather than hung under its module, because
the pointer is over on the left and anchoring it right would throw the window to
the opposite corner. It is the same popup either way — only `anchor.rect` moves,
on `floatPanels` — so clicking a right-hand glyph, or a keybind through
`ipc call panel`, still drops the panel under its own icon. The menu itself stays
under the Arch glyph in both cases: what moves is the thing being opened, not the
thing opening it.

Lid is the one Setup row that owns no bar module. `Stay awake` holds a
`handle-lid-switch` inhibitor, which any user may take and which logind honours
over the configured action, so the toggle needs no root. It is session-scoped on
purpose — the persistent default lives in `/etc/systemd/logind.conf.d/10-lid.conf`
and a reboot returns to it, rather than leaving a lid inerted once still inert
the next time the machine goes in a bag.

Rows drop out rather than fail: Bluetooth needs an `hciN`, Brightness a backlight
device, and Lock needs `hyprlock` — which is now installed, so that row appears;
the probe finds it within its 5s interval. Hibernate has no row at all — logind
answers `CanHibernate=na`, the only swap is zram, and the kernel cmdline carries
no `resume=`.

Actions run through `setsid -f`, because logout and reboot tear down the shell
that dispatched them. Over IPC:

```
quickshell ipc call menu toggle          # open at root
quickshell ipc call menu page system     # open on a page
quickshell ipc call menu run logout      # one action, no menu
```

#### Launcher

`SUPER + Space`, or `quickshell ipc call launcher toggle`. In-process for the
same reason the bar is not Waybar: a separate launcher is a second theme that
drifts. Every visible `.desktop` entry, plus each entry's own actions as
first-class rows — the action is the row's subject and its app is the second
line, so "New Terminal / Alacritty" rather than one elided `App · Action`
string. Ranking is prefix, then word-start, then loose subsequence, so `fire`
puts Firefox above "Firewall config".

It shares the menu's rules rather than looking like a dmenu:

| | |
| --- | --- |
| Prompt | `U+F0349` md-magnify in `accent` — not a chevron, which the menu uses for descent |
| Rows | 34px, radius 5, `selection` fill on the active row — the menu's rhythm |
| Icons | desaturated through a `MultiEffect` layer; only the active row gets its colour back |
| Fallback | `U+F08C6` md-application, `accent` at rest and `foreground` when active, as the menu's glyph column |
| Active row | `U+F0311` md-keyboard_return, marking what Return will do |
| Count | only while there is a query |
| No hits | a dim "No matches", never a collapse to a bare input |
| Overflow | the row strip is an exact multiple of the row height, so no half row is ever on screen |

App icons are the one thing here whose palette this file does not own, and a
wall of vendor colour was most of what made the list read as generic. Desaturating
them follows the same rule that keeps the bar grey until the battery is low:
hue only where it is earned.
| left | Workspaces | 1–5 always, 6–10 once they exist. Focused collapses to a dot `U+F14FB`; empty sits at 50% opacity |
| center | Indicators | dnd `U+F009B` · night light `U+F050E` · reminder `U+F088C` · screen recording `U+F0EC2` · stay awake `U+F0176` · dictation `U+F036C` |
| center | Clock | `dddd HH:mm`, click for `d MMMM 'W'ww yyyy`. Popup calendar `U+F00ED`, month steppers `U+F0141` `U+F0142` |
| center | Keyboard layout | plain text, e.g. `us` |
| center | Weather | the `U+E3xx` wttr set — `U+E30D` clear · `U+E302` rain · `U+E30A` snow · `U+E33D` night |
| center | Media | play `U+F040A` · pause `U+F03E4` · prev `U+F04AE` · next `U+F04AD` · idle `U+F075A` |
| center | System update | `U+F021` |
| right | Tray | app-supplied icons, hover to reveal |
| right | AirPods | third-party, battery per bud |
| right | Tailscale | `U+F0582` up · `U+F0032` down |
| right | Agents | `U+F16A3` |
| right | Bluetooth | connected `U+F00B1` · on `U+F00AF` · off `U+F00B2` |
| right | Network | wifi `U+F092F` `U+F091F` `U+F0922` `U+F0925` `U+F0928` by signal · ethernet `U+F0200` · off `U+F092E` |
| right | Audio | `U+F057E` · `U+F075F` muted · `U+F02CB` headphones |
| right | Brightness | `U+F0379` |
| right | Power | battery ladder `U+F008x` · charging `U+F0084` |

Every glyph is Nerd Font Material Design (`U+F0xxx`), except weather
(`U+E3xx`, Weather Icons) and the Arch mark. Nothing here needs a second font.

## Notifications

[`desktop/dunst/dunstrc`](../desktop/dunst/dunstrc) → `~/.config/dunst/dunstrc`. Not part of the shell: dunst
is D-Bus activated, so it is absent from the start hook and nothing in
`desktop/hypr/solitude.lua` refers to it. Install the package and drop the file in.

A notification is treated as the same species of surface as one of the bar's
dropdown panels, and takes its tokens from there rather than inventing any.

| Token | Value | Why |
| --- | --- | --- |
| width | `380` | The dropdown panels' `implicitWidth` — audio, network, Bluetooth, brightness and power are all this wide. A notification is that same slab arriving on its own. |
| corner radius | `10` | `islandRadius`, not the window's 6. Same reasoning as the bar: a small slab needs more curve to read as the same shape. |
| frame width | `2` | Hyprland's `border_size`. The bar keeps its stroke fractional at 1.5 because 2 reads heavy across a 20px slab; at panel scale it does not, and an int is all dunst takes. |
| fill | `#101315` at `0.96` | `islandAlpha`, written as the `f5` byte on each urgency's background rather than through `transparency`, so the three can differ. |
| gutters | `14` | The panels' left and right margins. |
| gap | `5` | `gaps_in`. Above 0 dunst frames and rounds each notification separately instead of merging the stack into one column — they should read as tiled slabs, not as a list. |
| offset | `(10, 10)` | `gaps_out`, so the stack's top-right corner lands exactly on a tiled window's. |
| font | `JetBrainsMono Nerd Font 9` | 9pt is 12px, the bar's `fontSize`. `scale = 0` takes the factor from the output, so everything here is authored at 1x like the rest of the theme. |
| icon | `22`, radius `5` | The launcher's fixed icon slot and its row radius. |
| progress bar | `4` tall, radius `2`, `352` wide | `PanelSlider`'s trough and the OSD HUD's, `selection` behind and `foreground` in front. 352 is 380 less both gutters. |

That `offset` y is **10, not 36**, and the difference is worth writing down: dunst
is a layer surface and so is the bar, which reserves a 26px exclusive zone at the
top. The compositor has already pushed the stack below the strip before the
offset applies, so counting the 26 a second time here lands it 26px too low —
under the window corner it is supposed to sit on.

Colour is the one place the urgencies separate, and they separate the way the
rest of the theme does — surface depth and stroke weight first, hue only when it
is earned:

| Urgency | Fill | Text | Frame | Timeout |
| --- | --- | --- | --- | --- |
| low | `dark_background #0c0e10` | `accent #798186` | `muted #4b4e55` | 5s |
| normal | `background #101315` | `foreground #cacccc` | `accent #798186` at `ee` | 8s |
| critical | `background #101315` | `foreground #cacccc` | **`urgent #de6145`** | never |

Critical keeps the same slab and the same text as normal. Only the stroke
changes, which is enough: a warm frame against a desk of grey chrome is legible
from the corner of the eye, and it is the one place in the theme where colour is
earned.

Two things dunst cannot do. It has no gradient border — the bar fakes one by
stacking two rounded rectangles and dunst has no equivalent, so the frame takes
the gradient's start colour flat. And it cannot desaturate icons the way the
launcher does through a `MultiEffect` layer, so the only lever left on vendor
colour is size, which is why the icon slot is the launcher's 22px and not
larger. `icon_theme` is `Adwaita` rather than the `Yaru-sage-dark` that
`desktop/hypr/solitude.lua` hands GTK, because Yaru is not installed here; put it first once
it is.

The format is two lines, `<b>%s</b>\n%b` — `PanelTitle` over `PanelLabel`, the
same pair every panel heading uses. The app name is deliberately absent; the
icon already says who sent it.

Dunst reads `/etc/dunst/dunstrc` first and this file on top, so what is in it is
only what Solitude changes.

## Wallpaper

The five Solitude backgrounds are in [`backgrounds/`](backgrounds/) — dark,
grainy, low-contrast, which is what lets a 96%-opaque bar slab sit on top
without turning to mush. `1-on-pole.jpg` is the one this machine runs.

Vanilla Hyprland has no wallpaper setter. `desktop/hypr/solitude.lua` already starts
`hyprpaper`; it needs its own config file, which the quickstart does not write:

```sh
cat > ~/.config/hypr/hyprpaper.conf <<'EOF'
preload   = ~/.config/hypr/backgrounds/1-on-pole.jpg
wallpaper = , ~/.config/hypr/backgrounds/1-on-pole.jpg
splash    = false
EOF
```

## Login screen

[`sddm/solitude/`](sddm/solitude/) is an SDDM theme showing the background and a
password prompt, and nothing else: no user list, no session picker, no clock, no
power buttons. The account and the session both come from SDDM's memory of the
last successful login, so there is nothing to pick.

```sh
sudo sddm/install.sh                    # or: sudo sddm/install.sh path/to/other.jpg
sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/solitude
```

That copies the theme to `/usr/share/sddm/themes/solitude` and writes
`/etc/sddm.conf.d/10-solitude.conf`. A copy rather than a symlink, because
`dotfiles.conf` only links into `$HOME` and `$XDG_CONFIG_HOME` and a greeter
theme has to live under `/usr/share` where the `sddm` user can read it.

The background is **`2-wreakage.jpg`**, not the desktop's `1-on-pole.jpg`: the
top 40% of that frame is empty sky, and that is where the prompt sits — above
the skyline, clear of the figure in the lower left.

| Token | Value | Why |
| --- | --- | --- |
| card width | `320` at 1x | Wide enough to read as a field, narrow enough not to read as a dialog. |
| card height | `44` at 1x | |
| card radius | `10` | The bar's island radius, not the window's 6 — same reasoning, a small slab needs more curve. |
| card stroke | `1.5` | The *same* 45°-gradient pair Hyprland paints around the focused window, by the same two-rectangle trick `desktop/quickshell/shell.qml` uses, since Qt still has no gradient border. Horizontal here for the same reason it is horizontal there. |
| card fill | `#101315` at `0.72` | Lower than the bar's `0.96`, so the frost behind it has something to show through. |
| card centre | `0.38` of height | In the sky. Raise it toward `0.52` to drop the card onto the rubble, where the frost reads far more strongly. |
| `uiScale` | `1.6` | SDDM does no output scaling, so every size is authored at 1x and multiplied to land at the same apparent size as the `monitor , preferred, auto, 1.6` session behind it. |

Two separate blurs, both in [`theme.conf`](sddm/solitude/theme.conf), `0` to
disable either:

- **`backgroundBlur` `0.30`** — the whole wallpaper, softened just enough that
  the card is the only sharp thing on screen. This is the blur you actually
  see. Past about `0.4` it starts eating the etched linework.
- **`frostBlur` `1.0`** — frosted glass clipped to the card. Invisible at the
  default card position, because the sky behind it is flat; it only earns its
  keep if you move the card down onto the rubble or swap the image.

Both blurs share one oversized wallpaper layer, bled `28` past every screen
edge. Blurring an item fades its edges toward transparent, and without that
bleed the fade lands on screen as a dark frame. For the same family of reason
the frost sets `autoPaddingEnabled: false`: auto-padding grows a `MultiEffect`'s
geometry to fit its blur, which would put the mask and its source on different
origins and float the frost panel off the card.

`LoginSurface.qml` holds every pixel and imports nothing from SDDM;
`Main.qml` is only the wiring to `sddm`, `userModel` and `config`. That split is
what lets the surface render standalone, with no greeter and no logging out:

```sh
qmlscene6 sddm/preview.qml
```

## Lock screen

`hyprlock.conf` and `hypridle.conf`, copied to `~/.config/hypr/`. Both packages
come from the repos:

```sh
pacman -S hyprlock hypridle
systemctl --user enable --now hypridle
```

Waking from suspend used to drop straight back into the session. Now it wakes to
a lock.

### Why two packages

`hyprlock` is only a lock screen: it draws, it authenticates, and it has no idea
when it should appear. Something has to run it before the machine suspends, and
`hyprlock` does not listen for logind's `Lock` signal. `hypridle` does, and it
runs *inside* the session, so it already holds the Wayland environment hyprlock
needs.

The obvious alternative — a systemd unit ordered `Before=sleep.target` — does not
work here. The user manager has no `sleep.target` (still true on systemd 261), so
a user unit cannot hook suspend at all; a system unit could, but would have to
reconstruct `WAYLAND_DISPLAY` and `HYPRLAND_INSTANCE_SIGNATURE` by hand, and the
instance signature is regenerated every session.

The line that does the work is in `hypridle.conf`:

```
before_sleep_cmd = loginctl lock-session
```

hypridle also takes a logind sleep inhibitor while the session is unlocked —
`Sleep inhibition enabled - inhibiting until the wayland session gets locked` —
so suspend is held back until the lock is actually up. That is what stops a race
between sleeping and locking.

### Timers

| After | What | Undone by |
| --- | --- | --- |
| 150s | dim the panel, keyboard backlight off | any keypress (`brightnessctl -s` / `-r`) |
| 300s | `loginctl lock-session` | the password |
| 360s | `dpms off` | any input |

Blanking sits *after* the lock deliberately, so the screen never goes dark while
the session is still unlocked.

### The surface

Same palette as the bar and the SDDM theme. The desktop wallpaper is blurred at
`brightness 0.35`, which lands it near `background` `#101315`, so the input field
sits on roughly the tone it does everywhere else. Clock in `foreground`, date in
`accent`, username in `muted`; the field takes a 1px `accent` outline, matching
the island borders.

`urgent` `#de6145` appears exactly once, on a failed password — the same rule the
rest of the theme follows. `grace = 0`, so waking never leaves an unlocked window.

One line is machine-specific: the wallpaper path in `hyprlock.conf` is absolute,
and should match whatever `hyprpaper.conf` is showing.

### Before you trust it

A broken lock screen is the one failure that shuts you out of your own session.
Test it with `loginctl lock-session` before relying on it across a suspend, and
know the way out: **Ctrl+Alt+F3**, log in on the console, `pkill hyprlock`.

Authentication needs `/etc/pam.d/hyprlock`; the package ships it as
`auth include login`.

## Alacritty

[`alacritty.toml`](alacritty.toml) → `~/.config/alacritty/alacritty.toml`.
Self-contained: Omarchy ships this file with a `general.import` pointing at its
live theme state, so the 16 Solitude slots are inlined at the bottom here
instead and nothing outside the file is required.

- `decorations = "None"` — Hyprland already draws the border and the rounded
  corner. A titlebar on top of that is two frames around one window.
- `padding 14` on both axes, so text never runs into the 2px gradient border.
- `size = 9`, which is small until you remember the display runs at `1.6`
  scale — about 14 physical px, matching the bar's 12px at the same scale.
- `osc52 = "CopyPaste"` plus two CSI-u bindings: `Shift+Return` and
  `Alt+Shift+Return` are sent as `\u001B[13;2u` / `\u001B[13;4u` rather than
  the legacy encoding, which is the only reason tmux can tell `M-S-Enter` apart
  from `M-Enter` for its horizontal split.

## tmux

[`tmux.conf`](tmux.conf) → `~/.config/tmux/tmux.conf`. Status bar on top,
`C-Space` prefix (`C-b` kept as a second prefix), vi copy mode, Alt-based pane
and window navigation with no prefix.

The reason it belongs in this folder: **it names no colors.** The whole theme
block is ANSI slots — `blue`, `black`, `brightblack`, and `default` for the
status background — so tmux inherits whatever the terminal is running. Set the
palette from [Terminal](#terminal) above and tmux matches with nothing further
to configure, on any theme.

```
status-left        black on blue, bold      session name
window-status      brightblack              inactive
window-status-current  blue, bold           active
pane-active-border blue                     -> #798186, the accent
mode / message     blue                     copy mode, prompts
```

This is the copy from this machine, which predates a later Omarchy revision
that added `-N` descriptions to every binding and a `?` popup calling
`omarchy-menu-tmux-keybindings`. That popup only works on Omarchy, so the older
file is the better starting point here.

## Telegram

[`telegram/`](../telegram/) → applied from inside the app, not copied into a config
directory. Telegram Desktop's palette is **586 named colours**, which is not a
design exercise but data entry, so [`build.py`](telegram/build.py) generates it
from two upstream files and a small table of decisions:

| Input | What it provides |
| --- | --- |
| lib_ui's `colors.palette` | the authoritative name list, the order, and the derivation graph (`windowFgOver: windowFg;`). References are copied through untouched, so every colour defined in terms of another follows whatever this file does to its parent — 110 of the 586 come free that way. |
| tdesktop's `night.tdesktop-theme` | the *source* colour for each name. Starting from the light default and inverting it gets the semantics wrong — a dark theme is not a light theme upside down — so the lightness relationships come from a palette already designed dark. |

Every source colour is then pushed into the slate: hue locked to 202°, chroma
collapsed onto a curve **read off the theme's own tokens** (Solitude is most
saturated where it is darkest, which is what keeps its near-blacks from reading
as flat grey), and lightness remapped so night's window background and window
text land on `#101315` and `#cacccc`. On top of that sits a table of ~70
overrides, for the colours where a token means something specific and a
transform should not be guessing.

The decisions worth knowing:

| | |
| --- | --- |
| Incoming bubble | `background` — the same `#101315` slab the bar island is, sitting on the same wallpaper |
| Outgoing bubble | `selection` — two steps, both tokens, and the pair reads at a glance without either being coloured |
| Active chat row | `selection`, not the accent. A full-width accent bar is the loudest thing on screen and the chat list always has one. |
| Filled controls | `accent` with `#101315` ink. Never light text on a mid-slate fill — `#cacccc` on `#798186` is 2.4:1. |
| Secondary text | `accent`, not `muted`. `muted` on the background is 2.2:1, which is fine for a dividing line and not fine for a line of text. `muted` keeps the dividers, the disabled controls, and the placeholders. |
| Destructive / error | `urgent`, and nothing else is |
| Group member names | the eight are the one set that has to stay countable, and night spreads them across the wheel rather than across lightness — so collapsing the hue leaves them identical. The spread is rebuilt over a band bounded at both ends: below it a name stops clearing 4.5:1 on the bubble, above it every name is white. |

Two things it cannot do. Telegram has no gradient border, so the frame takes the
gradient's start colour flat, the same concession `desktop/quickshell/shell.qml` makes for Qt. And
nothing in the palette recolours an app's own artwork, so vendor colour survives
in avatars and stickers exactly as it does in the launcher's icon column.

`build.py` refuses to write a file it knows is broken: an override naming a
colour that does not exist in this version of the palette, a value that is
neither a colour nor a name, a reference chain that never reaches a literal.
`--audit` prints the contrast of every foreground/background pair it can name.

```sh
python3 telegram/build.py            # writes the palette and the packaged theme
python3 telegram/build.py --audit    # contrast report, writes nothing
```

Every audited pair clears 4.5:1 except `placeholderFg`, deliberately at 3.1:1.

Two outputs. [`solitude.tdesktop-theme`](telegram/) is the palette plus
`1-on-pole.jpg` as the chat background; `solitude.tdesktop-palette` is the
palette alone, for keeping a background you already have.

**To apply it**, send the file to Saved Messages and click it in the app. That
is the documented route and the only one that works: passing the path on the
command line to a running instance is read as a file to *send*, and opens a
"Forward to…" box rather than a theme preview.

## yazi

[`config/yazi/`](../config/yazi/) → `~/.config/yazi/`. Two files, and the first one names no
colours, for the same reason [tmux.conf](#tmux) does not: yazi's preset theme is
already written in ANSI slots, the terminal already carries Solitude's sixteen,
and a file full of hex would be a second copy of the palette that drifts.

What it does change is *which* slot each thing takes. The preset was written for
a palette where hue is the signal — images yellow, archives red, audio magenta.
Solitude has none to spend: fourteen of its sixteen slots are the same slate at
different lightness, and of the two that are not, only `lightred` is warm.
Under that palette the preset collapses into fourteen shades of one grey with no
order to them. So every role is reassigned to a slot chosen for its *lightness*,
and the ramp becomes the signal:

| | |
| --- | --- |
| File listing | directories brightest and bold, down through executables, media and documents, to the inert and the absent. The two exceptions are the two failures: a broken symlink and a dummy entry are not a kind of file but a file that is *wrong*, and they take the warm slot as a filled block — the only inversion in the listing, and unmissable because it is the only one. |
| Modes | normal on the accent, select a step brighter, unset warm. Unset is the one of the three you can regret. |
| Markers | four states down the left edge, and only `cut` destroys anything, so only `cut` is warm. |
| Progress | `foreground` on `selection` — `PanelSlider`'s trough and fill, so a copy in yazi and a volume change on the desktop are drawn from the same two tokens. |
| Notifications | the same three levels as [the desktop's](#notifications), taking the same three colours dunst does. |
| Borders | `muted`. The preset's `gray` is the foreground: a divider in the same colour as the text it separates. |

`Solitude.tmTheme` is the exception that has to name colours. Code previews go
through syntect, syntect takes a tmTheme, and a tmTheme has nowhere to put a
slot number — so it writes the same ramp out in hex. Keywords are the brightest
slot plus weight, comments the dimmest thing that is still text, operators the
accent that joins them. `urgent` appears exactly once, on `invalid`.

Three things about how yazi loads this, each of which costs an hour:

- **`syntect_theme` must be an absolute path.** yazi does not expand `~` and does
  not warn. A relative path fails to deserialize, *the whole theme file is
  discarded*, and yazi comes up looking exactly like the preset. That line is
  the one thing in the file you have to edit for your own `$HOME`.
- **It will not appear to work inside tmux.** The merge happens in
  `build_flavor()`, which yazi only reaches after asking the terminal whether it
  is light or dark; tmux swallows that query and yazi keeps the preset. Test in
  Alacritty directly, not in a pane.
- **The invisible glyphs are load-bearing.** `indicator.padding`,
  `tabs.sep_*` and `status.sep_*` hold `U+E0B6` and `U+E0B4`, the Nerd Font
  half-circles that round the ends of the hovered row and the mode badges. They
  look like empty strings in most editors and in `cat`. Lose them to a
  copy-paste and every highlight goes square.

One thing is left alone: the `[icon]` table's ~740 file-type glyphs carry their
own vendor colour, and neutralising them means restating the whole table in this
file. They are the launcher's icon column problem again, and unsolved here.

## Neovim

The config is LazyVim with a Solitude colorscheme built the way the yazi theme
is — `config/nvim/lua/solitude/` and `config/nvim/colors/`, no plugin to clone.
That part is only files. What needs installing is everything Neovim shells out
to, and almost all of it is Mason's doing.

Mason vendors no toolchains. It drives `npm`, `gem`, `go` and `unzip` on the
host, so a language server whose backend is missing fails on *every* startup
rather than once. On a fresh machine that reads as dozens of unrelated errors
when it is really three absent packages. `scripts/nvim-deps.sh` installs them:

```sh
scripts/nvim-deps.sh --check   # report only, change nothing
scripts/nvim-deps.sh           # install what's missing
```

| Group | Packages | Needed for |
| --- | --- | --- |
| lazy.nvim | `git` `curl` `unzip` | plugin clones, Mason release downloads |
| treesitter | `gcc` `make` | parsers are compiled on install |
| Mason backends | `nodejs` `npm` `ruby` `go` | everything in `ensure_installed` |
| LazyVim runtime | `ripgrep` `fd` `lazygit` `wl-clipboard` | pickers, `<leader>gg`, `"+y` |

Keep the Mason row in step with `config/nvim/lua/config/lazy.lua`: drop a
`lang.*` extra and the backend it needed goes with it, or Mason keeps asking
for a tool it can no longer build. The script's comments name which packages
each backend unblocks.

Two of these fail quietly rather than loudly, which is what makes them easy to
miss:

- **`lazygit`** — LazyVim guards the binding on `executable("lazygit")`, so
  without it `<leader>gg` does not error, it simply does not exist.
- **`wl-clipboard`** — under Wayland this is what connects `"+y` to the system
  clipboard. With no provider installed the yank is a silent no-op.

Mason installs the rest itself on first start. Let it finish before quitting:
interrupting leaves `Installation was aborted` in the log, which reads like a
real failure and is not one.

## Applications

To carry the theme past the compositor and the bar:

| | |
| --- | --- |
| GTK / icons | `Yaru-sage-dark` |
| Neovim | [`config/nvim/`](../config/nvim/) — see [Neovim](#neovim) |
| VS Code | Noctokai (`farigab.noctokai-theme`) |
| Telegram Desktop | [`telegram/`](../telegram/) — see [Telegram](#telegram) |
| yazi | [`config/yazi/`](../config/yazi/) — see [yazi](#yazi) |
| btop, helix, Chromium | derive from the palette above |

## Checking your work

```sh
Hyprland --verify-config -c ~/.config/hypr/hyprland.lua
alacritty migrate -d -c ~/.config/alacritty/alacritty.toml >/dev/null && echo alacritty ok
tmux -L check -f ~/.config/tmux/tmux.conf new-session -d 'exit' && echo tmux ok  # -L: own socket, never touches a running server
dunstctl reload && echo dunst ok                # unknown keys are warned about on the daemon's stderr
python3 telegram/build.py --audit               # rebuild + contrast report
python3 -c 'import tomllib;tomllib.load(open("yazi/theme.toml","rb"))' && echo yazi ok
quickshell -p ~/.config/quickshell/shell.qml    # expect "Configuration Loaded"
scripts/nvim-deps.sh --check                          # every external binary nvim needs
grep ERROR ~/.local/state/nvim/mason.log | tail # empty is the pass condition
qmllint -I /usr/lib/qt6/qml sddm/solitude/*.qml # unqualified-access warnings for sddm/config/userModel are expected: SDDM injects them
```

`--verify-config` is strict on a Lua config: it rejects unknown config keys,
invalid dispatcher arguments, and unknown window-rule fields, and a clean run
prints `config ok`. The one gap is bind flags — a misspelled flag passes
silently — so those are worth an eye of your own.

## Not included

- **Fourteen bar modules.** Audio, network, Bluetooth, tray, power, weather,
  media, and the rest: specified above, not implemented. This file fixes the
  palette, geometry, and glyph vocabulary so whatever implements them lands in
  the right place.
- **A lock screen drawn by the shell.** Omarchy's provides one; vanilla
  Quickshell does not. This setup uses hyprlock instead, themed to match — see
  [Lock screen](#lock-screen). Notifications are covered — see
  [Notifications](#notifications) — but by dunst rather than by the shell.
- **The full keybinding set.** Only the subset that needs no Omarchy binary is
  in `desktop/hypr/solitude.lua`.

## Suspend on MacBookPro14,x

Closing the lid did not sleep this machine, it wedged it: screen dead, rails
still up, draining the battery flat until a held power button. Every suspend in
the journal reached `PM: suspend entry` and stopped there. Not once, in the
whole life of the install, was there a matching `PM: suspend exit`.

**The `thunderbolt` driver** — the Alpine Ridge NHI at `0000:06:00.0` — has a
`suspend_noirq` callback that never returns.

`macbook-suspend-fix.sh` installs the fix and the supporting quirks. It is
idempotent and refuses to run on other hardware:

```
sudo bash macbook-suspend-fix.sh
systemctl suspend
journalctl -k -b 0 | grep 'PM: suspend exit'
```

### Why it took so long to find

The noirq phase runs with interrupts off, the disk already suspended and the
console down, so a hang there leaves no evidence anywhere. Nothing reaches the
journal. `pm_trace` records no device, because it never gets to one. A heartbeat
writing to disk stops either way, since the disk is gone before the driver is.
Every wrong theory fit that silence exactly as well as the right one.

`/sys/power/pm_test` is what broke it open: it walks the suspend path to a
chosen depth and turns back after five seconds, so a **passing run resumes
itself** and can report from the far side. That makes bisection free.

| pm_test level, modules removed | result |
| --- | --- |
| `freezer` | PASS |
| `devices` | PASS |
| `platform` | HANG |
| `platform` − {brcmfmac, applespi, applesmc, thunderbolt, spi\_pxa2xx, hci\_uart} | PASS |
| `platform` − {brcmfmac} | HANG |
| `platform` − {thunderbolt, applespi, spi\_pxa2xx\_platform} | PASS |
| `platform` − {thunderbolt} | **PASS** |

One trap worth recording: `devices` passing while `platform` hangs does **not**
mean ACPI. `TEST_DEVICES` is checked immediately after `dpm_suspend_start()`,
but `TEST_PLATFORM` only after `dpm_suspend_late()` and `dpm_suspend_noirq()`
have also run. Two whole device phases live in that gap. Under `s2idle` the
platform hooks in there do nothing at all, and it still hung — so the level's
name points at the wrong subsystem.

A second trap: the trace shows `pcieport 0000:00:1d.0` taking 1,135,000 µs
against ~12,000 µs for everything else. That port carries the Wi-Fi, and it
looks damning. It is not — it logs the same figure on runs that pass, with
`brcmfmac` loaded. Slow is not the same as hanging.

### What the fix does

A `systemd-sleep` hook at `/usr/lib/systemd/system-sleep/mbp-thunderbolt`
unloads the driver before sleep and loads it after, taking the device out of the
PM path entirely.

Thunderbolt tunnelling — docks, eGPU, TB displays — is unavailable across a
suspend and returns afterwards. **USB-C is unaffected:** that port is driven by
`xhci_hcd` at `0000:07:00.0`, a different driver. Charging is the SMC's job and
never involved.

A cleaner fix may exist in the module's own options — `clx=0` disables low-power
states on the high-speed lanes, `host_reset=0` skips the host router reset —
either of which might let the driver survive suspend without being unloaded.
Untested here; each failed attempt costs a reboot.

### The rest of the script

None of these fixed suspend. All are correct for this hardware and worth having,
and the first two come from Omarchy's `install/hardware/apple/`.

| What | Why |
| --- | --- |
| `system-sleep/mbp-kbd-backlight` | `applespi` does not power the keyboard LED down, and `systemd-backlight@leds:…` only saves across a boot — so the keyboard stays lit for the whole suspend, drawing a few hundred mW against a machine meant to be sipping about a watt. The hook blanks it and restores the level on resume |
| `mbp-nvme-suspend-fix.service` | Apple's S3X NVMe controller does not return from D3cold, and root is on it |
| `modprobe.d/brcmfmac.conf` | Broadcom's firmware supplicant fails the WPA handshake against a WPA2/WPA3 transition-mode AP, which surfaces as a rejected password |
| `sddm.conf.d/10-wayland.conf` | SDDM defaults to `DisplayServer=x11`, and `-noreset` keeps that greeter's Xorg alive on vt2 all session, holding the i915 device alongside Hyprland. Needs `weston`. The Solitude theme is pure QML and renders identically |
| `sleep.conf.d/10-macbook.conf` | `s2idle`, which is what the working configuration was validated on. `deep` draws considerably less — worth trying, and keeping if it resumes |
| `logind.conf.d/10-lid.conf` | lid suspends again, on battery and on AC |

### Measuring the result

`scripts/battery-drain-check.sh` reports drain against a saved baseline:

```
bash battery-drain-check.sh --reset     # then UNPLUG, close the lid, wait
bash battery-drain-check.sh
```

Under ~0.5 %/hour is healthy. Over 3 %/hour means something is still awake —
check `journalctl -k -b 0 | grep 'PM: suspend'` for a matched entry/exit pair.
On AC it refuses to report, because charging makes the figure meaningless.

## Credit

The palette, the wallpapers, `tmux.conf`, and `alacritty.toml` come from
[Omarchy](https://omarchy.org/) (MIT). The island bar chrome and the
Arch-glyph button are local. The Apple NVMe and Broadcom Wi-Fi quirks in
`macbook-suspend-fix.sh` are adapted from Omarchy's
`install/hardware/apple/`; the Thunderbolt fix is local, and Omarchy has no
equivalent.
