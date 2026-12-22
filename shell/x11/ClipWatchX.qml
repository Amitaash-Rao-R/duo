import QtQuick
import Quickshell
import qs.core

// X11 has no wl-paste --watch: keep clipboard history by storing each new text or picture in cliphist.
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
            // no text: a copied picture (screenshot, image from the browser). cliphist drops repeats by itself.
            if (!t) {
                watch.last = "";
                Sys.sh('t=$(timeout 2 xclip -selection clipboard -o -t TARGETS 2>/dev/null) || exit 0; for m in image/png image/jpeg; do printf "%s\\n" "$t" | grep -qx "$m" && { timeout 5 xclip -selection clipboard -o -t "$m" | cliphist store; exit; }; done', []);
                return;
            }
            if (t === watch.last || t.length > 100000 || !t.trim()) return;
            watch.last = t;
            // password managers mark their copies with this hint: those never go into the history
            Sys.sh('xclip -selection clipboard -o -t TARGETS 2>/dev/null | grep -qx x-kde-passwordManagerHint || printf %s "$1" | cliphist store', [t]);
        }
    }
}
