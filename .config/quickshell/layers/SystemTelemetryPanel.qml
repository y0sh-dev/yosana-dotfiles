pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../services"

// ─────────────────────────────────────────────────────────────────────────
// SYSTEM TELEMETRY PANEL (Bento instrument board, vertical edition)
// A fixed 600×682 instrument: an identity header, full-width CPU and GPU
// hero cards stacked vertically, a Storage | Memory arc row, and a Network
// row that shares its width with an optional Battery tank. CPU / GPU usage is
// painted as a fluid fill across the whole card instead of a small badge.
// The palette stays monochrome + accent, with warning / urgent reserved for
// threshold breaches. No modes, no scrolling. Polling is owned by
// SystemTelemetryService and stops completely when the panel is closed.
// ─────────────────────────────────────────────────────────────────────────
PanelWindow {
    id: telemetryRoot

    property bool isOpen: false
    property bool panelShown: false
    property int openRequestSeq: 0

    onIsOpenChanged: {
        SystemTelemetryService.active = isOpen;
        if (isOpen) {
            openRequestSeq += 1;
            const seq = openRequestSeq;
            if (!panelShown) {
                mainContainer.y = closedY;
                panelShown = true;
                Qt.callLater(function() {
                    if (telemetryRoot.isOpen && telemetryRoot.openRequestSeq === seq) {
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

    WlrLayershell.namespace: "quickshell-telemetry"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.exclusiveZone: -1
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    anchors {
        top: true
        left: true
    }

    margins {
        top: 0
        left: 14
    }

    // ── Panel metrics ────────────────────────────────────────────────────
    readonly property int contentMargin: Math.round(20 * Theme.uiScale)
    readonly property int cardGap: Math.round(12 * Theme.uiScale)
    readonly property int cardPadding: Math.round(16 * Theme.uiScale)
    readonly property int cardRadius: Math.round(18 * Theme.uiScale)
    // Fixed-contrast muted foreground independent of Pywal color8 luminance
    readonly property color mutedText: Qt.rgba(Theme.fgSoft.r, Theme.fgSoft.g, Theme.fgSoft.b, 0.70)

    readonly property int headerHeight: Math.round(34 * Theme.uiScale)
    readonly property int heroRowHeight: Math.round(122 * Theme.uiScale)
    readonly property int midRowHeight: Math.round(158 * Theme.uiScale)
    readonly property int bottomRowHeight: Math.round(158 * Theme.uiScale)
    readonly property int batteryCardWidth: Math.round(120 * Theme.uiScale)
    readonly property int arcSize: Math.round(92 * Theme.uiScale)

    // The CPU card absorbs the GPU slot when no GPU exists, so the vertical
    // rhythm never opens a hole in the stack.
    readonly property int cpuCardHeight: SystemTelemetryService.caps.gpu
                                          ? heroRowHeight
                                          : heroRowHeight * 2 + cardGap

    readonly property int panelWidth: Math.round(600 * Theme.uiScale)
    // Derived from the row tokens: 0.75x / 1.5x rounding cannot clip a row.
    readonly property int panelHeight: contentMargin * 2 + headerHeight + cardGap * 4
                                        + heroRowHeight * 2 + midRowHeight + bottomRowHeight

    readonly property int restingTopMargin: Math.round(54 * Theme.uiScale)
    readonly property int openY: restingTopMargin
    readonly property int closedY: -panelHeight - 8

    implicitWidth: panelWidth
    implicitHeight: panelHeight + restingTopMargin
    color: "transparent"

    mask: Region {
        item: telemetryRoot.isOpen && !openAnim.running ? mainContainer : null
    }

    visible: telemetryRoot.panelShown

    Component.onCompleted: {
        if (telemetryRoot.isOpen) {
            panelShown = true;
            mainContainer.y = openY;
        }
    }

    NumberAnimation {
        id: openAnim
        target: mainContainer
        property: "y"
        to: telemetryRoot.openY
        duration: Theme.panelArriveDuration
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theme.panelArriveCurve
    }

    NumberAnimation {
        id: closeAnim
        target: mainContainer
        property: "y"
        to: telemetryRoot.closedY
        duration: Theme.panelDepartDuration
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theme.panelDepartCurve
        onFinished: {
            if (!telemetryRoot.isOpen) {
                telemetryRoot.panelShown = false;
                mainContainer.y = telemetryRoot.closedY;
            }
        }
    }

    // ── Storage mount selector (no model mutation, pure UI state) ────────
    property int storageIndex: 0
    readonly property var activeStorage: {
        var list = SystemTelemetryService.storages;
        if (!list || list.length === 0) return null;
        return list[Math.min(storageIndex, list.length - 1)];
    }

    function dim(n) {
        return Math.round(n * Theme.uiScale);
    }

    // Legibility floor: never below 10px, even at 0.75x
    function fs(n) {
        return Math.max(10, Math.round(n * Theme.uiScale));
    }

    function fraction(percent) {
        var v = Number(percent);
        if (!isFinite(v)) return 0;
        return Math.max(0, Math.min(1, v / 100));
    }

    // ── Formatting helpers (thresholds and units live in the panel) ───────
    function fmtGbPair(used, total) {
        var big = total >= 100;
        var u = big ? Math.round(used) : Math.round(used * 10) / 10;
        var t = big ? Math.round(total) : Math.round(total * 10) / 10;
        return u + " / " + t + " GB";
    }

    function fmtTemp(value) {
        return value > 0 ? value + "°C" : "—";
    }

    function tempColor(value, warn, crit) {
        if (value >= crit) return Theme.urgent;
        if (value >= warn) return Theme.warning;
        return Theme.fgSoft;
    }

    function loadColor(percent, warn, crit) {
        if (percent >= crit) return Theme.urgent;
        if (percent >= warn) return Theme.warning;
        return Theme.fg;
    }

    function barColor(percent, warn, crit) {
        if (percent >= crit) return Theme.urgent;
        if (percent >= warn) return Theme.warning;
        return Theme.accent;
    }

    // "AMD Ryzen 7 9700X 8-Core Processor" → "AMD Ryzen 7 9700X"
    function shortCpu(text) {
        if (!text) return "";
        var t = String(text);
        t = t.replace(/\s+\d+-Core\b/g, "");
        t = t.replace(/\s*@\s*[\d.]+\s*GHz/g, "");
        t = t.replace(/\s*\bCPU\s*Processor\b/g, "");
        t = t.replace(/\s*\bProcessor\b/g, "");
        t = t.replace(/\s*\((R|TM)\)/g, "");
        return t.replace(/\s+/g, " ").trim();
    }

    // "Navi 44 [Radeon RX 9050 / 9060 XT]" → "Radeon RX 9050 / 9060 XT"
    function shortGpu(text) {
        if (!text) return "";
        var t = String(text);
        var m = t.match(/\[([^\]]+)\]/);
        if (m) return m[1];
        return t.replace(/\s+/g, " ").trim();
    }

    function cpuDetail() {
        var s = SystemTelemetryService;
        var parts = [];
        if (s.cpuTccdC > 0) parts.push("CCD " + s.cpuTccdC + "°C");
        if (s.cpuFreqMhz > 0) parts.push((s.cpuFreqMhz / 1000).toFixed(2) + " GHz");
        return parts.join("  ·  ");
    }

    function gpuDetail() {
        var s = SystemTelemetryService;
        var parts = [];
        if (s.gpuVramTotalGb > 0) {
            parts.push(s.gpuVramUsedGb.toFixed(1) + "/" + s.gpuVramTotalGb.toFixed(0) + " GB");
        }
        if (s.gpuPowerCapW > 0) parts.push(s.gpuPowerW + "/" + s.gpuPowerCapW + " W");
        return parts.join("  ·  ");
    }

    function memFreeGb() {
        var s = SystemTelemetryService;
        return Math.max(0, s.memTotalGb - s.memUsedGb);
    }

    // ═══════════════════════════════════════════════════════════════════
    // COMPONENTS
    // ═══════════════════════════════════════════════════════════════════

    // Block surface: an opaque matte card raised over the matte black
    // panel shell. Hero cards paint their usage as a left-to-right sweep
    // clipped to the rounded corners.
    component BentoCard: Rectangle {
        id: card
        default property alias content: cardHost.data
        property real fillFraction: 0
        property color fillTint: Theme.accent
        property bool insetBase: false

        implicitWidth: Math.round(180 * Theme.uiScale)
        implicitHeight: Math.round(100 * Theme.uiScale)
        radius: telemetryRoot.cardRadius
        color: card.insetBase ? Theme.cardInset : Theme.cardBg
        border.width: 0
        antialiasing: true
        clip: true

        Behavior on fillFraction {
            NumberAnimation { duration: Theme.meterDuration; easing.type: Easing.OutCubic }
        }
        Behavior on fillTint {
            ColorAnimation { duration: Theme.meterDuration; easing.type: Easing.OutCubic }
        }

        // Horizontal fill: a soft gradient from the left edge to the leading
        // edge plus a faint 1.5px vertical light. The rounded-rect clip path
        // keeps the tint inside the card corners at any fill ratio.
        Canvas {
            id: fillCanvas
            anchors.fill: parent
            renderStrategy: Canvas.Cooperative

            property real ratio: Math.max(0, Math.min(1, card.fillFraction))
            property color tint: card.fillTint
            property real cornerRadius: card.radius

            onRatioChanged: fillCanvas.requestPaint()
            onTintChanged: fillCanvas.requestPaint()
            onCornerRadiusChanged: fillCanvas.requestPaint()
            onWidthChanged: fillCanvas.requestPaint()
            onHeightChanged: fillCanvas.requestPaint()
            onVisibleChanged: {
                if (visible) fillCanvas.requestPaint();
            }

            onPaint: {
                var ctx = getContext("2d");
                ctx.clearRect(0, 0, width, height);
                if (width <= 0 || height <= 0 || ratio <= 0) return;

                var r = Math.min(cornerRadius, Math.min(width, height) / 2);
                ctx.save();
                ctx.beginPath();
                ctx.moveTo(r, 0);
                ctx.lineTo(width - r, 0);
                ctx.quadraticCurveTo(width, 0, width, r);
                ctx.lineTo(width, height - r);
                ctx.quadraticCurveTo(width, height, width - r, height);
                ctx.lineTo(r, height);
                ctx.quadraticCurveTo(0, height, 0, height - r);
                ctx.lineTo(0, r);
                ctx.quadraticCurveTo(0, 0, r, 0);
                ctx.closePath();
                ctx.clip();

                // A 2-12% load still reads as a living instrument.
                var minimum = Math.max(1, 6 * Theme.uiScale);
                var w = Math.min(width, Math.max(minimum, width * ratio));
                var cr = Math.round(tint.r * 255);
                var cg = Math.round(tint.g * 255);
                var cb = Math.round(tint.b * 255);
                var rgb = cr + "," + cg + "," + cb;

                var grad = ctx.createLinearGradient(0, 0, Math.max(w, 1), 0);
                grad.addColorStop(0, "rgba(" + rgb + ",0.24)");
                grad.addColorStop(1, "rgba(" + rgb + ",0.12)");
                ctx.fillStyle = grad;
                ctx.fillRect(0, 0, w, height);

                var edge = Math.max(1, 1.5 * Theme.uiScale);
                ctx.fillStyle = "rgba(" + rgb + ",0.40)";
                ctx.fillRect(Math.max(0, w - edge), 0, edge, height);

                ctx.restore();
            }
        }

        Item {
            id: cardHost
            anchors.fill: parent
            anchors.margins: telemetryRoot.cardPadding
        }
    }

    // 270° arc gauge; the value animates and every frame requests a repaint.
    component ArcGauge: Canvas {
        id: arc
        property real value: 0
        property color arcColor: Theme.accent
        property real thickness: Math.max(3, Math.round(9 * Theme.uiScale))
        renderStrategy: Canvas.Cooperative

        Behavior on value {
            NumberAnimation { duration: Theme.meterDuration; easing.type: Easing.OutCubic }
        }

        onValueChanged: arc.requestPaint()
        onArcColorChanged: arc.requestPaint()
        onThicknessChanged: arc.requestPaint()
        onWidthChanged: arc.requestPaint()
        onHeightChanged: arc.requestPaint()
        onVisibleChanged: {
            if (visible) arc.requestPaint();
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

            ctx.strokeStyle = "rgba(255,255,255,0.06)";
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
    }

    // Temperature readout: thermometer, value and an optional quiet detail.
    component TempMeter: RowLayout {
        id: tempMeter
        property int value: 0
        property int warnAt: 85
        property int critAt: 92
        property string detail: ""

        Layout.fillWidth: true
        spacing: Math.round(7 * Theme.uiScale)

        Text {
            text: "󰔏"
            color: telemetryRoot.tempColor(tempMeter.value, tempMeter.warnAt, tempMeter.critAt)
            font.family: Theme.fontFamily
            font.pixelSize: telemetryRoot.fs(14)
        }

        Text {
            text: telemetryRoot.fmtTemp(tempMeter.value)
            color: telemetryRoot.tempColor(tempMeter.value, tempMeter.warnAt, tempMeter.critAt)
            font.family: Theme.fontFamily
            font.pixelSize: telemetryRoot.fs(13)
            font.weight: Font.DemiBold
        }

        Text {
            visible: tempMeter.detail !== ""
            text: tempMeter.detail
            color: telemetryRoot.mutedText
            font.family: Theme.fontFamily
            font.pixelSize: telemetryRoot.fs(12)
            elide: Text.ElideRight
            Layout.fillWidth: true
            Layout.leftMargin: Math.round(8 * Theme.uiScale)
        }

        Item {
            visible: tempMeter.detail === ""
            Layout.fillWidth: true
        }
    }

    // Hero heading: icon chip, 15px label, 13px model line.
    component CardHeading: RowLayout {
        id: heading
        property string glyph: ""
        property string label: ""
        property string detail: ""

        Layout.fillWidth: true
        spacing: Math.round(12 * Theme.uiScale)

        Rectangle {
            Layout.preferredWidth: Math.round(44 * Theme.uiScale)
            Layout.preferredHeight: Math.round(44 * Theme.uiScale)
            radius: Math.round(13 * Theme.uiScale)
            color: Theme.cardInset
            border.width: 0

            Text {
                anchors.centerIn: parent
                text: heading.glyph
                color: Theme.accent
                font.family: Theme.fontFamily
                font.pixelSize: telemetryRoot.fs(18)
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Math.round(2 * Theme.uiScale)

            Text {
                text: heading.label
                color: Theme.fgSoft
                font.family: Theme.fontFamily
                font.pixelSize: telemetryRoot.fs(15)
                font.weight: Font.DemiBold
                font.letterSpacing: 0.8
            }

            Text {
                Layout.fillWidth: true
                text: heading.detail
                color: telemetryRoot.mutedText
                font.family: Theme.fontFamily
                font.pixelSize: telemetryRoot.fs(13)
                elide: Text.ElideRight
            }
        }
    }

    // Large right-aligned usage figure used by the hero cards.
    component UsageFigure: RowLayout {
        id: figure
        property real percent: 0
        property color valueColor: Theme.fg

        spacing: Math.round(2 * Theme.uiScale)

        Text {
            text: Math.round(figure.percent)
            color: figure.valueColor
            font.family: Theme.fontFamily
            font.pixelSize: telemetryRoot.fs(40)
            font.weight: Font.DemiBold
        }

        Text {
            text: "%"
            color: telemetryRoot.mutedText
            font.family: Theme.fontFamily
            font.pixelSize: telemetryRoot.fs(15)
            Layout.alignment: Qt.AlignBaseline
        }
    }

    // Read-only network waveform fed by NetworkService.rxHistory.
    component Sparkline: Canvas {
        id: spark
        property var samples: []
        property color lineColor: Theme.accent
        renderStrategy: Canvas.Cooperative

        onSamplesChanged: spark.requestPaint()
        onLineColorChanged: spark.requestPaint()
        onWidthChanged: spark.requestPaint()
        onHeightChanged: spark.requestPaint()
        onVisibleChanged: {
            if (visible) spark.requestPaint();
        }

        onPaint: {
            var ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            var data = samples || [];
            if (data.length < 2 || width <= 0 || height <= 0) return;

            var maxV = 1;
            for (var i = 0; i < data.length; i++) {
                var sample = Number(data[i]);
                if (isFinite(sample) && sample > maxV) maxV = sample;
            }

            var pad = Math.max(2, height * 0.10);
            var stepX = width / (data.length - 1);
            var usable = height - pad * 2;

            // Quiet area under the trace.
            ctx.beginPath();
            ctx.moveTo(0, height);
            for (var a = 0; a < data.length; a++) {
                var va = Number(data[a]);
                if (!isFinite(va) || va < 0) va = 0;
                ctx.lineTo(a * stepX, height - pad - (va / maxV) * usable);
            }
            ctx.lineTo(width, height);
            ctx.closePath();
            ctx.fillStyle = "rgba(255,255,255,0.035)";
            ctx.fill();

            ctx.beginPath();
            for (var b = 0; b < data.length; b++) {
                var vb = Number(data[b]);
                if (!isFinite(vb) || vb < 0) vb = 0;
                var y = height - pad - (vb / maxV) * usable;
                if (b === 0) ctx.moveTo(0, y);
                else ctx.lineTo(b * stepX, y);
            }
            ctx.lineWidth = Math.max(1, Math.round(1.5 * Theme.uiScale));
            ctx.lineJoin = "round";
            ctx.lineCap = "round";
            ctx.strokeStyle = String(lineColor);
            ctx.stroke();
        }
    }

    // ═══════════════════════════════════════════════════════════════════
    // SURFACE
    // ═══════════════════════════════════════════════════════════════════
    Rectangle {
        id: mainContainer
        anchors.left: parent.left
        anchors.right: parent.right
        height: telemetryRoot.panelHeight
        y: telemetryRoot.closedY
        radius: Math.round(Theme.radiusPanel * Theme.uiScale)
        color: Theme.panelBgSoft
        border.width: 0
        opacity: 1.0

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: telemetryRoot.contentMargin
            spacing: telemetryRoot.cardGap

            // ═══════════════════════════════════════════════════════════
            // HEADER — identity, uptime, escape hatches
            // ═══════════════════════════════════════════════════════════
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: telemetryRoot.headerHeight

                RowLayout {
                    anchors.fill: parent
                    spacing: Math.round(8 * Theme.uiScale)

                    Text {
                        text: "󰣇"
                        color: Theme.accent
                        font.family: Theme.fontFamily
                        font.pixelSize: telemetryRoot.fs(20)
                        Layout.alignment: Qt.AlignVCenter
                    }

                    RowLayout {
                        spacing: 0
                        Layout.alignment: Qt.AlignVCenter

                        Text {
                            text: "I use "
                            color: Theme.fgSoft
                            font.family: Theme.fontFamily
                            font.pixelSize: telemetryRoot.fs(15)
                        }

                        Text {
                            text: SystemTelemetryService.distroName
                            color: Theme.accent
                            font.family: Theme.fontFamily
                            font.pixelSize: telemetryRoot.fs(15)
                            font.weight: Font.DemiBold
                        }

                        Text {
                            text: ", BTW."
                            color: Theme.fgSoft
                            font.family: Theme.fontFamily
                            font.pixelSize: telemetryRoot.fs(15)
                        }
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        text: SystemTelemetryService.uptimeText ? ("UP " + SystemTelemetryService.uptimeText) : ""
                        color: telemetryRoot.mutedText
                        font.family: Theme.fontFamily
                        font.pixelSize: telemetryRoot.fs(12)
                        Layout.alignment: Qt.AlignVCenter
                    }

                    Text {
                        text: "↗ btop"
                        color: btopMouse.containsMouse ? Theme.fg : telemetryRoot.mutedText
                        font.family: Theme.fontFamily
                        font.pixelSize: telemetryRoot.fs(12)
                        font.weight: Font.DemiBold
                        Layout.leftMargin: telemetryRoot.dim(6)
                        Layout.alignment: Qt.AlignVCenter

                        MouseArea {
                            id: btopMouse
                            anchors.fill: parent
                            anchors.margins: -telemetryRoot.dim(5)
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                telemetryRoot.isOpen = false;
                                Quickshell.execDetached(["kitty", "-e", "btop"]);
                            }
                        }
                    }

                    // Battery visibility toggle (hardware-gated; the only way
                    // back once the battery card is hidden).
                    Rectangle {
                        visible: SystemTelemetryService.hasBattery
                        Layout.preferredWidth: Math.round(22 * Theme.uiScale)
                        Layout.preferredHeight: Math.round(22 * Theme.uiScale)
                        Layout.leftMargin: telemetryRoot.dim(4)
                        radius: Math.round(6 * Theme.uiScale)
                        color: batToggleMouse.containsMouse ? Theme.surfaceHover : "transparent"

                        Text {
                            anchors.centerIn: parent
                            text: SystemTelemetryService.showBattery ? "󰁹" : "󰂃"
                            color: SystemTelemetryService.showBattery ? Theme.accent : telemetryRoot.mutedText
                            font.family: Theme.fontFamily
                            font.pixelSize: telemetryRoot.fs(14)
                        }

                        MouseArea {
                            id: batToggleMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: SystemTelemetryService.showBattery = !SystemTelemetryService.showBattery
                        }
                    }
                }
            }

            // ═══════════════════════════════════════════════════════════
            // ROW 1 — CPU (full width, fluid fill)
            // ═══════════════════════════════════════════════════════════
            BentoCard {
                Layout.fillWidth: true
                Layout.preferredHeight: telemetryRoot.cpuCardHeight
                fillFraction: telemetryRoot.fraction(SystemTelemetryService.cpuPercent)
                fillTint: telemetryRoot.barColor(SystemTelemetryService.cpuPercent, 80, 92)

                ColumnLayout {
                    anchors.fill: parent
                    spacing: Math.round(10 * Theme.uiScale)

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Math.round(14 * Theme.uiScale)

                        CardHeading {
                            glyph: "󰻠"
                            label: "CPU"
                            detail: telemetryRoot.shortCpu(SystemTelemetryService.cpuModel)
                        }

                        UsageFigure {
                            percent: SystemTelemetryService.cpuPercent
                            valueColor: telemetryRoot.loadColor(SystemTelemetryService.cpuPercent, 80, 92)
                            Layout.alignment: Qt.AlignTop
                        }
                    }

                    Item { Layout.fillHeight: true }

                    TempMeter {
                        value: SystemTelemetryService.cpuTctlC
                        warnAt: 85
                        critAt: 92
                        detail: telemetryRoot.cpuDetail()
                    }
                }
            }

            // ═══════════════════════════════════════════════════════════
            // ROW 2 — GPU (full width, only when present)
            // ═══════════════════════════════════════════════════════════
            BentoCard {
                visible: SystemTelemetryService.caps.gpu
                Layout.fillWidth: true
                Layout.preferredHeight: telemetryRoot.heroRowHeight
                fillFraction: telemetryRoot.fraction(SystemTelemetryService.gpuPercent)
                fillTint: telemetryRoot.barColor(SystemTelemetryService.gpuPercent, 90, 98)

                ColumnLayout {
                    anchors.fill: parent
                    spacing: Math.round(10 * Theme.uiScale)

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Math.round(14 * Theme.uiScale)

                        CardHeading {
                            glyph: "󰍹"
                            label: "GPU"
                            detail: telemetryRoot.shortGpu(SystemTelemetryService.gpuModel)
                        }

                        UsageFigure {
                            percent: SystemTelemetryService.gpuPercent
                            valueColor: telemetryRoot.loadColor(SystemTelemetryService.gpuPercent, 90, 98)
                            Layout.alignment: Qt.AlignTop
                        }
                    }

                    Item { Layout.fillHeight: true }

                    TempMeter {
                        value: SystemTelemetryService.gpuTempC
                        warnAt: 90
                        critAt: 97
                        detail: telemetryRoot.gpuDetail()
                    }
                }
            }

            // ═══════════════════════════════════════════════════════════
            // ROW 3 — STORAGE | MEMORY
            // ═══════════════════════════════════════════════════════════
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: telemetryRoot.midRowHeight
                spacing: telemetryRoot.cardGap

                // ── STORAGE ──────────────────────────────────────────────
                BentoCard {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    ColumnLayout {
                        anchors.fill: parent
                        spacing: Math.round(8 * Theme.uiScale)

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Math.round(7 * Theme.uiScale)

                            Text {
                                text: "󰋊"
                                color: Theme.accent
                                font.family: Theme.fontFamily
                                font.pixelSize: telemetryRoot.fs(14)
                            }

                            Text {
                                text: "STORAGE"
                                color: telemetryRoot.mutedText
                                font.family: Theme.fontFamily
                                font.pixelSize: telemetryRoot.fs(11)
                                font.weight: Font.Bold
                                font.letterSpacing: 1.4
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            spacing: Math.round(10 * Theme.uiScale)

                            Item {
                                Layout.preferredWidth: telemetryRoot.arcSize
                                Layout.preferredHeight: telemetryRoot.arcSize
                                Layout.alignment: Qt.AlignVCenter

                                ArcGauge {
                                    anchors.fill: parent
                                    value: telemetryRoot.activeStorage ? telemetryRoot.activeStorage.percent : 0
                                    arcColor: telemetryRoot.barColor(
                                                  telemetryRoot.activeStorage ? telemetryRoot.activeStorage.percent : 0,
                                                  88, 95)
                                }

                                Column {
                                    anchors.centerIn: parent
                                    spacing: 0

                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: telemetryRoot.activeStorage
                                              ? Math.round(telemetryRoot.activeStorage.percent) + "%" : "—"
                                        color: Theme.fg
                                        font.family: Theme.fontFamily
                                        font.pixelSize: telemetryRoot.fs(24)
                                        font.weight: Font.DemiBold
                                    }

                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: "Used"
                                        color: telemetryRoot.mutedText
                                        font.family: Theme.fontFamily
                                        font.pixelSize: telemetryRoot.fs(10)
                                    }
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                spacing: Math.round(3 * Theme.uiScale)

                                Text {
                                    Layout.fillWidth: true
                                    text: telemetryRoot.activeStorage
                                          ? telemetryRoot.fmtGbPair(telemetryRoot.activeStorage.usedGb,
                                                                    telemetryRoot.activeStorage.totalGb) : "—"
                                    color: Theme.fgSoft
                                    font.family: Theme.fontFamily
                                    font.pixelSize: telemetryRoot.fs(12)
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideRight
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: telemetryRoot.activeStorage ? telemetryRoot.activeStorage.dev : ""
                                    color: telemetryRoot.mutedText
                                    font.family: Theme.fontFamily
                                    font.pixelSize: telemetryRoot.fs(11)
                                    elide: Text.ElideRight
                                }

                                Item { Layout.fillHeight: true }

                                // Mount pill: click cycles the watched storage list.
                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: Math.round(27 * Theme.uiScale)
                                    radius: height / 2
                                    color: mountMouse.containsMouse
                                           ? Theme.cardBgHover : Theme.cardInset
                                    Behavior on color {
                                        ColorAnimation {
                                            duration: Theme.hoverDuration
                                            easing.type: Easing.OutCubic
                                        }
                                    }
                                    border.width: 0

                                    Text {
                                        anchors.left: parent.left
                                        anchors.leftMargin: telemetryRoot.dim(12)
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: telemetryRoot.activeStorage ? telemetryRoot.activeStorage.mount : "/"
                                        color: Theme.fgSoft
                                        font.family: Theme.fontFamily
                                        font.pixelSize: telemetryRoot.fs(11)
                                    }

                                    Text {
                                        anchors.right: parent.right
                                        anchors.rightMargin: telemetryRoot.dim(11)
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: SystemTelemetryService.storages.length > 1 ? "⌄" : ""
                                        color: telemetryRoot.mutedText
                                        font.family: Theme.fontFamily
                                        font.pixelSize: telemetryRoot.fs(11)
                                    }

                                    MouseArea {
                                        id: mountMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: SystemTelemetryService.storages.length > 1
                                                     ? Qt.PointingHandCursor : Qt.ArrowCursor
                                        onClicked: {
                                            var count = SystemTelemetryService.storages.length;
                                            if (count > 1) {
                                                telemetryRoot.storageIndex = (telemetryRoot.storageIndex + 1) % count;
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // ── MEMORY ───────────────────────────────────────────────
                BentoCard {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    ColumnLayout {
                        anchors.fill: parent
                        spacing: Math.round(8 * Theme.uiScale)

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Math.round(7 * Theme.uiScale)

                            Text {
                                text: "󰍛"
                                color: Theme.accent
                                font.family: Theme.fontFamily
                                font.pixelSize: telemetryRoot.fs(14)
                            }

                            Text {
                                text: "MEMORY"
                                color: telemetryRoot.mutedText
                                font.family: Theme.fontFamily
                                font.pixelSize: telemetryRoot.fs(11)
                                font.weight: Font.Bold
                                font.letterSpacing: 1.4
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            spacing: Math.round(10 * Theme.uiScale)

                            Item {
                                Layout.preferredWidth: telemetryRoot.arcSize
                                Layout.preferredHeight: telemetryRoot.arcSize
                                Layout.alignment: Qt.AlignVCenter

                                ArcGauge {
                                    anchors.fill: parent
                                    value: SystemTelemetryService.memPercent
                                    arcColor: telemetryRoot.barColor(SystemTelemetryService.memPercent, 85, 94)
                                }

                                Column {
                                    anchors.centerIn: parent
                                    spacing: 0

                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: Math.round(SystemTelemetryService.memPercent) + "%"
                                        color: Theme.fg
                                        font.family: Theme.fontFamily
                                        font.pixelSize: telemetryRoot.fs(24)
                                        font.weight: Font.DemiBold
                                    }

                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: "Used"
                                        color: telemetryRoot.mutedText
                                        font.family: Theme.fontFamily
                                        font.pixelSize: telemetryRoot.fs(10)
                                    }
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                spacing: Math.round(3 * Theme.uiScale)

                                Text {
                                    Layout.fillWidth: true
                                    text: telemetryRoot.fmtGbPair(SystemTelemetryService.memUsedGb,
                                                                  SystemTelemetryService.memTotalGb)
                                    color: Theme.fgSoft
                                    font.family: Theme.fontFamily
                                    font.pixelSize: telemetryRoot.fs(12)
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideRight
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: "Free " + telemetryRoot.memFreeGb().toFixed(1) + " GB"
                                    color: telemetryRoot.mutedText
                                    font.family: Theme.fontFamily
                                    font.pixelSize: telemetryRoot.fs(11)
                                    elide: Text.ElideRight
                                }

                                Item { Layout.fillHeight: true }

                                Text {
                                    Layout.fillWidth: true
                                    visible: SystemTelemetryService.swapUsedGb >= 1.0
                                    text: "SWAP " + SystemTelemetryService.swapUsedGb.toFixed(1) + " GB"
                                    color: telemetryRoot.mutedText
                                    font.family: Theme.fontFamily
                                    font.pixelSize: telemetryRoot.fs(10)
                                    elide: Text.ElideRight
                                }
                            }
                        }
                    }
                }
            }

            // ═══════════════════════════════════════════════════════════
            // ROW 4 — NETWORK | [BATTERY]
            // ═══════════════════════════════════════════════════════════
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: telemetryRoot.bottomRowHeight
                spacing: telemetryRoot.cardGap

                BentoCard {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    ColumnLayout {
                        anchors.fill: parent
                        spacing: Math.round(8 * Theme.uiScale)

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Math.round(7 * Theme.uiScale)

                            Text {
                                text: "󰖟"
                                color: Theme.accent
                                font.family: Theme.fontFamily
                                font.pixelSize: telemetryRoot.fs(14)
                            }

                            Text {
                                text: "NETWORK"
                                color: telemetryRoot.mutedText
                                font.family: Theme.fontFamily
                                font.pixelSize: telemetryRoot.fs(11)
                                font.weight: Font.Bold
                                font.letterSpacing: 1.4
                            }

                            Item { Layout.fillWidth: true }

                            Rectangle {
                                Layout.preferredWidth: telemetryRoot.dim(6)
                                Layout.preferredHeight: telemetryRoot.dim(6)
                                radius: width / 2
                                color: NetworkService.isConnected ? Theme.accent : telemetryRoot.mutedText
                            }
                        }

                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            Sparkline {
                                anchors.fill: parent
                                samples: NetworkService.rxHistory
                                lineColor: NetworkService.isConnected ? Theme.accent : telemetryRoot.mutedText
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Math.round(8 * Theme.uiScale)

                            Text {
                                text: "↓"
                                color: telemetryRoot.mutedText
                                font.family: Theme.fontFamily
                                font.pixelSize: telemetryRoot.fs(12)
                            }

                            Text {
                                text: "Download"
                                color: telemetryRoot.mutedText
                                font.family: Theme.fontFamily
                                font.pixelSize: telemetryRoot.fs(12)
                            }

                            Item { Layout.fillWidth: true }

                            Text {
                                text: NetworkService.rxRate
                                color: Theme.fgSoft
                                font.family: Theme.fontFamily
                                font.pixelSize: telemetryRoot.fs(12)
                                font.weight: Font.DemiBold
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Math.round(8 * Theme.uiScale)

                            Text {
                                text: "↑"
                                color: telemetryRoot.mutedText
                                font.family: Theme.fontFamily
                                font.pixelSize: telemetryRoot.fs(12)
                            }

                            Text {
                                text: "Upload"
                                color: telemetryRoot.mutedText
                                font.family: Theme.fontFamily
                                font.pixelSize: telemetryRoot.fs(12)
                            }

                            Item { Layout.fillWidth: true }

                            Text {
                                text: NetworkService.txRate
                                color: Theme.fgSoft
                                font.family: Theme.fontFamily
                                font.pixelSize: telemetryRoot.fs(12)
                                font.weight: Font.DemiBold
                            }
                        }
                    }
                }

                // ── BATTERY (hardware-gated tank gauge) ──────────────────
                BentoCard {
                    visible: SystemTelemetryService.batteryVisible
                    Layout.preferredWidth: telemetryRoot.batteryCardWidth
                    Layout.fillHeight: true

                    ColumnLayout {
                        anchors.fill: parent
                        spacing: Math.round(6 * Theme.uiScale)

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Math.round(6 * Theme.uiScale)

                            Text {
                                text: SystemTelemetryService.batteryPercent < 20 ? "󰂃" : "󰁹"
                                color: SystemTelemetryService.batteryPercent < 20 ? Theme.urgent : Theme.accent
                                font.family: Theme.fontFamily
                                font.pixelSize: telemetryRoot.fs(14)
                            }

                            Text {
                                text: "BATTERY"
                                color: telemetryRoot.mutedText
                                font.family: Theme.fontFamily
                                font.pixelSize: telemetryRoot.fs(10)
                                font.weight: Font.Bold
                                font.letterSpacing: 1.0
                            }
                        }

                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            Rectangle {
                                anchors.centerIn: parent
                                width: Math.round(26 * Theme.uiScale)
                                height: parent.height
                                radius: width / 2
                                color: Theme.cardInset
                                border.width: 0

                                Rectangle {
                                    anchors.bottom: parent.bottom
                                    width: parent.width
                                    height: parent.height * telemetryRoot.fraction(
                                                SystemTelemetryService.batteryPercent)
                                    radius: parent.radius
                                    color: SystemTelemetryService.batteryPercent < 20
                                           ? Theme.urgent : Theme.accent
                                    Behavior on height {
                                        NumberAnimation { duration: Theme.meterDuration; easing.type: Easing.OutCubic }
                                    }
                                }
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            Text {
                                Layout.fillWidth: true
                                text: SystemTelemetryService.batteryPercent + "%"
                                color: SystemTelemetryService.batteryPercent < 20 ? Theme.urgent : Theme.fg
                                font.family: Theme.fontFamily
                                font.pixelSize: telemetryRoot.fs(20)
                                font.weight: Font.DemiBold
                                horizontalAlignment: Text.AlignHCenter
                            }

                            Text {
                                Layout.fillWidth: true
                                text: SystemTelemetryService.batteryStatus
                                color: telemetryRoot.mutedText
                                font.family: Theme.fontFamily
                                font.pixelSize: telemetryRoot.fs(10)
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight
                            }
                        }
                    }
                }
            }
        }
    }
}
