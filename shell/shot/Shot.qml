import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services
import qs.ui

// Screenshot overlay: the screen freezes, then drag an area, click a window, or press Enter for everything.
Scope {
    id: root
    property bool active: false
    property bool frozen: false
    property int stamp: 0
    property string output: ""
    property var windows: []
    function start() {
        if (active || LockState.locked) return;
        UI.close();
        output = Wm.focusedMonitor || Quickshell.screens[0].name;
        windows = []; active = true; frozen = false; delay.start();
    }
    function stop() { active = false; frozen = false; Sys.sh('rm -f "$1"', [Sys.run + "/freeze.png"]) }
    Timer { id: delay; interval: Settings.ms(130) + 20; onTriggered: { grab.running = true; root.windows = Wm.windows.filter(c => c.output === root.output && Wm.monitor(root.output) && c.ws === Wm.monitor(root.output).ws) } }
    Process {
        id: grab
        command: ["sh", "-c", 'mkdir -p "$1" && chmod 700 "$1" && grim -l 1 -o "$2" "$1/freeze.png"', "sh", Sys.run, root.output]
        onExited: code => { if (code === 0) { root.stamp++; root.frozen = true } else { root.stop(); Sys.notify("Screenshot failed", "grim could not capture the screen") } }
    }
    LazyLoader {
        active: root.active && root.frozen
        PanelWindow {
            id: w
            screen: Quickshell.screens.find(s => s.name === root.output) ?? Quickshell.screens[0]
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.namespace: "duo-shot"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            property rect sel: Qt.rect(0, 0, 0, 0)
            property bool dragging: false
            property var under: null
            readonly property var geo: Wm.monitor(root.output) ?? ({ x: 0, y: 0 })
            readonly property rect area: dragging ? sel : under ? Qt.rect(under.x - geo.x, under.y - geo.y, under.width, under.height) : Qt.rect(0, 0, 0, 0)
            readonly property bool has: area.width > 3 && area.height > 3
            function save(r) {
                const x = Math.max(0, Math.round(r.x)), y = Math.max(0, Math.round(r.y));
                const wd = Math.min(w.width - x, Math.round(r.width)), ht = Math.min(w.height - y, Math.round(r.height));
                if (wd < 1 || ht < 1) { root.stop(); return }
                const k = shot.sourceSize.width / w.width || 1;
                crop.x = 0; crop.width = wd; crop.height = ht; inCrop.x = -x; inCrop.y = -y;
                const out = Qt.formatDateTime(new Date(), "yyyy-MM-dd_HH-mm-ss") + ".png";
                const ok = crop.grabToImage(res => {
                    const tmp = Sys.run + "/shot.png", good = res.saveToFile(tmp);
                    root.stop();
                    if (good) Sys.sh('d=$(xdg-user-dir PICTURES 2>/dev/null || echo "$HOME/Pictures")/Screenshots; f="$d/$2"; if mkdir -p "$d" && mv "$1" "$f"; then wl-copy -t image/png < "$f"; notify-send -a Screenshot -i "$f" -- "Screenshot saved" "Copied to the clipboard"; else notify-send -a Screenshot -- "Screenshot failed" "Could not write to $d"; fi', [tmp, out]);
                    else Sys.notify("Screenshot failed", "Could not write the picture");
                }, Qt.size(Math.round(wd * k), Math.round(ht * k)));
                if (!ok) root.stop();
            }
            // off to the side: holds the exact pixels that get saved
            Item { id: crop; width: 1; height: 1; clip: true; Image { id: inCrop; width: w.width; height: w.height; source: shot.source; cache: true; smooth: false } }
            Image { id: shot; anchors.fill: parent; source: "file://" + Sys.run + "/freeze.png?" + root.stamp; smooth: false }
            Item {
                id: dim
                anchors.fill: parent
                opacity: 0
                Component.onCompleted: opacity = 1
                Behavior on opacity { NumberAnimation { duration: Settings.ms(140) } }
                readonly property color c: Qt.rgba(0, 0, 0, 0.5)
                readonly property rect a: w.has ? w.area : Qt.rect(0, 0, 0, 0)
                Rectangle { color: dim.c; width: parent.width; height: w.has ? Math.max(0, dim.a.y) : parent.height }
                Rectangle { visible: w.has; color: dim.c; y: dim.a.y + dim.a.height; width: parent.width; height: Math.max(0, parent.height - y) }
                Rectangle { visible: w.has; color: dim.c; y: dim.a.y; height: dim.a.height; width: Math.max(0, dim.a.x) }
                Rectangle { visible: w.has; color: dim.c; y: dim.a.y; height: dim.a.height; x: dim.a.x + dim.a.width; width: Math.max(0, parent.width - x) }
                Rectangle { visible: w.has; x: dim.a.x - 2; y: dim.a.y - 2; width: dim.a.width + 4; height: dim.a.height + 4; color: "transparent"; border.width: 2; border.color: Theme.accent; radius: 3 }
                Rectangle {
                    visible: w.has
                    x: Math.min(parent.width - width - 8, Math.max(8, dim.a.x)); y: dim.a.y + dim.a.height + 42 < parent.height ? dim.a.y + dim.a.height + 10 : Math.max(8, dim.a.y + dim.a.height - 40)
                    width: st.implicitWidth + 22; height: 30; radius: 15; color: Theme.bg
                    Txt { id: st; anchors.centerIn: parent; text: Math.round(dim.a.width) + " × " + Math.round(dim.a.height); font.pixelSize: 18; bold: true; font.features: ({ "tnum": 1 }) }
                }
            }
            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.CrossCursor
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                property point p0
                function pickUnder(x, y) {
                    const hit = root.windows.filter(c => x >= c.x - w.geo.x && y >= c.y - w.geo.y && x < c.x - w.geo.x + c.width && y < c.y - w.geo.y + c.height);
                    w.under = hit.find(c => c.floating) ?? hit.find(c => c.focused) ?? hit[0] ?? null;
                }
                onPressed: m => { if (m.button === Qt.RightButton) { root.stop(); return } p0 = Qt.point(m.x, m.y) }
                onPositionChanged: m => {
                    if (!(m.buttons & Qt.LeftButton)) { pickUnder(m.x, m.y); return }
                    if (!w.dragging && Math.abs(m.x - p0.x) + Math.abs(m.y - p0.y) < 6) return;
                    w.dragging = true;
                    w.sel = Qt.rect(Math.max(0, Math.min(p0.x, m.x)), Math.max(0, Math.min(p0.y, m.y)), Math.abs(m.x - p0.x), Math.abs(m.y - p0.y));
                }
                onReleased: m => { if (m.button === Qt.LeftButton && w.has) w.save(w.area) }
            }
            Blob {
                anchors.horizontalCenter: parent.horizontalCenter
                width: hint.implicitWidth + 44; height: 44; lift: 0.5; opacity: w.dragging ? 0 : 1
                Behavior on opacity { NumberAnimation { duration: Settings.ms(120) } }
                Row { id: hint; anchors.centerIn: parent; spacing: 16; Keycap { keys: "Drag"; label: "Area" } Keycap { keys: "Click"; label: "Window" } Keycap { keys: "Enter"; label: "Full screen" } Keycap { keys: "Esc"; label: "Cancel" } }
            }
            Item { focus: true; Keys.onEscapePressed: root.stop(); Keys.onReturnPressed: w.save(Qt.rect(0, 0, w.width, w.height)) }
        }
    }
}
