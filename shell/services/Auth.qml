pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Polkit

Singleton {
    id: root
    readonly property bool active: agent.isActive && !!agent.flow
    readonly property AuthFlow flow: agent.flow
    readonly property bool registered: agent.isRegistered
    function cancel() { if (agent.flow) agent.flow.cancelAuthenticationRequest() }
    PolkitAgent { id: agent }
}
