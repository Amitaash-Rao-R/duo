import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import qs.core
import qs.services

// The bar itself: solid, full width, curving into the screen at both ends. Same in both sessions.
Item {
    id: bar
    property string mon: ""
    property bool lit: false                 // the center panel is open: the clock lights up
    readonly property int barH: Settings.barHeight
    readonly property int corner: Settings.gap
    readonly property alias clockWidth: clock.width
    readonly property alias statusWidth: status.width
    implicitHeight: barH

    RectangularShadow {
        visible: !Settings.frosted      // a soft shadow would be blurred too, as a smudge
        width: parent.width; height: bar.barH
        offset.y: 2; blur: 14; spread: -2
        color: Qt.rgba(0, 0, 0, 0.30)
    }
    Shape {
        width: parent.width; height: bar.barH + bar.corner
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: Theme.bg; strokeColor: "transparent"; strokeWidth: 0
            startX: 0; startY: 0
            PathLine { x: bar.width; y: 0 }
            PathLine { x: bar.width; y: bar.barH + bar.corner }
            PathArc { x: bar.width - bar.corner; y: bar.barH; radiusX: bar.corner; radiusY: bar.corner; direction: PathArc.Counterclockwise }
            PathLine { x: bar.corner; y: bar.barH }
            PathArc { x: 0; y: bar.barH + bar.corner; radiusX: bar.corner; radiusY: bar.corner; direction: PathArc.Counterclockwise }
            PathLine { x: 0; y: 0 }
        }
    }
    Windows { mon: bar.mon; height: bar.barH; maxWidth: (bar.width - clock.width) / 2 - 24 }
    Clock { id: clock; height: bar.barH; anchors.horizontalCenter: parent.horizontalCenter; lit: bar.lit }
    StatusTab { id: status; mon: bar.mon; height: bar.barH; anchors.right: parent.right }
}
