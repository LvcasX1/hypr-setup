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
| **Bar** | Quickshell island bar — Arch menu, workspaces, clock, tray |
| **Greeter** | SDDM on Wayland with the Solitude QML theme |
| **Lock / idle** | hyprlock + hypridle, themed to match |
| **Terminal** | Alacritty, with the palette as ANSI slots 0–15 so tmux and the prompt inherit it |
| **Shell** | zsh + oh-my-zsh + Powerlevel10k, repainted in Solitude |
| **Editor** | Neovim (LazyVim) with the Solitude colorscheme, and every external tool Mason needs |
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
| **20-link** | Deploys every entry in `manifest.conf` into `$HOME` and `$XDG_CONFIG_HOME` |
| **30-services** | Enables NetworkManager, iwd, bluetooth, power-profiles-daemon, fstrim, SDDM and the user units |
| **40-sddm** | Installs the greeter theme under `/usr/share` and puts SDDM on Wayland |
| **50-themes** | Sets GTK to dark and checks Neovim's external tools |
| **60-hardware** | MacBookPro14,x suspend and power fixes — gated on the model, and confirmed before applying |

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

Three modes, because not everything can be a symlink:

| Mode | Behaviour | Used for |
| --- | --- | --- |
| **link** | Symlink into the repo. Editing the file in `~` edits the repo — that is the point. | Almost everything |
| **render** | Copy, substituting `@HOME@`. | Formats with no variable expansion of their own — `hyprlock.conf`, `hyprpaper.conf`, yazi's `theme.toml`, each needing an absolute path a symlink cannot carry |
| **once** | Write only if the target is absent, then never touch it again. | `hyprland.lua`, the entry point where your machine-local lines live |

A directory entry links as a whole directory, so files added inside it later
show up here on their own. A file entry links alone — use that for a directory
the app also fills with its own state.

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
steps/                the seven steps above

home/                 dotfiles for $HOME — zsh, git, agents, ~/.local/bin
config/               $XDG_CONFIG_HOME — nvim, tmux, yazi, ghostty, git, systemd
desktop/              hypr, quickshell, alacritty, dunst
backgrounds/          wallpapers, linked to ~/.config/hypr/backgrounds
sddm/                 greeter theme, copied to /usr/share

scripts/              standalone tools
docs/design.md        the look, and why
```

---

## Scripts

Each runs on its own; none of them need the installer.

| Script | What |
| --- | --- |
| `scripts/nvim-deps.sh` | Everything Neovim shells out to. `--check` reports without installing |
| `scripts/macbook-suspend-fix.sh` | The MacBookPro14,x fixes that `60-hardware` applies |
| `scripts/battery-drain-check.sh` | Drain against a saved baseline: `--reset`, unplug, wait, re-run |
| `p10k-solitude-colors` | Repaints `~/.p10k.zsh` in the Solitude palette after `p10k configure` resets it. Linked into `~/.local/bin`, aliased as `p10ktheme` |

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

- **Fourteen bar modules.** Audio, network, Bluetooth, tray, power, weather,
  media and the rest are specified in [docs/design.md](docs/design.md) but not
  implemented. Expect a correct-looking bar with an empty right section.
- **Secrets.** Nothing credential-shaped is tracked — no SSH keys, no
  `gh` token, no Claude credentials. See [After the install](#after-the-install)
  for the three things you do by hand, and `.gitignore` for what is blocked.
- **The full keybinding set.** Only the subset that needs no Omarchy binary.
