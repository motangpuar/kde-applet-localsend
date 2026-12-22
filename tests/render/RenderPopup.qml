import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.ksvg as KSvg
import "../qml" as Stub
import "../../plasmoid/io.github.localsend.plasmoid/contents/ui" as Widget

// Renders the popup with sample data to PNG files: `scripts/render-popup.sh <out-dir> [theme...]`.
// No colour is set here: the Plasma theme named in plasmarc draws the popup frame and the controls,
// the same way plasmashell does. Each shot sets a state, waits for layout, and grabs the frame.
Item {
    id: scene
    width: Kirigami.Units.gridUnit * 24
    height: Kirigami.Units.gridUnit * 28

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

    // The theme's popup background, as the panel draws it behind a widget's full representation.
    KSvg.FrameSvgItem {
        id: frame
        anchors.fill: parent
        imagePath: "dialogs/background"
    }

    Stub.StubApplet { id: applet }

    Widget.FullRepresentation {
        id: popup
        anchors.fill: parent
        anchors.leftMargin: frame.margins.left
        anchors.rightMargin: frame.margins.right
        anchors.topMargin: frame.margins.top
        anchors.bottomMargin: frame.margins.bottom
        applet: applet
    }

    readonly property real now: Date.now()

    function sample(withPrompt, withTransfers) {
        const t = scene.now
        return {
            "daemon": { "alias": "Workstation", "port": 53317 },
            "favorites": ["fp-phone"],
            "peers": [
                { "fingerprint": "fp-phone", "alias": "Hot Mushroom", "ip": "192.168.1.23", "port": 53317,
                  "deviceType": "mobile", "deviceModel": "Pixel 8" },
                { "fingerprint": "fp-laptop", "alias": "Strategic Pear", "ip": "192.168.1.41", "port": 53317,
                  "deviceType": "desktop", "deviceModel": "MacBook" },
                { "fingerprint": "fp-tv", "alias": "Living Room", "ip": "192.168.1.60", "port": 53317,
                  "deviceType": "tv", "deviceModel": "" }
            ],
            "prompts": withPrompt ? [{ "id": "p1", "peerAlias": "Strategic Pear", "peerIp": "192.168.1.41",
                                       "fileCount": 3, "bytesTotal": 18400000,
                                       "fileNames": ["holiday.jpg", "notes.pdf", "budget 2027.xlsx"] }] : [],
            "sessions": withTransfers ? [
                { "id": "s1", "direction": "send", "peer": "Hot Mushroom", "status": "running",
                  "bytesDone": 27800000, "bytesTotal": 67108864, "startedMs": t - 21000 },
                { "id": "s3", "direction": "send", "peer": "Strategic Pear", "status": "error",
                  "error": "upload rejected with HTTP 500", "bytesDone": 0, "bytesTotal": 900000,
                  "startedMs": t - 90000 }
            ] : [],
            "history": [
                { "id": "h1", "direction": "receive", "peer": "Hot Mushroom", "status": "done", "bytes": 2730,
                  "files": [{ "name": "meeting-notes.md", "size": 2730, "path": "/tmp/a" }],
                  "startedMs": t - 600000, "finishedMs": t - 596000 },
                { "id": "h2", "direction": "send", "peer": "Hot Mushroom", "status": "done", "bytes": 15712811,
                  "files": [{ "name": "birthday-video.mp4", "size": 15712811, "path": "/tmp/b" }],
                  "startedMs": t - 3600000, "finishedMs": t - 3595000 },
                { "id": "h3", "direction": "send", "peer": "Strategic Pear", "status": "error", "bytes": 0,
                  "error": "Declined on the other device",
                  "files": [{ "name": "payload.bin", "size": 67108864, "path": "/tmp/c" }],
                  "startedMs": t - 7200000, "finishedMs": t - 7180000 },
                { "id": "h4", "direction": "receive", "peer": "Strategic Pear", "status": "done", "bytes": 5400000,
                  "files": [{ "name": "IMG_2041.HEIC", "size": 1800000, "path": "/tmp/d" },
                            { "name": "IMG_2042.HEIC", "size": 1800000, "path": "/tmp/e" }],
                  "startedMs": t - 90000000, "finishedMs": t - 89990000 }
            ]
        }
    }

    // name, page, prompt, transfers, state
    readonly property var shots: [
        ["devices", "devices", true, true, ""],
        ["recent", "history", false, false, ""],
        ["empty", "devices", false, false, "empty"],
        ["off", "devices", false, false, "off"],
        ["firewall", "devices", false, false, "firewall"]
    ]
    property int shot: 0
    readonly property string outPrefix: Qt.application.arguments[Qt.application.arguments.length - 1]

    function apply(entry) {
        applet.networkEnabled = entry[4] !== "off"
        applet.daemonUp = entry[4] !== "off"
        applet.page = entry[1]
        applet.shownSnapshot = ({})
        const data = sample(entry[2], entry[3])
        if (entry[4] !== "") {
            data.peers = []
            data.sessions = []
            data.prompts = []
        }
        if (entry[4] === "firewall") {
            data.firewall = { "tool": "firewalld", "zone": "public", "known": true, "blocked": true,
                              "missing": ["53317/udp", "53317/tcp"], "settings": true }
        }
        applet.applySnapshot(data)
    }

    Timer {
        id: step
        interval: 600
        onTriggered: {
            const entry = scene.shots[scene.shot]
            scene.grabToImage(result => {
                const path = scene.outPrefix + "-" + entry[0] + ".png"
                console.warn(result.saveToFile(path) ? "wrote " + path : "FAILED " + path)
                scene.shot += 1
                if (scene.shot < scene.shots.length) {
                    scene.apply(scene.shots[scene.shot])
                    step.restart()
                } else {
                    Qt.quit()
                }
            })
        }
    }

    Component.onCompleted: {
        apply(shots[0])
        step.start()
    }
}
