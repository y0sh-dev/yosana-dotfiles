.pragma library

// Pure shell-script builders and stateless helpers for ControlCenterService.qml.

function screenshotScript() {
    return [
        "sleep 0.5",
        "mode=\"$1\"; delay=\"$2\"; output=\"$3\"; win_addr=\"$4\"; monitor=\"$5\"",
        "mkdir -p \"$HOME/Pictures/Screenshots\" || exit 1",
        "geo=\"\"; mon=\"\"",
        "case \"$mode\" in",
        "  region)",
        "    pkill -x slurp >/dev/null 2>&1 || true",
        "    geo=$(slurp 2>/dev/null) || exit 0",
        "    [ -z \"$geo\" ] && exit 0",
        "    ;;",
        "  monitor)",
        "    mon=\"$monitor\"",
        "    if [ -z \"$mon\" ]; then",
        "      mon=$(hyprctl monitors -j 2>/dev/null | jq -r 'map(select(.focused == true))[0].name // .[0].name // empty' 2>/dev/null)",
        "    fi",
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
        "  if [ -n \"$geo\" ]; then grim -g \"$geo\" -; elif [ -n \"$mon\" ]; then grim -o \"$mon\" -; else grim -; fi",
        "}",
        "case \"$output\" in",
        "  copy)",
        "    capture | wl-copy || exit 1",
        "    notify-send -t 1500 \"Screenshot\" \"Copied to clipboard\"",
        "    ;;",
        "  edit)",
        "    capture | GSK_RENDERER=ngl satty --filename -",
        "    ;;",
        "  *)",
        "    out=\"$HOME/Pictures/Screenshots/screenshot-$(date +%Y-%m-%d_%H-%M-%S).png\"",
        "    if [ -n \"$geo\" ]; then grim -g \"$geo\" \"$out\" || exit 1; elif [ -n \"$mon\" ]; then grim -o \"$mon\" \"$out\" || exit 1; else grim \"$out\" || exit 1; fi",
        "    notify-send -t 1500 \"Screenshot\" \"Saved to $out\"",
        "    ;;",
        "esac"
    ].join("\n");
}

function windowListPythonScript() {
    return [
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
    ].join("\n");
}

function pickRecordDirScript() {
    return [
        "mkdir -p /tmp/qs-record",
        "chosen=$(zenity --file-selection --directory --title=\"Select Recording Folder\" --filename=\"/\" 2>/dev/null) || exit 0",
        "[ -n \"$chosen\" ] || exit 0",
        "printf '%s\\n' \"$chosen\" > \"$1\""
    ].join("\n");
}

