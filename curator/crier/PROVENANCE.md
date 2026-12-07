# Provenance

| Field   | Value |
|---------|-------|
| Harness | Claude Code |
| Author  | Claude |
| Date    | 2026-12-06 |
| Style   | CONSTITUTION.md and STYLE.md, followed. |
| Rules   | 6a7ebbf6499535cf |
| Review  | **Unreviewed.** Nothing here has been read line by line by a human. |

Origin: a curator project, from the brief of the Architect and the rulings on #1016. It holds the
renderer of findings, which prints each finding of a tool in one of the two forms of STYLE.md §3.
The renderer came from `curator/knoller`, which prints through it. There is no vendored source.

## Package

**Crier is a nimble package that requires its compiler and nothing else.** `src/crier.nim` is the
umbrella, and the modules sit under `src/crier/`. So knoller, the checker and a repository other
than this one can each use it. No rule of crier reads the layout of this repository, and crier
imports no module of knoller.

**Knoller, `audit` and `koch.nim` reach crier by a relative import, as `audit` reaches knoller.**
Koch compiles the three projects as one program from each checkout. A sibling project imported by
its path is not a package, so it needs no requirement and no lock.

- Rejected: Atlas with `requires "crier#<commit>"` in `knoller.nimble`. Koch compiles knoller, so
  koch and the suites of `audit` would each need a `--path` to the clone. The requirement also
  names a commit of `main` that changed the folder of crier, and a project that opens in a pull
  request has none.
- Cost: koch compiles crier, so the pin of crier is the pin of `audit`. The `toolchain.nim` of
  `audit` reports a pin that differs, as it does for knoller.
- Cost: an import of knoller leaves its `src/` for crier. So an install that copies the folder of
  knoller alone lacks crier. Atlas clones the whole repository, so a project that requires knoller
  through Atlas gets crier at the same commit (`curator/knoller/PROVENANCE.md`, Package).

**Each import of crier is the standard library, or a module inside `src/`.** An import that leaves
`src/` reaches a sibling project, which an install of the package does not carry. So the renderer
never depends on knoller, which depends on it. Verified by `suites/test_imports.nim`, which reads
each import of each module under `src/`. Each path must name the standard library or a file inside
`src/`.

**Each build of crier fails on an unused import, as each build of knoller does.** `nim.cfg` at the
root of the package makes the warning `UnusedImport` an error. The compiler reads `nim.cfg` in each
directory above its project file. So the flag reaches the suite that testament runs, and one suite
that runs alone.

- Cost: a build of `koch`, of knoller and of the suites of `curator/audit` reads no configuration
  here. So an unused import in crier fails the suite of crier alone, which `koch check` runs
  whenever crier changes.

## Renderer

**Each finding prints in one of two forms, through `report.nim`.** The terminal form serves a
reader at a terminal, and the line form serves a pipe or a log (STYLE.md §3). A finding is a
`Notice` that holds only the parts that its check knows (D3 a of #1002). So its location shows the
path, the line and the column, each only behind the part before it. The renderer is pure. The
caller reads the terminal, the flag and `NO_COLOR`, and passes what they say.

- The terminal form prints the location and the rule, the summary, the source line with a marker,
  `actual` and `expect`, and `help`. A blank line stands between two blocks, and a block shows
  only where the finding holds its parts.
- The source line shows only where the finding holds its line and the text of that line. The
  marker shows only where it holds a column too.
- A source line over 80 runes shows a window of 80 runes around the span, and `…` marks each
  edge that the window cuts. A finding of width names a line of hundreds of runes, which a
  terminal would wrap.
- Column and span count runes, as the width of a line counts them. A control character of the
  source line prints as its control picture, as `␉`, so the marker stays under its rune.
- The terminal form quotes a value that is empty, or whose edge or control character would hide
  it. So each value stays visible, as Article IV.4 asks.
- Each suite compares the short text of a finding (`brief`), as D3 c of #1002 rules. It holds the
  summary, then the actual after `; got`, the expected value after `; expect` and the help after
  `; help:`, each where held. The rule stands apart, so the text reads as the message.
- The line form reads `path:line:column: rule: actual="…" expect="…" message="…" help="…"`. Each
  value is quoted, with `\`, `"` and each control character escaped, so a finding takes one line.
  Help stands last, so a hook and a log keep each remedy (ruling 7197275206 on #1002).
- Color shows in the terminal form on a terminal alone. `NO_COLOR` set to any text turns it off,
  as no-color.org reads it, and `formOutput` takes the form that a flag forces.
- Verified by `suites/test_report.nim`: both findings of the example of #1002, as that example
  draws them, and each case above.
- Cost: the marker counts each rune as one column. So a wide glyph, as of East Asian text or an
  emoji, shifts the marker to the right of its span.
- Each verb of koch that reports prints each finding and note through the renderer, as knoller
  does. Each hook prints each finding in the line form. A finding of a report of knoller keeps the
  id of its rule there. Each check of koch takes an id `koch.<name>` (D4 a of #1002).

**Each finding takes one of three groups, by who acts on it (#1127).** The Architect ruled the
groups and their words on 2026-11-29.

- `auto` is a finding that a run of knoller fixes: each rewrite. `manual` is a finding that a
  person fixes, since its rule has no fix, or its fix is refused there. `note` asks for no fix.
- `GroupNotice` holds the group on `Notice`, and `Manual` is its first member. So a notice of a
  check, and a notice that a caller builds by hand, is `manual` unless the caller says otherwise.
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
  ruled wraps there, and a row of a path of 20 runes and the longest rule stays under 80 runes.
- Rows of one file stand in order of their first line, then of their rule. A finding of the whole
  file takes no line in its list, and two fixes of one line count two.
- The table counts each rule in the columns `auto`, `manual` and `note`. A rule with findings of
  `auto` comes first, most first, then those of `manual`, then of `note`. A tie takes the order
  of the id. An empty cell is a dim `·`, the head and each rule are dim, and the total row
  is bold, a total of zero dim.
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
  lines, the word `fixed`, each group that the sentence leaves out, and each count of unsettled
  files.
- Cost: the summary of a block is bold too, so the location and the summary differ by their place
  alone.
- Cost: the table names its column `auto` after a run that fixes, where the rows and the sentence
  read `fixed`. Its columns name the groups that the Architect ruled.

## Open questions

- Does the reading of a message as a notice belong here? `initNotice` and `sentenceEnd` of
  knoller cut a message of the form `<sentence>; got <value>.` into summary and actual. Koch reads
  the message of each of its own checks through them, so they read the form of a message, as the
  renderer prints it. They stay in knoller, since this project opened by a move that changes no
  logic. A move would let a tool other than knoller read its messages without knoller. Knoller
  and the audit would then import them from crier.
  - The question waits on such a tool. The doc of `initNotice` asks it too.
