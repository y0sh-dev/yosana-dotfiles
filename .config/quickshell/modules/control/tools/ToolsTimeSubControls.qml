import QtQuick
import QtQuick.Layouts
import "../../../services"

Item {
    id: timeSubControls
    required property var host
    readonly property Item timerMinButtonRef: timerMinButton
    readonly property Item timerSecButtonRef: timerSecButton
    readonly property Item pomoFocusButtonRef: pomoFocusButton
    readonly property Item pomoBreakButtonRef: pomoBreakButton
    Layout.fillWidth: true
    Layout.preferredHeight: Math.round(72 * Theme.uiScale)

    // Timer: presets + custom duration dropdowns
    ColumnLayout {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        visible: host.timeMode === "timer"
        spacing: Math.round(Theme.spaceSM * Theme.uiScale)

        // Timer presets
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredHeight: Math.round(32 * Theme.uiScale)
            spacing: Math.round(Theme.spaceSM * Theme.uiScale)

            Repeater {
                model: host.timerPresets
                delegate: Rectangle {
                    id: toolsPresetPill
                    required property var modelData
                    readonly property bool selected: host.timerPresetMinutes === toolsPresetPill.modelData

                    Layout.preferredWidth: toolsPresetLabel.implicitWidth + Math.round(Theme.spaceMD * 2 * Theme.uiScale)
                    Layout.preferredHeight: Math.round(32 * Theme.uiScale)
                    Layout.alignment: Qt.AlignVCenter
                    radius: Math.round(Theme.radiusPill * Theme.uiScale)
                    color: toolsPresetPill.selected
                        ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, toolsPresetMouse.containsMouse ? 0.26 : 0.16)
                        : (toolsPresetMouse.containsMouse
                            ? Theme.cardBgHover
                            : "transparent")
                    border.width: 0

                    Behavior on color { ColorAnimation { duration: Theme.hoverDuration } }

                    Text {
                        id: toolsPresetLabel
                        anchors.centerIn: parent
                        text: toolsPresetPill.modelData + "m"
                        color: toolsPresetPill.selected ? Theme.fgSoft : Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: host.captionPx
                        font.weight: Font.DemiBold
                    }

                    MouseArea {
                        id: toolsPresetMouse
                        anchors.fill: parent
                        enabled: !host.timerRunning
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            host.customMinutes = toolsPresetPill.modelData;
                            host.customSeconds = 0;
                            host.timerPresetSelected(toolsPresetPill.modelData);
                        }
                    }
                }
            }
        }

        // Custom timer duration (borderless dropdowns)
        RowLayout {
            visible: host.timeMode === "timer" && !host.timerRunning
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredHeight: Math.round(28 * Theme.uiScale)
            spacing: Math.round(Theme.spaceSM * Theme.uiScale)

            Text {
                text: "Custom"
                color: Theme.subtextDim
                font.family: Theme.fontFamily
                font.pixelSize: host.captionPx
                font.weight: Font.DemiBold
            }

            Item { Layout.preferredWidth: Math.round(Theme.spaceXS * Theme.uiScale) }

            Rectangle {
                id: timerMinButton
                Layout.preferredWidth: timerMinButtonLabel.implicitWidth
                    + Math.round(Theme.spaceMD * 2 * Theme.uiScale)
                Layout.preferredHeight: Math.round(28 * Theme.uiScale)
                Layout.alignment: Qt.AlignVCenter
                radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                color: timerMinMouse.containsMouse || host.openDropdown === "timerMin"
                    ? Theme.cardBgHover
                    : Theme.cardInset
                border.width: 0

                Behavior on color { ColorAnimation { duration: Theme.hoverDuration } }

                Text {
                    id: timerMinButtonLabel
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                    text: host.customMinutes + " min ▾"
                    color: Theme.fgSoft
                    font.family: Theme.fontFamily
                    font.pixelSize: host.captionPx
                    font.weight: Font.DemiBold
                }

                MouseArea {
                    id: timerMinMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: host.toggleDropdown("timerMin")
                }
            }

            Rectangle {
                id: timerSecButton
                Layout.preferredWidth: timerSecButtonLabel.implicitWidth
                    + Math.round(Theme.spaceMD * 2 * Theme.uiScale)
                Layout.preferredHeight: Math.round(28 * Theme.uiScale)
                Layout.alignment: Qt.AlignVCenter
                radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                color: timerSecMouse.containsMouse || host.openDropdown === "timerSec"
                    ? Theme.cardBgHover
                    : Theme.cardInset
                border.width: 0

                Behavior on color { ColorAnimation { duration: Theme.hoverDuration } }

                Text {
                    id: timerSecButtonLabel
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                    text: host.pad2(host.customSeconds) + " sec ▾"
                    color: Theme.fgSoft
                    font.family: Theme.fontFamily
                    font.pixelSize: host.captionPx
                    font.weight: Font.DemiBold
                }

                MouseArea {
                    id: timerSecMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: host.toggleDropdown("timerSec")
                }
            }
        }

    }

    // Pomodoro: phase/round badge + focus/break dropdowns
    ColumnLayout {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        visible: host.timeMode === "pomodoro"
        spacing: Math.round(Theme.spaceSM * Theme.uiScale)

        // Pomodoro phase badge
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: Math.round(Theme.spaceSM * Theme.uiScale)

            Text {
                text: host.pomodoroPhase === "focus" ? "FOCUS" : "BREAK"
                color: host.pomodoroPhase === "focus" ? Theme.accent : Theme.warning
                font.family: Theme.fontFamily
                font.pixelSize: host.captionPx
                font.weight: Font.Bold
                font.letterSpacing: 1.1
            }

            Text {
                text: "Round #" + host.pomodoroRound
                color: Theme.subtextDim
                font.family: Theme.fontFamily
                font.pixelSize: host.captionPx
                font.weight: Font.DemiBold
            }
        }

        // Pomodoro duration dropdowns (stopped only)
        RowLayout {
            visible: host.timeMode === "pomodoro" && !host.pomodoroRunning
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredHeight: Math.round(28 * Theme.uiScale)
            spacing: Math.round(Theme.spaceSM * Theme.uiScale)

            Text {
                text: "Focus"
                color: Theme.subtextDim
                font.family: Theme.fontFamily
                font.pixelSize: host.captionPx
                font.weight: Font.DemiBold
            }

            Rectangle {
                id: pomoFocusButton
                Layout.preferredWidth: pomoFocusButtonLabel.implicitWidth
                    + Math.round(Theme.spaceMD * 2 * Theme.uiScale)
                Layout.preferredHeight: Math.round(28 * Theme.uiScale)
                Layout.alignment: Qt.AlignVCenter
                radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                color: pomoFocusMouse.containsMouse || host.openDropdown === "pomoFocus"
                    ? Theme.cardBgHover
                    : Theme.cardInset
                border.width: 0

                Behavior on color { ColorAnimation { duration: Theme.hoverDuration } }

                Text {
                    id: pomoFocusButtonLabel
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                    text: host.pomodoroFocusMinutes + "m ▾"
                    color: Theme.fgSoft
                    font.family: Theme.fontFamily
                    font.pixelSize: host.captionPx
                    font.weight: Font.DemiBold
                }

                MouseArea {
                    id: pomoFocusMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: host.toggleDropdown("pomoFocus")
                }
            }

            Item { Layout.preferredWidth: Math.round(Theme.spaceXS * Theme.uiScale) }

            Text {
                text: "Break"
                color: Theme.subtextDim
                font.family: Theme.fontFamily
                font.pixelSize: host.captionPx
                font.weight: Font.DemiBold
            }

            Rectangle {
                id: pomoBreakButton
                Layout.preferredWidth: pomoBreakButtonLabel.implicitWidth
                    + Math.round(Theme.spaceMD * 2 * Theme.uiScale)
                Layout.preferredHeight: Math.round(28 * Theme.uiScale)
                Layout.alignment: Qt.AlignVCenter
                radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                color: pomoBreakMouse.containsMouse || host.openDropdown === "pomoBreak"
                    ? Theme.cardBgHover
                    : Theme.cardInset
                border.width: 0

                Behavior on color { ColorAnimation { duration: Theme.hoverDuration } }

                Text {
                    id: pomoBreakButtonLabel
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                    text: host.pomodoroBreakMinutes + "m ▾"
                    color: Theme.fgSoft
                    font.family: Theme.fontFamily
                    font.pixelSize: host.captionPx
                    font.weight: Font.DemiBold
                }

                MouseArea {
                    id: pomoBreakMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: host.toggleDropdown("pomoBreak")
                }
            }
        }

    }

    // Stopwatch: compact lap summary occupying the same reserved slot
    RowLayout {
        anchors.centerIn: parent
        visible: host.timeMode === "stopwatch"
        spacing: Math.round(Theme.spaceSM * Theme.uiScale)

        Text {
            text: "LAPS"
            color: Theme.subtextDim
            font.family: Theme.fontFamily
            font.pixelSize: host.captionPx
            font.weight: Font.DemiBold
            font.letterSpacing: 1.1
        }

        Text {
            text: host.pad2(host.stopwatchLaps.length)
            color: Theme.fgSoft
            font.family: Theme.fontFamily
            font.pixelSize: host.captionPx
            font.weight: Font.DemiBold
        }

        Text {
            visible: host.stopwatchLaps.length > 0
            text: host.stopwatchLaps.length > 0
                ? host.stopwatchLaps[0]
                : ""
            color: Theme.subtextDim
            font.family: Theme.fontFamily
            font.pixelSize: host.captionPx
            font.weight: Font.DemiBold
        }
    }
}
