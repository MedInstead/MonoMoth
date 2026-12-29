import QtQuick
// The four-color gloss of old glass buttons.
Gradient {
    property var c: A.button
    GradientStop { position: 0; color: c[0] }
    GradientStop { position: 0.47; color: c[1] }
    GradientStop { position: 0.53; color: c[2] }
    GradientStop { position: 1; color: c[3] }
}
