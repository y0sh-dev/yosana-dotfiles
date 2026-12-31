pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../../../services"
import "."

Rectangle {
    id: root

    property alias recModeButton: recModeButton
    property alias recMonitorButton: recMonitorButton
    property alias recWindowButton: recWindowButton
    property alias fpsButton: fpsButton
    property alias formatButton: formatButton
    property alias delayButton: delayButton

    property bool recModeMenuOpen: false
    property bool recMonitorMenuOpen: false
    property bool recWindowMenuOpen: false
    property bool fpsMenuOpen: false
    property bool formatMenuOpen: false
    property bool recDelayMenuOpen: false
    readonly property int rowHeight: Math.round(28 * Theme.uiScale)
    readonly property bool anyMenuOpen: root.recModeMenuOpen || root.recMonitorMenuOpen
        || root.recWindowMenuOpen || root.fpsMenuOpen || root.formatMenuOpen || root.recDelayMenuOpen

    property int pad: 0
    property real unit: Theme.uiScale
    property int labelWidth: Math.round((Theme.space3XL + Theme.spaceLG) * Theme.uiScale)
    property int segmentPad: Math.round(Theme.spaceXS * 0.75 * Theme.uiScale)
    property int segmentRadius: Math.max(0, Math.round(Theme.radiusSmall * Theme.uiScale))
    property int headerHeight: Math.round(26 * Theme.uiScale)
    property int captionPx: Math.max(12, Math.round((Theme.fontCaption + 1) * Theme.uiScale))
    property int subtitlePx: Math.max(12, Math.round((Theme.fontSubtitle + 1) * Theme.uiScale))
    property var recordModeOptions: []
    property var recordAudioOptions: []
    property var recordFpsOptions: []
    property var recordFormatOptions: []
    property var recordDelayOptions: []

    signal menuRequested(string key, Item button, bool wanted)

    function ctaInk(bg) {
        return Theme.relativeLuminance(bg) > 0.35 ? "#0b0e14" : "#f0f4f8";
    }

    function currentRecordModeLabel() {
        for (let i = 0; i < root.recordModeOptions.length; ++i) {
            if (root.recordModeOptions[i].value === ControlCenterService.recordMode)
                return root.recordModeOptions[i].label;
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

    radius: Math.round(Theme.radiusWindow * Theme.uiScale)
    color: Theme.cardBg
    border.width: 0

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: root.pad
        anchors.rightMargin: root.pad
        anchors.topMargin: Math.max(0, root.pad - Math.round(5 * Theme.uiScale))
        anchors.bottomMargin: root.pad
        spacing: Math.round(6 * root.unit)

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: root.headerHeight
            spacing: Math.round(Theme.spaceSM * root.unit)

            Text {
                Layout.alignment: Qt.AlignVCenter
                text: "󰑊"
                color: Theme.accent
                font.family: Theme.fontFamily
                font.pixelSize: root.subtitlePx
            }

            Text {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                text: "RECORD"
                color: Theme.subtextDim
                font.family: Theme.fontFamily
                font.pixelSize: root.captionPx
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
                    font.pixelSize: root.captionPx
                    font.weight: Font.Bold
                }
            }
        }

        // MODE row
        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(Theme.spaceSM * root.unit)
            enabled: !ControlCenterService.isRecording
            opacity: enabled ? 1.0 : 0.45

            Text {
                Layout.preferredWidth: root.labelWidth
                Layout.alignment: Qt.AlignVCenter
                text: "MODE"
                color: Theme.subtextDim
                font.family: Theme.fontFamily
                font.pixelSize: root.captionPx
                font.weight: Font.DemiBold
                font.letterSpacing: 0.8
            }

            CaptureDropdownButton {
                id: recModeButton
                labelText: root.currentRecordModeLabel()
                menuOpen: root.recModeMenuOpen
                captionPx: root.captionPx
                buttonHeight: root.rowHeight
                Layout.preferredWidth: Math.round(148 * Theme.uiScale)
                onClicked: {
                    const next = !root.recModeMenuOpen;
                    root.menuRequested("recMode", recModeButton, next);
                }
            }

            Text {
                visible: ControlCenterService.recordMode === "monitor"
                Layout.alignment: Qt.AlignVCenter
                Layout.leftMargin: Math.round(Theme.spaceSM * root.unit)
                text: "MON"
                color: Theme.subtextDim
                font.family: Theme.fontFamily
                font.pixelSize: root.captionPx
                font.weight: Font.DemiBold
                font.letterSpacing: 0.8
            }

            CaptureDropdownButton {
                id: recMonitorButton
                visible: ControlCenterService.recordMode === "monitor"
                labelText: root.currentRecordMonitorLabel()
                menuOpen: root.recMonitorMenuOpen
                captionPx: root.captionPx
                buttonHeight: root.rowHeight
                Layout.fillWidth: true
                onClicked: {
                    const next = !root.recMonitorMenuOpen;
                    root.menuRequested("recMonitor", recMonitorButton, next);
                }
            }

            Text {
                visible: ControlCenterService.recordMode === "window"
                Layout.alignment: Qt.AlignVCenter
                Layout.leftMargin: Math.round(Theme.spaceSM * root.unit)
                text: "WIN"
                color: Theme.subtextDim
                font.family: Theme.fontFamily
                font.pixelSize: root.captionPx
                font.weight: Font.DemiBold
                font.letterSpacing: 0.8
            }

            CaptureDropdownButton {
                id: recWindowButton
                visible: ControlCenterService.recordMode === "window"
                labelText: root.currentRecordWindowLabel()
                menuOpen: root.recWindowMenuOpen
                captionPx: root.captionPx
                buttonHeight: root.rowHeight
                Layout.fillWidth: true
                onClicked: {
                    const next = !root.recWindowMenuOpen;
                    root.menuRequested("recWindow", recWindowButton, next);
                }
            }
        }

        // AUDIO row
        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(Theme.spaceSM * root.unit)
            enabled: !ControlCenterService.isRecording
            opacity: enabled ? 1.0 : 0.45

            Text {
                Layout.preferredWidth: root.labelWidth
                Layout.alignment: Qt.AlignVCenter
                text: "AUDIO"
                color: Theme.subtextDim
                font.family: Theme.fontFamily
                font.pixelSize: root.captionPx
                font.weight: Font.DemiBold
                font.letterSpacing: 0.8
            }

            CaptureSegmentedControl {
                Layout.fillWidth: true
                options: root.recordAudioOptions
                selectedValue: ControlCenterService.recordAudio
                itemHeight: root.rowHeight
                segmentPad: root.segmentPad
                segmentRadius: root.segmentRadius
                captionPx: root.captionPx
                onOptionSelected: function(value) { ControlCenterService.recordAudio = value; }
            }
        }

        // OPT row: FPS / FMT / DLY
        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(Theme.spaceSM * root.unit)
            enabled: !ControlCenterService.isRecording
            opacity: enabled ? 1.0 : 0.45

            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(Theme.spaceXS * root.unit)

                Text {
                    Layout.alignment: Qt.AlignVCenter
                    text: "FPS"
                    color: Theme.subtextDim
                    font.family: Theme.fontFamily
                    font.pixelSize: root.captionPx
                    font.weight: Font.DemiBold
                    font.letterSpacing: 0.8
                }

                CaptureDropdownButton {
                    id: fpsButton
                    labelText: Number(ControlCenterService.recordFps) + " fps"
                    menuOpen: root.fpsMenuOpen
                    captionPx: root.captionPx
                    buttonHeight: root.rowHeight
                    Layout.fillWidth: true
                    onClicked: {
                        const next = !root.fpsMenuOpen;
                        root.menuRequested("fps", fpsButton, next);
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(Theme.spaceXS * root.unit)

                Text {
                    Layout.alignment: Qt.AlignVCenter
                    text: "FMT"
                    color: Theme.subtextDim
                    font.family: Theme.fontFamily
                    font.pixelSize: root.captionPx
                    font.weight: Font.DemiBold
                    font.letterSpacing: 0.8
                }

                CaptureDropdownButton {
                    id: formatButton
                    labelText: ControlCenterService.recordFormat.toUpperCase()
                    menuOpen: root.formatMenuOpen
                    captionPx: root.captionPx
                    buttonHeight: root.rowHeight
                    Layout.fillWidth: true
                    onClicked: {
                        const next = !root.formatMenuOpen;
                        root.menuRequested("format", formatButton, next);
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(Theme.spaceXS * root.unit)

                Text {
                    Layout.alignment: Qt.AlignVCenter
                    text: "DLY"
                    color: Theme.subtextDim
                    font.family: Theme.fontFamily
                    font.pixelSize: root.captionPx
                    font.weight: Font.DemiBold
                    font.letterSpacing: 0.8
                }

                CaptureDropdownButton {
                    id: delayButton
                    labelText: Number(ControlCenterService.recordDelay) + "s"
                    menuOpen: root.recDelayMenuOpen
                    captionPx: root.captionPx
                    buttonHeight: root.rowHeight
                    Layout.fillWidth: true
                    onClicked: {
                        const next = !root.recDelayMenuOpen;
                        root.menuRequested("recDelay", delayButton, next);
                    }
                }
            }
        }

        // SAVE row
        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(Theme.spaceSM * root.unit)
            enabled: !ControlCenterService.isRecording
            opacity: enabled ? 1.0 : 0.45

            Text {
                Layout.preferredWidth: root.labelWidth
                Layout.alignment: Qt.AlignVCenter
                text: "SAVE"
                color: Theme.subtextDim
                font.family: Theme.fontFamily
                font.pixelSize: root.captionPx
                font.weight: Font.DemiBold
                font.letterSpacing: 0.8
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: root.rowHeight
                radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                color: Theme.cardInset
                border.width: 0

                Text {
                    anchors.fill: parent
                    anchors.leftMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                    anchors.rightMargin: Math.round(Theme.spaceSM * Theme.uiScale)
                    verticalAlignment: Text.AlignVCenter
                    text: root.recordDirLabel()
                    color: Theme.fgSoft
                    font.family: Theme.fontFamily
                    font.pixelSize: root.captionPx
                    font.weight: Font.DemiBold
                    elide: Text.ElideLeft
                }
            }

            Rectangle {
                id: recordPickDirButton
                Layout.preferredWidth: Math.round(62 * Theme.uiScale)
                Layout.preferredHeight: root.rowHeight
                radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                color: recordPickDirMouse.containsMouse ? Theme.cardBgHover : Theme.cardInset
                border.width: 0

                Behavior on color { ColorAnimation { duration: 120 } }

                Text {
                    anchors.centerIn: parent
                    text: "󰉋 Dir"
                    color: Theme.fgSoft
                    font.family: Theme.fontFamily
                    font.pixelSize: root.captionPx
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
            font.pixelSize: root.captionPx
            font.weight: Font.DemiBold
            elide: Text.ElideRight
            maximumLineCount: 1
        }

        // Last recording quick-action strip
        CaptureLastRecordStrip {
            rowHeight: root.rowHeight
            segmentRadius: root.segmentRadius
            captionPx: root.captionPx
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
                    ? root.ctaInk(Theme.urgent)
                    : root.ctaInk(Theme.accent)
                font.family: Theme.fontFamily
                font.pixelSize: root.captionPx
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
