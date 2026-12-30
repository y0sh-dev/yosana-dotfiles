pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam

// Lock backend state holder. Owns PAM authentication, key-buffer handling,
// wallpaper/avatar metadata, and lock/unlock request orchestration.
QtObject {
    id: root

    property bool locked: false
    property bool secure: false
    property bool unlocking: false
    property bool authenticating: passwd.active
    property string buffer: ''
    property string errorState: ''
    property string statusMessage: ''
    property int failureCount: 0
    property string wallpaperPath: ''
    property bool isLiveWallpaper: false
    property bool curtainVisible: false
    property var outputWallpapers: ({})
    property string avatarPath: ''
    property var savedWorkspaces: ({})
    property string savedFocusedMonitor: ''
    property bool hidingForLock: false
    property bool _lockPending: false
    property bool _hopStarted: false
    property bool _savedParsed: false
    property bool _probeApplied: false
    property string _animDisableCmd: "hyprctl eval 'hl.animation({ leaf = \"workspaces\", enabled = false }); hl.animation({ leaf = \"workspacesIn\", enabled = false }); hl.animation({ leaf = \"workspacesOut\", enabled = false })'"
    property string _animRestoreCmd: "hyprctl eval 'hl.animation({ leaf = \"workspaces\", enabled = true, speed = 4.4, bezier = \"railSlide\", style = \"slide\" }); hl.animation({ leaf = \"workspacesIn\", enabled = true, speed = 4.4, bezier = \"trainArrive\", style = \"slidefade 10%\" }); hl.animation({ leaf = \"workspacesOut\", enabled = true, speed = 3.2, bezier = \"trainDepart\", style = \"slidefade 10%\" })'"

    signal lockRequested()
    signal unlockRequested()
    signal authFailed()

    function clearBuffer() {
        buffer = '';
    }

    function refreshWallpaper() {
        if (!wallpaperFile) return;
        var p = (wallpaperFile.text() || '').trim();
        if (p.length > 0) wallpaperPath = p;
    }

    function _shellQuote(value) {
        return "'" + String(value).replace(/'/g, "'\\''") + "'";
    }

    function _workspaceArg(value) {
        var v = String(value);
        if (/^-?[0-9]+$/.test(v)) return v;
        if (v.indexOf('name:') === 0 || v.indexOf('special:') === 0) return v;
        return 'name:' + v;
    }

    function _luaString(value) {
        return JSON.stringify(String(value));
    }

    function _luaWorkspaceExpr(value) {
        var v = String(value);
        if (/^-?[0-9]+$/.test(v)) return v;
        if (v.indexOf('name:') === 0 || v.indexOf('special:') === 0) return _luaString(v);
        return _luaString('name:' + v);
    }

    function _applyMonitorJson(raw) {
        if (_savedParsed) return;
        _savedParsed = true;
        var list = null;
        try {
            list = JSON.parse((raw || '').toString());
        } catch (e) {
            list = null;
        }
        if (!Array.isArray(list)) return;
        var saved = {};
        var focused = '';
        for (var i = 0; i < list.length; i++) {
            var item = list[i];
            if (!item || !item.name) continue;
            var ws = item.activeWorkspace || {};
            var wsName = (ws.name !== undefined && ws.name !== null) ? String(ws.name) : '';
            var value = wsName.length > 0
                ? wsName
                : (ws.id !== undefined && ws.id !== null ? String(ws.id) : '');
            if (value.indexOf('lock-bg-') === 0) continue;
            if (value.length === 0) continue;
            saved[String(item.name)] = value;
            if (item.focused) focused = String(item.name);
        }
        savedWorkspaces = saved;
        savedFocusedMonitor = focused;
    }

    function _startHop() {
        if (_hopStarted || !_lockPending) return;
        _hopStarted = true;
        console.debug('LockService: hopping monitors', JSON.stringify(savedWorkspaces));
        var names = Object.keys(savedWorkspaces || {});
        if (names.length === 0) {
            _scheduleLock();
            return;
        }
        var parts = [];
        for (var i = 0; i < names.length; i++) {
            var name = String(names[i]);
            var mon = 'hl.dsp.focus({ monitor = ' + _luaString(name) + ' })';
            var ws = 'hl.dsp.focus({ workspace = ' + _luaString('name:lock-bg-' + name) + ' })';
            parts.push('hyprctl dispatch ' + _shellQuote(mon)
                + ' && hyprctl dispatch ' + _shellQuote(ws));
        }
        if (hopProc.running) hopProc.running = false;
        var script = "trap " + _shellQuote(_animRestoreCmd + " >/dev/null 2>&1 || true") + " EXIT; "
            + _animDisableCmd + " >/dev/null 2>&1 || true; "
            + parts.join('; ')
            + "; sleep 0.03";
        hopProc.command = ['sh', '-c', script];
        hopProc.running = true;
    }

    function _scheduleLock() {
        if (!_lockPending) return;
        lockDelayTimer.restart();
    }

    function _applyWallpaperProbe(raw) {
        if (_probeApplied) return;
        _probeApplied = true;

        var parsed = null;
        try {
            parsed = JSON.parse((raw || '').toString());
        } catch (e) {
            parsed = null;
        }

        var map = {};
        var list = [];
        var outputs = parsed && Array.isArray(parsed.outputs) ? parsed.outputs : [];
        for (var i = 0; i < outputs.length; i++) {
            var item = outputs[i];
            if (!item || !item.name) continue;
            var name = String(item.name);
            var path = (item.path !== undefined && item.path !== null) ? String(item.path) : '';
            var type = (item.type !== undefined && item.type !== null && String(item.type).length > 0)
                ? String(item.type)
                : 'static';
            map[name] = { path: path, type: type };
            list.push({ name: name, path: path, type: type });
        }
        outputWallpapers = map;

        var live = false;
        for (var j = 0; j < list.length; j++) {
            if (list[j].type && list[j].type !== 'static') {
                live = true;
                break;
            }
        }
        isLiveWallpaper = live;

        var primary = null;
        for (var k = 0; k < list.length; k++) {
            if (list[k].name === 'DP-1') {
                primary = list[k];
                break;
            }
        }
        if (!primary && list.length > 0) primary = list[0];
        if (primary && primary.path.length > 0) wallpaperPath = primary.path;

        console.debug('LockService: probe', isLiveWallpaper ? 'live' : 'static', wallpaperPath);

        if (!_lockPending) return;
        if (!isLiveWallpaper) {
            _lockPending = false;
            hidingForLock = true;
            locked = true;
            lockRequested();
        } else {
            curtainVisible = true;
            curtainTimer.restart();
        }
    }

    function restoreWorkspaces() {
        console.debug('LockService: restoring monitors', JSON.stringify(savedWorkspaces));
        var names = Object.keys(savedWorkspaces || {});
        if (names.length > 0) {
            var parts = [];
            for (var i = 0; i < names.length; i++) {
                var name = String(names[i]);
                var mon = 'hl.dsp.focus({ monitor = ' + _luaString(name) + ' })';
                var ws = 'hl.dsp.focus({ workspace = ' + _luaWorkspaceExpr(savedWorkspaces[name]) + ' })';
                parts.push('hyprctl dispatch ' + _shellQuote(mon)
                    + ' && hyprctl dispatch ' + _shellQuote(ws));
            }
            if (savedFocusedMonitor.length > 0) {
                var refocus = 'hl.dsp.focus({ monitor = ' + _luaString(savedFocusedMonitor) + ' })';
                parts.push('hyprctl dispatch ' + _shellQuote(refocus));
            }
            var script = "trap " + _shellQuote(_animRestoreCmd + " >/dev/null 2>&1 || true") + " EXIT; "
                + _animDisableCmd + " >/dev/null 2>&1 || true; "
                + parts.join('; ')
                + "; sleep 0.02";
            restoreWsProc.command = ['sh', '-c', script];
            restoreWsProc.running = true;
        }
        savedWorkspaces = ({});
        savedFocusedMonitor = '';
    }

    function finishUnlock() {
        locked = false;
        unlocking = false;
        hidingForLock = false;
        curtainVisible = false;
        _lockPending = false;
        curtainTimer.stop();
        lockDelayTimer.stop();
        if (Object.keys(savedWorkspaces || {}).length > 0) restoreWorkspaces();
    }

    function requestLock() {
        if (locked || _lockPending) return;
        _lockPending = true;
        _hopStarted = false;
        _savedParsed = false;
        _probeApplied = false;
        hidingForLock = true;
        curtainVisible = false;
        buffer = '';
        errorState = '';
        statusMessage = '';
        failureCount = 0;
        unlocking = false;
        resetTimer.stop();
        refreshWallpaper();
        savedWorkspaces = ({});
        savedFocusedMonitor = '';
        curtainTimer.stop();
        lockDelayTimer.stop();
        if (saveWsProc.running) saveWsProc.running = false;
        if (wallpaperProbeProc.running) wallpaperProbeProc.running = false;
        wallpaperProbeProc.running = true;
    }

    function requestUnlock() {
        unlockRequested();
    }

    function resetState() {
        buffer = '';
        errorState = '';
        statusMessage = '';
        failureCount = 0;
        resetTimer.stop();
    }

    function submit() {
        if (buffer === '' || passwd.active || errorState === 'maxTries') return;
        errorState = '';
        statusMessage = '';
        passwd.start();
    }

    function handleKey(event) {
        event.accepted = true;
        if (unlocking || passwd.active || errorState === 'maxTries') return;

        if (event.key === Qt.Key_Escape) {
            clearBuffer();
            return;
        }

        if ((event.modifiers & Qt.ControlModifier) &&
                (event.key === Qt.Key_U || event.key === Qt.Key_Backspace)) {
            clearBuffer();
            return;
        }

        if (event.key === Qt.Key_Backspace) {
            if (buffer.length > 0) buffer = buffer.slice(0, -1);
            return;
        }

        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            if (buffer.length > 0) submit();
            return;
        }

        var ch = event.text || '';
        if (ch.length === 0) return;
        if (/[^\x00-\x1F\x7F]/.test(ch)) buffer += ch;
    }

    function onSecureChangedExternally(isSecure) {
        secure = isSecure;
        if (isSecure) {
            buffer = '';
            errorState = '';
            statusMessage = '';
        } else {
            if (passwd.active) passwd.abort();
            resetState();
            curtainVisible = false;
            hidingForLock = false;
            _lockPending = false;
            curtainTimer.stop();
            lockDelayTimer.stop();
            if (Object.keys(savedWorkspaces || {}).length > 0) {
                restoreWorkspaces();
            }
        }
    }

    property var passwd: PamContext {
        id: passwd
        config: 'passwd'
        configDirectory: Quickshell.shellPath('assets/pam.d')

        onResponseRequiredChanged: {
            if (responseRequired) {
                respond(root.buffer);
                root.buffer = '';
            }
        }

        onPamMessage: {
            if (!responseRequired && message && message.trim().length > 0) {
                const line = message.trim();
                if (root.statusMessage.indexOf(line) === -1) {
                    root.statusMessage = root.statusMessage.length > 0
                        ? root.statusMessage + '\n' + line
                        : line;
                }
            }
        }

        onCompleted: function(result) {
            if (result === PamResult.Success) {
                root.resetState();
                root.requestUnlock();
            } else if (result === PamResult.Failed) {
                root.errorState = 'failed';
                root.statusMessage = 'Authentication failed';
                root.failureCount += 1;
                root.authFailed();
                root.resetTimer.restart();
            } else if (result === PamResult.MaxTries) {
                root.errorState = 'maxTries';
                if (!root.statusMessage) root.statusMessage = 'Too many attempts';
                root.authFailed();
            } else if (result === PamResult.Error) {
                root.errorState = 'error';
                if (!root.statusMessage) root.statusMessage = 'Authentication error';
                root.authFailed();
                root.resetTimer.restart();
            }
        }
    }

    property var resetTimer: Timer {
        interval: 4000
        repeat: false
        onTriggered: root.resetState()
    }

    property var wallpaperFile: FileView {
        path: "/home/yukkkk1/.config/hypr/current_wallpaper_awww"
        blockLoading: true
        watchChanges: true
        preload: true
        onFileChanged: reload()
        onTextChanged: root.refreshWallpaper()
        onLoaded: root.refreshWallpaper()
    }

    property var avatarProc: Process {
        command: ["sh", "-c", "[ -f \"/home/yukkkk1/.face\" ] && printf \"%s\" \"/home/yukkkk1/.face\" || ([ -f \"/home/yukkkk1/.face.icon\" ] && printf \"%s\" \"/home/yukkkk1/.face.icon\")"]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                var p = (data || '').toString().trim();
                if (p.length > 0) root.avatarPath = p;
            }
        }
    }

    property var wallpaperProbeProc: Process {
        command: ["skwd-helm", "current", "--json"]
        stdout: StdioCollector {
            id: wallpaperProbeCollector
            waitForEnd: true
            onStreamFinished: {
                root._applyWallpaperProbe((wallpaperProbeCollector.text || wallpaperProbeCollector.data || '').toString());
            }
        }
        onExited: function(exitCode, exitStatus) {
            if (!root._probeApplied) {
                root._applyWallpaperProbe((wallpaperProbeCollector.text || wallpaperProbeCollector.data || '').toString());
            }
        }
    }

    property var curtainTimer: Timer {
        interval: 60
        repeat: false
        onTriggered: {
            if (!root._lockPending) return;
            if (root.saveWsProc.running) root.saveWsProc.running = false;
            root.saveWsProc.running = true;
        }
    }

    property var saveWsProc: Process {
        command: ["hyprctl", "-j", "monitors"]
        stdout: StdioCollector {
            id: saveWsCollector
            waitForEnd: true
            onStreamFinished: {
                root._applyMonitorJson((saveWsCollector.text || saveWsCollector.data || "").toString());
                root._startHop();
            }
        }
        onExited: function(exitCode, exitStatus) {
            if (!root._hopStarted) {
                root._applyMonitorJson((saveWsCollector.text || saveWsCollector.data || "").toString());
                root._startHop();
            }
        }
    }

    property var hopProc: Process {
        command: ["sh", "-c", "true"]
        onExited: function(exitCode, exitStatus) {
            if (exitCode !== 0) console.debug('LockService: hop exited', exitCode);
            root._scheduleLock();
        }
    }

    property var lockDelayTimer: Timer {
        interval: 32
        repeat: false
        onTriggered: {
            if (!root._lockPending) return;
            root._lockPending = false;
            root.curtainVisible = false;
            root.locked = true;
            root.lockRequested();
        }
    }

    property var restoreWsProc: Process {
        command: ["sh", "-c", "true"]
    }

    property var lockedCheckProc: Process {
        command: ["hyprctl", "-j", "locked"]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                var out = (data || '').toString();
                if (out.indexOf("true") !== -1) root.requestLock();
            }
        }
    }

    Component.onCompleted: {
        refreshWallpaper();
        avatarProc.running = true;
        lockedCheckProc.running = true;
    }
}
