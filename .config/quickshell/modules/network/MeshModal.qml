import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "../../services"
import "../../components"

// MESH deck — single-page view for Tailscale WireGuard overlay and
// networkctl link inventory. Fits the 461px panel pane at 1440p without scroll.
Flickable {
    id: meshRoot

    readonly property int heroHeight: Math.round(256 * Theme.uiScale)
    readonly property int interfacesHeight: Math.round(182 * Theme.uiScale)

    readonly property var services: NetworkService.services || ({})
    readonly property var links: NetworkService.networkctlLinks || []

    contentWidth: width
    contentHeight: contentLayout.implicitHeight
    flickableDirection: Flickable.VerticalFlick
    interactive: contentHeight > height
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    ScrollBar.vertical: ModernScrollBar { targetFlickable: meshRoot }

    // 256 + 12 + 182 = 450 <= 461 (panel inner height @ 1440p)
    ColumnLayout {
        id: contentLayout
        width: meshRoot.contentWidth
        spacing: Math.round(12 * Theme.uiScale)

        // ─────────────────────────────────────────────────────────────
        // CARD 1 — TAILSCALE WIREGUARD
        // ─────────────────────────────────────────────────────────────
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: meshRoot.heroHeight
            radius: Math.round(Theme.radiusPanel * Theme.uiScale)
            color: Theme.cardBg
            border.width: 0
            clip: true

            ColumnLayout {
                anchors.fill: parent
                anchors.leftMargin: Math.round(16 * Theme.uiScale)
                anchors.rightMargin: Math.round(16 * Theme.uiScale)
                anchors.topMargin: Math.round(14 * Theme.uiScale)
                anchors.bottomMargin: Math.round(14 * Theme.uiScale)
                spacing: Math.round(10 * Theme.uiScale)

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(8 * Theme.uiScale)

                    Rectangle {
                        Layout.alignment: Qt.AlignVCenter
                        implicitWidth: Math.round(6 * Theme.uiScale)
                        implicitHeight: Math.round(6 * Theme.uiScale)
                        radius: width / 2
                        color: NetworkService.tailscaleActive ? Theme.accent : Theme.subtextDim
                        border.width: 0
                        Behavior on color { ColorAnimation { duration: Theme.hoverDuration } }
                    }

                    Text {
                        text: "TAILSCALE · WIREGUARD"
                        color: Theme.subtextDim
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                        font.bold: true
                        font.letterSpacing: 1.0
                        font.family: Theme.fontFamily
                    }

                    Item { Layout.fillWidth: true }

                    Rectangle {
                        id: togglePill
                        Layout.alignment: Qt.AlignVCenter
                        implicitWidth: toggleLabel.implicitWidth + Math.round(20 * Theme.uiScale)
                        implicitHeight: Math.round(26 * Theme.uiScale)
                        radius: Math.round(13 * Theme.uiScale)
                        border.width: 0
                        color: NetworkService.tailscaleActive
                               ? (toggleMouse.pressed
                                  ? Qt.tint(Theme.cardBgPressed, Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.20))
                                  : (toggleMouse.containsMouse
                                     ? Qt.tint(Theme.cardBgHover, Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.20))
                                     : Qt.tint(Theme.cardBg, Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.14))))
                               : (toggleMouse.pressed
                                  ? Theme.cardBgPressed
                                  : (toggleMouse.containsMouse ? Theme.cardBgHover : Theme.cardInset))
                        Behavior on color { ColorAnimation { duration: 120 } }

                        Text {
                            id: toggleLabel
                            anchors.centerIn: parent
                            text: "TOGGLE TUNNEL"
                            color: NetworkService.tailscaleActive ? Theme.accent : Theme.fgSoft
                            font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                            font.bold: true
                            font.letterSpacing: 1.0
                            font.family: Theme.fontFamily
                        }

                        MouseArea {
                            id: toggleMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: NetworkService.toggleTailscale()
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(14 * Theme.uiScale)

                    Text {
                        Layout.alignment: Qt.AlignVCenter
                        text: NetworkService.tailscaleActive ? "ACTIVE" : "STANDBY"
                        color: NetworkService.tailscaleActive ? Theme.accent : Theme.fgSoft
                        font.pixelSize: Math.round(32 * Theme.uiScale)
                        font.bold: true
                        font.family: Theme.fontFamily
                    }

                    ColumnLayout {
                        Layout.alignment: Qt.AlignVCenter
                        Layout.fillWidth: true
                        spacing: Math.round(1 * Theme.uiScale)

                        Text {
                            Layout.fillWidth: true
                            text: NetworkService.tailscaleActive
                                  ? NetworkService.tailscaleIp
                                  : "Disconnected"
                            color: Theme.fgSoft
                            font.pixelSize: Math.round(Theme.fontSubtitle * Theme.uiScale)
                            font.family: Theme.fontFamily
                            elide: Text.ElideRight
                        }

                        Text {
                            Layout.fillWidth: true
                            text: "tailscaled " + (meshRoot.services.tailscaled || "unknown")
                            color: Theme.subtextDim
                            font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                            font.family: Theme.fontFamily
                            elide: Text.ElideRight
                        }
                    }
                }

                // 3-node mesh diagram: THIS NODE ⇄ table 52 / WG ⇄ TAILNET
                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredHeight: Math.round(96 * Theme.uiScale)
                    spacing: Math.round(Theme.spaceXS * Theme.uiScale)

                    Item {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 0
                        Layout.fillHeight: true

                        Column {
                            anchors.centerIn: parent
                            spacing: Math.round(3 * Theme.uiScale)

                            Rectangle {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: Math.round(6 * Theme.uiScale)
                                height: Math.round(6 * Theme.uiScale)
                                radius: width / 2
                                color: NetworkService.tailscaleActive ? Theme.accent : Theme.subtextDim
                                border.width: 0
                                Behavior on color { ColorAnimation { duration: Theme.hoverDuration } }
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "THIS NODE"
                                color: NetworkService.tailscaleActive ? Theme.fgSoft : Theme.subtextDim
                                font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                font.bold: true
                                font.family: Theme.fontFamily
                            }
                        }
                    }

                    // Connector 1
                    Item {
                        id: conn1
                        Layout.preferredWidth: Math.round(56 * Theme.uiScale)
                        Layout.fillHeight: true
                        clip: true

                        Row {
                            id: conn1Row
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width
                            spacing: Math.round(4 * Theme.uiScale)

                            Repeater {
                                model: 6
                                Rectangle {
                                    width: (conn1Row.width - 5 * conn1Row.spacing) / 6
                                    height: 1
                                    color: NetworkService.tailscaleActive
                                           ? Qt.tint(Theme.cardBg, Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.55))
                                           : Theme.cardBgPressed
                                    Behavior on color { ColorAnimation { duration: Theme.hoverDuration; easing.type: Easing.OutCubic } }
                                }
                            }
                        }

                        Rectangle {
                            width: 4
                            height: 4
                            radius: 2
                            color: NetworkService.tailscaleActive ? Theme.accent : Theme.subtextDim
                            opacity: 0.6
                            anchors.verticalCenter: parent.verticalCenter
                            x: 0
                        }

                        Rectangle {
                            width: 4
                            height: 4
                            radius: 2
                            color: NetworkService.tailscaleActive ? Theme.accent : Theme.subtextDim
                            opacity: 0.6
                            anchors.verticalCenter: parent.verticalCenter
                            x: Math.max(0, conn1.width - 4)
                        }

                        Rectangle {
                            width: 4
                            height: 4
                            radius: 2
                            color: Theme.accent
                            visible: NetworkService.tailscaleActive
                            anchors.verticalCenter: parent.verticalCenter
                            NumberAnimation on x {
                                from: 0
                                to: Math.max(0, conn1.width - 4)
                                duration: 1500
                                loops: Animation.Infinite
                                easing.type: Easing.InOutSine
                                running: NetworkService.tailscaleActive && meshRoot.visible
                            }
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 0
                        Layout.fillHeight: true

                        Column {
                            anchors.centerIn: parent
                            spacing: Math.round(3 * Theme.uiScale)

                            Rectangle {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: Math.round(6 * Theme.uiScale)
                                height: Math.round(6 * Theme.uiScale)
                                radius: width / 2
                                color: NetworkService.tailscaleActive ? Theme.accent : Theme.subtextDim
                                border.width: 0
                                Behavior on color { ColorAnimation { duration: Theme.hoverDuration } }
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "table 52 / WG"
                                color: NetworkService.tailscaleActive ? Theme.fgSoft : Theme.subtextDim
                                font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                font.bold: true
                                font.family: Theme.fontFamily
                            }
                        }
                    }

                    // Connector 2
                    Item {
                        id: conn2
                        Layout.preferredWidth: Math.round(56 * Theme.uiScale)
                        Layout.fillHeight: true
                        clip: true

                        Row {
                            id: conn2Row
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width
                            spacing: Math.round(4 * Theme.uiScale)

                            Repeater {
                                model: 6
                                Rectangle {
                                    width: (conn2Row.width - 5 * conn2Row.spacing) / 6
                                    height: 1
                                    color: NetworkService.tailscaleActive
                                           ? Qt.tint(Theme.cardBg, Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.55))
                                           : Theme.cardBgPressed
                                    Behavior on color { ColorAnimation { duration: Theme.hoverDuration; easing.type: Easing.OutCubic } }
                                }
                            }
                        }

                        Rectangle {
                            width: 4
                            height: 4
                            radius: 2
                            color: NetworkService.tailscaleActive ? Theme.accent : Theme.subtextDim
                            opacity: 0.6
                            anchors.verticalCenter: parent.verticalCenter
                            x: 0
                        }

                        Rectangle {
                            width: 4
                            height: 4
                            radius: 2
                            color: NetworkService.tailscaleActive ? Theme.accent : Theme.subtextDim
                            opacity: 0.6
                            anchors.verticalCenter: parent.verticalCenter
                            x: Math.max(0, conn2.width - 4)
                        }

                        Rectangle {
                            width: 4
                            height: 4
                            radius: 2
                            color: Theme.accent
                            visible: NetworkService.tailscaleActive
                            anchors.verticalCenter: parent.verticalCenter
                            NumberAnimation on x {
                                from: 0
                                to: Math.max(0, conn2.width - 4)
                                duration: 1500
                                loops: Animation.Infinite
                                easing.type: Easing.InOutSine
                                running: NetworkService.tailscaleActive && meshRoot.visible
                            }
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 0
                        Layout.fillHeight: true

                        Column {
                            anchors.centerIn: parent
                            spacing: Math.round(3 * Theme.uiScale)

                            Rectangle {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: Math.round(6 * Theme.uiScale)
                                height: Math.round(6 * Theme.uiScale)
                                radius: width / 2
                                color: NetworkService.tailscaleActive ? Theme.accent : Theme.subtextDim
                                border.width: 0
                                Behavior on color { ColorAnimation { duration: Theme.hoverDuration } }
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "TAILNET"
                                color: NetworkService.tailscaleActive ? Theme.fgSoft : Theme.subtextDim
                                font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                font.bold: true
                                font.family: Theme.fontFamily
                            }
                        }
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: "tailscale0 · table 52 → fwmark 0x80000"
                    color: Theme.subtextDim
                    font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                    font.family: Theme.fontFamily
                    elide: Text.ElideRight
                }
            }
        }

        // ─────────────────────────────────────────────────────────────
        // CARD 2 — INTERFACES
        // ─────────────────────────────────────────────────────────────
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: meshRoot.interfacesHeight
            radius: Math.round(Theme.radiusPanel * Theme.uiScale)
            color: Theme.cardBg
            border.width: 0
            clip: true

            ColumnLayout {
                anchors.fill: parent
                anchors.leftMargin: Math.round(16 * Theme.uiScale)
                anchors.rightMargin: Math.round(16 * Theme.uiScale)
                anchors.topMargin: Math.round(14 * Theme.uiScale)
                anchors.bottomMargin: Math.round(14 * Theme.uiScale)
                spacing: Math.round(8 * Theme.uiScale)

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(8 * Theme.uiScale)

                    Text {
                        text: "INTERFACES · NETWORKCTL"
                        color: Theme.subtextDim
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                        font.bold: true
                        font.letterSpacing: 1.0
                        font.family: Theme.fontFamily
                    }

                    Item { Layout.fillWidth: true }

                    RowLayout {
                        spacing: Math.round(5 * Theme.uiScale)

                        Rectangle {
                            Layout.alignment: Qt.AlignVCenter
                            implicitWidth: Math.round(6 * Theme.uiScale)
                            implicitHeight: Math.round(6 * Theme.uiScale)
                            radius: width / 2
                            color: meshRoot.services.iwd === "active" ? Theme.accent : Theme.subtextDim
                            border.width: 0
                            Behavior on color { ColorAnimation { duration: Theme.hoverDuration } }
                        }

                        Text {
                            text: "iwd"
                            color: Theme.subtextDim
                            font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                            font.family: Theme.fontFamily
                        }
                    }

                    RowLayout {
                        spacing: Math.round(5 * Theme.uiScale)

                        Rectangle {
                            Layout.alignment: Qt.AlignVCenter
                            implicitWidth: Math.round(6 * Theme.uiScale)
                            implicitHeight: Math.round(6 * Theme.uiScale)
                            radius: width / 2
                            color: meshRoot.services.networkd === "active" ? Theme.accent : Theme.subtextDim
                            border.width: 0
                            Behavior on color { ColorAnimation { duration: Theme.hoverDuration } }
                        }

                        Text {
                            text: "networkd"
                            color: Theme.subtextDim
                            font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                            font.family: Theme.fontFamily
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: Math.round(4 * Theme.uiScale)

                    Repeater {
                        model: meshRoot.links

                        delegate: RowLayout {
                            id: linkRow
                            required property var modelData
                            Layout.fillWidth: true
                            spacing: Math.round(8 * Theme.uiScale)

                            Rectangle {
                                Layout.alignment: Qt.AlignVCenter
                                implicitWidth: Math.round(6 * Theme.uiScale)
                                implicitHeight: Math.round(6 * Theme.uiScale)
                                radius: width / 2
                                color: linkRow.modelData.oper === "routable"
                                       ? Theme.accent
                                       : Theme.subtextDim
                                border.width: 0
                                Behavior on color { ColorAnimation { duration: Theme.hoverDuration } }
                            }

                            Text {
                                Layout.preferredWidth: Math.round(96 * Theme.uiScale)
                                text: linkRow.modelData.name || "—"
                                color: Theme.fgSoft
                                font.pixelSize: Math.round(Theme.fontBody * Theme.uiScale)
                                font.bold: true
                                font.family: Theme.fontFamily
                                elide: Text.ElideRight
                            }

                            Text {
                                Layout.preferredWidth: Math.round(64 * Theme.uiScale)
                                text: linkRow.modelData.type || "—"
                                color: Theme.subtextDim
                                font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                font.family: Theme.fontFamily
                                elide: Text.ElideRight
                            }

                            Item { Layout.fillWidth: true }

                            Text {
                                text: linkRow.modelData.oper || "—"
                                color: linkRow.modelData.oper === "routable"
                                       ? Theme.accent
                                       : Theme.subtextDim
                                font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                font.bold: true
                                font.family: Theme.fontFamily
                            }

                            Text {
                                text: linkRow.modelData.setup || "—"
                                color: Theme.subtextDim
                                font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                font.family: Theme.fontFamily
                            }
                        }
                    }

                    Text {
                        visible: meshRoot.links.length === 0
                        Layout.fillWidth: true
                        text: "No interfaces"
                        color: Theme.subtextDim
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                        font.family: Theme.fontFamily
                    }
                }
            }
        }
    }
}
