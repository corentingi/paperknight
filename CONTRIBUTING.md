# Contributing to Paperknight

Reports from real devices help most. [Open an issue](https://github.com/corentingi/paperknight/issues/new/choose):
there is a form for a problem and one for how Paperknight runs on your
e-reader. *Settings… → Report a problem…* shows the address as a QR code,
with the versions the form asks for.

## Working on the code

Setup is in the [development guide](docs/development.md). A desktop KOReader
runs the plugin and its end-to-end scenarios headless, so no Kindle is
needed. `make help` lists the targets.

1. **`make check` passes before a commit.** It runs the linters, the Lua
   specs, the pipeline tests, the installer tests and the end-to-end
   scenarios. CI runs the same on every push and pull request.
2. **A new test must fail without its fix.** Revert the fix, run the test,
   see it fail, restore the fix.
3. **Commit messages follow [Conventional Commits](https://www.conventionalcommits.org):**
   `type(scope): summary`. Types: `feat`, `fix`, `perf`, `refactor`,
   `docs`, `test`, `build`, `ci`, `chore`. The scope is the area (`puzzles`,
   `studies`, `openings`, `play`, `games`, `board`, `dist`…). The `feat`,
   `fix` and `perf` subjects become the release notes, in the app too:
   write them for users.
4. **A decision that is costly to reverse gets an ADR** in
   [`docs/adr/`](docs/adr/) (template `0000-template.md`). A behaviour
   change updates `docs/`.

Check chess data in tests and fixtures with python-chess first (legality,
castling rights, SAN). Don't commit Lichess study text, whose licence is
unclear: write your own fixtures.

## Translations

A new language is one `.po` file: see [docs/translations.md](docs/translations.md).

## Licence

GPL-3.0-or-later ([LICENSE](LICENSE)), for contributions too. Credits:
[docs/credits.md](docs/credits.md).
