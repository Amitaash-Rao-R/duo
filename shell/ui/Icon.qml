import QtQuick
import qs.core

Text {
    property real size: 22
    color: Theme.text
    font.family: Theme.icon
    font.pixelSize: size
    textFormat: Text.PlainText
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    Behavior on color { ColorAnimation { duration: Settings.ms(160) } }
}
