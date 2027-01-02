# Provenance

| Field   | Value |
|---------|-------|
| Harness | Claude Code |
| Author  | Claude |
| Date    | 2026-12-06 |
| Style   | CONSTITUTION.md and STYLE.md, followed. |
| Rules   | ef778f1bf315d854 |
| Review  | **Unreviewed.** Nothing here has been read line by line by a human. |

Origin: a curator project, from the brief of the Architect and the rulings on #1016. It holds the
renderer of findings, which prints each finding of a tool in one of the two forms of STYLE.md §3.
The renderer came from `curator/knoller`, which prints through it. There is no vendored source.

## Package

**Crier is a nimble package that requires its compiler and nothing else.** `src/crier.nim` is the
umbrella, and the modules sit under `src/crier/`. So knoller, the checker and a repository other
than this one can each use it. No rule of crier reads the layout of this repository, and crier
imports no module of knoller.

**Knoller, `overseer` and `koch.nim` reach crier by a relative import, as `overseer` reaches
knoller.** Koch compiles the three projects as one program from each checkout. A sibling project
imported by its path is not a package, so it needs no requirement and no lock.

- Rejected: Atlas with `requires "crier#<commit>"` in `knoller.nimble`. Koch compiles knoller, so
  koch and the suites of `overseer` would each need a `--path` to the clone. The requirement also
  names a commit of `main` that changed the folder of crier, and a project that opens in a pull
  request has none.
- Cost: koch compiles crier, so the pin of crier is the pin of `overseer`. The `toolchain.nim` of
  `overseer` reports a pin that differs, as it does for knoller.
- Cost: an import of knoller leaves its `src/` for crier. So an install that copies the folder of
  knoller alone lacks crier. Atlas clones the whole repository, so a project that requires knoller
  through Atlas gets crier at the same commit (`curator/knoller/PROVENANCE.md`, Package).

**No import of crier reaches a sibling project.** An install of the package does not carry one, and
the renderer never depends on knoller, which depends on it. The check `koch.project-import` holds
it, from a table of reaches (`curator/overseer/PROVENANCE.md`, Imports).

**Each build of crier fails on an unused import, as each build of knoller does.** `nim.cfg` at the
root of the package makes the warning `UnusedImport` an error. The compiler reads `nim.cfg` in each
directory above its project file. So the flag reaches the suite that testament runs, and one suite
that runs alone.

- Cost: a build of `koch`, of knoller and of the suites of `curator/overseer` reads no configuration
  here. So an unused import in crier fails the suite of crier alone, which `koch check` runs
  whenever crier changes.

**`tests/probes.nim` does once what somebody waits on crier for, so `koch check-costs` holds its
cost** (`curator/overseer/PROVENANCE.md`, Costs of probes).

- It renders 20 findings in each form, the end of a run, and the rows of a run that fixes them.
  Each finding names a file of its own, as a run over a whole tree gives them. A finding with a mark
  on two spans, or with a list of expected items, has no probe yet.
- Cost: that file marks its routines with a module of tallier, by a relative path. So it builds
  beside tallier alone, and `src/` still builds from its own folder.

## Renderer

