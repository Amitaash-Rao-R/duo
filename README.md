# duo

Two clean sessions on one Arch (EndeavourOS) laptop, sharing one home folder, one shell and one theme:

| | **Sway** (Wayland) | **i3** (X11) |
|---|---|---|
| Use it for | daily work | games and X11-only apps (Minecraft, Steam, xschem) |
| XWayland | not installed, never started | n/a |
| GPU | desktop on Intel, NVIDIA sleeps | desktop on Intel, games on NVIDIA via `prime-run` |
| Shell (bar, launcher, notifications, OSD, power menu) | Quickshell, layer-shell | the same Quickshell code: dock window + overlay windows |
| Lock | Quickshell (PAM `duo-lock`), swaylock as fallback | i3lock-color (same colors) |
| Idle | swayidle | xss-lock + X screensaver |
| Screenshots | frozen-screen overlay (grim) | maim + slop |

Shared: your account, files, app settings (`~/.config`), the keybinds (`~/.config/duo/keys.conf`), the theme and
the shell. Separate: window manager config, autostart, session environment, portals. Starting one session never loads
anything from the other (`duo-session` sets each session's environment and clears the other's from the user manager).

Hardware this was built for: HP Victus 15-fa0xxx, i7-12650H, RTX 3050 Laptop (nvidia-open), 16 GB, 15.6" 1920×1080 144 Hz.

## Decisions (you chose "the best option" for all)

1. Window managers: **sway + i3**. One keybind file and one IPC (Quickshell talks to both the same way).
2. **SwayFX** (sway with rounded corners and shadows, from the AUR). Windows are rounded 12 px to meet the bar's curve; in i3, picom rounds them the same way.
3. Login: **greetd + a Quickshell greeter** (looks like the lock screen; uses no memory after login). If it fails, **tuigreet** starts by itself. Text logins on Ctrl+Alt+F2…F6 always work.
4. X11 compositor: **picom**, only for the shell's see-through shapes. No shadows, fades or blur; fullscreen games skip it.
5. Accent: **blue** (safe for red-green color blindness; status is never color-only).
6. Scale **1.0**; text is sized for the panel instead (see Fonts).
7. NVIDIA: **sleeps at idle**. sway drives only the Intel GPU. HDMI (wired to the NVIDIA GPU): `duo hdmi on` (i3: immediately; sway: from the next login).
8. Docker, libvirt and WARP: **start when used** (docker and libvirt on their sockets; WARP from the control center).
9. Firewall: **nftables** (no resident daemon) instead of firewalld. Incoming dropped, outgoing allowed, docker/libvirt untouched.
10. Boot menu: **2 s**, plain black with white text in a large fixed-width font. Rebuild it with `sudo duo-grub`, not `grub-mkconfig`: it checks the new menu before replacing the old one and keeps the short name. **"Advanced options" removed**: no submenu, no recovery entry, no fallback initramfs (it was 84 MB and rebuilt on every kernel update).
11. Brave: **removed** (Firefox is native on Wayland).
12. Old sessions and tools: **removed after you confirm the list** (XFCE, awesome, mango, waybar, rofi, mako, foot, sddm, weston, firewalld, XWayland, …).
13. Shell: **the Notch design**, ported to both sessions, in the new palette.

## Files

```
install.sh                 installer: --dry-run, --rollback [STAMP], --user NAME
packages/repo.txt          what gets installed (every name is checked with pacman -Si first)
packages/aur.txt           i3lock-color, swayfx (built with git + makepkg if yay is missing)
packages/remove.txt        removal candidates (shown and confirmed before anything is removed)
bin/duo                    one command for both sessions (keybinds call it): duo --help
bin/duo-session            starts sway or i3 with only its own environment
bin/duo-greeter            login screen launcher (greeter sway + Quickshell, tuigreet fallback)
bin/duo-media-awake        keeps the screen awake while a video plays
bin/duo-usb                opens USB sticks when they are plugged in
shell/                     the Quickshell shell (installed to /usr/local/share/duo/shell)
  shell.qml                picks the Wayland or X11 parts at start
  greeter.qml              login screen
  bar/ panels/ services/ ui/ core/  shared by both sessions
  x11/                     the X11-only parts: dock bar + overlay windows, clipboard watcher
  lock/ shot/              Wayland-only parts: session lock, frozen screenshot
config/                    goes to ~/.config: sway, i3, duo (keys, shell.json, Xresources), alacritty, picom,
                           gtk-3.0, gtk-4.0, qt6ct, fontconfig, xdg-desktop-portal
system/                    goes to /: greetd, PAM, NVIDIA power, udev (GPU names, AC/battery), nftables,
                           journald, console colors, X11 touchpad, duo-power
theme/                     palette.json, wallpapers (generated)
tools/verify.sh            Phase 5 checks;  tools/contrast.py  WCAG table;  tools/make-assets.py  regenerates images
```

