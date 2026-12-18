import QtQuick
import qs.core

Hit {
    id: root
    property alias icon: i.text
    property alias size: i.size
    property color tint: Theme.text
    implicitWidth: 40; implicitHeight: 40
    radius: height / 2
    flat: true
    Icon { id: i; anchors.centerIn: parent; size: 20; color: root.active ? Theme.inkAccent : root.tint }
}
