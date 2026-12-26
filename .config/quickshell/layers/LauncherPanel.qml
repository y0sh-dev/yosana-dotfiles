import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: root
    property bool isOpen: false
    property int currentIndex: 0
    // screen is bound by shell.qml to the Hyprland-focused monitor (focusedScreen)

    readonly property real s: Theme.uiScale
    readonly property var resultItems: LauncherService.results || []
    readonly property bool hasResults: root.resultItems.length > 0
    readonly property bool awaitingCalc: LauncherService.mode === "calc"
        && String(LauncherService.query || "").trim().length === 0
    readonly property string statusText: {
        if (LauncherService.errorText.length > 0) return LauncherService.errorText;
        if (root.awaitingCalc) return "Type an expression to calculate";
        if (!root.hasResults && !LauncherService.loading) return "No results";
        return "";
    }
    readonly property bool statusVisible: root.statusText.length > 0
    readonly property bool drawerVisible: root.hasResults || root.statusVisible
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
    visible: root.isOpen || bgDim.opacity > 0

    onIsOpenChanged: {
        if (root.isOpen) {
            Qt.callLater(function() {
                if (root.isOpen) searchInput.forceActiveFocus();
            });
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
        Qt.callLater(function() {
            if (root.isOpen) searchInput.forceActiveFocus();
        });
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
        var count = (LauncherService.results || []).length;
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
            if (item.identifier === "icons") {
                LauncherService.toggleIcons();
                if (root.isOpen) searchInput.forceActiveFocus();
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
        var items = LauncherService.results || [];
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
        width: Math.round(620 * root.s)
        height: contentColumn.implicitHeight + Math.round(32 * root.s)
        color: Theme.panelBgSoft
        radius: Math.round(Theme.radiusPanel * root.s)
        border.width: 0
        opacity: root.isOpen ? 1.0 : 0.0
        visible: root.isOpen || opacity > 0
        property real motionScale: root.isOpen ? 1.0 : 0.96
        property real motionTravel: root.isOpen ? 0 : Math.round(10 * root.s)

        Behavior on opacity {
            NumberAnimation {
                duration: root.isOpen ? 110 : 80
                easing.type: root.isOpen ? Easing.OutCubic : Easing.InCubic
            }
        }
        Behavior on motionScale {
            NumberAnimation {
                duration: 160
                easing.type: Easing.OutCubic
            }
        }
        Behavior on motionTravel {
            NumberAnimation {
                duration: 160
                easing.type: Easing.OutCubic
            }
        }

        transform: [
            Scale {
                origin.x: card.width / 2
                origin.y: card.height / 2
                xScale: card.motionScale
                yScale: card.motionScale
            },
            Translate {
                y: card.motionTravel
            }
        ]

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
            anchors.leftMargin: Math.round(18 * root.s)
            anchors.rightMargin: Math.round(18 * root.s)
            anchors.topMargin: Math.round(16 * root.s)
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
                readonly property real maxListHeight: Math.round(372 * root.s)
                readonly property real listHeight: root.hasResults
                    ? Math.min(resultsList.contentHeight, resultsDrawer.maxListHeight)
                    : 0
                readonly property real statusHeight: root.statusVisible
                    ? Math.round(40 * root.s)
                    : 0
                readonly property real targetHeight: resultsDrawer.listHeight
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
                    clip: true
                    spacing: Math.round(4 * root.s)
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
                        width: resultsList.width
                        height: Math.round((resultRow.hasSubtext ? 52 : 40) * root.s)
                        radius: Math.round(Theme.radiusSmall * root.s)
                        color: rowHover.containsMouse && !resultRow.current
                            ? Theme.cardBgHover : "transparent"
                        border.width: 0

                        MouseArea {
                            id: rowHover
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: root.currentIndex = resultRow.index
                            onClicked: root.activateItem(resultRow.modelData)
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Math.round(12 * root.s)
                            anchors.rightMargin: Math.round(12 * root.s)
                            spacing: Math.round(10 * root.s)

                            Image {
                                id: resultIcon
                                visible: LauncherService.showIcons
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

                Text {
                    anchors.top: resultsList.bottom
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
