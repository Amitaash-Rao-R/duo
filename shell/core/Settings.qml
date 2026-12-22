pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// User settings from ~/.config/duo/shell.json. Edits apply as soon as the file is saved.
Singleton {
    readonly property int barHeight: Math.max(34, Math.min(64, a.barHeight))
    readonly property int gap: 12          // the same gap the window managers use; keep them in step
    readonly property real speed: Math.max(0, a.animationSpeed)
    readonly property string clockFormat: a.clockFormat
    readonly property string dateFormat: a.dateFormat
    readonly property int toastMs: Math.max(1500, a.toastMs)
    readonly property int osdMs: Math.max(500, a.osdMs)
    readonly property bool showTitle: a.showTitle
    readonly property string wallpaperDir: (a.wallpaperDir || "~/Pictures/Wallpapers").replace(/^~(?=\/|$)/, Quickshell.env("HOME"))
    readonly property bool frosted: a.frostedPanels && (Quickshell.env("WAYLAND_DISPLAY") || "") !== ""     // SwayFX blurs what is behind; i3 stays solid
    readonly property string nightFrom: a.nightFrom
    readonly property string nightTo: a.nightTo
    readonly property string terminal: a.terminal || "alacritty"
    readonly property string pamService: a.pamService || "duo-lock"

    // 0 turns animation off, 1 is normal, 2 is twice as fast
    function ms(n: real): int { return speed === 0 ? 0 : Math.round(n / speed) }

    FileView {
        path: Quickshell.env("HOME") + "/.config/duo/shell.json"
        watchChanges: true
        onFileChanged: reload()
        printErrors: false
        JsonAdapter {
            id: a
            property int barHeight: 52
            property real animationSpeed: 1.5
            property string clockFormat: "HH:mm"
            property string dateFormat: "ddd d MMM"
            property int toastMs: 5000
            property int osdMs: 1500
            property bool showTitle: true
            property string wallpaperDir: "~/Pictures/Wallpapers"
            property bool frostedPanels: true
            property string nightFrom: "19:30"
            property string nightTo: "07:00"
            property string terminal: "alacritty"
            property string pamService: "duo-lock"
        }
    }
}
