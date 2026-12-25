pragma ComponentBehavior: Bound

import QtQml
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.extras as PlasmaExtras

// The popup, built only from Plasma and Kirigami components so the active Plasma theme draws all of
// it: the heading strip, switches, buttons, list highlights, section headers and messages. The
// layout follows the Bluetooth and KDE Connect applets: a heading with the switch and the page tabs,
// a scrolling body, and a footer heading with the two settings people change from the tray.
// No colour, radius or font size is set here; spacing comes from Kirigami.Units.
PlasmaExtras.Representation {
    id: full
    required property var applet

    Layout.preferredWidth: Kirigami.Units.gridUnit * 24
    Layout.preferredHeight: Kirigami.Units.gridUnit * 28
    Layout.minimumWidth: Kirigami.Units.gridUnit * 18
    Layout.minimumHeight: Kirigami.Units.gridUnit * 18

    collapseMarginsHint: true

    // ---- data -----------------------------------------------------------------------------------

    // Trusted devices first, then by name.
    readonly property var orderedPeers: {
        const trusted = applet.favorites || []
        const list = (applet.peers || []).slice()
        list.sort((a, b) => {
            const left = trusted.indexOf(a.fingerprint) >= 0
            const right = trusted.indexOf(b.fingerprint) >= 0
            if (left !== right) {
                return left ? -1 : 1
            }
            return String(a.alias || "").toLowerCase() < String(b.alias || "").toLowerCase() ? -1 : 1
        })
        return list
    }

    readonly property var activeSessions: (applet.sessions || []).filter(s =>
        ["running", "negotiating", "waiting", "queued", "error"].indexOf(s.status) >= 0)

    readonly property var historyRows: applet.history || []
    readonly property bool hasTrusted: (applet.favorites || []).length > 0
    readonly property bool onDevices: applet.page !== "history"
    readonly property bool running: applet.networkEnabled && applet.daemonUp
    property bool confirmClear: false
    property var menuPaths: []

    function deviceIcon(deviceType) {
        if (deviceType === "mobile") return "smartphone"
        if (deviceType === "tv") return "video-television"
        if (deviceType === "headless") return "network-server"
        return "computer"
    }

    function peerSubtitle(peer) {
        const parts = []
        if (applet.isFavorite(peer.fingerprint)) {
            parts.push(i18n("Trusted"))
        }
        if (String(peer.deviceModel || "").length > 0) {
            parts.push(peer.deviceModel)
        }
        parts.push(peer.ip)
        return parts.join(" · ")
    }

    function sessionTitle(s) {
        const peer = s.peer || i18n("unknown device")
        if (s.status === "error") {
            return s.direction === "send" ? i18n("Couldn't send to %1", peer) : i18n("Couldn't receive from %1", peer)
        }
        return s.direction === "send" ? i18n("Sending to %1", peer) : i18n("Receiving from %1", peer)
    }

    function sessionSubtitle(s) {
        if (s.status === "error") {
            return s.error || i18n("The transfer failed.")
        }
        if (s.status === "queued") {
            return i18n("Waiting for the current transfer")
        }
        if (s.status === "negotiating" || s.status === "waiting") {
            return s.direction === "send" ? i18n("Waiting for %1 to accept…", s.peer || i18n("the device"))
                                          : i18n("Preparing…")
        }
        const done = Number(s.bytesDone) || 0
        const elapsed = Math.max(0.5, (Date.now() - Number(s.startedMs || 0)) / 1000)
        const rate = applet.formatRate(done / elapsed)
        const text = i18n("%1 of %2", applet.formatBytes(done), applet.formatBytes(s.bytesTotal || 0))
        return rate.length > 0 ? text + " · " + rate : text
    }

    function entryPaths(entry) {
        const out = []
        for (const f of (entry && entry.files) || []) {
            const path = String((f && f.path) || "")
            if (path.length > 0) {
                out.push(path)
            }
        }
        return out
    }

    /// One file opens; several are shown together in the file manager.
    function openEntry(entry) {
        const paths = full.entryPaths(entry)
        if (paths.length === 1) {
            applet.openPath(paths[0])
        } else if (paths.length > 1) {
            applet.revealPaths(paths)
        }
    }

    function entryTitle(entry) {
        const files = entry.files || []
        const first = files.length > 0 ? String(files[0].name || "") : i18n("Transfer")
        return files.length > 1 ? i18np("%2 and 1 more", "%2 and %1 more", files.length - 1, first) : first
    }

    function entrySubtitle(entry) {
        const peer = entry.peer || i18n("unknown device")
        if (entry.status !== "done") {
            const why = entry.error || (entry.status === "declined" ? i18n("Declined")
                                      : entry.status === "cancelled" ? i18n("Cancelled")
                                      : entry.status === "timed out" ? i18n("No answer") : i18n("Failed"))
            return entry.direction === "send" ? i18n("To %1 · %2", peer, why) : i18n("From %1 · %2", peer, why)
        }
        const size = applet.formatBytes(entry.bytes || 0)
        return entry.direction === "send" ? i18n("To %1 · %2", peer, size) : i18n("From %1 · %2", peer, size)
    }

    function stampOf(entry) {
        return Number((entry && (entry.finishedMs || entry.startedMs)) || 0)
    }

    function showFileMenu(paths, item, position) {
        const list = (paths || []).filter(p => String(p || "").length > 0)
        if (list.length === 0) {
            return
        }
        full.menuPaths = list
        const at = item.mapToItem(full, position.x, position.y)
        fileMenu.popup(full, at.x, at.y)
    }

    // ---- heading: switch, status, scan, and the page tabs ---------------------------------------
    header: PlasmaExtras.PlasmoidHeading {
        contentItem: ColumnLayout {
            spacing: Kirigami.Units.smallSpacing

            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.smallSpacing

                PlasmaComponents3.Switch {
                    id: masterSwitch
                    objectName: "masterSwitch"
                    text: i18n("LocalSend")
                    onToggled: {
                        if (checked !== applet.networkEnabled) {
                            applet.setNetworkEnabled(checked)
                        }
                    }
                    Binding {
                        target: masterSwitch
                        property: "checked"
                        value: applet.networkEnabled
                        restoreMode: Binding.RestoreNone
                    }
                }

                PlasmaExtras.DescriptiveLabel {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    horizontalAlignment: Text.AlignRight
                    text: !applet.networkEnabled ? ""
                        : applet.startingUp ? i18n("Starting…")
                        : applet.daemonUp ? i18n("Visible as %1", applet.daemon.alias || i18n("this device"))
                        : ""
                }

                PlasmaComponents3.ToolButton {
                    visible: full.running && full.onDevices
                    enabled: !applet.scanning
                    text: i18n("Scan for devices")
                    display: QQC2.AbstractButton.IconOnly
                    icon.name: "view-refresh"
                    onClicked: applet.scanForPeers()
                    PlasmaComponents3.ToolTip.text: text
                    PlasmaComponents3.ToolTip.visible: hovered
                    PlasmaComponents3.ToolTip.delay: Kirigami.Units.toolTipDelay
                    PlasmaComponents3.BusyIndicator {
                        anchors.fill: parent
                        visible: applet.scanning
                        running: visible
                    }
                }

                PlasmaComponents3.ToolButton {
                    objectName: "clearButton"
                    visible: full.running && !full.onDevices && full.historyRows.length > 0
                    text: i18n("Clear history…")
                    display: QQC2.AbstractButton.IconOnly
                    icon.name: "edit-clear-history"
                    onClicked: full.confirmClear = true
                    PlasmaComponents3.ToolTip.text: text
                    PlasmaComponents3.ToolTip.visible: hovered
                    PlasmaComponents3.ToolTip.delay: Kirigami.Units.toolTipDelay
                }
            }

            PlasmaComponents3.TabBar {
                id: tabs
                Layout.fillWidth: true
                visible: full.running
                currentIndex: full.onDevices ? 0 : 1
                onCurrentIndexChanged: {
                    applet.page = currentIndex === 1 ? "history" : "devices"
                    // Clicking breaks the binding; restore it so page changes from main.qml steer the tabs.
                    currentIndex = Qt.binding(() => full.onDevices ? 0 : 1)
                }
                PlasmaComponents3.TabButton {
                    text: i18n("Devices")
                    icon.name: "network-wireless"
                }
                PlasmaComponents3.TabButton {
                    text: i18n("Recent")
                    icon.name: "document-open-recent"
                }
            }
        }
    }

    // ---- footer: the two settings people change from the tray -----------------------------------
    footer: PlasmaExtras.PlasmoidHeading {
        position: PlasmaComponents3.ToolBar.Footer
        visible: full.running
        contentItem: RowLayout {
            spacing: Kirigami.Units.smallSpacing

            PlasmaComponents3.Switch {
                id: autoAcceptSwitch
                objectName: "autoAcceptSwitch"
                Layout.fillWidth: true
                text: i18n("Accept from trusted devices")
                enabled: full.hasTrusted
                onToggled: {
                    if (checked !== applet.autoAccept) {
                        applet.setAutoAccept(checked)
                    }
                }
                Binding {
                    target: autoAcceptSwitch
                    property: "checked"
                    value: applet.autoAccept
                    restoreMode: Binding.RestoreNone
                }
                PlasmaComponents3.ToolTip.text: full.hasTrusted
                    ? i18n("Transfers from trusted devices start without asking")
                    : i18n("Trust a device first: expand it in the Devices list")
                PlasmaComponents3.ToolTip.visible: hovered
                PlasmaComponents3.ToolTip.delay: Kirigami.Units.toolTipDelay
            }

            PlasmaComponents3.ToolButton {
                text: i18n("Open download folder")
                display: QQC2.AbstractButton.IconOnly
                icon.name: "folder-download"
                onClicked: applet.openDownloadDir()
                PlasmaComponents3.ToolTip.text: text
                PlasmaComponents3.ToolTip.visible: hovered
                PlasmaComponents3.ToolTip.delay: Kirigami.Units.toolTipDelay
            }
        }
    }

    // ---- body -------------------------------------------------------------------------------------
    contentItem: PlasmaComponents3.ScrollView {
        id: scroll

        PlasmaComponents3.ScrollBar.horizontal.policy: PlasmaComponents3.ScrollBar.AlwaysOff

        Flickable {
            id: body
            contentWidth: width
            contentHeight: bodyColumn.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            clip: true

            // Files dropped outside a device row go to the only device, if there is exactly one.
            DropArea {
                width: body.width
                height: Math.max(body.height, body.contentHeight)
                onDropped: (drop) => {
                    if (drop.hasUrls && full.orderedPeers.length === 1) {
                        applet.sendPaths(full.orderedPeers[0].fingerprint, drop.urls)
                    }
                }
            }

            ColumnLayout {
                id: bodyColumn
                width: body.width
                spacing: Kirigami.Units.smallSpacing

                Item { implicitHeight: Kirigami.Units.smallSpacing }

                // ---- off, starting, unreachable ----
                // Fills the rest of the view; the message sits in its centre, as in Plasma's own applets.
                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.floor(Math.max(Kirigami.Units.gridUnit * 10, scroll.availableHeight - y))
                    visible: !full.running
                    PlasmaExtras.PlaceholderMessage {
                        anchors.centerIn: parent
                        width: parent.width - Kirigami.Units.gridUnit * 2
                        iconName: !applet.networkEnabled ? "network-disconnect"
                                : applet.startingUp ? "network-connect" : "network-offline"
                        text: !applet.networkEnabled ? i18n("LocalSend is off")
                            : applet.startingUp ? i18n("Starting…")
                            : i18n("Can't reach the background service")
                        explanation: !applet.networkEnabled ? i18n("Turn it on to see nearby devices and receive files.")
                                   : applet.startingUp ? "" : applet.lastError
                        helpfulAction: applet.startingUp ? null : powerAction
                        Kirigami.Action {
                            id: powerAction
                            icon.name: applet.networkEnabled ? "view-refresh" : "system-run"
                            text: applet.networkEnabled ? i18n("Try Again") : i18n("Turn On")
                            onTriggered: applet.networkEnabled ? applet.scanForPeers() : applet.setNetworkEnabled(true)
                        }
                    }
                }

                // ---- firewall ----
                // ufw keeps its rules root-only, so show its hint only while no device is found.
                Kirigami.InlineMessage {
                    id: firewallMessage
                    objectName: "firewallMessage"
                    readonly property var fw: applet.firewall || ({})
                    readonly property bool ufwHint: fw.tool === "ufw" && full.orderedPeers.length === 0
                    readonly property string warningKey: fw.blocked === true
                        ? fw.zone + ":" + (fw.missing || []).join(",") : ufwHint ? "ufw" : ""
                    Layout.fillWidth: true
                    Layout.margins: Kirigami.Units.smallSpacing
                    showCloseButton: !fw.fixing
                    // Kirigami closes by assigning visible = false. Restore the binding only for a new warning.
                    onWarningKeyChanged: visible = Qt.binding(() => full.running && full.onDevices && warningKey !== "")
                    type: fw.blocked === true ? Kirigami.MessageType.Warning : Kirigami.MessageType.Information
                    text: fw.fixing ? i18n("Waiting for the administrator password…")
                        : String(fw.error || "").length > 0 ? fw.error
                        : fw.blocked === true
                            ? i18n("The firewall in zone %1 may prevent other devices from finding this PC or sending files to it.", fw.zone)
                            : i18n("The ufw firewall is on. If other devices cannot find this PC, allow %1.", (fw.missing || []).join(", "))
                    actions: [
                        Kirigami.Action {
                            text: i18n("Allow…")
                            icon.name: "object-unlocked"
                            enabled: !firewallMessage.fw.fixing
                            onTriggered: applet.allowFirewall()
                        },
                        Kirigami.Action {
                            text: i18n("Firewall Settings")
                            icon.name: "preferences-security-firewall"
                            visible: firewallMessage.fw.settings === true
                            onTriggered: applet.openFirewallSettings()
                        }
                    ]
                }

                // ---- incoming offers ----
                Repeater {
                    model: full.running ? applet.prompts : []
                    delegate: Kirigami.InlineMessage {
                        id: offer
                        required property var modelData
                        objectName: "offer"
                        Layout.fillWidth: true
                        Layout.margins: Kirigami.Units.smallSpacing
                        visible: true
                        type: Kirigami.MessageType.Information
                        icon.name: "document-send"
                        text: i18np("<b>%2</b> wants to send you a file: %3 (%4)",
                                    "<b>%2</b> wants to send you %1 files: %3 (%4)",
                                    modelData.fileCount, modelData.peerAlias || modelData.peerIp,
                                    (modelData.fileNames || []).join(", "),
                                    applet.formatBytes(modelData.bytesTotal))
                        actions: [
                            Kirigami.Action {
                                text: i18n("Accept")
                                icon.name: "dialog-ok-apply"
                                onTriggered: applet.respond(offer.modelData.id, true)
                            },
                            Kirigami.Action {
                                text: i18n("Decline")
                                icon.name: "dialog-cancel"
                                onTriggered: applet.respond(offer.modelData.id, false)
                            }
                        ]
                    }
                }

                // ---- transfers ----
                PlasmaExtras.ListSectionHeader {
                    Layout.fillWidth: true
                    visible: full.running && full.activeSessions.length > 0
                    text: i18n("Transfers")
                }
                Repeater {
                    model: full.running ? full.activeSessions : []
                    delegate: ColumnLayout {
                        id: transfer
                        required property var modelData
                        readonly property bool failed: modelData.status === "error"
                        Layout.fillWidth: true
                        Layout.leftMargin: Kirigami.Units.largeSpacing
                        Layout.rightMargin: Kirigami.Units.smallSpacing
                        spacing: Kirigami.Units.smallSpacing

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Kirigami.Units.largeSpacing

                            Kirigami.Icon {
                                implicitWidth: Kirigami.Units.iconSizes.medium
                                implicitHeight: implicitWidth
                                source: transfer.failed ? "dialog-error"
                                      : transfer.modelData.direction === "send" ? "document-send" : "document-save"
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0
                                PlasmaComponents3.Label {
                                    Layout.fillWidth: true
                                    text: full.sessionTitle(transfer.modelData)
                                    elide: Text.ElideRight
                                }
                                PlasmaComponents3.Label {
                                    Layout.fillWidth: true
                                    text: full.sessionSubtitle(transfer.modelData)
                                    elide: Text.ElideRight
                                    wrapMode: transfer.failed ? Text.Wrap : Text.NoWrap
                                    maximumLineCount: 2
                                    opacity: transfer.failed ? 1 : 0.75
                                    color: transfer.failed ? Kirigami.Theme.negativeTextColor : Kirigami.Theme.textColor
                                }
                            }
                            PlasmaComponents3.ToolButton {
                                visible: transfer.failed && transfer.modelData.direction === "send"
                                text: i18n("Retry the failed files")
                                display: QQC2.AbstractButton.IconOnly
                                icon.name: "view-refresh"
                                onClicked: applet.retrySession(transfer.modelData.id)
                                PlasmaComponents3.ToolTip.text: text
                                PlasmaComponents3.ToolTip.visible: hovered
                                PlasmaComponents3.ToolTip.delay: Kirigami.Units.toolTipDelay
                            }
                            PlasmaComponents3.ToolButton {
                                // Active transfers can be stopped; a failed send can be dropped instead of retried.
                                visible: !transfer.failed || transfer.modelData.direction === "send"
                                text: transfer.failed ? i18n("Dismiss") : i18n("Cancel transfer")
                                display: QQC2.AbstractButton.IconOnly
                                icon.name: transfer.failed ? "edit-clear" : "process-stop"
                                onClicked: applet.cancelSession(transfer.modelData.id)
                                PlasmaComponents3.ToolTip.text: text
                                PlasmaComponents3.ToolTip.visible: hovered
                                PlasmaComponents3.ToolTip.delay: Kirigami.Units.toolTipDelay
                            }
                        }
                        PlasmaComponents3.ProgressBar {
                            Layout.fillWidth: true
                            visible: !transfer.failed
                            indeterminate: transfer.modelData.status !== "running"
                            from: 0
                            to: Math.max(1, Number(transfer.modelData.bytesTotal) || 1)
                            value: Number(transfer.modelData.bytesDone) || 0
                        }
                    }
                }

                // ---- devices ----
                PlasmaExtras.ListSectionHeader {
                    Layout.fillWidth: true
                    visible: full.running && full.onDevices && full.activeSessions.length > 0
                    text: i18n("Devices")
                }

                ListView {
                    id: peerList
                    objectName: "peerList"
                    Layout.fillWidth: true
                    Layout.preferredHeight: contentHeight
                    visible: full.running && full.onDevices && full.orderedPeers.length > 0
                    interactive: false
                    currentIndex: -1
                    model: full.orderedPeers
                    // A new model resets the current row to 0, which would paint the highlight.
                    onModelChanged: currentIndex = -1
                    highlight: PlasmaExtras.Highlight {}
                    highlightMoveDuration: Kirigami.Units.shortDuration
                    highlightResizeDuration: Kirigami.Units.shortDuration
                    keyNavigationEnabled: true

                    // Like a Bluetooth device: the row expands; Send is its main button, trust lives inside.
                    delegate: PlasmaExtras.ExpandableListItem {
                        id: peerItem
                        required property var modelData
                        // The base type's index is a plain property; take the row number from the model role.
                        required property var model
                        index: model.index
                        readonly property bool trusted: applet.isFavorite(modelData.fingerprint)
                        icon: full.deviceIcon(modelData.deviceType)
                        iconEmblem: trusted ? "emblem-favorite" : ""
                        title: modelData.alias || modelData.ip
                        subtitle: full.peerSubtitle(modelData)
                        defaultActionButtonAction: Kirigami.Action {
                            icon.name: "document-send"
                            text: i18n("Send Files…")
                            onTriggered: applet.sendTo(peerItem.modelData.fingerprint)
                        }
                        contextualActions: [
                            Kirigami.Action {
                                icon.name: peerItem.trusted ? "rating-unrated" : "rating"
                                text: peerItem.trusted ? i18n("Stop Trusting") : i18n("Trust This Device")
                                onTriggered: applet.toggleFavorite(peerItem.modelData.fingerprint)
                            }
                        ]

                        // Dropped files go to this device; the theme's highlight marks the target.
                        DropArea {
                            anchors.fill: parent
                            onEntered: peerList.currentIndex = peerItem.index
                            onExited: if (peerList.currentIndex === peerItem.index) peerList.currentIndex = -1
                            onDropped: (drop) => {
                                if (drop.hasUrls) {
                                    applet.sendPaths(peerItem.modelData.fingerprint, drop.urls)
                                    drop.accept()
                                }
                            }
                        }
                    }
                }

                // Fills the rest of the view; the message sits in its centre, as in Plasma's own applets.
                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.floor(Math.max(Kirigami.Units.gridUnit * 10, scroll.availableHeight - y))
                    visible: full.running && full.onDevices && full.orderedPeers.length === 0
                    PlasmaExtras.PlaceholderMessage {
                        anchors.centerIn: parent
                        width: parent.width - Kirigami.Units.gridUnit * 2
                        iconName: "network-wireless"
                        text: i18n("No devices found")
                        explanation: i18n("Open LocalSend on the other device and connect it to the same network.")
                        helpfulAction: Kirigami.Action {
                            icon.name: "view-refresh"
                            text: i18n("Scan Again")
                            onTriggered: applet.scanForPeers()
                        }
                    }
                }

                // ---- recent ----
                Kirigami.InlineMessage {
                    objectName: "confirmClear"
                    Layout.fillWidth: true
                    Layout.margins: Kirigami.Units.smallSpacing
                    visible: full.confirmClear && full.running && !full.onDevices
                    type: Kirigami.MessageType.Warning
                    text: i18np("Clear 1 transfer from the history? Received files stay in the download folder.",
                                "Clear all %1 transfers from the history? Received files stay in the download folder.",
                                full.historyRows.length)
                    actions: [
                        Kirigami.Action {
                            text: i18n("Clear")
                            icon.name: "edit-clear-history"
                            onTriggered: {
                                full.confirmClear = false
                                applet.clearHistory()
                            }
                        },
                        Kirigami.Action {
                            text: i18n("Cancel")
                            icon.name: "dialog-cancel"
                            onTriggered: full.confirmClear = false
                        }
                    ]
                }

                ListView {
                    id: historyList
                    objectName: "historyList"
                    Layout.fillWidth: true
                    Layout.preferredHeight: contentHeight
                    visible: full.running && !full.onDevices && full.historyRows.length > 0
                    interactive: false
                    model: full.historyRows
                    keyNavigationEnabled: true

                    // A section header names each day; rows are stock item delegates.
                    delegate: ColumnLayout {
                        id: entry
                        required property var modelData
                        required property int index
                        readonly property real stamp: full.stampOf(modelData)
                        readonly property bool startsDay: index === 0
                            || applet.dayKey(full.stampOf(full.historyRows[index - 1])) !== applet.dayKey(stamp)
                        readonly property bool failed: modelData.status !== "done"
                        readonly property var paths: full.entryPaths(modelData)

                        width: ListView.view.width
                        spacing: 0

                        PlasmaExtras.ListSectionHeader {
                            Layout.fillWidth: true
                            visible: entry.startsDay
                            text: applet.dayLabel(entry.stamp)
                        }

                        PlasmaComponents3.ItemDelegate {
                            id: historyRow
                            Layout.fillWidth: true
                            enabled: entry.paths.length > 0 || entry.failed
                            text: full.entryTitle(entry.modelData)
                            Accessible.description: full.entrySubtitle(entry.modelData)
                            onClicked: full.openEntry(entry.modelData)

                            contentItem: RowLayout {
                                spacing: Kirigami.Units.largeSpacing
                                Kirigami.Icon {
                                    implicitWidth: Kirigami.Units.iconSizes.medium
                                    implicitHeight: implicitWidth
                                    source: entry.failed ? "dialog-error"
                                          : entry.modelData.direction === "send" ? "document-send" : "document-save"
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 0
                                    PlasmaComponents3.Label {
                                        Layout.fillWidth: true
                                        text: historyRow.text
                                        elide: Text.ElideMiddle
                                    }
                                    PlasmaComponents3.Label {
                                        Layout.fillWidth: true
                                        text: historyRow.Accessible.description
                                        elide: Text.ElideRight
                                        opacity: entry.failed ? 1 : 0.75
                                        color: entry.failed ? Kirigami.Theme.negativeTextColor : Kirigami.Theme.textColor
                                    }
                                }
                                PlasmaExtras.DescriptiveLabel {
                                    text: applet.formatClock(entry.stamp)
                                }
                            }

                            TapHandler {
                                acceptedButtons: Qt.RightButton
                                onTapped: (point) => full.showFileMenu(entry.paths, historyRow, point.position)
                            }
                        }
                    }
                }

                // Fills the rest of the view; the message sits in its centre, as in Plasma's own applets.
                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.floor(Math.max(Kirigami.Units.gridUnit * 10, scroll.availableHeight - y))
                    visible: full.running && !full.onDevices && full.historyRows.length === 0
                    PlasmaExtras.PlaceholderMessage {
                        anchors.centerIn: parent
                        width: parent.width - Kirigami.Units.gridUnit * 2
                        iconName: "document-open-recent"
                        text: i18n("No recent transfers")
                        explanation: i18n("Files you send and receive appear here.")
                    }
                }
            }
        }
    }

    // One menu, re-targeted on open: a Menu per delegate would leak items.
    PlasmaComponents3.Menu {
        id: fileMenu
        PlasmaComponents3.MenuItem {
            icon.name: "document-open"
            text: i18n("Open")
            enabled: full.menuPaths.length === 1
            onTriggered: applet.openPath(full.menuPaths[0])
        }
        PlasmaComponents3.MenuItem {
            icon.name: "folder-open"
            text: i18n("Show in Folder")
            onTriggered: applet.revealPaths(full.menuPaths)
        }
    }
}
