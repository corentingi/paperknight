# Development guide

## Requirements

- Linux x86_64 with glibc ≥ 2.35 (for the desktop KOReader build)
- Python ≥ 3.10, `make`, `curl`, `tar`, `rsync` (`make dist`), `sha256sum`;
  `busybox` to run the installer tests as on the Kindle (optional)

## Make targets

Run `make help` for the current list. Main ones:

| Target | Does |
|---|---|
| `make koreader` | Download the pinned desktop KOReader into `build/koreader/` |
| `make test` | Lua unit tests (with KOReader's LuaJIT) + pipeline `pytest` |
| `make e2e` | Headless end-to-end scenarios; screenshots and logs in `build/e2e/`. The `engine` scenario uses the real Stockfish of `make games` (`STOCKFISH`) when it is there, and is skipped otherwise |
| `make lint` | `luacheck` on the Lua (`.luacheckrc`; the release binary, pinned and checked, downloaded into `build/downloads/`), `ruff check` on the Python, the translations' check |
| `make emulator` | Visible KOReader window with the plugin loaded (needs a display) |
| `make packs` | Build data packs into `build/packs/` (`--refresh` on the pipeline downloads the dump again) |
| `make dist` | Device files in `build/dist/out/`: `install.sh`, one archive per part, the USB zip (see Deploying) |
| `make test-dist` | Installer tests (`tools/dist/test-install.sh`, part of `make test`) |
| `make check` | Everything (`lint`, `test`, `e2e`): run it before committing; CI runs it on every push |

## The emulator

KOReader's SDL frontend runs on a desktop. We run the official Linux release:

- `HOME=build/emulator-home` isolates settings from your own KOReader.
- The plugin is symlinked into KOReader's own `plugins/` folder
  (`build/koreader/lib/koreader/plugins/`), so KOReader loads it through the
  relative path `plugins/paperknight.koplugin`, exactly like on a Kindle.
  Edits are picked up on restart.
- `make e2e` sets `PAPERKNIGHT_PACKS_DIR` to the fixture packs
  (`build/packs/fixture/`), `PAPERKNIGHT_STUDIES_DIR` to
  `plugin/tests/fixtures/` and `PAPERKNIGHT_REPERTOIRES_DIR` to
  `plugin/tests/fixtures/repertoires/`; without them the plugin reads
  `<plugin>/packs/` and `<KOReader data>/paperknight/{studies,repertoires}/`.
- Each scenario runs in its own home (`build/emulator-home/<scenario>`), two
  at a time (`PK_JOBS`), each within `PK_TIMEOUT` seconds (default 120).
- `EMULATE_READER_W=1072 EMULATE_READER_H=1448 EMULATE_READER_DPI=300`
  (the default) matches the Kindle Paperwhite 3 screen. A scenario whose
  first line is `-- screen: W H DPI` runs at that screen instead:
  `screens-pw2.lua` (758×1024 at 212 dpi, the smallest) and
  `screens-scribe.lua` (1860×2480 at 300 dpi, the largest) run the layout
  checks of `tools/emulator/lib/screens.lua` (every mode: the board whole
  and square, the move list and buttons on screen and clear of it, a move
  tapped and its refresh).
- `SDL_VIDEODRIVER=offscreen` runs without a display (used by `make e2e`).

See [ADR-0007](adr/0007-headless-koreader-emulator.md).

### README screenshots

`docs/screenshots/` holds the README's screenshots, all from the emulator:
`puzzle.png`, `study.png`, `openings.png`, `night.png`, `stats.png`,
`play.png` and `games.png` are `build/e2e/puzzle-2-solved.png`,
`study-badge.png`, `openings-test.png`, `night-board.png`,
`puzzle-stats.png`, `play-engine.png` and `games-found.png` after
`make e2e`; `analysis.png` and `zen.png` are
`build/e2e/readme-analysis.png` and `readme-zen.png` from
`make e2e E2E_SCENARIOS=tools/emulator/shots/readme.lua`.

### Writing an e2e scenario

A scenario is a Lua file in `tools/emulator/scenarios/` returning
`function(h) … end`. Helpers:

- `h.ui` (the file manager; `h.ui.paperknight` is the plugin);
- `h.tap(x, y)`, `h.tapWidget(w)`, `h.swipe(x, y, direction)`: each ends with
  `h.settle()` (a repaint, the next tick's tasks, a repaint) instead of a
  fixed delay;
- `h.settle()` after a programmatic change (rebuilt widgets get their
  positions when painted); `h.waitFor(pred, timeout)` for a condition;
  `h.wait(s)` only for timed tasks (an opponent's reply delay);
- `h.recordRefreshes()`: the e-ink refreshes sent to the screen until the
  returned function is called ([eink-refresh.md](eink-refresh.md));
- `h.shot(name)`, `h.check(cond, msg)`, `h.log(...)`.

The run fails on a failed check, a Lua error, any `ERROR` line in the log, a
timeout, or a non-zero exit.

## Deploying to a Kindle

The installer downloads from the server it is served from: set its base
URL in `PAPERKNIGHT_DIST_URL` (environment, or a `local.mk` file next to the
Makefile, not committed: `PAPERKNIGHT_DIST_URL = https://example.org/files`).

Over Wi-Fi: `make dist` builds `build/dist/out/` from the assets staged in
`build/dist/all` (puzzle pack, fonts, your studies and repertoires) and the
current plugin: `install.sh` and one archive per part, named after its
version, plus Stockfish when `build/dist/stockfish/` has it. Upload the
folder to a web server, then on the Kindle run
`curl -fkL <server>/install.sh | sh`: it downloads only the parts that
changed (usually the plugin, about 220 KB). Details:
[releasing.md](releasing.md).

Over USB: unzip `paperknight-<version>-usb.zip` (from `make dist` or a
release) and copy its `koreader/` folder onto the Kindle. Or by hand:

```sh
# Kindle mounted over USB at /media/$USER/Kindle
rsync -a --delete --exclude bin/ --exclude packs/ plugin/paperknight.koplugin/ /media/$USER/Kindle/koreader/plugins/paperknight.koplugin/
cp build/packs/*.sqlite /media/$USER/Kindle/koreader/plugins/paperknight.koplugin/packs/
```

## Conventions

- Lua: follow KOReader style (4-space indent, `local X = require("x")` at top,
  widgets extend `WidgetContainer`/`InputContainer`).
- Python: standard library first; type hints; `pytest` fixtures in
  `pipeline/tests/fixtures/`.
- Any costly-to-reverse choice gets an ADR (`docs/adr/`).
