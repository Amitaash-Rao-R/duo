pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The one palette used everywhere (GRUB, login, terminal, GTK, Qt, this shell).
// Contrast against bg #1c1f22: text 11.5, dim 7.0, accent 8.0, warn 8.4, bad 7.0, good 8.6 (all WCAG AAA for UI text).
// Status is never shown by color alone: every state also has an icon or a word.
Singleton {
    id: root
    readonly property string home: Quickshell.env("HOME")
    readonly property string conf: home + "/.config/duo"
    property string wallpaper: ""

    function alpha(c: color, a: real): color { return Qt.rgba(c.r, c.g, c.b, a) }

    readonly property color bg: "#1c1f22"
    readonly property color panel: "#25292d"
    readonly property color text: "#dcd7cb"
    readonly property color dim: "#a3a9ae"
    readonly property color accent: "#8fb8de"
    readonly property color inkAccent: "#16202a"
    readonly property color bad: "#ee8f7c"
    readonly property color inkBad: "#2b1611"
    readonly property color warn: "#e0b16f"
    readonly property color good: "#a9c29b"
    readonly property color fill1: alpha(text, 0.05)
    readonly property color fill2: alpha(text, 0.09)
    readonly property color fill3: alpha(text, 0.15)
    readonly property color stroke: alpha(text, 0.08)

    // Atkinson Hyperlegible was designed for low-vision readers; icons come from the Nerd Font
    readonly property string ui: "Atkinson Hyperlegible"
    readonly property string icon: "JetBrainsMono Nerd Font Propo"

    readonly property list<real> ease: [0.22, 1, 0.36, 1, 1, 1]

    function refresh() { wall.running = true }
    Component.onCompleted: wall.running = true
    Process {
        id: wall
        command: ["readlink", "-f", root.conf + "/wallpaper"]
        stdout: StdioCollector { onStreamFinished: { const p = text.trim(); if (p) root.wallpaper = p } }
    }
}
