import QtQuick
import qs.core

Row {
    property string keys: ""
    property string label: ""
    spacing: 6
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: k.implicitWidth + 14; height: 24; radius: 7; color: Theme.fill2
        Txt { id: k; anchors.centerIn: parent; text: parent.parent.keys; font.pixelSize: 15 }
    }
    Txt { anchors.verticalCenter: parent.verticalCenter; text: parent.label; font.pixelSize: 15; color: Theme.dim }
}
