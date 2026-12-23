# Edit only the lines DayFocus manages

Daily Markdown used to be parsed into items and rebuilt from them on every save. Anything the parser did not recognise was dropped or reformatted, and an edit another app had just saved was overwritten. A Daily Markdown file is shared with the user's other editors, so DayFocus now keeps the file as its original lines, binds each item to its own **Managed Lines**, and changes only those. Before every save it merges what is on disk, field by field, against the last version it saw.

## Considered Options

- **Rebuild the file, preserving more syntax** (what we did before, extended). Every Markdown feature or plugin we had not thought of would still be a way to lose data.
- **Keep DayFocus data in a separate file or database.** Safe, but it gives up the plain-Markdown single source of truth.
- **Write through Obsidian's CLI or a companion plugin.** Needs Obsidian installed and running, while most of this problem affects any editor.

## Consequences

- A line keeps the formatting its author gave it, even when DayFocus would have written it differently, until the user edits that item.
- `Routines/routines.md` follows the same rules.
- When the same field of an item changes on both sides, the change made in DayFocus wins.
