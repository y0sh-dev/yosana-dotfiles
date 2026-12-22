pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "../../services"
import "../../components"

// UPLINK deck — Arch-logo-style bento instrumentation deck for the live
// network stack. Borderless translucent surfaces, hero numerals, subtle fill
// meters. Fits the 461px panel pane at 1440p without vertical scrolling.
Flickable {
    id: uplinkRoot

    signal scanRequested()
    signal meshRequested()
    signal bluetoothRequested()

    contentWidth: width
    contentHeight: contentLayout.implicitHeight
    flickableDirection: Flickable.VerticalFlick
    interactive: contentHeight > height
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    ScrollBar.vertical: ModernScrollBar { targetFlickable: uplinkRoot }

    // Slightly lifted translucent fill so cards read cleanly against the
    // near-black panel background (borderless, Arch-Logo-style slate).
    readonly property color cardBg: Qt.rgba(1, 1, 1, 0.045)
    readonly property color trackBg: Qt.rgba(255, 255, 255, 0.05)

    // 184 + 12 + 96 + 12 + 132 = 436 <= 461 (panel inner height @ 1440p)
    readonly property int heroHeight: Math.round(184 * Theme.uiScale)
    readonly property int tileHeight: Math.round(96 * Theme.uiScale)
    readonly property int cakeHeight: Math.round(132 * Theme.uiScale)

    readonly property var services: NetworkService.services || ({})
    readonly property var cakeData: NetworkService.cakeInfo || ({})
    readonly property var dnsInfo: NetworkService.dnsInfo || ({ backend: "none", state: "inactive" })
    readonly property var firewallInfo: NetworkService.firewallInfo || ({ backend: "none", state: "inactive" })

    readonly property string unboundState: uplinkRoot.services.unbound || "—"
    readonly property string nftState: uplinkRoot.services.nftables || "—"
    readonly property bool dnsDetected: !!uplinkRoot.dnsInfo.backend
                                        && uplinkRoot.dnsInfo.backend !== "none"
    readonly property bool firewallDetected: !!uplinkRoot.firewallInfo.backend
                                             && uplinkRoot.firewallInfo.backend !== "none"
    readonly property bool unboundActive: uplinkRoot.unboundState === "active"
    readonly property bool nftActive: uplinkRoot.nftState === "loaded" || uplinkRoot.nftState === "active"
    readonly property bool dnsActive: uplinkRoot.dnsDetected
                                      ? (uplinkRoot.dnsInfo.state === "active" || uplinkRoot.dnsInfo.state === "loaded")
                                      : uplinkRoot.unboundActive
    readonly property bool firewallActive: uplinkRoot.firewallDetected
                                           ? (uplinkRoot.firewallInfo.state === "active" || uplinkRoot.firewallInfo.state === "loaded")
                                           : uplinkRoot.nftActive
    readonly property bool cakeActive: !!uplinkRoot.cakeData.active
    readonly property bool gatewayActive: NetworkService.isConnected
                                          && NetworkService.gateway !== ""
                                          && NetworkService.gateway !== undefined
                                          && NetworkService.gateway !== "—"

    readonly property string unboundStatus: uplinkRoot.unboundActive
                                         ? "ACTIVE"
                                         : uplinkRoot.unboundState.toUpperCase()
    readonly property string nftStatus: uplinkRoot.nftState.toUpperCase()
    readonly property string dnsTitle: (uplinkRoot.dnsInfo.backend === "none" || !uplinkRoot.dnsInfo.backend
                                        ? "DNS"
                                        : uplinkRoot.dnsInfo.backend).toUpperCase()
    readonly property string dnsStatus: uplinkRoot.dnsDetected
                                        ? (uplinkRoot.dnsInfo.state || "—").toUpperCase()
                                        : uplinkRoot.unboundStatus
    readonly property string firewallTitle: (uplinkRoot.firewallInfo.backend === "none" || !uplinkRoot.firewallInfo.backend
                                             ? "FIREWALL"
                                             : uplinkRoot.firewallInfo.backend).toUpperCase()
    readonly property string firewallStatus: uplinkRoot.firewallDetected
                                             ? (uplinkRoot.firewallInfo.state || "—").toUpperCase()
                                             : uplinkRoot.nftStatus
    readonly property string firewallState: uplinkRoot.firewallDetected
                                           ? (uplinkRoot.firewallInfo.state || "")
                                           : uplinkRoot.nftState
    readonly property string firewallSubtitle: uplinkRoot.firewallState === "loaded"
                                               ? "oneshot · kernel"
                                               : (uplinkRoot.firewallDetected ? "firewall" : "not detected")
    readonly property string nameserverText: {
        const ns = NetworkService.nameservers;
        return (ns && ns.length > 0) ? ns.join(" · ") : "—";
    }
    readonly property string gatewayText: NetworkService.gateway || "—"
    readonly property string ipText: "IP " + (NetworkService.ip || "—")
    readonly property string rttText: {
        if (!NetworkService.isConnected) return "—";
        const n = uplinkRoot.numericPart(NetworkService.rtt);
        return n.length > 0 ? n : "--";
    }
    readonly property string cakeMode: (uplinkRoot.cakeData.mode || "—").toUpperCase()
    readonly property string cakeBandwidth: uplinkRoot.cakeData.bandwidth || "—"
    readonly property string cakeRtt: uplinkRoot.cakeData.rtt || "—"
    readonly property string cakeDroppedText: {
        const c = uplinkRoot.cakeData;
        const dropped = c.dropped !== undefined ? c.dropped : 0;
        const over = c.overlimits !== undefined ? c.overlimits : 0;
        return "dropped " + dropped + " · overlimits " + over;
    }
    readonly property string cakeMemText: {
        const c = uplinkRoot.cakeData;
        return "mem " + (c.memUsed || "—") + " / " + (c.memMax || "—");
    }
    readonly property real memFill: uplinkRoot.computeMemFill(uplinkRoot.cakeData)
    readonly property var tierModel: uplinkRoot.buildTiers(uplinkRoot.cakeData)

    function numericPart(raw) {
        if (raw === undefined || raw === null) return "";
        const m = String(raw).match(/\d+(?:\.\d+)?/);
        return m ? m[0] : "";
    }

    function parseMem(str) {
        if (str === undefined || str === null) return 0;
        const s = String(str).trim().toLowerCase();
        if (!s) return 0;
        const m = s.match(/^([0-9]*\.?[0-9]+)\s*([kmgt]?)(?:i?b)?$/);
        if (!m) return 0;
        const num = parseFloat(m[1]);
        if (!isFinite(num)) return 0;
        const unit = m[2];
        const mult = unit === "k" ? 1024
                   : unit === "m" ? 1048576
                   : unit === "g" ? 1073741824
                   : unit === "t" ? 1099511627776
                   : 1;
        return num * mult;
    }

    function computeMemFill(info) {
        if (!info) return 0;
        const used = uplinkRoot.parseMem(info.memUsed);
        const max = uplinkRoot.parseMem(info.memMax);
        if (used <= 0 || max <= 0) return 0;
        return Math.max(0, Math.min(1, used / max));
    }

    function findTier(raw, canonical, index) {
        if (!raw || raw.length === 0) return null;
        const target = canonical.toLowerCase().replace(/\s+/g, "");
        for (let i = 0; i < raw.length; i++) {
            const t = raw[i];
            if (!t) continue;
            const nm = String(t.name || "").toLowerCase().replace(/\s+/g, "");
            if (nm === target) return t;
        }
        return raw.length > index ? raw[index] : null;
    }

    function buildTiers(info) {
        const raw = (info && info.tiers) ? info.tiers : [];
        const names = ["Best Effort", "Video", "Voice", "Bulk"];
        const rows = [];
        for (let i = 0; i < names.length; i++) {
            const src = uplinkRoot.findTier(raw, names[i], i);
            const kbps = src && isFinite(Number(src.kbps)) ? Math.max(0, Number(src.kbps)) : 0;
            rows.push({
                name: names[i],
                thresh: (src && src.thresh) ? String(src.thresh) : "—",
                kbps: kbps,
                color: uplinkRoot.tierColor(names[i])
            });
        }
        // Descending kbps keeps the largest tier on the left edge of the stacked bar.
        rows.sort(function(a, b) { return b.kbps - a.kbps; });
        return rows;
    }

    // Compact bitrate thresholds (e.g. "21500Kbit" -> "21.5M") so the CAKE
    // legend stays on one calm line. Unrecognized values pass through as-is.
    function shortThresh(raw) {
        if (raw === undefined || raw === null) return "—";
        const s = String(raw).trim();
        if (!s) return "—";
        if (s === "—") return s;
        const m = s.match(/^([0-9]*\.?[0-9]+)\s*([kmgt]?)(?:bit|b)?$/i);
        if (!m) return s;
        const num = parseFloat(m[1]);
        if (!isFinite(num)) return s;
        const unit = m[2].toLowerCase();
        let mb = 0;
        if (unit === "k") mb = num / 1000;
        else if (unit === "m") mb = num;
        else if (unit === "g") mb = num * 1000;
        else if (unit === "t") mb = num * 1000000;
        else return s;
        const rounded = Math.round(mb * 10) / 10;
        const text = Math.abs(rounded - Math.round(rounded)) < 0.05
                   ? String(Math.round(rounded))
                   : rounded.toFixed(1).replace(/\.0$/, "");
        return text + "M";
    }

    function tierColor(name) {
        if (name === "Best Effort") return Theme.accent;
        if (name === "Video") return Qt.rgba(Theme.fgSoft.r, Theme.fgSoft.g, Theme.fgSoft.b, 0.78);
        if (name === "Voice") return Qt.rgba(Theme.tempCold.r, Theme.tempCold.g, Theme.tempCold.b, 0.85);
        return Qt.rgba(Theme.subtextDim.r, Theme.subtextDim.g, Theme.subtextDim.b, 0.75);
    }

    // ═════════════════════════════════════════════════════════════════
    // CONTENT
    // ═════════════════════════════════════════════════════════════════
    ColumnLayout {
        id: contentLayout
        width: uplinkRoot.contentWidth
        spacing: Math.round(12 * Theme.uiScale)

        // ─────────────────────────────────────────────────────────────
        // ROW 1 — HERO PAIR (UPLINK / GATEWAY)
        // ─────────────────────────────────────────────────────────────
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: uplinkRoot.heroHeight
            spacing: Math.round(12 * Theme.uiScale)

            // LEFT HERO — UPLINK
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredWidth: 0
                Layout.fillHeight: true
                radius: Math.round(Theme.radiusPanel * Theme.uiScale)
                color: uplinkRoot.cardBg
                border.width: 0
                clip: true

                // Understated bottom fill meter proportional to signal quality.
                // Inset to match card text margins so rounded corners stay clean.
                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.leftMargin: Math.round(18 * Theme.uiScale)
                    anchors.rightMargin: Math.round(18 * Theme.uiScale)
                    anchors.bottomMargin: Math.round(8 * Theme.uiScale)
                    height: Math.max(2, Math.round(3 * Theme.uiScale))
                    radius: Math.max(1, Math.round(2 * Theme.uiScale))
                    color: uplinkRoot.trackBg
                    border.width: 0

                    Rectangle {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        width: parent.width * Math.max(0, Math.min(1, NetworkService.signalQuality))
                        radius: Math.max(1, Math.round(2 * Theme.uiScale))
                        color: Theme.accent
                        opacity: 0.55
                        border.width: 0
                        Behavior on width { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
                    }
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Math.round(18 * Theme.uiScale)
                    anchors.rightMargin: Math.round(18 * Theme.uiScale)
                    anchors.topMargin: Math.round(12 * Theme.uiScale)
                    anchors.bottomMargin: Math.round(18 * Theme.uiScale)
                    spacing: Math.round(4 * Theme.uiScale)

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Math.round(8 * Theme.uiScale)

                        Rectangle {
                            Layout.alignment: Qt.AlignVCenter
                            implicitWidth: Math.round(6 * Theme.uiScale)
                            implicitHeight: Math.round(6 * Theme.uiScale)
                            radius: width / 2
                            color: NetworkService.isConnected ? Theme.accent : Theme.urgent
                            border.width: 0
                            Behavior on color { ColorAnimation { duration: 180 } }
                        }

                        Text {
                            text: "UPLINK · " + (NetworkService.iface || "—").toUpperCase()
                            color: Theme.subtextDim
                            font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                            font.bold: true
                            font.letterSpacing: 1.0
                            font.family: Theme.fontFamily
                        }
                        Item { Layout.fillWidth: true }

                        Item {
                            id: reconAction
                            Layout.alignment: Qt.AlignVCenter
                            implicitWidth: reconLabel.implicitWidth
                            implicitHeight: Math.round(24 * Theme.uiScale)

                            Text {
                                id: reconLabel
                                anchors.centerIn: parent
                                text: "󰤨 RECON"
                                color: reconMouse.containsMouse ? Theme.accent : Theme.subtext
                                font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                font.bold: true
                                font.letterSpacing: 1.0
                                font.family: Theme.fontFamily
                                Behavior on color { ColorAnimation { duration: 120 } }
                            }

                            MouseArea {
                                id: reconMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: uplinkRoot.scanRequested()
                            }
                        }

                        Item {
                            id: severAction
                            Layout.alignment: Qt.AlignVCenter
                            visible: NetworkService.isConnected
                            implicitWidth: severLabel.implicitWidth
                            implicitHeight: Math.round(24 * Theme.uiScale)

                            Text {
                                id: severLabel
                                anchors.centerIn: parent
                                text: "󰤭 SEVER"
                                color: severMouse.containsMouse ? Theme.urgent : Theme.subtext
                                font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                font.bold: true
                                font.letterSpacing: 1.0
                                font.family: Theme.fontFamily
                                Behavior on color { ColorAnimation { duration: 120 } }
                            }

                            MouseArea {
                                id: severMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: NetworkService.disconnectNetwork()
                            }
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        RowLayout {
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: Math.round(8 * Theme.uiScale)

                            Text {
                                text: NetworkService.isConnected ? String(NetworkService.rssi) : "--"
                                color: Theme.fgSoft
                                font.pixelSize: Math.round(48 * Theme.uiScale)
                                font.bold: true
                                font.family: Theme.fontFamily
                            }

                            Text {
                                Layout.alignment: Qt.AlignBaseline
                                text: "dBm"
                                color: Theme.subtextDim
                                font.pixelSize: Math.round(Theme.fontBody * Theme.uiScale)
                                font.family: Theme.fontFamily
                            }
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: NetworkService.ssid
                        color: Theme.fgSoft
                        font.pixelSize: Math.round(Theme.fontSubtitle * Theme.uiScale)
                        font.bold: true
                        font.family: Theme.fontFamily
                        elide: Text.ElideRight
                    }

                    Text {
                        Layout.fillWidth: true
                        text: NetworkService.band + " · " + NetworkService.phyRate
                        color: Theme.subtextDim
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                        font.family: Theme.fontFamily
                        elide: Text.ElideRight
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Math.round(20 * Theme.uiScale)

                        Text {
                            text: "▼ " + NetworkService.rxRate
                            color: Theme.subtextDim
                            font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                            font.family: Theme.fontFamily
                        }

                        Text {
                            text: "▲ " + NetworkService.txRate
                            color: Theme.subtextDim
                            font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                            font.family: Theme.fontFamily
                        }
                    }
                }
            }

            // RIGHT HERO — GATEWAY / LATENCY
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredWidth: 0
                Layout.fillHeight: true
                radius: Math.round(Theme.radiusPanel * Theme.uiScale)
                color: uplinkRoot.cardBg
                border.width: 0
                clip: true

                ColumnLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Math.round(18 * Theme.uiScale)
                    anchors.rightMargin: Math.round(18 * Theme.uiScale)
                    anchors.topMargin: Math.round(12 * Theme.uiScale)
                    anchors.bottomMargin: Math.round(18 * Theme.uiScale)
                    spacing: Math.round(4 * Theme.uiScale)

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Math.round(8 * Theme.uiScale)

                        Rectangle {
                            Layout.alignment: Qt.AlignVCenter
                            implicitWidth: Math.round(6 * Theme.uiScale)
                            implicitHeight: Math.round(6 * Theme.uiScale)
                            radius: width / 2
                            color: uplinkRoot.gatewayActive ? Theme.accent : Theme.urgent
                            border.width: 0
                            Behavior on color { ColorAnimation { duration: 180 } }
                        }

                        Text {
                            text: "GATEWAY · LATENCY"
                            color: Theme.subtextDim
                            font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                            font.bold: true
                            font.letterSpacing: 1.0
                            font.family: Theme.fontFamily
                        }
                        Item { Layout.fillWidth: true }
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        RowLayout {
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: Math.round(8 * Theme.uiScale)

                            Text {
                                text: uplinkRoot.rttText
                                color: Theme.fgSoft
                                font.pixelSize: Math.round(48 * Theme.uiScale)
                                font.bold: true
                                font.family: Theme.fontFamily
                            }

                            Text {
                                Layout.alignment: Qt.AlignBaseline
                                text: "ms"
                                color: Theme.subtextDim
                                font.pixelSize: Math.round(Theme.fontBody * Theme.uiScale)
                                font.family: Theme.fontFamily
                            }
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: uplinkRoot.gatewayText
                        color: Theme.fgSoft
                        font.pixelSize: Math.round(Theme.fontSubtitle * Theme.uiScale)
                        font.bold: true
                        font.family: Theme.fontFamily
                        elide: Text.ElideRight
                    }

                    Text {
                        Layout.fillWidth: true
                        text: uplinkRoot.ipText
                        color: Theme.subtextDim
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                        font.family: Theme.fontFamily
                        elide: Text.ElideRight
                    }

                    Text {
                        Layout.fillWidth: true
                        text: "DHCP · " + (NetworkService.iface || "—")
                        color: Theme.subtextDim
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                        font.family: Theme.fontFamily
                        elide: Text.ElideRight
                    }
                }
            }
        }

        // ─────────────────────────────────────────────────────────────
        // ROW 2 — 3 COMPACT BENTO TILES (UNBOUND / NFTABLES / MESH·BT)
        // ─────────────────────────────────────────────────────────────
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: uplinkRoot.tileHeight
            spacing: Math.round(12 * Theme.uiScale)

            // TILE 1 — UNBOUND
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredWidth: 0
                Layout.fillHeight: true
                radius: Math.round(Theme.radiusWindow * Theme.uiScale)
                color: uplinkRoot.cardBg
                border.width: 0
                clip: true

                ColumnLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Math.round(18 * Theme.uiScale)
                    anchors.rightMargin: Math.round(18 * Theme.uiScale)
                    anchors.topMargin: Math.round(12 * Theme.uiScale)
                    anchors.bottomMargin: Math.round(12 * Theme.uiScale)
                    spacing: Math.round(4 * Theme.uiScale)

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Math.round(6 * Theme.uiScale)

                        Rectangle {
                            Layout.alignment: Qt.AlignVCenter
                            implicitWidth: Math.round(6 * Theme.uiScale)
                            implicitHeight: Math.round(6 * Theme.uiScale)
                            radius: width / 2
                            color: uplinkRoot.dnsActive ? Theme.accent : Theme.subtextDim
                            border.width: 0
                            Behavior on color { ColorAnimation { duration: 180 } }
                        }

                        Text {
                            text: uplinkRoot.dnsTitle
                            color: Theme.subtextDim
                            font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                            font.bold: true
                            font.letterSpacing: 1.0
                            font.family: Theme.fontFamily
                        }
                        Item { Layout.fillWidth: true }
                    }

                    Item { Layout.fillWidth: true; Layout.fillHeight: true }

                    Text {
                        Layout.fillWidth: true
                        text: uplinkRoot.dnsStatus
                        color: uplinkRoot.dnsActive ? Theme.accent : Theme.fgSoft
                        font.pixelSize: Math.round(Theme.fontTitle * Theme.uiScale)
                        font.bold: true
                        font.family: Theme.fontFamily
                        elide: Text.ElideRight
                    }

                    Text {
                        Layout.fillWidth: true
                        text: uplinkRoot.nameserverText
                        color: Theme.subtextDim
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                        font.family: Theme.fontFamily
                        elide: Text.ElideRight
                    }
                }
            }

            // TILE 2 — NFTABLES
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredWidth: 0
                Layout.fillHeight: true
                radius: Math.round(Theme.radiusWindow * Theme.uiScale)
                color: uplinkRoot.cardBg
                border.width: 0
                clip: true

                ColumnLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Math.round(18 * Theme.uiScale)
                    anchors.rightMargin: Math.round(18 * Theme.uiScale)
                    anchors.topMargin: Math.round(12 * Theme.uiScale)
                    anchors.bottomMargin: Math.round(12 * Theme.uiScale)
                    spacing: Math.round(4 * Theme.uiScale)

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Math.round(6 * Theme.uiScale)

                        Rectangle {
                            Layout.alignment: Qt.AlignVCenter
                            implicitWidth: Math.round(6 * Theme.uiScale)
                            implicitHeight: Math.round(6 * Theme.uiScale)
                            radius: width / 2
                            color: uplinkRoot.firewallActive ? Theme.accent : Theme.subtextDim
                            border.width: 0
                            Behavior on color { ColorAnimation { duration: 180 } }
                        }

                        Text {
                            text: uplinkRoot.firewallTitle
                            color: Theme.subtextDim
                            font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                            font.bold: true
                            font.letterSpacing: 1.0
                            font.family: Theme.fontFamily
                        }
                        Item { Layout.fillWidth: true }
                    }

                    Item { Layout.fillWidth: true; Layout.fillHeight: true }

                    Text {
                        Layout.fillWidth: true
                        text: uplinkRoot.firewallStatus
                        color: uplinkRoot.firewallActive ? Theme.accent : Theme.fgSoft
                        font.pixelSize: Math.round(Theme.fontTitle * Theme.uiScale)
                        font.bold: true
                        font.family: Theme.fontFamily
                        elide: Text.ElideRight
                    }

                    Text {
                        Layout.fillWidth: true
                        text: uplinkRoot.firewallSubtitle || ""
                        color: Theme.subtextDim
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                        font.family: Theme.fontFamily
                        elide: Text.ElideRight
                    }
                }
            }

            // TILE 3 — MESH / BT
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredWidth: 0
                Layout.fillHeight: true
                radius: Math.round(Theme.radiusWindow * Theme.uiScale)
                color: uplinkRoot.cardBg
                border.width: 0
                clip: true

                ColumnLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Math.round(18 * Theme.uiScale)
                    anchors.rightMargin: Math.round(18 * Theme.uiScale)
                    anchors.topMargin: Math.round(12 * Theme.uiScale)
                    anchors.bottomMargin: Math.round(12 * Theme.uiScale)
                    spacing: Math.round(4 * Theme.uiScale)

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Math.round(6 * Theme.uiScale)

                        Rectangle {
                            Layout.alignment: Qt.AlignVCenter
                            implicitWidth: Math.round(6 * Theme.uiScale)
                            implicitHeight: Math.round(6 * Theme.uiScale)
                            radius: width / 2
                            color: (NetworkService.tailscaleActive || BluetoothService.isPowered)
                                   ? Theme.accent
                                   : Theme.subtextDim
                            border.width: 0
                            Behavior on color { ColorAnimation { duration: 180 } }
                        }

                        Text {
                            text: "MESH · BT"
                            color: Theme.subtextDim
                            font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                            font.bold: true
                            font.letterSpacing: 1.0
                            font.family: Theme.fontFamily
                        }
                        Item { Layout.fillWidth: true }

                        Text {
                            text: "›"
                            color: Theme.subtextDim
                            font.pixelSize: Math.round(Theme.fontSubtitle * Theme.uiScale)
                            font.family: Theme.fontFamily
                        }
                    }

                    Item { Layout.fillWidth: true; Layout.fillHeight: true }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Math.round(14 * Theme.uiScale)

                        Item {
                            Layout.alignment: Qt.AlignVCenter
                            implicitWidth: tsText.implicitWidth + Math.round(8 * Theme.uiScale)
                            implicitHeight: Math.round(24 * Theme.uiScale)

                            Text {
                                id: tsText
                                anchors.centerIn: parent
                                text: "TS " + (NetworkService.tailscaleActive ? (NetworkService.tailscaleIp || "—") : "OFF")
                                color: tsMouse.containsMouse
                                       ? Theme.fgSoft
                                       : (NetworkService.tailscaleActive ? Theme.accent : Theme.subtextDim)
                                font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                font.bold: true
                                font.family: Theme.fontFamily
                                Behavior on color { ColorAnimation { duration: 120 } }
                            }

                            MouseArea {
                                id: tsMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: uplinkRoot.meshRequested()
                            }
                        }

                        Item {
                            Layout.alignment: Qt.AlignVCenter
                            implicitWidth: btText.implicitWidth + Math.round(8 * Theme.uiScale)
                            implicitHeight: Math.round(24 * Theme.uiScale)

                            Text {
                                id: btText
                                anchors.centerIn: parent
                                text: "BT " + (BluetoothService.isPowered ? "ON" : "OFF")
                                color: btMouse.containsMouse
                                       ? Theme.fgSoft
                                       : (BluetoothService.isPowered ? Theme.accent : Theme.subtextDim)
                                font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                font.bold: true
                                font.family: Theme.fontFamily
                                Behavior on color { ColorAnimation { duration: 120 } }
                            }

                            MouseArea {
                                id: btMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: uplinkRoot.bluetoothRequested()
                            }
                        }

                        Item { Layout.fillWidth: true }
                    }
                }
            }
        }

        // ─────────────────────────────────────────────────────────────
        // ROW 3 — CAKE INSTRUMENT CARD (QDISC / DIFFSERV TIERS)
        // ─────────────────────────────────────────────────────────────
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: uplinkRoot.cakeHeight
            radius: Math.round(Theme.radiusPanel * Theme.uiScale)
            color: uplinkRoot.cardBg
            border.width: 0
            clip: true

            ColumnLayout {
                anchors.fill: parent
                anchors.leftMargin: Math.round(18 * Theme.uiScale)
                anchors.rightMargin: Math.round(18 * Theme.uiScale)
                anchors.topMargin: Math.round(12 * Theme.uiScale)
                anchors.bottomMargin: Math.round(12 * Theme.uiScale)
                spacing: Math.round(8 * Theme.uiScale)

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(8 * Theme.uiScale)

                    Rectangle {
                        Layout.alignment: Qt.AlignVCenter
                        implicitWidth: Math.round(6 * Theme.uiScale)
                        implicitHeight: Math.round(6 * Theme.uiScale)
                        radius: width / 2
                        color: uplinkRoot.cakeActive ? Theme.accent : Theme.subtextDim
                        border.width: 0
                        Behavior on color { ColorAnimation { duration: 180 } }
                    }

                    Text {
                        text: "CAKE · QDISC"
                        color: Theme.subtextDim
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                        font.bold: true
                        font.letterSpacing: 1.0
                        font.family: Theme.fontFamily
                    }
                    Item { Layout.fillWidth: true }

                    Text {
                        text: uplinkRoot.cakeMode
                        color: uplinkRoot.cakeActive ? Theme.accent : Theme.subtextDim
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                        font.bold: true
                        font.family: Theme.fontFamily
                    }

                    Text {
                        text: uplinkRoot.cakeBandwidth
                        color: Theme.subtextDim
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                        font.bold: true
                        font.family: Theme.fontFamily
                    }

                    Text {
                        text: "rtt " + uplinkRoot.cakeRtt
                        color: Theme.subtextDim
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                        font.bold: true
                        font.family: Theme.fontFamily
                    }
                }

                // Active CAKE body: priority-share stacked bar + legend + live stats
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    visible: uplinkRoot.cakeActive
                    spacing: Math.round(8 * Theme.uiScale)

                    // GitHub-language-bar-style share (kbps / sum(kbps)), largest left
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: Math.round(10 * Theme.uiScale)
                        radius: Math.round(5 * Theme.uiScale)
                        color: Qt.rgba(1, 1, 1, 0.06)
                        border.width: 0
                        clip: true

                        RowLayout {
                            anchors.fill: parent
                            spacing: Math.round(2 * Theme.uiScale)

                            Repeater {
                                model: uplinkRoot.tierModel

                                delegate: Rectangle {
                                    id: tierSeg
                                    required property var modelData
                                    Layout.fillHeight: true
                                    Layout.fillWidth: true
                                    Layout.preferredWidth: Math.max(4, tierSeg.modelData.kbps)
                                    color: tierSeg.modelData.color
                                    border.width: 0
                                }
                            }
                        }
                    }

                    // Compact color-coded legend (wraps only on very narrow panes)
                    Flow {
                        Layout.fillWidth: true
                        spacing: Math.round(14 * Theme.uiScale)

                        Repeater {
                            model: uplinkRoot.tierModel

                            delegate: RowLayout {
                                id: legendItem
                                required property var modelData
                                spacing: Math.round(4 * Theme.uiScale)

                                Rectangle {
                                    Layout.alignment: Qt.AlignVCenter
                                    Layout.preferredWidth: Math.round(6 * Theme.uiScale)
                                    Layout.preferredHeight: Math.round(6 * Theme.uiScale)
                                    radius: Math.round(3 * Theme.uiScale)
                                    color: legendItem.modelData.color
                                    border.width: 0
                                }

                                Text {
                                    text: legendItem.modelData.name
                                    color: Theme.subtextDim
                                    font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                    font.family: Theme.fontFamily
                                }

                                Text {
                                    text: uplinkRoot.shortThresh(legendItem.modelData.thresh)
                                    color: Theme.fgSoft
                                    font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                    font.bold: true
                                    font.family: Theme.fontFamily
                                }
                            }
                        }
                    }

                    Item { Layout.fillWidth: true; Layout.fillHeight: true }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Math.round(4 * Theme.uiScale)

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Math.round(8 * Theme.uiScale)

                            Text {
                                Layout.fillWidth: true
                                text: uplinkRoot.cakeDroppedText
                                color: Theme.subtextDim
                                font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                font.family: Theme.fontFamily
                                elide: Text.ElideRight
                            }

                            Text {
                                text: uplinkRoot.cakeMemText
                                color: Theme.subtextDim
                                font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                font.family: Theme.fontFamily
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: Math.max(2, Math.round(3 * Theme.uiScale))
                            radius: Math.max(1, Math.round(1.5 * Theme.uiScale))
                            color: uplinkRoot.trackBg
                            border.width: 0
                            clip: true

                            Rectangle {
                                anchors.left: parent.left
                                anchors.top: parent.top
                                anchors.bottom: parent.bottom
                                width: parent.width * uplinkRoot.memFill
                                radius: Math.max(1, Math.round(1.5 * Theme.uiScale))
                                color: Theme.accent
                                opacity: 0.65
                                border.width: 0
                                Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                            }
                        }
                    }
                }

                // Inactive fallback
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    visible: !uplinkRoot.cakeActive

                    Text {
                        anchors.centerIn: parent
                        text: "QDISC · " + (uplinkRoot.cakeData.qdisc || "none").toUpperCase()
                        color: Theme.subtextDim
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                        font.family: Theme.fontFamily
                    }
                }
            }
        }
    }
}