function recordStartScript() {
    return [
        ": > \"${12}\"",
        "sleep 0.5",
        "mode=\"$1\"; monitor=\"$2\"; win_addr=\"$3\"; delay=\"$4\"; audio=\"$5\"; fps=\"$6\"; fmt=\"$7\"",
        "out_dir=\"$8\"; final_out=\"$9\"; temp_mp4=\"${10}\"; pid_file=\"${11}\"; status_file=\"${12}\"",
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
}

function recordStopScript() {
    return [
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
}

function recordAliveScript() {
    return "pid=$(tr -d '[:space:]' < \"$1\" 2>/dev/null); if [ -n \"$pid\" ] && kill -0 \"$pid\" 2>/dev/null; then printf alive; else rm -f \"$1\"; printf dead; fi";
}

function pickColorScript() {
    return [
        "pkill -x hyprpicker >/dev/null 2>&1 || true",
        "mkdir -p /tmp/qs-capture",
        "sleep 0.35",
        "hex=$(hyprpicker -a -b -f hex -l 2>/dev/null | head -n 1 | tr -d '[:space:]')",
        "[ -z \"$hex\" ] && exit 0",
        "printf '%s\\n' \"$hex\" > \"$1\""
    ].join("\n");
}

function scanScript() {
    return [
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
}

function stateScript() {
    return [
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
    ].join(" ");
}

function updatesScript() {
    return [
        "pac=$(checkupdates 2>/dev/null | wc -l);",
        "helper=\"\";",
        "if command -v paru >/dev/null 2>&1; then helper=paru;",
        "elif command -v yay >/dev/null 2>&1; then helper=yay; fi;",
        "aur=0;",
        "if [ -n \"$helper\" ]; then aur=$(\"$helper\" -Qua 2>/dev/null | wc -l); fi;",
        "printf '%s|%s|%s\\n' \"$pac\" \"$aur\" \"$helper\""
    ].join(" ");
}

function captureInitScript() {
    return "mkdir -p /tmp/qs-capture /tmp/qs-record; for f in \"$1\" \"$2\" \"$3\" \"$4\" \"$5\" \"$6\"; do [ -f \"$f\" ] || : > \"$f\"; done";
}

function playSoundScript() {
    return "p=\"$1\"; [ -f \"$p\" ] || exit 0; if command -v pw-play >/dev/null 2>&1; then pw-play \"$p\" >/dev/null 2>&1; elif command -v paplay >/dev/null 2>&1; then paplay \"$p\" >/dev/null 2>&1; fi";
}

function saveConfigScript() {
    return "mkdir -p \"$(dirname \"$1\")\" && tmp=\"$1.tmp.$$\" && printf '%s\n' \"$2\" > \"$tmp\" && mv -f \"$tmp\" \"$1\"";
}

function memoWriteScript() {
    return "mkdir -p \"$(dirname \"$1\")\" && tmp=\"$1.tmp.$$\" && printf \"%s\" \"$2\" > \"$tmp\" && mv -f \"$tmp\" \"$1\"";
}

function hyprsunsetCommand(temp, gamma) {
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
    return cmd;
}

function compositorPresetState(preset) {
    if (preset === "normal") {
        return {
            gaps: true,
            rounding: true,
            blur: true,
            command: "hyprctl reload"
        };
    }
    if (preset === "quiet") {
        return {
            gaps: null,
            rounding: null,
            blur: false,
            command: "hyprctl --batch \"keyword animations:enabled 0; keyword decoration:blur:enabled 0\""
        };
    }
    if (preset === "game") {
        return {
            gaps: false,
            rounding: false,
            blur: false,
            command: "hyprctl --batch \"keyword animations:enabled 0; keyword decoration:blur:enabled 0; keyword decoration:rounding 0; keyword general:gaps_in 0; keyword general:gaps_out 0; keyword decoration:active_opacity 1; keyword decoration:inactive_opacity 1\""
        };
    }
    return null;
}

function macroPreset(macro) {
    if (macro === "normal") {
        return { dnd: false, killHypridle: false, ensureHypridle: true, caffeine: false, nightTemp: 0, brightness: null };
    }
    if (macro === "focus") {
        return { dnd: true, killHypridle: true, ensureHypridle: false, caffeine: true, nightTemp: 4000, brightness: null };
    }
    if (macro === "present") {
        return { dnd: true, killHypridle: true, ensureHypridle: false, caffeine: true, nightTemp: 0, brightness: 100 };
    }
    return null;
}

function nextPowerProfile(current) {
    if (current === "power-saver") return "balanced";
    if (current === "balanced") return "performance";
    return "power-saver";
}

function gapsCommand(enabled) {
    const gapIn = enabled ? "6" : "0";
    const gapOut = enabled ? "12" : "0";
    return "hyprctl --batch \"keyword general:gaps_in " + gapIn + "; keyword general:gaps_out " + gapOut + "\"";
}

// Pure state/format helpers

function pad2(n) {
    return (n < 10 ? "0" : "") + n;
}

function recordStamp() {
    const d = new Date();
    return d.getFullYear() + "-" + pad2(d.getMonth() + 1) + "-" + pad2(d.getDate())
        + "_" + pad2(d.getHours()) + "-" + pad2(d.getMinutes()) + "-" + pad2(d.getSeconds());
}

function formatDuration(sec) {
    const total = Math.max(0, Math.floor(Number(sec) || 0));
    const mins = Math.floor(total / 60);
    const secs = total % 60;
    return (mins < 10 ? "0" : "") + mins + ":" + (secs < 10 ? "0" : "") + secs;
}

function normalizeRecordDir(dir, homeDir) {
    const raw = ("" + (dir || "")).trim();
    if (!raw) return "";
    if (raw.indexOf("~/") === 0) return homeDir + raw.slice(1);
    if (raw.charAt(0) === "/") return raw;
    return "";
}

function isValidWindowAddress(address) {
    return /^0x[0-9a-fA-F]+$/.test(address || "");
}

function normalizeWindowAddress(address) {
    return (address && /^0x[0-9a-fA-F]+$/.test(address)) ? address : "";
}

function sanitizeRecordMode(mode) {
    return (mode === "region" || mode === "monitor" || mode === "window") ? mode : "monitor";
}

function sanitizeRecordFormat(fmt) {
    let f = ("" + (fmt || "mp4")).trim();
    if (!/^[a-z0-9]+$/.test(f)) f = "mp4";
    return f;
}

function sanitizeRecordDelay(delay) {
    const d = parseInt(delay, 10);
    return (d === 0 || d === 3 || d === 5) ? d : 0;
}

function normalizeColorHex(raw) {
    let hex = (raw || "").toString().replace(/\x1b\[[0-9;]*m/g, "").trim().split(/\s+/)[0] || "";
    if (!hex) return "";
    if (hex.charAt(0) !== "#") hex = "#" + hex;
    if (!/^#[0-9a-fA-F]{6}$/.test(hex)) return "";
    return hex.toLowerCase();
}

function colorHistoryWith(hex, history) {
    const next = [hex];
    for (let i = 0; i < history.length && next.length < 5; i++) {
        const existing = ("" + history[i]).toLowerCase();
        if (existing !== hex) next.push(existing);
    }
    return next;
}

function sanitizeColorHistory(history) {
    const hist = [];
    for (let i = 0; i < history.length && hist.length < 5; i++) {
        const h = ("" + history[i]).trim().toLowerCase();
        if (/^#[0-9a-f]{6}$/.test(h) && hist.indexOf(h) === -1) hist.push(h);
    }
    return hist;
}

function previewScanText(raw) {
    const text = (raw || "").toString().trim();
    if (!text || text === "Nothing recognized") {
        return { full: "", preview: "" };
    }
    let preview = text.replace(/\s+/g, " ").trim();
    if (preview.length > 240) preview = preview.slice(0, 239) + "…";
    return { full: text, preview: preview };
}

function parseRecordStartStatus(raw) {
    const line = (raw || "").toString().trim().split(/\r?\n/)[0] || "";
    if (!line) return { kind: "ignore", line: line };
    if (line === "CANCELLED") return { kind: "cancelled", line: line };
    if (line.indexOf("ERROR:") === 0) {
        return { kind: "error", line: line, message: line.slice(6).trim() || "Recording failed" };
    }
    if (line.indexOf("OK:") !== 0) return { kind: "ignore", line: line };
    const body = line.slice(3);
    const fmtIdx = body.lastIndexOf(":");
    const tmpIdx = fmtIdx > 0 ? body.lastIndexOf(":", fmtIdx - 1) : -1;
    const pidIdx = tmpIdx > 0 ? body.indexOf(":") : -1;
    if (fmtIdx < 1 || tmpIdx < 1 || pidIdx < 1) {
        return { kind: "invalid", line: line, message: "Invalid recorder status" };
    }
    const pid = body.slice(0, pidIdx);
    const out = body.slice(pidIdx + 1, tmpIdx);
    const tmp = body.slice(tmpIdx + 1, fmtIdx);
    const fmt = body.slice(fmtIdx + 1);
    if (!/^\d+$/.test(pid)) {
        return { kind: "invalid", line: line, message: "Invalid recorder process" };
    }
    return { kind: "ok", line: line, pid: pid, output: out, temp: tmp, format: fmt };
}

function parseWindowList(raw) {
    var list = [];
    var mons = [];
    try {
        const parsed = JSON.parse((raw || "").toString());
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
    return { windows: list, monitors: mons };
}

function parseUpdates(raw) {
    const parts = (raw || "").toString().trim().split("|");
    if (parts.length < 3) return null;
    return {
        pac: parseInt(parts[0], 10),
        aur: parseInt(parts[1], 10),
        helper: parts[2].trim()
    };
}

function parseState(raw) {
    const parts = (raw || "").toString().trim().split("|");
    if (parts.length < 8) return null;
    return {
        isRecording: parts[0] === "1",
        nightLightOff: parts[1] === "0",
        isCaffeine: parts[2] === "0",
        powerProfile: parts[3].trim() || "balanced",
        powerBackend: parts[6].trim() || "none",
        powerProfileAvailable: parts[6].trim() !== "none",
        hasBacklight: parts[5] === "1",
        powerProfileCanSwitch: parts[7].trim() === "1"
    };
}

function parseConfig(raw, homeDir) {
    const s = (raw || "").toString().trim();
    if (!s) return null;
    var parsed;
    try {
        parsed = JSON.parse(s);
    } catch (e) {
        return { error: e };
    }
    if (!parsed) return {};
    var out = {};
    if (Array.isArray(parsed.enabledIds) && parsed.enabledIds.length > 0) {
        out.enabledIds = parsed.enabledIds;
    }
    if (Array.isArray(parsed.colorHistory)) {
        out.colorHistory = sanitizeColorHistory(parsed.colorHistory);
    }
    if (typeof parsed.timeNotifySound === "boolean") {
        out.timeNotifySound = parsed.timeNotifySound;
    }
    if (parsed.timeNotifyStyle === "normal"
            || parsed.timeNotifyStyle === "urgent"
            || parsed.timeNotifyStyle === "persistent") {
        out.timeNotifyStyle = parsed.timeNotifyStyle;
    }
    if (typeof parsed.timeNotifySoundPath === "string") {
        out.timeNotifySoundPath = parsed.timeNotifySoundPath.trim();
    }
    if (typeof parsed.recordMode === "string") {
        const rm = parsed.recordMode.trim();
        out.recordMode = (rm === "region" || rm === "monitor" || rm === "window") ? rm : "monitor";
    }
    if (typeof parsed.recordMonitor === "string") {
        out.recordMonitor = parsed.recordMonitor.trim();
    }
    if (typeof parsed.recordWindowAddress === "string") {
        const wa = parsed.recordWindowAddress.trim();
        out.recordWindowAddress = /^0x[0-9a-fA-F]+$/.test(wa) ? wa : "";
    }
    if (parsed.recordDelay !== undefined) {
        const rd = parseInt(parsed.recordDelay, 10);
        out.recordDelay = (rd === 0 || rd === 3 || rd === 5) ? rd : 0;
    }
    if (typeof parsed.recordOutputDir === "string") {
        const dir = normalizeRecordDir(parsed.recordOutputDir, homeDir);
        if (dir) out.recordOutputDir = dir;
    }
    if (typeof parsed.lastRecordPath === "string") {
        out.lastRecordPath = parsed.lastRecordPath.trim();
    }
    return out;
}

function serializeConfig(enabledIds, colorHistory, timeNotifySound, timeNotifyStyle,
                         timeNotifySoundPath, recordMode, recordMonitor, recordWindowAddress,
                         recordDelay, recordOutputDir, lastRecordPath) {
    return JSON.stringify({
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
}

function notifyKind(style) {
    if (style === "urgent") return { urgency: "critical", timeout: "5000" };
    if (style === "persistent") return { urgency: "critical", timeout: "0" };
    return { urgency: "normal", timeout: "3000" };
}

function subtitleFor(id, isRecording, isNightLight, isDnd, isCaffeine,
                     powerProfile, checkingUpdates, updateCount) {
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
    case "clipboard":         return "quickshell ipc call launcher clipboard";
    case "hypr_reload":       return "hyprctl reload";
    default:                  return "";
    }
}

function isActive(id, isRecording, isNightLight, isDnd, isCaffeine) {
    switch (id) {
    case "screen_record": return isRecording;
    case "night_light":   return isNightLight;
    case "dnd":           return isDnd;
    case "caffeine":      return isCaffeine;
    default:              return false;
    }
}

function catalog() {
    return [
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
    ];
}

function defaultEnabledIds() {
    return [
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
    ];
}

function toggleEnabledId(ids, id) {
    const next = ids.slice();
    const idx = next.indexOf(id);
    if (idx !== -1) {
        if (next.length <= 1) return null;
        next.splice(idx, 1);
    } else {
        next.push(id);
    }
    return next;
}

function delayedCommand(id) {
    switch (id) {
    case "screenshot_region":
        return ["zsh", "-c", "GSK_RENDERER=ngl grim -g \"$(slurp)\" - | satty --filename -"];
    case "screenshot_full":
        return ["zsh", "-c", "GSK_RENDERER=ngl grim - | satty --filename -"];
    case "color_picker":
        return ["hyprpicker", "-a"];
    case "wallpaper":
        return ["skwd-wall-v2"];
    case "updates":
        return ["kitty", "-e", "sh", "-c", "yay -Syu; echo 'Press Enter to close...'; read -r _"];
    case "clipboard":
        return ["quickshell", "ipc", "call", "launcher", "clipboard"];
    default:
        return null;
    }
}

function pacmanUpdateCommand() {
    return ["kitty", "-e", "sh", "-c", "sudo pacman -Syu; echo \"Press Enter to close...\"; read -r _"];
}

function aurUpdateCommand(helper) {
    return ["kitty", "-e", "sh", "-c", "\"$1\" -Sua; echo \"Press Enter to close...\"; read -r _", "_", helper];
}

function prepareRecordStart(mode, monitor, windowAddress, delay, audio, fps,
                            format, outputDir, homeDir) {
    const fmt = sanitizeRecordFormat(format);
    const outDir = normalizeRecordDir(outputDir, homeDir) || (homeDir + "/Videos/Recordings");
    return {
        mode: sanitizeRecordMode(mode),
        monitor: ("" + (monitor || "")).trim(),
        winAddr: normalizeWindowAddress(windowAddress),
        delay: (delay === 3 || delay === 5) ? delay : 0,
        audio: audio || "off",
        fps: Math.max(1, Math.min(240, Math.round(Number(fps) || 30))),
        fmt: fmt,
        outDir: outDir,
        finalOut: outDir + "/recording-" + recordStamp() + "." + fmt,
        tempMp4: fmt === "gif" ? "/tmp/qs-record/capture.mp4" : ""
    };
}

function parentDir(path, fallback) {
    let target = path;
    if (target !== "") {
        const idx = target.lastIndexOf("/");
        target = idx > 0 ? target.slice(0, idx) : (idx === 0 ? "/" : "");
    }
    if (target === "") target = fallback;
    return target;
}
