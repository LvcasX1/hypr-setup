# PATH.
# Must be set here, not just inherited: ~/.local/bin reaches the environment
# only via /etc/profile, which /etc/zsh/zprofile sources for *login* shells
# only. Non-login interactive shells therefore had no ~/.local/bin, so claude,
# deja and p10k-solitude-colors were "command not found". Safe above the
# instant prompt block -- assignments print nothing to the console.
# bun keeps `bun add -g` binaries in $BUN_INSTALL/bin. Pin BUN_INSTALL: left
# unset, the Arch build derives it from the XDG cache and drops binaries in
# ~/.cache/.bun/bin, where anything treating ~/.cache as disposable may delete
# them.
export BUN_INSTALL="$HOME/.bun"

typeset -U path PATH                       # drop duplicate entries
for _d in "$HOME/.local/bin" "$HOME/bin" "$BUN_INSTALL/bin"; do
  [[ -d $_d ]] && path=("$_d" $path)
done
unset _d
export PATH

# Auto-launch tmux for interactive shells.
# Kept ABOVE the p10k instant prompt block: tmux takes over the terminal, and
# starting it after instant prompt has painted causes a prompt flash and can
# trip p10k's "console output during initialization" warning.
#
# The guards keep the takeover to real human terminals. Tools that snapshot the
# shell with `zsh -i -c ...` -- Claude Code among them -- get an interactive
# shell without a usable terminal; unguarded, `tmux attach` there either hangs
# forever holding the pty or dies with "open terminal failed: not a terminal",
# and the command it was asked to run never executes.
if [[ -o interactive ]] \
  && [[ -z $TMUX && -z $CLAUDECODE && -z $ZSH_EXECUTION_STRING ]] \
  && [[ -t 0 && -t 1 ]] \
  && command -v tmux &>/dev/null; then
  tmux attach-session -t default || tmux new-session -s default
fi

# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
# Initialization code that may require console input (password prompts, [y/n]
# confirmations, etc.) must go above this block; everything else may go below.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# If you come from bash you might have to change your $PATH.
# export PATH=$HOME/bin:$HOME/.local/bin:/usr/local/bin:$PATH

# Path to your Oh My Zsh installation.
export ZSH="$HOME/.oh-my-zsh"

# Set name of the theme to load --- if set to "random", it will
# load a random theme each time Oh My Zsh is loaded, in which case,
# to know which specific one was loaded, run: echo $RANDOM_THEME
# See https://github.com/ohmyzsh/ohmyzsh/wiki/Themes
# ZSH_THEME="robbyrussell"
# ZSH_THEME="gnzh"
ZSH_THEME="powerlevel10k/powerlevel10k"

# Set list of themes to pick from when loading at random
# Setting this variable when ZSH_THEME=random will cause zsh to load
# a theme from this variable instead of looking in $ZSH/themes/
# If set to an empty array, this variable will have no effect.
# ZSH_THEME_RANDOM_CANDIDATES=( "robbyrussell" "agnoster" )

# Uncomment the following line to use case-sensitive completion.
# CASE_SENSITIVE="true"

# Uncomment the following line to use hyphen-insensitive completion.
# Case-sensitive completion must be off. _ and - will be interchangeable.
# HYPHEN_INSENSITIVE="true"

# Uncomment one of the following lines to change the auto-update behavior
# zstyle ':omz:update' mode disabled  # disable automatic updates
# zstyle ':omz:update' mode auto      # update automatically without asking
# zstyle ':omz:update' mode reminder  # just remind me to update when it's time

# Uncomment the following line to change how often to auto-update (in days).
# zstyle ':omz:update' frequency 13

# Uncomment the following line if pasting URLs and other text is messed up.
# DISABLE_MAGIC_FUNCTIONS="true"

# Uncomment the following line to disable colors in ls.
# DISABLE_LS_COLORS="true"

# Uncomment the following line to disable auto-setting terminal title.
# DISABLE_AUTO_TITLE="true"

# Uncomment the following line to enable command auto-correction.
# ENABLE_CORRECTION="true"

