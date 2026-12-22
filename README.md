![duo: one laptop, two sessions, one shell](docs/images/banner.png)

# duo

**Two desktop sessions on one Arch laptop, sharing one shell, one theme and one set of keys.**

I wanted Wayland for daily work and X11 for the games and tools that still need it, without maintaining two separate
desktops. So I built duo: I pick **Sway** or **i3** at login, and everything I see and press stays the same.

[Install](docs/install.md) · [Keybinds](docs/keybinds.md) · [Configuration](docs/configuration.md) · [Design](docs/design.md) · [How it works](docs/internals.md) · [Changelog](CHANGELOG.md)

| | **Sway** (Wayland) | **i3** (X11) |
|---|---|---|
| I use it for | daily work | games and X11-only apps (Minecraft, Steam, xschem) |
| Graphics | Intel; the NVIDIA GPU sleeps | Intel desktop, games on NVIDIA through `prime-run` |
| Shell | Quickshell | the same Quickshell code |
| Lock screen | Quickshell, with swaylock as a fallback | i3lock-color in the same colors |

## What I built

- **One shell for both sessions.** I wrote the bar, launcher, control center, notifications, calendar, clipboard history and
  power menu once in Quickshell. Only the parts that differ between Wayland and X11 are separate.
- **A calm look.** I use one low-glare palette everywhere, from the login screen to the terminal, and every text color meets
  WCAG AA contrast on its background.
- **Fast, soft motion.** I kept animations short and spring-based, so changing my mind halfway bends the movement instead of
  restarting it. Sway also gets frosted panels and trackpad swipes.
- **Locks before it sleeps.** I made suspend wait for the lock screen, and cancel if the lock fails.
- **Battery first.** I let the NVIDIA GPU sleep until something needs it, start Docker, libvirt and WARP only on demand, and
  suspend after 15 idle minutes on battery.
- **An installer I can undo.** Every file it changes is backed up first, and one command rolls it back.
- **Live updates.** `duo update` applies changes to the running session, with my windows still open.

## Before you try it

I built duo for my own laptop, an HP Victus 15 (i7-12650H, RTX 3050, 16 GB, 1080p 144 Hz) running EndeavourOS. I publish
it so others can read it, borrow from it or adapt it. It isn't a general-purpose distribution:

- It takes over the login screen, boot menu, firewall and the settings of the apps it themes.
- It installs the apps I use every day, such as Firefox, Thunar, LibreOffice, mpv and Prism Launcher. The
  [install guide](docs/install.md#what-gets-installed) lists them.
- It offers to remove other desktops and XWayland. It shows the list and waits for a yes.
- Some parts assume my hardware: the GPU addresses, the HP fan switch and the font sizes.

Please read the [install guide](docs/install.md) and do a dry run first.

## Quick start

```bash
sudo pacman -S --needed git
git clone https://github.com/Amitaash-Rao-R/duo.git ~/duo
cd ~/duo
sudo ./install.sh --dry-run     # shows every step, changes nothing
sudo ./install.sh
```

To go back: `sudo ~/duo/install.sh --rollback`

## Keys to start with

| Keys | Action | Keys | Action |
|---|---|---|---|
| Super+Enter | terminal | Alt+Space | launcher |
| Super+X | control center | Super+A | calendar and notifications |
| Super+Q | close window | Super+1…9 | workspace |
| Super+Esc | power menu | **Super+/** | **every shortcut, searchable** |

## What's in the repo

```
install.sh     installer, updater and rollback
bin/           the duo command and its helpers
shell/         the Quickshell shell, login screen and lock screen
config/        what goes to ~/.config
system/        what goes to /etc and /usr/local
packages/      what I install, build and offer to remove
theme/         the palette and wallpapers
tools/         checks: contrast table, session report, wallpaper generator
docs/          the full documentation
```

## Status

duo is my own setup and I still change it. Known gaps:

- I haven't tested HDMI output on a real screen yet since I last reworked it.
- Trackpad swipes work only in Sway.
- Frosted panels are Sway-only by design, so games in i3 aren't slowed down.

If something breaks or could be better, please open an issue.

## Built with

[SwayFX](https://github.com/wlrfx/swayfx), [i3](https://i3wm.org), [Quickshell](https://quickshell.org),
[picom](https://github.com/yshui/picom), [greetd](https://git.sr.ht/~kennylevinsen/greetd),
[i3lock-color](https://github.com/Raymo111/i3lock-color), [Atkinson Hyperlegible](https://www.brailleinstitute.org/freefont/)
and [Papirus](https://github.com/PapirusDevelopmentTeam/papirus-icon-theme). Thank you to everyone who maintains them.

## License

I released duo under the [MIT License](LICENSE).
