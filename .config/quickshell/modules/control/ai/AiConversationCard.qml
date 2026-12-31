pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../../../services"

// Conversation card: header, scrollable turns/state body, scrollbar, footer.
Rectangle {
    id: conversationCard

    property var tab

    function scrollToBottom() {
        resultFlick.contentY = Math.max(0, resultFlick.contentHeight - resultFlick.height);
    }

    function resetScroll() {
        resultFlick.contentY = 0;
    }

    Layout.fillWidth: true
    Layout.fillHeight: true
    radius: Math.round(Theme.radiusWindow * Theme.uiScale)
    color: Theme.cardBg
    border.width: 0

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: conversationCard.tab.pad
        spacing: Math.round(Theme.spaceSM * Theme.uiScale)

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.round(24 * Theme.uiScale)
            spacing: Math.round(Theme.spaceSM * Theme.uiScale)

            Text {
                Layout.alignment: Qt.AlignVCenter
                text: "󰚩  AI LENS"
                color: Theme.subtextDim
                font.family: Theme.fontFamily
                font.pixelSize: conversationCard.tab.bodyPx
                font.weight: Font.DemiBold
                font.letterSpacing: 0.8
            }

            Item { Layout.fillWidth: true }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            Flickable {
                id: resultFlick
                anchors.fill: parent
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                contentWidth: width
                contentHeight: resultColumn.implicitHeight
                flickableDirection: Flickable.VerticalFlick
                interactive: contentHeight > height

                ColumnLayout {
                    id: resultColumn
                    width: resultFlick.width
                    spacing: Math.round(Theme.spaceMD * Theme.uiScale)

                    // Idle state
                    Item {
                        visible: conversationCard.tab.showIdle
                        Layout.fillWidth: true
                        Layout.preferredHeight: resultFlick.height

                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: "󰚩"
                                color: Theme.subtextDim
                                font.family: Theme.fontFamily
                                font.pixelSize: Math.round(52 * Theme.uiScale)
                            }

                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                Layout.maximumWidth: Math.round(440 * Theme.uiScale)
                                text: AiLensService.serverOnline
                                    ? "Select a region to analyze"
                                    : "Server offline - start llama-server, then press Check"
                                color: Theme.subtextDim
                                font.family: Theme.fontFamily
                                font.pixelSize: conversationCard.tab.bodyPx
                                horizontalAlignment: Text.AlignHCenter
                                wrapMode: Text.Wrap
                            }
                        }
                    }

                    // Busy state (no turns yet)
                    Item {
                        visible: conversationCard.tab.showBusy && !conversationCard.tab.hasTurns
                        Layout.fillWidth: true
                        Layout.preferredHeight: resultFlick.height

                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: "󰚩"
                                color: Theme.accent
                                font.family: Theme.fontFamily
                                font.pixelSize: Math.round(Theme.fontTitle * Theme.uiScale)
                            }

                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: AiLensService.capturing
                                    ? "Capturing region..."
                                    : "Analyzing region..."
                                color: Theme.subtext
                                font.family: Theme.fontFamily
                                font.pixelSize: conversationCard.tab.bodyPx
                            }
                        }
                    }

                    // Error state (no turns yet)
                    Item {
                        visible: conversationCard.tab.showError && !conversationCard.tab.hasTurns
                        Layout.fillWidth: true
                        Layout.preferredHeight: resultFlick.height

                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: "󰅛"
                                color: Theme.tempHot
                                font.family: Theme.fontFamily
                                font.pixelSize: Math.round(Theme.fontTitle * Theme.uiScale)
                            }

                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                Layout.maximumWidth: Math.round(440 * Theme.uiScale)
                                text: AiLensService.errorText
                                color: Theme.tempHot
                                font.family: Theme.fontFamily
                                font.pixelSize: conversationCard.tab.bodyPx
                                horizontalAlignment: Text.AlignHCenter
                                wrapMode: Text.Wrap
                            }
                        }
                    }

                    // Compact error banner when a session is already visible
                    Rectangle {
                        visible: conversationCard.tab.showError && conversationCard.tab.hasTurns
                        Layout.fillWidth: true
                        Layout.preferredHeight: errorBannerText.implicitHeight
                            + Math.round(Theme.spaceMD * 2 * Theme.uiScale)
                        radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                        color: Theme.cardInset
                        border.width: 0

                        Text {
                            id: errorBannerText
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: Math.round(Theme.spaceMD * Theme.uiScale)
                            text: AiLensService.errorText
                            color: Theme.tempHot
                            font.family: Theme.fontFamily
                            font.pixelSize: conversationCard.tab.captionPx
                            wrapMode: Text.Wrap
                        }
                    }

                    // Conversation turns (chronological)
                    Repeater {
                        model: AiLensService.turns
                        delegate: Rectangle {
                            id: turnBlock
                            required property var modelData
                            required property int index

                            Layout.fillWidth: true
                            Layout.preferredHeight: turnBody.implicitHeight
                                + Math.round(Theme.spaceMD * 2 * Theme.uiScale)
                            radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                            color: Theme.cardInset
                            border.width: 0

                            ColumnLayout {
                                id: turnBody
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: Math.round(Theme.spaceMD * Theme.uiScale)
                                spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                                    Rectangle {
                                        Layout.preferredWidth: turnBadge.implicitWidth
                                            + Math.round(Theme.spaceSM * 1.5 * Theme.uiScale)
                                        Layout.preferredHeight: Math.round(20 * Theme.uiScale)
                                        Layout.alignment: Qt.AlignVCenter
                                        radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                                        color: Qt.rgba(
                                            Theme.accent.r,
                                            Theme.accent.g,
                                            Theme.accent.b,
                                            0.18
                                        )
                                        border.width: 0

                                        Text {
                                            id: turnBadge
                                            anchors.centerIn: parent
                                            text: (turnBlock.index + 1) + "/" + AiLensService.maxTurns
                                            color: Theme.accent
                                            font.family: Theme.fontFamily
                                            font.pixelSize: conversationCard.tab.captionPx
                                            font.weight: Font.DemiBold
                                        }
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        Layout.alignment: Qt.AlignVCenter
                                        visible: String(turnBlock.modelData.userPrompt || "").length > 0
                                        text: String(turnBlock.modelData.userPrompt || "")
                                        color: Theme.subtext
                                        font.family: Theme.fontFamily
                                        font.pixelSize: conversationCard.tab.captionPx
                                        elide: Text.ElideRight
                                    }
                                }

                                Repeater {
                                    model: conversationCard.tab.turnSections(turnBlock.modelData)
                                    delegate: ColumnLayout {
                                        id: sectionBlock
                                        required property var modelData

                                        Layout.fillWidth: true
                                        spacing: Math.round(Theme.spaceXS * Theme.uiScale)

                                        Text {
                                            Layout.fillWidth: true
                                            text: sectionBlock.modelData.title
                                            color: Theme.subtextDim
                                            font.family: Theme.fontFamily
                                            font.pixelSize: conversationCard.tab.captionPx
                                            font.weight: Font.DemiBold
                                            font.letterSpacing: 0.8
                                        }

                                        TextEdit {
                                            Layout.fillWidth: true
                                            Layout.preferredHeight: Math.max(
                                                contentHeight,
                                                Math.round(conversationCard.tab.bodyPx * 1.4)
                                            )
                                            text: sectionBlock.modelData.body
                                            readOnly: true
                                            selectByMouse: true
                                            activeFocusOnPress: true
                                            wrapMode: TextEdit.Wrap
                                            textFormat: TextEdit.PlainText
                                            color: Theme.fgSoft
                                            selectionColor: Theme.accent
                                            selectedTextColor: Theme.panelBg
                                            font.family: Theme.fontFamily
                                            font.pixelSize: conversationCard.tab.bodyPx
                                            padding: 0

                                            Keys.onEscapePressed: conversationCard.tab.endSession()
                                            Keys.onPressed: function(event) {
                                                if ((event.modifiers & Qt.ControlModifier)
                                                    && event.key === Qt.Key_C
                                                    && selectedText.length > 0) {
                                                    AiLensService.copySelected(selectedText);
                                                    event.accepted = true;
                                                }
                                            }
                                        }
                                    }
                                }

                                ColumnLayout {
                                    id: sourcesBlock
                                    visible: conversationCard.tab.turnSources(turnBlock.modelData).length > 0
                                    Layout.fillWidth: true
                                    spacing: Math.round(Theme.spaceXS * Theme.uiScale)

                                    Text {
                                        Layout.fillWidth: true
                                        text: "SOURCES"
                                        color: Theme.subtextDim
                                        font.family: Theme.fontFamily
                                        font.pixelSize: conversationCard.tab.captionPx
                                        font.weight: Font.DemiBold
                                        font.letterSpacing: 0.8
                                    }

                                    Repeater {
                                        model: conversationCard.tab.turnSources(turnBlock.modelData)
                                        delegate: Rectangle {
                                            id: sourceRow
                                            required property var modelData

                                            Layout.fillWidth: true
                                            Layout.preferredHeight: sourceTitle.implicitHeight
                                                + sourceHint.implicitHeight
                                                + Math.round(Theme.spaceXS * 2 * Theme.uiScale)
                                            radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                                            color: sourceMouse.containsMouse
                                                ? Theme.cardBgHover
                                                : "transparent"
                                            border.width: 0

                                            Behavior on color { ColorAnimation { duration: Theme.hoverDuration; easing.type: Easing.OutCubic } }

                                            ColumnLayout {
                                                anchors.fill: parent
                                                anchors.leftMargin: Math.round(Theme.spaceXS * Theme.uiScale)
                                                anchors.rightMargin: Math.round(Theme.spaceXS * Theme.uiScale)
                                                spacing: 0

                                                Text {
                                                    id: sourceTitle
                                                    Layout.fillWidth: true
                                                    text: String(sourceRow.modelData.title
                                                        || sourceRow.modelData.url)
                                                    color: sourceMouse.containsMouse
                                                        ? Theme.accent
                                                        : Theme.fgSoft
                                                    font.family: Theme.fontFamily
                                                    font.pixelSize: conversationCard.tab.captionPx
                                                    font.weight: Font.Medium
                                                    elide: Text.ElideRight
                                                }

                                                Text {
                                                    id: sourceHint
                                                    Layout.fillWidth: true
                                                    text: conversationCard.tab.sourceDomain(sourceRow.modelData.url)
                                                    color: Theme.subtextDim
                                                    font.family: Theme.fontFamily
                                                    font.pixelSize: conversationCard.tab.captionPx
                                                    elide: Text.ElideRight
                                                }
                                            }

                                            MouseArea {
                                                id: sourceMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: AiLensService.openUrl(sourceRow.modelData.url)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Inline busy indicator while following up
                    RowLayout {
                        visible: conversationCard.tab.showBusy && conversationCard.tab.hasTurns
                        Layout.fillWidth: true
                        Layout.preferredHeight: Math.round(22 * Theme.uiScale)
                        spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                        Rectangle {
                            Layout.preferredWidth: Math.round(8 * Theme.uiScale)
                            Layout.preferredHeight: Math.round(8 * Theme.uiScale)
                            Layout.alignment: Qt.AlignVCenter
                            radius: width / 2
                            color: Theme.accent
                        }

                        Text {
                            Layout.alignment: Qt.AlignVCenter
                            text: "Analyzing follow-up..."
                            color: Theme.subtext
                            font.family: Theme.fontFamily
                            font.pixelSize: conversationCard.tab.captionPx
                        }
                    }
                }
            }

            // Slim scrollbar indicator for the conversation
            Item {
                visible: resultFlick.contentHeight > resultFlick.height
                anchors.right: parent.right
                anchors.rightMargin: Math.round(1 * Theme.uiScale)
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: Math.max(3, Math.round(3 * Theme.uiScale))

                Rectangle {
                    width: parent.width
                    radius: width / 2
                    color: Theme.subtextDim
                    opacity: 0.55
                    height: resultFlick.contentHeight > resultFlick.height
                        ? Math.max(Math.round(12 * Theme.uiScale),
                            resultFlick.height * (resultFlick.height / resultFlick.contentHeight))
                        : 0
                    y: resultFlick.contentHeight > resultFlick.height
                        ? (resultFlick.height - height) * Math.max(0, Math.min(1,
                            resultFlick.contentY
                                / (resultFlick.contentHeight - resultFlick.height)))
                        : 0
                }
            }
        }

        // Footer row
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.round(26 * Theme.uiScale)
            spacing: Math.round(Theme.spaceSM * Theme.uiScale)

            Text {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                text: conversationCard.tab.metadataText
                color: Theme.subtextDim
                font.family: Theme.fontFamily
                font.pixelSize: conversationCard.tab.captionPx
                elide: Text.ElideRight
            }

            Rectangle {
                visible: AiLensService.latestSearchQuery.length > 0 && !conversationCard.tab.showBusy
                Layout.preferredWidth: searchLabel.implicitWidth + Math.round(Theme.spaceSM * 2 * Theme.uiScale)
                Layout.preferredHeight: Math.round(26 * Theme.uiScale)
                Layout.alignment: Qt.AlignVCenter
                radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                color: searchMouse.pressed
                    ? Theme.cardBgPressed
                    : (searchMouse.containsMouse ? Theme.cardBgHover : "transparent")
                border.width: 0

                Behavior on color { ColorAnimation { duration: Theme.hoverDuration; easing.type: Easing.OutCubic } }

                Text {
                    id: searchLabel
                    anchors.centerIn: parent
                    text: "󰖟 Search"
                    color: searchMouse.containsMouse ? Theme.accent : Theme.subtext
                    font.family: Theme.fontFamily
                    font.pixelSize: conversationCard.tab.captionPx
                    font.weight: Font.DemiBold
                }

                MouseArea {
                    id: searchMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: AiLensService.searchQueryNow()
                }
            }

            Rectangle {
                visible: AiLensService.sessionActive
                    || conversationCard.tab.hasTurns
                    || AiLensService.errorText.length > 0
                    || conversationCard.tab.showBusy
                Layout.preferredWidth: clearLabel.implicitWidth + Math.round(Theme.spaceSM * 2 * Theme.uiScale)
                Layout.preferredHeight: Math.round(26 * Theme.uiScale)
                Layout.alignment: Qt.AlignVCenter
                radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                color: clearMouse.pressed
                    ? Theme.cardBgPressed
                    : (clearMouse.containsMouse && !conversationCard.tab.showBusy
                        ? Theme.cardBgHover
                        : "transparent")
                border.width: 0
                opacity: conversationCard.tab.showBusy ? 0.5 : 1.0

                Behavior on color { ColorAnimation { duration: Theme.hoverDuration; easing.type: Easing.OutCubic } }

                Text {
                    id: clearLabel
                    anchors.centerIn: parent
                    text: "󰃢 Clear"
                    color: clearMouse.containsMouse && !conversationCard.tab.showBusy ? Theme.tempHot : Theme.subtext
                    font.family: Theme.fontFamily
                    font.pixelSize: conversationCard.tab.captionPx
                    font.weight: Font.DemiBold
                }

                MouseArea {
                    id: clearMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: !conversationCard.tab.showBusy
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: conversationCard.tab.endSession()
                }
            }
        }
    }
}
