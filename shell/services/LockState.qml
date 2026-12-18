pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam
import qs.core

Singleton {
    id: root
    property bool locked: false
    property bool secure: false
    property string input: ""
    property bool busy: pam.active
    property string message: ""
    property bool failed: false
    signal shake()

    // The marker outlives a crash: a restarted shell locks again straight away.
    // only sway uses this lock; i3 uses i3lock-color through "duo lock"
    function lock() { if (!Sys.wayland) { Sys.duo(["lock"]); return } if (locked) return; input = ""; message = ""; failed = false; UI.close(); Sys.sh('mkdir -p "$1" && : > "$1/locked"', [Sys.run]); locked = true }
    function unlock() { input = ""; message = ""; locked = false; Sys.sh('rm -f "$1/locked"', [Sys.run]) }
    function submit() { if (!input.length || pam.active) return; message = ""; failed = false; pam.start() }

    PamContext {
        id: pam
        config: Settings.pamService
        onPamMessage: {
            if (responseRequired) respond(root.input);
            else if (message) root.message = message.replace(/\s+/g, " ").trim();
        }
        onCompleted: r => {
            root.input = "";
            if (r === PamResult.Success) { root.unlock(); return }
            root.failed = true;
            if (!root.message) root.message = r === PamResult.MaxTries ? "Too many tries. Wait a moment." : r === PamResult.Failed ? "Wrong password" : "Could not check the password";
            root.shake();
        }
        onError: { root.input = ""; root.failed = true; root.message = "Sign-in service unavailable. Press Ctrl+Alt+F3 to recover."; root.shake() }
    }
    FileView { path: Sys.run + "/locked"; printErrors: false; blockLoading: true; Component.onCompleted: { waitForJob(); if (loaded && Sys.wayland) root.locked = true } }
}
