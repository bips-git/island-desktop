#!/bin/bash
# island-desktop installer for a fresh, vanilla Arch Linux (after the basic install: base, kernel,
# bootloader, a user in "wheel" with sudo, working network). Run it as that user, NOT as root:
#
#   ./install.sh                 everything, asks before the AUR, Claude Code and boot-entry cleanup
#   ./install.sh --yes           no questions (AUR + Claude Code yes, boot-entry cleanup skipped)
#   ./install.sh --list          list the steps
#   ./install.sh --only STEP     run one step (again)        --from STEP   start at a step
#   ./install.sh --skip STEP     leave a step out (repeatable)
#   ./install.sh --no-extras --no-aur --no-harden --no-claude
#   ./install.sh --wallpapers DIR   copy your wallpapers from DIR (USB stick, ...)
#
# Safe to run again: finished steps are remembered and skipped (use --only to redo one),
# every file it replaces is backed up first. Log: ~/.local/state/island-install/install.log
#
# Fetch it on the new system:
#   sudo pacman -S --needed git && git clone https://github.com/bips-git/island-desktop.git ~/island-desktop
#   cd ~/island-desktop && ./install.sh
set -Eeuo pipefail
shopt -s nullglob

REPO_URL=https://github.com/bips-git/island-desktop.git
TELA_TAG=2026-07-07
BIBATA_VER=v2.0.7
BIBATA_SHA=a68cae60c4dc706350e194ebc91c5fe48bc7bc9d59e119555834a2a7ee5078ef
STEPS=(preflight pacman packages aur themes dotfiles system harden finish claude bootentries verify)

# ---------------------------------------------------------------- options
YES=0 EXTRAS=1 AUR=1 HARDEN=1 CLAUDE=1 ONLY= FROM= WALLS= SKIP=()
while (($#)); do
	case $1 in
	--yes | -y) YES=1 ;;
	--no-extras) EXTRAS=0 ;;
	--no-aur) AUR=0 ;;
	--no-harden) HARDEN=0 ;;
	--no-claude) CLAUDE=0 ;;
	--only) ONLY=${2:?--only needs a step}; shift ;;
	--from) FROM=${2:?--from needs a step}; shift ;;
	--skip) SKIP+=("${2:?--skip needs a step}"); shift ;;
	--wallpapers) WALLS=$(readlink -f "${2:?--wallpapers needs a folder}"); shift ;;
	--list) printf '%s\n' "${STEPS[@]}"; exit 0 ;;
	-h | --help) sed -n '2,19p' "$0"; exit 0 ;;
	*) echo "unknown option: $1 (see --help)" >&2; exit 2 ;;
	esac
	shift
done
for s in $ONLY $FROM "${SKIP[@]}"; do [[ " ${STEPS[*]} " == *" $s "* ]] || { echo "no step called $s (see --list)" >&2; exit 2; }; done

