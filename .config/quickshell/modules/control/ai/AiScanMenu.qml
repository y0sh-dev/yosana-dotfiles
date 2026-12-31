pragma ComponentBehavior: Bound
import QtQuick
import "../../../services"

// Floating scan-mode menu: Scan Region / Text Only selection.
Rectangle {
    id: scanMenuCard

    property var tab

    visible: scanMenuCard.tab.scanMenuOpen && AiLensService.mode === "ask"
    z: 50
    width: Math.round(156 * Theme.uiScale)
    height: scanMenuColumn.implicitHeight
        + Math.round(Theme.spaceXS * 2 * Theme.uiScale)
    radius: Math.round(Theme.radiusSmall * Theme.uiScale)
    color: Theme.panelBg
    border.width: 0
    x: 0
    y: 0
    onVisibleChanged: {
        if (visible) Qt.callLater(scanMenuCard.tab.positionScanMenu);
    }
    onHeightChanged: {
        if (visible) scanMenuCard.tab.positionScanMenu();
    }

    Rectangle {
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: 1
        color: Theme.cardHighlightTop
        radius: parent.radius
    }

    Column {
        id: scanMenuColumn
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.topMargin: Math.round(Theme.spaceXS * Theme.uiScale)
        spacing: 0

        Rectangle {
            id: scanRegionItem
            readonly property bool active: scanMenuCard.tab.askInputMode === "scan"
            width: parent.width
            height: Math.round(34 * Theme.uiScale)
            radius: Math.round(Theme.radiusSmall * Theme.uiScale)
            color: scanRegionItem.active
                ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, scanRegionMouse.containsMouse ? 0.34 : 0.28)
                : (scanRegionMouse.containsMouse
                    ? Theme.cardBgHover
                    : "transparent")
            border.width: 0
            Behavior on color { ColorAnimation { duration: Theme.hoverDuration } }

            Text {
                anchors.left: parent.left
                anchors.leftMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                anchors.verticalCenter: parent.verticalCenter
                text: "Scan Region"
                color: scanRegionItem.active || scanRegionMouse.containsMouse
                    ? Theme.fgSoft
                    : Theme.subtextDim
                font.family: Theme.fontFamily
                font.pixelSize: scanMenuCard.tab.bodyPx
                font.weight: scanRegionItem.active ? Font.Bold : Font.Normal
            }

            MouseArea {
                id: scanRegionMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    scanMenuCard.tab.askInputMode = "scan";
                    scanMenuCard.tab.scanMenuOpen = false;
                }
            }
        }

        Rectangle {
            id: textOnlyItem
            readonly property bool active: scanMenuCard.tab.askInputMode === "text"
            width: parent.width
            height: Math.round(34 * Theme.uiScale)
            radius: Math.round(Theme.radiusSmall * Theme.uiScale)
            color: textOnlyItem.active
                ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, textOnlyMouse.containsMouse ? 0.34 : 0.28)
                : (textOnlyMouse.containsMouse
                    ? Theme.cardBgHover
                    : "transparent")
            border.width: 0
            Behavior on color { ColorAnimation { duration: Theme.hoverDuration } }

            Text {
                anchors.left: parent.left
                anchors.leftMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                anchors.verticalCenter: parent.verticalCenter
                text: "Text Only"
                color: textOnlyItem.active || textOnlyMouse.containsMouse
                    ? Theme.fgSoft
                    : Theme.subtextDim
                font.family: Theme.fontFamily
                font.pixelSize: scanMenuCard.tab.bodyPx
                font.weight: textOnlyItem.active ? Font.Bold : Font.Normal
            }

            MouseArea {
                id: textOnlyMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    scanMenuCard.tab.askInputMode = "text";
                    scanMenuCard.tab.scanMenuOpen = false;
                    scanMenuCard.tab.focusPrompt();
                }
            }
        }
    }
}
