##########
umask 0077

##########
# enable Ctrl+A, Ctrl+E, Ctrl+R, etc, shortcuts again in zsh sub shells https://unix.stackexchange.com/a/574740
bindkey -e

##########
[[ ! -e ~/.ssh ]] && install -d -m 700 ~/.ssh
if [[ -e ~/.ssh/config ]]; then
  grep -q "HashKnownHosts" ~/.ssh/config || printf -- "HashKnownHosts no\n" >> ~/.ssh/config
else
  printf -- "HashKnownHosts no\n" >> ~/.ssh/config
fi
[[ -e ~/.ssh ]] && chmod 700 ~/.ssh
[[ -e ~/.ssh/config ]] && chmod 600 ~/.ssh/config
[[ -e ~/.ssh/id_rsa ]] && chmod 600 ~/.ssh/id_rsa
[[ -e ~/.ssh/id_rsa.pub ]] && chmod 600 ~/.ssh/id_rsa.pub
[[ -e ~/.ssh/id_ed25519 ]] && chmod 600 ~/.ssh/id_ed25519
[[ -e ~/.ssh/id_ed25519.pub ]] && chmod 600 ~/.ssh/id_ed25519.pub
[[ -e ~/.ssh/known_hosts ]] && chmod 600 ~/.ssh/known_hosts

##########
for i in ~/.vim/backups ~/.vim/swaps ~/.vim/undo; do
  [[ ! -d $i ]] && mkdir -p $i
done

##########
# color for zsh auto complete suggestion output https://stackoverflow.com/questions/23152157/how-does-the-zsh-list-colors-syntax-work
zstyle ':completion:*:commands' ignored-patterns '.DS_Store|.gitignore|macos-settings|macos-setup|vm|yabai_cycle_clockwise.sh'
zstyle ':completion:*:commands' list-colors '=*=31'
zstyle ':completion:*:options' list-colors '=^(-- *)=36'
zstyle ':completion:*:parameters'  list-colors '=*=36'
zstyle ':completion:*:builtins' list-colors '=*=35'
zstyle ':completion:*:aliases' list-colors '=*=35'

##########
# use zsh pure theme
export VIRTUAL_ENV_DISABLE_PROMPT=1
fpath+=($HOME/.zsh/pure)
autoload -U promptinit; promptinit
# custom symbol
# PURE_PROMPT_SYMBOL=$'⚑❯'
# PURE_PROMPT_SYMBOL=$'\n❯'
# show exec duration in prompt after 0 seconds (always)
PURE_CMD_MAX_EXEC_TIME=-1
zstyle :prompt:pure:execution_time color '#000000'
zstyle :prompt:pure:git:branch color '#FF8000'
zstyle :prompt:pure:git:stash show yes
zstyle :prompt:pure:path color cyan
zstyle :prompt:pure:prompt:continuation color yellow
zstyle :prompt:pure:prompt:success color green
zstyle :prompt:pure:virtualenv color '#FF8000'

# Curated list of bright, high-contrast 256-color codes
local -a bright_colors=(
  9 10 11 12 13 14          # Standard bright ANSI (red, green, yellow, blue, magenta, cyan)
  39 45 51                  # Bright sky blues & cyans
  46 82 118 154             # Bright lime & neon greens
  196 202 208 214 220 226   # Bright reds, oranges & yellows
  199 205 213 171 141 147   # Bright pinks, magentas & lavenders
)

# Helper function to pick a deterministic bright color from any string
_pure_bright_color() {
  local hash=$(print -rn -- "$1" | cksum | awk '{print $1}')
  # Zsh arrays are 1-indexed
  echo "${bright_colors[$(( (hash % ${#bright_colors}) + 1 ))]}"
}

# Apply to host and user before loading prompt pure
zstyle :prompt:pure:host color "$(_pure_bright_color "${HOST%%.*}")"
zstyle :prompt:pure:user color "$(_pure_bright_color "$USERNAME")"

# Force Pure to always show user@host
export SSH_CONNECTION=1
prompt pure

