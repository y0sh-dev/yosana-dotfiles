pragma ComponentBehavior: Bound
import QtQuick
import "../../../services"

Rectangle {
    id: root

    property string labelText: ""
    property bool selected: false
    property bool leftAligned: false
    property int captionPx: Math.max(12, Math.round((Theme.fontCaption + 1) * Theme.uiScale))
    property int segmentRadius: Math.max(0, Math.round(Theme.radiusSmall * Theme.uiScale))

    signal clicked()

    radius: segmentRadius
    color: root.selected
        ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, optionMouse.containsMouse ? 0.30 : 0.22)
        : (optionMouse.containsMouse ? Theme.cardBgHover : "transparent")
    border.width: 0

    Behavior on color { ColorAnimation { duration: 120 } }

    Text {
        anchors.fill: parent
        anchors.leftMargin: root.leftAligned ? Math.round(Theme.spaceMD * Theme.uiScale) : 0
        anchors.rightMargin: root.leftAligned ? Math.round(Theme.spaceMD * Theme.uiScale) : 0
        horizontalAlignment: root.leftAligned ? Text.AlignLeft : Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        text: root.labelText
        color: root.selected ? Theme.fgSoft : Theme.subtextDim
        font.family: Theme.fontFamily
        font.pixelSize: root.captionPx
        font.weight: Font.DemiBold
        elide: root.leftAligned ? Text.ElideRight : Text.ElideNone
    }

    MouseArea {
        id: optionMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
