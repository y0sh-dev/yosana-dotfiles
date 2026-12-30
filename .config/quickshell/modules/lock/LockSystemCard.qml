pragma ComponentBehavior: Bound

import QtQuick
import "../../services"

Rectangle {
    id: systemCard

    property real s: Theme.uiScale
    property real cardPad: Math.round(22 * s)
    property real gapSM: Math.round(Theme.spaceSM * s)
    property real gapMD: Math.round(Theme.spaceMD * s)
    property real headingPx: Math.max(12, Math.round(14 * s))
    property real gaugeSize: Math.round(124 * s)
    property real gaugeThickness: Math.max(6, Math.round(11 * s))
    property real gaugeNumeralPx: Math.round(28 * s)
    property real metricLabelPx: Math.max(12, Math.round(14 * s))
    property real metricSubPx: Math.max(12, Math.round(14 * s))

    radius: Math.round(Theme.radiusPanel * s)
    color: Theme.cardBg
    border.width: 0
    clip: true

    Item {
        id: systemHeader
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.topMargin: systemCard.cardPad
        anchors.leftMargin: systemCard.cardPad
        anchors.rightMargin: systemCard.cardPad
        height: Math.max(24, Math.round(28 * systemCard.s))

        Text {
            id: systemHeading
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: "SYSTEM"
            color: Theme.subtextDim
            font.family: Theme.fontFamily
            font.pixelSize: systemCard.headingPx
            font.weight: Font.Bold
            font.letterSpacing: 1.6
        }

        Text {
            anchors.right: parent.right
            anchors.left: systemHeading.right
            anchors.leftMargin: systemCard.gapSM
            anchors.verticalCenter: parent.verticalCenter
            horizontalAlignment: Text.AlignRight
            elide: Text.ElideRight
            text: SystemTelemetryService.distroName
                + (SystemTelemetryService.uptimeText
                    ? " • UP " + SystemTelemetryService.uptimeText
                    : "")
            color: Theme.subtextDim
            font.family: Theme.fontFamily
            font.pixelSize: Math.max(12, Math.round(14 * systemCard.s))
        }
    }

    Row {
        id: systemColumns
        anchors.top: systemHeader.bottom
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.topMargin: systemCard.gapSM
        anchors.bottomMargin: systemCard.cardPad
        anchors.leftMargin: systemCard.cardPad
        anchors.rightMargin: systemCard.cardPad
        spacing: systemCard.gapMD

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
                    systemCard.gaugeSize,
                    width,
                    Math.max(36, height - Math.round(58 * systemCard.s))))

                width: Math.max(0, Math.round(
                    (systemColumns.width - systemColumns.spacing * 2) / 3))
                height: systemColumns.height

                Column {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Math.round(6 * systemCard.s)

                    Canvas {
                        id: gaugeCanvas
                        width: systemMetric.gaugeSize
                        height: systemMetric.gaugeSize
                        property real value: systemMetric.metricValue
                        property color arcColor: systemMetric.metricColor
                        property real thickness: systemCard.gaugeThickness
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
                            font.pixelSize: systemCard.gaugeNumeralPx
                            font.weight: Font.Bold
                            font.features: ({ "tnum": 1 })
                        }
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: systemMetric.metricLabel
                        color: Theme.fgSoft
                        font.family: Theme.fontFamily
                        font.pixelSize: systemCard.metricLabelPx
                        font.weight: Font.Bold
                        font.letterSpacing: 1.2
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: systemMetric.metricSub
                        color: Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: systemCard.metricSubPx
                    }
                }
            }
        }
    }
}
