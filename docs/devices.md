# Devices

Paperknight runs inside [KOReader](https://koreader.rocks), so it should
work on any e-reader KOReader runs on. It is developed and tested on a
Kindle Paperwhite 2; the other devices below were reported by users. Tried
it on another one?
[Say how it went](https://github.com/corentingi/paperknight/issues/new/choose)
("It works on my device"): it gets added here.

## Tested and reported

| Device | Status | Paperknight | KOReader | Board refresh | Source |
|---|---|---|---|---|---|
| Kindle Paperwhite 2 (6th gen., 2013) | Works, all features | every release | 2026.07 | No flash (DU4) | Tested by the author |
| Kindle Paperwhite 3 (7th gen., 2015) | Works | v0.8.0 | 2026.07.01 | No flash (DU4) | [#2](https://github.com/corentingi/paperknight/issues/2) |
| Kindle Scribe (2024) | Works since v0.8.1 | v0.8.1 | 2026.07.2 | KOReader's | [#3](https://github.com/corentingi/paperknight/issues/3) |

*Works*: the user saw no problem; it does not mean every feature was tried.
Stockfish (analysis board, Play) is built for the Paperwhite 2's ARMv7
processor ([stockfish.md](stockfish.md)): on another device, check that the
analysis board shows scores.

## Board refresh by device

The board avoids flashing on moves by redrawing only the changed pixels with
a special e-ink waveform, DU4 ([eink-refresh.md](eink-refresh.md),
[ADR-0018](adr/0018-du4-board-refresh.md)). It is used only where it is
known to work:

| Devices | Board refresh |
|---|---|
| Kindles with the Paperwhite 2's screen driver: Paperwhite 2 and 3, Voyage, Oasis (1st gen.) | DU4: no flash, only changed pixels redrawn |
| Newer Kindles: Oasis 2 and 3, Paperwhite 4 and later, Basic 3 and later, Colorsoft, the Scribes | KOReader's own refresh (no flash, whole squares redrawn) |
| Kobo, PocketBook, others | KOReader's own refresh |

On a Kindle Scribe, DU4 left ghosts and missing pieces (v0.8.0, fixed in
v0.8.1: [#3](https://github.com/corentingi/paperknight/issues/3)).
