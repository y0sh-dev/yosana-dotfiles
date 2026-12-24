import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import "../services"
import "../components"
import "../modules/notifications"

PanelWindow {
    id: notifPanelRoot

    property bool isOpen: false
    property bool panelShown: false
    property int openRequestSeq: 0

    function colorLuminance(c) { return 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b; }
    function accentInk(bg) { return colorLuminance(bg) > 0.35 ? "#121212" : "#f2f4f7"; }
    function safeAccentText() { return colorLuminance(Theme.accent) > 0.14 ? Theme.accent : Theme.fgSoft; }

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
            anchors.margins: Math.round(14 * Theme.uiScale)

            Item {
                id: header

                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                height: Math.round(36 * Theme.uiScale)

                Text {
                    id: titleLabel
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Notifications"
                    font.family: Theme.fontFamily
                    font.pixelSize: 18
                    font.weight: Font.DemiBold
                    color: Theme.fgSoft
                }

                Rectangle {
                    id: countBadge
                    anchors.left: titleLabel.right
                    anchors.leftMargin: Math.round(8 * Theme.uiScale)
                    anchors.verticalCenter: parent.verticalCenter
                    visible: NotificationService.history.length > 0
                    width: countLabel.implicitWidth + Math.round(14 * Theme.uiScale)
                    height: Math.round(22 * Theme.uiScale)
                    radius: Math.round(9 * Theme.uiScale)
                    color: Theme.cardInset
                    border.width: 0

                    Text {
                        id: countLabel
                        anchors.centerIn: parent
                        text: String(NotificationService.history.length)
                        font.family: Theme.fontFamily
                        font.pixelSize: 13
                        font.features: ({ "tnum": 1 })
                        color: Theme.subtextDim
                    }
                }

                Row {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Math.round(6 * Theme.uiScale)

                    Rectangle {
                        id: dndButton
                        width: dndRow.implicitWidth + Math.round(28 * Theme.uiScale)
                        height: Math.round(34 * Theme.uiScale)
                        radius: Math.round(10 * Theme.uiScale)
                        color: NotificationService.isDnd
                            ? (dndMouse.pressed ? Qt.tint(Theme.accent, Qt.rgba(1, 1, 1, 0.22))
                                : dndMouse.containsMouse ? Qt.tint(Theme.accent, Qt.rgba(1, 1, 1, 0.15)) : Theme.accent)
                            : (dndMouse.pressed ? Theme.cardBgPressed
                                : dndMouse.containsMouse ? Theme.cardBgHover : Theme.cardBg)
                        border.width: 0
                        Behavior on color {
                            ColorAnimation {
                                duration: Theme.hoverDuration
                                easing.type: Easing.OutCubic
                            }
                        }

                        Row {
                            id: dndRow
                            anchors.centerIn: parent
                            height: Math.round(20 * Theme.uiScale)
                            spacing: Math.round(6 * Theme.uiScale)

                            Text {
                                id: dndIcon
                                text: NotificationService.isDnd ? "󰂛" : "󰂚"
                                anchors.verticalCenter: parent.verticalCenter
                                height: parent.height
                                verticalAlignment: Text.AlignVCenter
                                font.family: Theme.fontFamily
                                font.pixelSize: 16
                                color: NotificationService.isDnd ? "#f2f4f7" : notifPanelRoot.safeAccentText()
                                Behavior on color {
                                    ColorAnimation {
                                        duration: Theme.hoverDuration
                                        easing.type: Easing.OutCubic
                                    }
                                }
                            }

                            Text {
                                id: dndLabel
                                text: "DND"
                                anchors.verticalCenter: parent.verticalCenter
                                height: parent.height
                                verticalAlignment: Text.AlignVCenter
                                font.family: Theme.fontFamily
                                font.pixelSize: 13
                                color: NotificationService.isDnd ? "#f2f4f7" : notifPanelRoot.safeAccentText()
                                Behavior on color {
                                    ColorAnimation {
                                        duration: Theme.hoverDuration
                                        easing.type: Easing.OutCubic
                                    }
                                }
                            }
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
                        width: clearLabel.implicitWidth + Math.round(28 * Theme.uiScale)
                        height: Math.round(34 * Theme.uiScale)
                        radius: Math.round(10 * Theme.uiScale)
                        color: clearMouse.pressed ? Theme.cardBgPressed
                            : clearMouse.containsMouse ? Theme.cardBgHover : "transparent"
                        border.width: 0
                        opacity: clearMouse.enabled ? 1.0 : 0.35
                        Behavior on color {
                            ColorAnimation {
                                duration: Theme.hoverDuration
                                easing.type: Easing.OutCubic
                            }
                        }
                        Behavior on opacity {
                            NumberAnimation {
                                duration: Theme.hoverDuration
                                easing.type: Easing.OutCubic
                            }
                        }

                        Text {
                            id: clearLabel
                            anchors.centerIn: parent
                            text: "Clear"
                            font.family: Theme.fontFamily
                            font.pixelSize: 13
                            color: clearMouse.enabled ? notifPanelRoot.safeAccentText() : Theme.subtextDim
                            Behavior on color {
                                ColorAnimation {
                                    duration: Theme.hoverDuration
                                    easing.type: Easing.OutCubic
                                }
                            }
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

            Item {
                id: dndSlot
                anchors.top: header.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                height: NotificationService.isDnd
                    ? Math.round(8 * Theme.uiScale) + Math.round(30 * Theme.uiScale)
                    : 0
                clip: true
                Behavior on height {
                    NumberAnimation {
                        duration: Theme.hoverDuration
                        easing.type: Easing.OutCubic
                    }
                }

                Rectangle {
                    id: dndStrip
                    anchors.top: parent.top
                    anchors.topMargin: Math.round(8 * Theme.uiScale)
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: Math.round(30 * Theme.uiScale)
                    radius: Math.round(10 * Theme.uiScale)
                    color: Theme.cardInset
                    border.width: 0
                    opacity: NotificationService.isDnd ? 1.0 : 0.0
                    Behavior on opacity {
                        NumberAnimation {
                            duration: Theme.hoverDuration
                            easing.type: Easing.OutCubic
                        }
                    }

                    Row {
                        id: dndStripRow
                        anchors.centerIn: parent
                        spacing: Math.round(6 * Theme.uiScale)

                        Text {
                            id: dndStripIcon
                            text: "󰂛"
                            font.family: Theme.fontFamily
                            font.pixelSize: 13
                            color: Theme.accent
                        }

                        Text {
                            width: Math.min(
                                implicitWidth,
                                dndStrip.width - Math.round(24 * Theme.uiScale)
                                    - dndStripRow.spacing - dndStripIcon.implicitWidth
                            )
                            text: "Do Not Disturb is on — popups muted"
                            font.family: Theme.fontFamily
                            font.pixelSize: 13
                            color: Theme.subtextDim
                            elide: Text.ElideRight
                        }
                    }
                }
            }

            Flickable {
                id: historyFlick

                anchors.top: dndSlot.bottom
                anchors.topMargin: Math.round(12 * Theme.uiScale)
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                contentWidth: width - 8
                contentHeight: historyColumn.implicitHeight

                ScrollBar.vertical: ModernScrollBar {
                    targetFlickable: historyFlick
                }

                Column {
                    id: historyColumn
                    width: historyFlick.contentWidth
                    spacing: Math.round(8 * Theme.uiScale)

                    Repeater {
                        model: NotificationService.groupedHistory

                        delegate: Item {
                            id: groupDelegate
                            readonly property var groupData: modelData

                            width: historyColumn.width
                            height: groupData.count === 1
                                ? singleCard.implicitHeight
                                : groupedCard.implicitHeight

                            NotificationCard {
                                id: singleCard
                                visible: groupDelegate.groupData.count === 1
                                width: parent.width
                                entry: groupDelegate.groupData.latest
                                onActivated: (id) => {
                                    NotificationService.activateNotification(id);
                                    notifPanelRoot.isOpen = false;
                                }
                                onDismissed: (id) => NotificationService.removeFromHistory(id)
                                onActionInvoked: (id, identifier) => NotificationService.invokeAction(id, identifier)
                            }

                            NotificationGroup {
                                id: groupedCard
                                visible: groupDelegate.groupData.count >= 2
                                width: parent.width
                                group: groupDelegate.groupData
                                onToggleRequested: (key) => NotificationService.toggleGroup(key)
                                onClearRequested: (key) => NotificationService.clearGroup(key)
                                onActivated: (id) => {
                                    NotificationService.activateNotification(id);
                                    notifPanelRoot.isOpen = false;
                                }
                                onDismissed: (id) => NotificationService.removeFromHistory(id)
                                onActionInvoked: (id, identifier) => NotificationService.invokeAction(id, identifier)
                            }
                        }
                    }
                }
            }

            Item {
                id: emptyState
                anchors.top: header.bottom
                anchors.topMargin: Math.round(12 * Theme.uiScale)
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                visible: NotificationService.history.length === 0

                Column {
                    anchors.centerIn: parent
                    spacing: Math.round(11 * Theme.uiScale)

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "󰂚"
                        font.family: Theme.fontFamily
                        font.pixelSize: 48
                        color: Theme.subtextDim
                        opacity: 0.42
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "Nothing to show"
                        font.family: Theme.fontFamily
                        font.pixelSize: 14
                        color: Theme.subtextDim
                    }
                }
            }
        }
    }
}
