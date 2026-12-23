import QtQuick
import QtQuick.Layouts
import "../../services"

// CAPTURE tab: borderless 2x2 Bento studio (Screenshot, Record, Color, Scan).
GridLayout {
    id: captureTabRoot

    property bool active: false
    property var captureItems: []
    property int cardGap: 0

    readonly property int gap: captureTabRoot.cardGap > 0
        ? captureTabRoot.cardGap
        : Math.round(Theme.spaceXL * Theme.uiScale)
    readonly property int pad: Math.round(18 * Theme.uiScale)
    readonly property real unit: Theme.uiScale

    readonly property var shotModeOptions: [
        { value: "region", label: "Region" },
        { value: "window", label: "Window" },
        { value: "full", label: "Full" }
    ]
    readonly property var shotDelayOptions: [
        { value: 0, label: "0s" },
        { value: 3, label: "3s" },
        { value: 5, label: "5s" },
        { value: 10, label: "10s" }
    ]
    readonly property var shotOutputOptions: [
        { value: "copy", label: "Copy" },
        { value: "edit", label: "Edit" },
        { value: "save", label: "Save" }
    ]
    readonly property var recordModeOptions: [
        { value: "region", label: "Region" },
        { value: "full", label: "Full" }
    ]
    readonly property var recordAudioOptions: [
        { value: "off", label: "Off" },
        { value: "system", label: "System" },
        { value: "mic", label: "Mic" }
    ]
    readonly property var recordFpsOptions: [
        { value: 30, label: "30 FPS" },
        { value: 60, label: "60 FPS" }
    ]
    readonly property var recordFormatOptions: [
        { value: "mp4", label: "MP4" },
        { value: "webm", label: "WEBM" },
        { value: "gif", label: "GIF" }
    ]
    readonly property var scanModeOptions: [
        { value: "ocr", label: "OCR" },
        { value: "qr", label: "QR" }
    ]
    readonly property var ocrLangOptions: [
        { value: "jpn+eng", label: "jpn+eng" },
        { value: "eng", label: "eng" },
        { value: "jpn", label: "jpn" }
    ]

    visible: active
    columns: 2
    columnSpacing: captureTabRoot.gap
    rowSpacing: captureTabRoot.gap

    // ── Top-Left: C1 Screenshot ──
    Rectangle {
        id: shotCard

        Layout.fillWidth: true
        Layout.fillHeight: true
        radius: Math.round(Theme.radiusWindow * Theme.uiScale)
        color: Qt.rgba(1, 1, 1, 0.045)
        border.width: 0

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: captureTabRoot.pad
            spacing: Math.round(Theme.spaceSM * captureTabRoot.unit)

            Text {
                Layout.fillWidth: true
                text: "SCREENSHOT"
                color: Theme.subtextDim
                font.family: Theme.fontFamily
                font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                font.weight: Font.DemiBold
                font.letterSpacing: 1.2
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(Theme.spaceSM * captureTabRoot.unit)

                Text {
                    Layout.preferredWidth: Math.round(46 * Theme.uiScale)
                    Layout.alignment: Qt.AlignVCenter
                    text: "MODE"
                    color: Theme.subtextDim
                    font.family: Theme.fontFamily
                    font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                    font.weight: Font.DemiBold
                    font.letterSpacing: 0.8
                }

                Repeater {
                    model: captureTabRoot.shotModeOptions
                    delegate: Rectangle {
                        id: shotModePill
                        required property var modelData
                        readonly property bool selected: ControlCenterService.shotMode === shotModePill.modelData.value

                        Layout.preferredWidth: shotModeLabel.implicitWidth + Math.round(Theme.spaceMD * 2 * Theme.uiScale)
                        Layout.preferredHeight: Math.round(26 * Theme.uiScale)
                        Layout.alignment: Qt.AlignVCenter
                        radius: Math.round(Theme.radiusPill * Theme.uiScale)
                        color: shotModePill.selected
                            ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.16)
                            : (shotModeMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.055) : "transparent")
                        border.width: 0

                        Behavior on color { ColorAnimation { duration: 120 } }

                        Text {
                            id: shotModeLabel
                            anchors.centerIn: parent
                            text: shotModePill.modelData.label
                            color: shotModePill.selected ? Theme.fgSoft : Theme.subtext
                            font.family: Theme.fontFamily
                            font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                            font.weight: Font.DemiBold
                        }

                        MouseArea {
                            id: shotModeMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ControlCenterService.shotMode = shotModePill.modelData.value
                        }
                    }
                }

                Item { Layout.fillWidth: true }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(Theme.spaceSM * captureTabRoot.unit)

                Text {
                    Layout.preferredWidth: Math.round(46 * Theme.uiScale)
                    Layout.alignment: Qt.AlignVCenter
                    text: "DELAY"
                    color: Theme.subtextDim
                    font.family: Theme.fontFamily
                    font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                    font.weight: Font.DemiBold
                    font.letterSpacing: 0.8
                }

                Repeater {
                    model: captureTabRoot.shotDelayOptions
                    delegate: Rectangle {
                        id: shotDelayPill
                        required property var modelData
                        readonly property bool selected: ControlCenterService.shotDelay === shotDelayPill.modelData.value

                        Layout.preferredWidth: shotDelayLabel.implicitWidth + Math.round(Theme.spaceMD * 2 * Theme.uiScale)
                        Layout.preferredHeight: Math.round(26 * Theme.uiScale)
                        Layout.alignment: Qt.AlignVCenter
                        radius: Math.round(Theme.radiusPill * Theme.uiScale)
                        color: shotDelayPill.selected
                            ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.16)
                            : (shotDelayMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.055) : "transparent")
                        border.width: 0

                        Behavior on color { ColorAnimation { duration: 120 } }

                        Text {
                            id: shotDelayLabel
                            anchors.centerIn: parent
                            text: shotDelayPill.modelData.label
                            color: shotDelayPill.selected ? Theme.fgSoft : Theme.subtext
                            font.family: Theme.fontFamily
                            font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                            font.weight: Font.DemiBold
                        }

                        MouseArea {
                            id: shotDelayMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ControlCenterService.shotDelay = shotDelayPill.modelData.value
                        }
                    }
                }

                Item { Layout.fillWidth: true }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(Theme.spaceSM * captureTabRoot.unit)

                Text {
                    Layout.preferredWidth: Math.round(46 * Theme.uiScale)
                    Layout.alignment: Qt.AlignVCenter
                    text: "OUTPUT"
                    color: Theme.subtextDim
                    font.family: Theme.fontFamily
                    font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                    font.weight: Font.DemiBold
                    font.letterSpacing: 0.8
                }

                Repeater {
                    model: captureTabRoot.shotOutputOptions
                    delegate: Rectangle {
                        id: shotOutputPill
                        required property var modelData
                        readonly property bool selected: ControlCenterService.shotOutput === shotOutputPill.modelData.value

                        Layout.preferredWidth: shotOutputLabel.implicitWidth + Math.round(Theme.spaceMD * 2 * Theme.uiScale)
                        Layout.preferredHeight: Math.round(26 * Theme.uiScale)
                        Layout.alignment: Qt.AlignVCenter
                        radius: Math.round(Theme.radiusPill * Theme.uiScale)
                        color: shotOutputPill.selected
                            ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.16)
                            : (shotOutputMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.055) : "transparent")
                        border.width: 0

                        Behavior on color { ColorAnimation { duration: 120 } }

                        Text {
                            id: shotOutputLabel
                            anchors.centerIn: parent
                            text: shotOutputPill.modelData.label
                            color: shotOutputPill.selected ? Theme.fgSoft : Theme.subtext
                            font.family: Theme.fontFamily
                            font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                            font.weight: Font.DemiBold
                        }

                        MouseArea {
                            id: shotOutputMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ControlCenterService.shotOutput = shotOutputPill.modelData.value
                        }
                    }
                }

                Item { Layout.fillWidth: true }
            }

            Item { Layout.fillHeight: true }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.round(32 * Theme.uiScale)
                radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, shotCaptureMouse.containsMouse ? 0.22 : 0.15)
                border.width: 0

                Behavior on color { ColorAnimation { duration: 120 } }

                Text {
                    anchors.centerIn: parent
                    text: "Capture"
                    color: Theme.accent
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
        property bool detailsOpen: false

        Layout.fillWidth: true
        Layout.fillHeight: true
        radius: Math.round(Theme.radiusWindow * Theme.uiScale)
        color: Qt.rgba(1, 1, 1, 0.045)
        border.width: 0

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: captureTabRoot.pad
            spacing: Math.round(Theme.spaceXS * captureTabRoot.unit)

            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(Theme.spaceSM * captureTabRoot.unit)

                Text {
                    Layout.fillWidth: true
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
                    Layout.preferredHeight: Math.round(22 * Theme.uiScale)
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
                    Layout.preferredWidth: Math.round(46 * Theme.uiScale)
                    Layout.alignment: Qt.AlignVCenter
                    text: "MODE"
                    color: Theme.subtextDim
                    font.family: Theme.fontFamily
                    font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                    font.weight: Font.DemiBold
                    font.letterSpacing: 0.8
                }

                Repeater {
                    model: captureTabRoot.recordModeOptions
                    delegate: Rectangle {
                        id: recModePill
                        required property var modelData
                        readonly property bool selected: ControlCenterService.recordMode === recModePill.modelData.value

                        Layout.preferredWidth: recModeLabel.implicitWidth + Math.round(Theme.spaceMD * 2 * Theme.uiScale)
                        Layout.preferredHeight: Math.round(26 * Theme.uiScale)
                        Layout.alignment: Qt.AlignVCenter
                        radius: Math.round(Theme.radiusPill * Theme.uiScale)
                        color: recModePill.selected
                            ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.16)
                            : (recModeMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.055) : "transparent")
                        border.width: 0

                        Behavior on color { ColorAnimation { duration: 120 } }

                        Text {
                            id: recModeLabel
                            anchors.centerIn: parent
                            text: recModePill.modelData.label
                            color: recModePill.selected ? Theme.fgSoft : Theme.subtext
                            font.family: Theme.fontFamily
                            font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                            font.weight: Font.DemiBold
                        }

                        MouseArea {
                            id: recModeMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ControlCenterService.recordMode = recModePill.modelData.value
                        }
                    }
                }

                Item { Layout.fillWidth: true }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(Theme.spaceSM * captureTabRoot.unit)

                Text {
                    Layout.preferredWidth: Math.round(46 * Theme.uiScale)
                    Layout.alignment: Qt.AlignVCenter
                    text: "AUDIO"
                    color: Theme.subtextDim
                    font.family: Theme.fontFamily
                    font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                    font.weight: Font.DemiBold
                    font.letterSpacing: 0.8
                }

                Repeater {
                    model: captureTabRoot.recordAudioOptions
                    delegate: Rectangle {
                        id: recAudioPill
                        required property var modelData
                        readonly property bool selected: ControlCenterService.recordAudio === recAudioPill.modelData.value

                        Layout.preferredWidth: recAudioLabel.implicitWidth + Math.round(Theme.spaceMD * 2 * Theme.uiScale)
                        Layout.preferredHeight: Math.round(26 * Theme.uiScale)
                        Layout.alignment: Qt.AlignVCenter
                        radius: Math.round(Theme.radiusPill * Theme.uiScale)
                        color: recAudioPill.selected
                            ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.16)
                            : (recAudioMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.055) : "transparent")
                        border.width: 0

                        Behavior on color { ColorAnimation { duration: 120 } }

                        Text {
                            id: recAudioLabel
                            anchors.centerIn: parent
                            text: recAudioPill.modelData.label
                            color: recAudioPill.selected ? Theme.fgSoft : Theme.subtext
                            font.family: Theme.fontFamily
                            font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                            font.weight: Font.DemiBold
                        }

                        MouseArea {
                            id: recAudioMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ControlCenterService.recordAudio = recAudioPill.modelData.value
                        }
                    }
                }

                Item { Layout.fillWidth: true }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.round(24 * Theme.uiScale)
                radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                color: recordDetailMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.035) : "transparent"
                border.width: 0

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Math.round(Theme.spaceXS * Theme.uiScale)
                    spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                    Text {
                        text: recordCard.detailsOpen ? "v" : ">"
                        color: recordDetailMouse.containsMouse ? Theme.accent : Theme.subtext
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                        font.weight: Font.Bold
                    }

                    Text {
                        Layout.fillWidth: true
                        text: ControlCenterService.recordFps + " FPS · " + ControlCenterService.recordFormat.toUpperCase()
                        color: recordDetailMouse.containsMouse ? Theme.accent : Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                }

                MouseArea {
                    id: recordDetailMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: recordCard.detailsOpen = !recordCard.detailsOpen
                }
            }

            RowLayout {
                visible: recordCard.detailsOpen
                Layout.fillWidth: true
                spacing: Math.round(Theme.spaceSM * captureTabRoot.unit)

                Text {
                    Layout.preferredWidth: Math.round(46 * Theme.uiScale)
                    Layout.alignment: Qt.AlignVCenter
                    text: "FPS"
                    color: Theme.subtextDim
                    font.family: Theme.fontFamily
                    font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                    font.weight: Font.DemiBold
                    font.letterSpacing: 0.8
                }

                Repeater {
                    model: captureTabRoot.recordFpsOptions
                    delegate: Rectangle {
                        id: recFpsPill
                        required property var modelData
                        readonly property bool selected: ControlCenterService.recordFps === recFpsPill.modelData.value

                        Layout.preferredWidth: recFpsLabel.implicitWidth + Math.round(Theme.spaceMD * 2 * Theme.uiScale)
                        Layout.preferredHeight: Math.round(26 * Theme.uiScale)
                        Layout.alignment: Qt.AlignVCenter
                        radius: Math.round(Theme.radiusPill * Theme.uiScale)
                        color: recFpsPill.selected
                            ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.16)
                            : (recFpsMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.055) : "transparent")
                        border.width: 0

                        Behavior on color { ColorAnimation { duration: 120 } }

                        Text {
                            id: recFpsLabel
                            anchors.centerIn: parent
                            text: recFpsPill.modelData.label
                            color: recFpsPill.selected ? Theme.fgSoft : Theme.subtext
                            font.family: Theme.fontFamily
                            font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                            font.weight: Font.DemiBold
                        }

                        MouseArea {
                            id: recFpsMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ControlCenterService.recordFps = recFpsPill.modelData.value
                        }
                    }
                }

                Item { Layout.fillWidth: true }
            }

            RowLayout {
                visible: recordCard.detailsOpen
                Layout.fillWidth: true
                spacing: Math.round(Theme.spaceSM * captureTabRoot.unit)

                Text {
                    Layout.preferredWidth: Math.round(46 * Theme.uiScale)
                    Layout.alignment: Qt.AlignVCenter
                    text: "FORMAT"
                    color: Theme.subtextDim
                    font.family: Theme.fontFamily
                    font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                    font.weight: Font.DemiBold
                    font.letterSpacing: 0.8
                }

                Repeater {
                    model: captureTabRoot.recordFormatOptions
                    delegate: Rectangle {
                        id: recFormatPill
                        required property var modelData
                        readonly property bool selected: ControlCenterService.recordFormat === recFormatPill.modelData.value

                        Layout.preferredWidth: recFormatLabel.implicitWidth + Math.round(Theme.spaceMD * 2 * Theme.uiScale)
                        Layout.preferredHeight: Math.round(26 * Theme.uiScale)
                        Layout.alignment: Qt.AlignVCenter
                        radius: Math.round(Theme.radiusPill * Theme.uiScale)
                        color: recFormatPill.selected
                            ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.16)
                            : (recFormatMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.055) : "transparent")
                        border.width: 0

                        Behavior on color { ColorAnimation { duration: 120 } }

                        Text {
                            id: recFormatLabel
                            anchors.centerIn: parent
                            text: recFormatPill.modelData.label
                            color: recFormatPill.selected ? Theme.fgSoft : Theme.subtext
                            font.family: Theme.fontFamily
                            font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                            font.weight: Font.DemiBold
                        }

                        MouseArea {
                            id: recFormatMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ControlCenterService.recordFormat = recFormatPill.modelData.value
                        }
                    }
                }

                Item { Layout.fillWidth: true }
            }

            Item { Layout.fillHeight: true }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.round(32 * Theme.uiScale)
                radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                color: ControlCenterService.isRecording
                    ? Qt.rgba(Theme.urgent.r, Theme.urgent.g, Theme.urgent.b, recToggleMouse.containsMouse ? 0.22 : 0.15)
                    : Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, recToggleMouse.containsMouse ? 0.22 : 0.15)
                border.width: 0

                Behavior on color { ColorAnimation { duration: 120 } }

                Text {
                    anchors.centerIn: parent
                    text: ControlCenterService.isRecording ? "STOP" : "Start Record"
                    color: ControlCenterService.isRecording ? Theme.urgent : Theme.accent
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
        color: Qt.rgba(1, 1, 1, 0.045)
        border.width: 0

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: captureTabRoot.pad
            spacing: Math.round(Theme.spaceMD * captureTabRoot.unit)

            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(Theme.spaceSM * captureTabRoot.unit)

                Text {
                    Layout.fillWidth: true
                    text: "COLOR PICKER"
                    color: Theme.subtextDim
                    font.family: Theme.fontFamily
                    font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                    font.weight: Font.DemiBold
                    font.letterSpacing: 1.2
                }

                Rectangle {
                    Layout.preferredWidth: pickColorLabel.implicitWidth + Math.round(Theme.spaceXL * 2 * Theme.uiScale)
                    Layout.preferredHeight: Math.round(30 * Theme.uiScale)
                    Layout.alignment: Qt.AlignVCenter
                    radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                    color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, pickColorMouse.containsMouse ? 0.16 : 0.09)
                    border.width: 0

                    Behavior on color { ColorAnimation { duration: 120 } }

                    Text {
                        id: pickColorLabel
                        anchors.centerIn: parent
                        text: "Pick Color"
                        color: pickColorMouse.containsMouse ? Theme.accent : Theme.fgSoft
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

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                RowLayout {
                    visible: ControlCenterService.colorHistory.length > 0
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Math.round(Theme.spaceLG * captureTabRoot.unit)

                    Repeater {
                        model: ControlCenterService.colorHistory
                        delegate: Item {
                            id: swatchItem
                            required property string modelData

                            Layout.preferredWidth: Math.round(84 * Theme.uiScale)
                            Layout.preferredHeight: Math.round(96 * Theme.uiScale)

                            Rectangle {
                                id: swatchBox
                                anchors.top: parent.top
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: Math.round(64 * Theme.uiScale)
                                height: width
                                radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                                color: swatchItem.modelData
                                border.width: 0
                                scale: swatchMouse.containsMouse ? 1.05 : 1.0

                                Behavior on scale { NumberAnimation { duration: 120 } }
                            }

                            Text {
                                anchors.top: swatchBox.bottom
                                anchors.topMargin: Math.round(Theme.spaceSM * Theme.uiScale)
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: swatchItem.modelData
                                color: swatchMouse.containsMouse ? Theme.accent : Theme.subtextDim
                                font.family: Theme.fontFamily
                                font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                font.weight: Font.DemiBold
                            }

                            MouseArea {
                                id: swatchMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: ControlCenterService.copyColor(swatchItem.modelData)
                            }
                        }
                    }

                    Item { Layout.fillWidth: true }
                }

                Text {
                    visible: ControlCenterService.colorHistory.length === 0
                    anchors.centerIn: parent
                    text: "No colors picked yet"
                    color: Theme.subtextDim
                    font.family: Theme.fontFamily
                    font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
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
        color: Qt.rgba(1, 1, 1, 0.045)
        border.width: 0

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: captureTabRoot.pad
            spacing: Math.round(Theme.spaceXS * captureTabRoot.unit)

            Text {
                Layout.fillWidth: true
                text: "SCAN"
                color: Theme.subtextDim
                font.family: Theme.fontFamily
                font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                font.weight: Font.DemiBold
                font.letterSpacing: 1.2
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(Theme.spaceSM * captureTabRoot.unit)

                Text {
                    Layout.preferredWidth: Math.round(46 * Theme.uiScale)
                    Layout.alignment: Qt.AlignVCenter
                    text: "MODE"
                    color: Theme.subtextDim
                    font.family: Theme.fontFamily
                    font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                    font.weight: Font.DemiBold
                    font.letterSpacing: 0.8
                }

                Repeater {
                    model: captureTabRoot.scanModeOptions
                    delegate: Rectangle {
                        id: scanModePill
                        required property var modelData
                        readonly property bool selected: ControlCenterService.scanMode === scanModePill.modelData.value

                        Layout.preferredWidth: scanModeLabel.implicitWidth + Math.round(Theme.spaceMD * 2 * Theme.uiScale)
                        Layout.preferredHeight: Math.round(26 * Theme.uiScale)
                        Layout.alignment: Qt.AlignVCenter
                        radius: Math.round(Theme.radiusPill * Theme.uiScale)
                        color: scanModePill.selected
                            ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.16)
                            : (scanModeMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.055) : "transparent")
                        border.width: 0

                        Behavior on color { ColorAnimation { duration: 120 } }

                        Text {
                            id: scanModeLabel
                            anchors.centerIn: parent
                            text: scanModePill.modelData.label
                            color: scanModePill.selected ? Theme.fgSoft : Theme.subtext
                            font.family: Theme.fontFamily
                            font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                            font.weight: Font.DemiBold
                        }

                        MouseArea {
                            id: scanModeMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ControlCenterService.scanMode = scanModePill.modelData.value
                        }
                    }
                }

                Item { Layout.fillWidth: true }
            }

            RowLayout {
                visible: ControlCenterService.scanMode === "ocr"
                Layout.fillWidth: true
                spacing: Math.round(Theme.spaceSM * captureTabRoot.unit)

                Text {
                    Layout.preferredWidth: Math.round(46 * Theme.uiScale)
                    Layout.alignment: Qt.AlignVCenter
                    text: "LANG"
                    color: Theme.subtextDim
                    font.family: Theme.fontFamily
                    font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                    font.weight: Font.DemiBold
                    font.letterSpacing: 0.8
                }

                Repeater {
                    model: captureTabRoot.ocrLangOptions
                    delegate: Rectangle {
                        id: ocrLangPill
                        required property var modelData
                        readonly property bool selected: ControlCenterService.ocrLang === ocrLangPill.modelData.value

                        Layout.preferredWidth: ocrLangLabel.implicitWidth + Math.round(Theme.spaceMD * 2 * Theme.uiScale)
                        Layout.preferredHeight: Math.round(26 * Theme.uiScale)
                        Layout.alignment: Qt.AlignVCenter
                        radius: Math.round(Theme.radiusPill * Theme.uiScale)
                        color: ocrLangPill.selected
                            ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.16)
                            : (ocrLangMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.055) : "transparent")
                        border.width: 0

                        Behavior on color { ColorAnimation { duration: 120 } }

                        Text {
                            id: ocrLangLabel
                            anchors.centerIn: parent
                            text: ocrLangPill.modelData.label
                            color: ocrLangPill.selected ? Theme.fgSoft : Theme.subtext
                            font.family: Theme.fontFamily
                            font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                            font.weight: Font.DemiBold
                        }

                        MouseArea {
                            id: ocrLangMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ControlCenterService.ocrLang = ocrLangPill.modelData.value
                        }
                    }
                }

                Item { Layout.fillWidth: true }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.round(32 * Theme.uiScale)
                radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, scanActionMouse.containsMouse ? 0.22 : 0.15)
                border.width: 0

                Behavior on color { ColorAnimation { duration: 120 } }

                Text {
                    anchors.centerIn: parent
                    text: "Scan"
                    color: Theme.accent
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
                Layout.fillHeight: true
                radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                color: Qt.rgba(1, 1, 1, 0.03)
                border.width: 0

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: Math.round(Theme.spaceMD * Theme.uiScale)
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
                        maximumLineCount: 3
                        elide: Text.ElideRight
                        verticalAlignment: Text.AlignVCenter
                    }

                    Rectangle {
                        visible: ControlCenterService.lastScanText.length > 0
                        Layout.preferredWidth: scanCopyLabel.implicitWidth + Math.round(Theme.spaceMD * 2 * Theme.uiScale)
                        Layout.preferredHeight: Math.round(26 * Theme.uiScale)
                        Layout.alignment: Qt.AlignVCenter
                        radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                        color: scanCopyMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(1, 1, 1, 0.04)
                        border.width: 0

                        Behavior on color { ColorAnimation { duration: 120 } }

                        Text {
                            id: scanCopyLabel
                            anchors.centerIn: parent
                            text: "Copy"
                            color: scanCopyMouse.containsMouse ? Theme.accent : Theme.subtext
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
