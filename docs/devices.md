# Devices

Paperknight runs inside [KOReader](https://koreader.rocks) and should work
on any e-reader KOReader runs on. The author tests on a Kindle Paperwhite 3.
Users reported the others. Tried another device?
[Say how it went](https://github.com/corentingi/paperknight/issues/new/choose)
("It works on my device") and it gets added here.

## Tested and reported

| Device | Status | Paperknight | KOReader | Board refresh | Source |
|---|---|---|---|---|---|
| Kindle Paperwhite 3 (7th gen., 2015) | Works, all features | every release | 2026.07 | No flash (DU4) | Tested by the author; also [#2](https://github.com/corentingi/paperknight/issues/2) |
| Kindle Scribe (2024) | Works since v0.8.1 | v0.8.1 | 2026.07.2 | KOReader's | [#3](https://github.com/corentingi/paperknight/issues/3) |

*Works* means the user saw no problem, not that every feature was tried.
Stockfish is built for the Paperwhite 3's ARMv7 processor
([stockfish.md](stockfish.md)). On another device, check that the analysis
board shows scores.

## Board refresh by device

On moves, the board redraws only the changed pixels with the DU4 e-ink
waveform ([eink-refresh.md](eink-refresh.md),
[ADR-0018](adr/0018-du4-board-refresh.md)), only where it is known to work:

| Devices | Board refresh |
|---|---|
| Kindles with the Paperwhite 3's screen driver: Paperwhite 2 and 3, Voyage, Oasis (1st gen.) | DU4: no flash, only changed pixels redrawn |
| Newer Kindles: Oasis 2 and 3, Paperwhite 4 and later, Basic 3 and later, Colorsoft, the Scribes | KOReader's own refresh (no flash, whole squares redrawn) |
| Kobo, PocketBook, others | KOReader's own refresh |

On a Kindle Scribe, v0.8.0 used DU4 and left ghosts and missing pieces.
v0.8.1 fixed it ([#3](https://github.com/corentingi/paperknight/issues/3)).
