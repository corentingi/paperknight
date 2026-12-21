# Openings trainer

Drill your own repertoire with spaced repetition. Decision record:
[ADR-0012](adr/0012-openings-trainer.md).

## Getting a repertoire onto the device

A repertoire is a PGN file in `koreader/paperknight/repertoires/`. The
easiest source is a Lichess study (see [studies](studies.md)). Then open
*Paperknight → Openings*.

Write it like this:

- One chapter per opening, or per opponent reply.
- `Orientation` is the side you play. Lichess sets it from the chapter's
  board orientation, and `make study ID=…` keeps it. Without it you play
  White, or the side to move from a set-up `[FEN]`. ≡ → *Play the other
  side* switches a chapter, and is remembered.
- At **your** turn, the main move is your repertoire move. Other moves are
  known mistakes: playing one shows its comment.
- At the **opponent's** turn, every variation is a reply to learn.

## The list

Each repertoire shows `N due · M new`: moves to review today, and new moves
you can still learn today (10 per day and repertoire).

Reading a repertoire takes seconds. The first time, the list says *Loading
repertoires…* and caches the result in `koreader/settings/paperknight/cache/`.
Later it opens without reading the files. A file that changes is read
again, and so is every file after an update that changes how moves are
checked. The cache folder can be deleted at any time.

## A session

Lines are played from the chapter's start. The opponent's moves are played
for you, and so are your known moves that are not due. The trainer stops at
each move it asks, new or due. ≡ → *Play my known moves too* (remembered)
makes you play every move again.

- **New move**: shown as an arrow ("New move: play Nf3") with the PGN's
  comment. Play it to learn it. It is tested again later in the session.
- **Review**: find the move. Right first time, it comes back in 1 day, then
  3, then at longer intervals. A wrong move, *Hint* or *Solution* brings it
  back in the same session and restarts the interval.
- A right move gets a ✓ on its piece. If it has a comment, the opponent
  waits: read it, then *Continue* or the page-turn key.
- With *Play my known moves too*, a wrong answer on a known move counts as
  a failure too.
- *Next line* follows a finished line. When nothing is due and today's new
  moves are learned, the session ends with a summary.

The panel shows the instruction (a new move, a wrong one), then the
annotator's words. The opening name ("C20 King's Pawn Game") and the counts
are in the title bar. The move list beside the board shows the moves so far,
never the move to find (≡ → *Hide move list*, remembered). A disc in the
board's bottom-left corner (○ White, ● Black) shows when it is your move.
Badges, assessments and links (≡ → *Links…*) work as in studies.

Positions reached by different move orders share one review. If two lines
of a file play different moves in the same position, the first wins and the
other line stops there.

Reviews are stored in `koreader/settings/paperknight/progress.sqlite` by
file name. Renaming a repertoire starts its history over.
