pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Small states shown in the control center. Read only while it is open, so nothing polls at idle.
Singleton {
    id: root
    property string warp: "absent"     // on | off | absent
    property string gpu: ""            // asleep | active | ""  (read from sysfs: reading it never wakes the GPU)
    property string night: ""          // on | off  (on = warm colors between the times in shell.json)
    property bool watching: false
    function refresh() { st.running = true }
    function toggleNight() { nightFlip.running = true }
    function toggleWarp() { flip.running = true }
    Timer { interval: 3000; repeat: true; running: root.watching; triggeredOnStart: true; onTriggered: root.refresh() }
    Process {
        id: st
        command: ["duo", "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                for (const l of text.split("\n")) {
                    const [k, v] = l.split("=");
                    if (k === "warp") root.warp = v;
                    else if (k === "gpu") root.gpu = v;
                    else if (k === "night") root.night = v;
                }
            }
        }
    }
    Process { id: nightFlip; command: ["duo", "night", "toggle"]; onExited: root.refresh() }
    Process { id: flip; command: ["duo", "warp", "toggle"]; onExited: root.refresh() }
}
