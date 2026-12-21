# Paperknight

**Chess training for e-ink readers.** Paperknight is a
[KOReader](https://koreader.rocks) plugin with puzzles, Lichess studies,
opening drills, an analysis board and Stockfish. It works offline and needs
no account. It is in English and French.

Tested on a Kindle Paperwhite 3. Users report it works on a Kindle Scribe
2024. See [devices](docs/devices.md). If you try another e-reader,
[say how it went](https://github.com/corentingi/paperknight/issues/new/choose).

| Puzzles | Studies | Openings |
|---|---|---|
| ![A solved puzzle with its themes and rating change](docs/screenshots/puzzle.png) | ![A study chapter with its move list and comments](docs/screenshots/study.png) | ![The openings drill on a repertoire](docs/screenshots/openings.png) |
| **Analysis board** | **Play** | **Master games** |
| ![The analysis board with the opening named](docs/screenshots/analysis.png) | ![A game against Stockfish, as Black](docs/screenshots/play.png) | ![Guess the move in the Opera Game: Morphy's move found](docs/screenshots/games.png) |
| **Puzzle stats** | **Night mode** | |
| ![Results per puzzle theme](docs/screenshots/stats.png) | ![A puzzle in night mode](docs/screenshots/night.png) | ![Zen mode, face to face with a clock](docs/screenshots/zen.png) |

## Features

- **Puzzles** from the Lichess database, picked around your rating. Theme
  filter, hints, and missed puzzles that come back after 3, 7 and 21 days.
  Stats: your rating over time, your results per theme.
- **Studies**: any PGN or Lichess study, with chapters, variations,
  comments and interactive lessons.
- **Openings**: drill your own repertoire (PGN or Lichess study) with
  spaced repetition.
- **Analysis board**: play both sides, set a position from a FEN, see
  Stockfish's evaluation, save the line as a study, or open it on Lichess
  with a QR code.
- **Play** against Stockfish (from 1350 Elo to full strength, optional
  clock) or two players on one e-reader. Games can be resumed, saved as a
  study or analysed. Zen mode shows only the board; a tap above or below it leaves.
- **Master games**: guess the moves of 75 famous games, from the Immortal
  Game (1851) to Ding – Gukesh (2024). Moves as good as the master's count
  too; no engine needed.
- **Made for e-ink**: moves don't flash. Night mode. Opening names
  everywhere. Links in comments become QR codes.

[Other languages](docs/translations.md) are welcome.

## Install

You need KOReader on your e-reader. Its folder is `koreader` at the root
of a Kindle, `.adds/koreader` on a Kobo, `applications/koreader` on a
PocketBook.

**Over USB:**

1. Download `paperknight-<version>-usb.zip` from the
   [latest release](https://github.com/corentingi/paperknight/releases/latest).
2. Unzip it and connect the e-reader.
3. Copy **what is inside** the zip's `koreader` folder into the device's
   KOReader folder. Don't replace the folder itself: on a Mac, Finder would
   delete KOReader's files.
4. Restart KOReader. Paperknight is in the **Tools** menu.

The zip includes the puzzle pack and Stockfish for ARMv7 e-readers
([details](docs/stockfish.md)).

**From a terminal** on the e-reader (kterm or SSH):

    curl -fkL https://corentingi.github.io/paperknight/install.sh | sh

It runs the latest release's installer. `-k` skips the certificate check so
it works on any device. If your `curl` can check it, on a Kindle:

    curl -fL --cacert /mnt/us/koreader/data/ca-bundle.crt https://github.com/corentingi/paperknight/releases/latest/download/install.sh | sh

The installer checks every download and keeps your studies and repertoires.

**Update:** *Settings… → Check for updates…* in Paperknight, with Wi-Fi
on.

**Progress backup:** your progress is copied once a day. *Settings… → Restore
progress from its copy…* puts it back.

**Your own studies and repertoires:** copy PGN files to
`koreader/paperknight/studies/` or `koreader/paperknight/repertoires/`. See
[studies](docs/studies.md) and [openings](docs/openings.md).

**Report a problem:** *Settings… → Report a problem…*, or
[open an issue](https://github.com/corentingi/paperknight/issues/new/choose).

## Using it

- The **home screen** lists the modes.
- Tap a screen's **title** for the quick menu: frontlight, night mode,
  switch mode, home.
- **☰** (top left) has the actions of the current screen.
- The disc in the board's bottom-left corner shows whose move it is
  (○ White, ● Black).

## Development

Lua plugin, a Python pipeline for the data packs, and headless KOReader
end-to-end tests. See [CONTRIBUTING.md](CONTRIBUTING.md).

```sh
make help          # list targets
make check         # linters and all tests
make emulator      # the plugin in a desktop KOReader window
make packs         # build the puzzle pack (downloads ~300 MB once)
make dist          # device files in build/dist/out
```

| Path | What lives there |
|---|---|
| [`plugin/paperknight.koplugin/`](plugin/) | The KOReader plugin (Lua) |
| [`pipeline/`](pipeline/) | Python tools that build the data packs |
| [`tools/emulator/`](tools/emulator/) | The desktop KOReader for end-to-end tests |
| [`tools/dist/`](tools/dist/) | The installer, release files and Stockfish build |
| [`docs/`](docs/) | [Devices](docs/devices.md), [architecture](docs/architecture.md), [development guide](docs/development.md), [releasing](docs/releasing.md), [e-ink refreshes](docs/eink-refresh.md), [decision records](docs/adr/), [roadmap](docs/roadmap.md) |
| [`site/`](site/) | The project's web page |

## Credits and license

Paperknight started as a fork of [Kochess](https://github.com/bateast/kochess)
and uses [chess.lua](https://github.com/arizati/chess.lua). Puzzles and
opening names come from [Lichess](https://lichess.org)'s open databases
(CC0). The engine is [Stockfish](https://stockfishchess.org) (GPLv3). See
[`docs/credits.md`](docs/credits.md).

GPL-3.0-or-later, see [`LICENSE`](LICENSE).
