pragma Singleton
import Quickshell
import Quickshell.Services.Pipewire

Singleton {
    function sink(n: var) { Pipewire.preferredDefaultAudioSink = n }
    function source(n: var) { Pipewire.preferredDefaultAudioSource = n }
}
