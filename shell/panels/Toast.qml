import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.ui

Item {
    id: root
    property bool hovered: false
    property var n: Notifs.current
    // keep the last one while fading out
    Connections { target: Notifs; function onCurrentChanged() { if (Notifs.current) root.n = Notifs.current } }
    readonly property string text1: n ? n.summary : ""
    readonly property string text2: n ? Notifs.plain(n.body) : ""
    readonly property var acts: n ? n.actions.filter(a => a.identifier !== "default" && a.text) : []
    onHoveredChanged: Notifs.hold = hovered
    Component.onDestruction: Notifs.hold = false
    implicitWidth: 500
    implicitHeight: Math.max(88, col.implicitHeight + 40)

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor
        onClicked: ev => { if (!root.n) return; if (ev.button === Qt.LeftButton) Notifs.activate(root.n); else Notifs.hide(root.n) }
    }
    Cover {
        id: pic
        x: 20; y: 20; width: 48; height: 48; radius: 13
        source: root.n ? (root.n.image || Sys.iconFor(root.n.appIcon || root.n.desktopEntry, "")) : ""
        fit: root.n && root.n.image ? Image.PreserveAspectCrop : Image.PreserveAspectFit
        fallback: Notifs.critical(root.n) ? Icons.warn : Icons.bell
        iconSize: 24
    }
    Column {
        id: col
        anchors { left: pic.right; leftMargin: 16; right: parent.right; rightMargin: 20; top: parent.top; topMargin: 20 }
        spacing: 3
        Item {
            width: parent.width; height: 24
            Txt { anchors { left: parent.left; right: app.left; rightMargin: 10 } height: 24; text: root.text1 || (root.n ? root.n.appName : ""); bold: true; font.pixelSize: 18; color: Notifs.critical(root.n) ? Theme.bad : Theme.text }
            Txt { id: app; anchors.right: parent.right; height: 24; width: Math.min(implicitWidth, 140); text: Notifs.queue.length > 1 ? "+" + (Notifs.queue.length - 1) + " more" : root.n ? root.n.appName : ""; font.pixelSize: 15; color: Theme.dim }
        }
        Txt { visible: text !== ""; width: parent.width; text: root.text2; wrapMode: Text.Wrap; maximumLineCount: 4; color: Theme.dim; lineHeight: 1.15; font.pixelSize: 18 }
        Row {
            visible: root.acts.length > 0
            topPadding: 8
            spacing: 8
            Repeater {
                model: root.acts.slice(0, 3)
                Hit {
                    required property var modelData
                    width: at.implicitWidth + 30; height: 36; radius: 11
                    Txt { id: at; anchors.centerIn: parent; text: parent.modelData.text; font.pixelSize: 18 }
                    onClicked: { const n = root.n; modelData.invoke(); if (!n.resident) Notifs.dismiss(n) }
                }
            }
        }
    }
}
