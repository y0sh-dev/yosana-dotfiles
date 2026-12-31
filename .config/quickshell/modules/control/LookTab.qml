pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../../services"

// LOOK tab: full-height, borderless 2x2 Bento studio.
// L2-3 Display | L4-5 Compositor
// L6 Power     | L7 Atmosphere
Item {
    id: lookTabRoot

    property bool active: false
    property var lookItems: []
    property int cardGap: 0

    readonly property int gap: lookTabRoot.cardGap > 0
        ? lookTabRoot.cardGap
        : Math.round(Theme.spaceXL * Theme.uiScale)
    readonly property int pad: Math.round(18 * Theme.uiScale)
    readonly property real unit: Theme.uiScale
    readonly property int controlHeight: Math.round(30 * Theme.uiScale)
    readonly property int segmentPad: Math.round(Theme.spaceXS * 0.75 * Theme.uiScale)
    readonly property int segmentRadius: Math.max(0, Math.round(Theme.radiusSmall * Theme.uiScale))
    readonly property int headerHeight: Math.round(26 * Theme.uiScale)
    readonly property int captionPx: Math.max(12, Math.round((Theme.fontCaption + 1) * Theme.uiScale))
    readonly property int bodyPx: Math.max(12, Math.round((Theme.fontBody + 1) * Theme.uiScale))
    readonly property int subtitlePx: Math.max(12, Math.round((Theme.fontSubtitle + 1) * Theme.uiScale))

    readonly property var nightOptions: [
        { value: 0, label: "󰃟 Off" },
        { value: 5000, label: "󰖔 5000K" },
        { value: 4000, label: "󰖔 4000K" },
        { value: 3200, label: "󰖔 3200K" }
    ]
    readonly property var compositorOptions: [
        { value: "normal", label: "󰖯 Normal" },
        { value: "quiet", label: "󰖁 Quiet" },
        { value: "game", label: "󰊗 Game" }
    ]
    readonly property var decorationToggles: [
        { key: "gaps", label: "󰓡 Gaps" },
        { key: "rounding", label: "󰘇 Rounding" },
        { key: "blur", label: "󰂵 Blur" }
    ]
    readonly property var powerOptions: [
        { value: "power-saver", label: "󰌪 Saver" },
        { value: "balanced", label: "󰓅 Balanced" },
        { value: "performance", label: "󱐋 Perf" }
    ]
    readonly property var macroOptions: [
        { value: "normal", icon: "󰋼", label: "Normal", subtitle: "Daily" },
        { value: "focus", icon: "󰈈", label: "Focus", subtitle: "Deep" },
        { value: "present", icon: "󰍹", label: "Present", subtitle: "Stage" }
    ]

    visible: active

    property int previewGamma: ControlCenterService.displayGamma
    property int pendingBrightness: ControlCenterService.displayGamma

    Connections {
        target: ControlCenterService
        function onDisplayGammaChanged() {
            lookTabRoot.previewGamma = ControlCenterService.displayGamma;
            if (!brightTimer.running) lookTabRoot.pendingBrightness = ControlCenterService.displayGamma;
        }
    }

    Timer {
        id: brightTimer
        interval: 50
        repeat: false
        onTriggered: {
            if (lookTabRoot.pendingBrightness !== ControlCenterService.displayGamma)
                ControlCenterService.setDisplayBrightness(lookTabRoot.pendingBrightness);
        }
    }

    function queueBrightness(pct) {
        const minPct = ControlCenterService.hasBacklight ? 10 : 50;
        const p = Math.max(minPct, Math.min(100, Math.round(Number(pct) || minPct)));
        lookTabRoot.previewGamma = p;
        lookTabRoot.pendingBrightness = p;
        if (!brightTimer.running) {
            ControlCenterService.setDisplayBrightness(p);
            brightTimer.start();
        }
    }

    function flushBrightness() {
        if (brightTimer.running) brightTimer.stop();
        if (lookTabRoot.pendingBrightness !== ControlCenterService.displayGamma)
            ControlCenterService.setDisplayBrightness(lookTabRoot.pendingBrightness);
    }

    function setBrightnessFromX(x, width) {
        const minPct = ControlCenterService.hasBacklight ? 10 : 50;
        const ratio = Math.max(0, Math.min(1, x / Math.max(1, width)));
        lookTabRoot.queueBrightness(Math.round(minPct + ratio * (100 - minPct)));
    }

    function stepBrightness(delta) {
        lookTabRoot.queueBrightness(lookTabRoot.previewGamma + delta);
    }

    function toggleActive(key) {
        if (key === "gaps") return ControlCenterService.gapsEnabled;
        if (key === "rounding") return ControlCenterService.roundingEnabled;
        return ControlCenterService.blurEnabled;
    }

    function toggleCompositor(key) {
        if (key === "gaps") ControlCenterService.toggleGaps();
        else if (key === "rounding") ControlCenterService.toggleRounding();
        else ControlCenterService.toggleBlur();
    }

    GridLayout {
        anchors.fill: parent
        columns: 2
        columnSpacing: lookTabRoot.gap
        rowSpacing: lookTabRoot.gap

        // ── Top-Left: L2-3 Display ──
        Rectangle {
            id: displayCard

            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumWidth: 0
            Layout.minimumHeight: 0
            radius: Math.round(Theme.radiusWindow * Theme.uiScale)
            color: Theme.cardBg
            border.width: 0

            ColumnLayout {
                anchors.fill: parent
                anchors.leftMargin: lookTabRoot.pad
                anchors.rightMargin: lookTabRoot.pad
                anchors.topMargin: Math.max(0, lookTabRoot.pad - Math.round(5 * Theme.uiScale))
                anchors.bottomMargin: lookTabRoot.pad
                spacing: Math.round(Theme.spaceSM * lookTabRoot.unit)

                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: lookTabRoot.headerHeight
                    spacing: Math.round(Theme.spaceSM * lookTabRoot.unit)

                    Text {
                        Layout.alignment: Qt.AlignVCenter
                        text: "󰃟"
                        color: Theme.accent
                        font.family: Theme.fontFamily
                        font.pixelSize: lookTabRoot.subtitlePx
                    }

                    Text {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        text: "DISPLAY"
                        color: Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: lookTabRoot.captionPx
                        font.weight: Font.DemiBold
                        font.letterSpacing: 1.2
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: "NIGHT LIGHT"
                    color: Theme.subtextDim
                    font.family: Theme.fontFamily
                    font.pixelSize: lookTabRoot.captionPx
                    font.weight: Font.DemiBold
                    font.letterSpacing: 0.8
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: lookTabRoot.controlHeight
                    radius: Math.round(Theme.radiusPill * Theme.uiScale)
                    color: Theme.cardInset
                    border.width: 0

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: lookTabRoot.segmentPad
                        spacing: 0

                        Repeater {
                            model: lookTabRoot.nightOptions
                            delegate: Rectangle {
                                id: nightSeg
                                required property var modelData
                                readonly property bool selected: ControlCenterService.nightTemp === nightSeg.modelData.value

                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                Layout.minimumWidth: 0
                                radius: lookTabRoot.segmentRadius
                                color: nightSeg.selected
                                    ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, nightMouse.containsMouse ? 0.30 : 0.22)
                                    : (nightMouse.containsMouse ? Theme.cardBgHover : "transparent")
                                border.width: 0

                                Behavior on color { ColorAnimation { duration: 120 } }

                                Text {
                                    anchors.centerIn: parent
                                    width: Math.min(implicitWidth, parent.width)
                                    horizontalAlignment: Text.AlignHCenter
                                    text: nightSeg.modelData.label
                                    color: nightSeg.selected ? Theme.fgSoft : Theme.subtextDim
                                    font.family: Theme.fontFamily
                                    font.pixelSize: lookTabRoot.captionPx
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideRight
                                }

                                MouseArea {
                                    id: nightMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: ControlCenterService.setNightTemp(nightSeg.modelData.value)
                                }
                            }
                        }
                    }
                }

                Item { Layout.fillHeight: true }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(Theme.spaceSM * lookTabRoot.unit)

                    Text {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        text: "BRIGHTNESS"
                        color: Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: lookTabRoot.captionPx
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0.8
                    }

                    Text {
                        Layout.alignment: Qt.AlignVCenter
                        text: ControlCenterService.hasBacklight ? "Backlight" : "Gamma"
                        color: Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: lookTabRoot.captionPx
                        font.weight: Font.DemiBold
                    }

                    Text {
                        Layout.alignment: Qt.AlignVCenter
                        text: lookTabRoot.previewGamma + "%"
                        color: Theme.fgSoft
                        font.family: Theme.fontFamily
                        font.pixelSize: lookTabRoot.subtitlePx
                        font.weight: Font.DemiBold
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: lookTabRoot.controlHeight
                    spacing: Math.round(Theme.spaceSM * lookTabRoot.unit)

                    Rectangle {
                        Layout.preferredWidth: lookTabRoot.controlHeight
                        Layout.preferredHeight: lookTabRoot.controlHeight
                        radius: lookTabRoot.segmentRadius
                        color: minusMouse.containsMouse ? Theme.cardBgHover : Theme.cardInset
                        border.width: 0
                        Behavior on color { ColorAnimation { duration: Theme.hoverDuration; easing.type: Easing.OutCubic } }

                        Text {
                            anchors.centerIn: parent
                            text: "󰍷"
                            color: Theme.subtextDim
                            font.family: Theme.fontFamily
                            font.pixelSize: lookTabRoot.captionPx
                        }

                        MouseArea {
                            id: minusMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: lookTabRoot.stepBrightness(-5)
                        }
                    }

                    Item {
                        id: brightTrack
                        readonly property int minPct: ControlCenterService.hasBacklight ? 10 : 50
                        readonly property real ratio: Math.max(0, Math.min(1,
                            (lookTabRoot.previewGamma - brightTrack.minPct) / (100 - brightTrack.minPct)))
                        readonly property int thumbSize: Math.round(18 * Theme.uiScale)
                        readonly property int trackHeight: Math.round(8 * Theme.uiScale)
                        readonly property int travel: Math.max(0, width - brightTrack.thumbSize)

                        Layout.fillWidth: true
                        Layout.preferredHeight: lookTabRoot.controlHeight

                        Rectangle {
                            id: brightBg
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            height: brightTrack.trackHeight
                            radius: Math.round(4 * Theme.uiScale)
                            color: Theme.cardInset
                            border.width: 0

                            Rectangle {
                                anchors.left: parent.left
                                anchors.top: parent.top
                                anchors.bottom: parent.bottom
                                width: Math.max(brightBg.height,
                                    brightTrack.ratio * brightTrack.travel + brightTrack.thumbSize / 2)
                                radius: Math.round(4 * Theme.uiScale)
                                color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.72)
                                border.width: 0

                                Behavior on width { NumberAnimation { duration: 90 } }
                            }
                        }

                        Rectangle {
                            id: brightThumb
                            width: brightTrack.thumbSize
                            height: brightTrack.thumbSize
                            radius: width / 2
                            anchors.verticalCenter: parent.verticalCenter
                            x: brightTrack.ratio * brightTrack.travel
                            color: Theme.fgSoft
                            border.width: 0

                            Behavior on x { NumberAnimation { duration: 90 } }
                        }

                        MouseArea {
                            id: brightMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: (mouse) => lookTabRoot.setBrightnessFromX(
                                mouse.x - brightTrack.thumbSize / 2,
                                brightTrack.travel)
                            onPositionChanged: (mouse) => {
                                if (brightMouse.pressed) {
                                    lookTabRoot.setBrightnessFromX(
                                        mouse.x - brightTrack.thumbSize / 2,
                                        brightTrack.travel);
                                }
                            }
                            onReleased: lookTabRoot.flushBrightness()
                            onWheel: (wheel) => {
                                if (wheel.angleDelta.y > 0) {
                                    lookTabRoot.stepBrightness(5);
                                    wheel.accepted = true;
                                } else if (wheel.angleDelta.y < 0) {
                                    lookTabRoot.stepBrightness(-5);
                                    wheel.accepted = true;
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.preferredWidth: lookTabRoot.controlHeight
                        Layout.preferredHeight: lookTabRoot.controlHeight
                        radius: lookTabRoot.segmentRadius
                        color: plusMouse.containsMouse ? Theme.cardBgHover : Theme.cardInset
                        border.width: 0
                        Behavior on color { ColorAnimation { duration: Theme.hoverDuration; easing.type: Easing.OutCubic } }

                        Text {
                            anchors.centerIn: parent
                            text: "󰍸"
                            color: Theme.subtextDim
                            font.family: Theme.fontFamily
                            font.pixelSize: lookTabRoot.captionPx
                        }

                        MouseArea {
                            id: plusMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: lookTabRoot.stepBrightness(5)
                        }
                    }
                }
            }
        }

        // ── Top-Right: L4-5 Compositor ──
        Rectangle {
            id: compositorCard

            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumWidth: 0
            Layout.minimumHeight: 0
            radius: Math.round(Theme.radiusWindow * Theme.uiScale)
            color: Theme.cardBg
            border.width: 0

            ColumnLayout {
                anchors.fill: parent
                anchors.leftMargin: lookTabRoot.pad
                anchors.rightMargin: lookTabRoot.pad
                anchors.topMargin: Math.max(0, lookTabRoot.pad - Math.round(5 * Theme.uiScale))
                anchors.bottomMargin: lookTabRoot.pad
                spacing: Math.round(Theme.spaceSM * lookTabRoot.unit)

                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: lookTabRoot.headerHeight
                    spacing: Math.round(Theme.spaceSM * lookTabRoot.unit)

                    Text {
                        Layout.alignment: Qt.AlignVCenter
                        text: "󰖯"
                        color: Theme.accent
                        font.family: Theme.fontFamily
                        font.pixelSize: lookTabRoot.subtitlePx
                    }

                    Text {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        text: "COMPOSITOR"
                        color: Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: lookTabRoot.captionPx
                        font.weight: Font.DemiBold
                        font.letterSpacing: 1.2
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: "PRESET"
                    color: Theme.subtextDim
                    font.family: Theme.fontFamily
                    font.pixelSize: lookTabRoot.captionPx
                    font.weight: Font.DemiBold
                    font.letterSpacing: 0.8
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: lookTabRoot.controlHeight
                    radius: Math.round(Theme.radiusPill * Theme.uiScale)
                    color: Theme.cardInset
                    border.width: 0

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: lookTabRoot.segmentPad
                        spacing: 0

                        Repeater {
                            model: lookTabRoot.compositorOptions
                            delegate: Rectangle {
                                id: compSeg
                                required property var modelData
                                readonly property bool selected: ControlCenterService.compositorPreset === compSeg.modelData.value

                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                Layout.minimumWidth: 0
                                radius: lookTabRoot.segmentRadius
                                color: compSeg.selected
                                    ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, compMouse.containsMouse ? 0.30 : 0.22)
                                    : (compMouse.containsMouse ? Theme.cardBgHover : "transparent")
                                border.width: 0

                                Behavior on color { ColorAnimation { duration: 120 } }

                                Text {
                                    anchors.centerIn: parent
                                    width: Math.min(implicitWidth, parent.width)
                                    horizontalAlignment: Text.AlignHCenter
                                    text: compSeg.modelData.label
                                    color: compSeg.selected ? Theme.fgSoft : Theme.subtextDim
                                    font.family: Theme.fontFamily
                                    font.pixelSize: lookTabRoot.captionPx
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideRight
                                }

                                MouseArea {
                                    id: compMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: ControlCenterService.applyCompositorPreset(compSeg.modelData.value)
                                }
                            }
                        }
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: "DECORATION"
                    color: Theme.subtextDim
                    font.family: Theme.fontFamily
                    font.pixelSize: lookTabRoot.captionPx
                    font.weight: Font.DemiBold
                    font.letterSpacing: 0.8
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.round(84 * Theme.uiScale)
                    spacing: Math.round(Theme.spaceSM * lookTabRoot.unit)

                    Repeater {
                        model: lookTabRoot.decorationToggles
                        delegate: Rectangle {
                            id: toggleTile
                            required property var modelData
                            readonly property bool on: lookTabRoot.toggleActive(toggleTile.modelData.key)

                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.minimumWidth: 0
                            radius: lookTabRoot.segmentRadius
                            color: toggleTile.on
                                ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, toggleMouse.containsMouse ? 0.26 : 0.18)
                                : (toggleMouse.pressed
                                    ? Theme.cardBgPressed
                                    : (toggleMouse.containsMouse ? Theme.cardBgHover : Theme.cardInset))
                            border.width: 0
                            scale: toggleMouse.pressed ? 0.985 : 1.0

                            Behavior on color { ColorAnimation { duration: 120 } }
                            Behavior on scale { NumberAnimation { duration: 80 } }

                            // Orthogonal active rail
                            Rectangle {
                                anchors.left: parent.left
                                anchors.top: parent.top
                                anchors.bottom: parent.bottom
                                anchors.topMargin: toggleTile.radius
                                anchors.bottomMargin: toggleTile.radius
                                anchors.leftMargin: Math.round(4 * Theme.uiScale)
                                width: Math.max(3, Math.round(3 * Theme.uiScale))
                                radius: width / 2
                                color: Theme.fgSoft
                                border.width: 0
                                opacity: toggleTile.on ? 1.0 : 0.0
                                Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                            }

                            Text {
                                anchors.centerIn: parent
                                width: Math.min(implicitWidth, parent.width - Math.round(Theme.spaceSM * Theme.uiScale))
                                horizontalAlignment: Text.AlignHCenter
                                text: toggleTile.modelData.label
                                color: toggleTile.on ? Theme.fgSoft : Theme.subtextDim
                                font.family: Theme.fontFamily
                                font.pixelSize: lookTabRoot.captionPx
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                            }

                            MouseArea {
                                id: toggleMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: lookTabRoot.toggleCompositor(toggleTile.modelData.key)
                            }
                        }
                    }
                }

                Item { Layout.fillHeight: true }
            }
        }

        // ── Bottom-Left: L6 Power Profile ──
        Rectangle {
            id: powerCard

            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumWidth: 0
            Layout.minimumHeight: 0
            radius: Math.round(Theme.radiusWindow * Theme.uiScale)
            color: Theme.cardBg
            border.width: 0

            ColumnLayout {
                anchors.fill: parent
                anchors.leftMargin: lookTabRoot.pad
                anchors.rightMargin: lookTabRoot.pad
                anchors.topMargin: Math.max(0, lookTabRoot.pad - Math.round(5 * Theme.uiScale))
                anchors.bottomMargin: lookTabRoot.pad
                spacing: Math.round(Theme.spaceSM * lookTabRoot.unit)

                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: lookTabRoot.headerHeight
                    spacing: Math.round(Theme.spaceSM * lookTabRoot.unit)

                    Text {
                        Layout.alignment: Qt.AlignVCenter
                        text: "󰓅"
                        color: Theme.accent
                        font.family: Theme.fontFamily
                        font.pixelSize: lookTabRoot.subtitlePx
                    }

                    Text {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        text: "POWER PROFILE"
                        color: Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: lookTabRoot.captionPx
                        font.weight: Font.DemiBold
                        font.letterSpacing: 1.2
                    }

                    Text {
                        Layout.alignment: Qt.AlignVCenter
                        visible: ControlCenterService.powerBackend !== "none"
                        text: ControlCenterService.powerBackend === "ppd" ? "PPD" : "cpupower"
                        color: Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: lookTabRoot.captionPx
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: lookTabRoot.controlHeight
                    opacity: ControlCenterService.powerProfileAvailable ? 1 : 0.6
                    radius: Math.round(Theme.radiusPill * Theme.uiScale)
                    color: Theme.cardInset
                    border.width: 0

                    Behavior on opacity { NumberAnimation { duration: 120 } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: lookTabRoot.segmentPad
                        spacing: 0

                        Repeater {
                            model: lookTabRoot.powerOptions
                            delegate: Rectangle {
                                id: powerSeg
                                required property var modelData
                                readonly property bool selected: ControlCenterService.powerProfile === powerSeg.modelData.value
                                readonly property bool canSwitch: ControlCenterService.powerProfileAvailable
                                    && (ControlCenterService.powerBackend !== "cpupower" || ControlCenterService.powerProfileCanSwitch)

                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                Layout.minimumWidth: 0
                                radius: lookTabRoot.segmentRadius
                                color: powerSeg.selected
                                    ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, powerMouse.containsMouse ? 0.30 : 0.22)
                                    : (powerMouse.containsMouse && powerSeg.canSwitch
                                        ? Theme.cardBgHover
                                        : "transparent")
                                border.width: 0

                                Behavior on color { ColorAnimation { duration: 120 } }

                                Text {
                                    anchors.centerIn: parent
                                    width: Math.min(implicitWidth, parent.width)
                                    horizontalAlignment: Text.AlignHCenter
                                    text: powerSeg.modelData.label
                                    color: powerSeg.selected ? Theme.fgSoft : Theme.subtextDim
                                    font.family: Theme.fontFamily
                                    font.pixelSize: lookTabRoot.captionPx
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideRight
                                }

                                MouseArea {
                                    id: powerMouse
                                    anchors.fill: parent
                                    enabled: powerSeg.canSwitch
                                    hoverEnabled: true
                                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                    onClicked: ControlCenterService.setPowerProfile(powerSeg.modelData.value)
                                }
                            }
                        }
                    }
                }

                Text {
                    Layout.fillWidth: true
                    visible: ControlCenterService.powerBackend === "cpupower" && !ControlCenterService.powerProfileCanSwitch
                    text: "Read-only: allow sudoers NOPASSWD for cpupower to switch"
                    color: Theme.warning
                    font.family: Theme.fontFamily
                    font.pixelSize: lookTabRoot.captionPx
                    elide: Text.ElideRight
                }

                Text {
                    Layout.fillWidth: true
                    visible: !ControlCenterService.powerProfileAvailable
                    text: "󰅹 power-profiles-daemon unavailable"
                    color: Theme.warning
                    font.family: Theme.fontFamily
                    font.pixelSize: lookTabRoot.captionPx
                    elide: Text.ElideRight
                }

                Item { Layout.fillHeight: true }
            }
        }

        // ── Bottom-Right: L7 Atmosphere (Mode Macros + Wallpaper) ──
        Rectangle {
            id: atmosphereCard

            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumWidth: 0
            Layout.minimumHeight: 0
            radius: Math.round(Theme.radiusWindow * Theme.uiScale)
            color: Theme.cardBg
            border.width: 0

            ColumnLayout {
                anchors.fill: parent
                anchors.leftMargin: lookTabRoot.pad
                anchors.rightMargin: lookTabRoot.pad
                anchors.topMargin: Math.max(0, lookTabRoot.pad - Math.round(5 * Theme.uiScale))
                anchors.bottomMargin: lookTabRoot.pad
                spacing: Math.round(Theme.spaceSM * lookTabRoot.unit)

                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: lookTabRoot.headerHeight
                    spacing: Math.round(Theme.spaceSM * lookTabRoot.unit)

                    Text {
                        Layout.alignment: Qt.AlignVCenter
                        text: "󰸉"
                        color: Theme.accent
                        font.family: Theme.fontFamily
                        font.pixelSize: lookTabRoot.subtitlePx
                    }

                    Text {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        text: "ATMOSPHERE"
                        color: Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: lookTabRoot.captionPx
                        font.weight: Font.DemiBold
                        font.letterSpacing: 1.2
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: "MODE MACROS"
                    color: Theme.subtextDim
                    font.family: Theme.fontFamily
                    font.pixelSize: lookTabRoot.captionPx
                    font.weight: Font.DemiBold
                    font.letterSpacing: 0.8
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.round(92 * Theme.uiScale)
                    spacing: Math.round(Theme.spaceSM * lookTabRoot.unit)

                    Repeater {
                        model: lookTabRoot.macroOptions
                        delegate: Rectangle {
                            id: macroButton
                            required property var modelData
                            readonly property bool selected: ControlCenterService.activeMacro === macroButton.modelData.value

                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.minimumWidth: 0
                            radius: lookTabRoot.segmentRadius
                            color: macroButton.selected
                                ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, macroMouse.containsMouse ? 0.26 : 0.18)
                                : (macroMouse.pressed
                                    ? Theme.cardBgPressed
                                    : (macroMouse.containsMouse ? Theme.cardBgHover : Theme.cardInset))
                            border.width: 0
                            scale: macroMouse.pressed ? 0.985 : 1.0

                            Behavior on color { ColorAnimation { duration: 120 } }
                            Behavior on scale { NumberAnimation { duration: 80 } }

                            // Orthogonal active rail
                            Rectangle {
                                anchors.left: parent.left
                                anchors.top: parent.top
                                anchors.bottom: parent.bottom
                                anchors.topMargin: macroButton.radius
                                anchors.bottomMargin: macroButton.radius
                                anchors.leftMargin: Math.round(4 * Theme.uiScale)
                                width: Math.max(3, Math.round(3 * Theme.uiScale))
                                radius: width / 2
                                color: Theme.fgSoft
                                border.width: 0
                                opacity: macroButton.selected ? 1.0 : 0.0
                                Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                            }

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: Math.round(Theme.spaceXS * Theme.uiScale)
                                spacing: Math.round(2 * Theme.uiScale)

                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: macroButton.modelData.icon
                                    color: macroButton.selected ? Theme.accent : Theme.subtextDim
                                    font.family: Theme.fontFamily
                                    font.pixelSize: lookTabRoot.subtitlePx
                                }

                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    Layout.fillWidth: true
                                    horizontalAlignment: Text.AlignHCenter
                                    text: macroButton.modelData.label
                                    color: Theme.fgSoft
                                    font.family: Theme.fontFamily
                                    font.pixelSize: lookTabRoot.captionPx
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideRight
                                }

                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    Layout.fillWidth: true
                                    horizontalAlignment: Text.AlignHCenter
                                    text: macroButton.modelData.subtitle
                                    color: Theme.subtextDim
                                    font.family: Theme.fontFamily
                                    font.pixelSize: lookTabRoot.captionPx
                                    elide: Text.ElideRight
                                }
                            }

                            MouseArea {
                                id: macroMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: ControlCenterService.applyMacro(macroButton.modelData.value)
                            }
                        }
                    }
                }

                Item { Layout.fillHeight: true }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.round(34 * Theme.uiScale)
                    radius: lookTabRoot.segmentRadius
                    color: wallpaperMouse.pressed
                        ? Theme.cardBgPressed
                        : (wallpaperMouse.containsMouse ? Theme.cardBgHover : Theme.cardInset)
                    border.width: 0
                    scale: wallpaperMouse.pressed ? 0.985 : 1.0

                    Behavior on color { ColorAnimation { duration: 120 } }
                    Behavior on scale { NumberAnimation { duration: 80 } }

                    Text {
                        anchors.centerIn: parent
                        text: "󰸉 Change Wallpaper"
                        color: wallpaperMouse.containsMouse ? Theme.accent : Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: lookTabRoot.captionPx
                        font.weight: Font.DemiBold
                    }

                    MouseArea {
                        id: wallpaperMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ControlCenterService.trigger("wallpaper")
                    }
                }
            }
        }
    }
}
