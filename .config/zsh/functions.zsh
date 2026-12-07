# tmux entry point: show the session switcher if a server is already
# running (inside or outside tmux), otherwise bootstrap the default
# (home) session.
t() {
  if pgrep tmux >/dev/null 2>&1; then
    ~/.local/bin/tmux-switch-session
  else
    ~/.local/bin/tmux-sessionizer "$HOME"
  fi
}

# tmux-sessionizer in the current directory. `-c` also kills the session
# you were just in (after switching away from it, so it's safe to kill).
# `-p` prompts for a layout preset; without it, the new session is blank.
ts() {
  local old_session sessionizer_args=()
  local arg
  for arg in "$@"; do
    case "$arg" in
      -c) old_session=$(tmux display-message -p '#S' 2>/dev/null) ;;
      -p) sessionizer_args+=(-p) ;;
    esac
  done

  ~/.local/bin/tmux-sessionizer "${sessionizer_args[@]}" "$PWD"

  if [[ -n "$old_session" ]]; then
    tmux kill-session -t "$old_session"
  fi
}

# Nvim shortcut: `n` with no args opens cwd, otherwise passes args through
n() {
  if [ "$#" -eq 0 ]; then
    command nvim .
  else
    command nvim "$@"
  fi
}

# Fuzzy-pick a file; preview via bat
if command -v fzf &> /dev/null && command -v bat &> /dev/null; then
  ff() { fzf --preview 'bat --style=numbers --color=always {}' }
  eff() { ${EDITOR:-nvim} "$(ff)" }
fi

# Fuzzy-pick newest file (by mtime), scp to destination
sff() {
  if [ $# -eq 0 ]; then
    echo "Usage: sff <destination> (e.g. sff host:/tmp/)"
    return 1
  fi
  local file
  file=$(find . -type f -printf '%T@\t%p\n' | sort -rn | cut -f2- | ff) \
    && [ -n "$file" ] && scp "$file" "$1"
}
