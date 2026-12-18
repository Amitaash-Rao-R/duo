import QtQuick
import qs.core

Text {
    property bool bold: false
    color: Theme.text
    font.family: Theme.ui
    font.pixelSize: 18
    font.weight: bold ? Font.DemiBold : Font.Normal
    textFormat: Text.PlainText
    elide: Text.ElideRight
    verticalAlignment: Text.AlignVCenter
}
