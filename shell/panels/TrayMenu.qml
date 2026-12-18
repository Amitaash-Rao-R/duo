import QtQuick
import QtQml
import Quickshell
import qs.core
import qs.ui

// Tray menus drawn in the shell's own style, with submenus as pages.
FocusScope {
    id: root
    property var item: UI.tray
    property var stack: []
    implicitWidth: 340
    implicitHeight: Math.max(60, Math.min(640, col.implicitHeight) + 24)
    focus: true
    Connections { target: UI; function onTrayChanged() { if (UI.tray) { root.item = UI.tray; root.stack = [] } } }
    // every level stays open while you are inside it, or its entries would vanish
    QsMenuOpener { id: top; menu: root.item ? root.item.menu : null }
    Instantiator {
        id: levels
        model: root.stack.length
        delegate: QsMenuOpener { required property int index; menu: root.stack[index] ?? null }
        onObjectAdded: root.depth = root.stack.length
        onObjectRemoved: root.depth = root.stack.length
    }
    property int depth: 0
    readonly property var shownMenu: { depth; return stack.length ? levels.objectAt(stack.length - 1) : top }
    Flickable {
        x: 12; y: 12; width: parent.width - 24; height: parent.height - 24
        contentHeight: col.implicitHeight; clip: true; boundsBehavior: Flickable.StopAtBounds
        Column {
            id: col
            width: parent.width
            Hit {
                width: parent.width; height: 44; flat: true; enabledHit: root.stack.length > 0
                onClicked: root.stack = root.stack.slice(0, -1)
                Icon { visible: root.stack.length > 0; x: 8; height: parent.height; text: Icons.arrowLeft }
                Txt { x: root.stack.length ? 36 : 12; width: parent.width - 44; height: parent.height; bold: true; text: root.stack.length ? root.stack[root.stack.length - 1].text : root.item ? (root.item.tooltipTitle || root.item.title || root.item.id) : "" }
            }
            Repeater {
                model: root.shownMenu ? root.shownMenu.children : []
                Item {
                    id: mi
                    required property var modelData
                    width: col.width; height: modelData.isSeparator ? 13 : 44
                    Rectangle { visible: mi.modelData.isSeparator; anchors { left: parent.left; right: parent.right; margins: 12; verticalCenter: parent.verticalCenter } height: 1; color: Theme.stroke }
                    Hit {
                        visible: !mi.modelData.isSeparator
                        anchors.fill: parent; radius: 10; flat: true
                        enabledHit: mi.modelData.enabled; opacity: enabledHit ? 1 : 0.45
                        onClicked: { if (mi.modelData.hasChildren) root.stack = root.stack.concat([mi.modelData]); else { mi.modelData.triggered(); UI.close() } }
                        Icon { visible: mi.modelData.checkState === Qt.Checked; x: 10; height: parent.height; text: Icons.check; size: 18; color: Theme.accent }
                        Cover { visible: mi.modelData.checkState !== Qt.Checked && mi.modelData.icon !== ""; x: 10; width: 16; height: 16; radius: 0; color: "transparent"; anchors.verticalCenter: parent.verticalCenter; fit: Image.PreserveAspectFit; source: mi.modelData.icon }
                        Txt { x: 36; width: parent.width - 60; height: parent.height; text: mi.modelData.text.replace(/_(?=\w)/, "") }
                        Icon { visible: mi.modelData.hasChildren; anchors { right: parent.right; rightMargin: 8 } height: parent.height; text: Icons.right; color: Theme.dim }
                    }
                }
            }
        }
    }
}
