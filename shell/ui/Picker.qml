import QtQuick
import Quickshell
import qs.core

// Search field with a keyboard-driven list. The launcher, clipboard and keybind help are built on it.
FocusScope {
    id: root
    property var model: []
    property Component row
    property int rows: 8
    property int rowH: 64
    property string hint: "Search"
    property string icon: Icons.search
    property string empty: "Nothing found"
    property string emptyIcon: Icons.search
    property Component footer: null
    property alias query: f.text
    property alias index: list.currentIndex
    readonly property var current: model[list.currentIndex]
    property int boxWidth: 660
    property point last: Qt.point(-1, -1)
    signal picked(var entry, int mods)
    signal removed(var entry)
    implicitWidth: boxWidth
    implicitHeight: 20 + 52 + 12 + rows * rowH + 20 + (foot.active ? 40 : 0)
    focus: true
    onModelChanged: { list.currentIndex = 0; list.positionViewAtBeginning() }

    function step(d: int) { const n = model.length; if (n) list.currentIndex = (list.currentIndex + d + n) % n }
    function pick(mods: int) { if (current !== undefined) picked(current, mods) }

    Field {
        id: f
        x: 20; y: 20; width: parent.width - 40
        icon: root.icon; hint: root.hint
        focus: true
        input.focus: true
        input.Keys.onPressed: ev => {
            const c = ev.modifiers & Qt.ControlModifier;
            if (ev.key === Qt.Key_Down || ev.key === Qt.Key_Tab || (c && (ev.key === Qt.Key_N || ev.key === Qt.Key_J))) root.step(1);
            else if (ev.key === Qt.Key_Up || ev.key === Qt.Key_Backtab || (c && (ev.key === Qt.Key_P || ev.key === Qt.Key_K))) root.step(-1);
            else if (ev.key === Qt.Key_PageDown) list.currentIndex = Math.min(root.model.length - 1, list.currentIndex + root.rows);
            else if (ev.key === Qt.Key_PageUp) list.currentIndex = Math.max(0, list.currentIndex - root.rows);
            else if (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter) root.pick(ev.modifiers);
            else if (ev.key === Qt.Key_Delete && f.input.cursorPosition === f.text.length) { if (root.current !== undefined) root.removed(root.current) }
            else return;
            ev.accepted = true;
        }
    }
    ListView {
        id: list
        x: 20; y: 84; width: parent.width - 40; height: root.rows * root.rowH
        clip: true
        model: root.model
        reuseItems: true
        boundsBehavior: Flickable.StopAtBounds
        highlightMoveDuration: Settings.ms(130)
        highlightMoveVelocity: -1
        highlightResizeDuration: 0
        keyNavigationEnabled: false
        highlight: Rectangle { radius: 14; color: Theme.fill2 }
        delegate: Item {
            id: d
            required property var modelData
            required property int index
            readonly property bool selected: ListView.isCurrentItem
            width: list.width; height: root.rowH
            Loader { anchors.fill: parent; sourceComponent: root.row; property var entry: d.modelData; property bool selected: d.selected; property int index: d.index }
            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                // select on real pointer movement only, not when the list scrolls under a resting pointer
                onPositionChanged: m => { const p = mapToItem(null, m.x, m.y); if (root.last.x >= 0 && (p.x !== root.last.x || p.y !== root.last.y)) list.currentIndex = d.index; root.last = p }
                onClicked: m => { list.currentIndex = d.index; root.pick(m.modifiers) }
            }
        }
    }
    Column {
        anchors.centerIn: list
        visible: root.model.length === 0
        spacing: 8
        Icon { anchors.horizontalCenter: parent.horizontalCenter; text: root.emptyIcon; size: 34; color: Theme.dim }
        Txt { anchors.horizontalCenter: parent.horizontalCenter; text: root.empty; color: Theme.dim }
    }
    Loader { id: foot; active: !!root.footer; sourceComponent: root.footer; x: 20; width: parent.width - 40; height: 30; anchors.bottom: parent.bottom; anchors.bottomMargin: 16 }
}
