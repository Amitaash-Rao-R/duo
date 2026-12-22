pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Workspaces and windows from sway or i3. Both speak the same IPC, so one parser serves both sessions.
// Any event re-reads the workspace list and the tree (a few kB), at most once every 40 ms (300 ms for title changes,
// which some programs send many times a second). A steady stream of events delays a read, but never cancels it.
Singleton {
    id: root
    readonly property string msg: Sys.wayland ? "swaymsg" : "i3-msg"
    property var workspaces: []        // { num, name, output, focused, visible, urgent }
    property var windows: []           // { id, app, title, focused, floating, fullscreen, ws, output, x, y, width, height }
    property var outputs: []           // { name, x, y, width, height, ws }
    property string focusedMonitor: ""
    readonly property var focusedWindow: windows.find(w => w.focused) ?? null
    readonly property real focusedId: focusedWindow ? focusedWindow.id : -1     // i3 ids do not fit in an int

    function monitor(name: string): var { return outputs.find(o => o.name === name) ?? null }
    function workspacesOn(name: string): var {
        const own = workspaces.filter(w => w.output === name);
        const used = {};
        for (const w of windows) used[w.ws] = true;
        // 1-5 always show as dots, so the layout never jumps; others appear once they exist
        const nums = own.map(w => w.num).filter(n => n > 0);
        const top = Math.max(5, ...nums);
        const out = [];
        for (let n = 1; n <= top; n++) {
            const w = own.find(x => x.num === n);
            if (!w && workspaces.some(x => x.num === n)) continue;      // lives on another monitor
            out.push({ num: n, name: w ? w.name : String(n), focused: !!w && w.focused, visible: !!w && w.visible, urgent: !!w && w.urgent, used: !!w && !!used[w.name] });
        }
        return out;
    }
    function windowsOn(name: string): var {
        const o = monitor(name);
        if (!o) return [];
        return windows.filter(w => w.ws === o.ws);
    }
    function isFullscreen(name: string): bool { return windowsOn(name).some(w => w.fullscreen) }
    function layoutOn(name: string): string {
        const o = monitor(name);
        return o ? (layouts[o.ws] ?? "") : "";
    }
    property var layouts: ({})

    function dispatch(cmd: string) { Quickshell.execDetached([msg, cmd]) }
    function focus(id: real) { dispatch("[con_id=" + id + "] focus") }
    function close(id: real) { dispatch("[con_id=" + id + "] kill") }
    function goTo(num: int) { dispatch("workspace number " + num) }
    function sendTo(num: int) { dispatch("move container to workspace number " + num) }

    function parse(wsText: string, treeText: string) {
        let ws, tree;
        try { ws = JSON.parse(wsText); tree = JSON.parse(treeText) } catch (e) { return }
        root.workspaces = ws.filter(w => w.name !== "__i3_scratch").map(w => ({ num: w.num, name: w.name, output: w.output, focused: w.focused, visible: w.visible, urgent: w.urgent }));
        const f = ws.find(w => w.focused);
        if (f) root.focusedMonitor = f.output;

        const wins = [], outs = [], lay = {};
        const leaf = n => (n.nodes || []).length === 0 && (n.floating_nodes || []).length === 0 && (n.pid > 0 || n.window > 0 || !!n.app_id);
        function walk(n, out, wsName, floating) {
            if (n.type === "output" && n.name !== "__i3") {
                const vis = ws.find(w => w.output === n.name && w.visible);
                out = n.name;
                outs.push({ name: n.name, x: n.rect.x, y: n.rect.y, width: n.rect.width, height: n.rect.height, ws: vis ? vis.name : "" });
            }
            if (n.type === "workspace") {
                if (n.name === "__i3_scratch") return;
                wsName = n.name;
                lay[n.name] = n.layout;
            }
            if (wsName && (n.type === "con" || n.type === "floating_con")) {
                if (leaf(n)) {
                    const p = n.window_properties || {};
                    wins.push({ id: n.id, app: n.app_id || p.class || p.instance || "", title: n.name || "", focused: n.focused, floating: floating,
                        fullscreen: n.fullscreen_mode > 0, ws: wsName, output: out, x: n.rect.x, y: n.rect.y, width: n.rect.width, height: n.rect.height });
                }
            }
            for (const c of n.nodes || []) walk(c, out, wsName, floating);
            for (const c of n.floating_nodes || []) walk(c, out, wsName, true);
        }
        walk(tree, "", "", false);
        root.outputs = outs;
        root.layouts = lay;
        root.windows = wins;
    }

    // re-read on every event; the event body itself is not needed
    Process {
        id: events
        running: true
        command: [root.msg, "-t", "subscribe", "-m", '["workspace","window","output","mode"]']
        stdout: SplitParser { onRead: e => /"change":\s*"title"/.test(e.slice(0, 200)) ? titles.start() : soon.start() }
        onRunningChanged: if (running) soon.start()
        onExited: retry.restart()
    }
    Timer { id: retry; interval: 1500; onTriggered: events.running = true }
    Timer { id: soon; interval: 40; onTriggered: root.reread() }
    Timer { id: titles; interval: 300; onTriggered: root.reread() }
    function reread() { if (read.running) again = true; else read.running = true }
    property bool again: false
    Process {
        id: read
        command: ["sh", "-c", '"$1" -t get_workspaces; printf "\\n\\036\\n"; "$1" -t get_tree', "sh", root.msg]
        stdout: StdioCollector {
            onStreamFinished: {
                const i = text.indexOf("\n\x1e\n");
                if (i > 0) root.parse(text.slice(0, i), text.slice(i + 3));
            }
        }
        onExited: if (root.again) { root.again = false; soon.start() }
    }
}