## Fresh EndeavourOS ("No Desktop" install)

Works as is. The installer finds what is missing (sound, Bluetooth, Intel graphics, NVIDIA driver + `prime-run`,
file manager, Firefox, Prism Launcher, …) and installs it.

- Boot loader: **GRUB** gets a plain 2 s menu without "Advanced options". **systemd-boot** (the EndeavourOS
  default) gets a 2 s menu, no fallback entries and the same kernel options; Windows is not listed in GRUB
  (use the firmware boot menu, F9 on HP).
- NVIDIA: found by itself; `nvidia-open` (or `nvidia-open-dkms` with other kernels) is installed if missing.
- AUR: swayfx and i3lock-color are built with git + makepkg, after showing you the build script and asking.
- Log in on the text console as your user, connect to the network (`nmtui`), then follow the steps below
  (step 3 is not needed: there is no graphical login yet).

## Install (Phase 4, from a text console)

1. Save your work, press **Ctrl+Alt+F3**, log in.
2. Network: it normally stays connected. If not: `nmcli device wifi connect "NAME" --ask`
3. Stop the graphical login: `sudo systemctl stop display-manager`
4. Unpack the repo (if it is not there yet): `tar -xzf ~/Downloads/duo.tar.gz -C ~`
   (on a fresh install, copy duo.tar.gz from a USB stick: `lsblk`, then `sudo mount /dev/sdX1 /mnt && cp /mnt/duo.tar.gz ~`)
5. Optional preview: `cd ~/duo && sudo ./install.sh --dry-run`
6. Install: `cd ~/duo && sudo ./install.sh`
   It updates the system (`pacman -Syu`), installs, configures, then shows the packages it wants to remove and waits for **y**.
7. `sudo reboot`

What the installer does, in order: checks (no changes) → saves the package lists, enabled services, boot time and
memory to `/var/backups/duo/STAMP/state` (and makes a Timeshift snapshot if Timeshift is set up) → packages → system
files → boot (GRUB, kernel options, initramfs, ESP mount, journal) → services → your settings → removals (asks) → checks.
Every changed file is copied to the backup first; every step is logged to `/var/log/duo/`. It stops at the first error
and tells you how to undo. It never runs grub-install or efibootmgr and never touches the Windows partitions.
Running it again changes nothing unless the repo changed.

## Check (Phase 5)

Log in to each session and run (as your user, right after login):

```
~/duo/tools/verify.sh
```

It reports: boot time (now vs. before), idle memory 60 s after login (`free -m` used, goal < 800 MB) and Quickshell's
share, whether XWayland is installed or running, whether the NVIDIA GPU is asleep (read from sysfs; `nvidia-smi` would
wake it), in i3 which GPU the desktop and `prime-run` use, the power profile, and the WCAG contrast table.
Minecraft: in the i3 session, start it from Prism and press **F3**: the right side must name the RTX 3050.

## Undo

```
sudo ~/duo/install.sh --rollback            # the most recent install
sudo ~/duo/install.sh --rollback 20261218-…  # a specific one (ls /var/backups/duo)
```

Restores every file, services' previous states, reinstalls removed repo packages (AUR ones are listed for `yay`),
asks whether to remove the packages it added, rebuilds the initramfs and GRUB menu. Then reboot.

## Design system

One palette everywhere (login, console, both sessions, shell, terminal, GTK 3/4, Qt 6, i3lock). No pure white on pure black.

| Role | Hex | on bg `#1c1f22` | on panel `#25292d` |
|---|---|---|---|
| Text | `#dcd7cb` | 11.53 AAA | 10.20 AAA |
| Secondary text | `#a3a9ae` | 6.97 AA | 6.17 AA |
| Accent (blue) | `#8fb8de` | 7.95 AAA | 7.03 AAA |
| Good | `#a9c29b` | 8.57 AAA | 7.59 AAA |
| Warning | `#e0b16f` | 8.43 AAA | 7.45 AAA |
| Error | `#ee8f7c` | 6.98 AA | 6.18 AA |
| Text on accent `#16202a` | | 7.91 AAA on accent | |

