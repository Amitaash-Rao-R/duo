import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.ui

FocusScope {
    id: root
    property var flow: Auth.flow
    Connections { target: Auth; function onFlowChanged() { if (Auth.flow) { root.flow = Auth.flow; f.text = "" } } }
    implicitWidth: 500
    implicitHeight: col.implicitHeight + 40
    focus: true
    function send() { if (flow && flow.isResponseRequired) { flow.submit(f.text); f.text = "" } }
    Connections { target: root.flow; ignoreUnknownSignals: true; function onAuthenticationFailed() { nope.restart() } }
    Column {
        id: col
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 20 }
        spacing: 12
        Row {
            width: parent.width; spacing: 14
            Rectangle { width: 52; height: 52; radius: 16; color: Theme.fill2; Icon { anchors.centerIn: parent; text: Icons.shield; size: 27; color: Theme.accent } }
            Column {
                width: parent.width - 66; spacing: 2
                Txt { text: "Password needed"; bold: true; font.pixelSize: 20 }
                Txt { width: parent.width; text: root.flow ? root.flow.message : ""; wrapMode: Text.Wrap; maximumLineCount: 4; color: Theme.dim; font.pixelSize: 18 }
            }
        }
        Field {
            id: f
            width: parent.width; focus: true
            icon: Icons.key
            hint: root.flow && root.flow.inputPrompt ? root.flow.inputPrompt.replace(/:\s*$/, "") : "Password"
            secret: !root.flow || !root.flow.responseVisible
            onAccepted: root.send()
            SequentialAnimation on x {
                id: nope; running: false
                NumberAnimation { to: 9; duration: 50 } NumberAnimation { to: -7; duration: 70 } NumberAnimation { to: 4; duration: 60 } NumberAnimation { to: 0; duration: 60 }
            }
        }
        Txt {
            readonly property string m: root.flow ? (root.flow.supplementaryMessage || (root.flow.failed ? "Wrong password. Try again." : "")) : ""
            visible: m !== ""; width: parent.width; text: m; wrapMode: Text.Wrap; font.pixelSize: 18
            color: root.flow && (root.flow.failed || root.flow.supplementaryIsError) ? Theme.bad : Theme.dim
        }
        Row {
            anchors.right: parent.right; spacing: 8
            Hit { width: 110; height: 44; Txt { anchors.centerIn: parent; text: "Cancel" } onClicked: Auth.cancel() }
            Hit { width: 136; height: 44; active: true; Txt { anchors.centerIn: parent; text: "Authorize"; bold: true; color: Theme.inkAccent } onClicked: root.send() }
        }
    }
}
