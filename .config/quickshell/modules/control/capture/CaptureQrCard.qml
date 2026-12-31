pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../../../services"

Rectangle {
    id: root

    property bool scanCopied: false

    property int pad: 0
    property real unit: Theme.uiScale
    property int headerHeight: Math.round(26 * Theme.uiScale)
    property int captionPx: Math.max(12, Math.round((Theme.fontCaption + 1) * Theme.uiScale))
    property int bodyPx: Math.max(12, Math.round((Theme.fontBody + 1) * Theme.uiScale))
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
        spacing: Math.round(Theme.spaceXS * root.unit)

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: root.headerHeight
            spacing: Math.round(Theme.spaceSM * root.unit)

            Text {
                Layout.alignment: Qt.AlignVCenter
                text: "󰐲"
                color: Theme.accent
                font.family: Theme.fontFamily
                font.pixelSize: root.subtitlePx
            }

            Text {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                text: "QR SCAN"
                color: Theme.subtextDim
                font.family: Theme.fontFamily
                font.pixelSize: root.captionPx
                font.weight: Font.DemiBold
                font.letterSpacing: 1.2
            }
        }

        Text {
            Layout.fillWidth: true
            text: "Select a region containing a QR code"
            color: Theme.subtextDim
            font.family: Theme.fontFamily
            font.pixelSize: root.bodyPx
            elide: Text.ElideRight
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.round(Theme.space3XL * Theme.uiScale)
            radius: Math.round(Theme.radiusSmall * Theme.uiScale)
            color: scanActionMouse.containsMouse
                ? Qt.lighter(Theme.accent, 1.12)
                : Theme.accent
            border.width: 0
            scale: scanActionMouse.pressed ? 0.985 : 1.0

            Behavior on color { ColorAnimation { duration: 120 } }
            Behavior on scale { NumberAnimation { duration: 80 } }

            Text {
                anchors.centerIn: parent
                text: "󰐲 Scan QR"
                color: root.ctaInk(Theme.accent)
                font.family: Theme.fontFamily
                font.pixelSize: root.captionPx
                font.weight: Font.DemiBold
            }

            MouseArea {
                id: scanActionMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: ControlCenterService.runScan()
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: Math.round(88 * Theme.uiScale)
            Layout.maximumHeight: Math.round(132 * Theme.uiScale)
            radius: Math.round(Theme.radiusSmall * Theme.uiScale)
            color: Theme.cardInset
            border.width: 0

            RowLayout {
                anchors.fill: parent
                anchors.margins: Math.round(Theme.spaceSM * Theme.uiScale)
                spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                Text {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    text: ControlCenterService.lastScanText.length > 0
                        ? ControlCenterService.lastScanText
                        : "No scan yet"
                    color: ControlCenterService.lastScanText.length > 0 ? Theme.fgSoft : Theme.subtextDim
                    font.family: Theme.fontFamily
                    font.pixelSize: root.bodyPx
                    wrapMode: Text.Wrap
                    maximumLineCount: 4
                    elide: Text.ElideRight
                    verticalAlignment: Text.AlignVCenter
                }

                Rectangle {
                    visible: ControlCenterService.lastScanFullText.length > 0
                    Layout.preferredWidth: scanCopyLabel.implicitWidth + Math.round(Theme.spaceMD * 2 * Theme.uiScale)
                    Layout.preferredHeight: Math.round(26 * Theme.uiScale)
                    Layout.alignment: Qt.AlignVCenter
                    radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                    color: scanCopyMouse.pressed ? Theme.cardBgPressed : (scanCopyMouse.containsMouse ? Theme.cardBgHover : Theme.cardInset)
                    border.width: 0

                    Behavior on color { ColorAnimation { duration: 120 } }

                    Text {
                        id: scanCopyLabel
                        anchors.centerIn: parent
                        text: root.scanCopied ? "Copied" : "󰆏 Copy"
                        color: root.scanCopied || scanCopyMouse.containsMouse ? Theme.accent : Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: root.captionPx
                        font.weight: Font.DemiBold
                    }

                    Timer {
                        id: scanCopiedTimer
                        interval: 1200
                        onTriggered: root.scanCopied = false
                    }

                    MouseArea {
                        id: scanCopyMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: ControlCenterService.lastScanFullText.length > 0
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            ControlCenterService.copyScanText();
                            root.scanCopied = true;
                            scanCopiedTimer.restart();
                        }
                    }
                }
            }
        }
    }
}
