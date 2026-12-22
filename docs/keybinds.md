# Keybinds

I keep one keybind file for both sessions, so Sway and i3 behave the same. Press **Super+/** to search the list on screen.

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

| Layout | Keys |
|---|---|
| Side by side (default) or stacked splits | Super+G |
| Tabbed | Super+Shift+T, or Super+M to switch on and off |
| Stacking, titles listed on top | Super+Shift+Y |
| Floating | Super+Space |
| Fullscreen | Super+F |
| Back to splits | Super+Shift+G |

The scratchpad hides a window with Super+Shift+− and shows it again with Super+−.

## Trackpad (Sway)

| Three-finger swipe | Action |
|---|---|
| Left / right | next / previous workspace |
| Up | launcher |
| Down | calendar and notifications |

## Changing them

I keep the binds in `~/.config/duo/keys.conf`. A `#> Category|Description` line above a bind adds it to the Super+/ list.
Press Super+Shift+R to reload.
