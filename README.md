# island-desktop

A light Hyprland desktop built on one Quickshell process ("Island"): four bar styles (Super+B),
launcher, notifications, quick settings, a 3D window cube, a planet power menu, the Eclipse/Aperture
lock screen, its own polkit password prompt, sounds, and colours taken from the wallpaper
for the terminal, GTK, Qt, btop, Firefox and fastfetch.

## Install on a fresh Arch Linux

1. Do the basic install (`archinstall` is fine): base, kernel, bootloader, network, a user in
   `wheel` with sudo. No desktop profile is needed.
2. Log in as that user and run:

```sh
sudo pacman -S --needed git
git clone https://github.com/bips-git/island-desktop.git ~/island-desktop
cd ~/island-desktop && ./install.sh
```

3. Reboot and log in on tty1: Hyprland starts by itself.

`./install.sh --help` lists the options (`--yes`, `--no-extras`, `--no-aur`, `--no-harden`,
`--wallpapers DIR`, `--only STEP`, ...). The script is safe to run again: it skips finished steps,
backs up every file it replaces, and logs to `~/.local/state/island-install/install.log`.

What it does, step by step: checks (space, battery, network, mirrors) → full system update →
packages from `packages/*.txt` plus the right microcode and graphics driver → qView from the AUR
(PKGBUILD shown first) → Tela-circle icons and Bibata cursor (pinned versions) → the files in `home/`
→ NetworkManager with iwd, zram, Bluetooth off until asked, Firefox defaults → firewall and kernel
hardening (`system/`) → shaders, fonts, wallpaper, colours → Claude Code (asks) → offers to remove
old OpenBSD / Gentoo / Limine boot entries (asks each one, never with `--yes`) → final check.

## Afterwards

- `lock-screen try`: practise the lock screen once; until then Super+L uses hyprlock.
- `real-mac "NETWORK"`: use the real Wi-Fi MAC address on a network that needs it
  (every other network gets a private address).
- Super+/ shows all shortcuts.
- Your own wallpapers go in `~/Pictures/Wallpapers` (pick them in Super+N).

## Updating this repo

`./collect.sh` copies the desktop from the running system into `home/` (an allowlist, never the
generated colour files) and checks that nothing personal slipped in. Then commit and push.

## Credits

fish: [pure](https://github.com/pure-fish/pure), [autopair](https://github.com/jorgebucaran/autopair.fish),
[done](https://github.com/franciscolourenco/done) (MIT). Icons: [Tela-circle](https://github.com/vinceliuice/Tela-circle-icon-theme),
cursor fallback: [Bibata](https://github.com/ful1e5/Bibata_Cursor), both downloaded at install time.
Written with the help of Claude (Anthropic).
