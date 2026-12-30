// Root shell configuration
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Wayland
import "./services"
import "./layers"

ShellRoot {
    id: root
    HyprlandState { id: hyprlandLogic }

    // Explicit multi-monitor targeting (Option C):
    // primaryScreen pins the bar and bar-anchored panels to DP-1, falling back
    // to the first available screen. focusedScreen follows the Hyprland-focused
    // monitor for fullscreen overlays such as PowerMenu.
    readonly property var primaryScreen: {
        const screens = Quickshell.screens || [];
        for (let i = 0; i < screens.length; i++) {
            if (screens[i] && screens[i].name === "DP-1") return screens[i];
        }
        return screens.length > 0 ? screens[0] : null;
    }

    readonly property var focusedScreen: {
        const monitor = Hyprland.focusedMonitor;
        const targetName = monitor ? monitor.name : "";
        const screens = Quickshell.screens || [];
        if (targetName) {
            for (let i = 0; i < screens.length; i++) {
                if (screens[i] && screens[i].name === targetName) return screens[i];
            }
        }
        return root.primaryScreen;
    }

    SystemTelemetryPanel {
        id: telemetryPanel
        screen: root.primaryScreen
    }

    ControlCenterPanel {
        id: controlCenterPanel
        screen: root.primaryScreen
    }

    CalendarPopup {
        id: calendarPopup
        screen: root.primaryScreen
    }

    AudioPanel {
        id: audioPanel
        screen: root.primaryScreen
    }

    NotificationCenterPanel {
        id: notificationCenterPanel
        screen: root.primaryScreen
    }

    TopBar { 
        screen: root.primaryScreen
        visible: !LockService.hidingForLock
        focusedWs: hyprlandLogic.focusedWs
        displayedWs: hyprlandLogic.displayedWs
        occupiedWs: hyprlandLogic.occupiedWs
        
        timeText: TimeService.shortTime
        onArchClicked: {
            telemetryPanel.isOpen = !telemetryPanel.isOpen
            if (telemetryPanel.isOpen) {
                powerMenu.isOpen = false
            }
        }
        onMenuClicked: {
            controlCenterPanel.isOpen = !controlCenterPanel.isOpen
            if (controlCenterPanel.isOpen) {
                telemetryPanel.isOpen = false
                calendarPopup.isOpen = false
                audioPanel.isOpen = false
                networkPanel.isOpen = false
                powerMenu.isOpen = false
                notificationCenterPanel.isOpen = false
            }
        }
        onClockClicked: {
            calendarPopup.isOpen = !calendarPopup.isOpen
            if (calendarPopup.isOpen) {
                controlCenterPanel.isOpen = false
                powerMenu.isOpen = false
            }
        }
        onVolumeClicked: {
            audioPanel.isOpen = !audioPanel.isOpen
            if (audioPanel.isOpen) {
                powerMenu.isOpen = false
                notificationCenterPanel.isOpen = false
            }
        }
        onNetworkClicked: {
            networkPanel.isOpen = !networkPanel.isOpen
            if (networkPanel.isOpen) {
                powerMenu.isOpen = false
            }
        }
        onNotificationClicked: {
            notificationCenterPanel.isOpen = !notificationCenterPanel.isOpen
            if (notificationCenterPanel.isOpen) {
                audioPanel.isOpen = false
                powerMenu.isOpen = false
            }
        }
        onPowerClicked: {
            powerMenu.isOpen = !powerMenu.isOpen
            if (powerMenu.isOpen) {
                // PowerMenu closes all telemetry and control panels
                telemetryPanel.isOpen = false
                controlCenterPanel.isOpen = false
                calendarPopup.isOpen = false
                audioPanel.isOpen = false
                networkPanel.isOpen = false
                notificationCenterPanel.isOpen = false
            }
        }
    }

    NetworkPanel {
        id: networkPanel
        screen: root.primaryScreen
    }

    PowerMenu {
        id: powerMenu
        screen: root.focusedScreen
    }

    LauncherPanel {
        id: launcherPanel
        screen: root.focusedScreen
    }

    NotificationPopupLayer {
        id: notificationPopupLayer
        screen: root.primaryScreen
    }

    LockScreen { id: lockScreen }

    function activeMprisPlayer() {
        const players = Mpris.players.values;
        for (let i = 0; i < players.length; i++) {
            if (players[i] && players[i].isPlaying) return players[i];
        }
        return players.length > 0 ? players[0] : null;
    }

    IpcHandler {
        target: "launcher"

        function toggle(): void { launcherPanel.toggle('apps'); }
        function open(mode: string): void { launcherPanel.open(mode || 'apps'); }
        function clipboard(): void { launcherPanel.toggle('clip'); }
        function close(): void { launcherPanel.isOpen = false; }
    }

    // Native MPRIS IPC bridge (replaces external playerctl dependency)
    IpcHandler {
        target: "media"

        function playPause(): void {
            const target = root.activeMprisPlayer();
            if (target) target.togglePlaying();
        }

        function next(): void {
            const target = root.activeMprisPlayer();
            if (target) target.next();
        }

        function previous(): void {
            const target = root.activeMprisPlayer();
            if (target) target.previous();
        }
    }

    IpcHandler {
        target: "lock"

        function lock(): void { LockService.requestLock(); }
        function unlock(): void { LockService.requestUnlock(); }
        function isLocked(): bool { return LockService.locked; }
    }
}
