import QtQuick
import QtQuick.Layouts
import "../../services"

// CAPTURE tab: spacious 2x2 Bento grid of capture tools.
ColumnLayout {
    id: captureTabRoot

    property bool active: false
    property var captureItems: []
    property int cardGap: 0

    visible: active
    spacing: Math.round(Theme.spaceLG * Theme.uiScale)

    GridLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        columns: 2
        columnSpacing: captureTabRoot.cardGap
        rowSpacing: captureTabRoot.cardGap

        Repeater {
            model: captureTabRoot.captureItems
            delegate: Rectangle {
                id: captureCard
                required property var modelData
                readonly property bool recAlert: captureCard.modelData.id === "screen_record" && ControlCenterService.isActive("screen_record")

                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredHeight: Math.round(180 * Theme.uiScale)
                radius: Math.round(Theme.radiusWindow * Theme.uiScale)
                color: captureCard.recAlert
                    ? Qt.rgba(Theme.urgent.r, Theme.urgent.g, Theme.urgent.b, captureMouse.containsMouse ? 0.22 : 0.16)
                    : (captureMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(1, 1, 1, 0.045))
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
                            text: captureCard.modelData.icon
                            color: captureCard.recAlert
                                ? Theme.urgent
                                : (captureMouse.containsMouse ? Theme.accent : Theme.subtext)
                            font.family: Theme.fontFamily
                            font.pixelSize: Math.round(Theme.fontTitle * 2 * Theme.uiScale)
                        }

                        Item { Layout.fillWidth: true }

                        Rectangle {
                            visible: captureCard.recAlert
                            Layout.preferredWidth: Math.round(8 * Theme.uiScale)
                            Layout.preferredHeight: Math.round(8 * Theme.uiScale)
                            Layout.alignment: Qt.AlignVCenter
                            radius: width / 2
                            color: Theme.urgent
                            border.width: 0
                        }
                    }

                    Item { Layout.fillHeight: true }

                    Text {
                        Layout.fillWidth: true
                        text: captureCard.modelData.title
                        color: captureCard.recAlert
                            ? Theme.urgent
                            : (captureMouse.containsMouse ? Theme.accent : Theme.fgSoft)
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(Theme.fontSubtitle * Theme.uiScale)
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }

                    Text {
                        Layout.fillWidth: true
                        text: ControlCenterService.subtitleFor(captureCard.modelData.id)
                        color: captureCard.recAlert ? Theme.urgent : Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                        elide: Text.ElideRight
                    }
                }

                MouseArea {
                    id: captureMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ControlCenterService.trigger(captureCard.modelData.id)
                }
            }
        }
    }

    Text {
        Layout.fillWidth: true
        text: "More capture options soon"
        color: Theme.subtextDim
        font.family: Theme.fontFamily
        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
        horizontalAlignment: Text.AlignHCenter
    }
}
