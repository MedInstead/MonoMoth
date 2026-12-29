import QtQuick
Text {
    property int px: 12
    property bool strong: false
    property real dim: 1
    color: A.ink
    opacity: dim
    textFormat: Text.PlainText
    elide: Text.ElideRight
    verticalAlignment: Text.AlignVCenter
    font { family: A.face; pixelSize: px + 1; weight: strong ? Font.Bold : Font.Medium }
}
