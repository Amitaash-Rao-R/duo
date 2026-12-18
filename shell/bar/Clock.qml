import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.ui

Item {
    id: root
    property bool lit: false
    implicitWidth: row.implicitWidth + 40
    SystemClock { id: clock; precision: SystemClock.Minutes }
    Rectangle {
        anchors.fill: parent; anchors.margins: 7; radius: 12
        color: root.lit ? Theme.fill2 : ma.containsMouse ? Theme.fill1 : "transparent"
        Behavior on color { ColorAnimation { duration: Settings.ms(150) } }
    }
    Row {
        id: row
        anchors.centerIn: parent
        height: parent.height
        spacing: 12
        Cover { visible: Media.playing; anchors.verticalCenter: parent.verticalCenter; width: 26; height: 26; radius: 7; source: Media.art; fallback: Icons.music; iconSize: 14 }
        Txt { height: parent.height; text: Qt.formatDateTime(clock.date, Settings.clockFormat); bold: true; font.pixelSize: 18 }
        Txt { height: parent.height; text: Qt.formatDateTime(clock.date, Settings.dateFormat); font.pixelSize: 18; color: Theme.dim }
        Row {
            visible: Media.playing
            anchors.verticalCenter: parent.verticalCenter
            height: 15; spacing: 2
            Repeater {
                model: 3
                Rectangle {
                    id: b
                    required property int index
                    anchors.bottom: parent.bottom
                    width: 3; radius: 1.5; height: 5; color: Theme.accent
                    SequentialAnimation on height {
                        loops: Animation.Infinite
                        running: Media.playing && Settings.speed > 0
                        NumberAnimation { to: [14, 9, 12][b.index]; duration: 420 + b.index * 110; easing.type: Easing.InOutSine }
                        NumberAnimation { to: [6, 14, 5][b.index]; duration: 380 + b.index * 90; easing.type: Easing.InOutSine }
                    }
                }
            }
        }
        Rectangle { visible: Notifs.unread > 0; anchors.verticalCenter: parent.verticalCenter; width: 8; height: 8; radius: 4; color: Theme.accent }
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        onClicked: ev => {
            if (ev.button === Qt.MiddleButton) { if (Media.player) Media.player.togglePlaying() }
            else UI.toggle(ev.button === Qt.RightButton ? "control" : "dashboard");
        }
    }
}
