import QtQuick
import qs.core

// Holds one view of a panel. Fades in slightly after the shape starts moving, leaves quickly.
Item {
    id: root
    property bool shown: false
    property alias source: l.sourceComponent
    property alias item: l.item
    readonly property real w: l.item ? l.item.implicitWidth : 0
    readonly property real h: l.item ? l.item.implicitHeight : 0
    anchors.top: parent.top
    anchors.horizontalCenter: parent.horizontalCenter
    width: w; height: h
    enabled: shown
    opacity: 0
    transformOrigin: Item.Top
    Loader { id: l; anchors.fill: parent; active: root.shown || root.opacity > 0.004; focus: root.shown }
    states: State { name: "in"; when: root.shown; PropertyChanges { root.opacity: 1; root.scale: 1 } }
    scale: 0.965
    transitions: [
        Transition { to: "in"; SequentialAnimation {
            PauseAnimation { duration: Settings.ms(60) }
            ParallelAnimation {
                NumberAnimation { property: "opacity"; duration: Settings.ms(200); easing.type: Easing.OutCubic }
                Anim { property: "scale"; len: 380 }
            } } },
        Transition { from: "in"; ParallelAnimation {
            NumberAnimation { property: "opacity"; duration: Settings.ms(90) }
            NumberAnimation { property: "scale"; duration: Settings.ms(90) }
        } }
    ]
}
