pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Mpris
import "../services"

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
        if (locked) engageTelemetry();
        else releaseTelemetry();
    }

    Component.onCompleted: {
        if (locked) engageTelemetry();
    }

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

        function onLockRequested() {
            sessionLock.locked = true;
        }

        function onUnlockRequested() {
            if (sessionLock.unlockingAnim) return;
            sessionLock.unlockingAnim = true;
            LockService.unlocking = true;
            sessionLock.unlockTimer.restart();
        }
    }

    property var unlockTimer: Timer {
        interval: 280
        repeat: false
        onTriggered: {
            sessionLock.unlockingAnim = false;
            LockService.finishUnlock();
            sessionLock.locked = false;
        }
    }

    component TrapCard: Shape {
        id: trapCard
        property real topRightInset: 0
        property real bottomRightInset: 0
        property real cardRadius: 18
        property color fillColor: Theme.cardBg

        readonly property real _trX: Math.max(0, width - topRightInset)
        readonly property real _brX: Math.max(0, width - bottomRightInset)
        readonly property real _maxInset: Math.max(0, Math.max(topRightInset, bottomRightInset))
        readonly property real _r: Math.max(0, Math.min(
            cardRadius,
            Math.min(width, height) / 2,
            Math.max(0, width - _maxInset) / 2))

        layer.enabled: true
        layer.samples: 4
        asynchronous: false

        ShapePath {
            strokeColor: "transparent"
            strokeWidth: 0
            fillColor: trapCard.fillColor

            PathMove { x: trapCard._r; y: 0 }
            PathLine { x: Math.max(trapCard._r, trapCard._trX - trapCard._r); y: 0 }
            PathQuad { x: trapCard._trX; y: trapCard._r; controlX: trapCard._trX; controlY: 0 }
            PathLine { x: trapCard._brX; y: trapCard.height - trapCard._r }
            PathQuad { x: Math.max(0, trapCard._brX - trapCard._r); y: trapCard.height; controlX: trapCard._brX; controlY: trapCard.height }
            PathLine { x: trapCard._r; y: trapCard.height }
            PathQuad { x: 0; y: trapCard.height - trapCard._r; controlX: 0; controlY: trapCard.height }
            PathLine { x: 0; y: trapCard._r }
            PathQuad { x: trapCard._r; y: 0; controlX: 0; controlY: 0 }
        }
    }

    WlSessionLockSurface {
        id: lockSurface

        readonly property bool isPrimary: {
            const screens = Quickshell.screens || [];
            let target = screens.length > 0 ? screens[0] : null;
            for (let i = 0; i < screens.length; i++) {
                if (screens[i] && screens[i].name === "DP-1") {
                    target = screens[i];
                    break;
                }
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
        readonly property real rightInsetTopX: dividerXAt(bentoPad) + bentoPad
        readonly property real rightInsetBotX: dividerXAt(panelH - bentoPad) + bentoPad
        readonly property real rightInsetSlant: Math.max(0, rightInsetTopX - rightInsetBotX)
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
        readonly property var forecastItems: {
            const f = WeatherService.forecast;
            return f && f.length > 0 ? f.slice(0, Math.min(2, f.length)) : [];
        }
        readonly property int forecastCount: forecastItems.length
        readonly property real cardRadius: Math.round(Theme.radiusPanel * s)
        readonly property real cardPad: Math.round(22 * s)
        readonly property real gapXS: Math.round(Theme.spaceXS * s)
        readonly property real gapSM: Math.round(Theme.spaceSM * s)
        readonly property real gapMD: Math.round(Theme.spaceMD * s)
        readonly property real gapLG: Math.round(Theme.spaceLG * s)

        readonly property real captionPx: Math.max(12, Math.round(Theme.fontCaption * s))
        readonly property real bodyPx: Math.max(12, Math.round(Theme.fontBody * s))
        readonly property real subtitlePx: Math.max(12, Math.round(Theme.fontSubtitle * s))
        readonly property real clockPx: Math.max(12, Math.round(108 * s))
        readonly property real headingPx: Math.max(12, Math.round(14 * s))

        readonly property real weatherIconPx: Math.round(80 * s)
        readonly property real heroTempPx: Math.round(74 * s)
        readonly property real weatherDescPx: Math.round(28 * s)
        readonly property real weatherStatsPx: Math.max(12, Math.round(16 * s))
        readonly property real weatherMaxMinPx: Math.max(12, Math.round(15 * s))
        readonly property real weatherMetricPx: Math.max(12, Math.round(14 * s))
        readonly property real weatherCityPx: Math.max(12, Math.round(14 * s))
        readonly property real forecastTileH: Math.round(84 * s)
        readonly property real forecastDayPx: Math.max(12, Math.round(16 * s))
        readonly property real forecastIconPx: Math.round(34 * s)
        readonly property real forecastMaxPx: Math.max(12, Math.round(20 * s))
        readonly property real forecastMinPx: Math.max(12, Math.round(16 * s))
        readonly property real forecastRainPx: Math.max(12, Math.round(15 * s))

        readonly property real gaugeSize: Math.round(124 * s)
        readonly property real gaugeThickness: Math.max(6, Math.round(11 * s))
        readonly property real gaugeNumeralPx: Math.round(28 * s)
        readonly property real metricLabelPx: Math.max(12, Math.round(14 * s))
        readonly property real metricSubPx: Math.max(12, Math.round(14 * s))

        readonly property real notifCountPx: Math.round(84 * s)
        readonly property real notifUnitPx: Math.max(12, Math.round(18 * s))
        readonly property real notifFooterPx: Math.max(12, Math.round(15 * s))

        readonly property real mediaIconTileSize: Math.round(96 * s)
        readonly property real mediaIconGlyphPx: Math.round(42 * s)
        readonly property real mediaTitlePx: Math.round(26 * s)
        readonly property real mediaArtistPx: Math.max(12, Math.round(17 * s))
        readonly property real mediaPrevSize: Math.round(46 * s)
        readonly property real mediaPlaySize: Math.round(58 * s)
        readonly property real mediaNextSize: Math.round(46 * s)

        readonly property string hourStr: timeParts.length > 0 ? timeParts[0] : "--"
        readonly property string minStr: timeParts.length > 1 ? timeParts[1] : "--"
        readonly property var timeParts: (TimeService.shortTime || "").split(":")
        readonly property real hourPx: Math.round(108 * s)
        readonly property real colonPx: Math.round(90 * s)
        readonly property real minutePx: Math.round(108 * s)
        readonly property color minuteColor: Theme.contrastRatio(Theme.accent, Theme.panelBgSoft) >= 3.0
            ? Theme.accent
            : Theme.fgSoft
        readonly property color accentInk: Theme.contrastRatio(Theme.accent, "#111111")
            >= Theme.contrastRatio(Theme.accent, "#ffffff")
            ? "#111111"
            : "#ffffff"
        readonly property real datePx: Math.max(12, Math.round(17 * s))
        readonly property real rightDatePx: Math.max(12, Math.round(21 * s))

        readonly property real avatarSize: Math.round(116 * s)
        readonly property real avatarRadius: Math.round(22 * s)
        readonly property real avatarGlyphPx: Math.round(48 * s)
        readonly property real plateWidth: Math.round(440 * s)
        readonly property real plateHeight: Math.round(60 * s)
        readonly property real plateRadius: plateHeight / 2
        readonly property real errorSlotHeight: Math.max(24, Math.round(24 * s))
        readonly property real errorPx: Math.max(12, Math.round(14 * s))
        readonly property real dotSize: Math.round(12 * s)
        readonly property real dotSpacing: Math.round(10 * s)
        readonly property real submitSize: Math.round(44 * s)
        readonly property real leadingIconPx: Math.max(12, Math.round(19 * s))
        readonly property real fieldTextPx: Math.max(12, Math.round(16 * s))
        readonly property real meterHeight: Math.max(2, Math.round(4 * s))
        readonly property real meterRadius: Math.max(1, Math.round(2 * s))

        readonly property var mediaPlayer: {
            let players = Mpris.players ? Mpris.players.values : null;
            if (!players || players.length === 0) return null;
            for (let i = 0; i < players.length; i++) {
                const playing = players[i];
                if (playing && playing.isPlaying && playing.trackTitle && playing.trackTitle.length > 0) {
                    return playing;
                }
            }
            for (let j = 0; j < players.length; j++) {
                const candidate = players[j];
                if (candidate && candidate.trackTitle && candidate.trackTitle.length > 0) {
                    return candidate;
                }
            }
            return null;
        }

        readonly property string mediaTitle: mediaPlayer && mediaPlayer.trackTitle ? mediaPlayer.trackTitle : ""
        readonly property string mediaArtist: mediaPlayer && mediaPlayer.trackArtist ? mediaPlayer.trackArtist : ""
        readonly property string mediaStatus: mediaTitle.length > 0
            ? (mediaPlayer && mediaPlayer.isPlaying ? "PLAYING" : "PAUSED")
            : "IDLE"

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

        color: Theme.panelBg

        Item {
            id: surfaceRoot
            anchors.fill: parent
            property real backdropBlurLevel: 1.0

            // ── Full-screen blurred backdrop (primary and secondary) ────────
            Rectangle {
                anchors.fill: parent
                color: Theme.panelBg
            }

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
                opacity: 1
            }

            // ── Secondary monitor: quiet clock + date over blurred backdrop ──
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
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.max(12, Math.round(56 * lockSurface.s))
                        font.weight: Font.Bold
                    }

                    Text {
                        id: secondaryDate
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: lockSurface.dateLabel
                        color: Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: lockSurface.datePx
                        font.weight: Font.DemiBold
                        font.letterSpacing: 2.4
                    }
                }
            }

            // ── Primary monitor floating panel ──────────────────────────────
            Item {
                id: primaryOverlay
                anchors.fill: parent
                visible: lockSurface.isPrimary

                Item {
                    id: panelRoot
                    width: lockSurface.panelW
                    height: lockSurface.panelH
                    anchors.centerIn: parent
                    opacity: 1
                    scale: 1.0
                    transformOrigin: Item.Center

                    transform: Translate {
                        id: panelLift
                        y: 0
                    }

                    Item {
                        id: panelClip
                        anchors.fill: parent
                        layer.enabled: true
                        layer.effect: MultiEffect {
                            maskEnabled: true
                            maskSource: panelMask
                        }

                        // Left matte base (trapezoid so the right pane stays transparent)
                        Shape {
                            anchors.fill: parent
                            layer.enabled: true
                            layer.samples: 4

                            ShapePath {
                                strokeColor: "transparent"
                                strokeWidth: 0
                                fillColor: Theme.panelBg
                                startX: 0
                                startY: 0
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
                            layer.effect: MultiEffect {
                                maskEnabled: true
                                maskSource: rightTrapMask
                            }

                            Item {
                                x: lockSurface.bottomSplitX
                                y: 0
                                width: Math.max(0, lockSurface.panelW - lockSurface.bottomSplitX)
                                height: lockSurface.panelH
                                layer.enabled: true
                                layer.effect: MultiEffect {
                                    blurEnabled: true
                                    blur: 0.25
                                    blurMax: 16
                                    autoPaddingEnabled: false
                                }

                                Image {
                                    anchors.fill: parent
                                    source: lockSurface.xrayWallpaperSource
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                    cache: true
                                }
                            }

                            Rectangle {
                                anchors.fill: parent
                                color: Qt.rgba(17 / 255, 17 / 255, 17 / 255, 0.36)
                            }
                        }

                        // Right trapezoid mask (hidden, consumed by rightXrayLayer).
                        // Must be a sibling of rightXrayLayer (not a child) to avoid
                        // the MultiEffect self-referential blank-render bug.
                        Shape {
                            id: rightTrapMask
                            anchors.fill: parent
                            visible: false
                            layer.enabled: true
                            layer.smooth: true

                            ShapePath {
                                strokeColor: "transparent"
                                strokeWidth: 0
                                fillColor: "white"
                                startX: lockSurface.topSplitX
                                startY: 0
                                PathLine { x: lockSurface.panelW; y: 0 }
                                PathLine { x: lockSurface.panelW; y: lockSurface.panelH }
                                PathLine { x: lockSurface.bottomSplitX; y: lockSurface.panelH }
                                PathLine { x: lockSurface.topSplitX; y: 0 }
                            }
                        }

                        // ── Left pane: Bento dashboard (diagonal-hugging rows) ──
                        // Row 1: WEATHER (TrapCard hugging diagonal)
                        TrapCard {
                            id: weatherCard
                            x: lockSurface.bentoPad
                            y: lockSurface.row1Y
                            width: lockSurface.row1W
                            height: lockSurface.row1H
                            cardRadius: lockSurface.cardRadius
                            fillColor: Theme.cardBg
                            topRightInset: 0
                            bottomRightInset: lockSurface.row1Inset

                            // Header: heading left + location pill / max-min stack right
                            Item {
                                id: weatherHeader
                                anchors.top: parent.top
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.topMargin: lockSurface.cardPad
                                anchors.leftMargin: lockSurface.cardPad
                                anchors.rightMargin: lockSurface.cardPad + lockSurface.row1Inset
                                height: Math.max(44, Math.round(54 * lockSurface.s))

                                Row {
                                    anchors.left: parent.left
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: Math.round(6 * lockSurface.s)

                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: "󰖐"
                                        color: Theme.accent
                                        opacity: 0.85
                                        font.family: Theme.fontFamily
                                        font.pixelSize: lockSurface.headingPx
                                    }

                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: "WEATHER"
                                        color: Theme.subtextDim
                                        font.family: Theme.fontFamily
                                        font.pixelSize: lockSurface.headingPx
                                        font.weight: Font.Bold
                                        font.letterSpacing: 1.6
                                    }
                                }

                                Rectangle {
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: weatherCityRow.implicitWidth + Math.round(20 * lockSurface.s)
                                    height: Math.max(22, Math.round(28 * lockSurface.s))
                                    radius: height / 2
                                    color: Theme.cardInset

                                    Row {
                                        id: weatherCityRow
                                        anchors.centerIn: parent
                                        spacing: Math.round(5 * lockSurface.s)

                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: "󰍎"
                                            color: Theme.accent
                                            font.family: Theme.fontFamily
                                            font.pixelSize: lockSurface.weatherCityPx
                                        }

                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: WeatherService.currentRomaji
                                            color: Theme.fgSoft
                                            font.family: Theme.fontFamily
                                            font.pixelSize: lockSurface.weatherCityPx
                                            font.weight: Font.Bold
                                        }
                                    }
                                }
                            }

                            // Hero: icon + condition left, temp + max/min right
                            Item {
                                id: weatherHero
                                anchors.top: weatherHeader.bottom
                                anchors.topMargin: lockSurface.gapSM
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.leftMargin: lockSurface.cardPad
                                anchors.rightMargin: lockSurface.cardPad + lockSurface.row1Inset
                                height: Math.round(96 * lockSurface.s)

                                Row {
                                    id: weatherHeroLeft
                                    anchors.left: parent.left
                                    anchors.right: weatherHeroRight.left
                                    anchors.rightMargin: lockSurface.gapSM
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: lockSurface.gapSM

                                    Text {
                                        id: weatherHeroIcon
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: WeatherService.icon
                                        color: Theme.accent
                                        font.family: Theme.fontFamily
                                        font.pixelSize: lockSurface.weatherIconPx
                                    }

                                    Text {
                                        anchors.bottom: weatherHeroIcon.bottom
                                        anchors.bottomMargin: Math.round(18 * lockSurface.s)
                                        width: Math.max(0, weatherHeroLeft.width - weatherHeroIcon.implicitWidth
                                            - weatherHeroLeft.spacing)
                                        elide: Text.ElideRight
                                        text: WeatherService.desc
                                        color: Theme.fgSoft
                                        font.family: Theme.fontFamily
                                        font.pixelSize: lockSurface.weatherDescPx
                                        font.weight: Font.Bold
                                    }
                                }

                                Row {
                                    id: weatherHeroRight
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: Math.round(16 * lockSurface.s)

                                    Text {
                                        id: weatherHeroTemp
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: WeatherService.temp
                                        color: Theme.fgSoft
                                        font.family: Theme.fontFamily
                                        font.pixelSize: lockSurface.heroTempPx
                                        font.weight: Font.Bold
                                    }

                                    Item {
                                        id: weatherMaxMinBox
                                        width: Math.max(maxText.implicitWidth, minText.implicitWidth)
                                        height: Math.round(56 * lockSurface.s)
                                        anchors.bottom: weatherHeroTemp.bottom
                                        anchors.bottomMargin: Math.round(18 * lockSurface.s)

                                        Text {
                                            id: maxText
                                            anchors.top: parent.top
                                            anchors.right: parent.right
                                            text: "↑ " + WeatherService.maxTemp
                                            color: Theme.fgSoft
                                            font.family: Theme.fontFamily
                                            font.pixelSize: lockSurface.weatherMaxMinPx
                                            font.weight: Font.Bold
                                        }

                                        Text {
                                            id: minText
                                            anchors.bottom: parent.bottom
                                            anchors.right: parent.right
                                            text: "↓ " + WeatherService.minTemp
                                            color: Theme.subtextDim
                                            font.family: Theme.fontFamily
                                            font.pixelSize: lockSurface.weatherMaxMinPx
                                            font.weight: Font.Bold
                                        }
                                    }
                                }
                            }

                            // Today's metrics: 3 equal pills (rain / wind / humidity)
                            Row {
                                id: weatherMetricsRow
                                anchors.top: weatherHero.bottom
                                anchors.topMargin: lockSurface.gapSM
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.leftMargin: lockSurface.cardPad
                                anchors.rightMargin: lockSurface.cardPad + lockSurface.row1Inset
                                height: Math.round(34 * lockSurface.s)
                                spacing: lockSurface.gapSM

                                Repeater {
                                    model: 3
                                    delegate: Rectangle {
                                        id: weatherMetricPill
                                        required property int index
                                        width: Math.max(0, Math.round(
                                            (weatherMetricsRow.width - weatherMetricsRow.spacing * 2) / 3))
                                        height: weatherMetricsRow.height
                                        radius: Math.round(10 * lockSurface.s)
                                        color: Theme.cardInset
                                        border.width: 0

                                        Row {
                                            anchors.centerIn: parent
                                            spacing: Math.round(6 * lockSurface.s)

                                            Text {
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: weatherMetricPill.index === 0
                                                    ? "󰖖"
                                                    : (weatherMetricPill.index === 1 ? "󰖝" : "󰖌")
                                                color: Theme.accent
                                                font.family: Theme.fontFamily
                                                font.pixelSize: lockSurface.weatherMetricPx
                                            }

                                            Text {
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: weatherMetricPill.index === 0
                                                    ? WeatherService.rainChance
                                                    : (weatherMetricPill.index === 1
                                                        ? WeatherService.wind
                                                        : WeatherService.humidity)
                                                color: Theme.fgSoft
                                                font.family: Theme.fontFamily
                                                font.pixelSize: lockSurface.weatherMetricPx
                                                font.weight: Font.Bold
                                            }
                                        }
                                    }
                                }
                            }

                            // Bottom: 2-day forecast tiles pinned to card bottom
                            Row {
                                id: forecastRow
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                anchors.leftMargin: lockSurface.cardPad
                                anchors.rightMargin: lockSurface.cardPad + lockSurface.row1Inset
                                anchors.bottomMargin: lockSurface.cardPad
                                height: lockSurface.forecastTileH
                                spacing: lockSurface.gapSM
                                visible: (lockSurface.forecastCount > 0
                                    && (weatherCard.height - (weatherMetricsRow.y + weatherMetricsRow.height)
                                        - lockSurface.cardPad) >= Math.round(52 * lockSurface.s))

                                Repeater {
                                    model: lockSurface.forecastItems
                                    delegate: Rectangle {
                                        id: forecastTile
                                        required property var modelData
                                        width: Math.max(0, Math.round(
                                            (forecastRow.width - forecastRow.spacing * (lockSurface.forecastCount - 1))
                                            / Math.max(1, lockSurface.forecastCount)))
                                        height: forecastRow.height
                                        radius: Math.round(12 * lockSurface.s)
                                        color: Theme.cardInset

                                        Item {
                                            anchors.fill: parent
                                            anchors.margins: Math.round(14 * lockSurface.s)

                                            Text {
                                                anchors.left: parent.left
                                                anchors.top: parent.top
                                                text: forecastTile.modelData.day
                                                color: Theme.fgSoft
                                                font.family: Theme.fontFamily
                                                font.pixelSize: lockSurface.forecastDayPx
                                                font.weight: Font.Bold
                                            }

                                            Text {
                                                anchors.right: parent.right
                                                anchors.top: parent.top
                                                text: forecastTile.modelData.icon
                                                color: Theme.accent
                                                font.family: Theme.fontFamily
                                                font.pixelSize: lockSurface.forecastIconPx
                                            }

                                            Row {
                                                anchors.left: parent.left
                                                anchors.bottom: parent.bottom
                                                spacing: Math.round(4 * lockSurface.s)

                                                Text {
                                                    text: forecastTile.modelData.max
                                                    color: Theme.fgSoft
                                                    font.family: Theme.fontFamily
                                                    font.pixelSize: lockSurface.forecastMaxPx
                                                    font.weight: Font.Bold
                                                    font.features: ({ "tnum": 1 })
                                                }

                                                Text {
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    text: "/"
                                                    color: Theme.subtextDim
                                                    font.family: Theme.fontFamily
                                                    font.pixelSize: lockSurface.forecastMinPx
                                                }

                                                Text {
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    text: forecastTile.modelData.min
                                                    color: Theme.subtextDim
                                                    font.family: Theme.fontFamily
                                                    font.pixelSize: lockSurface.forecastMinPx
                                                    font.features: ({ "tnum": 1 })
                                                }
                                            }

                                            Row {
                                                anchors.right: parent.right
                                                anchors.bottom: parent.bottom
                                                spacing: Math.round(3 * lockSurface.s)

                                                Text {
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    text: "󰖖"
                                                    color: Theme.accent
                                                    font.family: Theme.fontFamily
                                                    font.pixelSize: lockSurface.forecastRainPx
                                                }

                                                Text {
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    text: forecastTile.modelData.rainChance
                                                    color: Theme.subtextDim
                                                    font.family: Theme.fontFamily
                                                    font.pixelSize: lockSurface.forecastRainPx
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // Row 2 Left: SYSTEM with 270° arc gauges (flat card)
                        Rectangle {
                            id: systemCard
                            x: lockSurface.bentoPad
                            y: lockSurface.row2Y
                            width: lockSurface.systemCardW
                            height: lockSurface.row2H
                            radius: lockSurface.cardRadius
                            color: Theme.cardBg
                            border.width: 0
                            clip: true

                            Item {
                                id: systemHeader
                                anchors.top: parent.top
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.topMargin: lockSurface.cardPad
                                anchors.leftMargin: lockSurface.cardPad
                                anchors.rightMargin: lockSurface.cardPad
                                height: Math.max(24, Math.round(28 * lockSurface.s))

                                Text {
                                    id: systemHeading
                                    anchors.left: parent.left
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "SYSTEM"
                                    color: Theme.subtextDim
                                    font.family: Theme.fontFamily
                                    font.pixelSize: lockSurface.headingPx
                                    font.weight: Font.Bold
                                    font.letterSpacing: 1.6
                                }

                                Text {
                                    anchors.right: parent.right
                                    anchors.left: systemHeading.right
                                    anchors.leftMargin: lockSurface.gapSM
                                    anchors.verticalCenter: parent.verticalCenter
                                    horizontalAlignment: Text.AlignRight
                                    elide: Text.ElideRight
                                    text: SystemTelemetryService.distroName
                                        + (SystemTelemetryService.uptimeText
                                            ? " • UP " + SystemTelemetryService.uptimeText
                                            : "")
                                    color: Theme.subtextDim
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Math.max(12, Math.round(14 * lockSurface.s))
                                }
                            }

                            Row {
                                id: systemColumns
                                anchors.top: systemHeader.bottom
                                anchors.bottom: parent.bottom
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.topMargin: lockSurface.gapSM
                                anchors.bottomMargin: lockSurface.cardPad
                                anchors.leftMargin: lockSurface.cardPad
                                anchors.rightMargin: lockSurface.cardPad
                                spacing: lockSurface.gapMD

                                Repeater {
                                    model: 3
                                    delegate: Item {
                                        id: systemMetric
                                        required property int index
                                        readonly property real metricValue: index === 0
                                            ? SystemTelemetryService.cpuPercent
                                            : (index === 1
                                                ? (SystemTelemetryService.hasGpu
                                                    ? SystemTelemetryService.gpuPercent
                                                    : 0)
                                                : SystemTelemetryService.memPercent)
                                        readonly property color metricColor: metricValue >= 85
                                            ? Theme.tempHot
                                            : (metricValue >= 70 ? Theme.warning : Theme.accent)
                                        readonly property string metricLabel: index === 0
                                            ? "󰻠 CPU"
                                            : (index === 1 ? "󰢮 GPU" : "󰍛 MEM")
                                        readonly property string metricSub: index === 0
                                            ? (SystemTelemetryService.cpuTempC > 0
                                                ? SystemTelemetryService.cpuTempC + "°C"
                                                : SystemTelemetryService.cpuFreqMhz + " MHz")
                                            : (index === 1
                                                ? (SystemTelemetryService.hasGpu
                                                    ? (SystemTelemetryService.gpuTempC > 0
                                                        ? SystemTelemetryService.gpuTempC + "°C"
                                                        : SystemTelemetryService.gpuVramUsedGb.toFixed(1) + " GB")
                                                    : "N/A")
                                                : (SystemTelemetryService.memTotalGb > 0
                                                    ? SystemTelemetryService.memUsedGb.toFixed(1)
                                                        + "/" + SystemTelemetryService.memTotalGb.toFixed(0) + " GB"
                                                    : "--"))
                                        readonly property real gaugeSize: Math.max(36, Math.min(
                                            lockSurface.gaugeSize,
                                            width,
                                            Math.max(36, height - Math.round(58 * lockSurface.s))))

                                        width: Math.max(0, Math.round(
                                            (systemColumns.width - systemColumns.spacing * 2) / 3))
                                        height: systemColumns.height

                                        Column {
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            anchors.verticalCenter: parent.verticalCenter
                                            spacing: Math.round(6 * lockSurface.s)

                                            Canvas {
                                                id: gaugeCanvas
                                                width: systemMetric.gaugeSize
                                                height: systemMetric.gaugeSize
                                                property real value: systemMetric.metricValue
                                                property color arcColor: systemMetric.metricColor
                                                property real thickness: lockSurface.gaugeThickness
                                                renderStrategy: Canvas.Cooperative

                                                onValueChanged: gaugeCanvas.requestPaint()
                                                onArcColorChanged: gaugeCanvas.requestPaint()
                                                Connections {
                                                    target: SystemTelemetryService
                                                    function onCpuPercentChanged() { gaugeCanvas.requestPaint(); }
                                                    function onGpuPercentChanged() { gaugeCanvas.requestPaint(); }
                                                    function onMemPercentChanged() { gaugeCanvas.requestPaint(); }
                                                }
                                                Connections {
                                                    target: Theme
                                                    function onAccentChanged() { gaugeCanvas.requestPaint(); }
                                                }
                                                onThicknessChanged: gaugeCanvas.requestPaint()
                                                onWidthChanged: gaugeCanvas.requestPaint()
                                                onHeightChanged: gaugeCanvas.requestPaint()
                                                onVisibleChanged: {
                                                    if (visible) gaugeCanvas.requestPaint();
                                                }

                                                onPaint: {
                                                    var ctx = getContext("2d");
                                                    ctx.clearRect(0, 0, width, height);
                                                    if (width <= 0 || height <= 0) return;

                                                    var cx = width / 2;
                                                    var cy = height / 2;
                                                    var radius = Math.max(0, Math.min(width, height) / 2 - thickness / 2 - 1);
                                                    var start = Math.PI * 0.75;
                                                    var sweep = Math.PI * 1.5;

                                                    ctx.lineWidth = thickness;
                                                    ctx.lineCap = "round";

                                                    ctx.strokeStyle = "rgba(255,255,255,0.08)";
                                                    ctx.beginPath();
                                                    ctx.arc(cx, cy, radius, start, start + sweep);
                                                    ctx.stroke();

                                                    var v = Math.max(0, Math.min(100, value)) / 100;
                                                    if (v > 0.002) {
                                                        ctx.strokeStyle = String(arcColor);
                                                        ctx.beginPath();
                                                        ctx.arc(cx, cy, radius, start, start + sweep * v);
                                                        ctx.stroke();
                                                    }
                                                }

                                                Text {
                                                    anchors.centerIn: parent
                                                    text: Math.round(gaugeCanvas.value) + "%"
                                                    color: Theme.fgSoft
                                                    font.family: Theme.fontFamily
                                                    font.pixelSize: lockSurface.gaugeNumeralPx
                                                    font.weight: Font.Bold
                                                    font.features: ({ "tnum": 1 })
                                                }
                                            }

                                            Text {
                                                anchors.horizontalCenter: parent.horizontalCenter
                                                text: systemMetric.metricLabel
                                                color: Theme.fgSoft
                                                font.family: Theme.fontFamily
                                                font.pixelSize: lockSurface.metricLabelPx
                                                font.weight: Font.Bold
                                                font.letterSpacing: 1.2
                                            }

                                            Text {
                                                anchors.horizontalCenter: parent.horizontalCenter
                                                text: systemMetric.metricSub
                                                color: Theme.subtextDim
                                                font.family: Theme.fontFamily
                                                font.pixelSize: lockSurface.metricSubPx
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // Row 2 Right: NOTIFICATIONS (TrapCard, privacy-safe count-only)
                        TrapCard {
                            id: notificationCard
                            x: lockSurface.bentoPad + lockSurface.systemCardW + lockSurface.bentoGap
                            y: lockSurface.row2Y
                            width: lockSurface.notifCardW
                            height: lockSurface.row2H
                            cardRadius: lockSurface.cardRadius
                            fillColor: Theme.cardBg
                            topRightInset: 0
                            bottomRightInset: lockSurface.row2Inset

                            Item {
                                id: notifHeader
                                anchors.top: parent.top
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.topMargin: lockSurface.cardPad
                                anchors.leftMargin: lockSurface.cardPad
                                anchors.rightMargin: lockSurface.cardPad + lockSurface.row2Inset
                                height: Math.max(24, Math.round(28 * lockSurface.s))

                                Row {
                                    anchors.left: parent.left
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: Math.round(6 * lockSurface.s)

                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: NotificationService.isDnd ? "󰂛" : "󰂚"
                                        color: NotificationService.isDnd ? Theme.accent : Theme.subtextDim
                                        font.family: Theme.fontFamily
                                        font.pixelSize: lockSurface.headingPx
                                    }

                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: "NOTIFICATIONS"
                                        color: Theme.subtextDim
                                        font.family: Theme.fontFamily
                                        font.pixelSize: lockSurface.headingPx
                                        font.weight: Font.Bold
                                        font.letterSpacing: 1.6
                                    }
                                }

                                Rectangle {
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: NotificationService.isDnd
                                    width: dndText.implicitWidth + Math.round(20 * lockSurface.s)
                                    height: Math.max(24, Math.round(28 * lockSurface.s))
                                    radius: height / 2
                                    color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.18)

                                    Text {
                                        id: dndText
                                        anchors.centerIn: parent
                                        text: "DND"
                                        color: Theme.accent
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Math.max(12, Math.round(13 * lockSurface.s))
                                        font.weight: Font.Bold
                                        font.letterSpacing: 1.2
                                    }
                                }
                            }

                            Item {
                                id: notifBody
                                anchors.top: notifHeader.bottom
                                anchors.topMargin: lockSurface.gapMD
                                anchors.bottom: notifFooter.top
                                anchors.bottomMargin: lockSurface.gapSM
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.leftMargin: lockSurface.cardPad
                                anchors.rightMargin: lockSurface.cardPad + lockSurface.row2Inset

                                Item {
                                    id: notifHero
                                    anchors.left: parent.left
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: notifCountText.implicitWidth + lockSurface.gapSM
                                        + notifUnitText.implicitWidth
                                    height: notifCountText.implicitHeight

                                    Text {
                                        id: notifCountText
                                        anchors.left: parent.left
                                        anchors.top: parent.top
                                        text: NotificationService.unreadCount
                                        color: Theme.fgSoft
                                        font.family: Theme.fontFamily
                                        font.pixelSize: lockSurface.notifCountPx
                                        font.weight: Font.Bold
                                        font.features: ({ "tnum": 1 })
                                    }

                                    Text {
                                        id: notifUnitText
                                        anchors.left: notifCountText.right
                                        anchors.leftMargin: lockSurface.gapSM
                                        anchors.baseline: notifCountText.baseline
                                        text: "unread"
                                        color: Theme.subtextDim
                                        font.family: Theme.fontFamily
                                        font.pixelSize: lockSurface.notifUnitPx
                                    }
                                }

                                Column {
                                    id: notifPills
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: Math.round(6 * lockSurface.s)

                                    Rectangle {
                                        anchors.right: parent.right
                                        width: notifTotalText.implicitWidth + Math.round(20 * lockSurface.s)
                                        height: Math.max(24, Math.round(28 * lockSurface.s))
                                        radius: Math.round(10 * lockSurface.s)
                                        color: Theme.cardInset

                                        Text {
                                            id: notifTotalText
                                            anchors.centerIn: parent
                                            text: "󰆉  " + (NotificationService.history
                                                ? NotificationService.history.length : 0) + " total"
                                            color: Theme.fgSoft
                                            font.family: Theme.fontFamily
                                            font.pixelSize: lockSurface.notifFooterPx
                                            font.weight: Font.Bold
                                        }
                                    }

                                    Rectangle {
                                        anchors.right: parent.right
                                        width: notifModeText.implicitWidth + Math.round(20 * lockSurface.s)
                                        height: Math.max(24, Math.round(28 * lockSurface.s))
                                        radius: Math.round(10 * lockSurface.s)
                                        color: Theme.cardInset

                                        Text {
                                            id: notifModeText
                                            anchors.centerIn: parent
                                            text: NotificationService.isDnd
                                                ? "󰂛  Muted (DND)"
                                                : "󰂚  Alerts On"
                                            color: NotificationService.isDnd
                                                ? Theme.accent
                                                : Theme.fgSoft
                                            font.family: Theme.fontFamily
                                            font.pixelSize: lockSurface.notifFooterPx
                                            font.weight: Font.Bold
                                        }
                                    }
                                }
                            }

                            Text {
                                id: notifFooter
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                anchors.leftMargin: lockSurface.cardPad
                                anchors.rightMargin: lockSurface.cardPad + lockSurface.row2Inset
                                anchors.bottomMargin: lockSurface.cardPad
                                elide: Text.ElideRight
                                text: NotificationService.unreadCount > 0
                                    ? "Unlock to view"
                                    : "All clear"
                                color: Theme.subtextDim
                                font.family: Theme.fontFamily
                                font.pixelSize: lockSurface.notifFooterPx
                            }
                        }

                        // Row 3: MEDIA (TrapCard hugging diagonal)
                        TrapCard {
                            id: mediaCard
                            x: lockSurface.bentoPad
                            y: lockSurface.row3Y
                            width: lockSurface.row3W
                            height: lockSurface.row3H
                            cardRadius: lockSurface.cardRadius
                            fillColor: Theme.cardBg
                            topRightInset: 0
                            bottomRightInset: lockSurface.row3Inset

                            Item {
                                id: mediaHeader
                                anchors.top: parent.top
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.topMargin: lockSurface.cardPad
                                anchors.leftMargin: lockSurface.cardPad
                                anchors.rightMargin: lockSurface.cardPad + lockSurface.row3Inset
                                height: Math.max(24, Math.round(28 * lockSurface.s))

                                Text {
                                    anchors.left: parent.left
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "MEDIA"
                                    color: Theme.subtextDim
                                    font.family: Theme.fontFamily
                                    font.pixelSize: lockSurface.headingPx
                                    font.weight: Font.Bold
                                    font.letterSpacing: 1.6
                                }

                                Rectangle {
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: mediaStatusText.implicitWidth + Math.round(20 * lockSurface.s)
                                    height: Math.max(24, Math.round(28 * lockSurface.s))
                                    radius: height / 2
                                    color: lockSurface.mediaStatus === "PLAYING"
                                        ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.18)
                                        : Theme.cardInset

                                    Text {
                                        id: mediaStatusText
                                        anchors.centerIn: parent
                                        text: lockSurface.mediaStatus
                                        color: lockSurface.mediaStatus === "PLAYING"
                                            ? Theme.accent
                                            : Theme.subtextDim
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Math.max(12, Math.round(13 * lockSurface.s))
                                        font.weight: Font.Bold
                                        font.letterSpacing: 1.2
                                    }
                                }
                            }

                            Item {
                                id: mediaMain
                                anchors.top: mediaHeader.bottom
                                anchors.bottom: parent.bottom
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.topMargin: lockSurface.gapSM
                                anchors.bottomMargin: lockSurface.cardPad
                                anchors.leftMargin: lockSurface.cardPad
                                anchors.rightMargin: lockSurface.cardPad + lockSurface.row3Inset

                                Rectangle {
                                    id: mediaIconTile
                                    anchors.left: parent.left
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: lockSurface.mediaIconTileSize
                                    height: lockSurface.mediaIconTileSize
                                    radius: Math.round(20 * lockSurface.s)
                                    color: Theme.cardInset
                                    clip: true

                                    Image {
                                        id: mediaArtwork
                                        anchors.fill: parent
                                        source: (lockSurface.mediaPlayer && lockSurface.mediaPlayer.trackArtUrl)
                                            ? lockSurface.mediaPlayer.trackArtUrl
                                            : ''
                                        fillMode: Image.PreserveAspectCrop
                                        asynchronous: true
                                        visible: status === Image.Ready && source.toString().length > 0
                                        layer.enabled: visible
                                        layer.effect: MultiEffect {
                                            maskEnabled: true
                                            maskSource: mediaIconMask
                                        }
                                    }

                                    // Sibling mask (never a child of mediaArtwork) to avoid
                                    // the MultiEffect self-referential blank-render bug.
                                    Rectangle {
                                        id: mediaIconMask
                                        anchors.fill: parent
                                        radius: mediaIconTile.radius
                                        color: "white"
                                        visible: false
                                        layer.enabled: true
                                        layer.smooth: true
                                    }

                                    Text {
                                        anchors.centerIn: parent
                                        visible: mediaArtwork.status !== Image.Ready
                                            || mediaArtwork.source.toString().length === 0
                                        text: "󰝚"
                                        color: Theme.accent
                                        font.family: Theme.fontFamily
                                        font.pixelSize: lockSurface.mediaIconGlyphPx
                                    }
                                }

                                Column {
                                    anchors.left: mediaIconTile.right
                                    anchors.leftMargin: lockSurface.gapMD
                                    anchors.right: mediaTransport.left
                                    anchors.rightMargin: lockSurface.gapMD
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: Math.round(6 * lockSurface.s)

                                    Text {
                                        width: parent.width
                                        elide: Text.ElideRight
                                        text: lockSurface.mediaTitle.length > 0
                                            ? lockSurface.mediaTitle
                                            : "No media playing"
                                        color: lockSurface.mediaTitle.length > 0
                                            ? Theme.fgSoft
                                            : Theme.subtextDim
                                        font.family: Theme.fontFamily
                                        font.pixelSize: lockSurface.mediaTitlePx
                                        font.weight: Font.Bold
                                    }

                                    Text {
                                        width: parent.width
                                        elide: Text.ElideRight
                                        visible: lockSurface.mediaTitle.length > 0 && lockSurface.mediaArtist.length > 0
                                        text: lockSurface.mediaArtist
                                        color: Theme.subtextDim
                                        font.family: Theme.fontFamily
                                        font.pixelSize: lockSurface.mediaArtistPx
                                    }
                                }

                                Row {
                                    id: mediaTransport
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    height: lockSurface.mediaPlaySize
                                    spacing: lockSurface.gapSM
                                    opacity: lockSurface.mediaPlayer ? 1.0 : 0.35

                                    Item {
                                        width: lockSurface.mediaPrevSize
                                        height: lockSurface.mediaPlaySize

                                        Rectangle {
                                            anchors.centerIn: parent
                                            width: lockSurface.mediaPrevSize
                                            height: lockSurface.mediaPrevSize
                                            radius: width / 2
                                            color: Theme.cardInset

                                            Text {
                                                anchors.centerIn: parent
                                                text: "󰒮"
                                                color: Theme.fgSoft
                                                font.family: Theme.fontFamily
                                                font.pixelSize: Math.max(12, Math.round(20 * lockSurface.s))
                                            }

                                            MouseArea {
                                                anchors.fill: parent
                                                enabled: lockSurface.mediaPlayer !== null
                                                cursorShape: lockSurface.mediaPlayer !== null
                                                    ? Qt.PointingHandCursor
                                                    : Qt.ArrowCursor
                                                onClicked: {
                                                    if (lockSurface.mediaPlayer) lockSurface.mediaPlayer.previous();
                                                }
                                            }
                                        }
                                    }

                                    Item {
                                        width: lockSurface.mediaPlaySize
                                        height: lockSurface.mediaPlaySize

                                        Rectangle {
                                            anchors.centerIn: parent
                                            width: lockSurface.mediaPlaySize
                                            height: lockSurface.mediaPlaySize
                                            radius: width / 2
                                            color: lockSurface.mediaPlayer && lockSurface.mediaPlayer.isPlaying
                                                ? Theme.accent
                                                : Theme.cardInset

                                            Text {
                                                anchors.centerIn: parent
                                                text: lockSurface.mediaPlayer && lockSurface.mediaPlayer.isPlaying
                                                    ? "󰏤"
                                                    : "󰐊"
                                                color: lockSurface.mediaPlayer && lockSurface.mediaPlayer.isPlaying
                                                    ? lockSurface.accentInk
                                                    : Theme.fgSoft
                                                font.family: Theme.fontFamily
                                                font.pixelSize: Math.max(12, Math.round(26 * lockSurface.s))
                                            }

                                            MouseArea {
                                                anchors.fill: parent
                                                enabled: lockSurface.mediaPlayer !== null
                                                cursorShape: lockSurface.mediaPlayer !== null
                                                    ? Qt.PointingHandCursor
                                                    : Qt.ArrowCursor
                                                onClicked: {
                                                    if (lockSurface.mediaPlayer) lockSurface.mediaPlayer.togglePlaying();
                                                }
                                            }
                                        }
                                    }

                                    Item {
                                        width: lockSurface.mediaNextSize
                                        height: lockSurface.mediaPlaySize

                                        Rectangle {
                                            anchors.centerIn: parent
                                            width: lockSurface.mediaNextSize
                                            height: lockSurface.mediaNextSize
                                            radius: width / 2
                                            color: Theme.cardInset

                                            Text {
                                                anchors.centerIn: parent
                                                text: "󰒭"
                                                color: Theme.fgSoft
                                                font.family: Theme.fontFamily
                                                font.pixelSize: Math.max(12, Math.round(20 * lockSurface.s))
                                            }

                                            MouseArea {
                                                anchors.fill: parent
                                                enabled: lockSurface.mediaPlayer !== null
                                                cursorShape: lockSurface.mediaPlayer !== null
                                                    ? Qt.PointingHandCursor
                                                    : Qt.ArrowCursor
                                                onClicked: {
                                                    if (lockSurface.mediaPlayer) lockSurface.mediaPlayer.next();
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // ── Right pane: Auth stack ────────────────────────────
                        Column {
                            id: authColumn
                            x: lockSurface.rightCoreX
                            width: lockSurface.rightCoreW
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: Math.round(14 * lockSurface.s)

                            // Date label + two-tone Hero Clock
                            Column {
                                width: parent.width
                                spacing: Math.round(4 * lockSurface.s)

                                Text {
                                    width: parent.width
                                    horizontalAlignment: Text.AlignHCenter
                                    text: lockSurface.dateLabel
                                    color: Theme.fgSoft
                                    opacity: 0.90
                                    font.family: Theme.fontFamily
                                    font.pixelSize: lockSurface.rightDatePx
                                    font.weight: Font.Bold
                                    font.letterSpacing: 2.6
                                }

                                Item {
                                    width: parent.width
                                    height: clockRow.implicitHeight

                                    Row {
                                        id: clockRow
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        spacing: Math.round(2 * lockSurface.s)

                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: lockSurface.hourStr
                                            color: Theme.fgSoft
                                            font.family: Theme.fontFamily
                                            font.pixelSize: lockSurface.hourPx
                                            font.weight: Font.Bold
                                        }

                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: ":"
                                            color: Theme.subtextDim
                                            opacity: 0.65
                                            font.family: Theme.fontFamily
                                            font.pixelSize: lockSurface.colonPx
                                            font.weight: Font.Bold
                                        }

                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: lockSurface.minStr
                                            color: lockSurface.minuteColor
                                            font.family: Theme.fontFamily
                                            font.pixelSize: lockSurface.minutePx
                                            font.weight: Font.Bold
                                        }
                                    }
                                }
                            }

                            // Avatar plate (extra bottom pad opens breathing room above password)
                            Item {
                                width: parent.width
                                height: avatarBox.height + Math.round(16 * lockSurface.s)

                                Rectangle {
                                    id: avatarBox
                                    x: Math.round((authColumn.width - width) / 2)
                                    y: 0
                                    width: lockSurface.avatarSize
                                    height: lockSurface.avatarSize
                                    radius: lockSurface.avatarRadius
                                    color: Theme.cardBg
                                    clip: true

                                Image {
                                    id: avatarImage
                                    anchors.fill: parent
                                    anchors.margins: 1
                                    visible: LockService.avatarPath !== ""
                                    source: LockService.avatarPath !== "" ? "file://" + LockService.avatarPath : ""
                                    fillMode: Image.PreserveAspectCrop
                                    smooth: true
                                    mipmap: true
                                    asynchronous: true
                                    cache: true
                                    layer.enabled: visible
                                    layer.smooth: true
                                    layer.effect: MultiEffect {
                                        maskEnabled: true
                                        maskSource: avatarImageMask
                                    }
                                }

                                Rectangle {
                                    id: avatarImageMask
                                    anchors.fill: parent
                                    radius: avatarBox.radius
                                    color: "white"
                                    visible: false
                                    layer.enabled: true
                                    layer.smooth: true
                                }

                                Text {
                                    anchors.centerIn: parent
                                    visible: avatarImage.status !== Image.Ready
                                    text: "󰀄"
                                    color: Theme.subtext
                                    font.family: Theme.fontFamily
                                    font.pixelSize: lockSurface.avatarGlyphPx
                                }

                                Rectangle {
                                    anchors.top: parent.top
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.leftMargin: lockSurface.avatarRadius
                                    anchors.rightMargin: lockSurface.avatarRadius
                                    height: 1
                                    color: Theme.cardHighlightTop
                                    z: 2
                                }

                                Rectangle {
                                    anchors.fill: parent
                                    radius: parent.radius
                                    color: "transparent"
                                    border.width: 1
                                    border.color: Qt.rgba(1, 1, 1, 0.06)
                                    z: 3
                                }
                                }
                            }

                            // Password plate + state slot
                            Column {
                                width: parent.width
                                spacing: Math.round(10 * lockSurface.s)

                                Rectangle {
                                    id: passwordPlate
                                    x: Math.round((authColumn.width - width) / 2)
                                    width: lockSurface.plateWidth
                                    height: lockSurface.plateHeight
                                    radius: lockSurface.plateRadius
                                    color: Theme.cardInset
                                    border.width: 1
                                    border.color: {
                                        if (LockService.errorState !== "")
                                            return Theme.tempHot;
                                        if (LockService.buffer.length > 0 || keyCapture.activeFocus)
                                            return Qt.rgba(1, 1, 1, 0.22);
                                        return Qt.rgba(1, 1, 1, 0.10);
                                    }
                                    clip: true

                                    Behavior on border.color {
                                        ColorAnimation { duration: 120 }
                                    }

                                    transform: Translate {
                                        id: plateShift
                                        x: 0
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        onClicked: keyCapture.forceActiveFocus()
                                    }

                                    Text {
                                        id: lockLeadingIcon
                                        anchors.left: parent.left
                                        anchors.leftMargin: Math.round(18 * lockSurface.s)
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: {
                                            if (LockService.errorState !== "") return "󰅖";
                                            if (LockService.authenticating) return "󰍁";
                                            return "󰌾";
                                        }
                                        color: LockService.errorState !== "" ? Theme.tempHot : Theme.subtext
                                        font.family: Theme.fontFamily
                                        font.pixelSize: lockSurface.leadingIconPx
                                    }

                                    Item {
                                        id: plateField
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.leftMargin: Math.round(62 * lockSurface.s)
                                        anchors.rightMargin: Math.round(62 * lockSurface.s)
                                        anchors.verticalCenter: parent.verticalCenter
                                        height: parent.height
                                        clip: true

                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            width: parent.width
                                            horizontalAlignment: Text.AlignHCenter
                                            elide: Text.ElideRight
                                            visible: LockService.authenticating
                                                || LockService.errorState === "maxTries"
                                                || LockService.buffer.length === 0
                                            text: {
                                                if (LockService.authenticating) return "Authenticating...";
                                                if (LockService.errorState === "maxTries") return "Too many attempts";
                                                return "Enter password";
                                            }
                                            color: Theme.subtextDim
                                            font.family: Theme.fontFamily
                                            font.pixelSize: lockSurface.fieldTextPx
                                        }

                                        Row {
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            anchors.verticalCenter: parent.verticalCenter
                                            visible: LockService.buffer.length > 0
                                                && !LockService.authenticating
                                                && LockService.errorState !== "maxTries"
                                            spacing: lockSurface.dotSpacing

                                            Repeater {
                                                model: LockService.buffer.length
                                                delegate: Rectangle {
                                                    width: lockSurface.dotSize
                                                    height: lockSurface.dotSize
                                                    radius: width / 2
                                                    color: Theme.fgSoft
                                                }
                                            }
                                        }
                                    }

                                    Rectangle {
                                        id: submitButton
                                        anchors.right: parent.right
                                        anchors.rightMargin: Math.round(8 * lockSurface.s)
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: lockSurface.submitSize
                                        height: lockSurface.submitSize
                                        radius: width / 2
                                        color: LockService.authenticating
                                            ? Theme.cardBgHover
                                            : (LockService.buffer.length > 0 ? Theme.accent : Theme.cardBgHover)
                                        z: 6

                                        Behavior on color {
                                            ColorAnimation { duration: 120 }
                                        }

                                        scale: submitMouse.pressed ? 0.94 : (submitMouse.containsMouse ? 1.05 : 1.0)
                                        Behavior on scale {
                                            NumberAnimation { duration: 100 }
                                        }

                                        Text {
                                            id: submitSpinGlyph
                                            anchors.centerIn: parent
                                            visible: LockService.authenticating
                                            text: "󰑐"
                                            color: Theme.subtext
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Math.max(12, Math.round(20 * lockSurface.s))

                                            RotationAnimation on rotation {
                                                running: LockService.authenticating
                                                loops: Animation.Infinite
                                                from: 0
                                                to: 360
                                                duration: 900
                                                easing.type: Easing.Linear
                                            }
                                        }

                                        Text {
                                            anchors.centerIn: parent
                                            visible: !LockService.authenticating
                                            text: "󰁔"
                                            color: LockService.buffer.length > 0
                                                ? lockSurface.accentInk
                                                : Theme.subtextDim
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Math.max(12, Math.round(20 * lockSurface.s))
                                        }

                                        MouseArea {
                                            id: submitMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            onClicked: LockService.submit()
                                        }
                                    }

                                    Rectangle {
                                        anchors.top: parent.top
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.leftMargin: lockSurface.plateRadius
                                        anchors.rightMargin: lockSurface.plateRadius
                                        height: 1
                                        color: Theme.cardHighlightTop
                                        z: 3
                                    }
                                }

                                Item {
                                    id: stateSlot
                                    x: Math.round((authColumn.width - width) / 2)
                                    width: lockSurface.plateWidth
                                    height: Math.max(lockSurface.errorSlotHeight, stateMessage.implicitHeight)

                                    Text {
                                        id: stateMessage
                                        anchors.top: parent.top
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        width: parent.width
                                        horizontalAlignment: Text.AlignHCenter
                                        wrapMode: Text.Wrap
                                        opacity: (LockService.errorState !== "" || LockService.statusMessage !== "") ? 1 : 0
                                        visible: opacity > 0
                                        text: {
                                            if (LockService.errorState !== "") {
                                                let detail = LockService.statusMessage;
                                                if (!detail) detail = "Authentication error";
                                                return "󰅖  " + detail;
                                            }
                                            return LockService.statusMessage;
                                        }
                                        color: LockService.errorState !== "" ? Theme.tempHot : Theme.subtextDim
                                        font.family: Theme.fontFamily
                                        font.pixelSize: lockSurface.errorPx

                                        Behavior on opacity {
                                            NumberAnimation { duration: 150 }
                                        }
                                    }
                                }
                            }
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

                    Component.onCompleted: {
                        if (lockSurface.isPrimary) keyCapture.forceActiveFocus();
                    }

                    onActiveFocusChanged: {
                        if (!activeFocus && lockSurface.isPrimary && LockService.locked && !LockService.unlocking) {
                            keyCapture.forceActiveFocus();
                        }
                    }
                }
            }

            Connections {
                target: LockService

                function onAuthFailed() {
                    shakeAnim.restart();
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
                        backdropArriveAnim.restart();
                        if (lockSurface.isPrimary) {
                            keyCapture.forceActiveFocus();
                            panelArriveAnim.restart();
                        }
                    }
                }
            }

            ParallelAnimation {
                id: backdropArriveAnim

                NumberAnimation {
                    target: surfaceRoot
                    property: "backdropBlurLevel"
                    from: 0.0
                    to: 1.0
                    duration: 420
                    easing.type: Easing.OutCubic
                }

                NumberAnimation {
                    target: backdropScrim
                    property: "opacity"
                    from: 0.0
                    to: 1.0
                    duration: 380
                    easing.type: Easing.OutCubic
                }
            }

            ParallelAnimation {
                id: panelArriveAnim

                NumberAnimation {
                    target: panelRoot
                    property: "opacity"
                    from: 0
                    to: 1
                    duration: 160
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theme.panelFadeInCurve
                }

                NumberAnimation {
                    target: panelLift
                    property: "y"
                    from: Math.round(28 * lockSurface.s)
                    to: 0
                    duration: Theme.panelArriveDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theme.panelArriveCurve
                }

                NumberAnimation {
                    target: panelRoot
                    property: "scale"
                    from: 0.96
                    to: 1.0
                    duration: Theme.panelArriveDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theme.panelArriveCurve
                }
            }

            ParallelAnimation {
                id: unlockAnim

                NumberAnimation {
                    target: surfaceRoot
                    property: "backdropBlurLevel"
                    from: 1.0
                    to: 0.0
                    duration: 240
                    easing.type: Easing.InQuad
                }

                NumberAnimation {
                    target: backdropScrim
                    property: "opacity"
                    from: 1.0
                    to: 0.0
                    duration: 240
                    easing.type: Easing.InQuad
                }

                NumberAnimation {
                    target: surfaceRoot
                    property: "opacity"
                    from: 1.0
                    to: 0.0
                    duration: 240
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theme.panelFadeOutCurve
                }

                NumberAnimation {
                    target: panelRoot
                    property: "scale"
                    from: 1.0
                    to: 0.97
                    duration: 240
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theme.panelFadeOutCurve
                }

                NumberAnimation {
                    target: panelLift
                    property: "y"
                    from: 0
                    to: Math.round(16 * lockSurface.s)
                    duration: 240
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theme.panelFadeOutCurve
                }
            }

            SequentialAnimation {
                id: shakeAnim

                NumberAnimation { target: plateShift; property: "x"; from: 0; to: Math.round(-9 * lockSurface.s); duration: 45 }
                NumberAnimation { target: plateShift; property: "x"; to: Math.round(9 * lockSurface.s); duration: 70 }
                NumberAnimation { target: plateShift; property: "x"; to: Math.round(-6 * lockSurface.s); duration: 55 }
                NumberAnimation { target: plateShift; property: "x"; to: Math.round(4 * lockSurface.s); duration: 45 }
                NumberAnimation { target: plateShift; property: "x"; to: 0; duration: 40 }
            }

        }

        onIsPrimaryChanged: {
            if (isPrimary && sessionLock.locked) {
                keyCapture.forceActiveFocus();
                panelArriveAnim.restart();
            }
        }

        Component.onCompleted: {
            if (sessionLock.locked) {
                backdropArriveAnim.restart();
                if (isPrimary) {
                    keyCapture.forceActiveFocus();
                    panelArriveAnim.restart();
                }
            }
        }
    }
}
