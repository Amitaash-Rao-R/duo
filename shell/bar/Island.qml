import QtQuick
import QtQuick.Effects
import qs.core
import qs.services
import qs.ui
import qs.panels

// The OSD pill: volume, brightness, keyboard locks and short messages. It rises from the bottom edge of its window.
Item {
    id: island
    property bool ready: false
    readonly property bool shown: ready && Osd.active
    readonly property real restY: parent.height - height - 34
    width: Math.min(parent.width - 40, view.implicitWidth); height: 60
    x: (parent.width - width) / 2
    y: shown ? restY : parent.height + 10
    opacity: shown ? 1 : 0
    scale: shown ? 1 : 0.92
    Behavior on y { Anim { len: 420 } }
    Behavior on width { Anim { len: 300 } }
    Behavior on scale { Anim { len: 420 } }
    Behavior on opacity { NumberAnimation { duration: Settings.ms(island.shown ? 160 : 260) } }
    RectangularShadow { anchors.fill: parent; radius: height / 2; offset.y: 6; blur: 30; color: Qt.rgba(0, 0, 0, 0.38) }
    Rectangle { anchors.fill: parent; radius: height / 2; color: Theme.bg; border.width: 1; border.color: Theme.stroke }
    OsdView { id: view; anchors.fill: parent }
}
