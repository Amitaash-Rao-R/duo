//@ pragma UseQApplication
//@ pragma IconTheme Papirus-Dark
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import qs.services
import qs.bar
import qs.x11
import qs.lock
import qs.shot

// One shell for both sessions. sway gets layer-shell surfaces (bar, wallpaper, lock, screenshot overlay);
// i3 gets a dock bar and override-redirect overlays, and uses i3lock-color, maim and xwallpaper for the rest.
ShellRoot {
    // ---- sway
    LazyLoader { active: Sys.wayland; Scope {
        Variants { model: Quickshell.screens; Wallpaper {} }
        Variants { model: Quickshell.screens; TopBar {} }
        OsdIsland {}
    } }
    LazyLoader { id: waylandExtras; active: Sys.wayland; Scope {
        function shot() { s.start() }
        Lock {}
        Shot { id: s }
    } }

    // ---- i3
    LazyLoader { active: !Sys.wayland; Scope {
        Variants { model: Quickshell.screens; BarX {} }
        ClipWatchX {}
    } }

    Component.onCompleted: { Quickshell.inhibitReloadPopup(); Osd.kind; Notifs.dnd; Auth.registered; Power.percent; Wm.windows }

    // the duo CLI talks to this
    IpcHandler {
        target: "duo"
        function panel(name: string, page: string): string {
            if (LockState.locked) return "locked";
            if (!UI.known.includes(name)) return "unknown";
            UI.toggle(name, page); return "ok";
        }
        function close(): void { UI.close() }
        function lock(): string { if (!Sys.wayland) return "x11"; LockState.lock(); return "ok" }
        function secure(): bool { return LockState.locked && LockState.secure }
        function shot(): string { if (!Sys.wayland || !waylandExtras.item) return "x11"; waylandExtras.item.shot(); return "ok" }
        function dismiss(): void { Notifs.dismissCurrent() }
        function dismissAll(): void { Notifs.clear() }
        function dnd(): bool { Notifs.dnd = !Notifs.dnd; return Notifs.dnd }
        function wallpaper(): string { Wallpapers.next(); return "ok" }
        function refresh(): void { Theme.refresh() }
        function osd(kind: string): void { Osd.show(kind) }
        function leds(): void { Osd.leds() }
        function ping(): string { return "ok" }
    }
}
