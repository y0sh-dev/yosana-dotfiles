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
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusiveZone: -1
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    anchors {
        top: true
        right: true
    }

    margins {
        top: Math.max(0, 54 - Theme.panelSlideMargin)
        right: 14
    }

    // Monolithic fixed dimensions preserving the hardware instrument aesthetic (520x488)
    // Extra top track space prevents surface clipping during slide transitions
    implicitWidth: Math.round(520 * Theme.uiScale)
    implicitHeight: Math.round(488 * Theme.uiScale) + Theme.panelSlideMargin
    color: "transparent"

    visible: isOpen || mainContainer.opacity > 0

    Rectangle {
        id: mainContainer
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: Math.round(488 * Theme.uiScale)
        radius: Math.round(Theme.radiusPanel * Theme.uiScale)
        color: Theme.panelBgSoft
        border.width: 0

        opacity: audioPanelRoot.isOpen ? 1.0 : 0.0
        transform: Translate {
            y: audioPanelRoot.isOpen ? 0 : -Theme.panelSlideMargin
            Behavior on y {
                NumberAnimation {
                    duration: audioPanelRoot.isOpen ? Theme.panelArriveDuration : Theme.panelDepartDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: audioPanelRoot.isOpen ? Theme.panelArriveCurve : Theme.panelDepartCurve
                }
            }
        }
        Behavior on opacity {
            NumberAnimation {
                duration: audioPanelRoot.isOpen ? Theme.panelFadeInDuration : Theme.panelFadeOutDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: audioPanelRoot.isOpen ? Theme.panelFadeInCurve : Theme.panelFadeOutCurve
            }
        }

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