# Uncomment the following line to display red dots whilst waiting for completion.
# You can also set it to another string to have that shown instead of the default red dots.
# e.g. COMPLETION_WAITING_DOTS="%F{yellow}waiting...%f"
# Caution: this setting can cause issues with multiline prompts in zsh < 5.7.1 (see #5765)
# COMPLETION_WAITING_DOTS="true"

# Uncomment the following line if you want to disable marking untracked files
# under VCS as dirty. This makes repository status check for large repositories
# much, much faster.
# DISABLE_UNTRACKED_FILES_DIRTY="true"
DISABLE_AUTO_UPDATE="true"
DISABLE_MAGIC_FUNCTIONS="true"
ZSH_DISABLE_COMPFIX="true"

# Uncomment the following line if you want to change the command execution time
# stamp shown in the history command output.
# You can set one of the optional three formats:
# "mm/dd/yyyy"|"dd.mm.yyyy"|"yyyy-mm-dd"
# or set a custom format using the strftime function format specifications,
# see 'man strftime' for details.
# HIST_STAMPS="mm/dd/yyyy"

# Would you like to use another custom folder than $ZSH/custom?
# ZSH_CUSTOM=/path/to/new-custom-folder
#
# Completions are initialized by oh-my-zsh.sh below, which already caches
# aggressively: it rebuilds the dump only when the omz revision or $fpath
# changes, then zrecompiles it. A manual compinit here ran it a second time
# against a second dump file, for ~2x the cost and no benefit.

# Which plugins would you like to load?
# Standard plugins can be found in $ZSH/plugins/
# Custom plugins may be added to $ZSH_CUSTOM/plugins/
# Example format: plugins=(rails git textmate ruby lighthouse)
# Add wisely, as too many plugins slow down shell startup.
plugins=(
  git
  wd
  deja
  zsh-syntax-highlighting
)

source $ZSH/oh-my-zsh.sh

# User configuration

# export MANPATH="/usr/local/man:$MANPATH"

# You may need to manually set your language environment
# export LANG=en_US.UTF-8

# Preferred editor for local and remote sessions
# if [[ -n $SSH_CONNECTION ]]; then
#   export EDITOR='vim'
# else
#   export EDITOR='nvim'
# fi

# Compilation flags
# export ARCHFLAGS="-arch $(uname -m)"

# Set personal aliases, overriding those provided by Oh My Zsh libs,
# plugins, and themes. Aliases can be placed here, though Oh My Zsh
# users are encouraged to define aliases within a top-level file in
# the $ZSH_CUSTOM folder, with .zsh extension. Examples:
# - $ZSH_CUSTOM/aliases.zsh
# - $ZSH_CUSTOM/macos.zsh
# For a full list of active aliases, run `alias`.
#
# Example aliases
# alias zshconfig="mate ~/.zshrc"
# alias ohmyzsh="mate ~/.oh-my-zsh"

# ---------------------------------------------------------------------------
# Aliases
# Must stay below `source $ZSH/oh-my-zsh.sh` so these win over Oh My Zsh's own
# definitions (it ships its own `ls`).
# ---------------------------------------------------------------------------

# Config
alias zshconfig="nvim ~/.zshrc"

# Listing
alias ls="eza --color=always --long --git --icons=always"

# Docker one-shots
alias run-mongo="docker run --rm -d -p 2701:2701 --name mongo mongo:latest"
alias run-redis="docker run --rm -d -p 6379:6379 --name redis redis:latest"

# Solitude
# Repaint ~/.p10k.zsh in the Solitude palette. Run after `p10k configure`,
# which rewrites the file with its own bright 256-colors. Idempotent.
# Palette: ~/dotfiles/hypr-solitude/README.md
alias p10ktheme="p10k-solitude-colors && exec zsh"

# To customize prompt, run `p10k configure` or edit ~/.p10k.zsh.
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh



if [[ -r "$HOME/.local/share/deja/init.zsh" ]]; then
  source "$HOME/.local/share/deja/init.zsh"
else
  eval "$(deja init zsh)"
fi
