import QtQuick
import qs.core
import qs.services

Rectangle {
    id: root
    implicitHeight: 104
    radius: 18
    color: Theme.fill1
    Component.onCompleted: Media.watching = true
    Component.onDestruction: Media.watching = false
    Cover { id: art; x: 12; y: 12; width: height; height: root.height - 24; radius: 12; source: Media.art; fallback: Icons.music; iconSize: 29 }
    Column {
        anchors { left: art.right; leftMargin: 14; right: ctl.left; rightMargin: 8; verticalCenter: parent.verticalCenter; verticalCenterOffset: Media.progress > 0 ? -7 : 0 }
        spacing: 1
        Txt { width: parent.width; text: Media.title; bold: true; font.pixelSize: 20 }
        Txt { width: parent.width; text: Media.artist; font.pixelSize: 18; color: Theme.dim }
    }
    Row {
        id: ctl
        anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter; verticalCenterOffset: Media.progress > 0 ? -7 : 0 }
        IconBtn { icon: Icons.prev; size: 22; enabledHit: !!Media.player && Media.player.canGoPrevious; opacity: enabledHit ? 1 : 0.35; onClicked: Media.player.previous() }
        IconBtn { icon: Media.playing ? Icons.pause : Icons.play; size: 27; implicitWidth: 40; implicitHeight: 40; onClicked: Media.player.togglePlaying() }
        IconBtn { icon: Icons.next; size: 22; enabledHit: !!Media.player && Media.player.canGoNext; opacity: enabledHit ? 1 : 0.35; onClicked: Media.player.next() }
    }
    Rectangle {
        visible: Media.progress > 0
        anchors { left: art.right; leftMargin: 14; right: parent.right; rightMargin: 16; bottom: parent.bottom; bottomMargin: 14 }
        height: 4; radius: 2; color: Theme.fill2
        Rectangle { width: parent.width * Media.progress; height: 4; radius: 2; color: Theme.accent; Behavior on width { NumberAnimation { duration: Settings.ms(300) } } }
    }
}
