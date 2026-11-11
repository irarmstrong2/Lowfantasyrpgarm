# Coding follow-up from the Morrow and cellar art pass

The visual changes are on the existing rigs, hinges and interaction script. The focused
`morrow_art` and `cellar_exit_art` suites pass, as do `wardrobe`, `items`, `smoke`, `raid`
and `enemies` (with the lieutenant bark-alias fix in `49379e5`).

One test diagnostic needs a coding-side look:

- `items_test.gd` prints `String formatting error: unsupported format character` in `_data`
  even though it reports `ITEMS TEST PASSED`. This was also present before this art pass.

Morrow keeps the officer's existing combat clips, timing and hitboxes, with an ordinary
idle pose and a shorter sword mesh. No limp animation is added; the leg brace is visual.
