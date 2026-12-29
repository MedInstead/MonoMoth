pragma Singleton
import QtQuick
// The look. Dye.qml in each widget fills these from the live window colors, so every widget follows the subtheme and day or night at once.
Item {
    id: a
    property color bg: "#dfeafb"
    property color ink: "#12304f"
    property color muted: "#6b7f96"
    property color accent: "#0a5fc4"
    property color sky: "#6fd3ff"
    property color sel: "#1a78e0"
    property color bad: "#d8283a"
    property color ok: "#1c9a5b"
    readonly property bool night: 0.2126 * bg.r + 0.7152 * bg.g + 0.0722 * bg.b < 0.5
    readonly property color lit: "#ffffff"
    readonly property color edge: night ? tone(accent, 0.35) : tone(ink, 0.55)
    readonly property color halo: night ? "#90000000" : "#b0ffffff"
    readonly property string title: "Michroma"
    readonly property string face: "Exo 2"
    readonly property string mono: "JetBrainsMono Nerd Font"
    function tone(c, alpha) { return Qt.rgba(c.r, c.g, c.b, alpha) }
    function wash(alpha) { return tone(ink, alpha) }
    function mix(x, y, t) { return Qt.rgba(x.r + (y.r - x.r) * t, x.g + (y.g - x.g) * t, x.b + (y.b - x.b) * t, x.a + (y.a - x.a) * t) }
    readonly property color white: "#ffffff"
    function ground(alpha) { return tone(bg, alpha) }
    // glass: top, just above the gloss line, just below it, bottom
    function glass(alpha) { return night ? [tone(mix(bg, sel, 0.30), alpha), tone(mix(bg, sel, 0.06), alpha * 0.92), tone(mix(bg, Qt.rgba(0, 0, 0, 1), 0.35), alpha * 0.90), tone(mix(bg, Qt.rgba(0, 0, 0, 1), 0.12), alpha * 0.95)]
                                         : [tone(white, Math.min(1, alpha * 1.05)), tone(mix(white, bg, 0.35), alpha * 0.90), tone(mix(bg, sky, 0.06), alpha * 0.84), tone(mix(white, bg, 0.6), alpha * 0.92)] }
    readonly property var button: night ? [mix(bg, sky, 0.36), mix(bg, sky, 0.20), mix(bg, sky, 0.10), mix(bg, sky, 0.19)] : [white, mix(white, bg, 0.5), mix(bg, sky, 0.16), mix(white, bg, 0.25)]
    readonly property var gel: [mix(sky, white, 0.42), mix(sel, sky, 0.75), sel, mix(sel, sky, 0.55)]
}
