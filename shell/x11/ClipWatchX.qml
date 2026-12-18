import QtQuick
import Quickshell
import qs.core

// X11 has no wl-paste --watch: keep clipboard history by storing each new text selection in cliphist.
Scope {
    id: watch
    property string last: ""
    Connections {
        target: Quickshell
        function onClipboardTextChanged() { debounce.restart() }
    }
    Timer {
        id: debounce
        interval: 150
        onTriggered: {
            const t = Quickshell.clipboardText;
            if (!t || t === watch.last || t.length > 100000 || !t.trim()) return;
            watch.last = t;
            Sys.sh('printf %s "$1" | cliphist store', [t]);
        }
    }
}
