pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "../../services"
import "../../components"

// UPLINK deck — three calm borderless layers: full-width uplink hero card,
// quiet status strip, and CAKE/QDISC instrument card. Fits the 461px panel
// pane at 1440p without vertical scrolling.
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
    readonly property color cardBg: Theme.cardBg
    readonly property color trackBg: Theme.cardInset

    // 206 + 16 + 112 + 16 + 98 = 448 <= 461 (panel inner height @ 1440p)
    readonly property int heroHeight: Math.round(206 * Theme.uiScale)
    readonly property int stripHeight: Math.round(112 * Theme.uiScale)
    readonly property int cakeHeight: Math.round(98 * Theme.uiScale)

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
    readonly property string rttText: {
        if (!NetworkService.isConnected) return "—";
        const n = uplinkRoot.numericPart(NetworkService.rtt);
        return n.length > 0 ? n : "--";
    }
    readonly property string cakeMode: (uplinkRoot.cakeData.mode || "—").toUpperCase()
    readonly property string cakeBandwidth: uplinkRoot.cakeData.bandwidth || "—"
    readonly property string cakeRtt: uplinkRoot.cakeData.rtt || "—"
    readonly property var tierModel: uplinkRoot.buildTiers(uplinkRoot.cakeData)
    readonly property real totalTierKbps: {
        let sum = 0;
        for (let i = 0; i < uplinkRoot.tierModel.length; i++) {
            const kbps = Number(uplinkRoot.tierModel[i].kbps);
            if (isFinite(kbps) && kbps > 0) sum += kbps;
        }
        return sum;
    }

    function numericPart(raw) {
        if (raw === undefined || raw === null) return "";
        const m = String(raw).match(/\d+(?:\.\d+)?/);
        return m ? m[0] : "";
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
    // CONTENT — 3 calm layers
    // ═════════════════════════════════════════════════════════════════
    ColumnLayout {
        id: contentLayout
        width: uplinkRoot.contentWidth
        spacing: Math.round(16 * Theme.uiScale)

        // ─────────────────────────────────────────────────────────────
        // LAYER 1 — SINGLE FULL-WIDTH UPLINK HERO CARD
        // ─────────────────────────────────────────────────────────────
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: uplinkRoot.heroHeight
            radius: Math.round(Theme.radiusPanel * Theme.uiScale)
            color: uplinkRoot.cardBg
            border.width: 0
            clip: true

            ColumnLayout {
                anchors.fill: parent
                anchors.leftMargin: Math.round(18 * Theme.uiScale)
                anchors.rightMargin: Math.round(18 * Theme.uiScale)
                anchors.topMargin: Math.round(12 * Theme.uiScale)
                anchors.bottomMargin: Math.round(16 * Theme.uiScale)
                spacing: Math.round(4 * Theme.uiScale)

                // Header row — status glyph, title, quiet text actions
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(8 * Theme.uiScale)

                    Text {
                        Layout.alignment: Qt.AlignVCenter
                        text: NetworkService.isWired ? "󰈀" : "󰤨"
                        color: NetworkService.isConnected ? Theme.accent : Theme.urgent
                        font.pixelSize: Math.round(Theme.fontSubtitle * Theme.uiScale)
                        font.family: Theme.fontFamily
                        Behavior on color { ColorAnimation { duration: Theme.hoverDuration } }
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

                    RowLayout {
                        Layout.alignment: Qt.AlignVCenter
                        spacing: Math.round(20 * Theme.uiScale)

                        // Understated clickable pill actions with mutual breathing room
                        Rectangle {
                            id: reconAction
                            Layout.alignment: Qt.AlignVCenter
                            implicitWidth: reconLabel.implicitWidth + Math.round(20 * Theme.uiScale)
                            implicitHeight: Math.round(26 * Theme.uiScale)
                            radius: Math.round(13 * Theme.uiScale)
                            color: reconMouse.containsMouse
                                   ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.24)
                                   : Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.10)
                            border.width: 0
                            Behavior on color { ColorAnimation { duration: 120 } }

                            Text {
                                id: reconLabel
                                anchors.centerIn: parent
                                text: "󰤨 RECON"
                                color: Theme.accent
                                font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                font.bold: true
                                font.letterSpacing: 1.0
                                font.family: Theme.fontFamily
                            }

                            MouseArea {
                                id: reconMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: uplinkRoot.scanRequested()
                            }
                        }

                        Rectangle {
                            id: severAction
                            Layout.alignment: Qt.AlignVCenter
                            visible: NetworkService.isConnected
                            implicitWidth: severLabel.implicitWidth + Math.round(20 * Theme.uiScale)
                            implicitHeight: Math.round(26 * Theme.uiScale)
                            radius: Math.round(13 * Theme.uiScale)
                            color: severMouse.containsMouse
                                   ? Qt.rgba(Theme.urgent.r, Theme.urgent.g, Theme.urgent.b, 0.24)
                                   : Qt.rgba(Theme.urgent.r, Theme.urgent.g, Theme.urgent.b, 0.08)
                            border.width: 0
                            Behavior on color { ColorAnimation { duration: 120 } }

                            Text {
                                id: severLabel
                                anchors.centerIn: parent
                                text: "󰤭 SEVER"
                                color: Theme.urgent
                                font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                font.bold: true
                                font.letterSpacing: 1.0
                                font.family: Theme.fontFamily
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
                }

                // Hero body — two aligned columns: signal/ssid (left) and rtt/route (right)
                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: Math.round(16 * Theme.uiScale)

                    // Left column — SIGNAL metric + SSID/Band metadata
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.fillHeight: true
                        Layout.alignment: Qt.AlignLeft | Qt.AlignTop
                        spacing: Math.round(2 * Theme.uiScale)

                        Text {
                            text: "SIGNAL"
                            color: Theme.subtextDim
                            font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                            font.bold: true
                            font.letterSpacing: 1.0
                            font.family: Theme.fontFamily
                        }

                        RowLayout {
                            spacing: Math.round(4 * Theme.uiScale)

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

                        Item { Layout.fillHeight: true }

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
                            text: NetworkService.band
                            color: Theme.subtextDim
                            font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                            font.family: Theme.fontFamily
                            elide: Text.ElideRight
                        }
                    }

                    // Right column — RTT metric + IP → Gateway route, starting on the center axis
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.fillHeight: true
                        Layout.alignment: Qt.AlignLeft | Qt.AlignTop
                        spacing: Math.round(2 * Theme.uiScale)

                        Text {
                            Layout.alignment: Qt.AlignLeft
                            text: "RTT"
                            color: Theme.subtextDim
                            font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                            font.bold: true
                            font.letterSpacing: 1.0
                            font.family: Theme.fontFamily
                        }

                        RowLayout {
                            Layout.alignment: Qt.AlignLeft
                            spacing: Math.round(4 * Theme.uiScale)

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

                        Item { Layout.fillHeight: true }

                        Text {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignLeft
                            horizontalAlignment: Text.AlignLeft
                            text: (NetworkService.ip || "—") + " → " + (NetworkService.gateway || "—")
                            color: Theme.fgSoft
                            font.pixelSize: Math.round(Theme.fontSubtitle * Theme.uiScale)
                            font.bold: true
                            font.family: Theme.fontFamily
                            elide: Text.ElideRight
                        }

                        // Empty spacer keeps the route on the same baseline as SSID.
                        Text {
                            Layout.alignment: Qt.AlignLeft
                            text: " "
                            font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                        }
                    }
                }
            }
        }

        // ─────────────────────────────────────────────────────────────
        // LAYER 2 — SINGLE QUIET STATUS STRIP CARD
        // ─────────────────────────────────────────────────────────────
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: uplinkRoot.stripHeight
            radius: Math.round(Theme.radiusPanel * Theme.uiScale)
            color: uplinkRoot.cardBg
            border.width: 0
            clip: true

            GridLayout {
                anchors.fill: parent
                anchors.leftMargin: Math.round(18 * Theme.uiScale)
                anchors.rightMargin: Math.round(18 * Theme.uiScale)
                anchors.topMargin: Math.round(12 * Theme.uiScale)
                anchors.bottomMargin: Math.round(12 * Theme.uiScale)
                columns: 4
                columnSpacing: Math.round(16 * Theme.uiScale)
                rowSpacing: 0
                Layout.fillWidth: true
                Layout.fillHeight: true

                // Four strictly equal 25% columns, vertically centred.
                // DNS
                Item {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.fillHeight: true
                    Layout.alignment: Qt.AlignVCenter

                    ColumnLayout {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: Math.round(2 * Theme.uiScale)

                        RowLayout {
                            spacing: Math.round(6 * Theme.uiScale)

                            Text {
                                Layout.alignment: Qt.AlignVCenter
                                text: "󰒃"
                                color: uplinkRoot.dnsActive ? Theme.accent : Theme.subtextDim
                                font.pixelSize: Math.round(18 * Theme.uiScale)
                                font.family: Theme.fontFamily
                                Behavior on color { ColorAnimation { duration: Theme.hoverDuration } }
                            }

                            Text {
                                text: uplinkRoot.dnsTitle
                                color: Theme.subtextDim
                                font.pixelSize: Math.round(Theme.fontSubtitle * Theme.uiScale)
                                font.bold: true
                                font.family: Theme.fontFamily
                            }
                        }

                        Text {
                            text: uplinkRoot.dnsStatus
                            color: uplinkRoot.dnsActive ? Theme.accent : Theme.subtextDim
                            font.pixelSize: Math.round(24 * Theme.uiScale)
                            font.bold: true
                            font.family: Theme.fontFamily
                        }
                    }
                }

                // Firewall
                Item {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.fillHeight: true
                    Layout.alignment: Qt.AlignVCenter

                    ColumnLayout {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: Math.round(2 * Theme.uiScale)

                        RowLayout {
                            spacing: Math.round(6 * Theme.uiScale)

                            Text {
                                Layout.alignment: Qt.AlignVCenter
                                text: "󰦝"
                                color: uplinkRoot.firewallActive ? Theme.accent : Theme.subtextDim
                                font.pixelSize: Math.round(18 * Theme.uiScale)
                                font.family: Theme.fontFamily
                                Behavior on color { ColorAnimation { duration: Theme.hoverDuration } }
                            }

                            Text {
                                text: uplinkRoot.firewallTitle
                                color: Theme.subtextDim
                                font.pixelSize: Math.round(Theme.fontSubtitle * Theme.uiScale)
                                font.bold: true
                                font.family: Theme.fontFamily
                            }
                        }

                        Text {
                            text: uplinkRoot.firewallStatus
                            color: uplinkRoot.firewallActive ? Theme.accent : Theme.subtextDim
                            font.pixelSize: Math.round(24 * Theme.uiScale)
                            font.bold: true
                            font.family: Theme.fontFamily
                        }
                    }
                }

                // Tailscale (clickable)
                Item {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.fillHeight: true
                    Layout.alignment: Qt.AlignVCenter

                    ColumnLayout {
                        id: tsCol
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: Math.round(2 * Theme.uiScale)

                        RowLayout {
                            spacing: Math.round(6 * Theme.uiScale)

                            Text {
                                Layout.alignment: Qt.AlignVCenter
                                text: "󰖂"
                                color: NetworkService.tailscaleActive ? Theme.accent : Theme.subtextDim
                                font.pixelSize: Math.round(18 * Theme.uiScale)
                                font.family: Theme.fontFamily
                                Behavior on color { ColorAnimation { duration: Theme.hoverDuration } }
                            }

                            Text {
                                text: "TS"
                                color: Theme.subtextDim
                                font.pixelSize: Math.round(Theme.fontSubtitle * Theme.uiScale)
                                font.bold: true
                                font.family: Theme.fontFamily
                            }
                        }

                        Text {
                            text: NetworkService.tailscaleActive ? "ON" : "OFF"
                            color: tsMouse.containsMouse
                                   ? Theme.fgSoft
                                   : (NetworkService.tailscaleActive ? Theme.accent : Theme.subtextDim)
                            font.pixelSize: Math.round(24 * Theme.uiScale)
                            font.bold: true
                            font.family: Theme.fontFamily
                            Behavior on color { ColorAnimation { duration: 120 } }
                        }
                    }

                    MouseArea {
                        id: tsMouse
                        anchors.fill: tsCol
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: uplinkRoot.meshRequested()
                    }
                }

                // Bluetooth (clickable)
                Item {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.fillHeight: true
                    Layout.alignment: Qt.AlignVCenter

                    ColumnLayout {
                        id: btCol
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: Math.round(2 * Theme.uiScale)

                        RowLayout {
                            spacing: Math.round(6 * Theme.uiScale)

                            Text {
                                Layout.alignment: Qt.AlignVCenter
                                text: "󰂯"
                                color: BluetoothService.isPowered ? Theme.accent : Theme.subtextDim
                                font.pixelSize: Math.round(18 * Theme.uiScale)
                                font.family: Theme.fontFamily
                                Behavior on color { ColorAnimation { duration: Theme.hoverDuration } }
                            }

                            Text {
                                text: "BT"
                                color: Theme.subtextDim
                                font.pixelSize: Math.round(Theme.fontSubtitle * Theme.uiScale)
                                font.bold: true
                                font.family: Theme.fontFamily
                            }
                        }

                        Text {
                            text: (BluetoothService.isPowered ? "ON" : "OFF") + " ›"
                            color: btMouse.containsMouse
                                   ? Theme.fgSoft
                                   : (BluetoothService.isPowered ? Theme.accent : Theme.subtextDim)
                            font.pixelSize: Math.round(24 * Theme.uiScale)
                            font.bold: true
                            font.family: Theme.fontFamily
                            Behavior on color { ColorAnimation { duration: 120 } }
                        }
                    }

                    MouseArea {
                        id: btMouse
                        anchors.fill: btCol
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: uplinkRoot.bluetoothRequested()
                    }
                }
            }
        }

        // ─────────────────────────────────────────────────────────────
        // LAYER 3 — CALM CAKE · QDISC CARD
        // ─────────────────────────────────────────────────────────────
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: uplinkRoot.cakeHeight
            radius: Math.round(Theme.radiusPanel * Theme.uiScale)
            color: uplinkRoot.cardBg
            border.width: 0
            clip: true

            ColumnLayout {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: Math.round(18 * Theme.uiScale)
                anchors.rightMargin: Math.round(18 * Theme.uiScale)
                anchors.verticalCenter: parent.verticalCenter
                spacing: Math.round(12 * Theme.uiScale)

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(8 * Theme.uiScale)

                    Text {
                        Layout.alignment: Qt.AlignVCenter
                        text: "󰓅"
                        color: uplinkRoot.cakeActive ? Theme.accent : Theme.subtextDim
                        font.pixelSize: Math.round(Theme.fontBody * Theme.uiScale)
                        font.family: Theme.fontFamily
                        Behavior on color { ColorAnimation { duration: Theme.hoverDuration } }
                    }

                    Text {
                        text: uplinkRoot.cakeActive
                              ? "CAKE · QDISC"
                              : "QDISC · " + (uplinkRoot.cakeData.qdisc || "none").toUpperCase()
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

                // Active CAKE body: priority-share stacked bar + legend
                ColumnLayout {
                    Layout.fillWidth: true
                    visible: uplinkRoot.cakeActive
                    spacing: Math.round(8 * Theme.uiScale)

                    // GitHub-language-bar-style share (kbps / sum(kbps)), largest left
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: Math.round(10 * Theme.uiScale)
                        radius: Math.round(5 * Theme.uiScale)
                        color: uplinkRoot.trackBg
                        border.width: 0
                        clip: true

                        Row {
                            id: cakeBarRow
                            anchors.fill: parent
                            spacing: Math.round(2 * Theme.uiScale)

                            Repeater {
                                model: uplinkRoot.tierModel

                                delegate: Rectangle {
                                    id: tierSeg
                                    required property var modelData
                                    width: Math.max(4, (cakeBarRow.width - (uplinkRoot.tierModel.length - 1) * cakeBarRow.spacing) * (tierSeg.modelData.kbps / Math.max(1, uplinkRoot.totalTierKbps)))
                                    height: cakeBarRow.height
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
                }

                // Inactive fallback
                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.round(20 * Theme.uiScale)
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
