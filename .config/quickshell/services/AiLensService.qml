pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// AI Lens state bridge. Invokes scripts/lens.py for health checks and
// region analysis (slurp + grim inside the script), never auto-copies.
QtObject {
    id: ctrl

    signal requestClosePanel()

    readonly property string scriptPath: "/home/yukkkk1/.config/quickshell/scripts/lens.py"

    property string endpoint: "http://127.0.0.1:8081/v1/chat/completions"
    property string mode: "ask"

    property bool serverOnline: false
    property bool serverChecking: false
    property string serverStatusText: "UNKNOWN"

    property bool busy: false
    property string errorText: ""
    property bool hasResult: false

    property string summaryJa: ""
    property string extractedText: ""
    property string translationJa: ""
    property string searchQuery: ""
    property string rawText: ""

    property string modelName: ""
    property real elapsedMs: 0
    property int imageBytes: 0
    property int promptTokens: 0
    property int completionTokens: 0
    property string finishReason: ""

    property string lastCopiedLabel: ""

    property string pendingPrompt: ""
    property string pendingCopyText: ""
    property bool copyPending: false

    function checkHealth() {
        if (healthProc.running) return;
        serverChecking = true;
        serverStatusText = "CHECKING";
        healthProc.command = ["python3", scriptPath, "--endpoint", endpoint, "--health", "--json"];
        healthProc.running = true;
    }

    function setMode(m) {
        const next = String(m || "").toLowerCase();
        if (["ask", "ocr", "translate"].indexOf(next) === -1) return;
        mode = next;
    }

    function startScan(customPrompt) {
        if (busy) return;
        errorText = "";
        hasResult = false;
        busy = true;
        pendingPrompt = String(customPrompt || "").trim();
        requestClosePanel();
        scanDelayTimer.restart();
    }

    function clearResult() {
        summaryJa = "";
        extractedText = "";
        translationJa = "";
        searchQuery = "";
        rawText = "";
        modelName = "";
        elapsedMs = 0;
        imageBytes = 0;
        promptTokens = 0;
        completionTokens = 0;
        finishReason = "";
        errorText = "";
        lastCopiedLabel = "";
        hasResult = false;
    }

    function launchCopy() {
        copyProc.command = [
            "sh", "-c",
            "printf '%s' \"$1\" | y4p store text/plain",
            "_", pendingCopyText
        ];
        copyProc.running = true;
    }

    function copyText(text, label) {
        const value = String(text || "");
        if (value.length === 0) return;
        lastCopiedLabel = label || "Copied";
        copiedTimer.restart();
        pendingCopyText = value;
        if (copyProc.running) {
            copyPending = true;
            return;
        }
        launchCopy();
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
        searchWeb(searchQuery);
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

    function applyScanOutput(raw) {
        const text = String(raw || "").trim();
        if (!text) return false;
        let parsed;
        try {
            parsed = JSON.parse(text);
        } catch (e) {
            return false;
        }
        if (!parsed || typeof parsed !== "object") return false;

        if (parsed.ok) {
            summaryJa = String(parsed.summary_ja || "");
            extractedText = String(parsed.extracted_text || "");
            translationJa = String(parsed.translation_ja || "");
            searchQuery = String(parsed.search_query || "");
            rawText = String(parsed.raw_text || "");
            modelName = String(parsed.model || "");
            elapsedMs = Number(parsed.elapsed_ms) || 0;
            imageBytes = Number(parsed.image_bytes) || 0;
            promptTokens = parsed.prompt_tokens != null ? Number(parsed.prompt_tokens) : 0;
            completionTokens = parsed.completion_tokens != null ? Number(parsed.completion_tokens) : 0;
            finishReason = String(parsed.finish_reason || "");
            errorText = "";
            hasResult = true;
            serverOnline = true;
            serverStatusText = "ONLINE";
        } else {
            errorText = String(parsed.error || "Analysis failed.");
            hasResult = false;
            if (errorText.indexOf("Cannot reach") === 0) {
                serverOnline = false;
                serverStatusText = "OFFLINE";
            }
        }
        busy = false;
        return true;
    }

    property var healthProc: Process {
        command: ["python3", ctrl.scriptPath, "--endpoint", ctrl.endpoint, "--health", "--json"]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                ctrl.applyHealthOutput((data || "").toString());
            }
        }
        onExited: {
            if (ctrl.serverChecking || ctrl.serverStatusText === "CHECKING") {
                ctrl.serverOnline = false;
                ctrl.serverStatusText = "OFFLINE";
                ctrl.serverChecking = false;
            }
        }
    }

    property var scanProc: Process {
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                const raw = (data || "").toString();
                if (!ctrl.applyScanOutput(raw)) {
                    ctrl.errorText = raw.trim().length > 0
                        ? "Invalid response from AI lens."
                        : "AI lens returned no data.";
                    ctrl.hasResult = false;
                    ctrl.busy = false;
                }
            }
        }
        onExited: function(exitCode) {
            if (ctrl.busy) {
                if (!ctrl.errorText) {
                    ctrl.errorText = "AI lens exited with code " + exitCode + ".";
                }
                ctrl.hasResult = false;
                ctrl.busy = false;
            }
        }
    }

    property var copyProc: Process {
        onExited: {
            if (ctrl.copyPending) {
                ctrl.copyPending = false;
                ctrl.launchCopy();
            }
        }
    }

    property var copiedTimer: Timer {
        interval: 2000
        repeat: false
        onTriggered: ctrl.lastCopiedLabel = ""
    }

    property var scanDelayTimer: Timer {
        interval: 280
        repeat: false
        onTriggered: {
            if (!ctrl.busy) return;
            const cmd = [
                "python3", ctrl.scriptPath,
                "--endpoint", ctrl.endpoint,
                "--mode", ctrl.mode,
                "--json"
            ];
            if (ctrl.pendingPrompt.length > 0) {
                cmd.push("--prompt", ctrl.pendingPrompt);
            }
            ctrl.scanProc.command = cmd;
            ctrl.scanProc.running = true;
        }
    }
}
