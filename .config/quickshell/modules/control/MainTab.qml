import QtQuick
import QtQuick.Layouts
import "../../services"

// MAIN landing tab: FOCUS strip, CAPTURE/SYSTEM Bento deck, and inline TIMER bar.
Item {
    id: mainTabRoot

    property bool active: false
    property var modeItems: []
    property var bentoGroups: []
    property int cardPadding: 0
    property int cardGap: 0
    property int timerCollapsedHeight: 0
    property int timerExpandedHeight: 0
    property bool timerExpanded: false
    property bool timerVisible: false
    property string timerText: "00:00"
    property int timerPresetMinutes: 25
    property var timerPresets: []
    property bool timerRunning: false

    signal timerExpandedToggled()
    signal timerPresetSelected(int minutes)
    signal timerToggled()
    signal timerResetRequested()

    visible: active

    ColumnLayout {
        anchors.fill: parent
        spacing: mainTabRoot.cardGap

        // Layer 1: FOCUS strip
        Rectangle {
            visible: mainTabRoot.modeItems.length > 0
            Layout.fillWidth: true
            Layout.preferredHeight: Math.round(148 * Theme.uiScale)
            radius: Math.round(Theme.radiusWindow * Theme.uiScale)
            color: Qt.rgba(1, 1, 1, 0.045)
            border.width: 0

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: mainTabRoot.cardPadding
                spacing: Math.round(Theme.spaceMD * Theme.uiScale)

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
                    Layout.fillHeight: true
                    spacing: Math.round(Theme.spaceMD * Theme.uiScale)

                    Repeater {
                        model: mainTabRoot.modeItems
                        delegate: Rectangle {
                            id: modeTile
                            required property var modelData
                            readonly property bool active: ControlCenterService.isActive(modeTile.modelData.id)

                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                            color: modeTile.active
                                ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, modeMouse.containsMouse ? 0.22 : 0.16)
                                : (modeMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(1, 1, 1, 0.045))
                            border.width: 0

                            Behavior on color { ColorAnimation { duration: 120 } }

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: Math.round(Theme.spaceMD * Theme.uiScale)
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
            visible: mainTabRoot.bentoGroups.length > 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: mainTabRoot.cardGap

            Repeater {
                model: mainTabRoot.bentoGroups
                delegate: Rectangle {
                    id: groupCard
                    required property var modelData

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: Math.round(Theme.radiusWindow * Theme.uiScale)
                    color: Qt.rgba(1, 1, 1, 0.045)
                    border.width: 0

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: mainTabRoot.cardPadding
                        spacing: Math.round(Theme.spaceMD * Theme.uiScale)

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
                                Layout.fillHeight: true
                                Layout.preferredHeight: Math.round(46 * Theme.uiScale)
                                radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                                color: actionRow.recAlert
                                    ? Qt.rgba(Theme.urgent.r, Theme.urgent.g, Theme.urgent.b, 0.16)
                                    : (actionMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.055) : "transparent")
                                border.width: 0

                                Behavior on color { ColorAnimation { duration: 120 } }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                                    anchors.rightMargin: Math.round(Theme.spaceMD * Theme.uiScale)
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
                                        spacing: Math.round(Theme.spaceXS * Theme.uiScale)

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

        // Reserve the collapsed TIMER bar strip at the bottom
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: mainTabRoot.timerCollapsedHeight
        }
    }

    // Layer 3: Quiet inline TIMER bar; expanded drawer overlays upward inside fixed pane
    Rectangle {
        id: inlineTimerCard
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: mainTabRoot.timerExpanded ? mainTabRoot.timerExpandedHeight : mainTabRoot.timerCollapsedHeight
        radius: Math.round(Theme.radiusWindow * Theme.uiScale)
        color: Theme.panelBgSoft
        border.width: 0
        clip: true
        z: 2

        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: Qt.rgba(1, 1, 1, 0.045)
            border.width: 0
        }

        ColumnLayout {
            id: inlineTimerInner
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.leftMargin: mainTabRoot.cardPadding
            anchors.rightMargin: mainTabRoot.cardPadding
            anchors.topMargin: Math.round(Theme.spaceLG * Theme.uiScale)
            spacing: Math.round(Theme.spaceSM * Theme.uiScale)

            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.round(24 * Theme.uiScale)
                spacing: Math.round(Theme.spaceMD * Theme.uiScale)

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
                    text: mainTabRoot.timerText
                    color: mainTabRoot.timerVisible ? Theme.accent : Theme.subtext
                    font.family: Theme.fontFamily
                    font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                    font.weight: Font.DemiBold
                    Layout.alignment: Qt.AlignVCenter
                }

                Item { Layout.fillWidth: true }

                Rectangle {
                    Layout.preferredWidth: Math.round(32 * Theme.uiScale)
                    Layout.preferredHeight: Math.round(24 * Theme.uiScale)
                    Layout.alignment: Qt.AlignVCenter
                    radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                    color: inlineToggleMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.055) : "transparent"
                    border.width: 0

                    Text {
                        anchors.centerIn: parent
                        text: mainTabRoot.timerExpanded ? "v" : ">"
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
                        onClicked: mainTabRoot.timerExpandedToggled()
                    }
                }
            }

            RowLayout {
                visible: mainTabRoot.timerExpanded
                Layout.fillWidth: true
                Layout.preferredHeight: Math.round(30 * Theme.uiScale)
                spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                Repeater {
                    model: mainTabRoot.timerPresets
                    delegate: Rectangle {
                        id: inlinePresetPill
                        required property var modelData
                        readonly property bool selected: mainTabRoot.timerPresetMinutes === inlinePresetPill.modelData

                        Layout.preferredWidth: inlinePresetLabel.implicitWidth + Math.round(Theme.spaceMD * 2 * Theme.uiScale)
                        Layout.preferredHeight: Math.round(28 * Theme.uiScale)
                        Layout.alignment: Qt.AlignVCenter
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
                            enabled: !mainTabRoot.timerRunning
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: mainTabRoot.timerPresetSelected(inlinePresetPill.modelData)
                        }
                    }
                }

                Item { Layout.fillWidth: true }

                Rectangle {
                    Layout.preferredWidth: inlineStartLabel.implicitWidth + Math.round(Theme.spaceLG * Theme.uiScale)
                    Layout.preferredHeight: Math.round(28 * Theme.uiScale)
                    Layout.alignment: Qt.AlignVCenter
                    radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                    color: inlineStartMouse.containsMouse
                        ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.14)
                        : "transparent"
                    border.width: 0

                    Text {
                        id: inlineStartLabel
                        anchors.centerIn: parent
                        text: mainTabRoot.timerRunning ? "Pause" : "Start"
                        color: mainTabRoot.timerRunning || inlineStartMouse.containsMouse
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
                        onClicked: mainTabRoot.timerToggled()
                    }
                }

                Rectangle {
                    Layout.preferredWidth: inlineResetLabel.implicitWidth + Math.round(Theme.spaceLG * Theme.uiScale)
                    Layout.preferredHeight: Math.round(28 * Theme.uiScale)
                    Layout.alignment: Qt.AlignVCenter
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
                        onClicked: mainTabRoot.timerResetRequested()
                    }
                }
            }
        }
    }
}
