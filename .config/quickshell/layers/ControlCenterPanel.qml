import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../services"

// ─────────────────────────────────────────────────────────────────────────
// CONTROL CENTER PANEL (MainMenu Island)
// Modular quick-action & toggle hub with an inline customization mode (✓)
// letting the user choose which modules appear in the active grid.
// ─────────────────────────────────────────────────────────────────────────
PanelWindow {
    id: controlRoot

    property bool isOpen: false
    property bool editMode: false

    onIsOpenChanged: {
        if (isOpen) {
            ControlCenterService.syncStates();
        } else {
            editMode = false;
        }
    }

    Connections {
        target: ControlCenterService
        function onCloseRequested() {
            controlRoot.isOpen = false;
        }
    }

    WlrLayershell.namespace: "quickshell-control"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusiveZone: -1
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    anchors {
        top: true
    }

    margins.top: Math.max(0, Math.round(58 * Theme.uiScale) - Theme.panelSlideMargin)

    readonly property var activeCatalog: {
        var out = [];
        var all = ControlCenterService.catalog;
        for (var i = 0; i < all.length; i++) {
            if (ControlCenterService.isItemEnabled(all[i].id)) {
                out.push(all[i]);
            }
        }
        return out;
    }

    readonly property int panelWidth: Math.round(520 * Theme.uiScale)
    readonly property int gridRows: editMode
        ? Math.ceil(ControlCenterService.catalog.length / 2)
        : Math.max(1, Math.ceil(activeCatalog.length / 2))
    readonly property int rowHeight: Math.round((editMode ? 48 : 64) * Theme.uiScale)
    readonly property int rowSpacing: Math.round(10 * Theme.uiScale)
    readonly property int panelHeight: Math.round(92 * Theme.uiScale)
        + (gridRows * rowHeight)
        + (Math.max(0, gridRows - 1) * rowSpacing)

    implicitWidth: panelWidth
    implicitHeight: panelHeight + Theme.panelSlideMargin
    color: "transparent"

    visible: isOpen || mainContainer.opacity > 0

    Rectangle {
        id: mainContainer
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: controlRoot.panelHeight
        radius: Math.round(Theme.radiusPanel * Theme.uiScale)
        color: Theme.panelBg
        border.color: Theme.panelBorder
        border.width: 1

        Behavior on height {
            NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
        }

        opacity: controlRoot.isOpen ? 1.0 : 0.0
        transform: Translate {
            y: controlRoot.isOpen ? 0 : -Theme.panelSlideMargin
            Behavior on y {
                NumberAnimation {
                    duration: controlRoot.isOpen ? Theme.panelArriveDuration : Theme.panelDepartDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: controlRoot.isOpen ? Theme.panelArriveCurve : Theme.panelDepartCurve
                }
            }
        }
        Behavior on opacity {
            NumberAnimation {
                duration: controlRoot.isOpen ? Theme.panelFadeInDuration : Theme.panelFadeOutDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: controlRoot.isOpen ? Theme.panelFadeInCurve : Theme.panelFadeOutCurve
            }
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Math.round(20 * Theme.uiScale)
            spacing: Math.round(14 * Theme.uiScale)

            // ── Header Rail ──
            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(8 * Theme.uiScale)

                Text {
                    text: "󱗼"
                    color: Theme.accent
                    font.family: Theme.fontFamily
                    font.pixelSize: Math.round(Theme.fontSubtitle * Theme.uiScale)
                }

                Text {
                    text: controlRoot.editMode ? "CUSTOMIZE MODULES" : "CONTROL CENTER"
                    color: Theme.fg
                    font.family: Theme.fontFamily
                    font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                    font.weight: Font.Bold
                    font.letterSpacing: 1.4
                }

                Item { Layout.fillWidth: true }

                // Recording indicator pill when active
                Rectangle {
                    visible: ControlCenterService.isRecording && !controlRoot.editMode
                    Layout.preferredHeight: Math.round(22 * Theme.uiScale)
                    Layout.preferredWidth: recLabel.implicitWidth + Math.round(14 * Theme.uiScale)
                    radius: Math.round(11 * Theme.uiScale)
                    color: Qt.rgba(Theme.urgent.r, Theme.urgent.g, Theme.urgent.b, 0.25)
                    border.color: Theme.urgent
                    border.width: 1

                    Text {
                        id: recLabel
                        anchors.centerIn: parent
                        text: "● REC"
                        color: Theme.urgent
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(Theme.fontMicro * Theme.uiScale)
                        font.weight: Font.Bold
                    }
                }

                // Edit / Done toggle button
                Rectangle {
                    Layout.preferredHeight: Math.round(26 * Theme.uiScale)
                    Layout.preferredWidth: editBtnLabel.implicitWidth + Math.round(18 * Theme.uiScale)
                    radius: Math.round(8 * Theme.uiScale)
                    color: controlRoot.editMode
                        ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.22)
                        : (editBtnMouse.containsMouse ? Theme.surfaceHover : Qt.rgba(1, 1, 1, 0.05))
                    border.color: controlRoot.editMode ? Theme.accent : Theme.border
                    border.width: 1

                    Text {
                        id: editBtnLabel
                        anchors.centerIn: parent
                        text: controlRoot.editMode ? "󰄬 DONE" : "󰒓 EDIT"
                        color: controlRoot.editMode ? Theme.fg : Theme.subtext
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(Theme.fontMicro * Theme.uiScale)
                        font.weight: Font.Bold
                        font.letterSpacing: 0.8
                    }

                    MouseArea {
                        id: editBtnMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: controlRoot.editMode = !controlRoot.editMode
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: Theme.border
                opacity: 0.7
            }

            // ── Active Module Grid (Normal Mode) ──
            GridLayout {
                visible: !controlRoot.editMode
                Layout.fillWidth: true
                columns: 2
                columnSpacing: Math.round(10 * Theme.uiScale)
                rowSpacing: controlRoot.rowSpacing

                Repeater {
                    model: controlRoot.activeCatalog
                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool active: ControlCenterService.isActive(modelData.id)
                        readonly property bool isRecAlert: modelData.id === "screen_record" && active
                        readonly property color stateAccent: isRecAlert ? Theme.urgent : Theme.accent

                        Layout.fillWidth: true
                        Layout.preferredHeight: Math.round(64 * Theme.uiScale)
                        radius: Math.round(12 * Theme.uiScale)
                        color: active
                            ? Qt.rgba(stateAccent.r, stateAccent.g, stateAccent.b, 0.18)
                            : (tileMouse.containsMouse ? Theme.surfaceHover : Qt.rgba(1, 1, 1, 0.04))
                        border.color: active ? stateAccent : (tileMouse.containsMouse ? Theme.subtextDim : Theme.border)
                        border.width: 1

                        Behavior on color { ColorAnimation { duration: 140 } }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Math.round(14 * Theme.uiScale)
                            anchors.rightMargin: Math.round(14 * Theme.uiScale)
                            spacing: Math.round(12 * Theme.uiScale)

                            Text {
                                text: modelData.icon
                                color: active ? stateAccent : (tileMouse.containsMouse ? Theme.fg : Theme.subtext)
                                font.family: Theme.fontFamily
                                font.pixelSize: Math.round(20 * Theme.uiScale)
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: Math.round(2 * Theme.uiScale)

                                Text {
                                    Layout.fillWidth: true
                                    text: modelData.title
                                    color: active ? Theme.fgSoft : Theme.fg
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideRight
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: ControlCenterService.subtitleFor(modelData.id)
                                    color: active ? stateAccent : Theme.subtextDim
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Math.round(Theme.fontMicro * Theme.uiScale)
                                    elide: Text.ElideRight
                                }
                            }
                        }

                        MouseArea {
                            id: tileMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ControlCenterService.trigger(modelData.id)
                        }
                    }
                }
            }

            // ── Customization Checklist Grid (Edit Mode ✓) ──
            GridLayout {
                visible: controlRoot.editMode
                Layout.fillWidth: true
                columns: 2
                columnSpacing: Math.round(10 * Theme.uiScale)
                rowSpacing: controlRoot.rowSpacing

                Repeater {
                    model: ControlCenterService.catalog
                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool checked: ControlCenterService.isItemEnabled(modelData.id)

                        Layout.fillWidth: true
                        Layout.preferredHeight: Math.round(48 * Theme.uiScale)
                        radius: Math.round(10 * Theme.uiScale)
                        color: checked
                            ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.14)
                            : (checkMouse.containsMouse ? Theme.surfaceHover : Qt.rgba(1, 1, 1, 0.03))
                        border.color: checked ? Theme.accent : Theme.border
                        border.width: 1

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Math.round(12 * Theme.uiScale)
                            anchors.rightMargin: Math.round(12 * Theme.uiScale)
                            spacing: Math.round(10 * Theme.uiScale)

                            Rectangle {
                                Layout.preferredWidth: Math.round(18 * Theme.uiScale)
                                Layout.preferredHeight: Math.round(18 * Theme.uiScale)
                                radius: Math.round(5 * Theme.uiScale)
                                color: checked ? Theme.accent : "transparent"
                                border.color: checked ? Theme.accent : Theme.subtextDim
                                border.width: 1

                                Text {
                                    anchors.centerIn: parent
                                    visible: checked
                                    text: "✓"
                                    color: "#000000"
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                    font.weight: Font.Bold
                                }
                            }

                            Text {
                                text: modelData.icon
                                color: checked ? Theme.fg : Theme.subtextDim
                                font.family: Theme.fontFamily
                                font.pixelSize: Math.round(Theme.fontSubtitle * Theme.uiScale)
                            }

                            Text {
                                Layout.fillWidth: true
                                text: modelData.title
                                color: checked ? Theme.fgSoft : Theme.subtext
                                font.family: Theme.fontFamily
                                font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                            }

                            Text {
                                text: modelData.category
                                color: Theme.subtextDim
                                font.family: Theme.fontFamily
                                font.pixelSize: Math.round(Theme.fontMicro * Theme.uiScale)
                            }
                        }

                        MouseArea {
                            id: checkMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ControlCenterService.toggleItemVisibility(modelData.id)
                        }
                    }
                }
            }
        }
    }
}
