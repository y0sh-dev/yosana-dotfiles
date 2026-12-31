pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../../services"

// MAIN doorway tab: full-height, borderless Bento overview.
// Top: FOCUS quick strip. Bottom: room quick-jump cards + live memo preview.
Item {
    id: mainTabRoot

    property bool active: false
    property int cardGap: 0
    property string toolsTimeSummary: "Timer 25:00"

    signal tabRequested(string tabId)

    readonly property int gap: mainTabRoot.cardGap > 0
        ? mainTabRoot.cardGap
        : Math.round(Theme.spaceXL * Theme.uiScale)
    readonly property int pad: Math.round(18 * Theme.uiScale)
    readonly property int captionPx: Math.max(12, Math.round((Theme.fontCaption + 1) * Theme.uiScale))
    readonly property int bodyPx: Math.max(12, Math.round((Theme.fontBody + 1) * Theme.uiScale))
    readonly property int subtitlePx: Math.max(12, Math.round((Theme.fontSubtitle + 1) * Theme.uiScale))
    readonly property int focusIconPx: Math.max(12, Math.round(20 * Theme.uiScale))
    readonly property int focusTitlePx: Math.max(12, Math.round(16 * Theme.uiScale))
    readonly property int focusStatusPx: Math.max(12, Math.round(14 * Theme.uiScale))
    readonly property int jumpIconPx: Math.max(12, Math.round(20 * Theme.uiScale))
    readonly property int jumpTitlePx: Math.max(12, Math.round(19 * Theme.uiScale))
    readonly property int jumpSummaryPx: Math.max(12, Math.round(14 * Theme.uiScale))
    readonly property int jumpArrowPx: Math.max(12, Math.round(16 * Theme.uiScale))

    readonly property string captureSummary: {
        if (ControlCenterService.isRecording) {
            return "REC " + mainTabRoot.formatClock(ControlCenterService.recordElapsedSeconds);
        }
        var mode = mainTabRoot.titleCase(ControlCenterService.shotMode);
        var output = mainTabRoot.titleCase(ControlCenterService.shotOutput);
        var format = String(ControlCenterService.recordFormat || "mp4").toUpperCase();
        return mode + " · " + output + " · " + format;
    }

    readonly property string lookSummary: {
        var temp = ControlCenterService.isNightLight
            ? ((ControlCenterService.nightTemp > 0 ? ControlCenterService.nightTemp : 4000) + "K")
            : "Off";
        var gamma = Math.round(ControlCenterService.displayGamma) + "%";
        var preset = mainTabRoot.titleCase(ControlCenterService.compositorPreset);
        return temp + " · " + gamma + " · " + preset;
    }

    readonly property string toolsSummary: {
        var summary = mainTabRoot.toolsTimeSummary;
        if (ControlCenterService.updateCount > 0) {
            summary += " · pacman " + ControlCenterService.pacmanUpdateCount
                + " · AUR " + ControlCenterService.aurUpdateCount;
        }
        return summary;
    }

    readonly property string aiSummary: {
        if (AiLensService.busy || AiLensService.capturing) {
            const mode = String(AiLensService.mode || "");
            return mode.length > 0 ? "Running · " + mode : "Running…";
        }
        if (AiLensService.errorText !== "") return "Error";
        switch (AiLensService.serverStatusText) {
        case "ONLINE":
            if (AiLensService.turnCount > 0) {
                return "Online · " + AiLensService.mode + " · " + AiLensService.turnCount + " turns";
            }
            return "Online · " + AiLensService.mode;
        case "OFFLINE": return "Offline";
        case "STARTING": return "Starting…";
        case "STOPPING": return "Stopping…";
        case "CHECKING": return "Checking…";
        default: return "Standby · " + AiLensService.mode;
        }
    }

    function titleCase(value) {
        var text = String(value || "");
        if (!text) return "";
        return text.charAt(0).toUpperCase() + text.slice(1);
    }

    function formatClock(seconds) {
        var total = Math.max(0, Math.round(Number(seconds) || 0));
        var mins = Math.floor(total / 60);
        var secs = total % 60;
        return (mins < 10 ? "0" : "") + mins + ":" + (secs < 10 ? "0" : "") + secs;
    }

    function isFocusActive(id) {
        switch (id) {
        case "night_light": return ControlCenterService.isNightLight;
        case "dnd": return ControlCenterService.isDnd;
        case "caffeine": return ControlCenterService.isCaffeine;
        case "macro": return ControlCenterService.activeMacro !== "normal";
        }
        return false;
    }

    function focusStatus(id) {
        switch (id) {
        case "night_light":
            if (!ControlCenterService.isNightLight) return "Off";
            return (ControlCenterService.nightTemp > 0 ? ControlCenterService.nightTemp : 4000) + "K";
        case "dnd":
            return ControlCenterService.isDnd ? "On" : "Off";
        case "caffeine":
            return ControlCenterService.isCaffeine ? "Awake" : "Auto";
        case "macro":
            return mainTabRoot.titleCase(ControlCenterService.activeMacro);
        }
        return "";
    }

    function activateFocus(id) {
        if (id === "macro") {
            const current = ControlCenterService.activeMacro;
            const next = current === "normal" ? "focus" : (current === "focus" ? "present" : "normal");
            ControlCenterService.applyMacro(next);
        } else {
            ControlCenterService.trigger(id);
        }
    }

    visible: active

    ColumnLayout {
        anchors.fill: parent
        spacing: mainTabRoot.gap

        // ── Top Row: FOCUS quick strip ──
        ColumnLayout {
            Layout.fillWidth: true
            spacing: Math.round(Theme.spaceSM * Theme.uiScale)

            Text {
                Layout.fillWidth: true
                text: "FOCUS"
                color: Theme.subtextDim
                font.family: Theme.fontFamily
                font.pixelSize: mainTabRoot.captionPx
                font.weight: Font.DemiBold
                font.letterSpacing: 1.2
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.round(92 * Theme.uiScale)
                spacing: mainTabRoot.gap

                Repeater {
                    model: [
                        { id: "night_light", icon: "󰖔", title: "Night Light" },
                        { id: "dnd", icon: "󰂛", title: "DND" },
                        { id: "caffeine", icon: "󰅶", title: "Caffeine" },
                        { id: "macro", icon: "󰓦", title: "Macro" }
                    ]
                    delegate: Rectangle {
                        id: focusTile
                        required property var modelData
                        readonly property bool active: mainTabRoot.isFocusActive(focusTile.modelData.id)
                        readonly property string status: mainTabRoot.focusStatus(focusTile.modelData.id)

                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: Math.round(Theme.radiusWindow * Theme.uiScale)
                        color: focusTile.active
                            ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, focusMouse.containsMouse ? 0.26 : 0.16)
                            : (focusMouse.pressed
                                ? Theme.cardBgPressed
                                : (focusMouse.containsMouse ? Theme.cardBgHover : Theme.cardBg))
                        border.width: 0
                        scale: focusMouse.pressed ? 0.985 : 1.0

                        Behavior on color { ColorAnimation { duration: Theme.hoverDuration; easing.type: Easing.OutCubic } }
                        Behavior on scale { NumberAnimation { duration: Theme.hoverDuration; easing.type: Easing.OutCubic } }

                        // Orthogonal active rail
                        Rectangle {
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            anchors.topMargin: focusTile.radius
                            anchors.bottomMargin: focusTile.radius
                            anchors.leftMargin: Math.round(4 * Theme.uiScale)
                            width: Math.max(3, Math.round(3 * Theme.uiScale))
                            radius: width / 2
                            color: Theme.fgSoft
                            border.width: 0
                            opacity: focusTile.active ? 1.0 : 0.0
                            Behavior on opacity { NumberAnimation { duration: Theme.hoverDuration; easing.type: Easing.OutCubic } }
                        }

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: mainTabRoot.pad
                            spacing: Math.round(Theme.spaceXS * Theme.uiScale)

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                                Text {
                                    Layout.alignment: Qt.AlignVCenter
                                    text: focusTile.modelData.icon
                                    color: focusTile.active ? Theme.accent : (focusMouse.containsMouse ? Theme.fgSoft : Theme.subtextDim)
                                    font.family: Theme.fontFamily
                                    font.pixelSize: mainTabRoot.focusIconPx
                                }

                                Text {
                                    Layout.fillWidth: true
                                    Layout.alignment: Qt.AlignVCenter
                                    text: focusTile.modelData.title
                                    color: Theme.fgSoft
                                    font.family: Theme.fontFamily
                                    font.pixelSize: mainTabRoot.focusTitlePx
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideRight
                                }
                            }

                            Item { Layout.fillHeight: true }

                            Text {
                                Layout.fillWidth: true
                                text: focusTile.status
                                color: focusTile.active ? Theme.accent : Theme.subtextDim
                                font.family: Theme.fontFamily
                                font.pixelSize: mainTabRoot.focusStatusPx
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                            }
                        }

                        MouseArea {
                            id: focusMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: mainTabRoot.activateFocus(focusTile.modelData.id)
                        }
                    }
                }
            }
        }

        // ── Bottom Split: quick-jump room cards + live memo preview ──
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: mainTabRoot.gap

            // Left column: Room Overview / Quick Jump
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.horizontalStretchFactor: 48
                spacing: mainTabRoot.gap

                Repeater {
                    model: [
                        { tabId: "CAPTURE", icon: "󰄀", title: "Capture" },
                        { tabId: "LOOK", icon: "󰃟", title: "Look" },
                        { tabId: "TOOLS", icon: "󰒓", title: "Tools" },
                        { tabId: "AI", icon: "󰚩", title: "AI" }
                    ]
                    delegate: Rectangle {
                        id: jumpCard
                        required property var modelData
                        readonly property bool alert: (jumpCard.modelData.tabId === "CAPTURE" && ControlCenterService.isRecording)
                            || (jumpCard.modelData.tabId === "AI" && AiLensService.errorText !== "")
                        readonly property string summary: {
                            switch (jumpCard.modelData.tabId) {
                            case "CAPTURE": return mainTabRoot.captureSummary;
                            case "LOOK": return mainTabRoot.lookSummary;
                            case "TOOLS": return mainTabRoot.toolsSummary;
                            case "AI": return mainTabRoot.aiSummary;
                            }
                            return "";
                        }

                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredHeight: Math.round(96 * Theme.uiScale)
                        radius: Math.round(Theme.radiusWindow * Theme.uiScale)
                        color: jumpMouse.pressed
                            ? Theme.cardBgPressed
                            : (jumpMouse.containsMouse ? Theme.cardBgHover : Theme.cardBg)
                        border.width: 0
                        scale: jumpMouse.pressed ? 0.985 : 1.0

                        Behavior on color { ColorAnimation { duration: Theme.hoverDuration; easing.type: Easing.OutCubic } }
                        Behavior on scale { NumberAnimation { duration: Theme.hoverDuration; easing.type: Easing.OutCubic } }

                        // Orthogonal alert rail
                        Rectangle {
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            anchors.topMargin: jumpCard.radius
                            anchors.bottomMargin: jumpCard.radius
                            anchors.leftMargin: Math.round(4 * Theme.uiScale)
                            width: Math.max(3, Math.round(3 * Theme.uiScale))
                            radius: width / 2
                            color: Theme.tempHot
                            border.width: 0
                            opacity: jumpCard.alert ? 1.0 : 0.0
                            Behavior on opacity { NumberAnimation { duration: Theme.hoverDuration; easing.type: Easing.OutCubic } }
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: mainTabRoot.pad
                            spacing: Math.round(Theme.spaceMD * Theme.uiScale)

                            Text {
                                Layout.alignment: Qt.AlignVCenter
                                text: jumpCard.modelData.icon
                                color: jumpCard.alert ? Theme.tempHot : (jumpMouse.containsMouse ? Theme.accent : Theme.subtextDim)
                                font.family: Theme.fontFamily
                                font.pixelSize: mainTabRoot.jumpIconPx
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignVCenter
                                spacing: Math.round(Theme.spaceXS * Theme.uiScale)

                                Text {
                                    Layout.fillWidth: true
                                    text: jumpCard.modelData.title
                                    color: Theme.fgSoft
                                    font.family: Theme.fontFamily
                                    font.pixelSize: mainTabRoot.jumpTitlePx
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideRight
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: jumpCard.summary
                                    color: jumpCard.alert ? Theme.tempHot : Theme.subtextDim
                                    font.family: Theme.fontFamily
                                    font.pixelSize: mainTabRoot.jumpSummaryPx
                                    font.weight: jumpCard.alert ? Font.DemiBold : Font.Normal
                                    elide: Text.ElideRight
                                }
                            }

                            Text {
                                Layout.alignment: Qt.AlignVCenter
                                text: "↗"
                                color: jumpMouse.containsMouse ? Theme.accent : Theme.subtextDim
                                font.family: Theme.fontFamily
                                font.pixelSize: mainTabRoot.jumpArrowPx
                            }
                        }

                        MouseArea {
                            id: jumpMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: mainTabRoot.tabRequested(jumpCard.modelData.tabId)
                        }
                    }
                }
            }

            // Right column: Live Memo Preview (T7)
            Rectangle {
                id: memoCard
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.horizontalStretchFactor: 52
                radius: Math.round(Theme.radiusWindow * Theme.uiScale)
                color: Theme.cardBg
                border.width: 0

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: mainTabRoot.pad
                    spacing: Math.round(Theme.spaceMD * Theme.uiScale)

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                        Text {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            text: "󰠮 Memo"
                            color: Theme.fgSoft
                            font.family: Theme.fontFamily
                            font.pixelSize: mainTabRoot.subtitlePx
                            font.weight: Font.DemiBold
                            font.letterSpacing: 0.8
                        }

                        Rectangle {
                            visible: ControlCenterService.memoText.length > 0
                            Layout.preferredWidth: copyMemoLabel.implicitWidth + Math.round(12 * Theme.uiScale) * 2
                            Layout.preferredHeight: Math.round(32 * Theme.uiScale)
                            Layout.alignment: Qt.AlignVCenter
                            radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                            color: copyMemoMouse.pressed ? Theme.cardBgPressed : (copyMemoMouse.containsMouse ? Theme.cardBgHover : "transparent")
                            border.width: 0
                            Behavior on color { ColorAnimation { duration: Theme.hoverDuration; easing.type: Easing.OutCubic } }

                            Text {
                                id: copyMemoLabel
                                anchors.centerIn: parent
                                text: "󰆏 Copy"
                                color: copyMemoMouse.containsMouse ? Theme.accent : Theme.subtextDim
                                font.family: Theme.fontFamily
                                font.pixelSize: mainTabRoot.captionPx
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
                            Layout.preferredWidth: editMemoLabel.implicitWidth + Math.round(12 * Theme.uiScale) * 2
                            Layout.preferredHeight: Math.round(32 * Theme.uiScale)
                            Layout.alignment: Qt.AlignVCenter
                            radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                            color: editMemoMouse.pressed ? Theme.cardBgPressed : (editMemoMouse.containsMouse ? Theme.cardBgHover : "transparent")
                            border.width: 0
                            Behavior on color { ColorAnimation { duration: Theme.hoverDuration; easing.type: Easing.OutCubic } }

                            Text {
                                id: editMemoLabel
                                anchors.centerIn: parent
                                text: "󰏫 Edit ↗"
                                color: editMemoMouse.containsMouse ? Theme.accent : Theme.subtextDim
                                font.family: Theme.fontFamily
                                font.pixelSize: mainTabRoot.captionPx
                                font.weight: Font.DemiBold
                            }

                            MouseArea {
                                id: editMemoMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: mainTabRoot.tabRequested("TOOLS")
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                        color: Theme.cardInset
                        border.width: 0
                        clip: true

                        Flickable {
                            id: memoFlick
                            anchors.fill: parent
                            anchors.margins: Math.round(Theme.spaceMD * Theme.uiScale)
                            clip: true
                            boundsBehavior: Flickable.StopAtBounds
                            contentWidth: width
                            contentHeight: memoBody.implicitHeight

                            Text {
                                id: memoBody
                                width: memoFlick.width
                                visible: text.length > 0
                                text: ControlCenterService.memoText
                                color: Theme.fgSoft
                                font.family: Theme.fontFamily
                                font.pixelSize: mainTabRoot.bodyPx
                                wrapMode: Text.Wrap
                                lineHeight: 1.25
                            }
                        }

                        Text {
                            visible: ControlCenterService.memoText.length === 0
                            anchors.top: parent.top
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.margins: Math.round(Theme.spaceMD * Theme.uiScale)
                            text: "No memo yet. Write one in TOOLS."
                            color: Theme.subtextDim
                            font.family: Theme.fontFamily
                            font.pixelSize: mainTabRoot.bodyPx
                            wrapMode: Text.Wrap
                        }
                    }
                }
            }
        }
    }
}
