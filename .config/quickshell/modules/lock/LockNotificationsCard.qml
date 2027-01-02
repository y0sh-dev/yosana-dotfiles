pragma ComponentBehavior: Bound

import QtQuick
import "../../services"
import "."

TrapCard {
    id: root
    property real s: Theme.uiScale
    property real rightInset: 0
    property real cardPad: Math.round(22 * s)
    property real gapXS: Math.round(Theme.spaceXS * s)
    property real gapSM: Math.round(Theme.spaceSM * s)
    property real gapMD: Math.round(Theme.spaceMD * s)
    property real headingPx: Math.max(12, Math.round(14 * s))
    property real notifCountPx: Math.round(84 * s)
    property real notifUnitPx: Math.max(12, Math.round(18 * s))
    property real notifFooterPx: Math.max(12, Math.round(15 * s))

    fillColor: Theme.cardBg
    topRightInset: 0
    bottomRightInset: rightInset

    Item {
        id: notifHeader
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.topMargin: root.cardPad
        anchors.leftMargin: root.cardPad
        anchors.rightMargin: root.cardPad + root.rightInset
        height: Math.max(24, Math.round(28 * root.s))

        Row {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            spacing: Math.round(6 * root.s)

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: NotificationService.isDnd ? "󰂛" : "󰂚"
                color: NotificationService.isDnd ? Theme.accent : Theme.subtextDim
                font.family: Theme.fontFamily
                font.pixelSize: root.headingPx
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "NOTIFICATIONS"
                color: Theme.subtextDim
                font.family: Theme.fontFamily
                font.pixelSize: root.headingPx
                font.weight: Font.Bold
                font.letterSpacing: 1.6
            }
        }

        Rectangle {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            visible: NotificationService.isDnd
            width: dndText.implicitWidth + Math.round(20 * root.s)
            height: Math.max(24, Math.round(28 * root.s))
            radius: height / 2
            color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.18)

            Text {
                id: dndText
                anchors.centerIn: parent
                text: "DND"
                color: Theme.accent
                font.family: Theme.fontFamily
                font.pixelSize: Math.max(12, Math.round(13 * root.s))
                font.weight: Font.Bold
                font.letterSpacing: 1.2
            }
        }
    }

    Item {
        id: notifBody
        anchors.top: notifHeader.bottom
        anchors.topMargin: root.gapMD
        anchors.bottom: notifFooter.top
        anchors.bottomMargin: root.gapSM
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: root.cardPad
        anchors.rightMargin: root.cardPad + root.rightInset

        Item {
            id: notifHero
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            width: notifCountText.implicitWidth + root.gapSM
                + notifUnitText.implicitWidth
            height: notifCountText.implicitHeight

            Text {
                id: notifCountText
                anchors.left: parent.left
                anchors.top: parent.top
                text: NotificationService.unreadCount
                color: Theme.fgSoft
                font.family: Theme.fontFamily
                font.pixelSize: root.notifCountPx
                font.weight: Font.Bold
                font.features: ({ "tnum": 1 })
            }

            Text {
                id: notifUnitText
                anchors.left: notifCountText.right
                anchors.leftMargin: root.gapSM
                anchors.baseline: notifCountText.baseline
                text: "unread"
                color: Theme.subtextDim
                font.family: Theme.fontFamily
                font.pixelSize: root.notifUnitPx
            }
        }

        Column {
            id: notifPills
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: Math.round(6 * root.s)

            Rectangle {
                anchors.right: parent.right
                width: notifTotalText.implicitWidth + Math.round(20 * root.s)
                height: Math.max(24, Math.round(28 * root.s))
                radius: Math.round(10 * root.s)
                color: Theme.cardInset

                Text {
                    id: notifTotalText
                    anchors.centerIn: parent
                    text: "󰆉  " + (NotificationService.history
                        ? NotificationService.history.length : 0) + " total"
                    color: Theme.fgSoft
                    font.family: Theme.fontFamily
                    font.pixelSize: root.notifFooterPx
                    font.weight: Font.Bold
                }
            }

            Rectangle {
                anchors.right: parent.right
                width: notifModeText.implicitWidth + Math.round(20 * root.s)
                height: Math.max(24, Math.round(28 * root.s))
                radius: Math.round(10 * root.s)
                color: Theme.cardInset

                Text {
                    id: notifModeText
                    anchors.centerIn: parent
                    text: NotificationService.isDnd
                        ? "󰂛  Muted (DND)"
                        : "󰂚  Alerts On"
                    color: NotificationService.isDnd
                        ? Theme.accent
                        : Theme.fgSoft
                    font.family: Theme.fontFamily
                    font.pixelSize: root.notifFooterPx
                    font.weight: Font.Bold
                }
            }
        }
    }

    Text {
        id: notifFooter
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.leftMargin: root.cardPad
        anchors.rightMargin: root.cardPad + root.rightInset
        anchors.bottomMargin: root.cardPad
        elide: Text.ElideRight
        text: NotificationService.unreadCount > 0
            ? "󰌿  Unlock to view"
            : "󰄬  All clear"
        color: Theme.subtextDim
        font.family: Theme.fontFamily
        font.pixelSize: root.notifFooterPx
    }
}
