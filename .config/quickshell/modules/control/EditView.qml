import QtQuick
import QtQuick.Layouts
import "../../services"

// Edit mode: 3-column grouped Bento checklist for module visibility.
RowLayout {
    id: editViewRoot

    property bool active: false
    property var editGroups: []
    property int cardGap: 0
    property int cardPadding: 0
    property int editRowHeight: 0
    readonly property int pad: Math.round(18 * Theme.uiScale)
    readonly property int captionPx: Math.max(12, Math.round((Theme.fontCaption + 1) * Theme.uiScale))
    readonly property int bodyPx: Math.max(12, Math.round((Theme.fontBody + 1) * Theme.uiScale))
    readonly property int subtitlePx: Math.max(12, Math.round((Theme.fontSubtitle + 1) * Theme.uiScale))

    visible: active
    spacing: editViewRoot.cardGap

    Repeater {
        model: editViewRoot.editGroups
        delegate: Rectangle {
            id: editCard
            required property var modelData

            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: Math.round(360 * Theme.uiScale)
            radius: Math.round(Theme.radiusWindow * Theme.uiScale)
            color: Theme.cardBg
            border.width: 0

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: editViewRoot.cardPadding > 0 ? editViewRoot.cardPadding : editViewRoot.pad
                spacing: Math.round(Theme.spaceMD * Theme.uiScale)
                clip: true

                Text {
                    Layout.fillWidth: true
                    text: editCard.modelData.title
                    color: Theme.subtextDim
                    font.family: Theme.fontFamily
                    font.pixelSize: editViewRoot.captionPx
                    font.weight: Font.DemiBold
                    font.letterSpacing: 1.2
                }

                Repeater {
                    model: editCard.modelData.items
                    delegate: Rectangle {
                        id: editRow
                        required property var modelData
                        readonly property bool checked: ControlCenterService.isItemEnabled(editRow.modelData.id)

                        Layout.fillWidth: true
                        Layout.preferredHeight: editViewRoot.editRowHeight
                        radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                        color: editRow.checked
                            ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.12)
                            : (editMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.055) : "transparent")
                        border.width: 0

                        Behavior on color { ColorAnimation { duration: Theme.hoverDuration; easing.type: Easing.OutCubic } }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                            anchors.rightMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                            spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                            Rectangle {
                                Layout.preferredWidth: Math.round(16 * Theme.uiScale)
                                Layout.preferredHeight: Math.round(6 * Theme.uiScale)
                                Layout.alignment: Qt.AlignVCenter
                                radius: height / 2
                                color: editRow.checked ? Theme.accent : Qt.rgba(1, 1, 1, 0.14)
                                border.width: 0
                            }

                            Text {
                                text: editRow.modelData.icon
                                color: editRow.checked ? Theme.fgSoft : Theme.subtextDim
                                font.family: Theme.fontFamily
                                font.pixelSize: editViewRoot.bodyPx
                                Layout.alignment: Qt.AlignVCenter
                            }

                            Text {
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignVCenter
                                text: editRow.modelData.title
                                color: editRow.checked ? Theme.fgSoft : Theme.subtextDim
                                font.family: Theme.fontFamily
                                font.pixelSize: editViewRoot.captionPx
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                            }
                        }

                        MouseArea {
                            id: editMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ControlCenterService.toggleItemVisibility(editRow.modelData.id)
                        }
                    }
                }

                Item { Layout.fillHeight: true }
            }
        }
    }
}
