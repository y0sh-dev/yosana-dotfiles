import QtQuick
import Quickshell
import "../../services"

Rectangle {
    id: groupRoot
    property var group: null
    signal toggleRequested(string key)
    signal clearRequested(string key)
    signal activated(int id)
    signal dismissed(int id)
    signal actionInvoked(int id, string identifier)

    readonly property string relTime: {
        if (NotificationService.clockTick >= 0)
            return NotificationService.relativeTime(group.latest.timestamp);
        return "now";
    }

    readonly property bool collapsedGroup: group.count >= 2 && !group.expanded
    readonly property int stackPeekSpace: collapsedGroup
        ? Math.round(8 * Theme.uiScale) : 0

    width: parent ? parent.width : 0
    implicitHeight: groupColumn.implicitHeight + stackPeekSpace
    radius: Math.round(12 * Theme.uiScale)
    color: "transparent"
    border.width: 0

    Rectangle {
        visible: groupRoot.collapsedGroup
        x: Math.round(6 * Theme.uiScale)
        y: groupColumn.implicitHeight - Math.round(2 * Theme.uiScale)
        width: parent.width - Math.round(12 * Theme.uiScale)
        height: Math.round(6 * Theme.uiScale)
        radius: Math.round(10 * Theme.uiScale)
        color: Theme.cardInset
        opacity: 0.55
        border.width: 0
    }

    Rectangle {
        visible: groupRoot.collapsedGroup
        x: Math.round(12 * Theme.uiScale)
        y: groupColumn.implicitHeight + Math.round(1 * Theme.uiScale)
        width: parent.width - Math.round(24 * Theme.uiScale)
        height: Math.round(6 * Theme.uiScale)
        radius: Math.round(10 * Theme.uiScale)
        color: Theme.cardInset
        opacity: 0.3
        border.width: 0
    }

    Column {
        id: groupColumn
        width: parent.width
        spacing: Math.round(6 * Theme.uiScale)

        Rectangle {
            id: groupHeader
            visible: groupRoot.group.count >= 2
            width: parent.width
            height: Math.round(46 * Theme.uiScale)
            radius: Math.round(12 * Theme.uiScale)
            color: groupHeaderMouse.containsMouse ? Theme.cardBgHover : Theme.cardBg
            border.width: 0
            Behavior on color {
                ColorAnimation {
                    duration: Theme.hoverDuration
                    easing.type: Easing.OutCubic
                }
            }

            MouseArea {
                id: groupHeaderMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: groupRoot.toggleRequested(groupRoot.group.key)
            }

            Item {
                id: groupHeaderLeading
                anchors.left: parent.left
                anchors.leftMargin: Math.round(14 * Theme.uiScale)
                anchors.right: groupHeaderTrailing.left
                anchors.rightMargin: Math.round(8 * Theme.uiScale)
                anchors.verticalCenter: parent.verticalCenter
                height: Math.round(24 * Theme.uiScale)

                Rectangle {
                    id: groupCriticalDot
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.round(6 * Theme.uiScale)
                    height: width
                    radius: width / 2
                    color: Theme.urgent
                    border.width: 0
                    visible: groupRoot.group.hasCritical
                }

                Text {
                    id: groupKeyLabel
                    anchors.left: groupCriticalDot.visible ? groupCriticalDot.right : parent.left
                    anchors.leftMargin: groupCriticalDot.visible
                        ? Math.round(6 * Theme.uiScale) : 0
                    anchors.right: groupCountPill.left
                    anchors.rightMargin: Math.round(6 * Theme.uiScale)
                    anchors.verticalCenter: parent.verticalCenter
                    text: groupRoot.group.key
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                    color: Theme.fgSoft
                    elide: Text.ElideRight
                }

                Rectangle {
                    id: groupCountPill
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: groupCountLabel.implicitWidth + Math.round(12 * Theme.uiScale)
                    height: Math.round(22 * Theme.uiScale)
                    radius: Math.round(7 * Theme.uiScale)
                    color: Theme.cardInset
                    border.width: 0

                    Text {
                        id: groupCountLabel
                        anchors.centerIn: parent
                        text: String(groupRoot.group.count)
                        font.family: Theme.fontFamily
                        font.pixelSize: 13
                        font.weight: Font.Bold
                        font.features: ({ "tnum": 1 })
                        color: Theme.subtextDim
                    }
                }
            }

            Item {
                id: groupHeaderTrailing
                anchors.right: parent.right
                anchors.rightMargin: Math.round(10 * Theme.uiScale)
                anchors.verticalCenter: parent.verticalCenter
                width: groupTimeLabel.implicitWidth
                    + Math.round(8 * Theme.uiScale)
                    + groupChevronLabel.implicitWidth
                    + Math.round(8 * Theme.uiScale)
                    + groupClearButton.width
                height: Math.round(24 * Theme.uiScale)

                Text {
                    id: groupTimeLabel
                    anchors.right: groupChevronLabel.left
                    anchors.rightMargin: Math.round(8 * Theme.uiScale)
                    anchors.verticalCenter: parent.verticalCenter
                    text: groupRoot.relTime
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                    font.features: ({ "tnum": 1 })
                    color: Theme.subtextDim
                }

                Text {
                    id: groupChevronLabel
                    anchors.right: groupClearButton.left
                    anchors.rightMargin: Math.round(8 * Theme.uiScale)
                    anchors.verticalCenter: parent.verticalCenter
                    text: groupRoot.group.expanded ? "󰅀" : "󰅂"
                    font.family: Theme.fontFamily
                    font.pixelSize: 16
                    color: groupHeaderMouse.containsMouse ? Theme.fgSoft : Theme.subtextDim
                    Behavior on color {
                        ColorAnimation {
                            duration: Theme.hoverDuration
                            easing.type: Easing.OutCubic
                        }
                    }
                }

                Rectangle {
                    id: groupClearButton
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.round(22 * Theme.uiScale)
                    height: Math.round(22 * Theme.uiScale)
                    radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                    color: groupClearMouse.pressed ? Theme.cardBgPressed
                        : groupClearMouse.containsMouse ? Theme.cardBgHover : "transparent"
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
                        color: groupClearMouse.containsMouse ? Theme.fgSoft : Theme.subtextDim
                        Behavior on color {
                            ColorAnimation {
                                duration: Theme.hoverDuration
                                easing.type: Easing.OutCubic
                            }
                        }
                    }

                    MouseArea {
                        id: groupClearMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: groupRoot.clearRequested(groupRoot.group.key)
                    }
                }
            }
        }

        Rectangle {
            visible: groupRoot.group.count >= 2 && !groupRoot.group.expanded
            width: parent.width
            height: previewContent.implicitHeight + Math.round(20 * Theme.uiScale)
            radius: Math.round(12 * Theme.uiScale)
            color: Theme.cardBg
            border.width: 0

            Column {
                id: previewContent
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.leftMargin: Math.round(16 * Theme.uiScale)
                anchors.rightMargin: Math.round(14 * Theme.uiScale)
                anchors.topMargin: Math.round(10 * Theme.uiScale)
                spacing: Math.round(3 * Theme.uiScale)

                Text {
                    width: parent.width
                    text: groupRoot.group.latest.summary || ""
                    visible: text.length > 0
                    font.family: Theme.fontFamily
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                    color: Theme.fgSoft
                    elide: Text.ElideRight
                    maximumLineCount: 1
                }

                Text {
                    width: parent.width
                    text: groupRoot.group.latest.body || ""
                    visible: text.length > 0
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                    color: Theme.subtextDim
                    elide: Text.ElideRight
                    maximumLineCount: 1
                }
            }
        }

        Item {
            visible: groupRoot.group.count >= 2 && groupRoot.group.expanded
            width: parent.width
            height: visible ? groupItemsColumn.implicitHeight : 0

            Rectangle {
                x: Math.round(6 * Theme.uiScale)
                y: 0
                width: 2
                height: groupItemsColumn.implicitHeight
                radius: 1
                color: Theme.subtextDim
                opacity: 0.65
                border.width: 0
            }

            Column {
                id: groupItemsColumn
                x: Math.round(14 * Theme.uiScale)
                width: parent.width - x
                spacing: Math.round(6 * Theme.uiScale)

                Repeater {
                    model: groupRoot.group.items

                    delegate: NotificationCard {
                        entry: modelData
                        isGroupedItem: true
                        onActivated: (id) => groupRoot.activated(id)
                        onDismissed: (id) => groupRoot.dismissed(id)
                        onActionInvoked: (id, identifier) => groupRoot.actionInvoked(id, identifier)
                    }
                }
            }
        }
    }
}
