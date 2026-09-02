# Uncomment next line + add `zprof` at bottom of file to profile startup.
# zmodload zsh/zprof

# Powerlevel10k instant prompt. Must stay near the top of ~/.zshrc.
# Initialization code that may require console input (password prompts, [y/n]
# confirmations, etc.) must go above this block; everything else below.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# Amazon Q pre block. Keep at the top of this file.
[[ -f "${HOME}/Library/Application Support/amazon-q/shell/zshrc.pre.zsh" ]] && builtin source "${HOME}/Library/Application Support/amazon-q/shell/zshrc.pre.zsh"
# Fig pre block. Keep at the top of this file.
[[ -f "$HOME/.fig/shell/zshrc.pre.zsh" ]] && builtin source "$HOME/.fig/shell/zshrc.pre.zsh"
# If you come from bash you might have to change your $PATH.
# export PATH=$HOME/bin:/usr/local/bin:$PATH

# Path to your oh-my-zsh installation.
export ZSH="/Users/lvcasx1/.oh-my-zsh"

# Set name of the theme to load --- if set to "random", it will
# load a random theme each time oh-my-zsh is loaded, in which case,
# to know which specific one was loaded, run: echo $RANDOM_THEME
# See https://github.com/ohmyzsh/ohmyzsh/wiki/Themes
# ZSH_THEME="miloshadzic"
# ZSH_THEME="gnzh"
ZSH_THEME="powerlevel10k/powerlevel10k"

# Set list of themes to pick from when loading at random
# Setting this variable when ZSH_THEME=random will cause zsh to load
# a theme from this variable instead of looking in ~/.oh-my-zsh/themes/
# If set to an empty array, this variable will have no effect.
# ZSH_THEME_RANDOM_CANDIDATES=( "robbyrussell" "agnoster" )

# Uncomment the following line to use case-sensitive completion.
# CASE_SENSITIVE="true"

# Uncomment the following line to use hyphen-insensitive completion.
# Case-sensitive completion must be off. _ and - will be interchangeable.
# HYPHEN_INSENSITIVE="true"

# Uncomment the following line to disable bi-weekly auto-update checks.
# DISABLE_AUTO_UPDATE="true"

# Uncomment the following line to automatically update without prompting.
# DISABLE_UPDATE_PROMPT="true"

# Uncomment the following line to change how often to auto-update (in days).
# export UPDATE_ZSH_DAYS=13

# Uncomment the following line if pasting URLs and other text is messed up.
# DISABLE_MAGIC_FUNCTIONS=true

# Uncomment the following line to disable colors in ls.
# DISABLE_LS_COLORS="true"

# Uncomment the following line to disable auto-setting terminal title.
# DISABLE_AUTO_TITLE="true"

# Uncomment the following line to enable command auto-correction.
# ENABLE_CORRECTION="true"

# Uncomment the following line to display red dots whilst waiting for completion.
# COMPLETION_WAITING_DOTS="true"

# Uncomment the following line if you want to disable marking untracked files
# under VCS as dirty. This makes repository status check for large repositories
# much, much faster.
# DISABLE_UNTRACKED_FILES_DIRTY="true"
DISABLE_AUTO_UPDATE="true"
DISABLE_MAGIC_FUNCTIONS="true"
DISABLE_COMPFIX="true"

# Uncomment the following line if you want to change the command execution time
# stamp shown in the history command output.
# You can set one of the optional three formats:
# "mm/dd/yyyy"|"dd.mm.yyyy"|"yyyy-mm-dd"
# or set a custom format using the strftime function format specifications,
# see 'man strftime' for details.
# HIST_STAMPS="mm/dd/yyyy"

# Would you like to use another custom folder than $ZSH/custom?
# ZSH_CUSTOM=/path/to/new-custom-folder

# Cache completions aggressively
autoload -Uz compinit
if [ "$(date +'%j')" != "$(stat -f '%Sm' -t '%j' ~/.zcompdump 2>/dev/null)" ]; then
  compinit
else
  compinit -C
fi

