pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Mpris
import "../services"
import "../modules/lock"

WlSessionLock {
    id: sessionLock

    property bool unlockingAnim: false
    property bool telemetryOwned: false
    property bool telemetrySavedActive: false
    locked: LockService.locked

    property var screencopyPreload: Loader {
        asynchronous: true
        active: true
        onLoaded: active = false
        sourceComponent: ScreencopyView {
            captureSource: Quickshell.screens.length > 0 ? Quickshell.screens[0] : null
        }
    }

    onSecureChanged: LockService.onSecureChangedExternally(secure)
    onLockedChanged: {
        if (locked) engageTelemetry(); else releaseTelemetry();
    }
    Component.onCompleted: { if (locked) engageTelemetry(); }
    Component.onDestruction: releaseTelemetry()

    function engageTelemetry() {
        if (telemetryOwned) return;
        telemetrySavedActive = SystemTelemetryService.active;
        telemetryOwned = true;
        SystemTelemetryService.active = true;
    }

    function releaseTelemetry() {
        if (!telemetryOwned) return;
        var restore = telemetrySavedActive;
        telemetryOwned = false;
        telemetrySavedActive = false;
        SystemTelemetryService.active = restore;
    }

    property var lockConnections: Connections {
        target: LockService
        function onLockRequested() { sessionLock.locked = true; }
        function onUnlockRequested() {
            if (sessionLock.unlockingAnim) return;
            sessionLock.unlockingAnim = true;
            LockService.unlocking = true;
            sessionLock.unlockTimer.restart();
        }
    }

    property var unlockTimer: Timer {
        interval: 490
        repeat: false
        onTriggered: {
            sessionLock.unlockingAnim = false;
            LockService.finishUnlock();
            sessionLock.locked = false;
        }
    }

    WlSessionLockSurface {
        id: lockSurface

        readonly property bool isPrimary: {
            const screens = Quickshell.screens || [];
            let target = screens.length > 0 ? screens[0] : null;
            for (let i = 0; i < screens.length; i++) {
                if (screens[i] && screens[i].name === "DP-1") { target = screens[i]; break; }
            }
            return !!(screen && target && screen.name === target.name);
        }
        readonly property real s: (screen && screen.width > 0 && screen.height > 0)
            ? Math.max(0.7, Math.min(screen.width / 2560, screen.height / 1440))
            : Theme.uiScale

        readonly property real panelW: Math.round(width * 0.72)
        readonly property real panelH: Math.round(height * 0.70)
        readonly property real panelRadius: Math.round(22 * s)

        readonly property real splitRatio: 0.57
        readonly property real slantOffset: Math.round(panelH * Math.tan(5.5 * Math.PI / 180))
        readonly property real topSplitX: Math.round(panelW * splitRatio + slantOffset * 0.5)
        readonly property real bottomSplitX: dividerXAt(panelH)
        readonly property real rightCoreX: topSplitX + Math.round(28 * s)
        readonly property real rightCoreW: Math.max(0, panelW - rightCoreX - Math.round(20 * s))

        function dividerXAt(y) {
            return topSplitX - (y / Math.max(1, panelH)) * slantOffset;
        }

        readonly property real bentoPad: Math.round(24 * s)
        readonly property real bentoGap: Math.round(16 * s)
        readonly property real diagGap: Math.round(24 * s)
        readonly property real bentoAvailableH: Math.max(0, panelH - bentoPad * 2 - bentoGap * 2)
        readonly property real row1H: Math.round(bentoAvailableH * 0.37)
        readonly property real row2H: Math.round(bentoAvailableH * 0.34)
        readonly property real row3H: Math.max(0, bentoAvailableH - row1H - row2H)
        readonly property real row1Y: bentoPad
        readonly property real row2Y: row1Y + row1H + bentoGap
        readonly property real row3Y: row2Y + row2H + bentoGap
        readonly property real row1W: Math.max(0, Math.round(dividerXAt(row1Y) - diagGap - bentoPad))
        readonly property real row2W: Math.max(0, Math.round(dividerXAt(row2Y) - diagGap - bentoPad))
        readonly property real row3W: Math.max(0, Math.round(dividerXAt(row3Y) - diagGap - bentoPad))
        readonly property real row1Inset: Math.max(0, Math.round(row1H * Math.tan(5.5 * Math.PI / 180)))
        readonly property real row2Inset: Math.max(0, Math.round(row2H * Math.tan(5.5 * Math.PI / 180)))
        readonly property real row3Inset: Math.max(0, Math.round(row3H * Math.tan(5.5 * Math.PI / 180)))
        readonly property real systemCardW: Math.max(0, Math.round((row2W - bentoGap) * 0.6))
        readonly property real notifCardW: Math.max(0, row2W - bentoGap - systemCardW)
        readonly property real cardRadius: Math.round(Theme.radiusPanel * s)

        readonly property string hourStr: timeParts.length > 0 ? timeParts[0] : "--"
        readonly property string minStr: timeParts.length > 1 ? timeParts[1] : "--"
        readonly property var timeParts: (TimeService.shortTime || "").split(":")
        readonly property color minuteColor: Theme.contrastRatio(Theme.accent, Theme.panelBgSoft) >= 3.0
            ? Theme.accent : Theme.fgSoft
        readonly property color accentInk: Theme.contrastRatio(Theme.accent, "#111111")
            >= Theme.contrastRatio(Theme.accent, "#ffffff") ? "#111111" : "#ffffff"
        readonly property real datePx: Math.max(12, Math.round(17 * s))
        readonly property real rightDatePx: Math.max(12, Math.round(21 * s))

        readonly property var mediaPlayer: {
            let players = Mpris.players ? Mpris.players.values : null;
            if (!players || players.length === 0) return null;
            for (let i = 0; i < players.length; i++) {
                const playing = players[i];
                if (playing && playing.isPlaying && playing.trackTitle && playing.trackTitle.length > 0)
                    return playing;
            }
            for (let j = 0; j < players.length; j++) {
                const candidate = players[j];
                if (candidate && candidate.trackTitle && candidate.trackTitle.length > 0)
                    return candidate;
            }
            return null;
        }
        readonly property string mediaTitle: mediaPlayer && mediaPlayer.trackTitle ? mediaPlayer.trackTitle : ""
        readonly property string mediaArtist: mediaPlayer && mediaPlayer.trackArtist ? mediaPlayer.trackArtist : ""
        readonly property string mediaStatus: mediaTitle.length > 0
            ? (mediaPlayer && mediaPlayer.isPlaying ? "PLAYING" : "PAUSED") : "IDLE"

        function formatDate(d) {
            var days = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"];
            var months = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"];
            var day = d.getDate();
            return days[d.getDay()] + " • " + (day < 10 ? "0" : "") + day + " " + months[d.getMonth()];
        }
        readonly property string dateLabel: formatDate(TimeService.now)

        readonly property string xrayWallpaperSource: {
            var map = LockService.outputWallpapers || {};
            var name = screen && screen.name ? String(screen.name) : "";
            var p = (name.length > 0 && map[name]) ? map[name] : LockService.wallpaperPath;
            if (!p) return "";
            return String(p).indexOf("file://") === 0 ? String(p) : "file://" + p;
        }

        color: "transparent"

        Item {
            id: surfaceRoot
            anchors.fill: parent
            property real backdropBlurLevel: 0.0

            function startArrival() {
                surfaceRoot.opacity = 1.0;
                surfaceRoot.backdropBlurLevel = 0.0;
                backdropScrim.opacity = 0.0;
                backdropArriveAnim.restart();
                if (lockSurface.isPrimary) {
                    panelRoot.opacity = 0.0;
                    panelRoot.scale = 0.96;
                    panelLift.y = Math.round(24 * lockSurface.s);
                    panelArriveAnim.restart();
                }
            }

            // Full-screen blurred backdrop (primary and secondary)
            Item {
                id: backdropLayer
                anchors.fill: parent
                layer.enabled: true
                layer.effect: MultiEffect {
                    id: backdropBlur
                    blurEnabled: true
                    blur: surfaceRoot.backdropBlurLevel
                    blurMax: 64
                    autoPaddingEnabled: false
                }
                ScreencopyView {
                    id: desktopCapture
                    anchors.fill: parent
                    captureSource: lockSurface.screen
                }
            }

            Rectangle {
                id: backdropScrim
                anchors.fill: parent
                color: Qt.rgba(12 / 255, 12 / 255, 12 / 255, 0.52)
                opacity: 0.0
            }

            // Secondary monitor: quiet clock + date over blurred backdrop
            Item {
                id: secondaryOverlay
                anchors.fill: parent
                visible: !lockSurface.isPrimary

                Column {
                    anchors.centerIn: parent
                    width: Math.max(secondaryClock.implicitWidth, secondaryDate.implicitWidth)
                    spacing: Math.round(8 * lockSurface.s)

                    Text {
                        id: secondaryClock
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: lockSurface.hourStr + ":" + lockSurface.minStr
                        color: Theme.fgSoft
                        opacity: 0.7
                        font.family: Theme.fontFamily; font.pixelSize: Math.max(12, Math.round(56 * lockSurface.s)); font.weight: Font.Bold
                    }
                    Text {
                        id: secondaryDate
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: lockSurface.dateLabel
                        color: Theme.subtextDim
                        font.family: Theme.fontFamily; font.pixelSize: lockSurface.datePx; font.weight: Font.DemiBold; font.letterSpacing: 2.4
                    }
                }
            }

            // Primary monitor floating panel
            Item {
                id: primaryOverlay
                anchors.fill: parent
                visible: lockSurface.isPrimary

                Item {
                    id: panelRoot
                    width: lockSurface.panelW
                    height: lockSurface.panelH
                    anchors.centerIn: parent
                    opacity: 0.0
                    scale: 0.96
                    transformOrigin: Item.Center
                    transform: Translate { id: panelLift; y: Math.round(24 * lockSurface.s) }

                    Item {
                        id: panelClip
                        anchors.fill: parent
                        layer.enabled: true
                        layer.effect: MultiEffect { maskEnabled: true; maskSource: panelMask }

                        // Left matte base (trapezoid so the right pane stays transparent)
                        Shape {
                            anchors.fill: parent
                            layer.enabled: true; layer.samples: 4
                            ShapePath {
                                strokeColor: "transparent"; strokeWidth: 0
                                fillColor: Theme.panelBg; startX: 0; startY: 0
                                PathLine { x: lockSurface.topSplitX; y: 0 }
                                PathLine { x: lockSurface.bottomSplitX; y: lockSurface.panelH }
                                PathLine { x: 0; y: lockSurface.panelH }
                                PathLine { x: 0; y: 0 }
                            }
                        }

                        // Right xray pane: current wallpaper clipped to the trapezoid
                        Item {
                            id: rightXrayLayer
                            anchors.fill: parent
                            layer.enabled: true
                            layer.effect: MultiEffect { maskEnabled: true; maskSource: rightTrapMask }

                            Item {
                                x: lockSurface.bottomSplitX; y: 0
                                width: Math.max(0, lockSurface.panelW - lockSurface.bottomSplitX)
                                height: lockSurface.panelH
                                layer.enabled: true
                                layer.effect: MultiEffect {
                                    blurEnabled: true; blur: 0.25; blurMax: 16; autoPaddingEnabled: false
                                }
                                Image {
                                    anchors.fill: parent
                                    source: lockSurface.xrayWallpaperSource
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true; cache: true
                                }
                            }
                            Rectangle {
                                anchors.fill: parent
                                gradient: Gradient {
                                    GradientStop { position: 0.0; color: Qt.rgba(17 / 255, 17 / 255, 17 / 255, 0.56) }
                                    GradientStop { position: 0.55; color: Qt.rgba(17 / 255, 17 / 255, 17 / 255, 0.40) }
                                    GradientStop { position: 1.0; color: Qt.rgba(17 / 255, 17 / 255, 17 / 255, 0.34) }
                                }
                            }
                        }

                        // Right trapezoid mask (hidden, consumed by rightXrayLayer).
                        // Must be a sibling of rightXrayLayer (not a child) to avoid
                        // the MultiEffect self-referential blank-render bug.
                        Shape {
                            id: rightTrapMask
                            anchors.fill: parent
                            visible: false; layer.enabled: true; layer.smooth: true
                            ShapePath {
                                strokeColor: "transparent"; strokeWidth: 0
                                fillColor: "white"; startX: lockSurface.topSplitX; startY: 0
                                PathLine { x: lockSurface.panelW; y: 0 }
                                PathLine { x: lockSurface.panelW; y: lockSurface.panelH }
                                PathLine { x: lockSurface.bottomSplitX; y: lockSurface.panelH }
                                PathLine { x: lockSurface.topSplitX; y: 0 }
                            }
                        }

                        // Left pane: Bento dashboard (diagonal-hugging rows)
                        LockWeatherCard {
                            x: lockSurface.bentoPad; y: lockSurface.row1Y
                            width: lockSurface.row1W; height: lockSurface.row1H
                            s: lockSurface.s; cardRadius: lockSurface.cardRadius
                            rightInset: lockSurface.row1Inset; bottomRightInset: lockSurface.row1Inset
                        }

                        LockSystemCard {
                            x: lockSurface.bentoPad; y: lockSurface.row2Y
                            width: lockSurface.systemCardW; height: lockSurface.row2H
                            s: lockSurface.s
                        }

                        LockNotificationsCard {
                            x: lockSurface.bentoPad + lockSurface.systemCardW + lockSurface.bentoGap
                            y: lockSurface.row2Y
                            width: lockSurface.notifCardW; height: lockSurface.row2H
                            s: lockSurface.s; cardRadius: lockSurface.cardRadius
                            rightInset: lockSurface.row2Inset
                        }

                        LockMediaCard {
                            x: lockSurface.bentoPad; y: lockSurface.row3Y
                            width: lockSurface.row3W; height: lockSurface.row3H
                            s: lockSurface.s; cardRadius: lockSurface.cardRadius
                            rightInset: lockSurface.row3Inset
                            mediaPlayer: lockSurface.mediaPlayer; mediaTitle: lockSurface.mediaTitle
                            mediaArtist: lockSurface.mediaArtist; mediaStatus: lockSurface.mediaStatus
                        }

                        // Right pane: Auth stack
                        LockAuthPane {
                            x: lockSurface.rightCoreX; width: lockSurface.rightCoreW
                            anchors.verticalCenter: parent.verticalCenter
                            s: lockSurface.s
                            hourStr: lockSurface.hourStr; minStr: lockSurface.minStr
                            dateLabel: lockSurface.dateLabel
                            minuteColor: lockSurface.minuteColor; accentInk: lockSurface.accentInk
                            datePx: lockSurface.rightDatePx
                            fieldFocused: keyCapture.activeFocus
                            onRequestFocus: keyCapture.forceActiveFocus()
                        }
                    }

                    // Rounded panel mask (hidden, consumed by MultiEffect).
                    // Must be a sibling of panelClip (not a child) to avoid a
                    // self-referential layer texture cycle that blanks the panel.
                    Rectangle {
                        id: panelMask
                        anchors.fill: parent
                        radius: lockSurface.panelRadius
                        color: "white"
                        visible: false
                        layer.enabled: true
                        layer.smooth: true
                    }

                    // Subtle 1px outer hairline
                    Rectangle {
                        anchors.fill: parent
                        radius: lockSurface.panelRadius
                        color: "transparent"
                        border.width: 1
                        border.color: Qt.rgba(1, 1, 1, 0.12)
                        antialiasing: true
                        z: 10
                    }
                }

                Item {
                    id: keyCapture
                    focus: lockSurface.isPrimary
                    Keys.onPressed: (event) => LockService.handleKey(event)
                    Component.onCompleted: { if (lockSurface.isPrimary) keyCapture.forceActiveFocus(); }
                    onActiveFocusChanged: {
                        if (!activeFocus && lockSurface.isPrimary && LockService.locked && !LockService.unlocking)
                            keyCapture.forceActiveFocus();
                    }
                }
            }

            Connections {
                target: sessionLock
                function onUnlockingAnimChanged() {
                    if (sessionLock.unlockingAnim) {
                        panelArriveAnim.stop();
                        backdropArriveAnim.stop();
                        unlockAnim.restart();
                    }
                }
            }

            Connections {
                target: sessionLock
                function onLockedChanged() {
                    if (sessionLock.locked) {
                        surfaceRoot.startArrival();
                        if (lockSurface.isPrimary) {
                            keyCapture.forceActiveFocus();
                        }
                    }
                }
            }

            ParallelAnimation {
                id: backdropArriveAnim
                NumberAnimation { target: surfaceRoot; property: "backdropBlurLevel"; from: 0.0; to: 1.0; duration: 680; easing.type: Easing.InOutCubic }
                NumberAnimation { target: backdropScrim; property: "opacity"; from: 0.0; to: 1.0; duration: 600; easing.type: Easing.InOutCubic }
            }

            SequentialAnimation {
                id: panelArriveAnim
                PauseAnimation { duration: 70 }
                ParallelAnimation {
                    NumberAnimation { target: panelRoot; property: "opacity"; from: 0.0; to: 1.0; duration: 220; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.30, 0.04, 0.22, 1.0, 1.0, 1.0] }
                    NumberAnimation { target: panelLift; property: "y"; from: Math.round(24 * lockSurface.s); to: 0; duration: 740; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.14, 0.72, 0.24, 1.0, 1.0, 1.0] }
                    NumberAnimation { target: panelRoot; property: "scale"; from: 0.96; to: 1.0; duration: 740; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.14, 0.72, 0.24, 1.0, 1.0, 1.0] }
                }
            }

            ParallelAnimation {
                id: unlockAnim
                NumberAnimation { target: surfaceRoot; property: "backdropBlurLevel"; to: 0.0; duration: 460; easing.type: Easing.OutCubic }
                NumberAnimation { target: backdropScrim; property: "opacity"; to: 0.0; duration: 440; easing.type: Easing.OutCubic }
                NumberAnimation { target: panelRoot; property: "opacity"; to: 0.0; duration: 320; easing.type: Easing.OutCubic }
                NumberAnimation { target: panelRoot; property: "scale"; to: 0.97; duration: 320; easing.type: Easing.OutCubic }
                NumberAnimation { target: panelLift; property: "y"; to: Math.round(18 * lockSurface.s); duration: 320; easing.type: Easing.OutCubic }
            }
        }

        onIsPrimaryChanged: {
            if (isPrimary && sessionLock.locked && !sessionLock.unlockingAnim) {
                surfaceRoot.startArrival();
                keyCapture.forceActiveFocus();
            }
        }

        Component.onCompleted: {
            if (sessionLock.locked) {
                surfaceRoot.startArrival();
                if (isPrimary) {
                    keyCapture.forceActiveFocus();
                }
            }
        }
    }
}
