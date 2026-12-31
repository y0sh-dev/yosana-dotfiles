pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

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
    readonly property var catalog: [
        { id: "screenshot_region", title: "Region Shot",   icon: "󰩭", category: "CAPTURE", isToggle: false },
        { id: "screenshot_full",   title: "Full Shot",     icon: "󰹑", category: "CAPTURE", isToggle: false },
        { id: "screen_record",     title: "Screen Record", icon: "󰑋", category: "CAPTURE", isToggle: true  },
        { id: "color_picker",      title: "Color Picker",  icon: "󰈊", category: "CAPTURE", isToggle: false },
        { id: "night_light",       title: "Night Light",   icon: "󰖔", category: "FOCUS",   isToggle: true  },
        { id: "dnd",               title: "Do Not Disturb",icon: "󰂛", category: "FOCUS",   isToggle: true  },
        { id: "caffeine",          title: "Caffeine",      icon: "󰅶", category: "FOCUS",   isToggle: true  },
        { id: "power_profile",     title: "Power Mode",    icon: "󱐋", category: "SYSTEM",  isToggle: false },
        { id: "wallpaper",         title: "Wallpaper",     icon: "󰸉", category: "SYSTEM",  isToggle: false },
        { id: "updates",           title: "Sys Updates",   icon: "󰏔", category: "SYSTEM",  isToggle: false },
        { id: "clipboard",         title: "Clipboard",     icon: "󰅌", category: "SYSTEM",  isToggle: false },
        { id: "hypr_reload",       title: "Reload Hypr",   icon: "󰑓", category: "SYSTEM",  isToggle: false }
    ]

    // Enabled module IDs persisted by user checkboxes
    property var enabledIds: [
        "screenshot_region",
        "screenshot_full",
        "screen_record",
        "color_picker",
        "night_light",
        "dnd",
        "caffeine",
        "power_profile",
        "wallpaper",
        "updates"
    ]

    property var pendingDelayedCmd: null

    function isItemEnabled(id) {
        return enabledIds.indexOf(id) !== -1;
    }

    function toggleItemVisibility(id) {
        var next = enabledIds.slice();
        var idx = next.indexOf(id);
        if (idx !== -1) {
            // Keep at least 1 item visible so the panel never becomes completely empty
            if (next.length <= 1) return;
            next.splice(idx, 1);
        } else {
            next.push(id);
        }
        enabledIds = next;
        saveConfig();
    }

    function isActive(id) {
        switch (id) {
        case "screen_record": return isRecording;
        case "night_light":   return isNightLight;
        case "dnd":           return isDnd;
        case "caffeine":      return isCaffeine;
        default:              return false;
        }
    }

    function subtitleFor(id) {
        switch (id) {
        case "screenshot_region": return "Select -> Satty";
        case "screenshot_full":   return "Screen -> Satty";
        case "screen_record":     return isRecording ? "Recording..." : "wf-recorder";
        case "color_picker":      return "Hex -> Clipboard";
        case "night_light":       return isNightLight ? "4500K Active" : "Off";
        case "dnd":               return isDnd ? "Muted" : "Active";
        case "caffeine":          return isCaffeine ? "Idle Inhibited" : "Normal Idle";
        case "power_profile":     return powerProfile;
        case "wallpaper":         return "Selector & Wal";
        case "updates":
            if (checkingUpdates) return "Checking...";
            return updateCount >= 0 ? (updateCount + " pending") : "Check / Upgrade";
        case "clipboard":         return "y4p-rofi";
        case "hypr_reload":       return "hyprctl reload";
        default:                  return "";
        }
    }

    function runDelayedAfterClose(cmdArray) {
        pendingDelayedCmd = cmdArray;
        closeRequested();
        delayTimer.restart();
    }

    function trigger(id) {
        switch (id) {
        case "screenshot_region":
            runDelayedAfterClose(["zsh", "-c", "GSK_RENDERER=nglimages grim -g \"$(slurp)\" - | satty --filename -"]);
            break;
        case "screenshot_full":
            runDelayedAfterClose(["zsh", "-c", "GSK_RENDERER=nglimages grim - | satty --filename -"]);
            break;
        case "screen_record":
            if (isRecording) stopRecording();
            else startRecording();
            break;
        case "color_picker":
            runDelayedAfterClose(["hyprpicker", "-a"]);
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
            var nextProf = "balanced";
            if (powerProfile === "power-saver") nextProf = "balanced";
            else if (powerProfile === "balanced") nextProf = "performance";
            else nextProf = "power-saver";
            setPowerProfile(nextProf);
            break;
        case "wallpaper":
            runDelayedAfterClose(["skwd-wall-v2"]);
            break;
        case "updates":
            runDelayedAfterClose(["kitty", "-e", "sh", "-c", "yay -Syu; echo 'Press Enter to close...'; read -r _"]);
            break;
        case "clipboard":
            runDelayedAfterClose(["y4p-rofi"]);
            break;
        case "hypr_reload":
            Quickshell.execDetached(["hyprctl", "reload"]);
            break;
        }
    }

    // L2-3 Display: Night Light temperature and software gamma / backlight brightness
    // Race-free hyprsunset control via IPC (single gamma-control client; avoid pkill respawn races).
    function applyHyprsunset(temp, gamma) {
        const t = Math.max(0, Number(temp) || 0);
        const g = Math.max(1, Math.min(100, Math.round(Number(gamma) || 100)));
        let cmd = "if ! pgrep -x hyprsunset >/dev/null 2>&1; then "
            + "setsid -f hyprsunset >/dev/null 2>&1; "
            + "for i in $(seq 1 20); do hyprctl hyprsunset gamma 100 >/dev/null 2>&1 && break; sleep 0.05; done; "
            + "fi; ";
        cmd += t > 0
            ? "hyprctl hyprsunset temperature " + t + "; "
            : "hyprctl hyprsunset identity; ";
        cmd += "hyprctl hyprsunset gamma " + g;
        Quickshell.execDetached(["sh", "-c", cmd]);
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
        const valid = ["normal", "quiet", "game"];
        if (valid.indexOf(preset) === -1) return;
        compositorPreset = preset;
        if (preset === "normal") {
            gapsEnabled = true;
            roundingEnabled = true;
            blurEnabled = true;
            Quickshell.execDetached(["sh", "-c", "hyprctl reload"]);
        } else if (preset === "quiet") {
            blurEnabled = false;
            Quickshell.execDetached(["sh", "-c", "hyprctl --batch \"keyword animations:enabled 0; keyword decoration:blur:enabled 0\""]);
        } else {
            gapsEnabled = false;
            roundingEnabled = false;
            blurEnabled = false;
            Quickshell.execDetached(["sh", "-c", "hyprctl --batch \"keyword animations:enabled 0; keyword decoration:blur:enabled 0; keyword decoration:rounding 0; keyword general:gaps_in 0; keyword general:gaps_out 0; keyword decoration:active_opacity 1; keyword decoration:inactive_opacity 1\""]);
        }
    }

    function toggleGaps() {
        gapsEnabled = !gapsEnabled;
        const gapIn = gapsEnabled ? "6" : "0";
        const gapOut = gapsEnabled ? "12" : "0";
        Quickshell.execDetached(["sh", "-c", "hyprctl --batch \"keyword general:gaps_in " + gapIn + "; keyword general:gaps_out " + gapOut + "\""]);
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
        const valid = ["normal", "focus", "present"];
        if (valid.indexOf(macro) === -1) return;
        activeMacro = macro;
        if (macro === "normal") {
            NotificationService.setDnd(false);
            Quickshell.execDetached(["sh", "-c", "pgrep -x hypridle >/dev/null 2>&1 || exec hypridle"]);
            isCaffeine = false;
            setNightTemp(0);
        } else if (macro === "focus") {
            NotificationService.setDnd(true);
            Quickshell.execDetached(["pkill", "-x", "hypridle"]);
            isCaffeine = true;
            setNightTemp(4000);
        } else {
            NotificationService.setDnd(true);
            Quickshell.execDetached(["pkill", "-x", "hypridle"]);
            isCaffeine = true;
            setNightTemp(0);
            setDisplayBrightness(100);
        }
    }

    function formatDuration(sec) {
        const total = Math.max(0, Math.floor(Number(sec) || 0));
        const mins = Math.floor(total / 60);
        const secs = total % 60;
        return (mins < 10 ? "0" : "") + mins + ":" + (secs < 10 ? "0" : "") + secs;
    }

    function runScreenshot() {
        const script = [
            "sleep 0.5",
            "mode=\"$1\"; delay=\"$2\"; output=\"$3\"; win_addr=\"$4\"",
            "mkdir -p \"$HOME/Pictures/Screenshots\" || exit 1",
            "geo=\"\"",
            "case \"$mode\" in",
            "  region)",
            "    pkill -x slurp >/dev/null 2>&1 || true",
            "    geo=$(slurp 2>/dev/null) || exit 0",
            "    [ -z \"$geo\" ] && exit 0",
            "    ;;",
            "  window)",
            "    if [ -n \"$win_addr\" ]; then",
            "      geo=$(hyprctl clients -j 2>/dev/null | jq -r --arg addr \"$win_addr\" '.[] | select(.address == $addr) | select(.at != null and .size != null) | \"\\(.at[0]),\\(.at[1]) \\(.size[0])x\\(.size[1])\"' 2>/dev/null | head -n1) || exit 0",
            "    fi",
            "    if [ -z \"$geo\" ] || [ \"$geo\" = \"null\" ]; then",
            "      geo=$(hyprctl activewindow -j 2>/dev/null | jq -r 'select(.at != null and .size != null) | \"\\(.at[0]),\\(.at[1]) \\(.size[0])x\\(.size[1])\"' 2>/dev/null) || exit 0",
            "      [ -z \"$geo\" ] || [ \"$geo\" = \"null\" ] && exit 0",
            "    fi",
            "    ;;",
            "esac",
            "if [ \"$delay\" -gt 0 ] 2>/dev/null; then sleep \"$delay\"; fi",
            "capture() {",
            "  if [ -n \"$geo\" ]; then grim -g \"$geo\" -; else grim -; fi",
            "}",
            "case \"$output\" in",
            "  copy)",
            "    capture | wl-copy || exit 1",
            "    notify-send -t 1500 \"Screenshot\" \"Copied to clipboard\"",
            "    ;;",
            "  edit)",
            "    capture | GSK_RENDERER=nglimages satty --filename -",
            "    ;;",
            "  *)",
            "    out=\"$HOME/Pictures/Screenshots/screenshot-$(date +%Y-%m-%d_%H-%M-%S).png\"",
            "    if [ -n \"$geo\" ]; then grim -g \"$geo\" \"$out\" || exit 1; else grim \"$out\" || exit 1; fi",
            "    notify-send -t 1500 \"Screenshot\" \"Saved to $out\"",
            "    ;;",
            "esac"
        ].join("\n");
        closeRequested();
        const winAddr = /^0x[0-9a-fA-F]+$/.test(shotWindowAddress) ? shotWindowAddress : "";
        Quickshell.execDetached(["sh", "-c", script, "_", shotMode, String(shotDelay), shotOutput, winAddr]);
    }

    function refreshShotWindows() {
        if (!windowListProc.running) windowListProc.running = true;
    }

    function setShotWindowAddress(address) {
        shotWindowAddress = (address && /^0x[0-9a-fA-F]+$/.test(address)) ? address : "";
    }

    property var windowListProc: Process {
        command: ["python3", "-c", [
            "import json, subprocess",
            "def q(args):",
            "    try:",
            "        return json.loads(subprocess.check_output(['hyprctl'] + args, stderr=subprocess.DEVNULL, text=True))",
            "    except Exception:",
            "        return []",
            "clients = q(['clients', '-j'])",
            "monitors = q(['monitors', '-j'])",
            "visible = []",
            "for m in monitors:",
            "    if not isinstance(m, dict):",
            "        continue",
            "    ws = (m.get('activeWorkspace') or {}).get('name', '')",
            "    sws = (m.get('specialWorkspace') or {}).get('name', '') or ''",
            "    target = sws if sws else ws",
            "    for c in clients:",
            "        if not isinstance(c, dict):",
            "            continue",
            "        if c.get('monitor') != m.get('id'):",
            "            continue",
            "        if (c.get('workspace') or {}).get('name', '') != target:",
            "            continue",
            "        visible.append(c)",
            "monList = []",
            "for m in monitors:",
            "    if not isinstance(m, dict):",
            "        continue",
            "    name = m.get('name') or ''",
            "    if not name:",
            "        continue",
            "    w = m.get('width') or 0",
            "    h = m.get('height') or 0",
            "    label = name + (' (' + str(w) + 'x' + str(h) + ')' if w and h else '')",
            "    monList.append({'name': name, 'label': label})",
            "print(json.dumps({'windows': visible, 'monitors': monList}))"
        ].join("\n")]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                var list = [];
                var mons = [];
                try {
                    const parsed = JSON.parse((data || "").toString());
                    const rawWindows = (parsed && !Array.isArray(parsed) && Array.isArray(parsed.windows))
                        ? parsed.windows : (Array.isArray(parsed) ? parsed : []);
                    if (parsed && !Array.isArray(parsed) && Array.isArray(parsed.monitors)) {
                        mons = parsed.monitors.filter(function(m) {
                            return m && typeof m.name === "string" && m.name !== "";
                        }).map(function(m) {
                            return {
                                name: m.name,
                                label: (typeof m.label === "string" && m.label !== "") ? m.label : m.name
                            };
                        });
                    }
                    list = rawWindows.filter(function(c) {
                        return c && c.mapped === true && c.hidden !== true
                            && Array.isArray(c.at) && Array.isArray(c.size)
                            && c.size[0] > 0 && c.size[1] > 0;
                    }).sort(function(a, b) {
                        var fa = (typeof a.focusHistoryID === "number") ? a.focusHistoryID : 9999;
                        var fb = (typeof b.focusHistoryID === "number") ? b.focusHistoryID : 9999;
                        return fa - fb;
                    }).map(function(c) {
                        var cls = c.class || "";
                        var title = c.title || "";
                        return {
                            address: c.address || "",
                            appClass: cls,
                            title: title,
                            workspace: (c.workspace && c.workspace.name) ? c.workspace.name : "",
                            label: (cls ? cls + " — " : "") + (title || cls || "Window")
                        };
                    });
                } catch (e) {
                    list = [];
                    mons = [];
                }
                ctrl.shotWindows = list;
                if (mons.length > 0) {
                    ctrl.recordMonitors = mons;
                    if (ctrl.recordMonitor !== "" && !mons.some(function(m) {
                        return m.name === ctrl.recordMonitor;
                    })) {
                        ctrl.recordMonitor = "";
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
        const raw = ("" + (dir || "")).trim();
        if (!raw) return "";
        if (raw.indexOf("~/") === 0) return homeDir + raw.slice(1);
        if (raw.charAt(0) === "/") return raw;
        return "";
    }

    function setRecordOutputDir(dir) {
        const normalized = normalizeRecordDir(dir);
        if (!normalized) return;
        recordOutputDir = normalized;
        saveConfig();
    }

    function pickRecordOutputDir() {
        const script = [
            "mkdir -p /tmp/qs-record",
            "chosen=$(zenity --file-selection --directory --title=\"Select Recording Folder\" --filename=\"/\" 2>/dev/null) || exit 0",
            "[ -n \"$chosen\" ] || exit 0",
            "printf '%s\\n' \"$chosen\" > \"$1\""
        ].join("\n");
        Quickshell.execDetached(["sh", "-c", script, "_", lastDirFile]);
    }

    function openLastRecord() {
        if (lastRecordPath !== "") Quickshell.execDetached(["xdg-open", lastRecordPath]);
    }

    function openLastRecordFolder() {
        let target = lastRecordPath;
        if (target !== "") {
            const idx = target.lastIndexOf("/");
            target = idx > 0 ? target.slice(0, idx) : (idx === 0 ? "/" : "");
        }
        if (target === "") target = recordOutputDir;
        if (target !== "") Quickshell.execDetached(["xdg-open", target]);
    }

    function copyLastRecordPath() {
        if (lastRecordPath !== "") Quickshell.execDetached(["wl-copy", lastRecordPath]);
    }

    function recordStamp() {
        function pad2(n) { return (n < 10 ? "0" : "") + n; }
        const d = new Date();
        return d.getFullYear() + "-" + pad2(d.getMonth() + 1) + "-" + pad2(d.getDate())
            + "_" + pad2(d.getHours()) + "-" + pad2(d.getMinutes()) + "-" + pad2(d.getSeconds());
    }

    function commitLastRecordPath(raw) {
        const p = (raw || "").toString().trim();
        if (!p || p === lastRecordPath) return;
        lastRecordPath = p;
        saveConfig();
    }

    function handleRecordStartStatus(raw) {
        if (!recordStarting) return;
        const line = (raw || "").toString().trim().split(/\r?\n/)[0] || "";
        if (!line || line === lastStartStatus) return;
        if (line !== "CANCELLED" && line.indexOf("OK:") !== 0 && line.indexOf("ERROR:") !== 0) return;
        lastStartStatus = line;
        recordStarting = false;
        if (line === "CANCELLED") {
            isRecording = false;
            recordStatusError = "Recording cancelled";
            return;
        }
        if (line.indexOf("ERROR:") === 0) {
            isRecording = false;
            recordStatusError = line.slice(6).trim() || "Recording failed";
            return;
        }
        const body = line.slice(3);
        const fmtIdx = body.lastIndexOf(":");
        const tmpIdx = fmtIdx > 0 ? body.lastIndexOf(":", fmtIdx - 1) : -1;
        const pidIdx = tmpIdx > 0 ? body.indexOf(":") : -1;
        if (fmtIdx < 1 || tmpIdx < 1 || pidIdx < 1) {
            isRecording = false;
            recordStatusError = "Invalid recorder status";
            return;
        }
        const pid = body.slice(0, pidIdx);
        const out = body.slice(pidIdx + 1, tmpIdx);
        const tmp = body.slice(tmpIdx + 1, fmtIdx);
        const fmt = body.slice(fmtIdx + 1);
        if (!/^\d+$/.test(pid)) {
            isRecording = false;
            recordStatusError = "Invalid recorder process";
            return;
        }
        activeRecordFormat = fmt;
        activeRecordOutput = out;
        activeRecordTempMp4 = tmp;
        recordStatusError = "";
        recordElapsedSeconds = 0;
        isRecording = true;
    }

    function startRecording() {
        if (isRecording || recordStarting || recordStopProc.running) return;
        closeRequested();
        const mode = (recordMode === "region" || recordMode === "monitor" || recordMode === "window") ? recordMode : "monitor";
        const mon = ("" + (recordMonitor || "")).trim();
        const winAddr = /^0x[0-9a-fA-F]+$/.test(recordWindowAddress) ? recordWindowAddress : "";
        const delay = (recordDelay === 3 || recordDelay === 5) ? recordDelay : 0;
        const audio = recordAudio || "off";
        const fps = Math.max(1, Math.min(240, Math.round(Number(recordFps) || 30)));
        let fmt = ("" + (recordFormat || "mp4")).trim();
        if (!/^[a-z0-9]+$/.test(fmt)) fmt = "mp4";
        const outDir = normalizeRecordDir(recordOutputDir) || (homeDir + "/Videos/Recordings");
        const finalOut = outDir + "/recording-" + recordStamp() + "." + fmt;
        const tempMp4 = fmt === "gif" ? "/tmp/qs-record/capture.mp4" : "";
        activeRecordFormat = fmt;
        activeRecordOutput = finalOut;
        activeRecordTempMp4 = tempMp4;
        recordStatusError = "";
        lastStartStatus = "";
        recordStarting = true;
        recordElapsedSeconds = 0;
        const script = [
            ": > \"$12\"",
            "sleep 0.5",
            "mode=\"$1\"; monitor=\"$2\"; win_addr=\"$3\"; delay=\"$4\"; audio=\"$5\"; fps=\"$6\"; fmt=\"$7\"",
            "out_dir=\"$8\"; final_out=\"$9\"; temp_mp4=\"${10}\"; pid_file=\"${11}\"; status_file=\"$12\"",
            "mkdir -p /tmp/qs-record || exit 1",
            "mkdir -p \"$out_dir\" || { printf 'ERROR:Cannot create output folder\\n' > \"$status_file\"; notify-send -t 2000 \"Recording\" \"Cannot create output folder\"; exit 1; }",
            "geo=\"\"; mon=\"\"",
            "case \"$mode\" in",
            "  region)",
            "    geo=$(slurp 2>/dev/null)",
            "    if [ -z \"$geo\" ]; then printf 'CANCELLED\\n' > \"$status_file\"; exit 0; fi",
            "    ;;",
            "  monitor)",
            "    mon=\"$monitor\"",
            "    if [ -z \"$mon\" ]; then",
            "      mon=$(hyprctl monitors -j 2>/dev/null | jq -r 'map(select(.focused == true))[0].name // .[0].name // empty' 2>/dev/null)",
            "    fi",
            "    ;;",
            "  window)",
            "    if [ -n \"$win_addr\" ]; then",
            "      geo=$(hyprctl clients -j 2>/dev/null | jq -r --arg addr \"$win_addr\" '.[] | select(.address == $addr) | select(.at != null and .size != null) | \"\\(.at[0]),\\(.at[1]) \\(.size[0])x\\(.size[1])\"' 2>/dev/null | head -n1)",
            "    fi",
            "    if [ -z \"$geo\" ] || [ \"$geo\" = \"null\" ]; then",
            "      geo=$(hyprctl activewindow -j 2>/dev/null | jq -r 'select(.at != null and .size != null) | \"\\(.at[0]),\\(.at[1]) \\(.size[0])x\\(.size[1])\"' 2>/dev/null)",
            "    fi",
            "    if [ -z \"$geo\" ] || [ \"$geo\" = \"null\" ]; then printf 'ERROR:No window geometry\\n' > \"$status_file\"; notify-send -t 2000 \"Recording\" \"No window geometry\"; exit 1; fi",
            "    ;;",
            "esac",
            "audio_dev=\"\"",
            "if [ \"$audio\" = \"system\" ]; then",
            "  sink=$(pactl get-default-sink 2>/dev/null)",
            "  [ -n \"$sink\" ] && audio_dev=\"$sink.monitor\"",
            "elif [ \"$audio\" = \"mic\" ]; then",
            "  audio_dev=$(pactl get-default-source 2>/dev/null)",
            "fi",
            "if [ \"$delay\" -gt 0 ] 2>/dev/null; then",
            "  notify-send -t 1500 \"Recording\" \"Recording in ${delay}s...\"",
            "  sleep \"$delay\"",
            "fi",
            "rm -f \"$pid_file\"",
            "set -- wf-recorder -r \"$fps\"",
            "if [ -n \"$audio_dev\" ]; then set -- \"$@\" \"--audio=$audio_dev\"; fi",
            "if [ -n \"$geo\" ]; then set -- \"$@\" -g \"$geo\"; elif [ -n \"$mon\" ]; then set -- \"$@\" -o \"$mon\"; fi",
            "if [ \"$fmt\" = \"gif\" ]; then out=\"$temp_mp4\"; else out=\"$final_out\"; fi",
            "set -- \"$@\" -f \"$out\"",
            "nohup \"$@\" >/dev/null 2>&1 &",
            "rec_pid=$!",
            "printf '%s\\n' \"$rec_pid\" > \"$pid_file\"",
            "sleep 0.35",
            "if kill -0 \"$rec_pid\" 2>/dev/null; then",
            "  printf 'OK:%s:%s:%s:%s\\n' \"$rec_pid\" \"$final_out\" \"$temp_mp4\" \"$fmt\" > \"$status_file\"",
            "else",
            "  rm -f \"$pid_file\"",
            "  printf 'ERROR:wf-recorder failed to start\\n' > \"$status_file\"",
            "  notify-send -t 2000 \"Recording\" \"wf-recorder failed to start\"",
            "fi"
        ].join("\n");
        recordStartProc.command = [
            "sh", "-c", script, "_",
            mode, mon, winAddr, String(delay), audio, String(fps), fmt,
            outDir, finalOut, tempMp4, recordPidFile, recordStartStatusFile
        ];
        recordStartProc.running = true;
    }

    function stopRecording() {
        if (!isRecording) return;
        const fmt = activeRecordFormat || recordFormat;
        const out = activeRecordOutput;
        const tmp = activeRecordTempMp4;
        isRecording = false;
        recordElapsedSeconds = 0;
        const script = [
            "pid_file=\"$1\"; fmt=\"$2\"; out=\"$3\"; tmp=\"$4\"; last_file=\"$5\"",
            "pid=\"\"",
            "if [ -f \"$pid_file\" ]; then pid=$(tr -d '[:space:]' < \"$pid_file\" 2>/dev/null); fi",
            "if [ -n \"$pid\" ] && kill -0 \"$pid\" 2>/dev/null; then",
            "  kill -INT \"$pid\" 2>/dev/null || true",
            "  i=0",
            "  while kill -0 \"$pid\" 2>/dev/null && [ \"$i\" -lt 50 ]; do",
            "    sleep 0.2",
            "    i=$((i+1))",
            "  done",
            "fi",
            "if [ -n \"$pid\" ] && kill -0 \"$pid\" 2>/dev/null; then",
            "  notify-send -t 2500 \"Recording\" \"Recorder did not stop\"",
            "  exit 1",
            "fi",
            "rm -f \"$pid_file\"",
            "if [ \"$fmt\" = \"gif\" ]; then",
            "  if [ ! -f \"$tmp\" ]; then",
            "    notify-send -t 2500 \"Recording\" \"Recording file missing\"",
            "    exit 1",
            "  fi",
            "  mkdir -p \"$(dirname \"$out\")\" || { notify-send -t 2500 \"Recording\" \"Cannot create output folder\"; exit 1; }",
            "  palette=\"/tmp/qs-record/palette.png\"",
            "  if ffmpeg -y -i \"$tmp\" -vf \"fps=15,scale=960:-1:flags=lanczos,palettegen\" \"$palette\" >/dev/null 2>&1 \\",
            "     && ffmpeg -y -i \"$tmp\" -i \"$palette\" -lavfi \"fps=15,scale=960:-1:flags=lanczos[x];[x][1:v]paletteuse\" \"$out\" >/dev/null 2>&1; then",
            "    rm -f \"$tmp\" \"$palette\"",
            "  else",
            "    rm -f \"$palette\"",
            "    notify-send -t 2500 \"Recording\" \"GIF conversion failed\"",
            "    exit 1",
            "  fi",
            "else",
            "  if [ ! -f \"$out\" ]; then",
            "    notify-send -t 2500 \"Recording\" \"Recording file missing\"",
            "    exit 1",
            "  fi",
            "fi",
            "mkdir -p \"$(dirname \"$last_file\")\"",
            "printf '%s\\n' \"$out\" > \"$last_file\"",
            "notify-send -t 2000 \"Recording\" \"Saved $(basename \"$out\")\""
        ].join("\n");
        recordStopProc.command = ["sh", "-c", script, "_", recordPidFile, fmt, out, tmp, lastRecordFile];
        recordStopProc.running = true;
    }

    function toggleRecording() {
        if (isRecording) stopRecording();
        else startRecording();
    }

    function pickColor() {
        const script = [
            "pkill -x hyprpicker >/dev/null 2>&1 || true",
            "mkdir -p /tmp/qs-capture",
            "sleep 0.35",
            "hex=$(hyprpicker -a -b -f hex -l 2>/dev/null | head -n 1 | tr -d '[:space:]')",
            "[ -z \"$hex\" ] && exit 0",
            "printf '%s\\n' \"$hex\" > \"$1\""
        ].join("\n");
        closeRequested();
        Quickshell.execDetached(["sh", "-c", script, "_", lastColorFile]);
    }

    function commitColor(raw) {
        let hex = (raw || "").toString().replace(/\x1b\[[0-9;]*m/g, "").trim().split(/\s+/)[0] || "";
        if (!hex) return;
        if (hex.charAt(0) !== "#") hex = "#" + hex;
        if (!/^#[0-9a-fA-F]{6}$/.test(hex)) return;
        hex = hex.toLowerCase();
        const next = [hex];
        for (let i = 0; i < colorHistory.length && next.length < 5; i++) {
            const existing = ("" + colorHistory[i]).toLowerCase();
            if (existing !== hex) next.push(existing);
        }
        colorHistory = next;
        saveConfig();
        Quickshell.execDetached(["notify-send", "-t", "1500", "Color Picked", hex]);
    }

    function copyColor(hex) {
        Quickshell.execDetached(["wl-copy", hex]);
        Quickshell.execDetached(["notify-send", "-t", "1500", "Color Copied", hex]);
    }

    function applyScanText(raw) {
        const text = (raw || "").toString().trim();
        if (!text || text === "Nothing recognized") {
            lastScanText = "";
            lastScanFullText = "";
            return;
        }
        lastScanFullText = text;
        let preview = text.replace(/\s+/g, " ").trim();
        if (preview.length > 240) preview = preview.slice(0, 239) + "…";
        lastScanText = preview;
    }

    function runScan() {
        const script = [
            "pkill -x slurp >/dev/null 2>&1 || true",
            "mkdir -p /tmp/qs-capture",
            "sleep 0.35",
            "command -v zbarimg >/dev/null 2>&1 || { notify-send -t 1500 \"QR Scan\" \"zbarimg is not installed\"; exit 0; }",
            "command -v grim >/dev/null 2>&1 || { notify-send -t 1500 \"QR Scan\" \"grim is not installed\"; exit 0; }",
            "notify-send -t 1500 \"QR Scan\" \"Select a QR code\"",
            "geo=$(slurp) || exit 0",
            "[ -z \"$geo\" ] && exit 0",
            "out=$(grim -g \"$geo\" - 2>/dev/null | zbarimg -q --raw - 2>/dev/null)",
            "rc=$?",
            "trimmed=$(printf '%s' \"$out\" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')",
            "if [ \"$rc\" -eq 4 ] || [ -z \"$trimmed\" ]; then notify-send -t 1800 \"QR Scan\" \"Nothing recognized\"; exit 0; fi",
            "printf '%s\\n' \"$out\" > \"$1\"",
            "printf '%s' \"$out\" | wl-copy",
            "preview=$(printf '%s' \"$trimmed\" | tr -s '[:space:]' ' ')",
            "if [ \"${#preview}\" -gt 80 ]; then preview=\"$(printf '%s' \"$preview\" | cut -c1-79)…\"; fi",
            "notify-send -t 1800 \"QR Scan\" \"$preview\"",
            "exit 0"
        ].join("\n");
        closeRequested();
        Quickshell.execDetached(["sh", "-c", script, "_", lastScanFile]);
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
        Quickshell.execDetached([
            "kitty", "-e", "sh", "-c",
            "sudo pacman -Syu; echo \"Press Enter to close...\"; read -r _"
        ]);
    }

    function runAurUpdate() {
        if (!aurHelper) return;
        closeRequested();
        Quickshell.execDetached([
            "kitty", "-e", "sh", "-c",
            "\"$1\" -Sua; echo \"Press Enter to close...\"; read -r _",
            "_", aurHelper
        ]);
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
        var urgency = "normal";
        var timeout = "3000";
        if (timeNotifyStyle === "urgent") {
            urgency = "critical";
            timeout = "5000";
        } else if (timeNotifyStyle === "persistent") {
            urgency = "critical";
            timeout = "0";
        }
        Quickshell.execDetached([
            "notify-send", "-u", urgency, "-t", timeout, title, body
        ]);
        if (timeNotifySound) {
            playTimeSound(timeNotifySoundPath);
        }
    }

    function playTimeSound(path) {
        var p = ("" + (path || "")).trim();
        if (!p) return;
        Quickshell.execDetached([
            "sh", "-c",
            "p=\"$1\"; [ -f \"$p\" ] || exit 0; if command -v pw-play >/dev/null 2>&1; then pw-play \"$p\" >/dev/null 2>&1; elif command -v paplay >/dev/null 2>&1; then paplay \"$p\" >/dev/null 2>&1; fi",
            "_", p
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
        var json = JSON.stringify({
            enabledIds: enabledIds,
            colorHistory: colorHistory,
            timeNotifySound: timeNotifySound,
            timeNotifyStyle: timeNotifyStyle,
            timeNotifySoundPath: timeNotifySoundPath,
            recordMode: recordMode,
            recordMonitor: recordMonitor,
            recordWindowAddress: recordWindowAddress,
            recordDelay: recordDelay,
            recordOutputDir: recordOutputDir,
            lastRecordPath: lastRecordPath
        });
        savePayload = json;
        if (saveProc.running) {
            savePending = true;
            return;
        }
        saveProc.command = ["sh", "-c", "mkdir -p \"$(dirname \"$1\")\" && tmp=\"$1.tmp.$$\" && printf '%s\n' \"$2\" > \"$tmp\" && mv -f \"$tmp\" \"$1\"", "_", stateFile, savePayload];
        saveProc.running = true;
    }

    function loadConfig() {
        if (!loadProc.running) loadProc.running = true;
    }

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
                "sh", "-c",
                "mkdir -p \"$(dirname \"$1\")\" && tmp=\"$1.tmp.$$\" && printf \"%s\" \"$2\" > \"$tmp\" && mv -f \"$tmp\" \"$1\"",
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
                    "sh", "-c",
                    "mkdir -p \"$(dirname \"$1\")\" && tmp=\"$1.tmp.$$\" && printf \"%s\" \"$2\" > \"$tmp\" && mv -f \"$tmp\" \"$1\"",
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
        command: ["sh", "-c", [
            "rec=0; p=$(tr -d '[:space:]' < /tmp/qs-record/wf-recorder.pid 2>/dev/null); [ -n \"$p\" ] && kill -0 \"$p\" 2>/dev/null && rec=1;",
            "sun=0; pgrep -x hyprsunset >/dev/null 2>&1 && sun=1;",
            "idl=1; pgrep -x hypridle >/dev/null 2>&1 || idl=0;",
            "prof=balanced; pwr=0; backend=none; cansw=0;",
            "if powerprofilesctl get >/dev/null 2>&1; then backend=ppd; prof=$(powerprofilesctl get); pwr=1; cansw=1;",
            "elif command -v cpupower >/dev/null 2>&1; then backend=cpupower; pwr=1;",
            "gov=$(cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor 2>/dev/null);",
            "epp=$(cat /sys/devices/system/cpu/cpu0/cpufreq/energy_performance_preference 2>/dev/null);",
            "if [ \"$gov\" = performance ] || [ \"$epp\" = performance ]; then prof=performance;",
            "elif [ \"$epp\" = power ]; then prof=power-saver;",
            "else prof=balanced; fi;",
            "sudo -n cpupower frequency-info >/dev/null 2>&1 && cansw=1;",
            "fi;",
            "bl=0; brightnessctl -c backlight -m >/dev/null 2>&1 && bl=1;",
            "printf '%s|%s|%s|%s|%s|%s|%s|%s\\n' \"$rec\" \"$sun\" \"$idl\" \"$prof\" \"$pwr\" \"$bl\" \"$backend\" \"$cansw\""
        ].join(" ")]
        stdout: StdioCollector {
            onDataChanged: {
                var parts = (data || "").toString().trim().split("|");
                if (parts.length >= 8) {
                    ctrl.isRecording = parts[0] === "1";
                    if (parts[1] === "0") {
                        ctrl.isNightLight = false;
                        ctrl.nightTemp = 0;
                    }
                    ctrl.isCaffeine = parts[2] === "0";
                    ctrl.powerProfile = parts[3].trim() || "balanced";
                    ctrl.powerProfileAvailable = parts[6].trim() !== "none";
                    ctrl.hasBacklight = parts[5] === "1";
                    ctrl.powerBackend = parts[6].trim() || "none";
                    ctrl.powerProfileCanSwitch = parts[7].trim() === "1";
                }
            }
        }
    }

    property var updatesProc: Process {
        command: ["sh", "-c", [
            "pac=$(checkupdates 2>/dev/null | wc -l);",
            "helper=\"\";",
            "if command -v paru >/dev/null 2>&1; then helper=paru;",
            "elif command -v yay >/dev/null 2>&1; then helper=yay; fi;",
            "aur=0;",
            "if [ -n \"$helper\" ]; then aur=$(\"$helper\" -Qua 2>/dev/null | wc -l); fi;",
            "printf '%s|%s|%s\\n' \"$pac\" \"$aur\" \"$helper\""
        ].join(" ")]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                var parts = (data || "").toString().trim().split("|");
                if (parts.length >= 3) {
                    var pac = parseInt(parts[0], 10);
                    var aur = parseInt(parts[1], 10);
                    if (!isNaN(pac)) ctrl.pacmanUpdateCount = pac;
                    if (!isNaN(aur)) ctrl.aurUpdateCount = aur;
                    ctrl.aurHelper = parts[2].trim();
                    if (!isNaN(pac) && !isNaN(aur)) {
                        ctrl.updateCount = pac + aur;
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
                var raw = (data || "").toString().trim();
                if (!raw) return;
                try {
                    var parsed = JSON.parse(raw);
                    if (parsed && Array.isArray(parsed.enabledIds) && parsed.enabledIds.length > 0) {
                        ctrl.enabledIds = parsed.enabledIds;
                    }
                    if (parsed && Array.isArray(parsed.colorHistory)) {
                        const hist = [];
                        for (let i = 0; i < parsed.colorHistory.length && hist.length < 5; i++) {
                            const h = ("" + parsed.colorHistory[i]).trim().toLowerCase();
                            if (/^#[0-9a-f]{6}$/.test(h) && hist.indexOf(h) === -1) hist.push(h);
                        }
                        ctrl.colorHistory = hist;
                    }
                    if (parsed && typeof parsed.timeNotifySound === "boolean") {
                        ctrl.timeNotifySound = parsed.timeNotifySound;
                    }
                    if (parsed && (parsed.timeNotifyStyle === "normal"
                            || parsed.timeNotifyStyle === "urgent"
                            || parsed.timeNotifyStyle === "persistent")) {
                        ctrl.timeNotifyStyle = parsed.timeNotifyStyle;
                    }
                    if (parsed && typeof parsed.timeNotifySoundPath === "string") {
                        ctrl.timeNotifySoundPath = parsed.timeNotifySoundPath.trim();
                    }
                    if (parsed && typeof parsed.recordMode === "string") {
                        const rm = parsed.recordMode.trim();
                        ctrl.recordMode = (rm === "region" || rm === "monitor" || rm === "window") ? rm : "monitor";
                    }
                    if (parsed && typeof parsed.recordMonitor === "string") {
                        ctrl.recordMonitor = parsed.recordMonitor.trim();
                    }
                    if (parsed && typeof parsed.recordWindowAddress === "string") {
                        const wa = parsed.recordWindowAddress.trim();
                        ctrl.recordWindowAddress = /^0x[0-9a-fA-F]+$/.test(wa) ? wa : "";
                    }
                    if (parsed && parsed.recordDelay !== undefined) {
                        const rd = parseInt(parsed.recordDelay, 10);
                        ctrl.recordDelay = (rd === 0 || rd === 3 || rd === 5) ? rd : 0;
                    }
                    if (parsed && typeof parsed.recordOutputDir === "string") {
                        const dir = ctrl.normalizeRecordDir(parsed.recordOutputDir);
                        if (dir) ctrl.recordOutputDir = dir;
                    }
                    if (parsed && typeof parsed.lastRecordPath === "string") {
                        ctrl.lastRecordPath = parsed.lastRecordPath.trim();
                    }
                } catch (e) {
                    console.warn("ControlCenterService config parse error:", e);
                }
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
        command: ["sh", "-c", "pid=$(tr -d '[:space:]' < \"$1\" 2>/dev/null); if [ -n \"$pid\" ] && kill -0 \"$pid\" 2>/dev/null; then printf alive; else rm -f \"$1\"; printf dead; fi", "_", ctrl.recordPidFile]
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
        command: ["sh", "-c", "mkdir -p /tmp/qs-capture /tmp/qs-record; for f in \"$1\" \"$2\" \"$3\" \"$4\" \"$5\" \"$6\"; do [ -f \"$f\" ] || : > \"$f\"; done", "_", ctrl.lastScanFile, ctrl.lastColorFile, ctrl.recordPidFile, ctrl.recordStartStatusFile, ctrl.lastRecordFile, ctrl.lastDirFile]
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
                ctrl.saveProc.command = ["sh", "-c", "mkdir -p \"$(dirname \"$1\")\" && tmp=\"$1.tmp.$$\" && printf '%s\n' \"$2\" > \"$tmp\" && mv -f \"$tmp\" \"$1\"", "_", ctrl.stateFile, ctrl.savePayload];
                ctrl.saveProc.running = true;
            }
        }
    }
}
