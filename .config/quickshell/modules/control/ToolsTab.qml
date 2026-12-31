import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../services"

// TOOLS tab: full-height asymmetric Bento studio
// Left: Time hero (Timer / Pomodoro / Stopwatch + notification prefs)
// Right: separate pacman/AUR updates card + persistent scratchpad memo
Item {
    id: toolsTabRoot

    function ctaInk(bg) {
        return Theme.relativeLuminance(bg) > 0.35 ? "#0b0e14" : "#f0f4f8";
    }

    property bool active: false
    property int cardGap: 0
    readonly property int captionPx: Math.max(12, Math.round((Theme.fontCaption + 1) * Theme.uiScale))
    readonly property int bodyPx: Math.max(12, Math.round((Theme.fontBody + 1) * Theme.uiScale))
    readonly property int subtitlePx: Math.max(12, Math.round((Theme.fontSubtitle + 1) * Theme.uiScale))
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
    property int stopwatchElapsedMs: 0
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

    function formatStopwatchMs(ms) {
        var total = Math.max(0, Math.round(Number(ms) || 0));
        var centis = Math.floor(total / 10) % 100;
        var s = Math.floor(total / 1000);
        var h = Math.floor(s / 3600);
        var m = Math.floor((s % 3600) / 60);
        var sec = s % 60;
        var mm = (m < 10 ? "0" : "") + m;
        var ss = (sec < 10 ? "0" : "") + sec;
        var cc = (centis < 10 ? "0" : "") + centis;
        if (h > 0) return (h < 10 ? "0" : "") + h + ":" + mm + ":" + ss + "." + cc;
        return mm + ":" + ss + "." + cc;
    }

    function formatStopwatchMain(ms) {
        return formatStopwatchMs(ms).slice(0, -3);
    }

    function formatStopwatchFraction(ms) {
        return formatStopwatchMs(ms).slice(-3);
    }

    function formatStopwatch(seconds) {
        return formatStopwatchMs(Number(seconds) * 1000);
    }

    function pad2(value) {
        var n = Math.max(0, Math.round(Number(value) || 0));
        return (n < 10 ? "0" : "") + n;
    }

    function positionMenu(menu, button) {
        if (!menu || !button) return;
        const gap = Math.round(Theme.spaceXS * Theme.uiScale);
        const pt = button.mapToItem(toolsTabRoot, 0, button.height + gap);
        const maxX = Math.max(0, toolsTabRoot.width - menu.width);
        let posX = Math.max(0, Math.min(pt.x, maxX));
        let posY = pt.y;
        if (posY + menu.height > toolsTabRoot.height) {
            const above = pt.y - button.height - gap * 2 - menu.height;
            posY = above >= 0 ? above : Math.max(0, toolsTabRoot.height - menu.height);
        }
        menu.x = Math.round(posX);
        menu.y = Math.round(posY);
    }

    function toggleDropdown(name) {
        const next = toolsTabRoot.openDropdown !== name;
        toolsTabRoot.openDropdown = next ? name : "";
        if (!next) return;
        if (name === "timerMin") toolsTabRoot.positionMenu(dropdownMenu, timerMinButton);
        else if (name === "timerSec") toolsTabRoot.positionMenu(dropdownMenu, timerSecButton);
        else if (name === "pomoFocus") toolsTabRoot.positionMenu(dropdownMenu, pomoFocusButton);
        else if (name === "pomoBreak") toolsTabRoot.positionMenu(dropdownMenu, pomoBreakButton);
    }

    onTimeModeChanged: openDropdown = ""
    onVisibleChanged: if (!visible) openDropdown = ""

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
                    font.pixelSize: toolsTabRoot.subtitlePx
                }

                Text {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    text: "TIME"
                    color: Theme.subtextDim
                    font.family: Theme.fontFamily
                    font.pixelSize: toolsTabRoot.captionPx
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
                        text: toolsTabRoot.notifyDrawerOpen ? "v" : ">"
                        color: notifyToggleMouse.containsMouse
                            ? Theme.accent
                            : Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: toolsTabRoot.captionPx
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
                            readonly property bool selected: toolsTabRoot.timeMode === timeModePill.modelData.mode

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
                                font.pixelSize: toolsTabRoot.captionPx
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

                RowLayout {
                    anchors.centerIn: parent
                    spacing: Math.round(2 * Theme.uiScale)

                    Text {
                        id: heroMainText
                        Layout.alignment: Qt.AlignBaseline
                        text: toolsTabRoot.timeMode === "timer"
                            ? toolsTabRoot.timerText
                            : (toolsTabRoot.timeMode === "pomodoro"
                                ? toolsTabRoot.formatTimerSeconds(toolsTabRoot.pomodoroRemaining)
                                : toolsTabRoot.formatStopwatchMain(toolsTabRoot.stopwatchElapsedMs))
                        color: toolsTabRoot.timeActiveRunning ? Theme.accent : Theme.fgSoft
                        font.family: Theme.fontFamily
                        font.pixelSize: toolsTabRoot.timeMode === "stopwatch"
                            ? Math.round(78 * Theme.uiScale)
                            : Math.round(76 * Theme.uiScale)
                        font.weight: Font.Bold
                        font.letterSpacing: Math.round(2 * Theme.uiScale)
                    }

                    Text {
                        Layout.alignment: Qt.AlignBaseline
                        visible: toolsTabRoot.timeMode === "stopwatch"
                        text: toolsTabRoot.formatStopwatchFraction(toolsTabRoot.stopwatchElapsedMs)
                        color: Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(42 * Theme.uiScale)
                        font.weight: Font.DemiBold
                    }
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
                        Layout.alignment: Qt.AlignHCenter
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
                                    font.pixelSize: toolsTabRoot.captionPx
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
                    }

                    // Custom timer duration (borderless dropdowns)
                    RowLayout {
                        visible: toolsTabRoot.timeMode === "timer" && !toolsTabRoot.timerRunning
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredHeight: Math.round(28 * Theme.uiScale)
                        spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                        Text {
                            text: "Custom"
                            color: Theme.subtextDim
                            font.family: Theme.fontFamily
                            font.pixelSize: toolsTabRoot.captionPx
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
                                ? Theme.cardBgHover
                                : Theme.cardInset
                            border.width: 0

                            Behavior on color { ColorAnimation { duration: Theme.hoverDuration } }

                            Text {
                                id: timerMinButtonLabel
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.left: parent.left
                                anchors.leftMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                                text: toolsTabRoot.customMinutes + " min ▾"
                                color: Theme.fgSoft
                                font.family: Theme.fontFamily
                                font.pixelSize: toolsTabRoot.captionPx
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
                                ? Theme.cardBgHover
                                : Theme.cardInset
                            border.width: 0

                            Behavior on color { ColorAnimation { duration: Theme.hoverDuration } }

                            Text {
                                id: timerSecButtonLabel
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.left: parent.left
                                anchors.leftMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                                text: toolsTabRoot.pad2(toolsTabRoot.customSeconds) + " sec ▾"
                                color: Theme.fgSoft
                                font.family: Theme.fontFamily
                                font.pixelSize: toolsTabRoot.captionPx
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
                        Layout.alignment: Qt.AlignHCenter
                        spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                        Text {
                            text: toolsTabRoot.pomodoroPhase === "focus" ? "FOCUS" : "BREAK"
                            color: toolsTabRoot.pomodoroPhase === "focus" ? Theme.accent : Theme.warning
                            font.family: Theme.fontFamily
                            font.pixelSize: toolsTabRoot.captionPx
                            font.weight: Font.Bold
                            font.letterSpacing: 1.1
                        }

                        Text {
                            text: "Round #" + toolsTabRoot.pomodoroRound
                            color: Theme.subtextDim
                            font.family: Theme.fontFamily
                            font.pixelSize: toolsTabRoot.captionPx
                            font.weight: Font.DemiBold
                        }
                    }

                    // Pomodoro duration dropdowns (stopped only)
                    RowLayout {
                        visible: toolsTabRoot.timeMode === "pomodoro" && !toolsTabRoot.pomodoroRunning
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredHeight: Math.round(28 * Theme.uiScale)
                        spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                        Text {
                            text: "Focus"
                            color: Theme.subtextDim
                            font.family: Theme.fontFamily
                            font.pixelSize: toolsTabRoot.captionPx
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
                                ? Theme.cardBgHover
                                : Theme.cardInset
                            border.width: 0

                            Behavior on color { ColorAnimation { duration: Theme.hoverDuration } }

                            Text {
                                id: pomoFocusButtonLabel
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.left: parent.left
                                anchors.leftMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                                text: toolsTabRoot.pomodoroFocusMinutes + "m ▾"
                                color: Theme.fgSoft
                                font.family: Theme.fontFamily
                                font.pixelSize: toolsTabRoot.captionPx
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
                            font.pixelSize: toolsTabRoot.captionPx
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
                                ? Theme.cardBgHover
                                : Theme.cardInset
                            border.width: 0

                            Behavior on color { ColorAnimation { duration: Theme.hoverDuration } }

                            Text {
                                id: pomoBreakButtonLabel
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.left: parent.left
                                anchors.leftMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                                text: toolsTabRoot.pomodoroBreakMinutes + "m ▾"
                                color: Theme.fgSoft
                                font.family: Theme.fontFamily
                                font.pixelSize: toolsTabRoot.captionPx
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
                        font.pixelSize: toolsTabRoot.captionPx
                        font.weight: Font.DemiBold
                        font.letterSpacing: 1.1
                    }

                    Text {
                        text: toolsTabRoot.pad2(toolsTabRoot.stopwatchLaps.length)
                        color: Theme.fgSoft
                        font.family: Theme.fontFamily
                        font.pixelSize: toolsTabRoot.captionPx
                        font.weight: Font.DemiBold
                    }

                    Text {
                        visible: toolsTabRoot.stopwatchLaps.length > 0
                        text: toolsTabRoot.stopwatchLaps.length > 0
                            ? toolsTabRoot.stopwatchLaps[0]
                            : ""
                        color: Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: toolsTabRoot.captionPx
                        font.weight: Font.DemiBold
                    }
                }
            }

            // Primary action row
            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredHeight: Math.round(40 * Theme.uiScale)
                spacing: Math.round(Theme.spaceMD * Theme.uiScale)

                Rectangle {
                    Layout.preferredWidth: toolsStartLabel.implicitWidth + Math.round(Theme.space2XL * Theme.uiScale)
                    Layout.preferredHeight: Math.round(36 * Theme.uiScale)
                    Layout.alignment: Qt.AlignVCenter
                    radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                    color: toolsTabRoot.timeActiveRunning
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
                        text: toolsTabRoot.timeActiveRunning ? "Pause" : "Start"
                        color: toolsTabRoot.timeActiveRunning
                            ? Theme.accent
                            : toolsTabRoot.ctaInk(Theme.accent)
                        font.family: Theme.fontFamily
                        font.pixelSize: toolsTabRoot.captionPx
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
                        font.pixelSize: toolsTabRoot.captionPx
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
                    opacity: toolsTabRoot.stopwatchElapsedMs > 0 ? 1 : 0.4
                    Layout.preferredWidth: toolsLapLabel.implicitWidth + Math.round(Theme.space2XL * Theme.uiScale)
                    Layout.preferredHeight: Math.round(36 * Theme.uiScale)
                    Layout.alignment: Qt.AlignVCenter
                    radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                    color: toolsLapMouse.containsMouse && toolsTabRoot.stopwatchElapsedMs > 0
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
                        color: toolsLapMouse.containsMouse && toolsTabRoot.stopwatchElapsedMs > 0
                            ? Theme.accent
                            : Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: toolsTabRoot.captionPx
                        font.weight: Font.DemiBold
                    }

                    MouseArea {
                        id: toolsLapMouse
                        anchors.fill: parent
                        enabled: toolsTabRoot.stopwatchElapsedMs > 0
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
                        font.pixelSize: toolsTabRoot.captionPx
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
                    visible: toolsTabRoot.timeMode === "stopwatch" && !toolsTabRoot.notifyDrawerOpen
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    spacing: Math.round(Theme.spaceXS * Theme.uiScale)
                    model: toolsTabRoot.stopwatchLaps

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
                            font.pixelSize: toolsTabRoot.captionPx
                            font.weight: Font.DemiBold
                        }
                    }
                }

                // Slim scrollbar indicator for the lap history
                Item {
                    visible: toolsTabRoot.timeMode === "stopwatch" && !toolsTabRoot.notifyDrawerOpen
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

                // Notification settings drawer (overlay; never pushes hero/actions)
                Rectangle {
                    anchors.fill: parent
                    visible: toolsTabRoot.notifyDrawerOpen
                    radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                    color: Theme.cardInset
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
                                color: Theme.subtextDim
                                font.family: Theme.fontFamily
                                font.pixelSize: toolsTabRoot.captionPx
                                font.weight: Font.DemiBold
                            }

                            Rectangle {
                                Layout.preferredWidth: Math.round(58 * Theme.uiScale)
                                Layout.preferredHeight: Math.round(26 * Theme.uiScale)
                                Layout.alignment: Qt.AlignVCenter
                                radius: Math.round(Theme.radiusPill * Theme.uiScale)
                                color: ControlCenterService.timeNotifySound
                                    ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, soundToggleMouse.containsMouse ? 0.26 : 0.16)
                                    : (soundToggleMouse.pressed
                                        ? Theme.cardBgPressed
                                        : (soundToggleMouse.containsMouse ? Theme.cardBgHover : Theme.cardInset))
                                border.width: 0

                                Behavior on color { ColorAnimation { duration: Theme.hoverDuration } }

                                Text {
                                    anchors.centerIn: parent
                                    text: ControlCenterService.timeNotifySound ? "ON" : "OFF"
                                    color: ControlCenterService.timeNotifySound ? Theme.accent : Theme.subtextDim
                                    font.family: Theme.fontFamily
                                    font.pixelSize: toolsTabRoot.captionPx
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
                                    : Theme.cardBg
                                border.width: 0
                                scale: toolsTestMouse.pressed ? 0.985 : 1.0

                                Behavior on color { ColorAnimation { duration: Theme.hoverDuration } }
                                Behavior on scale { NumberAnimation { duration: Theme.pressDuration } }

                                Text {
                                    id: toolsTestLabel
                                    anchors.centerIn: parent
                                    text: "󰕾 Test"
                                    color: toolsTestMouse.containsMouse ? Theme.accent : Theme.fgSoft
                                    font.family: Theme.fontFamily
                                    font.pixelSize: toolsTabRoot.captionPx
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
                                color: Theme.subtextDim
                                font.family: Theme.fontFamily
                                font.pixelSize: toolsTabRoot.captionPx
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
                                        ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, soundPresetMouse.containsMouse ? 0.26 : 0.16)
                                        : (soundPresetMouse.containsMouse
                                            ? Theme.cardBgHover
                                            : "transparent")
                                    border.width: 0

                                    Behavior on color { ColorAnimation { duration: Theme.hoverDuration } }

                                    Text {
                                        id: soundPresetLabel
                                        anchors.centerIn: parent
                                        text: soundPresetPill.modelData.label
                                        color: soundPresetPill.selected ? Theme.fgSoft : Theme.subtextDim
                                        font.family: Theme.fontFamily
                                        font.pixelSize: toolsTabRoot.captionPx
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
                                color: Theme.subtextDim
                                font.family: Theme.fontFamily
                                font.pixelSize: toolsTabRoot.captionPx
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
                                            ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, styleMouse.containsMouse ? 0.26 : 0.16)
                                            : (styleMouse.containsMouse
                                                ? Theme.cardBgHover
                                                : "transparent")
                                        border.width: 0

                                        Behavior on color { ColorAnimation { duration: Theme.hoverDuration } }

                                        Text {
                                            id: styleLabel
                                            anchors.centerIn: parent
                                            text: stylePill.modelData.label
                                            color: stylePill.selected ? Theme.fgSoft : Theme.subtextDim
                                            font.family: Theme.fontFamily
                                            font.pixelSize: toolsTabRoot.captionPx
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
                                color: Theme.subtextDim
                                font.family: Theme.fontFamily
                                font.pixelSize: toolsTabRoot.captionPx
                                font.weight: Font.DemiBold
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: Math.round(26 * Theme.uiScale)
                                Layout.alignment: Qt.AlignVCenter
                                radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                                color: Theme.cardInset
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
                                    font.pixelSize: toolsTabRoot.captionPx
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

    // ── Right column (~42%): Updates + Memo stack ───────────────────────
    ColumnLayout {
        Layout.preferredWidth: Math.round(400 * Theme.uiScale)
        Layout.fillHeight: true
        spacing: toolsTabRoot.cardGap

        // Top: T5 Updates card (compact horizontal rows)
        Rectangle {
            id: toolsUpdatesCard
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
                        font.pixelSize: toolsTabRoot.subtitlePx
                    }

                    Text {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        text: "UPDATES"
                        color: Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: toolsTabRoot.captionPx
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
                            font.pixelSize: toolsTabRoot.captionPx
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
                            font.pixelSize: toolsTabRoot.captionPx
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
                            font.pixelSize: toolsTabRoot.bodyPx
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
                                font.pixelSize: toolsTabRoot.captionPx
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
                            font.pixelSize: toolsTabRoot.captionPx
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
                                font.pixelSize: toolsTabRoot.captionPx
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
                            font.pixelSize: toolsTabRoot.bodyPx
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
                                font.pixelSize: toolsTabRoot.captionPx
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

        // Bottom: T7 Scratchpad Memo card
        Rectangle {
            id: toolsMemoCard
            Layout.fillWidth: true
            Layout.fillHeight: true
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
                        text: "󰠮"
                        color: Theme.accent
                        font.family: Theme.fontFamily
                        font.pixelSize: toolsTabRoot.subtitlePx
                    }

                    Text {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        text: "MEMO"
                        color: Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: toolsTabRoot.captionPx
                        font.weight: Font.DemiBold
                        font.letterSpacing: 1.2
                    }

                    Rectangle {
                        Layout.preferredWidth: copyMemoLabel.implicitWidth + Math.round(Theme.spaceSM * 2 * Theme.uiScale)
                        Layout.preferredHeight: Math.round(26 * Theme.uiScale)
                        Layout.alignment: Qt.AlignVCenter
                        radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                        color: copyMemoMouse.pressed
                            ? Theme.cardBgPressed
                            : (copyMemoMouse.containsMouse ? Theme.cardBgHover : "transparent")
                        border.width: 0
                        Behavior on color { ColorAnimation { duration: Theme.hoverDuration; easing.type: Easing.OutCubic } }

                        Text {
                            id: copyMemoLabel
                            anchors.centerIn: parent
                            text: "󰆏 Copy"
                            color: copyMemoMouse.containsMouse ? Theme.accent : Theme.subtextDim
                            font.family: Theme.fontFamily
                            font.pixelSize: toolsTabRoot.captionPx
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
                        color: clearMemoMouse.pressed
                            ? Theme.cardBgPressed
                            : (clearMemoMouse.containsMouse ? Theme.cardBgHover : "transparent")
                        border.width: 0
                        Behavior on color { ColorAnimation { duration: Theme.hoverDuration; easing.type: Easing.OutCubic } }

                        Text {
                            id: clearMemoLabel
                            anchors.centerIn: parent
                            text: "󰃢 Clear"
                            color: clearMemoMouse.containsMouse ? Theme.tempHot : Theme.subtextDim
                            font.family: Theme.fontFamily
                            font.pixelSize: toolsTabRoot.captionPx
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

                Flickable {
                    id: memoFlick

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    contentWidth: width
                    contentHeight: Math.max(height, memoArea.implicitHeight)

                    TextArea {
                        id: memoArea
                        property bool syncing: false

                        width: memoFlick.width
                        height: Math.max(memoFlick.height, implicitHeight)
                        text: ControlCenterService.memoText
                        placeholderText: "Write a quick note..."
                        placeholderTextColor: Theme.subtextDim
                        color: Theme.fgSoft
                        font.family: Theme.fontFamily
                        font.pixelSize: toolsTabRoot.bodyPx
                        wrapMode: TextEdit.Wrap
                        selectByMouse: true
                        clip: true
                        padding: Math.round(Theme.spaceMD * Theme.uiScale)
                        background: Rectangle {
                            color: Theme.cardInset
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
        x: 0
        y: 0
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
                    ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, dropdownOptionMouse.containsMouse ? 0.30 : 0.22)
                    : (dropdownOptionMouse.containsMouse ? Theme.cardBgHover : "transparent")
                border.width: 0

                Behavior on color { ColorAnimation { duration: Theme.hoverDuration } }

                Text {
                    anchors.centerIn: parent
                    text: dropdownOption.modelData.label
                    color: dropdownOption.selected ? Theme.fgSoft : Theme.subtextDim
                    font.family: Theme.fontFamily
                    font.pixelSize: toolsTabRoot.captionPx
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
