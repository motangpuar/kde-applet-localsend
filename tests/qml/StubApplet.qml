import QtQuick
import "../../plasmoid/io.github.localsend.plasmoid/contents/ui/Snapshot.js" as Snapshot

// Stands in for the root of main.qml: holds the state the popup reads and records the calls it makes.
QtObject {
    id: applet

    property var calls: []
    function log(name, value) { calls = calls.concat([value === undefined ? name : name + ":" + value]) }

    property bool daemonUp: true
    property bool startingUp: false
    property bool scanning: false
    property bool networkEnabled: true
    property bool autoAccept: false
    property bool expanded: true
    property string lastError: ""
    property string page: "devices"
    property var daemon: ({ "alias": "Workstation", "port": 53317 })
    property var peers: []
    property var prompts: []
    property var sessions: []
    property var history: []
    property var favorites: []
    property var firewall: ({})
    property var shownSnapshot: ({})
    property int peersAssigned: 0
    onPeersChanged: peersAssigned++

    // The same assignment main.qml makes.
    function applySnapshot(snapshot) {
        const changed = Snapshot.changedFields(shownSnapshot, snapshot)
        for (const key in changed)
            applet[key] = changed[key]
    }

    function isFavorite(fp) { return favorites.indexOf(fp) >= 0 }
    function formatBytes(n) {
        n = Number(n) || 0
        if (n < 1024) return n + " B"
        const units = ["KB", "MB", "GB"]
        let i = -1
        do { n /= 1024; ++i } while (n >= 1024 && i < units.length - 1)
        return (n >= 10 ? n.toFixed(0) : n.toFixed(1)) + " " + units[i]
    }
    function formatRate(bps) { return bps > 0 ? formatBytes(bps) + "/s" : "" }
    function formatDuration(ms) { return (ms / 1000).toFixed(1) + " s" }
    function formatClock(ms) { return Qt.formatTime(new Date(ms), "HH:mm") }
    function dayKey(ms) { return Qt.formatDate(new Date(ms), "yyyy-MM-dd") }
    function dayLabel(ms) {
        const key = dayKey(ms)
        const now = Date.now()
        if (key === dayKey(now)) return "Today"
        if (key === dayKey(now - 86400000)) return "Yesterday"
        return Qt.formatDate(new Date(ms), "ddd d MMM yyyy")
    }
    function toggleFavorite(fp) { log("toggleFavorite", fp) }
    function sendTo(fp) { log("sendTo", fp) }
    function sendPaths(fp, urls) { log("sendPaths", fp) }
    function scanForPeers() { log("scan") }
    function openDownloadDir() { log("openDownloadDir") }
    function openPath(p) { log("openPath", p) }
    function revealPaths(p) { log("revealPaths", p.length) }
    function retrySession(id) { log("retry", id) }
    function cancelSession(id) { log("cancel", id) }
    function allowFirewall() { log("allowFirewall") }
    function openFirewallSettings() { log("openFirewallSettings") }
    function clearHistory() { log("clearHistory") }
    function respond(id, accept) { log("respond", id + "=" + accept) }
    function setNetworkEnabled(on) { log("setNetworkEnabled", on); networkEnabled = on }
    function setAutoAccept(on) { log("setAutoAccept", on); autoAccept = on }
    function openSettings() { log("openSettings") }
}
