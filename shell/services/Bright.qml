pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

Singleton {
    id: root
    property string device: ""
    property int max: 0
    property int raw: 0
    readonly property bool available: max > 0
    readonly property real value: available ? raw / max : 0
    readonly property string icon: value < 0.34 ? Icons.briLow : value < 0.67 ? Icons.briMid : Icons.briHigh
    property bool armed: false
    property bool dimmed: false
    signal changed()

    function set(v: real) {
        if (!available) return;
        const pct = Math.max(1, Math.min(100, Math.round(v * 100)));
        raw = Math.round(max * pct / 100);
        pending = pct; push.start();
    }
    property int pending: 0
    Timer { id: push; interval: 40; onTriggered: Quickshell.execDetached(["brightnessctl", "-q", "-d", root.device, "set", root.pending + "%"]) }

    Process {
        running: true
        command: ["brightnessctl", "-m", "-c", "backlight"]
        stdout: StdioCollector {
            onStreamFinished: {
                const f = text.split("\n")[0].split(",");
                if (f.length < 5 || !parseInt(f[4])) return;
                root.device = f[0]; root.max = parseInt(f[4]); root.raw = parseInt(f[2]);
                file.path = "/sys/class/backlight/" + f[0] + "/brightness";
                arm.start();
            }
        }
    }
    Timer { id: arm; interval: 1000; onTriggered: root.armed = true }
    FileView {
        id: file
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            const v = parseInt(text());
            if (isNaN(v) || v === root.raw) return;
            root.raw = v;
            // idle.sh dimming the screen, and waking it again, are not worth showing
            if (Idle.dimmed()) { root.dimmed = true; return }
            if (root.dimmed) { root.dimmed = false; return }
            if (root.armed) root.changed();
        }
    }
}
