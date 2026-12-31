pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../../../services"

Rectangle {
    id: root

    property int pad: 0
    property real unit: Theme.uiScale
    property int headerHeight: Math.round(26 * Theme.uiScale)
    property int captionPx: Math.max(12, Math.round((Theme.fontCaption + 1) * Theme.uiScale))
    property int subtitlePx: Math.max(12, Math.round((Theme.fontSubtitle + 1) * Theme.uiScale))

    function ctaInk(bg) {
        return Theme.relativeLuminance(bg) > 0.35 ? "#0b0e14" : "#f0f4f8";
    }

    radius: Math.round(Theme.radiusWindow * Theme.uiScale)
    color: Theme.cardBg
    border.width: 0

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: root.pad
        anchors.rightMargin: root.pad
        anchors.topMargin: root.pad
        anchors.bottomMargin: Math.max(0, root.pad - Math.round(5 * Theme.uiScale))
        spacing: Math.round(Theme.spaceSM * root.unit)

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: root.headerHeight
            spacing: Math.round(Theme.spaceSM * root.unit)

            Text {
                Layout.alignment: Qt.AlignVCenter
                text: "󰴱"
                color: Theme.accent
                font.family: Theme.fontFamily
                font.pixelSize: root.subtitlePx
            }

            Text {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                text: "COLOR PICKER"
                color: Theme.subtextDim
                font.family: Theme.fontFamily
                font.pixelSize: root.captionPx
                font.weight: Font.DemiBold
                font.letterSpacing: 1.2
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            RowLayout {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: Math.round(Theme.spaceMD * root.unit)

                Repeater {
                    model: 5
                    delegate: Item {
                        id: swatchSlot
                        required property int index
                        readonly property string hex: swatchSlot.index < ControlCenterService.colorHistory.length
                            ? ("" + ControlCenterService.colorHistory[swatchSlot.index])
                            : ""
                        readonly property bool filled: swatchSlot.hex.length > 0
                        property bool copied: false

                        Layout.fillWidth: true
                        Layout.preferredHeight: Math.round(104 * Theme.uiScale)

                        Rectangle {
                            id: swatchRim
                            anchors.top: parent.top
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: Math.round(76 * Theme.uiScale)
                            height: width
                            radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                            color: swatchSlot.filled ? Qt.rgba(0.85, 0.87, 0.89, 0.28) : "transparent"
                            border.width: 0
                            scale: swatchMouse.containsMouse && swatchSlot.filled ? 1.06 : 1.0

                            Behavior on scale { NumberAnimation { duration: 120 } }

                            Rectangle {
                                id: swatchBox
                                anchors.centerIn: parent
                                width: Math.round(72 * Theme.uiScale)
                                height: width
                                radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                                color: swatchSlot.filled ? swatchSlot.hex : Theme.cardInset
                                border.width: 0
                            }
                        }

                        Text {
                            anchors.top: swatchRim.bottom
                            anchors.topMargin: Math.round(Theme.spaceXS * Theme.uiScale)
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: swatchSlot.copied ? "Copied" : (swatchSlot.filled ? swatchSlot.hex : "")
                            color: swatchSlot.copied || swatchMouse.containsMouse ? Theme.accent : Theme.subtextDim
                            font.family: Theme.fontFamily
                            font.pixelSize: root.captionPx
                            font.weight: Font.DemiBold
                        }

                        Timer {
                            id: swatchCopiedTimer
                            interval: 1200
                            onTriggered: swatchSlot.copied = false
                        }

                        MouseArea {
                            id: swatchMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: swatchSlot.filled
                            cursorShape: swatchSlot.filled ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: {
                                ControlCenterService.copyColor(swatchSlot.hex);
                                swatchSlot.copied = true;
                                swatchCopiedTimer.restart();
                            }
                        }
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(Theme.spaceSM * root.unit)

            Text {
                visible: ControlCenterService.colorHistory.length > 0
                Layout.alignment: Qt.AlignVCenter
                text: ControlCenterService.colorHistory.length > 0 ? ControlCenterService.colorHistory[0] : ""
                color: Theme.fgSoft
                font.family: Theme.fontFamily
                font.pixelSize: root.subtitlePx
                font.weight: Font.DemiBold
            }

            Item { Layout.fillWidth: true }

            Rectangle {
                Layout.preferredWidth: pickColorLabel.implicitWidth + Math.round(Theme.spaceXL * 2 * Theme.uiScale)
                Layout.preferredHeight: Math.round(Theme.space3XL * Theme.uiScale)
                Layout.alignment: Qt.AlignVCenter
                radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                color: pickColorMouse.containsMouse
                    ? Qt.lighter(Theme.accent, 1.12)
                    : Theme.accent
                border.width: 0
                scale: pickColorMouse.pressed ? 0.985 : 1.0

                Behavior on color { ColorAnimation { duration: 120 } }
                Behavior on scale { NumberAnimation { duration: 80 } }

                Text {
                    id: pickColorLabel
                    anchors.centerIn: parent
                    text: "󰴱 Pick Color"
                    color: root.ctaInk(Theme.accent)
                    font.family: Theme.fontFamily
                    font.pixelSize: root.captionPx
                    font.weight: Font.DemiBold
                }

                MouseArea {
                    id: pickColorMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ControlCenterService.pickColor()
                }
            }
        }
    }
}
