pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Mpris

Singleton {
    id: root
    readonly property var players: Mpris.players.values
    property var last: null
    readonly property var player: players.find(p => p.isPlaying) ?? (players.includes(last) ? last : players[0]) ?? null
    onPlayerChanged: if (player) last = player
    readonly property bool active: !!player && (player.trackTitle || "") !== ""
    readonly property bool playing: active && player.isPlaying
    readonly property string title: active ? player.trackTitle : ""
    readonly property string artist: active ? (player.trackArtist || player.identity || "") : ""
    readonly property string art: active ? (player.trackArtUrl || "") : ""
    readonly property real progress: active && player.lengthSupported && player.length > 0 ? Math.min(1, player.position / player.length) : 0
    property bool watching: false     // true while a progress bar is on screen
    Timer { interval: 1000; repeat: true; running: root.playing && root.watching; onTriggered: root.player.positionChanged() }
}
