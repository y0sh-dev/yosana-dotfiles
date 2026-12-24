import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import "../services"
import "../components"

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

    component NotificationCard: Rectangle {
        id: historyCard
        property var historyEntry: null

        readonly property string relTime: {
            if (NotificationService.clockTick >= 0)
                return NotificationService.relativeTime(historyEntry.timestamp);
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
            onClicked: {
                NotificationService.activateNotification(historyCard.historyEntry.id);
                notifPanelRoot.isOpen = false;
            }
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
            visible: historyCard.historyEntry.urgency === "critical"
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
                    text: historyCard.historyEntry.appName || "System"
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
                    visible: historyCard.historyEntry.urgency === "critical"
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
                    spacing: Math.round(3 * Theme.uiScale)

                    Text {
                        width: parent.width
                        text: historyCard.historyEntry.summary || ""
                        visible: text.length > 0
                        font.family: Theme.fontFamily
                        font.pixelSize: 14
                        font.weight: Font.DemiBold
                        color: Theme.fgSoft
                        wrapMode: Text.Wrap
                    }

                    Text {
                        width: parent.width
                        text: historyCard.historyEntry.body || ""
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
                visible: (historyCard.historyEntry.actions || []).length > 0

                Repeater {
                    model: historyCard.historyEntry.actions || []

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

                        delegate: Rectangle {
                            id: groupRoot
                            property var groupData: modelData

                            readonly property string relTime: {
                                if (NotificationService.clockTick >= 0)
                                    return NotificationService.relativeTime(groupData.latest.timestamp);
                                return "now";
                            }

                            readonly property bool collapsedGroup: groupData.count >= 2 && !groupData.expanded
                            readonly property int stackPeekSpace: collapsedGroup
                                ? Math.round(8 * Theme.uiScale) : 0

                            width: historyColumn.width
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

                                NotificationCard {
                                    visible: groupRoot.groupData.count === 1
                                    historyEntry: groupRoot.groupData.latest
                                }

                                Rectangle {
                                    id: groupHeader
                                    visible: groupRoot.groupData.count >= 2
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
                                        onClicked: NotificationService.toggleGroup(groupRoot.groupData.key)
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
                                            visible: groupRoot.groupData.hasCritical
                                        }

                                        Text {
                                            id: groupKeyLabel
                                            anchors.left: groupCriticalDot.visible ? groupCriticalDot.right : parent.left
                                            anchors.leftMargin: groupCriticalDot.visible
                                                ? Math.round(6 * Theme.uiScale) : 0
                                            anchors.right: groupCountPill.left
                                            anchors.rightMargin: Math.round(6 * Theme.uiScale)
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: groupRoot.groupData.key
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
                                                text: String(groupRoot.groupData.count)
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
                                            text: groupRoot.groupData.expanded ? "󰅀" : "󰅂"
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
                                                onClicked: NotificationService.clearGroup(groupRoot.groupData.key)
                                            }
                                        }
                                    }
                                }

                                Rectangle {
                                    visible: groupRoot.groupData.count >= 2 && !groupRoot.groupData.expanded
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
                                            text: groupRoot.groupData.latest.summary || ""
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
                                            text: groupRoot.groupData.latest.body || ""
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
                                    visible: groupRoot.groupData.count >= 2 && groupRoot.groupData.expanded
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
                                            model: groupRoot.groupData.items

                                            delegate: NotificationCard {
                                                historyEntry: modelData
                                            }
                                        }
                                    }
                                }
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
