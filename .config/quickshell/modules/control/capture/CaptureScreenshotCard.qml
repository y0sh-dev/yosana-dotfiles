pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../../../services"
import "."

Rectangle {
    id: root

    property alias shotModeButton: shotModeButton
    property alias shotMonitorButton: shotMonitorBtn
    property alias shotWindowButton: shotWindowButton
    property bool shotModeMenuOpen: false
    property bool shotMonitorMenuOpen: false
    property bool shotWindowMenuOpen: false

    property int pad: 0
    property real unit: Theme.uiScale
    property int controlHeight: Math.round(30 * Theme.uiScale)
    property int labelWidth: Math.round((Theme.space3XL + Theme.spaceLG) * Theme.uiScale)
    property int segmentPad: Math.round(Theme.spaceXS * 0.75 * Theme.uiScale)
    property int segmentRadius: Math.max(0, Math.round(Theme.radiusSmall * Theme.uiScale))
    property int headerHeight: Math.round(26 * Theme.uiScale)
    property int captionPx: Math.max(12, Math.round((Theme.fontCaption + 1) * Theme.uiScale))
    property int subtitlePx: Math.max(12, Math.round((Theme.fontSubtitle + 1) * Theme.uiScale))
    property var shotModeOptions: []
    property var shotDelayOptions: []
    property var shotOutputOptions: []

    signal menuRequested(string key, Item button, bool wanted)

    function ctaInk(bg) {
        return Theme.relativeLuminance(bg) > 0.35 ? "#0b0e14" : "#f0f4f8";
    }

    function currentShotModeLabel() {
        for (let i = 0; i < root.shotModeOptions.length; ++i) {
            if (root.shotModeOptions[i].value === ControlCenterService.shotMode)
                return root.shotModeOptions[i].label;
        }
        return ControlCenterService.shotMode;
    }

    function currentShotMonitorLabel() {
        if (ControlCenterService.shotMonitor === "")
            return "Default";
        var list = ControlCenterService.recordMonitors || [];
        for (let i = 0; i < list.length; ++i) {
            if (list[i] && list[i].name === ControlCenterService.shotMonitor)
                return list[i].label || list[i].name;
        }
        return ControlCenterService.shotMonitor;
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

    radius: Math.round(Theme.radiusWindow * Theme.uiScale)
    color: Theme.cardBg
    border.width: 0

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: root.pad
        anchors.rightMargin: root.pad
        anchors.topMargin: Math.max(0, root.pad - Math.round(5 * Theme.uiScale))
        anchors.bottomMargin: root.pad
        spacing: Math.round(Theme.spaceSM * root.unit)

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: root.headerHeight
            spacing: Math.round(Theme.spaceSM * root.unit)

            Text {
                Layout.alignment: Qt.AlignVCenter
                text: "󰄀"
                color: Theme.accent
                font.family: Theme.fontFamily
                font.pixelSize: root.subtitlePx
            }

            Text {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                text: "SCREENSHOT"
                color: Theme.subtextDim
                font.family: Theme.fontFamily
                font.pixelSize: root.captionPx
                font.weight: Font.DemiBold
                font.letterSpacing: 1.2
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(Theme.spaceSM * root.unit)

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
                id: shotModeButton
                labelText: root.currentShotModeLabel()
                menuOpen: root.shotModeMenuOpen
                captionPx: root.captionPx
                buttonHeight: root.controlHeight
                Layout.preferredWidth: Math.round(148 * Theme.uiScale)
                onClicked: {
                    const next = !root.shotModeMenuOpen;
                    root.menuRequested("shotMode", shotModeButton, next);
                }
            }

            Text {
                visible: ControlCenterService.shotMode === "monitor"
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
                id: shotMonitorBtn
                visible: ControlCenterService.shotMode === "monitor"
                labelText: root.currentShotMonitorLabel()
                menuOpen: root.shotMonitorMenuOpen
                captionPx: root.captionPx
                buttonHeight: root.controlHeight
                Layout.fillWidth: true
                onClicked: {
                    const next = !root.shotMonitorMenuOpen;
                    root.menuRequested("shotMonitor", shotMonitorBtn, next);
                }
            }

            Text {
                visible: ControlCenterService.shotMode === "window"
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
                id: shotWindowButton
                visible: ControlCenterService.shotMode === "window"
                labelText: root.currentShotWindowLabel()
                menuOpen: root.shotWindowMenuOpen
                captionPx: root.captionPx
                buttonHeight: root.controlHeight
                Layout.fillWidth: true
                onClicked: {
                    const next = !root.shotWindowMenuOpen;
                    root.menuRequested("shotWindow", shotWindowButton, next);
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(Theme.spaceSM * root.unit)

            Text {
                Layout.preferredWidth: root.labelWidth
                Layout.alignment: Qt.AlignVCenter
                text: "DELAY"
                color: Theme.subtextDim
                font.family: Theme.fontFamily
                font.pixelSize: root.captionPx
                font.weight: Font.DemiBold
                font.letterSpacing: 0.8
            }

            CaptureSegmentedControl {
                Layout.fillWidth: true
                options: root.shotDelayOptions
                selectedValue: ControlCenterService.shotDelay
                itemHeight: root.controlHeight
                segmentPad: root.segmentPad
                segmentRadius: root.segmentRadius
                captionPx: root.captionPx
                onOptionSelected: function(value) { ControlCenterService.shotDelay = value; }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(Theme.spaceSM * root.unit)

            Text {
                Layout.preferredWidth: root.labelWidth
                Layout.alignment: Qt.AlignVCenter
                text: "OUTPUT"
                color: Theme.subtextDim
                font.family: Theme.fontFamily
                font.pixelSize: root.captionPx
                font.weight: Font.DemiBold
                font.letterSpacing: 0.8
            }

            CaptureSegmentedControl {
                Layout.fillWidth: true
                options: root.shotOutputOptions
                selectedValue: ControlCenterService.shotOutput
                itemHeight: root.controlHeight
                segmentPad: root.segmentPad
                segmentRadius: root.segmentRadius
                captionPx: root.captionPx
                onOptionSelected: function(value) { ControlCenterService.shotOutput = value; }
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
                color: root.ctaInk(Theme.accent)
                font.family: Theme.fontFamily
                font.pixelSize: root.captionPx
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
