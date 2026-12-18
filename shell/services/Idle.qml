pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Stay-awake switch. swayidle (sway) or xss-lock + the X screensaver (i3) do the dimming and locking;
// "duo idle" pauses them.
Singleton {
    id: root
    property bool awake: false
    property string why: ""

    function toggle() { awake = !awake; flip.running = true }
    function refresh() { status.running = true }
    // the idle dimmer writes this file before it dims, so dimming never shows the brightness bar
    function dimmed(): bool { dim.reload(); dim.waitForJob(); return dim.loaded }

    FileView { id: dim; path: Sys.run + "/dimmed"; printErrors: false; blockLoading: true }
    Process { id: flip; command: ["duo", "idle", "toggle"]; onExited: root.refresh() }
    Process {
        id: status
        running: true
        command: ["duo", "idle", "status"]
        stdout: StdioCollector { onStreamFinished: root.awake = text.trim() === "awake" }
    }
}
