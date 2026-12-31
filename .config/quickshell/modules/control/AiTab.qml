pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../../services"
import "./ai"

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
    readonly property string inputTrimmed: controlsCard.promptText.trim()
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
        const text = controlsCard.promptText.trim();
        if (AiLensService.sessionActive) {
            if (AiLensService.turnCount < AiLensService.maxTurns && text.length > 0) {
                AiLensService.sendFollowUp(text);
                controlsCard.clearPrompt();
            }
            return;
        }
        if (AiLensService.mode === "ask" && aiTabRoot.askInputMode === "text") {
            if (text.length === 0) return;
            AiLensService.askTextOnly(text);
            controlsCard.clearPrompt();
            aiTabRoot.scanMenuOpen = false;
            return;
        }
        AiLensService.startScan(text);
        controlsCard.clearPrompt();
    }

    function primaryAction() {
        if (aiTabRoot.inputBlocked) return;
        if (AiLensService.mode === "ask" && !AiLensService.sessionActive
                && aiTabRoot.askInputMode === "text") {
            const text = controlsCard.promptText.trim();
            if (text.length === 0) return;
            AiLensService.askTextOnly(text);
            controlsCard.clearPrompt();
            aiTabRoot.scanMenuOpen = false;
            return;
        }
        if (aiTabRoot.canFollowUp) {
            AiLensService.sendFollowUp(controlsCard.promptText);
            controlsCard.clearPrompt();
            return;
        }
        AiLensService.startScan(controlsCard.promptText);
        controlsCard.clearPrompt();
    }

    function endSession() {
        AiLensService.clearSession();
        controlsCard.clearPrompt();
    }

    function positionScanMenu() {
        if (!scanMenuCard) return;
        const gap = Math.round(Theme.spaceXS * Theme.uiScale);
        const split = controlsCard.splitControl;
        const pt = split.mapToItem(aiTabRoot, 0, split.height + gap);
        const maxX = Math.max(0, aiTabRoot.width - scanMenuCard.width);
        let posX = aiTabRoot.width - aiTabRoot.pad - scanMenuCard.width;
        posX = Math.max(0, Math.min(posX, maxX));
        let posY = pt.y;
        if (posY + scanMenuCard.height > aiTabRoot.height) {
            const above = pt.y - split.height - gap * 2 - scanMenuCard.height;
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
                if (conversationCard) conversationCard.scrollToBottom();
            });
        }
        function onErrorTextChanged() { conversationCard.resetScroll(); }
        function onModeChanged() {
            if (AiLensService.mode !== "ask") {
                aiTabRoot.askInputMode = "scan";
                aiTabRoot.scanMenuOpen = false;
            }
        }
        function onBusyChanged() {
            if (aiTabRoot.hasTurns) {
                Qt.callLater(function() {
                    if (conversationCard) conversationCard.scrollToBottom();
                });
            } else {
                conversationCard.resetScroll();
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
        AiStatusBar {
            tab: aiTabRoot
        }

        // ── Controls card: mode chips, prompt/follow-up input, primary action ──
        AiControlsCard {
            id: controlsCard
            tab: aiTabRoot
        }

        // ── Conversation card ──
        AiConversationCard {
            id: conversationCard
            tab: aiTabRoot
        }
    }

    MouseArea {
        anchors.fill: parent
        visible: aiTabRoot.scanMenuOpen
        z: 40
        onClicked: aiTabRoot.scanMenuOpen = false
    }

    AiScanMenu {
        id: scanMenuCard
        tab: aiTabRoot
    }
}
