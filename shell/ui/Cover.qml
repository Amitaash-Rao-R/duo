import QtQuick
import Quickshell.Widgets
import qs.core

// Rounded picture with an icon behind it while it loads or when there is none.
ClippingRectangle {
    id: root
    property alias source: img.source
    property alias fallback: ic.text
    property alias fit: img.fillMode
    property real iconSize: 20
    readonly property bool ok: img.status === Image.Ready
    radius: 10
    color: ok ? "transparent" : Theme.fill2
    Icon { id: ic; anchors.centerIn: parent; size: root.iconSize; color: Theme.dim; visible: !root.ok }
    Image {
        id: img
        anchors.fill: parent
        asynchronous: true
        fillMode: Image.PreserveAspectCrop
        sourceSize: Qt.size(Math.max(1, width) * 2, Math.max(1, height) * 2)
        opacity: root.ok ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Settings.ms(180) } }
    }
}
