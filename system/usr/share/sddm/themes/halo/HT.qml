import QtQuick
Text {
    property real px: 14
    color: "#f2f2f2"
    textFormat: Text.PlainText
    font { family: "JetBrainsMono Nerd Font"; pixelSize: Math.max(8, Math.round(px)); weight: Font.Normal }
}
