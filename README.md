# hypr-solitude

A complete Arch + Hyprland desktop — compositor, bar, greeter, shell, editor —
that installs itself in one run.

![The Solitude desktop: island bar, Solitude palette, hyprpaper wallpaper](docs/img/desktop.jpg)

---

## Install

```sh
git clone git@github.com:LvcasX1/hypr-setup.git ~/hypr-solitude
cd ~/hypr-solitude

./install.sh --dry-run    # see exactly what it would do
./install.sh              # do it
```

Log out and back in. SDDM is enabled but never started during the install, so
it takes over on the next boot instead of pulling the terminal out from under
you.

> **Safe to re-run.** Every step is idempotent. A second run reports `have` and
> changes nothing. Anything real already sitting where a config belongs is moved
> to `~/.hypr-solitude-backup/<timestamp>/` — nothing is ever deleted.

It refuses to run as root. Steps that need root call `sudo` themselves;
running the whole thing as root would leave everything it writes into `$HOME`
owned by root.

```sh
./install.sh --dry-run       # print what would happen, touch nothing
./install.sh --yes           # take the default on every prompt
./install.sh --only 20,40    # run just those steps
./install.sh --list          # show the steps and stop
```

---

## After the install

Everything above is config. These three are credentials, so they are
deliberately not in the repo and have to be done once by hand:

```sh
ssh-keygen -t ed25519 -C "you@example.com"   # then add the pubkey to GitHub
gh auth login                                # writes ~/.config/gh/hosts.yml
claude                                       # prompts to sign in on first run
```

`gh` needs no config from here. Its `config.yml` is stock — the only setting
that matters, `git_protocol`, is written per-host into `hosts.yml` alongside
the OAuth token when you log in, and that file must never be tracked.

---

## What you get

| | |
| --- | --- |
| **Compositor** | Hyprland, configured in Lua — 5/10 gaps, 2px 45° gradient borders, 6px superellipse rounding, no blur or shadow |
| **Bar** | Quickshell island bar — Arch menu, workspaces, clock, tray, AirPods, Tailscale, Bluetooth, network, audio, brightness, power |
| **Greeter** | SDDM on Wayland with the Solitude QML theme |
| **Lock / idle** | hyprlock + hypridle, themed to match |
| **Terminal** | Alacritty, with the palette as ANSI slots 0–15 so tmux and the prompt inherit it |
| **Shell** | zsh + oh-my-zsh + Powerlevel10k, repainted in Solitude |
| **Editor** | Neovim (LazyVim) with the Solitude colorscheme, and every external tool Mason needs |
| **Browser** | Zen, with the chrome repainted in the palette — see `config/zen/` |
| **Also** | tmux, yazi, dunst, hyprpaper, GTK dark, MacBook power fixes |

The full design reasoning — palette, geometry, why each choice — is in
[docs/design.md](docs/design.md).

---

## How it works

Steps live in `steps/` and run in filename order. `install.sh` sources them, so
they share the helpers in `lib/common.sh` and a single sudo timestamp.

| Step | What it does |
| --- | --- |
| **10-packages** | Installs `packages/pacman.txt`, builds `yay` if absent, then `packages/aur.txt` |
| **15-checkouts** | Clones oh-my-zsh, Powerlevel10k, zsh-syntax-highlighting and deja, then builds the deja binary |
| **16-librepods** | Clones and builds the librepods fork the bar's AirPods module reads |
| **20-link** | Deploys every entry in `manifest.conf` into `$HOME` and `$XDG_CONFIG_HOME` |
| **25-shell** | Makes zsh the login shell with `chsh`, after the shell config is linked |
| **30-services** | Enables NetworkManager, iwd, bluetooth, power-profiles-daemon, fstrim, tailscaled, SDDM and the user units |
| **40-sddm** | Installs the greeter theme under `/usr/share` and puts SDDM on Wayland |
| **45-zen** | Links the Solitude browser chrome into the live Zen profile |
| **50-themes** | Sets GTK to dark and checks Neovim's external tools |
| **60-hardware** | Installs the libinput override the touchpad's disable-while-typing needs, then the MacBookPro14,x suspend and power fixes — gated on the model, and confirmed before applying |

