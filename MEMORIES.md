# MEMORIES

Session ledger for the LocalSend Plasma applet. Newest round first; keep entries short and factual.

## Current Status
## Release 0.4.0 (tag v0.4.0, release published 2026-12-22)
- Version 0.4.0 in metadata.json and APP_VERSION; changelog section dated 2026-12-22.
- README: popup screenshots from render-popup.sh, Firewall section, Use table for the new popup.
- Screenshot sample data uses invented names only (alias Workstation); no real history or host names.
- Store doc lists docs/popup-devices.png, popup-recent.png, popup-themes.png as previews.
- Re-released 2026-12-22 with the firewall warning (feat/firewall-warning); the first v0.4.0 tag and release were deleted.
- Firewall: daemon reads firewalld per zone of the default-route interface (about 1.7 s per check, background thread); trusted zone target ACCEPT counts as open; service ports count as open.
- Allow runs firewall-cmd --permanent --add-port for the missing rules plus --reload, or pkexec ufw allow; polkit asks for the password.
- Allow publishes the new check and fixing=false together; clearing fixing first showed the old warning with Allow enabled.
- Re-release: release run 51056064621 and CI 51056017259 green; asset io.github.localsend.plasmoid-0.4.0.plasmoid (47394 bytes) matches SHA256SUMS d5a89015214b5faf9b8329dbd65545c1997b28e4634a9652400fbce5f70059a3; tag v0.4.0 at 8d3873c.
- Release body set with gh release edit --notes-file: changelog section with Added, install steps, firewall link, preview and firewall images.
- Live host runs this build: daemon 0.4.0, firewall zone FedoraWorkstation, not blocked, journal clean.

## Plasma-native popup (feat/kde-design, merged 2026-12-22, installed on the host)
- FullRepresentation rebuilt on PlasmaExtras.Representation, PlasmoidHeading, ExpandableListItem, ListSectionHeader, PlaceholderMessage, Kirigami.InlineMessage.
- Apple build kept on feat/apple-design (worktree ../kde-applet-localsend-apple-design) for comparison.
- Render harness: `KIRIGAMI_FORCE_STYLE=Plasma` gives black text; `QT_QUICK_CONTROLS_STYLE=org.kde.desktop` plus the theme colors in kdeglobals matches plasmashell.
- ScrollView `contentWidth: availableWidth` caused an implicitWidth binding loop in plasmashell; removed.
- Placeholder height uses Math.floor: the layout rounds 459.9999 to 460 and showed a scroll bar.
- ExpandableListItem.index is a plain property: set it from the `model` role, do not redeclare it.
- Checks: test-qml 14/14 (Stop and Dismiss clicks reach cancelSession), qmllint 0, journal clean after install.
- Open: a human click on Stop during a real transfer; the 15 s sender timeout is fixed in fix/sender-wait.

## KDE design, steps 1 and 2 (feat/kde-design, merged 2026-12-22)

- Audit against the news curator's KDE rules found 11 gaps; this branch does the first two.
- Poll: `main.qml` assigned `peers`, `sessions`, `history`, `prompts` new arrays every 2 s. An offscreen
  `ListView` rebuilt all 16 visible rows per swap (scroll kept). `Snapshot.changedFields` compares
  JSON per field; the switch-off reset goes through `applySnapshot` too, or the cache goes stale.
  Sessions still change every poll while a transfer runs (`bytesDone`), so those rows still rebuild.
- Six popup buttons and the settings reset button got `text` + `display: IconOnly`; the star names the
  device ("Trust Phone").
- `tests/qml/tst_popup.qml`: 9 cases, real `FullRepresentation` with a stub `applet`. Fails 6 of 9 on
  `main`'s buttons with an always-assign snapshot. Container has `qmltestrunner`, Kirigami and Plasma
  components; `console` needs `QT_FORCE_STDERR_LOGGING=1`.
- `fix/cancel-button` also edits the cancel button and adds `## Unreleased` to CHANGELOG: expect a
  conflict in both when the second branch merges.
- Next: keyboard handling, one status surface (InlineMessage), PlaceholderMessage, theme colours,
  Auto-accept to settings, confirm on Clear history, i18np.

