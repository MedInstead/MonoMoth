import QtQuick
import QtQuick.VirtualKeyboard as QtVK
// Hosting the panel ourselves keeps Qt from popping up its own keyboard on every click
QtVK.InputPanel { property bool activated: false; active: activated && Qt.inputMethod.visible; visible: activated }
