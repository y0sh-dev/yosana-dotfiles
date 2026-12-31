pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../../services"

// CAPTURE tab: borderless 2x2 Bento studio (Screenshot, Record, Color, Scan).
Item {
    id: captureTabRoot

    function ctaInk(bg) {
        return Theme.relativeLuminance(bg) > 0.35 ? "#0b0e14" : "#f0f4f8";
    }

    function currentShotModeLabel() {
        for (let i = 0; i < captureTabRoot.shotModeOptions.length; ++i) {
            if (captureTabRoot.shotModeOptions[i].value === ControlCenterService.shotMode)
                return captureTabRoot.shotModeOptions[i].label;
        }
        return ControlCenterService.shotMode;
    }

    function currentShotWindowLabel() {
        if (ControlCenterService.shotWindowAddress === "")
            return "Active window";
        var list = ControlCenterService.shotWindows || [];
        for (let i = 0; i < list.length; ++i) {
            if (list[i] && list[i].address === ControlCenterService.shotWindowAddress)
                return list[i].label || "Window";
        }
        return "Active window";
    }

    function currentRecordModeLabel() {
        for (let i = 0; i < captureTabRoot.recordModeOptions.length; ++i) {
            if (captureTabRoot.recordModeOptions[i].value === ControlCenterService.recordMode)
                return captureTabRoot.recordModeOptions[i].label;
        }
        return ControlCenterService.recordMode;
    }

    function currentRecordMonitorLabel() {
        if (ControlCenterService.recordMonitor === "")
            return "Default";
        var list = ControlCenterService.recordMonitors || [];
        for (let i = 0; i < list.length; ++i) {
            if (list[i] && list[i].name === ControlCenterService.recordMonitor)
                return list[i].label || list[i].name;
        }
        return ControlCenterService.recordMonitor;
    }

    function currentRecordWindowLabel() {
        if (ControlCenterService.recordWindowAddress === "")
            return "Active window";
        var list = ControlCenterService.shotWindows || [];
        for (let i = 0; i < list.length; ++i) {
            if (list[i] && list[i].address === ControlCenterService.recordWindowAddress)
                return list[i].label || "Window";
        }
        return "Active window";
    }

    function recordDirLabel() {
        const dir = ControlCenterService.recordOutputDir || "";
        const home = ControlCenterService.homeDir || "";
        if (home !== "" && (dir === home || dir.indexOf(home + "/") === 0))
            return "~" + dir.slice(home.length);
        return dir;
    }

    function recordBasename(path) {
        const s = "" + (path || "");
        const idx = s.lastIndexOf("/");
        return idx >= 0 && idx < s.length - 1 ? s.slice(idx + 1) : s;
    }

    function closeDropdownMenus() {
        recordCard.recModeMenuOpen = false;
        recordCard.recMonitorMenuOpen = false;
        recordCard.recWindowMenuOpen = false;
        recordCard.fpsMenuOpen = false;
        recordCard.formatMenuOpen = false;
        recordCard.recDelayMenuOpen = false;
        shotCard.shotModeMenuOpen = false;
        shotCard.shotWindowMenuOpen = false;
    }

    function positionMenu(menu, button) {
        if (!menu || !button) return;
        const gap = Math.round(Theme.spaceXS * Theme.uiScale);
        const pt = button.mapToItem(captureTabRoot, 0, button.height + gap);
        const maxX = Math.max(0, captureTabRoot.width - menu.width);
        let posX = Math.max(0, Math.min(pt.x, maxX));
        let posY = pt.y;
        if (posY + menu.height > captureTabRoot.height) {
            const above = pt.y - button.height - gap * 2 - menu.height;
            posY = above >= 0 ? above : Math.max(0, captureTabRoot.height - menu.height);
        }
        menu.x = Math.round(posX);
        menu.y = Math.round(posY);
    }

    property bool active: false
    property var captureItems: []
    property int cardGap: 0

    readonly property int gap: captureTabRoot.cardGap > 0
        ? captureTabRoot.cardGap
        : Math.round(Theme.spaceXL * Theme.uiScale)
    readonly property int pad: Math.round(18 * Theme.uiScale)
    readonly property real unit: Theme.uiScale
    readonly property int controlHeight: Math.round(30 * Theme.uiScale)
    readonly property int labelWidth: Math.round((Theme.space3XL + Theme.spaceLG) * Theme.uiScale)
    readonly property int segmentPad: Math.round(Theme.spaceXS * 0.75 * Theme.uiScale)
    readonly property int segmentRadius: Math.max(0, Math.round(Theme.radiusSmall * Theme.uiScale))
    readonly property int headerHeight: Math.round(26 * Theme.uiScale)
    readonly property int captionPx: Math.max(12, Math.round((Theme.fontCaption + 1) * Theme.uiScale))
    readonly property int bodyPx: Math.max(12, Math.round((Theme.fontBody + 1) * Theme.uiScale))
    readonly property int subtitlePx: Math.max(12, Math.round((Theme.fontSubtitle + 1) * Theme.uiScale))

    readonly property var shotModeOptions: [
        { value: "region", label: "󰩭 Region" },
        { value: "window", label: "󰖯 Window" },
        { value: "full", label: "󰍹 Full" }
    ]
    readonly property var shotDelayOptions: [
        { value: 0, label: "󱎫 0s" },
        { value: 3, label: "󱎫 3s" },
        { value: 5, label: "󱎫 5s" },
        { value: 10, label: "󱎫 10s" }
    ]
    readonly property var shotOutputOptions: [
        { value: "copy", label: "󰆏 Copy" },
        { value: "edit", label: "󰏫 Edit" },
        { value: "save", label: "󰆓 Save" }
    ]
    readonly property var recordModeOptions: [
        { value: "region", label: "Region" },
        { value: "monitor", label: "Monitor" },
        { value: "window", label: "Window" }
    ]
    readonly property var recordAudioOptions: [
        { value: "off", label: "󰖁 Off" },
        { value: "system", label: "󰕾 System" },
        { value: "mic", label: "󰍬 Mic" }
    ]
    readonly property var recordFpsOptions: [
        { value: 24, label: "24 fps" },
        { value: 30, label: "30 fps" },
        { value: 60, label: "60 fps" }
    ]
    readonly property var recordFormatOptions: [
        { value: "mp4", label: "MP4" },
        { value: "webm", label: "WEBM" },
        { value: "gif", label: "GIF" }
    ]
    readonly property var recordDelayOptions: [
        { value: 0, label: "0s" },
        { value: 3, label: "3s" },
        { value: 5, label: "5s" }
    ]
    visible: active

    GridLayout {
        anchors.fill: parent
        columns: 2
        columnSpacing: captureTabRoot.gap
        rowSpacing: captureTabRoot.gap

        // ── Top-Left: C1 Screenshot ──
        Rectangle {
            id: shotCard
            property bool shotModeMenuOpen: false
            property bool shotWindowMenuOpen: false

            z: shotCard.shotModeMenuOpen || shotCard.shotWindowMenuOpen ? 5 : 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: Math.round(Theme.radiusWindow * Theme.uiScale)
            color: Theme.cardBg
            border.width: 0

            ColumnLayout {
                anchors.fill: parent
                anchors.leftMargin: captureTabRoot.pad
                anchors.rightMargin: captureTabRoot.pad
                anchors.topMargin: Math.max(0, captureTabRoot.pad - Math.round(5 * Theme.uiScale))
                anchors.bottomMargin: captureTabRoot.pad
                spacing: Math.round(Theme.spaceSM * captureTabRoot.unit)

                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: captureTabRoot.headerHeight
                    spacing: Math.round(Theme.spaceSM * captureTabRoot.unit)

                    Text {
                        Layout.alignment: Qt.AlignVCenter
                        text: "󰄀"
                        color: Theme.accent
                        font.family: Theme.fontFamily
                        font.pixelSize: captureTabRoot.subtitlePx
                    }

                    Text {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        text: "SCREENSHOT"
                        color: Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: captureTabRoot.captionPx
                        font.weight: Font.DemiBold
                        font.letterSpacing: 1.2
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(Theme.spaceSM * captureTabRoot.unit)

                    Text {
                        Layout.preferredWidth: captureTabRoot.labelWidth
                        Layout.alignment: Qt.AlignVCenter
                        text: "MODE"
                        color: Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: captureTabRoot.captionPx
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0.8
                    }

                    Rectangle {
                        id: shotModeButton
                        Layout.preferredWidth: Math.round(148 * Theme.uiScale)
                        Layout.preferredHeight: captureTabRoot.controlHeight
                        radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                        color: shotModeButtonMouse.containsMouse || shotCard.shotModeMenuOpen
                            ? Theme.cardBgHover
                            : Theme.cardInset
                        border.width: 0

                        Behavior on color { ColorAnimation { duration: 120 } }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                            anchors.rightMargin: Math.round(Theme.spaceSM * Theme.uiScale)
                            spacing: Math.round(Theme.spaceXS * Theme.uiScale)

                            Text {
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignVCenter
                                text: captureTabRoot.currentShotModeLabel()
                                color: Theme.fgSoft
                                font.family: Theme.fontFamily
                                font.pixelSize: captureTabRoot.captionPx
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                            }

                            Text {
                                Layout.alignment: Qt.AlignVCenter
                                text: "󰅀"
                                font.family: Theme.fontFamily
                                font.pixelSize: Math.max(14, Math.round(16 * Theme.uiScale))
                                color: (shotModeButtonMouse.containsMouse || shotCard.shotModeMenuOpen) ? Theme.fgSoft : Theme.subtextDim
                                rotation: shotCard.shotModeMenuOpen ? 180 : 0
                                Behavior on rotation { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                                Behavior on color { ColorAnimation { duration: 120 } }
                            }
                        }

                        MouseArea {
                            id: shotModeButtonMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                const next = !shotCard.shotModeMenuOpen;
                                captureTabRoot.closeDropdownMenus();
                                shotCard.shotModeMenuOpen = next;
                                if (next) captureTabRoot.positionMenu(shotModeMenu, shotModeButton);
                            }
                        }
                    }

                    Text {
                        visible: ControlCenterService.shotMode === "window"
                        Layout.alignment: Qt.AlignVCenter
                        Layout.leftMargin: Math.round(Theme.spaceSM * captureTabRoot.unit)
                        text: "WIN"
                        color: Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: captureTabRoot.captionPx
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0.8
                    }

                    Rectangle {
                        id: shotWindowButton
                        visible: ControlCenterService.shotMode === "window"
                        Layout.fillWidth: true
                        Layout.preferredHeight: captureTabRoot.controlHeight
                        radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                        color: shotWindowButtonMouse.containsMouse || shotCard.shotWindowMenuOpen
                            ? Theme.cardBgHover
                            : Theme.cardInset
                        border.width: 0

                        Behavior on color { ColorAnimation { duration: 120 } }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                            anchors.rightMargin: Math.round(Theme.spaceSM * Theme.uiScale)
                            spacing: Math.round(Theme.spaceXS * Theme.uiScale)

                            Text {
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignVCenter
                                text: captureTabRoot.currentShotWindowLabel()
                                color: Theme.fgSoft
                                font.family: Theme.fontFamily
                                font.pixelSize: captureTabRoot.captionPx
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                            }

                            Text {
                                Layout.alignment: Qt.AlignVCenter
                                text: "󰅀"
                                font.family: Theme.fontFamily
                                font.pixelSize: Math.max(14, Math.round(16 * Theme.uiScale))
                                color: (shotWindowButtonMouse.containsMouse || shotCard.shotWindowMenuOpen) ? Theme.fgSoft : Theme.subtextDim
                                rotation: shotCard.shotWindowMenuOpen ? 180 : 0
                                Behavior on rotation { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                                Behavior on color { ColorAnimation { duration: 120 } }
                            }
                        }

                        MouseArea {
                            id: shotWindowButtonMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                const next = !shotCard.shotWindowMenuOpen;
                                captureTabRoot.closeDropdownMenus();
                                shotCard.shotWindowMenuOpen = next;
                                if (next) {
                                    captureTabRoot.positionMenu(shotWindowMenu, shotWindowButton);
                                    ControlCenterService.refreshShotWindows();
                                }
                            }
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(Theme.spaceSM * captureTabRoot.unit)

                    Text {
                        Layout.preferredWidth: captureTabRoot.labelWidth
                        Layout.alignment: Qt.AlignVCenter
                        text: "DELAY"
                        color: Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: captureTabRoot.captionPx
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0.8
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: captureTabRoot.controlHeight
                        radius: Math.round(Theme.radiusPill * Theme.uiScale)
                        color: Theme.cardInset
                        border.width: 0

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: captureTabRoot.segmentPad
                            spacing: 0

                            Repeater {
                                model: captureTabRoot.shotDelayOptions
                                delegate: Rectangle {
                                    id: shotDelaySeg
                                    required property var modelData
                                    readonly property bool selected: ControlCenterService.shotDelay === shotDelaySeg.modelData.value

                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    Layout.minimumWidth: 0
                                    radius: captureTabRoot.segmentRadius
                                    color: shotDelaySeg.selected
                                        ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, shotDelayMouse.containsMouse ? 0.30 : 0.22)
                                        : (shotDelayMouse.containsMouse ? Theme.cardBgHover : "transparent")
                                    border.width: 0

                                    Behavior on color { ColorAnimation { duration: 120 } }

                                    Text {
                                        anchors.centerIn: parent
                                        text: shotDelaySeg.modelData.label
                                        color: shotDelaySeg.selected ? Theme.fgSoft : Theme.subtextDim
                                        font.family: Theme.fontFamily
                                        font.pixelSize: captureTabRoot.captionPx
                                        font.weight: Font.DemiBold
                                        elide: Text.ElideRight
                                    }

                                    MouseArea {
                                        id: shotDelayMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: ControlCenterService.shotDelay = shotDelaySeg.modelData.value
                                    }
                                }
                            }
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(Theme.spaceSM * captureTabRoot.unit)

                    Text {
                        Layout.preferredWidth: captureTabRoot.labelWidth
                        Layout.alignment: Qt.AlignVCenter
                        text: "OUTPUT"
                        color: Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: captureTabRoot.captionPx
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0.8
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: captureTabRoot.controlHeight
                        radius: Math.round(Theme.radiusPill * Theme.uiScale)
                        color: Theme.cardInset
                        border.width: 0

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: captureTabRoot.segmentPad
                            spacing: 0

                            Repeater {
                                model: captureTabRoot.shotOutputOptions
                                delegate: Rectangle {
                                    id: shotOutputSeg
                                    required property var modelData
                                    readonly property bool selected: ControlCenterService.shotOutput === shotOutputSeg.modelData.value

                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    Layout.minimumWidth: 0
                                    radius: captureTabRoot.segmentRadius
                                    color: shotOutputSeg.selected
                                        ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, shotOutputMouse.containsMouse ? 0.30 : 0.22)
                                        : (shotOutputMouse.containsMouse ? Theme.cardBgHover : "transparent")
                                    border.width: 0

                                    Behavior on color { ColorAnimation { duration: 120 } }

                                    Text {
                                        anchors.centerIn: parent
                                        text: shotOutputSeg.modelData.label
                                        color: shotOutputSeg.selected ? Theme.fgSoft : Theme.subtextDim
                                        font.family: Theme.fontFamily
                                        font.pixelSize: captureTabRoot.captionPx
                                        font.weight: Font.DemiBold
                                        elide: Text.ElideRight
                                    }

                                    MouseArea {
                                        id: shotOutputMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: ControlCenterService.shotOutput = shotOutputSeg.modelData.value
                                    }
                                }
                            }
                        }
                    }
                }

                Item { Layout.fillHeight: true }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.round(Theme.space3XL * Theme.uiScale)
                    radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                    color: shotCaptureMouse.containsMouse
                        ? Qt.lighter(Theme.accent, 1.12)
                        : Theme.accent
                    border.width: 0
                    scale: shotCaptureMouse.pressed ? 0.985 : 1.0

                    Behavior on color { ColorAnimation { duration: 120 } }
                    Behavior on scale { NumberAnimation { duration: 80 } }

                    Text {
                        anchors.centerIn: parent
                        text: "󰄀 Capture"
                        color: captureTabRoot.ctaInk(Theme.accent)
                        font.family: Theme.fontFamily
                        font.pixelSize: captureTabRoot.captionPx
                        font.weight: Font.DemiBold
                    }

                    MouseArea {
                        id: shotCaptureMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ControlCenterService.runScreenshot()
                    }
                }
            }
        }

        // ── Top-Right: C2-4 Record ──
        Rectangle {
            id: recordCard
            property bool recModeMenuOpen: false
            property bool recMonitorMenuOpen: false
            property bool recWindowMenuOpen: false
            property bool fpsMenuOpen: false
            property bool formatMenuOpen: false
            property bool recDelayMenuOpen: false
            property bool lastCopied: false
            readonly property int rowHeight: Math.round(28 * Theme.uiScale)
            readonly property bool anyMenuOpen: recModeMenuOpen || recMonitorMenuOpen
                || recWindowMenuOpen || fpsMenuOpen || formatMenuOpen || recDelayMenuOpen

            z: recordCard.anyMenuOpen ? 5 : 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: Math.round(Theme.radiusWindow * Theme.uiScale)
            color: Theme.cardBg
            border.width: 0

            Timer {
                id: recCopiedTimer
                interval: 1200
                onTriggered: recordCard.lastCopied = false
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.leftMargin: captureTabRoot.pad
                anchors.rightMargin: captureTabRoot.pad
                anchors.topMargin: Math.max(0, captureTabRoot.pad - Math.round(5 * Theme.uiScale))
                anchors.bottomMargin: captureTabRoot.pad
                spacing: Math.round(6 * captureTabRoot.unit)

                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: captureTabRoot.headerHeight
                    spacing: Math.round(Theme.spaceSM * captureTabRoot.unit)

                    Text {
                        Layout.alignment: Qt.AlignVCenter
                        text: "󰑊"
                        color: Theme.accent
                        font.family: Theme.fontFamily
                        font.pixelSize: captureTabRoot.subtitlePx
                    }

                    Text {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        text: "RECORD"
                        color: Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: captureTabRoot.captionPx
                        font.weight: Font.DemiBold
                        font.letterSpacing: 1.2
                    }

                    Rectangle {
                        visible: ControlCenterService.isRecording
                        Layout.preferredWidth: recBadgeText.implicitWidth + Math.round(Theme.spaceMD * 2 * Theme.uiScale)
                        Layout.preferredHeight: Math.round(Theme.spaceXL * Theme.uiScale)
                        Layout.alignment: Qt.AlignVCenter
                        radius: Math.round(Theme.radiusPill * Theme.uiScale)
                        color: Qt.rgba(Theme.urgent.r, Theme.urgent.g, Theme.urgent.b, 0.16)
                        border.width: 0

                        Text {
                            id: recBadgeText
                            anchors.centerIn: parent
                            text: "REC " + ControlCenterService.formatDuration(ControlCenterService.recordElapsedSeconds)
                            color: Theme.urgent
                            font.family: Theme.fontFamily
                            font.pixelSize: captureTabRoot.captionPx
                            font.weight: Font.Bold
                        }
                    }
                }

                // MODE row
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(Theme.spaceSM * captureTabRoot.unit)
                    enabled: !ControlCenterService.isRecording
                    opacity: enabled ? 1.0 : 0.45

                    Text {
                        Layout.preferredWidth: captureTabRoot.labelWidth
                        Layout.alignment: Qt.AlignVCenter
                        text: "MODE"
                        color: Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: captureTabRoot.captionPx
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0.8
                    }

                    Rectangle {
                        id: recModeButton
                        Layout.preferredWidth: Math.round(148 * Theme.uiScale)
                        Layout.preferredHeight: recordCard.rowHeight
                        radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                        color: recModeButtonMouse.containsMouse || recordCard.recModeMenuOpen
                            ? Theme.cardBgHover
                            : Theme.cardInset
                        border.width: 0

                        Behavior on color { ColorAnimation { duration: 120 } }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                            anchors.rightMargin: Math.round(Theme.spaceSM * Theme.uiScale)
                            spacing: Math.round(Theme.spaceXS * Theme.uiScale)

                            Text {
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignVCenter
                                text: captureTabRoot.currentRecordModeLabel()
                                color: Theme.fgSoft
                                font.family: Theme.fontFamily
                                font.pixelSize: captureTabRoot.captionPx
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                            }

                            Text {
                                Layout.alignment: Qt.AlignVCenter
                                text: "󰅀"
                                font.family: Theme.fontFamily
                                font.pixelSize: Math.max(14, Math.round(16 * Theme.uiScale))
                                color: (recModeButtonMouse.containsMouse || recordCard.recModeMenuOpen) ? Theme.fgSoft : Theme.subtextDim
                                rotation: recordCard.recModeMenuOpen ? 180 : 0
                                Behavior on rotation { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                                Behavior on color { ColorAnimation { duration: 120 } }
                            }
                        }

                        MouseArea {
                            id: recModeButtonMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                const next = !recordCard.recModeMenuOpen;
                                captureTabRoot.closeDropdownMenus();
                                recordCard.recModeMenuOpen = next;
                                if (next) {
                                    captureTabRoot.positionMenu(recModeMenu, recModeButton);
                                    if (ControlCenterService.recordMode === "monitor"
                                        || ControlCenterService.recordMode === "window")
                                        ControlCenterService.refreshShotWindows();
                                }
                            }
                        }
                    }

                    Text {
                        visible: ControlCenterService.recordMode === "monitor"
                        Layout.alignment: Qt.AlignVCenter
                        Layout.leftMargin: Math.round(Theme.spaceSM * captureTabRoot.unit)
                        text: "MON"
                        color: Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: captureTabRoot.captionPx
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0.8
                    }

                    Rectangle {
                        id: recMonitorButton
                        visible: ControlCenterService.recordMode === "monitor"
                        Layout.fillWidth: true
                        Layout.preferredHeight: recordCard.rowHeight
                        radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                        color: recMonitorButtonMouse.containsMouse || recordCard.recMonitorMenuOpen
                            ? Theme.cardBgHover
                            : Theme.cardInset
                        border.width: 0

                        Behavior on color { ColorAnimation { duration: 120 } }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                            anchors.rightMargin: Math.round(Theme.spaceSM * Theme.uiScale)
                            spacing: Math.round(Theme.spaceXS * Theme.uiScale)

                            Text {
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignVCenter
                                text: captureTabRoot.currentRecordMonitorLabel()
                                color: Theme.fgSoft
                                font.family: Theme.fontFamily
                                font.pixelSize: captureTabRoot.captionPx
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                            }

                            Text {
                                Layout.alignment: Qt.AlignVCenter
                                text: "󰅀"
                                font.family: Theme.fontFamily
                                font.pixelSize: Math.max(14, Math.round(16 * Theme.uiScale))
                                color: (recMonitorButtonMouse.containsMouse || recordCard.recMonitorMenuOpen) ? Theme.fgSoft : Theme.subtextDim
                                rotation: recordCard.recMonitorMenuOpen ? 180 : 0
                                Behavior on rotation { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                                Behavior on color { ColorAnimation { duration: 120 } }
                            }
                        }

                        MouseArea {
                            id: recMonitorButtonMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                const next = !recordCard.recMonitorMenuOpen;
                                captureTabRoot.closeDropdownMenus();
                                recordCard.recMonitorMenuOpen = next;
                                if (next) {
                                    captureTabRoot.positionMenu(recMonitorMenu, recMonitorButton);
                                    ControlCenterService.refreshShotWindows();
                                }
                            }
                        }
                    }

                    Text {
                        visible: ControlCenterService.recordMode === "window"
                        Layout.alignment: Qt.AlignVCenter
                        Layout.leftMargin: Math.round(Theme.spaceSM * captureTabRoot.unit)
                        text: "WIN"
                        color: Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: captureTabRoot.captionPx
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0.8
                    }

                    Rectangle {
                        id: recWindowButton
                        visible: ControlCenterService.recordMode === "window"
                        Layout.fillWidth: true
                        Layout.preferredHeight: recordCard.rowHeight
                        radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                        color: recWindowButtonMouse.containsMouse || recordCard.recWindowMenuOpen
                            ? Theme.cardBgHover
                            : Theme.cardInset
                        border.width: 0

                        Behavior on color { ColorAnimation { duration: 120 } }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                            anchors.rightMargin: Math.round(Theme.spaceSM * Theme.uiScale)
                            spacing: Math.round(Theme.spaceXS * Theme.uiScale)

                            Text {
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignVCenter
                                text: captureTabRoot.currentRecordWindowLabel()
                                color: Theme.fgSoft
                                font.family: Theme.fontFamily
                                font.pixelSize: captureTabRoot.captionPx
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                            }

                            Text {
                                Layout.alignment: Qt.AlignVCenter
                                text: "󰅀"
                                font.family: Theme.fontFamily
                                font.pixelSize: Math.max(14, Math.round(16 * Theme.uiScale))
                                color: (recWindowButtonMouse.containsMouse || recordCard.recWindowMenuOpen) ? Theme.fgSoft : Theme.subtextDim
                                rotation: recordCard.recWindowMenuOpen ? 180 : 0
                                Behavior on rotation { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                                Behavior on color { ColorAnimation { duration: 120 } }
                            }
                        }

                        MouseArea {
                            id: recWindowButtonMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                const next = !recordCard.recWindowMenuOpen;
                                captureTabRoot.closeDropdownMenus();
                                recordCard.recWindowMenuOpen = next;
                                if (next) {
                                    captureTabRoot.positionMenu(recWindowMenu, recWindowButton);
                                    ControlCenterService.refreshShotWindows();
                                }
                            }
                        }
                    }
                }

                // AUDIO row
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(Theme.spaceSM * captureTabRoot.unit)
                    enabled: !ControlCenterService.isRecording
                    opacity: enabled ? 1.0 : 0.45

                    Text {
                        Layout.preferredWidth: captureTabRoot.labelWidth
                        Layout.alignment: Qt.AlignVCenter
                        text: "AUDIO"
                        color: Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: captureTabRoot.captionPx
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0.8
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: recordCard.rowHeight
                        radius: Math.round(Theme.radiusPill * Theme.uiScale)
                        color: Theme.cardInset
                        border.width: 0

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: captureTabRoot.segmentPad
                            spacing: 0

                            Repeater {
                                model: captureTabRoot.recordAudioOptions
                                delegate: Rectangle {
                                    id: recAudioSeg
                                    required property var modelData
                                    readonly property bool selected: ControlCenterService.recordAudio === recAudioSeg.modelData.value

                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    Layout.minimumWidth: 0
                                    radius: captureTabRoot.segmentRadius
                                    color: recAudioSeg.selected
                                        ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, recAudioMouse.containsMouse ? 0.30 : 0.22)
                                        : (recAudioMouse.containsMouse ? Theme.cardBgHover : "transparent")
                                    border.width: 0

                                    Behavior on color { ColorAnimation { duration: 120 } }

                                    Text {
                                        anchors.centerIn: parent
                                        text: recAudioSeg.modelData.label
                                        color: recAudioSeg.selected ? Theme.fgSoft : Theme.subtextDim
                                        font.family: Theme.fontFamily
                                        font.pixelSize: captureTabRoot.captionPx
                                        font.weight: Font.DemiBold
                                        elide: Text.ElideRight
                                    }

                                    MouseArea {
                                        id: recAudioMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: ControlCenterService.recordAudio = recAudioSeg.modelData.value
                                    }
                                }
                            }
                        }
                    }
                }

                // OPT row: FPS / FMT / DLY
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(Theme.spaceSM * captureTabRoot.unit)
                    enabled: !ControlCenterService.isRecording
                    opacity: enabled ? 1.0 : 0.45

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Math.round(Theme.spaceXS * captureTabRoot.unit)

                        Text {
                            Layout.alignment: Qt.AlignVCenter
                            text: "FPS"
                            color: Theme.subtextDim
                            font.family: Theme.fontFamily
                            font.pixelSize: captureTabRoot.captionPx
                            font.weight: Font.DemiBold
                            font.letterSpacing: 0.8
                        }

                        Rectangle {
                            id: fpsButton
                            Layout.fillWidth: true
                            Layout.preferredHeight: recordCard.rowHeight
                            radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                            color: fpsButtonMouse.containsMouse || recordCard.fpsMenuOpen
                                ? Theme.cardBgHover
                                : Theme.cardInset
                            border.width: 0

                            Behavior on color { ColorAnimation { duration: 120 } }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                                anchors.rightMargin: Math.round(Theme.spaceSM * Theme.uiScale)
                                spacing: Math.round(Theme.spaceXS * Theme.uiScale)

                                Text {
                                    Layout.fillWidth: true
                                    Layout.alignment: Qt.AlignVCenter
                                    text: Number(ControlCenterService.recordFps) + " fps"
                                    color: Theme.fgSoft
                                    font.family: Theme.fontFamily
                                    font.pixelSize: captureTabRoot.captionPx
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideRight
                                }

                                Text {
                                    Layout.alignment: Qt.AlignVCenter
                                    text: "󰅀"
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Math.max(14, Math.round(16 * Theme.uiScale))
                                    color: (fpsButtonMouse.containsMouse || recordCard.fpsMenuOpen) ? Theme.fgSoft : Theme.subtextDim
                                    rotation: recordCard.fpsMenuOpen ? 180 : 0
                                    Behavior on rotation { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                                    Behavior on color { ColorAnimation { duration: 120 } }
                                }
                            }

                            MouseArea {
                                id: fpsButtonMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    const next = !recordCard.fpsMenuOpen;
                                    captureTabRoot.closeDropdownMenus();
                                    recordCard.fpsMenuOpen = next;
                                    if (next) captureTabRoot.positionMenu(fpsMenu, fpsButton);
                                }
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Math.round(Theme.spaceXS * captureTabRoot.unit)

                        Text {
                            Layout.alignment: Qt.AlignVCenter
                            text: "FMT"
                            color: Theme.subtextDim
                            font.family: Theme.fontFamily
                            font.pixelSize: captureTabRoot.captionPx
                            font.weight: Font.DemiBold
                            font.letterSpacing: 0.8
                        }

                        Rectangle {
                            id: formatButton
                            Layout.fillWidth: true
                            Layout.preferredHeight: recordCard.rowHeight
                            radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                            color: formatButtonMouse.containsMouse || recordCard.formatMenuOpen
                                ? Theme.cardBgHover
                                : Theme.cardInset
                            border.width: 0

                            Behavior on color { ColorAnimation { duration: 120 } }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                                anchors.rightMargin: Math.round(Theme.spaceSM * Theme.uiScale)
                                spacing: Math.round(Theme.spaceXS * Theme.uiScale)

                                Text {
                                    Layout.fillWidth: true
                                    Layout.alignment: Qt.AlignVCenter
                                    text: ControlCenterService.recordFormat.toUpperCase()
                                    color: Theme.fgSoft
                                    font.family: Theme.fontFamily
                                    font.pixelSize: captureTabRoot.captionPx
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideRight
                                }

                                Text {
                                    Layout.alignment: Qt.AlignVCenter
                                    text: "󰅀"
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Math.max(14, Math.round(16 * Theme.uiScale))
                                    color: (formatButtonMouse.containsMouse || recordCard.formatMenuOpen) ? Theme.fgSoft : Theme.subtextDim
                                    rotation: recordCard.formatMenuOpen ? 180 : 0
                                    Behavior on rotation { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                                    Behavior on color { ColorAnimation { duration: 120 } }
                                }
                            }

                            MouseArea {
                                id: formatButtonMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    const next = !recordCard.formatMenuOpen;
                                    captureTabRoot.closeDropdownMenus();
                                    recordCard.formatMenuOpen = next;
                                    if (next) captureTabRoot.positionMenu(formatMenu, formatButton);
                                }
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Math.round(Theme.spaceXS * captureTabRoot.unit)

                        Text {
                            Layout.alignment: Qt.AlignVCenter
                            text: "DLY"
                            color: Theme.subtextDim
                            font.family: Theme.fontFamily
                            font.pixelSize: captureTabRoot.captionPx
                            font.weight: Font.DemiBold
                            font.letterSpacing: 0.8
                        }

                        Rectangle {
                            id: delayButton
                            Layout.fillWidth: true
                            Layout.preferredHeight: recordCard.rowHeight
                            radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                            color: delayButtonMouse.containsMouse || recordCard.recDelayMenuOpen
                                ? Theme.cardBgHover
                                : Theme.cardInset
                            border.width: 0

                            Behavior on color { ColorAnimation { duration: 120 } }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                                anchors.rightMargin: Math.round(Theme.spaceSM * Theme.uiScale)
                                spacing: Math.round(Theme.spaceXS * Theme.uiScale)

                                Text {
                                    Layout.fillWidth: true
                                    Layout.alignment: Qt.AlignVCenter
                                    text: Number(ControlCenterService.recordDelay) + "s"
                                    color: Theme.fgSoft
                                    font.family: Theme.fontFamily
                                    font.pixelSize: captureTabRoot.captionPx
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideRight
                                }

                                Text {
                                    Layout.alignment: Qt.AlignVCenter
                                    text: "󰅀"
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Math.max(14, Math.round(16 * Theme.uiScale))
                                    color: (delayButtonMouse.containsMouse || recordCard.recDelayMenuOpen) ? Theme.fgSoft : Theme.subtextDim
                                    rotation: recordCard.recDelayMenuOpen ? 180 : 0
                                    Behavior on rotation { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                                    Behavior on color { ColorAnimation { duration: 120 } }
                                }
                            }

                            MouseArea {
                                id: delayButtonMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    const next = !recordCard.recDelayMenuOpen;
                                    captureTabRoot.closeDropdownMenus();
                                    recordCard.recDelayMenuOpen = next;
                                    if (next) captureTabRoot.positionMenu(recDelayMenu, delayButton);
                                }
                            }
                        }
                    }
                }

                // SAVE row
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(Theme.spaceSM * captureTabRoot.unit)
                    enabled: !ControlCenterService.isRecording
                    opacity: enabled ? 1.0 : 0.45

                    Text {
                        Layout.preferredWidth: captureTabRoot.labelWidth
                        Layout.alignment: Qt.AlignVCenter
                        text: "SAVE"
                        color: Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: captureTabRoot.captionPx
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0.8
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: recordCard.rowHeight
                        radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                        color: Theme.cardInset
                        border.width: 0

                        Text {
                            anchors.fill: parent
                            anchors.leftMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                            anchors.rightMargin: Math.round(Theme.spaceSM * Theme.uiScale)
                            verticalAlignment: Text.AlignVCenter
                            text: captureTabRoot.recordDirLabel()
                            color: Theme.fgSoft
                            font.family: Theme.fontFamily
                            font.pixelSize: captureTabRoot.captionPx
                            font.weight: Font.DemiBold
                            elide: Text.ElideLeft
                        }
                    }

                    Rectangle {
                        id: recordPickDirButton
                        Layout.preferredWidth: Math.round(62 * Theme.uiScale)
                        Layout.preferredHeight: recordCard.rowHeight
                        radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                        color: recordPickDirMouse.containsMouse ? Theme.cardBgHover : Theme.cardInset
                        border.width: 0

                        Behavior on color { ColorAnimation { duration: 120 } }

                        Text {
                            anchors.centerIn: parent
                            text: "󰉋 Dir"
                            color: Theme.fgSoft
                            font.family: Theme.fontFamily
                            font.pixelSize: captureTabRoot.captionPx
                            font.weight: Font.DemiBold
                        }

                        MouseArea {
                            id: recordPickDirMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ControlCenterService.pickRecordOutputDir()
                        }
                    }
                }

                // Error feedback
                Text {
                    Layout.fillWidth: true
                    visible: ControlCenterService.recordStatusError !== "" && !ControlCenterService.isRecording
                    text: ControlCenterService.recordStatusError
                    color: Theme.tempHot
                    font.family: Theme.fontFamily
                    font.pixelSize: captureTabRoot.captionPx
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                    maximumLineCount: 1
                }

                // Last recording quick-action strip
                Rectangle {
                    visible: ControlCenterService.lastRecordPath !== ""
                    Layout.fillWidth: true
                    Layout.preferredHeight: recordCard.rowHeight
                    radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                    color: Theme.cardInset
                    border.width: 0

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Math.round(Theme.spaceSM * Theme.uiScale)
                        anchors.rightMargin: Math.round(Theme.spaceXS * Theme.uiScale)
                        spacing: Math.round(Theme.spaceXS * Theme.uiScale)

                        Text {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            text: captureTabRoot.recordBasename(ControlCenterService.lastRecordPath)
                            color: Theme.subtextDim
                            font.family: Theme.fontFamily
                            font.pixelSize: captureTabRoot.captionPx
                            font.weight: Font.DemiBold
                            elide: Text.ElideMiddle
                        }

                        Rectangle {
                            id: lastOpenButton
                            Layout.preferredWidth: lastOpenLabel.implicitWidth + Math.round(12 * Theme.uiScale)
                            Layout.preferredHeight: Math.round(22 * Theme.uiScale)
                            Layout.alignment: Qt.AlignVCenter
                            radius: captureTabRoot.segmentRadius
                            color: lastOpenMouse.containsMouse ? Theme.cardBgHover : "transparent"
                            border.width: 0

                            Behavior on color { ColorAnimation { duration: 120 } }

                            Text {
                                id: lastOpenLabel
                                anchors.centerIn: parent
                                text: "Open"
                                color: Theme.fgSoft
                                font.family: Theme.fontFamily
                                font.pixelSize: captureTabRoot.captionPx
                                font.weight: Font.DemiBold
                            }

                            MouseArea {
                                id: lastOpenMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: ControlCenterService.openLastRecord()
                            }
                        }

                        Rectangle {
                            id: lastDirButton
                            Layout.preferredWidth: lastDirLabel.implicitWidth + Math.round(12 * Theme.uiScale)
                            Layout.preferredHeight: Math.round(22 * Theme.uiScale)
                            Layout.alignment: Qt.AlignVCenter
                            radius: captureTabRoot.segmentRadius
                            color: lastDirMouse.containsMouse ? Theme.cardBgHover : "transparent"
                            border.width: 0

                            Behavior on color { ColorAnimation { duration: 120 } }

                            Text {
                                id: lastDirLabel
                                anchors.centerIn: parent
                                text: "Dir"
                                color: Theme.fgSoft
                                font.family: Theme.fontFamily
                                font.pixelSize: captureTabRoot.captionPx
                                font.weight: Font.DemiBold
                            }

                            MouseArea {
                                id: lastDirMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: ControlCenterService.openLastRecordFolder()
                            }
                        }

                        Rectangle {
                            id: lastCopyButton
                            Layout.preferredWidth: lastCopyLabel.implicitWidth + Math.round(12 * Theme.uiScale)
                            Layout.preferredHeight: Math.round(22 * Theme.uiScale)
                            Layout.alignment: Qt.AlignVCenter
                            radius: captureTabRoot.segmentRadius
                            color: lastCopyMouse.containsMouse ? Theme.cardBgHover : "transparent"
                            border.width: 0

                            Behavior on color { ColorAnimation { duration: 120 } }

                            Text {
                                id: lastCopyLabel
                                anchors.centerIn: parent
                                text: recordCard.lastCopied ? "Copied" : "Copy"
                                color: recordCard.lastCopied ? Theme.accent : Theme.fgSoft
                                font.family: Theme.fontFamily
                                font.pixelSize: captureTabRoot.captionPx
                                font.weight: Font.DemiBold
                            }

                            MouseArea {
                                id: lastCopyMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    ControlCenterService.copyLastRecordPath();
                                    recordCard.lastCopied = true;
                                    recCopiedTimer.restart();
                                }
                            }
                        }
                    }
                }

                Item { Layout.fillHeight: true }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.round(32 * Theme.uiScale)
                    radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                    color: ControlCenterService.isRecording
                        ? (recToggleMouse.containsMouse
                            ? Qt.lighter(Theme.urgent, 1.10)
                            : Theme.urgent)
                        : (recToggleMouse.containsMouse
                            ? Qt.lighter(Theme.accent, 1.12)
                            : Theme.accent)
                    border.width: 0
                    scale: recToggleMouse.pressed ? 0.985 : 1.0

                    Behavior on color { ColorAnimation { duration: 120 } }
                    Behavior on scale { NumberAnimation { duration: 80 } }

                    Text {
                        anchors.centerIn: parent
                        text: ControlCenterService.isRecording ? "󰓛 Stop Recording" : "󰑊 Start Recording"
                        color: ControlCenterService.isRecording
                            ? captureTabRoot.ctaInk(Theme.urgent)
                            : captureTabRoot.ctaInk(Theme.accent)
                        font.family: Theme.fontFamily
                        font.pixelSize: captureTabRoot.captionPx
                        font.weight: Font.DemiBold
                    }

                    MouseArea {
                        id: recToggleMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ControlCenterService.toggleRecording()
                    }
                }
            }
        }

        // ── Bottom-Left: C5 Color Picker ──
        Rectangle {
            id: colorCard

            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: Math.round(Theme.radiusWindow * Theme.uiScale)
            color: Theme.cardBg
            border.width: 0

            ColumnLayout {
                anchors.fill: parent
                anchors.leftMargin: captureTabRoot.pad
                anchors.rightMargin: captureTabRoot.pad
                anchors.topMargin: captureTabRoot.pad
                anchors.bottomMargin: Math.max(0, captureTabRoot.pad - Math.round(5 * Theme.uiScale))
                spacing: Math.round(Theme.spaceSM * captureTabRoot.unit)

                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: captureTabRoot.headerHeight
                    spacing: Math.round(Theme.spaceSM * captureTabRoot.unit)

                    Text {
                        Layout.alignment: Qt.AlignVCenter
                        text: "󰴱"
                        color: Theme.accent
                        font.family: Theme.fontFamily
                        font.pixelSize: captureTabRoot.subtitlePx
                    }

                    Text {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        text: "COLOR PICKER"
                        color: Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: captureTabRoot.captionPx
                        font.weight: Font.DemiBold
                        font.letterSpacing: 1.2
                    }
                }

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    RowLayout {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: Math.round(Theme.spaceMD * captureTabRoot.unit)

                        Repeater {
                            model: 5
                            delegate: Item {
                                id: swatchSlot
                                required property int index
                                readonly property string hex: swatchSlot.index < ControlCenterService.colorHistory.length
                                    ? ("" + ControlCenterService.colorHistory[swatchSlot.index])
                                    : ""
                                readonly property bool filled: swatchSlot.hex.length > 0
                                property bool copied: false

                                Layout.fillWidth: true
                                Layout.preferredHeight: Math.round(104 * Theme.uiScale)

                                Rectangle {
                                    id: swatchRim
                                    anchors.top: parent.top
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    width: Math.round(76 * Theme.uiScale)
                                    height: width
                                    radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                                    color: swatchSlot.filled ? Qt.rgba(0.85, 0.87, 0.89, 0.28) : "transparent"
                                    border.width: 0
                                    scale: swatchMouse.containsMouse && swatchSlot.filled ? 1.06 : 1.0

                                    Behavior on scale { NumberAnimation { duration: 120 } }

                                    Rectangle {
                                        id: swatchBox
                                        anchors.centerIn: parent
                                        width: Math.round(72 * Theme.uiScale)
                                        height: width
                                        radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                                        color: swatchSlot.filled ? swatchSlot.hex : Theme.cardInset
                                        border.width: 0
                                    }
                                }

                                Text {
                                    anchors.top: swatchRim.bottom
                                    anchors.topMargin: Math.round(Theme.spaceXS * Theme.uiScale)
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: swatchSlot.copied ? "Copied" : (swatchSlot.filled ? swatchSlot.hex : "")
                                    color: swatchSlot.copied || swatchMouse.containsMouse ? Theme.accent : Theme.subtextDim
                                    font.family: Theme.fontFamily
                                    font.pixelSize: captureTabRoot.captionPx
                                    font.weight: Font.DemiBold
                                }

                                Timer {
                                    id: swatchCopiedTimer
                                    interval: 1200
                                    onTriggered: swatchSlot.copied = false
                                }

                                MouseArea {
                                    id: swatchMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    enabled: swatchSlot.filled
                                    cursorShape: swatchSlot.filled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                    onClicked: {
                                        ControlCenterService.copyColor(swatchSlot.hex);
                                        swatchSlot.copied = true;
                                        swatchCopiedTimer.restart();
                                    }
                                }
                            }
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(Theme.spaceSM * captureTabRoot.unit)

                    Text {
                        visible: ControlCenterService.colorHistory.length > 0
                        Layout.alignment: Qt.AlignVCenter
                        text: ControlCenterService.colorHistory.length > 0 ? ControlCenterService.colorHistory[0] : ""
                        color: Theme.fgSoft
                        font.family: Theme.fontFamily
                        font.pixelSize: captureTabRoot.subtitlePx
                        font.weight: Font.DemiBold
                    }

                    Item { Layout.fillWidth: true }

                    Rectangle {
                        Layout.preferredWidth: pickColorLabel.implicitWidth + Math.round(Theme.spaceXL * 2 * Theme.uiScale)
                        Layout.preferredHeight: Math.round(Theme.space3XL * Theme.uiScale)
                        Layout.alignment: Qt.AlignVCenter
                        radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                        color: pickColorMouse.containsMouse
                            ? Qt.lighter(Theme.accent, 1.12)
                            : Theme.accent
                        border.width: 0
                        scale: pickColorMouse.pressed ? 0.985 : 1.0

                        Behavior on color { ColorAnimation { duration: 120 } }
                        Behavior on scale { NumberAnimation { duration: 80 } }

                        Text {
                            id: pickColorLabel
                            anchors.centerIn: parent
                            text: "󰴱 Pick Color"
                            color: captureTabRoot.ctaInk(Theme.accent)
                            font.family: Theme.fontFamily
                            font.pixelSize: captureTabRoot.captionPx
                            font.weight: Font.DemiBold
                        }

                        MouseArea {
                            id: pickColorMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ControlCenterService.pickColor()
                        }
                    }
                }
            }
        }

        // ── Bottom-Right: C6 QR Scan ──
        Rectangle {
            id: scanCard

            property bool scanCopied: false

            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: Math.round(Theme.radiusWindow * Theme.uiScale)
            color: Theme.cardBg
            border.width: 0

            ColumnLayout {
                anchors.fill: parent
                anchors.leftMargin: captureTabRoot.pad
                anchors.rightMargin: captureTabRoot.pad
                anchors.topMargin: captureTabRoot.pad
                anchors.bottomMargin: Math.max(0, captureTabRoot.pad - Math.round(5 * Theme.uiScale))
                spacing: Math.round(Theme.spaceXS * captureTabRoot.unit)

                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: captureTabRoot.headerHeight
                    spacing: Math.round(Theme.spaceSM * captureTabRoot.unit)

                    Text {
                        Layout.alignment: Qt.AlignVCenter
                        text: "󰐲"
                        color: Theme.accent
                        font.family: Theme.fontFamily
                        font.pixelSize: captureTabRoot.subtitlePx
                    }

                    Text {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        text: "QR SCAN"
                        color: Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: captureTabRoot.captionPx
                        font.weight: Font.DemiBold
                        font.letterSpacing: 1.2
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: "Select a region containing a QR code"
                    color: Theme.subtextDim
                    font.family: Theme.fontFamily
                    font.pixelSize: captureTabRoot.bodyPx
                    elide: Text.ElideRight
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.round(Theme.space3XL * Theme.uiScale)
                    radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                    color: scanActionMouse.containsMouse
                        ? Qt.lighter(Theme.accent, 1.12)
                        : Theme.accent
                    border.width: 0
                    scale: scanActionMouse.pressed ? 0.985 : 1.0

                    Behavior on color { ColorAnimation { duration: 120 } }
                    Behavior on scale { NumberAnimation { duration: 80 } }

                    Text {
                        anchors.centerIn: parent
                        text: "󰐲 Scan QR"
                        color: captureTabRoot.ctaInk(Theme.accent)
                        font.family: Theme.fontFamily
                        font.pixelSize: captureTabRoot.captionPx
                        font.weight: Font.DemiBold
                    }

                    MouseArea {
                        id: scanActionMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ControlCenterService.runScan()
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumHeight: Math.round(88 * Theme.uiScale)
                    Layout.maximumHeight: Math.round(132 * Theme.uiScale)
                    radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                    color: Theme.cardInset
                    border.width: 0

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: Math.round(Theme.spaceSM * Theme.uiScale)
                        spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                        Text {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            text: ControlCenterService.lastScanText.length > 0
                                ? ControlCenterService.lastScanText
                                : "No scan yet"
                            color: ControlCenterService.lastScanText.length > 0 ? Theme.fgSoft : Theme.subtextDim
                            font.family: Theme.fontFamily
                            font.pixelSize: captureTabRoot.bodyPx
                            wrapMode: Text.Wrap
                            maximumLineCount: 4
                            elide: Text.ElideRight
                            verticalAlignment: Text.AlignVCenter
                        }

                        Rectangle {
                            visible: ControlCenterService.lastScanFullText.length > 0
                            Layout.preferredWidth: scanCopyLabel.implicitWidth + Math.round(Theme.spaceMD * 2 * Theme.uiScale)
                            Layout.preferredHeight: Math.round(26 * Theme.uiScale)
                            Layout.alignment: Qt.AlignVCenter
                            radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                            color: scanCopyMouse.pressed ? Theme.cardBgPressed : (scanCopyMouse.containsMouse ? Theme.cardBgHover : Theme.cardInset)
                            border.width: 0

                            Behavior on color { ColorAnimation { duration: 120 } }

                            Text {
                                id: scanCopyLabel
                                anchors.centerIn: parent
                                text: scanCard.scanCopied ? "Copied" : "󰆏 Copy"
                                color: scanCard.scanCopied || scanCopyMouse.containsMouse ? Theme.accent : Theme.subtextDim
                                font.family: Theme.fontFamily
                                font.pixelSize: captureTabRoot.captionPx
                                font.weight: Font.DemiBold
                            }

                            Timer {
                                id: scanCopiedTimer
                                interval: 1200
                                onTriggered: scanCard.scanCopied = false
                            }

                            MouseArea {
                                id: scanCopyMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                enabled: ControlCenterService.lastScanFullText.length > 0
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    ControlCenterService.copyScanText();
                                    scanCard.scanCopied = true;
                                    scanCopiedTimer.restart();
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // Outside-click catcher for all Capture dropdowns.
    MouseArea {
        anchors.fill: parent
        visible: recordCard.recModeMenuOpen || recordCard.recMonitorMenuOpen
            || recordCard.recWindowMenuOpen || recordCard.fpsMenuOpen
            || recordCard.formatMenuOpen || recordCard.recDelayMenuOpen
            || shotCard.shotModeMenuOpen || shotCard.shotWindowMenuOpen
        z: 10
        onClicked: captureTabRoot.closeDropdownMenus()
    }

    // Floating borderless Screenshot mode dropdown menu.
    Rectangle {
        id: shotModeMenu

        visible: shotCard.shotModeMenuOpen
        z: 20
        x: 0
        y: 0
        width: shotModeButton.width
        height: captureTabRoot.shotModeOptions.length * captureTabRoot.controlHeight
            + Math.round(Theme.spaceXS * 2 * Theme.uiScale)
        radius: Math.round(Theme.radiusSmall * Theme.uiScale)
        color: Theme.panelBg
        border.width: 0

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Math.round(Theme.spaceXS * Theme.uiScale)
            spacing: 0

            Repeater {
                model: captureTabRoot.shotModeOptions
                delegate: Rectangle {
                    id: shotModeOption
                    required property var modelData
                    readonly property bool selected: ControlCenterService.shotMode === shotModeOption.modelData.value

                    Layout.fillWidth: true
                    Layout.preferredHeight: captureTabRoot.controlHeight
                    radius: captureTabRoot.segmentRadius
                    color: shotModeOption.selected
                        ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, shotModeOptionMouse.containsMouse ? 0.30 : 0.22)
                        : (shotModeOptionMouse.containsMouse ? Theme.cardBgHover : "transparent")
                    border.width: 0

                    Behavior on color { ColorAnimation { duration: 120 } }

                    Text {
                        anchors.centerIn: parent
                        text: shotModeOption.modelData.label
                        color: shotModeOption.selected ? Theme.fgSoft : Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: captureTabRoot.captionPx
                        font.weight: Font.DemiBold
                    }

                    MouseArea {
                        id: shotModeOptionMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            ControlCenterService.shotMode = shotModeOption.modelData.value;
                            if (shotModeOption.modelData.value === "window")
                                ControlCenterService.refreshShotWindows();
                            shotCard.shotModeMenuOpen = false;
                        }
                    }
                }
            }
        }
    }

    // Floating borderless Screenshot window target dropdown menu.
    Rectangle {
        id: shotWindowMenu

        readonly property int maxListHeight: Math.round(196 * Theme.uiScale)
        readonly property int windowCount: {
            const list = ControlCenterService.shotWindows;
            return list ? list.length : 0;
        }
        readonly property int listHeight: Math.min(maxListHeight, windowCount * captureTabRoot.controlHeight)

        visible: shotCard.shotWindowMenuOpen && ControlCenterService.shotMode === "window"
        z: 20
        x: 0
        y: 0
        onHeightChanged: if (visible) captureTabRoot.positionMenu(shotWindowMenu, shotWindowButton)
        onVisibleChanged: if (visible) captureTabRoot.positionMenu(shotWindowMenu, shotWindowButton)
        width: shotWindowButton.width
        height: captureTabRoot.controlHeight + listHeight
            + Math.round(Theme.spaceXS * 2 * Theme.uiScale)
        radius: Math.round(Theme.radiusSmall * Theme.uiScale)
        color: Theme.panelBg
        border.width: 0

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Math.round(Theme.spaceXS * Theme.uiScale)
            spacing: 0

            Rectangle {
                id: shotWindowActiveOption
                readonly property bool selected: ControlCenterService.shotWindowAddress === ""
                Layout.fillWidth: true
                Layout.preferredHeight: captureTabRoot.controlHeight
                radius: captureTabRoot.segmentRadius
                color: shotWindowActiveOption.selected
                    ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, shotWindowActiveMouse.containsMouse ? 0.30 : 0.22)
                    : (shotWindowActiveMouse.containsMouse ? Theme.cardBgHover : "transparent")
                border.width: 0

                Behavior on color { ColorAnimation { duration: 120 } }

                Text {
                    anchors.fill: parent
                    anchors.leftMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                    anchors.rightMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                    verticalAlignment: Text.AlignVCenter
                    text: "Active window"
                    color: shotWindowActiveOption.selected ? Theme.fgSoft : Theme.subtextDim
                    font.family: Theme.fontFamily
                    font.pixelSize: captureTabRoot.captionPx
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }

                MouseArea {
                    id: shotWindowActiveMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        ControlCenterService.shotWindowAddress = "";
                        shotCard.shotWindowMenuOpen = false;
                    }
                }
            }

            ListView {
                id: shotWindowList
                Layout.fillWidth: true
                Layout.preferredHeight: shotWindowMenu.listHeight
                visible: shotWindowMenu.listHeight > 0
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                spacing: 0
                model: ControlCenterService.shotWindows

                delegate: Rectangle {
                    id: shotWindowOption
                    required property var modelData
                    readonly property bool selected: ControlCenterService.shotWindowAddress === shotWindowOption.modelData.address

                    width: ListView.view ? ListView.view.width : 0
                    height: captureTabRoot.controlHeight
                    radius: captureTabRoot.segmentRadius
                    color: shotWindowOption.selected
                        ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, shotWindowOptionMouse.containsMouse ? 0.30 : 0.22)
                        : (shotWindowOptionMouse.containsMouse ? Theme.cardBgHover : "transparent")
                    border.width: 0

                    Behavior on color { ColorAnimation { duration: 120 } }

                    Text {
                        anchors.fill: parent
                        anchors.leftMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                        anchors.rightMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                        verticalAlignment: Text.AlignVCenter
                        text: shotWindowOption.modelData.label
                        color: shotWindowOption.selected ? Theme.fgSoft : Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: captureTabRoot.captionPx
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }

                    MouseArea {
                        id: shotWindowOptionMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            ControlCenterService.shotWindowAddress = shotWindowOption.modelData.address;
                            shotCard.shotWindowMenuOpen = false;
                        }
                    }
                }
            }
        }
    }

    // Floating borderless Record mode dropdown menu.
    Rectangle {
        id: recModeMenu

        visible: recordCard.recModeMenuOpen
        z: 20
        x: 0
        y: 0
        width: recModeButton.width
        height: captureTabRoot.recordModeOptions.length * recordCard.rowHeight
            + Math.round(Theme.spaceXS * 2 * Theme.uiScale)
        radius: Math.round(Theme.radiusSmall * Theme.uiScale)
        color: Theme.panelBg
        border.width: 0

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Math.round(Theme.spaceXS * Theme.uiScale)
            spacing: 0

            Repeater {
                model: captureTabRoot.recordModeOptions
                delegate: Rectangle {
                    id: recModeOption
                    required property var modelData
                    readonly property bool selected: ControlCenterService.recordMode === recModeOption.modelData.value

                    Layout.fillWidth: true
                    Layout.preferredHeight: recordCard.rowHeight
                    radius: captureTabRoot.segmentRadius
                    color: recModeOption.selected
                        ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, recModeOptionMouse.containsMouse ? 0.30 : 0.22)
                        : (recModeOptionMouse.containsMouse ? Theme.cardBgHover : "transparent")
                    border.width: 0

                    Behavior on color { ColorAnimation { duration: 120 } }

                    Text {
                        anchors.centerIn: parent
                        text: recModeOption.modelData.label
                        color: recModeOption.selected ? Theme.fgSoft : Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: captureTabRoot.captionPx
                        font.weight: Font.DemiBold
                    }

                    MouseArea {
                        id: recModeOptionMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            ControlCenterService.recordMode = recModeOption.modelData.value;
                            if (recModeOption.modelData.value === "monitor"
                                || recModeOption.modelData.value === "window")
                                ControlCenterService.refreshShotWindows();
                            recordCard.recModeMenuOpen = false;
                        }
                    }
                }
            }
        }
    }

    // Floating borderless Record monitor dropdown menu.
    Rectangle {
        id: recMonitorMenu

        readonly property int maxListHeight: Math.round(168 * Theme.uiScale)
        readonly property int monitorCount: {
            const list = ControlCenterService.recordMonitors;
            return list ? list.length : 0;
        }
        readonly property int listHeight: Math.min(maxListHeight,
            (monitorCount + 1) * recordCard.rowHeight)

        visible: recordCard.recMonitorMenuOpen && ControlCenterService.recordMode === "monitor"
        z: 20
        x: 0
        y: 0
        onHeightChanged: if (visible) captureTabRoot.positionMenu(recMonitorMenu, recMonitorButton)
        onVisibleChanged: if (visible) captureTabRoot.positionMenu(recMonitorMenu, recMonitorButton)
        width: recMonitorButton.width
        height: recMonitorMenu.listHeight + Math.round(Theme.spaceXS * 2 * Theme.uiScale)
        radius: Math.round(Theme.radiusSmall * Theme.uiScale)
        color: Theme.panelBg
        border.width: 0

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Math.round(Theme.spaceXS * Theme.uiScale)
            spacing: 0

            Rectangle {
                id: recMonitorDefaultOption
                readonly property bool selected: ControlCenterService.recordMonitor === ""
                Layout.fillWidth: true
                Layout.preferredHeight: recordCard.rowHeight
                radius: captureTabRoot.segmentRadius
                color: recMonitorDefaultOption.selected
                    ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, recMonitorDefaultMouse.containsMouse ? 0.30 : 0.22)
                    : (recMonitorDefaultMouse.containsMouse ? Theme.cardBgHover : "transparent")
                border.width: 0

                Behavior on color { ColorAnimation { duration: 120 } }

                Text {
                    anchors.fill: parent
                    anchors.leftMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                    anchors.rightMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                    verticalAlignment: Text.AlignVCenter
                    text: "Default"
                    color: recMonitorDefaultOption.selected ? Theme.fgSoft : Theme.subtextDim
                    font.family: Theme.fontFamily
                    font.pixelSize: captureTabRoot.captionPx
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }

                MouseArea {
                    id: recMonitorDefaultMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        ControlCenterService.recordMonitor = "";
                        recordCard.recMonitorMenuOpen = false;
                    }
                }
            }

            ListView {
                id: recMonitorList
                Layout.fillWidth: true
                Layout.preferredHeight: Math.max(0, recMonitorMenu.listHeight - recordCard.rowHeight)
                visible: recMonitorMenu.listHeight > recordCard.rowHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                spacing: 0
                model: ControlCenterService.recordMonitors

                delegate: Rectangle {
                    id: recMonitorOption
                    required property var modelData
                    readonly property bool selected: ControlCenterService.recordMonitor === recMonitorOption.modelData.name

                    width: ListView.view ? ListView.view.width : 0
                    height: recordCard.rowHeight
                    radius: captureTabRoot.segmentRadius
                    color: recMonitorOption.selected
                        ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, recMonitorOptionMouse.containsMouse ? 0.30 : 0.22)
                        : (recMonitorOptionMouse.containsMouse ? Theme.cardBgHover : "transparent")
                    border.width: 0

                    Behavior on color { ColorAnimation { duration: 120 } }

                    Text {
                        anchors.fill: parent
                        anchors.leftMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                        anchors.rightMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                        verticalAlignment: Text.AlignVCenter
                        text: recMonitorOption.modelData.label || recMonitorOption.modelData.name
                        color: recMonitorOption.selected ? Theme.fgSoft : Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: captureTabRoot.captionPx
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }

                    MouseArea {
                        id: recMonitorOptionMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            ControlCenterService.recordMonitor = recMonitorOption.modelData.name;
                            recordCard.recMonitorMenuOpen = false;
                        }
                    }
                }
            }
        }
    }

    // Floating borderless Record window target dropdown menu.
    Rectangle {
        id: recWindowMenu

        readonly property int maxListHeight: Math.round(168 * Theme.uiScale)
        readonly property int windowCount: {
            const list = ControlCenterService.shotWindows;
            return list ? list.length : 0;
        }
        readonly property int listHeight: Math.min(maxListHeight,
            (windowCount + 1) * recordCard.rowHeight)

        visible: recordCard.recWindowMenuOpen && ControlCenterService.recordMode === "window"
        z: 20
        x: 0
        y: 0
        onHeightChanged: if (visible) captureTabRoot.positionMenu(recWindowMenu, recWindowButton)
        onVisibleChanged: if (visible) captureTabRoot.positionMenu(recWindowMenu, recWindowButton)
        width: recWindowButton.width
        height: recWindowMenu.listHeight + Math.round(Theme.spaceXS * 2 * Theme.uiScale)
        radius: Math.round(Theme.radiusSmall * Theme.uiScale)
        color: Theme.panelBg
        border.width: 0

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Math.round(Theme.spaceXS * Theme.uiScale)
            spacing: 0

            Rectangle {
                id: recWindowActiveOption
                readonly property bool selected: ControlCenterService.recordWindowAddress === ""
                Layout.fillWidth: true
                Layout.preferredHeight: recordCard.rowHeight
                radius: captureTabRoot.segmentRadius
                color: recWindowActiveOption.selected
                    ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, recWindowActiveMouse.containsMouse ? 0.30 : 0.22)
                    : (recWindowActiveMouse.containsMouse ? Theme.cardBgHover : "transparent")
                border.width: 0

                Behavior on color { ColorAnimation { duration: 120 } }

                Text {
                    anchors.fill: parent
                    anchors.leftMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                    anchors.rightMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                    verticalAlignment: Text.AlignVCenter
                    text: "Active window"
                    color: recWindowActiveOption.selected ? Theme.fgSoft : Theme.subtextDim
                    font.family: Theme.fontFamily
                    font.pixelSize: captureTabRoot.captionPx
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }

                MouseArea {
                    id: recWindowActiveMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        ControlCenterService.recordWindowAddress = "";
                        recordCard.recWindowMenuOpen = false;
                    }
                }
            }

            ListView {
                id: recWindowList
                Layout.fillWidth: true
                Layout.preferredHeight: Math.max(0, recWindowMenu.listHeight - recordCard.rowHeight)
                visible: recWindowMenu.listHeight > recordCard.rowHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                spacing: 0
                model: ControlCenterService.shotWindows

                delegate: Rectangle {
                    id: recWindowOption
                    required property var modelData
                    readonly property bool selected: ControlCenterService.recordWindowAddress === recWindowOption.modelData.address

                    width: ListView.view ? ListView.view.width : 0
                    height: recordCard.rowHeight
                    radius: captureTabRoot.segmentRadius
                    color: recWindowOption.selected
                        ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, recWindowOptionMouse.containsMouse ? 0.30 : 0.22)
                        : (recWindowOptionMouse.containsMouse ? Theme.cardBgHover : "transparent")
                    border.width: 0

                    Behavior on color { ColorAnimation { duration: 120 } }

                    Text {
                        anchors.fill: parent
                        anchors.leftMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                        anchors.rightMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                        verticalAlignment: Text.AlignVCenter
                        text: recWindowOption.modelData.label
                        color: recWindowOption.selected ? Theme.fgSoft : Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: captureTabRoot.captionPx
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }

                    MouseArea {
                        id: recWindowOptionMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            ControlCenterService.recordWindowAddress = recWindowOption.modelData.address;
                            recordCard.recWindowMenuOpen = false;
                        }
                    }
                }
            }
        }
    }

    // Floating borderless FPS dropdown menu.
    Rectangle {
        id: fpsMenu

        visible: recordCard.fpsMenuOpen
        z: 20
        x: 0
        y: 0
        width: fpsButton.width
        height: captureTabRoot.recordFpsOptions.length * recordCard.rowHeight
            + Math.round(Theme.spaceXS * 2 * Theme.uiScale)
        radius: Math.round(Theme.radiusSmall * Theme.uiScale)
        color: Theme.panelBg
        border.width: 0

        ColumnLayout {
            id: fpsMenuColumn
            anchors.fill: parent
            anchors.margins: Math.round(Theme.spaceXS * Theme.uiScale)
            spacing: 0

            Repeater {
                model: captureTabRoot.recordFpsOptions
                delegate: Rectangle {
                    id: fpsOption
                    required property var modelData
                    readonly property bool selected: Number(ControlCenterService.recordFps) === fpsOption.modelData.value

                    Layout.fillWidth: true
                    Layout.preferredHeight: recordCard.rowHeight
                    radius: captureTabRoot.segmentRadius
                    color: fpsOption.selected
                        ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, fpsOptionMouse.containsMouse ? 0.30 : 0.22)
                        : (fpsOptionMouse.containsMouse ? Theme.cardBgHover : "transparent")
                    border.width: 0

                    Behavior on color { ColorAnimation { duration: 120 } }

                    Text {
                        anchors.centerIn: parent
                        text: fpsOption.modelData.label
                        color: fpsOption.selected ? Theme.fgSoft : Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: captureTabRoot.captionPx
                        font.weight: Font.DemiBold
                    }

                    MouseArea {
                        id: fpsOptionMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            ControlCenterService.recordFps = fpsOption.modelData.value;
                            recordCard.fpsMenuOpen = false;
                        }
                    }
                }
            }
        }
    }

    // Floating borderless format dropdown menu.
    Rectangle {
        id: formatMenu

        visible: recordCard.formatMenuOpen
        z: 20
        x: 0
        y: 0
        width: formatButton.width
        height: captureTabRoot.recordFormatOptions.length * recordCard.rowHeight
            + Math.round(Theme.spaceXS * 2 * Theme.uiScale)
        radius: Math.round(Theme.radiusSmall * Theme.uiScale)
        color: Theme.panelBg
        border.width: 0

        ColumnLayout {
            id: formatMenuColumn
            anchors.fill: parent
            anchors.margins: Math.round(Theme.spaceXS * Theme.uiScale)
            spacing: 0

            Repeater {
                model: captureTabRoot.recordFormatOptions
                delegate: Rectangle {
                    id: formatOption
                    required property var modelData
                    readonly property bool selected: ControlCenterService.recordFormat === formatOption.modelData.value

                    Layout.fillWidth: true
                    Layout.preferredHeight: recordCard.rowHeight
                    radius: captureTabRoot.segmentRadius
                    color: formatOption.selected
                        ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, formatOptionMouse.containsMouse ? 0.30 : 0.22)
                        : (formatOptionMouse.containsMouse ? Theme.cardBgHover : "transparent")
                    border.width: 0

                    Behavior on color { ColorAnimation { duration: 120 } }

                    Text {
                        anchors.centerIn: parent
                        text: formatOption.modelData.label
                        color: formatOption.selected ? Theme.fgSoft : Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: captureTabRoot.captionPx
                        font.weight: Font.DemiBold
                    }

                    MouseArea {
                        id: formatOptionMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            ControlCenterService.recordFormat = formatOption.modelData.value;
                            recordCard.formatMenuOpen = false;
                        }
                    }
                }
            }
        }
    }

    // Floating borderless Record delay dropdown menu.
    Rectangle {
        id: recDelayMenu

        visible: recordCard.recDelayMenuOpen
        z: 20
        x: 0
        y: 0
        width: delayButton.width
        height: captureTabRoot.recordDelayOptions.length * recordCard.rowHeight
            + Math.round(Theme.spaceXS * 2 * Theme.uiScale)
        radius: Math.round(Theme.radiusSmall * Theme.uiScale)
        color: Theme.panelBg
        border.width: 0

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Math.round(Theme.spaceXS * Theme.uiScale)
            spacing: 0

            Repeater {
                model: captureTabRoot.recordDelayOptions
                delegate: Rectangle {
                    id: recDelayOption
                    required property var modelData
                    readonly property bool selected: Number(ControlCenterService.recordDelay) === recDelayOption.modelData.value

                    Layout.fillWidth: true
                    Layout.preferredHeight: recordCard.rowHeight
                    radius: captureTabRoot.segmentRadius
                    color: recDelayOption.selected
                        ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, recDelayOptionMouse.containsMouse ? 0.30 : 0.22)
                        : (recDelayOptionMouse.containsMouse ? Theme.cardBgHover : "transparent")
                    border.width: 0

                    Behavior on color { ColorAnimation { duration: 120 } }

                    Text {
                        anchors.centerIn: parent
                        text: recDelayOption.modelData.label
                        color: recDelayOption.selected ? Theme.fgSoft : Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: captureTabRoot.captionPx
                        font.weight: Font.DemiBold
                    }

                    MouseArea {
                        id: recDelayOptionMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            ControlCenterService.recordDelay = recDelayOption.modelData.value;
                            recordCard.recDelayMenuOpen = false;
                        }
                    }
                }
            }
        }
    }
}
