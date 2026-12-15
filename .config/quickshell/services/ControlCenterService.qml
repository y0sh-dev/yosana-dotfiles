pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: ctrl

    signal closeRequested()

    readonly property string homeDir: (Quickshell.env("HOME") || "/home/yukkkk1")
    readonly property string stateFile: homeDir + "/.local/state/quickshell/control_center.json"

    // Live states
    property bool isRecording: false
    property bool isNightLight: false
    property bool isDnd: false
    property bool isCaffeine: false
    property string powerProfile: "balanced"
    property int updateCount: -1 // -1 = unknown / checking
    property bool checkingUpdates: false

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
            if (isNightLight) {
                Quickshell.execDetached(["pkill", "-x", "hyprsunset"]);
                isNightLight = false;
            } else {
                Quickshell.execDetached(["hyprsunset", "-t", "4500"]);
                isNightLight = true;
            }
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
            Quickshell.execDetached(["powerprofilesctl", "set", nextProf]);
            powerProfile = nextProf;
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

    function syncStates() {
        if (!stateProc.running) stateProc.running = true;
        if (!checkingUpdates && !updatesProc.running) {
            checkingUpdates = true;
            updatesProc.running = true;
        }
    }

    function saveConfig() {
        var json = JSON.stringify({ enabledIds: enabledIds });
        saveProc.command = ["sh", "-c", "mkdir -p \"$(dirname \"$1\")\" && printf '%s\n' \"$2\" > \"$1\"", "_", stateFile, json];
        saveProc.running = true;
    }

    function loadConfig() {
        if (!loadProc.running) loadProc.running = true;
    }

    Component.onCompleted: {
        loadConfig();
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
            "prof=$(powerprofilesctl get 2>/dev/null || echo balanced);",
            "printf '%s|%s|%s|%s|%s\\n' \"$rec\" \"$sun\" \"$idl\" \"$dnd\" \"$prof\""
        ].join(" ")]
        stdout: StdioCollector {
            onDataChanged: {
                var parts = (data || "").toString().trim().split("|");
                if (parts.length >= 5) {
                    ctrl.isRecording = parts[0] === "1";
                    ctrl.isNightLight = parts[1] === "1";
                    ctrl.isCaffeine = parts[2] === "0";
                    ctrl.isDnd = parts[3].trim() === "true";
                    ctrl.powerProfile = parts[4].trim() || "balanced";
                }
            }
        }
    }

    property var updatesProc: Process {
        command: ["sh", "-c", "checkupdates 2>/dev/null | wc -l"]
        stdout: StdioCollector {
            onDataChanged: {
                var n = parseInt((data || "").toString().trim(), 10);
                if (!isNaN(n)) ctrl.updateCount = n;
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
                } catch (e) {
                    console.warn("ControlCenterService config parse error:", e);
                }
            }
        }
    }

    property var saveProc: Process {}
}
