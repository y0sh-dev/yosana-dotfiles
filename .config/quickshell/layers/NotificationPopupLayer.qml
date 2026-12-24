import QtQuick
import Quickshell
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: popupRoot

    WlrLayershell.namespace: "quickshell-notifications-popup"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusiveZone: -1
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    anchors {
        top: true
        right: true
    }

    margins {
        top: Math.round(58 * Theme.uiScale)
        right: 14
    }

    color: "transparent"
    implicitWidth: Math.round(360 * Theme.uiScale)
    implicitHeight: Math.max(1, toastColumn.implicitHeight)
    visible: NotificationService.popups.length > 0

    mask: Region {
        item: NotificationService.popups.length > 0 ? toastColumn : null
    }

    Column {
        id: toastColumn
        anchors.top: parent.top
        anchors.right: parent.right
        width: popupRoot.implicitWidth
        spacing: Math.round(8 * Theme.uiScale)

        Repeater {
            model: NotificationService.popups

            delegate: Rectangle {
                id: toastCard
                property var toastEntry: modelData

                width: toastColumn.width
                implicitHeight: toastContent.implicitHeight + Math.round(24 * Theme.uiScale)
                radius: Math.round(Theme.radiusWindow * Theme.uiScale)
                color: toastHover.hovered ? Theme.cardBg : Theme.panelBgSoft
                border.width: 0
                Behavior on color {
                    ColorAnimation {
                        duration: Theme.hoverDuration
                        easing.type: Easing.OutCubic
                    }
                }

                HoverHandler {
                    id: toastHover
                    onHoveredChanged: {
                        NotificationService.setPopupHovered(toastCard.toastEntry.id, hovered);
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: function(mouse) {
                        if (mouse.button === Qt.RightButton) {
                            NotificationService.dismissPopup(toastCard.toastEntry.id);
                            return;
                        }
                        const actions = toastCard.toastEntry.actions || [];
                        for (let i = 0; i < actions.length; i++) {
                            if (actions[i] && actions[i].identifier === "default") {
                                NotificationService.invokeAction(toastCard.toastEntry.id, "default");
                                return;
                            }
                        }
                        NotificationService.dismissPopup(toastCard.toastEntry.id);
                    }
                }

                // Subtle urgency accent bar only for critical notifications.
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
                    visible: toastCard.toastEntry.urgency === "critical"
                }

                Column {
                    id: toastContent
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.leftMargin: Math.round(16 * Theme.uiScale)
                    anchors.rightMargin: Math.round(14 * Theme.uiScale)
                    anchors.topMargin: Math.round(12 * Theme.uiScale)
                    spacing: Math.round(6 * Theme.uiScale)

                    Item {
                        width: toastContent.width
                        height: Math.round(24 * Theme.uiScale)

                        Text {
                            id: appLabel
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            text: toastCard.toastEntry.appName || "System"
                            font.family: Theme.fontFamily
                            font.pixelSize: 13
                            font.weight: Font.Medium
                            color: Theme.subtextDim
                            elide: Text.ElideRight
                            width: Math.min(
                                implicitWidth,
                                Math.max(0, parent.width
                                    - timeLabel.implicitWidth
                                    - dismissButton.width
                                    - Math.round(24 * Theme.uiScale)
                                    - (criticalDot.visible ? criticalDot.width + Math.round(6 * Theme.uiScale) : 0))
                            )
                        }

                        Rectangle {
                            id: criticalDot
                            anchors.left: appLabel.right
                            anchors.leftMargin: Math.round(6 * Theme.uiScale)
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.round(6 * Theme.uiScale)
                            height: width
                            radius: width / 2
                            color: Theme.urgent
                            border.width: 0
                            visible: toastCard.toastEntry.urgency === "critical"
                        }

                        Text {
                            id: timeLabel
                            anchors.right: dismissButton.left
                            anchors.rightMargin: Math.round(8 * Theme.uiScale)
                            anchors.verticalCenter: parent.verticalCenter
                            text: NotificationService.relativeTime(toastCard.toastEntry.timestamp)
                            font.family: Theme.fontFamily
                            font.pixelSize: 13
                            font.features: ({ "tnum": 1 })
                            color: Theme.subtextDim
                        }

                        Rectangle {
                            id: dismissButton
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.round(22 * Theme.uiScale)
                            height: Math.round(22 * Theme.uiScale)
                            radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                            color: dismissMouse.pressed ? Theme.cardBgPressed
                                : dismissMouse.containsMouse ? Theme.cardBgHover : "transparent"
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
                                color: dismissMouse.containsMouse ? Theme.fgSoft : Theme.subtextDim
                                Behavior on color {
                                    ColorAnimation {
                                        duration: Theme.hoverDuration
                                        easing.type: Easing.OutCubic
                                    }
                                }
                            }

                            MouseArea {
                                id: dismissMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: NotificationService.dismissPopup(toastCard.toastEntry.id)
                            }
                        }
                    }

                    Row {
                        id: bodyRow
                        width: toastContent.width
                        spacing: Math.round(10 * Theme.uiScale)

                        Rectangle {
                            id: thumbFrame
                            width: Math.round(44 * Theme.uiScale)
                            height: Math.round(44 * Theme.uiScale)
                            radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                            color: Theme.cardInset
                            border.width: 0
                            clip: true
                            visible: (toastCard.toastEntry.image || "").length > 0

                            Image {
                                anchors.fill: parent
                                source: toastCard.toastEntry.image || ""
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                cache: true
                            }
                        }

                        Column {
                            width: thumbFrame.visible ? bodyRow.width - thumbFrame.width - bodyRow.spacing : bodyRow.width
                            spacing: Math.round(3 * Theme.uiScale)

                            Text {
                                width: parent.width
                                text: toastCard.toastEntry.summary || ""
                                visible: text.length > 0
                                font.family: Theme.fontFamily
                                font.pixelSize: 14
                                font.weight: Font.DemiBold
                                color: Theme.fgSoft
                                wrapMode: Text.Wrap
                                maximumLineCount: 3
                                elide: Text.ElideRight
                            }

                            Text {
                                width: parent.width
                                text: toastCard.toastEntry.body || ""
                                visible: text.length > 0
                                font.family: Theme.fontFamily
                                font.pixelSize: 13
                                color: Theme.subtextDim
                                lineHeight: 1.25
                                wrapMode: Text.Wrap
                                maximumLineCount: 3
                                elide: Text.ElideRight
                            }
                        }
                    }

                    Row {
                        id: actionsRow
                        width: toastContent.width
                        spacing: Math.round(6 * Theme.uiScale)
                        visible: (toastCard.toastEntry.actions || []).length > 0

                        Repeater {
                            model: toastCard.toastEntry.actions || []

                            delegate: Rectangle {
                                id: actionPill
                                property var actionData: modelData

                                width: actionLabel.implicitWidth + Math.round(20 * Theme.uiScale)
                                height: Math.round(28 * Theme.uiScale)
                                radius: Math.round(8 * Theme.uiScale)
                                color: actionMouse.pressed ? Theme.cardBgPressed
                                    : actionMouse.containsMouse ? Theme.cardBgHover : Theme.cardBg
                                border.width: 0
                                Behavior on color {
                                    ColorAnimation {
                                        duration: Theme.hoverDuration
                                        easing.type: Easing.OutCubic
                                    }
                                }

                                Text {
                                    id: actionLabel
                                    anchors.centerIn: parent
                                    text: actionPill.actionData.text || actionPill.actionData.identifier || ""
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 13
                                    color: actionMouse.containsMouse ? Theme.fgSoft : Theme.subtextDim
                                    Behavior on color {
                                        ColorAnimation {
                                            duration: Theme.hoverDuration
                                            easing.type: Easing.OutCubic
                                        }
                                    }
                                }

                                MouseArea {
                                    id: actionMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: NotificationService.invokeAction(
                                        toastCard.toastEntry.id,
                                        actionPill.actionData.identifier
                                    )
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
