import QtQuick
import "Pal.js" as Pal
import "look.js" as Now
QtObject {
    property string accent: Now.accent
    property string mode: Now.mode
    property url still: Now.still
    readonly property bool night: mode === "night"
    readonly property var pal: Pal.make(night, accent)
}
