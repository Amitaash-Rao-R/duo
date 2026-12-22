pragma Singleton
import QtQuick
import Quickshell

// Everything that differs between the Wayland session (sway) and the X11 session (i3) goes through here or the duo CLI.
Singleton {
    readonly property string home: Quickshell.env("HOME")
    readonly property bool wayland: (Quickshell.env("WAYLAND_DISPLAY") || "") !== ""
    readonly property string session: wayland ? "sway" : "i3"
    readonly property string run: Quickshell.env("XDG_RUNTIME_DIR") ? Quickshell.env("XDG_RUNTIME_DIR") + "/duo" : home + "/.local/state/duo/run"

    function exec(cmd: var) { Quickshell.execDetached(cmd) }
    // sh("script using $1", arg1, ...): arguments are never pasted into the script text
    function sh(script: string, args: var) { Quickshell.execDetached(["sh", "-c", script, "sh"].concat(args || [])) }
    function duo(args: var) { Quickshell.execDetached(["duo"].concat(args)) }
    function inTerminal(cmd: var) { Quickshell.execDetached([Settings.terminal, "-e"].concat(cmd)) }
    function copy(text: string) {
        Quickshell.clipboardText = text;
        if (wayland) sh('printf %s "$1" | wl-copy', [text]);
        else sh('printf %s "$1" | xclip -selection clipboard -i', [text]);
    }
    // the shell command that puts stdin on the clipboard, for pipelines
    readonly property string copyCmd: wayland ? "wl-copy" : "xclip -selection clipboard -i"
    readonly property string copyImageCmd: wayland ? "wl-copy -t image/png" : "xclip -selection clipboard -t image/png -i"
    function notify(title: string, body: var, app: var, critical: var) {
        Quickshell.execDetached(["notify-send", "-a", app || "osd-info"].concat(critical ? ["-u", "critical"] : [], ["--", title, body || ""]));
    }
    function iconFor(name: var, fallback: var): string {
        if (!name) return fallback ? Quickshell.iconPath(fallback, true) : "";
        if (name.startsWith("/")) return "file://" + name;
        if (/^(file|image|qrc):/.test(name)) return name;
        return Quickshell.iconPath(name, true) || (fallback ? Quickshell.iconPath(fallback, true) : "");
    }
}
