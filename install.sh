#!/usr/bin/env bash
#
# install.sh — take a minimal Arch install to this desktop, in one run.
#
#   ./install.sh                  everything
#   ./install.sh --dry-run        print what would happen, touch nothing
#   ./install.sh --yes            do not ask; take the default on every prompt
#   ./install.sh --only 20,40     run just those steps (by number or name)
#   ./install.sh --list           show the steps and stop
#
# Steps live in steps/ and run in filename order. Each is sourced, not
# executed, so they share the helpers and the sudo timestamp. They are written
# to be re-runnable: a second run reports "have" and changes nothing.
#
# Not run as root. Steps that need it call sudo themselves — running the whole
# thing as root would leave every file it writes into $HOME owned by root.

set -uo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
STAMP="$(date +%Y%m%d-%H%M%S)"
DRY_RUN=0
ASSUME_YES=0
ONLY=""
export REPO_ROOT XDG_CONFIG_HOME STAMP DRY_RUN ASSUME_YES

# shellcheck source=lib/common.sh
. "$REPO_ROOT/lib/common.sh"

usage() { sed -n '2,18p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0; }

while [ $# -gt 0 ]; do
    case "$1" in
        -n|--dry-run) DRY_RUN=1 ;;
        -y|--yes)     ASSUME_YES=1 ;;
        --only)       shift; ONLY="${1:-}" ;;
        --list)       for s in "$REPO_ROOT"/steps/*.sh; do printf '  %s\n' "$(basename "$s" .sh)"; done; exit 0 ;;
        -h|--help)    usage ;;
        *) die "unknown option: $1" ;;
    esac
    shift
done

[ "$(id -u)" -eq 0 ] && die "do not run as root — steps call sudo where they need it"
is_arch || die "this installer is Arch-only (no pacman found)"

selected() {
    [ -z "$ONLY" ] && return 0
    local name="$1"
    IFS=',' read -ra want <<< "$ONLY"
    for w in "${want[@]}"; do
        [[ "$name" == "$w"* || "$name" == *"$w"* ]] && return 0
    done
    return 1
}

printf '%shypr-solitude%s  %s\n' "$C_BOLD" "$C_RESET" "$REPO_ROOT"
[ "$DRY_RUN" -eq 1 ] && printf '%sdry run — nothing will be changed%s\n' "$C_YELLOW" "$C_RESET"

ran=0
for step in "$REPO_ROOT"/steps/*.sh; do
    name="$(basename "$step" .sh)"
    selected "$name" || continue
    # shellcheck source=/dev/null
    . "$step"
    ran=$((ran + 1))
done

[ "$ran" -eq 0 ] && die "no steps matched --only '$ONLY'"

head1 "done"
cat <<'NOTE'
  Log out and back in for the shell and session to pick everything up.
  SDDM is enabled but not started; it takes over on the next boot.

  Worth checking afterwards:
    Hyprland --verify-config -c ~/.config/hypr/hyprland.lua
    scripts/nvim-deps.sh --check
NOTE
