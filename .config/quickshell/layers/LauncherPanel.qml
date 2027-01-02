import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: root
    property bool isOpen: false
    signal panelRequested(string target)
    readonly property var panelActionIds: [
        "power", "control", "calendar", "audio",
        "network", "telemetry", "notifications", "lock"
    ]
    property int currentIndex: 0
    property bool hoverArmed: false
    property real lastPointerX: -1
    property real lastPointerY: -1
    // screen is bound by shell.qml to the Hyprland-focused monitor (focusedScreen)

    Timer {
        id: hoverArmTimer
        interval: 320
        repeat: false
        onTriggered: {
            if (root.isOpen) root.hoverArmed = true;
        }
    }

    readonly property real s: Theme.uiScale
    readonly property var rawResults: LauncherService.results || []
    readonly property bool appsIdleView: LauncherService.mode === "apps"
        && String(searchInput.text || "").trim().length === 0
    readonly property bool appsNoMatch: LauncherService.mode === "apps"
        && !root.appsIdleView
        && root.rawResults.length === 0
        && !LauncherService.loading
        && LauncherService.errorText.length === 0
    readonly property bool appsEmptyView: root.appsIdleView || root.appsNoMatch
    readonly property var resultItems: root.appsIdleView ? [] : root.rawResults
    readonly property bool hasResults: root.resultItems.length > 0
    readonly property bool awaitingCalc: LauncherService.mode === "calc"
        && String(LauncherService.query || "").trim().length === 0
    readonly property string statusText: {
        if (LauncherService.errorText.length > 0) return LauncherService.errorText;
        if (root.awaitingCalc) return "Type an expression to calculate";
        if (root.appsEmptyView) return "";
        if (!root.hasResults && !LauncherService.loading) return "No results";
        return "";
    }
    readonly property bool statusVisible: root.statusText.length > 0
    readonly property bool drawerVisible: root.hasResults || root.statusVisible || root.appsEmptyView
    readonly property bool footerVisible: root.drawerVisible || LauncherService.mode === "actions"

    function resolveIconSource(raw) {
        if (!LauncherService.showIcons)
            return ""
        var icon = (raw || "").toString()
        if (icon.length === 0)
            return ""
        if (icon.startsWith("/") || icon.startsWith("file://") || icon.startsWith("image://"))
            return icon
        var resolved = Quickshell.iconPath(icon, true)
        return resolved ? resolved : ""
    }

    function resolveResultIcon(item) {
        if (!item || !LauncherService.showIcons)
            return ""
        if (item.isImage) {
            var version = LauncherService.clipThumbVersion
            var thumbs = LauncherService.clipThumbs || ({})
            var key = (item.identifier !== undefined && item.identifier !== null)
                ? String(item.identifier) : ""
            return (version >= 0 && key.length > 0 && thumbs[key]) ? thumbs[key] : ""
        }
        return root.resolveIconSource(item.icon)
    }
    readonly property var modes: [
        { id: "apps", label: "APPS" },
        { id: "actions", label: "CMD" },
        { id: "calc", label: "CALC" },
        { id: "run", label: "RUN" },
        { id: "clip", label: "CLIP" }
    ]

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "launcher"
    WlrLayershell.exclusiveZone: -1
    WlrLayershell.keyboardFocus: root.isOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    color: "transparent"
    visible: root.isOpen || closeAnim.running || card.opacity > 0 || bgDim.opacity > 0

    onIsOpenChanged: {
        if (root.isOpen) {
            root.hoverArmed = false;
            root.lastPointerX = -1;
            root.lastPointerY = -1;
            hoverArmTimer.restart();
            root.currentIndex = 0;
            Qt.callLater(function() {
                if (root.isOpen) {
                    resultsList.positionViewAtBeginning();
                    searchInput.forceActiveFocus();
                }
            });
        } else {
            hoverArmTimer.stop();
            root.hoverArmed = false;
            root.lastPointerX = -1;
            root.lastPointerY = -1;
        }
    }

    function placeholderFor(m) {
        if (m === "actions") return "Filter commands...";
        if (m === "calc") return "Type an expression to calculate";
        if (m === "run") return "Type a command to run";
        if (m === "clip") return "Search clipboard history...";
        return "Type \">\" for commands";
    }

    function prefixFor(m) {
        if (m === "actions") return ">";
        if (m === "calc") return ">calc ";
        if (m === "run") return ">run ";
        if (m === "clip") return ">clip ";
        return "";
    }

    function parseInput(raw) {
        var text = (raw === undefined || raw === null) ? "" : String(raw);
        if (text.charAt(0) !== ">") return { mode: "apps", query: text };
        if (text.indexOf(">calc ") === 0) return { mode: "calc", query: text.substring(6) };
        if (text.indexOf(">run ") === 0) return { mode: "run", query: text.substring(5) };
        if (text.indexOf(">clip ") === 0) return { mode: "clip", query: text.substring(6) };
        return { mode: "actions", query: text.substring(1).replace(/^\s+/, "") };
    }

    function applyInput(raw) {
        var parsed = root.parseInput(raw);
        if (LauncherService.mode !== parsed.mode) LauncherService.setMode(parsed.mode);
        LauncherService.setQuery(parsed.query);
        root.currentIndex = 0;
        return parsed;
    }

    function selectMode(mode) {
        if (!root.isValidMode(mode)) return;
        var nextText = root.prefixFor(mode);
        if (searchInput.text !== nextText) searchInput.text = nextText;
        root.applyInput(nextText);
        searchInput.cursorPosition = searchInput.text.length;
        if (root.isOpen) searchInput.forceActiveFocus();
    }

    function badgeFor(item) {
        if (!item) return "";
        if (item.provider === "action") return item.badge || "CMD";
        var p = item.provider || "";
        if (p === "desktopapplications") return "APP";
        if (p === "calc") return "CALC";
        if (p === "runner") return "RUN";
        if (p === "clip") return "CLIP";
        return String(p).toUpperCase();
    }

    function open(initialMode) {
        var mode = root.isValidMode(initialMode) ? initialMode : "apps";
        LauncherService.reset();
        var prefix = root.prefixFor(mode);
        searchInput.text = prefix;
        root.applyInput(prefix);
        root.currentIndex = 0;
        root.isOpen = true;
        resultsList.positionViewAtBeginning();
        Qt.callLater(function() {
            if (root.isOpen) {
                resultsList.positionViewAtBeginning();
                searchInput.forceActiveFocus();
            }
        });
    }

    function prefillCommand(cmd) {
        var nextText = String(cmd || "") + " ";
        if (searchInput.text !== nextText) searchInput.text = nextText;
        root.applyInput(nextText);
        searchInput.cursorPosition = searchInput.text.length;
        if (root.isOpen) searchInput.forceActiveFocus();
    }

    function toggle(initialMode) {
        if (root.isOpen) {
            root.isOpen = false;
        } else {
            root.open(initialMode);
        }
    }

    function isValidMode(m) {
        return m === "apps" || m === "actions" || m === "calc" || m === "run" || m === "clip";
    }

    function moveSelection(delta) {
        var count = root.resultItems.length;
        if (count === 0) return;
        var next = root.currentIndex + delta;
        if (next < 0) next = 0;
        if (next >= count) next = count - 1;
        root.currentIndex = next;
        resultsList.positionViewAtIndex(next, ListView.Contain);
    }

    function activateItem(item) {
        if (!item) return;
        if (item.provider === "action") {
            if (root.panelActionIds.indexOf(item.identifier) !== -1) {
                root.isOpen = false;
                root.panelRequested(item.identifier);
                return;
            }
            if (item.identifier === "icons") {
                LauncherService.toggleIcons();
                if (root.isOpen) searchInput.forceActiveFocus();
                return;
            }
            if (item.identifier === "wallpaper") {
                root.isOpen = false;
                Quickshell.execDetached(["skwd-wall-v2"]);
                return;
            }
            var nextText = String(item.autocomplete || "");
            if (searchInput.text !== nextText) searchInput.text = nextText;
            root.applyInput(nextText);
            searchInput.cursorPosition = searchInput.text.length;
            if (root.isOpen) searchInput.forceActiveFocus();
            root.currentIndex = 0;
            return;
        }
        root.isOpen = false;
        LauncherService.activate(item);
    }

    function activateCurrent() {
        var items = root.resultItems;
        var item = items[root.currentIndex];
        root.activateItem(item);
    }

    Shortcut {
        sequence: "Escape"
        enabled: root.isOpen
        onActivated: root.isOpen = false
    }
    Shortcut {
        sequence: "Up"
        enabled: root.isOpen
        onActivated: root.moveSelection(-1)
    }
    Shortcut {
        sequence: "Down"
        enabled: root.isOpen
        onActivated: root.moveSelection(1)
    }
    Shortcut {
        sequence: "Return"
        enabled: root.isOpen
        onActivated: root.activateCurrent()
    }
    Shortcut {
        sequence: "Enter"
        enabled: root.isOpen
        onActivated: root.activateCurrent()
    }
    Shortcut {
        sequence: "Tab"
        enabled: root.isOpen
        onActivated: {
            if (LauncherService.mode === "actions") root.activateCurrent();
            else root.moveSelection(1);
        }
    }

    Connections {
        target: LauncherService
        function onResultsChanged() {
            root.hoverArmed = false;
            root.lastPointerX = -1;
            root.lastPointerY = -1;
            if (root.isOpen) hoverArmTimer.restart();
            root.currentIndex = 0;
            resultsList.positionViewAtBeginning();
        }
    }

    Rectangle {
        id: bgDim
        anchors.fill: parent
        color: "transparent"
        opacity: root.isOpen ? 1.0 : 0.0
        visible: root.isOpen || opacity > 0
        Behavior on opacity {
            NumberAnimation {
                duration: root.isOpen ? Theme.panelFadeInDuration : Theme.panelFadeOutDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: root.isOpen ? Theme.panelFadeInCurve : Theme.panelFadeOutCurve
            }
        }
        MouseArea {
            anchors.fill: parent
            onClicked: root.isOpen = false
        }
    }

    Rectangle {
        id: card
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round(parent.height * 0.4)
        width: Math.round(680 * root.s)
        height: contentColumn.implicitHeight + Math.round(36 * root.s)
        color: Theme.panelBgSoft
        radius: Math.round(Theme.radiusPanel * root.s)
        border.width: 0
        transformOrigin: Item.Center
        transform: Translate {
            id: cardLift
            y: Math.round(28 * root.s)
        }
        scale: 0.95
        opacity: 0.0
        visible: root.isOpen || closeAnim.running || opacity > 0

        ParallelAnimation {
            id: openAnim
            NumberAnimation {
                target: card
                property: "scale"
                to: 1.0
                duration: Theme.panelArriveDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.panelArriveCurve
            }
            NumberAnimation {
                target: cardLift
                property: "y"
                to: 0
                duration: Theme.panelArriveDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.panelArriveCurve
            }
            NumberAnimation {
                target: card
                property: "opacity"
                to: 1.0
                duration: Theme.panelFadeInDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.panelFadeInCurve
            }
        }

        ParallelAnimation {
            id: closeAnim
            NumberAnimation {
                target: card
                property: "scale"
                to: 0.95
                duration: Theme.panelDepartDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.panelDepartCurve
            }
            NumberAnimation {
                target: cardLift
                property: "y"
                to: Math.round(28 * root.s)
                duration: Theme.panelDepartDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.panelDepartCurve
            }
            NumberAnimation {
                target: card
                property: "opacity"
                to: 0.0
                duration: Theme.panelFadeOutDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.panelFadeOutCurve
            }
            onFinished: {
                if (!root.isOpen) {
                    card.scale = 0.95;
                    cardLift.y = Math.round(28 * root.s);
                    card.opacity = 0.0;
                }
            }
        }

        Connections {
            target: root
            function onIsOpenChanged() {
                if (root.isOpen) {
                    resultsList.positionViewAtBeginning();
                    closeAnim.stop();
                    openAnim.restart();
                } else {
                    openAnim.stop();
                    closeAnim.restart();
                }
            }
        }

        Component.onCompleted: {
            if (root.isOpen) {
                card.scale = 1.0;
                cardLift.y = 0;
                card.opacity = 1.0;
            }
        }

        // Swallow clicks on the card so they never reach the backdrop handler.
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onClicked: {}
        }

        ColumnLayout {
            id: contentColumn
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.leftMargin: Math.round(20 * root.s)
            anchors.rightMargin: Math.round(20 * root.s)
            anchors.topMargin: Math.round(18 * root.s)
            spacing: Math.round(12 * root.s)

            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(8 * root.s)

                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.round(32 * root.s)

                    TextInput {
                        id: searchInput
                        anchors.fill: parent
                        focus: root.isOpen
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.max(12, Math.round(Theme.fontSubtitle * root.s))
                        color: Theme.fgSoft
                        selectionColor: Theme.accent
                        verticalAlignment: TextInput.AlignVCenter
                        clip: true
                        selectByMouse: true
                        onTextChanged: root.applyInput(text)
                    }

                    Text {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        anchors.leftMargin: Math.ceil(searchInput.cursorRectangle.x)
                        visible: root.parseInput(searchInput.text).query.length === 0
                        text: root.placeholderFor(LauncherService.mode)
                        font: searchInput.font
                        color: Theme.subtextDim
                        elide: Text.ElideRight
                        verticalAlignment: Text.AlignVCenter
                    }
                }

                Repeater {
                    model: root.modes
                    delegate: Rectangle {
                        id: chip
                        required property var modelData
                        readonly property bool active: LauncherService.mode === chip.modelData.id
                        Layout.preferredWidth: chipText.implicitWidth + Math.round(14 * root.s)
                        Layout.preferredHeight: Math.round(26 * root.s)
                        radius: Math.round(Theme.radiusSmall * root.s)
                        color: chip.active ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.18) : "transparent"
                        border.width: 0

                        Behavior on color {
                            ColorAnimation {
                                duration: 90
                                easing.type: Easing.OutCubic
                            }
                        }

                        Text {
                            id: chipText
                            anchors.centerIn: parent
                            text: chip.modelData.label
                            font.family: Theme.fontFamily
                            font.pixelSize: Math.max(12, Math.round(Theme.fontCaption * root.s))
                            font.weight: chip.active ? Font.DemiBold : Font.Normal
                            color: chip.active ? Theme.accent : Theme.subtext

                            Behavior on color {
                                ColorAnimation {
                                    duration: 90
                                    easing.type: Easing.OutCubic
                                }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.selectMode(chip.modelData.id)
                        }
                    }
                }
            }

            Rectangle {
                id: headerDivider
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                implicitHeight: 1
                visible: root.drawerVisible
                color: Qt.rgba(1, 1, 1, 0.06)
                border.width: 0
            }

            Item {
                id: resultsDrawer
                readonly property real maxListHeight: Math.round(476 * root.s)
                readonly property real listHeight: root.hasResults
                    ? Math.min(resultsList.contentHeight, resultsDrawer.maxListHeight)
                    : 0
                readonly property real emptyHeight: root.appsEmptyView
                    ? Math.round(216 * root.s)
                    : 0
                readonly property real statusHeight: root.statusVisible
                    ? Math.round(40 * root.s)
                    : 0
                readonly property real targetHeight: resultsDrawer.listHeight
                    + resultsDrawer.emptyHeight
                    + resultsDrawer.statusHeight
                    + (resultsDrawer.listHeight > 0 && resultsDrawer.statusHeight > 0
                        ? Math.round(8 * root.s) : 0)
                property real animatedHeight: targetHeight
                Layout.fillWidth: true
                Layout.preferredHeight: animatedHeight
                visible: animatedHeight > 0.5 || targetHeight > 0
                clip: true

                Behavior on animatedHeight {
                    NumberAnimation {
                        duration: 130
                        easing.type: Easing.OutCubic
                    }
                }

                ListView {
                    id: resultsList
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: resultsDrawer.listHeight
                    visible: root.hasResults
                    clip: true
                    spacing: Math.round(6 * root.s)
                    boundsBehavior: Flickable.StopAtBounds
                    model: root.resultItems
                    currentIndex: root.currentIndex
                    highlightFollowsCurrentItem: true
                    highlightMoveDuration: 90
                    highlightMoveVelocity: -1
                    highlightResizeDuration: 90

                    // Sliding current-row highlight keeps selection continuity across keyboard/hover moves.
                    highlight: Rectangle {
                        width: resultsList.width
                        height: resultsList.currentItem ? resultsList.currentItem.height : 0
                        radius: Math.round(Theme.radiusSmall * root.s)
                        color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.14)
                        border.width: 0
                    }

                    delegate: Rectangle {
                        id: resultRow
                        required property var modelData
                        required property int index
                        readonly property bool current: index === root.currentIndex
                        readonly property bool hasSubtext: (modelData.subtext || "").length > 0
                        readonly property bool badgeActive: modelData.badge === "ON"
                        readonly property bool isImage: modelData.isImage === true

                        Component.onCompleted: {
                            if (LauncherService.showIcons && resultRow.isImage)
                                LauncherService.ensureClipThumb(resultRow.modelData.identifier);
                        }

                        Connections {
                            target: LauncherService
                            function onShowIconsChanged() {
                                if (LauncherService.showIcons && resultRow.isImage)
                                    LauncherService.ensureClipThumb(resultRow.modelData.identifier);
                            }
                        }

                        width: resultsList.width
                        height: Math.round((resultRow.hasSubtext ? 58 : 46) * root.s)
                        radius: Math.round(Theme.radiusSmall * root.s)
                        color: rowHover.containsMouse && !resultRow.current
                            ? Theme.cardBgHover : "transparent"
                        border.width: 0

                        MouseArea {
                            id: rowHover
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onPositionChanged: function(mouse) {
                                if (!root.hoverArmed) {
                                    root.lastPointerX = -1;
                                    root.lastPointerY = -1;
                                    return;
                                }
                                if (!root.isOpen || !root.drawerVisible
                                    || resultsList.moving || resultsList.dragging) return;
                                var pt = rowHover.mapToItem(card, mouse.x, mouse.y);
                                if (root.lastPointerX < 0) {
                                    root.lastPointerX = pt.x;
                                    root.lastPointerY = pt.y;
                                    return;
                                }
                                if (Math.abs(pt.x - root.lastPointerX) < 1.0
                                    && Math.abs(pt.y - root.lastPointerY) < 1.0) return;
                                root.lastPointerX = pt.x;
                                root.lastPointerY = pt.y;
                                if (root.currentIndex !== resultRow.index)
                                    root.currentIndex = resultRow.index;
                            }
                            onClicked: root.activateItem(resultRow.modelData)
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Math.round(14 * root.s)
                            anchors.rightMargin: Math.round(14 * root.s)
                            spacing: Math.round(10 * root.s)

                            Image {
                                id: resultIcon
                                visible: LauncherService.showIcons
                                    && !resultRow.isImage
                                    && (resultRow.modelData.icon || "").length > 0
                                    && status === Image.Ready
                                source: root.resolveIconSource(resultRow.modelData.icon)
                                Layout.preferredWidth: Math.round(20 * root.s)
                                Layout.preferredHeight: Math.round(20 * root.s)
                                Layout.alignment: Qt.AlignVCenter
                                sourceSize.width: Math.round(40 * root.s)
                                sourceSize.height: Math.round(40 * root.s)
                                fillMode: Image.PreserveAspectFit
                                asynchronous: true
                                smooth: true
                                mipmap: true
                            }

                            Rectangle {
                                id: resultThumbSlot
                                visible: LauncherService.showIcons
                                    && resultRow.isImage
                                    && resultThumb.status === Image.Ready
                                Layout.preferredWidth: Math.round(34 * root.s)
                                Layout.preferredHeight: Math.round(34 * root.s)
                                Layout.alignment: Qt.AlignVCenter
                                radius: Math.round(Theme.radiusSmall * 0.6 * root.s)
                                color: "transparent"
                                clip: true

                                Image {
                                    id: resultThumb
                                    anchors.fill: parent
                                    source: root.resolveResultIcon(resultRow.modelData)
                                    sourceSize.width: Math.round(68 * root.s)
                                    sourceSize.height: Math.round(68 * root.s)
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                    smooth: true
                                    mipmap: true
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: Math.round(2 * root.s)

                                Text {
                                    Layout.fillWidth: true
                                    text: resultRow.modelData.text || ""
                                    elide: Text.ElideRight
                                    maximumLineCount: 1
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Math.max(12, Math.round(Theme.fontBody * root.s))
                                    color: Theme.fgSoft
                                }

                                Text {
                                    Layout.fillWidth: true
                                    visible: resultRow.hasSubtext
                                    text: resultRow.modelData.subtext || ""
                                    elide: Text.ElideRight
                                    maximumLineCount: 1
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Math.max(12, Math.round(Theme.fontCaption * root.s))
                                    color: Theme.subtext
                                }
                            }

                            Rectangle {
                                Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
                                implicitWidth: badgeText.implicitWidth
                                    + (resultRow.badgeActive ? Math.round(12 * root.s) : 0)
                                implicitHeight: badgeText.implicitHeight
                                    + (resultRow.badgeActive ? Math.round(4 * root.s) : 0)
                                radius: Math.round(Theme.radiusSmall * root.s)
                                color: resultRow.badgeActive
                                    ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.24)
                                    : "transparent"

                                Text {
                                    id: badgeText
                                    anchors.centerIn: parent
                                    text: root.badgeFor(resultRow.modelData)
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Math.max(12, Math.round(Theme.fontCaption * root.s))
                                    color: resultRow.badgeActive ? Theme.fgSoft : Theme.subtextDim
                                }
                            }
                        }
                    }
                }

                Item {
                    id: appsEmptyState
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: resultsDrawer.emptyHeight
                    visible: root.appsEmptyView

                    ColumnLayout {
                        anchors.centerIn: parent
                        width: Math.min(parent.width, Math.round(420 * root.s))
                        spacing: Math.round(12 * root.s)

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: root.appsIdleView ? "\uf135" : "\uf002"
                            font.family: Theme.fontFamily
                            font.pixelSize: Math.max(12, Math.round(28 * root.s))
                            color: Theme.subtextDim
                            horizontalAlignment: Text.AlignHCenter
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.fillWidth: true
                            text: root.appsIdleView ? "Ready to launch" : "No matching apps"
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                            maximumLineCount: 1
                            font.family: Theme.fontFamily
                            font.pixelSize: Math.max(12, Math.round(Theme.fontSubtitle * root.s))
                            font.weight: Font.DemiBold
                            color: Theme.fgSoft
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.fillWidth: true
                            text: root.appsIdleView
                                ? "Start typing to search, or try a command below"
                                : "Try another keyword or switch with \">\""
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                            maximumLineCount: 1
                            font.family: Theme.fontFamily
                            font.pixelSize: Math.max(12, Math.round(Theme.fontCaption * root.s))
                            color: Theme.subtext
                        }

                        RowLayout {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.topMargin: Math.round(10 * root.s)
                            visible: root.appsIdleView
                            spacing: Math.round(8 * root.s)

                            Repeater {
                                model: [">calc", ">run", ">clip"]
                                delegate: Rectangle {
                                    id: hintPill
                                    required property string modelData
                                    Layout.preferredWidth: hintText.implicitWidth + Math.round(16 * root.s)
                                    Layout.preferredHeight: Math.round(26 * root.s)
                                    radius: Math.round(Theme.radiusSmall * root.s)
                                    color: hintHover.containsMouse ? Theme.cardBgHover : Theme.cardBg
                                    border.width: 0

                                    Behavior on color {
                                        ColorAnimation {
                                            duration: 90
                                            easing.type: Easing.OutCubic
                                        }
                                    }

                                    Text {
                                        id: hintText
                                        anchors.centerIn: parent
                                        text: hintPill.modelData
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Math.max(12, Math.round(Theme.fontCaption * root.s))
                                        color: hintHover.containsMouse ? Theme.fgSoft : Theme.subtext
                                    }

                                    MouseArea {
                                        id: hintHover
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.prefillCommand(hintPill.modelData)
                                    }
                                }
                            }
                        }
                    }
                }

                Text {
                    anchors.top: appsEmptyState.visible ? appsEmptyState.bottom : resultsList.bottom
                    anchors.topMargin: root.hasResults && root.statusVisible
                        ? Math.round(8 * root.s) : 0
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: resultsDrawer.statusHeight
                    visible: root.statusVisible
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: root.statusText
                    elide: Text.ElideRight
                    maximumLineCount: 1
                    font.family: Theme.fontFamily
                    font.pixelSize: Math.max(12, Math.round(Theme.fontCaption * root.s))
                    color: LauncherService.errorText.length > 0 ? Theme.urgent : Theme.subtextDim
                }
            }

            Text {
                Layout.fillWidth: true
                Layout.topMargin: Math.round(4 * root.s)
                visible: root.footerVisible
                text: "↑↓ navigate  ·  ↵ run  ·  Tab complete  ·  Esc close"
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                maximumLineCount: 1
                font.family: Theme.fontFamily
                font.pixelSize: Math.max(12, Math.round(Theme.fontCaption * root.s))
                color: Theme.subtextDim
            }
        }
    }
}
