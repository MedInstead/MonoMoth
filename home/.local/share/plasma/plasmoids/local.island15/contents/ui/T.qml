import QtQuick
import org.kde.kirigami as Kirigami
Text {
    property int px: 12
    property bool strong: false
    property real dim: 1
    color: "#f2f2f2"
    opacity: dim
    textFormat: Text.PlainText
    elide: Text.ElideRight
    verticalAlignment: Text.AlignVCenter
    font { family: Kirigami.Theme.defaultFont.family; pixelSize: px; weight: strong ? Font.DemiBold : Font.Normal }
}
