import QtQuick
import "../services"

Item {
    id: notifRoot
    implicitHeight: Theme.islandHeight
    implicitWidth: 32 // Fixed width preventing any layout shifting for adjacent controls

    readonly property int unreadCount: NotificationService.unreadCount
    readonly property bool isDnd: NotificationService.isDnd
    readonly property color safeAccent: (0.2126 * Theme.accent.r + 0.7152 * Theme.accent.g + 0.0722 * Theme.accent.b) > 0.14 ? Theme.accent : Theme.fgSoft

    signal clicked()

    // Bell with dot badge (󰂞) when unread, crossed bell (󰂛) when DND, outline (󰂚) when idle
    readonly property string icon: {
        if (notifRoot.isDnd) return "󰂛";
        if (notifRoot.unreadCount > 0) return "󰂞";
        return "󰂚";
    }

    // Main notification button pill
    Rectangle {
        id: bgPill
        anchors.centerIn: parent
        width: 28
        height: 28
        radius: 14
        color: notifMouse.containsMouse ? Theme.cardBgHover : "transparent"
        border.width: 0

        scale: notifMouse.pressed ? 0.90 : (notifMouse.containsMouse ? 1.08 : 1.0)
        Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutQuad } }
        Behavior on color { ColorAnimation { duration: 150 } }

        Text {
            anchors.centerIn: parent
            text: notifRoot.icon
            font.pixelSize: 18
            font.family: Theme.fontFamily
            color: notifRoot.unreadCount > 0 ? notifRoot.safeAccent : (notifMouse.containsMouse ? Theme.fgSoft : Theme.subtextDim)
            Behavior on color { ColorAnimation { duration: Theme.animDuration; easing.type: Theme.animEasing } }
        }
    }

    MouseArea {
        id: notifMouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor

        onClicked: function(mouse) {
            if (mouse.button === Qt.LeftButton) {
                notifRoot.clicked();
            } else if (mouse.button === Qt.RightButton) {
                NotificationService.toggleDnd();
            }
        }
    }
}
