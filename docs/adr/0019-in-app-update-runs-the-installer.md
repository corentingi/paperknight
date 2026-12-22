# ADR-0019: The in-app update runs the release's install.sh

- Date: 2026-10-24
- Status: accepted (amended 2026-11-12: the installer's certificate checked)

## Context
Releases publish `install.sh` (the parts with their versions and sha256)
and one archive per part (docs/releasing.md). Updating meant opening a
terminal on the Kindle. The plugin should offer *Check for updates…*. The
work behind it (downloads, checksums, the plugin folder swapped while the
plugin runs, the install records in `koreader/paperknight/.parts`, studies
of your own kept, older installs migrated) is already in `install.sh`,
tested under busybox (`tools/dist/test-install.sh`).

## Options
### A. Re-implement the update in Lua
KOReader's socket/ssl libraries for HTTPS (with its CA bundle), sha256 and
tar in Lua or through KOReader's tools.
- Pros: no `curl -k`; no dependency on the device's shell tools.
- Cons: a second implementation of every rule of `install.sh` (records,
  migration, the swap), to keep in step and to test again; redirects to
  GitHub's asset host to handle by hand.

### B. Run install.sh from the plugin
Download the latest `install.sh` with `curl`, ask it what would change
(`--list`), show that, then run it for the parts chosen (`--yes
--parts=...`) in the background.
- Pros: one implementation of the update, already tested; the plugin only
  shows the plan and the result.
- Cons: needs `sh`, `curl`, `gzip`, `tar` on the device (there on a
  jailbroken Kindle: the installer already relies on them); `curl -k`, as
  on the command line (the sha256 baked into the installer still check the
  archives, but not the installer itself).

## Decision
B: the installer stays the single place where updating is done, and the
devices Paperknight targets have its tools.

## Consequences
- `install.sh` gains `--list` and `--parts=`; the build writes
  `update-url.txt` into the plugin (the release's `latest/download` URL).
- Stockfish is installed only when asked (a separate button), updated with
  the rest once installed; restarting KOReader loads the new plugin (the
  running code stays the old one until then).
- A device without these tools (another platform) would need option A.
- (2026-11-12) The plugin folder is swapped while the old version runs, and
  most modules load on first use: after "restart later", a screen opened for
  the first time would mix the new files with the old code. So the update
  first loads every module and the data read on first use
  (`PkUpdate.preload`), and once the plugin is replaced no mode opens until
  KOReader restarts: it asks for the restart instead.
- (2026-11-12) The installer is no longer always fetched with `curl -k`.
  The in-app update first checks GitHub's certificate against KOReader's
  own CA bundle (`koreader/data/ca-bundle.crt`, shipped with every
  KOReader); only a device whose `curl` cannot check it (an old TLS
  library) falls back to `-k`, and the update dialog says so. Once a
  download was checked on a device, a failed check is an error, never a
  fallback: an attacker who blocks the check cannot force the unchecked
  download (a marker in `paperknight/.update/tls-verified`). The archives
  are still fetched by the installer with `-k`: their sha256 are written in
  the installer, so a checked installer checks them. Signing `install.sh`
  was the other option: it protects even unchecked downloads, but needs a
  signature check in Lua or in the device's shell (neither has one) and a
  key to keep; it stays open if devices that cannot check certificates
  turn out to be common.
- (2026-12-22) KOReader's App Store plugin installs Paperknight from its
  repository, which has no puzzle pack, Stockfish, `version.txt` or
  `update-url.txt`. *Puzzles* then offers to download the pack with the same
  installer (`--yes --parts=puzzles`), without a restart since the plugin's
  files stay. The plugin itself is not replaced there: the repository can be
  ahead of the latest release. An install record whose pack or Stockfish is
  gone (the plugin's folder deleted, then installed again) no longer counts
  as installed.
