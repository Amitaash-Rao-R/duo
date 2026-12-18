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
    property bool watching: false
    function refresh() { st.running = true }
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
                }
            }
        }
    }
    Process { id: flip; command: ["duo", "warp", "toggle"]; onExited: root.refresh() }
}
