# Paperknight

An offline chess trainer for e-readers. It needs no account.

- **Puzzles** from Lichess, picked around your rating. Missed puzzles come
  back after 3, 7 and 21 days.
- **Openings**: drill your own repertoire with spaced repetition.
- **Master games**: guess the moves of 75 famous games.
- **Studies**: read any PGN or Lichess study, with interactive lessons.
- **Play** Stockfish, or a friend on the same e-reader.
- **Analysis board** with Stockfish's evaluation.

![A solved puzzle](https://raw.githubusercontent.com/corentingi/paperknight/main/docs/screenshots/puzzle.png)

## Install

1. Copy this folder to `koreader/plugins/paperknight.koplugin`.
2. Restart KOReader. Paperknight is in the **Tools** menu.
3. Open **Puzzles** and tap **Download** to get the puzzles (about 9 MB).
4. For Stockfish, go to *Settings… → Stockfish: install…*.

## Compatibility

| Device | Status |
|---|---|
| Kindle Paperwhite 3 | Tested by the author |
| Kindle Scribe (2024) | Works, reported by a user |

It should work on the other touchscreen e-readers KOReader runs on.
Stockfish needs an ARMv7 processor. The downloads need `sh`, `curl`, `tar`
and `gzip` on the device. See the
[device list](https://github.com/corentingi/paperknight/blob/main/docs/devices.md).

## Source

This branch holds the released plugin only. The source, the documentation and
the [issues](https://github.com/corentingi/paperknight/issues) are in
[corentingi/paperknight](https://github.com/corentingi/paperknight).

GPL-3.0-or-later, see `LICENSE` and `CREDITS.md`.
