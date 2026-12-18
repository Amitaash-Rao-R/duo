import QtQuick
import qs.core

FocusScope {
    id: root
    property alias text: t.text
    property alias input: t
    property string hint: ""
    property string icon: ""
    property bool secret: false
    property bool reveal: false
    signal accepted()
    implicitHeight: 52
    Rectangle { anchors.fill: parent; radius: 16; color: Theme.fill1 }
    Icon { id: ic; visible: root.icon !== ""; x: 16; height: parent.height; text: root.icon; size: 20; color: Theme.dim }
    TextInput {
        id: t
        focus: true
        anchors { left: parent.left; right: eye.visible ? eye.left : parent.right; top: parent.top; bottom: parent.bottom; leftMargin: root.icon ? 50 : 18; rightMargin: 14 }
        verticalAlignment: TextInput.AlignVCenter
        color: Theme.text
        selectionColor: Theme.accent
        selectedTextColor: Theme.inkAccent
        font.family: Theme.ui
        font.pixelSize: 20
        clip: true
        selectByMouse: true
        echoMode: root.secret && !root.reveal ? TextInput.Password : TextInput.Normal
        passwordCharacter: "•"
        onAccepted: root.accepted()
        Txt { anchors.fill: parent; visible: !t.text; text: root.hint; color: Theme.dim; font.pixelSize: 20 }
        cursorDelegate: Rectangle {
            width: 2; radius: 1; color: Theme.accent; visible: t.cursorVisible
        }
    }
    IconBtn {
        id: eye
        visible: root.secret
        anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
        icon: root.reveal ? Icons.eyeOff : Icons.eye
        tint: Theme.dim
        activeFocusOnTab: false
        onClicked: root.reveal = !root.reveal
    }
}
