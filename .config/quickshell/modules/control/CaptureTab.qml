pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../../services"
import "./capture"

// CAPTURE tab: borderless 2x2 Bento studio (Screenshot, Record, Color, Scan).
Item {
    id: captureTabRoot

    function closeDropdownMenus() {
        recordCard.recModeMenuOpen = false;
        recordCard.recMonitorMenuOpen = false;
        recordCard.recWindowMenuOpen = false;
        recordCard.fpsMenuOpen = false;
        recordCard.formatMenuOpen = false;
        recordCard.recDelayMenuOpen = false;
        shotCard.shotModeMenuOpen = false;
        shotCard.shotMonitorMenuOpen = false;
        shotCard.shotWindowMenuOpen = false;
    }

    function positionMenu(menu, button) {
        if (!menu || !button) return;
        const gap = Math.round(Theme.spaceXS * Theme.uiScale);
        const pt = button.mapToItem(captureTabRoot, 0, button.height + gap);
        const maxX = Math.max(0, captureTabRoot.width - menu.width);
        let posX = Math.max(0, Math.min(pt.x, maxX));
        let posY = pt.y;
        if (posY + menu.height > captureTabRoot.height) {
            const above = pt.y - button.height - gap * 2 - menu.height;
            posY = above >= 0 ? above : Math.max(0, captureTabRoot.height - menu.height);
        }
        menu.x = Math.round(posX);
        menu.y = Math.round(posY);
    }

    function handleMenuRequested(key, button, wanted) {
        closeDropdownMenus();
        if (key === "shotMode") {
            shotCard.shotModeMenuOpen = wanted;
            if (wanted) positionMenu(shotModeMenu, button);
        } else if (key === "shotMonitor") {
            shotCard.shotMonitorMenuOpen = wanted;
            if (wanted) {
                positionMenu(shotMonitorMenu, button);
                ControlCenterService.refreshShotWindows();
            }
        } else if (key === "shotWindow") {
            shotCard.shotWindowMenuOpen = wanted;
            if (wanted) {
                positionMenu(shotWindowMenu, button);
                ControlCenterService.refreshShotWindows();
            }
        } else if (key === "recMode") {
            recordCard.recModeMenuOpen = wanted;
            if (wanted) {
                positionMenu(recModeMenu, button);
                if (ControlCenterService.recordMode === "monitor"
                    || ControlCenterService.recordMode === "window")
                    ControlCenterService.refreshShotWindows();
            }
        } else if (key === "recMonitor") {
            recordCard.recMonitorMenuOpen = wanted;
            if (wanted) {
                positionMenu(recMonitorMenu, button);
                ControlCenterService.refreshShotWindows();
            }
        } else if (key === "recWindow") {
            recordCard.recWindowMenuOpen = wanted;
            if (wanted) {
                positionMenu(recWindowMenu, button);
                ControlCenterService.refreshShotWindows();
            }
        } else if (key === "fps") {
            recordCard.fpsMenuOpen = wanted;
            if (wanted) positionMenu(fpsMenu, button);
        } else if (key === "format") {
            recordCard.formatMenuOpen = wanted;
            if (wanted) positionMenu(formatMenu, button);
        } else if (key === "recDelay") {
            recordCard.recDelayMenuOpen = wanted;
            if (wanted) positionMenu(recDelayMenu, button);
        }
    }

    property bool active: false
    onActiveChanged: if (!active) closeDropdownMenus();
    property var captureItems: []
    property int cardGap: 0

    readonly property int gap: captureTabRoot.cardGap > 0
        ? captureTabRoot.cardGap
        : Math.round(Theme.spaceXL * Theme.uiScale)
    readonly property int pad: Math.round(18 * Theme.uiScale)
    readonly property real unit: Theme.uiScale
    readonly property int controlHeight: Math.round(30 * Theme.uiScale)
    readonly property int labelWidth: Math.round((Theme.space3XL + Theme.spaceLG) * Theme.uiScale)
    readonly property int segmentPad: Math.round(Theme.spaceXS * 0.75 * Theme.uiScale)
    readonly property int segmentRadius: Math.max(0, Math.round(Theme.radiusSmall * Theme.uiScale))
    readonly property int headerHeight: Math.round(26 * Theme.uiScale)
    readonly property int captionPx: Math.max(12, Math.round((Theme.fontCaption + 1) * Theme.uiScale))
    readonly property int bodyPx: Math.max(12, Math.round((Theme.fontBody + 1) * Theme.uiScale))
    readonly property int subtitlePx: Math.max(12, Math.round((Theme.fontSubtitle + 1) * Theme.uiScale))

    readonly property var shotModeOptions: [
        { value: "region", label: "󰩭 Region" },
        { value: "window", label: "󰖯 Window" },
        { value: "monitor", label: "󰍹 Monitor" }
    ]
    readonly property var shotDelayOptions: [
        { value: 0, label: "󱎫 0s" },
        { value: 3, label: "󱎫 3s" },
        { value: 5, label: "󱎫 5s" },
        { value: 10, label: "󱎫 10s" }
    ]
    readonly property var shotOutputOptions: [
        { value: "copy", label: "󰆏 Copy" },
        { value: "edit", label: "󰏫 Edit" },
        { value: "save", label: "󰆓 Save" }
    ]
    readonly property var recordModeOptions: [
        { value: "region", label: "Region" },
        { value: "monitor", label: "Monitor" },
        { value: "window", label: "Window" }
    ]
    readonly property var recordAudioOptions: [
        { value: "off", label: "󰖁 Off" },
        { value: "system", label: "󰕾 System" },
        { value: "mic", label: "󰍬 Mic" }
    ]
    readonly property var recordFpsOptions: [
        { value: 24, label: "24 fps" },
        { value: 30, label: "30 fps" },
        { value: 60, label: "60 fps" }
    ]
    readonly property var recordFormatOptions: [
        { value: "mp4", label: "MP4" },
        { value: "webm", label: "WEBM" },
        { value: "gif", label: "GIF" }
    ]
    readonly property var recordDelayOptions: [
        { value: 0, label: "0s" },
        { value: 3, label: "3s" },
        { value: 5, label: "5s" }
    ]
    visible: active

    GridLayout {
        anchors.fill: parent
        columns: 2
        columnSpacing: captureTabRoot.gap
        rowSpacing: captureTabRoot.gap

        // ── Top-Left: C1 Screenshot ──
        CaptureScreenshotCard {
            id: shotCard
            z: shotCard.shotModeMenuOpen || shotCard.shotMonitorMenuOpen || shotCard.shotWindowMenuOpen ? 5 : 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            pad: captureTabRoot.pad
            unit: captureTabRoot.unit
            controlHeight: captureTabRoot.controlHeight
            labelWidth: captureTabRoot.labelWidth
            segmentPad: captureTabRoot.segmentPad
            segmentRadius: captureTabRoot.segmentRadius
            headerHeight: captureTabRoot.headerHeight
            captionPx: captureTabRoot.captionPx
            subtitlePx: captureTabRoot.subtitlePx
            shotModeOptions: captureTabRoot.shotModeOptions
            shotDelayOptions: captureTabRoot.shotDelayOptions
            shotOutputOptions: captureTabRoot.shotOutputOptions
            onMenuRequested: function(key, button, wanted) {
                captureTabRoot.handleMenuRequested(key, button, wanted);
            }
        }

        // ── Top-Right: C2-4 Record ──
        CaptureRecordCard {
            id: recordCard
            z: recordCard.anyMenuOpen ? 5 : 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            pad: captureTabRoot.pad
            unit: captureTabRoot.unit
            labelWidth: captureTabRoot.labelWidth
            segmentPad: captureTabRoot.segmentPad
            segmentRadius: captureTabRoot.segmentRadius
            headerHeight: captureTabRoot.headerHeight
            captionPx: captureTabRoot.captionPx
            subtitlePx: captureTabRoot.subtitlePx
            recordModeOptions: captureTabRoot.recordModeOptions
            recordAudioOptions: captureTabRoot.recordAudioOptions
            recordFpsOptions: captureTabRoot.recordFpsOptions
            recordFormatOptions: captureTabRoot.recordFormatOptions
            recordDelayOptions: captureTabRoot.recordDelayOptions
            onMenuRequested: function(key, button, wanted) {
                captureTabRoot.handleMenuRequested(key, button, wanted);
            }
        }

        // ── Bottom-Left: C5 Color Picker ──
        CapturePickerCard {
            Layout.fillWidth: true
            Layout.fillHeight: true
            pad: captureTabRoot.pad
            unit: captureTabRoot.unit
            headerHeight: captureTabRoot.headerHeight
            captionPx: captureTabRoot.captionPx
            subtitlePx: captureTabRoot.subtitlePx
        }

        // ── Bottom-Right: C6 QR Scan ──
        CaptureQrCard {
            Layout.fillWidth: true
            Layout.fillHeight: true
            pad: captureTabRoot.pad
            unit: captureTabRoot.unit
            headerHeight: captureTabRoot.headerHeight
            captionPx: captureTabRoot.captionPx
            bodyPx: captureTabRoot.bodyPx
            subtitlePx: captureTabRoot.subtitlePx
        }
    }

    // Outside-click catcher for all Capture dropdowns.
    MouseArea {
        anchors.fill: parent
        visible: recordCard.recModeMenuOpen || recordCard.recMonitorMenuOpen
            || recordCard.recWindowMenuOpen || recordCard.fpsMenuOpen
            || recordCard.formatMenuOpen || recordCard.recDelayMenuOpen
            || shotCard.shotModeMenuOpen || shotCard.shotMonitorMenuOpen || shotCard.shotWindowMenuOpen
        z: 10
        onClicked: captureTabRoot.closeDropdownMenus()
    }

    // Floating borderless Screenshot mode dropdown menu.
    CaptureMenuOverlay {
        id: shotModeMenu
        open: shotCard.shotModeMenuOpen
        menuWidth: shotCard.shotModeButton.width
        itemHeight: captureTabRoot.controlHeight
        options: captureTabRoot.shotModeOptions
        selectedValue: ControlCenterService.shotMode
        captionPx: captureTabRoot.captionPx
        segmentRadius: captureTabRoot.segmentRadius
        onOptionSelected: function(value) {
            ControlCenterService.shotMode = value;
            if (value === "monitor" || value === "window")
                ControlCenterService.refreshShotWindows();
            shotCard.shotModeMenuOpen = false;
        }
    }

    // Floating borderless Screenshot monitor dropdown menu.
    Rectangle {
        id: shotMonitorMenu

        readonly property int maxListHeight: Math.round(168 * Theme.uiScale)
        readonly property int monitorCount: {
            const list = ControlCenterService.recordMonitors;
            return list ? list.length : 0;
        }
        readonly property int listHeight: Math.min(maxListHeight,
            (monitorCount + 1) * captureTabRoot.controlHeight)

        visible: shotCard.shotMonitorMenuOpen && ControlCenterService.shotMode === "monitor"
        z: 20
        x: 0
        y: 0
        onHeightChanged: if (visible) captureTabRoot.positionMenu(shotMonitorMenu, shotCard.shotMonitorButton)
        onVisibleChanged: if (visible) captureTabRoot.positionMenu(shotMonitorMenu, shotCard.shotMonitorButton)
        width: shotCard.shotMonitorButton.width
        height: shotMonitorMenu.listHeight + Math.round(Theme.spaceXS * 2 * Theme.uiScale)
        radius: Math.round(Theme.radiusSmall * Theme.uiScale)
        color: Theme.panelBg
        border.width: 0

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Math.round(Theme.spaceXS * Theme.uiScale)
            spacing: 0

            CaptureMenuOption {
                id: shotMonitorDefaultOption
                selected: ControlCenterService.shotMonitor === ""
                leftAligned: true
                labelText: "Default"
                captionPx: captureTabRoot.captionPx
                segmentRadius: captureTabRoot.segmentRadius
                Layout.fillWidth: true
                Layout.preferredHeight: captureTabRoot.controlHeight
                onClicked: {
                    ControlCenterService.setShotMonitor("");
                    shotCard.shotMonitorMenuOpen = false;
                }
            }

            ListView {
                id: shotMonitorList
                Layout.fillWidth: true
                Layout.preferredHeight: Math.max(0, shotMonitorMenu.listHeight - captureTabRoot.controlHeight)
                visible: shotMonitorMenu.listHeight > captureTabRoot.controlHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                spacing: 0
                model: ControlCenterService.recordMonitors

                delegate: CaptureMenuOption {
                    required property var modelData
                    readonly property bool selectedItem: ControlCenterService.shotMonitor === modelData.name
                    width: ListView.view ? ListView.view.width : 0
                    height: captureTabRoot.controlHeight
                    leftAligned: true
                    labelText: modelData.label || modelData.name
                    selected: selectedItem
                    captionPx: captureTabRoot.captionPx
                    segmentRadius: captureTabRoot.segmentRadius
                    onClicked: {
                        ControlCenterService.setShotMonitor(modelData.name);
                        shotCard.shotMonitorMenuOpen = false;
                    }
                }
            }
        }
    }

    // Floating borderless Screenshot window target dropdown menu.
    Rectangle {
        id: shotWindowMenu

        readonly property int maxListHeight: Math.round(196 * Theme.uiScale)
        readonly property int windowCount: {
            const list = ControlCenterService.shotWindows;
            return list ? list.length : 0;
        }
        readonly property int listHeight: Math.min(maxListHeight, windowCount * captureTabRoot.controlHeight)

        visible: shotCard.shotWindowMenuOpen && ControlCenterService.shotMode === "window"
        z: 20
        x: 0
        y: 0
        onHeightChanged: if (visible) captureTabRoot.positionMenu(shotWindowMenu, shotCard.shotWindowButton)
        onVisibleChanged: if (visible) captureTabRoot.positionMenu(shotWindowMenu, shotCard.shotWindowButton)
        width: shotCard.shotWindowButton.width
        height: captureTabRoot.controlHeight + listHeight
            + Math.round(Theme.spaceXS * 2 * Theme.uiScale)
        radius: Math.round(Theme.radiusSmall * Theme.uiScale)
        color: Theme.panelBg
        border.width: 0

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Math.round(Theme.spaceXS * Theme.uiScale)
            spacing: 0

            CaptureMenuOption {
                id: shotWindowActiveOption
                selected: ControlCenterService.shotWindowAddress === ""
                leftAligned: true
                labelText: "Active window"
                captionPx: captureTabRoot.captionPx
                segmentRadius: captureTabRoot.segmentRadius
                Layout.fillWidth: true
                Layout.preferredHeight: captureTabRoot.controlHeight
                onClicked: {
                    ControlCenterService.shotWindowAddress = "";
                    shotCard.shotWindowMenuOpen = false;
                }
            }

            ListView {
                id: shotWindowList
                Layout.fillWidth: true
                Layout.preferredHeight: shotWindowMenu.listHeight
                visible: shotWindowMenu.listHeight > 0
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                spacing: 0
                model: ControlCenterService.shotWindows

                delegate: CaptureMenuOption {
                    required property var modelData
                    readonly property bool selectedItem: ControlCenterService.shotWindowAddress === modelData.address
                    width: ListView.view ? ListView.view.width : 0
                    height: captureTabRoot.controlHeight
                    leftAligned: true
                    labelText: modelData.label
                    selected: selectedItem
                    captionPx: captureTabRoot.captionPx
                    segmentRadius: captureTabRoot.segmentRadius
                    onClicked: {
                        ControlCenterService.shotWindowAddress = modelData.address;
                        shotCard.shotWindowMenuOpen = false;
                    }
                }
            }
        }
    }

    // Floating borderless Record mode dropdown menu.
    CaptureMenuOverlay {
        id: recModeMenu
        open: recordCard.recModeMenuOpen
        menuWidth: recordCard.recModeButton.width
        itemHeight: recordCard.rowHeight
        options: captureTabRoot.recordModeOptions
        selectedValue: ControlCenterService.recordMode
        captionPx: captureTabRoot.captionPx
        segmentRadius: captureTabRoot.segmentRadius
        onOptionSelected: function(value) {
            ControlCenterService.recordMode = value;
            if (value === "monitor" || value === "window")
                ControlCenterService.refreshShotWindows();
            recordCard.recModeMenuOpen = false;
        }
    }

    // Floating borderless Record monitor dropdown menu.
    Rectangle {
        id: recMonitorMenu

        readonly property int maxListHeight: Math.round(168 * Theme.uiScale)
        readonly property int monitorCount: {
            const list = ControlCenterService.recordMonitors;
            return list ? list.length : 0;
        }
        readonly property int listHeight: Math.min(maxListHeight,
            (monitorCount + 1) * recordCard.rowHeight)

        visible: recordCard.recMonitorMenuOpen && ControlCenterService.recordMode === "monitor"
        z: 20
        x: 0
        y: 0
        onHeightChanged: if (visible) captureTabRoot.positionMenu(recMonitorMenu, recordCard.recMonitorButton)
        onVisibleChanged: if (visible) captureTabRoot.positionMenu(recMonitorMenu, recordCard.recMonitorButton)
        width: recordCard.recMonitorButton.width
        height: recMonitorMenu.listHeight + Math.round(Theme.spaceXS * 2 * Theme.uiScale)
        radius: Math.round(Theme.radiusSmall * Theme.uiScale)
        color: Theme.panelBg
        border.width: 0

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Math.round(Theme.spaceXS * Theme.uiScale)
            spacing: 0

            CaptureMenuOption {
                id: recMonitorDefaultOption
                selected: ControlCenterService.recordMonitor === ""
                leftAligned: true
                labelText: "Default"
                captionPx: captureTabRoot.captionPx
                segmentRadius: captureTabRoot.segmentRadius
                Layout.fillWidth: true
                Layout.preferredHeight: recordCard.rowHeight
                onClicked: {
                    ControlCenterService.recordMonitor = "";
                    recordCard.recMonitorMenuOpen = false;
                }
            }

            ListView {
                id: recMonitorList
                Layout.fillWidth: true
                Layout.preferredHeight: Math.max(0, recMonitorMenu.listHeight - recordCard.rowHeight)
                visible: recMonitorMenu.listHeight > recordCard.rowHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                spacing: 0
                model: ControlCenterService.recordMonitors

                delegate: CaptureMenuOption {
                    required property var modelData
                    readonly property bool selectedItem: ControlCenterService.recordMonitor === modelData.name
                    width: ListView.view ? ListView.view.width : 0
                    height: recordCard.rowHeight
                    leftAligned: true
                    labelText: modelData.label || modelData.name
                    selected: selectedItem
                    captionPx: captureTabRoot.captionPx
                    segmentRadius: captureTabRoot.segmentRadius
                    onClicked: {
                        ControlCenterService.recordMonitor = modelData.name;
                        recordCard.recMonitorMenuOpen = false;
                    }
                }
            }
        }
    }

    // Floating borderless Record window target dropdown menu.
    Rectangle {
        id: recWindowMenu

        readonly property int maxListHeight: Math.round(168 * Theme.uiScale)
        readonly property int windowCount: {
            const list = ControlCenterService.shotWindows;
            return list ? list.length : 0;
        }
        readonly property int listHeight: Math.min(maxListHeight,
            (windowCount + 1) * recordCard.rowHeight)

        visible: recordCard.recWindowMenuOpen && ControlCenterService.recordMode === "window"
        z: 20
        x: 0
        y: 0
        onHeightChanged: if (visible) captureTabRoot.positionMenu(recWindowMenu, recordCard.recWindowButton)
        onVisibleChanged: if (visible) captureTabRoot.positionMenu(recWindowMenu, recordCard.recWindowButton)
        width: recordCard.recWindowButton.width
        height: recWindowMenu.listHeight + Math.round(Theme.spaceXS * 2 * Theme.uiScale)
        radius: Math.round(Theme.radiusSmall * Theme.uiScale)
        color: Theme.panelBg
        border.width: 0

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Math.round(Theme.spaceXS * Theme.uiScale)
            spacing: 0

            CaptureMenuOption {
                id: recWindowActiveOption
                selected: ControlCenterService.recordWindowAddress === ""
                leftAligned: true
                labelText: "Active window"
                captionPx: captureTabRoot.captionPx
                segmentRadius: captureTabRoot.segmentRadius
                Layout.fillWidth: true
                Layout.preferredHeight: recordCard.rowHeight
                onClicked: {
                    ControlCenterService.recordWindowAddress = "";
                    recordCard.recWindowMenuOpen = false;
                }
            }

            ListView {
                id: recWindowList
                Layout.fillWidth: true
                Layout.preferredHeight: Math.max(0, recWindowMenu.listHeight - recordCard.rowHeight)
                visible: recWindowMenu.listHeight > recordCard.rowHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                spacing: 0
                model: ControlCenterService.shotWindows

                delegate: CaptureMenuOption {
                    required property var modelData
                    readonly property bool selectedItem: ControlCenterService.recordWindowAddress === modelData.address
                    width: ListView.view ? ListView.view.width : 0
                    height: recordCard.rowHeight
                    leftAligned: true
                    labelText: modelData.label
                    selected: selectedItem
                    captionPx: captureTabRoot.captionPx
                    segmentRadius: captureTabRoot.segmentRadius
                    onClicked: {
                        ControlCenterService.recordWindowAddress = modelData.address;
                        recordCard.recWindowMenuOpen = false;
                    }
                }
            }
        }
    }

    // Floating borderless FPS dropdown menu.
    CaptureMenuOverlay {
        id: fpsMenu
        open: recordCard.fpsMenuOpen
        menuWidth: recordCard.fpsButton.width
        itemHeight: recordCard.rowHeight
        options: captureTabRoot.recordFpsOptions
        selectedValue: Number(ControlCenterService.recordFps)
        captionPx: captureTabRoot.captionPx
        segmentRadius: captureTabRoot.segmentRadius
        onOptionSelected: function(value) {
            ControlCenterService.recordFps = value;
            recordCard.fpsMenuOpen = false;
        }
    }

    // Floating borderless format dropdown menu.
    CaptureMenuOverlay {
        id: formatMenu
        open: recordCard.formatMenuOpen
        menuWidth: recordCard.formatButton.width
        itemHeight: recordCard.rowHeight
        options: captureTabRoot.recordFormatOptions
        selectedValue: ControlCenterService.recordFormat
        captionPx: captureTabRoot.captionPx
        segmentRadius: captureTabRoot.segmentRadius
        onOptionSelected: function(value) {
            ControlCenterService.recordFormat = value;
            recordCard.formatMenuOpen = false;
        }
    }

    // Floating borderless Record delay dropdown menu.
    CaptureMenuOverlay {
        id: recDelayMenu
        open: recordCard.recDelayMenuOpen
        menuWidth: recordCard.delayButton.width
        itemHeight: recordCard.rowHeight
        options: captureTabRoot.recordDelayOptions
        selectedValue: Number(ControlCenterService.recordDelay)
        captionPx: captureTabRoot.captionPx
        segmentRadius: captureTabRoot.segmentRadius
        onOptionSelected: function(value) {
            ControlCenterService.recordDelay = value;
            recordCard.recDelayMenuOpen = false;
        }
    }
}
