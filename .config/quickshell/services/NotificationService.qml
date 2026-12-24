pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications

Singleton {
    id: root

    property bool isDnd: false
    property bool centerOpen: false
    property int unreadCount: 0
    property int maxHistory: 80
    property int maxPopups: 4
    property var history: []
    property var popups: []
    property var expandedGroups: ({})
    property int clockTick: 0

    // Private map of live Notification objects keyed by notification id.
    property var _notifRefs: ({})

    readonly property var groupedHistory: {
        const groups = {};
        const order = [];
        const list = root.history || [];
        for (let i = 0; i < list.length; i++) {
            const entry = list[i];
            const key = root.groupKey(entry);
            if (!groups[key]) {
                groups[key] = {
                    key: key,
                    items: [],
                    latest: entry,
                    count: 0,
                    hasCritical: false,
                    expanded: !!root.expandedGroups[key]
                };
                order.push(key);
            }
            const group = groups[key];
            group.items.push(entry);
            group.count = group.items.length;
            if (entry.urgency === "critical")
                group.hasCritical = true;
            if (!group.latest || Number(entry.timestamp) > Number(group.latest.timestamp))
                group.latest = entry;
        }
        order.sort(function(a, b) {
            return (Number(groups[b].latest.timestamp) || 0) - (Number(groups[a].latest.timestamp) || 0);
        });
        const result = [];
        for (let j = 0; j < order.length; j++)
            result.push(groups[order[j]]);
        return result;
    }

    onIsDndChanged: {
        if (isDnd)
            dismissAllPopups();
    }

    onCenterOpenChanged: {
        if (centerOpen) {
            dismissAllPopups();
            markAllRead();
        }
    }

    NotificationServer {
        id: server

        keepOnReload: true
        bodySupported: true
        bodyMarkupSupported: true
        bodyHyperlinksSupported: false
        bodyImagesSupported: false
        actionsSupported: true
        actionIconsSupported: false
        imageSupported: true
        inlineReplySupported: false

        onNotification: function(notification) {
            root._handleNotification(notification);
        }
    }

    Timer {
        id: expiryTimer

        interval: 250
        repeat: true
        running: root.popups.length > 0
        onTriggered: root._tickPopups()
    }

    Timer {
        id: relativeTimeTimer

        interval: 30000
        repeat: true
        running: root.centerOpen
        onTriggered: root.clockTick += 1
    }

    function _urgencyString(urgency) {
        if (urgency === NotificationUrgency.Critical)
            return "critical";
        if (urgency === NotificationUrgency.Low)
            return "low";
        return "normal";
    }

    function _remainingMsFor(notification, urgency) {
        const timeout = Number(notification.expireTimeout);
        if (timeout > 0)
            return Math.min(Math.round(timeout * 1000), 60000);
        if (urgency === "critical")
            return 0;
        if (urgency === "low")
            return 3000;
        return 6000;
    }

    function _actionsFor(notification) {
        const result = [];
        const actions = notification.actions;
        if (!actions)
            return result;
        for (let i = 0; i < actions.length; i++) {
            const action = actions[i];
            if (!action)
                continue;
            result.push({
                identifier: String(action.identifier || ""),
                text: String(action.text || "")
            });
        }
        return result;
    }

    function _copyEntry(entry) {
        return {
            id: entry.id,
            appName: entry.appName,
            desktopEntry: entry.desktopEntry,
            appIcon: entry.appIcon,
            image: entry.image,
            summary: entry.summary,
            body: entry.body,
            urgency: entry.urgency,
            timestamp: entry.timestamp,
            actions: entry.actions,
            read: entry.read,
            remainingMs: entry.remainingMs,
            hovered: entry.hovered
        };
    }

    function _makeEntry(notification, urgency, remainingMs, read) {
        return {
            id: notification.id,
            appName: String(notification.appName || ""),
            desktopEntry: String(notification.desktopEntry || ""),
            appIcon: String(notification.appIcon || ""),
            image: String(notification.image || ""),
            summary: String(notification.summary || ""),
            body: String(notification.body || ""),
            urgency: urgency,
            timestamp: Date.now(),
            actions: _actionsFor(notification),
            read: read,
            remainingMs: remainingMs,
            hovered: false
        };
    }

    function _handleNotification(notification) {
        if (!notification)
            return;

        notification.tracked = true;

        const id = notification.id;
        _notifRefs[id] = notification;
        notification.closed.connect(function() {
            root._handleNotificationClosed(id, notification);
        });

        const urgency = _urgencyString(notification.urgency);
        const remainingMs = _remainingMsFor(notification, urgency);
        const entry = _makeEntry(notification, urgency, remainingMs, centerOpen);

        let nextHistory = [entry];
        for (let i = 0; i < history.length; i++) {
            if (history[i].id !== id)
                nextHistory.push(history[i]);
        }
        if (nextHistory.length > maxHistory)
            nextHistory = nextHistory.slice(0, maxHistory);
        history = nextHistory;

        if (isDnd || centerOpen) {
            dismissPopup(id);
        } else {
            const popupEntry = _copyEntry(entry);
            let nextPopups = [popupEntry];
            for (let j = 0; j < popups.length; j++) {
                if (popups[j].id !== id)
                    nextPopups.push(popups[j]);
            }
            if (nextPopups.length > maxPopups)
                nextPopups = nextPopups.slice(0, maxPopups);
            popups = nextPopups;
        }

        if (!centerOpen)
            unreadCount += 1;
    }

    function _handleNotificationClosed(id, notification) {
        if (_notifRefs[id] !== notification)
            return;
        delete _notifRefs[id];
        dismissPopup(id);
    }

    function _tickPopups() {
        if (popups.length === 0)
            return;

        const next = [];
        let changed = false;
        for (let i = 0; i < popups.length; i++) {
            const popup = popups[i];
            if (popup.hovered || popup.urgency === "critical") {
                next.push(popup);
                continue;
            }
            const remaining = popup.remainingMs - expiryTimer.interval;
            if (remaining > 0) {
                const copy = _copyEntry(popup);
                copy.remainingMs = remaining;
                next.push(copy);
                changed = true;
            } else {
                changed = true;
            }
        }
        if (changed)
            popups = next;
    }

    function groupKey(entry) {
        if (!entry)
            return "System";
        let name = entry.appName || entry.desktopEntry || "System";
        name = String(name).trim();
        return name.length > 0 ? name : "System";
    }

    function toggleDnd() {
        setDnd(!isDnd);
    }

    function setDnd(value) {
        const next = !!value;
        if (isDnd === next) {
            if (next)
                dismissAllPopups();
            return;
        }
        isDnd = next;
    }

    function dismissPopup(id) {
        const next = [];
        for (let i = 0; i < popups.length; i++) {
            if (popups[i].id !== id)
                next.push(popups[i]);
        }
        popups = next;
    }

    function dismissAllPopups() {
        popups = [];
    }

    function toggleGroup(key) {
        const next = Object.assign({}, expandedGroups);
        next[key] = !next[key];
        expandedGroups = next;
    }

    function clearGroup(key) {
        const removedIds = [];
        const nextHistory = [];
        let removedUnread = 0;
        for (let i = 0; i < history.length; i++) {
            const entry = history[i];
            if (groupKey(entry) === key) {
                removedIds.push(entry.id);
                if (!entry.read)
                    removedUnread += 1;
            } else {
                nextHistory.push(entry);
            }
        }
        history = nextHistory;

        const nextPopups = [];
        for (let j = 0; j < popups.length; j++) {
            const popup = popups[j];
            if (groupKey(popup) === key)
                removedIds.push(popup.id);
            else
                nextPopups.push(popup);
        }
        popups = nextPopups;

        for (let k = 0; k < removedIds.length; k++) {
            const id = removedIds[k];
            if (!_notifRefs[id])
                continue;
            const ref = _notifRefs[id];
            delete _notifRefs[id];
            if (ref && ref.dismiss)
                ref.dismiss();
        }

        if (removedUnread > 0)
            unreadCount = Math.max(0, unreadCount - removedUnread);

        if (Object.prototype.hasOwnProperty.call(expandedGroups, key)) {
            const nextExpanded = Object.assign({}, expandedGroups);
            delete nextExpanded[key];
            expandedGroups = nextExpanded;
        }
    }

    function removeFromHistory(id) {
        const ref = _notifRefs[id];
        delete _notifRefs[id];
        dismissPopup(id);

        const next = [];
        let removedKey = "";
        for (let i = 0; i < history.length; i++) {
            if (history[i].id !== id)
                next.push(history[i]);
            else
                removedKey = groupKey(history[i]);
        }
        history = next;

        if (removedKey.length > 0) {
            let stillPresent = false;
            for (let j = 0; j < next.length; j++) {
                if (groupKey(next[j]) === removedKey) {
                    stillPresent = true;
                    break;
                }
            }
            if (!stillPresent && Object.prototype.hasOwnProperty.call(expandedGroups, removedKey)) {
                const nextExpanded = Object.assign({}, expandedGroups);
                delete nextExpanded[removedKey];
                expandedGroups = nextExpanded;
            }
        }

        if (ref && ref.dismiss)
            ref.dismiss();
    }

    function clearHistory() {
        const refs = _notifRefs;
        _notifRefs = ({});
        for (const key in refs) {
            const ref = refs[key];
            if (ref && ref.dismiss)
                ref.dismiss();
        }
        history = [];
        popups = [];
        expandedGroups = ({});
        unreadCount = 0;
    }

    function invokeAction(id, identifier) {
        const ref = _notifRefs[id];
        if (!ref || !ref.actions)
            return;
        const actions = ref.actions;
        for (let i = 0; i < actions.length; i++) {
            const action = actions[i];
            if (action && action.identifier === identifier) {
                action.invoke();
                dismissPopup(id);
                return;
            }
        }
    }

    function setPopupHovered(id, hovered) {
        const next = [];
        let changed = false;
        const nextHovered = !!hovered;
        for (let i = 0; i < popups.length; i++) {
            const popup = popups[i];
            if (popup.id === id && popup.hovered !== nextHovered) {
                const copy = _copyEntry(popup);
                copy.hovered = nextHovered;
                next.push(copy);
                changed = true;
            } else {
                next.push(popup);
            }
        }
        if (changed)
            popups = next;
    }

    function markAllRead() {
        const next = [];
        let changed = false;
        for (let i = 0; i < history.length; i++) {
            const entry = history[i];
            if (entry.read) {
                next.push(entry);
            } else {
                const copy = _copyEntry(entry);
                copy.read = true;
                next.push(copy);
                changed = true;
            }
        }
        if (changed)
            history = next;
        unreadCount = 0;
    }

    function relativeTime(timestampMs) {
        const ts = Number(timestampMs);
        if (isNaN(ts))
            return "now";
        const diff = Date.now() - ts;
        if (diff < 60000)
            return "now";
        const minutes = Math.floor(diff / 60000);
        if (minutes < 60)
            return minutes + "m";
        const hours = Math.floor(minutes / 60);
        if (hours < 24)
            return hours + "h";
        return Math.floor(hours / 24) + "d";
    }
}
