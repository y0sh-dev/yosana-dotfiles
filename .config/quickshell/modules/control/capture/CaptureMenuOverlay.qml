pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../../../services"
import "."

Rectangle {
    id: root

    property bool open: false
    property real menuWidth: 0
    property int itemHeight: Math.round(30 * Theme.uiScale)
    property var options: []
    property var selectedValue: undefined
    property int captionPx: Math.max(12, Math.round((Theme.fontCaption + 1) * Theme.uiScale))
    property int segmentRadius: Math.max(0, Math.round(Theme.radiusSmall * Theme.uiScale))

    signal optionSelected(var value)

    visible: root.open
    z: 20
    x: 0
    y: 0
    width: menuWidth
    height: root.options.length * itemHeight
        + Math.round(Theme.spaceXS * 2 * Theme.uiScale)
    radius: Math.round(Theme.radiusSmall * Theme.uiScale)
    color: Theme.panelBg
    border.width: 0

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Math.round(Theme.spaceXS * Theme.uiScale)
        spacing: 0

        Repeater {
            model: root.options
            delegate: CaptureMenuOption {
                required property var modelData
                labelText: modelData.label
                selected: root.selectedValue === modelData.value
                captionPx: root.captionPx
                segmentRadius: root.segmentRadius
                Layout.fillWidth: true
                Layout.preferredHeight: root.itemHeight
                onClicked: root.optionSelected(modelData.value)
            }
        }
    }
}
