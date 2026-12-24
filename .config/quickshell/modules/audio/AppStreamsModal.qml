import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Services.Pipewire
import "../../services"
import "../../components"

ColumnLayout {
    id: appStreamsRoot

    signal backClicked()
    property var runningStreamIds: ({})
    property bool hasRunningState: false

    spacing: Math.round(14 * Theme.uiScale)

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
        if (appStreamsRoot.hasRunningState && !appStreamsRoot.runningStreamIds[n.id]) return false;
        return true;
    }

    // Grouped list of active application streams (one card per app, all nodes retained)
    readonly property var streamGroups: {
        var rawList = Pipewire.nodes.values.filter(appStreamsRoot.isPlaybackStream);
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
        var groups = appStreamsRoot.streamGroups;
        for (var i = 0; i < groups.length; i++) {
            var nodes = groups[i].nodes;
            for (var j = 0; j < nodes.length; j++) {
                out.push(nodes[j]);
            }
        }
        return out;
    }

    // Top-level tracker to bind all grouped stream nodes
    PwObjectTracker {
        objects: appStreamsRoot.allTrackedNodes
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

    // =========================================================================
    // Header: Back button + Title
    // =========================================================================
    RowLayout {
        Layout.fillWidth: true
        spacing: 10

        Rectangle {
            implicitWidth: Math.round(84 * Theme.uiScale)
            implicitHeight: Math.round(32 * Theme.uiScale)
            radius: Math.round(8 * Theme.uiScale)
            color: backMouse.pressed ? Theme.cardBgPressed
                 : (backMouse.containsMouse ? Theme.cardBgHover : Theme.cardBg)
            border.width: 0

            Behavior on color { ColorAnimation { duration: 120 } }

            RowLayout {
                anchors.centerIn: parent
                spacing: 6

                Text {
                    text: "‹"
                    color: backMouse.pressed ? Theme.fg : (backMouse.containsMouse ? Theme.accent : Theme.fg)
                    font.pixelSize: Theme.fontSubtitle
                    font.bold: true
                    font.family: Theme.fontFamily
                    verticalAlignment: Text.AlignVCenter
                    Layout.alignment: Qt.AlignVCenter
                }

                Text {
                    text: "Back"
                    color: backMouse.pressed ? Theme.fg : (backMouse.containsMouse ? Theme.accent : Theme.fgSoft)
                    font.pixelSize: Theme.fontBody
                    font.bold: true
                    font.family: Theme.fontFamily
                    verticalAlignment: Text.AlignVCenter
                    Layout.alignment: Qt.AlignVCenter
                }
            }

            MouseArea {
                id: backMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: appStreamsRoot.backClicked()
            }
        }

        Item { Layout.fillWidth: true }

        Text {
            text: "APPLICATION STREAMS"
            color: Theme.fg
            font.pixelSize: Theme.fontBody
            font.bold: true
            font.letterSpacing: 1.2
            font.family: Theme.fontFamily
        }
    }

    Rectangle {
        Layout.fillWidth: true
        height: 1
        color: Theme.border
        opacity: 0.4
    }

    // =========================================================================
    // Scrollable Active Streams List (Fixed Height, Internal Flickable)
    // =========================================================================
    Flickable {
        id: flickable
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.rightMargin: -12
        contentWidth: width - 12
        contentHeight: streamContentLayout.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        ScrollBar.vertical: ModernScrollBar {
            targetFlickable: flickable
        }

        ColumnLayout {
            id: streamContentLayout
            width: flickable.contentWidth
            spacing: 10

            Repeater {
                model: appStreamsRoot.streamGroups

                delegate: Rectangle {
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: 74
                    radius: 12
                    color: Theme.cardBg
                    border.width: 0

                    readonly property real streamVol: modelData.volume
                    readonly property bool streamMuted: modelData.muted
                    readonly property string appName: modelData.name

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 10

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10

                            // Application Icon / Badge
                            Text {
                                text: "󰎆"
                                color: streamMuted ? Theme.subtextDim : Theme.accent
                                font.pixelSize: Theme.fontSubtitle
                                font.family: Theme.fontFamily
                            }

                            // Application Name (Clear 15px Bold)
                            Text {
                                text: appName
                                color: Theme.fg
                                font.pixelSize: Theme.fontSubtitle
                                font.bold: true
                                font.family: Theme.fontFamily
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }

                            // Volume Percentage (15px Bold)
                            Text {
                                text: Math.round(streamVol * 100) + "%"
                                color: streamMuted ? Theme.urgent : Theme.fgSoft
                                font.pixelSize: Theme.fontSubtitle
                                font.bold: true
                                font.family: Theme.fontFamily
                            }

                            // App mute toggle
                            Rectangle {
                                implicitWidth: 30
                                implicitHeight: 26
                                radius: 6
                                color: streamMuted ? Theme.urgent
                                     : (appMuteMouse.pressed ? Theme.cardBgPressed
                                        : (appMuteMouse.containsMouse ? Theme.cardBgHover : Theme.cardInset))
                                border.width: 0

                                Behavior on color { ColorAnimation { duration: 120 } }

                                Text {
                                    anchors.centerIn: parent
                                    text: streamMuted ? "󰖁" : "󰕾"
                                    color: streamMuted ? Theme.bgDark
                                         : (appMuteMouse.pressed ? Theme.fg
                                            : (appMuteMouse.containsMouse ? Theme.accent : Theme.fgSoft))
                                    font.pixelSize: Theme.fontBody
                                    font.family: Theme.fontFamily
                                }

                                MouseArea {
                                    id: appMuteMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        appStreamsRoot.toggleGroupMuted(modelData);
                                    }
                                }
                            }
                        }

                        ModernSlider {
                            Layout.fillWidth: true
                            from: 0.0
                            to: 1.0
                            value: streamVol
                            isMuted: streamMuted
                            onMoved: (val) => {
                                appStreamsRoot.setGroupVolume(modelData, val);
                            }
                        }
                    }
                }
            }

            // Empty state
            Rectangle {
                visible: appStreamsRoot.streamGroups.length === 0
                Layout.fillWidth: true
                implicitHeight: 90
                radius: 12
                color: Theme.cardBg
                border.width: 0

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 8

                    Text {
                        text: "󰝟"
                        color: Theme.subtextDim
                        font.pixelSize: 24
                        font.family: Theme.fontFamily
                        Layout.alignment: Qt.AlignHCenter
                    }

                    Text {
                        text: "No active application audio streams"
                        color: Theme.subtextDim
                        font.pixelSize: Theme.fontBody
                        font.family: Theme.fontFamily
                        Layout.alignment: Qt.AlignHCenter
                    }
                }
            }
        }
    }
}
