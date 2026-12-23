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
    property bool isDnd: false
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

    // Capture studio states (C2-4 Record)
    property string recordMode: "region"
    property string recordAudio: "off"
    property int recordFps: 30
    property string recordFormat: "mp4"
    property int recordElapsedSeconds: 0

    // Capture studio states (C5 Color Picker)
    property var colorHistory: []

    // Capture studio states (C6-7 OCR / QR Scan)
    property string scanMode: "ocr"
    property string ocrLang: "jpn+eng"
    property string lastScanText: ""
    readonly property string lastScanFile: "/tmp/qs-capture/last_scan.txt"
    readonly property string lastColorFile: "/tmp/qs-capture/last_color.txt"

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
            if (isRecording) {
                Quickshell.execDetached(["pkill", "-INT", "-x", "wf-recorder"]);
                isRecording = false;
            } else {
                runDelayedAfterClose(["sh", "-c", "mkdir -p \"$HOME/Videos/Recordings\" && wf-recorder -f \"$HOME/Videos/Recordings/$(date +%Y-%m-%d_%H-%M-%S).mp4\""]);
                isRecording = true;
            }
            break;
        case "color_picker":
            runDelayedAfterClose(["hyprpicker", "-a"]);
            break;
        case "night_light":
            setNightTemp(isNightLight ? 0 : 4000);
            break;
        case "dnd":
            Quickshell.execDetached(["swaync-client", "-d"]);
            isDnd = !isDnd;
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
            runDelayedAfterClose(["sh", "-c", "\"$HOME/.config/hypr/scripts/wallpaper_selector_pv.sh\""]);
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
            Quickshell.execDetached(["swaync-client", "-df"]);
            isDnd = false;
            Quickshell.execDetached(["sh", "-c", "pgrep -x hypridle >/dev/null 2>&1 || exec hypridle"]);
            isCaffeine = false;
            setNightTemp(0);
        } else if (macro === "focus") {
            Quickshell.execDetached(["swaync-client", "-dn"]);
            isDnd = true;
            Quickshell.execDetached(["pkill", "-x", "hypridle"]);
            isCaffeine = true;
            setNightTemp(4000);
        } else {
            Quickshell.execDetached(["swaync-client", "-dn"]);
            isDnd = true;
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
            "sleep 0.25",
            "mode=\"$1\"; delay=\"$2\"; output=\"$3\"",
            "mkdir -p \"$HOME/Pictures/Screenshots\" || exit 1",
            "geo=\"\"",
            "case \"$mode\" in",
            "  region)",
            "    pkill -x slurp >/dev/null 2>&1 || true",
            "    geo=$(slurp 2>/dev/null) || exit 0",
            "    [ -z \"$geo\" ] && exit 0",
            "    ;;",
            "  window)",
            "    geo=$(hyprctl activewindow -j 2>/dev/null | jq -r 'select(.at != null and .size != null) | \"\\(.at[0]),\\(.at[1]) \\(.size[0])x\\(.size[1])\"' 2>/dev/null) || exit 0",
            "    [ -z \"$geo\" ] || [ \"$geo\" = \"null\" ] && exit 0",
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
        Quickshell.execDetached(["sh", "-c", script, "_", shotMode, String(shotDelay), shotOutput]);
    }

    function startRecording() {
        const script = [
            "sleep 0.25",
            "mode=\"$1\"; audio=\"$2\"; fps=\"$3\"; fmt=\"$4\"",
            "mkdir -p \"$HOME/Pictures/Screenshots\" || exit 1",
            "geo=\"\"",
            "if [ \"$mode\" = \"region\" ]; then",
            "  geo=$(slurp 2>/dev/null) || exit 0",
            "  [ -z \"$geo\" ] && exit 0",
            "fi",
            "audio_dev=\"\"",
            "if [ \"$audio\" = \"system\" ]; then",
            "  sink=$(pactl get-default-sink 2>/dev/null)",
            "  [ -n \"$sink\" ] && audio_dev=\"$sink.monitor\"",
            "elif [ \"$audio\" = \"mic\" ]; then",
            "  audio_dev=$(pactl get-default-source 2>/dev/null)",
            "fi",
            "stamp=$(date +%Y-%m-%d_%H-%M-%S)",
            "if [ \"$fmt\" = \"gif\" ]; then",
            "  mkdir -p /tmp/qs-record",
            "  out=\"/tmp/qs-record/capture.mp4\"",
            "else",
            "  out=\"$HOME/Pictures/Screenshots/recording-$stamp.$fmt\"",
            "fi",
            "if [ -n \"$geo\" ]; then",
            "  if [ -n \"$audio_dev\" ]; then",
            "    wf-recorder -r \"$fps\" --audio=\"$audio_dev\" -g \"$geo\" -f \"$out\"",
            "  else",
            "    wf-recorder -r \"$fps\" -g \"$geo\" -f \"$out\"",
            "  fi",
            "else",
            "  if [ -n \"$audio_dev\" ]; then",
            "    wf-recorder -r \"$fps\" --audio=\"$audio_dev\" -f \"$out\"",
            "  else",
            "    wf-recorder -r \"$fps\" -f \"$out\"",
            "  fi",
            "fi"
        ].join("\n");
        closeRequested();
        Quickshell.execDetached(["sh", "-c", script, "_", recordMode, recordAudio, String(recordFps), recordFormat]);
        recordElapsedSeconds = 0;
        isRecording = true;
    }

    function stopRecording() {
        const fmt = recordFormat;
        Quickshell.execDetached(["pkill", "-INT", "-x", "wf-recorder"]);
        isRecording = false;
        recordElapsedSeconds = 0;
        if (fmt === "gif") {
            const script = [
                "sleep 1",
                "mkdir -p \"$HOME/Pictures/Screenshots\"",
                "out=\"$HOME/Pictures/Screenshots/recording-$(date +%Y-%m-%d_%H-%M-%S).gif\"",
                "if [ -f /tmp/qs-record/capture.mp4 ]; then",
                "  ffmpeg -y -i /tmp/qs-record/capture.mp4 -vf \"fps=15,scale=960:-1:flags=lanczos,split[s0][s1];[s0]palettegen[p];[s1][p]paletteuse\" \"$out\" >/dev/null 2>&1 && notify-send -t 2000 \"Recording\" \"Saved to $out\"; rm -f /tmp/qs-record/capture.mp4",
                "fi"
            ].join("\n");
            Quickshell.execDetached(["sh", "-c", script]);
        }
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
        if (!text) return;
        let preview = text.replace(/\s+/g, " ").trim();
        if (preview.length > 80) preview = preview.slice(0, 79) + "…";
        lastScanText = preview;
    }

    function runScan() {
        const script = [
            "pkill -x slurp >/dev/null 2>&1 || true",
            "mkdir -p /tmp/qs-capture",
            "sleep 0.35",
            "mode=\"$1\"; lang=\"$2\"",
            "notify-send -t 1500 \"Scan\" \"Drag region to scan (Esc to cancel)\"",
            "geo=$(slurp) || exit 0",
            "[ -z \"$geo\" ] && exit 0",
            "if [ \"$mode\" = \"qr\" ]; then",
            "  command -v zbarimg >/dev/null 2>&1 || { notify-send -t 1500 \"Scan\" \"zbarimg is not installed\"; exit 0; }",
            "else",
            "  command -v tesseract >/dev/null 2>&1 || { notify-send -t 1500 \"Scan\" \"tesseract is not installed\"; exit 0; }",
            "fi",
            "command -v grim >/dev/null 2>&1 || { notify-send -t 1500 \"Scan\" \"grim is not installed\"; exit 0; }",
            "if [ \"$mode\" = \"qr\" ]; then",
            "  out=$(grim -g \"$geo\" - 2>/dev/null | zbarimg -q --raw - 2>/dev/null)",
            "  rc=$?",
            "else",
            "  if command -v magick >/dev/null 2>&1; then",
            "    in=/tmp/qs-capture/ocr_in.png; prep=/tmp/qs-capture/ocr_prep.png",
            "    if grim -g \"$geo\" \"$in\" 2>/dev/null; then",
            "      magick \"$in\" -colorspace Gray \"$in\" 2>/dev/null",
            "      mean=$(magick \"$in\" -format \"%[fx:mean]\" info: 2>/dev/null)",
            "      dark=$(awk -v m=\"$mean\" 'BEGIN { print (m+0 < 0.5) ? 1 : 0 }' 2>/dev/null)",
            "      [ \"$dark\" = \"1\" ] && magick \"$in\" -negate \"$in\" 2>/dev/null",
            "      magick \"$in\" -resize 250% -auto-level -sharpen 0x1 -bordercolor white -border 20 \"$prep\" 2>/dev/null",
            "      if [ -f \"$prep\" ]; then",
            "        out=$(tesseract \"$prep\" stdout --oem 1 --psm 6 -l \"$lang\" -c preserve_interword_spaces=1 2>/dev/null)",
            "      else",
            "        out=$(tesseract \"$in\" stdout --oem 1 --psm 6 -l \"$lang\" -c preserve_interword_spaces=1 2>/dev/null)",
            "      fi",
            "      rc=$?",
            "      rm -f \"$in\" \"$prep\"",
            "    else",
            "      out=\"\"; rc=1",
            "    fi",
            "  else",
            "    out=$(grim -g \"$geo\" - 2>/dev/null | tesseract stdin stdout --oem 1 --psm 6 -l \"$lang\" -c preserve_interword_spaces=1 2>/dev/null)",
            "    rc=$?",
            "  fi",
            "fi",
            "trimmed=$(printf '%s' \"$out\" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')",
            "if [ \"$mode\" = \"qr\" ]; then",
            "  if [ \"$rc\" -eq 4 ] || [ -z \"$trimmed\" ]; then notify-send -t 1800 \"Scan\" \"Nothing recognized\"; exit 0; fi",
            "else",
            "  if [ \"$rc\" -ne 0 ] || [ -z \"$trimmed\" ]; then notify-send -t 1800 \"Scan\" \"Nothing recognized\"; exit 0; fi",
            "fi",
            "printf '%s\\n' \"$out\" > \"$3\"",
            "printf '%s' \"$out\" | wl-copy",
            "preview=$(printf '%s' \"$trimmed\" | tr -s '[:space:]' ' ')",
            "if [ \"${#preview}\" -gt 80 ]; then preview=\"$(printf '%s' \"$preview\" | cut -c1-79)…\"; fi",
            "notify-send -t 1800 \"Scan\" \"$preview\"",
            "exit 0"
        ].join("\n");
        closeRequested();
        Quickshell.execDetached(["sh", "-c", script, "_", scanMode, ocrLang, lastScanFile]);
    }

    function copyScanText() {
        if (!lastScanText) return;
        Quickshell.execDetached(["wl-copy", lastScanText]);
        Quickshell.execDetached(["notify-send", "-t", "1500", "Scan", "Copied to clipboard"]);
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
            timeNotifySoundPath: timeNotifySoundPath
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
            "rec=0; pgrep -x wf-recorder >/dev/null 2>&1 && rec=1;",
            "sun=0; pgrep -x hyprsunset >/dev/null 2>&1 && sun=1;",
            "idl=1; pgrep -x hypridle >/dev/null 2>&1 || idl=0;",
            "dnd=$(swaync-client -D 2>/dev/null || echo false);",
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
            "printf '%s|%s|%s|%s|%s|%s|%s|%s|%s\\n' \"$rec\" \"$sun\" \"$idl\" \"$dnd\" \"$prof\" \"$pwr\" \"$bl\" \"$backend\" \"$cansw\""
        ].join(" ")]
        stdout: StdioCollector {
            onDataChanged: {
                var parts = (data || "").toString().trim().split("|");
                if (parts.length >= 9) {
                    ctrl.isRecording = parts[0] === "1";
                    if (parts[1] === "0") {
                        ctrl.isNightLight = false;
                        ctrl.nightTemp = 0;
                    }
                    ctrl.isCaffeine = parts[2] === "0";
                    ctrl.isDnd = parts[3].trim() === "true";
                    ctrl.powerProfile = parts[4].trim() || "balanced";
                    ctrl.powerProfileAvailable = parts[7].trim() !== "none";
                    ctrl.hasBacklight = parts[6] === "1";
                    ctrl.powerBackend = parts[7].trim() || "none";
                    ctrl.powerProfileCanSwitch = parts[8].trim() === "1";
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

    // Handoff files under /tmp/qs-capture are created on startup so FileView
    // watchers attach without errors and scripts can write results atomically.
    property bool captureFilesReady: false

    property var captureInitProc: Process {
        command: ["sh", "-c", "mkdir -p /tmp/qs-capture; for f in \"$1\" \"$2\"; do [ -f \"$f\" ] || : > \"$f\"; done", "_", ctrl.lastScanFile, ctrl.lastColorFile]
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
