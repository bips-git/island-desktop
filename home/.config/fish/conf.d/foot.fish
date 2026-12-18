# foot terminal integration (kitty does these through its own shell integration).
status is-interactive; or return
test "$TERM" = foot; or return

# Tell foot the current folder, so Ctrl+Shift+N / Ctrl+Shift+Enter open there.
function __foot_osc7 --on-variable PWD
    printf '\e]7;file://%s%s\e\\' $hostname (string escape --style=url -- $PWD)
end
__foot_osc7

# The wallpaper changed: ~/.local/bin/paint set __paint_term to OSC "code=#rrggbb" pairs
# ("4;N" palette slot N, 10 text, 11 background, 12 cursor, 17/19 selection).
# Recolour this window at once; new windows read ~/.config/foot/colors.ini.
function __foot_recolor --on-variable __paint_term
    for kv in $__paint_term
        set -l k (string split -m1 = -- $kv)
        printf '\e]%s;%s\e\\' $k[1] $k[2]
    end
end
