pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Decides when the small level indicator shows: volume, microphone, brightness, Caps and Num Lock.
Singleton {
    id: root
    property string kind: ""
    property bool active: false
    property bool alive: false         // the window exists: while shown, and while it slides away
    property string title: ""
    property string body: ""
    property string glyph: ""
    function show(k: string) {
        if (UI.panel === "control" || LockState.locked) return;
        kind = k; active = true; alive = true; gone.restart(); unload.stop();
    }
    // short status line from a script (theme, color picker, wallpaper): shown in the island, never kept
    function message(t: string, b: string, g: string) {
        if (LockState.locked) return;
        title = t || ""; body = b || ""; glyph = g || "";
        kind = "msg"; active = true; alive = true; gone.restart(); unload.stop();
    }
    Timer { id: gone; interval: root.kind === "msg" ? 2200 : Settings.osdMs; onTriggered: { root.active = false; unload.restart() } }
    Timer { id: unload; interval: Settings.ms(420) + 60; onTriggered: root.alive = false }
    Connections { target: Audio; function onOutputMoved() { root.show("volume") } function onMicToggled() { root.show("mic") } }
    Connections { target: Bright; function onChanged() { root.show("brightness") } }

    property bool caps: false
    property bool num: false
    property bool ledsReady: false
    Process {
        running: true
        command: ["sh", "-c", "for k in capslock numlock; do ls -d /sys/class/leds/*::$k 2>/dev/null | head -1; done"]
        stdout: StdioCollector {
            onStreamFinished: { for (const l of text.trim().split("\n")) {
                if (l.endsWith("capslock")) capsF.path = l + "/brightness";
                if (l.endsWith("numlock")) numF.path = l + "/brightness";
            } }
        }
    }
    FileView { id: capsF; printErrors: false; onLoaded: { const v = parseInt(text()) > 0; if (v !== root.caps) { root.caps = v; if (root.ledsReady) root.show("caps") } } }
    FileView { id: numF; printErrors: false; onLoaded: { const v = parseInt(text()) > 0; if (v !== root.num) { root.num = v; if (root.ledsReady) root.show("num") } } }
    Timer { interval: 200; repeat: true; running: capsF.path !== "" || numF.path !== ""; onTriggered: { if (capsF.path) capsF.reload(); if (numF.path) numF.reload() } }
    Timer { interval: 1500; running: true; onTriggered: root.ledsReady = true }
}
