import QtQuick
// A glossy pill: four colors, a rim and a highlight
Rectangle {
    id: g
    property color a
    property color b
    property color c
    property color d
    property real shine: 0.55
    antialiasing: true
    gradient: Gradient {
        GradientStop { position: 0; color: g.a }
        GradientStop { position: 0.47; color: g.b }
        GradientStop { position: 0.53; color: g.c }
        GradientStop { position: 1; color: g.d }
    }
    Rectangle { x: g.radius * 0.45; y: 1.5; width: g.width - g.radius * 0.9; height: g.height * 0.42; radius: height / 2; gradient: Gradient { GradientStop { position: 0; color: Qt.rgba(1, 1, 1, g.shine) } GradientStop { position: 1; color: Qt.rgba(1, 1, 1, 0.03) } } }
}
