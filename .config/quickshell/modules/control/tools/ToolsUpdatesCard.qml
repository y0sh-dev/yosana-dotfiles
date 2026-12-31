import QtQuick
import QtQuick.Layouts
import "../../../services"

Rectangle {
    id: toolsUpdatesCard
    required property var host
    Layout.fillWidth: true
    Layout.preferredHeight: Math.round(176 * Theme.uiScale)
    radius: Math.round(Theme.radiusWindow * Theme.uiScale)
    color: Theme.cardBg
    border.width: 0

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Math.round(18 * Theme.uiScale)
        spacing: Math.round(Theme.spaceMD * Theme.uiScale)

        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(Theme.spaceSM * Theme.uiScale)

            Text {
                Layout.alignment: Qt.AlignVCenter
                text: "󰚰"
                color: Theme.accent
                font.family: Theme.fontFamily
                font.pixelSize: host.subtitlePx
            }

            Text {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                text: "UPDATES"
                color: Theme.subtextDim
                font.family: Theme.fontFamily
                font.pixelSize: host.captionPx
                font.weight: Font.DemiBold
                font.letterSpacing: 1.2
            }

            Rectangle {
                Layout.preferredWidth: refreshLabel.implicitWidth + Math.round(Theme.spaceMD * 2 * Theme.uiScale)
                Layout.preferredHeight: Math.round(26 * Theme.uiScale)
                Layout.alignment: Qt.AlignVCenter
                radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                color: refreshMouse.pressed && !ControlCenterService.checkingUpdates
                    ? Theme.cardBgPressed
                    : (refreshMouse.containsMouse && !ControlCenterService.checkingUpdates
                        ? Theme.cardBgHover
                        : "transparent")
                border.width: 0
                Behavior on color { ColorAnimation { duration: Theme.hoverDuration; easing.type: Easing.OutCubic } }

                Text {
                    id: refreshLabel
                    anchors.centerIn: parent
                    text: ControlCenterService.checkingUpdates ? "󰑐 Checking" : "󰑐 Refresh"
                    color: refreshMouse.containsMouse && !ControlCenterService.checkingUpdates
                        ? Theme.accent
                        : Theme.subtextDim
                    opacity: ControlCenterService.checkingUpdates ? 0.5 : 1
                    font.family: Theme.fontFamily
                    font.pixelSize: host.captionPx
                    font.weight: Font.DemiBold
                }

                MouseArea {
                    id: refreshMouse
                    anchors.fill: parent
                    enabled: !ControlCenterService.checkingUpdates
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ControlCenterService.refreshUpdates()
                }
            }
        }

        // pacman compact row
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.round(36 * Theme.uiScale)
            radius: Math.round(Theme.radiusPill * Theme.uiScale)
            color: Theme.cardInset
            border.width: 0

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                anchors.rightMargin: Math.round(Theme.spaceXS * Theme.uiScale)
                spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                Text {
                    Layout.alignment: Qt.AlignVCenter
                    text: "󰏖 pacman"
                    color: Theme.subtextDim
                    font.family: Theme.fontFamily
                    font.pixelSize: host.captionPx
                    font.weight: Font.DemiBold
                }

                Item { Layout.fillWidth: true }

                Text {
                    Layout.alignment: Qt.AlignVCenter
                    text: String(ControlCenterService.pacmanUpdateCount)
                    color: ControlCenterService.pacmanUpdateCount > 0
                        ? Theme.accent
                        : Theme.fgSoft
                    font.family: Theme.fontFamily
                    font.pixelSize: host.bodyPx
                    font.weight: Font.Bold
                }

                Rectangle {
                    Layout.preferredWidth: pacUpdateLabel.implicitWidth + Math.round(Theme.spaceMD * 2 * Theme.uiScale)
                    Layout.preferredHeight: Math.round(26 * Theme.uiScale)
                    Layout.alignment: Qt.AlignVCenter
                    opacity: ControlCenterService.pacmanUpdateCount > 0 ? 1 : 0.4
                    radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                    color: pacUpdateMouse.pressed && ControlCenterService.pacmanUpdateCount > 0
                        ? Theme.cardBgPressed
                        : (pacUpdateMouse.containsMouse && ControlCenterService.pacmanUpdateCount > 0
                            ? Theme.cardBgHover
                            : Theme.cardBg)
                    border.width: 0
                    scale: pacUpdateMouse.pressed && ControlCenterService.pacmanUpdateCount > 0 ? 0.985 : 1.0

                    Behavior on color { ColorAnimation { duration: Theme.hoverDuration } }
                    Behavior on scale { NumberAnimation { duration: Theme.pressDuration } }

                    Text {
                        id: pacUpdateLabel
                        anchors.centerIn: parent
                        text: "Update"
                        color: pacUpdateMouse.containsMouse && ControlCenterService.pacmanUpdateCount > 0
                            ? Theme.accent
                            : Theme.fgSoft
                        font.family: Theme.fontFamily
                        font.pixelSize: host.captionPx
                        font.weight: Font.DemiBold
                    }

                    MouseArea {
                        id: pacUpdateMouse
                        anchors.fill: parent
                        enabled: ControlCenterService.pacmanUpdateCount > 0
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ControlCenterService.runPacmanUpdate()
                    }
                }
            }
        }

        // AUR compact row
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.round(36 * Theme.uiScale)
            radius: Math.round(Theme.radiusPill * Theme.uiScale)
            color: Theme.cardInset
            border.width: 0

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                anchors.rightMargin: Math.round(Theme.spaceXS * Theme.uiScale)
                spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                Text {
                    Layout.alignment: Qt.AlignVCenter
                    text: "󰣇 AUR"
                    color: Theme.subtextDim
                    font.family: Theme.fontFamily
                    font.pixelSize: host.captionPx
                    font.weight: Font.DemiBold
                }

                Rectangle {
                    Layout.preferredWidth: aurHelperLabel.implicitWidth + Math.round(Theme.spaceSM * 2 * Theme.uiScale)
                    Layout.preferredHeight: Math.round(20 * Theme.uiScale)
                    Layout.alignment: Qt.AlignVCenter
                    radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                    color: Theme.cardInset
                    border.width: 0

                    Text {
                        id: aurHelperLabel
                        anchors.centerIn: parent
                        text: ControlCenterService.aurHelper !== ""
                            ? ControlCenterService.aurHelper
                            : "missing"
                        color: ControlCenterService.aurHelper !== ""
                            ? Theme.subtextDim
                            : Theme.tempHot
                        font.family: Theme.fontFamily
                        font.pixelSize: host.captionPx
                        font.weight: Font.DemiBold
                    }
                }

                Item { Layout.fillWidth: true }

                Text {
                    Layout.alignment: Qt.AlignVCenter
                    text: String(ControlCenterService.aurUpdateCount)
                    color: ControlCenterService.aurUpdateCount > 0
                        ? Theme.accent
                        : Theme.fgSoft
                    font.family: Theme.fontFamily
                    font.pixelSize: host.bodyPx
                    font.weight: Font.Bold
                }

                Rectangle {
                    Layout.preferredWidth: aurUpdateLabel.implicitWidth + Math.round(Theme.spaceMD * 2 * Theme.uiScale)
                    Layout.preferredHeight: Math.round(26 * Theme.uiScale)
                    Layout.alignment: Qt.AlignVCenter
                    opacity: ControlCenterService.aurHelper !== "" && ControlCenterService.aurUpdateCount > 0 ? 1 : 0.4
                    radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                    color: aurUpdateMouse.containsMouse
                        && ControlCenterService.aurHelper !== "" && ControlCenterService.aurUpdateCount > 0
                        ? (aurUpdateMouse.pressed ? Theme.cardBgPressed : Theme.cardBgHover)
                        : Theme.cardBg
                    border.width: 0
                    scale: aurUpdateMouse.pressed && ControlCenterService.aurUpdateCount > 0 ? 0.985 : 1.0

                    Behavior on color { ColorAnimation { duration: Theme.hoverDuration } }
                    Behavior on scale { NumberAnimation { duration: Theme.pressDuration } }

                    Text {
                        id: aurUpdateLabel
                        anchors.centerIn: parent
                        text: "Update"
                        color: aurUpdateMouse.containsMouse
                            && ControlCenterService.aurHelper !== "" && ControlCenterService.aurUpdateCount > 0
                            ? Theme.accent
                            : Theme.fgSoft
                        font.family: Theme.fontFamily
                        font.pixelSize: host.captionPx
                        font.weight: Font.DemiBold
                    }

                    MouseArea {
                        id: aurUpdateMouse
                        anchors.fill: parent
                        enabled: ControlCenterService.aurHelper !== "" && ControlCenterService.aurUpdateCount > 0
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ControlCenterService.runAurUpdate()
                    }
                }
            }
        }
    }
}