Terminal ANSI colors are all ≥ 5.0:1 on the background (bright black, used for comments, is the lowest). Full table:
`python3 tools/contrast.py`.

**Fonts.** The panel is 15.6" at 1920×1080: about 141 pixels per inch. Scale 1 keeps every pixel crisp in both sessions
(X11 has no fractional scaling, and nothing runs through XWayland). Instead, text is set larger than usual:
UI 11 pt / 15 px Atkinson Hyperlegible (made for low-vision readers: distinct I/l/1 and 0/O), bar and panels 15–20 px,
terminal 11 pt JetBrains Mono (same size as the bar). At 141 PPI, 15 px is 2.7 mm tall; at laptop distance (~50 cm)
that is the same visual angle as 11 pt on a desktop monitor at 70 cm. Console: Terminus 22 px bold. Hinting slight,
RGB subpixel order (BOE panel, RGB stripe).
**Icons** Papirus-Dark. **Cursor** Adwaita 24. **GTK** adw-gtk3-dark + palette (`gtk.css`). **Qt** qt6ct, Fusion + palette.
**Gaps** 12 px everywhere (between windows, to the screen edge, under the bar); borders 2 px; the bar is 52 px.

## Keybinds (same in both sessions)

| Keys | Action | Keys | Action |
|---|---|---|---|
| Super+Enter | terminal (Alacritty) | Super+Q | close window |
| Alt+Space / Super+D | app launcher (also sums) | Super+F | fullscreen |
| Super+E | files | Super+Space | float / tile |
| Super+M | one window at a time (tabbed), again to tile | Super+H/J/K/L | focus (vim keys; arrows work too) |
| Super+` | drop-down terminal | Super+Shift+H/J/K/L | move window (vim keys) |
| Super+Shift+W | browser | Super+Shift+Space | focus floating / tiled |
| Super+V | clipboard history | Super+G / Super+Shift+T / Super+Shift+Y | split toggle / tabbed / stacking |
| Super+A | calendar and notifications | Super+R | resize mode |
| Super+X | control center | Super+arrows | focus |
| Super+W / Super+B | Wi-Fi / Bluetooth | Super+Shift+arrows | move window |
| Super+/ | searchable list of all shortcuts | Super+1…9 | workspace |
| Super+T | next wallpaper | Super+Shift+1…9 | send window to workspace |
| Super+Ctrl+L | lock | Super+Tab | previous workspace |
| Super+Esc | power menu | Super+− / Super+Shift+− | scratchpad show / hide |
| Print / Super+Shift+S | screenshot (area or window) | Super+Ctrl+←/→ | workspace to other monitor |
| Shift+Print | screenshot (whole screen) | Super+C / Super+Shift+C | dismiss / clear notifications |
| Super+Shift+P | pick a color | Super+Shift+R | reload WM config |
| media keys | volume, mic, brightness, player | Super+Shift+B | restart the shell |

## Layouts

Split side by side (default), split stacked (Super+G), tabbed (Super+Shift+T, or Super+M to toggle), stacking
(Super+Shift+Y), floating (Super+Space), fullscreen (Super+F), scratchpad (Super+Shift+− hides a window,
Super+− shows it; Super+` is a drop-down terminal), resize mode (Super+R). Super+Shift+G returns to split.

## Idle

| Idle for | sway | i3 |
|---|---|---|
| 4 min 50 s | dim to 10 % (swayidle) | dim to 10 % (xss-lock) |
| 5 min | Quickshell lock | i3lock-color |
| 5 min 30 s | screen off | screen off (DPMS) |
| 15 min, on battery only | sleep | sleep |
| suspend / lid | lock first | lock first |

Nothing dims or locks while a video is playing (`duo-media-awake`, via MPRIS), or while Stay awake is on (Super+X). Music does not
hold off the lock; it keeps playing. A music page in a browser that hides its address still counts as video.
Change the 15 minutes with `sleepOnBatteryMin` in `shell.json` (0 = never). Sleep never starts while something plays.

## Which app runs where

