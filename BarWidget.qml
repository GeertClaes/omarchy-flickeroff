// Bar widget + host for the FlickerOff on-screen Touch Bar guide.
//
// Omarchy builds one copy of a bar widget per monitor, so one copy (the
// "leader": first in Bar.moduleWidgets) owns the overlay window, the sysfs Fn
// watcher and the on/off state; the others just mirror the bar icon.
//
// Settings are the widget's inline shell.json entry (see manifest.json for the
// schema and README.md for the full list), resolved by Presets.resolve().
//
// Toggle from a keybind:  omarchy-shell io.github.geertclaes.flickeroff toggle
import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Ui
import "Presets.js" as Presets

BarWidget {
    id: root
    moduleName: "io.github.geertclaes.flickeroff"

    readonly property var cfg: Presets.resolve(settings)

    property bool shown: false
    property bool isLeader: true
    // hid-appletb-kbd mode: 2 = icons, 1 = F-keys (Fn held), 0 = Esc only, 3 = off.
    property int touchBarMode: 2

    // ---- leader election / shared state ----
    function peers() {
        return bar && typeof bar.moduleWidgets === "function" ? bar.moduleWidgets(moduleName) : []
    }

    function leader() {
        var items = peers()
        return items.length > 0 ? items[0] : root
    }

    function recomputeLeader() {
        var wasLeader = isLeader
        var items = peers()
        isLeader = items.length === 0 || items[0] === root
        // A new leader inherits the state its peers were showing.
        if (isLeader && !wasLeader) {
            var any = false
            for (var i = 0; i < items.length; i++) if (items[i] && items[i].shown) any = true
            shown = any
        }
    }

    function syncShown() { shown = leader().shown }

    function setShown(value) {
        leader().shown = value
        broadcast("syncShown")
    }

    function toggle() { setShown(!leader().shown) }

    // Shape contract for omarchy-shell's summon/hide/toggle routing of bar widgets.
    readonly property bool opened: shown
    function open() { setShown(true) }
    function close() { setShown(false) }

    Timer {
        interval: 2000
        repeat: true
        running: true
        onTriggered: root.recomputeLeader()
    }

    Timer {
        interval: 1500
        running: true
        onTriggered: {
            root.recomputeLeader()
            if (root.isLeader && root.cfg.showOnStart) root.setShown(true)
        }
    }

    // ---- live Touch Bar mode (the kernel flips 2 <-> 1 when Fn is pressed) ----
    Process {
        running: root.isLeader && root.shown && root.cfg.layout === "auto"
        command: ["bash", "-c",
            "last=''; while :; do m=''; for f in /sys/bus/hid/drivers/hid-appletb-kbd/*/mode; do " +
            "[ -r \"$f\" ] && read -r m < \"$f\"; break; done; " +
            "if [ \"$m\" != \"$last\" ]; then echo \"$m\"; last=$m; fi; sleep 0.08; done"]
        stdout: SplitParser {
            onRead: data => { const v = parseInt(data); if (!isNaN(v)) root.touchBarMode = v }
        }
    }

    // ---- the overlay window (leader only, only while shown) ----
    LazyLoader {
        active: root.isLeader && root.shown
        TouchBarOverlay {
            cfg: root.cfg
            touchBarMode: root.touchBarMode
        }
    }

    // ---- IPC: omarchy-shell io.github.geertclaes.flickeroff <toggle|show|hide|status> ----
    ShellIpc {
        target: "io.github.geertclaes.flickeroff"

        function toggle(): void { root.toggle() }
        function show(): void { root.setShown(true) }
        function hide(): void { root.setShown(false) }
        function status(): string { return root.leader().shown ? "shown" : "hidden" }
    }

    // ---- bar icon ----
    visible: cfg.showBarIcon
    implicitWidth: cfg.showBarIcon ? button.implicitWidth : 0
    implicitHeight: barSize

    WidgetButton {
        id: button
        anchors.fill: parent
        bar: root.bar
        text: "󰌌"
        active: root.shown
        tooltipText: "FlickerOff"
        onPressed: function(btn) {
            if (btn === Qt.LeftButton) root.toggle()
        }
    }

    Component.onCompleted: recomputeLeader()
}
