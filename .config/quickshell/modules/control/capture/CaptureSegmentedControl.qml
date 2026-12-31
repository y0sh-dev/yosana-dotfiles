pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../../../services"

Rectangle {
    id: root

    property var options: []
    property var selectedValue: undefined
    property int itemHeight: Math.round(30 * Theme.uiScale)
    property int segmentPad: Math.round(Theme.spaceXS * 0.75 * Theme.uiScale)
    property int segmentRadius: Math.max(0, Math.round(Theme.radiusSmall * Theme.uiScale))
    property int captionPx: Math.max(12, Math.round((Theme.fontCaption + 1) * Theme.uiScale))

    signal optionSelected(var value)

    Layout.preferredHeight: itemHeight
    radius: Math.round(Theme.radiusPill * Theme.uiScale)
    color: Theme.cardInset
    border.width: 0

    RowLayout {
        anchors.fill: parent
        anchors.margins: root.segmentPad
        spacing: 0

        Repeater {
            model: root.options
            delegate: Rectangle {
                id: segment
                required property var modelData
                readonly property bool selected: root.selectedValue === segment.modelData.value

                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumWidth: 0
                radius: root.segmentRadius
                color: segment.selected
                    ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, segmentMouse.containsMouse ? 0.30 : 0.22)
                    : (segmentMouse.containsMouse ? Theme.cardBgHover : "transparent")
                border.width: 0

                Behavior on color { ColorAnimation { duration: 120 } }

                Text {
                    anchors.centerIn: parent
                    text: segment.modelData.label
                    color: segment.selected ? Theme.fgSoft : Theme.subtextDim
                    font.family: Theme.fontFamily
                    font.pixelSize: root.captionPx
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }

                MouseArea {
                    id: segmentMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.optionSelected(segment.modelData.value)
                }
            }
        }
    }
}
