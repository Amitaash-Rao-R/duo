pragma Singleton
import QtQuick
import Quickshell
import qs.services

// What is open, and where. Only one panel is ever open.
Singleton {
    id: root
    property string panel: ""          // center: launcher clipboard power keys dashboard   right: control tray
    property string page: "main"       // control center page
    property string screen: ""
    property var tray: null
    readonly property bool onRight: panel === "control" || panel === "tray"
    readonly property bool onCenter: panel !== "" && !onRight
    readonly property var known: ["launcher", "clipboard", "power", "keys", "dashboard", "control"]

    function open(name: string, pg: var) {
        screen = Wm.focusedMonitor || (Quickshell.screens.length ? Quickshell.screens[0].name : "");
        page = pg || "main";
        panel = name;
    }
    function toggle(name: string, pg: var) {
        if (panel === name && (name !== "control" || page === (pg || "main"))) close();
        else open(name, pg);
    }
    function close() { panel = ""; tray = null; tidy.restart() }
    // give memory from closed panels back soon after they finish animating out
    readonly property Timer tidy: Timer { interval: 1500; onTriggered: gc() }
}
