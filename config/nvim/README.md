# nvim

LazyVim, themed in [Solitude](../../hypr-solitude/README.md) — the same palette
the bar, Alacritty, yazi and tmux run.

## Layout

```
init.lua                    bootstraps lua/config/lazy.lua and nothing else
lua/config/                 lazy.lua (spec + extras), options, keymaps, autocmds
lua/plugins/                one file per override
colors/solitude.lua         `:colorscheme solitude` entry point
lua/solitude/palette.lua    the sixteen slots + the few fills an editor needs
lua/solitude/init.lua       every highlight group
lua/solitude/lualine.lua    the mode table lualine's `auto` cannot infer
```

## The theme

Solitude is **not a plugin here**, and deliberately so: it is one of this
repo's files, the same way `Solitude.tmTheme` sits next to yazi's `theme.toml`
rather than being fetched from anywhere. The config directory is always on the
runtimepath, so `colors/solitude.lua` resolves with nothing to clone, nothing
to pin in `lazy-lock.json`, and no upstream that can drift away from the
palette the rest of the desktop is running.

nvim is the one place the theme cannot be written in ANSI slots the way tmux
and yazi are — floats, diff fills and diagnostics need colours the sixteen
don't cover — so `palette.lua` writes the ramp out in hex and adds exactly five
derived values: an indent guide between `lineHighlight` and `selection`, and
four diff fills, the palette's two directions darkened until foreground still
reads on top. Everything else is a slot.

Three rules carry the file:

1. **Lightness is the signal.** Keywords take the brightest slot because they
   are a line's skeleton; comments take the dimmest thing that is still text
   because they are the part you may skip. Strings sit just under plain text,
   types sit ambient, functions one step above. Syntax comes out as texture
   rather than colour — the same assignment the tmTheme makes, so a file looks
   the same in a yazi preview and in a buffer.
2. **`urgent` `#de6145` means wrong, and only wrong.** Errors, deleted lines,
   a broken symlink. Not jump labels (those take the warm neutral `#c9c2b4`),
   not "modified", not the mode block. The moment it starts meaning "look
   here" it stops meaning "this is broken".
3. **Dark ink on a light slab, never light text on a mid-slate fill.**
   `PmenuSel`, `TabLineSel`, picker titles and the lualine mode block are all
   `#101315` on the accent — the same pair every selected chrome on the
   desktop uses.

Modes follow yazi's `[mode]` reasoning: normal on the accent, insert on the
brightest slot, visual on `bright_foreground`, and **replace** on `urgent` —
the one mode that overwrites, given the slot yazi gives `unset` for the same
reason.

## Requirements

Beyond Neovim ≥ 0.10 and a Nerd Font (`JetBrainsMono Nerd Font`, as everywhere
else in this repo):

| Tool | Needed for |
| --- | --- |
| `git`, `make`, `gcc` | lazy.nvim, treesitter parsers |
| `ripgrep` | telescope live grep |
| `fd` | telescope `find_files` — `lua/plugins/telescope.lua` names it directly |
| `unzip` | Mason packages shipped as zips (stylua) |
| `nodejs`, `npm` | Mason's node-based servers (`bash-language-server`, ts) |
