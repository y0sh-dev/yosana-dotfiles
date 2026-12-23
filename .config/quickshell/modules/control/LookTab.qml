import QtQuick
import QtQuick.Layouts
import "../../services"

// LOOK tab: spacious 3-column Bento grid of appearance controls.
RowLayout {
    id: lookTabRoot

    property bool active: false
    property var lookItems: []
    property int cardGap: 0

    visible: active
    spacing: lookTabRoot.cardGap

    Repeater {
        model: lookTabRoot.lookItems
        delegate: Rectangle {
            id: lookCard
            required property var modelData
            readonly property bool active: ControlCenterService.isActive(lookCard.modelData.id)

            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: Math.round(360 * Theme.uiScale)
            radius: Math.round(Theme.radiusWindow * Theme.uiScale)
            color: lookCard.active
                ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, lookMouse.containsMouse ? 0.20 : 0.15)
                : (lookMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(1, 1, 1, 0.045))
            border.width: 0

            Behavior on color { ColorAnimation { duration: 120 } }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Math.round(Theme.space2XL * Theme.uiScale)
                spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                    Text {
                        text: lookCard.modelData.icon
                        color: lookCard.active
                            ? Theme.accent
                            : (lookMouse.containsMouse ? Theme.accent : Theme.subtext)
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(Theme.fontTitle * 2 * Theme.uiScale)
                        Layout.alignment: Qt.AlignVCenter
                    }

                    Item { Layout.fillWidth: true }

                    Rectangle {
                        visible: lookCard.active
                        Layout.preferredWidth: Math.round(8 * Theme.uiScale)
                        Layout.preferredHeight: Math.round(8 * Theme.uiScale)
                        Layout.alignment: Qt.AlignVCenter
                        radius: width / 2
                        color: Theme.accent
                        border.width: 0
                    }
                }

                Item { Layout.fillHeight: true }

                Text {
                    Layout.fillWidth: true
                    text: lookCard.modelData.title
                    color: lookMouse.containsMouse ? Theme.accent : Theme.fgSoft
                    font.family: Theme.fontFamily
                    font.pixelSize: Math.round(Theme.fontSubtitle * Theme.uiScale)
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }

                Text {
                    Layout.fillWidth: true
                    text: ControlCenterService.subtitleFor(lookCard.modelData.id)
                    color: lookCard.active ? Theme.subtext : Theme.subtextDim
                    font.family: Theme.fontFamily
                    font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                    elide: Text.ElideRight
                }
            }

            MouseArea {
                id: lookMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: ControlCenterService.trigger(lookCard.modelData.id)
            }
        }
    }
}
