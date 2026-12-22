# Install

I wrote the installer to be careful: it checks first, backs up every file it changes, stops at the first error and tells
you how to undo. Even so, back up your own data before you run it.

## What it needs

- Arch Linux or EndeavourOS. A fresh "No Desktop" EndeavourOS install works.
- An Intel GPU. An NVIDIA GPU is optional; I install its driver if one is found.
- An internet connection.
- The `multilib` repository, because some graphics and gaming packages come from it. To turn it on:
  ```bash
  sudo sed -i '/^#\[multilib\]/,/^#Include/ s/^#//' /etc/pacman.conf
  sudo pacman -Syu
  ```
  If it's off, the installer stops before changing anything.

## Steps

I run it from a text console, because it replaces the login screen.

1. Save your work, press **Ctrl+Alt+F3** and log in. On a fresh install you are already on a console.
2. Check the network. If it's down, use `nmtui`.
3. If a graphical login is running, stop it: `sudo systemctl stop display-manager`
4. Get duo:
   ```bash
   sudo pacman -S --needed git
   git clone https://github.com/Amitaash-Rao-R/duo.git ~/duo && cd ~/duo
   ```
5. Preview: `sudo ./install.sh --dry-run`
6. Install: `sudo ./install.sh`
7. Restart: `sudo reboot`

## What gets installed

| For | App |
|---|---|
| Web | Firefox |
| Files | Thunar |
| Terminal | Alacritty |
| Photos | Loupe |
| PDFs and comics | Papers |
| Video | mpv |
| Music | Amberol |
| Text and code | GNOME Text Editor |
| Office documents | LibreOffice (stable branch) |
| Archives | File Roller |
| Sound settings | pavucontrol |
| Minecraft | Prism Launcher, with GameMode |

It also installs what the desktop needs to run: both window managers, the shell, sound, Bluetooth, networking, graphics drivers,
fonts, themes and small tools for screenshots, the clipboard and brightness. SwayFX and i3lock-color come from the AUR.

I don't install Steam, Docker, virtual machines, OBS or password managers. The docs mention them only to say how they work with duo.

The exact lists are in [`packages/repo.txt`](../packages/repo.txt) and [`packages/aur.txt`](../packages/aur.txt).

## What it does

1. **Checks** the system, without changing anything.
2. **Saves** package lists, enabled services, boot time and memory to `/var/backups/duo/STAMP`. It also makes a Timeshift
   snapshot if Timeshift is set up.
3. **Packages:** updates the system and installs what both sessions need. It shows the build script of each AUR package it builds and
   asks first.
4. **System files:** login screen, shell, power, GPU, firewall and console.
5. **Boot:** boot menu, kernel options and initramfs.
6. **Services:** login manager, firewall and on-demand services.
7. **Your settings:** themes and configuration for both sessions.
8. **Removals:** shows old desktops and tools it wants to remove, and waits for a yes.
9. **Checks** the result.

Logs go to `/var/log/duo/`. It never runs `grub-install` or `efibootmgr`, and never touches Windows partitions.

## Options

| Command | What it does |
|---|---|
| `sudo ./install.sh` | installs or updates; safe to run again |
| `--dry-run` | prints every step, changes nothing |
| `--quick` | applies only what changed in duo: no system update, no boot changes |
| `--rollback [STAMP]` | undoes the latest install, or a specific one |
| `--user NAME` | sets up another account |
| `--reset-config` | replaces edited settings with mine, keeping a backup |

## Updating

```bash
duo update
```

This pulls the newest version and applies it to the running session. It says so when a change needs a full install and a
restart. Files you edited in `~/.config` stay yours. If my version of one changed too, I save it next to yours as
`NAME.duo-new`.

## Undoing

```bash
sudo ~/duo/install.sh --rollback
ls /var/backups/duo                               # all installs
sudo ~/duo/install.sh --rollback 20261218-120000  # a specific one
```

This restores files and services, reinstalls the repository packages that were removed, and asks before removing the ones it
added. It lists removed AUR packages so you can rebuild them. Restart afterwards.

## Checking the result

Run this in each session, right after logging in:

```bash
~/duo/tools/verify.sh
```

It reports boot time, idle memory, XWayland, the NVIDIA GPU's state, the power profile and the contrast table. To check that
Minecraft uses the NVIDIA GPU, press **F3** in the game: the right side should name it.
