import QtQuick
import Quickshell
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: notifPanelRoot

    property bool isOpen: false
    property bool panelShown: false
    property int openRequestSeq: 0

    onIsOpenChanged: {
        NotificationService.centerOpen = isOpen;
        if (isOpen) {
            openRequestSeq += 1;
            const seq = openRequestSeq;
            if (!panelShown) {
                mainContainer.y = closedY;
                panelShown = true;
                Qt.callLater(function() {
                    if (notifPanelRoot.isOpen && notifPanelRoot.openRequestSeq === seq) {
                        openAnim.restart();
                    }
                });
            } else {
                closeAnim.stop();
                openAnim.restart();
            }
        } else {
            openRequestSeq += 1;
            openAnim.stop();
            if (panelShown) {
                closeAnim.restart();
            }
        }
    }

    WlrLayershell.namespace: "quickshell-notifications"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.exclusiveZone: -1
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    anchors {
        top: true
        right: true
    }

    margins {
        top: 0
        right: 14
    }

    readonly property int restingTopMargin: Math.round(54 * Theme.uiScale)
    readonly property int panelWidth: Math.round(380 * Theme.uiScale)
    readonly property int panelHeight: Math.round(560 * Theme.uiScale)
    readonly property int openY: restingTopMargin
    readonly property int closedY: -panelHeight - 8

    implicitWidth: panelWidth
    implicitHeight: panelHeight + restingTopMargin
    color: "transparent"

    mask: Region {
        item: notifPanelRoot.isOpen && !openAnim.running ? mainContainer : null
    }

    visible: notifPanelRoot.panelShown

    Component.onCompleted: {
        NotificationService.centerOpen = notifPanelRoot.isOpen;
        if (notifPanelRoot.isOpen) {
            panelShown = true;
            mainContainer.y = openY;
        }
    }

    NumberAnimation {
        id: openAnim
        target: mainContainer
        property: "y"
        to: notifPanelRoot.openY
        duration: Theme.panelArriveDuration
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theme.panelArriveCurve
    }

    NumberAnimation {
        id: closeAnim
        target: mainContainer
        property: "y"
        to: notifPanelRoot.closedY
        duration: Theme.panelDepartDuration
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theme.panelDepartCurve
        onFinished: {
            if (!notifPanelRoot.isOpen) {
                notifPanelRoot.panelShown = false;
                mainContainer.y = notifPanelRoot.closedY;
            }
        }
    }

    Rectangle {
        id: mainContainer
        anchors.left: parent.left
        anchors.right: parent.right
        height: notifPanelRoot.panelHeight
        y: notifPanelRoot.closedY
        radius: Math.round(Theme.radiusPanel * Theme.uiScale)
        color: Theme.panelBgSoft
        border.width: 0

        Item {
            anchors.fill: parent
            anchors.margins: Math.round(18 * Theme.uiScale)

            Item {
                id: header

                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                height: Math.round(30 * Theme.uiScale)

                Text {
                    id: titleLabel
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Notifications"
                    font.family: Theme.fontFamily
                    font.pixelSize: 16
                    font.weight: Font.DemiBold
                    color: Theme.fgSoft
                }

                Text {
                    id: countLabel
                    anchors.left: titleLabel.right
                    anchors.leftMargin: Math.round(8 * Theme.uiScale)
                    anchors.verticalCenter: parent.verticalCenter
                    text: NotificationService.history.length > 0 ? String(NotificationService.history.length) : ""
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    color: Theme.subtextDim
                }

                Row {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Math.round(6 * Theme.uiScale)

                    Rectangle {
                        id: dndButton
                        width: dndLabel.implicitWidth + Math.round(20 * Theme.uiScale)
                        height: Math.round(28 * Theme.uiScale)
                        radius: Math.round(Theme.radiusPill * Theme.uiScale)
                        color: dndMouse.pressed ? Theme.cardBgPressed
                            : dndMouse.containsMouse ? Theme.cardBgHover
                            : NotificationService.isDnd ? Theme.cardBgHover : Theme.cardBg
                        border.width: 0

                        Text {
                            id: dndLabel
                            anchors.centerIn: parent
                            text: "DND"
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            color: NotificationService.isDnd ? Theme.accent : Theme.subtextDim
                        }

                        MouseArea {
                            id: dndMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: NotificationService.toggleDnd()
                        }
                    }

                    Rectangle {
                        id: clearButton
                        width: clearLabel.implicitWidth + Math.round(20 * Theme.uiScale)
                        height: Math.round(28 * Theme.uiScale)
                        radius: Math.round(Theme.radiusPill * Theme.uiScale)
                        color: clearMouse.pressed ? Theme.cardBgPressed
                            : clearMouse.containsMouse ? Theme.cardBgHover : Theme.cardBg
                        border.width: 0
                        opacity: clearMouse.enabled ? 1.0 : 0.45

                        Text {
                            id: clearLabel
                            anchors.centerIn: parent
                            text: "Clear"
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            color: clearMouse.containsMouse ? Theme.fgSoft : Theme.subtextDim
                        }

                        MouseArea {
                            id: clearMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: NotificationService.history.length > 0
                            cursorShape: Qt.PointingHandCursor
                            onClicked: NotificationService.clearHistory()
                        }
                    }
                }
            }

            Flickable {
                id: historyFlick

                anchors.top: header.bottom
                anchors.topMargin: Math.round(12 * Theme.uiScale)
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                contentWidth: width
                contentHeight: historyColumn.implicitHeight

                Column {
                    id: historyColumn
                    width: historyFlick.width
                    spacing: Math.round(8 * Theme.uiScale)

                    Repeater {
                        model: NotificationService.history

                        delegate: Rectangle {
                            id: historyCard
                            property var historyEntry: modelData

                            readonly property string relTime: {
                                if (NotificationService.clockTick >= 0)
                                    return NotificationService.relativeTime(historyEntry.timestamp);
                                return "now";
                            }

                            width: historyColumn.width
                            implicitHeight: historyContent.implicitHeight + Math.round(24 * Theme.uiScale)
                            radius: Math.round(Theme.radiusWindow * Theme.uiScale)
                            color: Theme.cardBg
                            border.width: 0

                            Rectangle {
                                anchors.left: parent.left
                                anchors.top: parent.top
                                anchors.bottom: parent.bottom
                                anchors.topMargin: Math.round(10 * Theme.uiScale)
                                anchors.bottomMargin: Math.round(10 * Theme.uiScale)
                                anchors.leftMargin: 4
                                width: 3
                                radius: 2
                                color: Theme.urgent
                                border.width: 0
                                visible: historyCard.historyEntry.urgency === "critical"
                            }

                            Column {
                                id: historyContent
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.leftMargin: Math.round(14 * Theme.uiScale)
                                anchors.rightMargin: Math.round(12 * Theme.uiScale)
                                anchors.topMargin: Math.round(12 * Theme.uiScale)
                                spacing: Math.round(6 * Theme.uiScale)

                                Item {
                                    width: historyContent.width
                                    height: Math.round(24 * Theme.uiScale)

                                    Text {
                                        id: historyAppLabel
                                        anchors.left: parent.left
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: historyCard.historyEntry.appName || "System"
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 12
                                        color: Theme.subtextDim
                                        elide: Text.ElideRight
                                        width: Math.min(implicitWidth, parent.width - historyTimeLabel.implicitWidth - historyDismissButton.width - 16)
                                    }

                                    Text {
                                        id: historyTimeLabel
                                        anchors.left: historyAppLabel.right
                                        anchors.leftMargin: Math.round(8 * Theme.uiScale)
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: historyCard.relTime
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 12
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

                                        Text {
                                            anchors.centerIn: parent
                                            text: "✕"
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 12
                                            color: historyDismissMouse.containsMouse ? Theme.fgSoft : Theme.subtextDim
                                        }

                                        MouseArea {
                                            id: historyDismissMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: NotificationService.removeFromHistory(historyCard.historyEntry.id)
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
                                        visible: (historyCard.historyEntry.image || "").length > 0

                                        Image {
                                            anchors.fill: parent
                                            source: historyCard.historyEntry.image || ""
                                            fillMode: Image.PreserveAspectCrop
                                            asynchronous: true
                                            cache: true
                                        }
                                    }

                                    Column {
                                        width: historyThumbFrame.visible
                                            ? historyBodyRow.width - historyThumbFrame.width - historyBodyRow.spacing
                                            : historyBodyRow.width
                                        spacing: Math.round(4 * Theme.uiScale)

                                        Text {
                                            width: parent.width
                                            text: historyCard.historyEntry.summary || ""
                                            visible: text.length > 0
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 13
                                            font.weight: Font.DemiBold
                                            color: Theme.fgSoft
                                            wrapMode: Text.Wrap
                                        }

                                        Text {
                                            width: parent.width
                                            text: historyCard.historyEntry.body || ""
                                            visible: text.length > 0
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 12
                                            color: Theme.subtextDim
                                            wrapMode: Text.Wrap
                                        }
                                    }
                                }

                                Row {
                                    id: historyActionsRow
                                    width: historyContent.width
                                    spacing: Math.round(6 * Theme.uiScale)
                                    visible: (historyCard.historyEntry.actions || []).length > 0

                                    Repeater {
                                        model: historyCard.historyEntry.actions || []

                                        delegate: Rectangle {
                                            id: historyActionPill
                                            property var actionData: modelData

                                            width: historyActionLabel.implicitWidth + Math.round(20 * Theme.uiScale)
                                            height: Math.round(26 * Theme.uiScale)
                                            radius: Math.round(Theme.radiusPill * Theme.uiScale)
                                            color: historyActionMouse.pressed ? Theme.cardBgPressed
                                                : historyActionMouse.containsMouse ? Theme.cardBgHover : Theme.cardInset
                                            border.width: 0

                                            Text {
                                                id: historyActionLabel
                                                anchors.centerIn: parent
                                                text: historyActionPill.actionData.text || historyActionPill.actionData.identifier || ""
                                                font.family: Theme.fontFamily
                                                font.pixelSize: 12
                                                color: historyActionMouse.containsMouse ? Theme.fgSoft : Theme.subtextDim
                                            }

                                            MouseArea {
                                                id: historyActionMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: NotificationService.invokeAction(
                                                    historyCard.historyEntry.id,
                                                    historyActionPill.actionData.identifier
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

            Text {
                anchors.centerIn: historyFlick
                visible: NotificationService.history.length === 0
                text: "Nothing to show"
                font.family: Theme.fontFamily
                font.pixelSize: 13
                color: Theme.subtextDim
            }
        }
    }
}
