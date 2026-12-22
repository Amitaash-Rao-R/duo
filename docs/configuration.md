# Configuration

I keep settings in plain files. Edits survive updates.

## Shell: `~/.config/duo/shell.json`

Saving applies most of these at once.

| Setting | Default | What it changes |
|---|---|---|
| `barHeight` | `52` | bar height in pixels |
| `animationSpeed` | `1.5` | higher is faster, `0` turns motion off |
| `frostedPanels` | `true` | see-through, blurred panels (Sway only) |
| `clockFormat` | `"HH:mm"` | `"h:mm AP"` for a 12-hour clock |
| `dateFormat` | `"ddd d MMM"` | date in the bar |
| `toastMs` | `5000` | how long notifications stay |
| `osdMs` | `1500` | how long the volume and brightness display stays |
| `sleepOnBatteryMin` | `15` | idle minutes before sleeping on battery, `0` for never |
| `nightFrom`, `nightTo` | `"19:30"`, `"07:00"` | night light hours; run `duo reload` after a change |
| `nightWarmth` | `4500` | lower is warmer; run `duo reload` after a change |
| `showTitle` | `true` | window title in the bar |
| `wallpaperDir` | `"~/Pictures/Wallpapers/duo"` | where Super+T looks for wallpapers |
| `terminal` | `"alacritty"` | terminal the launcher uses |

## Idle and sleep

| Idle for | What happens |
|---|---|
| 4 min 50 s | the screen dims to 10 % |
| 5 min | it locks |
| 5 min 30 s | the screen turns off |
| about 15 min, on battery | it sleeps |

I hold this off while a video plays, or while **Stay awake** is on in the control center. Music doesn't stop the lock, but it does
stop the sleep.

## Default apps

I chose Loupe for photos, Papers for PDFs, mpv for video, Amberol for music, GNOME Text Editor for text, LibreOffice for
documents and File Roller for archives. To change one, right-click a file in Thunar, choose Open With and set your app as the
default. Your choice wins over mine.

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
| Cloudflare WARP | either | `yay -S cloudflare-warp-bin`, then the WARP button in Super+X starts and stops it |

## The `duo` command

The keybinds call this, and it works the same in both sessions. `duo help` prints the full list.

| Command | What it does |
|---|---|
| `duo update` | gets and applies the newest version |
| `duo reload` | restarts the shell and helpers |
| `duo wallpaper next` / `set FILE` | changes the wallpaper |
| `duo night toggle` | night light on or off |
| `duo idle toggle` | stay awake on or off |
| `duo hdmi on` / `off` | external screen: at once in i3, at the next login in Sway. In i3, unplugging moves its windows back to the laptop |
| `duo fan toggle` | HP fan at full speed or automatic |
| `duo ram` | memory in use and the biggest processes |
| `duo status` | WARP, NVIDIA and night light state |

Logs are in `~/.local/state/duo/`.
