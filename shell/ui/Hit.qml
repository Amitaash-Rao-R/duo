import QtQuick
import qs.core

// Clickable, keyboard-focusable surface with hover and press feedback.
Rectangle {
    id: root
    property bool active: false
    property bool flat: false
    property color on: Theme.accent
    property bool enabledHit: true
    readonly property bool hovered: m.containsMouse
    property alias buttons: m.acceptedButtons
    property alias cursor: m.cursorShape
    signal clicked(var mouse)
    signal wheel(var ev)
    radius: 12
    activeFocusOnTab: enabledHit
    color: active ? on : m.pressed ? Theme.fill3 : m.containsMouse || activeFocus ? Theme.fill2 : flat ? "transparent" : Theme.fill1
    scale: m.pressed ? 0.97 : 1
    border.width: activeFocus && active ? 2 : 0
    border.color: Theme.text
    Behavior on color { ColorAnimation { duration: Settings.ms(140) } }
    Behavior on scale { Anim { len: 160 } }
    Keys.onReturnPressed: ev => root.clicked(ev)
    Keys.onSpacePressed: ev => root.clicked(ev)
    MouseArea {
        id: m
        anchors.fill: parent
        hoverEnabled: true
        enabled: root.enabledHit
        cursorShape: Qt.PointingHandCursor
        onClicked: mouse => root.clicked(mouse)
        onWheel: ev => root.wheel(ev)
    }
}
