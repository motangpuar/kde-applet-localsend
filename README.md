# LocalSend for KDE Plasma 6

Send and receive files on your local network from the Plasma panel. The widget ships its own backend, a
headless Python daemon that speaks the LocalSend v2 protocol, so it works on its own and alongside the
LocalSend apps already on your network.

- No app to keep open, no systemd unit, no D-Bus, no compiler at run time.
- Protocol `2.2`, interoperating with the official Android, iOS, Windows and macOS clients.
- Plasma 6 and `python3` 3.11 or newer. Nothing else.
- Everything the widget creates lives in your home directory, so removing the widget removes it all.

![The popup in Breeze light, Devices tab, and Breeze dark, Recent tab](docs/popup-preview.png)

## Install

From a release archive:

```bash
kpackagetool6 --type Plasma/Applet --install io.github.localsend.plasmoid-0.4.1.plasmoid
kpackagetool6 --type Plasma/Applet --upgrade io.github.localsend.plasmoid-0.4.1.plasmoid   # later versions
```

Without a terminal: right click the panel, **Add Widgets**, **Get New Widgets**, **Install Widget From
Local File**, and pick the `.plasmoid` file. Plasma does not need a restart for a first install.

From a clone:

```bash
./scripts/install.sh
```

Then right click the panel or desktop, **Add Widgets**, and pick **LocalSend**. To remove:

```bash
./scripts/uninstall.sh            # keep config and received files
./scripts/uninstall.sh --purge    # remove those too
```

### Firewall

Other devices find this PC through UDP port 53317 and mDNS on UDP port 5353, and send files to TCP
port 53317. A firewall that blocks these ports hides the PC from phones, even when the PC can still
see them.

The widget checks the firewall at startup, on network changes, on refresh, and every two minutes.
It reads firewalld's runtime rules without administrator privileges. The Devices tab skips the warning
if the network zone or any one active source allows both UDP discovery and the current TCP transfer
port. This includes source-based zones and simple `accept` rich rules for a source. Other devices
outside that source may still be blocked.

**Close** dismisses the warning across refreshes until the zone or missing ports change, the warning
clears, or the widget reloads. **Allow…** opens the missing ports for the entire network zone after
Plasma asks for the administrator password. **Firewall Settings** opens the Firewall page in System
Settings. Closing the warning leaves firewall rules unchanged.

![The firewall warning in Breeze light and Breeze dark](docs/popup-firewall.png)

ufw keeps its rules readable by root only, so with ufw on the widget cannot tell whether the ports are
open. It shows a softer hint, and only while no device is found. To open the ports by hand:

| Firewall | Allow LocalSend |
|---|---|
| firewalld (Fedora, openSUSE) | `sudo firewall-cmd --permanent --add-port=53317/tcp --add-port=53317/udp --add-service=mdns`, then `sudo firewall-cmd --reload` |
| ufw (Ubuntu, Linux Mint), when enabled | `sudo ufw allow 53317` and `sudo ufw allow 5353/udp` |
| Plasma | System Settings, **Firewall**, add rules for the same ports |

- Fedora Workstation's default zone already allows ports 1025 to 65535, so it needs no change.
- firewalld keeps rules per zone. If your Wi-Fi uses another zone (`firewall-cmd --get-active-zones`),
  add `--zone=<name>` to the commands.
- If the official LocalSend app runs on the same PC, the widget takes the next free TCP port, 53318 or
  higher. `ctl state` shows it; allow that port as well.

## Use

| Task | How |
|---|---|
| See devices on the network | open the popup, **Devices** tab; the list refreshes on its own |
| Send files | **Send Files…** on a device row and pick one or more files, or drop files on the row; the other device confirms |
| Receive files | **Accept** on the notification or in the popup; files land in `~/Downloads/LocalSend` |
| Open the download folder | folder button at the bottom right of the popup |
| Never prompt for your own phone | expand its row, **Trust This Device**, then turn on **Accept from trusted devices** at the bottom |
| Force a discovery round | refresh button in the popup header; it announces and queries mDNS |
| Devices missing from the list | the daemon also browses mDNS, which survives networks that drop announcements |
| Send while another transfer runs | it waits in the queue under **Transfers** |
| Stop a transfer | stop button on its row; a send still waiting for the other side to accept stops at once |
| Retry a failed transfer | retry button on the failed row; only the files that failed are sent again |
| Review transfers | **Recent** tab, grouped by day; keeps 90 days and at most 200 transfers |
| Open a received file | click its row in the Recent tab |
| Open the containing folder | right click a row, **Show in Folder**; the file is preselected in Dolphin |
| Clear the history | clear button in the header of the Recent tab, then confirm |
| Turn the backend off | **LocalSend** switch in the popup header; the daemon stops, the widget stays |
| Change the tray icon | widget settings, General tab: pick any installed icon, or load your own SVG or PNG |
| Silence notifications | widget settings, General tab |

