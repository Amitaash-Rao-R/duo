# Design

I wanted a desktop that is easy on the eyes for long hours, feels quick and looks the same everywhere.

## Color

I use one palette for the login screen, console, both sessions, shell, terminal, GTK and Qt. I avoided pure white on pure black
because it glares.

| Role | Hex | on bg `#1c1f22` | on panel `#25292d` |
|---|---|---|---|
| Text | `#dcd7cb` | 11.53 AAA | 10.20 AAA |
| Secondary text | `#a3a9ae` | 6.97 AA | 6.17 AA |
| Accent (blue) | `#8fb8de` | 7.95 AAA | 7.03 AAA |
| Good | `#a9c29b` | 8.57 AAA | 7.59 AAA |
| Warning | `#e0b16f` | 8.43 AAA | 7.45 AAA |
| Error | `#ee8f7c` | 6.98 AA | 6.18 AA |
| Text on accent `#16202a` | | 7.91 AAA on accent | |

Every terminal color is at least 5.0:1 on the background. `python3 tools/contrast.py` prints the full table. I picked blue as the
accent because it stays distinct with red-green color blindness, and I never show a status by color alone.

## Type

My screen is 15.6" at 1920×1080, about 141 pixels per inch. I kept the scale at 1 so every pixel stays crisp in both sessions,
and made the text larger instead.

- **Interface:** Atkinson Hyperlegible, 11 pt in apps and 15–20 px in the shell. It was designed for low-vision readers, so I, l
  and 1 are easy to tell apart.
- **Terminal:** JetBrains Mono, 11 pt.
- **GTK 4 apps:** I turned font hinting off, because at this size it cut the tops off capital letters.

## Shape and motion

- 12 px gaps and window corners, and 2 px borders. The bar is 52 px high.
- Panels grow out of the bar instead of appearing from nowhere.
- Panels move on a damped spring, and settle in roughly 0.15 seconds. Sway windows glide for 110 ms.
- In Sway, panels are frosted glass. I kept the glass dark so text stays readable over a white window.

## Decisions

1. **Sway and i3.** They share a config language and an IPC protocol, so one keybind file and one shell can serve both.
2. **SwayFX instead of plain Sway.** I wanted rounded corners, shadows, blur and window animations. In i3, picom rounds the corners.
3. **No XWayland.** Anything that needs X11 gets a real X11 session.
4. **NVIDIA asleep by default.** Sway uses only the Intel GPU. HDMI is wired to the NVIDIA GPU on my laptop, so I switch it on
   when I need it.
5. **greetd with my own login screen.** It matches the lock screen. If it fails, tuigreet starts, and text logins on
   Ctrl+Alt+F2 to F6 always work.
6. **nftables instead of firewalld.** Incoming traffic is dropped, outgoing is allowed, and nothing stays in memory.
7. **A short boot menu.** Two seconds, no recovery submenu and no fallback initramfs.
8. **Services on demand.** Docker, libvirt and WARP start when I use them.
9. **Generated wallpapers.** `tools/make-assets.py` draws them from the palette.
