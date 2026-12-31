import QtQuick
import QtQuick.Layouts
import "../../../services"

Rectangle {
    id: notifyDrawer
    required property var host

    function saveCustomSoundPath() {
        var p = soundPathInput.text.trim();
        ControlCenterService.timeNotifySoundPath = p;
        soundPathInput.text = p;
        ControlCenterService.saveConfig();
    }

    function selectSoundPreset(path) {
        ControlCenterService.timeNotifySoundPath = path;
        soundPathInput.text = path;
        ControlCenterService.saveConfig();
    }
    anchors.fill: parent
    visible: host.notifyDrawerOpen
    radius: Math.round(Theme.radiusSmall * Theme.uiScale)
    color: Theme.cardInset
    border.width: 0

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Math.round(Theme.spaceSM * Theme.uiScale)
        spacing: Math.round(Theme.spaceXS * Theme.uiScale)

        // Sound toggle + Test action
        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(Theme.spaceMD * Theme.uiScale)

            Text {
                text: "Sound"
                color: Theme.subtextDim
                font.family: Theme.fontFamily
                font.pixelSize: host.captionPx
                font.weight: Font.DemiBold
            }

            Rectangle {
                Layout.preferredWidth: Math.round(58 * Theme.uiScale)
                Layout.preferredHeight: Math.round(26 * Theme.uiScale)
                Layout.alignment: Qt.AlignVCenter
                radius: Math.round(Theme.radiusPill * Theme.uiScale)
                color: ControlCenterService.timeNotifySound
                    ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, soundToggleMouse.containsMouse ? 0.26 : 0.16)
                    : (soundToggleMouse.pressed
                        ? Theme.cardBgPressed
                        : (soundToggleMouse.containsMouse ? Theme.cardBgHover : Theme.cardInset))
                border.width: 0

                Behavior on color { ColorAnimation { duration: Theme.hoverDuration } }

                Text {
                    anchors.centerIn: parent
                    text: ControlCenterService.timeNotifySound ? "ON" : "OFF"
                    color: ControlCenterService.timeNotifySound ? Theme.accent : Theme.subtextDim
                    font.family: Theme.fontFamily
                    font.pixelSize: host.captionPx
                    font.weight: Font.DemiBold
                }

                MouseArea {
                    id: soundToggleMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        ControlCenterService.timeNotifySound = !ControlCenterService.timeNotifySound;
                        ControlCenterService.saveConfig();
                    }
                }
            }

            Item { Layout.fillWidth: true }

            Rectangle {
                Layout.preferredWidth: toolsTestLabel.implicitWidth + Math.round(Theme.spaceMD * 2 * Theme.uiScale)
                Layout.preferredHeight: Math.round(26 * Theme.uiScale)
                Layout.alignment: Qt.AlignVCenter
                radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                color: toolsTestMouse.containsMouse
                    ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.14)
                    : Theme.cardBg
                border.width: 0
                scale: toolsTestMouse.pressed ? 0.985 : 1.0

                Behavior on color { ColorAnimation { duration: Theme.hoverDuration } }
                Behavior on scale { NumberAnimation { duration: Theme.pressDuration } }

                Text {
                    id: toolsTestLabel
                    anchors.centerIn: parent
                    text: "󰕾 Test"
                    color: toolsTestMouse.containsMouse ? Theme.accent : Theme.fgSoft
                    font.family: Theme.fontFamily
                    font.pixelSize: host.captionPx
                    font.weight: Font.DemiBold
                }

                MouseArea {
                    id: toolsTestMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ControlCenterService.testTimeNotification()
                }
            }
        }

        // Sound preset segmented control
        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(Theme.spaceXS * Theme.uiScale)

            Text {
                text: "Preset"
                color: Theme.subtextDim
                font.family: Theme.fontFamily
                font.pixelSize: host.captionPx
                font.weight: Font.DemiBold
            }

            Repeater {
                model: [
                    { label: "Complete", path: "/usr/share/sounds/freedesktop/stereo/complete.oga" },
                    { label: "Alarm", path: "/usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga" },
                    { label: "Bell", path: "/usr/share/sounds/freedesktop/stereo/bell.oga" },
                    { label: "Message", path: "/usr/share/sounds/freedesktop/stereo/message.oga" }
                ]
                delegate: Rectangle {
                    id: soundPresetPill
                    required property var modelData
                    readonly property bool selected: ControlCenterService.timeNotifySoundPath === soundPresetPill.modelData.path

                    Layout.preferredWidth: soundPresetLabel.implicitWidth + Math.round(Theme.spaceMD * 2 * Theme.uiScale)
                    Layout.preferredHeight: Math.round(26 * Theme.uiScale)
                    Layout.alignment: Qt.AlignVCenter
                    radius: Math.round(Theme.radiusPill * Theme.uiScale)
                    color: soundPresetPill.selected
                        ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, soundPresetMouse.containsMouse ? 0.26 : 0.16)
                        : (soundPresetMouse.containsMouse
                            ? Theme.cardBgHover
                            : "transparent")
                    border.width: 0

                    Behavior on color { ColorAnimation { duration: Theme.hoverDuration } }

                    Text {
                        id: soundPresetLabel
                        anchors.centerIn: parent
                        text: soundPresetPill.modelData.label
                        color: soundPresetPill.selected ? Theme.fgSoft : Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: host.captionPx
                        font.weight: Font.DemiBold
                    }

                    MouseArea {
                        id: soundPresetMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: notifyDrawer.selectSoundPreset(soundPresetPill.modelData.path)
                    }
                }
            }

            Item { Layout.fillWidth: true }
        }

        // Style + custom sound path
        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(Theme.spaceSM * Theme.uiScale)

            Text {
                text: "Style"
                color: Theme.subtextDim
                font.family: Theme.fontFamily
                font.pixelSize: host.captionPx
                font.weight: Font.DemiBold
            }

            RowLayout {
                spacing: Math.round(Theme.spaceXS * Theme.uiScale)

                Repeater {
                    model: [
                        { label: "Normal", value: "normal" },
                        { label: "Urgent", value: "urgent" },
                        { label: "Persistent", value: "persistent" }
                    ]
                    delegate: Rectangle {
                        id: stylePill
                        required property var modelData
                        readonly property bool selected: ControlCenterService.timeNotifyStyle === stylePill.modelData.value

                        Layout.preferredWidth: styleLabel.implicitWidth + Math.round(Theme.spaceMD * 2 * Theme.uiScale)
                        Layout.preferredHeight: Math.round(26 * Theme.uiScale)
                        Layout.alignment: Qt.AlignVCenter
                        radius: Math.round(Theme.radiusPill * Theme.uiScale)
                        color: stylePill.selected
                            ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, styleMouse.containsMouse ? 0.26 : 0.16)
                            : (styleMouse.containsMouse
                                ? Theme.cardBgHover
                                : "transparent")
                        border.width: 0

                        Behavior on color { ColorAnimation { duration: Theme.hoverDuration } }

                        Text {
                            id: styleLabel
                            anchors.centerIn: parent
                            text: stylePill.modelData.label
                            color: stylePill.selected ? Theme.fgSoft : Theme.subtextDim
                            font.family: Theme.fontFamily
                            font.pixelSize: host.captionPx
                            font.weight: Font.DemiBold
                        }

                        MouseArea {
                            id: styleMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                ControlCenterService.timeNotifyStyle = stylePill.modelData.value;
                                ControlCenterService.saveConfig();
                            }
                        }
                    }
                }
            }

            Item { Layout.fillWidth: true }
        }

        // Optional custom sound path (press Enter or blur to save)
        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(Theme.spaceXS * Theme.uiScale)

            Text {
                text: "Path"
                color: Theme.subtextDim
                font.family: Theme.fontFamily
                font.pixelSize: host.captionPx
                font.weight: Font.DemiBold
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.round(26 * Theme.uiScale)
                Layout.alignment: Qt.AlignVCenter
                radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                color: Theme.cardInset
                border.width: 0

                TextInput {
                    id: soundPathInput
                    anchors.fill: parent
                    anchors.leftMargin: Math.round(Theme.spaceSM * Theme.uiScale)
                    anchors.rightMargin: Math.round(Theme.spaceSM * Theme.uiScale)
                    verticalAlignment: TextInput.AlignVCenter
                    text: ControlCenterService.timeNotifySoundPath
                    color: Theme.fgSoft
                    selectionColor: Theme.accent
                    selectedTextColor: Theme.fgSoft
                    font.family: Theme.fontFamily
                    font.pixelSize: host.captionPx
                    clip: true
                    selectByMouse: true

                    onAccepted: {
                        notifyDrawer.saveCustomSoundPath();
                        focus = false;
                    }
                    onActiveFocusChanged: {
                        if (!activeFocus) notifyDrawer.saveCustomSoundPath();
                    }
                }
            }
        }
    }

    Connections {
        target: ControlCenterService
        function onTimeNotifySoundPathChanged() {
            if (!soundPathInput.activeFocus)
                soundPathInput.text = ControlCenterService.timeNotifySoundPath;
        }
    }
}