`45-zen` is a step and not a `manifest.conf` entry because a Firefox profile
directory carries a random prefix — `jy3xo4a5.Default (release)` — so the
target cannot be written down ahead of time. The step reads it out of
`~/.config/zen/installs.ini` and links `userChrome.css` and `user.js` into it.
On a fresh machine Zen has been installed but never started, so there is no
profile yet: the step runs it once headless to do its first-run setup, then
links into the profile that comes out. Nothing is left for you to do after
`./install.sh` — the browser is themed the first time you open it.

Two packages exist purely so the desktop reads as dark. `xdg-desktop-portal-gtk`
supplies the portal `Settings` interface that the Hyprland backend leaves out —
it is how a Wayland app asks whether the desktop is dark, and with nothing
answering, Zen and every GTK4 app come up with light chrome over dark content
regardless of `gsettings`. `gnome-themes-extra` supplies `Adwaita-dark` itself,
which `solitude.lua` has always named: GTK3 carries only plain Adwaita inside
the library, so without it the theme named is not the theme on disk.

`15-checkouts` runs before anything is linked for a reason: `.zshrc` does
`source $ZSH/oh-my-zsh.sh` and names `deja` and `zsh-syntax-highlighting` in
`plugins=()`. Link the shell config before those exist and every new zsh errors.

---

## Where things go

`manifest.conf` is one line per deployed path. The prefix decides the target:

| Prefix | Lands in |
| --- | --- |
| `home/X` | `$HOME/X` |
| `config/X` | `$XDG_CONFIG_HOME/X` |
| `desktop/hypr/X` | `$XDG_CONFIG_HOME/hypr/X` |

Four modes, because not everything can be a symlink:

| Mode | Behaviour | Used for |
| --- | --- | --- |
| **link** | Symlink into the repo. Editing the file in `~` edits the repo — that is the point. | Almost everything |
| **render** | Copy, substituting `@HOME@`. | Formats with no variable expansion of their own — `hyprlock.conf`, `hyprpaper.conf`, yazi's `theme.toml`, each needing an absolute path a symlink cannot carry |
| **once** | Write only if the target is absent, then never touch it again. | Nothing at the moment; kept for files an app rewrites at runtime |
| **replace** | Rewrite every run, moving whatever was there into the backup tree first. | `hyprland.lua`, the entry point the session will not start without |

A directory entry links as a whole directory, so files added inside it later
show up here on their own. A file entry links alone — use that for a directory
the app also fills with its own state.

**The hyprland entry point is replaced, not preserved.** `~/.config/hypr/hyprland.lua`
is rewritten from the repo on every run, and the file that was there is moved to
`~/.hypr-solitude-backup/<timestamp>/` — so a machine where Hyprland already
wrote its own starter config ends up on this one instead of quietly keeping the
default. A stray `hyprland.conf` beside it is moved aside for the same reason:
two entry points in one directory is not a thing to debug at a black screen.
Edits there will not survive a run; put machine-local lines in `monitors.lua`.

**One file stays yours.** `~/.config/hypr/monitors.lua` is rewritten by the
bar's Display panel whenever you pick a scale, so the installer seeds it once
with a sane default and then leaves it alone. It has to exist before Hyprland
first reads the config, because `hyprland.lua` requires it.

---

## Layout

```
install.sh            entry point
manifest.conf         what gets deployed where
lib/common.sh         logging, link/render, sudo handling
packages/             pacman.txt, aur.txt
steps/                the nine steps above

home/                 dotfiles for $HOME — zsh, git, agents, ~/.local/bin
config/               $XDG_CONFIG_HOME — nvim, tmux, yazi, ghostty, git, systemd
desktop/              hypr, quickshell, alacritty, dunst
backgrounds/          wallpapers, linked to ~/.config/hypr/backgrounds
sddm/                 greeter theme, copied to /usr/share
etc/                  files that belong outside $HOME, copied to /etc

scripts/              standalone tools
docs/design.md        the look, and why
```

