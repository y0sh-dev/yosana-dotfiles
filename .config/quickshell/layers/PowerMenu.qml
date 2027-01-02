import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../services"
import "../modules/powermenu"

PanelWindow {
    id: powerMenuRoot
    property bool isOpen: false
    property bool panelShown: false
    property int openRequestSeq: 0
    // screen is bound by shell.qml to the Hyprland-focused monitor (focusedScreen)

    // Navigation & confirmation state
    property string viewState: "grid" // "grid" or "confirm"
    property var pendingAction: null

    // Master Action Definitions
    readonly property var actions: [
        {
            id: "shutdown",
            label: "Shutdown",
            key: "U",
            icon: "",
            color: Theme.urgent,
            desc: "Unsaved progress will be lost. Press U or Enter to confirm.",
            cmd: ["systemctl", "poweroff"]
        },
        {
            id: "reboot",
            label: "Reboot",
            key: "R",
            icon: "",
            color: Theme.accent,
            desc: "The system will restart all active services. Press R or Enter to confirm.",
            cmd: ["systemctl", "reboot"]
        },
        {
            id: "sleep",
            label: "Sleep",
            key: "S",
            icon: "󰒲",
            color: Theme.fgSoft,
            desc: "The system will enter low-power sleep mode. Press S or Enter to confirm.",
            cmd: ["systemctl", "suspend"]
        },
        {
            id: "lock",
            label: "Lock",
            key: "L",
            icon: "",
            color: Theme.fgSoft,
            desc: "Your screen will lock. Background sessions stay active. Press L or Enter to confirm.",
            cmd: ["quickshell", "ipc", "call", "lock", "lock"]
        },
        {
            id: "logout",
            label: "Logout",
            key: "E",
            icon: "󰍃",
            color: Theme.fgSoft,
            desc: "Your current user desktop session will terminate. Press E or Enter to confirm.",
            cmd: ["hyprctl", "dispatch", "hl.dsp.exit()"]
        },
        {
            id: "hibernate",
            label: "Hibernate",
            key: "H",
            icon: "",
            color: Theme.fgSoft,
            desc: "Session state will be saved to disk and powered down. Press H or Enter to confirm.",
            cmd: ["systemctl", "hibernate"]
        }
    ]

    onIsOpenChanged: {
        if (isOpen) {
            viewState = "grid";
            pendingAction = null;
            openRequestSeq += 1;
            const seq = openRequestSeq;
            if (!panelShown) {
                bgDim.opacity = 0.0;
                modal.opacity = 0.0;
                modal.scale = 0.86;
                panelShown = true;
                Qt.callLater(function() {
                    if (powerMenuRoot.isOpen && powerMenuRoot.openRequestSeq === seq) {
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

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "powermenu"
    WlrLayershell.exclusiveZone: -1
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    color: "transparent"
    visible: powerMenuRoot.panelShown

    // ─── Keyboard Shortcuts ───
    // Escape: Return to grid if in confirm; close modal if in grid
    Shortcut {
        sequence: "Escape"
        enabled: powerMenuRoot.isOpen
        onActivated: {
            if (powerMenuRoot.viewState === "confirm") {
                powerMenuRoot.cancelConfirm();
            } else {
                powerMenuRoot.isOpen = false;
            }
        }
    }

    // Enter / Return: Execute pending action if in confirm
    Shortcut {
        sequence: "Return"
        enabled: powerMenuRoot.isOpen && powerMenuRoot.viewState === "confirm"
        onActivated: powerMenuRoot.executePending()
    }
    Shortcut {
        sequence: "Enter"
        enabled: powerMenuRoot.isOpen && powerMenuRoot.viewState === "confirm"
        onActivated: powerMenuRoot.executePending()
    }

    // Direct Keys: UU, RR, SS, LL, EE, HH execution
    Shortcut {
        sequence: "U"
        enabled: powerMenuRoot.isOpen
        onActivated: {
            if (powerMenuRoot.viewState === "confirm") {
                if (powerMenuRoot.pendingAction && powerMenuRoot.pendingAction.id === "shutdown") {
                    powerMenuRoot.executePending();
                }
            } else {
                powerMenuRoot.requestConfirm(powerMenuRoot.actions[0]);
            }
        }
    }
    Shortcut {
        sequence: "R"
        enabled: powerMenuRoot.isOpen
        onActivated: {
            if (powerMenuRoot.viewState === "confirm") {
                if (powerMenuRoot.pendingAction && powerMenuRoot.pendingAction.id === "reboot") {
                    powerMenuRoot.executePending();
                }
            } else {
                powerMenuRoot.requestConfirm(powerMenuRoot.actions[1]);
            }
        }
    }
    Shortcut {
        sequence: "S"
        enabled: powerMenuRoot.isOpen
        onActivated: {
            if (powerMenuRoot.viewState === "confirm") {
                if (powerMenuRoot.pendingAction && powerMenuRoot.pendingAction.id === "sleep") {
                    powerMenuRoot.executePending();
                }
            } else {
                powerMenuRoot.requestConfirm(powerMenuRoot.actions[2]);
            }
        }
    }
    Shortcut {
        sequence: "L"
        enabled: powerMenuRoot.isOpen
        onActivated: {
            if (powerMenuRoot.viewState === "confirm") {
                if (powerMenuRoot.pendingAction && powerMenuRoot.pendingAction.id === "lock") {
                    powerMenuRoot.executePending();
                }
            } else {
                powerMenuRoot.requestConfirm(powerMenuRoot.actions[3]);
            }
        }
    }
    Shortcut {
        sequence: "E"
        enabled: powerMenuRoot.isOpen
        onActivated: {
            if (powerMenuRoot.viewState === "confirm") {
                if (powerMenuRoot.pendingAction && powerMenuRoot.pendingAction.id === "logout") {
                    powerMenuRoot.executePending();
                }
            } else {
                powerMenuRoot.requestConfirm(powerMenuRoot.actions[4]);
            }
        }
    }
    Shortcut {
        sequence: "H"
        enabled: powerMenuRoot.isOpen
        onActivated: {
            if (powerMenuRoot.viewState === "confirm") {
                if (powerMenuRoot.pendingAction && powerMenuRoot.pendingAction.id === "hibernate") {
                    powerMenuRoot.executePending();
                }
            } else {
                powerMenuRoot.requestConfirm(powerMenuRoot.actions[5]);
            }
        }
    }

    function requestConfirm(actionObj) {
        pendingAction = actionObj;
        viewState = "confirm";
    }

    function cancelConfirm() {
        viewState = "grid";
        pendingAction = null;
    }

    function executePending() {
        if (!pendingAction) return;
        var act = pendingAction;
        powerMenuRoot.isOpen = false;
        if (act.id === "logout") {
            Hyprland.dispatch("hl.dsp.exit()");
        } else if (act.cmd && act.cmd.length > 0) {
            Quickshell.execDetached(act.cmd);
        }
    }

    // Backdrop Dimming (Subtle 45% dark scrim allowing Hyprland blur to shine)
    Rectangle {
        id: bgDim
        anchors.fill: parent
        color: "#000000"
        opacity: 0.0

        MouseArea {
            anchors.fill: parent
            enabled: powerMenuRoot.isOpen
            onClicked: {
                if (powerMenuRoot.viewState === "confirm") {
                    powerMenuRoot.cancelConfirm();
                } else {
                    powerMenuRoot.isOpen = false;
                }
            }
        }
    }

    // ─── Central Modal Monolith (Grand 16:9 Aspect: 864px x 486px at 1440p) ───
    Rectangle {
        id: modal
        anchors.centerIn: parent
        width: Math.round(864 * Theme.uiScale)
        height: Math.round(486 * Theme.uiScale)
        radius: Math.round(Theme.radiusPanel * Theme.uiScale) // 18px unified panel radius
        color: Theme.panelBgSoft // Pure matte obsidian matching Calendar Monolith
        border.width: 0 // Zero harsh white border lines

        transformOrigin: Item.Center
        scale: 0.86
        opacity: 0.0

        // ====================================================================
        // VIEW 1: Grid Action View (Prominent Icons First, Text Second)
        // ====================================================================
        GridView {
            anchors.fill: parent
            visible: opacity > 0.01
            enabled: powerMenuRoot.viewState === "grid"
            opacity: powerMenuRoot.viewState === "grid" ? 1.0 : 0.0
            Behavior on opacity {
                NumberAnimation { duration: Theme.viewFadeDuration; easing.type: Easing.OutCubic }
            }
            actions: powerMenuRoot.actions
            onActionSelected: function(act) { powerMenuRoot.requestConfirm(act); }
            onCancelRequested: { powerMenuRoot.isOpen = false; }
        }

        // ====================================================================
        // VIEW 2: Safe Confirmation View (Two-Step Confirmation Gate)
        // ====================================================================
        ConfirmView {
            anchors.fill: parent
            visible: opacity > 0.01
            enabled: powerMenuRoot.viewState === "confirm"
            opacity: powerMenuRoot.viewState === "confirm" ? 1.0 : 0.0
            Behavior on opacity {
                NumberAnimation { duration: Theme.viewFadeDuration; easing.type: Easing.OutCubic }
            }
            pendingAction: powerMenuRoot.pendingAction
            onConfirmed: powerMenuRoot.executePending()
            onCancelled: powerMenuRoot.cancelConfirm()
        }
    }

    ParallelAnimation {
        id: openAnim
        NumberAnimation {
            target: bgDim
            property: "opacity"
            to: 0.45
            duration: Theme.panelFadeInDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theme.panelFadeInCurve
        }
        NumberAnimation {
            target: modal
            property: "opacity"
            to: 1.0
            duration: Theme.panelFadeInDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theme.panelFadeInCurve
        }
        NumberAnimation {
            target: modal
            property: "scale"
            to: 1.0
            duration: Theme.panelArriveDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theme.panelArriveCurve
        }
    }

    ParallelAnimation {
        id: closeAnim
        NumberAnimation {
            target: bgDim
            property: "opacity"
            to: 0.0
            duration: Theme.panelFadeOutDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theme.panelFadeOutCurve
        }
        NumberAnimation {
            target: modal
            property: "opacity"
            to: 0.0
            duration: Theme.panelFadeOutDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theme.panelFadeOutCurve
        }
        NumberAnimation {
            target: modal
            property: "scale"
            to: 0.86
            duration: Theme.panelDepartDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theme.panelDepartCurve
        }
        onFinished: {
            if (!powerMenuRoot.isOpen) {
                powerMenuRoot.panelShown = false;
                bgDim.opacity = 0.0;
                modal.opacity = 0.0;
                modal.scale = 0.86;
            }
        }
    }
}
