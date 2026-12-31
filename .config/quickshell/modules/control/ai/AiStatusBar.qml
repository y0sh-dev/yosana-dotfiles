pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../../../services"

// Server status strip: connection dot, status text, endpoint, Check/Start/Stop.
Rectangle {
    id: statusBar

    property var tab

    Layout.fillWidth: true
    Layout.preferredHeight: statusBar.tab.statusBarHeight
    radius: Math.round(Theme.radiusWindow * Theme.uiScale)
    color: Theme.cardBg
    border.width: 0

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: statusBar.tab.pad
        anchors.rightMargin: statusBar.tab.pad
        spacing: Math.round(Theme.spaceSM * Theme.uiScale)

        Rectangle {
            Layout.preferredWidth: Math.round(8 * Theme.uiScale)
            Layout.preferredHeight: Math.round(8 * Theme.uiScale)
            Layout.alignment: Qt.AlignVCenter
            radius: width / 2
            color: AiLensService.serverChecking
                ? Theme.warning
                : (AiLensService.serverOnline ? Theme.accent : Theme.tempHot)
        }

        Text {
            Layout.alignment: Qt.AlignVCenter
            text: statusBar.tab.serverLabel
            color: AiLensService.serverOnline ? Theme.fgSoft : Theme.subtext
            font.family: Theme.fontFamily
            font.pixelSize: statusBar.tab.captionPx
            font.weight: Font.DemiBold
            font.letterSpacing: 0.8
        }

        Text {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            text: AiLensService.endpoint
            color: Theme.subtextDim
            font.family: Theme.fontFamily
            font.pixelSize: statusBar.tab.captionPx
            elide: Text.ElideMiddle
            horizontalAlignment: Text.AlignRight
        }

        Rectangle {
            Layout.preferredWidth: checkLabel.implicitWidth + Math.round(Theme.spaceSM * 2 * Theme.uiScale)
            Layout.preferredHeight: Math.round(26 * Theme.uiScale)
            Layout.alignment: Qt.AlignVCenter
            radius: Math.round(Theme.radiusSmall * Theme.uiScale)
            color: checkMouse.pressed
                ? Theme.cardBgPressed
                : (checkMouse.containsMouse ? Theme.cardBgHover : "transparent")
            border.width: 0
            opacity: AiLensService.serverChecking ? 0.5 : 1.0

            Behavior on color { ColorAnimation { duration: Theme.hoverDuration; easing.type: Easing.OutCubic } }

            Text {
                id: checkLabel
                anchors.centerIn: parent
                text: "Check"
                color: checkMouse.containsMouse && !AiLensService.serverChecking
                    ? Theme.accent
                    : Theme.subtext
                font.family: Theme.fontFamily
                font.pixelSize: statusBar.tab.captionPx
                font.weight: Font.DemiBold
            }

            MouseArea {
                id: checkMouse
                anchors.fill: parent
                hoverEnabled: true
                enabled: !AiLensService.serverChecking
                cursorShape: Qt.PointingHandCursor
                onClicked: AiLensService.checkHealth()
            }
        }

        Rectangle {
            id: serverToggleButton
            readonly property bool toggleDisabled: AiLensService.serverActionBusy
                || statusBar.tab.inputBlocked
            readonly property string toggleLabel: AiLensService.serverActionBusy
                ? (AiLensService.serverActionStarting ? "Starting..." : "Stopping...")
                : (AiLensService.serverOnline ? "Stop" : "Start")
            Layout.preferredWidth: serverToggleLabel.implicitWidth
                + Math.round(Theme.spaceSM * 2 * Theme.uiScale)
            Layout.preferredHeight: Math.round(26 * Theme.uiScale)
            Layout.alignment: Qt.AlignVCenter
            radius: Math.round(Theme.radiusSmall * Theme.uiScale)
            color: {
                if (serverToggleButton.toggleDisabled) return "transparent";
                if (serverToggleMouse.pressed) return Theme.cardBgPressed;
                if (AiLensService.serverOnline) {
                    return serverToggleMouse.containsMouse ? Theme.cardBgHover : "transparent";
                }
                return serverToggleMouse.containsMouse
                    ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.26)
                    : Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.14);
            }
            border.width: 0
            opacity: serverToggleButton.toggleDisabled ? 0.5 : 1.0

            Behavior on color { ColorAnimation { duration: Theme.hoverDuration; easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: Theme.hoverDuration } }

            Text {
                id: serverToggleLabel
                anchors.centerIn: parent
                text: serverToggleButton.toggleLabel
                color: {
                    if (serverToggleButton.toggleDisabled) return Theme.subtextDim;
                    if (AiLensService.serverOnline) {
                        return serverToggleMouse.containsMouse ? Theme.tempHot : Theme.subtext;
                    }
                    return Theme.accent;
                }
                font.family: Theme.fontFamily
                font.pixelSize: statusBar.tab.captionPx
                font.weight: Font.DemiBold
            }

            MouseArea {
                id: serverToggleMouse
                anchors.fill: parent
                hoverEnabled: true
                enabled: !serverToggleButton.toggleDisabled
                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: AiLensService.toggleServer()
            }
        }
    }
}
