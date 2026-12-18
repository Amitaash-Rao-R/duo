pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// CPU / RAM, sampled only while the control center is open.
Singleton {
    id: root
    property real cpu: 0
    property real mem: 0
    property string memText: ""
    property real down: 0
    property real up: 0
    property string ip: ""
    property var prevCpu: null
    property var prevNet: null
    readonly property bool active: UI.panel === "control"

    function rate(b: real): string { return b > 1048576 ? (b / 1048576).toFixed(1) + " MB/s" : Math.round(b / 1024) + " KB/s" }

    onActiveChanged: { prevCpu = null; prevNet = null; if (active) ipProc.running = true }
    Timer {
        interval: 1500; repeat: true; triggeredOnStart: true; running: root.active
        onTriggered: { stat.reload(); memf.reload(); net.reload() }
    }
    FileView {
        id: stat; path: "/proc/stat"
        onLoaded: {
            const f = text().split("\n")[0].trim().split(/\s+/).slice(1, 9).map(Number);
            const idle = f[3] + f[4], total = f.reduce((a, b) => a + b, 0), p = root.prevCpu;
            if (p && total > p.total) root.cpu = 1 - (idle - p.idle) / (total - p.total);
            root.prevCpu = { idle, total };
        }
    }
    FileView {
        id: memf; path: "/proc/meminfo"
        onLoaded: {
            const g = k => { const m = text().match(new RegExp("^" + k + ":\\s+(\\d+)", "m")); return m ? +m[1] : 0 };
            const t = g("MemTotal"), a = g("MemAvailable");
            if (t) { root.mem = (t - a) / t; root.memText = ((t - a) / 1048576).toFixed(1) + " / " + (t / 1048576).toFixed(0) + " GB" }
        }
    }
    FileView {
        id: net; path: "/proc/net/dev"
        onLoaded: {
            const l = text().split("\n").find(x => x.trim().startsWith(Net.device + ":"));
            if (!Net.device || !l) { root.down = root.up = 0; return }
            const f = l.split(":")[1].trim().split(/\s+/).map(Number), now = Date.now(), p = root.prevNet;
            if (p && now > p.t) { root.down = Math.max(0, (f[0] - p.d) * 1000 / (now - p.t)); root.up = Math.max(0, (f[8] - p.u) * 1000 / (now - p.t)) }
            root.prevNet = { d: f[0], u: f[8], t: now };
        }
    }
    Process {
        id: ipProc
        command: ["ip", "-4", "-o", "addr", "show", "dev", Net.device || "lo"]
        stdout: StdioCollector { onStreamFinished: { const m = text.match(/inet ([\d.]+)/); root.ip = m && Net.device ? m[1] : "" } }
    }
}
