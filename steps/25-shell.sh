#!/usr/bin/env bash
# Makes zsh the login shell.
#
# Runs after 20-link on purpose: flipping the shell before ~/.zshrc and
# ~/.p10k.zsh are in place would hand you a login shell with nothing to source.
#
# chsh rather than an `exec zsh` line in .bashrc — this writes the shell in
# /etc/passwd, so terminals, tmux and the SDDM session all start it, and .bashrc
# stays a real bash config for the times something calls sh.
#
# zsh itself, oh-my-zsh, powerlevel10k and the plugins are not this step's job:
# they come from packages/pacman.txt and 15-checkouts.sh.
head1 "shell"

WHO="$(id -un)"
ZSH_BIN="$(command -v zsh || true)"
CURRENT="$(getent passwd "$WHO" | cut -d: -f7)"

if [ -z "$ZSH_BIN" ]; then
    warn "zsh not installed — 10-packages installs it from packages/pacman.txt"
elif [ "$CURRENT" = "$ZSH_BIN" ]; then
    have "login shell is $ZSH_BIN"
elif ! grep -qxF "$ZSH_BIN" /etc/shells 2>/dev/null; then
    # chsh refuses a shell that is not listed, and the zsh package adds it.
    warn "$ZSH_BIN is not in /etc/shells — chsh would refuse it"
else
    need_sudo "chsh"
    if run sudo chsh -s "$ZSH_BIN" "$WHO"; then
        ok "$CURRENT -> $ZSH_BIN (takes effect on the next login)"
    else
        err "chsh -s $ZSH_BIN $WHO"
    fi
fi
