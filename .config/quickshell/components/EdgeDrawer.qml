import QtQuick
import Quickshell
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: drawerRoot

    property bool isOpen: false
    property bool panelShown: false
    property int openRequestSeq: 0
    property string edge: "top" // "top" | "bottom"
    property int panelWidth: Math.round(520 * Theme.uiScale)
    property int panelHeight: Math.round(488 * Theme.uiScale)
    property int restingMargin: Math.round(54 * Theme.uiScale)
    property int contentMargin: Math.round(20 * Theme.uiScale)
    property color surfaceColor: Theme.panelBgSoft
    property int surfaceRadius: Math.round(Theme.radiusPanel * Theme.uiScale)
    property int closeOffset: 8

    default property alias drawerContent: contentHost.data
    property alias containerItem: mainContainer

    readonly property int openY: edge === "bottom" ? 0 : restingMargin
    readonly property int closedY: edge === "bottom"
        ? (drawerRoot.implicitHeight + closeOffset)
        : (-panelHeight - closeOffset)

    signal drawerOpened()
    signal drawerClosed()

    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.exclusiveZone: -1
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    implicitWidth: panelWidth
    implicitHeight: panelHeight + restingMargin
    color: "transparent"

    mask: Region {
        item: drawerRoot.isOpen && !openAnim.running ? mainContainer : null
    }

    visible: drawerRoot.panelShown

    onIsOpenChanged: {
        if (isOpen) {
            openRequestSeq += 1;
            const seq = openRequestSeq;
            if (!panelShown) {
                mainContainer.y = closedY;
                panelShown = true;
                Qt.callLater(function() {
                    if (drawerRoot.isOpen && drawerRoot.openRequestSeq === seq) {
                        openAnim.restart();
                    }
                });
            } else {
                closeAnim.stop();
                openAnim.restart();
            }
        } else {
            openRequestSeq += 1;
            openAnim.stop();
            if (panelShown) {
                closeAnim.restart();
            }
        }
    }

    Component.onCompleted: {
        if (drawerRoot.isOpen) {
            panelShown = true;
            mainContainer.y = openY;
        }
    }

    NumberAnimation {
        id: openAnim
        target: mainContainer
        property: "y"
        to: drawerRoot.openY
        duration: Theme.panelArriveDuration
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theme.panelArriveCurve
        onFinished: {
            if (drawerRoot.isOpen) {
                drawerRoot.drawerOpened();
            }
        }
    }

    NumberAnimation {
        id: closeAnim
        target: mainContainer
        property: "y"
        to: drawerRoot.closedY
        duration: Theme.panelDepartDuration
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theme.panelDepartCurve
        onFinished: {
            if (!drawerRoot.isOpen) {
                drawerRoot.panelShown = false;
                mainContainer.y = drawerRoot.closedY;
                drawerRoot.drawerClosed();
            }
        }
    }

    Rectangle {
        id: mainContainer
        anchors.left: parent.left
        anchors.right: parent.right
        height: drawerRoot.panelHeight
        y: drawerRoot.closedY
        radius: drawerRoot.surfaceRadius
        color: drawerRoot.surfaceColor
        border.width: 0

        Item {
            id: contentHost
            anchors.fill: parent
            anchors.margins: drawerRoot.contentMargin
        }
    }
}
