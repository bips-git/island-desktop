# CachyOS fish setup (from desktop-dotfiles + cachyos-fish-config 16), for Arch and Gentoo.
# Same names as on CachyOS; on Gentoo the pacman/systemd/sudo ones do the Gentoo equivalent.
# conf.d/: done (notify when a long command ends), pure (prompt), autopair (closes brackets)

fish_add_path -g ~/.local/bin ~/.cargo/bin
test -f ~/.fish_profile; and source ~/.fish_profile

status is-interactive; or return

# Welcome message
function fish_greeting
    type -q fastfetch; and fastfetch --hello     # Eclipse; ~/.local/bin/fastfetch draws it for the terminal
end

# Coloured man pages
if type -q bat
    set -gx MANROFFOPT -c
    set -gx MANPAGER "sh -c 'col -bx | bat -l man -p'"
end

# Notify when a command took longer than 10 s and its window is not focused
set -g __done_min_cmd_duration 10000
set -g __done_notification_urgency_level low

## !! = last command, !$ = its last argument
function __history_previous_command
    switch (commandline -t)
        case "!"
            commandline -t $history[1]
            commandline -f repaint
        case "*"
            commandline -i !
    end
end
function __history_previous_command_arguments
    switch (commandline -t)
        case "!"
            commandline -t ""
            commandline -f history-token-search-backward
        case "*"
            commandline -i '$'
    end
end
if test "$fish_key_bindings" = fish_vi_key_bindings
    bind -Minsert ! __history_previous_command
    bind -Minsert '$' __history_previous_command_arguments
else
    bind ! __history_previous_command
    bind '$' __history_previous_command_arguments
end

## Functions
function history
    builtin history --show-time='%F %T ' $argv
end
function backup --argument filename
    cp $filename $filename.bak
end
# copy DIR1 DIR2 copies a folder; anything else is plain cp
function copy
    if test (count $argv) -eq 2; and test -d "$argv[1]"
        command cp -r (string trim --right --chars=/ -- $argv[1]) $argv[2]
    else
        command cp $argv
    end
end

## Listing
if type -q eza
    alias ls='eza -al --color=always --group-directories-first --icons=always'
    alias la='eza -a --color=always --group-directories-first --icons=always'
    alias ll='eza -l --color=always --group-directories-first --icons=always'
    alias lt='eza -aT --color=always --group-directories-first --icons=always'
    alias l.="eza -a | grep -e '^\.'"
end

## Common use
alias tarnow='tar -acf '
alias untar='tar -zxvf '
alias wget='wget -c '
alias psmem='ps auxf | sort -nr -k 4'
alias psmem10='ps auxf | sort -nr -k 4 | head -10'
alias ..='cd ..'
alias ...='cd ../..'
alias ....='cd ../../..'
alias .....='cd ../../../..'
alias ......='cd ../../../../..'
alias dir='dir --color=auto'
alias vdir='vdir --color=auto'
alias grep='grep --color=auto'
alias fgrep='grep -F --color=auto'
alias egrep='grep -E --color=auto'
alias hw='hwinfo --short'

## Package aliases: the CachyOS/Arch ones on Arch, their Gentoo versions on Gentoo
if test -f /etc/arch-release
    alias update='sudo pacman -Syu'                              # update everything
    alias cleanup='sudo pacman -Rns (pacman -Qtdq)'              # remove orphaned packages
    alias mirror='sudo reflector -f 30 -l 30 --number 10 --verbose --save /etc/pacman.d/mirrorlist'
    alias rip="expac --timefmt='%Y-%m-%d %T' '%l\t%n %v' | sort | tail -200 | nl"   # recently installed packages
    alias big="expac -H M '%m\t%n' | sort -h | nl"               # packages by size
    alias gitpkg='pacman -Q | grep -i -- "-git" | wc -l'         # number of -git packages
    alias fixpacman='sudo rm /var/lib/pacman/db.lck'
    alias jctl='journalctl -p 3 -xb'                             # errors since boot
    alias apt='man pacman'
    alias apt-get='man pacman'
else
    type -q sudo; or alias sudo=doas
    alias update='gup'                                           # snapshot, sync, update, clean
    alias cleanup='doas emerge --ask --depclean'                 # remove orphaned packages
    alias rip="qlop -mtv | tail -200 | nl"                       # recently installed packages
    alias big="qsize -k | awk -F'[:,]' '{gsub(/[^0-9]/,\"\",\$4); print \$4/1024 \" MiB\\t\" \$1}' | sort -h | nl"  # packages by size
    alias gitpkg="qlist -ICv | grep -c -- '-9999'"               # number of live (git) packages
    alias jctl="grep -iE 'error|fail|critical|panic' /var/log/messages | tail -100"  # recent errors
    alias apt='man emerge'
    alias apt-get='man emerge'
end
