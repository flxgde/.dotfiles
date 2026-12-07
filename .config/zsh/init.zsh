# ── Zinit (plugin manager) ────────────────────────────────────
ZINIT_HOME="${XDG_DATA_HOME:-${HOME}/.local/share}/zinit/zinit.git"
if [[ ! -d "$ZINIT_HOME" ]]; then
  mkdir -p "$(dirname "$ZINIT_HOME")"
  git clone https://github.com/zdharma-continuum/zinit.git "$ZINIT_HOME"
fi
source "${ZINIT_HOME}/zinit.zsh"

# Completions + syntax highlighting + autosuggestions (turbo-loaded)
zinit wait lucid for \
  atinit"autoload -Uz compinit && compinit -C" \
  zdharma-continuum/fast-syntax-highlighting \
  atload"_zsh_autosuggest_start" \
  zsh-users/zsh-autosuggestions \
  blockf atpull'zinit creinstall -q .' \
  zsh-users/zsh-completions

# Oh-My-Zsh git plugin + lib
zinit wait lucid for \
  OMZL::git.zsh \
  OMZP::git

# FZF + Ctrl-R history search
zinit wait lucid for \
  junegunn/fzf \
  joshskidmore/zsh-fzf-history-search

# Pure prompt
zinit ice pick"async.zsh" src"pure.zsh"
zinit light sindresorhus/pure

# ── Tool integrations ─────────────────────────────────────────

# Zoxide (cached init; regenerate with: zoxide init zsh > ~/.zoxide.zsh)
if [[ -f ~/.zoxide.zsh ]]; then
  source ~/.zoxide.zsh
elif command -v zoxide &> /dev/null; then
  eval "$(zoxide init zsh)"
fi

# cd → zd: exact dir uses builtin cd, otherwise zoxide jump with a pretty arrow
if command -v zoxide &> /dev/null; then
  zd() {
    if (( $# == 0 )); then
      builtin cd ~ || return
    elif [[ -d $1 ]]; then
      builtin cd "$1" || return
    else
      z "$@" || { echo "Error: Directory not found"; return 1 }
      printf "\U000F17A9 "; pwd
    fi
  }
  alias cd='zd'
fi

# NVM (Linux only)
if [[ $(uname) != "Darwin" ]] && [[ -n "$NVM_DIR" ]]; then
  [ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
  [ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"
fi

# Angular CLI completion (only if ng is installed; after NVM so it's on PATH)
# compdef isn't defined until compinit runs (zinit defers that via turbo-mode
# above), so make sure it's loaded before sourcing ng's completion script.
if command -v ng &> /dev/null; then
  # compinit is turbo-loaded by zinit, so compdef may not exist yet
  (( $+functions[compdef] )) || { autoload -Uz compinit && compinit -C }
  source <(ng completion script)
fi


# ── keybindings ─────────────────────────────────

# Alt+P → reload .zshrc
configreload-widget() {
  BUFFER="source ~/.zshrc"
  zle accept-line
}
zle -N configreload-widget
bindkey '\ep' configreload-widget

# ssh-agent: unter Linux den systemd-User-Socket nutzen, unter macOS macht das launchd selbst
if [[ "$OSTYPE" == linux* && -z "$SSH_AUTH_SOCK" && -S "$XDG_RUNTIME_DIR/ssh-agent.socket" ]]; then
  export SSH_AUTH_SOCK="$XDG_RUNTIME_DIR/ssh-agent.socket"
fi


# ── sdkman ─────────────────────────────────
export SDKMAN_DIR="$HOME/.sdkman"
[[ -s "$SDKMAN_DIR/bin/sdkman-init.sh" ]] && source "$SDKMAN_DIR/bin/sdkman-init.sh"
