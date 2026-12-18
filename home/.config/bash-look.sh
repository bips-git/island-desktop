# Prompt and small comforts for interactive bash. Loaded from ~/.bashrc.
__look() {
	local rc=$? b=''
	b=$(git symbolic-ref --short HEAD 2>/dev/null) && { [[ -n $(git status --porcelain -uno 2>/dev/null | head -c1) ]] && b+=' *'; b=" \[\e[35m\]$b"; }
	local mark='\[\e[33m\]'; ((rc)) && mark='\[\e[31m\]'
	PS1="\n\[\e[36m\]\w$b\n$mark❯\[\e[0m\] "
	[[ $TERM != linux ]] || PS1=${PS1/❯/>}
	history -a
}
PROMPT_COMMAND=__look
HISTSIZE=50000 HISTFILESIZE=50000 HISTCONTROL=ignoreboth:erasedups
shopt -s histappend autocd cdspell globstar checkwinsize
bind 'set completion-ignore-case on' 'set show-all-if-ambiguous on' 'set colored-stats on' 2>/dev/null
bind '"\e[A": history-search-backward' 2>/dev/null     # type a few letters, then Up finds earlier commands
bind '"\e[B": history-search-forward' 2>/dev/null
alias ls='ls --color=auto --group-directories-first' ll='ls -lh' la='ls -lAh' grep='grep --color=auto' ..='cd ..'
[ -x ~/.local/bin/fastfetch ] && ~/.local/bin/fastfetch --hello          # Eclipse greeting in a new terminal