# Which plugins would you like to load?
# Standard plugins can be found in ~/.oh-my-zsh/plugins/*
# Custom plugins may be added to ~/.oh-my-zsh/custom/plugins/
# Example format: plugins=(rails git textmate ruby lighthouse)
# Add wisely, as too many plugins slow down shell startup.
plugins=(
  git
  wd
  zsh-autosuggestions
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
#   export EDITOR='mvim'
# fi

# Compilation flags
# export ARCHFLAGS="-arch x86_64"

# Set personal aliases, overriding those provided by oh-my-zsh libs,
# plugins, and themes. Aliases can be placed here, though oh-my-zsh
# users are encouraged to define aliases within the ZSH_CUSTOM folder.
# For a full list of active aliases, run `alias`.
#
# Example aliases
alias zshconfig="nvim ~/.zshrc"
# alias ohmyzsh="mate ~/.oh-my-zsh"
export NVM_DIR="$HOME/.nvm"
# Eagerly add the default node version's bin to PATH so child processes
# (Claude Code hooks, subshells, etc.) can find `node` without nvm init.
# Cheap: one file read + one glob, no nvm.sh sourcing.
if [ -r "$NVM_DIR/alias/default" ]; then
  _nvm_default=$(<"$NVM_DIR/alias/default")
  if [ -d "$NVM_DIR/versions/node/v$_nvm_default/bin" ]; then
    _nvm_node_bin="$NVM_DIR/versions/node/v$_nvm_default/bin"
  else
    _nvm_matches=("$NVM_DIR"/versions/node/v"${_nvm_default}"*/bin(N/om))
    _nvm_node_bin="${_nvm_matches[1]}"
    unset _nvm_matches
  fi
  [ -n "$_nvm_node_bin" ] && export PATH="$_nvm_node_bin:$PATH"
  unset _nvm_default _nvm_node_bin
fi
# Lazy-load nvm itself. Sourcing nvm.sh eagerly was ~55% of zsh startup time.
# First call to `nvm` loads nvm + completions, then re-runs the cmd.
_nvm_lazy_load() {
  unset -f nvm 2>/dev/null
  [ -s "/opt/homebrew/opt/nvm/nvm.sh" ] && \. "/opt/homebrew/opt/nvm/nvm.sh"
  [ -s "/opt/homebrew/opt/nvm/etc/bash_completion.d/nvm" ] && \. "/opt/homebrew/opt/nvm/etc/bash_completion.d/nvm"
}
nvm() {
  _nvm_lazy_load
  nvm "$@"
}

tslogin() {
  tsh login --proxy=go.lemontech.house:443 --user="$1"
}

length() {
  echo -n "$1" | wc -c
}

ZSH_AUTOSUGGEST_BUFFER_MAX_SIZE="20"
ZSH_AUTOSUGGEST_USE_ASYNC=1

alias list="ls -l -a"
alias ls="eza --color=always --long --git --icons=always"
alias null="cat /dev/null"
alias generate_apikey="openssl rand -hex $1"
alias cat="ccat"
alias tree="find . -print | sed -e 's;[^/]*/;|____;g;s;____|; |;g'"
alias tsklogin="tsh kube login $1"
alias runmongo="docker run --rm -it -p 27017:27017 --name mongo mongo:latest"
alias clauderoot="claude --dangerously-skip-permissions"
alias routes="rails routes | fzf -e"
alias resetaudio="sudo killall coreaudiod"
alias spotify="spotify_player"
alias op="opencode"
# Add RVM to PATH for scripting. Make sure this is the last PATH variable change.
export PATH="$PATH:$HOME/.rvm/bin"
export PATH="/usr/local/opt/ruby/bin:$PATH"
# Hardcoded `brew --prefix openssl@1.1` path. Was forking brew on every shell start (~1.2s).
export RUBY_CONFIGURE_OPTS="--with-openssl-dir=/opt/homebrew/opt/openssl@1.1"
export PATH="/opt/homebrew/opt/python@3.13/libexec/bin:$PATH"
export PATH="$PATH:/Applications/WezTerm.app/Contents/MacOS"
export PATH="$PATH:/Applications/WebStorm.app/Contents/MacOS"

test -e "${HOME}/.iterm2_shell_integration.zsh" && source "${HOME}/.iterm2_shell_integration.zsh"

export GOPATH=$HOME/go
export PATH=$PATH:$GOPATH/bin
export PATH=$PATH:/Users/lvcasx1/.spicetify
# Dropped duplicate `/usr/local/opt/python@3.13` (Intel path); ARM uses /opt/homebrew above.

# Fig post block. Keep at the bottom of this file.
[[ -f "$HOME/.fig/shell/zshrc.post.zsh" ]] && builtin source "$HOME/.fig/shell/zshrc.post.zsh"

# Amazon Q post block. Keep at the bottom of this file.
[[ -f "${HOME}/Library/Application Support/amazon-q/shell/zshrc.post.zsh" ]] && builtin source "${HOME}/Library/Application Support/amazon-q/shell/zshrc.post.zsh"
# Dropped duplicate `source ~/zsh-syntax-highlighting/...`; oh-my-zsh plugin loads it.

[ -f ~/.fzf.zsh ] && source ~/.fzf.zsh

# CLI Frontend Generator
export PATH="$PATH:/Users/lvcasx1/.local/bin"

# Added by Antigravity
export PATH="/Users/lvcasx1/.antigravity/antigravity/bin:$PATH"

# Adds VITASDK
export VITASDK=/usr/local/vitasdk
export PATH=$VITASDK/bin:$PATH # Add VITASDK to PATH

# bun completions
[ -s "/Users/lvcasx1/.bun/_bun" ] && source "/Users/lvcasx1/.bun/_bun"

# bun
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"

# devkitpro
export DEVKITPRO=/opt/devkitpro
export DEVKITARM="${DEVKITPRO}/devkitARM"
export DEVKITPPC="${DEVKITPRO}/devkitPPC"
export PATH="${DEVKITPRO}/tools/bin:${PATH}"

# pnpm
export PNPM_HOME="/Users/lvcasx1/Library/pnpm"
case ":$PATH:" in
*":$PNPM_HOME:"*) ;;
*) export PATH="$PNPM_HOME:$PATH" ;;
esac
# pnpm end

# Powerlevel10k user config — generated by `p10k configure` on first run.
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh

# BasicTeX / pdflatex
export PATH="/usr/local/texlive/2026basic/bin/universal-darwin:$PATH"
