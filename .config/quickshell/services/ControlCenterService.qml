pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "ControlCenterScripts.js" as Scripts

QtObject {
    id: ctrl

    signal closeRequested()

    readonly property string homeDir: (Quickshell.env("HOME") || "")
    readonly property string stateFile: homeDir + "/.local/state/quickshell/control_center.json"
    readonly property string memoFile: homeDir + "/.local/state/quickshell/control_center_memo.txt"

    // Live states
    property bool isRecording: false
    property bool isNightLight: false
    readonly property bool isDnd: NotificationService.isDnd
    property bool isCaffeine: false
    property string powerProfile: "balanced"
    property bool powerProfileAvailable: false
    property string powerBackend: "none"
    property bool powerProfileCanSwitch: false
    property int updateCount: -1 // -1 = unknown / checking (pacman + AUR)
    property bool checkingUpdates: false
    property int pacmanUpdateCount: 0
    property int aurUpdateCount: 0
    property string aurHelper: ""

    // T7 Scratchpad memo state
    property string memoText: ""

    // T1-3 Time notification preferences
    property bool timeNotifySound: true
    property string timeNotifyStyle: "normal"
    property string timeNotifySoundPath: "/usr/share/sounds/freedesktop/stereo/complete.oga"

    // Look studio states (L2-3 Display)
    property int nightTemp: 0
    property int displayGamma: 100
    property bool hasBacklight: false

    // Look studio states (L4-5 Compositor)
    property string compositorPreset: "normal"
    property bool gapsEnabled: true
    property bool roundingEnabled: true
    property bool blurEnabled: true

    // Look studio states (L7 Mode Macros)
    property string activeMacro: "normal"

    // Capture studio states (C1 Screenshot)
    property string shotMode: "region"
    property int shotDelay: 0
    property string shotOutput: "edit"
    property string shotWindowAddress: ""
    property string shotMonitor: ""
    property var shotWindows: []

    // Capture studio states (C2-4 Record)
    property string recordMode: "monitor"
    property string recordMonitor: ""
    property var recordMonitors: []
    property string recordWindowAddress: ""
    property int recordDelay: 0
    property string recordOutputDir: homeDir + "/Videos/Recordings"
    property string lastRecordPath: ""
    property string recordStatusError: ""
    property string activeRecordFormat: ""
    property string activeRecordOutput: ""
    property string activeRecordTempMp4: ""
    property bool recordStarting: false
    property string lastStartStatus: ""
    property string recordAudio: "off"
    property int recordFps: 30
    property string recordFormat: "mp4"
    property int recordElapsedSeconds: 0

    // Capture studio states (C5 Color Picker)
    property var colorHistory: []

    // Capture studio states (C6 QR Scan)
    property string scanMode: "qr"
    property string ocrLang: "jpn+eng"
    property string lastScanText: ""
    property string lastScanFullText: ""
    readonly property string lastScanFile: "/tmp/qs-capture/last_scan.txt"
    readonly property string lastColorFile: "/tmp/qs-capture/last_color.txt"
    readonly property string recordPidFile: "/tmp/qs-record/wf-recorder.pid"
    readonly property string recordStartStatusFile: "/tmp/qs-record/start_status.txt"
    readonly property string lastRecordFile: "/tmp/qs-record/last_record.txt"
    readonly property string lastDirFile: "/tmp/qs-record/last_dir.txt"

    onIsRecordingChanged: {
        if (!isRecording) recordElapsedSeconds = 0;
    }

    // Full module catalog
    readonly property var catalog: Scripts.catalog()

    // Enabled module IDs persisted by user checkboxes
    property var enabledIds: Scripts.defaultEnabledIds()

    property var pendingDelayedCmd: null

    function isItemEnabled(id) {
        return enabledIds.indexOf(id) !== -1;
    }

    function toggleItemVisibility(id) {
        // Keep at least 1 item visible so the panel never becomes completely empty
        const next = Scripts.toggleEnabledId(enabledIds, id);
        if (!next) return;
        enabledIds = next;
        saveConfig();
    }

    function isActive(id) {
        return Scripts.isActive(id, isRecording, isNightLight, isDnd, isCaffeine);
    }

    function subtitleFor(id) {
        return Scripts.subtitleFor(id, isRecording, isNightLight, isDnd, isCaffeine,
            powerProfile, checkingUpdates, updateCount);
    }

    function runDelayedAfterClose(cmdArray) {
        pendingDelayedCmd = cmdArray;
        closeRequested();
        delayTimer.restart();
    }

    function trigger(id) {
        const delayed = Scripts.delayedCommand(id);
        if (delayed) {
            runDelayedAfterClose(delayed);
            return;
        }
        switch (id) {
        case "screen_record":
            if (isRecording) stopRecording();
            else startRecording();
            break;
        case "night_light":
            setNightTemp(isNightLight ? 0 : 4000);
            break;
        case "dnd":
            NotificationService.toggleDnd();
            break;
        case "caffeine":
            if (isCaffeine) {
                Quickshell.execDetached(["hypridle"]);
                isCaffeine = false;
            } else {
                Quickshell.execDetached(["pkill", "-x", "hypridle"]);
                isCaffeine = true;
            }
            break;
        case "power_profile":
            setPowerProfile(Scripts.nextPowerProfile(powerProfile));
            break;
        case "hypr_reload":
            Quickshell.execDetached(["hyprctl", "reload"]);
            break;
        }
    }

    // L2-3 Display: Night Light temperature and software gamma / backlight brightness
    // Race-free hyprsunset control via IPC (single gamma-control client; avoid pkill respawn races).
    function applyHyprsunset(temp, gamma) {
        Quickshell.execDetached(["sh", "-c", Scripts.hyprsunsetCommand(temp, gamma)]);
    }

    function setNightTemp(temp) {
        const t = Math.max(0, Number(temp) || 0);
        nightTemp = t;
        isNightLight = t > 0;
        applyHyprsunset(t, displayGamma);
    }

    function setDisplayBrightness(pct) {
        const minPct = hasBacklight ? 10 : 50;
        const p = Math.max(minPct, Math.min(100, Math.round(Number(pct) || minPct)));
        displayGamma = p;
        if (hasBacklight) {
            Quickshell.execDetached(["brightnessctl", "set", String(p) + "%"]);
        } else {
            applyHyprsunset(nightTemp, p);
        }
    }

    // L4-5 Compositor: preset modes and quick decoration toggles
    function applyCompositorPreset(preset) {
        const p = Scripts.compositorPresetState(preset);
        if (!p) return;
        compositorPreset = preset;
        if (p.gaps !== null) gapsEnabled = p.gaps;
        if (p.rounding !== null) roundingEnabled = p.rounding;
        if (p.blur !== null) blurEnabled = p.blur;
        Quickshell.execDetached(["sh", "-c", p.command]);
    }

    function toggleGaps() {
        gapsEnabled = !gapsEnabled;
        Quickshell.execDetached(["sh", "-c", Scripts.gapsCommand(gapsEnabled)]);
    }

    function toggleRounding() {
        roundingEnabled = !roundingEnabled;
        Quickshell.execDetached(["hyprctl", "keyword", "decoration:rounding", roundingEnabled ? "6" : "0"]);
    }

    function toggleBlur() {
        blurEnabled = !blurEnabled;
        Quickshell.execDetached(["hyprctl", "keyword", "decoration:blur:enabled", blurEnabled ? "true" : "false"]);
    }

    // L6 Power Profile: supports power-profiles-daemon or cpupower
    function setPowerProfile(prof) {
        const valid = ["power-saver", "balanced", "performance"];
        if (valid.indexOf(prof) === -1) return;
        if (powerBackend === "ppd") {
            Quickshell.execDetached(["powerprofilesctl", "set", prof]);
            powerProfile = prof;
            return;
        }
        if (powerBackend === "cpupower") {
            if (!powerProfileCanSwitch) {
                Quickshell.execDetached(["notify-send", "-t", "2500", "Power Profile", "Configure sudoers NOPASSWD for cpupower to switch"]);
                return;
            }
            const gov = prof === "performance" ? "performance" : "powersave";
            Quickshell.execDetached(["sudo", "-n", "cpupower", "frequency-set", "-g", gov]);
            const eppMap = { "power-saver": "power", "balanced": "balance_performance", "performance": "performance" };
            const eppPath = "/sys/devices/system/cpu/cpu0/cpufreq/energy_performance_preference";
            Quickshell.execDetached(["sh", "-c", "[ -w \"$1\" ] && printf '%s' \"$2\" > \"$1\" 2>/dev/null || true", "_", eppPath, eppMap[prof]]);
            powerProfile = prof;
            return;
        }
        Quickshell.execDetached(["notify-send", "-t", "1500", "Power Profile", "Power profile backend unavailable"]);
    }

    // L7 Mode Macros: one-shot atmosphere presets
    function applyMacro(macro) {
        const p = Scripts.macroPreset(macro);
        if (!p) return;
        activeMacro = macro;
        NotificationService.setDnd(p.dnd);
        if (p.ensureHypridle) {
            Quickshell.execDetached(["sh", "-c", "pgrep -x hypridle >/dev/null 2>&1 || exec hypridle"]);
        }
        if (p.killHypridle) Quickshell.execDetached(["pkill", "-x", "hypridle"]);
        isCaffeine = p.caffeine;
        setNightTemp(p.nightTemp);
        if (p.brightness !== null) setDisplayBrightness(p.brightness);
    }

    function formatDuration(sec) {
        return Scripts.formatDuration(sec);
    }

    function runScreenshot() {
        closeRequested();
        const winAddr = Scripts.normalizeWindowAddress(shotWindowAddress);
        Quickshell.execDetached(["sh", "-c", Scripts.screenshotScript(), "_", shotMode, String(shotDelay), shotOutput, winAddr, shotMonitor]);
    }

    function refreshShotWindows() {
        if (!windowListProc.running) windowListProc.running = true;
    }

    function setShotWindowAddress(address) {
        shotWindowAddress = Scripts.normalizeWindowAddress(address);
    }

    function setShotMonitor(name) {
        shotMonitor = String(name || "").trim();
    }

    property var windowListProc: Process {
        command: ["python3", "-c", Scripts.windowListPythonScript()]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                const parsed = Scripts.parseWindowList((data || "").toString());
                const list = parsed.windows;
                const mons = parsed.monitors;
                ctrl.shotWindows = list;
                if (mons.length > 0) {
                    ctrl.recordMonitors = mons;
                    if (ctrl.recordMonitor !== "" && !mons.some(function(m) {
                        return m.name === ctrl.recordMonitor;
                    })) {
                        ctrl.recordMonitor = "";
                    }
                    if (ctrl.shotMonitor !== "" && !mons.some(function(m) {
                        return m.name === ctrl.shotMonitor;
                    })) {
                        ctrl.shotMonitor = "";
                    }
                }
                if (ctrl.shotWindowAddress !== "" && !list.some(function(w) {
                    return w.address === ctrl.shotWindowAddress;
                })) {
                    ctrl.shotWindowAddress = "";
                }
                if (ctrl.recordWindowAddress !== "" && !list.some(function(w) {
                    return w.address === ctrl.recordWindowAddress;
                })) {
                    ctrl.recordWindowAddress = "";
                }
            }
        }
    }

    function normalizeRecordDir(dir) {
        return Scripts.normalizeRecordDir(dir, homeDir);
    }

    function setRecordOutputDir(dir) {
        const normalized = normalizeRecordDir(dir);
        if (!normalized) return;
        recordOutputDir = normalized;
        saveConfig();
    }

    function pickRecordOutputDir() {
        Quickshell.execDetached(["sh", "-c", Scripts.pickRecordDirScript(), "_", lastDirFile]);
    }

    function openLastRecord() {
        if (lastRecordPath !== "") Quickshell.execDetached(["xdg-open", lastRecordPath]);
    }

    function openLastRecordFolder() {
        const target = Scripts.parentDir(lastRecordPath, recordOutputDir);
        if (target !== "") Quickshell.execDetached(["xdg-open", target]);
    }

    function copyLastRecordPath() {
        if (lastRecordPath !== "") Quickshell.execDetached(["wl-copy", lastRecordPath]);
    }

    function recordStamp() {
        return Scripts.recordStamp();
    }

    function commitLastRecordPath(raw) {
        const p = (raw || "").toString().trim();
        if (!p || p === lastRecordPath) return;
        lastRecordPath = p;
        saveConfig();
    }

    function handleRecordStartStatus(raw) {
        if (!recordStarting) return;
        const parsed = Scripts.parseRecordStartStatus(raw);
        if (parsed.kind === "ignore" || parsed.line === lastStartStatus) return;
        lastStartStatus = parsed.line;
        recordStarting = false;
        if (parsed.kind !== "ok") {
            isRecording = false;
            recordStatusError = parsed.kind === "cancelled"
                ? "Recording cancelled" : (parsed.message || "Invalid recorder status");
            return;
        }
        activeRecordFormat = parsed.format;
        activeRecordOutput = parsed.output;
        activeRecordTempMp4 = parsed.temp;
        recordStatusError = "";
        recordElapsedSeconds = 0;
        isRecording = true;
    }

    function startRecording() {
        if (isRecording || recordStarting || recordStopProc.running) return;
        closeRequested();
        const p = Scripts.prepareRecordStart(recordMode, recordMonitor, recordWindowAddress,
            recordDelay, recordAudio, recordFps, recordFormat, recordOutputDir, homeDir);
        activeRecordFormat = p.fmt;
        activeRecordOutput = p.finalOut;
        activeRecordTempMp4 = p.tempMp4;
        recordStatusError = "";
        lastStartStatus = "";
        recordStarting = true;
        recordElapsedSeconds = 0;
        recordStartProc.command = [
            "sh", "-c", Scripts.recordStartScript(), "_",
            p.mode, p.monitor, p.winAddr, String(p.delay), p.audio, String(p.fps), p.fmt,
            p.outDir, p.finalOut, p.tempMp4, recordPidFile, recordStartStatusFile
        ];
        recordStartProc.running = true;
    }

    function stopRecording() {
        if (!isRecording) return;
        const fmt = activeRecordFormat || recordFormat;
        const out = activeRecordOutput;
        const tmp = activeRecordTempMp4;
        recordStarting = false;
        isRecording = false;
        recordElapsedSeconds = 0;
        recordStopProc.command = ["sh", "-c", Scripts.recordStopScript(), "_", recordPidFile, fmt, out, tmp, lastRecordFile];
        recordStopProc.running = true;
    }

    function toggleRecording() {
        if (isRecording) stopRecording();
        else startRecording();
    }

    function pickColor() {
        closeRequested();
        Quickshell.execDetached(["sh", "-c", Scripts.pickColorScript(), "_", lastColorFile]);
    }

    function commitColor(raw) {
        const hex = Scripts.normalizeColorHex(raw);
        if (!hex) return;
        colorHistory = Scripts.colorHistoryWith(hex, colorHistory);
        saveConfig();
        Quickshell.execDetached(["notify-send", "-t", "1500", "Color Picked", hex]);
    }

    function copyColor(hex) {
        Quickshell.execDetached(["wl-copy", hex]);
        Quickshell.execDetached(["notify-send", "-t", "1500", "Color Copied", hex]);
    }

    function applyScanText(raw) {
        const p = Scripts.previewScanText(raw);
        lastScanFullText = p.full;
        lastScanText = p.preview;
    }

    function runScan() {
        closeRequested();
        Quickshell.execDetached(["sh", "-c", Scripts.scanScript(), "_", lastScanFile]);
    }

    function copyScanText() {
        const text = lastScanFullText || lastScanText;
        if (!text) return;
        Quickshell.execDetached(["wl-copy", text]);
        Quickshell.execDetached(["notify-send", "-t", "1500", "QR Scan", "Copied to clipboard"]);
    }

    function refreshUpdates() {
        if (checkingUpdates || updatesProc.running) return;
        checkingUpdates = true;
        updatesProc.running = true;
    }

    function runPacmanUpdate() {
        closeRequested();
        Quickshell.execDetached(Scripts.pacmanUpdateCommand());
    }

    function runAurUpdate() {
        if (!aurHelper) return;
        closeRequested();
        Quickshell.execDetached(Scripts.aurUpdateCommand(aurHelper));
    }

    function saveMemo(text) {
        memoText = text;
        memoWriteTimer.restart();
    }

    function copyMemo() {
        if (!memoText) return;
        Quickshell.execDetached(["wl-copy", memoText]);
        Quickshell.execDetached(["notify-send", "-t", "1500", "Memo", "Copied to clipboard"]);
    }

    function notifyTimeEvent(title, body) {
        const kind = Scripts.notifyKind(timeNotifyStyle);
        Quickshell.execDetached([
            "notify-send", "-u", kind.urgency, "-t", kind.timeout, title, body
        ]);
        if (timeNotifySound) {
            playTimeSound(timeNotifySoundPath);
        }
    }

    function playTimeSound(path) {
        var p = ("" + (path || "")).trim();
        if (!p) return;
        Quickshell.execDetached([
            "sh", "-c", Scripts.playSoundScript(), "_", p
        ]);
    }

    function playTimeSoundTest() {
        if (!timeNotifySound) return;
        playTimeSound(timeNotifySoundPath);
    }

    function testTimeNotification() {
        notifyTimeEvent("Control Center", "Test notification (" + timeNotifyStyle + ")");
    }

    function syncStates() {
        if (!stateProc.running) stateProc.running = true;
        if (!scanLoadProc.running) scanLoadProc.running = true;
        refreshUpdates();
    }

    function saveConfig() {
        savePayload = Scripts.serializeConfig(enabledIds, colorHistory, timeNotifySound,
            timeNotifyStyle, timeNotifySoundPath, recordMode, recordMonitor,
            recordWindowAddress, recordDelay, recordOutputDir, lastRecordPath);
        if (saveProc.running) {
            savePending = true;
            return;
        }
        saveProc.command = ["sh", "-c", Scripts.saveConfigScript(), "_", stateFile, savePayload];
        saveProc.running = true;
    }

    function loadConfig() { if (!loadProc.running) loadProc.running = true; }

    Component.onCompleted: {
        loadConfig();
        captureInitProc.running = true;
        memoLoadProc.running = true;
        refreshShotWindows();
    }

    property var memoLoadProc: Process {
        command: ["sh", "-c", "[ -f \"$1\" ] && cat \"$1\"", "_", ctrl.memoFile]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                var raw = (data || "").toString();
                if (raw.length > 0) ctrl.memoText = raw;
            }
        }
    }

    property bool memoWritePending: false
    property string memoWritePayload: ""

    property var memoWriteTimer: Timer {
        interval: 400
        repeat: false
        onTriggered: {
            ctrl.memoWritePayload = ctrl.memoText;
            if (ctrl.memoWriteProc.running) {
                ctrl.memoWritePending = true;
                return;
            }
            ctrl.memoWriteProc.command = [
                "sh", "-c", Scripts.memoWriteScript(),
                "_", ctrl.memoFile, ctrl.memoWritePayload
            ];
            ctrl.memoWriteProc.running = true;
        }
    }

    property var memoWriteProc: Process {
        onExited: {
            if (ctrl.memoWritePending) {
                ctrl.memoWritePending = false;
                ctrl.memoWriteProc.command = [
                    "sh", "-c", Scripts.memoWriteScript(),
                    "_", ctrl.memoFile, ctrl.memoWritePayload
                ];
                ctrl.memoWriteProc.running = true;
            }
        }
    }

    property var delayTimer: Timer {
        interval: 260
        repeat: false
        onTriggered: {
            if (ctrl.pendingDelayedCmd) {
                Quickshell.execDetached(ctrl.pendingDelayedCmd);
                ctrl.pendingDelayedCmd = null;
            }
        }
    }

    property var stateProc: Process {
        command: ["sh", "-c", Scripts.stateScript()]
        stdout: StdioCollector {
            onDataChanged: {
                const st = Scripts.parseState((data || "").toString());
                if (st) {
                    ctrl.isRecording = st.isRecording;
                    if (st.isRecording) ctrl.recordStarting = false;
                    if (st.nightLightOff) {
                        ctrl.isNightLight = false;
                        ctrl.nightTemp = 0;
                    }
                    ctrl.isCaffeine = st.isCaffeine;
                    ctrl.powerProfile = st.powerProfile;
                    ctrl.powerProfileAvailable = st.powerProfileAvailable;
                    ctrl.hasBacklight = st.hasBacklight;
                    ctrl.powerBackend = st.powerBackend;
                    ctrl.powerProfileCanSwitch = st.powerProfileCanSwitch;
                }
            }
        }
    }

    property var updatesProc: Process {
        command: ["sh", "-c", Scripts.updatesScript()]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                const parsed = Scripts.parseUpdates((data || "").toString());
                if (parsed) {
                    if (!isNaN(parsed.pac)) ctrl.pacmanUpdateCount = parsed.pac;
                    if (!isNaN(parsed.aur)) ctrl.aurUpdateCount = parsed.aur;
                    ctrl.aurHelper = parsed.helper;
                    if (!isNaN(parsed.pac) && !isNaN(parsed.aur)) {
                        ctrl.updateCount = parsed.pac + parsed.aur;
                    }
                }
                ctrl.checkingUpdates = false;
            }
        }
        onExited: {
            ctrl.checkingUpdates = false;
        }
    }

    property var loadProc: Process {
        command: ["cat", ctrl.stateFile]
        stdout: StdioCollector {
            onDataChanged: {
                const cfg = Scripts.parseConfig((data || "").toString(), ctrl.homeDir);
                if (!cfg) return;
                if (cfg.error !== undefined) {
                    console.warn("ControlCenterService config parse error:", cfg.error);
                    return;
                }
                if (cfg.enabledIds !== undefined) ctrl.enabledIds = cfg.enabledIds;
                if (cfg.colorHistory !== undefined) ctrl.colorHistory = cfg.colorHistory;
                if (cfg.timeNotifySound !== undefined) ctrl.timeNotifySound = cfg.timeNotifySound;
                if (cfg.timeNotifyStyle !== undefined) ctrl.timeNotifyStyle = cfg.timeNotifyStyle;
                if (cfg.timeNotifySoundPath !== undefined) ctrl.timeNotifySoundPath = cfg.timeNotifySoundPath;
                if (cfg.recordMode !== undefined) ctrl.recordMode = cfg.recordMode;
                if (cfg.recordMonitor !== undefined) ctrl.recordMonitor = cfg.recordMonitor;
                if (cfg.recordWindowAddress !== undefined) ctrl.recordWindowAddress = cfg.recordWindowAddress;
                if (cfg.recordDelay !== undefined) ctrl.recordDelay = cfg.recordDelay;
                if (cfg.recordOutputDir !== undefined) ctrl.recordOutputDir = cfg.recordOutputDir;
                if (cfg.lastRecordPath !== undefined) ctrl.lastRecordPath = cfg.lastRecordPath;
            }
        }
    }

    property var recordTimer: Timer {
        interval: 1000
        repeat: true
        running: ctrl.isRecording
        onTriggered: ctrl.recordElapsedSeconds += 1
    }

    property var recordStartProc: Process {
        onExited: {
            if (ctrl.recordStarting) ctrl.recordStartReadTimer.restart();
        }
    }

    property var recordStartFileView: FileView {
        path: ctrl.captureFilesReady ? ctrl.recordStartStatusFile : ""
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: ctrl.recordStartReadTimer.restart()
    }

    property var recordStartReadTimer: Timer {
        interval: 60
        repeat: false
        onTriggered: {
            if (!ctrl.recordStarting) return;
            if (!ctrl.recordStatusReadProc.running) ctrl.recordStatusReadProc.running = true;
            else ctrl.recordStartReadTimer.restart();
        }
    }

    property var recordStatusReadProc: Process {
        command: ["cat", ctrl.recordStartStatusFile]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: ctrl.handleRecordStartStatus((data || "").toString())
        }
    }

    property var recordStopProc: Process {
        onExited: {
            if (!ctrl.lastRecordReadProc.running) ctrl.lastRecordReadTimer.restart();
        }
    }

    property var recordAliveTimer: Timer {
        interval: 2000
        repeat: true
        running: ctrl.isRecording
        onTriggered: {
            if (!ctrl.recordAliveProc.running) ctrl.recordAliveProc.running = true;
        }
    }

    property var recordAliveProc: Process {
        command: ["sh", "-c", Scripts.recordAliveScript(), "_", ctrl.recordPidFile]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                const st = (data || "").toString().trim();
                if (st === "dead" && ctrl.isRecording) {
                    ctrl.isRecording = false;
                    ctrl.recordElapsedSeconds = 0;
                    ctrl.recordStatusError = "Recorder exited unexpectedly";
                }
            }
        }
    }

    property var lastRecordFileView: FileView {
        path: ctrl.captureFilesReady ? ctrl.lastRecordFile : ""
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: ctrl.lastRecordReadTimer.restart()
    }

    property var lastRecordReadTimer: Timer {
        interval: 80
        repeat: false
        onTriggered: {
            if (!ctrl.lastRecordReadProc.running) ctrl.lastRecordReadProc.running = true;
            else ctrl.lastRecordReadTimer.restart();
        }
    }

    property var lastRecordReadProc: Process {
        command: ["cat", ctrl.lastRecordFile]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: ctrl.commitLastRecordPath((data || "").toString())
        }
    }

    property var lastDirFileView: FileView {
        path: ctrl.captureFilesReady ? ctrl.lastDirFile : ""
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: ctrl.lastDirReadTimer.restart()
    }

    property var lastDirReadTimer: Timer {
        interval: 80
        repeat: false
        onTriggered: {
            if (!ctrl.lastDirReadProc.running) ctrl.lastDirReadProc.running = true;
            else ctrl.lastDirReadTimer.restart();
        }
    }

    property var lastDirReadProc: Process {
        command: ["cat", ctrl.lastDirFile]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                const raw = (data || "").toString().trim();
                if (raw) ctrl.setRecordOutputDir(raw);
            }
        }
    }

    // Handoff files under /tmp/qs-capture are created on startup so FileView
    // watchers attach without errors and scripts can write results atomically.
    property bool captureFilesReady: false

    property var captureInitProc: Process {
        command: ["sh", "-c", Scripts.captureInitScript(), "_", ctrl.lastScanFile, ctrl.lastColorFile, ctrl.recordPidFile, ctrl.recordStartStatusFile, ctrl.lastRecordFile, ctrl.lastDirFile]
        onExited: ctrl.captureFilesReady = true
    }

    property var colorFileView: FileView {
        path: ctrl.captureFilesReady ? ctrl.lastColorFile : ""
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: ctrl.colorReadTimer.restart()
    }

    property var colorReadTimer: Timer {
        interval: 60
        repeat: false
        onTriggered: {
            if (!ctrl.colorReadProc.running) ctrl.colorReadProc.running = true;
        }
    }

    property var colorReadProc: Process {
        command: ["cat", ctrl.lastColorFile]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                var raw = (data || "").toString().replace(/\x1b\[[0-9;]*m/g, "").trim();
                if (raw) ctrl.commitColor(raw);
            }
        }
    }

    property var scanFileView: FileView {
        path: ctrl.captureFilesReady ? ctrl.lastScanFile : ""
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: ctrl.scanReadTimer.restart()
    }

    property var scanReadTimer: Timer {
        interval: 60
        repeat: false
        onTriggered: {
            if (!ctrl.scanReadProc.running) ctrl.scanReadProc.running = true;
        }
    }

    property var scanReadProc: Process {
        command: ["cat", ctrl.lastScanFile]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                var raw = (data || "").toString();
                if (raw.trim()) ctrl.applyScanText(raw);
            }
        }
    }

    property var scanLoadProc: Process {
        command: ["sh", "-c", "[ -f \"$1\" ] && cat \"$1\"", "_", ctrl.lastScanFile]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                var raw = (data || "").toString();
                if (raw.trim()) ctrl.applyScanText(raw);
            }
        }
    }

    property bool savePending: false
    property string savePayload: ""
    property var saveProc: Process {
        onExited: {
            if (ctrl.savePending) {
                ctrl.savePending = false;
                ctrl.saveProc.command = ["sh", "-c", Scripts.saveConfigScript(), "_", ctrl.stateFile, ctrl.savePayload];
                ctrl.saveProc.running = true;
            }
        }
    }
}