**Each finding prints in one of two forms, through `report.nim`.** The terminal form serves a
reader at a terminal, and the line form serves a pipe or a log (STYLE.md §3). A finding is a
`Notice` that holds only the parts that its check knows (D3 a of #1002). So its location shows the
path, the line and the column, each only behind the part before it. The renderer is pure. The
caller reads the terminal, the flag, `NO_COLOR` and `TERM`, and passes what they say.

- The terminal form prints the location and the rule, the summary, the source line with a marker,
  `actual` and `expect`, and `help`. A blank line stands between two blocks, and a block shows
  only where the finding holds its parts. So a finding with no summary prints no blank block.
- The source line shows only where the finding holds its line and the text of that line. The
  marker shows only where it holds a column too.
- A source line over 80 runes shows a window of 80 runes around the span. A quarter of them stand
  before it, and `…` marks each edge that the window cuts. A finding of width names a line of
  hundreds of runes, which a terminal would wrap.
- The line, the column and each span are `Natural`. So a negative value fails where the caller
  builds the notice, and never inside the renderer (Article IV.4). A span past the end of its line
  is cut to that line before it adds to a column, so no width overflows.
- Column and span count runes, as the width of a line counts them. A control character of the
  source line prints as its control picture, as `␉`, so the marker stays under its rune.
- Each control character that the renderer escapes or pictures is one of ASCII. Cost: a control
  character of Unicode past ASCII, as U+0085, prints as written.
- The terminal form quotes a value that is empty, or whose edge or control character would hide
  it. So each value stays visible, as Article IV.4 asks.
- Each suite compares the short text of a finding (`brief`), as D3 c of #1002 rules. It holds the
  summary, then the actual after `; got`, the expected value after `; expect` and the help after
  `; help:`, each where held. The rule stands apart, so the text reads as the message.
- The line form reads
  `path:line:column: rule: actual="…" expect="…" message="…" identity="…" help="…"`. Each value
  is quoted, with `\`, `"` and each control character escaped, so a finding takes one line. Help
  stands last, so a hook and a log keep each remedy (ruling 7197275206 on #1002).
- The path, the name of a source and the rule print bare in the line form. Each control character
  of ASCII in them still takes the same escape, as `\n`. So a newline of a path keeps the finding
  on one line. Cost: a backslash of a path prints as written, so `a\nb` can read as either.
- Color shows in the terminal form on a terminal alone. `NO_COLOR` set to any text turns it off,
  as no-color.org reads it, and so does a `TERM` of `dumb`, which draws no color. `formOutput`
  takes the form that a flag forces. Assayer copies the rule on color, and names this one.
- Verified by `suites/test_report.nim`: both findings of the example of #1002, as that example
  draws them, and each case above.
- Cost: the marker counts each rune as one column. So a wide glyph, as of East Asian text or an
  emoji, shifts the marker to the right of its span.
- Each subcommand of koch that reports prints each finding and note through the renderer, as knoller
  does. Each hook prints each finding in the line form. A finding of a report of knoller keeps the
  id of its rule there. Each check of koch takes an id `koch.<name>` (D4 a of #1002).

**Each finding takes one of three groups, by who acts on it (#1127).** The Architect ruled the
groups and their words on 2026-11-29.

- `auto` is a finding that a run of knoller fixes: each rewrite. `manual` is a finding that a
  person fixes, since its rule has no fix, or its fix is refused there. `note` asks for no fix.
- `GroupNotice` holds the group on `Notice`, and `Manual` is its first member. So a notice of a
  check, and a notice that a caller builds by hand, is `manual` unless the caller says otherwise.
  Its member `Incomplete` counts under `note`, as Optional parts says.
- A note takes the mark `note` after its rule, in both forms, in bold yellow. The mark names its
  group, so a reader of either form sees that no fix is asked. It replaces the mark `warning` of
  D2 a of #1002. Each reader of the mark in knoller, the audit and koch reads `note`.
- Verified by `suites/test_report.nim`, for the mark in both forms.

**A run at a terminal ends in rows of `auto`, a block of each other finding, a table and one
sentence (#1127).** `renderRows` renders the rows, `render` each block, and `renderTally` the
table and the sentence. The caller prints them in that order, as `joined` of knoller does.

- The rows join the findings of `auto` of one file and rule, so a run of 33 rewrites takes 11
  rows on the PGA library. The path prints once for each file. The lines, the rule and the count
  follow, as `4 auto` under `--check` and `4 fixed` after a run that writes the fixes.
- The columns align across rows. A list of lines wraps after a comma at 22 runes, under its
  column, and is never cut. So a reader reads each line of each row. The mock that the Architect
  ruled wraps there.
- A row of a path of 20 runes, a rule of 23 runes and a count of two digits stays within 80 runes.
  The longest rule of knoller is 23 runes. A caller that gives a longer rule gets a longer row, as
  koch does, which adds the article to the id.
- Rows of one file stand in order of their first line, then of their rule. A finding of the whole
  file takes no line in its list, and two fixes of one line count two.
- The table counts each rule in the columns `auto`, `manual` and `note`. A rule with findings of
  `auto` comes first, most first, then those of `manual`, then of `note`. A tie takes the order
  of the id. An empty cell is a dim `·`, the head and each rule are dim, and the total row
  is bold, a total of zero dim. Each name of the head aligns to the width of its column, so it
  stands over a total that is wider than the name.
- The sentence reads `37 findings in 6 files: 33 auto, 4 manual.` It counts each finding of each
  group, and each file that holds one. It leaves out each group that holds none. A run of no
  finding prints `0 findings.` alone, with no table.
- Verified by hand: the run on the PGA library that `curator/knoller/PROVENANCE.md`, Renderer,
  records gives 33 rewrites in 11 rows, and the sentence above.
- Each file that the fixers do not settle counts last, as `0 findings; 1 file unsettled.`. Such a
  file is no finding, since the fault is in the tool, but it fails the run. So `0 findings.` never
  stands beside exit 1.
- The location of a block prints bold, in the default color of the terminal. The path and the
  lines of a row are bold too. Cyan stays the color of the label `help` alone. Every other color
  stays: the rule is dim, `actual` red, and `expect` green.
- Verified by `suites/test_report.nim`: the rows, the table and the sentence of the mock of
  #1127, character for character, with each color. It also holds the wrap of each list of 1 to 40
  lines, and the word `fixed`. It holds each group that the sentence leaves out, and each count of
  unsettled files.
- Cost: the summary of a block is bold too, so the location and the summary differ by their place
  alone.
- Cost: the table names its column `auto` after a run that fixes, where the rows and the sentence
  read `fixed`. Its columns name the groups that the Architect ruled.

## Optional parts

**Each need of ricysoho is an optional part of a finding, in the style of the core.** The
Architect ruled it on 2026-11-30, on #1016. The core is the form of knoller, as this renderer
prints it. A finding that holds none of the new parts prints the core blocks alone.

- Verified by `suites/test_report.nim`: both examples of the ruling, line for line, with color
  aside. Each case of the core holds its text beside them.
- The examples differ from crier in the gutter alone. The ruling draws the number of the line two
  runes further left. Crier keeps its gutter, which indents two runes as each block does. It
  aligns the number in `WIDTH_GUTTER` runes, as the example of #1002 draws it.

**A finding holds its message as text, and crier holds no catalog of messages.** The caller picks
the language and gives its words, as ricysoho picks English or Lojban from tables of its own. The
Architect ruled it on 2026-12-19, on #1016 (D3 b).

- Crier builds a catalog, a message as a key with its arguments, only when a second tool needs it.
  The ruling of 2026-11-30 allows that form, and one caller alone would shape it.
- Rejected: a catalog first, with ricysoho as its one caller. Ricysoho already holds its words in
  each language, so crier would repeat that lookup for one tool.
- Cost: a finding holds the words of one language. A switch of language builds each finding again.
- Cost: a tool that wants words as data asks for the catalog on an issue of crier first.
- Cost: where a catalog comes, ricysoho moves its words into it, a second change of its words.
- Guaranteed by the type: `Notice.summary` is a `string`, so no key reaches the renderer.

**A finding marks each span beside its primary span, with a broken dim marker and a label.**
`spans_secondary` holds each `Span`, with its column, its width and its label. The primary span
stays the column and the span of the notice, so a caller of no other span sets those two alone.

- The marker of each such span is `┄`, dim. The marker of the primary span is drawn over it, so
  the primary stays whole where two spans overlap.
- Each label takes a line of its own below the markers, at the column of its span, in the order
  that the finding gives. So no two labels overlap, and each label costs a line.
- Such a span shows only beside a primary column, since the ruling sets it beside the word that
  stops the sentence.
- The window holds the start of the primary span. A span that the window cuts shows its part
  inside, the primary among them. A span outside the window shows no marker and no label.
- The line form shows no marker, so it shows no such span either.
- The primary span takes a label too, in `label`. The ruling gives each span a label, and names
  the first one primary. So its label stands first, in the color of its marker. An empty label
  prints no line, as the ruling draws the primary.
- Rejected: one list of spans, whose first member is primary. Each caller in knoller and overseer
  sets `column` and `span`, so the list would hold the primary span a second time.
- Cost: a span lies on the line of the finding alone. So a sentence that opened on an earlier
  line shows no marker where it opened.
- Cost: a span that lies wholly under the primary span shows no `┄`. Its label still prints at
  its column, under a marker of the primary.
- Verified by `suites/test_report.nim`: each pair of a primary span and one more span inside a
  line of 6 runes. It also holds a width of zero, and a span past the end of the line. It holds
  the left and the right cut of the window, and the label of the primary span.

**A finding that is not finished yet takes the mark `incomplete` after its rule, and a soft
block.** `GroupNotice.Incomplete` holds this state. The mark prints in both forms, in bold yellow,
as the mark `note` does.

- The block is soft: the span, the marker and `actual` take yellow where a wrong finding takes red.
  No other part changes its color. So without color, the mark alone sets the block apart.
- The table counts each incomplete under `note`, since it asks no fix yet. The sentence counts it
  as a note too, so the sentence and the table agree. It takes no row, which holds `auto` alone.
- Rejected: a flag beside the group. A flag beside `manual` or `auto` would make a state that the
  ruling does not define.
- Cost: `GroupNotice` gains a member. So a `case` over its members with no `else` breaks, and so
  does an array literal over them. The version rises in `Y`, and no caller in this repository
  has either.
- Verified by `suites/test_report.nim`: the mark in both forms, each color, and the count in the
  table and the sentence.

**`expect` can sum up items, as a rule of grammar sums up its word classes.** `expected_items`
lists each item, and `expected_noun` names them after their count. The terminal form prints the
count after the value of `expect`, dim, as `bridi-tail (43 word classes)`.

- The count comes from the list, so the two cannot disagree. `Noun` holds a word for a count of
  one and a word for each other count, as English needs. A count with no noun prints alone.
- `render` takes `is_verbose`, which a tool sets from its `--verbose`. Then the terminal form lists
  each item under the value of `expect`. The list wraps after a comma at 80 runes, and never cuts
  an item.
- The items belong to `expect`, so none print where a finding holds no expected value.
- The line form keeps `expect` as the summary, and gives no items. The ruling lists them on a page
  or under `--verbose`, and the design of ricysoho on #1124 gives none in its line.
- Cost: a noun holds two numbers, as English counts. A language with more numbers waits for the
  catalog, so for a second tool that needs one.
- Cost: a tool that reads the line form gets the summary alone.
- Cost: the list joins items with `, `, so an item that holds `, ` reads as two items there.
- Verified by `suites/test_report.nim`: the count in each number, each color, the line form, and
  the wrap of each list of 1 to 60 items.

**A finding can name a source that is no file.** `source_name` holds the name, as `live text`.
The location prints it in angle brackets, as `<live text>`, with the line and the column after it,
as after a path.

- The renderer adds the brackets. So no name of a source reads as a path, and each tool writes
  such names alike.
- A path wins where a finding names both, since a file locates a finding more exactly.
- The sentence counts files by path alone, so a source that is no file counts no file. A row of
  `auto` names the source by its name.
- The caller gives the line and the column. A tool that holds a byte offset counts them in its
  own text, as the Architect ruled on #1236 (D1 a, 2026-12-07).
- Rejected: the renderer counts them from a byte offset. The notice would hold the whole text,
  where it holds one line now, and only ricysoho holds an offset.
- Rejected: crier exports a helper that counts them. One tool alone would call it. A second tool
  that holds byte offsets would give it a second caller.
- Cost: each tool that holds a byte offset writes its own count of the line and the column. A
  second such tool repeats that code.
- Cost: a name that the tool gives in brackets prints in two pairs. Where a finding names a path
  too, the name shows nowhere.
- Verified by `suites/test_report.nim`: the location in both forms, a path beside a name, the
  sentence, and the row.

**A finding can hold an identity, which the line form prints after its message.** `identity`
holds a hash that the caller gives. A log then drops a duplicate, and a page keeps a card in place
as the text grows. The ruling makes it a hash of the rule, the part, the offset in that part, and
`actual`.

- The terminal form shows none, since a person reads no hash. The short text leaves it out, since
  it names the finding and is no part of its message.
- The caller hashes the parts, as it counts the line and the column, by ruling D1 a of #1236.
- Rejected: crier hashes the parts. Only ricysoho holds a part and an offset now, so a helper
  would serve one tool.
- Cost: each tool hashes its own parts, so two tools can form an identity in two ways.
- Verified by `suites/test_report.nim`: the key in the line form, its quote, no key where empty,
  the terminal form in both modes, and the short text.

## Open questions

- Does the reading of a message as a notice belong here? `initNotice` and `sentenceEnd` of
  knoller cut a message of the form `<sentence>; got <value>.` into summary and actual. Koch reads
  the message of each of its own checks through them, so they read the form of a message, as the
  renderer prints it. They stay in knoller, since this project opened by a move that changes no
  logic. A move would let a tool other than knoller read its messages without knoller. Knoller
  and overseer would then import them from crier.
  - The question waits on such a tool. The doc of `initNotice` asks it too.
- Should a span reach a line other than the line of the finding? A sentence of ricysoho can open
  on an earlier line. A `Span` could hold its line and the text of that line, and the renderer
  would print each line in order.
  - The question waits on ricysoho, whose live text needs one line now.
- Should the line form give the items of `expect`? A key such as `expect_items` could hold them,
  with a line break between two items, which `quoted` escapes.
  - The question waits on a tool that reads the items from a pipe.
