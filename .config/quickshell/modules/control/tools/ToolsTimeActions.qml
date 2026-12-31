import QtQuick
import QtQuick.Layouts
import "../../../services"

RowLayout {
    required property var host
    Layout.alignment: Qt.AlignHCenter
    Layout.preferredHeight: Math.round(40 * Theme.uiScale)
    spacing: Math.round(Theme.spaceMD * Theme.uiScale)

    Rectangle {
        Layout.preferredWidth: toolsStartLabel.implicitWidth + Math.round(Theme.space2XL * Theme.uiScale)
        Layout.preferredHeight: Math.round(36 * Theme.uiScale)
        Layout.alignment: Qt.AlignVCenter
        radius: Math.round(Theme.radiusSmall * Theme.uiScale)
        color: host.timeActiveRunning
            ? (toolsStartMouse.containsMouse
                ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.26)
                : Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.10))
            : (toolsStartMouse.containsMouse
                ? Qt.lighter(Theme.accent, 1.12)
                : Theme.accent)
        border.width: 0
        scale: toolsStartMouse.pressed ? 0.985 : 1.0

        Behavior on color { ColorAnimation { duration: Theme.hoverDuration } }
        Behavior on scale { NumberAnimation { duration: Theme.pressDuration } }

        Text {
            id: toolsStartLabel
            anchors.centerIn: parent
            text: host.timeActiveRunning ? "Pause" : "Start"
            color: host.timeActiveRunning
                ? Theme.accent
                : host.ctaInk(Theme.accent)
            font.family: Theme.fontFamily
            font.pixelSize: host.captionPx
            font.weight: Font.DemiBold
        }

        MouseArea {
            id: toolsStartMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (host.timeMode === "timer") {
                    host.timerToggled();
                } else if (host.timeMode === "pomodoro") {
                    host.pomodoroToggled();
                } else {
                    host.stopwatchToggled();
                }
            }
        }
    }

    Rectangle {
        visible: host.timeMode === "pomodoro"
        Layout.preferredWidth: toolsSkipLabel.implicitWidth + Math.round(Theme.space2XL * Theme.uiScale)
        Layout.preferredHeight: Math.round(36 * Theme.uiScale)
        Layout.alignment: Qt.AlignVCenter
        radius: Math.round(Theme.radiusSmall * Theme.uiScale)
        color: toolsSkipMouse.pressed
            ? Theme.cardBgPressed
            : (toolsSkipMouse.containsMouse ? Theme.cardBgHover : "transparent")
        border.width: 0
        Behavior on color { ColorAnimation { duration: Theme.hoverDuration; easing.type: Easing.OutCubic } }
        scale: toolsSkipMouse.pressed ? 0.985 : 1.0

        Behavior on scale { NumberAnimation { duration: Theme.pressDuration } }

        Text {
            id: toolsSkipLabel
            anchors.centerIn: parent
            text: "Skip"
            color: toolsSkipMouse.containsMouse ? Theme.accent : Theme.subtextDim
            font.family: Theme.fontFamily
            font.pixelSize: host.captionPx
            font.weight: Font.DemiBold
        }

        MouseArea {
            id: toolsSkipMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: host.pomodoroSkipped()
        }
    }

    Rectangle {
        visible: host.timeMode === "stopwatch"
        opacity: host.stopwatchElapsedMs > 0 ? 1 : 0.4
        Layout.preferredWidth: toolsLapLabel.implicitWidth + Math.round(Theme.space2XL * Theme.uiScale)
        Layout.preferredHeight: Math.round(36 * Theme.uiScale)
        Layout.alignment: Qt.AlignVCenter
        radius: Math.round(Theme.radiusSmall * Theme.uiScale)
        color: toolsLapMouse.containsMouse && host.stopwatchElapsedMs > 0
            ? (toolsLapMouse.pressed ? Theme.cardBgPressed : Theme.cardBgHover)
            : "transparent"
        border.width: 0
        Behavior on color { ColorAnimation { duration: Theme.hoverDuration; easing.type: Easing.OutCubic } }
        scale: toolsLapMouse.pressed ? 0.985 : 1.0

        Behavior on scale { NumberAnimation { duration: Theme.pressDuration } }

        Text {
            id: toolsLapLabel
            anchors.centerIn: parent
            text: "Lap"
            color: toolsLapMouse.containsMouse && host.stopwatchElapsedMs > 0
                ? Theme.accent
                : Theme.subtextDim
            font.family: Theme.fontFamily
            font.pixelSize: host.captionPx
            font.weight: Font.DemiBold
        }

        MouseArea {
            id: toolsLapMouse
            anchors.fill: parent
            enabled: host.stopwatchElapsedMs > 0
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: host.stopwatchLapRequested()
        }
    }

    Rectangle {
        Layout.preferredWidth: toolsResetLabel.implicitWidth + Math.round(Theme.space2XL * Theme.uiScale)
        Layout.preferredHeight: Math.round(36 * Theme.uiScale)
        Layout.alignment: Qt.AlignVCenter
        radius: Math.round(Theme.radiusSmall * Theme.uiScale)
        color: toolsResetMouse.pressed
            ? Theme.cardBgPressed
            : (toolsResetMouse.containsMouse ? Theme.cardBgHover : "transparent")
        border.width: 0
        Behavior on color { ColorAnimation { duration: Theme.hoverDuration; easing.type: Easing.OutCubic } }
        scale: toolsResetMouse.pressed ? 0.985 : 1.0

        Behavior on scale { NumberAnimation { duration: Theme.pressDuration } }

        Text {
            id: toolsResetLabel
            anchors.centerIn: parent
            text: "Reset"
            color: toolsResetMouse.containsMouse ? Theme.accent : Theme.subtextDim
            font.family: Theme.fontFamily
            font.pixelSize: host.captionPx
            font.weight: Font.DemiBold
        }

        MouseArea {
            id: toolsResetMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (host.timeMode === "timer") {
                    host.timerResetRequested();
                } else if (host.timeMode === "pomodoro") {
                    host.pomodoroResetRequested();
                } else {
                    host.stopwatchResetRequested();
                }
            }
        }
    }
}
