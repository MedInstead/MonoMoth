import QtQuick
Text {
    property real px: 14
    color: "#ffffff"
    textFormat: Text.PlainText
    style: Text.Raised; styleColor: "#70001830"
    font { family: "Exo 2"; pixelSize: Math.max(8, Math.round(px)); weight: Font.Medium }
}
