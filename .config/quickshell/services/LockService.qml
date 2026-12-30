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
    property var outputWallpapers: ({})
    property string avatarPath: ''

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

    function _applyWallpaperProbe(raw) {
        var parsed = null;
        try {
            parsed = JSON.parse((raw || '').toString());
        } catch (e) {
            parsed = null;
        }
        if (!parsed || typeof parsed !== 'object' || Array.isArray(parsed)) return;

        var map = {};
        var names = Object.keys(parsed);
        for (var i = 0; i < names.length; i++) {
            var name = String(names[i]);
            var path = parsed[names[i]];
            if (name.length === 0 || path === undefined || path === null) continue;
            var p = String(path);
            if (p.length > 0) map[name] = p;
        }
        if (names.length === 0 && Object.keys(map).length === 0) return;

        outputWallpapers = map;

        var primary = map['DP-1'];
        if (!primary) {
            var order = Object.keys(map);
            if (order.length > 0) primary = map[order[0]];
        }
        if (primary && String(primary).length > 0) wallpaperPath = String(primary);
    }

    function finishUnlock() {
        locked = false;
        unlocking = false;
    }

    function requestLock() {
        if (locked) return;
        buffer = '';
        errorState = '';
        statusMessage = '';
        failureCount = 0;
        unlocking = false;
        resetTimer.stop();
        refreshWallpaper();
        if (wallpaperProbeProc.running) wallpaperProbeProc.running = false;
        wallpaperProbeProc.running = true;
        locked = true;
        lockRequested();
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
        resetTimer.interval = 4000;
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
                root.resetTimer.interval = 4000;
                root.resetTimer.restart();
            } else if (result === PamResult.MaxTries) {
                root.errorState = 'maxTries';
                if (!root.statusMessage) root.statusMessage = 'Too many attempts';
                root.authFailed();
                root.resetTimer.interval = 10000;
                root.resetTimer.restart();
            } else if (result === PamResult.Error) {
                root.errorState = 'error';
                if (!root.statusMessage) root.statusMessage = 'Authentication error';
                root.authFailed();
                root.resetTimer.interval = 4000;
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
        command: ["sh", "-c", "[ -f \"$HOME/Pictures/icons/qml_lock_b.jpg\" ] && printf \"%s\" \"$HOME/Pictures/icons/qml_lock_b.jpg\" || ([ -f \"$HOME/.face\" ] && printf \"%s\" \"$HOME/.face\" || ([ -f \"$HOME/.face.icon\" ] && printf \"%s\" \"$HOME/.face.icon\"))"]
        stdout: StdioCollector {
            id: avatarCollector
            waitForEnd: true
            onStreamFinished: {
                var p = (avatarCollector.text || avatarCollector.data || '').toString().trim();
                if (p.length > 0) root.avatarPath = p;
            }
        }
    }

    property var wallpaperProbeProc: Process {
        command: ["sh", "-c", "skwd-helm current --json | python3 -c 'import json,os,sys\nd=json.load(sys.stdin)\nout={}\nfor o in d.get(\"outputs\",[]):\n n=o.get(\"name\") or \"\"\n if not n: continue\n t=o.get(\"type\") or \"static\"\n p=o.get(\"path\") or \"\"\n wid=o.get(\"we_id\")\n r=\"\"\n if t==\"static\" and p and os.path.exists(os.path.expanduser(p)):\n  r=os.path.expanduser(p)\n elif t==\"we\" and wid:\n  base=os.path.expanduser(\"~/.local/share/Steam/steamapps/workshop/content/431960/\"+str(wid))\n  for ext in (\"jpg\",\"jpeg\",\"png\",\"webp\"):\n   c=base+\"/preview.\"+ext\n   if os.path.exists(c):\n    r=c\n    break\n elif p and os.path.exists(os.path.expanduser(p)):\n  r=os.path.expanduser(p)\n if r: out[n]=r\nprint(json.dumps(out))'"]
        stdout: StdioCollector {
            id: wallpaperProbeCollector
            waitForEnd: true
            onStreamFinished: {
                root._applyWallpaperProbe((wallpaperProbeCollector.text || wallpaperProbeCollector.data || '').toString());
            }
        }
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
        wallpaperProbeProc.running = true;
        lockedCheckProc.running = true;
    }
}
