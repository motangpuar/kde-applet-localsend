# Changelog

Every released plasmoid version is listed here. Numbers follow Semantic Versioning and match the
archive name in the release assets.

## 0.4.1 - 2026-12-25

### Added

- **Close** dismisses the firewall warning on the Devices tab. It stays closed across refreshes until
  the zone or missing ports change, the warning clears, or the widget reloads.

### Fixed

- The applet no longer warns when firewalld allows both discovery and transfers for the same source.
  It checks active source zones and simple source-specific `accept` rules without administrator privileges.

## 0.4.0 - 2026-12-22

Plasma-native release. The popup is built only from Plasma and Kirigami components, so it takes the
look of whatever Plasma theme is active. It warns when the firewall hides this PC, sends now wait for
the other person to accept, and Cancel works on every running transfer again.

### Added

- The Devices tab warns when firewalld blocks LocalSend in the zone of the current network. **Allow…** opens the missing ports after the admin password prompt; **Firewall Settings** opens the System Settings page.
- With ufw on, the popup shows a hint while no device is found, since ufw rules are readable by root only.
- `localsendctl firewall-check` and `firewall-allow`.

### Changed

- The popup uses only Plasma and Kirigami components, so the active Plasma theme draws its heading, switches, tabs, list highlights and messages.
- The popup keeps its rows between polls when nothing changed, instead of rebuilding them every 2 seconds.
- Icon-only buttons carry a name, so a screen reader reads "Scan for devices" instead of "button".
- Devices are expandable rows with Send Files as the main button and trust inside, like the Bluetooth applet.
- Incoming offers, errors and the clear-history confirmation are inline messages with their actions.

### Fixed

- Running, queued and waiting transfers have their Cancel button back; 0.3.1 showed it only on failed sends.
- The daemon reports the package version (`ctl state` said 0.2.0); a test keeps the two in step.
- Test: file names with spaces, quotes, `$` and backticks reach `localsendctl` through `manage.sh` unchanged.
- A send waits up to 330 s for the other device to accept, instead of failing after 15 s with "The read operation timed out".
- Cancel stops a send that is still waiting for an answer at once, and the next queued send starts.
- install.sh and uninstall.sh run kpackagetool6 on the host from a container through the first runner that answers, so the package lands where plasmashell reads it.
- install.sh prints the restart command with that runner.

## 0.3.1 - 2026-11-24

### Fixed

- Fix filenames with spaces

## 0.3.0 - 2026-11-13

Reliability release. Devices are still found when the network drops announcements, transfers queue
instead of competing for the link, a failed transfer can be retried without resending everything, and
the tray icon is yours to pick.

### Added

- Discovery over mDNS as well: the daemon publishes and browses `_localsend._tcp` and merges the
  results with the announcements, so devices still appear on networks that drop multicast announces.
- Outgoing transfers queue up. One runs, the rest wait in order, stay visible in the active list and
  can be cancelled before they start.
- A failed transfer can be retried from its row. Only the files that failed are sent again, and the
  retry survives the peer having expired from the discovery table.
- Incoming transfers can be accepted or declined straight from the notification. Dismissing the
  notification answers nothing, the popup and the timeout still decide.
- The tray icon is configurable: the icon picker from the menu editor offers every installed icon,
  and an SVG or PNG can be loaded from disk.
- History keeps 90 days of transfers and at most 200 entries, trimmed on read and on write.
- Symbolic icon variant for panels that ask for monochrome icons.
- `scripts/package.sh` fails the build when the symbolic icon is missing from the archive.

### Changed

- New app icon on a 64 unit grid: 56 unit tile, 6 unit stroke, 6.25 percent margins, so the mark still
  reads at the 22 px panel size.
- Gradient stops chosen by measured contrast against the white glyph, 3.6:1 at the light end and 6.4:1
  at the dark end.
- Cancelling a transfer stops the sender within one chunk instead of after the current file.
- The General settings page has proper margins and an icon row with a preview, the current name and a
  reset button.

### Fixed

- A dropped connection no longer produces a truncated file under its final name: bytes go to a
  `.localsend.part` sibling and are renamed only after the announced size has arrived.
- A failed transfer marks every untouched file as failed instead of leaving it pending, where neither
  the window nor retry could see it.
- Temp downloads are swept at startup, so a daemon killed mid transfer leaves no debris.
- A cancelled session can no longer be rewritten to `done` or `error` afterwards.
- History records the path of a received file only once that file is complete.

## 0.2.0 - 2026-11-12

### Added

- `scripts/package.sh`: stages the backend, stamps the version, builds the `.plasmoid` archive and
  verifies the required file set, executable bits, metadata and path safety before printing a checksum.
- CI workflow: shell syntax checks, byte compilation, the unit tests and the packaging step on every
  push and pull request, with the archive uploaded as an artifact.
- Release workflow: a `v*` tag on `main` rebuilds the archive with the tagged version and publishes it
  together with `SHA256SUMS` through `gh release create`.
- `make package` and `make ci` targets.
- History rows are actionable. Click a file to open it, right click for Open File or Open File
  Location, with the file pre-selected in the file manager. Several files open as one selection.
- New `manage.sh open` and `manage.sh reveal` verbs. Reveal tries `org.freedesktop.FileManager1`,
  then `dolphin --select`, then the parent directory through `xdg-open`.
- Transfer history stores the path of every file. Older received entries are backfilled from the
  download directory when the file is still there.
- History grouped by day, with peer, file count, size, duration, average rate and clock time, per file
  sizes, a status chip for anything that did not complete, and a totals line for the whole history.

### Changed

- Header overflow menu removed. Every entry it held is reachable elsewhere: history through its tab,
  send through the row action, trust through the star, folder through the header button, switches
  through the footer.
- History view rebuilt as one delegate per transfer instead of a single joined text block.
- README documents the archive install path, the tagging checklist and the release workflows.

### Fixed

- Grouped font assignment in the history view, which made `FullRepresentation` fail to load and left
  the popup empty.
- Relative `--out` values in `scripts/package.sh`, which broke the archive step on CI.

## 0.1.0 - 2026-11-12

### Added

- LocalSend v2.2 backend in Python: multicast discovery, HTTPS receive with TLS and PIN, outbound send
  with per file progress. Interoperates with the official apps in both directions.
- `localsendctl` JSON control CLI: `state`, `peers`, `send`, `respond`, `cancel`, `history`,
  `clear-history`, `favorite`, `auto-accept`, `scan`, `wait-ready`, `shutdown`, `ping`.
- Plasmoid with device list, per device Send, trusted device toggle, auto accept, history tab, desktop
  notification and a tray badge.
- Manual scan through the header button, with a busy state.
- Single instance guard through `flock` plus an abstract socket, adopting a running daemon instead of
  racing with it.
- Applet as supervisor: no systemd unit, no D-Bus, backend staged under the applet data directory so
  removing the widget leaves nothing behind.
- Master switch stored as a marker file and honored by `manage.sh`.
- 11 unit tests covering TLS loopback, prompt handling, PIN rejection, the send flow, history paths and
  settings persistence.
- `install.sh`, `uninstall.sh`, `restart-plasma.sh`, `Makefile`, README, MIT license.

### Fixed

- The daemon inherited the `manage.sh` lock file descriptor, so `ctl ping` stalled for 15 s before
  answering. Control calls now answer in about 40 ms.
