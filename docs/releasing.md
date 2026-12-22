# Releasing

GitHub Actions builds and publishes everything (`.github/workflows/`):

| Workflow | When | What |
|---|---|---|
| `ci.yml` | every push to `main` and pull request | `make check` (Lua specs, pytest, installer tests under busybox, headless e2e) |
| `release.yml` | a tag `vX.Y.Z` | tests, then the release files below, published as the release marked latest; the plugin on the `koreader-contrib` branch |
| `puzzles.yml` | a tag `puzzles-YYYY-MM-DD` (the day it is built) | the puzzle pack from the Lichess database, published as a release of its own (not latest) |
| `stockfish.yml` | a tag `stockfish-<sf tag>` (e.g. `stockfish-sf_18`) | Stockfish for each platform (`pw2` so far), checked under qemu, published as a release of its own (not latest) |
| `pages.yml` | a push to `main` touching `site/` or the screenshots | the web page (`site/` + `docs/screenshots/`) on GitHub Pages |

The workflows pin each action by its commit (the tag in a comment): a
moved tag cannot change what a release runs. To update one, look up the
new tag's commit (`gh api repos/actions/checkout/git/ref/tags/v8`).
Dependabot does it once a month (`.github/dependabot.yml`): one pull
request with every update, tested by CI.

Run by hand (*Actions → workflow → Run workflow*), `release.yml`,
`puzzles.yml` and `stockfish.yml` build the same files as an artifact without publishing: a
dry run.

## What a plugin release holds

`tools/dist/build-dist.sh` (`make dist` locally) builds, in `build/dist/out`:

| File | Contents |
|---|---|
| `install.sh` | The installer, the only file with a fixed name: it lists the parts below with their versions and checksums |
| `paperknight-plugin-<version>.tar.gz` | The plugin code (`plugins/paperknight.koplugin`, without `packs/` and `bin/`), with `LICENSE` and `CREDITS.md`; its `version.txt` and `_meta.lua` carry the tag |
| `paperknight-puzzles-<date>.tar.gz` | The puzzle pack; `<date>`: the day its Lichess database was downloaded. Not in a GitHub release: `install.sh` downloads it from the puzzles release |
| `paperknight-emoji-font-<hash>.tar.gz` | Noto Emoji and its licence (`fonts/`) |
| `paperknight-studies-<hash>.tar.gz` | Studies and repertoires: local builds only, never in a release |
| `paperknight-<version>-usb.zip` | Everything as a `koreader/` folder to copy over USB, Stockfish included |
| `SHA256SUMS` | Checksums of the files |

Every archive holds paths relative to the `koreader` folder. A part's file
is named after its version, so an unchanged part keeps its name, and the
installer skips it.

## The installer

    curl -fkL https://github.com/corentingi/paperknight/releases/latest/download/install.sh | sh

(`latest/download` redirects to the latest release's asset; the installer
downloads the parts from its own release.) It shows what is installed and
what it would change (it looks for KOReader in `/mnt/us/koreader` on a
Kindle, `/mnt/onboard/.adds/koreader` on a Kobo,
`/mnt/ext1/applications/koreader` on a PocketBook; `KOREADER_DIR`
overrides), then:

- installs or updates the plugin, the font and studies without asking;
- installs the puzzle pack if missing, and asks before updating it (10 MB);
- offers Stockfish, from the Stockfish release named in `release.yml`
  (`STOCKFISH_RELEASE`), when there is a build for the device (`uname -m`;
  `SF_PLATFORM` overrides);
- asks *Go?*, checks there is room (about four times the download: it
  says so and stops otherwise), downloads and checks every part first (sha256, gzip, tar),
  then installs them; the plugin folder is swapped with renames, keeping
  `packs/` and `bin/`. A download that stalls (under 1 KB/s for a minute)
  gives up; without `sha256sum` on the device the installer says the
  checksums are not checked, and goes on with the gzip and tar checks.

The in-app update (`pkupdate.lua`) runs it in the background and keeps the
device awake meanwhile. It gives up waiting after 3 minutes for the check
and 30 for the update (the job is left to finish: stopping it mid-install
could leave the plugin folder half swapped), and does not start a second
job while the first one still runs.

What it installed is recorded in `koreader/paperknight/.parts/<part>` (the
version, then the files): an update removes the previous version's files
(studies you added yourself stay). An install made by the older `pka.sh`
(`paperknight/.pka-files`) is updated the same way.

Options: `--yes` (the default answers; also when there is no terminal),
`--dry-run` (the plan only), `--parts=plugin,puzzles` (only these parts),
`--list` (`part|installed|offered|size` per part, nothing changed):
`curl -fkL …/install.sh | sh -s -- --yes`. Questions are read from
`/dev/tty`, since the script itself is on stdin.

