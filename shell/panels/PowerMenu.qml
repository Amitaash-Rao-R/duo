import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.ui

FocusScope {
    id: root
    // the launcher can open this with one entry already chosen (page = its number): one Enter then confirms it
    readonly property int preset: /^[0-4]$/.test(UI.page) ? Number(UI.page) : -1
    property int i: Math.max(0, preset)
    property int armed: -1
    Component.onCompleted: if (preset >= 0 && items[preset].ask) { armed = preset; back.restart() }
    readonly property var items: [
        { name: "Lock", icon: Icons.lock }, { name: "Suspend", icon: Icons.sleep },
        { name: "Log out", icon: Icons.logout, ask: true }, { name: "Restart", icon: Icons.reboot, ask: true }, { name: "Shut down", icon: Icons.power, ask: true }]
    implicitWidth: items.length * 116 + 40
    implicitHeight: 172
    focus: true
    function go(n: int) {
        if (items[n].ask && armed !== n) { armed = n; i = n; back.restart(); return }
        UI.close();
        if (n === 0) Sys.duo(["lock"]);
        else if (n === 1) Sys.duo(["suspend"]);
        else if (n === 2) Wm.dispatch("exit");
        else Sys.exec(["systemctl", n === 3 ? "reboot" : "poweroff"]);
    }
    function move(d: int) { i = (i + d + items.length) % items.length; armed = -1 }
    Timer { id: back; interval: 4000; onTriggered: root.armed = -1 }
    Keys.onPressed: ev => {
        if (ev.key === Qt.Key_Right || ev.key === Qt.Key_Tab || ev.key === Qt.Key_L) move(1);
        else if (ev.key === Qt.Key_Left || ev.key === Qt.Key_Backtab || ev.key === Qt.Key_H) move(-1);
        else if (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter || ev.key === Qt.Key_Space) { if (!ev.isAutoRepeat) go(i) }
        else return;
        ev.accepted = true;
    }
    Row {
        x: 20; y: 20
        Repeater {
            model: root.items
            Item {
                id: it
                required property var modelData
                required property int index
                readonly property bool sel: root.i === index
                readonly property bool sure: root.armed === index
                width: 116; height: 132
                Rectangle {
                    id: disc
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 76; height: 76; radius: it.sel ? 26 : 38
                    color: it.sure ? Theme.bad : it.sel ? Theme.accent : Theme.fill1
                    scale: pm.pressed ? 0.94 : 1
                    Behavior on radius { Anim { len: 240 } }
                    Behavior on scale { Anim { len: 160 } }
                    Behavior on color { ColorAnimation { duration: Settings.ms(160) } }
                    Icon { anchors.centerIn: parent; text: it.modelData.icon; size: 29; color: it.sure ? Theme.inkBad : it.sel ? Theme.inkAccent : Theme.text }
                }
                Txt { anchors { horizontalCenter: parent.horizontalCenter; top: disc.bottom; topMargin: 12 } text: it.sure ? "Press again" : it.modelData.name; font.pixelSize: 18; bold: it.sel; color: it.sel ? Theme.text : Theme.dim }
                MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onEntered: if (root.armed < 0) root.i = it.index; onClicked: root.go(it.index) }
            }
        }
    }
}
