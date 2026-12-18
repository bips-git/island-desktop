#!/bin/bash
# collect.sh: copy the desktop from this computer's home into home/ of this repo.
# Only the files named below are copied. Files that the desktop writes itself (colours, fastfetch
# settings, the terminal logo) are left out: ~/.local/bin/paint makes them again on the new system.
# Ends with a privacy check: it stops if anything personal slipped in.
#   ./collect.sh            copy, then check
#   ./collect.sh --check    only check what is already in home/
set -Eeuo pipefail
cd "$(dirname "$(readlink -f "$0")")"
repo=$PWD out=$PWD/home

# paths relative to $HOME; a trailing / copies the whole folder
FILES=(
	.config/quickshell/island/
	.config/hypr/hyprland.lua
	.config/hypr/hypridle.conf
	.config/hypr/hyprlock.conf
	.config/hypr/hyprlock-aperture.conf
	.config/hypr/hyprlock-power.conf
	.config/hypr/hyprpaper.conf
	.config/hypr/hyprlauncher.conf
	.config/foot/foot.ini
	.config/fish/config.fish
	.config/fish/conf.d/
	.config/btop/btop.conf
	.config/gtk-3.0/settings.ini
	.config/gtk-4.0/settings.ini
	.config/qt6ct/qt6ct.conf
	.config/dolphinrc
	.config/mimeapps.list
	.config/bash-look.sh
	.local/bin/bright
	.local/bin/fastfetch
	.local/bin/fetch-art
	.local/bin/fetch-sixel
	.local/bin/hypr
	.local/bin/island
	.local/bin/keyguard-install
	.local/bin/lock-art
	.local/bin/lock-info
	.local/bin/lock-screen
	.local/bin/paint
	.local/bin/power-menu
	.local/bin/pick-colour
	.local/bin/real-mac
	.local/bin/rec
	.local/bin/shot
	.local/share/sounds/sweet/
	.local/share/icons/Banana/
)
# fish: the pure prompt and autopair functions, not the Gentoo-only package completion
FISH_FUNCS='_pure*.fish fish_prompt.fish fish_mode_prompt.fish fish_title.fish _autopair*.fish'

check() {
	local bad=0 hits
	# the home folder and user name, MAC addresses, keys, known network names, the exact place
	hits=$(grep -rIlE --exclude-dir=.git \
		-e "/home/$USER\b" -e "\b$USER\b" \
		-e '([0-9a-fA-F]{2}:){5}[0-9a-fA-F]{2}' \
		-e 'BEGIN [A-Z ]*PRIVATE KEY' -e 'gh[pousr]_[A-Za-z0-9]{20,}' -e 'github_pat_' \
		-e 'Language_Lab|SSPD_|SAS_[0-9]' -e '22\.06[0-9]*, *88\.0' -e '@gmail\.com' \
		"$out" 2>/dev/null || true)
	# the user name is fine inside comments that only explain things; list the hits for a person to read
	if [[ -n $hits ]]; then
		echo "privacy check: these files mention something personal:" >&2
		grep -rInE -e "/home/$USER\b" -e "\b$USER\b" -e '([0-9a-fA-F]{2}:){5}[0-9a-fA-F]{2}' \
			-e 'BEGIN [A-Z ]*PRIVATE KEY' -e 'gh[pousr]_[A-Za-z0-9]{20,}' -e 'github_pat_' \
			-e 'Language_Lab|SSPD_|SAS_[0-9]' -e '22\.06[0-9]*, *88\.0' -e '@gmail\.com' $hits >&2 | head -40
		bad=1
	fi
	# nothing generated or secret by name
	if find "$out" \( -name 'colors.json' -o -name 'settings.json' -o -name 'fish_variables' -o -name '*.key' \
		-o -name 'id_*' -o -name '*.kdbx' -o -name 'user.js' -o -name '*.bak*' \) | grep -q .; then
		echo "privacy check: generated or secret files found:" >&2
		find "$out" \( -name 'colors.json' -o -name 'settings.json' -o -name 'fish_variables' -o -name '*.key' \
			-o -name 'id_*' -o -name '*.kdbx' -o -name 'user.js' -o -name '*.bak*' \) >&2
		bad=1
	fi
	((bad == 0)) && echo "privacy check: clean"
	return $bad
}

if [[ ${1:-} != --check ]]; then
	rm -rf "$out.new"; mkdir -p "$out.new"
	for f in "${FILES[@]}"; do
		src=$HOME/${f%/}
		[[ -e $src ]] || { echo "missing on this computer, skipped: $f" >&2; continue; }
		mkdir -p "$out.new/$(dirname "${f%/}")"
		cp -a "$src" "$out.new/$(dirname "${f%/}")/"
	done
	mkdir -p "$out.new/.config/fish/functions"
	(cd "$HOME/.config/fish/functions" && for g in $FISH_FUNCS; do [[ -e $g ]] && cp -a "$g" "$out.new/.config/fish/functions/"; done) || true
	# leftovers that are not part of the desktop
	find "$out.new" -mindepth 1 \( -name '*.bak*' -o -name '__pycache__' -o -name '*.pyc' -o -name '*.new' \) -prune -exec rm -rf {} +
	rm -f "$out.new/.config/quickshell/island/GateTest.qml"             # test stand-in only
	# the home folder becomes @HOME@ (install.sh puts the real one back)
	grep -rlI --null "$HOME" "$out.new" | xargs -0 -r sed -i "s#$HOME#@HOME@#g"
	# Dolphin's window state and time stamps are this computer's, not settings
	sed -i '/^ViewPropsTimestamp=/d' "$out.new/.config/dolphinrc" 2>/dev/null || true
	# the Banana cursor's source (draw it again with: python3 extras/cursor-source/theme.py OUTDIR)
	mkdir -p "$repo/extras/cursor-source"
	cp -a "$HOME"/.local/share/desktop-previews/cursors/{draw,theme,build,sheet}.py "$repo/extras/cursor-source/" 2>/dev/null || true
	rm -rf "$out"; mv "$out.new" "$out"
	echo "copied into $out ($(du -sh "$out" | cut -f1))"
fi
check
