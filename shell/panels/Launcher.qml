import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.ui
import "../core/Calc.js" as Calc
import "../core/Fuzzy.js" as Fuzzy

Picker {
    id: root
    hint: "Search apps, or type a sum"
    empty: "No app matches"
    readonly property var actions: [
        { act: "wall", name: "Next wallpaper", icon: Icons.image },
        { act: "clipboard", name: "Clipboard history", icon: Icons.clipboard }, { act: "keys", name: "Keyboard shortcuts", icon: Icons.keyboard },
        { act: "control", page: "wifi", name: "Wi-Fi", keys: "wifi network internet", icon: Icons.wifi4 }, { act: "control", page: "bt", name: "Bluetooth", icon: Icons.bt },
        { act: "control", page: "audio", name: "Sound", icon: Icons.volHigh }, { act: "lock", name: "Lock screen", icon: Icons.lock },
        { act: "shot", name: "Take screenshot", icon: Icons.shot }, { act: "power", name: "Power menu", icon: Icons.power },
        { act: "night", name: "Night light on or off", keys: "warm blue light redshift", icon: Icons.sleep },
        { act: "suspend", name: "Suspend", keys: "sleep", icon: Icons.sleep }, { act: "power", page: "2", name: "Log out", keys: "logout sign out exit", icon: Icons.logout },
        { act: "power", page: "3", name: "Restart", keys: "reboot", icon: Icons.reboot }, { act: "power", page: "4", name: "Shut down", keys: "shutdown power off poweroff", icon: Icons.power }]
    model: {
        const q = query.trim(), out = [];
        const r = Calc.calc(q);
        if (r !== null) out.push({ calc: r });
        for (const a of Apps.search(q)) out.push(a);
        if (q.length > 1)
            for (const a of root.actions) if (Fuzzy.score(q, [[a.name, 1], [a.keys, 0.9]]) >= 55 * q.split(/\s+/).length) out.push(a);
        return out;
    }
    onPicked: (e, mods) => {
        UI.close();
        if (e.calc !== undefined) { Sys.copy(e.calc); Sys.notify("Copied " + e.calc, "") }
        else if (e.act === "lock") Sys.duo(["lock"]);
        else if (e.act === "suspend") Sys.duo(["suspend"]);
        else if (e.act === "night") Sys.duo(["night", "toggle"]);
        else if (e.act === "wall") Wallpapers.next();
        else if (e.act === "shot") Sys.duo(["shot", "area"]);
        else if (e.act) UI.open(e.act, e.page);
        else Apps.launch(e, (mods & Qt.ControlModifier) !== 0);
    }
    row: Component {
        Item {
            readonly property var e: entry
            readonly property bool app: !e.act && e.calc === undefined
            Cover {
                x: 10; anchors.verticalCenter: parent.verticalCenter
                width: 40; height: 40; radius: 10; iconSize: 22
                fit: Image.PreserveAspectFit
                source: app ? Sys.iconFor(e.icon, "application-x-executable") : ""
                fallback: app ? Icons.app : e.act ? e.icon : Icons.calc
            }
            Column {
                anchors { left: parent.left; leftMargin: 64; right: tip.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                Txt { width: parent.width; text: e.calc !== undefined ? e.calc : e.name; font.pixelSize: e.calc !== undefined ? 22 : 18; bold: e.calc !== undefined }
                Txt { visible: text !== ""; width: parent.width; text: app ? (e.genericName || e.comment || "") : ""; font.pixelSize: 15; color: Theme.dim }
            }
            Txt { id: tip; anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } visible: selected; text: e.calc !== undefined ? "Enter to copy" : ""; font.pixelSize: 15; color: Theme.dim }
        }
    }
    footer: Component { Row { spacing: 16; Keycap { keys: "Enter"; label: "Open" } Keycap { keys: "Ctrl Enter"; label: "Open on NVIDIA" } Keycap { keys: "Esc"; label: "Close" } } }
}
