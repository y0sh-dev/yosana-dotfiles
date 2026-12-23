import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../services"

// ─────────────────────────────────────────────────────────────────────────
// CONTROL CENTER PANEL (MainMenu Island)
// Screen-centered borderless Bento hub with external tab blocks, a simple
// MAIN landing tab, focused CAPTURE / LOOK tabs, TOOLS with a countdown timer,
// a persistent status/edit bar, and inline visibility customization.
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

    function formatTimer(seconds) {
        var s = Math.max(0, Math.round(seconds));
        var mins = Math.floor(s / 60);
        var secs = s % 60;
        return (mins < 10 ? "0" : "") + mins + ":" + (secs < 10 ? "0" : "") + secs;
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
                Quickshell.execDetached(["notify-send", "Control Center", "Timer finished"]);
            }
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
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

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
        || focusModesSummary.length > 0

    readonly property int contentPadding: Math.round(18 * Theme.uiScale)
    readonly property int cardPadding: Math.round(Theme.spaceMD * Theme.uiScale)
    readonly property int tabGap: Math.round(Theme.spaceXS * Theme.uiScale)
    readonly property int tabHeight: Math.round(38 * Theme.uiScale)

    implicitWidth: Math.round(640 * Theme.uiScale)
    implicitHeight: panelGroup.height + Theme.panelSlideMargin
    color: "transparent"

    visible: isOpen || panelGroup.opacity > 0

    Item {
        id: panelGroup
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: tabStrip.height + controlRoot.tabGap + mainContainer.height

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

        // ── External Top Tab Blocks (Minecraft inventory style) ──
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
                anchors.fill: parent
                spacing: Math.round(Theme.spaceXS * Theme.uiScale)

                Repeater {
                    model: ["MAIN", "CAPTURE", "LOOK", "TOOLS"]
                    delegate: Rectangle {
                        id: tabBlock
                        required property string modelData
                        readonly property bool active: controlRoot.activeTab === tabBlock.modelData

                        Layout.fillWidth: true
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

        // ── Main Panel Body ──
        Rectangle {
            id: mainContainer
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: contentColumn.implicitHeight + controlRoot.contentPadding * 2
            radius: Math.round(Theme.radiusPanel * Theme.uiScale)
            color: Theme.panelBgSoft
            border.width: 0

            Behavior on height {
                NumberAnimation {
                    duration: controlRoot.isOpen ? Theme.panelArriveDuration : Theme.panelDepartDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: controlRoot.isOpen ? Theme.panelArriveCurve : Theme.panelDepartCurve
                }
            }

            ColumnLayout {
                id: contentColumn
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: controlRoot.contentPadding
                spacing: Math.round(Theme.spaceMD * Theme.uiScale)

                // ═════════════════════════════════════════════════════════
                // TAB: MAIN (default landing tab)
                // ═════════════════════════════════════════════════════════
                ColumnLayout {
                    visible: !controlRoot.editMode && controlRoot.activeTab === "MAIN"
                    Layout.fillWidth: true
                    spacing: Math.round(Theme.spaceMD * Theme.uiScale)

                    // Layer 1: FOCUS strip
                    Rectangle {
                        visible: controlRoot.modeItems.length > 0
                        Layout.fillWidth: true
                        Layout.preferredHeight: modeStripInner.implicitHeight + controlRoot.cardPadding * 2
                        radius: Math.round(Theme.radiusWindow * Theme.uiScale)
                        color: Qt.rgba(1, 1, 1, 0.045)
                        border.width: 0

                        ColumnLayout {
                            id: modeStripInner
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: controlRoot.cardPadding
                            spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                            Text {
                                Layout.fillWidth: true
                                text: "FOCUS"
                                color: Theme.subtextDim
                                font.family: Theme.fontFamily
                                font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                font.weight: Font.DemiBold
                                font.letterSpacing: 1.2
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                                Repeater {
                                    model: controlRoot.modeItems
                                    delegate: Rectangle {
                                        id: modeTile
                                        required property var modelData
                                        readonly property bool active: ControlCenterService.isActive(modeTile.modelData.id)

                                        Layout.fillWidth: true
                                        Layout.preferredHeight: Math.round(72 * Theme.uiScale)
                                        radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                                        color: modeTile.active
                                            ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, modeMouse.containsMouse ? 0.22 : 0.16)
                                            : (modeMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(1, 1, 1, 0.045))
                                        border.width: 0

                                        Behavior on color { ColorAnimation { duration: 120 } }

                                        ColumnLayout {
                                            anchors.fill: parent
                                            anchors.margins: Math.round(Theme.spaceSM * Theme.uiScale)
                                            spacing: Math.round(Theme.spaceXS * Theme.uiScale)

                                            RowLayout {
                                                Layout.fillWidth: true
                                                spacing: Math.round(Theme.spaceXS * Theme.uiScale)

                                                Text {
                                                    text: modeTile.modelData.icon
                                                    color: modeTile.active ? Theme.accent : (modeMouse.containsMouse ? Theme.fgSoft : Theme.subtext)
                                                    font.family: Theme.fontFamily
                                                    font.pixelSize: Math.round(Theme.fontSubtitle * Theme.uiScale)
                                                    Layout.alignment: Qt.AlignVCenter
                                                }

                                                Item { Layout.fillWidth: true }

                                                Rectangle {
                                                    visible: modeTile.active
                                                    Layout.preferredWidth: Math.round(7 * Theme.uiScale)
                                                    Layout.preferredHeight: Math.round(7 * Theme.uiScale)
                                                    Layout.alignment: Qt.AlignVCenter
                                                    radius: width / 2
                                                    color: Theme.accent
                                                    border.width: 0
                                                }
                                            }

                                            Text {
                                                Layout.fillWidth: true
                                                text: modeTile.modelData.title
                                                color: modeTile.active ? Theme.fgSoft : Theme.subtext
                                                font.family: Theme.fontFamily
                                                font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                                font.weight: Font.DemiBold
                                                elide: Text.ElideRight
                                            }

                                            Text {
                                                Layout.fillWidth: true
                                                text: ControlCenterService.subtitleFor(modeTile.modelData.id)
                                                color: modeTile.active ? Theme.subtext : Theme.subtextDim
                                                font.family: Theme.fontFamily
                                                font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                                elide: Text.ElideRight
                                            }
                                        }

                                        MouseArea {
                                            id: modeMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: ControlCenterService.trigger(modeTile.modelData.id)
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Layer 2: CAPTURE / SYSTEM 2-column Bento deck
                    RowLayout {
                        visible: controlRoot.bentoGroups.length > 0
                        Layout.fillWidth: true
                        spacing: Math.round(Theme.spaceMD * Theme.uiScale)

                        Repeater {
                            model: controlRoot.bentoGroups
                            delegate: Rectangle {
                                id: groupCard
                                required property var modelData

                                Layout.fillWidth: true
                                Layout.preferredHeight: groupInner.implicitHeight + controlRoot.cardPadding * 2
                                radius: Math.round(Theme.radiusWindow * Theme.uiScale)
                                color: Qt.rgba(1, 1, 1, 0.045)
                                border.width: 0

                                ColumnLayout {
                                    id: groupInner
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.top: parent.top
                                    anchors.margins: controlRoot.cardPadding
                                    spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                                    Text {
                                        Layout.fillWidth: true
                                        text: groupCard.modelData.title
                                        color: Theme.subtextDim
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                        font.weight: Font.DemiBold
                                        font.letterSpacing: 1.2
                                    }

                                    Repeater {
                                        model: groupCard.modelData.items
                                        delegate: Rectangle {
                                            id: actionRow
                                            required property var modelData
                                            readonly property bool recAlert: actionRow.modelData.id === "screen_record" && ControlCenterService.isRecording

                                            Layout.fillWidth: true
                                            Layout.preferredHeight: Math.round(46 * Theme.uiScale)
                                            radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                                            color: actionRow.recAlert
                                                ? Qt.rgba(Theme.urgent.r, Theme.urgent.g, Theme.urgent.b, 0.16)
                                                : (actionMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.055) : "transparent")
                                            border.width: 0

                                            Behavior on color { ColorAnimation { duration: 120 } }

                                            RowLayout {
                                                anchors.fill: parent
                                                anchors.leftMargin: Math.round(Theme.spaceSM * Theme.uiScale)
                                                anchors.rightMargin: Math.round(Theme.spaceSM * Theme.uiScale)
                                                spacing: Math.round(Theme.spaceMD * Theme.uiScale)

                                                Text {
                                                    text: actionRow.modelData.icon
                                                    color: actionRow.recAlert
                                                        ? Theme.urgent
                                                        : (actionMouse.containsMouse ? Theme.accent : Theme.subtext)
                                                    font.family: Theme.fontFamily
                                                    font.pixelSize: Math.round(Theme.fontSubtitle * Theme.uiScale)
                                                    Layout.alignment: Qt.AlignVCenter
                                                }

                                                ColumnLayout {
                                                    Layout.fillWidth: true
                                                    Layout.alignment: Qt.AlignVCenter
                                                    spacing: Math.round(2 * Theme.uiScale)

                                                    Text {
                                                        Layout.fillWidth: true
                                                        text: actionRow.modelData.title
                                                        color: actionRow.recAlert
                                                            ? Theme.urgent
                                                            : (actionMouse.containsMouse ? Theme.accent : Theme.fgSoft)
                                                        font.family: Theme.fontFamily
                                                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                                        font.weight: Font.DemiBold
                                                        elide: Text.ElideRight
                                                    }

                                                    Text {
                                                        Layout.fillWidth: true
                                                        text: ControlCenterService.subtitleFor(actionRow.modelData.id)
                                                        color: actionRow.recAlert ? Theme.urgent : Theme.subtextDim
                                                        font.family: Theme.fontFamily
                                                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                                        elide: Text.ElideRight
                                                    }
                                                }
                                            }

                                            MouseArea {
                                                id: actionMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: ControlCenterService.trigger(actionRow.modelData.id)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Layer 3: Compact inline TIMER row with expandable controls
                    Rectangle {
                        id: inlineTimerCard
                        property real targetHeight: inlineTimerInner.implicitHeight + controlRoot.cardPadding * 2
                        Layout.fillWidth: true
                        Layout.preferredHeight: targetHeight
                        clip: true
                        radius: Math.round(Theme.radiusWindow * Theme.uiScale)
                        color: Qt.rgba(1, 1, 1, 0.045)
                        border.width: 0

                        Behavior on targetHeight {
                            NumberAnimation {
                                duration: 200
                                easing.type: Easing.OutCubic
                            }
                        }

                        ColumnLayout {
                            id: inlineTimerInner
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: controlRoot.cardPadding
                            spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                                Text {
                                    text: "TIMER"
                                    color: Theme.subtextDim
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                    font.weight: Font.DemiBold
                                    font.letterSpacing: 1.2
                                    Layout.alignment: Qt.AlignVCenter
                                }

                                Text {
                                    text: controlRoot.formatTimer(controlRoot.timerRemaining)
                                    color: controlRoot.timerVisible ? Theme.accent : Theme.subtext
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                    font.weight: Font.DemiBold
                                    Layout.alignment: Qt.AlignVCenter
                                }

                                Item { Layout.fillWidth: true }

                                Rectangle {
                                    Layout.preferredWidth: Math.round(28 * Theme.uiScale)
                                    Layout.preferredHeight: Math.round(24 * Theme.uiScale)
                                    Layout.alignment: Qt.AlignVCenter
                                    radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                                    color: inlineToggleMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.055) : "transparent"
                                    border.width: 0

                                    Text {
                                        anchors.centerIn: parent
                                        text: controlRoot.timerExpanded ? "v" : ">"
                                        color: inlineToggleMouse.containsMouse ? Theme.accent : Theme.subtext
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                        font.weight: Font.Bold
                                    }

                                    MouseArea {
                                        id: inlineToggleMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: controlRoot.timerExpanded = !controlRoot.timerExpanded
                                    }
                                }
                            }

                            ColumnLayout {
                                visible: controlRoot.timerExpanded
                                Layout.fillWidth: true
                                spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                                    Repeater {
                                        model: controlRoot.timerPresets
                                        delegate: Rectangle {
                                            id: inlinePresetPill
                                            required property var modelData
                                            readonly property bool selected: controlRoot.timerPresetMinutes === inlinePresetPill.modelData

                                            Layout.preferredWidth: inlinePresetLabel.implicitWidth + Math.round(Theme.spaceMD * 2 * Theme.uiScale)
                                            Layout.preferredHeight: Math.round(28 * Theme.uiScale)
                                            radius: Math.round(Theme.radiusPill * Theme.uiScale)
                                            color: inlinePresetPill.selected
                                                ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.16)
                                                : (inlinePresetMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.055) : "transparent")
                                            border.width: 0

                                            Behavior on color { ColorAnimation { duration: 120 } }

                                            Text {
                                                id: inlinePresetLabel
                                                anchors.centerIn: parent
                                                text: inlinePresetPill.modelData + "m"
                                                color: inlinePresetPill.selected ? Theme.fgSoft : Theme.subtext
                                                font.family: Theme.fontFamily
                                                font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                                font.weight: Font.DemiBold
                                            }

                                            MouseArea {
                                                id: inlinePresetMouse
                                                anchors.fill: parent
                                                enabled: !controlRoot.timerRunning
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: controlRoot.selectTimerPreset(inlinePresetPill.modelData)
                                            }
                                        }
                                    }

                                    Item { Layout.fillWidth: true }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                                    Rectangle {
                                        Layout.preferredWidth: inlineStartLabel.implicitWidth + Math.round(Theme.spaceLG * Theme.uiScale)
                                        Layout.preferredHeight: Math.round(30 * Theme.uiScale)
                                        radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                                        color: inlineStartMouse.containsMouse
                                            ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.14)
                                            : "transparent"
                                        border.width: 0

                                        Text {
                                            id: inlineStartLabel
                                            anchors.centerIn: parent
                                            text: controlRoot.timerRunning ? "Pause" : "Start"
                                            color: controlRoot.timerRunning || inlineStartMouse.containsMouse
                                                ? Theme.accent
                                                : Theme.fgSoft
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                            font.weight: Font.DemiBold
                                        }

                                        MouseArea {
                                            id: inlineStartMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: controlRoot.toggleTimer()
                                        }
                                    }

                                    Rectangle {
                                        Layout.preferredWidth: inlineResetLabel.implicitWidth + Math.round(Theme.spaceLG * Theme.uiScale)
                                        Layout.preferredHeight: Math.round(30 * Theme.uiScale)
                                        radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                                        color: inlineResetMouse.containsMouse
                                            ? Qt.rgba(1, 1, 1, 0.055)
                                            : "transparent"
                                        border.width: 0

                                        Text {
                                            id: inlineResetLabel
                                            anchors.centerIn: parent
                                            text: "Reset"
                                            color: inlineResetMouse.containsMouse ? Theme.accent : Theme.subtext
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                            font.weight: Font.DemiBold
                                        }

                                        MouseArea {
                                            id: inlineResetMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: controlRoot.resetTimer()
                                        }
                                    }

                                    Item { Layout.fillWidth: true }
                                }
                            }
                        }
                    }
                }

                // ═════════════════════════════════════════════════════════
                // TAB: CAPTURE
                // ═════════════════════════════════════════════════════════
                ColumnLayout {
                    visible: !controlRoot.editMode && controlRoot.activeTab === "CAPTURE"
                    Layout.fillWidth: true
                    spacing: Math.round(Theme.spaceMD * Theme.uiScale)

                    GridLayout {
                        Layout.fillWidth: true
                        columns: 2
                        columnSpacing: Math.round(Theme.spaceMD * Theme.uiScale)
                        rowSpacing: Math.round(Theme.spaceMD * Theme.uiScale)

                        Repeater {
                            model: controlRoot.captureAllItems
                            delegate: Rectangle {
                                id: captureCard
                                required property var modelData
                                readonly property bool recAlert: captureCard.modelData.id === "screen_record" && ControlCenterService.isActive("screen_record")

                                Layout.fillWidth: true
                                Layout.preferredHeight: Math.round(96 * Theme.uiScale)
                                radius: Math.round(Theme.radiusWindow * Theme.uiScale)
                                color: captureCard.recAlert
                                    ? Qt.rgba(Theme.urgent.r, Theme.urgent.g, Theme.urgent.b, captureMouse.containsMouse ? 0.22 : 0.16)
                                    : (captureMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(1, 1, 1, 0.045))
                                border.width: 0

                                Behavior on color { ColorAnimation { duration: 120 } }

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: controlRoot.cardPadding
                                    spacing: Math.round(Theme.spaceXS * Theme.uiScale)

                                    Text {
                                        text: captureCard.modelData.icon
                                        color: captureCard.recAlert
                                            ? Theme.urgent
                                            : (captureMouse.containsMouse ? Theme.accent : Theme.subtext)
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Math.round(Theme.fontTitle * Theme.uiScale)
                                    }

                                    Item { Layout.fillHeight: true }

                                    Text {
                                        Layout.fillWidth: true
                                        text: captureCard.modelData.title
                                        color: captureCard.recAlert
                                            ? Theme.urgent
                                            : (captureMouse.containsMouse ? Theme.accent : Theme.fgSoft)
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Math.round(Theme.fontBody * Theme.uiScale)
                                        font.weight: Font.DemiBold
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: ControlCenterService.subtitleFor(captureCard.modelData.id)
                                        color: captureCard.recAlert ? Theme.urgent : Theme.subtextDim
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                        elide: Text.ElideRight
                                    }
                                }

                                MouseArea {
                                    id: captureMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: ControlCenterService.trigger(captureCard.modelData.id)
                                }
                            }
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        Layout.topMargin: Math.round(Theme.spaceXS * Theme.uiScale)
                        text: "More capture options soon"
                        color: Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                        horizontalAlignment: Text.AlignHCenter
                    }
                }

                // ═════════════════════════════════════════════════════════
                // TAB: LOOK
                // ═════════════════════════════════════════════════════════
                ColumnLayout {
                    visible: !controlRoot.editMode && controlRoot.activeTab === "LOOK"
                    Layout.fillWidth: true
                    spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                    Repeater {
                        model: controlRoot.lookItems
                        delegate: Rectangle {
                            id: lookCard
                            required property var modelData
                            readonly property bool active: ControlCenterService.isActive(lookCard.modelData.id)

                            Layout.fillWidth: true
                            Layout.preferredHeight: Math.round(64 * Theme.uiScale)
                            radius: Math.round(Theme.radiusWindow * Theme.uiScale)
                            color: lookCard.active
                                ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, lookMouse.containsMouse ? 0.20 : 0.15)
                                : (lookMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(1, 1, 1, 0.045))
                            border.width: 0

                            Behavior on color { ColorAnimation { duration: 120 } }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: controlRoot.cardPadding
                                anchors.rightMargin: controlRoot.cardPadding
                                spacing: Math.round(Theme.spaceMD * Theme.uiScale)

                                Text {
                                    text: lookCard.modelData.icon
                                    color: lookCard.active
                                        ? Theme.accent
                                        : (lookMouse.containsMouse ? Theme.accent : Theme.subtext)
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Math.round(Theme.fontTitle * Theme.uiScale)
                                    Layout.alignment: Qt.AlignVCenter
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    Layout.alignment: Qt.AlignVCenter
                                    spacing: Math.round(2 * Theme.uiScale)

                                    Text {
                                        Layout.fillWidth: true
                                        text: lookCard.modelData.title
                                        color: lookMouse.containsMouse ? Theme.accent : Theme.fgSoft
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Math.round(Theme.fontBody * Theme.uiScale)
                                        font.weight: Font.DemiBold
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: ControlCenterService.subtitleFor(lookCard.modelData.id)
                                        color: lookCard.active ? Theme.subtext : Theme.subtextDim
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                        elide: Text.ElideRight
                                    }
                                }

                                Rectangle {
                                    visible: lookCard.active
                                    Layout.preferredWidth: Math.round(8 * Theme.uiScale)
                                    Layout.preferredHeight: Math.round(8 * Theme.uiScale)
                                    Layout.alignment: Qt.AlignVCenter
                                    radius: width / 2
                                    color: Theme.accent
                                    border.width: 0
                                }
                            }

                            MouseArea {
                                id: lookMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: ControlCenterService.trigger(lookCard.modelData.id)
                            }
                        }
                    }
                }

                // ═════════════════════════════════════════════════════════
                // TAB: TOOLS
                // ═════════════════════════════════════════════════════════
                ColumnLayout {
                    visible: !controlRoot.editMode && controlRoot.activeTab === "TOOLS"
                    Layout.fillWidth: true
                    spacing: Math.round(Theme.spaceMD * Theme.uiScale)

                    // Countdown Timer card
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: toolsTimerInner.implicitHeight + controlRoot.cardPadding * 2
                        radius: Math.round(Theme.radiusWindow * Theme.uiScale)
                        color: Qt.rgba(1, 1, 1, 0.045)
                        border.width: 0

                        ColumnLayout {
                            id: toolsTimerInner
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: controlRoot.cardPadding
                            spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                            Text {
                                Layout.fillWidth: true
                                text: "TIMER"
                                color: Theme.subtextDim
                                font.family: Theme.fontFamily
                                font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                font.weight: Font.DemiBold
                                font.letterSpacing: 1.2
                            }

                            Text {
                                Layout.fillWidth: true
                                text: controlRoot.formatTimer(controlRoot.timerRemaining)
                                color: controlRoot.timerRunning
                                    ? Theme.accent
                                    : (controlRoot.timerVisible ? Theme.fgSoft : Theme.subtext)
                                font.family: Theme.fontFamily
                                font.pixelSize: Math.round(36 * Theme.uiScale)
                                font.weight: Font.Bold
                                font.letterSpacing: 2
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                                Repeater {
                                    model: controlRoot.timerPresets
                                    delegate: Rectangle {
                                        id: toolsPresetPill
                                        required property var modelData
                                        readonly property bool selected: controlRoot.timerPresetMinutes === toolsPresetPill.modelData

                                        Layout.preferredWidth: toolsPresetLabel.implicitWidth + Math.round(Theme.spaceMD * 2 * Theme.uiScale)
                                        Layout.preferredHeight: Math.round(28 * Theme.uiScale)
                                        radius: Math.round(Theme.radiusPill * Theme.uiScale)
                                        color: toolsPresetPill.selected
                                            ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.16)
                                            : (toolsPresetMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.055) : "transparent")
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
                                            enabled: !controlRoot.timerRunning
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: controlRoot.selectTimerPreset(toolsPresetPill.modelData)
                                        }
                                    }
                                }

                                Item { Layout.fillWidth: true }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                                Rectangle {
                                    Layout.preferredWidth: toolsStartLabel.implicitWidth + Math.round(Theme.spaceLG * Theme.uiScale)
                                    Layout.preferredHeight: Math.round(32 * Theme.uiScale)
                                    radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                                    color: toolsStartMouse.containsMouse
                                        ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.14)
                                        : "transparent"
                                    border.width: 0

                                    Text {
                                        id: toolsStartLabel
                                        anchors.centerIn: parent
                                        text: controlRoot.timerRunning ? "Pause" : "Start"
                                        color: controlRoot.timerRunning || toolsStartMouse.containsMouse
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
                                        onClicked: controlRoot.toggleTimer()
                                    }
                                }

                                Rectangle {
                                    Layout.preferredWidth: toolsResetLabel.implicitWidth + Math.round(Theme.spaceLG * Theme.uiScale)
                                    Layout.preferredHeight: Math.round(32 * Theme.uiScale)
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
                                        onClicked: controlRoot.resetTimer()
                                    }
                                }

                                Item { Layout.fillWidth: true }
                            }
                        }
                    }

                    // Compact utility rows
                    Text {
                        Layout.fillWidth: true
                        text: "UTILITIES"
                        color: Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                        font.weight: Font.DemiBold
                        font.letterSpacing: 1.2
                    }

                    Repeater {
                        model: controlRoot.utilityItems
                        delegate: Rectangle {
                            id: utilityRow
                            required property var modelData

                            Layout.fillWidth: true
                            Layout.preferredHeight: Math.round(42 * Theme.uiScale)
                            radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                            color: utilityMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.055) : "transparent"
                            border.width: 0

                            Behavior on color { ColorAnimation { duration: 120 } }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Math.round(Theme.spaceSM * Theme.uiScale)
                                anchors.rightMargin: Math.round(Theme.spaceSM * Theme.uiScale)
                                spacing: Math.round(Theme.spaceMD * Theme.uiScale)

                                Text {
                                    text: utilityRow.modelData.icon
                                    color: utilityMouse.containsMouse ? Theme.accent : Theme.subtext
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Math.round(Theme.fontSubtitle * Theme.uiScale)
                                    Layout.alignment: Qt.AlignVCenter
                                }

                                Text {
                                    Layout.fillWidth: true
                                    Layout.alignment: Qt.AlignVCenter
                                    text: utilityRow.modelData.title
                                    color: utilityMouse.containsMouse ? Theme.accent : Theme.fgSoft
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideRight
                                }

                                Text {
                                    Layout.alignment: Qt.AlignVCenter
                                    text: ControlCenterService.subtitleFor(utilityRow.modelData.id)
                                    color: Theme.subtextDim
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                    elide: Text.ElideRight
                                }
                            }

                            MouseArea {
                                id: utilityMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: ControlCenterService.trigger(utilityRow.modelData.id)
                            }
                        }
                    }
                }

                // ── Edit Mode: Borderless Bento Checklist ──
                ColumnLayout {
                    visible: controlRoot.editMode
                    Layout.fillWidth: true
                    spacing: Math.round(Theme.spaceMD * Theme.uiScale)

                    Repeater {
                        model: controlRoot.editGroups
                        delegate: Rectangle {
                            id: editCard
                            required property var modelData

                            Layout.fillWidth: true
                            Layout.preferredHeight: editCardInner.implicitHeight + controlRoot.cardPadding * 2
                            radius: Math.round(Theme.radiusWindow * Theme.uiScale)
                            color: Qt.rgba(1, 1, 1, 0.045)
                            border.width: 0

                            ColumnLayout {
                                id: editCardInner
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: controlRoot.cardPadding
                                spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                                Text {
                                    Layout.fillWidth: true
                                    text: editCard.modelData.title
                                    color: Theme.subtextDim
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                    font.weight: Font.DemiBold
                                    font.letterSpacing: 1.2
                                }

                                GridLayout {
                                    Layout.fillWidth: true
                                    columns: 2
                                    columnSpacing: Math.round(Theme.spaceSM * Theme.uiScale)
                                    rowSpacing: Math.round(Theme.spaceSM * Theme.uiScale)

                                    Repeater {
                                        model: editCard.modelData.items
                                        delegate: Rectangle {
                                            id: editRow
                                            required property var modelData
                                            readonly property bool checked: ControlCenterService.isItemEnabled(editRow.modelData.id)

                                            Layout.fillWidth: true
                                            Layout.preferredHeight: Math.round(40 * Theme.uiScale)
                                            radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                                            color: editRow.checked
                                                ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.12)
                                                : (editMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.055) : "transparent")
                                            border.width: 0

                                            Behavior on color { ColorAnimation { duration: 120 } }

                                            RowLayout {
                                                anchors.fill: parent
                                                anchors.leftMargin: Math.round(Theme.spaceSM * Theme.uiScale)
                                                anchors.rightMargin: Math.round(Theme.spaceSM * Theme.uiScale)
                                                spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                                                Rectangle {
                                                    Layout.preferredWidth: Math.round(16 * Theme.uiScale)
                                                    Layout.preferredHeight: Math.round(6 * Theme.uiScale)
                                                    Layout.alignment: Qt.AlignVCenter
                                                    radius: height / 2
                                                    color: editRow.checked ? Theme.accent : Qt.rgba(1, 1, 1, 0.14)
                                                    border.width: 0
                                                }

                                                Text {
                                                    text: editRow.modelData.icon
                                                    color: editRow.checked ? Theme.fgSoft : Theme.subtextDim
                                                    font.family: Theme.fontFamily
                                                    font.pixelSize: Math.round(Theme.fontBody * Theme.uiScale)
                                                    Layout.alignment: Qt.AlignVCenter
                                                }

                                                Text {
                                                    Layout.fillWidth: true
                                                    Layout.alignment: Qt.AlignVCenter
                                                    text: editRow.modelData.title
                                                    color: editRow.checked ? Theme.fgSoft : Theme.subtext
                                                    font.family: Theme.fontFamily
                                                    font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                                    font.weight: Font.DemiBold
                                                    elide: Text.ElideRight
                                                }
                                            }

                                            MouseArea {
                                                id: editMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: ControlCenterService.toggleItemVisibility(editRow.modelData.id)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // ── Persistent Bottom Bar (all tabs) ──
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.round(34 * Theme.uiScale)
                    radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                    color: Qt.rgba(1, 1, 1, 0.045)
                    border.width: 0

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                        anchors.rightMargin: Math.round(Theme.spaceSM * Theme.uiScale)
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
