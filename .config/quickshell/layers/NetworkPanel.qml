import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../services"
import "../components"
import "../modules/network"

// ─────────────────────────────────────────────────────────────────────────
// NETWORK TERMINAL
// A monolithic bottom-right instrument. Three persistent rails
// (UPLINK / PERIPHERALS / MESH) plus a transient RECON page. The outer
// window never resizes; every page scrolls internally.
// ─────────────────────────────────────────────────────────────────────────
EdgeDrawer {
    id: networkPanelRoot

    // "uplink" | "recon" | "peripherals" | "mesh"
    property string mode: "uplink"

    Connections {
        target: networkPanelRoot
        function onIsOpenChanged() {
            BluetoothService.active = networkPanelRoot.isOpen;
            if (!networkPanelRoot.isOpen) {
                networkPanelRoot.mode = "uplink";
            } else if (networkPanelRoot.mode === "peripherals") {
                BluetoothService.refresh();
            }
        }
    }

    onModeChanged: {
        if (mode === "peripherals") BluetoothService.refresh();
    }

    edge: "bottom"
    WlrLayershell.namespace: "quickshell-network"
    WlrLayershell.layer: WlrLayer.Overlay
    // Only RECON needs keyboard input (the inline passphrase field); every
    // other page stays hands-off so the panel never steals focus.
    WlrLayershell.keyboardFocus: networkPanelRoot.mode === "recon"
                                 ? WlrKeyboardFocus.OnDemand
                                 : WlrKeyboardFocus.None

    anchors {
        bottom: true
        right: true
    }

    margins {
        bottom: 0
        right: 14
    }

    panelWidth: Math.round(680 * Theme.uiScale)
    panelHeight: Math.round(568 * Theme.uiScale)
    restingMargin: Math.round(24 * Theme.uiScale)
    contentMargin: Math.round(24 * Theme.uiScale)

        ColumnLayout {
            anchors.fill: parent
            spacing: Math.round(16 * Theme.uiScale)

            // ═══════════════════════════════════════════════════════════
            // HEADER RAIL
            // ═══════════════════════════════════════════════════════════
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.round(26 * Theme.uiScale)

                RowLayout {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 9

                    Rectangle {
                        width: 6
                        height: 6
                        radius: 3
                        color: NetworkService.isConnected ? Theme.accent : Theme.urgent
                        Behavior on color {
                            ColorAnimation { duration: Theme.hoverDuration; easing.type: Easing.OutCubic }
                        }
                    }

                    Text {
                        text: "NETWORK TERMINAL"
                        color: Theme.subtextDim
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                        font.bold: true
                        font.letterSpacing: 1.8
                        font.family: Theme.fontFamily
                    }
                }

                Row {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Math.round(20 * Theme.uiScale)

                    Repeater {
                        model: [
                            { id: "uplink", label: "UPLINK" },
                            { id: "peripherals", label: "PERIPHERALS" },
                            { id: "mesh", label: "MESH" }
                        ]

                        delegate: Item {
                            id: railItem
                            width: railLabel.implicitWidth + 6
                            height: Math.round(24 * Theme.uiScale)

                            readonly property bool isActive: networkPanelRoot.mode === modelData.id
                                || (modelData.id === "uplink" && networkPanelRoot.mode === "recon")

                            Text {
                                id: railLabel
                                anchors.centerIn: parent
                                text: modelData.label
                                color: railItem.isActive
                                       ? Theme.fgSoft
                                       : (railMouse.containsMouse ? Theme.subtext : Theme.subtextDim)
                                font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                font.bold: true
                                font.letterSpacing: 1.2
                                font.family: Theme.fontFamily
                                Behavior on color { ColorAnimation { duration: 140 } }
                            }

                            Rectangle {
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.bottom: parent.bottom
                                width: parent.width
                                height: 1
                                color: Theme.accent
                                opacity: railItem.isActive ? 0.9 : 0.0
                                Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                            }

                            MouseArea {
                                id: railMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: networkPanelRoot.mode = modelData.id
                            }
                        }
                    }
                }
            }

            // Hairline under the rail
            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Qt.rgba(255, 255, 255, 0.06)
            }

            // ═══════════════════════════════════════════════════════════
            // PAGE STACK (fixed height, internal scroll per page)
            // ═══════════════════════════════════════════════════════════
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true

                MasterView {
                    anchors.fill: parent
                    opacity: networkPanelRoot.mode === "uplink" ? 1.0 : 0.0
                    visible: opacity > 0.01
                    enabled: opacity > 0.5
                    Behavior on opacity { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }

                    onScanRequested: {
                        NetworkService.scan();
                        networkPanelRoot.mode = "recon";
                    }
                    onMeshRequested: networkPanelRoot.mode = "mesh"
                    onBluetoothRequested: networkPanelRoot.mode = "peripherals"
                }

                WifiScannerModal {
                    anchors.fill: parent
                    opacity: networkPanelRoot.mode === "recon" ? 1.0 : 0.0
                    visible: opacity > 0.01
                    enabled: opacity > 0.5
                    Behavior on opacity { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }

                    onBackClicked: networkPanelRoot.mode = "uplink"
                }

                BluetoothModal {
                    anchors.fill: parent
                    opacity: networkPanelRoot.mode === "peripherals" ? 1.0 : 0.0
                    visible: opacity > 0.01
                    enabled: opacity > 0.5
                    Behavior on opacity { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }
                }

                MeshModal {
                    anchors.fill: parent
                    opacity: networkPanelRoot.mode === "mesh" ? 1.0 : 0.0
                    visible: opacity > 0.01
                    enabled: opacity > 0.5
                    Behavior on opacity { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }
                }
            }
        }
}