The popup uses Plasma's own components, so it takes the look of the active Plasma theme. From left:
Breeze, Oxygen, Sweet, WhiteSur dark, ChromeOS.

![The Devices tab under five Plasma themes](docs/popup-themes.png)

![Icon at panel and dialog sizes](docs/icon-preview.png)

The tray icon shows a badge while transfers run and a spinner while the backend starts.

## Command line

The widget is a thin front end over a JSON control interface, and that interface is scriptable:

```bash
LS="sh ~/.local/share/plasma/plasmoids/io.github.localsend.plasmoid/contents/backend/manage.sh"
$LS ctl state                       # daemon, peers, sessions, prompts, history
$LS ctl peers                       # discovered devices
$LS ctl scan                        # announce now
$LS ctl send <fingerprint> FILE...  # start an outgoing transfer
$LS ctl respond <prompt-id> accept  # answer an incoming offer
$LS ctl cancel <session-id>         # abort a transfer
$LS ctl favorite <fingerprint> on   # trust a device
$LS ctl history | clear-history
$LS ctl shutdown
$LS ensure | stop | restart         # daemon lifecycle
$LS query-enabled                   # LOCALSEND_ENABLED or LOCALSEND_DISABLED
```

`$LS ctl state` is the one to remember: it answers everything the popup shows. The full verb list and
the JSON shapes are in [docs/dev.md](docs/dev.md#control-plane).

## Where things go

| Path | Contents |
|---|---|
| `~/Downloads/LocalSend` | received files, configurable in the widget settings |
| `~/.config/localsendd/` | `config.json`, `history.json`, TLS `cert.pem` and `key.pem` |
| `~/.local/share/localsend-applet/` | staged daemon, marker file for the master switch |
| `~/.cache/localsend-applet/` | `daemon.log` |
| `$XDG_RUNTIME_DIR/localsend-applet/` | control socket, lock and pid, gone after logout |

## Troubleshooting

| Symptom | Check |
|---|---|
| Widget greyed out, no devices | `$LS ctl state`; is the master switch on (`$LS query-enabled`)? |
| Backend will not start | read `~/.cache/localsend-applet/daemon.log`, then `$LS restart` |
| Duplicate daemons | `pgrep -af bin/localsendd`; the guards log why a second one exits |
| Phone cannot see the PC | same network? multicast allowed? see [Firewall](#firewall) |
| Transfer refused | the sender needs a PIN, or the prompt expired after 5 minutes |
| Start over | `./scripts/uninstall.sh --purge`, then install again |

Live log in a terminal: `journalctl --user -f | grep localsend`.

## What it does not do

- Text and clipboard messages from protocol v2.1. File transfers only.
- Dropping files onto the popup. Use the folder button or **Send…**.
- Two backends on one machine. They cannot discover each other, because the kernel load balances
  multicast between local sockets.

Planned: text and clipboard messages. See [CHANGELOG.md](CHANGELOG.md) for what shipped.

## Privacy

Discovery is multicast and mDNS inside your local network and transfers go directly from device to
device. No account, no cloud relay, no telemetry. The TLS certificate is generated on your machine on first start.

## Development

```bash
make ci        # lint, 11 unit tests, package build
make test      # tests only
make package   # build/io.github.localsend.plasmoid-<version>.plasmoid
./scripts/restart-plasma.sh   # reload plasmashell after reinstalling the widget
```

Architecture, the control plane contract, protocol scope, packaging internals, release steps and the
mistakes already paid for: [docs/dev.md](docs/dev.md). Release history: [CHANGELOG.md](CHANGELOG.md).
KDE Store listing text: [docs/kde-store.md](docs/kde-store.md).

## License

MIT, see [LICENSE](LICENSE).
