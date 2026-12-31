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
        focusedWs: hyprlandLogic.focusedWs
        displayedWs: hyprlandLogic.displayedWs
        occupiedWs: hyprlandLogic.occupiedWs
        
        timeText: TimeService.shortTime
        onArchClicked: root.toggleTelemetry()
        onMenuClicked: root.toggleControlCenter()
        onClockClicked: root.toggleCalendar()
        onVolumeClicked: root.toggleAudio()
        onNetworkClicked: root.toggleNetwork()
        onNotificationClicked: root.toggleNotificationCenter()
        onPowerClicked: root.togglePowerMenu()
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
        onPanelRequested: (target) => {
            if (target === "power") root.setPowerMenuOpen(true);
            else if (target === "control") root.setControlCenterOpen(true);
            else if (target === "calendar") root.setCalendarOpen(true);
            else if (target === "audio") root.setAudioOpen(true);
            else if (target === "network") root.setNetworkOpen(true);
            else if (target === "telemetry") root.setTelemetryOpen(true);
            else if (target === "notifications") root.setNotificationCenterOpen(true);
            else if (target === "lock") LockService.requestLock();
        }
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

    function setTelemetryOpen(open) {
        telemetryPanel.isOpen = open;
        if (open) powerMenu.isOpen = false;
    }
    function toggleTelemetry() {
        root.setTelemetryOpen(!telemetryPanel.isOpen);
    }
    function setControlCenterOpen(open) {
        controlCenterPanel.isOpen = open;
        if (open) {
            telemetryPanel.isOpen = false;
            calendarPopup.isOpen = false;
            audioPanel.isOpen = false;
            networkPanel.isOpen = false;
            powerMenu.isOpen = false;
            notificationCenterPanel.isOpen = false;
        }
    }
    function toggleControlCenter() {
        root.setControlCenterOpen(!controlCenterPanel.isOpen);
    }
    function setCalendarOpen(open) {
        calendarPopup.isOpen = open;
        if (open) {
            controlCenterPanel.isOpen = false;
            powerMenu.isOpen = false;
        }
    }
    function toggleCalendar() {
        root.setCalendarOpen(!calendarPopup.isOpen);
    }
    function setAudioOpen(open) {
        audioPanel.isOpen = open;
        if (open) {
            powerMenu.isOpen = false;
            notificationCenterPanel.isOpen = false;
        }
    }
    function toggleAudio() {
        root.setAudioOpen(!audioPanel.isOpen);
    }
    function setNotificationCenterOpen(open) {
        notificationCenterPanel.isOpen = open;
        if (open) {
            audioPanel.isOpen = false;
            powerMenu.isOpen = false;
        }
    }
    function toggleNotificationCenter() {
        root.setNotificationCenterOpen(!notificationCenterPanel.isOpen);
    }
    function setNetworkOpen(open) {
        networkPanel.isOpen = open;
        if (open) powerMenu.isOpen = false;
    }
    function toggleNetwork() {
        root.setNetworkOpen(!networkPanel.isOpen);
    }
    function setPowerMenuOpen(open) {
        powerMenu.isOpen = open;
        if (open) {
            // PowerMenu closes all telemetry and control panels
            telemetryPanel.isOpen = false;
            controlCenterPanel.isOpen = false;
            calendarPopup.isOpen = false;
            audioPanel.isOpen = false;
            networkPanel.isOpen = false;
            notificationCenterPanel.isOpen = false;
        }
    }
    function togglePowerMenu() {
        root.setPowerMenuOpen(!powerMenu.isOpen);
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

    IpcHandler {
        target: "power"

        function toggle(): void { root.togglePowerMenu(); }
        function open(): void { root.setPowerMenuOpen(true); }
        function close(): void { root.setPowerMenuOpen(false); }
    }

    IpcHandler {
        target: "calendar"

        function toggle(): void { root.toggleCalendar(); }
        function open(): void { root.setCalendarOpen(true); }
        function close(): void { root.setCalendarOpen(false); }
    }

    IpcHandler {
        target: "controlCenter"

        function toggle(): void { root.toggleControlCenter(); }
        function open(): void { root.setControlCenterOpen(true); }
        function close(): void { root.setControlCenterOpen(false); }
    }

    IpcHandler {
        target: "audio"

        function toggle(): void { root.toggleAudio(); }
        function open(): void { root.setAudioOpen(true); }
        function close(): void { root.setAudioOpen(false); }
    }

    IpcHandler {
        target: "network"

        function toggle(): void { root.toggleNetwork(); }
        function open(): void { root.setNetworkOpen(true); }
        function close(): void { root.setNetworkOpen(false); }
    }

    IpcHandler {
        target: "telemetry"

        function toggle(): void { root.toggleTelemetry(); }
        function open(): void { root.setTelemetryOpen(true); }
        function close(): void { root.setTelemetryOpen(false); }
    }
}
