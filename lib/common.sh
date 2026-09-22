# shellcheck shell=bash
# Shared helpers. Sourced by install.sh and every step; not executable itself.
#
# Steps run under `set -uo pipefail` from install.sh, deliberately without -e:
# a step that cannot do one thing should say so and carry on rather than take
# the whole run down with it. Anything genuinely fatal calls die().

if [ -t 1 ]; then
    C_RESET=$'\033[0m'; C_DIM=$'\033[2m'; C_GREEN=$'\033[32m'
    C_YELLOW=$'\033[33m'; C_RED=$'\033[31m'; C_BOLD=$'\033[1m'
else
    C_RESET=""; C_DIM=""; C_GREEN=""; C_YELLOW=""; C_RED=""; C_BOLD=""
fi

head1() { printf '\n%s%s%s\n' "$C_BOLD" "$*" "$C_RESET"; }
ok()    { printf '  %sok%s     %s\n' "$C_GREEN" "$C_RESET" "$*"; }
have()  { printf '  %shave%s   %s\n' "$C_DIM" "$C_RESET" "$*"; }
warn()  { printf '  %swarn%s   %s\n' "$C_YELLOW" "$C_RESET" "$*"; }
err()   { printf '  %sfail%s   %s\n' "$C_RED" "$C_RESET" "$*" >&2; }
die()   { err "$*"; exit 1; }

# Set by install.sh; defaulted so a step can also be run on its own.
: "${REPO_ROOT:="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"}"
: "${XDG_CONFIG_HOME:="$HOME/.config"}"
: "${DRY_RUN:=0}"
: "${ASSUME_YES:=0}"

run() {
    if [ "$DRY_RUN" -eq 1 ]; then
        printf '  %sdry%s    %s\n' "$C_DIM" "$C_RESET" "$*"
        return 0
    fi
    "$@"
}

have_cmd() { command -v "$1" >/dev/null 2>&1; }
is_arch()  { have_cmd pacman; }

# Root is taken per-step via sudo rather than by running the whole installer as
# root — otherwise every file this thing writes into $HOME lands owned by root.
need_sudo() {
    have_cmd sudo || die "sudo is required"
    if [ "$DRY_RUN" -eq 0 ] && ! sudo -n true 2>/dev/null; then
        printf '  %s→%s     sudo password needed for: %s\n' "$C_DIM" "$C_RESET" "$1"
        sudo -v || die "sudo failed"
    fi
}

confirm() {
    [ "$ASSUME_YES" -eq 1 ] && return 0
    [ "$DRY_RUN" -eq 1 ] && return 0
    local reply
    printf '  %s?%s      %s [y/N] ' "$C_YELLOW" "$C_RESET" "$1"
    read -r reply </dev/tty || return 1
    [[ "$reply" =~ ^[Yy] ]]
}

# stash <target>
# Moves whatever is at <target> into this run's backup tree, mirroring its path
# under ~/.hypr-solitude-backup/<timestamp>/. Nothing the installer displaces is
# ever deleted, so a bad run is always undoable by hand. A no-op if the target
# is absent, which is what lets callers put it in front of a write
# unconditionally.
stash() {
    local dest="$1" pretty="${1/#$HOME/\~}"

    [ -e "$dest" ] || [ -L "$dest" ] || return 0

    local backup="$HOME/.hypr-solitude-backup/$STAMP"
    run mkdir -p "$backup$(dirname "${dest#"$HOME"}")"
    run mv "$dest" "$backup${dest#"$HOME"}" || { err "$pretty: could not back up"; return 1; }
    warn "$pretty backed up"
}

# link <source-in-repo> <target>
# Idempotent. Anything real in the way is moved aside, never deleted.
link() {
    local src="$REPO_ROOT/$1" dest="$2"
    local pretty="${dest/#$HOME/\~}"

    [ -e "$src" ] || { warn "$pretty (missing in repo: $1)"; return 1; }

    if [ -L "$dest" ] && [ "$(readlink -f "$dest")" = "$(readlink -f "$src")" ]; then
        have "$pretty"; return 0
    fi

    stash "$dest" || return 1

    run mkdir -p "$(dirname "$dest")"
    if run ln -s "$src" "$dest"; then ok "$pretty"; else err "$pretty"; return 1; fi
}
