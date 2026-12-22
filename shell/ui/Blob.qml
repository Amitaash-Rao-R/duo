import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import qs.core

// A tab that grows out of the top edge: rounded below, with concave "ears" where it meets the edge.
Item {
    id: root
    property string edge: ""          // "" center, "left" or "right": also hugs that screen side
    property real radius: 18
    property real ear: 10
    property real lift: 0             // 0 resting, 1 expanded: deepens the shadow
    default property alias content: inner.data
    readonly property bool atLeft: edge === "left"
    readonly property bool atRight: edge === "right"
    readonly property real r: Math.max(0.1, Math.min(radius, height / 2, width / 2))
    readonly property real e: Math.max(0.1, Math.min(ear, height / 2))
    readonly property real rim: Settings.frosted ? 0.16 * Math.max(0, Math.min(1, (height - 40) / 60)) : 0     // gone before the panel has closed

    RectangularShadow {
        visible: !Settings.frosted      // the blur would smudge a soft shadow; a thin rim marks the edge instead
        anchors.fill: parent
        anchors.topMargin: -root.r
        offset.y: 3 + 9 * root.lift
        blur: 16 + 34 * root.lift
        radius: root.r
        color: Qt.rgba(0, 0, 0, 0.30 + 0.22 * root.lift)
    }
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: Theme.bg
            strokeColor: root.rim > 0 ? Theme.alpha(Theme.text, root.rim) : "transparent"
            strokeWidth: root.rim > 0 ? 1 : -1
            startX: root.atLeft ? 0 : -root.e
            startY: 0
            // left side
            PathLine { x: root.atLeft ? 0 : -root.e; y: root.atLeft ? root.height + root.e : 0 }
            PathArc { x: root.atLeft ? root.e : 0; y: root.atLeft ? root.height : root.e; radiusX: root.e; radiusY: root.e }
            PathLine { x: root.atLeft ? root.e : 0; y: root.atLeft ? root.height : root.height - root.r }
            PathArc { x: root.atLeft ? root.e : root.r; y: root.height; radiusX: root.atLeft ? 0 : root.r; radiusY: root.atLeft ? 0 : root.r; direction: PathArc.Counterclockwise }
            // bottom, right side
            PathLine { x: root.atRight ? root.width - root.e : root.width - root.r; y: root.height }
            PathArc { x: root.width; y: root.atRight ? root.height + root.e : root.height - root.r; radiusX: root.atRight ? root.e : root.r; radiusY: radiusX; direction: root.atRight ? PathArc.Clockwise : PathArc.Counterclockwise }
            PathLine { x: root.width; y: root.atRight ? 0 : root.e }
            PathArc { x: root.atRight ? root.width : root.width + root.e; y: 0; radiusX: root.atRight ? 0 : root.e; radiusY: radiusX }
            // not closed: the fill closes itself, and the rim stays off the edge where it meets the bar
        }
    }
    Item { id: inner; anchors.fill: parent; clip: true }
}