The short address in the README,
`https://corentingi.github.io/paperknight/install.sh`, is `site/install.sh`
on GitHub Pages. It downloads the `latest/download` installer above and runs
it with the same options. It never changes, so nothing is published for it
at release time; `tools/dist/test-install.sh` tests it.

## The in-app update

*Settings… → Check for updates…* (`pkupdate.lua`, ADR-0019) turns Wi-Fi on,
downloads the installer named in the plugin's `update-url.txt` (written by
the build: `PAPERKNIGHT_UPDATE_URL`, the release's `latest/download` URL;
by default `install.sh` next to the other files) into
`koreader/paperknight/.update/`, runs it with `--list`, shows what changed,
then runs it with `--yes --parts=<those>` in the background and offers to
restart KOReader. Stockfish not yet installed is offered by a button of its
own. Tested by the `settings` e2e scenario against a fake installer.

`tools/dist/test-install.sh` (`make test-dist`, in `make check`) tests it
under busybox against releases built from a fake stage, served as
`file://` URLs: a fresh install, updates, a study of your own kept, a
corrupted download, a dry run, an install made by `pka.sh`, the USB zip,
`--list` and `--parts`.

## Release notes

`tools/dist/release-notes.sh` (`make notes` for the changes not released
yet) writes them from the commits with [git-cliff](https://git-cliff.org)
(`cliff.toml`, `pip install git-cliff`): the `feat`, `fix` and `perf`
commits since the previous `v*` tag, grouped as *New*, *Fixed*, *Faster*,
each under its area (the scope: `dist` reads *Install and updates*). The
other types (docs, ci, refactor…) are left out. A released-to-be commit whose
subject a later one makes wrong is skipped by its sha in `cliff.toml`'s
`commit_parsers` (history is never rewritten for it). `release.yml` puts them at
the top of the GitHub release, with a link to the full comparison, and
`build-dist.sh` bakes them as plain text into `install.sh`
(`PAPERKNIGHT_NOTES`): the installer prints them before *Go?* when the
plugin changes, and the in-app update shows their first lines.

## A plugin release

Publish the Stockfish and puzzles releases first (the plugin release
downloads their files to describe them in `install.sh` and to put them in
the USB zip), then:

    git tag v0.1.0 && git push origin v0.1.0

The plugin gets `version.txt` with the tag. The release ships no study or
repertoire: Lichess study text has no clear licence
(`tools/dist/stage-release.sh` stages empty folders). A local `make dist`
bundles whatever you staged in `build/dist/all`.

The release's plugin then goes to the `koreader-contrib` branch
(`tools/dist/contrib-branch.sh`): the plugin's files at the root, with
`tools/dist/contrib-README.md` as README, one commit per version, never
forced. [koreader/contrib](https://github.com/koreader/contrib) wants each
plugin as a git submodule, and its submodule points to a commit of that
branch. A release does not change what contrib shows: that takes a pull
request there moving the submodule, for notable versions only. Never commit
to the branch by hand.

## A puzzles release

    git tag puzzles-2026-12-01 && git push origin puzzles-2026-12-01

Assets: `paperknight-puzzles-<date>.tar.gz` (the pack, at its path in the
koreader folder) and `SHA256SUMS`. Then update `PUZZLES_RELEASE` in
`release.yml`: the next plugin release offers that pack, and only then do
devices download it. A plugin release never changes the pack by itself
(ADR-0022): a new pack drops about one puzzle in ten of the previous one.
The puzzles a user has under review or liked are kept on the device.

## A Stockfish release

    git tag stockfish-sf_18 && git push origin stockfish-sf_18

Assets: `stockfish-<platform>.gz`, the Stockfish source tarball and our
patch (GPL), `SHA256SUMS`. A new platform is a `case` entry in
`tools/dist/build-stockfish.sh` (architecture, Zig target, CPU), a matrix
entry in `stockfish.yml` (its qemu command) and its `uname -m` in
`install.sh`'s `platform()`. For a new Stockfish version, update
`STOCKFISH_RELEASE` in `release.yml`: the next plugin release offers it.

## Your own server

`make dist` with `PAPERKNIGHT_DIST_URL` (environment or `local.mk`) builds
the same files from your stage (`build/dist/all`, your studies included)
and copies `build/dist/stockfish/stockfish-*.gz` (built by
`build-stockfish.sh`) and its source next to them. The pack is the stage's;
to offer a released one instead, set `PAPERKNIGHT_PUZZLES_ARCHIVE` (the
downloaded archive), `PAPERKNIGHT_PUZZLES_URL` (the release's download
folder) and `PAPERKNIGHT_PUZZLES_VERSION`. Upload the whole of
`build/dist/out`, then on the Kindle `curl -fkL <server>/install.sh | sh`.

## To check on the device

The installer runs `curl` on the Kindle against GitHub, which redirects
release assets to another host (`objects.githubusercontent.com`): the
Kindle's `curl` must follow it (`-L`) and speak its TLS (`-k` skips the
certificate check, not the protocol).
