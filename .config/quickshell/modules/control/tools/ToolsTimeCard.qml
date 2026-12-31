import QtQuick
import QtQuick.Layouts
import "../../../services"

Rectangle {
    id: timeCard
    required property var host
    readonly property Item timerMinButton: timeSubControls.timerMinButtonRef
    readonly property Item timerSecButton: timeSubControls.timerSecButtonRef
    readonly property Item pomoFocusButton: timeSubControls.pomoFocusButtonRef
    readonly property Item pomoBreakButton: timeSubControls.pomoBreakButtonRef
    Layout.fillWidth: true
    Layout.fillHeight: true
    Layout.preferredWidth: Math.round(660 * Theme.uiScale)
    radius: Math.round(Theme.radiusWindow * Theme.uiScale)
    color: Theme.cardBg
    border.width: 0

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Math.round(18 * Theme.uiScale)
        spacing: Math.round(Theme.spaceLG * Theme.uiScale)

        // Header + quiet options toggle
        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(Theme.spaceSM * Theme.uiScale)

            Text {
                Layout.alignment: Qt.AlignVCenter
                text: "󱎫"
                color: Theme.accent
                font.family: Theme.fontFamily
                font.pixelSize: host.subtitlePx
            }

            Text {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                text: "TIME"
                color: Theme.subtextDim
                font.family: Theme.fontFamily
                font.pixelSize: host.captionPx
                font.weight: Font.DemiBold
                font.letterSpacing: 1.2
            }

            Rectangle {
                Layout.preferredWidth: Math.round(32 * Theme.uiScale)
                Layout.preferredHeight: Math.round(28 * Theme.uiScale)
                Layout.alignment: Qt.AlignVCenter
                radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                color: notifyToggleMouse.pressed
                    ? Theme.cardBgPressed
                    : (notifyToggleMouse.containsMouse ? Theme.cardBgHover : "transparent")
                border.width: 0
                Behavior on color { ColorAnimation { duration: Theme.hoverDuration; easing.type: Easing.OutCubic } }

                Text {
                    anchors.centerIn: parent
                    text: host.notifyDrawerOpen ? "v" : ">"
                    color: notifyToggleMouse.containsMouse
                        ? Theme.accent
                        : Theme.subtextDim
                    font.family: Theme.fontFamily
                    font.pixelSize: host.captionPx
                    font.weight: Font.Bold
                }

                MouseArea {
                    id: notifyToggleMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: host.notifyDrawerOpen = !host.notifyDrawerOpen
                }
            }
        }

        // Inset segmented mode control
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.round(38 * Theme.uiScale)
            radius: Math.round(Theme.radiusPill * Theme.uiScale)
            color: Theme.cardInset
            border.width: 0

            RowLayout {
                anchors.fill: parent
                anchors.margins: Math.round(Theme.spaceXS * Theme.uiScale)
                spacing: Math.round(Theme.spaceXS * Theme.uiScale)

                Repeater {
                    model: [
                        { mode: "timer", label: "󱎫 Timer" },
                        { mode: "pomodoro", label: "󰔟 Pomodoro" },
                        { mode: "stopwatch", label: "󰅐 Stopwatch" }
                    ]
                    delegate: Rectangle {
                        id: timeModePill
                        required property var modelData
                        readonly property bool selected: host.timeMode === timeModePill.modelData.mode

                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: Math.round(Theme.radiusPill * Theme.uiScale)
                        color: timeModePill.selected
                            ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, timeModeMouse.containsMouse ? 0.26 : 0.16)
                            : (timeModeMouse.containsMouse
                                ? Theme.cardBgHover
                                : "transparent")
                        border.width: 0

                        Behavior on color { ColorAnimation { duration: Theme.hoverDuration } }

                        Text {
                            anchors.centerIn: parent
                            text: timeModePill.modelData.label
                            color: timeModePill.selected ? Theme.fgSoft : Theme.subtextDim
                            font.family: Theme.fontFamily
                            font.pixelSize: host.captionPx
                            font.weight: Font.DemiBold
                        }

                        MouseArea {
                            id: timeModeMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: host.timeMode = timeModePill.modelData.mode
                        }
                    }
                }
            }
        }

        // Hero numeral (fixed slot across all modes)
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.round(92 * Theme.uiScale)

            RowLayout {
                anchors.centerIn: parent
                spacing: Math.round(2 * Theme.uiScale)

                Text {
                    id: heroMainText
                    Layout.alignment: Qt.AlignBaseline
                    text: host.timeMode === "timer"
                        ? host.timerText
                        : (host.timeMode === "pomodoro"
                            ? host.formatTimerSeconds(host.pomodoroRemaining)
                            : host.formatStopwatchMain(host.stopwatchElapsedMs))
                    color: host.timeActiveRunning ? Theme.accent : Theme.fgSoft
                    font.family: Theme.fontFamily
                    font.pixelSize: host.timeMode === "stopwatch"
                        ? Math.round(78 * Theme.uiScale)
                        : Math.round(76 * Theme.uiScale)
                    font.weight: Font.Bold
                    font.letterSpacing: Math.round(2 * Theme.uiScale)
                }

                Text {
                    Layout.alignment: Qt.AlignBaseline
                    visible: host.timeMode === "stopwatch"
                    text: host.formatStopwatchFraction(host.stopwatchElapsedMs)
                    color: Theme.subtextDim
                    font.family: Theme.fontFamily
                    font.pixelSize: Math.round(42 * Theme.uiScale)
                    font.weight: Font.DemiBold
                }
            }
        }

            ToolsTimeSubControls {
                id: timeSubControls
                host: timeCard.host
            }

            // Primary action row
            ToolsTimeActions {
                host: timeCard.host
            }

        // Secondary area: stopwatch lap list + notification settings overlay
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            // Stopwatch lap list (latest 25, capped/scrollable)
            ListView {
                id: toolsLapList
                anchors.fill: parent
                anchors.rightMargin: Math.round(6 * Theme.uiScale)
                visible: host.timeMode === "stopwatch" && !host.notifyDrawerOpen
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                spacing: Math.round(Theme.spaceXS * Theme.uiScale)
                model: host.stopwatchLaps

                delegate: Rectangle {
                    required property var modelData
                    width: ListView.view.width
                    height: Math.round(24 * Theme.uiScale)
                    radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                    color: Theme.cardInset
                    border.width: 0

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: Math.round(Theme.spaceSM * Theme.uiScale)
                        text: "LAP " + modelData
                        color: Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: host.captionPx
                        font.weight: Font.DemiBold
                    }
                }
            }

            // Slim scrollbar indicator for the lap history
            Item {
                visible: host.timeMode === "stopwatch" && !host.notifyDrawerOpen
                    && toolsLapList.contentHeight > toolsLapList.height
                anchors.right: parent.right
                anchors.rightMargin: Math.round(1 * Theme.uiScale)
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: Math.round(3 * Theme.uiScale)

                Rectangle {
                    width: parent.width
                    radius: width / 2
                    color: Theme.subtextDim
                    opacity: 0.55
                    height: toolsLapList.contentHeight > toolsLapList.height
                        ? Math.max(Math.round(12 * Theme.uiScale),
                            toolsLapList.height * (toolsLapList.height / toolsLapList.contentHeight))
                        : 0
                    y: toolsLapList.contentHeight > toolsLapList.height
                        ? (toolsLapList.height - height) * Math.max(0, Math.min(1,
                            toolsLapList.contentY / (toolsLapList.contentHeight - toolsLapList.height)))
                        : 0
                }
            }

            ToolsNotifyDrawer {
                host: timeCard.host
            }

        }
    }
}
