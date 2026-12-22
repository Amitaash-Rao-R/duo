# How it works

## Starting a session

`duo-greeter` shows the login screen. `duo-session` then starts Sway or i3 with only its own environment and clears what the other
session set, so nothing leaks between them. Each window manager runs `duo init` once, which starts the shell and helpers.

## One shell, two display systems

`shell/shell.qml` checks which session it is in and loads the matching parts:

- `bar/`, `panels/`, `services/`, `ui/` and `core/` are shared.
- `lock/` and `shot/` are for Wayland: the session lock and the frozen screenshot.
- `x11/` is for i3: a dock window for the bar, overlay windows for panels and a clipboard watcher.

Quickshell can't do everything on X11, so I fill the gaps there:

| Job | Sway | i3 |
|---|---|---|
| Lock | Quickshell, swaylock as a fallback | i3lock-color |
| Idle | swayidle | xss-lock and the X screensaver |
| Screenshots | grim with a frozen overlay | maim and slop |
| Clipboard history | wl-paste into cliphist | the shell feeds cliphist |
| Wallpaper | the shell | xwallpaper |
| Night light | gammastep | gammastep |

## Helpers

- `duo-media-awake` keeps the screen on while a video plays.
- `duo-usb` mounts USB sticks and memory cards when they're plugged in, but not while the screen is locked.
- The idle helper restarts `swayidle` or `xss-lock` if they stop, because they lock the screen before sleep.

## Updates that keep your edits

The installer remembers the version of each settings file it last installed. If yours still matches, it updates the file. If you
changed it, yours stays. On the first install it takes over existing settings and backs them up.

## Boot

Before duo, my laptop took 12.97 s to boot, 5.3 s of it firmware. I cut the rest by:

- mounting `/boot/efi` on first use (it cost 1.1 s)
- starting Docker, libvirt and WARP on demand (Docker cost 0.9 s)
- loading the graphics drivers in parallel instead of from the initramfs
- dropping the fallback initramfs and shortening the boot menu

`tools/verify.sh` compares boot time with the value saved before the first install.

## Memory

My goal is under 800 MB per session, a minute after login with nothing open. In a test VM, Quickshell used about 125 MB of its own
and Sway about 43 MB. Panels load when opened and are freed shortly after closing. `tools/verify.sh` measures the real numbers.

## Security

- The firewall drops unsolicited incoming traffic. Docker and libvirt keep their own rules.
- Suspend waits for the lock screen, and stops if it can't lock.
- The login screen can't read your home folder. `duo look` copies your wallpaper and clock format to `/var/lib/duo/look`, which
  other accounts on the laptop can see.
