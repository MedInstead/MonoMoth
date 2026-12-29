import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami
KCM.SimpleKCM {
    property alias cfg_web: web.checked
    property alias cfg_autoLayout: auto_.checked
    property alias cfg_oneLine: one.checked
    property alias cfg_oneSize: oneSize.value
    property alias cfg_background: oneBg.value
    property alias cfg_multiSize: multiSize.value
    property alias cfg_multiBackground: multiBg.value
    Kirigami.FormLayout {
        QQC2.CheckBox { id: web; Kirigami.FormData.label: "YouTube:"; text: "Show lyrics for videos in the browser" }
        QQC2.Label { text: "Looks online: the video's captions first, then lrclib.net,\nwhich is sent the title and artist. Music files stay offline."; font: Kirigami.Theme.smallFont; opacity: 0.7 }
        QQC2.RadioButton { id: auto_; Kirigami.FormData.label: "Layout:"; text: "Automatic: one line for timed lyrics, several for untimed" }
        QQC2.RadioButton { id: one; text: "Always one line" }
        QQC2.RadioButton { id: several; text: "Always several lines"; checked: !auto_.checked && !one.checked }
        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: "Single line" }
        QQC2.SpinBox { id: oneSize; Kirigami.FormData.label: "Text size:"; from: 9; to: 80 }
        QQC2.SpinBox { id: oneBg; Kirigami.FormData.label: "Dark background (%):"; from: 0; to: 100; stepSize: 5 }
        Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: "Several lines" }
        QQC2.SpinBox { id: multiSize; Kirigami.FormData.label: "Text size:"; from: 9; to: 80 }
        QQC2.SpinBox { id: multiBg; Kirigami.FormData.label: "Dark background (%):"; from: 0; to: 100; stepSize: 5 }
    }
}
