pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../../../services"

// Controls card: mode segments, prompt/follow-up input, toggles, action control.
Rectangle {
    id: controlCard

    property var tab
    property alias promptText: promptInput.text
    property alias splitControl: askSplitControl

    readonly property int inputBoxTargetHeight: {
        if (promptInput.text.length === 0 && !promptInput.activeFocus) {
            return controlCard.tab.controlHeight;
        }
        return Math.min(
            Math.round(112 * Theme.uiScale),
            Math.max(
                controlCard.tab.controlHeight,
                Math.ceil(promptInput.contentHeight) + Math.round(18 * Theme.uiScale)
            )
        );
    }
    readonly property int controlCardTargetHeight: Math.max(
        controlCard.tab.controlCardHeight,
        controlCard.inputBoxTargetHeight + Math.round(20 * Theme.uiScale)
    )

    function clearPrompt() {
        promptInput.text = "";
    }

    function focusPrompt() {
        promptInput.forceActiveFocus();
    }

    Layout.fillWidth: true
    Layout.preferredHeight: controlCardTargetHeight
    Behavior on Layout.preferredHeight {
        NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
    }
    radius: Math.round(Theme.radiusWindow * Theme.uiScale)
    color: Theme.cardBg
    border.width: 0

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: controlCard.tab.pad
        anchors.rightMargin: controlCard.tab.pad
        spacing: Math.round(Theme.spaceSM * Theme.uiScale)

        Rectangle {
            Layout.preferredWidth: Math.round(216 * Theme.uiScale)
            Layout.preferredHeight: controlCard.tab.controlHeight
            Layout.alignment: Qt.AlignBottom
            radius: Math.round(Theme.radiusPill * Theme.uiScale)
            color: Theme.cardInset
            border.width: 0

            RowLayout {
                anchors.fill: parent
                anchors.margins: controlCard.tab.segmentPad
                spacing: 0

                Repeater {
                    model: controlCard.tab.modeOptions
                    delegate: Rectangle {
                        id: modeSeg
                        required property var modelData
                        readonly property bool selected: AiLensService.mode === modeSeg.modelData.value

                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.minimumWidth: 0
                        radius: controlCard.tab.segmentRadius
                        color: modeSeg.selected
                            ? Qt.rgba(
                                Theme.accent.r,
                                Theme.accent.g,
                                Theme.accent.b,
                                modeMouse.containsMouse && !controlCard.tab.showBusy ? 0.30 : 0.22
                            )
                            : (modeMouse.containsMouse && !controlCard.tab.showBusy
                                ? Theme.cardBgHover
                                : "transparent")
                        border.width: 0

                        Behavior on color { ColorAnimation { duration: Theme.hoverDuration } }

                        Text {
                            anchors.centerIn: parent
                            text: modeSeg.modelData.label
                            color: modeSeg.selected ? Theme.fgSoft : Theme.subtextDim
                            font.family: Theme.fontFamily
                            font.pixelSize: controlCard.tab.captionPx
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }

                        MouseArea {
                            id: modeMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: !controlCard.tab.showBusy
                            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: AiLensService.setMode(modeSeg.modelData.value)
                        }
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: controlCard.inputBoxTargetHeight
            Layout.alignment: Qt.AlignBottom
            Behavior on Layout.preferredHeight {
                NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
            }
            radius: Math.round(Theme.radiusSmall * Theme.uiScale)
            color: Theme.cardInset
            border.width: 0

            Text {
                anchors.fill: parent
                anchors.leftMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                anchors.rightMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                verticalAlignment: Text.AlignVCenter
                visible: promptInput.text.length === 0
                text: controlCard.tab.inputPlaceholder
                color: Theme.subtextDim
                font.family: Theme.fontFamily
                font.pixelSize: controlCard.tab.bodyPx
                elide: Text.ElideRight
            }

            Flickable {
                id: promptFlick
                anchors.fill: parent
                anchors.leftMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                anchors.rightMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                anchors.topMargin: Math.round(9 * Theme.uiScale)
                anchors.bottomMargin: Math.round(9 * Theme.uiScale)
                clip: true
                interactive: contentHeight > height
                contentWidth: width
                contentHeight: promptInput.height
                boundsBehavior: Flickable.StopAtBounds

                TextEdit {
                    id: promptInput
                    width: promptFlick.width
                    height: Math.max(promptFlick.height, promptInput.contentHeight)
                    wrapMode: TextEdit.Wrap
                    verticalAlignment: TextEdit.AlignVCenter
                    color: Theme.fgSoft
                    selectionColor: Theme.accent
                    selectedTextColor: Theme.fgSoft
                    font.family: Theme.fontFamily
                    font.pixelSize: controlCard.tab.bodyPx
                    selectByMouse: true
                    topPadding: 0
                    bottomPadding: 0

                    onCursorRectangleChanged: {
                        if (cursorRectangle.y - 4 < promptFlick.contentY) {
                            promptFlick.contentY = Math.max(0, cursorRectangle.y - 4);
                        } else if (cursorRectangle.y + cursorRectangle.height + 4 > promptFlick.contentY + promptFlick.height) {
                            promptFlick.contentY = Math.max(0, Math.min(
                                Math.max(0, promptFlick.contentHeight - promptFlick.height),
                                cursorRectangle.y + cursorRectangle.height + 4 - promptFlick.height
                            ));
                        }
                    }

                    Keys.onReturnPressed: (event) => {
                        if (event.modifiers & Qt.ShiftModifier) {
                            event.accepted = false;
                            return;
                        }
                        event.accepted = true;
                        controlCard.tab.submitInput();
                    }
                    Keys.onEnterPressed: (event) => {
                        if (event.modifiers & Qt.ShiftModifier) {
                            event.accepted = false;
                            return;
                        }
                        event.accepted = true;
                        controlCard.tab.submitInput();
                    }
                    Keys.onEscapePressed: controlCard.tab.endSession()
                }
            }
        }

        Rectangle {
            visible: AiLensService.sessionActive && !controlCard.tab.showBusy
            Layout.preferredWidth: newLabel.implicitWidth + Math.round(Theme.spaceSM * 2 * Theme.uiScale)
            Layout.preferredHeight: controlCard.tab.controlHeight
            Layout.alignment: Qt.AlignBottom
            radius: Math.round(Theme.radiusSmall * Theme.uiScale)
            color: newMouse.pressed
                ? Theme.cardBgPressed
                : (newMouse.containsMouse ? Theme.cardBgHover : "transparent")
            border.width: 0

            Behavior on color { ColorAnimation { duration: Theme.hoverDuration; easing.type: Easing.OutCubic } }

            Text {
                id: newLabel
                anchors.centerIn: parent
                text: "New"
                color: newMouse.containsMouse ? Theme.accent : Theme.subtext
                font.family: Theme.fontFamily
                font.pixelSize: controlCard.tab.captionPx
                font.weight: Font.DemiBold
            }

            MouseArea {
                id: newMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    AiLensService.startScan("");
                    promptInput.text = "";
                }
            }
        }

        Rectangle {
            Layout.preferredWidth: thinkLabel.implicitWidth + Math.round(Theme.spaceMD * 2 * Theme.uiScale)
            Layout.preferredHeight: controlCard.tab.controlHeight
            Layout.alignment: Qt.AlignBottom
            radius: Math.round(Theme.radiusSmall * Theme.uiScale)
            color: AiLensService.thinking
                ? Theme.accent
                : (thinkMouse.pressed
                    ? Theme.cardBgPressed
                    : (thinkMouse.containsMouse && !controlCard.tab.inputBlocked
                        ? Theme.panelBgSoft
                        : "transparent"))
            border.width: 0
            opacity: controlCard.tab.inputBlocked ? 0.5 : 1.0

            Behavior on color { ColorAnimation { duration: Theme.hoverDuration; easing.type: Easing.OutCubic } }

            Text {
                id: thinkLabel
                anchors.centerIn: parent
                text: "THINK"
                color: AiLensService.thinking
                    ? controlCard.tab.ctaInk(Theme.accent)
                    : (thinkMouse.containsMouse && !controlCard.tab.inputBlocked
                        ? Theme.fgSoft
                        : Theme.subtextDim)
                font.family: Theme.fontFamily
                font.pixelSize: controlCard.tab.captionPx
                font.weight: AiLensService.thinking ? Font.Bold : Font.Medium
            }

            MouseArea {
                id: thinkMouse
                anchors.fill: parent
                hoverEnabled: true
                enabled: !controlCard.tab.inputBlocked
                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: AiLensService.toggleThinking()
            }
        }

        Rectangle {
            Layout.preferredWidth: webLabel.implicitWidth + Math.round(Theme.spaceMD * 2 * Theme.uiScale)
            Layout.preferredHeight: controlCard.tab.controlHeight
            Layout.alignment: Qt.AlignBottom
            radius: Math.round(Theme.radiusSmall * Theme.uiScale)
            color: AiLensService.webSearch
                ? Theme.accent
                : (webMouse.pressed
                    ? Theme.cardBgPressed
                    : (webMouse.containsMouse && !controlCard.tab.inputBlocked
                        && AiLensService.mode === "ask"
                        ? Theme.panelBgSoft
                        : "transparent"))
            border.width: 0
            opacity: (controlCard.tab.inputBlocked ? 0.5 : 1.0)
                * (AiLensService.mode === "ask" ? 1.0 : 0.55)

            Behavior on color { ColorAnimation { duration: Theme.hoverDuration; easing.type: Easing.OutCubic } }

            Text {
                id: webLabel
                anchors.centerIn: parent
                text: "WEB"
                color: AiLensService.webSearch
                    ? controlCard.tab.ctaInk(Theme.accent)
                    : (webMouse.containsMouse && !controlCard.tab.inputBlocked
                        && AiLensService.mode === "ask"
                        ? Theme.fgSoft
                        : Theme.subtextDim)
                font.family: Theme.fontFamily
                font.pixelSize: controlCard.tab.captionPx
                font.weight: AiLensService.webSearch ? Font.Bold : Font.Medium
            }

            MouseArea {
                id: webMouse
                anchors.fill: parent
                hoverEnabled: true
                enabled: !controlCard.tab.inputBlocked && AiLensService.mode === "ask"
                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: AiLensService.toggleWebSearch()
            }
        }

        Rectangle {
            id: askSplitControl
            visible: controlCard.tab.splitControlVisible
            Layout.preferredWidth: Math.round(128 * Theme.uiScale)
            Layout.preferredHeight: controlCard.tab.controlHeight
            Layout.alignment: Qt.AlignBottom
            color: "transparent"
            border.width: 0

            Row {
                anchors.fill: parent
                spacing: Math.round(2 * Theme.uiScale)

                Rectangle {
                    id: splitMainButton
                    readonly property bool isText: controlCard.tab.askInputMode === "text"
                    readonly property bool disabled: controlCard.tab.splitMainDisabled
                    width: parent.width - splitChevron.width - parent.spacing
                    height: parent.height
                    radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                    color: splitMainButton.disabled
                        ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.45)
                        : (splitMainMouse.containsMouse
                            ? Qt.lighter(Theme.accent, 1.12)
                            : Theme.accent)
                    border.width: 0
                    scale: splitMainMouse.pressed && !splitMainButton.disabled ? 0.985 : 1.0

                    Behavior on color { ColorAnimation { duration: Theme.hoverDuration } }
                    Behavior on scale { NumberAnimation { duration: Theme.pressDuration } }

                    Text {
                        anchors.centerIn: parent
                        text: splitMainButton.isText ? "Ask" : "Scan"
                        color: controlCard.tab.ctaInk(Theme.accent)
                        font.family: Theme.fontFamily
                        font.pixelSize: controlCard.tab.bodyPx
                        font.weight: Font.DemiBold
                    }

                    MouseArea {
                        id: splitMainMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: !splitMainButton.disabled
                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: {
                            controlCard.tab.scanMenuOpen = false;
                            controlCard.tab.primaryAction();
                        }
                    }
                }

                Rectangle {
                    id: splitChevron
                    width: Math.round(28 * Theme.uiScale)
                    height: parent.height
                    radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                    color: splitChevronMouse.pressed
                        ? Theme.cardBgPressed
                        : (splitChevronMouse.containsMouse
                            ? Theme.cardBgHover
                            : Theme.cardInset)
                    border.width: 0

                    Behavior on color { ColorAnimation { duration: Theme.hoverDuration } }

                    Text {
                        anchors.centerIn: parent
                        text: "▾"
                        color: splitChevronMouse.containsMouse
                            ? Theme.fgSoft
                            : Theme.subtext
                        font.family: Theme.fontFamily
                        font.pixelSize: controlCard.tab.captionPx
                    }

                    MouseArea {
                        id: splitChevronMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: controlCard.tab.scanMenuOpen = !controlCard.tab.scanMenuOpen
                    }
                }
            }
        }

        Rectangle {
            visible: !controlCard.tab.splitControlVisible
            Layout.preferredWidth: Math.round(128 * Theme.uiScale)
            Layout.preferredHeight: controlCard.tab.controlHeight
            Layout.alignment: Qt.AlignBottom
            radius: Math.round(Theme.radiusSmall * Theme.uiScale)
            color: controlCard.tab.inputBlocked
                ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.45)
                : (scanMouse.containsMouse
                    ? Qt.lighter(Theme.accent, 1.12)
                    : Theme.accent)
            border.width: 0
            scale: scanMouse.pressed && !controlCard.tab.inputBlocked ? 0.985 : 1.0

            Behavior on color { ColorAnimation { duration: Theme.hoverDuration } }
            Behavior on scale { NumberAnimation { duration: Theme.pressDuration } }

            Text {
                anchors.centerIn: parent
                text: controlCard.tab.primaryLabel
                color: controlCard.tab.ctaInk(Theme.accent)
                font.family: Theme.fontFamily
                font.pixelSize: controlCard.tab.bodyPx
                font.weight: Font.DemiBold
            }

            MouseArea {
                id: scanMouse
                anchors.fill: parent
                hoverEnabled: true
                enabled: !controlCard.tab.inputBlocked
                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: controlCard.tab.primaryAction()
            }
        }
    }
}
