pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../../../services"

Rectangle {
    id: root

    property bool lastCopied: false
    property int rowHeight: Math.round(28 * Theme.uiScale)
    property int segmentRadius: Math.max(0, Math.round(Theme.radiusSmall * Theme.uiScale))
    property int captionPx: Math.max(12, Math.round((Theme.fontCaption + 1) * Theme.uiScale))

    function recordBasename(path) {
        const s = "" + (path || "");
        const idx = s.lastIndexOf("/");
        return idx >= 0 && idx < s.length - 1 ? s.slice(idx + 1) : s;
    }

    visible: ControlCenterService.lastRecordPath !== ""
    Layout.fillWidth: true
    Layout.preferredHeight: rowHeight
    radius: Math.round(Theme.radiusSmall * Theme.uiScale)
    color: Theme.cardInset
    border.width: 0

    Timer {
        id: recCopiedTimer
        interval: 1200
        onTriggered: root.lastCopied = false
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Math.round(Theme.spaceSM * Theme.uiScale)
        anchors.rightMargin: Math.round(Theme.spaceXS * Theme.uiScale)
        spacing: Math.round(Theme.spaceXS * Theme.uiScale)

        Text {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            text: root.recordBasename(ControlCenterService.lastRecordPath)
            color: Theme.subtextDim
            font.family: Theme.fontFamily
            font.pixelSize: root.captionPx
            font.weight: Font.DemiBold
            elide: Text.ElideMiddle
        }

        Rectangle {
            id: lastOpenButton
            Layout.preferredWidth: lastOpenLabel.implicitWidth + Math.round(12 * Theme.uiScale)
            Layout.preferredHeight: Math.round(22 * Theme.uiScale)
            Layout.alignment: Qt.AlignVCenter
            radius: root.segmentRadius
            color: lastOpenMouse.containsMouse ? Theme.cardBgHover : "transparent"
            border.width: 0

            Behavior on color { ColorAnimation { duration: 120 } }

            Text {
                id: lastOpenLabel
                anchors.centerIn: parent
                text: "Open"
                color: Theme.fgSoft
                font.family: Theme.fontFamily
                font.pixelSize: root.captionPx
                font.weight: Font.DemiBold
            }

            MouseArea {
                id: lastOpenMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: ControlCenterService.openLastRecord()
            }
        }

        Rectangle {
            id: lastDirButton
            Layout.preferredWidth: lastDirLabel.implicitWidth + Math.round(12 * Theme.uiScale)
            Layout.preferredHeight: Math.round(22 * Theme.uiScale)
            Layout.alignment: Qt.AlignVCenter
            radius: root.segmentRadius
            color: lastDirMouse.containsMouse ? Theme.cardBgHover : "transparent"
            border.width: 0

            Behavior on color { ColorAnimation { duration: 120 } }

            Text {
                id: lastDirLabel
                anchors.centerIn: parent
                text: "Dir"
                color: Theme.fgSoft
                font.family: Theme.fontFamily
                font.pixelSize: root.captionPx
                font.weight: Font.DemiBold
            }

            MouseArea {
                id: lastDirMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: ControlCenterService.openLastRecordFolder()
            }
        }

        Rectangle {
            id: lastCopyButton
            Layout.preferredWidth: lastCopyLabel.implicitWidth + Math.round(12 * Theme.uiScale)
            Layout.preferredHeight: Math.round(22 * Theme.uiScale)
            Layout.alignment: Qt.AlignVCenter
            radius: root.segmentRadius
            color: lastCopyMouse.containsMouse ? Theme.cardBgHover : "transparent"
            border.width: 0

            Behavior on color { ColorAnimation { duration: 120 } }

            Text {
                id: lastCopyLabel
                anchors.centerIn: parent
                text: root.lastCopied ? "Copied" : "Copy"
                color: root.lastCopied ? Theme.accent : Theme.fgSoft
                font.family: Theme.fontFamily
                font.pixelSize: root.captionPx
                font.weight: Font.DemiBold
            }

            MouseArea {
                id: lastCopyMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    ControlCenterService.copyLastRecordPath();
                    root.lastCopied = true;
                    recCopiedTimer.restart();
                }
            }
        }
    }
}
