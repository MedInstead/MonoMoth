// Personal HUD-style replacement for Plasma's on-screen display window.
import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.workspace.osd

OsdWindow {
    property alias timeout: osd.timeout
    property alias osdValue: osd.osdValue
    property alias osdMaxValue: osd.osdMaxValue
    property alias osdAdditionalText: osd.osdAdditionalText
    property alias icon: osd.icon
    property alias showingProgress: osd.showingProgress

    width: Math.min(Screen.desktopAvailableWidth / 2, osd.implicitWidth) + leftPadding + rightPadding
    height: osd.implicitHeight + topPadding + bottomPadding

    mainItem: OsdItem { id: osd }
}
