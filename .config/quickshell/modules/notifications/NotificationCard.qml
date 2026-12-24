import QtQuick
import Quickshell
import "../../services"

Rectangle {
    id: historyCard
    property var entry: null
    property bool isGroupedItem: false
    signal activated(int id)
    signal dismissed(int id)
    signal actionInvoked(int id, string identifier)

    readonly property string relTime: {
        if (NotificationService.clockTick >= 0)
            return NotificationService.relativeTime(entry.timestamp);
        return "now";
    }

    width: parent ? parent.width : 0
    implicitHeight: historyContent.implicitHeight + Math.round(24 * Theme.uiScale)
    radius: Math.round(12 * Theme.uiScale)
    color: Theme.cardBg
    border.width: 0
    Behavior on color {
        ColorAnimation {
            duration: Theme.hoverDuration
            easing.type: Easing.OutCubic
        }
    }

    MouseArea {
        id: historyCardClick
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: historyCard.activated(historyCard.entry.id)
    }

    Rectangle {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.topMargin: Math.round(12 * Theme.uiScale)
        anchors.bottomMargin: Math.round(12 * Theme.uiScale)
        anchors.leftMargin: 6
        width: 2
        radius: 1
        color: Theme.urgent
        border.width: 0
        visible: historyCard.entry.urgency === "critical"
    }

    Column {
        id: historyContent
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.leftMargin: Math.round(16 * Theme.uiScale)
        anchors.rightMargin: Math.round(14 * Theme.uiScale)
        anchors.topMargin: Math.round(12 * Theme.uiScale)
        spacing: Math.round(6 * Theme.uiScale)

        Item {
            width: historyContent.width
            height: Math.round(24 * Theme.uiScale)

            Text {
                id: historyAppLabel
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: historyCard.entry.appName || "System"
                font.family: Theme.fontFamily
                font.pixelSize: 13
                font.weight: Font.Medium
                color: Theme.subtextDim
                elide: Text.ElideRight
                width: Math.min(
                    implicitWidth,
                    Math.max(0, parent.width
                        - historyTimeLabel.implicitWidth
                        - historyDismissButton.width
                        - Math.round(24 * Theme.uiScale)
                        - (historyCriticalDot.visible ? historyCriticalDot.width + Math.round(6 * Theme.uiScale) : 0))
                )
            }

            Rectangle {
                id: historyCriticalDot
                anchors.left: historyAppLabel.right
                anchors.leftMargin: Math.round(6 * Theme.uiScale)
                anchors.verticalCenter: parent.verticalCenter
                width: Math.round(6 * Theme.uiScale)
                height: width
                radius: width / 2
                color: Theme.urgent
                border.width: 0
                visible: historyCard.entry.urgency === "critical"
            }

            Text {
                id: historyTimeLabel
                anchors.right: historyDismissButton.left
                anchors.rightMargin: Math.round(8 * Theme.uiScale)
                anchors.verticalCenter: parent.verticalCenter
                text: historyCard.relTime
                font.family: Theme.fontFamily
                font.pixelSize: 13
                font.features: ({ "tnum": 1 })
                color: Theme.subtextDim
            }

            Rectangle {
                id: historyDismissButton
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: Math.round(22 * Theme.uiScale)
                height: Math.round(22 * Theme.uiScale)
                radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                color: historyDismissMouse.pressed ? Theme.cardBgPressed
                    : historyDismissMouse.containsMouse ? Theme.cardBgHover : "transparent"
                border.width: 0
                Behavior on color {
                    ColorAnimation {
                        duration: Theme.hoverDuration
                        easing.type: Easing.OutCubic
                    }
                }

                Text {
                    anchors.centerIn: parent
                    text: "󰅖"
                    font.family: Theme.fontFamily
                    font.pixelSize: 15
                    color: historyDismissMouse.containsMouse ? Theme.fgSoft : Theme.subtextDim
                    Behavior on color {
                        ColorAnimation {
                            duration: Theme.hoverDuration
                            easing.type: Easing.OutCubic
                        }
                    }
                }

                MouseArea {
                    id: historyDismissMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: historyCard.dismissed(historyCard.entry.id)
                }
            }
        }

        Row {
            id: historyBodyRow
            width: historyContent.width
            spacing: Math.round(10 * Theme.uiScale)

            Rectangle {
                id: historyThumbFrame
                width: Math.round(44 * Theme.uiScale)
                height: Math.round(44 * Theme.uiScale)
                radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                color: Theme.cardInset
                border.width: 0
                clip: true
                visible: (historyCard.entry.image || "").length > 0

                Image {
                    anchors.fill: parent
                    source: historyCard.entry.image || ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: true
                }
            }

            Column {
                width: historyThumbFrame.visible
                    ? historyBodyRow.width - historyThumbFrame.width - historyBodyRow.spacing
                    : historyBodyRow.width
                spacing: Math.round(3 * Theme.uiScale)

                Text {
                    width: parent.width
                    text: historyCard.entry.summary || ""
                    visible: text.length > 0
                    font.family: Theme.fontFamily
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                    color: Theme.fgSoft
                    wrapMode: Text.Wrap
                }

                Text {
                    width: parent.width
                    text: historyCard.entry.body || ""
                    visible: text.length > 0
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                    color: Theme.subtextDim
                    lineHeight: 1.25
                    wrapMode: Text.Wrap
                }
            }
        }

        Row {
            id: historyActionsRow
            width: historyContent.width
            spacing: Math.round(6 * Theme.uiScale)
            visible: (historyCard.entry.actions || []).length > 0

            Repeater {
                model: historyCard.entry.actions || []

                delegate: Rectangle {
                    id: historyActionPill
                    property var actionData: modelData

                    width: historyActionLabel.implicitWidth + Math.round(20 * Theme.uiScale)
                    height: Math.round(28 * Theme.uiScale)
                    radius: Math.round(8 * Theme.uiScale)
                    color: historyActionMouse.pressed ? Theme.cardBgPressed
                        : historyActionMouse.containsMouse ? Theme.cardBgHover : Theme.cardInset
                    border.width: 0
                    Behavior on color {
                        ColorAnimation {
                            duration: Theme.hoverDuration
                            easing.type: Easing.OutCubic
                        }
                    }

                    Text {
                        id: historyActionLabel
                        anchors.centerIn: parent
                        text: historyActionPill.actionData.text || historyActionPill.actionData.identifier || ""
                        font.family: Theme.fontFamily
                        font.pixelSize: 13
                        color: historyActionMouse.containsMouse ? Theme.fgSoft : Theme.subtextDim
                        Behavior on color {
                            ColorAnimation {
                                duration: Theme.hoverDuration
                                easing.type: Easing.OutCubic
                            }
                        }
                    }

                    MouseArea {
                        id: historyActionMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: historyCard.actionInvoked(
                            historyCard.entry.id,
                            historyActionPill.actionData.identifier
                        )
                    }
                }
            }
        }
    }
}
