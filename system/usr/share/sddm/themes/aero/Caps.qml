import QtQuick
import org.kde.plasma.private.keyboardindicator as KeyboardIndicator
Item { readonly property bool on: s.locked; KeyboardIndicator.KeyState { id: s; key: Qt.Key_CapsLock } }
