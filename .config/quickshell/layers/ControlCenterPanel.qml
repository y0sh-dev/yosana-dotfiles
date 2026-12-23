import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../services"
import "../modules/control"

// ─────────────────────────────────────────────────────────────────────────
// CONTROL CENTER PANEL (MainMenu Island)
// Screen-centered borderless Bento hub locked to a fixed 1280x~700 deck
// (scaled by Theme.uiScale). External inventory tab blocks sit above a
// fixed-size main card; content panes clip cleanly inside the deck and
// never resize the panel across tabs, inline expand, or Edit mode.
// ─────────────────────────────────────────────────────────────────────────
PanelWindow {
    id: controlRoot

    property bool isOpen: false
    property bool editMode: false
    property string activeTab: "MAIN"
    property bool timerExpanded: false

    // Built-in countdown timer state (seconds)
    property int timerPresetMinutes: 25
    property int timerRemaining: 25 * 60
    property bool timerRunning: false
    property bool timerStarted: false
    readonly property var timerPresets: [5, 15, 25, 45]

    // Shared Pomodoro state
    property string pomodoroPhase: "focus"
    property int pomodoroRound: 1
    property int pomodoroFocusMinutes: 25
    property int pomodoroBreakMinutes: 5
    property int pomodoroRemaining: 25 * 60
    property bool pomodoroRunning: false
    readonly property bool pomodoroVisible: pomodoroRunning
        || pomodoroRemaining < pomodoroDuration(pomodoroPhase)
        || pomodoroRound > 1

    // Shared Stopwatch state
    property int stopwatchSeconds: 0
    property bool stopwatchRunning: false
    property var stopwatchLaps: []
    property int stopwatchLapCounter: 0
    readonly property bool stopwatchVisible: stopwatchRunning || stopwatchSeconds > 0

    function formatTimer(seconds) {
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

    readonly property bool timerVisible: (timerRunning || timerStarted) && timerRemaining > 0

    function selectTimerPreset(minutes) {
        if (controlRoot.timerRunning) return;
        controlRoot.timerPresetMinutes = minutes;
        controlRoot.timerRemaining = minutes * 60;
        controlRoot.timerStarted = false;
    }

    function toggleTimer() {
        if (controlRoot.timerRunning) {
            controlRoot.timerRunning = false;
            return;
        }
        if (controlRoot.timerRemaining <= 0) {
            controlRoot.timerRemaining = controlRoot.timerPresetMinutes * 60;
        }
        controlRoot.timerStarted = true;
        controlRoot.timerRunning = true;
    }

    function resetTimer() {
        controlRoot.timerRunning = false;
        controlRoot.timerStarted = false;
        controlRoot.timerRemaining = controlRoot.timerPresetMinutes * 60;
    }

    function setCustomTimerDuration(totalSeconds) {
        var sec = Math.round(Number(totalSeconds) || 0);
        sec = Math.max(1, Math.min(5999, sec));
        controlRoot.timerRunning = false;
        controlRoot.timerStarted = false;
        controlRoot.timerRemaining = sec;
        if (sec % 60 === 0) {
            controlRoot.timerPresetMinutes = sec / 60;
        }
    }

    function pomodoroDuration(phase) {
        return (phase === "focus"
            ? controlRoot.pomodoroFocusMinutes
            : controlRoot.pomodoroBreakMinutes) * 60;
    }

    function setPomodoroDurations(focusMin, breakMin) {
        var rawFocus = Number(focusMin);
        var rawBreak = Number(breakMin);
        var f = isNaN(rawFocus)
            ? controlRoot.pomodoroFocusMinutes
            : Math.max(1, Math.min(120, Math.round(rawFocus)));
        var b = isNaN(rawBreak)
            ? controlRoot.pomodoroBreakMinutes
            : Math.max(1, Math.min(60, Math.round(rawBreak)));
        controlRoot.pomodoroFocusMinutes = f;
        controlRoot.pomodoroBreakMinutes = b;
        if (!controlRoot.pomodoroRunning) {
            controlRoot.pomodoroRemaining = controlRoot.pomodoroDuration(controlRoot.pomodoroPhase);
        }
    }

    function togglePomodoro() {
        if (controlRoot.pomodoroRunning) {
            controlRoot.pomodoroRunning = false;
            return;
        }
        if (controlRoot.pomodoroRemaining <= 0) {
            controlRoot.pomodoroRemaining = controlRoot.pomodoroDuration(controlRoot.pomodoroPhase);
        }
        controlRoot.pomodoroRunning = true;
    }

    function skipPomodoro() {
        controlRoot.pomodoroRunning = false;
        if (controlRoot.pomodoroPhase === "focus") {
            controlRoot.pomodoroPhase = "break";
        } else {
            controlRoot.pomodoroPhase = "focus";
            controlRoot.pomodoroRound += 1;
        }
        controlRoot.pomodoroRemaining = controlRoot.pomodoroDuration(controlRoot.pomodoroPhase);
    }

    function resetPomodoro() {
        controlRoot.pomodoroRunning = false;
        controlRoot.pomodoroPhase = "focus";
        controlRoot.pomodoroRound = 1;
        controlRoot.pomodoroRemaining = controlRoot.pomodoroFocusMinutes * 60;
    }

    function completePomodoroPhase() {
        controlRoot.pomodoroRunning = false;
        if (controlRoot.pomodoroPhase === "focus") {
            controlRoot.pomodoroPhase = "break";
            controlRoot.pomodoroRemaining = controlRoot.pomodoroBreakMinutes * 60;
            ControlCenterService.notifyTimeEvent("Pomodoro", "Focus complete - take a break");
        } else {
            controlRoot.pomodoroPhase = "focus";
            controlRoot.pomodoroRound += 1;
            controlRoot.pomodoroRemaining = controlRoot.pomodoroFocusMinutes * 60;
            ControlCenterService.notifyTimeEvent("Pomodoro", "Break complete - back to focus");
        }
    }

    function toggleStopwatch() {
        controlRoot.stopwatchRunning = !controlRoot.stopwatchRunning;
    }

    function lapStopwatch() {
        if (controlRoot.stopwatchSeconds <= 0) return;
        controlRoot.stopwatchLapCounter += 1;
        var next = controlRoot.stopwatchLaps.slice();
        next.unshift(controlRoot.stopwatchLapCounter + "   " + controlRoot.formatStopwatch(controlRoot.stopwatchSeconds));
        if (next.length > 6) next.pop();
        controlRoot.stopwatchLaps = next;
    }

    function resetStopwatch() {
        controlRoot.stopwatchRunning = false;
        controlRoot.stopwatchSeconds = 0;
        controlRoot.stopwatchLaps = [];
        controlRoot.stopwatchLapCounter = 0;
    }

    Timer {
        id: countdownTimer
        interval: 1000
        repeat: true
        running: controlRoot.timerRunning
        onTriggered: {
            if (controlRoot.timerRemaining > 0) {
                controlRoot.timerRemaining -= 1;
            }
            if (controlRoot.timerRemaining <= 0) {
                controlRoot.timerRunning = false;
                controlRoot.timerStarted = false;
                controlRoot.timerRemaining = controlRoot.timerPresetMinutes * 60;
                ControlCenterService.notifyTimeEvent("Control Center", "Timer finished");
            }
        }
    }

    Timer {
        id: pomodoroTimer
        interval: 1000
        repeat: true
        running: controlRoot.pomodoroRunning
        onTriggered: {
            if (controlRoot.pomodoroRemaining > 0) {
                controlRoot.pomodoroRemaining -= 1;
            }
            if (controlRoot.pomodoroRemaining <= 0) {
                controlRoot.completePomodoroPhase();
            }
        }
    }

    Timer {
        id: stopwatchTimer
        interval: 1000
        repeat: true
        running: controlRoot.stopwatchRunning
        onTriggered: {
            controlRoot.stopwatchSeconds += 1;
        }
    }

    onIsOpenChanged: {
        if (isOpen) {
            activeTab = "MAIN";
            editMode = false;
            timerExpanded = false;
            ControlCenterService.syncStates();
        } else {
            editMode = false;
        }
    }

    Connections {
        target: ControlCenterService
        function onCloseRequested() {
            controlRoot.isOpen = false;
        }
    }

    WlrLayershell.namespace: "quickshell-control"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusiveZone: -1
    WlrLayershell.keyboardFocus: controlRoot.isOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    readonly property var modeOrder: ["night_light", "dnd", "caffeine", "power_profile"]
    readonly property var captureOrder: ["screenshot_region", "screenshot_full", "screen_record", "color_picker"]
    readonly property var systemOrder: ["wallpaper", "updates", "clipboard", "hypr_reload"]
    readonly property var lookOrder: ["wallpaper", "night_light", "power_profile"]
    readonly property var utilityOrder: ["clipboard", "updates", "hypr_reload"]

    function itemsByIds(ids) {
        var all = ControlCenterService.catalog;
        var out = [];
        for (var i = 0; i < ids.length; i++) {
            for (var j = 0; j < all.length; j++) {
                if (all[j].id === ids[i]) {
                    out.push(all[j]);
                    break;
                }
            }
        }
        return out;
    }

    function itemsFromIds(ids) {
        var enabled = ControlCenterService.enabledIds;
        var all = ControlCenterService.catalog;
        var out = [];
        for (var i = 0; i < ids.length; i++) {
            if (enabled.indexOf(ids[i]) === -1) continue;
            for (var j = 0; j < all.length; j++) {
                if (all[j].id === ids[i]) {
                    out.push(all[j]);
                    break;
                }
            }
        }
        return out;
    }

    readonly property var modeItems: itemsFromIds(modeOrder)
    readonly property var captureItems: itemsFromIds(captureOrder)
    readonly property var systemItems: itemsFromIds(systemOrder)
    readonly property var captureAllItems: itemsByIds(captureOrder)
    readonly property var lookItems: itemsByIds(lookOrder)
    readonly property var utilityItems: itemsByIds(utilityOrder)

    readonly property var bentoGroups: {
        var groups = [];
        if (captureItems.length > 0) groups.push({ title: "CAPTURE", items: captureItems });
        if (systemItems.length > 0) groups.push({ title: "SYSTEM", items: systemItems });
        return groups;
    }

    readonly property var editGroups: {
        var all = ControlCenterService.catalog;
        var cats = ["FOCUS", "CAPTURE", "SYSTEM"];
        var groups = [];
        for (var c = 0; c < cats.length; c++) {
            var items = [];
            for (var i = 0; i < all.length; i++) {
                if (all[i].category === cats[c]) items.push(all[i]);
            }
            if (items.length > 0) groups.push({ title: cats[c], items: items });
        }
        return groups;
    }

    readonly property string focusModesSummary: {
        var parts = [];
        if (ControlCenterService.isNightLight) parts.push("NIGHT LIGHT");
        if (ControlCenterService.isDnd) parts.push("DND");
        if (ControlCenterService.isCaffeine) parts.push("CAFFEINE");
        return parts.join(", ");
    }

    readonly property string activeModesSummary: {
        var parts = [];
        if (ControlCenterService.isNightLight) parts.push("NIGHT LIGHT");
        if (ControlCenterService.isDnd) parts.push("DND");
        if (ControlCenterService.isCaffeine) parts.push("CAFFEINE");
        if (ControlCenterService.isRecording) parts.push("REC");
        return parts.length > 0 ? parts.join(", ") : "STANDBY";
    }

    readonly property bool hasLiveStatus: ControlCenterService.isRecording
        || timerVisible
        || pomodoroVisible
        || stopwatchVisible
        || focusModesSummary.length > 0

    // Fixed deck metrics (all scale with uiScale)
    readonly property int panelWidth: Math.round(1280 * Theme.uiScale)
    readonly property int mainContainerHeight: Math.round(640 * Theme.uiScale)
    readonly property int contentPadding: Math.round(Theme.space3XL * Theme.uiScale)
    readonly property int cardPadding: Math.round(Theme.spaceXL * Theme.uiScale)
    readonly property int cardGap: Math.round(Theme.spaceXL * Theme.uiScale)
    readonly property int tabGap: Math.round(Theme.spaceMD * Theme.uiScale)
    readonly property int tabHeight: Math.round(40 * Theme.uiScale)
    readonly property int tabBlockWidth: Math.round(160 * Theme.uiScale)
    readonly property int footerHeight: Math.round(36 * Theme.uiScale)
    readonly property int timerCollapsedHeight: Math.round(56 * Theme.uiScale)
    readonly property int timerExpandedHeight: Math.round(96 * Theme.uiScale)
    readonly property int editRowHeight: Math.round(48 * Theme.uiScale)

    // Constant expression of Theme.uiScale only — never tracks content height
    implicitWidth: controlRoot.panelWidth
    implicitHeight: controlRoot.tabHeight + controlRoot.tabGap + controlRoot.mainContainerHeight + Theme.panelSlideMargin
    color: "transparent"

    visible: isOpen || panelGroup.opacity > 0

    Item {
        id: panelGroup
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: controlRoot.tabHeight + controlRoot.tabGap + controlRoot.mainContainerHeight

        opacity: controlRoot.isOpen ? 1.0 : 0.0
        transform: Translate {
            y: controlRoot.isOpen ? 0 : -Theme.panelSlideMargin
            Behavior on y {
                NumberAnimation {
                    duration: controlRoot.isOpen ? Theme.panelArriveDuration : Theme.panelDepartDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: controlRoot.isOpen ? Theme.panelArriveCurve : Theme.panelDepartCurve
                }
            }
        }
        Behavior on opacity {
            NumberAnimation {
                duration: controlRoot.isOpen ? Theme.panelFadeInDuration : Theme.panelFadeOutDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: controlRoot.isOpen ? Theme.panelFadeInCurve : Theme.panelFadeOutCurve
            }
        }

        // ── External Top Tab Blocks (compact centered inventory style) ──
        Rectangle {
            id: tabStrip
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: mainContainer.top
            anchors.bottomMargin: controlRoot.tabGap
            height: controlRoot.tabHeight
            color: "transparent"
            border.width: 0

            RowLayout {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
                height: controlRoot.tabHeight
                spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                Repeater {
                    model: ["MAIN", "CAPTURE", "LOOK", "TOOLS"]
                    delegate: Rectangle {
                        id: tabBlock
                        required property string modelData
                        readonly property bool active: controlRoot.activeTab === tabBlock.modelData

                        Layout.preferredWidth: controlRoot.tabBlockWidth
                        Layout.preferredHeight: controlRoot.tabHeight
                        radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                        color: tabBlock.active
                            ? Theme.panelBgSoft
                            : (tabMouse.containsMouse
                                ? Qt.rgba(0, 0, 0, 0.74)
                                : Qt.rgba(0, 0, 0, 0.62))
                        border.width: 0

                        Behavior on color { ColorAnimation { duration: 120 } }

                        Text {
                            anchors.centerIn: parent
                            text: tabBlock.modelData
                            color: tabBlock.active
                                ? Theme.fgSoft
                                : (tabMouse.containsMouse ? Theme.fgSoft : Theme.subtextDim)
                            font.family: Theme.fontFamily
                            font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                            font.weight: tabBlock.active ? Font.Bold : Font.DemiBold
                            font.letterSpacing: 1.1
                        }

                        Rectangle {
                            visible: tabBlock.active
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: Math.round(Theme.spaceXS * Theme.uiScale)
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: Math.round(22 * Theme.uiScale)
                            height: Math.max(2, Math.round(2 * Theme.uiScale))
                            radius: 0
                            color: Theme.accent
                            border.width: 0
                        }

                        MouseArea {
                            id: tabMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                controlRoot.editMode = false;
                                if (controlRoot.activeTab !== tabBlock.modelData) {
                                    controlRoot.activeTab = tabBlock.modelData;
                                }
                            }
                        }
                    }
                }
            }
        }

        // ── Main Panel Body (strict fixed size) ──
        Rectangle {
            id: mainContainer
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: controlRoot.mainContainerHeight
            radius: Math.round(Theme.radiusPanel * Theme.uiScale)
            color: Theme.panelBgSoft
            border.width: 0

            ColumnLayout {
                id: contentColumn
                anchors.fill: parent
                anchors.margins: controlRoot.contentPadding
                spacing: Math.round(Theme.spaceLG * Theme.uiScale)

                // Clipped middle content area: tabs never resize the deck
                Item {
                    id: contentPane
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true

                    // ═════════════════════════════════════════════════════════
                    // TAB: MAIN (default landing tab)
                    // ═════════════════════════════════════════════════════════
                    MainTab {
                        anchors.fill: parent
                        active: !controlRoot.editMode && controlRoot.activeTab === "MAIN"
                        modeItems: controlRoot.modeItems
                        bentoGroups: controlRoot.bentoGroups
                        cardPadding: controlRoot.cardPadding
                        cardGap: controlRoot.cardGap
                        timerCollapsedHeight: controlRoot.timerCollapsedHeight
                        timerExpandedHeight: controlRoot.timerExpandedHeight
                        timerExpanded: controlRoot.timerExpanded
                        timerVisible: controlRoot.timerVisible
                        timerText: controlRoot.formatTimer(controlRoot.timerRemaining)
                        timerPresetMinutes: controlRoot.timerPresetMinutes
                        timerPresets: controlRoot.timerPresets
                        timerRunning: controlRoot.timerRunning
                        onTimerExpandedToggled: controlRoot.timerExpanded = !controlRoot.timerExpanded
                        onTimerPresetSelected: function(minutes) { controlRoot.selectTimerPreset(minutes) }
                        onTimerToggled: controlRoot.toggleTimer()
                        onTimerResetRequested: controlRoot.resetTimer()
                    }

                    // ═════════════════════════════════════════════════════════
                    // TAB: CAPTURE (spacious 2x2 Bento grid)
                    // ═════════════════════════════════════════════════════════
                    CaptureTab {
                        anchors.fill: parent
                        active: !controlRoot.editMode && controlRoot.activeTab === "CAPTURE"
                        captureItems: controlRoot.captureAllItems
                        cardGap: controlRoot.cardGap
                    }

                    // ═════════════════════════════════════════════════════════
                    // TAB: LOOK (spacious 3-column Bento grid)
                    // ═════════════════════════════════════════════════════════
                    LookTab {
                        anchors.fill: parent
                        active: !controlRoot.editMode && controlRoot.activeTab === "LOOK"
                        lookItems: controlRoot.lookItems
                        cardGap: controlRoot.cardGap
                    }

                    // ═════════════════════════════════════════════════════════
                    // TAB: TOOLS (asymmetric timer hero + utility stack)
                    // ═════════════════════════════════════════════════════════
                    ToolsTab {
                        anchors.fill: parent
                        active: !controlRoot.editMode && controlRoot.activeTab === "TOOLS"
                        cardGap: controlRoot.cardGap
                        timerPresets: controlRoot.timerPresets
                        timerPresetMinutes: controlRoot.timerPresetMinutes
                        timerRunning: controlRoot.timerRunning
                        timerText: controlRoot.formatTimer(controlRoot.timerRemaining)
                        pomodoroPhase: controlRoot.pomodoroPhase
                        pomodoroRound: controlRoot.pomodoroRound
                        pomodoroFocusMinutes: controlRoot.pomodoroFocusMinutes
                        pomodoroBreakMinutes: controlRoot.pomodoroBreakMinutes
                        pomodoroRemaining: controlRoot.pomodoroRemaining
                        pomodoroRunning: controlRoot.pomodoroRunning
                        stopwatchSeconds: controlRoot.stopwatchSeconds
                        stopwatchRunning: controlRoot.stopwatchRunning
                        stopwatchLaps: controlRoot.stopwatchLaps
                        onTimerPresetSelected: function(minutes) { controlRoot.selectTimerPreset(minutes) }
                        onTimerCustomDurationSet: function(totalSeconds) { controlRoot.setCustomTimerDuration(totalSeconds) }
                        onTimerToggled: controlRoot.toggleTimer()
                        onTimerResetRequested: controlRoot.resetTimer()
                        onPomodoroToggled: controlRoot.togglePomodoro()
                        onPomodoroSkipped: controlRoot.skipPomodoro()
                        onPomodoroResetRequested: controlRoot.resetPomodoro()
                        onPomodoroDurationsSet: function(focusMin, breakMin) {
                            controlRoot.setPomodoroDurations(focusMin, breakMin)
                        }
                        onStopwatchToggled: controlRoot.toggleStopwatch()
                        onStopwatchLapRequested: controlRoot.lapStopwatch()
                        onStopwatchResetRequested: controlRoot.resetStopwatch()
                    }

                    // ── Edit Mode: 3-column grouped Bento checklist ──
                    EditView {
                        anchors.fill: parent
                        active: controlRoot.editMode
                        editGroups: controlRoot.editGroups
                        cardGap: controlRoot.cardGap
                        cardPadding: controlRoot.cardPadding
                        editRowHeight: controlRoot.editRowHeight
                    }
                }

                // ── Persistent Bottom Bar (all tabs) ──
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: controlRoot.footerHeight
                    radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                    color: Qt.rgba(1, 1, 1, 0.045)
                    border.width: 0

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Math.round(Theme.spaceLG * Theme.uiScale)
                        anchors.rightMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                        spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                        RowLayout {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                            Text {
                                visible: ControlCenterService.isRecording
                                Layout.alignment: Qt.AlignVCenter
                                text: "REC"
                                color: Theme.urgent
                                font.family: Theme.fontFamily
                                font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                font.weight: Font.Bold
                            }

                            Text {
                                visible: controlRoot.timerVisible
                                Layout.alignment: Qt.AlignVCenter
                                text: "TIMER " + controlRoot.formatTimer(controlRoot.timerRemaining)
                                color: Theme.accent
                                font.family: Theme.fontFamily
                                font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                font.weight: Font.DemiBold
                            }

                            Text {
                                visible: controlRoot.pomodoroVisible
                                Layout.alignment: Qt.AlignVCenter
                                text: "POMO " + controlRoot.pomodoroPhase.toUpperCase()
                                    + " " + controlRoot.formatTimer(controlRoot.pomodoroRemaining)
                                color: Theme.accent
                                font.family: Theme.fontFamily
                                font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                font.weight: Font.DemiBold
                            }

                            Text {
                                visible: controlRoot.stopwatchVisible
                                Layout.alignment: Qt.AlignVCenter
                                text: "SW " + controlRoot.formatStopwatch(controlRoot.stopwatchSeconds)
                                color: Theme.accent
                                font.family: Theme.fontFamily
                                font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                font.weight: Font.DemiBold
                            }

                            Text {
                                visible: controlRoot.focusModesSummary.length > 0
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignVCenter
                                text: controlRoot.focusModesSummary
                                color: Theme.fgSoft
                                font.family: Theme.fontFamily
                                font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                            }

                            Text {
                                visible: !controlRoot.hasLiveStatus
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignVCenter
                                text: "STANDBY"
                                color: Theme.subtextDim
                                font.family: Theme.fontFamily
                                font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                font.weight: Font.DemiBold
                            }
                        }

                        Rectangle {
                            Layout.preferredHeight: Math.round(28 * Theme.uiScale)
                            Layout.preferredWidth: editBtnLabel.implicitWidth + Math.round(Theme.spaceSM * 2 * Theme.uiScale)
                            Layout.alignment: Qt.AlignVCenter
                            color: "transparent"
                            radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                            border.width: 0

                            Text {
                                id: editBtnLabel
                                anchors.centerIn: parent
                                text: controlRoot.editMode ? "DONE" : "EDIT"
                                color: editBtnMouse.containsMouse
                                    ? Theme.accent
                                    : (controlRoot.editMode ? Theme.fgSoft : Theme.subtext)
                                font.family: Theme.fontFamily
                                font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                font.weight: Font.Bold
                                font.letterSpacing: 0.9
                            }

                            MouseArea {
                                id: editBtnMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: controlRoot.editMode = !controlRoot.editMode
                            }
                        }
                    }
                }
            }
        }
    }
}
