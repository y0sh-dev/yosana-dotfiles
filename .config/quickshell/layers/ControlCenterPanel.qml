import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../services"
import "../modules/control"

// ─────────────────────────────────────────────────────────────────────────
// CONTROL CENTER PANEL (MainMenu Island)
// Screen-centered borderless Bento hub locked to a fixed 1000x560 deck
// (scaled by Theme.uiScale). External floating tab blocks sit below a
// fixed-size main card; content panes clip cleanly inside the deck and
// never resize the panel across tabs, inline expand, or Edit mode.
// ─────────────────────────────────────────────────────────────────────────
PanelWindow {
    id: controlRoot

    property bool isOpen: false
    property bool panelShown: false
    property bool editMode: false
    property string activeTab: "MAIN"
    property string pendingOpenTab: ""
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
    property int stopwatchElapsedMs: 0
    property int stopwatchBaseMs: 0
    property double stopwatchStartedAt: 0
    readonly property int stopwatchSeconds: Math.floor(stopwatchElapsedMs / 1000)
    property bool stopwatchRunning: false
    property var stopwatchLaps: []
    property int stopwatchLapCounter: 0
    readonly property bool stopwatchVisible: stopwatchRunning || stopwatchElapsedMs > 0

    function formatTimer(seconds) {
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

    function formatStopwatch(seconds) {
        return formatStopwatchMs(Number(seconds) * 1000);
    }

    readonly property bool timerVisible: (timerRunning || timerStarted) && timerRemaining > 0

    readonly property string toolsTimeSummary: {
        var parts = [];
        if (timerVisible) parts.push("Timer " + formatTimer(timerRemaining));
        if (pomodoroVisible) parts.push("Pomo " + pomodoroPhase.toUpperCase() + " " + formatTimer(pomodoroRemaining));
        if (stopwatchVisible) parts.push("SW " + formatStopwatchMs(stopwatchElapsedMs));
        return parts.length > 0 ? parts.join(" · ") : "Timer " + formatTimer(timerRemaining);
    }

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
        if (controlRoot.stopwatchRunning) {
            controlRoot.stopwatchElapsedMs = controlRoot.stopwatchBaseMs
                + Math.max(0, Date.now() - controlRoot.stopwatchStartedAt);
            controlRoot.stopwatchBaseMs = controlRoot.stopwatchElapsedMs;
            controlRoot.stopwatchRunning = false;
            return;
        }
        controlRoot.stopwatchStartedAt = Date.now();
        controlRoot.stopwatchRunning = true;
    }

    function lapStopwatch() {
        if (controlRoot.stopwatchElapsedMs <= 0) return;
        if (controlRoot.stopwatchRunning) {
            controlRoot.stopwatchElapsedMs = controlRoot.stopwatchBaseMs
                + Math.max(0, Date.now() - controlRoot.stopwatchStartedAt);
        }
        controlRoot.stopwatchLapCounter += 1;
        var next = controlRoot.stopwatchLaps.slice();
        next.unshift(controlRoot.stopwatchLapCounter + "   " + controlRoot.formatStopwatchMs(controlRoot.stopwatchElapsedMs));
        if (next.length > 25) next.pop();
        controlRoot.stopwatchLaps = next;
    }

    function resetStopwatch() {
        controlRoot.stopwatchRunning = false;
        controlRoot.stopwatchElapsedMs = 0;
        controlRoot.stopwatchBaseMs = 0;
        controlRoot.stopwatchStartedAt = 0;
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
        interval: 33
        repeat: true
        running: controlRoot.stopwatchRunning
        onTriggered: {
            controlRoot.stopwatchElapsedMs = controlRoot.stopwatchBaseMs
                + Math.max(0, Date.now() - controlRoot.stopwatchStartedAt);
        }
    }

    property int openRequestSeq: 0

    onIsOpenChanged: {
        if (isOpen) {
            if (pendingOpenTab.length > 0) {
                activeTab = pendingOpenTab;
                pendingOpenTab = "";
            } else {
                activeTab = "MAIN";
            }
            editMode = false;
            timerExpanded = false;
            if (!panelShown) {
                popGroup.scale = 0.95;
                popGroup.opacity = 0.0;
                panelShown = true;
                openRequestSeq += 1;
                const seq = openRequestSeq;
                Qt.callLater(function() {
                    if (seq === openRequestSeq && controlRoot.isOpen) {
                        openAnim.restart();
                    }
                });
            } else {
                openRequestSeq += 1;
                closeAnim.stop();
                openAnim.restart();
            }
        } else {
            editMode = false;
            openRequestSeq += 1;
            openAnim.stop();
            if (panelShown) {
                closeAnim.restart();
            }
        }
    }

    Component.onCompleted: {
        if (controlRoot.isOpen) {
            panelShown = true;
            popGroup.scale = 1.0;
            popLift.y = 0;
            popGroup.opacity = 1.0;
        }
    }

    Connections {
        target: ControlCenterService
        function onCloseRequested() {
            controlRoot.isOpen = false;
        }
    }

    Connections {
        target: AiLensService
        function onRequestClosePanel() {
            controlRoot.isOpen = false;
            if (!controlRoot.panelShown) {
                AiLensService.notifyPanelHidden();
            }
        }
        function onRequestOpenAiTab() {
            controlRoot.pendingOpenTab = "AI";
            controlRoot.editMode = false;
            if (controlRoot.isOpen) {
                controlRoot.activeTab = "AI";
                controlRoot.pendingOpenTab = "";
            } else {
                controlRoot.isOpen = true;
            }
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
    readonly property int panelWidth: Math.round(1120 * Theme.uiScale)
    readonly property int mainContainerHeight: Math.round(640 * Theme.uiScale)
    readonly property int contentPadding: Math.round(22 * Theme.uiScale)
    readonly property int cardPadding: Math.round(18 * Theme.uiScale)
    readonly property int cardGap: Math.round(Theme.spaceXL * Theme.uiScale)
    readonly property int tabGap: Math.round(Theme.spaceSM * Theme.uiScale)
    readonly property int tabHeight: Math.round(48 * Theme.uiScale)
    readonly property int tabBlockWidth: Math.round(148 * Theme.uiScale)
    readonly property int timerCollapsedHeight: Math.round(56 * Theme.uiScale)
    readonly property int timerExpandedHeight: Math.round(96 * Theme.uiScale)
    readonly property int editRowHeight: Math.round(48 * Theme.uiScale)

    // Resting deck size plus a small margin around the deck.
    readonly property int popGroupHeight: controlRoot.tabHeight + controlRoot.tabGap + controlRoot.mainContainerHeight

    // Constant expression of Theme.uiScale only — never tracks content height
    implicitWidth: controlRoot.panelWidth + Math.round(controlRoot.panelWidth * 0.08)
    implicitHeight: controlRoot.popGroupHeight + Math.round(controlRoot.popGroupHeight * 0.08)
    color: "transparent"

    // Keep the floating deck and bottom tab strip clickable without stealing clicks in the pop padding.
    mask: Region {
        regions: [
            Region { item: controlRoot.isOpen && !openAnim.running ? mainContainer : null },
            Region { item: controlRoot.isOpen && !openAnim.running ? tabStrip : null }
        ]
    }

    visible: controlRoot.panelShown

    Item {
        id: popGroup
        anchors.centerIn: parent
        width: controlRoot.panelWidth
        height: controlRoot.popGroupHeight
        transformOrigin: Item.Center
        transform: Translate {
            id: popLift
            y: Math.round(28 * Theme.uiScale)
        }

        scale: 0.95
        opacity: 0.0

        ParallelAnimation {
            id: openAnim
            NumberAnimation {
                target: popGroup
                property: "scale"
                to: 1.0
                duration: Theme.panelArriveDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.panelArriveCurve
            }
            NumberAnimation {
                target: popLift
                property: "y"
                to: 0
                duration: Theme.panelArriveDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.panelArriveCurve
            }
            NumberAnimation {
                target: popGroup
                property: "opacity"
                to: 1.0
                duration: Theme.panelFadeInDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.panelFadeInCurve
            }
            onFinished: {
                if (controlRoot.isOpen) {
                    ControlCenterService.syncStates();
                }
            }
        }

        ParallelAnimation {
            id: closeAnim
            NumberAnimation {
                target: popGroup
                property: "scale"
                to: 0.95
                duration: Theme.panelDepartDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.panelDepartCurve
            }
            NumberAnimation {
                target: popLift
                property: "y"
                to: Math.round(28 * Theme.uiScale)
                duration: Theme.panelDepartDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.panelDepartCurve
            }
            NumberAnimation {
                target: popGroup
                property: "opacity"
                to: 0.0
                duration: Theme.panelFadeOutDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.panelFadeOutCurve
            }
            onFinished: {
                if (!controlRoot.isOpen) {
                    controlRoot.panelShown = false;
                    AiLensService.notifyPanelHidden();
                    popGroup.scale = 0.95;
                    popLift.y = Math.round(28 * Theme.uiScale);
                    popGroup.opacity = 0.0;
                }
            }
        }

        // ── External Bottom Floating Tab Blocks (compact centered inventory style) ──
        Rectangle {
            id: tabStrip
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: mainContainer.bottom
            anchors.topMargin: controlRoot.tabGap
            height: controlRoot.tabHeight
            color: "transparent"
            border.width: 0

            RowLayout {
                id: tabsRow
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
                height: controlRoot.tabHeight
                spacing: controlRoot.tabGap

                Repeater {
                    model: [
                        { id: "MAIN", icon: "󰋜", label: "MAIN" },
                        { id: "CAPTURE", icon: "󰄀", label: "CAPTURE" },
                        { id: "LOOK", icon: "󰃟", label: "LOOK" },
                        { id: "TOOLS", icon: "󰒓", label: "TOOLS" },
                        { id: "AI", icon: "󰚩", label: "AI" }
                    ]
                    delegate: Rectangle {
                        id: tabBlock
                        required property var modelData
                        readonly property bool active: controlRoot.activeTab === tabBlock.modelData.id

                        Layout.preferredWidth: controlRoot.tabBlockWidth
                        Layout.preferredHeight: controlRoot.tabHeight
                        radius: Math.round(Theme.radiusPill * Theme.uiScale)
                        color: tabBlock.active
                            ? Theme.panelBgSoft
                            : Theme.panelBg
                        border.width: 0

                        Behavior on color { ColorAnimation { duration: 120 } }

                        Text {
                            anchors.centerIn: parent
                            text: tabBlock.modelData.icon + "  " + tabBlock.modelData.label
                            color: tabBlock.active
                                ? Theme.fgSoft
                                : (tabMouse.containsMouse ? Theme.fgSoft : Theme.subtextDim)
                            font.family: Theme.fontFamily
                            font.pixelSize: Math.max(12, Math.round(Theme.fontBody * Theme.uiScale))
                            font.weight: tabBlock.active ? Font.Bold : Font.DemiBold
                            font.letterSpacing: 1.1
                        }

                        MouseArea {
                            id: tabMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                controlRoot.editMode = false;
                                if (controlRoot.activeTab !== tabBlock.modelData.id) {
                                    controlRoot.activeTab = tabBlock.modelData.id;
                                }
                            }
                        }
                    }
                }
            }

            // Sliding orthogonal underline tracking the active tab block
            Rectangle {
                id: tabIndicator
                readonly property int activeIndex: {
                    const tabs = ["MAIN", "CAPTURE", "LOOK", "TOOLS", "AI"];
                    const idx = tabs.indexOf(controlRoot.activeTab);
                    return idx < 0 ? 0 : idx;
                }
                width: Math.round(22 * Theme.uiScale)
                height: Math.max(2, Math.round(2 * Theme.uiScale))
                radius: 0
                color: Theme.accent
                border.width: 0
                x: tabsRow.x
                    + tabIndicator.activeIndex * (controlRoot.tabBlockWidth + controlRoot.tabGap)
                    + Math.round((controlRoot.tabBlockWidth - tabIndicator.width) / 2)
                anchors.bottom: parent.bottom
                anchors.bottomMargin: Math.round(Theme.spaceXS * Theme.uiScale)

                Behavior on x {
                    NumberAnimation {
                        duration: 200
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theme.railSlideCurve
                    }
                }
            }

            // Quiet live status badge (only while a live timer / recording is active)
            Text {
                anchors.left: parent.left
                anchors.leftMargin: controlRoot.contentPadding
                anchors.verticalCenter: parent.verticalCenter
                visible: ControlCenterService.isRecording || controlRoot.timerVisible
                text: ControlCenterService.isRecording
                    ? "REC"
                    : "TIMER " + controlRoot.formatTimer(controlRoot.timerRemaining)
                color: ControlCenterService.isRecording ? Theme.urgent : Theme.accent
                font.family: Theme.fontFamily
                font.pixelSize: Math.max(12, Math.round(Theme.fontCaption * Theme.uiScale))
                font.weight: Font.Bold
                font.letterSpacing: 0.9
            }

            // Compact floating EDIT / DONE pill anchored to the right of the tab row
            Rectangle {
                id: editPill
                anchors.right: parent.right
                anchors.rightMargin: controlRoot.contentPadding
                anchors.verticalCenter: parent.verticalCenter
                width: editPillLabel.implicitWidth + Math.round(Theme.spaceLG * 2 * Theme.uiScale)
                height: Math.round(32 * Theme.uiScale)
                radius: Math.round(Theme.radiusPill * Theme.uiScale)
                color: controlRoot.editMode
                    ? Theme.panelBgSoft
                    : Theme.panelBg
                border.width: 0

                Behavior on color { ColorAnimation { duration: 120 } }

                Text {
                    id: editPillLabel
                    anchors.centerIn: parent
                    text: controlRoot.editMode ? "DONE" : "EDIT"
                    color: controlRoot.editMode || editPillMouse.containsMouse
                        ? Theme.accent
                        : Theme.subtextDim
                    font.family: Theme.fontFamily
                    font.pixelSize: Math.max(12, Math.round(Theme.fontCaption * Theme.uiScale))
                    font.weight: Font.Bold
                    font.letterSpacing: 0.9
                }

                MouseArea {
                    id: editPillMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: controlRoot.editMode = !controlRoot.editMode
                }
            }
        }

        // ── Main Panel Body (strict fixed size) ──
        Rectangle {
            id: mainContainer
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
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
                        cardGap: controlRoot.cardGap
                        toolsTimeSummary: controlRoot.toolsTimeSummary
                        onTabRequested: function(tabId) {
                            const target = (tabId || "").toString().toUpperCase();
                            if (!["MAIN", "CAPTURE", "LOOK", "TOOLS", "AI"].includes(target)) return;
                            controlRoot.editMode = false;
                            controlRoot.activeTab = target;
                        }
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
                        stopwatchElapsedMs: controlRoot.stopwatchElapsedMs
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

                    // ═════════════════════════════════════════════════════════
                    // TAB: AI (local VLM region lens)
                    // ═════════════════════════════════════════════════════════
                    AiTab {
                        anchors.fill: parent
                        active: !controlRoot.editMode && controlRoot.activeTab === "AI"
                        cardGap: controlRoot.cardGap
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
            }

        }
    }
}
