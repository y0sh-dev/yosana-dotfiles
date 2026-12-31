import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../services"
import "./tools"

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
        if (openDropdown === "timerMin") return toolsTimeCard.timerMinButton;
        if (openDropdown === "timerSec") return toolsTimeCard.timerSecButton;
        if (openDropdown === "pomoFocus") return toolsTimeCard.pomoFocusButton;
        if (openDropdown === "pomoBreak") return toolsTimeCard.pomoBreakButton;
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
        if (name === "timerMin") toolsTabRoot.positionMenu(dropdownMenu, toolsTimeCard.timerMinButton);
        else if (name === "timerSec") toolsTabRoot.positionMenu(dropdownMenu, toolsTimeCard.timerSecButton);
        else if (name === "pomoFocus") toolsTabRoot.positionMenu(dropdownMenu, toolsTimeCard.pomoFocusButton);
        else if (name === "pomoBreak") toolsTabRoot.positionMenu(dropdownMenu, toolsTimeCard.pomoBreakButton);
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


    onTimerPresetMinutesChanged: {
        if (!timerRunning) {
            customMinutes = Math.max(0, Math.min(90, timerPresetMinutes));
            customSeconds = 0;
        }
    }

    visible: active

    RowLayout {
        anchors.fill: parent
        spacing: toolsTabRoot.cardGap

        ToolsTimeCard {
            id: toolsTimeCard
            host: toolsTabRoot
        }

        // ── Right column (~42%): Updates + Memo stack ───────────────────────
        ColumnLayout {
            Layout.preferredWidth: Math.round(400 * Theme.uiScale)
            Layout.fillHeight: true
            spacing: toolsTabRoot.cardGap

            ToolsUpdatesCard {
                host: toolsTabRoot
            }

            ToolsMemoCard {
                host: toolsTabRoot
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
    ToolsDropdownOverlay {
        id: dropdownMenu
        host: toolsTabRoot
    }
}
