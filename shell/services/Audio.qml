pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import qs.core

Singleton {
    id: root
    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource
    readonly property bool ready: !!sink && sink.ready && !!sink.audio
    readonly property real volume: ready ? sink.audio.volume : 0
    readonly property bool muted: ready ? sink.audio.muted : false
    readonly property bool micReady: !!source && source.ready && !!source.audio
    readonly property real mic: micReady ? source.audio.volume : 0
    readonly property bool micMuted: micReady ? source.audio.muted : false
    readonly property var nodes: Pipewire.nodes.values
    readonly property var sinks: nodes.filter(n => n.isSink && !n.isStream && n.audio)
    readonly property var sources: nodes.filter(n => !n.isSink && !n.isStream && n.audio)
    readonly property var streams: nodes.filter(n => n.isStream && n.isSink && n.audio)
    readonly property string icon: muted || volume <= 0.001 ? Icons.volOff : volume < 0.34 ? Icons.volLow : volume < 0.67 ? Icons.volMid : Icons.volHigh

    signal outputMoved()
    signal micToggled()

    function label(n: var): string { return n ? (n.description || n.nickname || n.name || "Unknown") : "No device" }
    function setVolume(v: real) { if (ready) { sink.audio.volume = Math.max(0, Math.min(1, v)); if (v > 0 && muted) sink.audio.muted = false } }
    function setMic(v: real) { if (micReady) source.audio.volume = Math.max(0, Math.min(1, v)) }
    function toggleMute() { if (ready) sink.audio.muted = !sink.audio.muted }
    function toggleMic() { if (micReady) source.audio.muted = !source.audio.muted }

    PwObjectTracker { objects: [root.sink, root.source].concat(UI.panel === "control" ? root.streams.concat(root.sinks, root.sources) : []) }

    // Report real changes only: not the first value, not a switch to another device
    property bool armed: false
    onSinkChanged: quiet()
    onSourceChanged: quiet()
    function quiet() { armed = false; arm.restart() }
    Timer { id: arm; interval: 900; running: true; onTriggered: root.armed = true }
    onVolumeChanged: if (armed) outputMoved()
    onMutedChanged: if (armed) outputMoved()
    onMicMutedChanged: if (armed) micToggled()
}
