// The on-screen Touch Bar mimic itself: one layer-shell window anchored to the
// bottom of the screen, drawn where the physical Touch Bar sits.
//
// Normal mode (touchBarMode 2): 10 icon keys in 4 groups.
//   brightness -/+ | keyboard backlight -/+ | rewind/play/forward | mute/vol-/vol+
// Fn mode (touchBarMode 1): F1-F12 evenly across the glass.
// touchBarMode 0 (Esc only) and 3 (Touch Bar off) draw nothing.
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Mpris
import qs.Commons as Commons

PanelWindow {
    id: win

    // Resolved settings (Presets.resolve) and the live driver mode, both from BarWidget.
    required property var cfg
    property int touchBarMode: 2

    // auto follows the driver (Fn held -> F-keys); media/function pin one layout.
    readonly property int mode: cfg.layout === "media" ? 2
                              : cfg.layout === "function" ? 1
                              : touchBarMode

    // ---- colours: the active Omarchy theme, or Catppuccin Mocha ----
    readonly property color fg: cfg.followTheme ? Commons.Color.menu.text : "#cdd6f4"
    readonly property color bg: cfg.followTheme ? Commons.Color.menu.background : "#181825"
    readonly property color accent: cfg.followTheme ? Commons.Color.accent : "#89b4fa"

    function mix(a, b, t) {
        return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1)
    }
    function withAlpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a) }

    readonly property real keyAlpha: cfg.keyOpacity / 100
    readonly property color keyFill: withAlpha(mix(bg, fg, 0.14), keyAlpha)
    readonly property color keyHover: withAlpha(mix(bg, fg, 0.26), keyAlpha)
    readonly property color keyBorder: withAlpha(mix(bg, fg, 0.26), keyAlpha)
    readonly property color barFill: withAlpha(bg, cfg.backgroundOpacity / 100)

    // ---- the ten special keys, with their group index ----
    readonly property var specialKeys: [
        { kind: "brightDown", g: 0, cmd: ["omarchy-brightness-display", "5%-"] },
        { kind: "brightUp",   g: 0, cmd: ["omarchy-brightness-display", "+5%"] },
        { kind: "kbdDown",    g: 1, cmd: ["omarchy-brightness-keyboard", "down"] },
        { kind: "kbdUp",      g: 1, cmd: ["omarchy-brightness-keyboard", "up"] },
        { kind: "rewind",     g: 2, media: "previous" },
        { kind: "playpause",  g: 2, media: "toggle" },
        { kind: "forward",    g: 2, media: "next" },
        { kind: "mute",       g: 3, cmd: ["omarchy-audio-output-volume", "mute-toggle"] },
        { kind: "volDown",    g: 3, cmd: ["omarchy-audio-output-volume", "lower"] },
        { kind: "volUp",      g: 3, cmd: ["omarchy-audio-output-volume", "raise"] }
    ]
    readonly property var fnKeys: ["F1","F2","F3","F4","F5","F6","F7","F8","F9","F10","F11","F12"]

    function activePlayer() {
        const ps = Mpris.players.values
        for (let i = 0; i < ps.length; i++) if (ps[i].isPlaying) return ps[i]
        return ps.length > 0 ? ps[0] : null
    }

    function trigger(k) {
        if (!cfg.clickable || win.mode !== 2) return
        if (k.media) {
            const p = activePlayer()
            if (!p) return
            if (k.media === "previous") p.previous()
            else if (k.media === "next") p.next()
            else p.togglePlaying()
        } else if (k.cmd) {
            Quickshell.execDetached(k.cmd)
        }
    }

    // ---- window ----
    screen: Quickshell.screens.find(s => s.name === cfg.screenName) ?? Quickshell.screens[0]
    anchors { bottom: true; left: true; right: true }
    margins { left: cfg.marginLeft; right: cfg.marginRight; bottom: cfg.bottomMargin }
    implicitHeight: cfg.stripHeight
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "flickeroff"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    color: "transparent"

    // Purely visual guide: an empty input region lets every click fall through.
    mask: cfg.clickable ? null : emptyMask
    Region { id: emptyMask }

    component KeyCap: Rectangle {
        id: cap
        property bool hovered: false
        property bool pressed: false
        radius: win.cfg.cornerRadius
        color: pressed ? win.accent : (hovered ? win.keyHover : win.keyFill)
        border.width: 1
        border.color: win.keyBorder
        MouseArea {
            anchors.fill: parent
            enabled: win.cfg.clickable
            hoverEnabled: true
            onContainsMouseChanged: cap.hovered = containsMouse
            onPressedChanged: cap.pressed = pressed
        }
    }

    Rectangle {
        id: bar
        anchors.fill: parent
        radius: win.cfg.cornerRadius + 4
        color: win.cfg.showBackground ? win.barFill : "transparent"
        border.width: win.cfg.showOutline ? 1 : 0
        border.color: win.accent

        // ---- normal mode: 10 keys in 4 groups ----
        Item {
            id: special
            anchors.fill: parent
            anchors.leftMargin: win.cfg.specialInsetLeft
            anchors.rightMargin: win.cfg.specialInsetRight
            anchors.topMargin: win.cfg.padY
            anchors.bottomMargin: win.cfg.padY
            visible: win.mode === 2

            readonly property real keyW: (width - 6 * win.cfg.keyGap - 2 * win.cfg.outerGroupGap - win.cfg.midGroupGap) / 10
            function groupGapOffset(g) {
                if (g === 0) return 0
                if (g === 1) return win.cfg.outerGroupGap
                if (g === 2) return win.cfg.outerGroupGap + win.cfg.midGroupGap
                return 2 * win.cfg.outerGroupGap + win.cfg.midGroupGap
            }

            Repeater {
                model: win.specialKeys
                delegate: KeyCap {
                    required property var modelData
                    required property int index
                    height: special.height
                    width: special.keyW
                    x: index * special.keyW
                           + (index - modelData.g) * win.cfg.keyGap
                           + special.groupGapOffset(modelData.g)

                    Icon {
                        anchors.centerIn: parent
                        scale: win.cfg.iconScale / 100
                        kind: parent.modelData.kind
                        color: parent.pressed ? win.bg : win.fg
                    }
                    MouseArea {
                        anchors.fill: parent
                        enabled: win.cfg.clickable
                        onClicked: win.trigger(parent.modelData)
                    }
                }
            }
        }

        // ---- Fn mode: F1-F12 evenly across the glass ----
        Row {
            id: fnRow
            anchors.fill: parent
            anchors.leftMargin: win.cfg.fnInset
            anchors.rightMargin: win.cfg.fnInset
            anchors.topMargin: win.cfg.padY
            anchors.bottomMargin: win.cfg.padY
            spacing: win.cfg.fnSpacing
            visible: win.mode === 1

            Repeater {
                model: win.fnKeys
                delegate: KeyCap {
                    required property string modelData
                    width: (fnRow.width - 11 * fnRow.spacing) / 12
                    height: fnRow.height
                    Text {
                        anchors.centerIn: parent
                        text: parent.modelData
                        textFormat: Text.PlainText
                        color: parent.pressed ? win.bg : win.fg
                        font.pixelSize: win.cfg.fnFontSize
                        font.weight: Font.Medium
                    }
                }
            }
        }
    }
}
