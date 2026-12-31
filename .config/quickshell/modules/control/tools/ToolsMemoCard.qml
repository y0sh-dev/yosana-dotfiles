import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../../services"

Rectangle {
    id: toolsMemoCard
    required property var host
    Layout.fillWidth: true
    Layout.fillHeight: true
    radius: Math.round(Theme.radiusWindow * Theme.uiScale)
    color: Theme.cardBg
    border.width: 0

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Math.round(18 * Theme.uiScale)
        spacing: Math.round(Theme.spaceMD * Theme.uiScale)

        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(Theme.spaceSM * Theme.uiScale)

            Text {
                Layout.alignment: Qt.AlignVCenter
                text: "󰠮"
                color: Theme.accent
                font.family: Theme.fontFamily
                font.pixelSize: host.subtitlePx
            }

            Text {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                text: "MEMO"
                color: Theme.subtextDim
                font.family: Theme.fontFamily
                font.pixelSize: host.captionPx
                font.weight: Font.DemiBold
                font.letterSpacing: 1.2
            }

            Rectangle {
                Layout.preferredWidth: copyMemoLabel.implicitWidth + Math.round(Theme.spaceSM * 2 * Theme.uiScale)
                Layout.preferredHeight: Math.round(26 * Theme.uiScale)
                Layout.alignment: Qt.AlignVCenter
                radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                color: copyMemoMouse.pressed
                    ? Theme.cardBgPressed
                    : (copyMemoMouse.containsMouse ? Theme.cardBgHover : "transparent")
                border.width: 0
                Behavior on color { ColorAnimation { duration: Theme.hoverDuration; easing.type: Easing.OutCubic } }

                Text {
                    id: copyMemoLabel
                    anchors.centerIn: parent
                    text: "󰆏 Copy"
                    color: copyMemoMouse.containsMouse ? Theme.accent : Theme.subtextDim
                    font.family: Theme.fontFamily
                    font.pixelSize: host.captionPx
                    font.weight: Font.DemiBold
                }

                MouseArea {
                    id: copyMemoMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ControlCenterService.copyMemo()
                }
            }

            Rectangle {
                Layout.preferredWidth: clearMemoLabel.implicitWidth + Math.round(Theme.spaceSM * 2 * Theme.uiScale)
                Layout.preferredHeight: Math.round(26 * Theme.uiScale)
                Layout.alignment: Qt.AlignVCenter
                radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                color: clearMemoMouse.pressed
                    ? Theme.cardBgPressed
                    : (clearMemoMouse.containsMouse ? Theme.cardBgHover : "transparent")
                border.width: 0
                Behavior on color { ColorAnimation { duration: Theme.hoverDuration; easing.type: Easing.OutCubic } }

                Text {
                    id: clearMemoLabel
                    anchors.centerIn: parent
                    text: "󰃢 Clear"
                    color: clearMemoMouse.containsMouse ? Theme.tempHot : Theme.subtextDim
                    font.family: Theme.fontFamily
                    font.pixelSize: host.captionPx
                    font.weight: Font.DemiBold
                }

                MouseArea {
                    id: clearMemoMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: memoArea.text = ""
                }
            }
        }

        Flickable {
            id: memoFlick

            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            contentWidth: width
            contentHeight: Math.max(height, memoArea.implicitHeight)

            TextArea {
                id: memoArea
                property bool syncing: false

                width: memoFlick.width
                height: Math.max(memoFlick.height, implicitHeight)
                text: ControlCenterService.memoText
                placeholderText: "Write a quick note..."
                placeholderTextColor: Theme.subtextDim
                color: Theme.fgSoft
                font.family: Theme.fontFamily
                font.pixelSize: host.bodyPx
                wrapMode: TextEdit.Wrap
                selectByMouse: true
                clip: true
                padding: Math.round(Theme.spaceMD * Theme.uiScale)
                background: Rectangle {
                    color: Theme.cardInset
                    radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                    border.width: 0
                }

                onTextChanged: {
                    if (memoArea.syncing) return;
                    if (text !== ControlCenterService.memoText) {
                        ControlCenterService.saveMemo(text);
                    }
                }

                Connections {
                    target: ControlCenterService
                    function onMemoTextChanged() {
                        if (memoArea.text === ControlCenterService.memoText) return;
                        memoArea.syncing = true;
                        memoArea.text = ControlCenterService.memoText;
                        memoArea.syncing = false;
                    }
                }
            }
        }
    }
}