# ---------------------------------------------------------------- helpers
B=$'\e[1m' G=$'\e[32m' Y=$'\e[33m' R=$'\e[31m' C=$'\e[36m' N=$'\e[0m'
say() { printf '%s==>%s %s\n' "$C$B" "$N" "$*"; }
ok() { printf '  %s✓%s %s\n' "$G" "$N" "$*"; }
warn() { printf '  %s!%s %s\n' "$Y" "$N" "$*"; WARNINGS+=("$*"); }
die() { printf '%serror:%s %s\n' "$R$B" "$N" "$*" >&2; exit 1; }
WARNINGS=()
ask() { # ask "question" -> 0 = yes. With --yes: the default answer ($2: y or n)
	local def=${2:-y} a
	if ((YES)); then [[ $def == y ]]; return; fi
	read -rp "  $1 [$([[ $def == y ]] && echo Y/n || echo y/N)] " a </dev/tty || a=
	a=${a:-$def}; [[ ${a,,} == y* ]]
}
retry() { local n; for n in 1 2 3 4; do "$@" && return 0; ((n < 4)) || break; warn "failed, trying again in $((n * 5)) s: $*"; sleep $((n * 5)); done; return 1; }
backup() { # backup FILE: keep a copy of a file before it is replaced (once per run)
	local f=$1; [[ -e $f || -L $f ]] || return 0
	local dst=$BACKUP${f/#$HOME/\/home}; [[ -e $dst ]] && return 0
	mkdir -p "${dst%/*}"; if [[ -O $f || ! -e $f ]]; then cp -a "$f" "$dst"; else sudo cp -a "$f" "$dst"; sudo chown -R "$USER:" "$dst"; fi
}
put_root() { # put_root SRC DEST [MODE]: install a system file, backing up what was there
	local src=$1 dst=$2 mode=${3:-644}
	if sudo test -e "$dst" && sudo cmp -s "$src" "$dst"; then return 0; fi
	sudo test -e "$dst" && backup "$dst"
	sudo install -Dm"$mode" "$src" "$dst"; ok "$dst"
}
svc() { # svc enable|now UNIT...: enable (and start, unless in a chroot)
	local how=$1; shift
	for u; do
		if [[ $how == now && $INCHROOT == 0 ]]; then sudo systemctl enable --now "$u" >/dev/null 2>&1 || warn "could not start $u"
		else sudo systemctl enable "$u" >/dev/null 2>&1 || warn "could not enable $u"; fi
	done
}
have() { command -v "$1" >/dev/null 2>&1; }

# ---------------------------------------------------------------- where am I
[[ $EUID -ne 0 ]] || die "run this as your normal user (it uses sudo itself), not as root"
[[ -f /etc/arch-release ]] || die "this is for Arch Linux"
HERE=$(dirname "$(readlink -f "$0")")
if [[ ! -d $HERE/home/.config/quickshell ]]; then
	# started on its own (curl ... | bash or a lone file): fetch the whole repo, then run from there
	say "fetching the island-desktop repo"
	have git || sudo pacman -S --needed --noconfirm git
	dst=$HOME/island-desktop
	if [[ -d $dst/.git ]]; then git -C "$dst" pull --ff-only || true; else retry git clone --depth 1 "$REPO_URL" "$dst"; fi
	exec bash "$dst/install.sh" "$@"
fi
STATE=${XDG_STATE_HOME:-$HOME/.local/state}/island-install
BACKUP=$STATE/backup-$(date +%Y%m%d-%H%M%S)
WORK=${XDG_CACHE_HOME:-$HOME/.cache}/island-install
mkdir -p "$STATE/done" "$WORK"
exec > >(tee -a "$STATE/install.log") 2>&1
INCHROOT=0; systemd-detect-virt --chroot >/dev/null 2>&1 && INCHROOT=1
trap 'rc=$?; printf "%sfailed%s in step \"%s\", line %s: %s\n  log: %s\n  fix the cause, then run ./install.sh again: it goes on from this step.\n" "$R$B" "$N" "${CUR:-?}" "$LINENO" "$BASH_COMMAND" "$STATE/install.log" >&2; exit $rc' ERR
echo; say "island-desktop $(git -C "$HERE" rev-parse --short HEAD 2>/dev/null || echo '') on $(uname -r), $(date)"

# sudo once, kept alive while this runs
sudo -v || die "sudo does not work for $USER (add the user to wheel and allow wheel in /etc/sudoers.d)"
(while kill -0 $$ 2>/dev/null; do sudo -n true 2>/dev/null; sleep 50; done) &
SUDO_LOOP=$!
trap 'kill $SUDO_LOOP 2>/dev/null || true' EXIT

# ================================================================ steps
s_preflight() {
	id -nG | grep -qw wheel || warn "$USER is not in the wheel group: Island's password prompt (polkit) accepts only wheel users"
	local free; free=$(df --output=avail -BG / | tail -1 | tr -dc 0-9)
	((free >= 8)) || die "only ${free} GB free on /, need about 8 GB"
	ok "${free} GB free"
	local bat cap
	for bat in /sys/class/power_supply/BAT*; do
		cap=$(cat "$bat/capacity" 2>/dev/null || echo 100)
		if [[ $(cat "$bat/status" 2>/dev/null) == Discharging ]] && ((cap < 30)); then die "battery at $cap%: plug in the charger first"; fi
		ok "battery $cap%"
	done
	retry curl -fsS -o /dev/null --max-time 15 https://archlinux.org || die "no internet (connect first: nmtui, or iwctl)"
	ok "internet"
	((INCHROOT)) || { sudo timedatectl set-ntp true 2>/dev/null || true; }
	grep -q '^Server' /etc/pacman.d/mirrorlist || die "no mirror in /etc/pacman.d/mirrorlist (run: sudo reflector --latest 10 --sort rate --save /etc/pacman.d/mirrorlist)"
	ok "mirrors"
	return 0
}

s_pacman() {
	# wait for another pacman to finish
	local i; for i in {1..60}; do [[ -e /var/lib/pacman/db.lck ]] || break; ((i == 1)) && warn "pacman is busy, waiting"; sleep 5; done
	[[ ! -e /var/lib/pacman/db.lck ]] || die "pacman stays locked (/var/lib/pacman/db.lck): is another pacman running?"
	if ! grep -q '^ParallelDownloads' /etc/pacman.conf || ! grep -q '^Color' /etc/pacman.conf; then
		backup /etc/pacman.conf
		sudo sed -i -e 's/^#Color$/Color/' -e 's/^#\?ParallelDownloads.*/ParallelDownloads = 5/' /etc/pacman.conf
		ok "pacman: colour, 5 parallel downloads"
	fi
	retry sudo pacman -Sy --needed --noconfirm archlinux-keyring
	say "updating the whole system first (Arch never installs onto a half-updated system)"
	retry sudo pacman -Syu --noconfirm
	return 0
}

resolve() { # resolve FILE... -> fills PKGS, MISSING
	local line alt pick opt name
	for f; do
		while IFS= read -r line; do
			line=${line%%#*}; line=${line//[[:space:]]/}; [[ -n $line ]] || continue
			opt=0; [[ $line == \?* ]] && { opt=1; line=${line#\?}; }
			pick=
			IFS='|' read -ra alt <<<"$line"
			for name in "${alt[@]}"; do [[ -n ${AVAIL[$name]:-} ]] && { pick=$name; break; }; done
			if [[ -n $pick ]]; then PKGS+=("$pick")
			elif ((opt)); then warn "optional package not in the repos, skipped: $line"
			else MISSING+=("$line"); fi
		done <"$f"
	done
}

s_packages() {
	declare -gA AVAIL=(); local p
	while read -r p; do AVAIL[$p]=1; done < <(pacman -Slq)
	PKGS=() MISSING=()
	resolve "$HERE/packages/core.txt"
	((EXTRAS)) && resolve "$HERE/packages/extras.txt"
	# hardware: CPU microcode, graphics driver
	grep -qm1 AuthenticAMD /proc/cpuinfo && PKGS+=(amd-ucode)
	grep -qm1 GenuineIntel /proc/cpuinfo && PKGS+=(intel-ucode)
	local gpu; gpu=$(lspci -mm 2>/dev/null | grep -Ei 'vga|3d|display' || true)
	PKGS+=(mesa)
	grep -qi 'amd\|ati' <<<"$gpu" && PKGS+=(vulkan-radeon)
	grep -qi intel <<<"$gpu" && PKGS+=(vulkan-intel intel-media-driver)
	grep -qi nvidia <<<"$gpu" && warn "NVIDIA graphics found: install the right driver yourself (nvidia-open or nvidia-580xx), Hyprland needs it"
	((${#MISSING[@]} == 0)) || die "not in the Arch repos any more: ${MISSING[*]} (edit packages/*.txt)"
	say "${#PKGS[@]} packages: downloading first, then installing"
	retry sudo pacman -Sw --needed --noconfirm "${PKGS[@]}"
	# --ask 4: let pacman replace conflicting packages (e.g. pulseaudio -> pipewire-pulse) without a question
	sudo pacman -S --needed --noconfirm --ask 4 "${PKGS[@]}"
	if ! grep -Eq '^HOOKS=.*\bmicrocode\b' /etc/mkinitcpio.conf 2>/dev/null && [[ -e /etc/mkinitcpio.conf ]]; then
		warn "mkinitcpio HOOKS has no 'microcode': add it, or load the microcode image in your bootloader"
	fi
	return 0
}

s_aur() {
	((AUR)) || { ok "AUR skipped (--no-aur)"; return; }
	local pkg dir
	while read -r pkg; do
		pkg=${pkg%%#*}; pkg=${pkg//[[:space:]]/}; [[ -n $pkg ]] || continue
		pacman -Qq "$pkg" >/dev/null 2>&1 && { ok "$pkg already installed"; continue; }
		ask "build $pkg from the AUR (community package, not checked by Arch)?" y || { warn "$pkg not installed"; continue; }
		dir=$WORK/aur/$pkg; rm -rf "$dir"
		retry git clone --depth 1 "https://aur.archlinux.org/$pkg.git" "$dir"
		[[ -s $dir/PKGBUILD ]] || { warn "$pkg: no PKGBUILD in the AUR"; continue; }
		echo "---- $dir/PKGBUILD"; cat "$dir/PKGBUILD"; echo "----"
		ask "the PKGBUILD above looks fine, build it?" y || { warn "$pkg not installed"; continue; }
		# signed sources (hplip-plugin): fetch the keys the PKGBUILD names, so makepkg can check them
		local keys; keys=$(cd "$dir" && makepkg --printsrcinfo | awk '$1 == "validpgpkeys" {print $3}')
		[[ -z $keys ]] || retry gpg --recv-keys $keys || warn "$pkg: could not fetch its signing keys"
		(cd "$dir" && retry makepkg -si --needed --noconfirm) || warn "$pkg did not build"
	done <"$HERE/packages/aur.txt"
	return 0
}

s_themes() {
	local icons=$HOME/.local/share/icons; mkdir -p "$icons"
	if [[ ! -e $icons/Tela-circle-dark/index.theme ]]; then
		say "Tela-circle icons ($TELA_TAG)"
		rm -rf "$WORK/tela"; mkdir -p "$WORK/tela"
		retry curl -fL --max-time 600 -o "$WORK/tela.tar.gz" "https://github.com/vinceliuice/Tela-circle-icon-theme/archive/refs/tags/$TELA_TAG.tar.gz"
		tar xzf "$WORK/tela.tar.gz" -C "$WORK/tela" --strip-components=1
		(cd "$WORK/tela" && ./install.sh -d "$icons" standard >/dev/null)
		[[ -e $icons/Tela-circle-dark/index.theme ]] || die "Tela-circle did not install"
		rm -rf "$WORK/tela" "$WORK/tela.tar.gz"
	fi
	ok "Tela-circle icons"
	if [[ ! -e $icons/Bibata-Modern-Ice/index.theme ]]; then
		say "Bibata cursor ($BIBATA_VER, the Banana cursor falls back to it)"
		retry curl -fL --max-time 300 -o "$WORK/bibata.tar.xz" "https://github.com/ful1e5/Bibata_Cursor/releases/download/$BIBATA_VER/Bibata-Modern-Ice.tar.xz"
		echo "$BIBATA_SHA  $WORK/bibata.tar.xz" | sha256sum -c --quiet || die "Bibata download has the wrong checksum"
		tar xJf "$WORK/bibata.tar.xz" -C "$icons"; rm -f "$WORK/bibata.tar.xz"
	fi
	ok "Bibata cursor"
	return 0
}

s_dotfiles() {
	say "copying the desktop into $HOME (replaced files are backed up in $BACKUP)"
	local src=$HERE/home f rel
	# back up every file that would change
	while IFS= read -r -d '' f; do
		rel=${f#"$src"/}
		[[ -e $HOME/$rel ]] && ! cmp -s "$f" "$HOME/$rel" && backup "$HOME/$rel"
	done < <(find "$src" -type f -print0)
	rsync -a "$src/" "$HOME/"
	# put the home folder back where the repo says @HOME@
	{ grep -rlI --null '@HOME@' "$src" || true; } | while IFS= read -r -d '' f; do sed -i "s#@HOME@#$HOME#g" "$HOME/${f#"$src"/}"; done
	chmod +x "$HOME"/.local/bin/*
	# apps that have other names here than on Gentoo
	sed -i 's/firefox-esr\.desktop/firefox.desktop/g' "$HOME/.config/mimeapps.list"
	have qview || sed -i '/com\.interversehq\.qView\.desktop/d' "$HOME/.config/mimeapps.list"
	# cursor and icon themes where X11 apps look too
	mkdir -p "$HOME/.icons/default"
	for f in Banana Bibata-Modern-Ice Tela-circle Tela-circle-dark; do
		[[ -e $HOME/.local/share/icons/$f ]] && ln -sfn "../.local/share/icons/$f" "$HOME/.icons/$f"
	done
	printf '[Icon Theme]\nName=Default\nInherits=Banana\n' >"$HOME/.icons/default/index.theme"
	# bash: Hyprland on tty1 after login, prompt and greeting in terminals (login shell stays bash)
	local mark='# island-desktop'
	if ! grep -q "$mark" "$HOME/.bash_profile" 2>/dev/null; then
		backup "$HOME/.bash_profile"
		cat >>"$HOME/.bash_profile" <<-'EOF'

		# island-desktop: start Hyprland on tty1 (other ttys stay text)
		if [ -z "$WAYLAND_DISPLAY" ] && [ "$(tty)" = /dev/tty1 ]; then
		export AMD_PRIORITY=0  # the high-priority GPU queue hung the Radeon 610M
		if command -v start-hyprland >/dev/null; then exec start-hyprland; else exec Hyprland; fi
		fi
		EOF
	fi
	if ! grep -q "$mark" "$HOME/.bashrc" 2>/dev/null; then
		backup "$HOME/.bashrc"
		cat >>"$HOME/.bashrc" <<-'EOF'

		# island-desktop
		export PATH="$HOME/.local/bin:$PATH"
		[[ $- == *i* && -f ~/.config/bash-look.sh ]] && . ~/.config/bash-look.sh
		EOF
	fi
	ok "dotfiles, bash login, ~/.icons"
	return 0
}

s_system() {
	local S=$HERE/system
	# network: NetworkManager with iwd for Wi-Fi, private address per network (see real-mac)
	put_root "$S/nm-privacy.conf" /etc/NetworkManager/conf.d/island-privacy.conf
	put_root "$S/iwd-main.conf" /etc/iwd/main.conf
	local u
	for u in systemd-networkd.service wpa_supplicant.service dhcpcd.service; do
		if systemctl is-enabled "$u" >/dev/null 2>&1; then sudo systemctl disable "$u" >/dev/null 2>&1 && ok "disabled $u (NetworkManager takes over after the reboot)"; fi
	done
	svc enable iwd.service NetworkManager.service      # not started now: that would cut this download
	# memory: zram swap, unless the system already has swap set up
	if [[ ! -e /etc/systemd/zram-generator.conf ]] && ! grep -q zram /proc/swaps; then
		put_root "$S/zram-generator.conf" /etc/systemd/zram-generator.conf
	fi
	put_root "$S/99-zram.conf" /etc/sysctl.d/99-zram.conf
	# Bluetooth: available, but switched off until asked for (Island's switch turns it on)
	if [[ -e /etc/bluetooth/main.conf ]] && ! grep -q '^AutoEnable=false' /etc/bluetooth/main.conf; then
		backup /etc/bluetooth/main.conf
		sudo sed -i 's/^#\?AutoEnable=.*/AutoEnable=false/' /etc/bluetooth/main.conf
		grep -q '^AutoEnable=false' /etc/bluetooth/main.conf || printf '\n[Policy]\nAutoEnable=false\n' | sudo tee -a /etc/bluetooth/main.conf >/dev/null
	fi
	svc now bluetooth.service power-profiles-daemon.service fstrim.timer systemd-timesyncd.service cups.socket avahi-daemon.service  # avahi: finds network printers
	# Firefox defaults for every profile (userChrome colours, less memory)
	put_root "$S/firefox-island.js" /usr/lib/firefox/browser/defaults/preferences/island.js
	# Arch's polkit already makes wheel the admins, so Island's prompt takes your own password
	ok "system settings"
	return 0
}

s_harden() {
	((HARDEN)) || { ok "hardening skipped (--no-harden)"; return; }
	local S=$HERE/system
	put_root "$S/99-hardening.conf" /etc/sysctl.d/99-hardening.conf
	put_root "$S/hardening-modprobe.conf" /etc/modprobe.d/hardening.conf
	# ufw is the firewall; a separate nftables.service would flush ufw's rules when it loads
	systemctl is-enabled nftables.service >/dev/null 2>&1 && { sudo systemctl disable nftables.service >/dev/null 2>&1; ok "disabled nftables.service (ufw takes over)"; }
	sudo ufw default deny incoming >/dev/null && sudo ufw default allow outgoing >/dev/null
	((INCHROOT)) || sudo ufw --force enable >/dev/null
	svc now ufw.service
	((INCHROOT)) || sudo sysctl --system >/dev/null || warn "some sysctl settings were refused (they apply at the next boot)"
	ok "firewall: ufw (inbound closed), kernel hardening"
	return 0
}

s_finish() {
	# shaders: compile again with this system's Qt (the shipped .qsb files stay if that fails)
	local qsb=/usr/lib/qt6/bin/qsb frag
	if [[ -x $qsb ]]; then
		for frag in "$HOME"/.config/quickshell/island{,-lock}/*.frag; do
			"$qsb" --qt6 -o "$frag.qsb.new" "$frag" >/dev/null 2>&1 && mv "$frag.qsb.new" "$frag.qsb" || { rm -f "$frag.qsb.new"; warn "kept the shipped ${frag##*/}.qsb"; }
		done
		ok "shaders compiled"
	fi
	fc-cache -f >/dev/null; ok "font cache"
	xdg-user-dirs-update 2>/dev/null || true
	# wallpapers: yours, or a plain starter one
	local wp=$HOME/Pictures/Wallpapers first
	mkdir -p "$wp"
	[[ -n $WALLS ]] && { cp -n "$WALLS"/*.{png,jpg,jpeg,webp} "$wp/" 2>/dev/null || true; }
	first=$(find "$wp" -maxdepth 1 -type f \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \) | sort | head -1)
	if [[ -z $first ]]; then first=$wp/horizon.png; python3 -I "$HERE/tools/make-wallpaper.py" "$first" >/dev/null; fi
	ok "wallpaper: ${first##*/}"
	# first colours (the island takes new ones from the wallpaper when it starts)
	mkdir -p "$HOME/.config/island"
	[[ -s $HOME/.config/island/settings.json ]] || printf '{\n    "bar": "dial",\n    "loudness": 0.5,\n    "silent": false,\n    "sounds": true,\n    "wallpaper": "%s"\n}\n' "$first" >"$HOME/.config/island/settings.json"
	[[ -s $HOME/.config/island/colors.json ]] || printf '{"wallpaper":"%s","bg":"#1d2a33","raised":"#2e404d","accent":"#f0ad7f","dim":"#acb1c3","fg":"#eef0f6","ink":"#2a1a10"}\n' "$first" >"$HOME/.config/island/colors.json"
	"$HOME/.local/bin/paint" && ok "colours for terminal, GTK, Qt, btop, fastfetch" || warn "paint failed (run ~/.local/bin/paint later)"
	# GTK settings that apps read through dconf
	local g="gsettings set org.gnome.desktop.interface"
	dbus-run-session sh -c "$g gtk-theme adw-gtk3-dark; $g color-scheme prefer-dark; $g icon-theme Tela-circle-dark; $g cursor-theme Banana; $g cursor-size 24; $g font-name 'Adwaita Sans 10.5'; $g monospace-font-name 'Fantasque Sans Mono 11'; gsettings set org.gnome.desktop.sound theme-name sweet" 2>/dev/null && ok "GTK settings" || warn "gsettings failed (looks still come from settings.ini)"
	have Hyprland && Hyprland --verify-config -c "$HOME/.config/hypr/hyprland.lua" >/dev/null 2>&1 && ok "Hyprland config verified" || true
	return 0
}

s_claude() {
	((CLAUDE)) || { ok "Claude Code skipped (--no-claude)"; return; }
	[[ -x $HOME/.local/bin/claude ]] && { ok "Claude Code already installed"; return; }
	ask "install Claude Code (official installer from claude.ai, Super+K opens it)?" y || return 0
	retry curl -fsSL -o "$WORK/claude-install.sh" https://claude.ai/install.sh
	bash "$WORK/claude-install.sh" && ok "Claude Code (run 'claude' once to sign in)" || warn "Claude Code did not install"
	rm -f "$WORK/claude-install.sh"
	return 0
}

s_bootentries() {
	# Leftovers of the old systems (OpenBSD, Gentoo, CachyOS, Limine) in the firmware's boot menu and on the ESP.
	# Never automatic: each one is asked, the one this system booted from is never offered.
	((YES)) && { ok "boot-entry cleanup skipped (--yes never deletes; run ./install.sh --only bootentries)"; return; }
	((INCHROOT)) && { ok "boot-entry cleanup skipped in a chroot"; return; }
	have efibootmgr && [[ -d /sys/firmware/efi ]] || { ok "not an EFI system"; return; }
	local cur line num label esp d
	cur=$(efibootmgr | sed -n 's/^BootCurrent: //p')
	while IFS= read -r line; do
		[[ $line =~ ^Boot([0-9A-Fa-f]{4})\*?[[:space:]]+(.*) ]] || continue
		num=${BASH_REMATCH[1]} label=${BASH_REMATCH[2]%%	*}
		[[ $num == "$cur" ]] && continue
		[[ $label =~ OpenBSD|Gentoo|gentoo|CachyOS|cachyos|Limine|limine ]] || continue
		ask "remove boot entry Boot$num \"$label\" from the firmware menu?" n && sudo efibootmgr -q -b "$num" -B && ok "removed Boot$num"
	done < <(efibootmgr)
	esp=$(bootctl --print-esp-path 2>/dev/null || true)
	if [[ -n $esp ]]; then
		for d in "$esp"/EFI/{OpenBSD,openbsd,Gentoo,gentoo,cachyos,CachyOS,limine} "$esp"/EFI/Linux/*gentoo* "$esp"/loader/entries/*{gentoo,openbsd,OpenBSD,cachyos}* "$esp"/{mac,limine.conf,horizon.png}; do
			sudo test -e "$d" || continue
			# keep Limine if it is what boots this system
			[[ $d == */limine* ]] && efibootmgr | grep -q "^Boot$cur.*[Ll]imine" && continue
			ask "delete $d from the ESP?" n && sudo rm -rf -- "$d" && ok "deleted $d"
		done
	fi
	# the OpenBSD partition itself is never touched here
	if lsblk -rno NAME,PARTTYPE 2>/dev/null | grep -qi 824cc7a0-36a8-11e3-890a-952519ad3f61; then
		warn "an OpenBSD partition is still on the disk ($(lsblk -rno NAME,PARTTYPE | grep -i 824cc7a0 | cut -d' ' -f1)); delete it yourself with cfdisk if you want the space"
	fi
	return 0
}

s_verify() {
	local bad=0 c m u
	for c in Hyprland hyprlock hypridle quickshell foot fish fastfetch grim slurp wl-copy satty brightnessctl jq notify-send nmcli bluetoothctl wpctl python3 rsvg-convert firefox dolphin; do
		have "$c" || { warn "missing command: $c"; bad=1; }
	done
	for m in Hyprland Io Networking Wayland Widgets Services/Pam Services/Polkit Services/Pipewire Services/UPower Services/Mpris Services/Notifications; do
		[[ -e /usr/lib/qt6/qml/Quickshell/$m/qmldir ]] || { warn "Quickshell module missing: $m"; bad=1; }
	done
	fc-list | grep -qi 'Fantasque Sans Mono' || { warn "font Fantasque Sans Mono missing"; bad=1; }
	[[ -e /etc/pam.d/hyprlock ]] || { warn "/etc/pam.d/hyprlock missing: the lock screen cannot check passwords"; bad=1; }
	for u in NetworkManager iwd bluetooth power-profiles-daemon; do systemctl is-enabled "$u" >/dev/null 2>&1 || { warn "service not enabled: $u"; bad=1; }; done
	((bad)) || ok "everything is in place"
	return 0
}

# ================================================================ run
started=0; [[ -z $FROM ]] && started=1
for CUR in "${STEPS[@]}"; do
	[[ $CUR == "$FROM" ]] && started=1
	((started)) || continue
	[[ -n $ONLY && $CUR != "$ONLY" ]] && continue
	[[ " ${SKIP[*]} " == *" $CUR "* ]] && { say "$CUR: skipped"; continue; }
	if [[ -z $ONLY && -e $STATE/done/$CUR && $CUR != verify && $CUR != preflight && $CUR != bootentries ]]; then say "$CUR: done before"; continue; fi
	say "$B$CUR$N"
	"s_$CUR"
	touch "$STATE/done/$CUR"
done

echo
if ((${#WARNINGS[@]})); then say "worth a look:"; printf '  - %s\n' "${WARNINGS[@]}"; fi
cat <<EOF

${G}${B}Done.${N} Next:
  1. reboot, log in on tty1: Hyprland and the Island start by themselves
     (no Wi-Fi after the reboot? run: nmtui)
  2. try the lock screen once: lock-screen try   (until then Super+L uses hyprlock)
  3. a network that must see your real MAC address: real-mac "NETWORK NAME"
  4. Super+/ lists the shortcuts, Super+N the settings, Super+B the bar styles
Backups of replaced files: $BACKUP
Log: $STATE/install.log
EOF