| App | Sway (Wayland) | Notes |
|---|---|---|
| Firefox, Thunar, LibreOffice, Kdenlive, OBS, qBittorrent, Papers, Loupe, Text Editor, Meld, virt-manager, pavucontrol, Prism Launcher (window) | native | nothing to do |
| Bitwarden (Flatpak, Electron) | native | installer sets `--socket=wayland` + Ozone hint |
| Other Electron apps | native | `ELECTRON_OZONE_PLATFORM_HINT=wayland` is set in sway |
| KeePassXC | native | auto-type only works under X11: use i3 for that |
| Minecraft (the game) | **i3** | LWJGL/GLFW picks X11; Prism has "Use discrete GPU" + GameMode on |
| Steam + Among Us, Eternium, Terraria | **i3** | the Steam client is X11-only. Per game: Properties → Launch options `prime-run %command%` |
| xschem, ngspice plot windows | **i3** | X11 programs |
| Brave | removed | if you reinstall it: `--ozone-platform=wayland` in `~/.config/brave-flags.conf` |
| Cloudflare WARP | either | `yay -S cloudflare-warp-bin`, then the WARP button in Super+X starts and stops it |

## Boot

Before: 12.97 s (firmware 5.3 + loader 1.7 + kernel 0.5 + initrd 1.4 + userspace 4.0).
Changes: GRUB menu 2 s (pressing Enter skips it), `/boot/efi` mounts on first use (was 1.1 s on the boot path),
docker/containerd/libvirt/WARP/firewalld no longer start at boot (docker was 0.9 s on the boot path), no fallback
initramfs, journal capped at 100 MB, `quiet`, zswap off (zram is already used). NetworkManager-wait-online stays off.
The graphics drivers are kept out of the initramfs: EndeavourOS forces them in, and the start waited about 5 s for Intel and 1.6 s for NVIDIA. They now load while the rest starts.
Expected userspace ≈ 2 s. Firmware time is the BIOS and cannot be changed from Linux.

## Memory

Budget per session (after 60 s, nothing open): kernel + system services ≈ 300 MB, window manager 15–45 MB,
Quickshell ≈ 120–130 MB of its own memory (≈ 250 MB resident including shared Qt libraries, which `free` counts as
cache). Measured in a test VM (software rendering, so the real number on the Intel GPU will differ a little):
sway session: Quickshell 258 MB resident / 123 MB own, sway 43 MB; i3 session: Quickshell 247 MB / 125 MB own.
`verify.sh` measures the real numbers on the laptop. Panels load when opened and are freed shortly after closing.

## Quickshell on X11: what works

Works the same as on Wayland: bar with reserved space (dock window; i3 keeps windows out of it), tray, notifications,
launcher and all panels (an override-redirect overlay that takes keyboard focus while a panel is open and gives it
back on close), OSD, audio, network, Bluetooth, battery, media, polkit prompts, workspaces (i3 IPC).
Not available in Quickshell on X11, replaced: lock screen → i3lock-color with the palette; idle → xss-lock;
screenshot → maim + slop; wallpaper → xwallpaper; clipboard history → the shell feeds cliphist itself (text and pictures).
No polybar/eww fallback was needed.

## Everyday

- Settings for the shell: `~/.config/duo/shell.json` (bar height, clock format, animation speed, wallpaper folder). Saved = applied.
- Keybinds: `~/.config/duo/keys.conf` (both sessions). A `#> Category|Description` line above a bind lists it under Super+/.
- Update: `duo update` gets the newest version from GitHub and applies it to the running session (no reboot, windows stay open);
  `duo update FILE.patch` adds a patch instead. It says so if a part needs the full `sudo ./install.sh` and a reboot. Files you edited in `~/.config` stay yours; if duo's version changed too, it is saved
  next to yours as `NAME.duo-new`. `--reset-config` goes back to duo's versions (yours are backed up).
- Frosted bar and panels (sway only): `frostedPanels` in `shell.json`, `false` for solid ones.
- Default apps: Loupe (photos), Papers (PDF), mpv (video), Amberol (music), Text Editor, LibreOffice, File Roller (archives).
  To change one: right-click a file in Thunar → Open With → set as default. Your choice wins over duo's list.
- Night light: warmer colors from `nightFrom` to `nightTo` (`shell.json`, `nightWarmth` 4500 = warm, 6500 = off), with a switch in Super+X.
  New times apply after `duo reload`.
- Trackpad (sway): three fingers left/right = workspace, up = launcher, down = calendar and notifications.
- USB sticks and memory cards are opened when you plug them in (not while locked). Eject them in Files.
- The login screen uses your wallpaper and clock format, from a copy in `/var/lib/duo/look` (other accounts on the laptop can see it).
- `duo ram` shows memory now. `duo status` shows WARP and NVIDIA state. Logs: `~/.local/state/duo/`.
- Battery: 47.8 of 70 Wh (68 %) after 135 cycles. Linux cannot set a charge limit on this model; look for
  "Battery Care" / "Adaptive Battery Optimizer" in the BIOS (GRUB menu → UEFI Firmware Settings).
