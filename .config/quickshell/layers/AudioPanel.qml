import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pipewire
import "../services"
import "../modules/audio"

PanelWindow {
    id: audioPanelRoot

    property bool isOpen: false
    property bool panelShown: false
    property int openRequestSeq: 0
    property string currentPage: "master" // "master" | "outputSinks" | "inputSources" | "appStreams" | "effects"
    property bool overdriveUnlocked: false // Safety lock for >100% volume
    property var runningStreamIds: ({})
    property bool hasRunningState: false

    // Poll PipeWire stream states only while the panel is open to filter idle/stopped streams.
    Process {
        id: streamStateProc
        command: ["python3", "-c", "import json,shutil,subprocess; p=shutil.which('pw-dump'); data=json.loads(subprocess.check_output(['pw-dump'],text=True,timeout=2)) if p else None; print(json.dumps({'ok': True, 'ids': [o['id'] for o in data if ((o.get('info') or {}).get('props') or {}).get('media.class')=='Stream/Output/Audio' and (o.get('info') or {}).get('state')=='running']}) if data is not None else json.dumps({'ok': False, 'ids': []}))"]
        stdout: StdioCollector {
            onDataChanged: {
                var txt = (data || "").toString().trim();
                if (!txt) return;
                try {
                    var parsed = JSON.parse(txt);
                    if (!parsed || parsed.ok !== true || !Array.isArray(parsed.ids)) {
                        audioPanelRoot.runningStreamIds = ({});
                        audioPanelRoot.hasRunningState = false;
                        return;
                    }
                    var map = {};
                    for (var i = 0; i < parsed.ids.length; i++) {
                        map[parsed.ids[i]] = true;
                    }
                    audioPanelRoot.runningStreamIds = map;
                    audioPanelRoot.hasRunningState = true;
                } catch (e) {
                    // Fail-open while output is incomplete or malformed.
                }
            }
        }
    }

    Timer {
        id: streamStateTimer
        interval: 1800
        repeat: true
        running: audioPanelRoot.isOpen
        triggeredOnStart: true
        onTriggered: if (!streamStateProc.running) streamStateProc.running = true
    }

    onIsOpenChanged: {
        if (!isOpen) {
            currentPage = "master";
        }
        if (isOpen) {
            openRequestSeq += 1;
            const seq = openRequestSeq;
            if (!panelShown) {
                mainContainer.y = closedY;
                panelShown = true;
                Qt.callLater(function() {
                    if (audioPanelRoot.isOpen && audioPanelRoot.openRequestSeq === seq) {
                        openAnim.restart();
                    }
                });
            } else {
                closeAnim.stop();
                openAnim.restart();
            }
        } else {
            openRequestSeq += 1;
            openAnim.stop();
            if (panelShown) {
                closeAnim.restart();
            }
        }
    }

    // PipeWire Defaults
    readonly property var defaultSink: Pipewire.defaultAudioSink
    readonly property var defaultSource: Pipewire.defaultAudioSource

    // Object tracking for mutations (defaults and active application streams)
    PwObjectTracker {
        objects: {
            var list = [];
            if (audioPanelRoot.defaultSink) list.push(audioPanelRoot.defaultSink);
            if (audioPanelRoot.defaultSource) list.push(audioPanelRoot.defaultSource);
            var streamNodes = Pipewire.nodes.values.filter(n => n && n.isStream && n.audio);
            for (var i = 0; i < streamNodes.length; i++) {
                list.push(streamNodes[i]);
            }
            return list;
        }
    }

    WlrLayershell.namespace: "quickshell-audio"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.exclusiveZone: -1
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    anchors {
        top: true
        right: true
    }

    margins {
        top: 0
        right: 14
    }

    readonly property int restingTopMargin: Math.round(54 * Theme.uiScale)
    readonly property int panelHeight: Math.round(488 * Theme.uiScale)
    readonly property int openY: restingTopMargin
    readonly property int closedY: -panelHeight - 8

    // Monolithic fixed dimensions preserving the hardware instrument aesthetic (520x488)
    // Surface starts at physical top edge so full travel clips cleanly off-screen.
    implicitWidth: Math.round(520 * Theme.uiScale)
    implicitHeight: panelHeight + restingTopMargin
    color: "transparent"

    mask: Region {
        item: audioPanelRoot.isOpen && !openAnim.running ? mainContainer : null
    }

    visible: audioPanelRoot.panelShown

    Component.onCompleted: {
        if (audioPanelRoot.isOpen) {
            panelShown = true;
            mainContainer.y = openY;
        }
    }

    NumberAnimation {
        id: openAnim
        target: mainContainer
        property: "y"
        to: audioPanelRoot.openY
        duration: Theme.panelArriveDuration
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theme.panelArriveCurve
    }

    NumberAnimation {
        id: closeAnim
        target: mainContainer
        property: "y"
        to: audioPanelRoot.closedY
        duration: Theme.panelDepartDuration
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theme.panelDepartCurve
        onFinished: {
            if (!audioPanelRoot.isOpen) {
                audioPanelRoot.panelShown = false;
                mainContainer.y = audioPanelRoot.closedY;
            }
        }
    }

    Rectangle {
        id: mainContainer
        anchors.left: parent.left
        anchors.right: parent.right
        height: audioPanelRoot.panelHeight
        y: audioPanelRoot.closedY
        radius: Math.round(Theme.radiusPanel * Theme.uiScale)
        color: Theme.panelBgSoft
        border.width: 0
        opacity: 1.0

        // Content Area with strict margins
        Item {
            anchors.fill: parent
            anchors.margins: Math.round(20 * Theme.uiScale)

            // =================================================================
            // View Stack (Page Navigation)
            // =================================================================
            MasterView {
                id: masterView
                anchors.fill: parent
                visible: audioPanelRoot.currentPage === "master"
                defaultSink: audioPanelRoot.defaultSink
                defaultSource: audioPanelRoot.defaultSource
                overdriveUnlocked: audioPanelRoot.overdriveUnlocked
                isPanelOpen: audioPanelRoot.isOpen
                runningStreamIds: audioPanelRoot.runningStreamIds
                hasRunningState: audioPanelRoot.hasRunningState

                onSelectOutputRequested: audioPanelRoot.currentPage = "outputSinks"
                onSelectInputRequested: audioPanelRoot.currentPage = "inputSources"
                onAppStreamsRequested: audioPanelRoot.currentPage = "appStreams"
                onEffectsRequested: audioPanelRoot.currentPage = "effects"
                onToggleOverdrive: {
                    audioPanelRoot.overdriveUnlocked = !audioPanelRoot.overdriveUnlocked;
                    if (!audioPanelRoot.overdriveUnlocked && audioPanelRoot.defaultSink && audioPanelRoot.defaultSink.audio) {
                        if (audioPanelRoot.defaultSink.audio.volume > 1.0) {
                            audioPanelRoot.defaultSink.audio.volume = 1.0;
                        }
                    }
                }
            }

            DeviceSelectorModal {
                anchors.fill: parent
                visible: audioPanelRoot.currentPage === "outputSinks"
                title: "OUTPUT DEVICES"
                targetClass: "Audio/Sink"
                currentId: audioPanelRoot.defaultSink ? audioPanelRoot.defaultSink.id : -1
                onBackClicked: audioPanelRoot.currentPage = "master"
            }

            DeviceSelectorModal {
                anchors.fill: parent
                visible: audioPanelRoot.currentPage === "inputSources"
                title: "INPUT SOURCES"
                targetClass: "Audio/Source"
                currentId: audioPanelRoot.defaultSource ? audioPanelRoot.defaultSource.id : -1
                onBackClicked: audioPanelRoot.currentPage = "master"
            }

            AppStreamsModal {
                anchors.fill: parent
                visible: audioPanelRoot.currentPage === "appStreams"
                runningStreamIds: audioPanelRoot.runningStreamIds
                hasRunningState: audioPanelRoot.hasRunningState
                onBackClicked: audioPanelRoot.currentPage = "master"
            }

            EffectsModal {
                anchors.fill: parent
                visible: audioPanelRoot.currentPage === "effects"
                onBackClicked: audioPanelRoot.currentPage = "master"
            }
        }
    }
}
