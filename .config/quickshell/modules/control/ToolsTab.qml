import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../services"

// TOOLS tab: full-height asymmetric Bento studio
// Left: Time hero (Timer / Pomodoro / Stopwatch + notification prefs)
// Right: separate pacman/AUR updates card + persistent scratchpad memo
Item {
    id: toolsTabRoot

    property bool active: false
    property int cardGap: 0
    property var timerPresets: []
    property int timerPresetMinutes: 25
    property bool timerRunning: false
    property string timerText: "00:00"
    property string pomodoroPhase: "focus"
    property int pomodoroRound: 1
    property int pomodoroFocusMinutes: 25
    property int pomodoroBreakMinutes: 5
    property int pomodoroRemaining: 25 * 60
    property bool pomodoroRunning: false
    property int stopwatchSeconds: 0
    property bool stopwatchRunning: false
    property var stopwatchLaps: []

    property string timeMode: "timer"
    property bool notifyDrawerOpen: false
    property int customMinutes: 25
    property int customSeconds: 0
    // Shared menu state: only one dropdown can be open at a time.
    property string openDropdown: ""

    readonly property var timerMinuteOptions: [
        { value: 0, label: "0 min" },
        { value: 1, label: "1 min" },
        { value: 2, label: "2 min" },
        { value: 3, label: "3 min" },
        { value: 5, label: "5 min" },
        { value: 10, label: "10 min" },
        { value: 15, label: "15 min" },
        { value: 20, label: "20 min" },
        { value: 25, label: "25 min" },
        { value: 30, label: "30 min" },
        { value: 45, label: "45 min" },
        { value: 60, label: "60 min" },
        { value: 90, label: "90 min" }
    ]
    readonly property var timerSecondOptions: [
        { value: 0, label: "00 sec" },
        { value: 10, label: "10 sec" },
        { value: 15, label: "15 sec" },
        { value: 20, label: "20 sec" },
        { value: 30, label: "30 sec" },
        { value: 45, label: "45 sec" }
    ]
    readonly property var pomodoroFocusOptions: [
        { value: 10, label: "10m" },
        { value: 15, label: "15m" },
        { value: 20, label: "20m" },
        { value: 25, label: "25m" },
        { value: 30, label: "30m" },
        { value: 45, label: "45m" },
        { value: 50, label: "50m" },
        { value: 60, label: "60m" }
    ]
    readonly property var pomodoroBreakOptions: [
        { value: 3, label: "3m" },
        { value: 5, label: "5m" },
        { value: 10, label: "10m" },
        { value: 15, label: "15m" },
        { value: 20, label: "20m" }
    ]

    readonly property int dropdownRowHeight: Math.round(30 * Theme.uiScale)
    readonly property int dropdownMargin: Math.round(Theme.spaceXS * Theme.uiScale)
    readonly property int dropdownMaxRows: 8
    readonly property var activeMenuOptions: {
        if (openDropdown === "timerMin") return timerMinuteOptions;
        if (openDropdown === "timerSec") return timerSecondOptions;
        if (openDropdown === "pomoFocus") return pomodoroFocusOptions;
        if (openDropdown === "pomoBreak") return pomodoroBreakOptions;
        return [];
    }
    readonly property var activeMenuButton: {
        if (openDropdown === "timerMin") return timerMinButton;
        if (openDropdown === "timerSec") return timerSecButton;
        if (openDropdown === "pomoFocus") return pomoFocusButton;
        if (openDropdown === "pomoBreak") return pomoBreakButton;
        return null;
    }
    readonly property var activeMenuSelectedValue: {
        if (openDropdown === "timerMin") return customMinutes;
        if (openDropdown === "timerSec") return customSeconds;
        if (openDropdown === "pomoFocus") return pomodoroFocusMinutes;
        if (openDropdown === "pomoBreak") return pomodoroBreakMinutes;
        return null;
    }
    readonly property int activeMenuHeight: Math.min(activeMenuOptions.length, dropdownMaxRows)
        * dropdownRowHeight + dropdownMargin * 2
    readonly property int activeMenuWidth: activeMenuButton
        ? Math.max(Math.round(88 * Theme.uiScale), Math.round(activeMenuButton.width))
        : Math.round(88 * Theme.uiScale)
    readonly property point activeMenuAnchor: {
        if (!activeMenuButton) return Qt.point(0, 0);
        var gap = Math.round(Theme.spaceXS * Theme.uiScale);
        var below = activeMenuButton.mapToItem(toolsTabRoot, 0, activeMenuButton.height + gap);
        if (below.y + activeMenuHeight <= toolsTabRoot.height) {
            return Qt.point(below.x, below.y);
        }
        var above = activeMenuButton.mapToItem(toolsTabRoot, 0, -activeMenuHeight - gap);
        return Qt.point(below.x, Math.max(0, above.y));
    }

    readonly property bool timeActiveRunning: timeMode === "timer"
        ? timerRunning
        : (timeMode === "pomodoro" ? pomodoroRunning : stopwatchRunning)

    signal timerPresetSelected(int minutes)
    signal timerCustomDurationSet(int totalSeconds)
    signal timerToggled()
    signal timerResetRequested()
    signal pomodoroToggled()
    signal pomodoroSkipped()
    signal pomodoroResetRequested()
    signal pomodoroDurationsSet(int focusMinutes, int breakMinutes)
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

    function pad2(value) {
        var n = Math.max(0, Math.round(Number(value) || 0));
        return (n < 10 ? "0" : "") + n;
    }

    function toggleDropdown(name) {
        toolsTabRoot.openDropdown = toolsTabRoot.openDropdown === name ? "" : name;
    }

    function applyTimerDuration(minutes, seconds) {
        var mins = Math.max(0, Math.min(90, Math.round(Number(minutes) || 0)));
        var secs = Math.max(0, Math.min(45, Math.round(Number(seconds) || 0)));
        if (mins === 0 && secs === 0) secs = 10;
        toolsTabRoot.customMinutes = mins;
        toolsTabRoot.customSeconds = secs;
        toolsTabRoot.timerCustomDurationSet(Math.max(10, mins * 60 + secs));
    }

    function applyPomodoroDurations(focusMin, breakMin) {
        var f = Math.max(1, Math.min(120, Math.round(Number(focusMin) || 0)));
        var b = Math.max(1, Math.min(60, Math.round(Number(breakMin) || 0)));
        toolsTabRoot.pomodoroDurationsSet(f, b);
    }

    function selectDropdownValue(value) {
        var menu = toolsTabRoot.openDropdown;
        toolsTabRoot.openDropdown = "";
        if (menu === "timerMin") {
            toolsTabRoot.applyTimerDuration(value, toolsTabRoot.customSeconds);
        } else if (menu === "timerSec") {
            toolsTabRoot.applyTimerDuration(toolsTabRoot.customMinutes, value);
        } else if (menu === "pomoFocus") {
            toolsTabRoot.applyPomodoroDurations(value, toolsTabRoot.pomodoroBreakMinutes);
        } else if (menu === "pomoBreak") {
            toolsTabRoot.applyPomodoroDurations(toolsTabRoot.pomodoroFocusMinutes, value);
        }
    }

    function saveCustomSoundPath() {
        var p = soundPathInput.text.trim();
        ControlCenterService.timeNotifySoundPath = p;
        soundPathInput.text = p;
        ControlCenterService.saveConfig();
    }

    function selectSoundPreset(path) {
        ControlCenterService.timeNotifySoundPath = path;
        soundPathInput.text = path;
        ControlCenterService.saveConfig();
    }

    onTimerPresetMinutesChanged: {
        if (!timerRunning) {
            customMinutes = Math.max(0, Math.min(90, timerPresetMinutes));
            customSeconds = 0;
        }
    }

    Connections {
        target: ControlCenterService
        function onTimeNotifySoundPathChanged() {
            if (!soundPathInput.activeFocus)
                soundPathInput.text = ControlCenterService.timeNotifySoundPath;
        }
    }

    visible: active

    RowLayout {
        anchors.fill: parent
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

            // Hero numeral (fixed slot across all modes)
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.round(92 * Theme.uiScale)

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

            // Sub-controls / config slot (fixed height across all modes)
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.round(72 * Theme.uiScale)

                // Timer: presets + custom duration dropdowns
                ColumnLayout {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    visible: toolsTabRoot.timeMode === "timer"
                    spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                    // Timer presets
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.preferredHeight: Math.round(32 * Theme.uiScale)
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
                                    onClicked: {
                                        toolsTabRoot.customMinutes = toolsPresetPill.modelData;
                                        toolsTabRoot.customSeconds = 0;
                                        toolsTabRoot.timerPresetSelected(toolsPresetPill.modelData);
                                    }
                                }
                            }
                        }

                        Item { Layout.fillWidth: true }
                    }

                    // Custom timer duration (borderless dropdowns)
                    RowLayout {
                        visible: toolsTabRoot.timeMode === "timer" && !toolsTabRoot.timerRunning
                        Layout.fillWidth: true
                        Layout.preferredHeight: Math.round(28 * Theme.uiScale)
                        spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                        Text {
                            text: "Custom"
                            color: Theme.subtextDim
                            font.family: Theme.fontFamily
                            font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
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
                            color: timerMinMouse.containsMouse || toolsTabRoot.openDropdown === "timerMin"
                                ? Qt.rgba(1, 1, 1, 0.08)
                                : Qt.rgba(0, 0, 0, 0.38)
                            border.width: 0

                            Behavior on color { ColorAnimation { duration: 120 } }

                            Text {
                                id: timerMinButtonLabel
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.left: parent.left
                                anchors.leftMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                                text: toolsTabRoot.customMinutes + " min ▾"
                                color: Theme.fgSoft
                                font.family: Theme.fontFamily
                                font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                font.weight: Font.DemiBold
                            }

                            MouseArea {
                                id: timerMinMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: toolsTabRoot.toggleDropdown("timerMin")
                            }
                        }

                        Rectangle {
                            id: timerSecButton
                            Layout.preferredWidth: timerSecButtonLabel.implicitWidth
                                + Math.round(Theme.spaceMD * 2 * Theme.uiScale)
                            Layout.preferredHeight: Math.round(28 * Theme.uiScale)
                            Layout.alignment: Qt.AlignVCenter
                            radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                            color: timerSecMouse.containsMouse || toolsTabRoot.openDropdown === "timerSec"
                                ? Qt.rgba(1, 1, 1, 0.08)
                                : Qt.rgba(0, 0, 0, 0.38)
                            border.width: 0

                            Behavior on color { ColorAnimation { duration: 120 } }

                            Text {
                                id: timerSecButtonLabel
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.left: parent.left
                                anchors.leftMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                                text: toolsTabRoot.pad2(toolsTabRoot.customSeconds) + " sec ▾"
                                color: Theme.fgSoft
                                font.family: Theme.fontFamily
                                font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                font.weight: Font.DemiBold
                            }

                            MouseArea {
                                id: timerSecMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: toolsTabRoot.toggleDropdown("timerSec")
                            }
                        }

                        Item { Layout.fillWidth: true }
                    }

                }

                // Pomodoro: phase/round badge + focus/break dropdowns
                ColumnLayout {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    visible: toolsTabRoot.timeMode === "pomodoro"
                    spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                    // Pomodoro phase badge
                    RowLayout {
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

                    // Pomodoro duration dropdowns (stopped only)
                    RowLayout {
                        visible: toolsTabRoot.timeMode === "pomodoro" && !toolsTabRoot.pomodoroRunning
                        Layout.fillWidth: true
                        Layout.preferredHeight: Math.round(28 * Theme.uiScale)
                        spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                        Text {
                            text: "Focus"
                            color: Theme.subtextDim
                            font.family: Theme.fontFamily
                            font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                            font.weight: Font.DemiBold
                        }

                        Rectangle {
                            id: pomoFocusButton
                            Layout.preferredWidth: pomoFocusButtonLabel.implicitWidth
                                + Math.round(Theme.spaceMD * 2 * Theme.uiScale)
                            Layout.preferredHeight: Math.round(28 * Theme.uiScale)
                            Layout.alignment: Qt.AlignVCenter
                            radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                            color: pomoFocusMouse.containsMouse || toolsTabRoot.openDropdown === "pomoFocus"
                                ? Qt.rgba(1, 1, 1, 0.08)
                                : Qt.rgba(0, 0, 0, 0.38)
                            border.width: 0

                            Behavior on color { ColorAnimation { duration: 120 } }

                            Text {
                                id: pomoFocusButtonLabel
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.left: parent.left
                                anchors.leftMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                                text: toolsTabRoot.pomodoroFocusMinutes + "m ▾"
                                color: Theme.fgSoft
                                font.family: Theme.fontFamily
                                font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                font.weight: Font.DemiBold
                            }

                            MouseArea {
                                id: pomoFocusMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: toolsTabRoot.toggleDropdown("pomoFocus")
                            }
                        }

                        Item { Layout.preferredWidth: Math.round(Theme.spaceXS * Theme.uiScale) }

                        Text {
                            text: "Break"
                            color: Theme.subtextDim
                            font.family: Theme.fontFamily
                            font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                            font.weight: Font.DemiBold
                        }

                        Rectangle {
                            id: pomoBreakButton
                            Layout.preferredWidth: pomoBreakButtonLabel.implicitWidth
                                + Math.round(Theme.spaceMD * 2 * Theme.uiScale)
                            Layout.preferredHeight: Math.round(28 * Theme.uiScale)
                            Layout.alignment: Qt.AlignVCenter
                            radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                            color: pomoBreakMouse.containsMouse || toolsTabRoot.openDropdown === "pomoBreak"
                                ? Qt.rgba(1, 1, 1, 0.08)
                                : Qt.rgba(0, 0, 0, 0.38)
                            border.width: 0

                            Behavior on color { ColorAnimation { duration: 120 } }

                            Text {
                                id: pomoBreakButtonLabel
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.left: parent.left
                                anchors.leftMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                                text: toolsTabRoot.pomodoroBreakMinutes + "m ▾"
                                color: Theme.fgSoft
                                font.family: Theme.fontFamily
                                font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                font.weight: Font.DemiBold
                            }

                            MouseArea {
                                id: pomoBreakMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: toolsTabRoot.toggleDropdown("pomoBreak")
                            }
                        }

                        Item { Layout.fillWidth: true }
                    }

                }

                // Stopwatch: compact lap summary occupying the same reserved slot
                RowLayout {
                    anchors.centerIn: parent
                    visible: toolsTabRoot.timeMode === "stopwatch"
                    spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                    Text {
                        text: "LAPS"
                        color: Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                        font.weight: Font.DemiBold
                        font.letterSpacing: 1.1
                    }

                    Text {
                        text: toolsTabRoot.pad2(toolsTabRoot.stopwatchLaps.length)
                        color: Theme.fgSoft
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                        font.weight: Font.DemiBold
                    }

                    Text {
                        visible: toolsTabRoot.stopwatchLaps.length > 0
                        text: toolsTabRoot.stopwatchLaps.length > 0
                            ? toolsTabRoot.stopwatchLaps[0]
                            : ""
                        color: Theme.subtext
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                        font.weight: Font.DemiBold
                    }
                }
            }

            // Primary action row
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.round(40 * Theme.uiScale)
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

            // Secondary area: stopwatch lap list + notification settings overlay
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                // Stopwatch lap list (latest 6, capped/scrollable)
                ListView {
                    anchors.fill: parent
                    visible: toolsTabRoot.timeMode === "stopwatch" && !toolsTabRoot.notifyDrawerOpen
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

                // Notification settings drawer (overlay; never pushes hero/actions)
                Rectangle {
                    anchors.fill: parent
                    visible: toolsTabRoot.notifyDrawerOpen
                    radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                    color: Qt.rgba(0, 0, 0, 0.30)
                    border.width: 0

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: Math.round(Theme.spaceSM * Theme.uiScale)
                        spacing: Math.round(Theme.spaceXS * Theme.uiScale)

                        // Sound toggle + Test action
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Math.round(Theme.spaceMD * Theme.uiScale)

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

                            Rectangle {
                                Layout.preferredWidth: toolsTestLabel.implicitWidth + Math.round(Theme.spaceMD * 2 * Theme.uiScale)
                                Layout.preferredHeight: Math.round(26 * Theme.uiScale)
                                Layout.alignment: Qt.AlignVCenter
                                radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                                color: toolsTestMouse.containsMouse
                                    ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.14)
                                    : Qt.rgba(1, 1, 1, 0.045)
                                border.width: 0

                                Behavior on color { ColorAnimation { duration: 120 } }

                                Text {
                                    id: toolsTestLabel
                                    anchors.centerIn: parent
                                    text: "󰕾 Test"
                                    color: toolsTestMouse.containsMouse ? Theme.accent : Theme.fgSoft
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                    font.weight: Font.DemiBold
                                }

                                MouseArea {
                                    id: toolsTestMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: ControlCenterService.testTimeNotification()
                                }
                            }
                        }

                        // Sound preset segmented control
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Math.round(Theme.spaceXS * Theme.uiScale)

                            Text {
                                text: "Preset"
                                color: Theme.subtext
                                font.family: Theme.fontFamily
                                font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                font.weight: Font.DemiBold
                            }

                            Repeater {
                                model: [
                                    { label: "Complete", path: "/usr/share/sounds/freedesktop/stereo/complete.oga" },
                                    { label: "Alarm", path: "/usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga" },
                                    { label: "Bell", path: "/usr/share/sounds/freedesktop/stereo/bell.oga" },
                                    { label: "Message", path: "/usr/share/sounds/freedesktop/stereo/message.oga" }
                                ]
                                delegate: Rectangle {
                                    id: soundPresetPill
                                    required property var modelData
                                    readonly property bool selected: ControlCenterService.timeNotifySoundPath === soundPresetPill.modelData.path

                                    Layout.preferredWidth: soundPresetLabel.implicitWidth + Math.round(Theme.spaceMD * 2 * Theme.uiScale)
                                    Layout.preferredHeight: Math.round(26 * Theme.uiScale)
                                    Layout.alignment: Qt.AlignVCenter
                                    radius: Math.round(Theme.radiusPill * Theme.uiScale)
                                    color: soundPresetPill.selected
                                        ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.16)
                                        : (soundPresetMouse.containsMouse
                                            ? Qt.rgba(1, 1, 1, 0.055)
                                            : "transparent")
                                    border.width: 0

                                    Behavior on color { ColorAnimation { duration: 120 } }

                                    Text {
                                        id: soundPresetLabel
                                        anchors.centerIn: parent
                                        text: soundPresetPill.modelData.label
                                        color: soundPresetPill.selected ? Theme.fgSoft : Theme.subtext
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                        font.weight: Font.DemiBold
                                    }

                                    MouseArea {
                                        id: soundPresetMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: toolsTabRoot.selectSoundPreset(soundPresetPill.modelData.path)
                                    }
                                }
                            }

                            Item { Layout.fillWidth: true }
                        }

                        // Style + custom sound path
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Math.round(Theme.spaceSM * Theme.uiScale)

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

                            Item { Layout.fillWidth: true }
                        }

                        // Optional custom sound path (press Enter or blur to save)
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Math.round(Theme.spaceXS * Theme.uiScale)

                            Text {
                                text: "Path"
                                color: Theme.subtext
                                font.family: Theme.fontFamily
                                font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                font.weight: Font.DemiBold
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: Math.round(26 * Theme.uiScale)
                                Layout.alignment: Qt.AlignVCenter
                                radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                                color: Qt.rgba(0, 0, 0, 0.26)
                                border.width: 0

                                TextInput {
                                    id: soundPathInput
                                    anchors.fill: parent
                                    anchors.leftMargin: Math.round(Theme.spaceSM * Theme.uiScale)
                                    anchors.rightMargin: Math.round(Theme.spaceSM * Theme.uiScale)
                                    verticalAlignment: TextInput.AlignVCenter
                                    text: ControlCenterService.timeNotifySoundPath
                                    color: Theme.fgSoft
                                    selectionColor: Theme.accent
                                    selectedTextColor: Theme.fgSoft
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                    clip: true
                                    selectByMouse: true

                                    onAccepted: {
                                        toolsTabRoot.saveCustomSoundPath();
                                        focus = false;
                                    }
                                    onActiveFocusChanged: {
                                        if (!activeFocus) toolsTabRoot.saveCustomSoundPath();
                                    }
                                }
                            }
                        }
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

    // Outside-click catcher: closes any open dropdown.
    MouseArea {
        anchors.fill: parent
        visible: toolsTabRoot.openDropdown !== ""
        z: 10
        onClicked: toolsTabRoot.openDropdown = ""
    }

    // Floating borderless dropdown menu (shared by all custom selectors).
    Rectangle {
        id: dropdownMenu

        visible: toolsTabRoot.openDropdown !== ""
        z: 20
        x: toolsTabRoot.activeMenuAnchor.x
        y: toolsTabRoot.activeMenuAnchor.y
        width: toolsTabRoot.activeMenuWidth
        height: toolsTabRoot.activeMenuHeight
        radius: Math.round(Theme.radiusSmall * Theme.uiScale)
        color: Theme.panelBg
        border.width: 0
        clip: true

        ListView {
            id: dropdownList
            anchors.fill: parent
            anchors.margins: toolsTabRoot.dropdownMargin
            clip: true
            spacing: 0
            boundsBehavior: Flickable.StopAtBounds
            interactive: contentHeight > height
            model: toolsTabRoot.activeMenuOptions

            delegate: Rectangle {
                id: dropdownOption
                required property var modelData
                readonly property bool selected: toolsTabRoot.activeMenuSelectedValue === dropdownOption.modelData.value

                width: ListView.view.width
                height: toolsTabRoot.dropdownRowHeight
                radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                color: dropdownOption.selected
                    ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.22)
                    : (dropdownOptionMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : "transparent")
                border.width: 0

                Behavior on color { ColorAnimation { duration: 120 } }

                Text {
                    anchors.centerIn: parent
                    text: dropdownOption.modelData.label
                    color: dropdownOption.selected ? Theme.fgSoft : Theme.subtext
                    font.family: Theme.fontFamily
                    font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                    font.weight: Font.DemiBold
                }

                MouseArea {
                    id: dropdownOptionMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: toolsTabRoot.selectDropdownValue(dropdownOption.modelData.value)
                }
            }
        }
    }
}
