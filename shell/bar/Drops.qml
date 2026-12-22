import QtQuick
import qs.core
import qs.services
import qs.ui
import qs.panels

// Panels that grow down out of the bar: one under the clock, one under the status icons (notifications come out there too).
// The Wayland bar draws this inside its own surface; on X11 it lives in an overlay window just below the bar.
FocusScope {
    id: root
    property string mon: ""
    property bool full: false                // a fullscreen window is up: no toasts
    property bool live: true                 // off: shows nothing (another surface does it, see FullDrops)
    property real edgeY: 0                   // where the bar's lower edge is, in this item
    property real clockWidth: 200
    property real statusWidth: 200
    property real maxHeight: 900

    readonly property bool here: UI.screen === mon
    readonly property bool open: live && here && UI.panel !== ""
    readonly property bool focusedHere: Wm.focusedMonitor === mon || Wm.focusedMonitor === ""
    readonly property string view: live && Auth.active && focusedHere ? "auth"
        : open && UI.onCenter ? UI.panel
        : live && !open && !full && Notifs.current && focusedHere ? "toast" : ""
    readonly property bool typing: view === "auth" || open
    readonly property bool busy: typing || view !== "" || center.height > 0.5 || right.height > 0.5
    readonly property alias rightBlob: right

    focus: true
    Keys.onEscapePressed: {
        if (root.view === "auth") Auth.cancel();
        else if (UI.panel === "control" && UI.page !== "main") UI.page = "main";
        else UI.close();
    }

    Blob {
        id: center
        readonly property var slots: ({ launcher, clipboard, power, keys, dashboard, auth })
        readonly property var cur: slots[root.view] ?? null
        y: root.edgeY
        x: Math.round((parent.width - width) / 2)
        width: cw.value
        height: ch.value
        Spring { id: cw; to: center.cur ? center.cur.w : root.clockWidth }
        Spring { id: ch; overshoot: 24; to: center.cur ? center.cur.h : 0 }
        visible: height > 0.5
        radius: Math.min(26, Math.max(height, 1) / 2.4)
        ear: Settings.gap
        lift: 1
        MouseArea { anchors.fill: parent; enabled: center.cur !== null }
        Slot { id: launcher; shown: root.view === "launcher"; source: Component { Launcher {} } }
        Slot { id: clipboard; shown: root.view === "clipboard"; source: Component { Clipboard {} } }
        Slot { id: power; shown: root.view === "power"; source: Component { PowerMenu {} } }
        Slot { id: keys; shown: root.view === "keys"; source: Component { Shortcuts {} } }
        Slot { id: dashboard; shown: root.view === "dashboard"; source: Component { Dashboard {} } }
        Slot { id: auth; shown: root.view === "auth"; source: Component { AuthView {} } }
    }

    Blob {
        id: right
        readonly property bool grown: root.view === "toast" || (root.open && UI.onRight)
        readonly property var cur: root.view === "toast" ? toast : UI.panel === "tray" ? tray : control
        edge: "right"
        anchors.right: parent.right
        y: root.edgeY
        width: rw.value
        height: rh.value
        Spring { id: rw; to: right.grown ? right.cur.w : root.statusWidth }
        Spring { id: rh; overshoot: 24; to: right.grown ? Math.min(root.maxHeight, right.cur.h) : 0 }
        visible: height > 0.5
        radius: 26; ear: Settings.gap; lift: 1
        HoverHandler { id: hov }
        MouseArea { anchors.fill: parent; enabled: right.grown }
        Slot { id: toast; anchors.horizontalCenter: undefined; anchors.right: parent.right; shown: root.view === "toast"; source: Component { Toast { hovered: hov.hovered } } }
        Slot { id: control; anchors.horizontalCenter: undefined; anchors.right: parent.right; shown: root.open && UI.panel === "control"; source: Component { Control {} } }
        Slot { id: tray; anchors.horizontalCenter: undefined; anchors.right: parent.right; shown: root.open && UI.panel === "tray"; source: Component { TrayMenu {} } }
    }
}
