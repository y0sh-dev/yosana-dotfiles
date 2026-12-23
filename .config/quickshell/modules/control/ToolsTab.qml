import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../services"

// TOOLS tab: full-height asymmetric Bento studio
// Left: Time hero (Timer / Pomodoro / Stopwatch + notification prefs)
// Right: separate pacman/AUR updates card + persistent scratchpad memo
RowLayout {
    id: toolsTabRoot

    property bool active: false
    property int cardGap: 0
    property var timerPresets: []
    property int timerPresetMinutes: 25
    property bool timerRunning: false
    property string timerText: "00:00"
    property string pomodoroPhase: "focus"
    property int pomodoroRound: 1
    property int pomodoroRemaining: 25 * 60
    property bool pomodoroRunning: false
    property int stopwatchSeconds: 0
    property bool stopwatchRunning: false
    property var stopwatchLaps: []

    property string timeMode: "timer"
    property bool notifyDrawerOpen: false

    readonly property bool timeActiveRunning: timeMode === "timer"
        ? timerRunning
        : (timeMode === "pomodoro" ? pomodoroRunning : stopwatchRunning)

    signal timerPresetSelected(int minutes)
    signal timerToggled()
    signal timerResetRequested()
    signal pomodoroToggled()
    signal pomodoroSkipped()
    signal pomodoroResetRequested()
    signal stopwatchToggled()
    signal stopwatchLapRequested()
    signal stopwatchResetRequested()

    function formatTimerSeconds(seconds) {
        var s = Math.max(0, Math.round(seconds));
        var mins = Math.floor(s / 60);
        var secs = s % 60;
        return (mins < 10 ? "0" : "") + mins + ":" + (secs < 10 ? "0" : "") + secs;
    }

    function formatStopwatch(seconds) {
        var s = Math.max(0, Math.round(seconds));
        var h = Math.floor(s / 3600);
        var m = Math.floor((s % 3600) / 60);
        var sec = s % 60;
        var mm = (m < 10 ? "0" : "") + m;
        var ss = (sec < 10 ? "0" : "") + sec;
        if (h > 0) return (h < 10 ? "0" : "") + h + ":" + mm + ":" + ss;
        return mm + ":" + ss;
    }

    visible: active
    spacing: toolsTabRoot.cardGap

    // ── Left column (~55%): T1-3 Time Hero ──────────────────────────────
    Rectangle {
        id: toolsTimeCard
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.preferredWidth: Math.round(660 * Theme.uiScale)
        radius: Math.round(Theme.radiusWindow * Theme.uiScale)
        color: Qt.rgba(1, 1, 1, 0.045)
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
                    Layout.fillWidth: true
                    text: "󱎫 Time"
                    color: Theme.fgSoft
                    font.family: Theme.fontFamily
                    font.pixelSize: Math.round(Theme.fontSubtitle * Theme.uiScale)
                    font.weight: Font.DemiBold
                    font.letterSpacing: 0.8
                }

                Rectangle {
                    Layout.preferredWidth: Math.round(32 * Theme.uiScale)
                    Layout.preferredHeight: Math.round(28 * Theme.uiScale)
                    Layout.alignment: Qt.AlignVCenter
                    radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                    color: notifyToggleMouse.containsMouse
                        ? Qt.rgba(1, 1, 1, 0.055)
                        : "transparent"
                    border.width: 0

                    Text {
                        anchors.centerIn: parent
                        text: toolsTabRoot.notifyDrawerOpen ? "v" : ">"
                        color: notifyToggleMouse.containsMouse
                            ? Theme.accent
                            : Theme.subtext
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                        font.weight: Font.Bold
                    }

                    MouseArea {
                        id: notifyToggleMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: toolsTabRoot.notifyDrawerOpen = !toolsTabRoot.notifyDrawerOpen
                    }
                }
            }

            // Inset segmented mode control
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.round(38 * Theme.uiScale)
                radius: Math.round(Theme.radiusPill * Theme.uiScale)
                color: Qt.rgba(0, 0, 0, 0.26)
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
                            readonly property bool selected: toolsTabRoot.timeMode === timeModePill.modelData.mode

                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: Math.round(Theme.radiusPill * Theme.uiScale)
                            color: timeModePill.selected
                                ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.16)
                                : (timeModeMouse.containsMouse
                                    ? Qt.rgba(1, 1, 1, 0.055)
                                    : "transparent")
                            border.width: 0

                            Behavior on color { ColorAnimation { duration: 120 } }

                            Text {
                                anchors.centerIn: parent
                                text: timeModePill.modelData.label
                                color: timeModePill.selected ? Theme.fgSoft : Theme.subtext
                                font.family: Theme.fontFamily
                                font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                font.weight: Font.DemiBold
                            }

                            MouseArea {
                                id: timeModeMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: toolsTabRoot.timeMode = timeModePill.modelData.mode
                            }
                        }
                    }
                }
            }

            // Expandable notification settings drawer
            Rectangle {
                visible: toolsTabRoot.notifyDrawerOpen
                Layout.fillWidth: true
                Layout.preferredHeight: toolsTabRoot.notifyDrawerOpen
                    ? Math.round(52 * Theme.uiScale)
                    : 0
                radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                color: Qt.rgba(0, 0, 0, 0.30)
                border.width: 0

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                    anchors.rightMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                    spacing: Math.round(Theme.spaceLG * Theme.uiScale)

                    Text {
                        text: "Sound"
                        color: Theme.subtext
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                        font.weight: Font.DemiBold
                    }

                    Rectangle {
                        Layout.preferredWidth: Math.round(58 * Theme.uiScale)
                        Layout.preferredHeight: Math.round(26 * Theme.uiScale)
                        Layout.alignment: Qt.AlignVCenter
                        radius: Math.round(Theme.radiusPill * Theme.uiScale)
                        color: ControlCenterService.timeNotifySound
                            ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.16)
                            : (soundToggleMouse.containsMouse
                                ? Qt.rgba(1, 1, 1, 0.055)
                                : Qt.rgba(1, 1, 1, 0.035))
                        border.width: 0

                        Behavior on color { ColorAnimation { duration: 120 } }

                        Text {
                            anchors.centerIn: parent
                            text: ControlCenterService.timeNotifySound ? "ON" : "OFF"
                            color: ControlCenterService.timeNotifySound ? Theme.accent : Theme.subtext
                            font.family: Theme.fontFamily
                            font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                            font.weight: Font.DemiBold
                        }

                        MouseArea {
                            id: soundToggleMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                ControlCenterService.timeNotifySound = !ControlCenterService.timeNotifySound;
                                ControlCenterService.saveConfig();
                            }
                        }
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        text: "Style"
                        color: Theme.subtext
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                        font.weight: Font.DemiBold
                    }

                    RowLayout {
                        spacing: Math.round(Theme.spaceXS * Theme.uiScale)

                        Repeater {
                            model: [
                                { label: "Normal", value: "normal" },
                                { label: "Urgent", value: "urgent" },
                                { label: "Persistent", value: "persistent" }
                            ]
                            delegate: Rectangle {
                                id: stylePill
                                required property var modelData
                                readonly property bool selected: ControlCenterService.timeNotifyStyle === stylePill.modelData.value

                                Layout.preferredWidth: styleLabel.implicitWidth + Math.round(Theme.spaceMD * 2 * Theme.uiScale)
                                Layout.preferredHeight: Math.round(26 * Theme.uiScale)
                                Layout.alignment: Qt.AlignVCenter
                                radius: Math.round(Theme.radiusPill * Theme.uiScale)
                                color: stylePill.selected
                                    ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.16)
                                    : (styleMouse.containsMouse
                                        ? Qt.rgba(1, 1, 1, 0.055)
                                        : "transparent")
                                border.width: 0

                                Behavior on color { ColorAnimation { duration: 120 } }

                                Text {
                                    id: styleLabel
                                    anchors.centerIn: parent
                                    text: stylePill.modelData.label
                                    color: stylePill.selected ? Theme.fgSoft : Theme.subtext
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                    font.weight: Font.DemiBold
                                }

                                MouseArea {
                                    id: styleMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        ControlCenterService.timeNotifyStyle = stylePill.modelData.value;
                                        ControlCenterService.saveConfig();
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Hero numeral
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                Text {
                    anchors.centerIn: parent
                    text: toolsTabRoot.timeMode === "timer"
                        ? toolsTabRoot.timerText
                        : (toolsTabRoot.timeMode === "pomodoro"
                            ? toolsTabRoot.formatTimerSeconds(toolsTabRoot.pomodoroRemaining)
                            : toolsTabRoot.formatStopwatch(toolsTabRoot.stopwatchSeconds))
                    color: toolsTabRoot.timeActiveRunning ? Theme.accent : Theme.fgSoft
                    font.family: Theme.fontFamily
                    font.pixelSize: Math.round(76 * Theme.uiScale)
                    font.weight: Font.Bold
                    font.letterSpacing: Math.round(2 * Theme.uiScale)
                }
            }

            // Timer presets
            RowLayout {
                visible: toolsTabRoot.timeMode === "timer"
                Layout.fillWidth: true
                spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                Repeater {
                    model: toolsTabRoot.timerPresets
                    delegate: Rectangle {
                        id: toolsPresetPill
                        required property var modelData
                        readonly property bool selected: toolsTabRoot.timerPresetMinutes === toolsPresetPill.modelData

                        Layout.preferredWidth: toolsPresetLabel.implicitWidth + Math.round(Theme.spaceMD * 2 * Theme.uiScale)
                        Layout.preferredHeight: Math.round(32 * Theme.uiScale)
                        Layout.alignment: Qt.AlignVCenter
                        radius: Math.round(Theme.radiusPill * Theme.uiScale)
                        color: toolsPresetPill.selected
                            ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.16)
                            : (toolsPresetMouse.containsMouse
                                ? Qt.rgba(1, 1, 1, 0.055)
                                : "transparent")
                        border.width: 0

                        Behavior on color { ColorAnimation { duration: 120 } }

                        Text {
                            id: toolsPresetLabel
                            anchors.centerIn: parent
                            text: toolsPresetPill.modelData + "m"
                            color: toolsPresetPill.selected ? Theme.fgSoft : Theme.subtext
                            font.family: Theme.fontFamily
                            font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                            font.weight: Font.DemiBold
                        }

                        MouseArea {
                            id: toolsPresetMouse
                            anchors.fill: parent
                            enabled: !toolsTabRoot.timerRunning
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: toolsTabRoot.timerPresetSelected(toolsPresetPill.modelData)
                        }
                    }
                }

                Item { Layout.fillWidth: true }
            }

            // Pomodoro phase badge
            RowLayout {
                visible: toolsTabRoot.timeMode === "pomodoro"
                Layout.fillWidth: true
                spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                Text {
                    text: toolsTabRoot.pomodoroPhase === "focus" ? "FOCUS" : "BREAK"
                    color: toolsTabRoot.pomodoroPhase === "focus" ? Theme.accent : Theme.warning
                    font.family: Theme.fontFamily
                    font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                    font.weight: Font.Bold
                    font.letterSpacing: 1.1
                }

                Text {
                    text: "Round #" + toolsTabRoot.pomodoroRound
                    color: Theme.subtextDim
                    font.family: Theme.fontFamily
                    font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                    font.weight: Font.DemiBold
                }

                Item { Layout.fillWidth: true }
            }

            // Primary action row
            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(Theme.spaceMD * Theme.uiScale)

                Rectangle {
                    Layout.preferredWidth: toolsStartLabel.implicitWidth + Math.round(Theme.space2XL * Theme.uiScale)
                    Layout.preferredHeight: Math.round(36 * Theme.uiScale)
                    Layout.alignment: Qt.AlignVCenter
                    radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                    color: toolsStartMouse.containsMouse
                        ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.14)
                        : (toolsTabRoot.timeActiveRunning
                            ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.10)
                            : Qt.rgba(1, 1, 1, 0.045))
                    border.width: 0

                    Behavior on color { ColorAnimation { duration: 120 } }

                    Text {
                        id: toolsStartLabel
                        anchors.centerIn: parent
                        text: toolsTabRoot.timeActiveRunning ? "Pause" : "Start"
                        color: toolsTabRoot.timeActiveRunning || toolsStartMouse.containsMouse
                            ? Theme.accent
                            : Theme.fgSoft
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                        font.weight: Font.DemiBold
                    }

                    MouseArea {
                        id: toolsStartMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (toolsTabRoot.timeMode === "timer") {
                                toolsTabRoot.timerToggled();
                            } else if (toolsTabRoot.timeMode === "pomodoro") {
                                toolsTabRoot.pomodoroToggled();
                            } else {
                                toolsTabRoot.stopwatchToggled();
                            }
                        }
                    }
                }

                Rectangle {
                    visible: toolsTabRoot.timeMode === "pomodoro"
                    Layout.preferredWidth: toolsSkipLabel.implicitWidth + Math.round(Theme.space2XL * Theme.uiScale)
                    Layout.preferredHeight: Math.round(36 * Theme.uiScale)
                    Layout.alignment: Qt.AlignVCenter
                    radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                    color: toolsSkipMouse.containsMouse
                        ? Qt.rgba(1, 1, 1, 0.055)
                        : "transparent"
                    border.width: 0

                    Text {
                        id: toolsSkipLabel
                        anchors.centerIn: parent
                        text: "Skip"
                        color: toolsSkipMouse.containsMouse ? Theme.accent : Theme.subtext
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                        font.weight: Font.DemiBold
                    }

                    MouseArea {
                        id: toolsSkipMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: toolsTabRoot.pomodoroSkipped()
                    }
                }

                Rectangle {
                    visible: toolsTabRoot.timeMode === "stopwatch"
                    opacity: toolsTabRoot.stopwatchSeconds > 0 ? 1 : 0.4
                    Layout.preferredWidth: toolsLapLabel.implicitWidth + Math.round(Theme.space2XL * Theme.uiScale)
                    Layout.preferredHeight: Math.round(36 * Theme.uiScale)
                    Layout.alignment: Qt.AlignVCenter
                    radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                    color: toolsLapMouse.containsMouse && toolsTabRoot.stopwatchSeconds > 0
                        ? Qt.rgba(1, 1, 1, 0.055)
                        : "transparent"
                    border.width: 0

                    Text {
                        id: toolsLapLabel
                        anchors.centerIn: parent
                        text: "Lap"
                        color: toolsLapMouse.containsMouse && toolsTabRoot.stopwatchSeconds > 0
                            ? Theme.accent
                            : Theme.subtext
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                        font.weight: Font.DemiBold
                    }

                    MouseArea {
                        id: toolsLapMouse
                        anchors.fill: parent
                        enabled: toolsTabRoot.stopwatchSeconds > 0
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: toolsTabRoot.stopwatchLapRequested()
                    }
                }

                Rectangle {
                    Layout.preferredWidth: toolsResetLabel.implicitWidth + Math.round(Theme.space2XL * Theme.uiScale)
                    Layout.preferredHeight: Math.round(36 * Theme.uiScale)
                    Layout.alignment: Qt.AlignVCenter
                    radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                    color: toolsResetMouse.containsMouse
                        ? Qt.rgba(1, 1, 1, 0.055)
                        : "transparent"
                    border.width: 0

                    Text {
                        id: toolsResetLabel
                        anchors.centerIn: parent
                        text: "Reset"
                        color: toolsResetMouse.containsMouse ? Theme.accent : Theme.subtext
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                        font.weight: Font.DemiBold
                    }

                    MouseArea {
                        id: toolsResetMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (toolsTabRoot.timeMode === "timer") {
                                toolsTabRoot.timerResetRequested();
                            } else if (toolsTabRoot.timeMode === "pomodoro") {
                                toolsTabRoot.pomodoroResetRequested();
                            } else {
                                toolsTabRoot.stopwatchResetRequested();
                            }
                        }
                    }
                }

                Item { Layout.fillWidth: true }
            }

            // Stopwatch lap list (latest 6, capped/scrollable)
            ListView {
                visible: toolsTabRoot.timeMode === "stopwatch"
                Layout.fillWidth: true
                Layout.preferredHeight: Math.round(76 * Theme.uiScale)
                clip: true
                spacing: Math.round(Theme.spaceXS * Theme.uiScale)
                model: toolsTabRoot.stopwatchLaps

                delegate: Rectangle {
                    required property var modelData
                    width: ListView.view.width
                    height: Math.round(22 * Theme.uiScale)
                    radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                    color: Qt.rgba(1, 1, 1, 0.03)
                    border.width: 0

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: Math.round(Theme.spaceSM * Theme.uiScale)
                        text: "LAP " + modelData
                        color: Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                        font.weight: Font.DemiBold
                    }
                }
            }
        }
    }

    // ── Right column (~45%): Updates + Memo stack ───────────────────────
    ColumnLayout {
        Layout.preferredWidth: Math.round(540 * Theme.uiScale)
        Layout.fillHeight: true
        spacing: toolsTabRoot.cardGap

        // Top: T5 Updates card
        Rectangle {
            id: toolsUpdatesCard
            Layout.fillWidth: true
            Layout.preferredHeight: Math.round(196 * Theme.uiScale)
            radius: Math.round(Theme.radiusWindow * Theme.uiScale)
            color: Qt.rgba(1, 1, 1, 0.045)
            border.width: 0

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Math.round(18 * Theme.uiScale)
                spacing: Math.round(Theme.spaceMD * Theme.uiScale)

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                    Text {
                        Layout.fillWidth: true
                        text: "󰚰 Updates"
                        color: Theme.fgSoft
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(Theme.fontSubtitle * Theme.uiScale)
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0.8
                    }

                    Rectangle {
                        Layout.preferredWidth: refreshLabel.implicitWidth + Math.round(Theme.spaceMD * 2 * Theme.uiScale)
                        Layout.preferredHeight: Math.round(26 * Theme.uiScale)
                        Layout.alignment: Qt.AlignVCenter
                        radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                        color: refreshMouse.containsMouse && !ControlCenterService.checkingUpdates
                            ? Qt.rgba(1, 1, 1, 0.055)
                            : "transparent"
                        border.width: 0

                        Text {
                            id: refreshLabel
                            anchors.centerIn: parent
                            text: ControlCenterService.checkingUpdates ? "󰑐 Checking" : "󰑐 Refresh"
                            color: refreshMouse.containsMouse && !ControlCenterService.checkingUpdates
                                ? Theme.accent
                                : Theme.subtext
                            opacity: ControlCenterService.checkingUpdates ? 0.5 : 1
                            font.family: Theme.fontFamily
                            font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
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

                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: Math.round(Theme.spaceMD * Theme.uiScale)

                    // pacman sub-card
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: Math.round(Theme.radiusPill * Theme.uiScale)
                        color: Qt.rgba(0, 0, 0, 0.28)
                        border.width: 0

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: Math.round(Theme.spaceMD * Theme.uiScale)
                            spacing: Math.round(Theme.spaceXS * Theme.uiScale)

                            Text {
                                Layout.fillWidth: true
                                text: "pacman"
                                color: Theme.subtext
                                font.family: Theme.fontFamily
                                font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                font.weight: Font.DemiBold
                            }

                            Item { Layout.fillHeight: true }

                            Text {
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                                text: String(ControlCenterService.pacmanUpdateCount)
                                color: ControlCenterService.pacmanUpdateCount > 0
                                    ? Theme.accent
                                    : Theme.fgSoft
                                font.family: Theme.fontFamily
                                font.pixelSize: Math.round(40 * Theme.uiScale)
                                font.weight: Font.Bold
                            }

                            Item { Layout.fillHeight: true }

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: Math.round(30 * Theme.uiScale)
                                radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                                color: pacUpdateMouse.containsMouse
                                    ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.14)
                                    : Qt.rgba(1, 1, 1, 0.045)
                                border.width: 0

                                Behavior on color { ColorAnimation { duration: 120 } }

                                Text {
                                    anchors.centerIn: parent
                                    text: "Update"
                                    color: pacUpdateMouse.containsMouse ? Theme.accent : Theme.fgSoft
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                    font.weight: Font.DemiBold
                                }

                                MouseArea {
                                    id: pacUpdateMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: ControlCenterService.runPacmanUpdate()
                                }
                            }
                        }
                    }

                    // AUR sub-card
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: Math.round(Theme.radiusPill * Theme.uiScale)
                        color: Qt.rgba(0, 0, 0, 0.28)
                        border.width: 0

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: Math.round(Theme.spaceMD * Theme.uiScale)
                            spacing: Math.round(Theme.spaceXS * Theme.uiScale)

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Math.round(Theme.spaceXS * Theme.uiScale)

                                Text {
                                    Layout.fillWidth: true
                                    text: "AUR"
                                    color: Theme.subtext
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                    font.weight: Font.DemiBold
                                }

                                Rectangle {
                                    Layout.preferredWidth: aurHelperLabel.implicitWidth + Math.round(Theme.spaceSM * 2 * Theme.uiScale)
                                    Layout.preferredHeight: Math.round(20 * Theme.uiScale)
                                    Layout.alignment: Qt.AlignVCenter
                                    radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                                    color: Qt.rgba(1, 1, 1, 0.05)
                                    border.width: 0

                                    Text {
                                        id: aurHelperLabel
                                        anchors.centerIn: parent
                                        text: ControlCenterService.aurHelper !== ""
                                            ? ControlCenterService.aurHelper
                                            : "missing"
                                        color: ControlCenterService.aurHelper !== ""
                                            ? Theme.subtextDim
                                            : Theme.urgent
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                        font.weight: Font.DemiBold
                                    }
                                }
                            }

                            Item { Layout.fillHeight: true }

                            Text {
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                                text: String(ControlCenterService.aurUpdateCount)
                                color: ControlCenterService.aurUpdateCount > 0
                                    ? Theme.accent
                                    : Theme.fgSoft
                                font.family: Theme.fontFamily
                                font.pixelSize: Math.round(40 * Theme.uiScale)
                                font.weight: Font.Bold
                            }

                            Item { Layout.fillHeight: true }

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: Math.round(30 * Theme.uiScale)
                                opacity: ControlCenterService.aurHelper !== "" ? 1 : 0.4
                                radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                                color: aurUpdateMouse.containsMouse && ControlCenterService.aurHelper !== ""
                                    ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.14)
                                    : Qt.rgba(1, 1, 1, 0.045)
                                border.width: 0

                                Behavior on color { ColorAnimation { duration: 120 } }

                                Text {
                                    anchors.centerIn: parent
                                    text: "Update"
                                    color: aurUpdateMouse.containsMouse && ControlCenterService.aurHelper !== ""
                                        ? Theme.accent
                                        : Theme.fgSoft
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                    font.weight: Font.DemiBold
                                }

                                MouseArea {
                                    id: aurUpdateMouse
                                    anchors.fill: parent
                                    enabled: ControlCenterService.aurHelper !== ""
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: ControlCenterService.runAurUpdate()
                                }
                            }
                        }
                    }
                }
            }
        }

        // Bottom: T7 Scratchpad Memo card
        Rectangle {
            id: toolsMemoCard
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: Math.round(Theme.radiusWindow * Theme.uiScale)
            color: Qt.rgba(1, 1, 1, 0.045)
            border.width: 0

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Math.round(18 * Theme.uiScale)
                spacing: Math.round(Theme.spaceMD * Theme.uiScale)

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                    Text {
                        Layout.fillWidth: true
                        text: "󰠮 Memo"
                        color: Theme.fgSoft
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(Theme.fontSubtitle * Theme.uiScale)
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0.8
                    }

                    Rectangle {
                        Layout.preferredWidth: copyMemoLabel.implicitWidth + Math.round(Theme.spaceSM * 2 * Theme.uiScale)
                        Layout.preferredHeight: Math.round(26 * Theme.uiScale)
                        Layout.alignment: Qt.AlignVCenter
                        radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                        color: copyMemoMouse.containsMouse
                            ? Qt.rgba(1, 1, 1, 0.055)
                            : "transparent"
                        border.width: 0

                        Text {
                            id: copyMemoLabel
                            anchors.centerIn: parent
                            text: "󰆏 Copy"
                            color: copyMemoMouse.containsMouse ? Theme.accent : Theme.subtext
                            font.family: Theme.fontFamily
                            font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                            font.weight: Font.DemiBold
                        }

                        MouseArea {
                            id: copyMemoMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ControlCenterService.copyMemo()
                        }
                    }

                    Rectangle {
                        Layout.preferredWidth: clearMemoLabel.implicitWidth + Math.round(Theme.spaceSM * 2 * Theme.uiScale)
                        Layout.preferredHeight: Math.round(26 * Theme.uiScale)
                        Layout.alignment: Qt.AlignVCenter
                        radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                        color: clearMemoMouse.containsMouse
                            ? Qt.rgba(1, 1, 1, 0.055)
                            : "transparent"
                        border.width: 0

                        Text {
                            id: clearMemoLabel
                            anchors.centerIn: parent
                            text: "󰃢 Clear"
                            color: clearMemoMouse.containsMouse ? Theme.urgent : Theme.subtext
                            font.family: Theme.fontFamily
                            font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                            font.weight: Font.DemiBold
                        }

                        MouseArea {
                            id: clearMemoMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: memoArea.text = ""
                        }
                    }
                }

                TextArea {
                    id: memoArea
                    property bool syncing: false

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    text: ControlCenterService.memoText
                    placeholderText: "Write a quick note..."
                    placeholderTextColor: Theme.subtextDim
                    color: Theme.fgSoft
                    font.family: Theme.fontFamily
                    font.pixelSize: Math.round(Theme.fontBody * Theme.uiScale)
                    wrapMode: TextEdit.Wrap
                    selectByMouse: true
                    clip: true
                    padding: Math.round(Theme.spaceMD * Theme.uiScale)
                    background: Rectangle {
                        color: Qt.rgba(0, 0, 0, 0.30)
                        radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                        border.width: 0
                    }

                    onTextChanged: {
                        if (memoArea.syncing) return;
                        if (text !== ControlCenterService.memoText) {
                            ControlCenterService.saveMemo(text);
                        }
                    }

                    Connections {
                        target: ControlCenterService
                        function onMemoTextChanged() {
                            if (memoArea.text === ControlCenterService.memoText) return;
                            memoArea.syncing = true;
                            memoArea.text = ControlCenterService.memoText;
                            memoArea.syncing = false;
                        }
                    }
                }
            }
        }
    }
}
