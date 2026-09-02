# hypr-solitude

Takes a minimal Arch install to this desktop — Hyprland, Quickshell, and the
whole shell/editor/terminal setup around it — in one run.

```sh
git clone <this-repo> ~/hypr-solitude
cd ~/hypr-solitude
./install.sh --dry-run   # read it first
./install.sh
```

Then log out and back in. SDDM is enabled but not started, so it takes over on
the next boot rather than pulling the VT out from under the install.

For the palette, geometry and the reasoning behind the look, see
[docs/design.md](docs/design.md).

## What it does

Steps live in `steps/` and run in filename order. Each is sourced by
`install.sh`, so they share the helpers in `lib/common.sh` and one sudo
timestamp. All of them are re-runnable: a second run reports `have` and changes
nothing.

| Step | What |
| --- | --- |
| `10-packages` | `packages/pacman.txt` via pacman, then builds `yay` if absent and does `packages/aur.txt` |
| `20-link` | Deploys everything in `manifest.conf` into `$HOME` and `$XDG_CONFIG_HOME` |
| `30-services` | Enables NetworkManager, iwd, bluetooth, power-profiles-daemon, fstrim, sddm, and the user units |
| `40-sddm` | Installs the greeter theme under `/usr/share` and puts SDDM on Wayland |
| `50-themes` | GTK to dark, builds the Telegram theme, checks Neovim's external tools |
| `60-hardware` | MacBookPro14,x suspend/power fixes — gated on the model and confirmed before applying |

```sh
./install.sh --dry-run       # print what would happen, touch nothing
./install.sh --yes           # take the default on every prompt
./install.sh --only 20,40    # run just those steps
./install.sh --list          # show the steps and stop
```

It refuses to run as root. Steps that need root call `sudo` themselves —
running the whole thing as root would leave everything it writes into `$HOME`
owned by root.

## The manifest

`manifest.conf` is one line per deployed path, and the prefix decides where it
lands: `home/X` → `$HOME/X`, `config/X` and `desktop/X` → `$XDG_CONFIG_HOME/`.
Three modes, because not everything can be a symlink:

| Mode | Behaviour | For |
| --- | --- | --- |
| `link` | Symlink into the repo. Editing the file in `~` edits the repo — the point of the thing. | Almost everything |
| `render` | Copy, substituting `@HOME@`. | Formats with no variable expansion of their own: `hyprlock.conf`, `hyprpaper.conf`, yazi's `theme.toml`, each of which needs an absolute path a symlink cannot carry |
| `once` | Render only if the target is absent, then never touch it. | `hyprland.lua`, the entry point where machine-local lines go |

A directory entry links as a whole directory, so files added inside it later
appear here on their own. A file entry links alone — use that for a directory
the app also fills with its own state.

Anything real already sitting at a target is moved to
`~/.hypr-solitude-backup/<timestamp>/` before the link is made. Nothing is
deleted.

### What stays machine-local

`~/.config/hypr/monitors.lua` is written by the bar's Display panel when you
pick a scale, so it is seeded once with a sane default and then left alone. It
has to exist before Hyprland first reads the config, because `hyprland.lua`
requires it.

## Layout

```
install.sh          entry point
manifest.conf       what gets deployed where
lib/common.sh       logging, link/render, sudo handling
packages/           pacman.txt, aur.txt
steps/              the six steps above
home/               dotfiles for $HOME — zsh, git, agents
config/             $XDG_CONFIG_HOME — nvim, tmux, yazi, ghostty, git
desktop/            hypr, quickshell, alacritty, dunst
backgrounds/        wallpapers, linked to ~/.config/hypr/backgrounds
sddm/               greeter theme, copied to /usr/share
telegram/           build.py + palette; the built theme is not tracked
scripts/            standalone tools, see below
docs/design.md      the look, and why
```

## Scripts

Each runs on its own and none of them need the installer.

| Script | What |
| --- | --- |
| `scripts/nvim-deps.sh` | Everything Neovim shells out to. `--check` reports without installing |
| `scripts/macbook-suspend-fix.sh` | The MacBookPro14,x fixes `60-hardware` applies |
| `scripts/battery-drain-check.sh` | Drain against a saved baseline: `--reset`, unplug, wait, re-run |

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
prints `config ok`. The one gap is bind flags — a misspelled flag passes
silently — so those are worth an eye of your own.

## Not included

- **Fourteen bar modules.** Audio, network, Bluetooth, tray, power, weather,
  media and the rest are specified in [docs/design.md](docs/design.md) but not
  implemented. Expect a correct-looking bar with an empty right section.
- **Secrets.** Nothing credential-shaped is tracked. See `.gitignore`.
- **The full keybinding set.** Only the subset that needs no Omarchy binary.
