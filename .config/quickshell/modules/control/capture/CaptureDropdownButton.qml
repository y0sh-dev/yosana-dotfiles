pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../../../services"

Rectangle {
    id: root

    property string labelText: ""
    property bool menuOpen: false
    property int buttonHeight: Math.round(30 * Theme.uiScale)
    property int captionPx: Math.max(12, Math.round((Theme.fontCaption + 1) * Theme.uiScale))

    signal clicked()

    Layout.preferredHeight: buttonHeight
    radius: Math.round(Theme.radiusSmall * Theme.uiScale)
    color: buttonMouse.containsMouse || root.menuOpen
        ? Theme.cardBgHover
        : Theme.cardInset
    border.width: 0

    Behavior on color { ColorAnimation { duration: 120 } }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Math.round(Theme.spaceMD * Theme.uiScale)
        anchors.rightMargin: Math.round(Theme.spaceSM * Theme.uiScale)
        spacing: Math.round(Theme.spaceXS * Theme.uiScale)

        Text {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            text: root.labelText
            color: Theme.fgSoft
            font.family: Theme.fontFamily
            font.pixelSize: root.captionPx
            font.weight: Font.DemiBold
            elide: Text.ElideRight
        }

        Text {
            Layout.alignment: Qt.AlignVCenter
            text: "󰅀"
            font.family: Theme.fontFamily
            font.pixelSize: Math.max(14, Math.round(16 * Theme.uiScale))
            color: (buttonMouse.containsMouse || root.menuOpen) ? Theme.fgSoft : Theme.subtextDim
            rotation: root.menuOpen ? 180 : 0
            Behavior on rotation { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: 120 } }
        }
    }

    MouseArea {
        id: buttonMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
