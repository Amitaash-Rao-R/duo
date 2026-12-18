pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Steps through the pictures in one folder. Only the picture changes, never the colors.
Singleton {
    id: root
    property bool busy: list.running || link.running
    function next() { if (!busy) list.running = true }

    Process {
        id: list
        command: ["sh", "-c", 'find -L "$1" -maxdepth 2 -type f \\( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" -o -iname "*.webp" -o -iname "*.bmp" \\) 2>/dev/null | sort', "sh", Settings.wallpaperDir]
        stdout: StdioCollector {
            onStreamFinished: {
                const f = text.split("\n").filter(x => x);
                if (!f.length) { Osd.message("", "No pictures in " + Settings.wallpaperDir.replace(Sys.home, "~"), Icons.image); return }
                const pick = f[(f.indexOf(Theme.wallpaper) + 1) % f.length];
                link.command = ["duo", "wallpaper", "set", pick];
                link.running = true;
            }
        }
    }
    Process {
        id: link
        onExited: code => {
            if (code !== 0) return;
            Theme.wallpaper = command[3];
            const n = command[3].split("/").pop().replace(/\.[^.]+$/, "").replace(/[-_]+/g, " ").replace(/^\d+\s*/, "").replace(/^./, c => c.toUpperCase());
            Osd.message("", n, Icons.image);
        }
    }
}
