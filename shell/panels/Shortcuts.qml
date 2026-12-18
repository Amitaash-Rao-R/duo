import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import qs.services
import qs.ui
import "../core/Fuzzy.js" as Fuzzy
import "Binds.js" as Binds

// Reads the binds straight from the shared keys file and this session's own config. Enter runs the selected one.
Picker {
    id: root
    boxWidth: 880
    rows: 10
    rowH: 54
    hint: "Search shortcuts: workspace, float, screenshot"
    icon: Icons.keyboard
    property var all: Binds.parse(shared.text() + "\n" + own.text())
    model: !query.trim() ? all : all.map(b => ({ b, s: Fuzzy.score(query, [[b.desc, 1], [b.cat, 0.7], [b.keys.join(" "), 0.9]]) })).filter(x => x.s > 0).sort((a, b) => b.s - a.s).map(x => x.b)
    FileView { id: shared; path: Theme.conf + "/keys.conf"; blockLoading: true; printErrors: false }
    FileView { id: own; path: Sys.home + "/.config/" + Sys.session + "/config"; blockLoading: true; printErrors: false }
    onPicked: e => {
        UI.close();
        // the window manager runs it, exactly as if the keys were pressed
        if (!/^mode\b/.test(e.cmd)) Wm.dispatch(e.cmd);
    }
    row: Component {
        Item {
            Row {
                id: caps
                x: 10; anchors.verticalCenter: parent.verticalCenter; spacing: 5; width: 280
                Repeater {
                    model: entry.keys
                    Rectangle {
                        required property string modelData
                        width: Math.max(30, kt.implicitWidth + 18); height: 30; radius: 9; color: Theme.fill2
                        Txt { id: kt; anchors.centerIn: parent; text: parent.modelData; font.pixelSize: 15; bold: true }
                    }
                }
            }
            Txt { anchors { left: parent.left; leftMargin: 296; right: cat.left; rightMargin: 12; verticalCenter: parent.verticalCenter } text: entry.desc }
            Txt { id: cat; anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } text: entry.cat; font.pixelSize: 15; color: Theme.dim }
        }
    }
}