## Host runner for install (fix/install-host, merged 2026-12-22)
- This container's distrobox-host-exec is a symlink to an xdg-open portal shim: runs nothing, exits 0.
- scripts/host.sh accepts a runner only if it prints host-ok from the host; host-spawn -no-pty comes first.
- Inside a container with no working runner, install copies the package and warns.
- Verified: container run upgraded the host package; shim-only PATH falls back to the copy; the host uses kpackagetool6 directly.

## Sender waits for the answer (fix/sender-wait, merged 2026-12-22)
- prepare-upload: connect with HTTP_TIMEOUT (15 s), then read with PREPARE_TIMEOUT (PROMPT_TIMEOUT + 30 s).
- Session.pending_conn holds the waiting connection; cancel shuts its socket down, the worker raises Cancelled.
- The socket is registered under the lock after connect, so a cancel before or after registering is caught.
- Tests: test_slow_answer_is_waited_for, test_cancel_while_waiting_for_answer; both fail with their fix removed.
- Checks: 29/29 on the branch; 31 after merging fix/cancel-button.

## Cancel button and version drift (fix/cancel-button, merged 2026-12-22)

- 0.3.1 (`413735e`, #8) flipped the Cancel condition in `FullRepresentation.qml` to
  `status === "error" && direction === "send"`, so active transfers lost Cancel. Now
  `status !== "error" || direction === "send"`: active rows can be stopped, a failed send can be
  dropped or retried, a failed receive has neither (as before).
- `APP_VERSION` sat at `0.2.0` through two releases. Set to `0.3.1`; `VersionTests` compares it with
  `metadata.json` so the next bump has to touch both.
- `ManageCtlQuotingTests` drives the real `manage.sh ctl` with a fake `localsendctl` that echoes argv.
  It fails on the pre-#8 `manage.sh` (`a b.txt` split in two) and passes now.
- README and KDE Store table name the 0.3.1 archive; CHANGELOG has an `Unreleased` section.
- Suite: 29 tests. Run per class in parallel (`xargs -P4`), 25 s wall, `ReceiveFlowTests` is the long pole.
- Not verified in a live panel: the QML change passes `qmllint` (0 findings) only.

## Release 0.3.0 (tag v0.3.0, release published)

- `CHANGELOG.md` lost its `Unreleased` heading: the section is now `## 0.3.0 - 2026-11-13`, grouped as
  Added, Changed, Fixed and led by one paragraph saying what the release is for.
- `metadata.json` `KPlugin.Version` bumped to `0.3.0`; `package.sh` stamps the archive from the tag, so
  the release asset is `io.github.localsend.plasmoid-0.3.0.plasmoid` (43196 bytes, 12 files).
- README install lines and the KDE Store field table name the 0.3.0 archive; the store description now
  covers notification actions, queue, retry, mDNS and the icon picker.
- Annotated tag message is a short bullet list, the release body carries the full 0.3.0 section plus
  install commands. `gh release edit --notes-file` was used because the workflow publishes with the
  auto generated compare link only.
- Release workflow green on the first push (`release`, run 43386656301), asset downloads and matches
  the published `SHA256SUMS` (`ff96245564ae0772c50f3b3352cd3549d82f7bb15db96e135a27bf6f8f05a6be`).
  The local build of the same tree hashes differently: `zip` stores source mtimes, so archives are not
  bit reproducible, which `docs/dev.md` already says.

## Empty General page (merged 196117a)

The General tab came up blank because one bad binding kills the whole page: `IconDialog.iconName` is
**read-only** in `org.kde.iconthemes`, and the page tried to preselect the current icon with it. Only
the result can be read, on `accepted`. `Image.implicitWidth/implicitHeight` are read-only as well, so
the previews now size themselves with `Layout.preferredWidth/Height`.

Verified with a real harness this time, since guessing twice was enough. `qml`/`qmlscene` are
`QGuiApplication`, and `IconDialog` is a widget dialog (`QWidget::windowTitle()` in the backtrace), so
it segfaults there. plasmashell links QtWidgets, which is why the page is fine in production. The
harness is a ten line `QQmlApplicationEngine` in a `QApplication` loading the page through a `Loader`:

- default, theme name and loaded file all render (`nodes=34`, labels `Tray icon:`, `Show notifications:`,
  the current name, the three buttons)
- `IconDialog.open()` under that harness reaches `visible: true` without crashing
- margins are numeric now: `page=720x420 form=18,18,684,384`, one grid unit on each side
- `Qt.exit(nodes)` is the result channel, `console.log` is unreliable here, `QT_FORCE_STDERR_LOGGING=1`
  brings errors back

## Tray icon picker (merged 71f0a12)

The first cut of #1 was wrong: a three value enum (color, monochrome, theme) is not an icon chooser.
Replaced with what the issue asked for.

- `configGeneral.qml` has one row: preview, current name, **Choose Icon…**, **Load Image…**, reset.
  Choose Icon opens `org.kde.iconthemes` `IconDialog`, the same KIconDialog the menu editor uses, so
  the search field, categories and custom location come for free. Load Image is a `QtQuick.Dialogs`
  `FileDialog` filtered to `*.svg *.svgz *.png`.
- Config keys changed from `iconStyle` to `iconName` and `iconPath`; `iconPath` wins, both empty means
  the packaged mark. Stale `iconStyle` values in `appletsrc` are ignored, which is harmless.
- Theme names go through `Kirigami.Icon`, loaded files through `Image`. `Kirigami.Icon` is a theme
  lookup that happens to accept the packaged SVG URL; it is the wrong tool for arbitrary user files.
  `CompactRepresentation` therefore stacks a `Kirigami.Icon` and an `Image` inside one `Item` that
  carries the dim-when-off opacity and the badge sits outside it, unchanged.
- Margins: the `Kirigami.FormLayout` filled the page edge to edge. It now has
  `anchors.margins: Kirigami.Units.gridUnit`.
- Installed clean and plasmashell restarted (`438551`) with no QML errors for the page; the config page
  itself only loads when the settings dialog opens, and there is no QML runner on the host
  (`qml`, `qmlscene`, `plasmoidviewer` all absent), so the picker still needs a human click.

## mDNS discovery (#3, merged 9cf7b38) and tray icon choice (#1, merged d3f77f6)

**mDNS.** The daemon now publishes and browses `_localsend._tcp.local` on `224.0.0.251:5353` next to
the v2 announce on `224.0.0.167:53317`. The codec is hand written (`dns_encode`, `dns_read_name` with
`0xC0` pointers, `dns_packet`, `dns_parse`, `mdns_peers`), no avahi binding and no `zeroconf`
dependency. Records: PTR for the service, SRV with port plus `aurora.local`, TXT with
`alias,version,protocol,fingerprint,deviceModel,deviceType,download`, one A per interface that is up
and multicast capable. `local_ipv4s()` reads `SIOCGIFFLAGS`/`SIOCGIFADDR` instead of a route probe,
because the probe returned the VPN tunnel address (`10.1.0.41`) and responders ignore A records for
interfaces they cannot multicast on. Browse loop queries every 20 s, answers PTR questions, merges
results through the same `upsert_peer` (a device seen on both paths is one entry), and `scan` now sets
`MDNS["force"]` so the refresh button queries instead of only announcing. A refused socket logs
`mdns disabled` and leaves announcements alone.

`IP_MULTICAST_LOOP` is 1, not 0: without it a co-located responder cannot hear the publish at all,
which is why the first `avahi-browse` run returned nothing.

Live evidence: `avahi-browse -rt _localsend._tcp` resolved our service with hostname `aurora.local`,
address `192.168.18.163`, port `53317` and the full TXT set; an `avahi-publish -s mdns-probe ...`
service showed up in `ctl state` as a peer with the right ip, port and `deviceType`. Two daemons on
one host still do not see each other reliably: `SO_REUSEPORT` splits multicast between them, so the
README keeps saying so. The issue's acceptance ("works on a network that drops announcements") needs a
real AP and is not signable from here.

Tests 27 (was 22): announcement round trip, compressed names, browse adds the peer once and does not
duplicate it on the next round, unreachable address degrades without a crash, published addresses are
dotted quads. `LOCALSENDD_MDNS=0` in the test env is required, otherwise a daemon under test sees the
live one through mDNS (`test_second_instance_refuses` caught exactly that).

**Tray icon (#1).** General config gains a `iconStyle` entry (`colored|symbolic|system`) and a
ComboBox; `main.qml` exposes one `trayIcon` property (`packaged color mark`, `-symbolic.svg`,
`network-transmit-receive`) that the tray image uses. Notifications keep the packaged color icon.
Not visually confirmed assistant side: the user has to flip the combo and look.

## History retention (#6, merged 51ddc22)
`History._prune()` is the only place that bounds `history.json`: entries older than `HISTORY_DAYS` (90)
or beyond `HISTORY_MAX` (200) are dropped, on `load()` and on `push()`. `load()` writes the pruned file
back so a legacy or hand edited file self heals on the next start; entries without a timestamp survive,
because builds before 0.2.0 recorded none. `save()` now creates the config dir, otherwise a fresh
profile silently lost the write. Tests 18 (was 15). Live check on a throwaway daemon: one recent and
one 120 day old entry in `history.json` came back as `['recent']` with its `path` intact, and the file
on disk held the same list. Real instance after restart: 29 entries, oldest 2026-11-12, nothing dropped.

## Transfer integrity (2026-11-16, merged 5e47f85, closes #7 + #4)
`upload()` used to write straight to the final unique name and treat EOF as success, so an interrupted
transfer produced a truncated file marked `done`. Now bytes go to `<name>.localsend.part`, the written
count is compared with the announced size, and `os.replace` happens on the last byte. Failures unlink
the part, `sweep_parts()` clears debris at startup, and `entry["path"]` is recorded only after the
rename. Cancellation now works on both sides: the receive loop and the sender loop check
`session.status` between chunks, `Cancelled` aborts the worker, and `_mark_file()` refuses to overwrite
the terminal `cancelled` status. Tests 14 (was 11): truncated body leaves no file, cancel mid receive
discards the part, cancel mid send stops before the whole file. Note: `HISTORY_MAX = 200` already caps
history entries, so issue #6 is only about time based retention and load time trimming, not an unbounded
file. Live check on the running daemon: a 4096 byte upload cut at 1024 bytes ended as `error` with
`short transfer: 1024 of 4096 bytes`, no file in `~/Downloads/LocalSend`, no `.part`, history bytes 1024
and no `path` key.

## Icon (2026-11-13)
Replaced the placeholder icon with a designed pair: `contents/icons/io.github.localsend.plasmoid.svg`
(64-unit grid, 56-unit tile with 6.25% margins, 6-unit stroke so the glyph is still 2.06 px at the
22 px tray render) and `io.github.localsend.plasmoid-symbolic.svg` (24 grid, 2-unit stroke, mark spans
4..20 = 75% of the box like Breeze symbolic icons, `currentColor` + `ColorScheme-Text`).
Gradient stops chosen numerically for contrast against the white glyph: `#12997e` = 3.6:1 (the 3:1
graphics minimum), `#0a6b5e` = 6.4:1; the previous `#3fd9ae` top was 1.8:1, i.e. white arrows on it
were nearly invisible. `docs/icon-preview.png` is a generated size/background sheet (ImageMagick +
rsvg-convert, no vision needed): `magick montage` of centred cells. Verification that works without
eyes: corner alpha 0 at every size, trim bbox inside the tile, equal ink in the left and right halves
(7094 units each) and 180°-rotation RMSE 0.001 (the mark is ⇅, so a horizontal flip is *not* the
correct symmetry test — it reads 0.16 and means nothing).
`scripts/package.sh` now also requires the symbolic file in the archive (12 files).

Released `v0.2.0` (2026-11-13): metadata bumped to 0.2.0, `make ci` green, CI run 43265066216 ok,
release run 43265080749 published `io.github.localsend.plasmoid-0.2.0.plasmoid` (sha256 `5a70b38c…`)
plus `SHA256SUMS`; that asset was installed on the host and plasmashell restarted clean.
Archive checksums differ between two builds of identical trees: `zip` stores source mtimes, so builds are
content-identical but not bit-reproducible (fix would be a Python zipfile writer with a pinned timestamp).

Round 13 (2026-11-13): history entries became actionable and the card layout got a proper hierarchy.
The daemon now records `path` per file (receive: the real `unique_path()` target; send: the resolved
source) and backfills older receive entries by looking the name up in the download dir. Left click on a
file row opens it, several files open through `reveal`; right click opens a shared `PlasmaComponents3.Menu`
with *Open File* / *Open File Location*. Both go through new `manage.sh open|reveal` verbs — `reveal`
tries `org.freedesktop.FileManager1.ShowItems`, then `dolphin --select`, then the parent dir via
`xdg-open`, because QML has no D-Bus or file API here. Layout: hour moved to the card corner, meta line
dropped the clock, file rows show name plus size with hover feedback, chip uses `font.pointSize` (grouped
`font` assignment is illegal), spacing unified on `Kirigami.Units.{small,large}Spacing`.

Round 12 (2026-11-13): release engineering and history UX. `scripts/package.sh` is the only packaging
path — stages the backend, stamps the version, builds `build/<id>-<version>.plasmoid`, then verifies
metadata id/version, required files, safe paths, executable bits and absence of `__pycache__`. CI runs
on every push/PR (shell syntax, byte-compile, 11 tests, archive artifact); `release.yml` on `v*` tags
re-runs the suite, refuses tags not on `main`, stamps the tag as the version and publishes the archive
with `SHA256SUMS`. The header overflow menu is gone (history tab, per-device send, ★, folder button and
footer switches already covered every item). History rebuilt: day-grouped cards with peer, file count,
size, duration, average rate, clock time, first two file names plus "+N more", and a colour chip plus
error text for anything that did not complete; the tab header shows totals (sent/received/size/failed).

Shipped: CI run 43258602099 green; `v0.1.0` tag published release with
`io.github.localsend.plasmoid-0.1.0.plasmoid` (sha256 `b9b11be0…`) + `SHA256SUMS`; installed that
downloaded asset with `kpackagetool6 --upgrade` and restarted plasmashell — journal clean, daemon up.
Gotchas found: `--out` must be resolved to an absolute path before zipping (CI passes `dist`), and QML
forbids assigning `font` plus `font.bold` on the same object (that broke FullRepresentation at load).

Round 11 (2026-11-13): control-plane latency fixed. The daemon inherited fd 9 (the `.manage.lock`
flock) from `manage.sh`, so every later `ctl` call — each 2 s UI poll and every send — waited out
`flock -w 15`. Children now run with `9>&-`; `ctl ping` is 0.04 s (was 15.04 s) and sends reach the
peer immediately. `localsendd` sets `prctl(PR_SET_NAME, "localsendd")` so `pgrep -x`/`pkill -x` match
a shebang script again. Settings page reduced to *Show notifications*; the empty-state scan button is
gone (header refresh only); cold-start `daemon unreachable` journal noise silenced.

Round 10 (2026-11-12): manual `scan`, popup survives the file picker, toggles bound to daemon truth.
`localsendd` gained `scan` (immediate announce + stale-peer prune, `DISCOVERY` holds the live socket)
and atomic `config.json` writes; `localsendctl scan`; header refresh button with busy indicator;
`FileDialog.onAccepted/onRejected` re-expand the popup after 120 ms. Checkboxes/switches use `Binding`
elements (`restoreMode: Binding.RestoreNone`) instead of `checked = Qt.binding()` re-arms, so
favorites and auto-accept render daemon state after any click. Suite: 11 cases.

Round 9 (2026-11-12): repository is Python-only (daemon `python/localsendd`, CLI
`python/localsendctl`, suite `python/tests/test_backend.py`), Makefile targets
`help|test|lint|backend|verify|install|uninstall|run|ctl|clean`, FAANG README, MIT `LICENSE`.

## Active State
- `python/localsendd` (~1 220 lines): `ThreadingHTTPServer` + `ssl` receive server on `0.0.0.0:<port>`
  bound **before** the control socket answers, `http.client` sender (256 KiB chunks, 512 KiB progress
  flushes), multicast discovery thread (5 s announces, 60 s TTL, `announce:false` goodbye), unix
  control-socket accept loop, history sync thread, watchdog thread, `flock` +
  abstract-socket single-instance guards, `pick_port` preferred..+20.
- `python/localsendctl`: `state|peers|send|respond|cancel|history|clear-history|favorite|
  auto-accept|scan|wait-ready|shutdown|ping`, compact JSON so `probe()` can grep `"ok":true`.
- `plasmoid/io.github.localsend.plasmoid`: `main.qml` (poll + `runCtl`), `FullRepresentation.qml`
  (devices/history pages, prompts, footer switches), `CompactRepresentation.qml`,
  `contents/backend/manage.sh` (POSIX `sh` supervisor), `configGeneral.qml` (notifications only).
- `manage.sh`: stages `localsendd`/`localsendctl` into `~/.local/share/localsend-applet/bin` on
  content change, `flock` serialises callers, marker file `$DATA/disabled` owns the master switch,
  `probe`/`wait_up`/adopt-instead-of-race, `ctl` passthrough.

## Known Blockers
- Any process spawned by `manage.sh` must not inherit fd 9, or it holds `.manage.lock` and serialises
  every later call for the full `flock -w 15` timeout.
- Two daemons on one host cannot discover each other (`SO_REUSEPORT` load-balances multicast to one
  socket): one daemon per host; tests isolate `LOCALSENDD_DISCOVERY_PORT`.
- No `qmllint` in the distrobox container or on the host: QML is validated only by plasmashell's
  journal after `scripts/restart-plasma.sh`.
- `distrobox-host-exec systemctl --user is-active plasma-plasmashell` reports `failed` from inside the
  container; use `pgrep -c plasmashell` or the restart script.
- Editing `appletsrc` while plasmashell runs gets clobbered: stop plasmashell first.
- Drag-drop and PIN-protected transfers are untested against real devices.
- Container `$HOME` ≠ session home: drive `manage.sh` by hand only with
  `HOME=/home/infidel XDG_CONFIG_HOME=… XDG_CACHE_HOME=… XDG_DATA_HOME=… XDG_RUNTIME_DIR=/run/user/1000`.

## Key Facts
- One protocol speaker (`localsendd`); QML never opens sockets, it shells out to `manage.sh ctl`.
- Control plane: newline JSON on `$XDG_RUNTIME_DIR/localsend-applet/control.sock`; no D-Bus, no systemd.
- Master switch is the marker file `~/.local/share/localsend-applet/disabled`; KConfig is a cache.
- Lifecycle: widget-as-supervisor, `setsid` detach, `--idle-exit 900` reaps only when quiescent.
- Files: config/history/certs in `~/.config/localsendd/`, log `~/.cache/localsend-applet/daemon.log`,
  received files in `~/Downloads/LocalSend`.
- Test hooks (never in production): `LOCALSENDD_DISCOVERY=0`, `LOCALSENDD_DISCOVERY_PORT`,
  `LOCALSENDD_GUARD_NAME`.
- Restart helper: `distrobox-host-exec ./scripts/restart-plasma.sh` → prints `plasmashell up: <pid>`.

## Branch Workflow (user directive, 2026-11-13)
- Every feature starts on its own branch off `main`, then lands with a merge commit.
- Use `git merge --no-ff`, or a GitHub PR merged with "Create a merge commit". No fast-forward, no
  squash, no rebase onto `main`, so each feature leaves a bubble in the log.
- Delete the branch after it lands. Direct commits to `main` stay for docs and release bookkeeping.
- Issue tracker conventions: `feat:` titles, `Feature` issue type, `enhancement` label, self-assigned,
  body = one-line description plus an acceptance list with observable postconditions.

## Next Steps
1. Confirm in the UI: send prompt latency, header refresh button, single settings checkbox.
2. Exercise phone→PC receive and `Send…` again; verify favorites/auto-accept across a daemon restart.
3. Optional: mDNS (`_localsend._tcp`), KNotification inline accept/decline, v2.1 text/clipboard
   messages, KDE Store submission (source-only), i18n extraction, PKGBUILD.
