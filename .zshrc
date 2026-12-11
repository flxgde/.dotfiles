# All the default modular zsh config
# (don't mess with these directly, just overwrite them here!)
for f in ~/.config/zsh/envs.zsh ~/.config/zsh/shell.zsh ~/.config/zsh/aliases.zsh ~/.config/zsh/functions.zsh ~/.config/zsh/init.zsh; do
  [[ -r "$f" ]] && source "$f"
done

# Optional per-machine overrides
[[ -r ~/.aliases ]] && source ~/.aliases


#THIS MUST BE AT THE END OF THE FILE FOR SDKMAN TO WORK!!!
export SDKMAN_DIR="/home/flxg/.sdkman"
[[ -s "/home/flxg/.sdkman/bin/sdkman-init.sh" ]] && source "/home/flxg/.sdkman/bin/sdkman-init.sh"
