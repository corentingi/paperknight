# Studies

Browse annotated chapters, follow variations, read comments and arrows, and
train interactive chapters. Decision record: [ADR-0011](adr/0011-studies-from-pgn.md).

## Getting a study onto the device

1. Get a PGN. From Lichess: open the study, then *Share & export* → *Study
   PGN*. Private studies need a personal token with `study:read`. Or run
   `make study ID=<8-char id>` (`python -m paperknight_pipeline study <id-or-url>`).
2. Copy the `.pgn` to `koreader/paperknight/studies/`. A file added while
   the Studies list is open shows up when you return to it.

Any PGN works, and each game is a chapter. A PGN from the Lichess website
may lack `[Orientation]`: chapters then open from White's side (from the
side to move for set-up positions). *Flip board* fixes the rest. The
pipeline export always includes it.

- **Folders**: sub-folders of `studies/`, nested as deep as you like, are
  listed first, as `Openings/` with the number of studies inside and
  `done/total ✓` once some are done. The first line of a folder,
  `../  Back to Studies`, or ✕, goes back.
- **Recent studies…**, at the top of the list once a study was opened: the
  last 10 studies, latest first. A tap opens its chapters, with *Continue*.

## What is read from the PGN

| PGN element | Use |
|---|---|
| `[StudyName]` | Study title (else the file name) |
| `[ChapterName]` | Chapter title (else `White – Black`, else `Event`, else "Chapter n") |
| `[Orientation "white"/"black"]` | Board orientation and the student's side in lessons (else White, or the side to move with a set-up `[FEN]`). *Flip board* reverses it per chapter |
| `[ChapterMode "gamebook"]` | Interactive chapter |
| `[FEN]` + `[SetUp "1"]` | Custom starting position |
| `{ text }`, `; text` | Comments (a comment before the first move is the chapter intro) |
| `[%anno "Name", id]` in comments | Comment author (removed from the text) |
| `[%csl Gd4,Re5]` | Circles: brush letter (G/R/Y/B) + square |
| `[%cal Ge2e4]` | Arrows: brush letter + from + to |
| `[%clk …]`, `[%eval …]`, `[%emt …]` | Ignored |
| `!`, `?`, `!!`, `??`, `!?`, `?!`, `$1`–`$6` | Move glyphs, attached to the move (`Bc4!?`) |
| `$7`, `$10`, `$13`–`$19`, `$22`, `$32`…`$146` | Position glyphs: in words in the text panel ("White is slightly better"), as symbols (`+=`, `±`, `+-`, …) in move lists; other codes show as `$n` |
| `( … )` | Variations (nested to any depth) |

## Viewer

- **Board**: the last move is tinted. A circle is a dark ring on the square,
  an arrow a thick dark line with a head. Brush colours are not shown on
  e-ink. A move mark (`!`, `!!`, `!?`, `?`, `??`, `?!`) is a badge in the
  corner of its square: a black disc for good marks, a white ringed disc for
  bad ones.
- **Text panel**: the current move (`12... Nf6!?`), the assessment in words,
  then the comment. It shows the chapter intro at the start and a hint when
  the next move has alternatives.
- **Opening name** ("C50 Italian Game", from Lichess's CC0 list) under the
  move: that of the position shown, or of the last named one before it.
- **Comments** keep their line breaks. A PGN wrapped at 80 columns by a
  tool has its lines joined back into paragraphs.
- **Links** show short (`youtube.com ↗`). Tap one for a QR code of the full
  address, or use ≡ → *Links…*.
- **Move list** beside the board (#, White, Black): the moves up to the one
  shown (framed), then the line that follows. Tap a move to go to it. Swipe
  or drag to scroll. During a lesson it lists only the moves played.
  ≡ → *Hide move list* gives the board the full width and is remembered.
- **Emojis**: KOReader has no emoji font. Copy the monochrome Noto Emoji
  font (OFL, `NotoEmoji-Regular.ttf`) to `koreader/fonts/`. Paperknight adds
  it to the fallback fonts at startup. Noto Color Emoji can't be drawn and
  is ignored.
- Invalid UTF-8 is replaced (old Latin-1 PGNs). Files over 2 MB are
  refused: game databases are not studies.

### Navigation

⏮ start · ◀ back · *Lines* · ▶ forward · ⏭ end of line · *Train*.

- *Lines* picks among the alternatives at the next move, main move first.
- Tapping a move on the board follows it if it exists as a child. Other
  moves are refused.
- Buttons that can't act are greyed.
- At the end of a variation, ▶ returns to the main line, at the move the
  variation branched from. At the end of the main line, ▶ opens the next
  chapter and marks this one as done. Both ask first, so a page-turn key
  pressed once too often doesn't leave the line. A chapter without moves
  opens the next one directly.

### Menu (≡)

*Chapters…* (• marks the current one), *Flip board*, *Hide/Show move list*,
*Links…* (when the panel has links), *Mark chapter as done*, *Mark study as
done*.

*Flip board* is remembered per study file and chapter, and sets the side
trained in lessons. A running lesson restarts from the new side. After a
finished lesson, *Next* opens the next chapter.

### Progress

- **Studies**: long-press a study in the list, or ≡ → *Mark study as done*,
  to put a ✓ after its name. Again to remove it. ≡ → *Hide done studies* in
  the list hides them, and is remembered.
- **Chapters**: a finished lesson puts a ✓ next to its chapter. ≡ → *Mark
  chapter as done* does it by hand. Using *Solution* still counts. Chapters
  without moves don't count. When every chapter is done, the study gets its
  ✓, which stays until you remove it.
- **Continue**: once you have opened a chapter of a study with several,
  its list starts with *▶ Continue*, which reopens the last chapter read.

Marks, flips and *Continue* are stored in `progress.sqlite` by **file name
and chapter number**, not by folder. Moving a study between folders keeps
them. Renaming the file loses them, unless `studies/RENAMES.txt` lists the
rename (one `old name<TAB>new name` per line; the shipped collection uses
it). The state then moves when the Studies list opens, if the new name has
none. Two studies with the same file name share their marks. If a
re-downloaded study gained chapters in the middle, the marks of the later
chapters shift.

### E-ink refresh

Steps use non-flickering partial refreshes: the area from board to buttons,
or the whole screen on a new chapter, ⏮/⏭ or a lesson start. KOReader
flashes once every N of them, N being *Screen → E-ink → Full refresh rate*
(*Never* works, *Avoid flashing* is honoured). Openings and puzzles do the
same.

## Interactive chapters (Lichess gamebook rules)

The student plays the side the board is oriented to.

1. At the student's turn, the main-line move is correct. It is played, then
   the opponent's main-line reply after a short pause.
2. A move that exists as a variation is a known mistake: its comment is
   shown, then the student goes back and retries.
3. Any other move: "Not the move", retry.
4. The chapter ends when the main line ends, and the final comment is shown.
5. *Hint* marks the square of the piece to move. *Solution* plays the
   expected move.

Any chapter can be trained with **Train**, with the same flow, as the
chapter's orientation. There, a move found in a variation is a *sideline*
("find the main move"), not a mistake. The annotator's arrows and circles
are hidden on the student's turn, since they often point at the answer.

The opponent plays after a short pause, unless the position just shown has
a comment: the lesson then waits for **Next**. The status line ("Your
move", "Correct!", the summary) always shows above the comment, and the
panel never shows upcoming moves.

**Browse** leaves the lesson at the current position. **Restart** starts
over. If the main line has an illegal move, the lesson stops with a message
and **Browse** remains.
