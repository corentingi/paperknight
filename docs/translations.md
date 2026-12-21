# Translations

Paperknight follows KOReader's language (*Settings → Language*, then
restart). French is included. Other languages show in English.

## How it works

KOReader's catalogue has none of the plugin's strings, so the plugin's
modules take `_` from `pkgettext.lua`, not KOReader's `gettext`. A string
is looked up in the plugin's catalogue for the current language
(`l10n/<lang>.po`, read on first use; `fr_CA` falls back to `fr`), then in
KOReader's (common words such as *Cancel*), else shown as written.
`_meta.lua` keeps KOReader's `gettext`, since KOReader reads it before the
plugin's modules load.

Catalogues are plain `.po` files (msgid and msgstr only, no plurals or
contexts), read by a small parser in `pkgettext.lua`.

## Adding or updating a language

    python3 tools/l10n/l10n.py extract   # build/l10n/paperknight.pot: every string and where it is used
    python3 tools/l10n/l10n.py check     # every catalogue (part of make lint)

1. Copy the template to `plugin/paperknight.koplugin/l10n/<lang>.po`
   (KOReader's code for the language: `de`, `es`, `pt_BR`…), or open the
   existing catalogue.
2. Fill in the `msgstr` lines. Keep the placeholders (`%1`, `%2`…) and the
   line breaks (`\n`). Placeholders may change order. To add many at once:
   `python3 tools/l10n/merge.py <lang> new.tsv`, one `msgid<TAB>msgstr` per
   line, `\n` for a line break.
3. Run the check. It fails on a broken file, a placeholder lost or added,
   or an entry the code no longer has. It lists untranslated strings, which
   show in English and are not an error.

In the code, mark every user-facing string with `_("...")`. It must be a
literal, since the extractor reads the calls, not variables. Use
`T(_("%1 to move."), side)` for templates, and never concatenate translated
pieces.

French uses a no-break space before `:`, `?`, `!` and `%`.
