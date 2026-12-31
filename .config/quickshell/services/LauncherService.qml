pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root

    readonly property var modeOrder: ["apps", "actions", "calc", "run", "clip"]

    // Built-in Caelestia-style '>' actions. Append new entries here.
    readonly property var actions: [
        {
            provider: "action",
            identifier: "calc",
            text: "Calculator",
            subtext: "Evaluate expressions  (>calc )",
            badge: "CMD",
            autocomplete: ">calc "
        },
        {
            provider: "action",
            identifier: "run",
            text: "Run Command",
            subtext: "Execute a command via runner  (>run )",
            badge: "CMD",
            autocomplete: ">run "
        },
        {
            provider: "action",
            identifier: "clip",
            text: "Clipboard History",
            subtext: "Browse and paste from y4p  (>clip )",
            badge: "CMD",
            autocomplete: ">clip "
        },
        {
            provider: "action",
            identifier: "icons",
            text: "Icons",
            subtext: root.showIcons
                ? "Currently ON — select to hide result icons"
                : "Currently OFF — select to show result icons",
            badge: root.showIcons ? "ON" : "OFF",
            autocomplete: ""
        },
        {
            provider: "action",
            identifier: "wallpaper",
            text: "Wallpaper",
            subtext: "Open skwd-wall-v2 picker  (>wall)",
            badge: "APP",
            autocomplete: ""
        },
        {
            provider: "action",
            identifier: "power",
            text: "Power Menu",
            subtext: "Open power menu  (>power )",
            badge: "CMD",
            autocomplete: ">power "
        },
        {
            provider: "action",
            identifier: "control",
            text: "Control Center",
            subtext: "Open control center  (>control )",
            badge: "CMD",
            autocomplete: ">control "
        },
        {
            provider: "action",
            identifier: "calendar",
            text: "Calendar",
            subtext: "Open calendar  (>calendar )",
            badge: "CMD",
            autocomplete: ">calendar "
        },
        {
            provider: "action",
            identifier: "audio",
            text: "Audio Panel",
            subtext: "Open audio panel  (>audio )",
            badge: "CMD",
            autocomplete: ">audio "
        },
        {
            provider: "action",
            identifier: "network",
            text: "Network & Bluetooth",
            subtext: "Open network and bluetooth panel  (>network )",
            badge: "CMD",
            autocomplete: ">network "
        },
        {
            provider: "action",
            identifier: "telemetry",
            text: "System Telemetry",
            subtext: "Open system telemetry  (>telemetry )",
            badge: "CMD",
            autocomplete: ">telemetry "
        },
        {
            provider: "action",
            identifier: "notifications",
            text: "Notification Center",
            subtext: "Open notification center  (>notifications )",
            badge: "CMD",
            autocomplete: ">notifications "
        },
        {
            provider: "action",
            identifier: "lock",
            text: "Lock Screen",
            subtext: "Lock the session  (>lock )",
            badge: "CMD",
            autocomplete: ">lock "
        }
    ]

    property bool showIcons: true
    readonly property string thumbDir: "/tmp/qs-launcher-thumbs"
    property var clipThumbs: ({})
    property int clipThumbVersion: 0
    property var thumbQueue: []
    property var thumbRequested: ({})
    property string activeThumbId: ""
    property string mode: "apps"
    property string query: ""
    property var results: []
    property bool loading: false
    property string errorText: ""

    // Request lifecycle: every refresh bumps requestId so late output from an
    // older query is discarded. Only one process runs at a time; if a newer
    // query arrives mid-flight it is chained after the current one exits.
    property int requestId: 0
    property bool pendingRefresh: false
    property int activeRequestId: 0
    property string activeMode: "apps"
    property string activeQuery: ""
    property bool activeFailed: false

    function toggleIcons(): void {
        showIcons = !showIcons;
        if (root.mode === "actions") root.refresh();
    }

    function ensureClipThumb(id) {
        var key = String(id || "");
        if (!key || !root.showIcons || root.clipThumbs[key] || root.thumbRequested[key])
            return;
        root.thumbRequested[key] = true;
        root.thumbQueue.push(key);
        root.processNextThumb();
    }

    function processNextThumb() {
        if (root.thumbProc.running) return;
        if (root.thumbQueue.length === 0) {
            root.activeThumbId = "";
            return;
        }
        root.activeThumbId = String(root.thumbQueue.shift());
        root.thumbProc.command = [
            "sh", "-c",
            'id="$1"; out="/tmp/qs-launcher-thumbs/$id.png"; mkdir -p /tmp/qs-launcher-thumbs || exit 1; if [ ! -s "$out" ]; then y4p show "$id" --id --raw | magick - -thumbnail 96x96 "$out" || { rm -f "$out"; exit 1; }; fi; [ -s "$out" ] && printf "%s" "$out"',
            "sh", root.activeThumbId
        ];
        root.thumbProc.running = true;
    }

    function handleThumbExited(exitCode) {
        var id = root.activeThumbId;
        root.activeThumbId = "";
        if (id && exitCode === 0) {
            var out = String(thumbStdout.data || "").trim();
            if (out.length > 0) {
                var next = {};
                for (var k in root.clipThumbs) next[k] = root.clipThumbs[k];
                next[id] = "file:///tmp/qs-launcher-thumbs/" + id + ".png";
                root.clipThumbs = next;
                root.clipThumbVersion += 1;
            }
        }
        root.processNextThumb();
    }

    function isValidMode(m) {
        return m === "apps" || m === "actions" || m === "calc" || m === "run" || m === "clip";
    }

    function filterActions(q) {
        var needle = (q === undefined || q === null) ? "" : String(q).trim().toLowerCase();
        var out = [];
        for (var i = 0; i < root.actions.length; i++) {
            var a = root.actions[i];
            if (!a) continue;
            if (needle.length === 0
                || String(a.identifier || "").toLowerCase().indexOf(needle) !== -1
                || String(a.text || "").toLowerCase().indexOf(needle) !== -1
                || String(a.subtext || "").toLowerCase().indexOf(needle) !== -1) {
                out.push(a);
            }
        }
        return out;
    }

    function providerFor(m) {
        if (m === "calc") return "calc";
        if (m === "run") return "runner";
        return "desktopapplications";
    }

    function defaultActionFor(m) {
        if (m === "calc") return "copy";
        if (m === "run") return "run";
        return "start";
    }

    function startQuery() {
        root.errorText = "";
        root.activeFailed = false;
        if (root.mode === "actions") {
            root.loading = false;
            root.results = root.filterActions(root.query);
            return;
        }

        root.loading = true;
        root.activeRequestId = root.requestId;
        root.activeMode = root.mode;
        root.activeQuery = root.query;

        if (root.mode === "clip") {
            root.queryProc.command = ["y4p", "list", "0-255", "--raw", "--id"];
        } else {
            var provider = root.providerFor(root.mode);
            root.queryProc.command = ["elephant", "query", "--json", provider + ";" + root.query + ";20;false"];
        }
        root.queryProc.running = true;
    }

    function refresh() {
        root.requestId += 1;
        root.errorText = "";
        if (root.mode === "actions") {
            root.pendingRefresh = false;
            root.loading = false;
            root.results = root.filterActions(root.query);
            return;
        }
        if (root.queryProc.running) {
            root.pendingRefresh = true;
            root.loading = true;
            return;
        }
        root.startQuery();
    }

    function setMode(m) {
        if (!root.isValidMode(m)) return;
        root.mode = m;
        root.debounceTimer.stop();
        root.refresh();
    }

    function setQuery(q) {
        var next = (q === undefined || q === null) ? "" : String(q);
        if (root.query === next) return;
        root.query = next;
        if (root.mode === "actions") {
            root.refresh();
        } else {
            root.debounceTimer.restart();
        }
    }

    function reset() {
        root.debounceTimer.stop();
        root.requestId += 1;
        root.pendingRefresh = false;
        root.mode = "apps";
        root.query = "";
        root.results = [];
        root.loading = false;
        root.errorText = "";
        root.activeFailed = false;
    }

    function activate(item) {
        if (!item) return;
        if (item.provider === "action" && item.identifier === "wallpaper") {
            Quickshell.execDetached(["skwd-wall-v2"]);
        } else if (item.provider === "clip") {
            Quickshell.execDetached(["y4p", "copy-to", String(item.identifier), "--id"]);
        } else {
            Quickshell.execDetached([
                "elephant", "activate",
                String(item.provider || "") + ";" + String(item.identifier || "") + ";" + String(item.action || "") + ";" + root.query + ";"
            ]);
        }
    }

    function parseElephant(raw, m) {
        var items = [];
        var lines = String(raw || "").split(/\r?\n/);
        var fallbackAction = root.defaultActionFor(m);
        for (var i = 0; i < lines.length; i++) {
            var line = lines[i].trim();
            if (!line) continue;
            var parsed = null;
            try {
                parsed = JSON.parse(line);
            } catch (e) {
                continue;
            }
            if (!parsed || !parsed.item) continue;
            var it = parsed.item;
            var action = fallbackAction;
            if (it.actions && it.actions.length > 0 && it.actions[0]) {
                action = String(it.actions[0]);
            }
            items.push({
                provider: it.provider ? String(it.provider) : root.providerFor(m),
                identifier: (it.identifier !== undefined && it.identifier !== null) ? String(it.identifier) : "",
                text: (it.text !== undefined && it.text !== null) ? String(it.text) : "",
                subtext: (it.subtext !== undefined && it.subtext !== null) ? String(it.subtext) : "",
                icon: (it.icon !== undefined && it.icon !== null) ? String(it.icon) : "",
                action: action,
                score: (typeof it.score === "number") ? it.score : 0
            });
        }
        return items;
    }

    function parseClipboard(raw, q) {
        var items = [];
        var lines = String(raw || "").split(/\r?\n/);
        var re = /^\[(\d+)\]\s+([*-])\s+\[([^\]]+)\]\s*(.*)$/;
        var needle = String(q || "").toLowerCase();
        for (var i = 0; i < lines.length && items.length < 96; i++) {
            var line = lines[i];
            if (!line || !line.trim()) continue;
            var m = re.exec(line);
            if (!m) continue;
            var preview = (m[4] || "").trim();
            if (needle && preview.toLowerCase().indexOf(needle) === -1) continue;
            var isImage = m[3].trim() === "IMG";
            items.push({
                provider: "clip",
                identifier: m[1],
                text: preview,
                subtext: (m[2] === "*" ? "PINNED · " : "") + m[3].trim(),
                icon: "",
                isImage: isImage,
                thumbId: isImage ? m[1] : "",
                action: "copy",
                score: 0
            });
        }
        return items;
    }

    function handleOutput(reqId, m, q, raw) {
        if (reqId !== root.requestId) return;
        root.loading = false;
        if (root.activeFailed) return;

        var text = String(raw || "");
        var parsed = [];
        if (m === "clip") {
            parsed = root.parseClipboard(text, q);
        } else {
            parsed = root.parseElephant(text, m);
        }
        root.results = parsed;
        if (parsed.length === 0 && text.trim().length === 0) {
            root.errorText = "";
        }
    }

    property var debounceTimer: Timer {
        interval: 80
        repeat: false
        onTriggered: root.refresh()
    }

    property var thumbProc: Process {
        command: []
        stdout: StdioCollector {
            id: thumbStdout
            waitForEnd: true
        }
        onExited: function(exitCode, exitStatus) {
            root.handleThumbExited(exitCode);
        }
    }

    property var queryProc: Process {
        command: []
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                root.handleOutput(root.activeRequestId, root.activeMode, root.activeQuery, data);
            }
        }
        onExited: function(exitCode, exitStatus) {
            if (root.activeRequestId === root.requestId && exitCode !== 0 && !root.pendingRefresh) {
                root.activeFailed = true;
                root.loading = false;
                root.results = [];
                root.errorText = (root.activeMode === "clip" ? "y4p" : "elephant")
                    + " exited with code " + exitCode;
            }
            if (root.pendingRefresh) {
                root.pendingRefresh = false;
                root.startQuery();
            }
        }
    }
}
