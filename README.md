# Paperknight

**An offline chess trainer for e-readers.** Paperknight is a
[KOReader](https://koreader.rocks) plugin for Kindle, Kobo and PocketBook.
Solve puzzles, drill your own openings, guess the moves of the masters and
play Stockfish. It works offline and needs no account.

[Install](#install) · [Features](#features) · [Devices](docs/devices.md) ·
[Project page](https://corentingi.github.io/paperknight/)

| Puzzles | Openings | Master games |
|---|---|---|
| ![A solved puzzle with its themes and rating change](docs/screenshots/puzzle.png) | ![The openings drill on a repertoire](docs/screenshots/openings.png) | ![Guess the move in the Opera Game: Morphy's move found](docs/screenshots/games.png) |
| **Studies** | **Play** | **Analysis board** |
| ![A study chapter with its move list and comments](docs/screenshots/study.png) | ![A game against Stockfish, as Black](docs/screenshots/play.png) | ![The analysis board with the opening named](docs/screenshots/analysis.png) |
| **Puzzle stats** | **Night mode** | **Zen mode** |
| ![Results per puzzle theme](docs/screenshots/stats.png) | ![A puzzle in night mode](docs/screenshots/night.png) | ![Zen mode, face to face with a clock](docs/screenshots/zen.png) |

## Features

**Train**

- **Puzzles**: about 60,000 from Lichess, picked around your rating. Filter by
  theme, ask for a hint. Missed puzzles come back after 3, 7 and 21 days.
- **Openings**: drill your own repertoire (PGN or Lichess study) with spaced
  repetition. The moves you know are played for you.
- **Master games**: guess the moves of 75 famous games, from the Immortal
  Game (1851) to Ding – Gukesh (2024). Moves as good as the master's count
  too.
- **Studies**: read any PGN or Lichess study, with variations, comments and
  interactive lessons.
- **Stats**: your puzzle rating over time and your results per theme.

**Play and analyse**

- **Play** Stockfish, from 1350 Elo to full strength, or a friend on the same
  e-reader, with a clock if you want one. Zen mode shows only the board and
  the clocks.
- **Analysis board**: set a position from a FEN, see Stockfish's evaluation
  and best line, save the line as a study, or open it on Lichess with a QR
  code.

**Made for e-ink**

- Moves don't flash the screen.
- Night mode.
- Links in comments become QR codes to open on your phone.

Paperknight is in English and French.
[Other languages](docs/translations.md) are welcome.

It doesn't play online. For games on Lichess, see
[Ink Knight](https://github.com/beater-studios/ink_knight.koplugin).

## Devices

Paperknight is tested on a Kindle Paperwhite 3, and a user reports it works on a
Kindle Scribe 2024. It should work on the other e-readers KOReader runs on.
[The device list](docs/devices.md) has the details. If you try another one,
[say how it went](https://github.com/corentingi/paperknight/issues/new/choose).

## Install

You need [KOReader](https://koreader.rocks) on your e-reader.

**From KOReader**, with the
[App Store plugin](https://github.com/omer-faruq/appstore.koplugin):

1. Search for `paperknight` and install it.
2. In the download options, choose `paperknight-<version>-usb.zip`. It includes
   the puzzles and Stockfish.
3. Restart KOReader. Paperknight is in the **Tools** menu.

If you chose *Direct download from repo* instead, open **Puzzles** and tap
**Download** to get the puzzles.

**Over USB:**

1. Download `paperknight-<version>-usb.zip` from the
   [latest release](https://github.com/corentingi/paperknight/releases/latest).
2. Unzip it and connect the e-reader.
3. Copy **what is inside** the zip's `koreader` folder into the device's
   KOReader folder: `koreader` on a Kindle, `.adds/koreader` on a Kobo,
   `applications/koreader` on a PocketBook. Don't replace the folder itself:
   on a Mac, Finder would delete KOReader's files.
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
