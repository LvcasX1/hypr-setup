#!/usr/bin/env bash
# Installs everything config/nvim needs from outside itself.
#
#   ./nvim-deps.sh          # install what's missing
#   ./nvim-deps.sh --check  # report only, change nothing
#
# Neovim's own config is symlinked by install.sh; this covers the binaries it
# shells out to. Nearly all of it is Mason: Mason does not vendor toolchains,
# it drives npm/gem/go/unzip on the host, so a package whose backend is absent
# fails on every startup rather than once. That is the wall of errors on a
# fresh machine, and every entry below was derived from an actual failure in
# ~/.local/state/nvim/mason.log rather than guessed at.
set -euo pipefail

CHECK=0
[[ "${1:-}" == "--check" ]] && CHECK=1

# --------------------------------------------------------------- lazy.nvim
# git clones the plugins; curl and unzip are how Mason retrieves releases.
# unzip is easy to miss — only some Mason packages ship zips (stylua does),
# so its absence looks like one broken package rather than a missing tool.
CORE=(git curl unzip)

# ------------------------------------------------------------- treesitter
# Parsers are compiled on install, so a C compiler is not optional.
BUILD=(gcc make)

# -------------------------------------------------- Mason toolchain backends
# Grouped by the backend Mason invokes. Drop a line here only alongside the
# matching `{ import = "lazyvim.plugins.extras.lang.*" }` in
# config/nvim/lua/config/lazy.lua — otherwise Mason keeps asking for tools it
# can no longer build.
#
#   nodejs/npm -> vtsls, pyright, json-lsp, bash-language-server,
#                 dockerfile-language-server, docker-compose-language-service,
#                 markdownlint-cli2, markdown-toc
#   ruby (gem) -> ruby-lsp, rubocop, erb-formatter, erb-lint
#   go         -> gopls, gofumpt, goimports, golangci-lint
MASON=(nodejs npm ruby go)

# ----------------------------------------------------------- LazyVim runtime
# ripgrep and fd back the pickers. Without lazygit, LazyVim silently omits the
# <leader>gg binding — it guards on executable("lazygit"), so the key simply
# does not exist rather than erroring. wl-clipboard is what connects "+y to the
# system clipboard under Wayland; with no provider installed, yanking to + is a
# no-op and gives no hint why.
RUNTIME=(ripgrep fd lazygit wl-clipboard)

PKGS=("${CORE[@]}" "${BUILD[@]}" "${MASON[@]}" "${RUNTIME[@]}")

missing=()
for p in "${PKGS[@]}"; do
    pacman -Qq "$p" >/dev/null 2>&1 || missing+=("$p")
done

if [[ ${#missing[@]} -eq 0 ]]; then
    echo "all ${#PKGS[@]} dependencies present"
    exit 0
fi

echo "missing (${#missing[@]}/${#PKGS[@]}): ${missing[*]}"
if [[ $CHECK -eq 1 ]]; then
    exit 1
fi

sudo pacman -S --needed "${missing[@]}"

cat <<'EOF'

Done. Start nvim — Mason installs the rest from ensure_installed on its own.
Let it finish before quitting: interrupting leaves "Installation was aborted"
in the log, which reads like a real failure but is not one.

Verify with :checkhealth, or from a shell:
    grep ERROR ~/.local/state/nvim/mason.log | tail
EOF
