pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// AI Lens state bridge. Invokes scripts/lens.py for health checks, region
// capture and VLM analysis, never auto-copies to the clipboard.
QtObject {
    id: ctrl

    signal requestClosePanel()
    signal requestOpenAiTab()

    readonly property string scriptPath: "/home/yukkkk1/.config/quickshell/scripts/lens.py"
    readonly property string capturePath: "/tmp/qs-lens/last_capture.png"
    readonly property string historyPath: "/tmp/qs-lens/history.json"
    readonly property int maxTurns: 4

    property string endpoint: "http://127.0.0.1:8081/v1/chat/completions"
    property string mode: "ask"
    property bool thinking: false
    property bool webSearch: true

    property bool serverOnline: false
    property bool serverChecking: false
    property bool serverActionBusy: false
    property bool serverActionStarting: false
    property string serverStatusText: "UNKNOWN"

    property bool awaitingPanelHide: false
    property bool capturePending: false
    property bool captureExited: false
    property bool captureStdoutReady: false
    property string captureStdoutText: ""
    property bool capturing: false
    property bool busy: false
    property string errorText: ""

    property bool sessionActive: false
    property bool textOnlySession: false
    property int turnCount: 0
    property var turns: []
    property var llmHistory: []

    property string latestSearchQuery: ""
    property string latestModelName: ""
    property real latestElapsedMs: 0
    property int latestPromptTokens: 0
    property int latestCompletionTokens: 0

    property string pendingPrompt: ""
    property string pendingFollowUp: ""
    property string currentDisplayPrompt: ""
    property string currentPromptUsed: ""

    property int generation: 0
    property int captureRunId: 0
    property int analyzeRunId: 0
    property int historyRunId: 0

    function defaultPromptForMode(m) {
        if (m === "ocr") {
            return "Extract all visible text from the image exactly as it appears.";
        }
        if (m === "translate") {
            return "Translate all visible text in this image into natural Japanese.";
        }
        return "Identify what is shown in this screenshot region and explain it clearly in natural Japanese.";
    }

    function checkHealth() {
        if (healthProc.running) return;
        serverChecking = true;
        serverStatusText = "CHECKING";
        healthProc.command = ["python3", scriptPath, "--endpoint", endpoint, "--health", "--json"];
        healthProc.running = true;
    }

    function toggleServer() {
        if (serverActionBusy || serverProc.running) return;
        const starting = !serverOnline;
        serverActionStarting = starting;
        serverActionBusy = true;
        serverStatusText = starting ? "STARTING" : "STOPPING";
        serverProc.command = [
            "systemctl", "--user",
            starting ? "start" : "stop",
            "llama-server.service"
        ];
        serverProc.running = true;
    }

    function setMode(m) {
        const next = String(m || "").toLowerCase();
        if (["ask", "ocr", "translate"].indexOf(next) === -1) return;
        mode = next;
    }

    function startScan(customPrompt) {
        if (busy || capturing || awaitingPanelHide) return;
        textOnlySession = false;
        generation += 1;
        turns = [];
        llmHistory = [];
        turnCount = 0;
        errorText = "";
        sessionActive = false;
        latestSearchQuery = "";
        latestModelName = "";
        latestElapsedMs = 0;
        latestPromptTokens = 0;
        latestCompletionTokens = 0;
        pendingPrompt = String(customPrompt || "").trim();
        console.debug("AiLens: startScan mode=" + mode + " hasPrompt=" + (pendingPrompt.length > 0));
        awaitingPanelHide = true;
        requestClosePanel();
        safetyTimer.restart();
    }

    function notifyPanelHidden() {
        if (!awaitingPanelHide) return;
        console.debug("AiLens: notifyPanelHidden scheduling capture");
        awaitingPanelHide = false;
        safetyTimer.stop();
        capturePending = true;
        postHideTimer.restart();
    }

    function launchCapture() {
        if (!capturePending) return;
        capturePending = false;
        capturing = true;
        captureExited = false;
        captureStdoutReady = false;
        captureStdoutText = "";
        captureRunId = generation;
        console.debug("AiLens: capture launch path=" + capturePath);
        captureProc.command = [
            "sh", "-c",
            "pkill -x slurp >/dev/null 2>&1 || true\n"
                + "mkdir -p /tmp/qs-lens\n"
                + "geo=$(slurp </dev/null 2>/dev/null) || { printf '{\"ok\":false,\"cancelled\":true}\\n'; exit 1; }\n"
                + "[ -n \"$geo\" ] || { printf '{\"ok\":false,\"cancelled\":true}\\n'; exit 1; }\n"
                + "grim -g \"$geo\" \"$1\" </dev/null || { printf '{\"ok\":false,\"cancelled\":false,\"error\":\"grim failed\"}\\n'; exit 1; }\n"
                + "printf '{\"ok\":true,\"image_path\":\"%s\"}\\n' \"$1\"",
            "lens-capture",
            capturePath
        ];
        captureProc.running = true;
    }

    function finalizeCapture(exitCode) {
        if (!capturing) return;
        if (!captureExited || !captureStdoutReady) return;
        const raw = captureStdoutText;
        captureStdoutReady = false;
        captureExited = false;
        handleCaptureOutput(exitCode, raw);
    }

    function handleCaptureOutput(exitCode, rawOutput) {
        if (!capturing) return;
        if (captureRunId !== generation) return;
        capturing = false;
        console.debug("AiLens: capture result exit=" + exitCode + " bytes=" + String(rawOutput || "").length);

        const text = String(rawOutput || "").trim();
        let parsed = null;
        if (text.length > 0) {
            try {
                parsed = JSON.parse(text);
            } catch (e) {
                parsed = null;
            }
        }

        if (parsed && parsed.ok) {
            sessionActive = true;
            requestOpenAiTab();
            startAnalysisTurn(pendingPrompt, pendingPrompt);
            return;
        }
        if (parsed && parsed.cancelled) {
            // Quiet cancel: leave the panel closed without an error message.
            return;
        }
        if (parsed && parsed.error) {
            errorText = String(parsed.error);
        } else if (text.length > 0 && !parsed) {
            errorText = "Invalid response from region capture.";
        } else {
            errorText = "Region capture failed.";
        }
        requestOpenAiTab();
    }

    function toggleThinking() {
        thinking = !thinking;
    }

    function toggleWebSearch() {
        webSearch = !webSearch;
    }

    function openUrl(url) {
        const value = String(url || "").trim();
        if (!/^https?:\/\//i.test(value)) return;
        Quickshell.execDetached(["xdg-open", value]);
    }

    function startAnalysisTurn(displayPrompt, customPrompt) {
        const trimmed = String(customPrompt || "").trim();
        currentDisplayPrompt = String(displayPrompt || "").trim();
        currentPromptUsed = trimmed.length > 0
            ? trimmed
            : defaultPromptForMode(mode);
        errorText = "";
        busy = true;
        analyzeRunId = generation;
        const cmd = [
            "python3", scriptPath,
            "--endpoint", endpoint,
            "--image", capturePath,
            "--mode", mode,
            "--json"
        ];
        if (trimmed.length > 0) {
            cmd.push("--prompt", trimmed);
        }
        if (ctrl.thinking) {
            cmd.push("--think");
        }
        if (ctrl.webSearch && ctrl.mode === "ask") {
            cmd.push("--web");
        }
        analyzeProc.command = cmd;
        analyzeProc.running = true;
    }

    function askTextOnly(promptText) {
        if (busy || capturing || awaitingPanelHide || mode !== "ask") return;
        const text = String(promptText || "").trim();
        if (text.length === 0) return;

        turns = [];
        llmHistory = [];
        turnCount = 0;
        errorText = "";
        latestSearchQuery = "";
        latestModelName = "";
        latestElapsedMs = 0;
        latestPromptTokens = 0;
        latestCompletionTokens = 0;
        pendingPrompt = "";
        pendingFollowUp = "";

        textOnlySession = true;
        sessionActive = true;
        currentDisplayPrompt = text;
        currentPromptUsed = text;
        busy = true;
        generation += 1;
        analyzeRunId = generation;

        const cmd = [
            "python3", scriptPath,
            "--endpoint", endpoint,
            "--mode", "ask",
            "--text-only",
            "--prompt", text,
            "--json"
        ];
        if (ctrl.thinking) {
            cmd.push("--think");
        }
        if (ctrl.webSearch) {
            cmd.push("--web");
        }
        analyzeProc.command = cmd;
        analyzeProc.running = true;
    }

    function sendFollowUp(promptText) {
        const text = String(promptText || "").trim();
        if (!sessionActive || busy || capturing || awaitingPanelHide) return;
        if (turnCount >= maxTurns) return;
        if (text.length === 0) return;

        errorText = "";
        pendingFollowUp = text;
        busy = true;
        historyRunId = generation;
        historyProc.command = [
            "python3", "-c",
            "import sys; open(sys.argv[1], \"w\", encoding=\"utf-8\").write(sys.argv[2])",
            historyPath,
            JSON.stringify(llmHistory)
        ];
        historyProc.running = true;
    }

    function handleHistoryWritten(exitCode) {
        if (historyRunId !== generation) return;
        if (!busy) return;
        if (exitCode !== 0) {
            busy = false;
            errorText = "Failed to write follow-up history.";
            return;
        }
        const text = pendingFollowUp;
        currentDisplayPrompt = text;
        currentPromptUsed = text;
        pendingFollowUp = "";
        analyzeRunId = generation;
        const cmd = [
            "python3", scriptPath,
            "--endpoint", endpoint
        ];
        if (ctrl.textOnlySession) {
            cmd.push("--text-only");
        } else {
            cmd.push("--image", capturePath);
        }
        cmd.push(
            "--mode", mode,
            "--history-json", historyPath,
            "--prompt", text,
            "--json"
        );
        if (ctrl.thinking) {
            cmd.push("--think");
        }
        analyzeProc.command = cmd;
        analyzeProc.running = true;
    }

    function handleAnalyzeOutput(exitCode, rawOutput) {
        if (analyzeRunId !== generation) return;
        if (!busy) return;

        const text = String(rawOutput || "").trim();
        if (!text) {
            errorText = "AI lens returned no data.";
            busy = false;
            return;
        }

        let parsed = null;
        try {
            parsed = JSON.parse(text);
        } catch (e) {
            parsed = null;
        }
        if (!parsed || typeof parsed !== "object") {
            errorText = "Invalid response from AI lens.";
            busy = false;
            return;
        }

        if (!parsed.ok) {
            errorText = String(parsed.error || "Analysis failed.");
            busy = false;
            if (errorText.indexOf("Cannot reach") === 0) {
                serverOnline = false;
                serverStatusText = "OFFLINE";
            }
            return;
        }

        const summary = String(parsed.summary_ja || "");
        const extracted = String(parsed.extracted_text || "");
        const translation = String(parsed.translation_ja || "");
        const query = String(parsed.search_query || "");
        const rawText = String(parsed.raw_text || "");
        const model = String(parsed.model || "");
        const elapsed = Number(parsed.elapsed_ms) || 0;
        const promptTokens = parsed.prompt_tokens != null ? Number(parsed.prompt_tokens) : 0;
        const completionTokens = parsed.completion_tokens != null ? Number(parsed.completion_tokens) : 0;
        const parsedSources = Array.isArray(parsed.sources) ? parsed.sources : [];
        const assistantParts = [];
        if (summary.length > 0) assistantParts.push(summary);
        if (translation.length > 0) assistantParts.push(translation);
        if (extracted.length > 0) assistantParts.push(extracted);
        let assistantContent = assistantParts.length > 0 ? assistantParts.join("\n\n") : rawText;
        if (parsedSources.length > 0) {
            const sourceLines = parsedSources
                .filter(function(item) {
                    return item && typeof item === "object" && String(item.url || "").trim().length > 0;
                })
                .slice(0, 4)
                .map(function(item) {
                    const sourceTitle = String(item.title || item.url || "").trim();
                    const sourceUrl = String(item.url || "").trim();
                    return "- " + sourceTitle + " (" + sourceUrl + ")";
                });
            if (sourceLines.length > 0) {
                const sourcesBlock = "Sources:\n" + sourceLines.join("\n");
                assistantContent = assistantContent.length > 0
                    ? assistantContent + "\n\n" + sourcesBlock
                    : sourcesBlock;
            }
        }

        const turn = {
            userPrompt: currentDisplayPrompt,
            summaryJa: summary,
            translationJa: translation,
            extractedText: extracted,
            searchQuery: query,
            sources: parsedSources,
            rawText: rawText,
            elapsedMs: elapsed,
            promptTokens: promptTokens,
            completionTokens: completionTokens,
            model: model
        };

        turns = turns.concat([turn]);
        turnCount = turnCount + 1;
        llmHistory = llmHistory.concat([
            { role: "user", content: currentPromptUsed },
            { role: "assistant", content: assistantContent }
        ]);

        latestSearchQuery = query;
        latestModelName = model;
        latestElapsedMs = elapsed;
        latestPromptTokens = promptTokens;
        latestCompletionTokens = completionTokens;

        errorText = "";
        busy = false;
        serverOnline = true;
        serverStatusText = "ONLINE";
        pendingPrompt = "";
        currentDisplayPrompt = "";
        currentPromptUsed = "";
    }

    function clearSession() {
        generation += 1;
        textOnlySession = false;
        safetyTimer.stop();
        postHideTimer.stop();
        capturePending = false;
        captureExited = false;
        captureStdoutReady = false;
        captureStdoutText = "";
        if (captureProc.running) captureProc.running = false;
        Quickshell.execDetached(["pkill", "-x", "slurp"]);
        if (analyzeProc.running) analyzeProc.running = false;
        if (historyProc.running) historyProc.running = false;

        awaitingPanelHide = false;
        capturing = false;
        busy = false;
        sessionActive = false;
        turnCount = 0;
        turns = [];
        llmHistory = [];

        latestSearchQuery = "";
        latestModelName = "";
        latestElapsedMs = 0;
        latestPromptTokens = 0;
        latestCompletionTokens = 0;

        errorText = "";
        pendingPrompt = "";
        pendingFollowUp = "";
        currentDisplayPrompt = "";
        currentPromptUsed = "";
    }

    function copySelected(text) {
        const value = String(text || "");
        if (value.length === 0) return;
        copyProc.command = ["sh", "-c", 'printf %s "$1" | y4p store text/plain', "_", value];
        copyProc.running = true;
    }

    function searchWeb(query) {
        const q = String(query || "").trim();
        if (q.length === 0) return;
        Quickshell.execDetached([
            "xdg-open",
            "https://www.google.com/search?q=" + encodeURIComponent(q)
        ]);
    }

    function searchQueryNow() {
        searchWeb(latestSearchQuery);
    }

    function applyHealthOutput(raw) {
        const text = String(raw || "").trim();
        if (!text) return false;
        try {
            const parsed = JSON.parse(text);
            serverOnline = !!(parsed && parsed.ok);
            serverStatusText = serverOnline ? "ONLINE" : "OFFLINE";
        } catch (e) {
            serverOnline = false;
            serverStatusText = "OFFLINE";
        }
        serverChecking = false;
        return true;
    }

    property var healthProc: Process {
        command: ["python3", ctrl.scriptPath, "--endpoint", ctrl.endpoint, "--health", "--json"]
        stdout: StdioCollector {
            id: healthStdout
            waitForEnd: true
            onStreamFinished: {
                ctrl.applyHealthOutput((data || "").toString());
            }
        }
        onExited: function(exitCode) {
            if (ctrl.serverChecking || ctrl.serverStatusText === "CHECKING") {
                if (healthStdout.data && healthStdout.data.toString().trim().length > 0) {
                    ctrl.applyHealthOutput(healthStdout.data.toString());
                } else {
                    ctrl.serverOnline = false;
                    ctrl.serverStatusText = "OFFLINE";
                    ctrl.serverChecking = false;
                }
            }
        }
    }

    property var serverProc: Process {
        onExited: function(exitCode) {
            ctrl.serverActionBusy = false;
            if (exitCode !== 0) {
                ctrl.serverStatusText = ctrl.serverOnline ? "ONLINE" : "OFFLINE";
            }
            ctrl.serverCheckDelayTimer.interval = ctrl.serverActionStarting ? 1200 : 500;
            ctrl.serverCheckDelayTimer.restart();
            if (ctrl.serverActionStarting) {
                ctrl.serverRecheckTimer.restart();
            }
        }
    }

    property var serverCheckDelayTimer: Timer {
        interval: 1200
        repeat: false
        onTriggered: {
            ctrl.checkHealth();
        }
    }

    property var serverRecheckTimer: Timer {
        interval: 1800
        repeat: false
        onTriggered: {
            if (ctrl.serverActionStarting && !ctrl.serverOnline) {
                ctrl.checkHealth();
            }
        }
    }

    property var captureProc: Process {
        property int lastExitCode: 0
        stdout: StdioCollector {
            id: captureStdout
            waitForEnd: true
            onStreamFinished: {
                ctrl.captureStdoutText = (data || "").toString();
                ctrl.captureStdoutReady = true;
                if (ctrl.captureExited) {
                    ctrl.finalizeCapture(ctrl.captureProc.lastExitCode);
                }
            }
        }
        onExited: function(exitCode) {
            lastExitCode = exitCode;
            ctrl.captureExited = true;
            if (ctrl.captureStdoutReady) {
                ctrl.finalizeCapture(exitCode);
            }
        }
    }

    property var historyProc: Process {
        onExited: function(exitCode) {
            ctrl.handleHistoryWritten(exitCode);
        }
    }

    property var copyProc: Process {}

    property var analyzeProc: Process {
        stdout: StdioCollector {
            id: analyzeStdout
            waitForEnd: true
        }
        onExited: function(exitCode) {
            ctrl.handleAnalyzeOutput(exitCode, (analyzeStdout.data || "").toString());
        }
    }

    property var postHideTimer: Timer {
        interval: 120
        repeat: false
        onTriggered: {
            ctrl.launchCapture();
        }
    }

    property var safetyTimer: Timer {
        interval: 600
        repeat: false
        onTriggered: {
            if (ctrl.awaitingPanelHide) {
                ctrl.notifyPanelHidden();
            }
        }
    }
}
