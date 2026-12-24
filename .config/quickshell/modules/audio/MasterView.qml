pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import "../../services"

ColumnLayout {
    id: masterViewRoot

    property var defaultSink: null
    property var defaultSource: null
    property bool overdriveUnlocked: false
    property bool isPanelOpen: true
    property bool eeAvailable: false
    property var runningStreamIds: ({})
    property bool hasRunningState: false

    signal selectOutputRequested()
    signal selectInputRequested()
    signal appStreamsRequested()
    signal effectsRequested()
    signal toggleOverdrive()

    spacing: Math.round(12 * Theme.uiScale)

    readonly property color cardBg: Theme.cardBg
    readonly property color trackBg: Theme.cardInset

    // EasyEffects DSP Active Presets & Process Reader
    property string activeOutputPreset: "My-EasyEQ_2+Black"
    property string activeInputPreset: "Voice_Clean"

    // Search for EasyEffects virtual source node for noise-cancelled peak monitoring
    readonly property var eeSourceNode: {
        var list = Pipewire.nodes.values;
        for (var i = 0; i < list.length; i++) {
            var n = list[i];
            if (n && (n.name === "easyeffects_source" || (n.properties && n.properties["node.name"] === "easyeffects_source"))) {
                return n;
            }
        }
        return null;
    }

    function toggleOutputPreset() {
        if (!masterViewRoot.eeAvailable) return;
        if (activeOutputPreset === "My-EasyEQ_2+Black") {
            activeOutputPreset = "Flat";
            Quickshell.execDetached(["easyeffects", "-l", "Flat"]);
        } else {
            activeOutputPreset = "My-EasyEQ_2+Black";
            Quickshell.execDetached(["easyeffects", "-l", "My-EasyEQ_2+Black"]);
        }
    }

    function toggleInputPreset() {
        if (!masterViewRoot.eeAvailable) return;
        if (activeInputPreset === "Voice_Clean") {
            activeInputPreset = "Voice_Raw";
            Quickshell.execDetached(["easyeffects", "-l", "Voice_Raw"]);
        } else {
            activeInputPreset = "Voice_Clean";
            Quickshell.execDetached(["easyeffects", "-l", "Voice_Clean"]);
        }
    }

    Process {
        id: eeCheckProc
        command: ["sh", "-c", "command -v easyeffects >/dev/null 2>&1 && echo 1 || echo 0"]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                masterViewRoot.eeAvailable = (data || "").toString().trim() === "1";
                if (masterViewRoot.eeAvailable && masterViewRoot.visible && !dspStatusProc.running) {
                    dspStatusProc.running = true;
                }
            }
        }
    }

    Process {
        id: dspStatusProc
        command: ["sh", "-c", "QT_QPA_PLATFORM=offscreen easyeffects -s 2>/dev/null"]
        stdout: StdioCollector {
            onDataChanged: {
                var lines = (data || "").toString().split("\n");
                for (var i = 0; i < lines.length; i++) {
                    var l = lines[i].trim();
                    if (l.startsWith("input:")) {
                        var inVal = l.replace("input:", "").trim();
                        if (inVal.length > 0) masterViewRoot.activeInputPreset = inVal;
                    } else if (l.startsWith("output:")) {
                        var outVal = l.replace("output:", "").trim();
                        if (outVal.length > 0) masterViewRoot.activeOutputPreset = outVal;
                    }
                }
            }
        }
    }

    onVisibleChanged: {
        if (visible && masterViewRoot.eeAvailable && !dspStatusProc.running) {
            dspStatusProc.running = true;
        }
    }

    Component.onCompleted: {
        if (!eeCheckProc.running) {
            eeCheckProc.running = true;
        }
    }

    readonly property real outVolume: defaultSink && defaultSink.audio ? defaultSink.audio.volume : 0.0
    readonly property bool outMuted: defaultSink && defaultSink.audio ? defaultSink.audio.muted : false
    readonly property string outName: defaultSink ? (defaultSink.description || defaultSink.name || "Default Output") : "No Output Device"

    readonly property real inVolume: defaultSource && defaultSource.audio ? defaultSource.audio.volume : 0.0
    readonly property bool inMuted: defaultSource && defaultSource.audio ? defaultSource.audio.muted : false
    readonly property string inName: defaultSource ? (defaultSource.description || defaultSource.name || "Default Input") : "No Input Device"

    // Real-time microphone peak level monitor (active only when panel is visible)
    PwNodePeakMonitor {
        id: micPeakMonitor
        node: masterViewRoot.defaultSource
        enabled: masterViewRoot.visible && masterViewRoot.isPanelOpen && (node != null)
    }

    // Real-time output peak level monitor (active only when panel is visible)
    PwNodePeakMonitor {
        id: outPeakMonitor
        node: masterViewRoot.defaultSink
        enabled: masterViewRoot.visible && masterViewRoot.isPanelOpen && (node != null)
    }

    // Strict filter for audio playback streams (filters out microphone capture streams)
    function isPlaybackStream(n) {
        if (!n || !n.isStream || !n.audio) return false;
        var tStr = PwNodeType.toString(n.type);
        if (tStr.indexOf("InStream") !== -1 || tStr.indexOf("Source") !== -1) return false;
        var props = n.properties || {};
        if (props["media.class"] === "Stream/Input/Audio") return false;
        // Exclude clearly inactive node states when the runtime exposes one.
        // Keep the node if state is unavailable so active audio is never hidden.
        if (n.state !== undefined && n.state !== null) {
            var stateStr = String(n.state).toLowerCase();
            if (stateStr === "idle" || stateStr === "suspended" || stateStr === "error" || stateStr === "creating") {
                return false;
            }
        }
        if (masterViewRoot.hasRunningState && !masterViewRoot.runningStreamIds[n.id]) return false;
        return true;
    }

    // Grouped playback application streams (all nodes per app retained for control)
    readonly property var appStreamGroups: {
        var rawList = Pipewire.nodes.values.filter(masterViewRoot.isPlaybackStream);
        var groupMap = {};
        var groups = [];
        for (var i = 0; i < rawList.length; i++) {
            var node = rawList[i];
            var props = node.properties || {};
            var appKey = props["application.name"] || props["application.process.binary"] || node.description || node.name || ("app_" + node.id);
            var grp = groupMap[appKey];
            if (!grp) {
                grp = {
                    key: appKey,
                    name: props["application.name"] || node.description || node.name || appKey,
                    nodes: []
                };
                groupMap[appKey] = grp;
                groups.push(grp);
            }
            grp.nodes.push(node);
        }
        for (var j = 0; j < groups.length; j++) {
            var group = groups[j];
            var volSum = 0.0;
            var volCount = 0;
            var allMuted = group.nodes.length > 0;
            for (var k = 0; k < group.nodes.length; k++) {
                var nd = group.nodes[k];
                if (nd.audio) {
                    if (nd.audio.volume !== undefined) {
                        volSum += nd.audio.volume;
                        volCount++;
                    }
                    if (!nd.audio.muted) allMuted = false;
                } else {
                    allMuted = false;
                }
            }
            group.primaryNode = group.nodes[0];
            group.volume = volCount > 0 ? volSum / volCount : 0.0;
            group.muted = allMuted;
        }
        return groups;
    }

    readonly property var allTrackedNodes: {
        var out = [];
        var groups = masterViewRoot.appStreamGroups;
        for (var i = 0; i < groups.length; i++) {
            var nodes = groups[i].nodes;
            for (var j = 0; j < nodes.length; j++) {
                out.push(nodes[j]);
            }
        }
        return out;
    }

    PwObjectTracker {
        objects: masterViewRoot.allTrackedNodes
    }

    function setGroupVolume(group, val) {
        if (!group || !group.nodes) return;
        for (var i = 0; i < group.nodes.length; i++) {
            var n = group.nodes[i];
            if (n && n.audio) n.audio.volume = val;
        }
    }

    function toggleGroupMuted(group) {
        if (!group || !group.nodes) return;
        var nextMuted = !group.muted;
        for (var i = 0; i < group.nodes.length; i++) {
            var n = group.nodes[i];
            if (n && n.audio) n.audio.muted = nextMuted;
        }
    }

    // Active unique application count: groups multi-stream apps (Discord WebRTC, multi-tab browsers, games)
    readonly property int activeStreamsCount: appStreamGroups.length

    // First two unique playback application groups for the OUTPUT hero inline preview
    readonly property var previewStreams: appStreamGroups.slice(0, 2)

    // =========================================================================
    // Quiet Header Bar: Status Dot + Title + Text Actions
    // =========================================================================
    Item {
        Layout.fillWidth: true
        Layout.preferredHeight: Math.round(24 * Theme.uiScale)

        RowLayout {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            spacing: Math.round(9 * Theme.uiScale)

            Rectangle {
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: Math.round(6 * Theme.uiScale)
                implicitHeight: Math.round(6 * Theme.uiScale)
                radius: width / 2
                color: Theme.accent
                border.width: 0
            }

            Text {
                text: "AUDIO"
                color: Theme.subtextDim
                font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                font.bold: true
                font.letterSpacing: 1.0
                font.family: Theme.fontFamily
            }
        }

        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: Math.round(18 * Theme.uiScale)

            Item {
                implicitWidth: appsLabel.implicitWidth
                implicitHeight: Math.round(24 * Theme.uiScale)

                Text {
                    id: appsLabel
                    anchors.centerIn: parent
                    text: "󰘳 Apps (" + masterViewRoot.activeStreamsCount + ")"
                    color: appsMouse.pressed ? Theme.fg : (appsMouse.containsMouse ? Theme.accent : Theme.subtext)
                    font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                    font.bold: true
                    font.letterSpacing: 0.6
                    font.family: Theme.fontFamily
                    Behavior on color { ColorAnimation { duration: 120 } }
                }

                MouseArea {
                    id: appsMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: masterViewRoot.appStreamsRequested()
                }
            }

            Item {
                implicitWidth: eqLabel.implicitWidth
                implicitHeight: Math.round(24 * Theme.uiScale)

                Text {
                    id: eqLabel
                    anchors.centerIn: parent
                    text: "󰓃 EQ"
                    color: eqMouse.pressed ? Theme.fg : (eqMouse.containsMouse ? Theme.accent : Theme.subtext)
                    font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                    font.bold: true
                    font.letterSpacing: 0.6
                    font.family: Theme.fontFamily
                    Behavior on color { ColorAnimation { duration: 120 } }
                }

                MouseArea {
                    id: eqMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: masterViewRoot.effectsRequested()
                }
            }
        }
    }

    // =========================================================================
    // 1. OUTPUT Card (Sink Master Volume & Device Selector)
    // =========================================================================
    Rectangle {
        Layout.fillWidth: true
        Layout.fillHeight: true
        radius: Math.round(Theme.radiusPanel * Theme.uiScale)
        color: masterViewRoot.cardBg
        border.width: 0

        ColumnLayout {
            id: outCardLayout
            anchors.fill: parent
            anchors.leftMargin: Math.round(18 * Theme.uiScale)
            anchors.rightMargin: Math.round(18 * Theme.uiScale)
            anchors.topMargin: Math.round(14 * Theme.uiScale)
            anchors.bottomMargin: Math.round(14 * Theme.uiScale)
            spacing: Math.round(8 * Theme.uiScale)

            // Top Row: Status Dot + OUTPUT + DSP Toggle + Device Selector
            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(8 * Theme.uiScale)

                Text {
                    Layout.alignment: Qt.AlignVCenter
                    verticalAlignment: Text.AlignVCenter
                    text: masterViewRoot.outMuted ? "󰖁" : "󰕾"
                    color: masterViewRoot.outMuted ? Theme.urgent : Theme.accent
                    font.pixelSize: Math.round(Theme.fontSubtitle * Theme.uiScale)
                    font.family: Theme.fontFamily
                    Behavior on color { ColorAnimation { duration: 150 } }
                }

                Text {
                    Layout.alignment: Qt.AlignVCenter
                    verticalAlignment: Text.AlignVCenter
                    text: "OUTPUT"
                    color: Theme.subtextDim
                    font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                    font.bold: true
                    font.letterSpacing: 1.0
                    font.family: Theme.fontFamily
                }

                Text {
                    Layout.alignment: Qt.AlignVCenter
                    visible: masterViewRoot.overdriveUnlocked
                    text: "OVERDRIVE"
                    color: Theme.urgent
                    font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                    font.bold: true
                    font.letterSpacing: 0.8
                    font.family: Theme.fontFamily
                }

                Item { Layout.fillWidth: true }

                // Quiet Output DSP Preset Toggle (Right-click opens EasyEffects)
                Item {
                    id: outDspAction
                    visible: masterViewRoot.eeAvailable
                    Layout.alignment: Qt.AlignVCenter
                    readonly property bool isActive: masterViewRoot.activeOutputPreset === "My-EasyEQ_2+Black"
                    implicitWidth: outDspLabel.implicitWidth
                    implicitHeight: Math.round(22 * Theme.uiScale)

                    Text {
                        id: outDspLabel
                        anchors.centerIn: parent
                        text: outDspAction.isActive ? "My-EasyEQ" : "Flat"
                        color: outDspMouse.containsMouse
                               ? Theme.accent
                               : (outDspAction.isActive ? Theme.accent : Theme.subtext)
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                        font.bold: true
                        font.letterSpacing: 0.6
                        font.family: Theme.fontFamily
                        Behavior on color { ColorAnimation { duration: 120 } }
                    }

                    MouseArea {
                        id: outDspMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: (mouse) => {
                            if (mouse.button === Qt.RightButton) {
                                Quickshell.execDetached(["easyeffects"]);
                            } else {
                                masterViewRoot.toggleOutputPreset();
                            }
                        }
                    }
                }

                // Quiet Output Device Selector
                Item {
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: Math.min(outDevLabel.implicitWidth, Math.round(170 * Theme.uiScale))
                    implicitHeight: Math.round(22 * Theme.uiScale)

                    Text {
                        id: outDevLabel
                        anchors.centerIn: parent
                        width: parent.width
                        text: masterViewRoot.outName + " ›"
                        color: outDevMouse.containsMouse ? Theme.accent : Theme.subtext
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                        font.bold: true
                        font.family: Theme.fontFamily
                        elide: Text.ElideRight
                        horizontalAlignment: Text.AlignRight
                        Behavior on color { ColorAnimation { duration: 120 } }
                    }

                    MouseArea {
                        id: outDevMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: masterViewRoot.selectOutputRequested()
                    }
                }
            }

            // Hero Row: Mute/Overdrive Icon + 44px Volume Numeral
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                RowLayout {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Math.round(10 * Theme.uiScale)

                    Item {
                        Layout.alignment: Qt.AlignVCenter
                        implicitWidth: Math.round(40 * Theme.uiScale)
                        implicitHeight: Math.round(40 * Theme.uiScale)

                        Rectangle {
                            anchors.fill: parent
                            radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                            color: outIconMouse.pressed ? Theme.cardBgPressed
                                 : (outIconMouse.containsMouse ? Theme.cardBgHover : "transparent")
                            border.width: 0
                            Behavior on color { ColorAnimation { duration: 120 } }
                        }

                        Text {
                            anchors.centerIn: parent
                            text: masterViewRoot.outMuted ? "󰖁" : (masterViewRoot.overdriveUnlocked ? "󰕾⚡" : "󰕾")
                            color: masterViewRoot.outMuted
                                   ? Theme.urgent
                                   : (masterViewRoot.overdriveUnlocked
                                      ? Theme.warning
                                      : (outIconMouse.pressed ? Theme.fg
                                         : (outIconMouse.containsMouse ? Theme.accent : Theme.fgSoft)))
                            font.pixelSize: Math.round(30 * Theme.uiScale)
                            font.family: Theme.fontFamily
                            Behavior on color { ColorAnimation { duration: 120 } }
                        }

                        MouseArea {
                            id: outIconMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            onClicked: (mouse) => {
                                if (mouse.button === Qt.RightButton) {
                                    masterViewRoot.toggleOverdrive();
                                } else if (masterViewRoot.defaultSink && masterViewRoot.defaultSink.audio) {
                                    masterViewRoot.defaultSink.audio.muted = !masterViewRoot.defaultSink.audio.muted;
                                }
                            }
                        }
                    }

                    Row {
                        Layout.alignment: Qt.AlignVCenter
                        spacing: Math.round(4 * Theme.uiScale)

                        Text {
                            id: outHeroNum
                            text: Math.round(masterViewRoot.outVolume * 100)
                            color: masterViewRoot.outVolume > 1.0
                                   ? Theme.warning
                                   : (masterViewRoot.outMuted ? Theme.urgent : Theme.fgSoft)
                            font.pixelSize: Math.round(44 * Theme.uiScale)
                            font.bold: true
                            font.family: Theme.fontFamily
                        }

                        Text {
                            anchors.baseline: outHeroNum.baseline
                            text: "%"
                            color: Theme.subtextDim
                            font.pixelSize: Math.round(Theme.fontBody * Theme.uiScale)
                            font.family: Theme.fontFamily
                        }
                    }

                    // 16-segment live VU level meter driven by sink peak
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 3

                        Repeater {
                            model: 16

                            delegate: Rectangle {
                                required property int index
                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                implicitHeight: Math.round(12 * Theme.uiScale)
                                Layout.preferredHeight: Math.round(12 * Theme.uiScale)
                                radius: 2
                                border.width: 0
                                color: (!masterViewRoot.outMuted && ((index + 1) / 16.0 <= Math.min(1.0, outPeakMonitor.peak * 1.4)))
                                       ? (index < 10 ? Theme.accent : (index < 13 ? Theme.warning : Theme.tempHot))
                                       : Theme.cardInset
                                Behavior on color { ColorAnimation { duration: 60 } }
                            }
                        }
                    }
                }
            }

            // Full-width Capsule Slider (aligned to 18px card margins)
            ModernSlider {
                Layout.fillWidth: true
                from: 0.0
                to: masterViewRoot.overdriveUnlocked ? 2.0 : 1.0
                value: masterViewRoot.outVolume
                isMuted: masterViewRoot.outMuted

                onMoved: (val) => {
                    if (masterViewRoot.defaultSink && masterViewRoot.defaultSink.audio) {
                        masterViewRoot.defaultSink.audio.volume = val;
                    }
                }
            }

            // Hairline divider separating playback controls from active streams
            Rectangle {
                Layout.fillWidth: true
                Layout.topMargin: Math.round(2 * Theme.uiScale)
                Layout.preferredHeight: 1
                color: Qt.rgba(1, 1, 1, 0.08)
                border.width: 0
            }

            // Inline Active Playback Streams (up to 2 visible rows)
            ColumnLayout {
                Layout.fillWidth: true
                spacing: Math.round(4 * Theme.uiScale)

                Text {
                    Layout.fillWidth: true
                    visible: masterViewRoot.previewStreams.length === 0
                    text: "No active playback streams"
                    color: Theme.subtextDim
                    font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                    font.family: Theme.fontFamily
                    elide: Text.ElideRight
                }

                Repeater {
                    model: masterViewRoot.previewStreams

                    delegate: RowLayout {
                        id: streamRow
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.preferredHeight: Math.round(28 * Theme.uiScale)
                        spacing: Math.round(8 * Theme.uiScale)

                        Text {
                            Layout.alignment: Qt.AlignVCenter
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            text: streamRow.modelData.name
                            color: Theme.fgSoft
                            font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                            font.family: Theme.fontFamily
                            elide: Text.ElideRight
                        }

                        Item {
                            Layout.alignment: Qt.AlignVCenter
                            implicitWidth: Math.round(20 * Theme.uiScale)
                            implicitHeight: Math.round(20 * Theme.uiScale)

                            Rectangle {
                                anchors.fill: parent
                                radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                                color: streamMuteMouse.pressed ? Theme.cardBgPressed
                                     : (streamMuteMouse.containsMouse ? Theme.cardBgHover : "transparent")
                                border.width: 0
                                Behavior on color { ColorAnimation { duration: 120 } }
                            }

                            Text {
                                anchors.centerIn: parent
                                text: streamRow.modelData.muted ? "󰖁" : "󰕾"
                                color: streamRow.modelData.muted
                                       ? Theme.urgent
                                       : (streamMuteMouse.pressed ? Theme.fg
                                          : (streamMuteMouse.containsMouse ? Theme.accent : Theme.subtextDim))
                                font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                font.family: Theme.fontFamily
                                Behavior on color { ColorAnimation { duration: 120 } }
                            }

                            MouseArea {
                                id: streamMuteMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    masterViewRoot.toggleGroupMuted(streamRow.modelData);
                                }
                            }
                        }

                        Item {
                            Layout.alignment: Qt.AlignVCenter
                            Layout.preferredWidth: Math.round(132 * Theme.uiScale)
                            Layout.preferredHeight: Math.round(20 * Theme.uiScale)

                            Rectangle {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                height: Math.round(5 * Theme.uiScale)
                                radius: height / 2
                                color: masterViewRoot.trackBg
                                border.width: 0
                                clip: true

                                Rectangle {
                                    anchors.left: parent.left
                                    anchors.top: parent.top
                                    anchors.bottom: parent.bottom
                                    width: parent.width * Math.max(0.0, Math.min(1.0, streamRow.modelData.volume))
                                    radius: height / 2
                                    color: streamRow.modelData.muted
                                           ? Theme.urgent
                                           : Theme.accent
                                    border.width: 0
                                    Behavior on width { NumberAnimation { duration: 60; easing.type: Easing.OutQuad } }
                                    Behavior on color { ColorAnimation { duration: 120 } }
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                function setStreamVolume(mouseX) {
                                    var ratio = Math.max(0.0, Math.min(1.0, mouseX / Math.max(1, width)));
                                    masterViewRoot.setGroupVolume(streamRow.modelData, ratio);
                                }
                                onPressed: (mouse) => setStreamVolume(mouse.x)
                                onPositionChanged: (mouse) => {
                                    if (pressed) setStreamVolume(mouse.x);
                                }
                            }
                        }

                        Text {
                            Layout.alignment: Qt.AlignVCenter
                            Layout.preferredWidth: Math.round(40 * Theme.uiScale)
                            horizontalAlignment: Text.AlignRight
                            text: Math.round(streamRow.modelData.volume * 100) + "%"
                            color: Theme.subtextDim
                            font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                            font.bold: true
                            font.family: Theme.fontFamily
                        }
                    }
                }

                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.round(18 * Theme.uiScale)
                    visible: masterViewRoot.activeStreamsCount > 2

                    Text {
                        id: moreStreamsLabel
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: "+ " + (masterViewRoot.activeStreamsCount - 2) + " more ›"
                        color: moreStreamsMouse.pressed ? Theme.fg : (moreStreamsMouse.containsMouse ? Theme.accent : Theme.subtextDim)
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                        font.family: Theme.fontFamily
                        Behavior on color { ColorAnimation { duration: 120 } }
                    }

                    MouseArea {
                        id: moreStreamsMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: masterViewRoot.appStreamsRequested()
                    }
                }
            }
        }
    }

    // =========================================================================
    // 2. INPUT Card (Source Volume & Device Selector)
    // =========================================================================
    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: Math.round(142 * Theme.uiScale)
        radius: Math.round(Theme.radiusPanel * Theme.uiScale)
        color: masterViewRoot.cardBg
        border.width: 0

        ColumnLayout {
            id: inCardLayout
            anchors.fill: parent
            anchors.leftMargin: Math.round(18 * Theme.uiScale)
            anchors.rightMargin: Math.round(18 * Theme.uiScale)
            anchors.topMargin: Math.round(14 * Theme.uiScale)
            anchors.bottomMargin: Math.round(14 * Theme.uiScale)
            spacing: Math.round(8 * Theme.uiScale)

            // Top Row: Status Dot + INPUT + DSP Toggle + Device Selector
            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(8 * Theme.uiScale)

                Text {
                    Layout.alignment: Qt.AlignVCenter
                    verticalAlignment: Text.AlignVCenter
                    text: masterViewRoot.inMuted ? "󰍭" : "󰍬"
                    color: masterViewRoot.inMuted ? Theme.urgent : Theme.accent
                    font.pixelSize: Math.round(Theme.fontSubtitle * Theme.uiScale)
                    font.family: Theme.fontFamily
                    Behavior on color { ColorAnimation { duration: 150 } }
                }

                Text {
                    Layout.alignment: Qt.AlignVCenter
                    verticalAlignment: Text.AlignVCenter
                    text: "INPUT"
                    color: Theme.subtextDim
                    font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                    font.bold: true
                    font.letterSpacing: 1.0
                    font.family: Theme.fontFamily
                }

                Item { Layout.fillWidth: true }

                // Quiet Input DSP Preset Toggle (Right-click opens EasyEffects)
                Item {
                    id: inDspAction
                    visible: masterViewRoot.eeAvailable
                    Layout.alignment: Qt.AlignVCenter
                    readonly property bool isActive: masterViewRoot.activeInputPreset === "Voice_Clean"
                    implicitWidth: inDspLabel.implicitWidth
                    implicitHeight: Math.round(22 * Theme.uiScale)

                    Text {
                        id: inDspLabel
                        anchors.centerIn: parent
                        text: inDspAction.isActive ? "Clean" : "Raw"
                        color: inDspMouse.containsMouse
                               ? Theme.accent
                               : (inDspAction.isActive ? Theme.accent : Theme.subtext)
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                        font.bold: true
                        font.letterSpacing: 0.6
                        font.family: Theme.fontFamily
                        Behavior on color { ColorAnimation { duration: 120 } }
                    }

                    MouseArea {
                        id: inDspMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: (mouse) => {
                            if (mouse.button === Qt.RightButton) {
                                Quickshell.execDetached(["easyeffects"]);
                            } else {
                                masterViewRoot.toggleInputPreset();
                            }
                        }
                    }
                }

                // Quiet Input Device Selector
                Item {
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: Math.min(inDevLabel.implicitWidth, Math.round(170 * Theme.uiScale))
                    implicitHeight: Math.round(22 * Theme.uiScale)

                    Text {
                        id: inDevLabel
                        anchors.centerIn: parent
                        width: parent.width
                        text: masterViewRoot.inName + " ›"
                        color: inDevMouse.containsMouse ? Theme.accent : Theme.subtext
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                        font.bold: true
                        font.family: Theme.fontFamily
                        elide: Text.ElideRight
                        horizontalAlignment: Text.AlignRight
                        Behavior on color { ColorAnimation { duration: 120 } }
                    }

                    MouseArea {
                        id: inDevMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: masterViewRoot.selectInputRequested()
                    }
                }
            }

            // Compact Hero Row: Mute Icon + 34px Volume Numeral + 16-Segment Live VU Meter
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.round(40 * Theme.uiScale)
                spacing: Math.round(10 * Theme.uiScale)

                Item {
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: Math.round(40 * Theme.uiScale)
                    implicitHeight: Math.round(40 * Theme.uiScale)

                    Rectangle {
                        anchors.fill: parent
                        radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                        color: inIconMouse.pressed ? Theme.cardBgPressed
                             : (inIconMouse.containsMouse ? Theme.cardBgHover : "transparent")
                        border.width: 0
                        Behavior on color { ColorAnimation { duration: 120 } }
                    }

                    Text {
                        anchors.centerIn: parent
                        text: masterViewRoot.inMuted ? "󰍭" : "󰍬"
                        color: masterViewRoot.inMuted
                               ? Theme.urgent
                               : (inIconMouse.pressed ? Theme.fg
                                  : (inIconMouse.containsMouse ? Theme.accent : Theme.fgSoft))
                        font.pixelSize: Math.round(30 * Theme.uiScale)
                        font.family: Theme.fontFamily
                        Behavior on color { ColorAnimation { duration: 120 } }
                    }

                    MouseArea {
                        id: inIconMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: (mouse) => {
                            if (masterViewRoot.defaultSource && masterViewRoot.defaultSource.audio) {
                                masterViewRoot.defaultSource.audio.muted = !masterViewRoot.defaultSource.audio.muted;
                            }
                        }
                    }
                }

                Row {
                    Layout.alignment: Qt.AlignVCenter
                    spacing: Math.round(3 * Theme.uiScale)

                    Text {
                        id: inHeroNum
                        text: Math.round(masterViewRoot.inVolume * 100)
                        color: masterViewRoot.inMuted ? Theme.urgent : Theme.fgSoft
                        font.pixelSize: Math.round(34 * Theme.uiScale)
                        font.bold: true
                        font.family: Theme.fontFamily
                    }

                    Text {
                        anchors.baseline: inHeroNum.baseline
                        text: "%"
                        color: Theme.subtextDim
                        font.pixelSize: Math.round(Theme.fontBody * Theme.uiScale)
                        font.family: Theme.fontFamily
                    }
                }

                // 16-segment live VU level meter driven by microphone peak
                RowLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 3

                    Repeater {
                        model: 16

                        delegate: Rectangle {
                            required property int index
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            implicitHeight: Math.round(12 * Theme.uiScale)
                            Layout.preferredHeight: Math.round(12 * Theme.uiScale)
                            radius: 2
                            border.width: 0
                            color: ((index + 1) / 16.0 <= Math.min(1.0, micPeakMonitor.peak * 1.4))
                                   ? (index < 10 ? Theme.accent : (index < 13 ? Theme.warning : Theme.tempHot))
                                   : Theme.cardInset
                            Behavior on color { ColorAnimation { duration: 60 } }
                        }
                    }
                }
            }

            // Full-width Capsule Slider (aligned to 18px card margins)
            ModernSlider {
                Layout.fillWidth: true
                from: 0.0
                to: 1.0
                value: masterViewRoot.inVolume
                isMuted: masterViewRoot.inMuted
                showPeak: false
                peak: 0.0

                onMoved: (val) => {
                    if (masterViewRoot.defaultSource && masterViewRoot.defaultSource.audio) {
                        masterViewRoot.defaultSource.audio.volume = val;
                    }
                }
            }
        }
    }
}
