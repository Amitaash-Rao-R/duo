import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import qs.ui
import "../core/Fuzzy.js" as Fuzzy

Picker {
    id: root
    boxWidth: 740
    hint: "Search clipboard"
    icon: Icons.clipboard
    empty: query ? "Nothing matches" : "Clipboard history is empty"
    emptyIcon: Icons.clipboard
    property var all: []
    model: !query.trim() ? all : all.filter(x => Fuzzy.score(query, [[x.text, 1]]) >= 50)
    onPicked: e => { UI.close(); Sys.sh('printf "%s" "$1" | cliphist decode | ' + Sys.copyCmd, [e.line]) }
    onRemoved: e => { Sys.sh('printf "%s" "$1" | cliphist delete', [e.line]); const i = index; all = all.filter(x => x !== e); index = Math.min(i, model.length - 1) }
    Process {
        running: true
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: root.all = text.split("\n").filter(l => l.includes("\t")).slice(0, 400).map(l => {
                const id = l.slice(0, l.indexOf("\t")), t = l.slice(l.indexOf("\t") + 1), m = t.match(/^\[\[ binary data (.+?) (png|jpe?g|webp|bmp|gif) (\d+x\d+) \]\]$/);
                return { line: l, id, text: m ? "Image " + m[3].replace("x", " × ") : t.replace(/\s+/g, " ").trim(), image: !!m, size: m ? m[1] : "" };
            })
        }
    }
    row: Component {
        Item {
            id: r
            readonly property var e: entry
            readonly property var hex: !e.image && e.text.match(/^#[0-9a-fA-F]{6}$/)
            property string thumb: ""
            onEChanged: { thumb = ""; if (e.image) dec.running = true }
            Process {
                id: dec
                // decoded once into the private runtime folder (RAM), never to disk
                command: ["sh", "-c", 'f="$1/clip/$2"; mkdir -p "$1/clip" && chmod 700 "$1"; [ -s "$f" ] || printf "%s" "$3" | cliphist decode > "$f"; printf %s "$f"', "sh", Sys.run, r.e.id, r.e.line]
                stdout: StdioCollector { onStreamFinished: if (text) r.thumb = "file://" + text }
            }
            Cover { x: 10; anchors.verticalCenter: parent.verticalCenter; width: 40; height: 40; radius: 10; iconSize: 20; source: r.thumb; fallback: r.e.image ? Icons.image : /^https?:/.test(r.e.text) ? Icons.link : Icons.clipboard }
            Rectangle { visible: !!r.hex; x: 10; anchors.verticalCenter: parent.verticalCenter; width: 40; height: 40; radius: 10; color: r.hex ? r.hex[0] : "transparent" }
            Txt { anchors { left: parent.left; leftMargin: 64; right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } text: r.e.text + (r.e.size ? "  ·  " + r.e.size : ""); maximumLineCount: 1 }
        }
    }
    footer: Component { Row { spacing: 16; Keycap { keys: "Enter"; label: "Copy" } Keycap { keys: "Del"; label: "Remove" } Keycap { keys: "Esc"; label: "Close" } } }
}
