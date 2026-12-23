import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../services"

// ─────────────────────────────────────────────────────────────────────────
// CONTROL CENTER PANEL (MainMenu Island)
// Standalone borderless Bento hub: header, FOCUS mode strip, CAPTURE/SYSTEM
// action deck, bottom status line, and inline customization mode.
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

    margins.top: Math.round(58 * Theme.uiScale)

    readonly property var modeOrder: ["night_light", "dnd", "caffeine", "power_profile"]
    readonly property var captureOrder: ["screenshot_region", "screenshot_full", "screen_record", "color_picker"]
    readonly property var systemOrder: ["wallpaper", "updates", "clipboard", "hypr_reload"]

    function itemsFromIds(ids) {
        var enabled = ControlCenterService.enabledIds;
        var all = ControlCenterService.catalog;
        var out = [];
        for (var i = 0; i < ids.length; i++) {
            if (enabled.indexOf(ids[i]) === -1) continue;
            for (var j = 0; j < all.length; j++) {
                if (all[j].id === ids[i]) {
                    out.push(all[j]);
                    break;
                }
            }
        }
        return out;
    }

    readonly property var modeItems: itemsFromIds(modeOrder)
    readonly property var captureItems: itemsFromIds(captureOrder)
    readonly property var systemItems: itemsFromIds(systemOrder)

    readonly property var bentoGroups: {
        var groups = [];
        if (captureItems.length > 0) groups.push({ title: "CAPTURE", items: captureItems });
        if (systemItems.length > 0) groups.push({ title: "SYSTEM", items: systemItems });
        return groups;
    }

    readonly property var editGroups: {
        var all = ControlCenterService.catalog;
        var cats = ["FOCUS", "CAPTURE", "SYSTEM"];
        var groups = [];
        for (var c = 0; c < cats.length; c++) {
            var items = [];
            for (var i = 0; i < all.length; i++) {
                if (all[i].category === cats[c]) items.push(all[i]);
            }
            if (items.length > 0) groups.push({ title: cats[c], items: items });
        }
        return groups;
    }

    readonly property string activeModesSummary: {
        var parts = [];
        if (ControlCenterService.isNightLight) parts.push("NIGHT LIGHT");
        if (ControlCenterService.isDnd) parts.push("DND");
        if (ControlCenterService.isCaffeine) parts.push("CAFFEINE");
        if (ControlCenterService.isRecording) parts.push("REC");
        return parts.length > 0 ? parts.join(", ") : "STANDBY";
    }

    readonly property string powerProfileLabel: (ControlCenterService.powerProfile || "balanced").toUpperCase()

    readonly property int contentPadding: Math.round(18 * Theme.uiScale)
    readonly property int cardPadding: Math.round(Theme.spaceMD * Theme.uiScale)

    implicitWidth: Math.round(620 * Theme.uiScale)
    implicitHeight: mainContainer.height + Theme.panelSlideMargin
    color: "transparent"

    visible: isOpen || mainContainer.opacity > 0

    Rectangle {
        id: mainContainer
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: contentColumn.implicitHeight + controlRoot.contentPadding * 2
        radius: Math.round(Theme.radiusPanel * Theme.uiScale)
        color: Theme.panelBgSoft
        border.width: 0

        Behavior on height {
            NumberAnimation {
                duration: controlRoot.isOpen ? Theme.panelArriveDuration : Theme.panelDepartDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: controlRoot.isOpen ? Theme.panelArriveCurve : Theme.panelDepartCurve
            }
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
            id: contentColumn
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: controlRoot.contentPadding
            spacing: Math.round(Theme.spaceMD * Theme.uiScale)

            // ── Header Rail ──
            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                Text {
                    text: "CONTROL CENTER"
                    color: Theme.fgSoft
                    font.family: Theme.fontFamily
                    font.pixelSize: Math.round(Theme.fontBody * Theme.uiScale)
                    font.weight: Font.Bold
                    font.letterSpacing: 1.6
                    Layout.alignment: Qt.AlignVCenter
                }

                Item { Layout.fillWidth: true }

                // Compact recording indicator pill
                Rectangle {
                    visible: ControlCenterService.isRecording
                    Layout.preferredHeight: Math.round(22 * Theme.uiScale)
                    Layout.preferredWidth: recLabel.implicitWidth + Math.round(Theme.spaceMD * Theme.uiScale)
                    Layout.alignment: Qt.AlignVCenter
                    radius: Math.round(Theme.radiusPill * Theme.uiScale)
                    color: Qt.rgba(Theme.urgent.r, Theme.urgent.g, Theme.urgent.b, 0.20)
                    border.width: 0

                    Text {
                        id: recLabel
                        anchors.centerIn: parent
                        text: "● REC"
                        color: Theme.urgent
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                        font.weight: Font.Bold
                    }
                }

                // Quiet Edit / Done text button
                Rectangle {
                    Layout.preferredHeight: Math.round(28 * Theme.uiScale)
                    Layout.preferredWidth: editBtnLabel.implicitWidth + Math.round(Theme.spaceSM * 2 * Theme.uiScale)
                    Layout.alignment: Qt.AlignVCenter
                    color: "transparent"
                    radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                    border.width: 0

                    Text {
                        id: editBtnLabel
                        anchors.centerIn: parent
                        text: controlRoot.editMode ? "DONE" : "EDIT"
                        color: editBtnMouse.containsMouse
                            ? Theme.accent
                            : (controlRoot.editMode ? Theme.fgSoft : Theme.subtext)
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                        font.weight: Font.Bold
                        font.letterSpacing: 0.9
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

            // ── Layer 1: FOCUS Mode Strip ──
            Rectangle {
                visible: !controlRoot.editMode && controlRoot.modeItems.length > 0
                Layout.fillWidth: true
                Layout.preferredHeight: modeStripInner.implicitHeight + controlRoot.cardPadding * 2
                radius: Math.round(Theme.radiusWindow * Theme.uiScale)
                color: Qt.rgba(1, 1, 1, 0.045)
                border.width: 0

                ColumnLayout {
                    id: modeStripInner
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: controlRoot.cardPadding
                    spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                    Text {
                        Layout.fillWidth: true
                        text: "FOCUS"
                        color: Theme.subtextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                        font.weight: Font.DemiBold
                        font.letterSpacing: 1.2
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                        Repeater {
                            model: controlRoot.modeItems
                            delegate: Rectangle {
                                id: modeTile
                                required property var modelData
                                readonly property bool active: ControlCenterService.isActive(modeTile.modelData.id)

                                Layout.fillWidth: true
                                Layout.preferredHeight: Math.round(76 * Theme.uiScale)
                                radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                                color: modeTile.active
                                    ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, modeMouse.containsMouse ? 0.22 : 0.16)
                                    : (modeMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(1, 1, 1, 0.045))
                                border.width: 0

                                Behavior on color { ColorAnimation { duration: 120 } }

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: Math.round(Theme.spaceSM * Theme.uiScale)
                                    spacing: Math.round(Theme.spaceXS * Theme.uiScale)

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: Math.round(Theme.spaceXS * Theme.uiScale)

                                        Text {
                                            text: modeTile.modelData.icon
                                            color: modeTile.active ? Theme.accent : (modeMouse.containsMouse ? Theme.fgSoft : Theme.subtext)
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Math.round(Theme.fontSubtitle * Theme.uiScale)
                                            Layout.alignment: Qt.AlignVCenter
                                        }

                                        Item { Layout.fillWidth: true }

                                        Rectangle {
                                            visible: modeTile.active
                                            Layout.preferredWidth: Math.round(7 * Theme.uiScale)
                                            Layout.preferredHeight: Math.round(7 * Theme.uiScale)
                                            Layout.alignment: Qt.AlignVCenter
                                            radius: width / 2
                                            color: Theme.accent
                                            border.width: 0
                                        }
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: modeTile.modelData.title
                                        color: modeTile.active ? Theme.fgSoft : Theme.subtext
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                        font.weight: Font.DemiBold
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: ControlCenterService.subtitleFor(modeTile.modelData.id)
                                        color: modeTile.active ? Theme.subtext : Theme.subtextDim
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                        elide: Text.ElideRight
                                    }
                                }

                                MouseArea {
                                    id: modeMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: ControlCenterService.trigger(modeTile.modelData.id)
                                }
                            }
                        }
                    }
                }
            }

            // ── Layer 2: CAPTURE / SYSTEM 2-Column Bento Deck ──
            RowLayout {
                visible: !controlRoot.editMode && controlRoot.bentoGroups.length > 0
                Layout.fillWidth: true
                spacing: Math.round(Theme.spaceMD * Theme.uiScale)

                Repeater {
                    model: controlRoot.bentoGroups
                    delegate: Rectangle {
                        id: groupCard
                        required property var modelData

                        Layout.fillWidth: true
                        Layout.preferredHeight: groupInner.implicitHeight + controlRoot.cardPadding * 2
                        radius: Math.round(Theme.radiusWindow * Theme.uiScale)
                        color: Qt.rgba(1, 1, 1, 0.045)
                        border.width: 0

                        ColumnLayout {
                            id: groupInner
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: controlRoot.cardPadding
                            spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                            Text {
                                Layout.fillWidth: true
                                text: groupCard.modelData.title
                                color: Theme.subtextDim
                                font.family: Theme.fontFamily
                                font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                font.weight: Font.DemiBold
                                font.letterSpacing: 1.2
                            }

                            Repeater {
                                model: groupCard.modelData.items
                                delegate: Rectangle {
                                    id: actionRow
                                    required property var modelData
                                    readonly property bool recAlert: actionRow.modelData.id === "screen_record" && ControlCenterService.isRecording

                                    Layout.fillWidth: true
                                    Layout.preferredHeight: Math.round(48 * Theme.uiScale)
                                    radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                                    color: actionRow.recAlert
                                        ? Qt.rgba(Theme.urgent.r, Theme.urgent.g, Theme.urgent.b, 0.16)
                                        : (actionMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.055) : "transparent")
                                    border.width: 0

                                    Behavior on color { ColorAnimation { duration: 120 } }

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                                        anchors.rightMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                                        spacing: Math.round(Theme.spaceMD * Theme.uiScale)

                                        Text {
                                            text: actionRow.modelData.icon
                                            color: actionRow.recAlert
                                                ? Theme.urgent
                                                : (actionMouse.containsMouse ? Theme.accent : Theme.subtext)
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Math.round(Theme.fontSubtitle * Theme.uiScale)
                                            Layout.alignment: Qt.AlignVCenter
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            Layout.alignment: Qt.AlignVCenter
                                            spacing: Math.round(2 * Theme.uiScale)

                                            Text {
                                                Layout.fillWidth: true
                                                text: actionRow.modelData.title
                                                color: actionRow.recAlert
                                                    ? Theme.urgent
                                                    : (actionMouse.containsMouse ? Theme.accent : Theme.fgSoft)
                                                font.family: Theme.fontFamily
                                                font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                                font.weight: Font.DemiBold
                                                elide: Text.ElideRight
                                            }

                                            Text {
                                                Layout.fillWidth: true
                                                text: ControlCenterService.subtitleFor(actionRow.modelData.id)
                                                color: actionRow.recAlert ? Theme.urgent : Theme.subtextDim
                                                font.family: Theme.fontFamily
                                                font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                                elide: Text.ElideRight
                                            }
                                        }
                                    }

                                    MouseArea {
                                        id: actionMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: ControlCenterService.trigger(actionRow.modelData.id)
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // ── Layer 3: Bottom Status Line ──
            Rectangle {
                visible: !controlRoot.editMode
                Layout.fillWidth: true
                Layout.preferredHeight: Math.round(34 * Theme.uiScale)
                radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                color: Qt.rgba(1, 1, 1, 0.045)
                border.width: 0

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                    anchors.rightMargin: Math.round(Theme.spaceMD * Theme.uiScale)
                    spacing: Math.round(Theme.spaceMD * Theme.uiScale)

                    Text {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        text: controlRoot.activeModesSummary
                        color: controlRoot.activeModesSummary === "STANDBY" ? Theme.subtextDim : Theme.fgSoft
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }

                    Text {
                        Layout.alignment: Qt.AlignVCenter
                        text: controlRoot.powerProfileLabel
                        color: Theme.subtext
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                    }

                    Text {
                        visible: ControlCenterService.updateCount > 0
                        Layout.alignment: Qt.AlignVCenter
                        text: ControlCenterService.updateCount + " UPDATES"
                        color: Theme.subtext
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                    }
                }
            }

            // ── Edit Mode: Borderless Bento Checklist ──
            ColumnLayout {
                visible: controlRoot.editMode
                Layout.fillWidth: true
                spacing: Math.round(Theme.spaceMD * Theme.uiScale)

                Repeater {
                    model: controlRoot.editGroups
                    delegate: Rectangle {
                        id: editCard
                        required property var modelData

                        Layout.fillWidth: true
                        Layout.preferredHeight: editCardInner.implicitHeight + controlRoot.cardPadding * 2
                        radius: Math.round(Theme.radiusWindow * Theme.uiScale)
                        color: Qt.rgba(1, 1, 1, 0.045)
                        border.width: 0

                        ColumnLayout {
                            id: editCardInner
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: controlRoot.cardPadding
                            spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                            Text {
                                Layout.fillWidth: true
                                text: editCard.modelData.title
                                color: Theme.subtextDim
                                font.family: Theme.fontFamily
                                font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                font.weight: Font.DemiBold
                                font.letterSpacing: 1.2
                            }

                            GridLayout {
                                Layout.fillWidth: true
                                columns: 2
                                columnSpacing: Math.round(Theme.spaceSM * Theme.uiScale)
                                rowSpacing: Math.round(Theme.spaceSM * Theme.uiScale)

                                Repeater {
                                    model: editCard.modelData.items
                                    delegate: Rectangle {
                                        id: editRow
                                        required property var modelData
                                        readonly property bool checked: ControlCenterService.isItemEnabled(editRow.modelData.id)

                                        Layout.fillWidth: true
                                        Layout.preferredHeight: Math.round(40 * Theme.uiScale)
                                        radius: Math.round(Theme.radiusSmall * Theme.uiScale)
                                        color: editRow.checked
                                            ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.12)
                                            : (editMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.055) : "transparent")
                                        border.width: 0

                                        Behavior on color { ColorAnimation { duration: 120 } }

                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.leftMargin: Math.round(Theme.spaceSM * Theme.uiScale)
                                            anchors.rightMargin: Math.round(Theme.spaceSM * Theme.uiScale)
                                            spacing: Math.round(Theme.spaceSM * Theme.uiScale)

                                            Rectangle {
                                                Layout.preferredWidth: Math.round(16 * Theme.uiScale)
                                                Layout.preferredHeight: Math.round(6 * Theme.uiScale)
                                                Layout.alignment: Qt.AlignVCenter
                                                radius: height / 2
                                                color: editRow.checked ? Theme.accent : Qt.rgba(1, 1, 1, 0.14)
                                                border.width: 0
                                            }

                                            Text {
                                                text: editRow.modelData.icon
                                                color: editRow.checked ? Theme.fgSoft : Theme.subtextDim
                                                font.family: Theme.fontFamily
                                                font.pixelSize: Math.round(Theme.fontBody * Theme.uiScale)
                                                Layout.alignment: Qt.AlignVCenter
                                            }

                                            Text {
                                                Layout.fillWidth: true
                                                Layout.alignment: Qt.AlignVCenter
                                                text: editRow.modelData.title
                                                color: editRow.checked ? Theme.fgSoft : Theme.subtext
                                                font.family: Theme.fontFamily
                                                font.pixelSize: Math.round(Theme.fontCaption * Theme.uiScale)
                                                font.weight: Font.DemiBold
                                                elide: Text.ElideRight
                                            }
                                        }

                                        MouseArea {
                                            id: editMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: ControlCenterService.toggleItemVisibility(editRow.modelData.id)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
