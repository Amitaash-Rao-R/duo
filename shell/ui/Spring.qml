import QtQuick
import qs.core

// A number that chases "to" like a well-damped spring: quick start, soft landing, no wobble. When the goal changes on
// the way it keeps its speed and bends towards the new one, where a fixed animation would stop and start again.
// Solved exactly for each frame, so it runs at the full 144 Hz and never overshoots into a jump after a slow frame.
Item {
    id: root
    property real to: 0
    property real value: 0
    property real stiffness: 20          // higher = faster; multiplied by animationSpeed in shell.json
    property real overshoot: 0           // on the way to 0: aim this far past it and stop at 0, so closing ends cleanly instead of creeping
    property real speed: 0
    visible: false
    function kick() { if (Settings.speed === 0) { speed = 0; value = to } else if (value !== to) run.start() }
    onToChanged: kick()
    Component.onCompleted: value = to
    FrameAnimation {
        id: run
        onTriggered: {
            const t = Math.min(0.034, frameTime), w = root.stiffness * Settings.speed;
            const goal = root.to === 0 ? -root.overshoot : root.to;
            const d = root.value - goal, k = root.speed + w * d, e = Math.exp(-w * t);
            const next = (d + k * t) * e;
            root.speed = (root.speed - w * k * t) * e;
            if ((root.to === 0 && goal + next <= 0) || (Math.abs(next) < 0.4 && Math.abs(root.speed) < 12)) { stop(); root.speed = 0; root.value = root.to }
            else root.value = goal + next;
        }
    }
}
