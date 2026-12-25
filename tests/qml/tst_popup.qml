import QtQuick
import QtTest
import "../../plasmoid/io.github.localsend.plasmoid/contents/ui" as Widget
import "../../plasmoid/io.github.localsend.plasmoid/contents/ui/Snapshot.js" as Snapshot

// Loads the real popup with StubApplet standing in for the root of main.qml.
Item {
    id: scene
    width: 480
    height: 1000

    // Plasma provides these; components find them through the parent context.
    function i18n(text) {
        for (var i = 1; i < arguments.length; ++i)
            text = text.replace("%" + i, arguments[i])
        return text
    }
    function i18np(one, many, count) {
        const args = [count === 1 ? one : many]
        for (var i = 2; i < arguments.length; ++i)
            args.push(arguments[i])
        return i18n.apply(null, args)
    }

    StubApplet { id: applet }

    function snapshot() {
        return {
            "daemon": { "alias": "test", "port": 53317 },
            "peers": [{ "fingerprint": "fp1", "alias": "Phone", "ip": "10.0.0.2", "port": 53317,
                        "deviceType": "mobile" }],
            "sessions": [{ "id": "s1", "direction": "send", "peer": "Phone", "status": "error",
                           "error": "upload rejected", "bytesDone": 0, "bytesTotal": 10 },
                         { "id": "s2", "direction": "send", "peer": "Phone", "status": "running",
                           "bytesDone": 5, "bytesTotal": 10, "startedMs": 0 }],
            "history": [{ "id": "h1", "direction": "receive", "peer": "Phone", "status": "done",
                          "bytes": 3, "files": [{ "name": "a b.txt", "size": 3, "path": "/tmp/a b.txt" }],
                          "startedMs": 0, "finishedMs": 1 }],
            "prompts": [{ "id": "p1", "peerAlias": "Phone", "peerIp": "10.0.0.2", "fileCount": 2,
                          "bytesTotal": 20, "fileNames": ["x", "y"] }],
            "favorites": ["fp1"]
        }
    }

    Widget.FullRepresentation {
        id: popup
        anchors.fill: parent
        applet: applet
    }

    TestCase {
        name: "Popup"
        when: windowShown

        function init() {
            applet.page = "devices"
            applet.networkEnabled = true
            applet.daemonUp = true
            applet.calls = []
            applet.firewall = ({})
            applet.shownSnapshot = ({})
            applet.applySnapshot(scene.snapshot())
            wait(50)
        }

        function walk(item, test, out) {
            if (test(item))
                out.push(item)
            const kids = item.children || []
            for (let i = 0; i < kids.length; ++i)
                walk(kids[i], test, out)
            for (const slot of ["contentItem", "header", "footer"]) {
                const extra = item[slot]
                if (extra && extra !== item && kids.indexOf(extra) < 0 && typeof extra === "object" && extra.children !== undefined)
                    walk(extra, test, out)
            }
            return out
        }

        function find(name) {
            return walk(popup, i => i.objectName === name, [])[0] || null
        }

        function visibleTree(item) {
            for (let it = item; it; it = it.parent)
                if (!it.visible)
                    return false
            return true
        }

        // Every visible button with an icon. A button without `text` has no accessible name.
        function iconButtons() {
            return walk(popup, i => i.icon !== undefined && i.display !== undefined && i.icon !== null
                                    && i.icon.name !== undefined && i.icon.name !== "" && visibleTree(i), [])
        }

        // Ours, which show only the icon; Plasma's own list buttons are left to Plasma.
        readonly property var iconOnly: ["view-refresh", "edit-clear-history", "process-stop", "edit-clear",
                                         "folder-download"]

        function checkNames(page) {
            applet.page = page
            wait(50)
            const buttons = iconButtons()
            verify(buttons.length > 0, page + ": no buttons with an icon found")
            for (const button of buttons) {
                verify(String(button.text).length > 0, page + ": " + button.icon.name + " has no name")
                if (iconOnly.indexOf(button.icon.name) >= 0)
                    compare(button.display, 0 /* IconOnly */, page + ": " + button.icon.name + " shows its text")
            }
            return buttons.map(b => b.icon.name)
        }

        function test_iconButtonsAreNamed() {
            const devices = checkNames("devices")
            for (const icon of ["view-refresh", "process-stop", "edit-clear", "folder-download"])
                verify(devices.indexOf(icon) >= 0, "devices: missing " + icon + " in " + devices)
            const recent = checkNames("history")
            verify(recent.indexOf("edit-clear-history") >= 0, "recent: missing clear in " + recent)
        }

        function test_cancelShowsOnRunningAndFailedSends() {
            const names = iconButtons().filter(b => ["process-stop", "edit-clear"].indexOf(b.icon.name) >= 0)
                                       .map(b => b.text)
            compare(names.sort(), ["Cancel transfer", "Dismiss"])
        }

        function test_stopAndDismissReachTheDaemon() {
            const stop = iconButtons().find(b => b.text === "Cancel transfer")
            mouseClick(stop)
            verify(applet.calls.indexOf("cancel:s2") >= 0, "calls: " + applet.calls)
            const dismiss = iconButtons().find(b => b.text === "Dismiss")
            mouseClick(dismiss)
            verify(applet.calls.indexOf("cancel:s1") >= 0, "calls: " + applet.calls)
        }

        function blocked() {
            return { "tool": "firewalld", "zone": "public", "known": true, "blocked": true,
                     "missing": ["53317/udp", "53317/tcp"], "settings": true }
        }

        function test_firewallWarningShowsWhenBlocked() {
            applet.firewall = blocked()
            wait(50)
            const message = find("firewallMessage")
            verify(message.visible, "no warning for a blocked firewall")
            verify(message.text.indexOf("public") >= 0, message.text)
            message.actions[0].trigger()
            message.actions[1].trigger()
            compare(applet.calls.filter(c => c.indexOf("Firewall") >= 0), ["allowFirewall", "openFirewallSettings"])
        }

        function test_firewallWarningHiddenWhenOpen() {
            applet.firewall = { "tool": "firewalld", "zone": "FedoraWorkstation", "known": true,
                                "blocked": false, "missing": [], "settings": true }
            wait(50)
            verify(!find("firewallMessage").visible, "warning shown for an open firewall")
        }

        function test_closeFirewallWarning() {
            applet.firewall = blocked()
            const message = find("firewallMessage")
            tryCompare(message, "visible", true)
            waitForRendering(message)
            const close = walk(message, b => b.icon && b.icon.name === "dialog-close", [])[0]
            verify(close && close.text.length > 0)
            mouseClick(close)
            tryCompare(message, "visible", false)
            compare(applet.calls, [])

            applet.firewall = Object.assign(blocked(), {checkedMs: 42})
            applet.page = "history"
            applet.page = "devices"
            verify(!message.visible, "refresh or tab change reopened the warning")
            applet.firewall = Object.assign(blocked(), {zone: "work"})
            tryCompare(message, "visible", true)
            applet.firewall = ({})
            tryCompare(message, "visible", false)
            applet.firewall = blocked()
            tryCompare(message, "visible", true)
        }

        function test_firewallFixInProgressDisablesAllow() {
            const fw = blocked()
            fw.fixing = true
            applet.firewall = fw
            wait(50)
            const message = find("firewallMessage")
            verify(message.text.indexOf("password") >= 0, message.text)
            verify(!message.actions[0].enabled, "Allow stays enabled while waiting for approval")
        }

        function test_ufwHintOnlyWithoutDevices() {
            applet.firewall = { "tool": "ufw", "known": false, "blocked": false,
                                "missing": ["53317/udp", "53317/tcp", "5353/udp"], "settings": false }
            wait(50)
            verify(!find("firewallMessage").visible, "ufw hint shown while devices are found")
            const empty = scene.snapshot()
            empty.peers = []
            applet.applySnapshot(empty)
            wait(50)
            const message = find("firewallMessage")
            verify(message.visible, "no ufw hint with an empty device list")
            verify(!message.actions[1].visible, "settings action shown without the Firewall page")
        }

        function test_deviceSendAndTrustActions() {
            const row = find("peerList").itemAtIndex(0)
            compare(row.title, "Phone")
            row.defaultActionButtonAction.trigger()
            verify(applet.calls.indexOf("sendTo:fp1") >= 0, "calls: " + applet.calls)
            compare(row.contextualActions[0].text, "Stop Trusting")
            row.contextualActions[0].trigger()
            verify(applet.calls.indexOf("toggleFavorite:fp1") >= 0, "calls: " + applet.calls)
        }

        function test_noDeviceStartsHighlighted() {
            compare(find("peerList").currentIndex, -1)
        }

        function test_acceptAnswersTheOffer() {
            const offer = find("offer")
            compare(offer.actions[0].text, "Accept")
            offer.actions[0].trigger()
            verify(applet.calls.indexOf("respond:p1=true") >= 0, "calls: " + applet.calls)
        }

        function test_masterSwitchTurnsOff() {
            mouseClick(find("masterSwitch"))
            verify(applet.calls.indexOf("setNetworkEnabled:false") >= 0, "calls: " + applet.calls)
        }

        function test_clearAsksFirst() {
            applet.page = "history"
            wait(50)
            mouseClick(find("clearButton"))
            wait(50)
            const confirm = find("confirmClear")
            verify(confirm.visible, "no confirmation shown")
            compare(applet.calls.indexOf("clearHistory"), -1, "cleared without asking")
            confirm.actions[0].trigger()
            verify(applet.calls.indexOf("clearHistory") >= 0, "calls: " + applet.calls)
        }

        function test_unchangedSnapshotKeepsRows() {
            const list = find("peerList")
            verify(list !== null)
            const model = list.model
            const peers = applet.peers
            const assigned = applet.peersAssigned
            applet.applySnapshot(scene.snapshot())     // equal content, new objects
            wait(50)
            compare(applet.peersAssigned, assigned, "peers was reassigned for an unchanged snapshot")
            verify(applet.peers === peers)
            verify(list.model === model, "the device list got a new model")
        }

        function test_changedSnapshotUpdatesRows() {
            const next = scene.snapshot()
            next.peers[0].alias = "Tablet"
            applet.applySnapshot(next)
            wait(50)
            compare(find("peerList").itemAtIndex(0).title, "Tablet")
        }

        function test_changedFieldsReportsOnlyChanges() {
            const shown = {}
            const first = Snapshot.changedFields(shown, scene.snapshot())
            compare(Object.keys(first).sort(), Snapshot.FIELDS.slice().sort())
            compare(Object.keys(Snapshot.changedFields(shown, scene.snapshot())).length, 0)
            const next = scene.snapshot()
            next.history = []
            compare(Object.keys(Snapshot.changedFields(shown, next)), ["history"])
        }

        function test_missingFieldBecomesEmpty() {
            const shown = {}
            Snapshot.changedFields(shown, scene.snapshot())
            const changed = Snapshot.changedFields(shown, { "daemon": { "alias": "test", "port": 53317 } })
            compare(changed.peers, [])
            compare(changed.history, [])
            verify(changed.daemon === undefined)
        }
    }
}
