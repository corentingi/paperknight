# Master games — Guess the move

*Master games* (home screen) lists famous games, from Anderssen's Immortal
Game (1851) to Ding – Gukesh (2024). Open one and play the master's side:

- The opening is played for you, up to the last named position.
- At each of your moves, play the move you think the master played. The
  master's move is then played whatever you chose, then the reply.
- **✓ the master's move** scores 2 points. **A good move too** scores 1:
  Stockfish rates it about as well as the master's. Otherwise the panel
  shows what was played and Stockfish's view of both moves.
- **Key moments** are positions where one move stands out. The panel says
  so before you move.
- **Hint** circles the piece the master moved, and the move then counts as
  a good move. **Show move** plays it for no point.
- At the end: the moves found, the key moments, a percentage. The list
  shows the best percentage of each game. A game in progress comes back
  with *Continue* at the top of the list.
- **☰**: guess the other side's moves instead, start again, the move list,
  the list of games. **Analyse**, or a tap in the move list, opens the game
  on the analysis board.

You play the winner's side by default, White in a draw.

## The data

`plugin/paperknight.koplugin/data/games.tsv` is built on a PC
([ADR-0021](adr/0021-master-games.md)):

    make games STOCKFISH=/path/to/stockfish GAMES_THREADS=2

- The list is `pipeline/data/master-games.tsv`: one line a game, with the
  players' surnames as PGN Mentor writes them, the year and the result.
  When a player's file has several matching games, add the round or a piece
  of the moves (`Qxf3`). Title and note are ours.
- Moves come from PGN Mentor's player files
  (`https://www.pgnmentor.com/players/<name>.zip`), cached in
  `build/downloads/pgnmentor/`. The site refuses Python's default
  User-Agent, so the pipeline names itself and waits between downloads.
- Stockfish, a PC binary such as `stockfish-ubuntu-x86-64-avx2`, scores
  every position after the opening at depth 14: its three best moves, and
  the master's move if it is not among them. A game takes a minute or two
  on a laptop with 2 threads. Answers are cached in
  `build/downloads/games-analysis/`, so adding a game only analyses that
  game.

The file format is described at the top of
`pipeline/paperknight_pipeline/games.py`.
