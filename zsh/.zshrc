#==========#
# Internal #
#==========#

bindkey -e  # use Emacs keymap

_qc-source() { [[ -r $1 ]] && source $1; }
_qc-eval()   { (( $+commands[$1] )) && smartcache eval $@; }
_qc-comp()   { (( $+commands[$1] )) && smartcache comp $@; }

# Placed ahead since it modifies $PATH and $FPATH.
if [[ $OSTYPE == darwin* ]] {
    # NOTE: It detects $PATH to decide output so smartcache is not applicable.
    eval $(/opt/homebrew/bin/brew shellenv)
}

#=====================#
# Directory Shortcuts #
#=====================#

hash -d config=$XDG_CONFIG_HOME
hash -d cache=$XDG_CACHE_HOME
hash -d data=$XDG_DATA_HOME
hash -d state=$XDG_STATE_HOME

hash -d zdot=$ZDOTDIR

hash -d Downloads=~/Downloads
hash -d Workspace=~/Workspace
hash -d OneDrive=~/OneDrive
for p in ~Workspace/*(N/); hash -d ${p:t}=$p
hash -d Memo=~OneDrive/Memo
hash -d WeChat=~data/WeChat_Data

#==================#
# Plugins (Part 1) #
#==================#

source ~zdot/zq.zsh

# Update every 7 days.
zq outdated 7 && {
    zq update
    { for file in ~zdot/{.zshrc,*.zsh}; zcompile $file; } &!
}

_qc-source ~cache/p10k-instant-prompt-${(%):-%n}.zsh

zq plug zsh-users/zsh-completions
zq plug tj/git-extras etc/git-extras-completion.zsh

zq plug trapd00r/LS_COLORS lscolors.sh
zq plug QuarticCat/zsh-smartcache
zq plug romkatv/zsh-no-ps2

zq plug ohmyzsh/ohmyzsh lib/clipboard.zsh
zq plug ohmyzsh/ohmyzsh plugins/sudo

AUTOPAIR_SPC_WIDGET=magic-space
AUTOPAIR_BKSPC_WIDGET=backward-delete-char
AUTOPAIR_DELWORD_WIDGET=backward-delete-word
zq plug hlissner/zsh-autopair

#=========#
# Aliases #
#=========#

alias l='eza -lah --group-directories-first --git --time-style=long-iso'
alias lt='l -TI .git'
alias tm='trash-put'
alias ms='miniserve -vqHDp 58080 --random-route'
alias ipy='ipython --profile=qc'
alias clc='clipcopy'
alias clp='clippaste'
alias pb='curl -F "c=@-" "http://fars.ee/?u=1"'
alias sc='sudo systemctl'
alias scu='systemctl --user'
alias sudo='sudo '
alias cute-dot='~QuarticCat/dotfiles/cute-dot.zsh'

if [[ $OSTYPE == linux* ]] {
    alias open='xdg-open'
}

#============#
# Completion #
#============#

zstyle ':completion:*' menu         yes                            # list menu when there are multiple matches
zstyle ':completion:*' sort         false                          # preserve inherent orders
zstyle ':completion:*' list-colors  ${(s.:.)LS_COLORS}             # colorize files & folders
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Z}' 'l:|=* r:|=*'  # auto-cap, substr

zstyle ':completion:*' use-cache    true
zstyle ':completion:*' cache-policy _qc-cache-policy
_qc-cache-policy() { local f=("$1"(Nm-7)); [[ -z $f ]]; }  # TTL = 7 days

zstyle ':completion:*:descriptions' format '[%d]'
zstyle ':completion:*:messages'     format '%F{yellow}-- %d --%f'
zstyle ':completion:*:warnings'     format '%F{red}-- no matches found --%f'

zstyle ':completion:*:-tilde-:*' tag-order !users  # no `~user`

zstyle ':completion:*:manuals'   separate-sections true  # group candidates by sections
zstyle ':completion:*:manuals.*' insert-sections   true  # `man strstr` -> `man 3 strstr`

zstyle ':completion:*:processes'       command 'ps xwwo pid,user,comm,cmd'  # for kill
zstyle ':completion:*:processes-names' command 'ps xwwo comm'               # for killall
zstyle ':completion:*:process-groups'  hidden  all                          # no `0`

if [[ $OSTYPE == darwin* ]] {
    _qc-comp rustup completions zsh rustup
    _qc-comp rustup completions zsh cargo
}

autoload -Uz compinit && compinit
[[ ~zdot/.zcompdump.zwc -nt ~zdot/.zcompdump ]] || zcompile ~zdot/.zcompdump

compdef _precommand bench-mode.zsh
compdef _precommand lldb.zsh

#===========#
# Functions #
#===========#

_qc_bg_cmds=(
    xdg-open         # misc
    hotspot nsys-ui  # profilers
    firefox brave    # browsers
)
for cmd in $_qc_bg_cmds; $cmd() { command $0 $@ &>/dev/null &!; }

reboot-to-windows() {
    [[ $(efibootmgr) =~ 'Boot([[:xdigit:]]*)\* Windows' ]] &&
    sudo efibootmgr --bootnext $match[1] &&
    reboot
}

ssh() {
    command ssh "$@"
    local ret=$? response

    # Leave the alternate screen and soft reset to preserve scrollback.
    [[ $ret != 0 && -t 0 && -t 1 ]] &&
    read -rs -t 0.2 -d y $'response?\e[?1049$p' &&
    [[ $response == *$'\e[?1049;1$' ]] && printf '\e[?1049l\e[!p'
    return $ret
}

#==============#
# Key Bindings #
#==============#

bindkey '\C-Z' undo
bindkey '\C-Y' redo
bindkey '\C-U' backward-kill-line

# Ref: https://github.com/marlonrichert/zsh-edit
qc-word-widgets() {
    local wordpat='[[:WORD:]]##|[[:space:]]##|[^[:WORD:][:space:]]##'
    local words=(${(Z:n:)BUFFER}) lwords=(${(Z:n:)LBUFFER})
    case $WIDGET {
        (*sub-l)   local move=-${(N)LBUFFER%%$~wordpat} ;;
        (*sub-r)   local move=+${(N)RBUFFER##$~wordpat} ;;
        (*shell-l) local move=-${(N)LBUFFER%$lwords[-1]*} ;;
        (*shell-r) local move=+${(N)RBUFFER#*${${words[$#lwords]#$lwords[-1]}:-$words[$#lwords+1]}} ;;
    }
    case $WIDGET {
        (*kill*) (( MARK = CURSOR + move )); zle -f kill; zle .kill-region ;;
        (*)      (( CURSOR += move )) ;;
    }
}
for w in qc{,-kill}-{sub,shell}-{l,r}; zle -N $w qc-word-widgets
bindkey '\E[1;5D' qc-sub-l         # [Ctrl+Left]
bindkey '\E[1;5C' qc-sub-r         # [Ctrl+Right]
bindkey '\E[1;3D' qc-shell-l       # [Alt+Left]
bindkey '\E[1;3C' qc-shell-r       # [Alt+Right]
bindkey '\C-H'    qc-kill-sub-l    # [Ctrl+Backspace] (Konsole)
bindkey '\C-W'    qc-kill-sub-l    # [Ctrl+Backspace] (VSCode)
bindkey '\E[3;5~' qc-kill-sub-r    # [Ctrl+Delete]
bindkey '\E^?'    qc-kill-shell-l  # [Alt+Backspace]
bindkey '\E[3;3~' qc-kill-shell-r  # [Alt+Delete]
WORDCHARS='*?[]~&;!#$%^(){}<>'

# Trim trailing spaces from pasted text.
# Ref: https://unix.stackexchange.com/questions/693118
qc-trim-paste() {
    zle .$WIDGET && LBUFFER=${LBUFFER%%[[:space:]]#}
}
zle -N bracketed-paste qc-trim-paste

# Change `...` to `../..`.
# Ref: https://grml.org/zsh/zsh-lovers.html#_completion
qc-rationalize-dot() {
    if [[ $LBUFFER == *.. ]] {
        LBUFFER+='/..'
    } else {
        LBUFFER+='.'
    }
}
zle -N qc-rationalize-dot
bindkey '.'   qc-rationalize-dot
bindkey '\E.' self-insert-unmeta  # [Alt+.] insert dot

# [Ctrl+L] Clear screen but keep scrollback.
# Ref: https://superuser.com/questions/1389834
qc-clear-screen() {
    local prompt_height=$(print -n ${(%%)PS1} | wc -l)
    local lines=$((LINES - prompt_height))
    printf "$terminfo[cud1]%.0s" {1..$lines}  # cursor down
    printf "$terminfo[cuu1]%.0s" {1..$lines}  # cursor up
    zle .reset-prompt
}
zle -N qc-clear-screen
bindkey '\C-L' qc-clear-screen

#=======#
# Hooks #
#=======#

autoload -Uz add-zsh-hook

# Inside distrobox, execute commands on host when not found.
# Ref: https://github.com/89luca89/distrobox/blob/main/docs/posts/execute_commands_on_host.md
if [[ -e /run/.containerenv || -e /.dockerenv ]] {
    command_not_found_handler() { distrobox-host-exec "$@"; }
}

#==================#
# Plugins (Part 2) #
#==================#

zq plug g-plane/pnpm-shell-completion

zq plug Aloxaf/fzf-tab
zstyle ':fzf-tab:*' fzf-bindings 'tab:accept'
zstyle ':fzf-tab:*' switch-group '<' '>'
zstyle ':fzf-tab:*' prefix       ''
zstyle ':fzf-tab:complete:kill:argument-rest' fzf-preview 'ps hwwo cmd --pid=$word'
zstyle ':fzf-tab:complete:kill:argument-rest' fzf-flags   '--preview-window=down:3:wrap'
zstyle ':fzf-tab:complete:kill:*'             popup-pad   0 3

zq plug zsh-users/zsh-autosuggestions
ZSH_AUTOSUGGEST_MANUAL_REBIND=true
ZSH_AUTOSUGGEST_PARTIAL_ACCEPT_WIDGETS+=(qc-{sub,shell}-r)

zq plug zdharma-continuum/fast-syntax-highlighting
unset 'FAST_HIGHLIGHT[chroma-man]'  # buggy: stuck history browsing
unset 'FAST_HIGHLIGHT[chroma-ssh]'  # buggy: incorrect

zq plug romkatv/powerlevel10k

#========#
# Config #
#========#

setopt auto_cd               # simply type dir name to `cd`
setopt auto_pushd            # make `cd` behave like pushd
setopt pushd_ignore_dups     # don't pushd duplicates
setopt pushd_minus           # exchange the meanings of `+` and `-` in pushd
setopt interactive_comments  # comments in interactive shells
setopt extended_glob         # extended globbing
setopt glob_dots             # match hidden files, also affect completion
setopt rc_quotes             # `''` -> `'` within singly quoted strings
setopt magic_equal_subst     # perform filename expansion on `any=expr` args
setopt no_flow_control       # don't occupy [Ctrl+S] and [Ctrl+Q]

setopt hist_ignore_all_dups  # no duplicate in history list
setopt hist_save_no_dups     # no duplicate in history file
setopt hist_ignore_space     # ignore commands starting with a space
setopt hist_reduce_blanks    # remove unnecessary spaces
setopt hist_fcntl_lock       # use fcntl to improve locking performance
HISTFILE=~zdot/.zsh_history
HISTSIZE=1000000  # number of commands loaded
SAVEHIST=1000000  # number of commands stored

if [[ $DISPLAY != '' || $TERM_PROGRAM == vscode ]] {
    export EDITOR='code --wait'
} else {
    export EDITOR='vim'
}

export GPG_TTY=$TTY

if [[ $OSTYPE == linux* ]] {
    export SSH_AUTH_SOCK=$XDG_RUNTIME_DIR/ssh-agent.socket
}

export LESS='--quit-if-one-screen --RAW-CONTROL-CHARS --chop-long-lines'

export FZF_DEFAULT_OPTS='--ansi --height=60% --reverse --cycle --bind=tab:accept'

export MANPAGER='bat -pl man'

export RIPGREP_CONFIG_PATH=~config/ripgrep/config

export MOLD_JOBS=1

export RUSTUP_DIST_SERVER='https://rsproxy.cn'         # affect `rustup update`
export RUSTUP_UPDATE_ROOT='https://rsproxy.cn/rustup'  # affect `rustup self-update`

#=========#
# Scripts #
#=========#

_qc-eval atuin init zsh --disable-up-arrow

_qc-source ~zdot/.zshrc-local  # machine-specific config
_qc-source ~zdot/p10k.zsh

if [[ ! -r /tmp/.ssh-add-$UID ]] {
    SSH_ASKPASS_REQUIRE=never ssh-add ~/.ssh/id*~*.pub
    touch /tmp/.ssh-add-$UID
}
