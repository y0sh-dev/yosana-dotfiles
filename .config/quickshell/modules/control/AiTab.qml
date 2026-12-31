pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../../services"

// AI tab: borderless stacked cards for local VLM region analysis with
// selectable output text and multi-turn follow-up sessions.
Item {
    id: aiTabRoot

    property bool active: false
    property int cardGap: 0
    property string askInputMode: "scan"
    property bool scanMenuOpen: false

    readonly property int gap: aiTabRoot.cardGap > 0
        ? aiTabRoot.cardGap
        : Math.round(Theme.spaceXL * Theme.uiScale)
    readonly property int pad: Math.round(18 * Theme.uiScale)
    readonly property int unit: Theme.uiScale
    readonly property int controlHeight: Math.round(38 * Theme.uiScale)
    readonly property int segmentPad: Math.round(Theme.spaceXS * 0.75 * Theme.uiScale)
    readonly property int segmentRadius: Math.max(0, Math.round(Theme.radiusSmall * Theme.uiScale))
    readonly property int topGap: Math.round(Theme.spaceMD * Theme.uiScale)
    readonly property int captionPx: Math.max(12, Math.round((Theme.fontCaption + 1) * Theme.uiScale))
    readonly property int bodyPx: Math.max(12, Math.round((Theme.fontBody + 1) * Theme.uiScale))
    readonly property int subtitlePx: Math.max(12, Math.round((Theme.fontSubtitle + 1) * Theme.uiScale))

    readonly property int statusBarHeight: Math.round(42 * Theme.uiScale)
    readonly property int controlCardHeight: Math.round(58 * Theme.uiScale)
    readonly property int inputBoxTargetHeight: {
        if (promptInput.text.length === 0 && !promptInput.activeFocus) {
            return aiTabRoot.controlHeight;
        }
        return Math.min(
            Math.round(112 * Theme.uiScale),
            Math.max(
                aiTabRoot.controlHeight,
                Math.ceil(promptInput.contentHeight) + Math.round(18 * Theme.uiScale)
            )
        );
    }
    readonly property int controlCardTargetHeight: Math.max(
        aiTabRoot.controlCardHeight,
        aiTabRoot.inputBoxTargetHeight + Math.round(20 * Theme.uiScale)
    )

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

    readonly property bool showBusy: AiLensService.busy || AiLensService.capturing
    readonly property bool showError: !AiLensService.busy
        && !AiLensService.capturing
        && AiLensService.errorText.length > 0
    readonly property bool hasTurns: AiLensService.turns.length > 0
    readonly property bool showIdle: !AiLensService.busy
        && !AiLensService.capturing
        && !AiLensService.sessionActive
        && !aiTabRoot.hasTurns
        && AiLensService.errorText.length === 0

    readonly property bool inputBlocked: AiLensService.busy
        || AiLensService.capturing
        || AiLensService.awaitingPanelHide
    readonly property string inputTrimmed: promptInput.text.trim()
    readonly property bool splitControlVisible: AiLensService.mode === "ask"
        && !AiLensService.sessionActive
    readonly property bool splitTextMode: aiTabRoot.splitControlVisible
        && aiTabRoot.askInputMode === "text"
    readonly property bool splitMainDisabled: aiTabRoot.inputBlocked
        || (aiTabRoot.splitTextMode && aiTabRoot.inputTrimmed.length === 0)
    readonly property bool canFollowUp: AiLensService.sessionActive
        && AiLensService.turnCount < AiLensService.maxTurns
        && aiTabRoot.inputTrimmed.length > 0
    readonly property string primaryLabel: aiTabRoot.showBusy
        ? "Analyzing..."
        : (aiTabRoot.canFollowUp ? "Ask" : "Scan")
    readonly property string inputPlaceholder: {
        if (AiLensService.sessionActive) {
            if (AiLensService.turnCount < AiLensService.maxTurns) {
                return "Follow-up... ("
                    + (AiLensService.turnCount + 1)
                    + "/" + AiLensService.maxTurns + ")";
            }
            return "Session limit reached - start a new scan";
        }
        if (AiLensService.mode === "ask" && aiTabRoot.askInputMode === "text") {
            return "Ask anything...";
        }
        return "Optional prompt...";
    }

    readonly property string metadataText: {
        if (AiLensService.turnCount === 0) return "";
        const parts = [];
        if (AiLensService.latestModelName.length > 0) {
            const segments = String(AiLensService.latestModelName).split("/");
            parts.push(segments[segments.length - 1]);
        }
        if (AiLensService.latestElapsedMs > 0) {
            parts.push(Math.round(AiLensService.latestElapsedMs) + " ms");
        }
        if (AiLensService.latestPromptTokens > 0 || AiLensService.latestCompletionTokens > 0) {
            parts.push(AiLensService.latestPromptTokens + "+" + AiLensService.latestCompletionTokens + " tok");
        }
        parts.push(AiLensService.turnCount + "/" + AiLensService.maxTurns + " turns");
        return parts.join(" · ");
    }

    function ctaInk(bg) {
        return Theme.relativeLuminance(bg) > 0.35 ? "#0b0e14" : "#f0f4f8";
    }

    function turnSections(turn) {
        const out = [];
        if (!turn) return out;
        if (String(turn.summaryJa || "").length > 0) {
            out.push({ title: "SUMMARY", body: String(turn.summaryJa) });
        }
        if (String(turn.translationJa || "").length > 0) {
            out.push({ title: "TRANSLATION", body: String(turn.translationJa) });
        }
        if (String(turn.extractedText || "").length > 0) {
            out.push({ title: "EXTRACTED TEXT", body: String(turn.extractedText) });
        }
        if (String(turn.searchQuery || "").length > 0) {
            out.push({ title: "SEARCH QUERY", body: String(turn.searchQuery) });
        }
        if (out.length === 0 && String(turn.rawText || "").length > 0) {
            out.push({ title: "RAW OUTPUT", body: String(turn.rawText) });
        }
        return out;
    }

    function turnSources(turn) {
        if (!turn || !Array.isArray(turn.sources)) return [];
        return turn.sources.filter(function(item) {
            return item
                && typeof item === "object"
                && String(item.url || "").trim().length > 0;
        });
    }

    function sourceDomain(url) {
        const value = String(url || "").trim();
        const match = value.match(/^https?:\/\/([^\/?#]+)/i);
        if (!match) return value;
        return match[1].replace(/^www\./i, "");
    }

    function submitInput() {
        if (aiTabRoot.inputBlocked) return;
        const text = promptInput.text.trim();
        if (AiLensService.sessionActive) {
            if (AiLensService.turnCount < AiLensService.maxTurns && text.length > 0) {
                AiLensService.sendFollowUp(text);
                promptInput.text = "";
            }
            return;
        }
        if (AiLensService.mode === "ask" && aiTabRoot.askInputMode === "text") {
            if (text.length === 0) return;
            AiLensService.askTextOnly(text);
            promptInput.text = "";
            aiTabRoot.scanMenuOpen = false;
            return;
        }
        AiLensService.startScan(text);
        promptInput.text = "";
    }

    function primaryAction() {
        if (aiTabRoot.inputBlocked) return;
        if (AiLensService.mode === "ask" && !AiLensService.sessionActive
                && aiTabRoot.askInputMode === "text") {
            const text = promptInput.text.trim();
            if (text.length === 0) return;
            AiLensService.askTextOnly(text);
            promptInput.text = "";
            aiTabRoot.scanMenuOpen = false;
            return;
        }
        if (aiTabRoot.canFollowUp) {
            AiLensService.sendFollowUp(promptInput.text);
            promptInput.text = "";
            return;
        }
        AiLensService.startScan(promptInput.text);
        promptInput.text = "";
    }

    function endSession() {
        AiLensService.clearSession();
        promptInput.text = "";
    }

    function positionScanMenu() {
        if (!scanMenuCard) return;
        const gap = Math.round(Theme.spaceXS * Theme.uiScale);
        const pt = askSplitControl.mapToItem(aiTabRoot, 0, askSplitControl.height + gap);
        const maxX = Math.max(0, aiTabRoot.width - scanMenuCard.width);
        let posX = aiTabRoot.width - aiTabRoot.pad - scanMenuCard.width;
        posX = Math.max(0, Math.min(posX, maxX));
        let posY = pt.y;
        if (posY + scanMenuCard.height > aiTabRoot.height) {
            const above = pt.y - askSplitControl.height - gap * 2 - scanMenuCard.height;
            posY = above >= 0 ? above : Math.max(0, aiTabRoot.height - scanMenuCard.height);
        }
        scanMenuCard.x = Math.round(posX);
        scanMenuCard.y = Math.round(posY);
    }

    visible: active

    onActiveChanged: {
        if (active) {
            AiLensService.checkHealth();
        } else {
            scanMenuOpen = false;
        }
    }

    onScanMenuOpenChanged: {
        if (scanMenuOpen) Qt.callLater(aiTabRoot.positionScanMenu);
    }

    Component.onCompleted: {
        if (active) AiLensService.checkHealth();
    }

    Shortcut {
        sequences: ["Escape"]
        enabled: aiTabRoot.active
        onActivated: aiTabRoot.endSession()
    }

    Connections {
        target: AiLensService
        function onTurnsChanged() {
            Qt.callLater(function() {
                if (resultFlick) {
                    resultFlick.contentY = Math.max(0, resultFlick.contentHeight - resultFlick.height);
                }
            });
        }
        function onErrorTextChanged() { resultFlick.contentY = 0; }
        function onModeChanged() {
            if (AiLensService.mode !== "ask") {
                aiTabRoot.askInputMode = "scan";
                aiTabRoot.scanMenuOpen = false;
            }
        }
        function onBusyChanged() {
            if (aiTabRoot.hasTurns) {
                Qt.callLater(function() {
                    if (resultFlick) {
                        resultFlick.contentY = Math.max(0, resultFlick.contentHeight - resultFlick.height);
                    }
                });
            } else {
                resultFlick.contentY = 0;
            }
            if (!AiLensService.busy && AiLensService.sessionActive) {
                AiLensService.checkHealth();
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: aiTabRoot.topGap

        // ── Server status bar ──
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: aiTabRoot.statusBarHeight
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
                        : (AiLensService.serverOnline ? Theme.accent : Theme.tempHot)
                }

                Text {
                    Layout.alignment: Qt.AlignVCenter
                    text: aiTabRoot.serverLabel
                    color: AiLensService.serverOnline ? Theme.fgSoft : Theme.subtext
                    font.family: Theme.fontFamily
                    font.pixelSize: aiTabRoot.captionPx
                    font.weight: Font.DemiBold
                    font.letterSpacing: 0.8
                }

                Text {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    text: AiLensService.endpoint
                    color: Theme.subtextDim
                    font.family: Theme.fontFamily
                    font.pixelSize: aiTabRoot.captionPx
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
                        font.pixelSize: aiTabRoot.captionPx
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

                Rectangle {
                    id: serverToggleButton
                    readonly property bool toggleDisabled: AiLensService.serverActionBusy
                        || aiTabRoot.inputBlocked
                    readonly property string toggleLabel: AiLensService.serverActionBusy
                        ? (AiLensService.serverActionStarting ? "Starting..." : "Stopping...")
                        : (AiLensService.serverOnline ? "Stop" : "Start")
                    Layout.preferredWidth: serverToggleLabel.implicitWidth
                        + Math.round(Theme.spaceSM * 2 * Theme.uiScale)
                    Layout.preferredHeight: Math.round(26 * Theme.uiScale)
                    Layout.alignment: Qt.AlignVCenter
                    radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                    color: {
                        if (serverToggleButton.toggleDisabled) return "transparent";
                        if (serverToggleMouse.pressed) return Theme.cardBgPressed;
                        if (AiLensService.serverOnline) {
                            return serverToggleMouse.containsMouse ? Theme.cardBgHover : "transparent";
                        }
                        return serverToggleMouse.containsMouse
                            ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.26)
                            : Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.14);
                    }
                    border.width: 0
                    opacity: serverToggleButton.toggleDisabled ? 0.5 : 1.0

                    Behavior on color { ColorAnimation { duration: Theme.hoverDuration; easing.type: Easing.OutCubic } }
                    Behavior on opacity { NumberAnimation { duration: Theme.hoverDuration } }

                    Text {
                        id: serverToggleLabel
                        anchors.centerIn: parent
                        text: serverToggleButton.toggleLabel
                        color: {
                            if (serverToggleButton.toggleDisabled) return Theme.subtextDim;
                            if (AiLensService.serverOnline) {
                                return serverToggleMouse.containsMouse ? Theme.tempHot : Theme.subtext;
                            }
                            return Theme.accent;
                        }
                        font.family: Theme.fontFamily
                        font.pixelSize: aiTabRoot.captionPx
                        font.weight: Font.DemiBold
                    }

                    MouseArea {
                        id: serverToggleMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: !serverToggleButton.toggleDisabled
                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: AiLensService.toggleServer()
                    }
                }

            }
        }

        // ── Controls card: mode chips, prompt/follow-up input, primary action ──
        Rectangle {
            id: controlCard
            Layout.fillWidth: true
            Layout.preferredHeight: aiTabRoot.controlCardTargetHeight
            Behavior on Layout.preferredHeight {
                NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
            }
            radius: Math.round(Theme.radiusWindow * Theme.uiScale)
            color: Theme.cardBg
            border.width: 0

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: aiTabRoot.pad
                anchors.rightMargin: aiTabRoot.pad
                spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                Rectangle {
                    Layout.preferredWidth: Math.round(216 * Theme.uiScale)
                    Layout.preferredHeight: aiTabRoot.controlHeight
                    Layout.alignment: Qt.AlignBottom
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
                                        modeMouse.containsMouse && !aiTabRoot.showBusy ? 0.30 : 0.22
                                    )
                                    : (modeMouse.containsMouse && !aiTabRoot.showBusy
                                        ? Theme.cardBgHover
                                        : "transparent")
                                border.width: 0

                                Behavior on color { ColorAnimation { duration: Theme.hoverDuration } }

                                Text {
                                    anchors.centerIn: parent
                                    text: modeSeg.modelData.label
                                    color: modeSeg.selected ? Theme.fgSoft : Theme.subtextDim
                                    font.family: Theme.fontFamily
                                    font.pixelSize: aiTabRoot.captionPx
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideRight
                                }

                                MouseArea {
                                    id: modeMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    enabled: !aiTabRoot.showBusy
                                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                    onClicked: AiLensService.setMode(modeSeg.modelData.value)
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: aiTabRoot.inputBoxTargetHeight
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
                        text: aiTabRoot.inputPlaceholder
                        color: Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: aiTabRoot.bodyPx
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
                            font.pixelSize: aiTabRoot.bodyPx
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
                                aiTabRoot.submitInput();
                            }
                            Keys.onEnterPressed: (event) => {
                                if (event.modifiers & Qt.ShiftModifier) {
                                    event.accepted = false;
                                    return;
                                }
                                event.accepted = true;
                                aiTabRoot.submitInput();
                            }
                            Keys.onEscapePressed: aiTabRoot.endSession()
                        }
                    }
                }

                Rectangle {
                    visible: AiLensService.sessionActive && !aiTabRoot.showBusy
                    Layout.preferredWidth: newLabel.implicitWidth + Math.round(Theme.spaceSM * 2 * Theme.uiScale)
                    Layout.preferredHeight: aiTabRoot.controlHeight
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
                        font.pixelSize: aiTabRoot.captionPx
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
                    Layout.preferredHeight: aiTabRoot.controlHeight
                    Layout.alignment: Qt.AlignBottom
                    radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                    color: AiLensService.thinking
                        ? Theme.accent
                        : (thinkMouse.pressed
                            ? Theme.cardBgPressed
                            : (thinkMouse.containsMouse && !aiTabRoot.inputBlocked
                                ? Theme.panelBgSoft
                                : "transparent"))
                    border.width: 0
                    opacity: aiTabRoot.inputBlocked ? 0.5 : 1.0

                    Behavior on color { ColorAnimation { duration: Theme.hoverDuration; easing.type: Easing.OutCubic } }

                    Text {
                        id: thinkLabel
                        anchors.centerIn: parent
                        text: "THINK"
                        color: AiLensService.thinking
                            ? aiTabRoot.ctaInk(Theme.accent)
                            : (thinkMouse.containsMouse && !aiTabRoot.inputBlocked
                                ? Theme.fgSoft
                                : Theme.subtextDim)
                        font.family: Theme.fontFamily
                        font.pixelSize: aiTabRoot.captionPx
                        font.weight: AiLensService.thinking ? Font.Bold : Font.Medium
                    }

                    MouseArea {
                        id: thinkMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: !aiTabRoot.inputBlocked
                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: AiLensService.toggleThinking()
                    }
                }

                Rectangle {
                    Layout.preferredWidth: webLabel.implicitWidth + Math.round(Theme.spaceMD * 2 * Theme.uiScale)
                    Layout.preferredHeight: aiTabRoot.controlHeight
                    Layout.alignment: Qt.AlignBottom
                    radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                    color: AiLensService.webSearch
                        ? Theme.accent
                        : (webMouse.pressed
                            ? Theme.cardBgPressed
                            : (webMouse.containsMouse && !aiTabRoot.inputBlocked
                                && AiLensService.mode === "ask"
                                ? Theme.panelBgSoft
                                : "transparent"))
                    border.width: 0
                    opacity: (aiTabRoot.inputBlocked ? 0.5 : 1.0)
                        * (AiLensService.mode === "ask" ? 1.0 : 0.55)

                    Behavior on color { ColorAnimation { duration: Theme.hoverDuration; easing.type: Easing.OutCubic } }

                    Text {
                        id: webLabel
                        anchors.centerIn: parent
                        text: "WEB"
                        color: AiLensService.webSearch
                            ? aiTabRoot.ctaInk(Theme.accent)
                            : (webMouse.containsMouse && !aiTabRoot.inputBlocked
                                && AiLensService.mode === "ask"
                                ? Theme.fgSoft
                                : Theme.subtextDim)
                        font.family: Theme.fontFamily
                        font.pixelSize: aiTabRoot.captionPx
                        font.weight: AiLensService.webSearch ? Font.Bold : Font.Medium
                    }

                    MouseArea {
                        id: webMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: !aiTabRoot.inputBlocked && AiLensService.mode === "ask"
                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: AiLensService.toggleWebSearch()
                    }
                }

                Rectangle {
                    id: askSplitControl
                    visible: aiTabRoot.splitControlVisible
                    Layout.preferredWidth: Math.round(128 * Theme.uiScale)
                    Layout.preferredHeight: aiTabRoot.controlHeight
                    Layout.alignment: Qt.AlignBottom
                    color: "transparent"
                    border.width: 0

                    Row {
                        anchors.fill: parent
                        spacing: Math.round(2 * Theme.uiScale)

                        Rectangle {
                            id: splitMainButton
                            readonly property bool isText: aiTabRoot.askInputMode === "text"
                            readonly property bool disabled: aiTabRoot.splitMainDisabled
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
                                color: aiTabRoot.ctaInk(Theme.accent)
                                font.family: Theme.fontFamily
                                font.pixelSize: aiTabRoot.bodyPx
                                font.weight: Font.DemiBold
                            }

                            MouseArea {
                                id: splitMainMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                enabled: !splitMainButton.disabled
                                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                onClicked: {
                                    aiTabRoot.scanMenuOpen = false;
                                    aiTabRoot.primaryAction();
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
                                font.pixelSize: aiTabRoot.captionPx
                            }

                            MouseArea {
                                id: splitChevronMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: aiTabRoot.scanMenuOpen = !aiTabRoot.scanMenuOpen
                            }
                        }
                    }
                }

                Rectangle {
                    visible: !aiTabRoot.splitControlVisible
                    Layout.preferredWidth: Math.round(128 * Theme.uiScale)
                    Layout.preferredHeight: aiTabRoot.controlHeight
                    Layout.alignment: Qt.AlignBottom
                    radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                    color: aiTabRoot.inputBlocked
                        ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.45)
                        : (scanMouse.containsMouse
                            ? Qt.lighter(Theme.accent, 1.12)
                            : Theme.accent)
                    border.width: 0
                    scale: scanMouse.pressed && !aiTabRoot.inputBlocked ? 0.985 : 1.0

                    Behavior on color { ColorAnimation { duration: Theme.hoverDuration } }
                    Behavior on scale { NumberAnimation { duration: Theme.pressDuration } }

                    Text {
                        anchors.centerIn: parent
                        text: aiTabRoot.primaryLabel
                        color: aiTabRoot.ctaInk(Theme.accent)
                        font.family: Theme.fontFamily
                        font.pixelSize: aiTabRoot.bodyPx
                        font.weight: Font.DemiBold
                    }

                    MouseArea {
                        id: scanMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: !aiTabRoot.inputBlocked
                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: aiTabRoot.primaryAction()
                    }
                }
            }
        }

        // ── Conversation card ──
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
                    Layout.preferredHeight: Math.round(24 * Theme.uiScale)
                    spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                    Text {
                        Layout.alignment: Qt.AlignVCenter
                        text: "󰚩  AI LENS"
                        color: Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: aiTabRoot.bodyPx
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
                                        font.pixelSize: aiTabRoot.bodyPx
                                        horizontalAlignment: Text.AlignHCenter
                                        wrapMode: Text.Wrap
                                    }
                                }
                            }

                            // Busy state (no turns yet)
                            Item {
                                visible: aiTabRoot.showBusy && !aiTabRoot.hasTurns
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
                                        font.pixelSize: aiTabRoot.bodyPx
                                    }
                                }
                            }

                            // Error state (no turns yet)
                            Item {
                                visible: aiTabRoot.showError && !aiTabRoot.hasTurns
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
                                        font.pixelSize: aiTabRoot.bodyPx
                                        horizontalAlignment: Text.AlignHCenter
                                        wrapMode: Text.Wrap
                                    }
                                }
                            }

                            // Compact error banner when a session is already visible
                            Rectangle {
                                visible: aiTabRoot.showError && aiTabRoot.hasTurns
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
                                    font.pixelSize: aiTabRoot.captionPx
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
                                                    font.pixelSize: aiTabRoot.captionPx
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
                                                font.pixelSize: aiTabRoot.captionPx
                                                elide: Text.ElideRight
                                            }
                                        }

                                        Repeater {
                                            model: aiTabRoot.turnSections(turnBlock.modelData)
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
                                                    font.pixelSize: aiTabRoot.captionPx
                                                    font.weight: Font.DemiBold
                                                    font.letterSpacing: 0.8
                                                }

                                                TextEdit {
                                                    Layout.fillWidth: true
                                                    Layout.preferredHeight: Math.max(
                                                        contentHeight,
                                                        Math.round(aiTabRoot.bodyPx * 1.4)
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
                                                    font.pixelSize: aiTabRoot.bodyPx
                                                    padding: 0

                                                    Keys.onEscapePressed: aiTabRoot.endSession()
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
                                            visible: aiTabRoot.turnSources(turnBlock.modelData).length > 0
                                            Layout.fillWidth: true
                                            spacing: Math.round(Theme.spaceXS * Theme.uiScale)

                                            Text {
                                                Layout.fillWidth: true
                                                text: "SOURCES"
                                                color: Theme.subtextDim
                                                font.family: Theme.fontFamily
                                                font.pixelSize: aiTabRoot.captionPx
                                                font.weight: Font.DemiBold
                                                font.letterSpacing: 0.8
                                            }

                                            Repeater {
                                                model: aiTabRoot.turnSources(turnBlock.modelData)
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
                                                            font.pixelSize: aiTabRoot.captionPx
                                                            font.weight: Font.Medium
                                                            elide: Text.ElideRight
                                                        }

                                                        Text {
                                                            id: sourceHint
                                                            Layout.fillWidth: true
                                                            text: aiTabRoot.sourceDomain(sourceRow.modelData.url)
                                                            color: Theme.subtextDim
                                                            font.family: Theme.fontFamily
                                                            font.pixelSize: aiTabRoot.captionPx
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
                                visible: aiTabRoot.showBusy && aiTabRoot.hasTurns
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
                                    font.pixelSize: aiTabRoot.captionPx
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
                        text: aiTabRoot.metadataText
                        color: Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: aiTabRoot.captionPx
                        elide: Text.ElideRight
                    }

                    Rectangle {
                        visible: AiLensService.latestSearchQuery.length > 0 && !aiTabRoot.showBusy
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
                            font.pixelSize: aiTabRoot.captionPx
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
                            || aiTabRoot.hasTurns
                            || AiLensService.errorText.length > 0
                            || aiTabRoot.showBusy
                        Layout.preferredWidth: clearLabel.implicitWidth + Math.round(Theme.spaceSM * 2 * Theme.uiScale)
                        Layout.preferredHeight: Math.round(26 * Theme.uiScale)
                        Layout.alignment: Qt.AlignVCenter
                        radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                        color: clearMouse.pressed
                            ? Theme.cardBgPressed
                            : (clearMouse.containsMouse && !aiTabRoot.showBusy
                                ? Theme.cardBgHover
                                : "transparent")
                        border.width: 0
                        opacity: aiTabRoot.showBusy ? 0.5 : 1.0

                        Behavior on color { ColorAnimation { duration: Theme.hoverDuration; easing.type: Easing.OutCubic } }

                        Text {
                            id: clearLabel
                            anchors.centerIn: parent
                            text: "󰃢 Clear"
                            color: clearMouse.containsMouse && !aiTabRoot.showBusy ? Theme.tempHot : Theme.subtext
                            font.family: Theme.fontFamily
                            font.pixelSize: aiTabRoot.captionPx
                            font.weight: Font.DemiBold
                        }

                        MouseArea {
                            id: clearMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: !aiTabRoot.showBusy
                            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: aiTabRoot.endSession()
                        }
                    }
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        visible: aiTabRoot.scanMenuOpen
        z: 40
        onClicked: aiTabRoot.scanMenuOpen = false
    }

    Rectangle {
        id: scanMenuCard
        visible: aiTabRoot.scanMenuOpen && AiLensService.mode === "ask"
        z: 50
        width: Math.round(156 * Theme.uiScale)
        height: scanMenuColumn.implicitHeight
            + Math.round(Theme.spaceXS * 2 * Theme.uiScale)
        radius: Math.round(Theme.radiusSmall * Theme.uiScale)
        color: Theme.panelBg
        border.width: 0
        x: 0
        y: 0
        onVisibleChanged: {
            if (visible) Qt.callLater(aiTabRoot.positionScanMenu);
        }
        onHeightChanged: {
            if (visible) aiTabRoot.positionScanMenu();
        }

        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: 1
            color: Theme.cardHighlightTop
            radius: parent.radius
        }

        Column {
            id: scanMenuColumn
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.topMargin: Math.round(Theme.spaceXS * Theme.uiScale)
            spacing: 0

            Rectangle {
                id: scanRegionItem
                readonly property bool active: aiTabRoot.askInputMode === "scan"
                width: parent.width
                height: Math.round(34 * Theme.uiScale)
                radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                color: scanRegionItem.active
                    ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, scanRegionMouse.containsMouse ? 0.34 : 0.28)
                    : (scanRegionMouse.containsMouse
                        ? Theme.cardBgHover
                        : "transparent")
                border.width: 0
                Behavior on color { ColorAnimation { duration: Theme.hoverDuration } }

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Scan Region"
                    color: scanRegionItem.active || scanRegionMouse.containsMouse
                        ? Theme.fgSoft
                        : Theme.subtextDim
                    font.family: Theme.fontFamily
                    font.pixelSize: aiTabRoot.bodyPx
                    font.weight: scanRegionItem.active ? Font.Bold : Font.Normal
                }

                MouseArea {
                    id: scanRegionMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        aiTabRoot.askInputMode = "scan";
                        aiTabRoot.scanMenuOpen = false;
                    }
                }
            }

            Rectangle {
                id: textOnlyItem
                readonly property bool active: aiTabRoot.askInputMode === "text"
                width: parent.width
                height: Math.round(34 * Theme.uiScale)
                radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                color: textOnlyItem.active
                    ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, textOnlyMouse.containsMouse ? 0.34 : 0.28)
                    : (textOnlyMouse.containsMouse
                        ? Theme.cardBgHover
                        : "transparent")
                border.width: 0
                Behavior on color { ColorAnimation { duration: Theme.hoverDuration } }

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Text Only"
                    color: textOnlyItem.active || textOnlyMouse.containsMouse
                        ? Theme.fgSoft
                        : Theme.subtextDim
                    font.family: Theme.fontFamily
                    font.pixelSize: aiTabRoot.bodyPx
                    font.weight: textOnlyItem.active ? Font.Bold : Font.Normal
                }

                MouseArea {
                    id: textOnlyMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        aiTabRoot.askInputMode = "text";
                        aiTabRoot.scanMenuOpen = false;
                        promptInput.forceActiveFocus();
                    }
                }
            }
        }
    }
}
