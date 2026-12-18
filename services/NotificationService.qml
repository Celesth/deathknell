pragma Singleton

import Quickshell
import Quickshell.Services.Notifications
import QtQuick
import qs.services

// Notification centre + toast queue. NotificationServer (declared in
// shell.qml) hands every new notification to receive(); tracked notifications
// stay in `items` until dismissed or cleared, so the panel doubles as history.
Singleton {
    id: root

    // Newest first. Entries are plain objects so the UI keeps working after
    // the underlying notification object has been closed.
    property var items: []
    // Toasts currently on screen; each has an `expiresAt` timestamp.
    property var toasts: []
    property int unread: 0

    readonly property bool dnd: Config.notifications.dnd === true
    readonly property int count: root.items.length
    readonly property int maxHistory: Math.max(5, Number(Config.notifications.maxHistory) || 40)
    readonly property int toastTimeout: Math.max(1, Number(Config.notifications.toastTimeout) || 5)

    function actionList(notification) {
        const out = [];
        const actions = notification.actions;
        if (!actions)
            return out;
        for (let i = 0; i < actions.length; i++) {
            const a = actions[i];
            if (!a)
                continue;
            out.push({ text: a.text || "Open", identifier: a.identifier || "", action: a });
        }
        return out;
    }

    function receive(notification) {
        if (!notification)
            return;

        // After a shell reload the server re-emits tracked notifications.
        // Record them again, but don't toast or bump the badge.
        const restored = notification.lastGeneration === true;

        const entry = {
            key: String(notification.id) + "-" + Date.now() + "-"
                + Math.random().toString(36).slice(2, 7),
            id: notification.id,
            appName: notification.appName || "Notification",
            appIcon: notification.appIcon || "",
            summary: notification.summary || "",
            body: notification.body || "",
            urgency: notification.urgency,
            time: new Date(),
            notification: notification,
            actions: root.actionList(notification)
        };

        // A replaces_id update reuses the notification id: replace, don't stack.
        let list = root.items.filter(e => !(e.id === entry.id && e.appName === entry.appName));
        list.unshift(entry);
        if (list.length > root.maxHistory)
            list = list.slice(0, root.maxHistory);
        root.items = list;

        if (notification.transient === true) {
            // Transient notifications (volume OSDs, etc.) are meant to vanish
            // and stay out of the centre.
            notification.tracked = false;
            if (!restored && !root.dnd)
                root.pushToast(entry);
            return;
        }

        notification.tracked = true;
        if (!restored)
            root.unread += 1;
        if (!restored && (!root.dnd || notification.urgency === NotificationUrgency.Critical))
            root.pushToast(entry);
    }

    function pushToast(entry) {
        const toast = {
            key: entry.key,
            id: entry.id,
            appName: entry.appName,
            appIcon: entry.appIcon,
            summary: entry.summary,
            body: entry.body,
            urgency: entry.urgency,
            time: entry.time,
            notification: entry.notification,
            expiresAt: Date.now() + root.toastTimeout * 1000
        };
        root.toasts = [toast]
            .concat(root.toasts.filter(t => t.key !== toast.key))
            .slice(0, 3);
    }

    function pruneToasts() {
        const now = Date.now();
        const kept = root.toasts.filter(t => t.expiresAt > now);
        if (kept.length !== root.toasts.length)
            root.toasts = kept;
    }

    function dismiss(key) {
        const entry = root.items.find(e => e.key === key);
        if (entry) {
            root.items = root.items.filter(e => e.key !== key);
            try {
                entry.notification.dismiss();
            } catch (e) {
                // The notification may already have expired on the bus.
            }
        }
        root.toasts = root.toasts.filter(t => t.key !== key);
    }

    function dismissToast(key) {
        root.toasts = root.toasts.filter(t => t.key !== key);
    }

    function clear() {
        const list = root.items;
        root.items = [];
        root.toasts = [];
        root.unread = 0;
        for (let i = 0; i < list.length; i++) {
            try {
                list[i].notification.dismiss();
            } catch (e) {
                // Already gone.
            }
        }
    }

    function markRead() {
        root.unread = 0;
    }

    function setDnd(value) {
        Config.set("notifications.dnd", value === true);
        return root.dnd;
    }

    function toggleDnd() {
        return root.setDnd(!root.dnd);
    }

    function status() {
        return JSON.stringify({
            count: root.count,
            unread: root.unread,
            dnd: root.dnd,
            toasts: root.toasts.length
        });
    }

    Timer {
        interval: 250
        repeat: true
        running: root.toasts.length > 0
        onTriggered: root.pruneToasts()
    }
}