---

## AirPods

The bar's AirPods module — battery for each pod and the case, the listening
modes, Conversation Awareness, One-Bud ANC, ear detection and case lid — is a
port of [thisisgm/omarchy-pods](https://github.com/thisisgm/omarchy-pods) (MIT)
into this shell's own components. The parsing lives in
`desktop/quickshell/pods.js`, the mark in `desktop/quickshell/AirPodsIcon.qml`,
and the module and its panel are in `shell.qml` next to Bluetooth.

The mark is drawn rather than typed, in three product outlines picked from the
model the daemon reports. They are Apple's outlines, taken from the upstream
plugin, which took them from the chapter navigation on apple.com/airpods — not
this repo's to license, and nothing here grants permission to reuse them.
AirPods, AirPods Pro and AirPods Max are trademarks of Apple Inc., which does
not sponsor or endorse any of this.

None of it comes from BlueZ, which exposes no `org.bluez.Battery1` for AirPods.
It comes from a daemon that speaks Apple's AAP protocol over L2CAP, and it has
to be *that* daemon: the `librepods` AUR package writes no status file and its
`librepods-ctl` carries only the four `noise:` verbs, so a panel reading it
would stay blank. `steps/16-librepods.sh` clones
[the fork](https://github.com/thisisgm/omarchy-pods/tree/main/daemon) at a
pinned tag into `~/.local/src/omarchy-pods`, builds it into `~/.local`, and
`30-services` enables the unit in `config/systemd/user`.

```sh
./install.sh --only 16                       # clone, build, install the daemon
systemctl --user status librepods            # it should be running
cat ~/.local/state/librepods/status.json     # one line of JSON when it is
```

The daemon writes that file on every change and removes it when it stops, so
the bar polls nothing: the file appearing is the daemon starting, its absence
is the daemon gone, and the module hides itself when there is nothing to say.
Left click opens the panel, right click cycles the listening mode.

If the AUR package is still installed, remove it — it puts a second `librepods`
and `librepods-ctl` on the system and a pacman upgrade would quietly win:

```sh
sudo pacman -R librepods
```

`-R`, not `-Rns`: the package's dependencies are this build's dependencies too,
and `-s` takes the ones nothing else pulls in — `qt6-connectivity` among them,
which is `libQt6Bluetooth.so.6` and the reason the daemon would then exit 127.
If that already happened, `sudo pacman -S --needed qt6-connectivity` puts it
back; `10-packages` installs it on a fresh machine either way.

---

## Tailscale

The bar's Tailscale module — connection state, the on/off switch, connection
switching, exit nodes including Mullvad regions, the machine list with per-
machine copy actions, and Taildrop — is a port of the first-party
`omarchy.tailscale` plugin from
[basecamp/omarchy](https://github.com/basecamp/omarchy) (MIT) into this shell's
own components. The parsing lives in `desktop/quickshell/tailscale.js`, the mark
in `desktop/quickshell/TailscaleIcon.qml`, and the service, the module and its
panel are in `shell.qml` next to Bluetooth — the same three-way split the
AirPods module uses.

The mark is drawn rather than typed because JetBrainsMono Nerd Font has no
Tailscale glyph at all: a 3×3 dot grid, the middle row and centre column solid,
which is the official silhouette. It takes a slash when Tailscale is off and a
badge when the machine has never been authorised.

Left click opens the panel, right click toggles the tailnet, middle click
refreshes. Inside the panel `j`/`k` or the arrows move, `enter` activates,
`c`/`n`/`d` copy the selected machine's IP, name and DNS name, `s` sends it
files, `t` toggles, `r` refreshes and `esc` closes.

```sh
quickshell ipc call tailscale status      # what the module thinks
quickshell ipc call tailscale toggle      # same as right-clicking it
quickshell ipc call panel open tailscale  # open the panel from a keybind
```

Everything that changes state — the switch included — needs this user to be the
tailscale *operator*, or every command comes back `Access denied`. The panel
says so and offers the one-click fix, which runs
`pkexec tailscale set --operator=$USER`:

```sh
sudo tailscale set --operator=$USER       # the same thing, without the panel
```

`pkexec` cannot ask for a password on its own — the prompt is a separate polkit
authentication agent, and with none registered it falls back to a textual one
and fails for want of a terminal. `polkit-kde-agent` was always in
`packages/pacman.txt` and nothing ever started it; `solitude.lua` starts it now,
alongside hyprpaper and the bar.

Taildrop is the 󰒊 button on a machine row. `home/.local/bin/tailscale-send`
does the sending, and `tailscale-receive.service` saves what arrives into
`~/Downloads` and announces it with a click-to-open notification. Files land in
a staging directory first and are moved into place with `link(2)`, so nothing
can take a name in the gap between choosing one and using it.

Three of Omarchy's own commands have no counterpart here and are replaced rather
than ported: `omarchy-launch-browser` becomes `xdg-open`,
`omarchy-notification-send` becomes `dunstify`, and `omarchy-file-select` — which
drives the XDG portal's FileChooser from Python — becomes whichever of `zenity`,
`kdialog` or `yazi` is installed, since this machine has neither a portal that
implements FileChooser nor `python-gobject`. Out of the box that is yazi, in an
alacritty window: space marks extra files, enter sends them.

---


## Scripts

Each runs on its own; none of them need the installer.

| Script | What |
| --- | --- |
| `scripts/nvim-deps.sh` | Everything Neovim shells out to. `--check` reports without installing |
| `scripts/macbook-suspend-fix.sh` | The MacBookPro14,x fixes that `60-hardware` applies |
| `scripts/battery-drain-check.sh` | Drain against a saved baseline: `--reset`, unplug, wait, re-run |
| `p10k-solitude-colors` | Repaints `~/.p10k.zsh` in the Solitude palette after `p10k configure` resets it. Linked into `~/.local/bin`, aliased as `p10ktheme` |
| `tailscale-send` | Taildrop: `tailscale-send <machine> [file...]`. With no files it opens a picker. Linked into `~/.local/bin`, called by the bar's Tailscale panel |
| `tailscale-receive` | Taildrop, inbound: saves to `~/Downloads` and notifies. Linked into `~/.local/bin`, run by `tailscale-receive.service`; `--once` does one delivery |

---

## Checking your work

```sh
./install.sh --dry-run                          # everything, without doing it
Hyprland --verify-config -c ~/.config/hypr/hyprland.lua
scripts/nvim-deps.sh --check
quickshell -p ~/.config/quickshell/shell.qml    # expect "Configuration Loaded"
grep ERROR ~/.local/state/nvim/mason.log | tail # empty is the pass condition
```

`--verify-config` is strict on a Lua config: it rejects unknown config keys,
invalid dispatcher arguments and unknown window-rule fields, and a clean run
prints `config ok`. Its one gap is bind flags — a misspelled flag passes
silently — so those are worth an eye of your own.

---

## Not included

- **Six bar modules.** Weather, media, keyboard layout, system update, the
  centre indicator row and Agents are specified in
  [docs/design.md](docs/design.md) but not implemented. The rest of the right
  section — tray, AirPods, Tailscale, Bluetooth, network, audio, brightness,
  power — is there.
- **Secrets.** Nothing credential-shaped is tracked — no SSH keys, no
  `gh` token, no Claude credentials. See [After the install](#after-the-install)
  for the three things you do by hand, and `.gitignore` for what is blocked.
- **The full keybinding set.** Only the subset that needs no Omarchy binary.
