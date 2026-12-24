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

    property bool active: false
    property var captureItems: []
    property int cardGap: 0

    readonly property int gap: captureTabRoot.cardGap > 0
        ? captureTabRoot.cardGap
        : Math.round(Theme.spaceXL * Theme.uiScale)
    readonly property int pad: Math.round(18 * Theme.uiScale)
    readonly property real unit: Theme.uiScale
    readonly property int controlHeight: Math.round((Theme.space2XL + Theme.spaceXS) * Theme.uiScale)
    readonly property int labelWidth: Math.round((Theme.space3XL + Theme.spaceLG) * Theme.uiScale)
    readonly property int segmentPad: Math.round(Theme.spaceXS * 0.75 * Theme.uiScale)
    readonly property int segmentRadius: Math.max(0, Math.round(Theme.radiusSmall * Theme.uiScale))
    readonly property int headerHeight: Math.round(Theme.space2XL * Theme.uiScale)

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
        { value: "region", label: "󰩭 Region" },
        { value: "full", label: "󰍹 Full" }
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
    readonly property var scanModeOptions: [
        { value: "ocr", label: "󰊄 OCR" },
        { value: "qr", label: "󰐲 QR" }
    ]
    readonly property var ocrLangOptions: [
        { value: "jpn+eng", label: "󰗊 jpn+eng" },
        { value: "eng", label: "󰗊 eng" },
        { value: "jpn", label: "󰗊 jpn" }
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
                        font.pixelSize: Math.round(Theme.fontSubtitle * Theme.uiScale)
                    }

                    Text {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        text: "SCREENSHOT"
                        color: Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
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
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0.8
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: captureTabRoot.controlHeight
                        radius: Math.round(Theme.radiusPill * Theme.uiScale)
                        color: Qt.rgba(0, 0, 0, 0.38)
                        border.width: 0

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: captureTabRoot.segmentPad
                            spacing: 0

                            Repeater {
                                model: captureTabRoot.shotModeOptions
                                delegate: Rectangle {
                                    id: shotModeSeg
                                    required property var modelData
                                    readonly property bool selected: ControlCenterService.shotMode === shotModeSeg.modelData.value

                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    Layout.minimumWidth: 0
                                    radius: captureTabRoot.segmentRadius
                                    color: shotModeSeg.selected
                                        ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, shotModeMouse.containsMouse ? 0.30 : 0.22)
                                        : (shotModeMouse.containsMouse ? Theme.cardBgHover : "transparent")
                                    border.width: 0

                                    Behavior on color { ColorAnimation { duration: 120 } }

                                    Text {
                                        anchors.centerIn: parent
                                        text: shotModeSeg.modelData.label
                                        color: shotModeSeg.selected ? Theme.fgSoft : Theme.subtextDim
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                        font.weight: Font.DemiBold
                                        elide: Text.ElideRight
                                    }

                                    MouseArea {
                                        id: shotModeMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: ControlCenterService.shotMode = shotModeSeg.modelData.value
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
                        text: "DELAY"
                        color: Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0.8
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: captureTabRoot.controlHeight
                        radius: Math.round(Theme.radiusPill * Theme.uiScale)
                        color: Qt.rgba(0, 0, 0, 0.38)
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
                                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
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
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0.8
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: captureTabRoot.controlHeight
                        radius: Math.round(Theme.radiusPill * Theme.uiScale)
                        color: Qt.rgba(0, 0, 0, 0.38)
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
                                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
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
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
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
            property bool formatMenuOpen: false
            property bool fpsMenuOpen: false

            z: recordCard.formatMenuOpen || recordCard.fpsMenuOpen ? 5 : 0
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
                        text: "󰑊"
                        color: Theme.accent
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(Theme.fontSubtitle * Theme.uiScale)
                    }

                    Text {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        text: "RECORD"
                        color: Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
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
                            font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                            font.weight: Font.Bold
                        }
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
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0.8
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: captureTabRoot.controlHeight
                        radius: Math.round(Theme.radiusPill * Theme.uiScale)
                        color: Qt.rgba(0, 0, 0, 0.38)
                        border.width: 0

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: captureTabRoot.segmentPad
                            spacing: 0

                            Repeater {
                                model: captureTabRoot.recordModeOptions
                                delegate: Rectangle {
                                    id: recModeSeg
                                    required property var modelData
                                    readonly property bool selected: ControlCenterService.recordMode === recModeSeg.modelData.value

                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    Layout.minimumWidth: 0
                                    radius: captureTabRoot.segmentRadius
                                    color: recModeSeg.selected
                                        ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, recModeMouse.containsMouse ? 0.30 : 0.22)
                                        : (recModeMouse.containsMouse ? Theme.cardBgHover : "transparent")
                                    border.width: 0

                                    Behavior on color { ColorAnimation { duration: 120 } }

                                    Text {
                                        anchors.centerIn: parent
                                        text: recModeSeg.modelData.label
                                        color: recModeSeg.selected ? Theme.fgSoft : Theme.subtextDim
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                        font.weight: Font.DemiBold
                                        elide: Text.ElideRight
                                    }

                                    MouseArea {
                                        id: recModeMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: ControlCenterService.recordMode = recModeSeg.modelData.value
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
                        text: "AUDIO"
                        color: Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0.8
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: captureTabRoot.controlHeight
                        radius: Math.round(Theme.radiusPill * Theme.uiScale)
                        color: Qt.rgba(0, 0, 0, 0.38)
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
                                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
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

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(Theme.spaceSM * captureTabRoot.unit)

                    Rectangle {
                        id: fpsButton
                        Layout.fillWidth: true
                        Layout.preferredHeight: captureTabRoot.controlHeight
                        radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                        color: fpsButtonMouse.containsMouse || recordCard.fpsMenuOpen
                            ? Theme.cardBgHover
                            : Qt.rgba(0, 0, 0, 0.38)
                        border.width: 0

                        Behavior on color { ColorAnimation { duration: 120 } }

                        Text {
                            anchors.fill: parent
                            anchors.leftMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                            anchors.rightMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                            verticalAlignment: Text.AlignVCenter
                            text: Number(ControlCenterService.recordFps) + " fps ▾"
                            color: Theme.fgSoft
                            font.family: Theme.fontFamily
                            font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }

                        MouseArea {
                            id: fpsButtonMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                const next = !recordCard.fpsMenuOpen;
                                recordCard.fpsMenuOpen = next;
                                if (next) recordCard.formatMenuOpen = false;
                            }
                        }
                    }

                    Rectangle {
                        id: formatButton
                        Layout.fillWidth: true
                        Layout.preferredHeight: captureTabRoot.controlHeight
                        radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                        color: formatButtonMouse.containsMouse || recordCard.formatMenuOpen
                            ? Theme.cardBgHover
                            : Qt.rgba(0, 0, 0, 0.38)
                        border.width: 0

                        Behavior on color { ColorAnimation { duration: 120 } }

                        Text {
                            anchors.fill: parent
                            anchors.leftMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                            anchors.rightMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                            verticalAlignment: Text.AlignVCenter
                            text: ControlCenterService.recordFormat.toUpperCase() + " ▾"
                            color: Theme.fgSoft
                            font.family: Theme.fontFamily
                            font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }

                        MouseArea {
                            id: formatButtonMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                const next = !recordCard.formatMenuOpen;
                                recordCard.formatMenuOpen = next;
                                if (next) recordCard.fpsMenuOpen = false;
                            }
                        }
                    }
                }

                Item { Layout.fillHeight: true }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.round(Theme.space3XL * Theme.uiScale)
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
                        text: ControlCenterService.isRecording ? "󰓛 Stop" : "󰑊 Record"
                        color: ControlCenterService.isRecording
                            ? captureTabRoot.ctaInk(Theme.urgent)
                            : captureTabRoot.ctaInk(Theme.accent)
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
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
                        font.pixelSize: Math.round(Theme.fontSubtitle * Theme.uiScale)
                    }

                    Text {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        text: "COLOR PICKER"
                        color: Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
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

                                Layout.fillWidth: true
                                Layout.preferredHeight: Math.round(Theme.space3XL * 3 * Theme.uiScale)

                                Rectangle {
                                    id: swatchBox
                                    anchors.top: parent.top
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    width: Math.round(Theme.space3XL * 2 * Theme.uiScale)
                                    height: width
                                    radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                                    color: swatchSlot.filled ? swatchSlot.hex : Qt.rgba(0, 0, 0, 0.28)
                                    border.width: 0
                                    scale: swatchMouse.containsMouse && swatchSlot.filled ? 1.06 : 1.0

                                    Behavior on scale { NumberAnimation { duration: 120 } }
                                }

                                Text {
                                    anchors.top: swatchBox.bottom
                                    anchors.topMargin: Math.round(Theme.spaceXS * Theme.uiScale)
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: swatchSlot.filled ? swatchSlot.hex : ""
                                    color: swatchMouse.containsMouse ? Theme.accent : Theme.subtextDim
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                    font.weight: Font.DemiBold
                                }

                                MouseArea {
                                    id: swatchMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    enabled: swatchSlot.filled
                                    cursorShape: swatchSlot.filled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                    onClicked: ControlCenterService.copyColor(swatchSlot.hex)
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
                        font.pixelSize: Math.round(Theme.fontSubtitle * Theme.uiScale)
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
                            font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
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

        // ── Bottom-Right: C6-7 OCR / QR Scan ──
        Rectangle {
            id: scanCard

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
                        font.pixelSize: Math.round(Theme.fontSubtitle * Theme.uiScale)
                    }

                    Text {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        text: "SCAN"
                        color: Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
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
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0.8
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: captureTabRoot.controlHeight
                        radius: Math.round(Theme.radiusPill * Theme.uiScale)
                        color: Qt.rgba(0, 0, 0, 0.38)
                        border.width: 0

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: captureTabRoot.segmentPad
                            spacing: 0

                            Repeater {
                                model: captureTabRoot.scanModeOptions
                                delegate: Rectangle {
                                    id: scanModeSeg
                                    required property var modelData
                                    readonly property bool selected: ControlCenterService.scanMode === scanModeSeg.modelData.value

                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    Layout.minimumWidth: 0
                                    radius: captureTabRoot.segmentRadius
                                    color: scanModeSeg.selected
                                        ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, scanModeMouse.containsMouse ? 0.30 : 0.22)
                                        : (scanModeMouse.containsMouse ? Theme.cardBgHover : "transparent")
                                    border.width: 0

                                    Behavior on color { ColorAnimation { duration: 120 } }

                                    Text {
                                        anchors.centerIn: parent
                                        text: scanModeSeg.modelData.label
                                        color: scanModeSeg.selected ? Theme.fgSoft : Theme.subtextDim
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                        font.weight: Font.DemiBold
                                        elide: Text.ElideRight
                                    }

                                    MouseArea {
                                        id: scanModeMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: ControlCenterService.scanMode = scanModeSeg.modelData.value
                                    }
                                }
                            }
                        }
                    }
                }

                RowLayout {
                    visible: ControlCenterService.scanMode === "ocr"
                    Layout.fillWidth: true
                    spacing: Math.round(Theme.spaceSM * captureTabRoot.unit)

                    Text {
                        Layout.preferredWidth: captureTabRoot.labelWidth
                        Layout.alignment: Qt.AlignVCenter
                        text: "LANG"
                        color: Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0.8
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: captureTabRoot.controlHeight
                        radius: Math.round(Theme.radiusPill * Theme.uiScale)
                        color: Qt.rgba(0, 0, 0, 0.38)
                        border.width: 0

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: captureTabRoot.segmentPad
                            spacing: 0

                            Repeater {
                                model: captureTabRoot.ocrLangOptions
                                delegate: Rectangle {
                                    id: ocrLangSeg
                                    required property var modelData
                                    readonly property bool selected: ControlCenterService.ocrLang === ocrLangSeg.modelData.value

                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    Layout.minimumWidth: 0
                                    radius: captureTabRoot.segmentRadius
                                    color: ocrLangSeg.selected
                                        ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, ocrLangMouse.containsMouse ? 0.30 : 0.22)
                                        : (ocrLangMouse.containsMouse ? Theme.cardBgHover : "transparent")
                                    border.width: 0

                                    Behavior on color { ColorAnimation { duration: 120 } }

                                    Text {
                                        anchors.centerIn: parent
                                        text: ocrLangSeg.modelData.label
                                        color: ocrLangSeg.selected ? Theme.fgSoft : Theme.subtextDim
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                        font.weight: Font.DemiBold
                                        elide: Text.ElideRight
                                    }

                                    MouseArea {
                                        id: ocrLangMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: ControlCenterService.ocrLang = ocrLangSeg.modelData.value
                                    }
                                }
                            }
                        }
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: ControlCenterService.scanMode === "qr"
                        ? "Select a region containing a QR code"
                        : "Select a screen region to copy extracted text"
                    color: Theme.subtextDim
                    font.family: Theme.fontFamily
                    font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                    elide: Text.ElideRight
                }

                Item { Layout.fillHeight: true }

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
                        text: "󰐲 Scan Region"
                        color: captureTabRoot.ctaInk(Theme.accent)
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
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
                    Layout.preferredHeight: Math.round((Theme.space3XL + Theme.space2XL) * Theme.uiScale)
                    radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                    color: Qt.rgba(1, 1, 1, 0.03)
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
                            font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                            wrapMode: Text.Wrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                            verticalAlignment: Text.AlignVCenter
                        }

                        Rectangle {
                            visible: ControlCenterService.lastScanText.length > 0
                            Layout.preferredWidth: scanCopyLabel.implicitWidth + Math.round(Theme.spaceMD * 2 * Theme.uiScale)
                            Layout.preferredHeight: Math.round(Theme.spaceXL * Theme.uiScale)
                            Layout.alignment: Qt.AlignVCenter
                            radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                            color: scanCopyMouse.pressed ? Theme.cardBgPressed : (scanCopyMouse.containsMouse ? Theme.cardBgHover : Qt.rgba(1, 1, 1, 0.04))
                            border.width: 0

                            Behavior on color { ColorAnimation { duration: 120 } }

                            Text {
                                id: scanCopyLabel
                                anchors.centerIn: parent
                                text: "󰆏 Copy"
                                color: scanCopyMouse.containsMouse ? Theme.accent : Theme.subtextDim
                                font.family: Theme.fontFamily
                                font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                font.weight: Font.DemiBold
                            }

                            MouseArea {
                                id: scanCopyMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: ControlCenterService.copyScanText()
                            }
                        }
                    }
                }
            }
        }
    }

    // Outside-click catcher for the Record format/FPS dropdowns.
    MouseArea {
        anchors.fill: parent
        visible: recordCard.formatMenuOpen || recordCard.fpsMenuOpen
        z: 10
        onClicked: {
            recordCard.formatMenuOpen = false;
            recordCard.fpsMenuOpen = false;
        }
    }

    // Floating borderless format dropdown menu.
    Rectangle {
        id: formatMenu

        readonly property point anchorPoint: {
            const rootW = captureTabRoot.width;
            const rootH = captureTabRoot.height;
            const buttonW = formatButton.width;
            const buttonH = formatButton.height;
            void rootW; void rootH; void buttonW;
            return formatButton.mapToItem(captureTabRoot, 0, buttonH + Math.round(Theme.spaceXS * Theme.uiScale));
        }

        visible: recordCard.formatMenuOpen
        z: 20
        x: formatMenu.anchorPoint.x
        y: formatMenu.anchorPoint.y
        width: formatButton.width
        height: captureTabRoot.recordFormatOptions.length * captureTabRoot.controlHeight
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
                    Layout.preferredHeight: captureTabRoot.controlHeight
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
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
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

    // Floating borderless FPS dropdown menu.
    Rectangle {
        id: fpsMenu

        readonly property point anchorPoint: {
            const buttonW = fpsButton.width;
            const buttonH = fpsButton.height;
            void buttonW;
            return fpsButton.mapToItem(captureTabRoot, 0, buttonH + Math.round(Theme.spaceXS * Theme.uiScale));
        }

        visible: recordCard.fpsMenuOpen
        z: 20
        x: fpsMenu.anchorPoint.x
        y: fpsMenu.anchorPoint.y
        width: fpsButton.width
        height: captureTabRoot.recordFpsOptions.length * captureTabRoot.controlHeight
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
                    Layout.preferredHeight: captureTabRoot.controlHeight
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
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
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
}
