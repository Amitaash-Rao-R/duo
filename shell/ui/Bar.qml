import QtQuick
import qs.core

// Slider: drag, click or scroll. Shows its icon inside the track.
Item {
    id: root
    property real value: 0
    property string icon: ""
    property bool off: false
    property bool live: true
    signal moved(real v)
    signal iconClicked()
    implicitHeight: 52
    implicitWidth: 200
    activeFocusOnTab: live
    Keys.onLeftPressed: moved(Math.max(0, value - 0.05))
    Keys.onRightPressed: moved(Math.min(1, value + 0.05))

    Rectangle {
        id: track
        anchors.fill: parent
        radius: 16
        color: Theme.fill1
        border.width: root.activeFocus ? 2 : 0
        border.color: Theme.accent
    }
    Rectangle {
        readonly property real min: root.height
        x: 0; y: 0; height: parent.height
        width: min + (root.width - min) * Math.max(0, Math.min(1, root.value))
        radius: 16
        color: root.off ? Theme.fill3 : Theme.accent
        Behavior on width { enabled: !drag.pressed; Anim { len: 180 } }
        Behavior on color { ColorAnimation { duration: Settings.ms(160) } }
    }
    MouseArea {
        id: drag
        anchors.fill: parent
        enabled: root.live
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        preventStealing: true
        property bool moving: false
        function at(x) { return Math.max(0, Math.min(1, (x - root.height / 2) / (root.width - root.height))) }
        onPressed: m => { moving = m.x > root.height; if (moving) root.moved(at(m.x)) }
        onPositionChanged: m => { if (pressed && (moving || m.x > root.height)) { moving = true; root.moved(at(m.x)) } }
        onClicked: m => { if (!moving) root.iconClicked() }
        onWheel: w => root.moved(Math.max(0, Math.min(1, root.value + (w.angleDelta.y > 0 ? 0.05 : -0.05))))
    }
    Icon {
        width: root.height; height: root.height
        text: root.icon; size: 20
        color: root.off ? Theme.text : Theme.inkAccent
    }
    Txt {
        anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
        text: Math.round(root.value * 100)
        font.pixelSize: 18
        font.features: ({ "tnum": 1 })
        color: root.value > 0.86 && !root.off ? Theme.inkAccent : Theme.dim
    }
}
