import QtQuick
import QtQuick.Layouts
import "../../services"

// TOOLS tab: asymmetric countdown timer hero + utility stack.
RowLayout {
    id: toolsTabRoot

    property bool active: false
    property var utilityItems: []
    property int cardGap: 0
    property int cardPadding: 0
    property var timerPresets: []
    property int timerPresetMinutes: 25
    property bool timerRunning: false
    property bool timerVisible: false
    property string timerText: "00:00"

    signal timerPresetSelected(int minutes)
    signal timerToggled()
    signal timerResetRequested()

    visible: active
    spacing: toolsTabRoot.cardGap

    // Left hero: Countdown Timer card
    Rectangle {
        id: toolsTimerCard
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.preferredWidth: Math.round(760 * Theme.uiScale)
        radius: Math.round(Theme.radiusWindow * Theme.uiScale)
        color: Qt.rgba(1, 1, 1, 0.045)
        border.width: 0

        ColumnLayout {
            id: toolsTimerInner
            anchors.fill: parent
            anchors.margins: Math.round(Theme.space2XL * Theme.uiScale)
            spacing: Math.round(Theme.spaceXL * Theme.uiScale)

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
                text: toolsTabRoot.timerText
                color: toolsTabRoot.timerRunning
                    ? Theme.accent
                    : (toolsTabRoot.timerVisible ? Theme.fgSoft : Theme.subtext)
                font.family: Theme.fontFamily
                font.pixelSize: Math.round(72 * Theme.uiScale)
                font.weight: Font.Bold
                font.letterSpacing: Math.round(2 * Theme.uiScale)
            }

            Item { Layout.fillHeight: true }

            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                Repeater {
                    model: toolsTabRoot.timerPresets
                    delegate: Rectangle {
                        id: toolsPresetPill
                        required property var modelData
                        readonly property bool selected: toolsTabRoot.timerPresetMinutes === toolsPresetPill.modelData

                        Layout.preferredWidth: toolsPresetLabel.implicitWidth + Math.round(Theme.spaceMD * 2 * Theme.uiScale)
                        Layout.preferredHeight: Math.round(34 * Theme.uiScale)
                        Layout.alignment: Qt.AlignVCenter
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
                            enabled: !toolsTabRoot.timerRunning
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: toolsTabRoot.timerPresetSelected(toolsPresetPill.modelData)
                        }
                    }
                }

                Item { Layout.fillWidth: true }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(Theme.spaceMD * Theme.uiScale)

                Rectangle {
                    Layout.preferredWidth: toolsStartLabel.implicitWidth + Math.round(Theme.space2XL * Theme.uiScale)
                    Layout.preferredHeight: Math.round(38 * Theme.uiScale)
                    Layout.alignment: Qt.AlignVCenter
                    radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                    color: toolsStartMouse.containsMouse
                        ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.14)
                        : (toolsTabRoot.timerRunning
                            ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.10)
                            : Qt.rgba(1, 1, 1, 0.045))
                    border.width: 0

                    Behavior on color { ColorAnimation { duration: 120 } }

                    Text {
                        id: toolsStartLabel
                        anchors.centerIn: parent
                        text: toolsTabRoot.timerRunning ? "Pause" : "Start"
                        color: toolsTabRoot.timerRunning || toolsStartMouse.containsMouse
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
                        onClicked: toolsTabRoot.timerToggled()
                    }
                }

                Rectangle {
                    Layout.preferredWidth: toolsResetLabel.implicitWidth + Math.round(Theme.space2XL * Theme.uiScale)
                    Layout.preferredHeight: Math.round(38 * Theme.uiScale)
                    Layout.alignment: Qt.AlignVCenter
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
                        onClicked: toolsTabRoot.timerResetRequested()
                    }
                }

                Item { Layout.fillWidth: true }
            }
        }
    }

    // Right stack: compact utility rows
    ColumnLayout {
        Layout.preferredWidth: Math.round(420 * Theme.uiScale)
        Layout.fillHeight: true
        spacing: Math.round(Theme.spaceMD * Theme.uiScale)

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
            model: toolsTabRoot.utilityItems
            delegate: Rectangle {
                id: utilityRow
                required property var modelData

                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredHeight: Math.round(96 * Theme.uiScale)
                radius: Math.round(Theme.radiusWindow * Theme.uiScale)
                color: utilityMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(1, 1, 1, 0.045)
                border.width: 0

                Behavior on color { ColorAnimation { duration: 120 } }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: toolsTabRoot.cardPadding
                    anchors.rightMargin: toolsTabRoot.cardPadding
                    spacing: Math.round(Theme.spaceMD * Theme.uiScale)

                    Text {
                        text: utilityRow.modelData.icon
                        color: utilityMouse.containsMouse ? Theme.accent : Theme.subtext
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(Theme.fontTitle * Theme.uiScale)
                        Layout.alignment: Qt.AlignVCenter
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: Math.round(Theme.spaceXS * Theme.uiScale)

                        Text {
                            Layout.fillWidth: true
                            text: utilityRow.modelData.title
                            color: utilityMouse.containsMouse ? Theme.accent : Theme.fgSoft
                            font.family: Theme.fontFamily
                            font.pixelSize: Math.round(Theme.fontBody * Theme.uiScale)
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }

                        Text {
                            Layout.fillWidth: true
                            text: ControlCenterService.subtitleFor(utilityRow.modelData.id)
                            color: Theme.subtextDim
                            font.family: Theme.fontFamily
                            font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                            elide: Text.ElideRight
                        }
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
}
