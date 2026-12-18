import QtQuick
import qs.core

NumberAnimation {
    property int len: 320
    duration: Settings.ms(len)
    easing.type: Easing.BezierSpline
    easing.bezierCurve: Theme.ease
}