##########
# Plugins from https://github.com/unixorn/awesome-zsh-plugins#plugins
# EXIT_STATUS_SYMBOLS is array starting at 1
EXIT_STATUS_SYMBOLS=("✔" "✗")
function prompt-exit-status-symbol(){
  PREVIOUS_EXIT_CODE=$?
  ZSH_COMMAND_TIME_COLOR=$([[ $PREVIOUS_EXIT_CODE == 0 ]] && echo green || echo red)
  ZSH_COMMAND_TIME_MSG=$EXIT_STATUS_SYMBOLS[$([[ $PREVIOUS_EXIT_CODE == 0 ]] && echo 1 || echo 2)]$([[ $PREVIOUS_EXIT_CODE != 0 ]] && echo '-'$PREVIOUS_EXIT_CODE)'  took %s'
}
autoload -Uz add-zsh-hook
add-zsh-hook precmd prompt-exit-status-symbol
# show exec duration in output after 0 seconds (always)
ZSH_COMMAND_TIME_MIN_SECONDS=-1
source $HOME/.zsh/zsh-command-time/command-time.plugin.zsh
KUBE_PS1_HIDE_IF_NOCONTEXT=true
KUBE_PS1_NS_ENABLE=false
PROMPT=$'\n'$PROMPT
if type kubectl &>/dev/null ; then
  source $HOME/.zsh/kube-ps1/kube-ps1.sh
  PROMPT=$' $(kube_ps1)'$PROMPT
fi
source $HOME/.zsh/zsh-colored-man-pages/colored-man-pages.plugin.zsh

##########
# More env/aliases
for i in ~/.bash_path ~/.bash_exports ~/.bash_aliases ~/.bash_colors ~/.bash_secrets ~/.devops-tools; do
  [[ -f $i ]] && source $i
done

PROMPT=" "$PROMPT
# PROMPT='[$(arch)]'$PROMPT

export npm_config_cache="$HOME/.npm/$(arch)"
export NVM_DIR="$HOME/.nvm/$(arch)"
[[ -e $NVM_DIR ]] || mkdir -p $NVM_DIR
[[ -s "/opt/homebrew/opt/nvm/nvm.sh" ]] && . "/opt/homebrew/opt/nvm/nvm.sh"  # This loads nvm
[[ -s "/opt/homebrew/opt/nvm/etc/bash_completion.d/nvm" ]] && . "/opt/homebrew/opt/nvm/etc/bash_completion.d/nvm"  # This loads nvm bash_completion

export GPG_TTY=$(tty)

##########
# Masked ip addresses on right, only execute on new session, not every second
# if type get-publicip &>/dev/null ; then
#   ip_addresses_public=$(get-publicip | sed 's/\.[0-9]*\.[0-9]*\./.z.z./g' | tr -d "\n")
#   PROMPT=" %F{yellow}$ip_addresses_public%F{reset}"$PROMPT
# fi
if type get-ip &>/dev/null ; then
  ip_addresses_local=$(get-ip | sed 's/\.[0-9]*\.[0-9]*\./.y.y./g' | tr "\n" " " | sed 's/ $//')
  PROMPT=" %F{cyan}$ip_addresses_local"$PROMPT
fi

##########
# Disk used on right, only execute on new session, not every second
# used_disk=$(df /System/Volumes/Data | grep '/System/Volumes/Data' | awk '{print $5"% HDDused"}')
# if [ -n "$used_disk" ]; then
#   PROMPT=" %F{blue}$used_disk"$PROMPT
# fi

##########
# Memory on right, only execute on new session, not every second
# free_memory=$(top -l 1 -s 0 | grep 'PhysMem' | grep -o '[0-9A-Z]* unused' | sed 's,unused,RAMfree,')
# if [ -n "$free_memory" ]; then
#   PROMPT=" %F{magenta}$free_memory"$PROMPT
# fi

##########
# Time on left
PROMPT='%D{%F %T}'$PROMPT
# refresh time
# TMOUT=1
# TRAPALRM() {
#   zle reset-prompt
# }

##########
# zsh completion
if type brew &>/dev/null ; then
  FPATH="$(brew --prefix)/share/zsh/site-functions:${FPATH}"
fi
# kubectl completion
autoload -U +X compinit && compinit
if type kubectl &>/dev/null ; then
  source <(kubectl completion zsh)
fi
if type fx &>/dev/null ; then
  source <(fx --comp zsh)
fi
