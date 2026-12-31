import QtQuick
import "../../../services"

Rectangle {
    id: dropdownMenu
    required property var host

    visible: host.openDropdown !== ""
    z: 20
    x: 0
    y: 0
    width: host.activeMenuWidth
    height: host.activeMenuHeight
    radius: Math.round(Theme.radiusSmall * Theme.uiScale)
    color: Theme.panelBg
    border.width: 0
    clip: true

    ListView {
        id: dropdownList
        anchors.fill: parent
        anchors.margins: host.dropdownMargin
        clip: true
        spacing: 0
        boundsBehavior: Flickable.StopAtBounds
        interactive: contentHeight > height
        model: host.activeMenuOptions

        delegate: Rectangle {
            id: dropdownOption
            required property var modelData
            readonly property bool selected: host.activeMenuSelectedValue === dropdownOption.modelData.value

            width: ListView.view.width
            height: host.dropdownRowHeight
            radius: Math.round(Theme.radiusSmall * Theme.uiScale)
            color: dropdownOption.selected
                ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, dropdownOptionMouse.containsMouse ? 0.30 : 0.22)
                : (dropdownOptionMouse.containsMouse ? Theme.cardBgHover : "transparent")
            border.width: 0

            Behavior on color { ColorAnimation { duration: Theme.hoverDuration } }

            Text {
                anchors.centerIn: parent
                text: dropdownOption.modelData.label
                color: dropdownOption.selected ? Theme.fgSoft : Theme.subtextDim
                font.family: Theme.fontFamily
                font.pixelSize: host.captionPx
                font.weight: Font.DemiBold
            }

            MouseArea {
                id: dropdownOptionMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: host.selectDropdownValue(dropdownOption.modelData.value)
            }
        }
    }
}
