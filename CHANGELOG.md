# Changelog

I list what changed for the person using duo. The commit history has the details.

## Unreleased

- New installs also get M4A/AAC support in Amberol, Android phones and video previews in Thunar, and a monitor picker for screen sharing.
- The install guide lists the apps that get installed, and explains `multilib`.
- The bar no longer flashes in fullscreen the first time the volume or brightness changes in Sway.
- Panels close cleanly: the thin rim fades out first, and the last pixels no longer creep.
- In i3, unplugging an external screen moves its windows back to the laptop, and `duo hdmi off` works after unplugging too.
- Removed unused code and icons, and tidied comments and formatting. Nothing looks or behaves differently.

## 1.0.0 (2026-12-23)

### Added
- `duo update` and `duo reload`: apply changes to the running session without a restart
- Frosted panels, window animations and three-finger trackpad swipes in Sway
- Spring motion for panels, and notifications at the top right
- Night light, with a switch in the control center
- Sleep after 15 idle minutes on battery
- USB sticks and memory cards mount when plugged in
- Default apps for photos, PDFs, music, text and Office files
- Documentation in `docs/`

### Changed
- Updates keep the settings files you edited
- Sway and i3 match more closely: key repeat, lock screen, clipboard pictures and names
- The login screen uses your wallpaper and clock format
- Finer brightness steps at the low end
- Music no longer stops the screen from locking; video still does

### Fixed
- Suspend always locks first, and stops if the lock fails
- HDMI in i3 turns off properly and extends the desktop (not yet tested on a real screen)
- Cut-off letters in GTK 4 apps
- The bar keeps updating when window titles change very quickly

## Before 1.0.0 (2026-12-18 to 2026-12-22)

- First version: Sway and i3 with one Quickshell shell, one theme and an installer with rollback
- Fresh EndeavourOS installs, a clean boot menu and a faster start
- SwayFX, rounded corners, a drop-down terminal and more layouts
