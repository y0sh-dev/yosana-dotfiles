pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../../services"

// AI tab: borderless stacked cards for local VLM region analysis.
// Panel close is requested by AiLensService before slurp/grim capture.
Item {
    id: aiTabRoot

    property bool active: false
    property int cardGap: 0

    readonly property int gap: aiTabRoot.cardGap > 0
        ? aiTabRoot.cardGap
        : Math.round(Theme.spaceXL * Theme.uiScale)
    readonly property int pad: Math.round(18 * Theme.uiScale)
    readonly property int unit: Theme.uiScale
    readonly property int controlHeight: Math.round((Theme.space2XL + Theme.spaceXS) * Theme.uiScale)
    readonly property int segmentPad: Math.round(Theme.spaceXS * 0.75 * Theme.uiScale)
    readonly property int segmentRadius: Math.max(0, Math.round(Theme.radiusSmall * Theme.uiScale))

    readonly property int statusCardHeight: aiTabRoot.pad * 2 + aiTabRoot.controlHeight
    readonly property int controlCardHeight: aiTabRoot.pad * 2
        + aiTabRoot.controlHeight * 2
        + Math.round(Theme.spaceSM * Theme.uiScale)

    readonly property var modeOptions: [
        { value: "ask", label: "ASK" },
        { value: "ocr", label: "OCR" },
        { value: "translate", label: "TRANS" }
    ]

    readonly property string serverLabel: {
        if (AiLensService.serverChecking) return "CHECKING";
        if (AiLensService.serverOnline) return "ONLINE";
        return "OFFLINE";
    }

    readonly property bool showBusy: AiLensService.busy
    readonly property bool showError: !AiLensService.busy && AiLensService.errorText.length > 0
    readonly property bool showResult: !AiLensService.busy
        && AiLensService.errorText.length === 0
        && AiLensService.hasResult
    readonly property bool showIdle: !AiLensService.busy
        && AiLensService.errorText.length === 0
        && !AiLensService.hasResult

    readonly property var resultSections: {
        const sections = [];
        if (AiLensService.summaryJa.length > 0) {
            sections.push({
                title: "SUMMARY",
                body: AiLensService.summaryJa,
                copyLabel: "Summary copied"
            });
        }
        if (AiLensService.translationJa.length > 0) {
            sections.push({
                title: "TRANSLATION",
                body: AiLensService.translationJa,
                copyLabel: "Translation copied"
            });
        }
        if (AiLensService.extractedText.length > 0) {
            sections.push({
                title: "EXTRACTED TEXT",
                body: AiLensService.extractedText,
                copyLabel: "Extracted text copied"
            });
        }
        if (AiLensService.searchQuery.length > 0) {
            sections.push({
                title: "SEARCH QUERY",
                body: AiLensService.searchQuery,
                copyLabel: "Search query copied"
            });
        }
        return sections;
    }

    readonly property string combinedText: aiTabRoot.combinedResultText()

    readonly property string metadataText: {
        if (!AiLensService.hasResult) return "";
        const parts = [];
        if (AiLensService.modelName.length > 0) {
            const segments = String(AiLensService.modelName).split("/");
            parts.push(segments[segments.length - 1]);
        }
        if (AiLensService.elapsedMs > 0) {
            parts.push(Math.round(AiLensService.elapsedMs) + " ms");
        }
        if (AiLensService.promptTokens > 0 || AiLensService.completionTokens > 0) {
            parts.push(AiLensService.promptTokens + "+" + AiLensService.completionTokens + " tok");
        }
        return parts.join(" · ");
    }

    function ctaInk(bg) {
        return Theme.relativeLuminance(bg) > 0.35 ? "#0b0e14" : "#f0f4f8";
    }

    function combinedResultText() {
        const parts = [];
        if (AiLensService.summaryJa.length > 0) {
            parts.push("SUMMARY\n" + AiLensService.summaryJa);
        }
        if (AiLensService.translationJa.length > 0) {
            parts.push("TRANSLATION\n" + AiLensService.translationJa);
        }
        if (AiLensService.extractedText.length > 0) {
            parts.push("EXTRACTED TEXT\n" + AiLensService.extractedText);
        }
        if (AiLensService.searchQuery.length > 0) {
            parts.push("SEARCH QUERY\n" + AiLensService.searchQuery);
        }
        if (parts.length === 0 && AiLensService.rawText.length > 0) {
            parts.push(AiLensService.rawText);
        }
        return parts.join("\n\n");
    }

    visible: active

    onActiveChanged: {
        if (active) AiLensService.checkHealth();
    }

    Component.onCompleted: {
        if (active) AiLensService.checkHealth();
    }

    Connections {
        target: AiLensService
        function onHasResultChanged() { resultFlick.contentY = 0; }
        function onErrorTextChanged() { resultFlick.contentY = 0; }
        function onBusyChanged() { resultFlick.contentY = 0; }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: aiTabRoot.gap

        // ── Server status bar ──
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: aiTabRoot.statusCardHeight
            radius: Math.round(Theme.radiusWindow * Theme.uiScale)
            color: Theme.cardBg
            border.width: 0

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: aiTabRoot.pad
                anchors.rightMargin: aiTabRoot.pad
                spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                Rectangle {
                    Layout.preferredWidth: Math.round(8 * Theme.uiScale)
                    Layout.preferredHeight: Math.round(8 * Theme.uiScale)
                    Layout.alignment: Qt.AlignVCenter
                    radius: width / 2
                    color: AiLensService.serverChecking
                        ? Theme.warning
                        : (AiLensService.serverOnline ? Theme.accent : Theme.urgent)
                }

                Text {
                    Layout.alignment: Qt.AlignVCenter
                    text: aiTabRoot.serverLabel
                    color: AiLensService.serverOnline ? Theme.fgSoft : Theme.subtext
                    font.family: Theme.fontFamily
                    font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                    font.weight: Font.DemiBold
                    font.letterSpacing: 0.8
                }

                Text {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    text: AiLensService.endpoint
                    color: Theme.subtextDim
                    font.family: Theme.fontFamily
                    font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                    elide: Text.ElideMiddle
                    horizontalAlignment: Text.AlignRight
                }

                Rectangle {
                    Layout.preferredWidth: checkLabel.implicitWidth + Math.round(Theme.spaceSM * 2 * Theme.uiScale)
                    Layout.preferredHeight: Math.round(26 * Theme.uiScale)
                    Layout.alignment: Qt.AlignVCenter
                    radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                    color: checkMouse.pressed
                        ? Theme.cardBgPressed
                        : (checkMouse.containsMouse ? Theme.cardBgHover : "transparent")
                    border.width: 0
                    opacity: AiLensService.serverChecking ? 0.5 : 1.0

                    Behavior on color { ColorAnimation { duration: Theme.hoverDuration; easing.type: Easing.OutCubic } }

                    Text {
                        id: checkLabel
                        anchors.centerIn: parent
                        text: "Check"
                        color: checkMouse.containsMouse && !AiLensService.serverChecking
                            ? Theme.accent
                            : Theme.subtext
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                        font.weight: Font.DemiBold
                    }

                    MouseArea {
                        id: checkMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: !AiLensService.serverChecking
                        cursorShape: Qt.PointingHandCursor
                        onClicked: AiLensService.checkHealth()
                    }
                }
            }
        }

        // ── Controls card: mode segmented chips, prompt input, primary scan ──
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: aiTabRoot.controlCardHeight
            radius: Math.round(Theme.radiusWindow * Theme.uiScale)
            color: Theme.cardBg
            border.width: 0

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: aiTabRoot.pad
                spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: aiTabRoot.controlHeight
                    spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: aiTabRoot.controlHeight
                        radius: Math.round(Theme.radiusPill * Theme.uiScale)
                        color: Theme.cardInset
                        border.width: 0

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: aiTabRoot.segmentPad
                            spacing: 0

                            Repeater {
                                model: aiTabRoot.modeOptions
                                delegate: Rectangle {
                                    id: modeSeg
                                    required property var modelData
                                    readonly property bool selected: AiLensService.mode === modeSeg.modelData.value

                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    Layout.minimumWidth: 0
                                    radius: aiTabRoot.segmentRadius
                                    color: modeSeg.selected
                                        ? Qt.rgba(
                                            Theme.accent.r,
                                            Theme.accent.g,
                                            Theme.accent.b,
                                            modeMouse.containsMouse ? 0.30 : 0.22
                                        )
                                        : (modeMouse.containsMouse ? Theme.cardBgHover : "transparent")
                                    border.width: 0

                                    Behavior on color { ColorAnimation { duration: 120 } }

                                    Text {
                                        anchors.centerIn: parent
                                        text: modeSeg.modelData.label
                                        color: modeSeg.selected ? Theme.fgSoft : Theme.subtextDim
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                        font.weight: Font.DemiBold
                                        elide: Text.ElideRight
                                    }

                                    MouseArea {
                                        id: modeMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: AiLensService.setMode(modeSeg.modelData.value)
                                    }
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.preferredWidth: Math.round(168 * Theme.uiScale)
                        Layout.preferredHeight: aiTabRoot.controlHeight
                        radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                        color: AiLensService.busy
                            ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.45)
                            : (scanMouse.containsMouse
                                ? Qt.lighter(Theme.accent, 1.12)
                                : Theme.accent)
                        border.width: 0
                        scale: scanMouse.pressed && !AiLensService.busy ? 0.985 : 1.0

                        Behavior on color { ColorAnimation { duration: 120 } }
                        Behavior on scale { NumberAnimation { duration: 80 } }

                        Text {
                            anchors.centerIn: parent
                            text: AiLensService.busy ? "Analyzing..." : "󰄀 Scan Region"
                            color: aiTabRoot.ctaInk(Theme.accent)
                            font.family: Theme.fontFamily
                            font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                            font.weight: Font.DemiBold
                        }

                        MouseArea {
                            id: scanMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: !AiLensService.busy
                            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: AiLensService.startScan(promptInput.text)
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: aiTabRoot.controlHeight
                    radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                    color: Theme.cardInset
                    border.width: 0

                    Text {
                        anchors.fill: parent
                        anchors.leftMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                        anchors.rightMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                        verticalAlignment: Text.AlignVCenter
                        visible: promptInput.text.length === 0
                        text: "Optional prompt..."
                        color: Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                        elide: Text.ElideRight
                    }

                    TextInput {
                        id: promptInput
                        anchors.fill: parent
                        anchors.leftMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                        anchors.rightMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                        verticalAlignment: TextInput.AlignVCenter
                        color: Theme.fgSoft
                        selectionColor: Theme.accent
                        selectedTextColor: Theme.fgSoft
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                        clip: true
                        selectByMouse: true

                        onAccepted: {
                            if (!AiLensService.busy) {
                                AiLensService.startScan(text);
                            }
                        }
                    }
                }
            }
        }

        // ── Result card ──
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: Math.round(Theme.radiusWindow * Theme.uiScale)
            color: Theme.cardBg
            border.width: 0

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: aiTabRoot.pad
                spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.round(18 * Theme.uiScale)
                    spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                    Text {
                        Layout.alignment: Qt.AlignVCenter
                        text: "󰚩  AI LENS"
                        color: Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0.8
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        Layout.alignment: Qt.AlignVCenter
                        visible: AiLensService.lastCopiedLabel.length > 0
                        text: AiLensService.lastCopiedLabel
                        color: Theme.accent
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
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
                                visible: aiTabRoot.showIdle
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
                                        font.pixelSize: Math.round(Theme.fontTitle * Theme.uiScale)
                                    }

                                    Text {
                                        Layout.alignment: Qt.AlignHCenter
                                        Layout.maximumWidth: Math.round(440 * Theme.uiScale)
                                        text: AiLensService.serverOnline
                                            ? "Select a region to analyze"
                                            : "Server offline - start llama-server, then press Check"
                                        color: Theme.subtextDim
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                        horizontalAlignment: Text.AlignHCenter
                                        wrapMode: Text.Wrap
                                    }
                                }
                            }

                            // Busy state
                            Item {
                                visible: aiTabRoot.showBusy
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
                                        text: "Analyzing region..."
                                        color: Theme.subtext
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                    }
                                }
                            }

                            // Error state
                            Item {
                                visible: aiTabRoot.showError
                                Layout.fillWidth: true
                                Layout.preferredHeight: resultFlick.height

                                ColumnLayout {
                                    anchors.centerIn: parent
                                    spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                                    Text {
                                        Layout.alignment: Qt.AlignHCenter
                                        text: "󰅛"
                                        color: Theme.urgent
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Math.round(Theme.fontTitle * Theme.uiScale)
                                    }

                                    Text {
                                        Layout.alignment: Qt.AlignHCenter
                                        Layout.maximumWidth: Math.round(440 * Theme.uiScale)
                                        text: AiLensService.errorText
                                        color: Theme.urgent
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                        horizontalAlignment: Text.AlignHCenter
                                        wrapMode: Text.Wrap
                                    }
                                }
                            }

                            // Result sections
                            Repeater {
                                model: aiTabRoot.showResult ? aiTabRoot.resultSections : []
                                delegate: ColumnLayout {
                                    id: sectionBlock
                                    required property var modelData
                                    Layout.fillWidth: true
                                    spacing: Math.round(Theme.spaceXS * Theme.uiScale)

                                    RowLayout {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: Math.round(22 * Theme.uiScale)
                                        spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                                        Text {
                                            Layout.fillWidth: true
                                            Layout.alignment: Qt.AlignVCenter
                                            text: sectionBlock.modelData.title
                                            color: Theme.subtextDim
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                            font.weight: Font.DemiBold
                                            font.letterSpacing: 0.8
                                        }

                                        Rectangle {
                                            Layout.preferredWidth: copyLabel.implicitWidth + Math.round(Theme.spaceSM * 2 * Theme.uiScale)
                                            Layout.preferredHeight: Math.round(22 * Theme.uiScale)
                                            Layout.alignment: Qt.AlignVCenter
                                            radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                                            color: copyMouse.pressed
                                                ? Theme.cardBgPressed
                                                : (copyMouse.containsMouse ? Theme.cardBgHover : "transparent")
                                            border.width: 0

                                            Behavior on color { ColorAnimation { duration: Theme.hoverDuration; easing.type: Easing.OutCubic } }

                                            Text {
                                                id: copyLabel
                                                anchors.centerIn: parent
                                                text: "Copy"
                                                color: copyMouse.containsMouse ? Theme.accent : Theme.subtext
                                                font.family: Theme.fontFamily
                                                font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                                font.weight: Font.DemiBold
                                            }

                                            MouseArea {
                                                id: copyMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: AiLensService.copyText(
                                                    sectionBlock.modelData.body,
                                                    sectionBlock.modelData.copyLabel
                                                )
                                            }
                                        }
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: sectionBlock.modelData.body
                                        color: Theme.fgSoft
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Math.round(Theme.fontBody * Theme.uiScale)
                                        wrapMode: Text.Wrap
                                    }
                                }
                            }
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
                        text: aiTabRoot.metadataText
                        color: Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                        elide: Text.ElideRight
                    }

                    Rectangle {
                        visible: AiLensService.searchQuery.length > 0 && !AiLensService.busy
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
                            font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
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
                        visible: !AiLensService.busy
                            && AiLensService.hasResult
                            && aiTabRoot.combinedText.length > 0
                        Layout.preferredWidth: copyAllLabel.implicitWidth + Math.round(Theme.spaceSM * 2 * Theme.uiScale)
                        Layout.preferredHeight: Math.round(26 * Theme.uiScale)
                        Layout.alignment: Qt.AlignVCenter
                        radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                        color: copyAllMouse.pressed
                            ? Theme.cardBgPressed
                            : (copyAllMouse.containsMouse ? Theme.cardBgHover : "transparent")
                        border.width: 0

                        Behavior on color { ColorAnimation { duration: Theme.hoverDuration; easing.type: Easing.OutCubic } }

                        Text {
                            id: copyAllLabel
                            anchors.centerIn: parent
                            text: "󰆏 Copy All"
                            color: copyAllMouse.containsMouse ? Theme.accent : Theme.subtext
                            font.family: Theme.fontFamily
                            font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                            font.weight: Font.DemiBold
                        }

                        MouseArea {
                            id: copyAllMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: AiLensService.copyText(aiTabRoot.combinedText, "Copied all")
                        }
                    }

                    Rectangle {
                        visible: !AiLensService.busy
                            && (AiLensService.hasResult || AiLensService.errorText.length > 0)
                        Layout.preferredWidth: clearLabel.implicitWidth + Math.round(Theme.spaceSM * 2 * Theme.uiScale)
                        Layout.preferredHeight: Math.round(26 * Theme.uiScale)
                        Layout.alignment: Qt.AlignVCenter
                        radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                        color: clearMouse.pressed
                            ? Theme.cardBgPressed
                            : (clearMouse.containsMouse ? Theme.cardBgHover : "transparent")
                        border.width: 0

                        Behavior on color { ColorAnimation { duration: Theme.hoverDuration; easing.type: Easing.OutCubic } }

                        Text {
                            id: clearLabel
                            anchors.centerIn: parent
                            text: "󰃢 Clear"
                            color: clearMouse.containsMouse ? Theme.urgent : Theme.subtext
                            font.family: Theme.fontFamily
                            font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                            font.weight: Font.DemiBold
                        }

                        MouseArea {
                            id: clearMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: AiLensService.clearResult()
                        }
                    }
                }
            }
        }
    }
}
