# Provenance

| Field   | Value |
|---------|-------|
| Harness | Claude Code |
| Author  | Claude |
| Date    | 2026-10-04 |
| Style   | CONSTITUTION.md and STYLE.md, followed. |
| Rules   | 64efc07a116a6ad3 |
| Review  | **Unreviewed.** Nothing here has been read line by line by a human. |
| Pruned  | 22a8d51ea4cdeba3b10255f084c1cca6f0ecd49d |

Origin: a curator project, from the brief of the Architect. It holds the fixers of `koch fix`,
and the compiler that serves each pin. Most fixers read the text of one file alone. The fixers of
type conversions and of renames, and the rule of markers, ask the semantic pass of the compiler. The
rule of pure routines asks `nim check`, and the rule of needless parentheses asks the parser.

Knoller holds the checks of one Nim file too, which the static pass of `curator/overseer` calls.
There is no vendored source.

## Package

**Knoller is a nimble package whose nimble file requires its compiler alone.** One tool of the
package needs a second one, which a feature requires (`## Stages of one run`). `src/knoller.nim`
is the umbrella, and the modules sit under `src/knoller/`. No rule of knoller reads the layout of
this repository. Its source also reaches the umbrella of crier beside it, so another repository
installs knoller from a clone of this one, as Atlas makes it.

**Another repository takes knoller through the package of this whole repository.** One line of Atlas
gives it, and Atlas writes the search path itself (`curator/overseer/PROVENANCE.md`, Package of
repository). That record gives each rejected form and each cost.

- `curator/assayer` still requires knoller by an override of `atlas.config`, since the restore of
  koch runs no install hook (`curator/assayer/PROVENANCE.md`, Package).

**`overseer` reaches knoller by a relative import, as `koch.nim` reaches `overseer`.** A sibling
project imported by its path is not a package, so it needs no requirement and no lock.

- Rejected: a `--path` in `koch.nim.cfg`. It reaches the compile of koch alone, so the suites
  of `overseer` would need a second configuration.
- Rejected: Atlas with `requires "knoller"`. It needs a lock, a fetch of this repository over
  the network, and a new lock for each change of knoller.
- Rejected: `nimble develop`, which writes state outside the repository.
- Cost: koch compiles knoller, so the pin of knoller is the pin of `overseer`. The `toolchain.nim`
  of `overseer` reports a pin that differs.

**Crier is the one sibling project that knoller reaches by path, through its umbrella.** Overseer
reaches knoller the same way. Koch compiles both as one program, and Atlas clones the whole
repository. So crier stands beside knoller in this repository and in each clone that Atlas makes.
The check `koch.project-import` holds it, from a table of reaches
(`curator/overseer/PROVENANCE.md`, Imports).

- The table gives the umbrella of crier alone, so no module of crier is reached by a wider path
  (Article I.6). The umbrella of knoller exports none of crier, so each caller imports crier too.
- Rejected: crier as a package that `knoller.nimble` requires. Koch compiles knoller, so koch and
  the suites of `overseer` would each need a `--path` to its clone (`curator/crier/PROVENANCE.md`,
  Package). Each change of crier would also move the commit of the requirement.
- Rejected: Nimble as a route of install, by the ruling on #1449. Nimble builds a copy of the
  folder of knoller alone, and that copy lacks crier. Of the routes that ran, only the requirement
  above built.
- Rejected: symbolic links to crier inside `src/`. Nimble copies each link as a link, so the
  import fails the same way.
- Verified by hand with Nimble 0.26.2 and Nim 2.4.2, 2026-12-17, in a scratch project outside
  this repository. `nimble install` of the folder of knoller failed to open
  `../../../crier/src/crier`, with and without the links. With `import crier` and a requirement
  of crier by address, folder and full commit, it built the command line, and `--help` ran.
  Nimble read the `?subdir=` form of that address. It needs its package list, which the proxy of
  the machine of a delegate refuses with status 405. So an empty list stood in its folder.
- Verified by hand with Nim 2.4.2, 2026-12-07, in a scratch project outside this repository. The
  whole tree lay under `dependencies/knoller`, as Atlas lays out its clone. A program that imports
  `knoller` built there, and printed the short text of a report through crier.
- Cost: an install that copies the folder of knoller alone lacks crier. Verified by hand in the
  same scratch project: a copy of `src/` of knoller alone fails to open `../../../crier/src/crier`.

**Each build of knoller fails on an unused import.** `nim.cfg` at the root of the package makes
the warning `UnusedImport` an error. The compiler reads `nim.cfg` in each directory above its
project file. So the flag reaches the suite that testament runs, one suite that runs alone, and the
command line built from the root of the repository.

- Rejected: the flag in the `cmd` of the stub. It reaches the build that testament runs, and no
  other.
- Verified by hand with Nim 2.2.12, 2026-10-06, and with Nim 2.4.0, 2026-10-29. An unread
  import in a module of `src/` fails `nim c` of `tests/test_suites.nim`, of one suite alone that
  imports the module, and of `src/knoller.nim`. An unread import in a suite fails `nim c` of the
  stub and of that suite. Through `koch test`, testament reads the flag too.
- Cost: a build of `koch` and the suites of `curator/overseer` read no configuration here. So an
  unused import in knoller fails the suite of knoller alone, which `koch check` runs whenever
  knoller changes.

## Reports and rules

**Each report names a rule, and the caller cites its article.** A rewrite reports its path, its
line and its `Rule`. A finding of a check also reports its message, which ends with the value it
got (Article IV.4). The name of a rule is the string of its enum member, such as `expression
spacing`. `koch fix` prints the id of the rule with its article, as in `expression-spacing (X.9)
fixed` (ruling D2 a of #1139). `curator/overseer` holds the article of each rule in `CITATIONS`,
indexed by `Rule`, so a new rule without a citation does not compile there.

- The id of a rule is the slug of its name, such as `expression-spacing`. The id is stable, so a
  tool can read the output of the command line. Verified by `suites/test_rules.nim`: each rule
  has an id of its own.
- A rule states one rewrite, so the caller cites one article for it. One check that makes two
  rewrites, which two articles state, reports each under a rule of its own (D1 c of #563). So
  `import-brackets` joins the imports of one directory (X.5), and `module-bracket` drops the
  bracket of one module (STYLE.md §5).
- A message of a check names no article. It reads `<sentence>; got <value>.`, or `<sentence>.`
  where it gives no value. The Architect chose this shape (D2 a of #505). Knoller runs on any
  repository, whose charter need not be this one, and the README lists the id that each line
  names. The one shape lets a caller find where the sentence ends, and `koch` cites the article of
  the rule there.
- Verified by `suites/test_rules.nim`. The messages of `checkBlanks`, `checkDefaults` and
  `checkFenceHeld` hold no article. No string literal under `src/` holds `§`, or `(` before a
  Roman numeral and a dot.
- Rejected: the article written into each message. `CITATIONS` would then stand twice, and each
  message would cite the charter of this repository wherever knoller runs.
- Cost: no suite of knoller holds the text that `koch` prints. The suite `test_findings.nim` of
  `curator/overseer` holds it, article included, through the real check of each message that `koch`
  prints.

## Renderer

**Crier renders each finding of knoller (`curator/crier/PROVENANCE.md`, Renderer).** Knoller reads
each report as a `Notice` of crier (`toNotice`), and the message of any check so too
(`initNotice`).

- A message cuts at its first `; got ` outside a code span, and a code span runs to the next run
  of as many backticks (`sentenceEnd`). So a sentence that quotes ``…; got `{value}`.`` ends after
  the quote. The sentence is the summary, with its first letter lowercase (`initNotice`). The
  value after `; got ` is the actual, out of the code span that it stands in whole.
- Cost: a backtick in a sentence that no run of as many backticks closes pairs with the backtick of
  the value. The sentence then runs to its closing period. No message of knoller holds such a
  backtick, and reading holds that.
- A sentence that names an absence ends without `; got `, so the notice holds no actual. Article
  IV.4 never takes an in-range value for an absence, and `none` would read as one.
- Verified by `suites/test_reports.nim`: each case above, and a message of a check of koch, whose
  rule no `Rule` names.

**Each finding of knoller holds each part that its check knows (#1127).** A check gives the column
and span of the text that breaks its rule, the value that the rule asks for, and help. A part that
the check does not know stays empty, as D3 a of #1002 rules. So the terminal form shows a marker
and `expect` wherever a check can place them. Crier, the project of error messages (#1016), takes
this design as the base of each renderer for a terminal (ruling 7255019616).

- Column and span come from the byte offsets that a check reads, in runes of the line (`placed`,
  `placedIn` of `reports.nim`). A name takes the place of its token on the line of its
  declaration (`placedName`). A parameter on a line below its signature takes no column, since
  the report names the line of the signature.
- A nuance off its step marks the spaces after its marker, and a summary of a doc marks its text.
  A generated doc marks the first line of its first literal, and a claim that a value opens
  marks that value.
- The expected value is the value that the rule asks for. It is a count, a sorted list, a name
  in its case or cut, or the text that the fix writes, as `float(x)`. A rule whose answer is a
  choice gives none, as the letter of a placeholder or one of several aliases of a landmark.
- The help says what the reader does, in Simplified Technical English, as an imperative clause
  with its articles. It names no group. A finding that a run fixes and one that a person fixes
  take one help, since `koch check` shows each of them to a person.
- A note asks for no fix, so it gives no help. A fence, debug output, and a pass or a prover that
  resolves nothing are notes. The reason of a pass stands as its actual.
- A rewrite is a finding of `auto`. It prints as one row, in either form (`STYLE.md` §3). The
  terminal form joins it with others, and the line form keeps its row of fixes.
  So its report holds no part, since no form prints one.
- A finding left in the fixed text keeps its column only where the line as given matches the line
  that the fix wrote (`isKeptTo`). They must match up to the end of its span. So the marker never
  stands off its rune under the line as given.
- Verified by `suites/test_parts.nim`. A case over every rule gives each its finding on a source
  that breaks it, so a new rule compiles only with one. `tab-in-string` alone gives none, since
  its fixer writes what `tab` names (`RULES_WITHOUT_FINDING`). The suite holds each part of each
  finding, and help on each finding that is no note. `suites/test_command.nim` holds the column
  of a line that the fix rewrote.
- Cost: a check that reads text without its place, as the collapsed text of a comment of
  articles, gives no column. So does a check that reads a line, a run of blank lines, an import
  or a block whole. A check of an absence, as of a doc or of `randomize`, gives none too.
  `suites/test_parts.nim` holds each rule that gives no column. The block of such a finding shows
  the source line with no marker.

**A refused fix folds into its finding (`folded` of `command.nim`), so each problem prints once
and counts once (#1127).** The reason of a refused rename becomes the help of each finding at its
line that the rename would settle. That is the finding of its rule, and of `name-cut` and
`abbreviation` where a case rename is refused, since that rename takes both in (`composed`). Each
such finding holds the name as declared as its actual value. A refusal that no finding answers
stands as a finding of its own, with the help `rename by hand, since <reason>`.

- Another name of that rule on that line keeps its own help, or the reason of its own refusal.
  Rejected: a fold by path, line and rule alone, since it gives one reason to each name of the
  line.
- A new name that the fix refuses itself clashes (`Plan.is_clash`). It stands in the file, shadows
  a global, or is a keyword or `result`. Or the case rename or the cut refuses it as a new acronym,
  or as the routine of the entry block (`CaseRename.is_clash`). The case rename also refuses a new
  name that is not in the case of its kind.
- The fix refuses that very name, so the help reads `rename by hand to another name, since
  <reason>`. No finding then expects that name, and the reason names the spelling that the file
  holds, as `scalarAnti` for `scalar_anti`.
- Rejected: a clash for each refusal. A refusal of a site, such as a fenced line or a file that
  does not compile, says nothing against the new name. So its finding still expects that name.
- A case rename refused for its new name itself joins no cut (`composed`). So it keeps the name
  that it refuses, and no finding expects that name. The finding of the cut still expects the cut
  name.
- `koch fix` gives the same help and the same value expected (`helpRefused` and `expectedRefused`
  of `rewrites.nim`), where `planText` or `planRename` refuses.
- A refused entry block gives its reason in the help of its finding (`checkBlockEntry`).
- Verified by `suites/test_command.nim` and `suites/test_packages.nim`, for each refused rename and
  each clash. `suites/test_names.nim`, `suites/test_cuts.nim` and `suites/test_rewrites.nim` hold
  which refusal clashes.
- Unverified: two clashes that no test reaches. One is a new name that is not in the case of its
  kind. The other is a cut that names the routine of the entry block. A fuzz took 2,000,000 random
  ASCII names, each in 4 cases, and `cased` left none out of its case (seed 7, at `aebb1d13`).
- Cost: a composed rename of case gives its reason to the finding of the cut too. The expected
  value of each finding stays that of its own rule, unless it is the name that clashes.

**A run at a terminal prints rows of `auto`, then a block of each other finding, then a table
and one sentence (#1127).** Crier renders each part, and `joined` of `command.nim` orders them.
Unsettled files print after the rows.

- Each `manual` finding, then each `note`, prints as a block, with a blank line before each block.
- Verified by `suites/test_command.nim`: the order of a terminal run, and the line form beside it.
- Verified by hand with knoller at `03940cfd`, a release build, on the PGA library at `7ef9f4db`,
  2026-11-30. `knoller --check pga.nim pga tests` ran at a terminal of 110 columns. It printed 11
  rows of `auto`, then 1 block of `manual`, with its marker. The table and
  `34 findings in 6 files: 33 auto, 1 manual.` came last. The capture comes from `script -q -c "stty
  cols 110; knoller --check pga.nim pga tests" /dev/null`.
- With `--form:line`, the same run printed 33 rows `to fix`, the 1 finding and the same sentence.
  `knoller --form:line pga.nim pga tests` fixed a copy, and ended in
  `34 findings in 6 files: 33 fixed, 1 manual.`
- With `--full`, the same run printed 3 more blocks of `manual`, of `name-cut` on `antiscalar`.
  The help of each asks for another name, and names `scalarAnti`, the spelling that stands in its
  file. No block expects `scalar_anti`, and each prints once. The run ended in
  `37 findings in 6 files: 33 auto, 4 manual.`
- The mock of #1127 reads 38 findings and 5 of `manual`. It also holds a finding of `doc-summary`
  on line 226 of `pga/operators.nim`. The check reads that doc as Nim joins it, so it gives none
  there (Outlines).

**The line form keeps one row for each finding, and ends with the sentence of the terminal
form.** Each rewrite keeps its row `path:line: <rule-id> fixed`, or `to fix` under `--dry-run`. Each
other finding takes one line, a note with its mark `note`. The last line is the sentence that
closes the terminal form, with no table (`renderSentence`), as ruling D2 a of #1139 asks. So a tool
that reads the last line reads each group, the `manual` findings among them, and each unsettled
file. `koch fix` prints in the same form (`curator/overseer/PROVENANCE.md`, Fixes).

- Verified by `suites/test_command.nim`, for the line form of one run beside its terminal form,
  under a fix and under `--dry-run`. The suite holds the sentence of each run that it drives.

## Chain

**One chain runs every fixer in one order until the source settles.** `formatted` reads the
fence, masks it, runs the fixers of the dialect, and writes the fenced lines back.
`checkFormatting` reports each rule that the fixers clear, on the same masked view. A dialect is a
module (`.nim`), a script (`.nims`) or a package (`.nimble`). A module takes every idiom fixer and
check, and a script or a package takes those of any Nim code (`## Idioms`).

- `curator/overseer` maps each kind of Nim onto a dialect. It applies the fixers that need more than
  one file, then gives the source to `formatted`.
- The caller also gives the facts of each file that its text does not hold. They are the mode of
  its articles (`## Articles`), its nearest nimble file (`## Layout of a package`), and whether it
  is drive code (`## Fixed waits`). It gives the constants that the other modules of its package
  export (`## Staging`), and the defaults of its configurations (`## Configuration blocks`).
- The header of `chain.nim` gives the order of the fixers, and why each one comes where it does.
- The chain can run all its rounds again, and `## Wraps` gives why.
- Verified by `suites/test_chain.nim`: a source that breaks each layout rule settles in one run,
  and a second run writes nothing. A script keeps its imports as written.

## Layout of a package

**Knoller reads the layout that the tools of Nim set, and its caller gives the rest (D2 a of
#886).** Knoller takes the folder of the nearest nimble file as the root of the package. It keeps
the rules of tests and of the umbrella, and reads each below that root. The folders of drive code
and the define that stubs pass are habits of one repository. So the caller says which file is
drive code (`## Fixed waits`) and which options its compile takes (`## Semantic pass`), and the
command line says neither.

- The caller names the nimble file nearest each file, written as its path is, and nothing where
  none stands above (`nimble`). The chain takes that string and reads no file system, so it stays
  pure.
- One string carries both facts. Its folder is the folder of the package, and its name names the
  umbrella, so the two cannot disagree. Rejected: the folder and the name as two inputs, which a
  caller could give apart. Rejected: a lookup inside the chain, which would read the file system.
- A test file lies below `tests` of its package, at any depth (`partTests`). A stub is
  `tests/test_*.nim` there, or a file of a category (`## Layout fixes`). The umbrella is
  `src/<name>.nim` beside `<name>.nimble`, whatever folder holds both. So a package at the root of
  its repository has an umbrella, and a clone needs no folder that bears the name of its package.
  Cost: a package whose `srcDir` is not `src` has no umbrella here.
- A file with no nimble file above it takes no rule of tests, stubs or umbrella. So these rules
  give fewer findings there, and never a false one. Rejected: the last directory `tests` of the
  whole path, which makes a test file of each file below a directory `tests` above the repository.
- A fixer that reads the nimble file is a step of its own kind (`placing`). Those are the fixers
  of stub keys, of the profiler import and of the blank lines of tests. So no other fixer takes a
  new parameter. Cost: a fourth kind of step.
- Verified by `suites/test_blanks.nim`, against a table of paths and nimble files. It holds a
  package at the root, a folder of another name, a package inside another, a path of Windows, and
  no nimble file.
- Each test file, stub and umbrella here lies below the folder of the nimble file of its project.
  Verified by hand over each Nim file that git lists, 2026-11-14.

**The command line reads the nearest nimble file from disk, in the walk that reads the pin
(`nimblesNearest`).** One walk up from the directory of each file finds both. A directory that
holds several nimble files names no package, as it names no pin, since nimble refuses such a
directory.

- Verified by hand with the nimble 0.26.2 that 2.4.0 ships, 2026-11-14. In a directory of two
  nimble files, `nimble dump` stops with `Only one .nimble file should be present`.
- Verified by `suites/test_command.nim`, on a real tree. A package at the root of a clone takes
  the rule of its umbrella, and a package inside it takes its own stubs. A directory of two
  nimble files, and a tree with none, take no rule of stubs.
- Verified by `suites/test_command.nim`, through the command line built from its own source. Run
  over a package `foo` at the root of a clone named `clone`, it names the umbrella `src/foo.nim`.
  It names no fixed wait of `tools/build.nim`.

## Fences

**A fence keeps its lines as written while every fixer runs.** Each fenced line reads as one
comment at its own indent. A fixer whose rewrite would move a fenced line is skipped for that file.
A fence that crosses a bracket, a string or a comment leaves the whole file as written. Verified by
`suites/test_fences.nim` and `suites/test_chain.nim`.

**Each run notes each fence, and names each rule that breaks inside it.** A fence is the one
escape from the rules, and a line it keeps is easy to forget. One note stands at the first line of
each fence, and gives the lines it keeps, markers included. It names each rule that breaks inside
the fence, in the order of `Rule`, with its count and its first line. Knoller and `koch fix` print
it as `fence-held note`. A note changes no exit code, because the charter grants the fence
(Article X.1).

**The note runs the checks as a dry run, on the source as given.** No mask hides a fenced line,
so each marker reads as a plain comment, and each line keeps its number. `checkFenceHeld` keeps each
finding whose line falls inside a fence. So a fence counts what its lines report without the fence.
A rule that a fixer clears and a rule left for the hand count alike, because a check names both.
Each check of knoller that the static pass of `curator/overseer` reads counts too, in each dialect.

- Rejected: one note for each break inside a fence. The Architect chose one line for each
  fence, so a large table in a fence costs one line.
- Rejected: a dry run of the fixers. It counts only what a fixer clears, so it misses
  `not-over-binary`, which no fixer reaches.
- Rejected: a fence as a finding that fails the run. A generated file would then fail every run,
  though its fence is allowed.
- A fence keeps its lines from the fixers and from the checks of `checkFormatting`. It never keeps
  them from a check of `checkStatic`, since the static pass reads every line for those checks. So
  a finding of such a check inside a fence fails the run, as it fails the static pass.
- Rules `comment-form` and `doc-summary` stay checks of `checkFormatting`. The static pass of
  `curator/overseer` reads them off fenced lines too (`D1 a` on #443), so a fence keeps its lines.
- A tab in a string counts as `tab`, since that check reads every tab, and `tab-in-string` names
  its fix alone.
- Cost: a file with a fence takes the checks twice, once masked and once as given. A file with no
  fence takes them once. A delegate measured the cost on 2026-10-04, with a debug build and two
  runs of each. `knoller --check` on `starfield.nim` of `rga_visualiser` took 11 s, against 4 s
  before. That file has 22,560 lines, and its fence holds 11,252 calls.
- Verified by `suites/test_fences.nim`, `suites/test_chain.nim` and `suites/test_command.nim`. In
  `suites/test_chain.nim`, the lines of a fence report the same rules when no marker fences them.

## Command line

**`knoller [--dry-run] [--nim:path] [--form:terminal|line] [--full] [--rules:id,...]
[--skip:id,...] path...` fixes each Nim file that the paths name.** A directory stands for the Nim
files that `git ls-files` lists under it. A run writes only the files that change, and `--dry-run`
writes none. At a terminal, the rows of `auto` come first, then a block for each other finding,
then the table and the sentence (`## Renderer`). In the line form, each finding names a path, a
line and a rule id, and the same sentence comes last.

- A clean run exits 0, and a usage error exits 2. A run exits 1 where a finding is left, where a
  file is unsettled, or where a change is due under `--dry-run`.
- `--dry-run` is the name that `koch fix` gives the same act, with the same exit code (II.10). Its
  usage error for `--check` names it. Rejected: `--check`, the name that formatters such as
  `ruff format` give such a run, since `koch check` is another act here. Cost: a script of another
  repository that passes `--check` exits 2 until it takes the new name.
- `--help` and `-h` print the usage on stdout and exit 0, as assayer does. Each usage error prints
  that text on stderr. Verified by `suites/test_command.nim`, with the built program too.
- No option sets a style. The rules are constants, and a fence is the only way to keep a layout.
- `--nim` names the compiler whose parser proves each group of needless parentheses
  (`## Content fixes`). Without it, each file takes the compiler of the pin above it, else `nim`
  on `PATH` (`## Compilers`). Where no compiler answers, one note of `needless-parentheses`
  comes before the sentence, and the exit code stays.
- A file that holds a type conversion candidate is asked of the semantic pass before the fix
  (`## Semantic pass`). A file the pass cannot resolve prints one note `path: type-conversion
  note:` with the reason, and the exit code stays.
- Each private symbol and `{.all.}` of a named module is asked before the fix, and so is each
  candidate `proc`. The pass reads the project of the nearest nimble file (`## Sibling markers`,
  `## Pure routines`). A file whose pass resolves nothing prints one note `path: marker-used
  note:` or `path: func-pure note:`, with the reason, and the exit code stays.
- Each rename that a named file asks is planned before the fix, across the project of the nearest
  nimble file (`## Renames`). The reason of a rename refused is the help of the finding at
  its declaration. So it prints once and counts once (`## Renderer`).
- A nimble file whose copy `atlas.lock` holds is passed over, however a path names it, because a
  rewrite would leave the copy stale.
- A file that the fixers do not settle prints one line, `path: unsettled: <message>`, after the
  rewrites and before the findings left. The line has no line number and no rule id, because the
  fault is in the tool (`## Chain`). The run exits 1, because the file stays as written.
- Verified by `suites/test_command.nim`, through `joined` with parts built by hand, for an
  unsettled file alone and beside a file that settles. The suite holds the line, its place in the
  output and the exit code.
- The module is `command.nim`, because a path spells its words in full (Article V.9), and no
  glossary lists the acronym CLI.
- `outcome` decides what a run writes and prints from text alone, so its suite needs no file.
  Verified by `suites/test_command.nim`. The suite also holds the README to every rule id.
- A directory that gives no Nim file is a usage error, and its message says why. The directory
  is outside a git work tree, or git lists no Nim file under it. A silent `0 findings.` reads as a
  clean run over files that knoller never read.
- A run whose paths name no Nim file is a usage error for the same reason (`filesNamed`). So is a
  run whose every file is a nimble file that `atlas.lock` holds. Cost: a script that passes the
  files of a change exits 2 where knoller reads none of them. Rejected: a note and exit code 0,
  since the directory case exits 2.
- A file that two paths name is read once (`filesDistinct`). Read twice, it takes two plans of each
  rename, and the two write one edit twice. The path on disk tells the files apart, with each
  symbolic link resolved. Cost: one more call of the file system for each file. Verified by
  `suites/test_command.nim`.
- Of the paths that name one file, the path that ends most like the path on disk stays. The rules
  read the package, the folder and the extension from the path, and a link can stand in others. So a
  link that hides its target can end a run in `0 findings.`. Cost: a finding that only the path of
  the link gives is lost, as of a file that `tests` links in from another folder.
- Rejected: the first path stays, since a directory lists its links in the order of their names.
  Rejected: the path through the fewest links stays. A link above a checkout changes no rule, and
  yet it counts as much as a link to the file.
- The listing of a directory leaves out a link whose target it lists too, so a rename edits the
  target alone. A link whose target it does not list stays, since a rename must see each use in it.
  Where the run reads that target by its own path, the rename writes it there (`toDisk`).
- A file of no Nim dialect is passed over first. So a Nim link to a text file is read, whichever
  of the two a run names first.
- On Windows, a link reads as a file of its own, since `expandFilename` of Nim 2.4.4 resolves none
  there. So a run that names a link and its target there still takes each edit twice. The test of
  links reports that gap as skipped.
- Each fixer reads the path whole: absolute, with `.` and `..` resolved (`toAbsolute`). So the
  test file, the stub and the umbrella read alike from any directory, and the output prints the
  path as named.
- That path is `/` separated on every platform. A path join on Windows writes a backslash, so
  `toAbsolute` and the listing of a directory write each separator `/` (`slashed`). Each path
  relative to a project reads with `/` too. So a rule finds `tests` on Windows as it does on
  Linux, and one tree prints the same output on every platform.
- Fixers read the text as a commit stores it. Git for Windows checks out CRLF by default, and a
  commit turns it back into LF. Where `git ls-files --eol` reports such a checkout, knoller reads
  LF and writes CRLF back (`isConverted`). So no CR reads as trailing whitespace, and no fix
  rewrites line endings. CRLF that a commit keeps stays a finding.
- A byte order mark at the start of a file is dropped before any rule reads the text, and written
  back first (`judged`, `restored`). Nim skips the mark there alone. Below a line that a fix wrote
  first, Nim reads the mark as a letter of the next word. Cost: `koch fix` reads its tree without
  this step, and no Nim file of this repository opens with a mark.
- Verified by `suites/test_command.nim`, on a real checkout with `core.autocrlf=true`. The suite
  also holds each setting and attribute that decides the conversion. Cost: one git call in each
  directory of the files named.
- Each line of output is a line of the file as given. A finding left in the fixed text traces
  back through the fix, as a rewrite does. A line that the fix inserts has no line as given, so
  a finding there prints with the path alone.
- `koch fix` prints no check of the fixed text. A marker that moves a trailing doc adds a line, so
  the fix traces each later report back through it (`originApplied`).
- Verified by `suites/test_command.nim`. One file named from two directories prints the same
  lines, and a finding left prints at its line as given.

**A run takes the fast rules alone, unless an option names the rules that it takes (#1017).** Each
rule takes one class in `LUT_CLASS_BY_RULE` of `rules.nim`: fast, expensive or experimental. The
times of each pass decide the class (`## Classes of rules`). The ruling 7253963358 of #1017 sets
two limits on the PGA library. The standard run takes under 1 s there, and a full run under 60 s,
with an aim of 10 s. Each library caller, `koch fix` too, takes every rule but an experimental
one (ruling 7258512260 on #1130).

- `--full` takes every rule but an experimental one. `--rules:id,...` takes each rule that it
  names, alone or beside `--full`, and `--skip:id,...` takes none that it names. An experimental
  rule runs only where `--rules` names it. Each option repeats (`rulesTaken`, `parseOptions`).
- An id that names no rule is a usage error, and its line names the id (`idsUnknown`). A rule that
  the run names and skips is a usage error too, and its line names the rule
  (`idsNamedAndSkipped`).
- One routine says why a run takes no option of a name and a value (`refusal`). The parse and the
  lines of a usage error both read it (`refusals`), so no refused option goes without its line.
- The flag takes the name of the ruling, which calls a run of every rule a full run. In koch,
  `--all` names every project, so a flag `--all` of knoller would read as that.
- The pass of a rule that the run skips never runs (`main`). So a run asks no compiler for
  `marker-used`, `func-pure` or `name-cut` by default. A case rename joins no cut where the cut
  is skipped (`composed`), and the prover step runs only where `needless-parentheses` runs.
- The chain skips a step for that round where its rewrite reports a skipped rule, as it skips a
  step that moves a fenced line. The checks report every rule, and `part` drops each report of a
  skipped rule. The note of a fence counts only the rules that the run takes.
- Each library caller takes every rule but an experimental one (`RULES_LIBRARY`), as the
  Architect ruled on #1130 (7258512260). So `koch fix` runs each fast and expensive rule. The
  static pass of `curator/overseer`, each hook and `koch check` do not run the layout checks of
  `checkFormatting` yet, which wait for step 4 of #443. An experimental rule gates no push until it
  moves to another class, and runs only where `--rules` names it.
- `rulesLibrary` reads the set from the table of classes, as `rulesTaken` does, so a test gives it
  a table that holds an experimental rule. Each default of the library is `RULES_LIBRARY`. The
  audit renders a report of knoller only where that set takes its rule (`toFindings`). Its
  `fixes.nim` asks no pass and writes no edit of a rule that the set leaves out.
- Verified by `suites/test_rules.nim`, for every rule under a table that gives each class rules.
  The suite `test_findings.nim` of `curator/overseer` holds each rule left out of the set of a
  caller.
- Rejected: a set of rules written beside each step of the chain, which holds each rule twice.
- Cost: a step can settle a skipped rule in passing. Signature wrapping writes commas between
  parameters, so `--skip:parameter-separators` still clears a `;` there.
- Cost: a case rename spells out each coined abbreviation of its name, so `--skip:abbreviation`
  keeps that part of it. Verified by hand at `c811943b`, 2026-11-29: under `--skip:abbreviation`,
  `Buf_size` becomes `bufferSize`.
- The compiler holds one class for each rule, by the case over every rule that builds the table.
  So a new rule compiles only with a class.
  Verified by `suites/test_rules.nim`, for the rules of each class. It holds each choice of rules
  too, over every rule, under a table that gives each class rules.
- Verified by `suites/test_command.nim`, for the options and both usage errors. It holds the fixes
  and the facts of a skipped rule, and a command line built from this source. That build asks for
  each expensive rule under `--full` alone. A stub compiler and a stub `nimsuggest` count its
  calls on POSIX, and a run of the fast rules calls neither. The count holds it, since `part`
  drops each fact of a skipped rule, so the output alone shows no pass.

**After the fix, every check of knoller reads the text that the fixers leave (`checkSource`).**
Those are the checks of `checkFormatting`, off fenced lines, and the checks of knoller that the
static pass of `curator/overseer` reads, on every line. So a finding that no fixer clears prints as
a finding of `manual`, and the run exits 1.

- Rejected: the checks of `checkFormatting` alone, with the idiom checks on a file that holds a
  fence. That run exits 0 on a wide line that no wrap fits, a tab outside a string, a capital
  article or a refused entry block.
- The names check takes no word as exempt beyond the jargon of V.6. The glossaries belong to a
  repository, so the command line reads none, and `koch` passes the words of its own. The acronym
  rule of V.9 needs a glossary, so the command line runs none (`## Names`).
- Verified by `suites/test_command.nim`, for each rule of knoller that the static pass reads and
  the fixers can leave. A source of each, as the fixers leave it, exits 1 and names its rule. A
  file that declares `toJSON` beside a call of `parseJson` exits 0, in each dialect.
- Verified by hand, 2026-10-06, with a debug build of `2595a5dc` and of `471007f`. `knoller
  --check` on `curator`, `rga_visualiser`, `pga_benchmark` and `dance_ontology` reports no finding
  left that `471007f` does not report.
- Cost, measured on that run, two runs each. `rga_visualiser` took 34.3 s and 34.6 s, against
  32.7 s and 32.1 s. `curator` took 20.5 s and 19.8 s, against 19.1 s and 19.5 s.

**The command line fixes each file on a pool of threads, one for each core (`pools.nim`).** The
fix of a file reads its own file and what the run read, and nothing that the fix of another file
writes. `koch fix` runs its fixes on the same pool. A loop of one file at a time leaves three of
four cores waiting, as the profile on #1001 shows.

- `outcomeProven` gives each file to a thread of the pool, and each file that asked the parser
  again, after its batch answers. The parts keep the order of the files, as one loop gives them.
- A job holds the facts of its file, as a call of `part` for one file takes them (`JobPart`). The
  proofs of its batch and the plans of the run stay in the caller. The job reads them through a
  pointer, since a copy would hold each source asked. The caller changes the proofs only between
  two runs of the pool.
- `outcome` stays one loop, since a `func` starts no thread.
- Verified by `suites/test_command.nim`, which holds `outcomeProven` equal to a loop that fixes
  every file again in each round (`outcomeEvery`). Its files ask the parser, and some do not.
  Verified by `suites/test_pools.nim`, for the order of the answers.
- Measured on 2026-11-26: `knoller --check` of `curator/knoller` falls from a median of 62.1 s to
  34.4 s with the pool. Each is a debug build in three runs, on 4 cores at 2.10 GHz.

**The command lists a directory through `runGit`, which reads stdout and stderr of git apart.** Git
ends a warning on stderr in a newline, while the paths end in NUL. So one stream that carries both
glues the warning to the first path. `tree.nim` of `curator/overseer` reads git through the same
procedure.

- Rejected: `execCmdEx`, which joins stderr to stdout.
- Verified by `suites/test_command.nim`. While the trace of git writes to stderr, each path stands
  alone, and a directory outside a work tree is refused.
- A file that the index holds and the work tree lacks is no file of the listing, as before a
  `git rm`. So no read of it raises, and a directory whose Nim files are all deleted is refused as
  one that names none. Cost: one test of existence for each file listed. Cost: a file in a folder
  that the run cannot search reads as absent too, so no finding names it. Verified by
  `suites/test_command.nim`.

## Written files

**A run writes each file that changed, or none where the system refuses one (`writes.nim`).**
`writeFile` of the standard library cuts a file before it writes, and drops the last answer of the
system (STYLE.md §7). So a full disk took the end of a source away. A file of 4,092 bytes whose fix
takes 4,594 kept the first 4,096. The run said `fixed` and exited 0.

- The bytes past the end of each old text go first, over all files, since they alone need new room.
  Where the system refuses them, each file is cut back to its old length. Then the texts go over
  the old bytes, whose room stands already.
- A refused run prints why on stderr, with the file, and exits 2. It prints no finding, since no fix
  stands. A file that nobody may write refuses the run too, and so does one that is gone.
- A second refusal can leave a file that holds a part of both texts. The system then refuses to cut
  a file back, or to write over old bytes, as a disk that copies on write can. A second line names
  each such file. Every other file holds its old text or its new one, whole.
- Two paths can name one file, as two hard links do. Equal texts are written once. A run that gives
  that file two texts is refused, since cutting it to one took the end of the other away.
- A file is written in place, so a link stays a link. The rights of the file, its account and its
  other names stay too.
- Each write reads the answers of `fwrite`, `fflush`, `ftruncate` and `fclose` of C. Knoller cannot
  choose the flags of a program that takes it as a library, so it does not lean on
  `nimPreviewCheckedFlush`.
- Rejected: a second file beside each one, which takes its name. It loses the link, the account and
  the other names, unless it does as `saves.nim` of `contributor/common/glazier`, in over 700
  lines. Its gain is that a kill leaves the old file or the new one whole.
- Cost: a kill while a run writes leaves a file that holds a part of each text, as before.
- Verified by `suites/test_writes.nim`. A limit on the size of a file stands in for a full disk. On
  Linux, the suite also wraps each of the four calls at link. It refuses one turn of a call, then
  that turn and each later one. Each file is then whole, or the refusal names it.
- Verified by `suites/test_command.nim`, with the built program under the limit.
- Verified by hand, 2026-12-31: thirteen faults planted in `writes.nim` each fail a test. The
  release build of `29fb78c8` ran on a disk of 64 KB with no block free. It left both of its files
  as they were, and exited 2. With room, it wrote both.
- `koch fix` and `koch stamp --write` call `writeFiles` too, and `suites/test_hooks.nim` of
  `curator/overseer` holds both.

## Git

**Knoller runs git for four uses, and three of them read what the repository holds.** Article II.8
admits an external concern only where it is justified. `SYSTEM_KOCH` of `curator/overseer` declares
git with its reason, and `koch list-packages` prints it. Each call runs git as a direct process,
never through a shell (`runGit`, `runAside`). The fetch of a pin also runs `curl`, `tar` and
`sha256sum`, and the build runs `sh`, for the reasons of `## Compilers`.

- **The files of a directory.** A directory that a run names stands for the `.nim`, `.nims` and
  `.nimble` files that `git ls-files` lists under it (`listing`). So a file that git ignores stays
  unread, such as a checkout of a dependency under `dependencies/`. Two clones of one commit read
  the same files.
- **The line endings of a checkout.** `git ls-files --eol` and `core.autocrlf` tell where a checkout
  wrote CRLF that a commit turns back into LF (`isConverted`, `## Command line`). The settings and
  attributes of git decide that conversion, so git alone reports it.
- **The files of a project.** Four passes read every Nim file that git lists in the project of a
  file (`Listings`). They are the conversion pass, the marker pass, the pure pass and the planner of
  renames. There they find each includer, each importer and each file that a rename would write.
- **The source of a pin that no tarball serves.** Nim publishes no tarball of a commit, nor of a
  release on some platforms (`isBuilt`). So knoller builds such a pin by the recipe of `check.yml`:
  a clone of `nim-lang/Nim`, a checkout of the pin, then `sh build_all.sh` (`buildSource`).
- Rejected: a walk of the directory. It reads each Nim file on disk, as the checkouts of
  dependencies, and it knows no conversion of line endings. A list of folders to skip would copy
  `.gitignore`, and drift from it.
- Cost: a file that git does not list yet stays unread where a run names its directory. A directory
  outside a work tree gives no file, so the run refuses it as a usage error (`## Command line`). A
  file that a run names is read whatever git says.
- Cost: the version of git is whatever the machine has, and knoller checks none. `ls-files --eol`
  needs git 2.8 or later, by the release notes of 2.8.0. The minimum of `clone --filter=blob:none`
  is unmeasured, and the release notes of 2.19.0 already name the partial clone.
- No code of git links into knoller, and no source of git stands in this repository. So the rule of
  vendored source asks no record of its licence (Article XI.3).
- Verified by `suites/test_command.nim`, which passes on git 2.43.0 with Nim 2.4.2 at `6fc27198`,
  by hand, 2026-11-30. A directory reads the Nim files that git lists, sorted, and leaves out a file
  that git ignores and one that it does not track. One that names none says why.
- The suite also holds stdout apart from stderr, a real checkout with `core.autocrlf=true`, and one
  listing for each project. The build of a commit pin is verified by hand under `## Compilers`.

## Classes of rules

**The classes read the time of each pass on the PGA library.** A driver outside the tree imports
the passes of `command.nim`, calls each in the order of `main`, and reads `getMonoTime` around
each. The input is `knoller --check --full pga.nim pga tests` from
`lengyel/projective_geometric_algebra_illuminated` at `7ef9f4db`, which `pga_benchmark` pins, in a
copy of the clone. The machine is this container, 4 cores of an Intel Xeon at 2.10 GHz. Each build
is knoller by `nim c -d:release` with Nim 2.4.2, at `f269aca1` before the work of #1128 and at
`b43f85e9` after it. The later commits of the branch change no call of the compiler on the library
(`## Calls of one run`).

Each figure is the median of 5 runs, 2026-11-30, after one run of each build to warm up. The runs
alternate between the builds. Other work ran on the machine in the window of the runs, 13:36:50 to
13:41:40 UTC. The load of one minute after each run is 2.31 to 3.00, of the runs and that work
together.

| Pass | Rules | Before | After | Runs after |
|------|-------|--------|-------|------------|
| files and git | none | 59 ms | 56 ms | 61, 56, 55, 56, 60 ms |
| `resolveConversions` | `type-conversion` | 19 ms | 24 ms | 30, 24, 19, 26, 20 ms |
| `resolveMarkers` | `marker-used` | 7.47 s | 3.87 s | 4.05, 3.47, 4.14, 3.77, 3.87 s |
| `resolvePures` | `func-pure` | 2.90 s | 3.05 s | 3.39, 2.81, 3.00, 3.34, 3.05 s |
| `planRenames` | renames of case, abbreviation and cut | 5.07 s | 50 ms | 48, 71, 72, 50, 49 ms |
| `outcomeProven` | each other rule | 465 ms | 415 ms | 401, 391, 416, 415, 427 ms |

- The runs before are 7.39, 7.27, 7.62, 7.47 and 7.63 s for `resolveMarkers`, and 2.91, 2.85,
  3.07, 2.55 and 3.30 s for `resolvePures`. They are 5.24, 5.10, 4.86, 4.97 and 5.07 s for
  `planRenames`.
- The driver calls `planRenames` with no nimble file and no lock file, where `main` gives them.
- The passes of `marker-used` and `func-pure` each take seconds alone, so both rules are
  expensive. The pure pass makes the same 7 calls before and after, so its difference is noise.
- The renames serve `name-case`, `member-case`, `abbreviation` and `name-cut`. On the library they
  are the cut renames of `antiscalar`, and no rename of case or abbreviation. Text refuses each
  before any call (`## Calls of one run`).
- A cut rename that the pass decides asks `nimsuggest` for each file that names its old name, 0.86
  to 2.69 s each on the library. So `name-cut` stays expensive. Each such figure is the compile up
  to the first `!EOF!`, with the commands sent by hand. It is the median of 5 runs at `f269aca1`,
  2026-11-30, and its load is not recorded.
- The library holds no conversion candidate and no needless group, so neither pass asks a
  compiler there.
- So the fast class is every other rule. Its standard run takes about 0.46 s with the pass of
  `sentence-lines` (below), and no expensive pass fits in what is left of 1 s.
- No rule is experimental. A new rule waits in that class while the curator projects break it.
  Each of their findings blocks each branch of the root curator (`CURATOR.md`, duty 3).

**Verified by run at `40b017fe`, built by `nim c -d:release`, 2026-11-29.** Each figure is the
median of 5 runs after one run to warm up, with the input and the machine above. It is real time,
read from `date` around each run. The runs alternate with knoller built at `bd77447e`, and the
load of one minute after each run is 1.39 to 2.21.

- The standard run takes 0.685 s, in runs of 0.828, 0.685, 0.657, 0.795 and 0.595 s. It prints
  each line of `bd77447e` but the lines of `name-cut`.
- The debug build that `nim c` makes takes 3.20 s for the standard run, in runs of 3.44, 3.20,
  3.05, 3.33 and 3.10 s. The method is the same, and the load was 1.58 to 1.89. So the limit of 1 s
  holds for the release build alone, and the README builds it so.

**`sentence-lines` is fast, since the standard run takes its pass within the spread of runs.**
Three release builds of knoller take the standard run on the PGA library at `681633c` of
`mraxilus/replications`. One is `main` at `bdb400d54`, with a bound of 100 characters on a
sentence. One is `d8f4030f2`, with the bound of two lines (`## Sentences`). The third is a probe
outside the tree, built from `d8f4030f2`, where the call of `checkSentences` in
`checkFormattingUnfenced` takes a guard that is always false.

Each build is by `nim c -d:release` with Nim 2.4.4. The machine is a cloud container with 4 cores
of an Intel Xeon at 2.10 GHz. Each figure is the median of 5 runs, in real time from
`time.monotonic`, 2026-12-18. One run of each build warms up, then the runs alternate between the
builds. The second set runs the builds in the reverse order. The load of one minute after each run
is 1.56 to 1.72.

| Build | First set | Second set |
|-------|-----------|------------|
| bound of characters, `bdb400d54` | 0.424 s | 0.461 s |
| bound of lines, `d8f4030f2` | 0.465 s | 0.481 s |
| no pass of sentences | 0.465 s | 0.465 s |

- The runs of the first set are 0.505, 0.400, 0.424, 0.415 and 0.470 s with the bound of
  characters. They are 0.510, 0.515, 0.465, 0.440 and 0.459 s with the bound of lines. With no
  pass, they are 0.483, 0.458, 0.464, 0.510 and 0.465 s.
- The runs of the second set are 0.438, 0.474, 0.535, 0.436 and 0.461 s with the bound of
  characters. They are 0.481, 0.417, 0.411, 0.501 and 0.579 s with the bound of lines. With no
  pass, they are 0.582, 0.415, 0.440, 0.503 and 0.465 s.
- The bound of lines and no pass differ by 0 and 16 ms, and the runs of one build spread over up to
  168 ms. So the pass and its findings take less than that spread, and no run measures a finer
  figure.
- The bound of characters runs faster than no pass, by 41 and 4 ms, though it runs the pass. So a
  difference of that size is noise of the machine, and not a cost of either bound.
- The build of `main` prints 3 findings of the bound of characters on the library, and each other
  build prints none.
- The standard run takes about 0.46 s here, and 0.685 s at `40b017fe` above. The machine, the load
  and the code differ, so the two figures form no pair.

**`--full` meets the aim of 10 s on the PGA library.** It takes 7.63 s at `b43f85e9`, in runs of
7.52, 7.36, 8.11, 7.63 and 7.91 s. At `f269aca1` it takes 16.31 s, in runs of 15.69, 16.31, 15.95,
16.91 and 18.34 s. Both print the same bytes (`## Calls of one run`).

- Method: real time from `time.monotonic` around each run of the release build, 2026-11-30. The
  input, the machine, the order of the runs and the other work are those of the table above. The
  load of one minute after each run is 2.67 to 2.93.
- The marker pass and the pure pass take most of it. Each waits on its slowest call of the compiler,
  about 2.8 s of `nimsuggest` and 1.7 s of `nim check` on the library. Both are medians of 5 runs
  under `strace` at `f269aca1`, 2026-11-30, with a load of 0.93 to 1.62. No change here touches
  either call.
- So the compiler is the floor of the expensive class, and `marker-used`, `func-pure` and `name-cut`
  stay expensive (ruling D1 c on #1128). In those runs under `strace`, a compiler process runs for
  91.8% of the marker pass and 90.8% of the pure pass. It runs for 97.7% of the planner of renames.
  Each such process keeps about 97% of one core busy.
- With a fresh nimcache, one `nim check --hints:off -` of `pga.nim` in the root folder takes 1.52 s.
  One `nimsuggest --v3 --tester pga.nim` takes 2.17 s to its first `!EOF!`. Each is the median of 5
  runs at `f269aca1`, 2026-11-30, in real time from `time.monotonic`, and no load is recorded.

**The fast class holds 1 s on the library as pinned, and not on each input.** Some fast rules ask
the compiler where a file asks: `type-conversion`, `name-case`, `member-case`, `abbreviation` and
`needless-parentheses`. Each copy of the clone below adds one candidate of one rule at the end of
`pga/algebra.nim`, with a doc. The standard run then reports that rule there, and calls the
compiler once. A count of `execve` under `strace` shows it, and shows no call on the library as
given.

Each figure below is the median of 5 runs at `40b017fe`, by the method above. One run of each
copy goes in turn, after one run of each to warm up. The load of one minute is 1.44 to 1.83.

| Candidate of | Median | Runs |
|--------------|--------|------|
| none: the library as given | 0.664 s | 0.619, 0.664, 0.669, 0.623, 0.681 s |
| `type-conversion` | 1.739 s | 1.771, 1.563, 1.618, 1.852, 1.739 s |
| `name-case` | 1.615 s | 1.688, 1.413, 1.482, 1.615, 1.833 s |
| `member-case` | 1.462 s | 1.779, 1.518, 1.415, 1.462, 1.421 s |
| `abbreviation` | 1.573 s | 1.452, 1.573, 1.543, 1.746, 1.708 s |
| `needless-parentheses` | 1.557 s | 1.637, 1.557, 1.453, 1.631, 1.534 s |

- `type-conversion`: `func scaled*(factor: int): float = factor.float * 2`.
- `name-case`: `func scaled*(Factor: int): int = Factor * 2`.
- `member-case`: `type Handedness* {.pure.} = enum`, whose members are `sinistral = "sinistral"`
  and `Dextral = "dextral"`, each on its line with a doc. The member holds a string, since knoller
  refuses a rename of a member whose `$` reads its name before the semantic pass.
- `abbreviation`: `func scaled*(buf: int): int = buf * 2`.
- `needless-parentheses`: `func scaled*(factor: int): int = (factor) * 2`.

**`koch fix` takes every rule but an experimental one, and no option of rule choice (ruling
7255124620 of #1017, and 7258512260 on #1130).** So it applies each fix that a check names
(`STYLE.md` §5). Its fix verb passes no choice of rules to `fixes.nim` of `curator/overseer`. That
file calls each pass of knoller whose rule `RULES_LIBRARY` takes, and `formatted` with that set (`##
Command line`).

- Rejected: the fast rules alone as the default of `koch fix`, with `--full` for every rule. A fix
  then left each finding of an expensive rule as written.
- Cost: `koch fix --dry-run curator/knoller` takes 56.7 s at `c811943b`, in runs of 52.1, 56.7 and
  62.4 s. Each run is real time with the debug build of koch on this container, after one run to
  warm up. The load of one minute was 2.52 to 2.96. The passes of the expensive rules take most of
  it (`## Classes of rules`).
- Verified by hand at `c811943b`, 2026-11-29: `koch fix --dry-run curator/knoller` prints the
  changes of `name-cut`, an expensive rule that a plain run of the command line skips.

## Compilers

**The command takes one compiler for each file, in a fixed order.** The compiler that `--nim`
names comes first. Else knoller takes the compiler of the pin in the nearest nimble file at or
above the directory of the file. Else it takes `nim` on `PATH`. This order (D1 of #548) lets a run
by hand take the pin of each project with no option.

- A pin is `requires "nim == <pin>"`, or `requires "nim#<commit>"` with a full commit, as nimble
  writes a commit. A range, a branch, a tag and a short commit name no pin. A nimble file that
  holds one of them gives `nim` on `PATH`. Verified by `suites/test_pins.nim`.
- The nearest nimble file decides. A package inside another package, with no pin of its own,
  takes `nim` on `PATH`, and never the pin of the outer package.
- The files of one compiler form one batch. Each batch asks its own prover and holds its own
  answers, because two compilers can read one source in two ways. So the files under two pins
  get one prover for each pin.
- A pin that no compiler serves proves nothing. The rule removes no group in its files, and the
  run prints one note that names the pin. No other compiler stands in (`GUIDE.md`,
  Toolchain).
- A directory that holds more than one nimble file has no pin that knoller can trust. Its files
  prove nothing, and the run prints one note that names the directory.
- A note changes no exit code.
- A pin resolves when the first file under it asks the parser. So a pin that no file asks about
  costs no fetch.
- Verified by `suites/test_command.nim`. `--nim` wins over a pin, and a pin wins over `PATH`. A
  file with no nimble file above, or under a nimble file of no pin, takes `PATH`. An unserved pin
  and a directory of two nimble files each print one note, and remove nothing. Two pins get two
  provers, and each is asked about the files of its own pin alone.
- In that suite the parser is real for `--nim` and for `PATH`. It is a stub for a pin, because
  to serve a pin can fetch a compiler.

**Knoller resolves each pin to a compiler, and `curator/overseer` imports that resolution.** It
takes `PATH` where that already serves, then the cache, then a fetch. A release arrives as a
tarball. A commit comes from a clone of `nim-lang/Nim` and a run of `sh build_all.sh`, which is
the recipe of `check.yml`. A platform that nim-lang.org publishes no build for takes the same
recipe.

- On Windows, knoller fetches and builds nothing. Nim-lang.org publishes no tarball for Windows
  that this reads, and the build needs `sh`. So a pin comes from `PATH` or the cache alone there,
  and one line on stderr names both places.
- A compiler that will not start reads as none. On Windows no shell stands between, so the start
  raises, where `sh` exits 127.
- The root of the cache is a proc, since the home directory is an effect on Windows. As a func,
  it kept knoller from compiling for any Windows target.
- Resolution lives in knoller, because the command needs it, and the overseer imports knoller and
  never the reverse (D3 of #548). One copy serves koch, the semantic pass of overseer and the
  command.
- `Toolchains` holds the compiler of each pin asked so far, and fetches each pin once. It holds
  a failure too, so a pin that nothing serves costs one try.
- `fetchBin` says that its caller can wait minutes for a download or a build (V.14). `binFor`
  forwards to it, since overseer calls that name. It goes with the last such call (#1983).
- The cache is `~/.cache/knoller/nim/<pin>`, and `$KNOLLER_NIM_DIR` moves it (D4 of #548). Koch,
  knoller and `.claude/hooks.sh` all use it, so a machine holds one toolchain for each pin. It
  sits outside the checkout, because the audit reads untracked files.
- Everything that resolution prints goes to stderr: its own line, and the output of curl, tar,
  git and the build, line by line. So the stdout of knoller holds its sorted reports alone.
- Verified by `suites/test_compilers.nim`. Stub tools that print on both streams leave stdout
  empty. `PATH` serves its own version, and the cache serves next with no fetch. A failure is
  held, and the prover of a pin runs the parser of the compiler that serves it.
- **A half-built toolchain lies.** A probe of `bin/nim` before the `boot` step of the `koch` of
  Nim finishes returns the bootstrap binary of csources. That binary answers `--version` with an
  unrelated commit. So a build completes beside its destination, and moves in only when it is
  done, as a tarball does.
- Whatever stands at the pin and serves nothing is removed right before the finished tree moves in,
  for a fetch and for a build (`moveIn`). A move onto a folder that is not empty raises. A link is
  removed as itself, since `removeDir` of Nim follows it and erases what it points at
  (`removeStale`).
- Knoller asks the compiler at the pin again before it removes anything, however the fetch or the
  build ended. So a tree that another run finished meanwhile stands. Cost, unresolved: a run still
  removes a tree that another run, or the start hook, writes at that moment.
- Verified by `suites/test_compilers.nim`, through a stub `curl` that serves a tarball and its
  digest, and a stub `git` whose clone builds. It covers five stale things at the pin. It also
  covers a tree that arrives during a fetch and during a build, where each ends well and fails.
- Rejected: a directory that a delegate populates by hand, which leaves the defect for anyone
  who has not. Rejected: the layout of `choosenim`, a second convention that cannot serve a
  commit pin at all.
- Cost: the first run on a pin that the machine lacks fetches a release in seconds, or builds a
  commit in minutes, once. A fetched release takes 140 MB to 192 MB, and a built commit about
  2.4 GB. Release 2.4.0 takes 192 MB, measured with `du`, 2026-10-29, and the others are
  measured below. Nothing prunes them.
- On CI, the installed compiler of each job serves its pin, so resolution stops at `PATH`.

**The fetched tarball is checked against the digest published beside it.**
`<tarball url>.sha256` is exactly the output of `sha256sum`, for every release checked.
`fetchRelease` fetches it, and refuses a tarball whose bytes differ.

- What it defends against, stated rather than overclaimed: the digest comes from the same host
  over the same TLS as the tarball. So it catches a truncated, mirrored or swapped file, and
  **not a compromised nim-lang.org**. A signature would answer that, and none is published.
  `.asc` beside these tarballs is a 404, read rather than assumed.
- Text that is not a digest reads as *nothing*, rather than as a digest that cannot match. So
  an error document or an empty answer reports "none published" instead of "mismatch". The two
  are different failures, and say different things to whoever reads the line.
- Verified by breaking it on purpose, and not by a fetch that happened to pass.
  `suites/test_compilers.nim` digests a temporary file, changes one byte, and checks that the digest
  moves. A test holds the parse too: drop its hex validation and the suite reddens.
- The same suite serves a fetch through a stub `curl`. The fetch refuses a changed tarball, a
  sidecar that is an error page, no sidecar and a compiler of another version. Each refusal leaves
  no tree in the cache.
- Honest limit of that test: the exit-code check of `sha256sum` is belt-and-braces, because the
  parse already rejects the error text, so no test distinguishes it. It is kept for saying what
  it means.
- Verified by hand with koch, 2026-09-10: `2.2.2`, which nothing on the machine served, fetched,
  digest-checked and unpacked.

**The command takes a commit pin from the nimble file with no option.** Verified by hand,
2026-10-05, with the binary built at `db2f90a`. It ran on a copy of `pga_benchmark`, which pinned
a commit then, in a new git repository, with a private cache.

- With no `--nim`, knoller took the pin `27763495b` from `pga_benchmark.nimble`. The cache held
  no compiler for it, so knoller built one, and that first run took 603 s. A second run took
  8.1 s, and a run with `--nim` naming the same compiler took 8.4 s.
- The output of each run without `--nim` equals the output with `--nim`, byte for byte. Each
  gives one group to fix, `(⊛m)` at line 35 of `proposals/03-partner-sign/laws.nim`. The build
  printed 717 lines, all on stderr, and stdout held the report alone.
- On a directory with no nimble file, knoller took `nim` on `PATH`. Its output equals the output
  with `--nim` naming that compiler, byte for byte.
- With the pin `0.0.99`, which no release serves, knoller printed one warning that names the pin,
  and removed nothing. The exit code was 0. The fetch printed its line and the 404 of curl, on
  stderr alone.
- Cost, measured on that run: the built toolchain takes 2.4 GB, and its bootstrap tree
  `csources_v3` takes 2.0 GB of that. The release 2.2.12, fetched, takes 140 MB.

## Semantic pass

**Some rules ask what a name means, so knoller asks the semantic pass of the compiler.** Text
cannot tell a conversion `x.T` from a field or a module path, such as `rigid3.Point`. Text cannot
find every use of a name across modules either. So `symbols.nim` asks `nimsuggest` of the
toolchain that serves the pin of the project.

- The caller names four facts for each file it asks. They are the directory the run starts in,
  the file that includes it, the toolchain, and the options of its compile (`defines`). The
  command line reads the first three from disk. The run starts in the nearest directory that holds
  a nimble file, and the includer is read among the Nim files git lists there. The toolchain is
  the one that proves parentheses (`groupByCompiler`). `koch` reads the same facts from its tree
  instead.
- One `nimsuggest --v3 --tester` serves each entry: the file itself, or the file that includes it.
  It runs in the project directory, so the `nim.cfg` of the project applies. It takes the options
  that the first request of its entry names. Verified by `suites/test_symbols.nim`, through two
  requests of one includer, where the first alone names a define.
- The define that stubs pass is a habit of one repository, so knoller adds none, and the command
  line names none. `koch` names `-d:testing` for a file under `tests/` of a project, as each stub
  of STYLE.md §6 passes it.
- Verified by `suites/test_symbols.nim`: a name that `-d:testing` alone declares resolves where its
  request names the define, at any path, and nowhere else. Verified by `suites/test_command.nim`:
  the command line leaves that name unresolved under `tests`.
- Tester mode reads commands as `--stdin` does. It prints `!EOF!` once ready and after each
  answer, with no help and no prompt. On Windows, `--stdin` prompts `> ` before each command,
  which glues the prompt to the first line of each answer.
- A run reads its commands from a file and writes its answers to a file, through the
  redirection of the shell. A pipe holds 64 KiB, and a run whose answers fill it stops reading
  commands. So a run fed through pipes, all commands first, waits forever on a large entry.
  Verified by `suites/test_symbols.nim`, which passes 64 KiB each way.
- The shell is `sh` on POSIX and `cmd` on Windows. There `poEvalCommand` hands the line to
  `CreateProcess` with no shell between, so nothing would read the redirection (`lineRedirected`).
  Cost: `%` in a path expands in `cmd` where it names a variable.
- Each command quotes its file. `nimsuggest` reads an unquoted file up to its first `:`, and each
  Windows path holds one after its drive. Verified by `suites/test_symbols.nim`, through a colon
  in the name of a directory on POSIX.
- A toolchain with no `nimsuggest` starts no run, and each of its files stays unresolved with
  that reason. Output that holds no answer reads as none, and never as one clean answer. Verified
  by `suites/test_symbols.nim`.
- `nimsuggest` waits 250 ms between two commands on its input, so each site costs a quarter of a
  second at least. Measured on the container of the curator with 2.2.12, 2026-10-04: 300 sites of
  one small file took 76 s, with 0.6 s of processor time.
- Each file is checked first. A file that reports an error on the C backend is asked again on the
  JavaScript backend. A file that fails both stays unresolved, with its first error.
- A routine that returns a value answers its own declared name with its implicit `result`. So that
  answer reads as the routine declared at the site, where each use of it resolves. Both pins that
  koch serves answer so (verified by hand, 2026-10-03).
- Rejected: the compiler as a library inside knoller. Every build of knoller would compile the
  compiler. Knoller would also bind to one pin, while two pins can lex one glyph apart, as 2.2.12
  and 2.4.0 do.
- Rejected: `nim check --def` for each site, which compiles the project once for each site.
  `nimsuggest` ships with each toolchain that knoller serves, so the pass costs no build.
- Cost, measured 2026-10-02 on the container of the curator: about 2 s for each entry of a
  curator module. A front-end or a suite of `rga_visualiser` takes 5 to 9 s. Only a file with a
  candidate asks.
- A site of an included file asks `dus`, whose answer orders its lines by file. So a use can stand
  before the definition, and the reader takes the line of section `def`. Verified by
  `suites/test_symbols.nim`, with a definition in a file that sorts after its use.
- On commit `27763495`, `def` in an included file recompiles the file that includes it for each
  site, and `dus` recompiles only what is dirty. Read in `executeNoHooksV3` of `nimsuggest.nim`
  at that commit. Measured on the container of the curator, 2026-10-04, over 20 sites of the shared
  suite of `rga_visualiser` at `c5c65db`. There `def` took 345 s and `dus` took 50 s.
- A site of the entry itself keeps `def`, because `dus` lists every use of the symbol. Measured in
  the same run: `dus` gave 182 use lines beside the 20 definitions. That the list grows long for a
  common symbol such as `float` is inferred, and an included file pays that output alone.
- Cost: a file that needs a checkout of its lock, or a native library, stays unresolved without
  it. A branch of `when` that the defines leave out resolves nothing.

**A type conversion `x.T` becomes `T(x)` where the pass settles it (STYLE.md §5).** The candidate
is a type-like name glued after a receiver. The name must resolve to a type, and the last name of
the receiver to a value. A parenthesised receiver gives the call its parentheses, and a tuple
keeps its own.

- The edits apply once, before the chain, on the source as given. They move no line, so the fence
  holds, and no edit lands on a fenced line.
- A receiver that is a module the file imports, or a capitalised name, asks nothing. That keeps
  the pass to the few files that hold a candidate. A global is the one capitalised name that
  asks, and its check waits (`## Conversion prefix`).
- Cost: a file whose only candidate is the conversion of a global asks the pass too. That cost is
  unmeasured.
- `knoller --dry-run` runs the pass on each file that holds a candidate, and reports each
  conversion as due (D1 a of #558). A file that holds none asks nothing, so a run on a clean tree
  compiles nothing more. At `da2edae` no file of the four projects held one.
- A file the pass cannot resolve keeps each conversion, and prints one note with the reason.
  The reason is its compile error, a pin that no compiler serves, or two nimble files in one
  directory.
- Verified by `suites/test_conversions.nim`, and by `suites/test_command.nim`, which runs the pass
  on a fresh repository and reads the conversion it reports.

## Renames

**A coined abbreviation (V.6) is renamed to its full word at every use, or the rename is refused
whole.** `names.nim` reads each declaration that the names check reports, and spells it out word
by word, in its own case. `rewrites.nim` plans the rename from what the pass resolves.

- The declaration must resolve to the symbol declared at that very site. The names scanner can
  read a use as a declaration, and a rename there would repeat the real one.
- A site that resolves to the declaration is renamed, and one that resolves to another symbol
  stays. A site that resolves to nothing refuses the rename.
- A site whose answer names another identifier refuses the rename too. That answer is a call that
  the compiler places on the name, such as `items` in `for e in x`, or a converter. Verified by
  `suites/test_rewrites.nim`, and by hand with `nimsuggest` of commit `27763495`, 2026-10-04:
  `def` at `WINDING` in `for (which_end, side) in WINDING:` of `mesh.nim` at `c5c65db` answers
  `items`.
- An old name inside the braces of an interpolated string, `&"…"` or `fmt"…"`, refuses the rename.
  The module strformat parses it from the text, so no token stands there to resolve. Verified by
  hand on `c5c65db`, 2026-10-04: such a name left as written broke `nim check`.
- A named argument or a constructor field resolves through its callee (`symbolNamed`). It is the
  declaration where the callee declares it itself, so each overload keeps its own parameter. The
  place of the declaration decides, and never the qualified name. The pass answers `f.g.ctx` for a
  parameter of a nested `g`, and `a.f.g` for `g` itself. An argument left so can name a routine
  outside with no error: a nested `copyFile` once became the one of `std/os`.
- A forward declaration and its routine must share the names of their parameters. So the plan of
  either writes both, and an edit that both plan applies once. They pair by name, column and
  parameters, and comments or a last separator tell none apart (`twin`).
- A field named through an heir or an alias of its type refuses the rename. So does an argument
  named through a value that holds the routine, and a field named through a parameter such as
  `T: typedesc`. No text there proves whose name it is.
- A parameter that takes its type from `using` keeps its name, since `using` gives it by that name.
- A template that writes its parameter where a field or an argument is named, as `id.fuzz = fuzz`,
  refuses a rename of that name (`refusalSubstituted`). Nim puts the argument there too, so an
  argument `FUZZ` would name a field `FUZZ`. Verified by hand with Nim 2.4.4, 2026-12-24.
- Cost: a template of a library outside the project is unread there. So is a macro, or a template
  that joins names in backticks, which can read the spelling of an argument. So is an argument of
  another name that happens to name a field. The build then fails.
- Cost: a `{.dirty.}` template that reads a name of its caller is unread, and the build then fails.
- Cost: one site of a generic or a template stands for each type that it runs with, and the pass
  answers one symbol. So `x.ctx` over two types can follow the rename of one of them, where the
  rename of the other is refused. The build then fails.
- The new name must not stand in a file that the rename writes. It must not name a global
  declaration of a module compiled with the declaring file, `system` among them.
- Such a new name clashes, so the fix refuses that very name, and the help asks for another
  (`## Renderer`). The refusal names the spelling that the file holds, as `scalarAnti` for the
  new name `scalar_anti`, which Nim reads as one name.
- A global there is what a bare name reaches: `module.name`, or an enum member. The pass answers
  fields, parameters and locals of other scopes too, and none of them can collide. Verified by hand
  on `c5c65db`, 2026-10-04: it answered fields such as `camera.SphereWorld.radius`.
- Cost: the presence test reads each token of the new name, a field access among them. So a
  rename that would compile can be refused. Inferred from `sites`, which reads every name token.
- No edit may land on a fenced line, or widen a line past 100 characters. A rename that reaches a
  file that the run does not fix is refused.
- A mention of the old name in backticks, in a comment of a file where every use is renamed, is
  renamed too.
- Each edit spans the name token at its site, because Nim reads `tmpDir` as `tmp_dir`.
- A new name that is a keyword, or `result`, refuses the rename, because the compiler reads either
  as something else. It clashes, so the help asks for another (`## Renderer`).
- Cost: the scope is the caller's. The command line reads the project of the nearest nimble file,
  and writes only the named files (D2 a of #558). `koch` reads the project and the root files.
- Cost: a forward declaration whose defaults differ from those of its routine is read as another
  overload. So is one in an included file. One can then be renamed without the other, and the build
  fails.
- Verified by `test_rewrites`, `test_names`, `test_command` and `test_packages` of `suites`.

**The rename has its proof on commit `c5c65db` of `main`, because the tree at `de0c1899` holds no
V.6 finding, by `nim r koch check-files`.** Verified by hand, 2026-10-03, with a scratch program
over `renamesAbbreviation`, `planRename` and `resolve`. It applied the planned renames alone to a
copy of that tree, with the checkouts of `koch fetch-deps`.

- The names check gave 105 renames to plan. The semantic pass read 43 of the files in 155 s.
- The planner planned 87 and refused 18. Among them, the declaring file of 9 compiles on no
  backend, and the new name of 4 already stands. Another 4 would cross 100 characters.
- The names scanner reads a name in the value of a tuple binding as a use, and never as a
  declaration. Verified by `suites/test_names.nim`.
- The renames wrote 39 Nim files. The parser of the compiler read each to the same tree as
  before, once the renames map back.
- `nim check` read each with the same result before and after: 37 passed, and 2 failed both times.
- A second run gave 17 renames to plan, and planned none.

**A name in the case of another kind (V.1, V.11) is renamed to the case of its own kind at every
use.** `names.nim` reads each declaration whose case the names check reports. It spells the name
word by word in the case of its kind, and the planner of the V.6 rename plans it from the pass. A
name that also coins an abbreviation takes one rename, which settles both rules.

- A rename reports the rule of the check: `name-case`, or `member-case` for a member. A name that
  also coins an abbreviation reports `name-case` alone, for the one rename.
- Camel and Pascal keep the later letters of each word, so `parse_JSON` becomes `parseJSON`. A
  name of capitals alone lowers them, so `DO_THING` becomes `doThing`.
- A binding of an entry block that moves takes the case of a local, since it is one in `main`.
- A local binding asks its declaring file alone, because no other module can name it. A file
  elsewhere that does not compile then refuses nothing, and the pass asks fewer sites.
- A new name that Nim reads as the old one, such as `local_value` for `localValue`, skips the
  presence and shadow tests. It changes no reading, so nothing new can collide.

**The case rename is refused before the pass where its meaning would leave the text.** Each
refusal gives its reason as the help of its finding, which stays for the hand (`## Renderer`).

- A name that foreign code reads by its spelling is refused. A pragma such as `importc` or
  `exportc` on its line or on its type marks it. So do a `{.push.}` over it, a type of `JsRoot` and
  a pragma that the module names for such a word, as `{.pragma: api, exportc.}`. `nim check`
  never compiles the C or the JavaScript that such a rename would break. Inferred from what
  `nim check` runs: the front end of the compiler, and no C or JavaScript toolchain.
- A parameter of a foreign routine is renamed, because a foreign call passes it by place.
- A member without its own string is refused, because `$` reads its name, and output often
  shows it.
- A name that its line declares twice is refused, and so is a new name that reads as a new
  acronym. So is a new name that names the routine of the entry block. Each new name refused so
  clashes, so the help asks for another (`## Renderer`).
- Rejected: a rename of a placeholder (V.12). Its letter is the initial of what it ranges over,
  which is a choice.
- Cost: a renamed field or type changes what `$`, `%` and `fieldPairs` print of it. Reading holds
  that. Inferred from how those routines read the names of fields, and never measured.
- Verified by `suites/test_names.nim`, `suites/test_rewrites.nim` and `suites/test_command.nim`.

**The case rename and the entry move have their proof on commit `c5c65db` of `main`.** The tree
at `de0c1899` holds no finding of either, by `nim r koch check-files`. Verified by hand,
2026-10-04, with a scratch program over `renamesOf`, `planRename`, `resolve` and `fixBlockEntry`.
It applied these fixers alone to a copy of that tree, with the checkouts of `koch fetch-deps` and
the engine of `dance_ontology`.

- The parser of the compiler read each written file to the same tree, with each edit mapped back.
- `nim check` gave each written file the same result before and after, on its own pin.
- Each entry block moved. A second run refused each rename for its first reason, and wrote nothing.
- Cost, measured in that run: the semantic pass spent most of an hour. A site of the shared suite
  of `rga_visualiser` took about 1.5 s, because `dus` answers it with every use.

## Sibling markers

**A sibling can reach a private symbol through `{.all.}`. Where its own module never uses it, the
symbol carries `{.used.}` and a comment that names the sibling (Article I.6, STYLE.md §2 and
§5).** An `{.all.}` that reaches no private symbol goes. The Architect ruled D1 a on rule 7 of
issue #443 on 2026-11-18. The ruling gives three answers, and `markers.nim` holds each:

- Q1 no. A suite that reaches an internal needs no marker, since a test reaches internals by
  design. So a sibling is a module of the package outside its `tests`.
- Q2 yes. The marker stands only where its own module never uses the symbol. The library marks
  its symbols so, and the compiler confirms it. Each of the five marks of `pga/algebra.nim`
  silences a real hint that the symbol is not used.
- Q3 no. Knoller reads no `{.all.}` import of a module outside the package. Its markers belong to
  its own package, as the page of #443 proposes.

**The semantic pass lists each use of each private symbol, through the command `use` of
`nimsuggest`.** A private symbol is a name that a module declares at top level, outside the entry
block, with no `*`. It is a routine, an operator among them, a type or a single binding
(`privatesTop`). Each block above it opens no scope, as a `when` chain or a section keyword does.

- The caller asks each module in the entry of each file that opens it with `{.all.}`. So the
  uses of that file and of the module stand in one answer.
- A use maps to the file of the package that its path ends with, below the folder that the root
  names. So a backslash or a short ancestor, as Windows writes a root, changes no use. Verified by
  `suites/test_markers.nim`, with the root as the answers name it, a short ancestor, a root of
  Windows and a separator at the end.
- The site of a name is its last byte, and the site of an operator is the first byte past its
  backtick. The implicit `result` of a routine answers at columns 0 to 5, so a site at column 5
  of `func toBasis` answers `result`. Verified by hand with the `nimsuggest` of 2.4.0, 2026-11-20.
- An answer holds the lines of each symbol at the site. A borrow adds the lines of the routine
  that it borrows, and its own line among them. So a line counts where its name and its type are
  those of the definition at the site.
- A use inside the name itself counts as none, since the template `[]` of `pga/algebra.nim`
  answers its own name as a use.
- An implicit call counts, as `for d in x` calls `items` and `x[i]` calls `[]`. Verified by hand
  on the library, where `items` of `pga/algebra.nim` answers a use at `pga/cayleys.nim:372`.
- `from M {.all.} import a, b` names its reach in its text, so it reaches where it names a private
  symbol of `M`.
- A comment names a sibling where it holds the file name of each sibling that reaches the symbol,
  in any spelling, as `# Used in cayleys.nim.` does. The comment rule decides the backticks.
- A file whose answer holds a reason resolves nothing, and prints one note. Verified by
  `suites/test_command.nim`, for the note.

**Own use also reads from the hints of the compiler, as Q2 reads it.** The caller checks each module
that a file opens with `{.all.}`, with the hint `XDeclaredButNotUsed` on. Where the compiler gives
no hint on an unmarked symbol, its module uses it. A marked symbol takes no hint, so its own use
reads from the semantic pass alone.

- The case is `BANDS` of `design/rig.nim:77` of `dance_ontology`. `design/floors.nim` reaches it,
  and `rig.nim` uses it only inside the braces of `&"…"`, which strformat parses from the text. So
  the pass lists no use there, as `## Renames` finds for a rename. The compiler counts the
  use, and gives no hint, so the ruling counts no report in `dance_ontology`.
- Rejected: the hints alone. A marker silences the hint, so a marked symbol would read as used by
  nothing.
- Cost: a module that checks clean on no backend gives no hints. Its uses read from the pass alone.
- Cost: the pass reads no line that declares several bindings, and a forward declaration answers
  its routine as a use. A use inside a template body of the module counts as a use of the module.
  The compiler can count it only where the template expands. Each gives fewer reports, and never a
  false one.
- Verified by `suites/test_markers.nim`, through answers by hand and through the real `nimsuggest`,
  and by `suites/test_command.nim`, through the case of `BANDS`.

**An `{.all.}` that reaches nothing, as the pass finds, must also check clean without it.** The
caller checks the file without it, where the file checks clean with it, through `nim check` on
stdin (`checked` of `symbols.nim`). Else the import reaches what the pass cannot read, as a symbol
that a template declares, and it stays. A file that checks clean on no backend confirms nothing,
and the reading of the pass stands.

- Verified by `suites/test_command.nim`, through an `{.all.}` that reaches a symbol that a
  template declares.

**The fix puts `used` among the bare pragmas of a block in dictionary order (X.10), or opens
`{.used.}` where the declaration holds no block.** The pragma opens after the name and its
placeholders, and for a routine after its parameters and return type. The comment
``# Used in `x.nim`.`` trails the line that holds the pragma, and names each sibling.

- A doc cannot share its line with a plain comment. So a trailing doc moves to the next line, one
  level in, as the ruling accepts. That edit inserts a line before the chain runs, so the caller
  traces each line back through the edits (`originApplied`) and then the chain (`chain`).
- These cases keep the marker for hand:
  - a line that holds a plain comment;
  - a marker whose comment names no sibling;
  - a line that the marker would widen past `LINE_MAX`;
  - a fenced line (X.1), and a span that another fixer writes.
- The fix drops `{.all.}` with the space before it.
- Verified by `suites/test_markers.nim`, for each shape of declaration and each case for hand.

## Pure routines

**A `proc` whose body shows no effect becomes a `func` where the compiler checks it as one (STYLE.md
§1, Article IV.3).** The Architect ruled D1 a of rule 11 of #443 on 2026-11-18. Syntax picks each
candidate, since it cannot prove a routine pure, and the compiler checks it (`purity.nim`).

- A candidate is a `proc` with a body, of no foreign pragma, that takes no routine. It stands
  outside code that `quote` or `genAst` emits, a template substitutes, or `compiles` tests.
- Its body names no effect of `EFFECTS`. Those are output, input, files, the clock, random numbers,
  the environment, a process and an address, and a lock, a wait and a signal.
- The rule reads the default of each parameter as part of the body (D6 a of #980). A default runs
  at each call that leaves its argument out, so its effect is an effect of the call. So
  `initToolchains` of knoller, whose default reads the environment, stays a `proc`.
- STYLE.md §1 counts a lock, a wait and a signal as effects, since another thread sees each one.
  The compiler checks each routine of the store of `simulation/walk.nim` of `dance_ontology` as a
  `func`. But the answer of `claimed` depends on the order of the threads. So it is no
  deterministic transformation of its arguments, as the ruling says.
- Its body reads no global `var` of the project. It calls no routine that the project declares
  nowhere and `TRANSFORMS` does not hold, so a call that syntax cannot read never counts as pure.
- A call is a name glued before `(` or `[…](`, a name glued after `.`, or a name that opens a
  statement before an operand.
- It calls no `proc` or `method` of the project that stays, read to a fixed point.
- A proc inside `compiles` stays, since no clean check of its module proves what `compiles`
  answers. The case is `leaving` and `staying` of `tests/suites/test_timings.nim:39` of
  `pga_visualiser`.
- Rejected: the compiler alone, which checks a routine that takes a lock as a `func`.
- Cost: an effect is read from names, so a name of `EFFECTS` that means another thing keeps its
  routine a `proc`. That cost removes reports, and adds none.
- Cost: the compiler accepts a write that a routine of a library makes through a `ref` inside a
  field or a container of a parameter. `[]=` of `std/json` is such a routine.
- Verified by `suites/test_purity.nim`, with a case for each cost that adds a false report.

**The compiler checks the source with each candidate written `func`, read from stdin in the
directory of the file (`checked` of `symbols.nim`).** So its imports and its `nim.cfg` resolve as
for the file itself, and nothing is written in the tree. The error of a refused candidate stands
at its head, as `'reset' can have side effects` does where `reset` writes through a `ref`.

- A configuration whose source as given does not check clean proves nothing. A file that no
  configuration proves keeps each `proc`, with its reason, and prints one note.
- Where C refuses the source as given, the check asks the JavaScript backend, as the semantic pass
  does. So `design/rig_view.nim` of `dance_ontology`, which imports `std/jsffi`, proves its
  routines.
- The compiler checks all candidates of a file at once. An error inside a routine refuses it, and
  an error outside every candidate asks each candidate alone. A candidate stays where any
  configuration refuses it.
- An included file checks inside the text of the file that includes it (`enclosing`).
- Rejected: `chkFile` of `nimsuggest` with a dirty file. Under `-d:pga.dimensions=3`, it reports a
  false `constant expression expected` in `pga/algebra.nim`, by hand with 2.4.0, 2026-11-20.
- Cost: a file takes one check for the source as given, and one for each round of its candidates.
  One check of `pga/algebra.nim` adds 0.61 to 0.76 s, where no check runs without the rule. Six
  runs of the command of `checked`, with its flags, on stdin and a fresh cache, gave that range.
  They ran with 2.4.0 on 4 cores at 2.10 GHz, 2026-11-20, under two different loads.
- Cost: a generic body checks where its own module instantiates it. So an instantiation in another
  module that the compiler would refuse is unread. A case holds it through a second module, whose
  `$` calls `echo`.
- Verified by `suites/test_purity.nim`, and by `suites/test_command.nim` for the note.

**A routine that takes a parameter of a `ref` or `ptr` type stays a `proc` (D1 a of #980,
2026-11-20).** The Architect ruled so in the comment of that date. Another holder of the object,
or another thread, can change it during the call. So the routine is no deterministic
transformation of its arguments, whether it writes or only reads.

- The compiler answers whether each parameter type points: a `ref`, a `ptr` or a `pointer`, and a
  `distinct` one of each. The check of each type stands after the source, so no line moves, and its
  error refuses its routine (`probed`).
- A type that names a generic parameter of its routine takes no check. No scope at the end of the
  module names it, so its check could never answer.
- A parameter that its default alone types reads as `typeof` of the default.
- A `var` parameter of a value type keeps no routine a `proc`, as the Architect ruled, since
  STYLE.md §1 lets a `func` write it. A `var` of a `ref` type points all the same.
- Rejected: a `var` or a large object, which Nim passes by address, since a thread changes it
  only where its caller shares memory.
- Rejected: a `ref` only in a project that starts threads, since one file cannot show which threads
  share a `ref`.
- Rejected: strict funcs for the whole build. They also count the `[]` read of `std/json` as an
  effect, as in `medianTouched` of `pga_benchmark` (by hand with 2.4.0, 2026-11-20).
- Cost: a `ref` inside a field or a container of a parameter stays unread. So do a type that names
  a generic parameter, and a type that no scope at the end of the module names. A `cstring` reads
  as a string, so it stays unread too. Each can add a false report.
- Verified by `suites/test_purity.nim`, with a case for each kind of type that points, and one for
  each cost. A case cut from `MultivectorOf[B]` of `pga_benchmark` holds a type that names a
  generic parameter.
- Cost: `nim check` of 2.4.0 crashes with no line on some checks of a generic type. Its parameter
  is a `static set` that a field reads, and the argument names nothing at the end of the module.
  Then the file proves nothing. A file with a candidate prints a note, with the crash as its
  reason, and a file with none stays silent. Verified by hand with 2.4.0 on `Of[Zork]`, 2026-11-21.

**A `func` that takes a parameter of a `ref` or `ptr` type reports, and the fix writes `proc` (D5 a
of #980).** The Architect ruled so on 2026-11-21, so the rule holds the ruling of 2026-11-20 in
both directions. The check of the source as given asks the compiler about each such `func`, as
`probed` asks about each candidate.

- The check asks the compiler about each `func` whose shape admits a candidate (`is_candidate`).
  One of the types of that `func` must also name more than builtin types, numbers and the words of
  `WORDS_PLAIN` (`isPointingAsked`). Those words are the containers of value and the modifiers.
- The error of each check of a `func` leaves the check of the source clean, since the caller reads
  it (`checkedBackend`). So a file that holds a candidate takes no new compile. A crash of the
  compiler names no line, so it leaves that check unclean (the cost above).
- The fix writes `proc` for `func`, which has the same width. A `func` whose forward declaration
  stands keeps it for hand, since the kinds of the pair must match.
- Cost: a file that holds such a `func` and no candidate takes one check of the source as given,
  where none ran before. Its time is unmeasured, and #1001 holds the work to make it faster.
- Cost: where that check is clean in no configuration, its `func` stays unread. The file prints
  no note, since no `proc` stays there. Six files of the projects stand so, as the count below
  gives.
- Cost: the shape leaves out a `func` that takes a routine, and one with a foreign pragma or no
  body. It also leaves out one inside a template or in code that a macro emits. A `ref` parameter
  of such a `func` adds no report.
- Verified by `suites/test_purity.nim`, `suites/test_command.nim` and
  `curator/overseer/tests/suites/test_fixes.nim`. The second holds a file with no candidate, and the
  third holds `koch fix`.

**The fix writes `func` for `proc`, which has the same width.** So no line moves and no line
widens. A fenced line keeps its `proc`, and so does a span that another fixer writes. The check
and the fix read the same sites, which the caller passes (`Pures`).

## Caller of both rules

**The caller passes the facts of both rules, as the type conversion takes its answer.** A rule
reads one file, as each rule of knoller does. So the caller asks the semantic pass and the compiler
across the project. It passes `Uses` and `Pures` to the check and the fix of each file. The edits
apply before the chain, on the source as given, beside those of the conversion, the renames and
the landmark aliases.

- The command line asks for each module that a file names (`resolveMarkers`, `resolvePures`). It
  reads every Nim file that git lists in the project of the file.
- Git lists each project once in a run, and each pass reads that listing (`Listings`), as do both
  readers that `koch fix` calls. On the PGA library at `7ef9f4db`, the three expensive passes run 12
  listings of git, one for each project. Where each pass lists each project, as at `f269aca1`, they
  run 26. Counted by `GIT_TRACE` over runs of the driver of `## Classes of rules`, built at
  `b43f85e9` and at `f269aca1`, 2026-11-30. Verified by `suites/test_command.nim`, which counts each
  listing that git traces over four passes.
- The command line names no define for either pass, as D2 a of #886 rules. So each file compiles
  as its project alone compiles it. The pure rule reads each configuration that its caller names
  (`provenPure`). `resolvePures` names one, with no define, and `koch fix` reads through it. So
  neither caller reads a branch that only a stub define takes. The marker rule reads the answers
  that the caller passes, and its checks of hints and of `{.all.}` use no define.
- `koch fix` passes both facts, through `readFacts` of `curator/overseer`, which calls these readers
  (`## Facts of the compiler` of its record). Neither rule reaches the static pass of `koch check`,
  which waits for step 4 of #443.
- Verified by `suites/test_command.nim`, on a fresh repository through the real compiler, and by
  `suites/test_purity.nim` for the configurations.

**Each reader runs its compiler calls on a pool of threads, one for each core (`pools.nim`).** A
call of `nim check` or of `nimsuggest` takes about a second, and its caller waits for the answer.
At `b585ea65`, before the pool, the 59 calls of rules 7 and 11 in `koch fix --dry-run
curator/knoller` run one after another. They take 61 s of 111 s, while three of the four cores
wait (the profile on #1001).

- `resolvePures` gives each file to a thread of the pool. `resolveMarkers` first gives the pool
  each run of `nimsuggest` of each importer, and each check of each module with hints. It gives
  them of every project at once, since neither reads the other. Then it gives the pool each
  confirmation of an importer, which reads the answers of both.
- `planRenames` gives the pool each run that every rename asks, once text refuses none of them
  (`## Calls of one run`). Each rename then reads the answers of its own queries, and the plans
  keep the order of the loop.
- `resolve` gives the pool each entry that a type conversion asks. Rejected: a loop of its own that
  runs four entries at once, on any machine, and waits for the slowest of each four. On 4 cores
  both take the same time, in five pairs over each of three projects (2026-12-28).
- Rejected: the three steps of each project in turn, each of which waits for its slowest call. On
  the PGA library at `7ef9f4db`, that reached three calls at once, and the fourth core waited.
- Cost: a confirmation waits for every call of every project, while the calls of its own project
  may end earlier. A graph of jobs would start it at once. It is rejected, since the pass confirms
  few imports, and none on the library.
- A thread runs a whole job, so the checks of one file run in turn, as `provenPure` asks them. The
  answers keep the order of their jobs, so each table takes them as one loop gives them.
- No job and no answer holds a `ref`, since ORC counts references without atomics, and two threads
  must never count one object. A thread reads its job in place, and its answer moves into the
  sequence of the caller.
- `checked` gives the compiler its text through a file, and takes its output through a file, by
  the redirection of the shell. Its process opens no pipe. A child that another thread starts
  meanwhile inherits each pipe open then. So its copy of the write end of a pipe of text would stop
  the compiler before the end of the text, for ever.
- The shell moves into the directory of each run (`lineRedirected`). On POSIX, `startProcess` given
  `workingDir` moves the directory of the whole process around the spawn, so two threads would move
  it under each other.
- An importer whose every `{.all.}` reaches a symbol checks nothing, since that check would confirm
  nothing.
- Verified by `suites/test_pools.nim`, for the order of the answers, the jobs side by side and the
  exceptions. Verified by `suites/test_symbols.nim`, which runs more checks than threads at once
  through the real compiler. In one case, each check takes a directory of its own.
- No test holds the importer that checks nothing. Verified by run, 2026-11-21: `koch fix --dry-run
  curator/knoller`, built before and after the pool, prints the same 2,454 lines.
- Verified by `suites/test_command.nim`, through a stub compiler that holds each call it names
  until all of them run at once, and holds no other call. It names the runs of `nimsuggest` of two
  projects, the hints beside the run of each, and the runs of two renames. Each pair meets.
- Rejected: a pool of compiler processes, which turns the loop of each prover into a state machine
  across files.
- Rejected: `malebolgia` or `taskpools`, the first dependency of knoller for one routine.
- Cost: a job after the first that raised still runs. The caller raises that first one again as
  `CatchableError`, with its message, whatever the count of threads.
- Measured on 2026-11-21: `koch fix --dry-run curator/knoller` falls from a median of 116.9 s to
  67.4 s. Each is a debug build in three runs, on 4 cores at 2.10 GHz.

**Verified by run, 2026-11-20, on the PGA library at `3d9696e`, with a nimble file at its root.**
`knoller --check pga.nim pga tests`, built at `bca6a142`, reports `func-pure` at
`pga/algebra.nim:172`. It reports `marker-used` at `pga/operators.nim:10` and `tests/suites.nim:11`.
The counts below come from a driver outside the tree. It calls the resolvers of the command line,
then the fix of one rule alone, on a copy of the library.

- Sibling markers: 2 reports, and the fix writes +2 −2 lines. Each drops an `{.all.}` that reaches
  no private symbol, as the ruling counts.
- Pure routines: 1 report from the driver at `bca6a142`, `generateUpTo`, and the fix writes +1 −1
  lines, as the ruling counts. That build reads no `func` that takes a `ref` or `ptr` parameter.
- `knoller --check .`, built at `d0d4e976`, also reports `func-pure` at lines 9 and 28 of
  `pga/emitters.nim`, 2026-11-21. There `emitFunc` and `emitTypeDef` are each a `func` that takes
  a `NimNode`, so the fix writes `proc` (D5 a of #980). The copy that this build fixes, every rule
  at once, builds with Nim 2.4.0 in each configuration of `tests/`. Each of rga2d to rga6d gives 33
  OK, 0 failed and 5 skipped. Each of cga3d to cga6d gives 28 OK, 0 failed and 10 skipped.
- Each rule finds nothing more on its fixed copy.
- Each fixed copy builds with Nim 2.4.0 and passes its suites. rga3d gives 33 OK, 0 failed and 5
  skipped, and cga3d gives 28 OK, 0 failed and 10 skipped. For pure routines, rga5d gives 33 OK, 0
  failed and 5 skipped, and the loop of `generateUpTo` runs there.
- Cost: the time of each pass is in `## Classes of rules`.

**Verified by run over the projects of the repository at `16a573cc`.** A driver with the code of
knoller at `bca6a142` read each project as one package, by `git ls-files` (2026-11-20). It read
them with the checkouts of each lock and the engine of `dance_ontology`. Then
`koch fix --dry-run --branch:main` read the five projects that hold a routine of this rule, over
the same tree.

- Sibling markers: 1 report from the driver, the `{.all.}` of `tests/suites/test_marker.nim:9` of
  `pga_visualiser`, as the ruling counts.
- Pure routines: 150 reports, by koch built at `0ca2555c` (2026-11-21). Of them, 49 make a `proc` a
  `func`: 33 in `pga_visualiser`, 13 in `dance_ontology` and 3 in `rictadni`. The ruling counts 22,
  as 16 and 6. The page names a short list of pure routines of the standard library, and does not
  give it. So `TRANSFORMS` is the list of this rule. The cause of the difference stays open
  (`## Open questions`), and the facts below bound it.
  - The tree of the day of the ruling does not cause it. The three projects are the same at
    `838611fd1`, the last `main` before the ruling, and at `16a573cc`, save each `PROVENANCE.md`.
  - At `c8a7a413`, knoller gives 30, 13 and none, since `rictadni` is not in that tree. So that
    tree explains at most 6 of the 27.
  - No compiler that ran changes the count. Nim 2.2.12 and Nim 2.4.0 give the same 13 routines of
    `dance_ontology` at `c8a7a413`. The pin of `pga_visualiser` there, `27763495b`, gives the same
    reports as Nim 2.4.0.
  - Of the 33 of `pga_visualiser`, 17 stand two blocks deep or more: in a `test`, in a routine, or
    in a `suite` under `when`. The other 16 stand at module level or directly in a `suite`. At
    `c8a7a413`, that split is 15 against 15.
  - Strict funcs over the whole build refuses `design/reference_page.nim` of `dance_ontology` as
    given, through its own `confirmedIn`. It refuses `tests/suites/test_suggestions.nim` of
    `rictadni` through `toSchema` of a module that it imports. That removes 2 routines of
    `dance_ontology` and 3 of `rictadni`, and none of `pga_visualiser`.
  - `design/rig_view.nim` of `dance_ontology` imports `std/dom`, so it checks with the JavaScript
    backend alone. Four routines of `simulation/answers.nim` call `doAssert`, and no other routine
    of the standard library.
  - Verified by hand, 2026-12-17, with knoller built at `0ca2555cc` and Nim 2.4.0. It read a
    worktree of `16a573cc` with the checkouts of its locks, and one of `c8a7a413`. The checkout of
    `replications` that the second took is not recorded.
  - A second reader checked the figures of this record against the saved output. It ran the checks
    of strict funcs and of the backend again.
- The other 101 are of a `func` that points: 65 in `pga_benchmark`, 24 in `dance_ontology`, 11 in
  `rictadni` and 1 in `pga_visualiser`.
- The ruling of 2026-11-20 keeps `mergeAllocations` of `pga_benchmark` a `proc`. Koch built at
  `a4ece9d7` and at `2f049cfe` differs by that report alone, 4,901 changes against 4,900. D6 a
  keeps `initToolchains` of knoller a `proc`, as koch built at `fd3bc4b5` and at `4c35d439` shows.
- Six of the 101 stand since a type that names a generic parameter takes no check. They are the
  `func`s of `tests/suites.nim` of `pga_benchmark` that take a `JsonNode`. Koch built at `4c35d439`
  gives 144 over the same tree, since the crash of the compiler there hid them.
- The count is a floor. Eight files check clean in no configuration, so the rule reads none of
  their routines. Two hold a candidate and warn: `src/desktop/main.nim` of `pga_visualiser`, since
  the run had no `dependencies/imgui`, and `proposals/04-basis-set-forms/laws.nim` of
  `pga_benchmark`. Six hold only a `func` that the rule asks about, and stay silent. They are four
  other `laws.nim` of proposals of `pga_benchmark`, `src/desktop/panel.nim` of `pga_visualiser` and
  `simulation/engine.nim` of `dance_ontology`.
- Cost: the time of each pass over the projects at `16a573cc` is unmeasured as a pair.

## Calls of one run

**A call that two jobs of one pass ask alike runs once, and each job reads its answer.** Where no
nimble file stands at or above a folder, that folder is the project of its files, and it lists each
folder below it. So on the PGA library at `7ef9f4db`, the root and `pga/` are each a project. Each
asks hints of `pga/algebra.nim` and `pga/cayleys.nim`, byte for byte, and the pass runs each check
once. Each also asks `nimsuggest` of `pga/operators.nim` and `pga/cayleys.nim`, in runs that differ
in folder alone, and the pass runs each once.

- A check with hints is alike where its text, folder and compiler match. A run of `nimsuggest` is
  alike where its toolchain, options, entry and commands match (`isAlike`). It runs in one folder,
  or in two where no configuration file stands at or above the entry. Each job reads the answers
  of its own queries from that one run, by its own paths (`answered`).
- `nimsuggest` reads `nim.cfg` and `config.nims` in the folder of the entry and in each folder
  above it. It reads `<entry>.nims`, `<entry>.nim.cfg` and `<entry>.nimcfg` beside the entry, and
  none in the folder where the run starts.
  So two runs of one entry read the same files. But a script can read the folder where its run
  starts (`getCurrentDir`), and a relative `--nimblePath` or `--lib` of `nim.cfg` resolves from it.
- So runs in two folders are alike only where no configuration file stands at or above the entry.
  Such a file is a `nim.cfg` or a `config.nims`, or an `<entry>.nims`, `<entry>.nim.cfg` or
  `<entry>.nimcfg` beside the entry. Read in `nimconf.nim`, `scriptconfig.nim` and `commands.nim`
  of the compiler of Nim 2.4.2, 2026-11-30.
- Rejected: a rule on each configuration file between the two folders, since both runs read each.
- A confirmation holds no path of its importer, which names no edit. So an importer that two
  projects confirm alike is one job.
- On the library, the pass makes 6 calls where it made 10, 3 of `nimsuggest` and 3 of `nim check`.
  The runs through a shim at `b43f85e9` and at `ec9d3d8d7` give these counts (below). The rule is
  verified by `suites/test_command.nim`, through a stub compiler that counts each call, and by
  `suites/test_symbols.nim` for `isAlike` alone. Their domain is each case: no configuration file,
  and each kind of one. The kinds are `nim.cfg` or `config.nims` above both folders or in the folder
  of the entry, and `<entry>.nims`, `<entry>.nim.cfg` or `<entry>.nimcfg` beside it.
- Rejected: a memo of answers that the process keeps past one call of a pass. `koch fix` and the
  suites call a pass again over files that changed on disk. `nimsuggest` reads those files from
  disk, so such a memo answers stale.
- Rejected: a cache of answers on disk (ruling D1 c on #1128). It answers only a call whose inputs
  have not changed. A cold run asks each call again. A run after an edit asks again each call that
  reads the edited file or a module it imports. A stale key would give a false finding.
- Cost: the `nim.cfg` and `config.nims` of `~/.config/nim`, which the compiler reads for each entry,
  can also read the folder where the run starts, as above. The pass does not look for them. The
  `config/config.nims` of the toolchain also runs for each entry. It reads no folder in 2.4.2, and
  2.4.4 keeps its bytes, verified by `cmp`, 2026-12-17.

**A rename that text refuses asks no compiler (`planText` of `rewrites.nim`).** Text refuses a new
name that is a keyword or `result`. It also reads the declaring file, where that file is the first
of the scope to name the old name. There it refuses an old name inside an interpolated string, and
a new name that already stands. A rename writes its declaring file, so the pass refuses it there
for that reason, once the file compiles and resolves its declaration to itself. Text refuses
before the toolchain gives its reason, since text asks no compiler.

- On the PGA library at `7ef9f4db`, the pass would ask one `nimsuggest` for each cut rename of
  `antiscalar`, of 0.86 to 2.69 s. It would refuse each of the 3, since `scalarAnti` stands in its
  declaring file (`## Classes of rules`). Text refuses each first, so `planRenames` asks no compiler
  there.
- A file before the declaring file that names the old name leaves the rename to the pass. The pass
  reads that file first, and can refuse there for another reason.
- `koch fix` refuses in the same order (`fixes.nim` of `curator/overseer`), so both tools give one
  finding (ruling D1 a on #1128). On the PGA library at `7ef9f4db`, it gives the clash for each of
  the 3 cut renames too, with no value expected. The library pins no compiler. So there the order
  of the pass gives "rename by hand, since declaring file does not compile on its pin", and
  expects `scalar_anti`. Verified by run of `koch fix --dry-run --root:. --branch:main pga.nim pga
  tests`, built at `65867dde` of `main` and at `3c1e702b`, 2026-11-30.
- Verified by `suites/test_rewrites.nim`, which holds each refusal of text to the refusal that the
  pass gives a file that compiles. Verified by `suites/test_command.nim`, through a stub compiler
  that counts no run for such a rename, and runs for one that the pass decides. The suite
  `suites/test_fixes.nim` of `curator/overseer` holds both tools to the clash on the two inputs
  below.

**This order is the one exception to "no rule changes its findings" of #1128 (ruling D1 a
there).** The pass gives its own reason first where the declaring file compiles on no backend, or
its declaration resolves to nothing or elsewhere. So it does where the new name shadows a global,
and where a site there resolves to nothing or to a call. Text gives the clash there. That reason
is true in each case, and it decides the rename once the file compiles.

- Two inputs show it. In each, a rename of `buf` to `buffer` in `a.nim` of a project `p` meets a
  `buffer` that already stands in `a.nim`.
- Where `a.nim` compiles on no backend, the order of the pass expects `buffer`. Its help is
  "rename by hand, since declaring file does not compile on its pin". Text first expects no value,
  and its help is "rename by hand to another name, since `buffer` already stands in `a.nim`".
- Where `a.nim` also declares a global `buffer`, the order of the pass refuses it as a shadow. Its
  help is "rename by hand to another name, since `buffer` would shadow `a.buffer`". Text first
  gives the clash above.
- `koch fix` gives the help of text first too, and names the path `p/a.nim` from its root.
  Verified by run of knoller and of `koch fix --dry-run --root:. --branch:main p/a.nim` on both
  inputs, each built at `65867dde` of `main` and at `3c1e702b`, 2026-11-30.
- Rejected: the order of the pass, which asks the compiler in each case that text refuses.
- Cost: where the file compiles on no backend, the help names the clash and not the error. `koch
  fix` still reports that error as a finding of its own (`fixes.nim`).
- Measured on 2026-11-30, by a shim on `PATH` that logs each compiler call on the PGA library at
  `7ef9f4db`. The marker pass makes 6 calls in place of 10, and the renames make none in place of 3.

## Stages of one run

**`tools/tally.nim` runs the command line, and tells what each stage of the run cost.** Each stage
runs through `stage` of a watcher that `main` takes (`Stage` in `command.nim`). The command line
passes a watcher that takes nothing. The tool passes one that hands each stage to tallier, the
profiler of this repository.

- The stages are those that `main` runs in turn: the read, the four passes that ask the compiler,
  the pins, the fixers and the write. The fixers run on a pool, and tallier adds the counts of each
  thread. So that stage holds the copies of every core.
- Cost: no row tells one fixer from another, since a `Tally` belongs to one thread.
- The command line costs the same with the watcher that takes nothing. The new build took ×0.99 of
  the time of the build before on 4 cores, and ×0.96 on one. The program against itself spreads
  more than that. Measured 2026-12-24, as the median of 11 pairs and of 7.

**The tool is a program of its own, since koch compiles the command line with no package.** Koch and
`curator/overseer` compile `command.nim` before any restore, so it can import none.

- Rejected: an option `--tally` of the command line, for that reason.
- Rejected: an import of tallier by path, as knoller reaches crier. The table of reaches of
  `curator/overseer` gives knoller the umbrella of crier alone.

**A feature of the nimble file requires tallier, by the address of this repository.** So a project
that requires knoller clones nothing more. Atlas restores the clone into `dependencies/`, and
`nim.cfg` names the folder of tallier in it.

- Origin: `https://github.com/mraxilus/delegations`, in the folder `curator/tallier`, at commit
  `be1af8de42567af8c942fadaf449083bb44f2f61`, the merge of #1710. The licence is the Prosperity
  Public License 3.0.0, as `tallier.nimble` gives it.
- Rejected: the name `tallier` with an override in `atlas.config`, as `GUIDE.md` gives it. Atlas
  reads the requirement of a feature that nobody asked for too. So each project that requires
  knoller would need that override, or Atlas finds no release of knoller.
- Rejected: the requirement outside a feature. Each such project would then clone this repository
  twice.
- Verified by hand with Atlas 0.16.3, 2026-12-24, from a scratch project that requires knoller. The
  name alone failed, and the name with an override passed. So did the address, with no override and
  no clone of tallier.
- Cost: the address names no folder, so the notice of a lag never names this lock. Cost: a restore
  clones this repository, in 18 s, and holds 87 MB.

**`-d:nimAllocStats` stands outside the configuration of the tool, since it slows each thread.** Nim
counts blocks in one number that every thread raises at once (`memalloc.nim`). With the flag, a
run over the sources of knoller takes ×1.5 to ×2.0 of its time on 4 cores, with tallier absent.

- Measured 2026-12-24 and 25, as medians of 7 to 11 pairs. Three takes with tallier absent read
  ×1.51, ×1.85 and ×1.95. On one core, two takes read ×1.02 and ×1.05.
- The count of copies costs nothing that these runs show: the tool took ×0.98 to ×1.24 on 4 cores,
  inside the spread of one build.

**The counts of a run repeat, but for what its threads take over and keep.** So they follow how the
files fall on the threads.

- A thread of Nim that ends leaves its heap to the next thread that starts. That one takes it over
  by one copy of 10,920 bytes (`acquireMemRegion` in `alloc.nim`).
- Each thread keeps the last text that it read, in four variables (Kept readings). Its first file
  takes a block for each of them, and the next file mostly fits those blocks.
- Over two files, 150 runs on idle cores read one count, 2026-12-27. Of 120 runs beside six busy
  loops, 82 read 8 blocks fewer and 12 read 4 fewer.
- Where one file alone needs a fix, the caller fixes it and no thread starts for it. Then 200 runs
  beside those loops read one count, of copies and of blocks.

- Verified by DHAT of valgrind, 2026-12-24, over `pools.nim` alone. DHAT counts 174,916 copies of
  13.75 MB in the whole program. Tallier counts 174,864 copies of 13.7 MB in the run.
- `cores` comes from the clock of the process (`msProcessor`), since tallier takes no time of the
  processor. Rejected: `cpuTime` of `std/times`, which reads the thread that asks alone. No suite
  holds `cores` or `time`. Verified by hand, 2026-12-24: 2,626 ms at 3.0 cores are the 7.90 s of
  processor time that the shell gave.
- Verified by `suites/test_tally.nim`. The tool gives lines and an exit code that the suite holds as
  literals. Its rows are the stages that ran, and a rule that the run skips takes its row away. The
  counts of a second run repeat, inside the band above.
- Verified by hand, 2026-12-25, over 11 command lines: the tool gives the output, the exit code and
  the written files of the command line.

**The fixers make 98% of the copies of a run of the fast rules, and 75% with `--full`.** Over the
sources of knoller, 1.0 MB, they copy 2.7 GB in 40 million copies, and ask for 53 million blocks.
Measured 2026-12-25 over the sources at `8d2ef8d`, with the readings that each thread keeps
(Kept readings).

## Tests

**A test that also reads a check of `curator/overseer` stays in the suites of overseer.** Such a
test holds that a fixer of knoller clears what a check of overseer reports, so it needs both
projects. A test that reads knoller alone sits here. A fixture that both suites read is copied, and
the copy in overseer names its original here (Article II.9).

**What several suites read stands once, in a module of `suites/` that holds no suite.** Each such
module takes a name that no run reads as a suite. A script compared the body of each helper over
the suites, 2026-12-24, and found no other copy. No check holds that.

- `sources.nim` holds the declarations of every kind, the operators, the entry blocks and the
  smallest module around a body. `stubs.nim` holds the stub parser.
- `readings.nim` holds the second run of a fixer (`isSettledBy`). It reads the reports, the text and
  the rewrites together, since a fixer can write a text and report nothing. It also reads the names
  and the tokens of a source.
- `folders.nim` writes a package into a folder, and lets git track it.

**Each case that the review of the PGA library or a delegate report found stands as a regression
test, end to end (`suites/test_regressions.nim`).** The Architect asked for this on 2026-10-05.
Each case quotes the source as found, or the example of a ruling, and names where it came from. It
runs through `formatted`, as `koch fix` runs it. It holds the exact output, and a second run that
writes nothing.

- The cases come from the PGA library at `d9be8ae` and `3d9696e`, from `dance_ontology` (#539),
  and from `rga_visualiser` (#521). Others come from the rulings of #533, #526 and #443.
- The cases of rules 2 to 6 of #443 quote the library at `3d9696e`. Verified by hand, 2026-11-20,
  with the suite of `060c3a76` against knoller at each commit. Each fails at `4245dca8`, before
  those rules. The cases of rules 2 and 6 alone fail at `3a6cf5e9`, and that of rule 6 alone at
  `d018a6c0`.
- The cases of rules 8, 9 and 15 of #443 quote the library at `3d9696e`. Rules 9 and 15 read
  the names of a package, so their cases run through `outcome`. Verified by hand with Nim 2.4.0,
  2026-11-20: each fails with knoller at `d6bc8979`, before those rules.
- A case keeps its domain test in the suite of its rule, which holds the rule over many inputs.
  The regression suite holds that the case as found is fixed. Neither one alone holds both.
- Each case asks the parser of the compiler that builds the suite, 2.4.4 in the job of knoller. A
  case with glyph operators asks it too. Commit `27763495` gave the same verdict on each such case,
  verified by hand, 2026-10-05, and 2.4.0 gives it, verified by hand, 2026-10-29. 2.4.4 gives it
  too, verified by the jobs of `check.yml` at `061b3083`, 2026-12-17.
- The case of `test_mesh.nim` (#521) leaves no finding under the rules, because spacing fixes
  `)*radius`. So it holds that each report on its lines prints at its line as given.
  `suites/test_command.nim` holds a finding left at its line as given.
- The case of the stub `tests/rga3d/test_rga3d.nim` (#443) depends on its path, and on the
  nimble file of the PGA library at its root. So it runs through `outcome`, as the command line
  runs it, with that nimble file, at that path and at `tests/test_rga3d.nim`.
  Verified by hand, 2026-10-08: it fails at the parent of the commit that builds the ruling.
- Verified by hand, 2026-10-05: the suite ran against the parent of the commit that fixed each
  case, with a shim that proves nothing. Each case that a commit fixed failed at its parent. A
  case that holds a bound of its rule, such as `[1 .. ^1]`, passed there.
- Cost: the suite asks the compiler for each case with candidates. Its time is unmeasured.

**The sources of Nim itself show what this tree never writes.** They hold every form of the
language, and forms that no style allows. So a run of the fixers over them finds the shapes that a
suite written here misses.

- The method: a release build of knoller fixes a copy of `lib` and `compiler` of Nim 2.4.4, 501
  files, and of its test files, 3,776. Each file runs alone, with the rules that read text. The
  parser of that compiler then compares the tree of each file before and after.
- Verified by hand, 2026-12-24. Before the repairs, 9 of the library crashed knoller, 13 never
  settled, and 4 no longer parsed. With them, none crashes and none stops parsing, in the library or
  the tests. The tree changes in 104 of the library and 272 of the tests, each by a rewrite that a
  rule names.
- Verified by hand, 2026-12-24: the compiler builds from its rewritten sources, and the program
  that it then compiles gives the right output. That run leaves out `generation-call`.
- `tunterminated_unicode_escape.nim` never settles, since it holds no valid Nim.
- Cost: `generation-call` reads the field `emitPar` of the compiler as a call that emits code.
  `strictFuncs` before the first include breaks `system.nim`, which alone may not take it. Neither
  shape stands in a project that knoller serves.
- Cost: no check repeats the whole run, since the two copies hold 4,277 files and take about 4 min.
  The suite below repeats a part of it, on 162 modules of `lib`.

**Each step of the chain holds one law: the text that it writes reads as the same tree
(`suites/test_laws.nim`).** The suite of a rule compares the fixed text with text written by hand.
So a fault that nobody thought of passes there, as the 31 faults on #1549 did. The law reads
modules that nobody chose: `lib/pure` and `lib/std` of the compiler that builds the suite.

- The suite reads the steps from the chain itself. So a new step of the chain is under the law with
  no line in the suite, where some module calls for it. A step that can widen a line runs twice, as
  the chain runs it: once free, and once held to the width.
- The parser is that of the same compiler, linked into the suite. It tells apart some forms that
  the language reads the same, as `a.f(b)` and `f(a, b)`. The suite reads those as one tree, so the
  rules that choose between them hold the full law. Cost: `a.run()` and `a.run` read as one too,
  where `run` can be a field that holds a routine.
- A rule that moves the tree on purpose, as the order of imports, holds a weaker law. The parser
  reads its text. Cost: a wrong tree of such a rule passes, as in K13 to K16 of #1549.
- The tree holds no comment. So a fixer that loses a comment, or moves a doc to another
  declaration, passes here, and only the suite of its rule holds that.
- No step breaks the law, over 162 modules and one source written by hand. The steps write 2,129
  texts there. A failure names the rule and the module of each text that breaks the law.
- That source breaks the rules that no module of the library breaks. Three steps still write
  nothing. Needless parentheses need an answer of the parser. The keys of a stub and the profiler
  import need a nimble file. The suite holds that count, so a new silent step fails it.
- The corpus holds no fence and no module over 40,000 bytes.
- Verified by four faults put into a copy, 2026-12-24. The suite failed on broken text of a free
  widener, of the prefix fixer and of a step that reports nothing. It also failed on a step that
  stopped writing.
- Rejected: a corpus of the repository, which the fixers shaped already. Rejected: the tree of
  `std/macros`, which the prover reads, since the virtual machine of the compiler would read each
  text.
- Cost: 9 s and 10 s to build, and 13 s and 17 s to run, in two runs alone on 4 cores, 2026-12-24.

**The same corpus holds two more laws, of the scanner and of the place of a finding.** Both read
`lib/pure` and `lib/std` beside a source by hand, which holds what the library seldom writes.

- The scanner of `tokens.nim` reads each token as the lexer of the compiler does: its first byte,
  its last byte and its kind. The scanner parts the `r` of `r"a"` from its literal on purpose, so
  the law reads both as one token. It reads 258,206 tokens.
- The text at the column and span of a finding is the text that the finding quotes. The source by
  hand places findings after characters of several bytes, and quotes one.
- Cost: the law of the place reads modules of at most 12,000 bytes, which break 10 rules that it can
  read. `RULES_APART` lists 15 rules that quote other text at their place, and the law skips those.
- Verified by nine faults put into copies, 2026-12-24. The suite failed on a number and a quoted
  name that end a byte late, and on a column and a span in bytes. It failed on a wrong column of two
  rules, on lost places, and on a list and a name of a suite that stand twice.

**`tests/probes.nim` does once what somebody waits on knoller for, so `koch check-costs` holds its
cost** (`curator/overseer/PROVENANCE.md`, Costs of probes).

- It checks and fixes one module that passes each rule, and one that breaks several. Those four
  take 1.5 to 3.7 million instructions, so the module stays small.
- A rule that asks the compiler has no probe, since its cost is that of the compiler.

## Tokens

**`tokens.nim` keeps the rules of the lexer of the compiler.** A run of operator characters is one
operator. A `-` before a digit opens a number after a space or an opening bracket.

- The glyphs are the largest set that a pinned compiler reads, that of 2.4.0, 2.4.2 and 2.4.4. It
  adds `☆ ⟑ ⟇ ⩓ ⩔ ■ □` to the glyphs of 2.2.12, and commit `27763495` reads the same set as 2.4.0.
  Verified by hand, 2026-10-29, in the source of each lexer. `unicodeOprLen` of the lexer is the
  same bytes in 2.4.2, verified by hand, 2026-11-26. The lexer of 2.4.4 is the same bytes as that
  of 2.4.2, verified by `diff`, 2026-12-17.
- Cost: where code on a pin that reads fewer glyphs spells one of them in a name, the scan reads
  it otherwise than that compiler. No code on 2.2.12 did, verified by hand, 2026-10-29.
- Verified by `suites/test_tokens.nim`. Verified by hand over the tree, 2026-10-02: each byte of
  each Nim file outside whitespace lies in one token, and each bracket finds its partner.

**Each list of three words or more stands once in the sources, in `tokens.nim` where several rules
read it.** So two rules never disagree on which keyword opens a routine, or on which name is a type
of `system`. `suites/test_laws.nim` holds that no two lists hold the same words.

- Cost: that law reads equal lists alone, so two lists that differ by one word pass. It reads no
  list of two words, as `elif` and `else`.
- `TYPES_BUILTIN` holds the C types too, so a call of `cuint` is a conversion in each rule. Verified
  over each type by the suites of purity, names, conversions and interpolations.
- The list holds `bool` and each number, character and string type of `system` that opens lowercase,
  with the subranges `Natural` and `Positive`. Read by hand in the source of Nim 2.4.4, 2026-12-24.
- Cost: a call of `pointer` or `cstringArray` reads as a routine, since the list leaves out each
  type of an address.

**The views read where each comment, string and character ends from `tokens.nim`.** So a view and
the tokens never disagree on what is code. `views.nim` reaches the routines that find those ends
(`{.all.}`), and each routine names it.

- Rejected: a scanner of the views alone. It read `##[ … ]##` as a line comment, and closed a long
  string at the first three quotes of a longer run. So each rule after such a place read code as
  text, and text as code.
- Rejected: a view written from the list of tokens. It holds no walk of its own, but takes 137 ms
  over the Nim files of this tree, where the walk takes 92 ms. Measured on 2026-12-24 on the
  machine of a delegate, as the median of 15 runs, twice.
- Verified by `suites/test_views.nim`. One law holds that both walks agree on which form opens
  where. It reads every source of up to 4 of 16 parts, and 50,000 longer ones from a seeded
  generator. `suites/test_tokens.nim` holds where each form ends.
- Verified by hand against the lexer of the compiler of Nim 2.4.4, 2026-12-24. Over
  `lib` and `compiler`, a scanner of its own misread 23 of 501, and the views on tokens none.

**A byte that opens no glyph ends the search for one at once (`glyphLength`).** The scan of a name
asks at each byte whether a glyph starts there. Most bytes are ASCII, and no glyph opens with one.

- Before, each byte met all 28 glyphs, which took 47% of the static pass of `koch` by `nimprof`.
- The pass over the tree at `8fe14bd` took 69.4 s before and 44.0 s after, then 71.1 s and 49.5 s.
  Those are wall times of `auditTree` in a debug build of Nim 2.4.4, as koch is built. The
  container had 4 processors on 2026-12-22, and a compile ran beside the last run.
- Verified by `suites/test_tokens.nim`, over each code point of two or three bytes in a name.

**A name of code is each run of name characters, read once (`wordsCode`).** The names check, the
fixed waits and the words among pragmas read names so. So the tail of an indented name never reads
as a name of its own.

- Rejected: a reader that skips the spaces before a name, but steps by the name alone. It reads
  the tail of each later name again, as `t` of `{.compileTime, noinit.}`.
- Verified by `suites/test_views.nim` and `suites/test_waits.nim`.

**A string literal is interpolated where `&` or `fmt` stands glued before it (`isInterpolated`).**
An `&` glued after an operand joins instead, as Nim reads `a&"…"`, so the literal after it stays
plain. The message rule and the rename planner read literals so.

- Verified by `suites/test_messages.nim` and `suites/test_rewrites.nim`.

## Kept readings

**Each thread keeps the last text that it read, with what four readers made of it (`kept.nim`).**
The readers are the tokens, the two views of code, and the walk that lists each declared name. A
check or a fixer takes a text alone, and most fixers leave it as it was. So the next one asks for
the same reading, and gets it with no new scan.

- The key is the text itself, compared whole. The texts of one file differ by a few bytes, so a
  length or a hash could give one text the reading of another.
- `isMerging` of `spacing.nim` scans pairs of glued tokens, as `k-1`. It asks the scanner itself,
  since each pair would take the place of the text of the file.
- While Nim compiles, no variable of a thread stands, so each public reader asks its scanner there.
  So a constant can still hold a reading.
- Verified by `suites/test_kept.nim`. All fixers and all checks of a settled text with no fence make
  one reading of each kind. Each reading equals that of its scanner over each ordered pair of nine
  texts. It does so too over one text with each of its bytes changed in turn.
- Verified by hand, 2026-12-25: seventeen faults planted in copies each fail that suite. A variable
  that all threads share can hang it instead. Over `curator` and `contributor` at `8d2ef8d`, the
  command line prints the same 37,835 lines as before.

**A run of the fast rules takes about 0.6 of the time that it took.** Measured 2026-12-25 over the
files of `src` at `8d2ef8d`, 1.0 MB, on the machine of a delegate with 4 cores.

| Figure | Before | After |
| --- | ---: | ---: |
| Time on 4 cores, median of 11 pairs, first take | 2.86 s | 1.67 s |
| Time on 4 cores, median of 11 pairs, second take | 3.38 s | 1.94 s |
| Time on one core, median of 7 pairs, first take | 7.99 s | 4.14 s |
| Time on one core, median of 7 pairs, second take | 9.09 s | 4.78 s |
| Copies of the fixers | 54.5 million | 39.8 million |
| Bytes that they copy | 3,894 MB | 2,747 MB |
| Blocks that they ask for | 72 million | 53 million |
| `koch check-files`, median of 5 pairs | 70.0 s | 50.5 s |

- Before, those files took 7,818 scans of a whole text, 163 for each file. Each file also took 270
  views and 84 walks. A counter in a scratch copy read them.
- Over `spacing.nim` and `articles.nim`, callgrind counts 1,253 million instructions in place of
  2,352 million. The walks took 25% of them, the tokens 14%, and the views outside a walk 11%.
- The shape of the fence is read only where a step changed the text (`settled`). Without that, the
  run takes 1,316 million instructions. `suites/test_chain.nim` holds that a fixer never writes
  inside a fence.

**The reading is no argument of a check, so state stands at module level.** Each variable belongs to
one thread, and each public reader tells the compiler that it has no side effect. The suite holds
that claim, since the compiler no longer does.

- Rejected: the reading as an argument of each check and fixer, in place of its text. No state would
  stand then. But each public routine of each rule would change, and so would each call in the
  suites and in `curator/overseer`.
- Rejected: the tokens alone, as #1738 first proposed. They took 14% of the instructions.
- Rejected: a table of many texts. The walks that are left take 5% of the instructions. They come
  from rules that read each file of a package in turn.
- A public reader answers with a copy. A lent answer makes both sides of `a.tokens == b.tokens` one
  place, so two texts compare as equal. Verified by hand, 2026-12-25, and the suite holds it.
- Cost: that copy, and the copy of the key. The marker pass of a run with `--full` copies 648 MB in
  place of 571 MB.
- Cost: a thread that ends frees no reading, as valgrind shows. At its peak, a run over `curator`
  and `contributor` holds 485 to 489 MB in place of 461 to 474 MB.
- Cost: a settled text with a fence takes five scans of its tokens, and two of each other reading.
  The text and its masked view take turns, and the fence itself is read from the text.
- Cost: a rule that asks a scanner itself, as `isMerging` does, raises no count. So the law on one
  reading does not see it.

## Form

**Each check of form reads text alone, so it serves every kind (`checkForm`).** A line holds no
CR, no tab and no trailing whitespace, and at most 100 visible characters where a break can fix
it. A file ends in exactly one newline, so an empty file breaks that rule too. The static pass of
`curator/overseer` runs these checks on every kind it reads, and the command line on each Nim file.

- Each finding names its rule: `trailing-whitespace`, `line-ending`, `tab`, `line-width` or
  `file-ending`. A fixer reaches trailing whitespace, the file ending, and a tab in a plain string.
- Whitespace at the end of a line inside a long string stays for hand, since a cut changes the
  value of the string.
- Verified by `suites/test_form.nim`.

**Width counts visible characters (`width` of `form.nim`), as the Architect asked on #1474.** A
character is a rune with each mark after it. A mark is a combining mark, a variation selector, a
skin tone or a tag (`isMark`). A joiner joins the rune after it, and two regional indicators make
one flag. So `𝐦̂`, `☑️` and an emoji sequence each count one.

- Each check and each fix of width takes this count, so a fix never writes a line that the check
  reports for its width alone. Each report of a width gives this count, and calls it
  "characters". The column of a report stays in runes (`placed`). That is intended: no test holds
  it. A grep on 2026-12-18 found each comparison with `LINE_MAX` reading `width` or `isWide`.
- A mark that opens a text opens no character. So the width of a text is the sum of the widths of
  its pieces. That holds where no cut falls after a joiner or inside a pair of regional indicators.
  The wrap of a call adds the widths token by token (`flatten` of `wrapping.nim`). No token of Nim
  ends with a joiner or splits a flag, so the sum holds there.
- A text counts no more characters than runes. So this count reports no line that a count of
  runes passes.
- Rejected: a count of runes. It counts `𝐦̂` as two, so a doc of 86 visible characters with 20
  such marks reads as 106.
- Rejected: a count of columns, where a wide character counts two. The Architect asked for the
  characters that the hand types (#1474).
- Verified by `suites/test_form.nim`, with each kind of mark and join. There a line of 100
  characters passes, and a line of 101 reports at the column of character 101. Each holds a
  combining mark, a variation selector or a sequence of joined runes. Verified by
  `suites/test_wrapping.nim` too, where the report of a line of 106 characters and 151 runes gives
  106.
- Cost: a mark of another script, as a vowel sign of Devanagari, counts as a character of its own.
  `isCombining` of `std/unicode` holds the combining blocks of Latin and of symbols alone.
- Cost: a wide character, as a character of Han or an emoji, counts one, though a terminal gives
  it two columns.

**A trailing comment in Nim takes exactly two spaces before its marker (X.9).** The marker is the
first `#` after the code of a line. The check reads it on the code-only view and on a
code-and-comments view, which blanks strings alone. So a `#` inside a string or a char never trips
it. A line with no code, such as a whole comment or a doc line, holds no trailing comment. The
static pass of `overseer` does not run this check yet.

- A column of aligned trailing comments is a finding, by the ruling of the Architect. The charter
  examples that aligned a column now take two spaces. The excerpt of `algebra.nim` in
  `EXAMPLES.md` keeps its one space, because it is quoted verbatim at its pin.
- Verified by `suites/test_form.nim`: a gap of one, of none and of five fails, after code and after
  a string. A `#` in a string, a char, a block comment or a long string passes, and so does a whole
  comment line.

## Layout fixes

**Each layout rule that has one right answer has a check and a fixer, from one reading.** The checks
and fixers of separators, signatures and calls share the reading of `wrapping.nim`. Spaces read
`spacing.nim`, and `## Spaces` gives them. Blank lines read `blanks.nim`, and docs and defaults
`declarations.nim`, where `## Docs` and `## Block docs` give the docs. A construct that the
scanner cannot read with certainty stays as written, and its check stays silent.

**Parameters take commas while each type appears once, and semicolons where a group shares a
type (STYLE.md §5).** The rule holds on one line and across several, the separator after the last
group included, in a routine, a routine type and a lambda. The separator after a typed group never
changes what the compiler reads. A group without a type or a default stays, because a semicolon
after it ends the group.

**A tuple type takes commas between its fields (STYLE.md §5).** `tuple[a, b: int, c: X]` and its
form with `;` parse to one tree, so the rewrite moves no reading. A comment after a field stays.
A `;` in parentheses is a list of statements, and stays.

**Each signature has one layout, unless the hand marks its split (X.3).** A signature that fits
stands on one line, and a wrapped one that would fit is joined. Otherwise its parameters take one
line of their own, where that line fits. Otherwise one parameter, or one group of a shared type,
takes each line, with a separator after each group but the last. Each layout indents one level,
and the closing line opens with `)`.

- A separator after the last group, on a line before `)`, marks the split that the hand wants
  (`isMarked`). Such a signature keeps one group to a line, even where it fits, as a call with
  that mark does. Verified by `suites/test_wrapping.nim`: both `defineOperator` macros of
  `operators.nim` of the PGA library stay as written.
- A signature that holds a comment, or a group that spans lines, stays. So does one that fits
  where the body after `=` on its line does not, because a moved body and a wrap are two answers.

**A call that fits stays on its line, and one that does not keeps the line breaks of the hand
while each line fits (X.3).** A wrapped call that would fit is joined. Otherwise the line breaks
that the hand gave it stay, its arguments on one line of their own among them (`linesHand`). Only
where a line would cross `LINE_MAX` does it take one argument to a line, with a comma after each
argument but the last.
The outermost call that crosses `LINE_MAX` splits first, and each line it leaves is read again.
An argument splits its own call only where that call is the whole argument.

- An argument that the hand wrapped, and that fits no line, keeps its line breaks and moves with
  its new indent.
- A call that spans lines, with a comma after its last argument on a line before its `)`, is
  never joined (`isTrailed`). That comma marks the split that the hand wants. So such a call
  keeps one argument to a line, even where it fits. A split that knoller makes ends with no such
  comma, so it joins again once the call fits, as after a rename that shortens it. Verified by
  `suites/test_wrapping.nim`: the `newEnum` call of `algebra.nim` of the PGA library stays, and
  a split call joins once a rename lets it fit.
- The rule reads each bracket that call wrapping joins: a call `f(…)`, a method call `x.f(…)`,
  a generic call `f[T](…)` and an object constructor `T(…)`. A signature keeps its own layout,
  and a list that no call opens is never joined.
- A call that the hand hugs around a split call keeps the hug (`isHug`), as `x.add(Y(` with
  its `))`. The inner call takes the layout of its own, in place.
- The line breaks of the hand stay only where that call is the one bracket that spans lines.
  Cost: a call that holds another call spanning lines, and does not fit, splits one argument to
  a line. Each argument is then laid out again. Verified by
  `suites/test_wrapping.nim`: the call of `cayleys.nim` of the PGA library stays as written.
- A list that no call opens, and that spans lines, keeps its rows: the fixer never reflows it.
- A call stays where it holds a comment, a long string that spans lines, or a block. A block is
  a keyword that opens one, `;`, `do`, or `:` at the end of a line outside a condition.
- A line break that joining could read again stays, such as one between two operands.

**No fixer adds a separator after the last item of a list (X.3).** That separator is the one
mark of a split that the hand wants. A fixer that added it would make each of its splits
permanent, since the mark keeps a call or a signature split where it fits. So no list gains one: a
call, parameters, an array, a seq, a set, a table, a tuple, a constructor or an import bracket. A
separator that the hand wrote stays. The Architect ruled so on D2 of
[the rules walk (#980)](https://github.com/mraxilus/delegations/pull/980#issuecomment-7062317070).

- Each compiler accepts the separator in each of these lists, where a tuple holds several items,
  and `;` after the last parameter group. Verified by hand with 2.2.12, 2026-10-02, and with
  2.4.0, 2026-10-29.
- A list that no call or signature opens, such as an array, keeps its rows with or without the
  separator, since no fixer joins it.
- Verified by `suites/test_wrapping.nim`, `suites/test_chain.nim` and `suites/test_regressions.nim`:
  a call one argument to a line, too wide to join, keeps its lines and gains no separator. The
  cases of `suites/test_chain.nim` take the shapes of lines 331, 410 and 693 of `pga/cayleys.nim`
  of the PGA library at `3d9696e`.
- Cost: the mark reads alike whether the hand wants the split or wrote the separator by habit.
  The tree holds many such separators on calls and signatures too wide to join, and each keeps
  its list split. Their drop waits on the fixes of each project under #443 (D2 of #980), since no
  fixer removes a separator.

**Adjacent imports of one directory share one bracket, and a bracket of one module drops it
(X.5).** The merged statement takes the place of the first, and its items sort as bracket items
sort. An item keeps `{.all.}`. An import with `except`, `as`, another pragma, a comment or a
string stays apart. So does a statement that spans lines, or that names a second target after a
comma. Imports apart across a blank line stay too, because where they meet is a choice.

**Each list that the language leaves unordered sorts in dictionary order (X.10).** That covers
the imports, an `export` list, a pragma list of a declaration and the names after
`from … import`. Case and `_` are ignored, and a tie falls to the code point, so `Facing` comes
before `facing`. A pragma list holds its bare pragmas first, then those with an argument, each
group sorted. The items sort into the slots they held, and a `key: value` item moves whole.

- A pragma statement that opens its line stays, such as `{.push.}`.
- A list that holds a pragma which code defines stays. The compiler applies macro pragmas in the
  order written: `semProcAnnotation` takes the first macro, and that macro sees the rest. So a
  moved pragma of that kind can change the routine it yields.
- Cost: such a list stays even where its order moves nothing, and reading holds it. A built-in
  pragma missing from `PRAGMAS_BUILT_IN` reads as one that code defines, with the same cost.
- The built-in pragmas come from the sets of `compiler/pragmas.nim`.
- Verified by hand with `koch check-files`, 2026-10-02: the wired import check, in dictionary
  order, reports no new finding on the tree.

**Banners take the blank lines of X.2 exactly, and `strictFuncs` after the imports moves.** The
banner fixer sets each run beside a banner to the count that `checkBanners` reads. The late
`strictFuncs` moves to the place where a missing one goes. The blank lines above it go with it
where blank lines stand below it too.

- A banner spelled inside a string or a block comment that spans lines is text of it, and so is a
  blank line there (`runsBlank`). A blank line put there would change what the program prints.
- An absent `strictFuncs` goes above the doc of the first line of code. That doc is a run of `#`
  lines directly above the line, under a blank line or the start of the file. A `##` run there
  stays the doc of the module. Verified by `suites/test_idioms.nim`.
- So the `missing-doc` fixer reads that run as the doc of the line, and writes no placeholder.
  Verified by `suites/test_chain.nim`, whose case is the probe of #1109.
- A shebang and a source filter keep their own lines, so neither joins the run. Verified by
  `suites/test_idioms.nim`. A fence marker opens with `#!` too, so it joins no run either.
- Cost: a design note in `#` form directly above the first line of code, under a blank line,
  reads as its doc. So the directive goes above that note.

**A suite takes three blank lines before it, and a test two (X.2).** A first child follows its
opener at once, such as a test that opens a suite, or a suite that opens a `when` body. A suite
or a test after a banner takes the one blank line of the banner. The rule reads files under
`tests/` of their package alone.

- A test file lies below `tests` of its package, at any depth (`## Layout of a package`).
  `reports.nim` holds this reading and the reading of a stub, from the names below that
  directory. So the blank-line rule and the stub rules read one definition.
- Verified by `suites/test_blanks.nim`, which holds both readings to a table of paths.

**Knoller reads a stub as testament reads a category (#443).** A testament category is a folder
directly under `tests` of a package. Its tests are the files `t*.nim` at any depth inside it, as
`isTestFile` and `processCategory` of `testament/categories.nim` read them. Such a file is a stub
where a testament header opens it, that is, where the file opens with `discard """`. A file there
that opens with no header is a suite module, and no rule of a stub reads it. A file
`tests/test_*.nim` is a stub with or without a header, so a missing header there stays a
`stub-header` finding.

- `isStub` takes the source beside the path, since the header decides. Each caller holds the
  source already: `keysStub`, `checkTests` and `profiler` of `idioms.nim`.
- Rejected: the path alone, which reads each suite module of a category as a stub. Each one, such
  as `tests/suites/test_names.nim` here, would then take `stub-header` and `profiler-import`.
- Rejected: the header test at each of those callers, which writes the rule of a category three
  times.
- Cost: knoller reads the header of a file in a category at its first byte alone. Testament reads
  a header anywhere in the first ten lines, where no space stands before it. So a file of a
  category whose header stands lower is no stub here. The stub of STYLE.md §6 opens with its
  header.
- Verified by `suites/test_blanks.nim`, which holds `isStub` to a table of paths, each with a
  header and without. Verified by `suites/test_idioms.nim`: a stub one and two levels down in a
  category takes `stub-keys`, and a suite module takes neither. Each such stub includes its
  suite, so it takes the profiler import from that suite (STYLE.md §3).
- Verified by `suites/test_regressions.nim`: the stub `tests/rga3d/test_rga3d.nim` of the PGA
  library takes `stub-keys` and no `profiler-import`, as the same text at `tests/test_rga3d.nim`
  does.
- Verified by hand with `git ls-files`, 2026-10-08: no file of a category in this repository opens
  with a header. So the rule adds no finding here.

**A nested helper takes one blank line on each side (STYLE.md §1).** A helper is a routine that
the body of a routine declares at its own level. The rule holds right after the doc of the
enclosing routine too. A one-line `template` is an alias, and stays. The side that leaves the
enclosing body is not read, because a sibling of the enclosing routine stands there. No helper
moves.

- A routine on one line takes no blank line after the head or doc of the enclosing routine, or
  after another such routine. That is a `{.borrow.}` with no body, or a body
  on the line of its signature, with no doc after it. Borrowed funcs and thin wrappers then read
  as one group, as X.2 stacks undocumented one-line helpers. Verified by `suites/test_blanks.nim`:
  the template of borrowed funcs of the PGA library stays as written.
- One blank line still stands between the last of them and a stage or a routine of several
  lines. A routine with a doc on its next line counts as several lines. So it keeps one on each
  side, as documented definitions do in X.2.
- Each run of blank lines goes above a `#` comment on the line before, so the comment stays with
  what it names. A `##` doc and a banner never move with it.
- Both rules read the code view, so a `suite` or a `proc` in a fixture string never moves. A run
  inside a string or a comment that spans lines is never read.
- Cost: a helper inside a `when`, an `if` or a loop of the body is not read. X.11 asks each
  helper first in the body.

**A parameter drops a type that its literal default gives exactly (X.12).** A whole number gives
`int` inside the range of `int32`, and `int64` past it. A float literal gives `float`, `true` and
`false` give `bool`, and a string or a character literal gives `string` or `char`. `default(T)`
gives `T`, and `none(T)` gives `Option[T]`.

- `float = 0`, `cfloat = 0.0`, `HalfTurns = 0` and a named constant stay, because there the
  literal gives another type, or none. `int = 5_000_000_000` stays for the same reason, since Nim
  reads that literal as `int64`.
- Digits of base 16, 8 or 2 spell the bits of an `int64` (`typeWhole`). So `0xFFFF_FFFF` gives
  `int64`, and sixteen digits `F` spell -1 and give `int`. Verified by `typeof` on Nim 2.4.4, native
  and on the JS backend.
- A template and a macro stay, because a parameter of theirs without a type reads otherwise.
- Cost: a literal with a suffix, such as `0'u8` or `0u8`, and a raw string keep their type, though
  it is exact.

**A rewrite that widens its line past `LINE_MAX` stays only where a wrap fits.** `## Wraps` gives
which fixers widen, which wraps follow, and what the chain holds where none fits.

## Chosen numbers

**Each number that bounds work or tells two cases apart has its reason in the doc of its constant.**
Article II.11 asks it. Where the reason is a measurement, it stands here. Measured 2026-12-28, by
drivers outside the tree, over two sets of Nim files. One is the library, the compiler and the tests
of Nim 2.4.4. The other is `curator/` and `contributor/` of this repository.

| Constant | Value | What it rests on |
|----------|-------|------------------|
| `PASSES_MAX` of `wrapping.nim` | 3 | A file takes 2 passes at most |
| `ROUNDS_MAX` of `chain.nim` | 3 | A file changes in 2 rounds at most |
| `ATTEMPTS_MAX` of `chain.nim` | 4 | A file takes 3 attempts at most |
| `RUNES_EXCERPT` of `spacing.nim` | 12 | It shows 96 of 100 tokens whole |
| `ITERATIONS_VM` of `proofs.nim` | 1,000,000,000 | One file needs up to 4,650,000 |

- **The passes over calls.** `fixCalls` read each file as given, and again with the lines of each
  call joined. That is 4,264 files of Nim and 1,011 of this repository, none past 400 kB. A rewrite
  that never settles needs more passes than any bound gives. A low bound leaves such a file as
  written, and the run names it unsettled. A high one lets the rewrite run on to the limit of the
  line.
- **The rounds and the attempts of the chain.** Each bound stood at 12 for this count, over 1,011
  files of this repository and 501 of the library and the compiler of Nim. No file needs more than
  the bound that stands. The parser was asked twice at most, where `ASKS_MAX` allows 12.
- **The tokens beside a gap.** The share is 96.2% of 1,606,397 tokens in the library and the
  compiler of Nim. It is 95.9% of 1,602,509 tokens in `curator/` and `contributor/ronri`. Comments
  are left out.
- **The iterations of the probe.** The compiler counts them for each file apart, since each file is
  one call of a macro. The largest need is that of `text_layers.nim` of `rictaigau`, of 464 kB, to
  the nearest 50,000. The default of the compiler is 10,000,000. So a file of about twice that text
  would cross it, and no group in that file could be proven.

## Definition blank lines

**The run of blank lines before a definition takes the count that X.2 gives it (#443, rule
13).** The Architect ruled it so in chat on 2026-11-18, with the answers Q1 to Q3.
`checkDefinitions` and `fixDefinitions` of `blanks.nim` share one reading (`gapsDefinition`). The
rule reads each run between two items at module level. It also reads each run between two items
of each branch of a `when` there, since `when` opens no scope. The rule reads no run before the
first item of a level.

- An item is a code line at the indent of its level, with the lines that it holds. These are its
  brackets, its deeper lines, its doc, and each `elif`, `else`, `of`, `except` or `finally` branch.
- A routine, a declaration block (`type`, `const`, `let`, `var`) and a declarative call are
  definitions. A declarative call calls a template or a macro that the module declares, or a
  routine `define…`. A `when` counts as the definition that it holds first, and below it as the
  one that it holds last.
- An item is one line where its head line holds all its code. A routine with no body, as a
  borrow, is one line too, since only width wraps its signature.
- An item with a `##` doc on its head line or inside it is documented. A `##` inside a `#` comment
  is no doc. A doc right above an item stands with it, but does not make it documented.
- A `#` comment or a `##` doc at the indent of the definition, right above it, stands with it. So
  the run above them is the run that the rule reads, and the report names the head line.
- The rule reads the run only where the item above is a definition or an import. A pragma line,
  a statement, a banner or a free comment above it opens what follows, so the rule reads no run
  there. A free comment has a blank line under it.

**The definition below the run sets its count, and the item above decides each stack.** The
counts read the bullets of X.2 in this order:

- A declarative call after another stacks in its family, so no line and one line pass. Knoller
  cannot tell two families apart, so a run of two or more becomes one.
- A declarative call after a routine takes up to two, as the call of a template right under it
  (STYLE.md §2). A documented one-line call takes one there, as Q3 gives a documented one-line
  definition (D3 a of #980). A documented call over several lines is no one-line definition, so
  it takes up to two, as a call with no doc does.
- An undocumented one-line routine after another stacks in its group. Up to two lines pass, since
  X.2 gives no count between two groups. The first helper of a group takes two.
- A declaration block after another takes one.
- A documented one-line definition that no bullet above names takes one after any definition
  (Q3).
- Knoller reads Q3 after the imports too, as D3 a of #980 rules, since Q3 says that the definition
  below a run sets its count. Its case is `tools/head.nim:17` of `pga_visualiser`, two lines after
  the imports.
- Every other definition takes two, a routine of several lines among them (Q2). So the check
  reports one line and three lines.
- Inside a second-tier section, each count caps at one, since siblings there take one (X.2). Q1
  makes Wedge, Norms, Unitize and Support second tier. The nearest banner above the definition,
  outside a string, gives the section. Knoller changes the tier of no banner, so the library writes
  `#[[ ]]#` by hand where a section is second tier.
- The fixer sets each run to the nearest count that passes, last run first.
- The rule reads no run between two single bindings of one keyword on adjacent lines, since they
  share one keyword (X.5). `single-bindings` merges them earlier in the chain.
- Runs beside a banner, before a suite or a test, and beside a nested helper stay with
  `banner-spacing`, `test-blank-lines` and `helper-blank-lines`.
- Rejected: two lines after the imports for each definition, since the definition below a run
  sets its count (Q3).
- Rejected: a fence marker as a separator. It is a comment, so it stands with the definition
  below it.
- Cost: the rule reads no definition inside a `when` of a routine body, or of an `if` at module
  level. How often the library and the projects hold one is unmeasured.
- Cost: a declarative call in command form, with a generic bracket, or with a space before `(`,
  reads as a statement.
- The rule joins `checkFormatting` and the chain. The static pass of `curator/overseer` does not
  read it until the projects fix their runs (step 4 of #443).
- Verified by `suites/test_definitions.nim`. It holds one case of each shape that rule 13 of #443
  names, and the documented one-line call that D3 a of #980 names. A law runs over each pair of
  forms, each count from 0 to 3 and each tier. The imports stand above alone there, since the rule
  reads no run before them.
- Verified by `suites/test_chain.nim` and `suites/test_command.nim`, which pin the output of the
  chain and the command line.
- Verified by measurement at commit `14bab954`, 2026-11-20, with a driver that calls
  `checkDefinitions` and `fixDefinitions` alone on each file of the PGA library at `3d9696e`. The
  hand change of Q1 stands at `operators.nim` lines 298, 319, 365 and 393. With it, the check
  gives 23 reports, and the fix adds 16 blank lines and removes 9.
  Without it, the check gives 33 reports, and the fix adds 28 blank lines and removes 9, by `diff`.
  One line that it removes holds spaces alone. A second check of each fixed copy gives 0 reports.
- Verified by the suites of the fixed copy with the hand change, under Nim 2.4.0 on 2026-11-20.
  `rga3d` gives 33 OK, 0 FAILED and 5 SKIPPED. `cga3d` gives 28 OK, 0 FAILED and 10 SKIPPED.
- Verified by measurement over the projects of the repository at `16a573cc`, 2026-11-21. A driver
  calls `checkDefinitions` alone on the `.nim`, `.nims` and `.nimble` files that git tracks in
  each project. Knoller at `fd3bc4b5` and knoller at `1bed07fd` give the same reports at each
  project. Knoller gives 39, audit 42, assayer 5, probe 5 and `pga_benchmark` 316.
  `pga_visualiser` gives 193, `dance_ontology` 531, `rictadni` 24 and `ricysoho` 117, which is
  1,272. A search of each file that git tracks finds no documented one-line call at module level
  there, so the ruling changes no report.
- Verified by `koch fix --dry-run --branch:main` over each project of the same tree, with koch
  built at `fd3bc4b5` and at `1bed07fd`, 2026-11-21. Each gives 1,007 fixes of this rule, and the
  two outputs are the same, byte for byte. The count differs from that of the driver, since the
  chain runs every fixer, and leaves each file that does not settle as written.

## Configuration blocks

**Definitions of one configuration that stand next to each other share one block, and the
configuration that a build gets by default comes first (X.11).** The Architect ruled so on rule
14 of #443, as option b. Knoller never moves a definition out of its family
(`checkConfigurations`, `fixConfigurations`).

- Two blocks of one configuration, each with no other branch, join only where blank lines alone
  stand between them. The fix deletes the head of the second block, so its body follows the
  first, with the blank lines between as written. A definition or a comment between keeps the two
  apart, since what stands there can belong to the family of either. Conditions that read alike,
  spaces aside, are one configuration.
- A two-way `when` whose condition is false by default puts its default last, so it reports. The
  fix swaps its branches. The new head names the complement by the constant that names it, as
  `IS_RIGID* = not IS_CONFORMAL`, or else with `not`.
- Two blocks of complementary configurations side by side put the default last where the first
  condition is false by default. So they report too, and the fix swaps the two blocks (D3 a of
  #980). Each block holds no other branch. The default reads as the two-way `when` reads it. The
  second condition is the complement of the first as the fix of a two-way `when` writes it, either
  way, spaces aside. So `IS_RIGID` and `not IS_CONFORMAL` each complement `IS_CONFORMAL`.
- The fix of such a pair moves each block whole, with its head and the comment of its head, so
  neither stays for hand. The blank lines between the blocks stay as written. A definition or a
  comment between them keeps them apart, as it keeps two blocks of one configuration apart.
- The default comes from the define of the package. A module-level constant with a `define` or
  `booldefine` pragma and a literal `true` or `false` gives it, with its type stated or not. So
  does a constant written `not` of such a constant. The audit reads them over each project
  (`readConfigurations`). Knoller reads them over the modules of its run alone, so a run on
  `pga/cayleys.nim` alone gives no report.
- A condition that no define gives names no order, as `defined(js)`, which the target sets.
  `isMainModule` and `compileOption(…)` name no configuration.
- The rule reads each `when` at module level or in a branch of one, in a type section, and among
  the fields of an object. A `when` inside a routine or inside a `block:` value holds no
  definition, so it is unread, and so is a pair there.
- Outside a pair, a head with a trailing comment stays for hand, so the fix writes no comment
  away. So does a body whose indent differs from the block that it joins.
- Verified by `suites/test_configurations.nim`, which quotes `Formal` of `pga/cayleys.nim` and the
  constants of `pga/algebra.nim` of the PGA library at `3d9696e`. Verified by
  `curator/overseer/tests/suites/test_fixes.nim` too. They hold each bullet above, and the two costs
  below.
- Verified by hand with knoller at `0b795b5f` on the PGA library at `3d9696e`, 2026-11-20. A
  driver imports `knoller`, reads the defaults of the package, and runs the check and the fix on
  each file that `git ls-files '*.nim' '*.nims' '*.nimble'` lists. It gives 1 report, at line 37
  of `pga/cayleys.nim`, which is `Formal`, the place that the ruling names. The fix swaps its
  branches in 4 lines. The ruling gives `Formal` a hand change in their place: `round` with no
  condition, and `flat` under `when IS_CONFORMAL`.
- Verified by hand with Nim 2.4.0 on the copy that the fix wrote, 2026-11-20. Each suite builds
  and runs by `nim c -r -d:testing -d:nimUnittestAbortOnError:on` and the matrix line of its stub.
  rga3d gives 33 OK, 5 SKIPPED and 0 FAILED, and cga3d gives 28 OK, 10 SKIPPED and 0 FAILED, as
  the library as given does.
- Verified by hand with a driver over the projects of the repository at `16a573cc`, 2026-11-21.
  It reads the defaults of each project, and runs the check on each file that git tracks there.
  Knoller at `fd3bc4b5` and knoller at `1bed07fd` give no report, and so does
  `koch fix --dry-run --branch:main` built at each. Only `HAS_FORMS_DENSE` of `pga_benchmark`
  gives a default, and it guards one import on one line, so the rule reads no two-way branch and
  no pair. The pair of `IS_RIGID` and `IS_CONFORMAL` in `CATALOGUE` of `pga_benchmark` stands
  inside a `block:` value, and its project gives neither a default.
- Verified by hand with that driver on a copy of the PGA library at `3d9696e`, 2026-11-21.
  Knoller at `fd3bc4b5` and knoller at `1bed07fd` each give the 1 report at `Formal`.
- Rejected: a join of every block of one configuration in a section, which takes `■` and `□` of
  `pga/operators.nim` out of their family.
- Cost: knoller reads the lines with a scanner, and never with a parser. A body runs while its
  lines stand deeper than its head, so a line of a string at column 0 ends it. A branch on the
  line of its head, as `when C: a`, and a chain with `elif` are unread.
- Cost: a complement written in another form names no pair, so the order of the pair is unread.
  An example is `not IS_RIGID` beside `not IS_CONFORMAL`.

## Docs

**Each declaration takes a doc where its shape puts it, and `## TODO: Document.` waits for its
text (VI.1).** The rule reads each name that `declared.nim` declares. A local, a parameter and a
placeholder take none. Nor does a field, an enum member or a name inside a section, since each
section takes one doc instead (Section docs). Names that one line declares share one doc, so that
line reports once. The check and the fixer share one reading, `writesDoc` of `declarations.nim`.

- A doc counts where it trails the line of the declaration, or the last line of its value or its
  type. A doc that opens the first line below either one, at a deeper indent, counts too. The doc
  of a routine counts on the first line below its signature.
- The value of a binding runs on over each line of code below it at a deeper indent. Examples
  are the branches of `when`, a sum after `+`, and a `block:` below `=`. Nim reads those lines as
  part of the value, and `nim jsondoc` reads the doc below the last of them. Verified by hand
  with `nim jsondoc` of 2.2.12 and of commit `27763495`, 2026-10-25. 2.4.0 reads the
  same, verified by hand, 2026-10-29.
- A line of enum members ends on itself, because the `,` that closes it opens the next member.
- A name on a line that opens inside a bracket is part of an expression, and takes no doc. Such a
  name is a field of a tuple type, or a parameter of a routine type, over several lines. A doc
  among them breaks the parse, as one after the last field before `]` does. A routine declared
  there, as in `compiles(block: …)`, takes its doc as the first line of its body.
- An operator takes its doc as a routine of a plain name does (#2055). A borrowed or a poisoned one
  passes, as the examples of the charter write both (`PRAGMAS_EXEMPT`). A planned one takes its doc
  (IV.1), and its message opens with `TODO:`. Cost: a borrow with no comment near it passes too.
- A doc that holds another TODO, such as `## TODO: Make distinct.`, holds a design note and no
  text. The fixer moves the note above the declaration as a `#` comment (VIII.3), and the doc
  becomes the placeholder of its place. A doc of several lines that opens with a note stays for
  hand, because its outline can elaborate the note or the text. The lexer joins a `##` line right
  below it at any indent, so that line makes it a doc of several lines too.
- A one-line borrow or forward in a stack under a group comment passes (VI.1). The stack is a run
  of routines on one line each, at one indent, with the group comment right above it. The group
  comment is a `#` comment. A `##` doc right above the run is no group comment. Inside a
  routine, it is the doc of that routine.
- Code in `quote do:` passes too, since its generator carries its docs through a parameter. So
  does a doc on the line above a declaration that is no routine, at its indent, because it stands
  out of place.
- A doc that only blank lines and `#` comments stand above is the doc of the module. The
  Architect ruled so on
  [D3 a](https://github.com/mraxilus/delegations/pull/980#issuecomment-7054999563) and
  [D1 a](https://github.com/mraxilus/delegations/pull/980#issuecomment-7062317070) of #980.
  It is the doc of no declaration. So missing doc reports the declaration right below it, and
  writes its placeholder there.
- The rule reads the end of each line from its tokens. A string, the closing `"""` of a long
  string and a character literal hold no bracket and no comment for it. A line whose last token
  is `,`, or an operator that ends in `=` or `&`, continues its statement.
- A value or a body that opens a long string, or a comment of several lines, takes its doc where
  that string or comment closes. A doc written on its first line would stand inside the string,
  and change its value.
- Nim 2.2.12, 2.4.0 and commit `27763495` refuse a doc after the `=` of an argument
  inside an open bracket. They refuse one after the `:` of a field or a key there too, as
  `expression expected`. Verified by hand with each compiler, 2026-10-29.

**The fixer writes each doc where doc position puts it and `nim doc` reads it (D2 a of #760).** A
declaration on one line takes it joined to that line, where the joined line fits and holds no
comment. Otherwise the doc takes the next line, one level in (STYLE.md §5). A routine takes it as
the first line of its body, at the indent of the body.

- That indent is of the first line of the body that is no comment, since a comment can stand
  anywhere above the code (`indentBody`). A string alone is a body too.
- A place that a doc would split stays for hand, with its report. The signature of a routine leaves
  a bracket open there, as `= (case i` does. Or the last line closes a bracket around the routine,
  as `(compiles do: …)` does. Or the next line opens a `##[ ]##` doc, which the lexer joins.
- Cost: a body that opens with a bracket alone, as `= (` or `= @[`, stays for hand too, though Nim
  reads a doc below it.
- A value or a type over several lines takes the doc after an `=` that ends its first line,
  where that line fits. The library writes it so, as `Cayley1D* =  ## …`. Otherwise the value
  takes the doc joined to its last line, or on the line below it, one level in.
- A `case` value takes the doc on the line below its last branch, because `nim doc` reads none
  that trails a branch.
- A value that opens `block` takes `#  TODO: Document.` above it (Block docs). So does a
  declaration inside a body, but a routine, in the place of its shape (Marks of docs).
- `nim jsondoc` of 2.2.12 and of commit `27763495` reads a doc in each of these places. It
  reads none after the `(` of a call, after `[`, `,` or a binary operator. Verified by hand with
  both compilers, 2026-10-25, and with 2.4.0, 2026-10-29.
- Nim parses no doc on the line below an `=` that ends the first line. So a first line too wide
  for a joined doc sends the doc to the close. Verified by hand with both compilers, 2026-10-25,
  and with 2.4.0, 2026-10-29.

**A forward declaration takes the doc of its routine, and the fix leaves that move for hand.**
`nim doc` of Nim 2.2.12, of 2.4.0 and of commit `27763495` reads the doc of a forward
declaration, and drops the doc of the definition. Where the forward declaration holds no doc, the
page shows none. Verified by hand with `nim doc` of 2.2.12, 2026-10-25, and of each compiler,
2026-10-29. A `## TODO: Document.` there would hide the doc below it, so the fix writes none.

**Missing doc runs after the wraps, and before the comment above.** A doc joins a line only where
the line fits once the wraps settle it. Rejected: missing doc before the wraps. There a doc that
trails a line which opens a bracket holds apart a call that the wraps would join.

- A nested helper on one line that takes its doc stands on two lines. So the next round gives it
  a blank line on each side (STYLE.md §1), and the chain settles in two rounds still. Verified by
  hand with `knoller --check` on each project of this repository, 2026-10-25: no file stays
  unsettled.

- Verified by `suites/test_declarations.nim`: each kind and shape of declaration, and what passes.
  It holds a shared line, a design note, a forward declaration and the lines that the fix
  traces. It holds a value over lines in each shape that takes its own place, and a value that
  opens `block`.
  It also holds cases of this repository whose value or signature runs past its first line, each
  named where it stands.
- Verified by `suites/test_chain.nim`: a call that the wraps join takes the doc after them.
- Verified by hand on the PGA library at `3d9696e`, 2026-10-25, with a driver that runs
  `fixDocsMissing` alone. It writes 43 docs where `nim doc` reads them. `nim jsondoc` of commit
  `27763495` reads 42 of those docs, in the rigid and the conformal configuration. The other one
  is the doc of a private field, which `nim doc` shows nowhere. Knoller at `9d6d168e` writes
  those 43, and a placeholder above each of the 8 values there that open `block`, verified by
  the same driver, 2026-11-27. A second run writes nothing.
- Verified by hand on the output of those 43 writes, 2026-10-25: the suites of `rga3d` and
  `cga4d` compile and pass, with commit `27763495`.
- Verified by hand with that driver over each Nim file of this repository and of the library,
  2026-10-25. A second fix writes nothing, and no token but a comment changes. A probe parses
  each file the fix writes with `parseStmt`, under 2.2.12 and under commit `27763495`, and
  each one parses. Each one parses under 2.4.0 too, verified by hand, 2026-10-29.
- A doc that opens the line right below the first line of a declaration counts, though the
  value runs on past it. That holds for a line inside a bracket, where `nim jsondoc` reads no
  doc. Verified by hand with `nim jsondoc` of 2.2.12, 2026-10-25, and of 2.4.0, 2026-10-29. The
  fixer never writes a doc there, and doc position moves such a doc (below).
- Cost: a routine with no body reads as a forward declaration where any overload of its name
  follows.
- A routine on one line reads as a forward where its body is one expression, with one operator at
  most (`isForwarding`). `m ∧ n` hands on to an operator as `wedge(m, n)` hands on to a routine, and
  III.2 makes one the alias of the other. A body with two operators, two statements, an `if` or a
  closure derives something of its own, so it takes a doc. An iterator hands on by its walk, as
  `items` of the PGA library does: `(for d in string(b): yield d)`.
  - Verified by `suites/test_declarations.nim`, over the bodies that it lists on both sides.
  - Rejected: a bound of 40 bytes on the body. It passed `dot` of `vector.nim` of `dance_ontology`,
    which applies five operators in 33 bytes.
  - Rejected: no operator at all. It refused four plain forwards to one operator, in `timing.nim` of
    `pga_benchmark`.
  - Cost: calls nest freely, as `f(g(a), h(b))`, since the tokens do not tell a conversion from a
    call. A constructor, an assignment and an interpolated string pass for the same reason.
  - Cost: each prefix and each range counts as an operator, so `f($a, $b)` takes a doc. No file of
    this repository holds such a forward, 2026-12-28.

**Each doc stands in the one position that STYLE.md §5 gives its shape (VI.9).** The Architect
ruled so on rule 5 of #443. For most shapes that position is where `nim doc` reads the doc. Doc
position and missing doc read one place for each declaration (`placements`), and where its doc
stands (`target`). So each doc that the fixer of one writes, the check of the other passes.

- For the doc of a routine, STYLE.md §5 alone sets the position. `nim doc` reads the doc of a
  routine in each place that the fix moves it from. These places are the signature line, the line
  after a blank line, and another indent. Verified by hand with `nim jsondoc` of 2.4.0,
  2026-11-20, on one probe of each shape. `## Section docs` gives the doc of a section.
- A one-line doc of a type, a field, a binding or an enum member stands on its line, where the
  joined line fits `LINE_MAX`. Two spaces stand before its `##`. Otherwise it takes the next line,
  one level in. A trailing doc that widens its line past `LINE_MAX` moves there.
- A next-line doc of several lines, or below a line that holds a `#` comment, stands one level in
  too. A trailing doc keeps the lines below it that continue it, at the column that the hand gave.
  The lexer joins each `##` line right below a doc into that doc, at any indent. So no move splits
  such a doc, and that holds on the first line of a value over lines too. Inside a body, such a
  doc takes the next line whole (Marks of docs). Verified by `suites/test_declarations.nim`, with
  `nim jsondoc` of the compiler that builds it.
- A doc above a type, a field, a global binding or an enum member moves where missing doc writes
  it. It joins the line where it fits, else it takes the next line, one level in. A value over
  brackets takes it after its close.
- A doc moves from above only where a blank line or a `#` comment stands above it. A doc right
  below other code stays, because that code can own it. So does a doc that a declaration holds as
  its own. A doc above a local binding stays, since a local binding takes none.
- A doc that only blank lines and `#` comments stand above stays where it stands, as the doc of
  the module. The Architect ruled so on
  [D3 a](https://github.com/mraxilus/delegations/pull/980#issuecomment-7054999563) and on
  [D1 a of #980](https://github.com/mraxilus/delegations/pull/980#issuecomment-7062317070),
  since `nim doc` reads it so. So a license header or a block comment above it changes nothing.
- Doc position reads the first line of the file that holds code or opens a doc. A doc whose run
  opens there is the module's. `nim jsondoc` of 2.4.0 reads it as the description of the
  module, and gives the binding right below it no doc. Once missing doc writes its placeholder
  there, it reads both. Verified by hand, 2026-11-21, on probes under no line, under a license
  header and under a block comment, and on one probe after the placeholder.
- Elsewhere at module level, `nim jsondoc` of 2.4.0 reads a doc above a declaration into the
  description of the module too. So the move gives that doc to its declaration, since the hand
  that wrote it there meant it for that one. That holds for a doc below another doc at the start
  of the file too. Verified by hand, 2026-11-21, on a probe of a doc under a blank line past
  code, and on one below a doc of the module. A probe after each move reads the doc as that of
  its declaration, and the doc of the module stays.
- A one-line doc can stand on the line below the first line of a value over lines. It moves after
  the `=` that ends that first line, where it fits. Otherwise it moves after the close of the
  value, joined where it fits, else one level in. `nim doc` reads none below an `=` that ends the
  first line, nor after `[` or `(` (above).
- The doc of a routine opens the line after its signature, at the indent of its body. A doc on the
  signature line, after a blank line, or at another indent moves there.
- Doc position reads as a declaration each line of code in a `type`, `const`, `let` or `var`
  section, at any depth (`sections`). A keyword line that holds one declaration is one too. A
  line that continues an expression declares nothing.
- Verified by `suites/test_declarations.nim`, for each shape and for each doc that stays. The cases
  of `type Order` and `lut_grade_by_basis` quote the PGA library at `3d9696e`.
- Verified by hand with knoller at `9d6d168e` on the PGA library at `3d9696e`, 2026-11-27. A driver
  imports `knoller` and runs `checkDocs` and `fixDocs` alone on each file that
  `git ls-files '*.nim' '*.nims' '*.nimble'` lists. It gives 2 reports. The fix moves the doc of
  `type Order` onto its line, and the doc of `lut_grade_by_basis` above it as `#`. A second fix
  writes nothing.
- Cost: a doc that trails the first line of a value over brackets, or of a signature over lines,
  stays, though `nim doc` reads none there.
- Cost: a doc above a routine stays, and neither rule reads it, though `nim doc` reads none there.
  Missing doc then writes `## TODO: Document.` in the body, so the doc above and the placeholder
  both stand. Verified by hand through the whole chain, 2026-11-20, on one probe of each kind of
  routine body.
- No Nim file of the tree at `16a573cc` opens with a doc right above a declaration. Nor does one
  hold such a doc below blank lines or `#` comments alone. Verified by a scan of each file that
  `git ls-files '*.nim' '*.nims' '*.nimble'` lists, 2026-11-21.

## Block docs

**The doc of a value that opens `block` stands above its declaration, after `#` and two
spaces.** The Architect ruled so on D1 c and D1 b of #1020. `nim doc` reads no doc of such a
value with `block:` on its `=` line, wherever the doc stands. `## Marks of docs` gives the mark.
`blocks` of `declarations.nim` reads each such binding, at any reach, and where its doc stands.
Doc position and missing doc both read it, so each doc that the fixer of one writes, the check of
the other passes.

- `block:` stays on the `=` line, so the body takes one indent. The doc stands on its own lines
  above the declaration, or above the name in a section. A blank line stands above it. None
  stands where the line above opens the body that holds it, as `if` does, or where the file opens.
- `nim jsondoc` reads no `##` there, and one above a declaration at module level joins the doc of
  the module. So the doc takes the mark. The suite "Article VI.9" of `test_declarations.nim`
  fails once the compiler that builds it reads one of these places, and that place then takes
  `##` again.
- The comment right above the declaration, at its indent, is its doc. Inside a body, a plain
  comment there is a stage comment and no doc (Marks of docs). A `##` there stays where code
  above, the module, a routine or another declaration holds it, as the lexer joins it.
  `heads` gives the doc of a routine named in backticks, which no declaration reads.
- Inside a body, a `##` that opens the body of a routine stays its own, as of a foreign routine
  that `heads` leaves out. A doc that opens the block of a call, such as `suite`, is the doc of that
  call after either mark (Marks of docs). So it is no stage comment, and the doc below it takes a
  blank line above it.
- `blocks` reads the lines that declare in a `const`, `let` or `var` section (`sections`), and
  each placement that opens `block`. The reading of declarations passes over each name below a
  section nested in a block, so it alone would miss such a value. Verified by hand with a probe of
  `declarations` at `9d6d168e`, 2026-11-27.
- `sections` walks up from a line to the keyword of its section. It stops at an enclosing line
  that ends on `=` or opens `block`, other than the keyword alone. So a statement in the body of a
  value declares nothing, as a labelled `block` or an assignment that opens `block`.
- Missing doc writes `#  TODO: Document.` above a global such value that its keyword line
  declares, as `const V = block:`, with the blank line where it is due. Inside a section the doc
  of such a value is optional, so missing doc writes none there (Section docs). A comment above
  counts as the doc, and so does a `##` that doc position moves there.
- Doc position moves a `##` doc that trails `block:` or stands first in the body. It moves the
  doc to the lines above the declaration, with each line that the lexer joins to it. Each run of
  `#` that opens a doc line there becomes the mark, and the outline keeps its steps (`marked`).
  The blank line comes where it is due. Inside a body, a stage comment right above the doc heads
  its paragraph, so no blank line goes between them.
- A doc inside or after `block:` with a comment above it too is two docs, so it stays for hand.
  So does a `block` that opens below `=`, since its body would take one indent less. Its message
  says why. A `=` that closes the head of a routine, as of a lambda, opens no such `block`. Its
  binding takes its doc after that `=`.
- Cost: at global reach, a plain `#` comment right above such a value reads as its doc. It may
  remark on the line above it, though. Doc position then gives it the mark.
- Cost: a binding of a routine type whose `block` opens below its `=`, as `let f: proc(): int =`,
  reads as the head of a lambda. So it takes no report of this section.
- Verified by `suites/test_declarations.nim`. Its cases are `lut_grade_by_basis` and `∪` of the
  PGA library, and the doc after `block:` that knoller at `6905e55e` passes. They also hold
  `FACINGS` of `dance_ontology` and `LUT_INITIAL_BY_PAIR` of `ricysoho`, each with its domain. The
  review of #1070 found three more cases, and each is held with its domain. They are a statement
  in the body of such a value, a lambda whose body opens `block`, and a doc on `###`.
- `knoller --check`, built at `91afb878`, finds `mesh.nim` of `pga_visualiser` and `walk.nim` of
  `dance_ontology` unsettled after its rounds. So it leaves each file as written, and the report
  of a value that opens `block` in each stays. Verified by hand, 2026-11-28.

## Section docs

**A section takes one doc on its keyword line, after `#` and two spaces, and no name inside it
needs one.** The Architect ruled so on
[D1 c](https://github.com/mraxilus/delegations/issues/1020#issuecomment-7201142237),
[D2 a](https://github.com/mraxilus/delegations/issues/1020#issuecomment-7227676514) and
[D3 a](https://github.com/mraxilus/delegations/issues/1020#issuecomment-7227196529) of #1020. A
`const`, `let`, `var` or `type` keyword alone on its line opens a section. `sectionsBare` of
`declared.nim` reads each one in the walk that reads each name, with the reach of a binding on its
line. `sectionsDoc` of `declarations.nim` reads where its doc stands, at any reach, and both rules
read that.

- A section takes a doc at each reach where a name of its kind took one before the rulings (VI.1).
  The rulings move that doc to the section, and drop no reach where a doc was asked. So a `type`
  section takes one at every reach, as each type did. A `const`, `let` or `var` section takes one
  at global reach alone. A binding inside a routine, or a block that opens a scope, is a local. A
  binding of the entry block can reach the whole module, but V.10 puts it in a routine.
- Rejected: a doc of a section at global reach alone. It drops the doc of each type inside a
  routine or the entry block, which knoller at `3fd4d739` asks for.
- Doc position reads the doc of a section at every reach, since `nim doc` reads it at none (VI.9).
  So a `##` on the keyword line of a local section takes the mark. A `##` right below it joins
  the keyword line or moves above it, as at global reach.
- A comment above the keyword of a local section stays where it stands, and doc position joins
  none to the keyword line. Inside a routine, a stage comment stands there (VI.4). The doc of a
  call, such as `suite`, stands there too. So a `##` right below a local keyword is the doc of the
  section, even under such a comment. Only a doc after the mark counts there, or a `##` that
  takes it, but not the doc of a call. So missing doc reports a local `type` section under a stage
  comment or under the doc of a call.
- A doc that moves above a local keyword below the doc of a call takes a blank line above it
  (Marks of docs).
- A plain comment that trails the keyword is the doc of the section at every reach, in the old
  form (Marks of docs). So missing doc writes no placeholder beside it.
- Cost: a call of a template whose body is `untyped` opens no scope at global reach. But `reach`
  reads each block opener but `when` as a scope. So a section in such a body takes no doc, though
  its names can be global.
- Neither rule reads a section in the body of `quote do:`, whose reach is where the macro expands
  (`generated`). Nor does either read a section that opens inside a bracket, which is part of an
  expression (`linesNested`). Knoller at `3fd4d739` asks for no doc of a name in either place.
- No name inside a section needs a doc, and no field and no enum member needs one anywhere
  (`is_optional`). A doc that such a name holds keeps the position of its shape, so doc position
  still reads it. A design note in such a doc stays too, since no text waits there.
- A keyword line that holds one declaration, as `const N = 3`, opens no section here. Its doc
  trails the declaration as `##`, since `nim doc` reads it there.
- A comment that trails the keyword counts as the doc of the section, and so does a comment right
  above the keyword, at its indent. Inside a body, a plain comment above the keyword does not
  count. A `##` doc right below the keyword counts too, since doc position moves it to the keyword
  line or above the keyword.
- A `#` comment right below the keyword is no doc of the section, because it can head the first
  group of names. A `##` doc there above a value that opens `block` is the doc of that value.
- Missing doc writes `#  TODO: Document.` joined to the keyword line, since `nim doc` reads no
  doc there. A doc of the module right above the keyword stays the doc of the module (#980). So
  the placeholder goes on the keyword line below it.
- Doc position gives the mark to a `##` on the keyword line or above the keyword, at any reach.
  It gives it to a plain `#` on the keyword line at any reach too, and to one above the keyword at
  global reach. A doc that the lexer joins over lines
  below the keyword line moves above the keyword. A one-line doc right below the keyword, or above
  a global one, joins the keyword line where it fits. A doc right below the keyword that does not
  fit, or that runs over lines, moves above the keyword.
- `nim jsondoc` reads no doc on the keyword line, none right below it and none above it, at
  global reach and inside a routine. A `##` above the keyword past code joins the doc of the
  module. Verified by
  `suites/test_declarations.nim`, suite "Article VI.9", with the compiler that builds it.
- Rejected: a doc of several lines on the keyword line, with its outline right below it. A `#`
  comment right below the keyword can head the first group of names, so the two read alike.
- Cost: at global reach, a plain `#` comment right above the keyword reads as the doc of the
  section. It may remark on the line above it, though. Doc position joins such a comment of one
  line to the keyword line, and gives the mark to one that stays above.
- Cost: a one-line doc above a local keyword stays there, though it fits the keyword line.
- Cost: a keyword line that a fix writes, as `single-bindings` writes one, holds no line of the
  source as given. So the report of its placeholder names no line, and prints at the path alone.
  Verified by `suites/test_command.nim`.
- Verified by `suites/test_declarations.nim` and `suites/test_declared.nim`. The case of the move is
  the `const` at line 153 of `src/pga_visualiser/camera.nim` of `pga_visualiser`, with its domain.
  The case of a local section is the `const` at line 739 of `tests/test_rigid.nim` of
  `dance_ontology`. Its doc of several lines stands right below its keyword, under the doc of its
  suite. The domain of reach is each block that opens a scope, and the entry block.
- No bare `type` section of the tree stands off global reach, so the doc of such a section adds no
  report. Verified by hand, 2026-11-28, with a scan of each indented `type` line that
  `git ls-files '*.nim' '*.nims'` lists at `51d8e1aa`. Its one hit is the fixture of
  `suites/test_declared.nim`.
- Over the tree at `51d8e1aa`, `fixDocs` and then `fixDocsMissing` keep each token of code in each
  file that they write. A second run writes nothing. Verified by hand with a driver, 2026-11-28.

## Marks of docs

**Each doc that Nim does not read takes `#` and two spaces, and a plain comment keeps `#` and one
space.** The Architect ruled so on
[D1 b](https://github.com/mraxilus/delegations/issues/1020#issuecomment-7232098769) of #1020. A
doc that Nim reads keeps `##`. So a reader tells each kind of comment from the others by its
mark. `MARK_UNREAD` and `isUnread` of `tokens.nim` read the mark, so each rule reads it in one
place.

- Nim reads no doc of a section, nor of a value that opens `block` (Section docs, Block docs).
  Inside a routine, a block that opens a scope, a macro or `static:`, it reads no doc of a
  declaration either. It reads the doc of a routine, nested or not. It also reads the doc of a
  declaration in the entry block. It reads one in the body of a template too, where the template
  expands at top level.
- Nim reads a `##` that opens the block of a call as the doc of no call. In `suite` and `test`,
  and where a template wraps its body in `block`, it reads it nowhere. Where a template expands
  its body at top level, it adds it to the doc of the module.
- A `##` that is the whole body of a call keeps its mark. A plain comment is no body, so Nim would
  refuse the call.
- Verified by `suites/test_declarations.nim`, suite "Article VI.9", with `nim jsondoc` of the
  compiler that builds it. It runs with `--docInternal`, so a private name gives an entry, and a
  private `type` at top level is its control. Without the flag, a case of a private name passes
  whatever Nim reads there.
- Each line of such a doc keeps its step from the first line that holds text. A bare `#` above that
  line sets no step (`marked`). So a second run of the fix moves nothing.
- `linesBodied` of `declared.nim` flags each line inside such a body, in the walk that reads each
  name. Its reach differs from the reach of a binding. A template body, the entry block and a type
  body open no such body. The block of a call opens one, as `reach` reads it as a scope. Verified
  by `suites/test_declared.nim`.
- Inside a body, the doc of a binding, a type, a field or an enum member takes the mark in the
  position of its shape. Doc position gives the mark to a one-line `##` doc there, where it stands.
  Each move of such a doc writes the mark. Missing doc counts a doc after the mark there, and
  writes `#  TODO: Document.` for a local type. Verified by `suites/test_declarations.nim`, whose
  case is `read_other` of `tests/suites/test_hooks.nim` of `overseer`.
- A trailing doc of several lines there takes the next line, one level in, marked. STYLE.md §5
  puts a doc there where the joined line does not fit. A `#` line below a trailing comment does not
  join it, so a doc marked where it stood would read as two comments. Comment form would then close
  its first line inside its sentence, as at line 1314 of `design/checks.nim` of `dance_ontology` at
  `664bb39ab` (#1221). Verified by `suites/test_declarations.nim` and `suites/test_chain.nim`.
  - On a line that opens a value over lines, the doc takes the first lines of that value. The
    compiler accepts that source, as `nim jsondoc` shows in the test.
  - A move whose doc line would pass `LINE_MAX` stays for hand. A code line already past it only
    narrows, so its doc moves.
- A `##` right below the doc of a routine joins that doc, and `nim doc` reads it there. So it stays
  the doc of the routine, and the hand splits it where it means another doc. Rejected: a move of
  it, which would change the page of the routine.

**The doc that opens the block of a call takes the mark where it stands, and stays the doc of that
call.** `movesCall` gives the mark to a `##` right below the line of such a call, with each line
that the lexer joins to it. The line opens a statement outside brackets and declares in no
section (`linesCalling`). It opens with a name, and not a keyword, and it ends on `:`, as
`suite "…":` does.

- The doc after either mark stays the doc of that call (`linesCallDoc`). So a comment above a
  local keyword or value holds none of it, and missing doc writes the placeholder of a local type
  below it. A doc that moves above such a keyword or value takes a blank line above it, so the two
  docs stay apart.
- The `##` that opens the body of a routine, a foreign one among them, stays its own. `quote do:`
  opens generated code, whose docs Nim reads where the macro expands, so it opens no such block.
- A `##` that opens the block of a keyword, as `if`, stays too. It documents no declaration, so
  VI.1 asks for no doc there. Cost: Nim reads it nowhere, though its `##` claims that Nim reads it.
  No such `##` stands in the tree, by a scan of each line below a keyword that opens a block at
  `51d8e1aa`, 2026-11-28.
- Rejected: the `##` of a call kept as `##`. Nim reads no such doc as the doc of the call, so `##`
  there claims a doc that it does not read. Where the template expands its body at top level, the
  page of the module shows it.
- Verified by `suites/test_declarations.nim`. Its case is the doc of the suite "Internal:
  Simulation against Reference" of `tests/suites/test_asks.nim` of `dance_ontology`. Its domain
  holds `suite`, `test`, a template, a call with brackets and `do:`, and the docs below it.
- Cost: a `##` that trails the line of the call, or opens its block below a blank line, stays.
- Cost: the block of each call reads as a body. So the doc of a name there takes the mark, though
  Nim reads it where the template expands its body at top level. Verified by hand with a probe of
  `template group(name: string, body: untyped) = body`, 2026-11-28. No top-level call of such a
  template stands in the tree, by a scan of each top-level line that opens a block, 2026-11-28.

**The old form of the doc of a section, or of a value that opens `block`, is a plain comment
(#1070, #1092).** Knoller reads that form as a doc where no stage comment can stand, and doc
position gives it the mark.

- A plain comment that trails a bare keyword is the doc of its section at every reach. A stage
  comment stands on its own line (VI.4), so none trails a keyword. Doc position gives it the mark
  where it stands, and missing doc counts it, so no placeholder lands beside it. Verified by
  `suites/test_declarations.nim`, whose case is the `let` at line 467 of
  `design/reference_page.nim` of `dance_ontology`.
- At global reach, the run right above a bare keyword or such a value is its doc too.
- Inside a body, a plain comment on its own line stays a plain comment, since a stage comment
  stands there. So knoller never reads one there as a doc. Rejected: the old form on its own line
  read as a doc inside a body. It would give the mark to each stage comment above a local keyword
  or value.
- Cost: a lowercase label that trails a bare keyword reads as the doc of its section.
- Cost: the old form on its own line above a local keyword or value stays a plain comment, so its
  mark waits for hand.

**The rules of comments read a `#` comment whose first line opens with the mark as a doc, unless
its text reads as code.** The comment takes the kind `Unread` of `outlines.nim`, which
`isDocUnread` decides. Text that reads as code (`isCode`) is commented code, as in a `#` comment.

- Outline and summary read such a doc as a doc, so it is no commented code at an even step.
  Comment form reads its claims, and a trailing one is no label. The article check reads its
  prose. The stage rule reads it as a doc and not as a stage comment. Verified by
  `suites/test_outlines.nim`, `suites/test_claims.nim`, `suites/test_articles.nim` and
  `suites/test_stages.nim`.
- A comment after the mark whose text reads as code is commented code at an even step. So the
  outline, claims and articles read no prose there, and the stage rule reads a stage comment.
  `isCode` and `quotes` stand in `outlines.nim`, and `claims.nim` reads them, so each rule reads
  code in one place. Verified by the same suites and `suites/test_chain.nim`.
- Rejected: a doc read from its mark alone. The chain would then write `result = 1  #  result = 2`
  as `#  Result = 2.`, and `#  let x = 1` as `#  Let x = 1.`.
- Cost: code that `isCode` reads as no code, as `#  echo x`, reads as prose, as `# echo x` does.
- Cost: doc position and missing doc read the mark alone. So such code in the place of a doc counts
  as that doc there.
- A run of `#` lines keeps the kind of its first line. So a line at two spaces below code that the
  hand comments, as `#proc f() =`, stays a line of that code.
- Comment above lifts such a doc from a bare section keyword alone, where STYLE.md §5 puts a doc
  that is too long for its line. Elsewhere doc position places it. Trailing comment reads the gap
  before the marker alone, so the mark changes nothing there. Verified by `suites/test_form.nim`.
- The checks of comments in `curator/overseer/src` need no change. `prose.nim` passes Nim source to
  the article check of knoller, and `comments.nim` strips each marker with its spaces for the
  other kinds.

**`marked` writes each line of a doc after the mark.** The first line stands two spaces past `#`.
Each line below it stands as many spaces deeper as it stood, so the outline keeps its steps (VI.2).

- Curator code holds the mark. A driver applies the moves of doc position that give a doc its mark,
  and nothing else. It leaves a doc of the `Join` shape, whose move joins two lines, so the hand
  gives such a doc the mark where it stands. Verified by hand with knoller at `51d8e1aa`,
  2026-11-28: the driver finds no move left in curator code or `koch.nim`.
- Cost: a `##` above a local binding stays, where no doc of a binding stands. So does a doc after
  the mark on the line below a local declaration, though the joined line fits.
- Cost: a doc after the mark where `nim doc` reads a doc counts as no doc there, so missing doc
  writes `## TODO: Document.` beside it. Doc position reads none trailing `block:`, first in its
  body, or right below a keyword, since it reads `##` there alone.

## Stages

**A paragraph that a blank line opens takes a stage comment, where its routine comments another
stage (VI.4).** The Architect ruled this narrow form on rule 4 of #443. The paragraph must hold
three lines of code or more (`LINES_CODE_MIN`). The fixer writes `# TODO: Describe stage's
purpose.` above the paragraph, at its indent, as `## TODO: Document.` waits for the text of a doc.
It writes only where the line fits `LINE_MAX`, and otherwise the report stays for hand.

- A body is the lines below the `=` that ends a signature, deeper than the head, for each kind of
  routine. The lines below `test "…":` are a body too. A routine nested in a body cuts the
  paragraphs of the routine that holds it, and its body reads as its own (STYLE.md §1).
- A comment right above a nested helper belongs to the helper. A paragraph of routines on one line
  is helpers too. Neither opens a stage of the routine that holds them, since STYLE.md §1 puts
  each helper before the first stage. Verified by `suites/test_stages.nim`.
- A paragraph is a run of lines with text and no blank line between them, at any depth of the
  body. A line inside a string or a comment that spans lines opens no paragraph, and a blank line
  there ends none. Code under `quote do:` belongs to its generator, so it opens none.
- A stage comment is a `#` comment on its own line, first in the paragraph. Any comment counts, a
  TODO among them, since text cannot tell whether it names the purpose. A trailing comment on the
  first line counts as none, and so does a fence marker. A doc after `#` and two spaces counts as
  none either, since it names its declaration, as a `##` doc does (Marks of docs). Code after that
  mark counts as a stage comment, as any other `#` comment does.
- The first stage opens after the doc of the routine, so a comment right below the doc opens it.
- A line of code is a line whose view of code holds code, so a comment line counts as none.
- The floor of three lines is the Architect's. The routines of the PGA library that comment a stage
  hold 50 paragraphs of three lines of code or more. Of them, 43 open with a comment. Of the 16
  paragraphs of one line, 6 do. Both figures are the count on #443 of 2026-11-18, unmeasured here.
- Rejected: the broad form, every paragraph that a blank line opens: 45 lines of the library, #443.
- Rejected: `# TODO: Describe stage.`, which asks for no purpose (VI.4).
- Verified by `suites/test_stages.nim`. Its cases quote the macro `defineOperator` of
  `pga/operators.nim` and the routine `filterBases` of `pga/cayleys.nim` at `3d9696e`, and each
  case names its cut.
- Verified by hand with knoller at `048c3c36` on the PGA library at `3d9696e`, 2026-11-20. A driver
  imports `knoller` and runs `checkStages` and `fixStages` alone on each file that
  `git ls-files '*.nim' '*.nims' '*.nimble'` lists. It gives 7 reports, and the fix writes 7 lines.
  They are lines 365, 465 and 504 of `pga/cayleys.nim`, and lines 41, 45, 94 and 98 of
  `pga/operators.nim`.
- Verified by hand with that driver over the repository at `3a6cf5e9`, 2026-11-20. It gives 207
  reports, which no check of `koch check` reads yet.
- Cost: a routine reads from a line that opens with its keyword and its name. So the body of a
  lambda reads as lines of the routine that holds it, and a test reads as `test "…":` alone.
- Cost: a line inside a string that spans lines is no line of code, so a long literal counts its
  first line alone.

## Spaces

**Each space inside an expression takes the count of the list of X.9.** A binary operator and
`=` take one space on each side, and one that ends its line takes one before it. A range takes
none, as below. A comma and a colon take none before them and one after. The inside of a bracket
takes none. A prefix operator is glued to its operand.

- The lexer reads only whether a space stands on each side of an operator, never how many. A
  space before and none after reads as prefix, so `a -b` is the call `a(-b)`.
- So the fixer rewrites the spaces of an operator only where they stand on both sides or on
  neither. Asymmetric spacing stays, and its check is silent, because its fix is a choice of
  meaning. So `a ⊖b` stays a command call.
- A prefix operator stands after anything but an operand, which is where the parser reads a
  prefix node.
- The fix never splits or merges a token, by the ruling of the Architect. So a prefix operator
  keeps exactly one space where it and its operand lex as other tokens when glued. `|∙ ⊖m` glued
  is the one operator `|∙⊖`, `- -x` is `--x`, and `- 1` is the literal `-1`. The check accepts
  that one space, which the tokeniser demands (X.9).
- Verified by `suites/test_spacing.nim`: each token of each fixture reads the same before and
  after the fix. In `suites/test_chain.nim`, the operator tokens of the stacked form read the same
  after the whole chain.
- Verified by hand on the PGA library of `replications` at `d9be8ae`, 2026-10-04. The lines of
  `tests/suites.nim` with `|∙ ⊖` keep their space. With commit `27763495`,
  `nim check` passes on 64 of 64 targets, on the library as given and as knoller writes it. The
  eight test programs, `rga2d` to `rga5d` and `cga3d` to `cga6d`, print the same output on both.
  `testament all` passes 8 of 8 on both.
- A gap stays where closing it would merge two tokens: `(` before `.`, `[` before `:`, `.` before
  `)`, and a colon after an operator. So does the gap of an empty pragma, `{. .}`.
- An operator after a pragma stands binary, as in `(string {.noSideEffect.} -> string)`. So does
  one after a keyword that names a type class by itself (`KEYWORDS_CLASS`), as in `ptr | pointer`.
  Glued to its right, either one reads as a prefix operator, and the compiler refuses the file.
- `=` glued to an operator character lexes as another operator, such as `=-`, which the rule
  reads as that operator.
- A semicolon takes no space before it and one after, as a comma does.
- Never read: `::`, `.` and the operators that start with it, the paths of `import` and
  `export`, and the export marker.
- An export marker is a `*` glued after a name that a declaration places. That name opens its
  line, follows a declaration keyword, or follows a comma after a marked name. A name inside an
  expression declares nothing, so `PI*(a + b)` multiplies.
- A glued `*` before `:` or `,` is a marker wherever its name stands. A binary `*` takes an
  operand after it, and neither token opens one. So `case is_read*: bool` and the field of a
  branch, `of true: fixer*: Fixer`, keep their form. Verified by `suites/test_spacing.nim`, and by
  `koch fix --dry-run` on `src/knoller/reports.nim` on 2026-11-03, which reports no spacing on
  its lines 93 to 96.
- Cost: a name that opens a line of a wrapped expression reads as declared, so `a*(b)` at the
  start of such a line stays.
- Cost: the spaces that align the columns of a table go, unless a fence holds them.

**A range operator takes no space (X.9).** It covers `..`, `..<` and `..^`, as in `2..6` and
`0..<n`. It keeps one space on each side where a piece beside it binds tighter. Glued, `i + 1..<n`
would read as if the range starts at 1. It also keeps one where the glued tokens would lex as other
tokens. Verified by `suites/test_spacing.nim`, with each example of the ruling.

- A range that ends its line takes one space before it, as a binary operator there does.
- A piece runs from the range, at its depth and on its line, through operands, prefix operators
  and binary operators that bind tighter. A looser operator (`in`, `==`, `and`), a delimiter, the
  bracket around it or a command head ends it (`isRangeApart`).
- Precedence is that of the lexer (`getPrecedence` of `compiler/lexer.nim`, mirrored in
  `precedence.nim`). `..` binds at 6, `&` at 7, `+` at 8, and `*` and most glyphs at 9.
- A bracket group is one operand, so the spaces inside it do not count, as in `f(i + 1)..n`.
- Spacing moves no parse tree, so the rewrite moves no reading. Verified by hand, 2026-10-04,
  with the parser of commit `27763495`. `i + 1 ..< n` and `i + 1..<n` read
  alike, and so do `x in 2 .. 6` and `x in 2..6`. Only a merge, as of `1 .. ^1` into `1..^1`,
  changes the tree.
- The merge guard reads a binary operator with both neighbours glued (`isMerging`). So `s[1 .. ^1]`
  and `0 .. -1` keep their spaces, and `i-1` reads as three tokens. It keeps a string apart from an
  operator that ends on a glyph, since Nim lexes `∧"t"` as a raw string and refuses it. It keeps a
  glyph apart from a literal with a suffix too, since Nim lexes `i8∧a` of `1'i8∧a` as the suffix.
- Glued `1..^1` lexes as the one operator `..^`, so the compound `s[1 ..^ 1]` becomes `s[1..^1]`,
  and the fixer never splits it. A compound operator stays whole, because it can carry an
  optimisation that its parts lack. The fixer keeps the operator that the source lexes as, so the
  choice between `s[1 .. ^1]` and `s[1..^1]` stays with the hand.
- Cost: a piece is read on the line of its range, so an operator of a piece on the line before
  goes unread.
- A range in prefix place, such as `a[.. 2]`, stays unread. Verified by hand, 2026-10-04, with
  `checkSpacing` and `fixSpacing` on that line.

**The power operator `^` is always tight (X.9).** With spaces it reads like an operator on bits,
as the Architect ruled. So `-1 ^ k` becomes `-1^k`, and `a + b ^ 2` becomes `a + b^2`. Only a
prefix operator binds tighter, so no piece beside it keeps it apart, and math beside it makes no
exception. Verified by `suites/test_spacing.nim`, with each example of the ruling.

- The rule reads the binary token `^` alone. The assignment `^=`, the prefix `^` of a backwards
  index, as in `s[^1]`, and the compound `..^` read as before.
- The exponent glued to `^` can lex as one token with it. There it takes parentheses instead of
  spaces: `a ^ -b` becomes `a^(-b)`, and `x ^ ~y` becomes `x^(~y)`. The exponent is
  the prefix operators and the one operand after `^`, with any call, index or field glued to it
  (`exponentLast`). An exponent that runs past its line stays as written, with no finding, and so
  does one whose bracket or next field does. A command call stays too, as `2 ^ -b c`, since
  `2^(-b) c` would call the power itself.
- Only the exponent takes parentheses. A left operand ends in a name, a literal, a quoted name or
  a closing bracket. None of them joins an operator run, so no left operand merges with `^`.
  The fixer still passes over such a case, should one ever lex so.
- The rule of needless parentheses reads a group after `^` as glued, so it keeps `a^(-b)`, and
  `a ^ (-b)` settles on `a^(-b)` in one round. A group of one plain operand goes where the parser
  proves it, so `-1 ^ (k)` becomes `-1^k` through the chain. A group that holds math stays, as in
  `-1^(int(b.grade) * int(b.gradeAnti))`. Verified by `suites/test_chain.nim`.
- A `^` that ends its line takes one space before it, as a range does.
- Spacing moves no parse tree, and the wrap adds one group around the exponent alone. Verified by
  hand, 2026-10-05, with the parser of commit `27763495`. `-1 ^ k`,
  `a + b ^ 2` and `(a + b) ^ 2` read as their glued forms do. `a ^ -b` reads as `a^(-b)` once
  the group around one operand is normalised.

**A symbol operator inside a bracket glued to its operand takes no space (X.9).** The bracket is
`[` with no gap after an operand, at any depth inside it, so `prev[i - 1]` becomes `prev[i-1]`. A
range there goes tight with its math, as in `digits[i+1..<n]`, since everything inside reads as
one unit. A word operator keeps its spaces, which the tokeniser demands, and `=` and `:` keep the
form of X.9. Glued tokens that would merge keep one space on each side, so `s[1 .. ^1]` stays.
Verified by `suites/test_spacing.nim`, with each example of the ruling.

- An index, a type bracket and a generic bracket read alike, since tokens cannot tell them apart.
  So `array[N+1, int]` and `range[0..3]` take the form too.
- An array literal that stands alone, such as `[a + b, c]` or `@[a + b]`, keeps its spaces.
- The generic list that a routine or a type declares after its name is a declaration. It selects
  nothing, so it keeps its spaces, export marker or not (`isListDeclared`). That covers
  `func scalar*[I: Basis | Grade]`, `func pick[I: Basis | Grade]` and `Foo[T: A | B] = object`.
  Its head is a routine keyword or `type` on the line of the name. An entry of a `type` section
  counts too, read from the nearest line above at a smaller indent. Verified by
  `suites/test_spacing.nim`.
- Cost: a generic list of an entry under a `when` inside a `type` section reads as a selector.
- An operator that ends its line inside such a bracket takes one space before it, as elsewhere.
- Spacing moves no parse tree here too. Verified by hand, 2026-10-04, with the parser of
  commit `27763495`: `prev[i - 1]`, `digits[i + 1 ..< n]` and `a[f(x, y + 1)]`
  read as their tight forms do.

## Comment tables

**A row of ASCII alone fills the columns of its table in a comment (`alignment.nim`, I.4).** A font
of fixed width draws each ASCII character in one column, so no font excuses such a row where it
stands uneven. The width of a symbol such as `⊖` depends on the font: one column in one, and two
in another. So each row with a symbol passes, and reading holds it. The Architect chose this on
#1915, and it narrows the ruling on #526.

- A table is a run of whole-line comments with one prefix, where one row at least separates. A cell
  of such a row holds `-` alone, with one `:` at most at either end. Each column takes the width of
  its cell in the first separator row.
- A row is read only where the comment is the whole line, since the fixer writes the whole line
  back. The view of the comments blanks each string. So a line that the view shows otherwise is no
  row, and a string before a comment stays.
- The fixer writes a table only where each of its rows is ASCII alone. It pads or trims the end of
  a cell, and keeps the spaces at its start. A column widens only where a text does not fit.
- Three shapes stay for hand, and the check still reports each uneven row of ASCII in them. They are
  a table with a symbol, a table whose row would pass 100 characters, and a row with another count
  of cells.
- A tab takes no fixed width, so a row that holds one counts as a row with a symbol.
- A fence keeps a table from the fixer and from both checks. The static pass reads the fence only
  where the check finds a row, since a fence costs a read of the tokens.
- Measured with `koch check-files` at `5f677697c`, 2026-12-31: 67 uneven rows, in 26 tables of 24
  files. The fixer cleared 22 of those tables in a copy of the tree, and changed 111 lines.
- Rejected: alignment by display width, from the East Asian Width blocks of Unicode. On the PGA
  library it padded each table row that holds a glyph, and each row read wrong in the font of the
  Architect.
- Cost: a cell that holds `|` splits, in backticks too. Its row then holds another count of cells,
  so the check reads the length of the row alone.
- Cost: a table inside `#[ ]#` stays unread, since its rows open on no marker.
- Cost: three more shapes go unread, or read otherwise than the eye does. A separator of another
  form opens no table, as `| --- |` with spaces. A row that lost a bar at its end closes its table.
  Two tables with no line between them read as one. The tree holds none of the three at `5f677697c`.
- Verified by `suites/test_alignment.nim`, with a law over 400 random tables, and one over 3,000
  random sources that mix rows with strings, code, fences and symbols. Verified by
  `suites/test_chain.nim` too: a table row that holds a glyph, padded as the hand's font shows it,
  passes the whole chain as written.

## Content fixes

**A condition that mixes `and` with `or` takes parentheses around each `and` (X.4).** The parser
already groups it so, because `and` binds tighter than `or`. So the parentheses move no reading.
The check reads an expression on tokens, at one bracket depth, between delimiters. A command call
holds the expression after its head.

- `cast[T](x)`, a raw string and a call of `addr`, `static` or `type` are one operand each
  (`elements`). So `cast[int](a) and b or c` becomes `(cast[int](a) and b) or c`. This rule,
  spacing and messages take their operands from there. A conversion and a call of `to<Target>`,
  `define…` or `emit…` read a receiver backwards from its `.` instead (`receiver`).
- A chain that goes on under its line belongs to its operand, so `)` never stands above a field.
- One reader names the argument of a command call (`isArgument`), for this rule, for spacing and
  for messages.
- `not` over a binary expression has a check and no fixer. Nim reads `not a == b` as
  `(not a) == b`, so the right parentheses depend on intent.
- A finding echoes its condition whole up to `LINE_MAX` runes, and cuts it there. Over the library
  and the compiler of Nim 2.4.4, 56 of 76 such conditions are no longer than that.
- Verified by `suites/test_precedence.nim`. The tree holds no finding of either rule.

**A group of parentheses goes only where the parser of the code's own compiler reads the same
tree without it (X.4).** The Architect ruled this on 2026-10-05, since a list of special cases
cannot hold the rule (#539). The scan names candidates of three kinds alone, which the Architect
chose. A group goes around a prefix term that stands as one side of a binary operator:
`(|∙ ⊖(𝐦 ∧ 𝐧)) + (|∘ (𝐦 ∧ ⊖𝐧))` becomes `|∙ ⊖(𝐦 ∧ 𝐧) + |∘(𝐦 ∧ ⊖𝐧)`. A group goes around one
plain operand after a prefix operator, as `■(𝐧)` becomes `■𝐧`. A group goes around one plain
operand as one side of a binary operator, as `2'u^(DIMENSIONS)` becomes `2'u^DIMENSIONS`.

- Verified by `suites/test_parentheses.nim`, `suites/test_proofs.nim` and `suites/test_chain.nim`.
- A plain operand is a name or a literal, with any call, index or field glued after it. A prefix
  term is one or more symbol prefix operators, then one operand. The elements read as
  `precedence.nim` reads them, on the line of the group and inside the bracket around it.
- The parser decides each candidate. A probe, which the compiler of the code runs under `nim
  check`, parses the source with `macros.parseStmt`. A candidate goes where the source without
  it parses to the same tree, with each group of one child collapsed on both sides.
- Then the probe removes every candidate that proved alone, together. Where that tree differs,
  each candidate joins in source order while the set still proves, so the answer is the same on
  each run. No pair of real groups was found that proves alone and not together: 39,032
  statements with two candidates or more gave none under 2.2.12. Verified by hand, 2026-10-05,
  with the scratch programs `gen.nim` and `run.nim`. `suites/test_proofs.nim` drives the fall
  back with a group named twice.
- A source that the parser cannot read keeps every group.
- So `@(x[i])` stays, since the sigil `@` binds `x` before its index. The case as found is
  `links = @(PAIRS[task.pair][0])`, line 79 of `tests/test_read.nim` of `dance_ontology`. The
  scan of `main` removed it, and `@PAIRS[task.pair][0]` reads as `(@PAIRS)[task.pair][0]`. So do
  `@(x.items)`, `@(f(a))` and `@@(x[0])`, and a bare `@(x)` goes.
- The parser also keeps a group that the scan of `main` read wrongly. In `a - (-b) -1`, the
  parser reads the group as the callee of the command `(-b) -1`. Without the group, `-` takes the
  command `b -1`. No guard of the scan looked past `-1`, so `main` removes the group. Found with
  the parser of 2.2.12, 2026-10-05, and held by `suites/test_proofs.nim`.
- The proof drops three guards of the scan, since the parser decides their cases. One is the
  merge guard of `spacing.nim`, as for `-(1)`, `\(/𝐮)` and `^(|𝐦)`. The others guard a glued
  suffix, as in `(■m).x`, and the head of a command, as in `check (|∙ x)`. Each of those groups
  still stays, as the parser of commit `27763495` answers.
- The guard on the head of a command was too wide. In `doAssert (⊛m) =~ x`, the glued `⊛` reads
  as a prefix operator, so commit `27763495` reads the same tree without the group. So the group
  goes. The case as found was line 35 of `proposals/03-partner-sign/laws.nim` of `pga_benchmark`.
- Two filters stay, and each one only saves runs of the probe. A group after the power operator
  `^` whose removal would glue the exponent into the operator is no candidate. Spacing glues `^`
  and wraps that exponent again (X.9), so `a^(-b)` and `a ^ (-b)` keep the group in one round.
  A group that spans lines or holds a comment is no candidate either.
- A group around a binary expression is never a candidate, whatever its precedence, as the
  Architect ruled. So `1'u shl (i-1)`, `(2'u^DIMENSIONS) - 1` and the parentheses of X.4 around
  `and` stay. A tuple, a call, a signature and the argument of the command form are never
  candidates either. Each holds a separator or glues to its callee.
- `checkParentheses` reports only the groups that the proof removes. A source with no answer
  reports none, so a check never names a group that the fix keeps.
- Cost: `not` and the other keyword prefix operators are not read. X.4 holds `not` apart, and
  `not(a)` glued would lex as one name.
- The chain runs the rule before spacing, so `|∘ (` glues as `|∘(` in the same round.

**The caller runs the compiler, so the chain stays pure.** The parentheses step writes what the
answers in `Proofs` prove. Where no answer holds for the source that it reads, it writes nothing
and asks (`Fix.asked`). The caller gives every source asked to one run of the compiler, holds the
answers by source, and fixes again each file that asked. An answer never changes once held, so a
file that asked nothing gives the same result again. The caller asks at most `ASKS_MAX` times.

- That bound is `ROUNDS_MAX` times `ATTEMPTS_MAX`, since the chain runs its rounds again at most so
  often (`## Wraps`). Each round reads one source in this step, and each ask answers one more of
  them at least. So a file whose asks are all answered asks nothing past the bound. Verified by
  `suites/test_chain.nim`: one step of the chain asks.
- `koch fix` does the same for each pin (`curator/overseer`).
- A fix of every file each round gives the same outcome (D2 of #548). Verified by
  `suites/test_command.nim`, where a reference loop fixes every file again. On several files,
  where some ask over two rounds, one asks through its fence and some ask nothing, both give the
  same outcome. This holds for a stub parser, for a parser that fails, and for a parser that fails
  from its second run.
- The prover is a proc value (`Prover`), so the suites stub it (`suites/stubs.nim`). The stub
  answers each case as commit `27763495` answered it, 2026-10-05. `suites/test_proofs.nim` and
  `suites/test_regressions.nim` run the compiler that builds them, 2.4.4 in the job of knoller,
  and hold their verdicts to the real parser.
- The compiler is the caller's. `koch fix` passes the pin of each project. The command line takes
  `--nim:path`, else the pin of the nearest nimble file, else `nim` on `PATH` (`## Compilers`).
- Where the compiler does not run, the rule removes nothing, and the run prints one note that
  says why. The exit code stays. Verified by `suites/test_command.nim`.
- Rejected: the parser of the compiler linked into knoller. It would read each project with the
  grammar of one compiler, while each project may pin another. 2.2.12 lexes as names the glyph
  operators that 2.4.0 lexes as operators.
- Cost: a wrong compiler can prove what the right one refuses. 2.4.0 and commit `27763495` read
  `■m.x` as `■(m.x)`, so the group of `(■m).x + y` stays. 2.2.12 reads `■m` as one name, so it
  proves that group. So `koch fix` and the command line each take the pin of the project.
  Verified by `suites/test_proofs.nim` for 2.4.0, and by hand for each compiler, 2026-10-29.
- Cost: each round of asking compiles the probe once, about 0.6 s to 0.8 s on this container.
  Measured 2026-10-05 with `knoller --check`, the code of #548 against `b67a1238` before it.
  `rga_visualiser` took 6.0 s against 5.5 s, and `pga_benchmark` 3.1 s against 2.0 s.
  `dance_ontology` took 5.3 s against 3.6 s, and `curator` 4.2 s against 3.1 s.

**The proof on the PGA library: the parser removes what the scan removed, and nothing more.**
Verified by hand, 2026-10-05, with the built binary and commit `27763495`. The two sides are the
code of #548, which asks the parser, and `b67a1238` before it, whose scan read the text alone.

- At `edb0c9d`, each side fixes 84 rewrites. The counts by rule are the same, and so is the output,
  byte for byte. The one group is `(DIMENSIONS)` of `pga/algebra.nim:255`, and both remove it. A
  second run fixes none.
- `nim check` reads each of 64 targets with the same result before and after, and `testament
  all` passes 8 of 8, megatest output OK.
- At `d9be8ae`, each side fixes 338 rewrites with the same output, and 49 of them are groups. A
  second run fixes none.

**A `to<Target>` call of a plain argument takes its subject first (STYLE.md §5).** A plain
argument is a name, with any call, index or field glued after it. A compound argument, a literal,
a generic call, several arguments and a call across lines stay prefix calls. A call followed by
a bracket stays too, because `y.toX(z)` and `y.toX[T]` read otherwise.

- The rewrite reads no symbol. A field named like the routine, such as `to_x`, would capture the
  method call. The tree holds no such field, and every changed file checks as before.
- Verified by `suites/test_targets.nim`.

**A call of a `define…` or `emit…` routine is a prefix call (STYLE.md §5).** The rule reads a
name that opens `define` or `emit`, then a capital, after a `.` glued to it. The fixer moves the
receiver into the call as its first argument, so `MESHES.emitObject(p)` becomes
`emitObject(MESHES, p)`. A bracket group gives its parentheses to the call. A `construct…` call
takes the subject test of STYLE.md §5, as every other call does.

- A receiver is a name with any call, index or field glued after it, or a bracket group
  (`receiver`). It is also `cast[T](x)`, a call of `addr`, `static` or `type`, a literal with its
  index, or a raw string such as `fmt"x"`. A prefix operator that opens with `@` binds tighter than
  `.`, so it belongs to the receiver: `@(a & b).len.float` becomes `float(@(a & b).len)`. The rule
  reads no receiver in a chain over lines.
- A word can stand glued before a group, as in `not(a > b).bool`. The call takes a space there, so
  the word stays apart from it (`leadWord`).
- The rule of type conversions reads a receiver the same way, and this rule reaches its readers.
- A receiver that the file imports as a module qualifies the name, so `tessellate.emitObject`
  stays.
- No fixer reaches four shapes, since each holds a layout that hand chose. The check reports
  each, and hand writes it:
  - a receiver on the line above the dot;
  - a generic call, or an index after the name;
  - a command call, as `isArgumentCommand` reads it. Each keyword but those of `KEYWORDS_JOINING`
    opens an argument, so a keyword missing there leaves a finding, and never a wrong fix;
  - arguments that open on the line after `(`.
- The rewrite reads no symbol. A field spelled like a routine would read as a call, but a field
  is in snake case (V.1).
- The fixer runs before the command form, so that rule never reads a dotted call of either verb.
- The static pass of `curator/overseer` runs the check beside the entry block, and does not wait in
  `checkFormatting`. The Architect ruled the call form with the verbs of generation, so the call
  and the kind of its routine reach the projects together.
- Verified by `suites/test_generations.nim`. Verified by hand, 2026-10-12: knoller rewrote each
  dotted call in copies of `src/desktop/main.nim` and `tests/suites/test_mesh.nim` of
  rga_visualiser, and changed nothing else of those lines.

**A dotted call statement takes the command form where its one argument is a call or a
parenthesised expression (STYLE.md §5).** So `x.f(Y(…))` becomes `x.f Y(…)`, and `x.f((a, b))`
becomes `x.f (a, b)`, and the double bracket goes. The rule reads method call syntax alone, with
the receiver chain glued from the start of the statement, as `result[a][b].add(`. The one argument
stands glued inside both brackets, with no comma after it. A call that spans lines keeps its inner
layout, and its `))` becomes `)`.

- Only a whole statement is read. It opens its line after a statement that ended, a block `:` or
  the `=` of a routine head, and its `)` ends its line. Inside an expression the command form can
  read otherwise: `x.f(g(a)) + 1` would become `x.f(g(a) + 1)`. So a binding, an assignment, a
  `discard` and a continuation stay.
- A plain call `f(g(x))` stays, and so do a call of two arguments and a comma after the argument.
  An argument of another shape stays too, such as `g(a) + 1`, `g(a).h` or `@[a]`.
- The parse tree changes in one node kind alone: the parser reads `nkCommand` where it read
  `nkCall`, with the same callee and argument. Verified by hand, 2026-10-04, with the parser of
  commit `27763495`, on each shape of `suites/test_commands.nim`.
- The rewrite never widens a line: `(` becomes a space, and its `)` goes. The chain runs it before
  the call layout, so the layout reads the command form. Verified by `suites/test_commands.nim` and
  `suites/test_chain.nim`.

## Messages

**A message echoes each value after `got` in backticks (IV.4).** The check reads the
concatenation from the literal that holds `; got ` to its end. Each interpolation and each
operand there must stand inside a backtick span, counted from `got`. A tail that ends on a word,
such as `got none.`, echoes no value and is no finding.

- The fixer puts a backtick on each side of a bare value, inside the literals around it.
- A value that ends the message has no literal after it, so the message takes a fixed shape. A
  backtick goes at the end of the literal before the value, and `& "`."` goes after it. So the
  message ends on its value, in the form that IV.4 gives as its example.
- A value whose operator binds as loosely as `&`, or more loosely, keeps its finding, since the
  appended literal would join that operator. So `"got " & a == b` stays. A command call stays too,
  as `"got " & up x`, since the rest of the concatenation is its argument. So each value after it
  stays with it. An `&` glued to the text after it alone opens such an argument too, as
  `up &"{x}"`.
- A command call before `got` is read as the call that takes the message, as `echo` is. So
  `"Bad " & up x & "; got " & y` takes the shape inside the argument of `up`.
- The rule reads every value of the tail, so a context after the value takes backticks too, as
  `for {manner}` does.
- An operand glued to a backtick that closes a span is text of the message, never a value. A
  value there would run into the value before it, with no word between. So such an operand is a
  helper that adds text, as a test joins `HELP` in ``"; got `x`" & HELP``. An operand after a
  word stays a value, as `key` in ``"; got `x` for " & key`` does.
- Verified by hand with knoller at `2f0b134d4` over each Nim file outside `bangu` at `ecc61947d`,
  2026-12-11. The rule gives 153 findings at `ecc61947d` and 33 with the fix, and none is new.
  Of the 120 that drop, 109 are in knoller. Each of the 11 others joins a helper that holds
  text, as `named` of `hooks.nim` of `curator/overseer` does.
- An `&` that joins two operands stands on the line where the first one ends. Nim continues a
  line that a binary operator ends, so a line that `&` opens is the next statement, such as an
  `&"…"` result.
- An operand ends at its line, so a bracket that opens the next line opens the next statement.
  A comment after such an `&` is no operand, and the operand follows it on the next line.
- A test that builds the old text in the same form changes with it. A test that asserts the
  text in another form takes an edit by hand.
- Verified by `suites/test_messages.nim`.
- Cost: a helper after a word stays a finding, since the rule reads no value of an operand. Each
  finding left in knoller is such a helper, as `condition` after `; help: ` in
  `suites/test_waits.nim` is. Trap: the fix puts backticks round such a helper too, which changes
  the text that its test expects. So each such finding takes a fix by hand.

**Each value of a message stands in backticks, wherever it stands, and a value that opens its
claim stays for hand (IV.4).** The Architect ruled so on rule 6 of #443, with no demand for the
form `; got`. A message is an argument of a call that takes one (`CALLS_MESSAGE`). It is the
second argument of `assert`, `doAssert` and `newException`. It is the first of `error`, `quit`,
`raiseAssert` and `warning`. It is also the value of the pragmas `error`, `warning` and `fatal`.

- The value of a pragma is a message only where the innermost bracket around it is `{.`. So a
  field, an argument or a binding of that name holds no message.
- A message that holds no literal, as one that a binding holds, is none.
- The check reads the concatenation of a message from its first operand, as the rule of message
  value reads its tail. Each interpolation and each operand must stand inside a backtick span,
  counted from the start of the message. An operand glued to a backtick that closes a span is
  text there too.
- Verified by hand with the run of the rule of message value above. This rule gives 123 findings
  at `ecc61947d` and 119 with the fix. The 4 that drop are fixes in `pga_benchmark` that wrote a
  second backtick beside the one there. In each, a spliced operand opens the span that the
  scanner reads as closed.
- A value that the rule of message value reads, after `; got ` in its literal, takes no second
  report.
- The fixer writes the backticks as the rule of message value does. An operand that ends a message
  takes `& "`"` after it, and no period, since such a message takes a form of its own.
- A constant of the module whose text holds a space or a backtick is prose, as `HELP` is
  (`namesProse`). Build fixes it, so it is part of the message and never an empty value. Both rules
  pass it. A constant of one word, as a file name, is a value.
- Cost: a constant of prose that another module declares is unread, so it takes backticks.
- A value that opens its claim, with words after it, stays for hand, since a fix cannot reword
  the claim. Its report names the words after it.
- A message under `quote do:` reads too, since the macro writes it into code. A name that the
  macro splices there is an operand.
- Verified by `suites/test_echoes.nim`. It quotes each message of the library at `3d9696e` that the
  rule reports, and the message of `tools/cll.nim` of `ricysoho` that a binding `error` tripped.
- Verified by hand with knoller at `c3c34ca8` on the PGA library at `3d9696e`, 2026-11-20. A driver
  imports `knoller` and runs `checkEchoes` and `fixEchoes` alone on each file that
  `git ls-files '*.nim' '*.nims' '*.nimble'` lists. It gives 4 reports, and the fix changes the 3
  lines that the ruling counts. The value that opens its claim keeps its report, and a second run
  writes nothing.
- Cost: a message that a binding holds, or that a routine of the project builds, stays unread.

**An interpolated string takes each value in braces, never by `&` (STYLE.md §3).** The Architect
ruled so on rule 21 of #443, after ruling D3 on `&"y is {y}, from " & $x`. A concatenation that
holds an interpolated literal, `&"…"` or `fmt"…"`, and joins an operand or a literal to it by `&`
takes one report. The fix joins it into one interpolated literal.

- The check reads each expression of each depth by precedence, as the check of conditions does
  (`segments`, `tailCommand`). An operator that binds more loosely than `&` splits the
  expression, so each operand of `&` stays whole, and `dir / name` joins as one value.
- A concatenation with no interpolated literal passes, as `"E" & $b` at `pga/algebra.nim:268`
  does. By the page's figure for ruling D1, interpolation costs 5 to 15 ns more for each message
  than `&`. So the fix never turns a plain join into one.
- The fix keeps the prefix of the first interpolated literal, `&` or `fmt`. `$x` becomes `{x}`,
  since `formatValue` of `std/strformat` turns a value to text by `$`, read in 2.4.0. A group under
  `$` gives its content, and a tuple keeps its parentheses, since braces take one value. A plain
  literal joins as text, with each brace doubled. A backtick round a value stays (IV.4).
- A wrap of literals whose joined line would not fit `LINE_MAX` passes, since X.1 lets a long
  string break so. The fit counts visible characters alone (`width`), since the width check lets
  a line of one long token stand. A wrap whose joined line fits is joined.
- A value stays for hand, with its report, where it holds a quote, a brace, a backslash or a
  backtick. So does one that holds a line break, or a colon that `strformat` reads as the start of
  its format (`isColonBare`). `strformat` counts `(` and `)` alone, and none between two `'`. So
  the colon of `[0: 1]` starts a format, and one after `1'u8` can. So do a raw or long literal and
  a comment between two operands, and a concatenation whose joined line would not fit.
- A value joins only under `$`, or where a literal stands to its left. Elsewhere `&` can join a
  sequence, as `flags & &"--port:{port}"` does, and no text tells the two apart.
- `$` takes a type too, and braces take none. So `$int` and `$typeof(x)` stay for hand.
- Cost: `$` of a type that a project declares joins into braces, and the build then fails.
- Cost: a literal to the left is weak proof. A sequence can take a string at its front, and a
  module can declare its own `&`, and the join then reads otherwise. So does a `$` that a routine
  declares inside itself, since `formatValue` reads `$` at module level alone.
- A literal stays for hand too where the kept literal would read its escapes otherwise, since
  `fmt"…"` is raw and `&"…"` is not. So does an escape by number, which can spell a brace.
- The chain runs the fixer only where the project declares no `formatValue`, which
  interpolation calls in place of `$` (`isDeclaringFormatValue`). The audit reads each `.nim`
  file of the tree. The command line reads each file of the run in a Nim dialect. Each groups
  them by nimble file. The check still reports there, and the report stays for hand.
- Verified by `suites/test_interpolations.nim`, `suites/test_command.nim`, and
  `curator/overseer/tests/suites/test_fixes.nim`. Verified by hand, 2026-11-20: a copy of the code
  that drops the guard in the command line or in the audit fails its suite. So does one that drops
  a guard of a value or a literal for hand. Each copy was built alone, in its own cache.
- Verified by hand with knoller at `008ecfa1` on the PGA library at `3d9696e`, 2026-11-20. A driver
  imports `knoller` and runs `checkInterpolations` and `fixInterpolations` alone on each file
  that `git ls-files '*.nim' '*.nims' '*.nimble'` lists. It gives no report, since each wrap of
  the library would join past `LINE_MAX`, at 122 and 123 runes.
- Verified by hand with that driver over the repository at `008ecfa1`, 2026-11-20. It gives 53
  reports, and the fix joins 24, each settled, since a second run writes nothing.
- The ruling of 2026-11-19 counts 44 reports and 21 fixes. Three wraps join here at exactly 100
  runes, which X.1 allows. They are lines 2796 and 2804 of `src/desktop/main.nim` of
  `pga_visualiser`, and line 408 of `design/checks.nim` of `dance_ontology`. The cause of the
  other 6 reports, each in `dance_ontology`, is unmeasured.
- Cost: a `formatValue` that a dependency declares, or a file outside the run of the command
  line, is unread.
- Cost: a wrap that holds a value and does not fit stays whole for hand, though a join inside one
  of its lines would fit.

## Wraps

**A repair that widens its line past `LINE_MAX` stays, and the chain wraps the line.** The
Architect asked for this on 2026-10-04, with three properties of `koch fix`. It is deterministic,
a second run writes nothing, and no option sets a style. The tab, comment, message, condition,
spacing and continuation fixers are wideners. Each one repairs freely off the held lines, and
keeps the width guard on them.

- The idiom fixers stay guarded, since an import bracket has no wrap. The renames and conversions
  of `curator/overseer` stay guarded too.
- Each widener keeps a form of two arguments that holds every line, so its unit contract stays.

**The wraps follow one fixed order, as the Architect ruled on 2026-10-04.** A line that a repair
leaves wide takes the first of these that fits:

1. the layout of its signature, or a split of the outermost call that crosses `LINE_MAX`;
2. the line breaks that the hand gave, kept, where each line moves as the indent of the first moves;
3. a break after an operator;
4. a doc moved to its own line, one level in;
5. the shape of a message that ends on its value (`## Content fixes`);
6. a plain `#` comment moved to its own line above, at the indent of its line.

Where none fits, the line is held, and its finding stays for the hand.

**The chain runs its rounds again, at most four times, and each time it holds the lines that the
time before left wide.** The first time holds no line. A line that is still wide once the rounds
settle, and that is narrow in the source as given, is held the next time. That time starts from
the source as given again. The fourth time holds every line, which is how the chain ran before the
wideners.

- A held line never widens again. Each widener keeps its guard there, and no other fixer or wrap
  writes a wide line. So the held lines grow each time, and an inserted line that is left wide
  holds every line at once.
- The held lines are a sorted `seq`, and each fixer is a function under `strictFuncs`. So the
  output depends on the source alone.
- A file that still changes after its last round stays as written, so the chain never writes a
  file half settled. Its fix says why in `Fix.unsettled`, a message that names no rule.
  `curator/overseer` keeps its semantic edits for such a file, since a rename planned whole reaches
  other files too.
- A list of rules holds the rules of style that source can break. A fixer that does not settle is
  a fault of the tool, so no rule names it (D1 a of #572). No article cites it either.
- Rejected by the Architect: `unsettled` as a member of `Rule`. It would take a row in the README
  and an article in `CITATIONS`, as if the source broke a rule of style.
- Rejected: a fixer that wraps its own line. `form.nim` and `wrapping.nim` would then import each
  other, and a later fixer could undo the wrap.
- Rejected: one pass of wraps at the end. It can leave a wide line, and nothing then holds the
  repair back.
- Cost: a line broken at an operator stays broken where it later fits, as a break of the hand does.
- Verified by `suites/test_chain.nim`. Each case of the tree wraps to its exact output, and a
  second run writes nothing. A line that no wrap fits keeps its finding, held the second time. A
  file that never settles stays as written, and its fix holds the message.

**The whole-tree proof of the wraps: no fix changes what code means.** Verified by hand,
2026-10-04, with the scratch programs `prove.nim` and `trees.nim`. They ran `formatted` over every
Nim file of the tree, in memory. One side is the code of #512, which keeps each repair that widens
a line. The other is `3d9dbc39` before it, which refused such a repair.

- Every file settles with the chain run at most twice, and no file falls back to every line held.
- The run leaves no wide line. Two findings of spacing stay on one line of `test_mesh.nim` of
  `rga_visualiser`, where an `if` expression puts `:` before code. Sixty-two lines stay where the
  hand put them. Each run of them holds a line that its new indent takes past 100 runes, and
  thirteen lines do so. Four of those thirteen lines are chains of `assets.nim` of `audit`.
- The four messages that ended on their value take the shape. The usage error of `command.nim`
  writes its usage apart, so its message ends on its value.
- Rewrites of #512, with those of `3d9dbc39` in brackets:
  - call splits 620 (610), spaces 2,402 (2,367), comment gaps 745 (743);
  - doc positions 55 (54), messages 6 (3), signatures 117 (116);
  - operator breaks 9, continuations 1,718 and comments moved above 1, all new.
- The parser of the compiler, 2.2.12, reads each changed file to the tree it read before, once
  the rewrites of `## Layout fixes` and `## Content fixes` are normalised. Against `3d9dbc39`, each
  file reads to the same tree once backticks and the shape of a message are
  normalised.
- `nim check` reads each changed file with the same result before and after, on its own pin, with
  the checkouts of each lock. A file that fails both times lacks a native library or a vendored
  source.
- A second run writes nothing, and the files in reversed order give the same output.

**The operator break adds no parentheses, by the ruling of the Architect on 2026-10-04.** Nim
refuses a line that opens with a binary operator. After an operator, the parser reads the next
line on (`optPar` in `compiler/parser.nim`). So a line breaks after the operator, and the parse
tree stays.

- The operator of lowest precedence breaks first, as the lexer reads precedence (`getPrecedence`
  in `compiler/lexer.nim`). A glyph that the lexer files with `+`, such as `⊕`, binds at 8, and
  every other glyph binds at 9. Each line takes the latest such operator that fits.
- `in`, `notin`, `is`, `isnot`, `of` and `as` never take a break, and neither does an operator
  glued on one side.
- A line that holds a comment, a `;`, a block keyword after its head, or a `:` before code stays.
  The `:` that types a binding passes, as in `let x: float = a + b`.
- A call split that fits no line falls back on the operator break.
- A compound operator stays whole, so `..^` breaks after itself.
- Verified by `suites/test_wrapping.nim`.

**Each line of an expression past its statement line takes four spaces more than that line (STYLE.md
§5).** Every such line takes that one indent, by the ruling of the Architect on 2026-10-04. The
statement line is the line where the expression opens. A call and a signature keep their layout of
one level, and an argument on its own line is the line where its expression opens. The fixer sets
that indent on the lines that the hand wrote too.

- An expression whose first piece opens its own line takes no step, and every line of it takes the
  indent of that line. The first piece opens its line where an opening bracket or a comma ends the
  line above. No `=`, `:`, separator, keyword or command head stands before the operator that ends
  that line (`isOwnLine`). The bracket or the comma already sets the expression apart from a body.
  So the hand keeps each piece at the indent of the first, as every broken expression of the PGA
  library does.
- Rejected: four spaces past the line where the first piece opens. It moved each later piece of
  a bracket or an argument away from the indent of the first.
- A bare value that opens its statement line, such as the value that ends a routine, keeps the
  four spaces. No bracket or comma sets it apart from the body around it. Only an opening bracket
  or the comma of a list before the first piece makes a chain flat. Verified by
  `suites/test_wrapping.nim`: such a value written flat takes the four spaces.
- The operator break reads the same predicate, so a line that knoller breaks takes the indent
  that the check asks. An argument that a call split leaves wide breaks flat.
- A chain that opens on the line after the `=` of a binding or an assignment counts from the line
  of that `=`. So it takes the four spaces too, its first line included, as the Architect chose on
  2026-10-04. Its lines take one indent, and never step in again.
- Any other value on its own line after `=` keeps one level under its statement, by the ruling of
  the Architect on 2026-10-04. That covers an `if` or `case` expression, a split call, a list that
  the hand shaped, and a value of one line. The fixer leaves such a value as written.
- The `=` of a routine, a lambda, a `type` entry or a named argument opens no such chain.
- A run of lines stays as written where a token spans lines, or where a comment line stands
  between two of them. It also stays where a bracket opened before it closes in its middle, or
  where its last line leaves a bracket open.
- Cost: a line that the hand packed to 100 runes crosses `LINE_MAX` at its new indent. No wrap
  reflows a string across lines, so such a line is held. Its whole run then keeps the indent of the
  hand, so the lines of one expression never part. Each line of it keeps its finding for the hand.
- Verified by `suites/test_wrapping.nim` and `suites/test_chain.nim`.

**The four spaces keep the head of a block apart from its body (STYLE.md §5).** Two spaces would
put a continuation line of a head on the indent of the body below it. So where the line right
above a body stands at the indent of the body, every continuation line of that head moves
(`liftsHead`). A chain that opens mid-line inside a call takes the layout of one level of that
call. Such a head would otherwise keep its last line on the body.

- A head opens its line with a keyword of a block and ends on `:` at its own depth. The keywords
  are `if`, `elif`, `while`, `for`, `when`, `case`, `of`, `try`, `block` and `except`. A routine
  signature ends on `=`. Each line before the last ends inside a bracket, or on a binary operator
  or a comma. The body is the next code line, deeper than the head. `except` is there since its
  list of types can span lines as a condition does.
- Every continuation line moves by one step, so the shallowest takes four spaces past the first
  line of the head. A head whose continuation lines stand at one indent, as every case of the
  ruling does, takes that indent on each line. A deeper line, as of a nested tuple, keeps its
  place against the others, so the shape that the hand gave stays.
- The lift reads the text that the continuation rule leaves, in the same fixer. So each line takes
  one rewrite, and a source settles in one round.
- A mid-line chain already at four spaces stays. So does a split call or a signature that closes
  on its own `):` or `) =` at the indent of the head. A statement with no body under it, as
  `doAssert a,` with its message, stays too. So does a head that holds a comment line or a token
  spanning lines.
- The lift is part of the continuation widener, so it widens a line off held lines and keeps the
  width guard on a held one. Verified by `suites/test_wrapping.nim` and `suites/test_chain.nim`.

**A plain `#` trailing comment that does not fit moves to its own line above, by the ruling of the
Architect on 2026-10-04.** It takes the indent of its line. The lexer drops a `#` comment, so the
parse tree stays. A doc `##` and a block comment stay, and so does a comment that would not fit
above. A doc after `#` and two spaces moves from a bare section keyword alone (Marks of docs).
Verified by `suites/test_form.nim` and `suites/test_chain.nim`.

## Articles

**Articles are the whole rule, as data.** `ARTICLES = ["a", "an", "the"]`. Tokens are
whitespace-split, punctuation-stripped and lowercased, after the backtick spans are removed.

- Cost: the label `A`, as in "Appendix A", is flagged. So a label goes in backticks, as
  `articles.nim` writes its own example.
- Verified by `suites/test_articles.nim`: 300 seeded random telegraphic comments pass, and each one
  with an inserted article fails. The citation `2.2a`, a URL and an underscored name pass. The
  corpus is seeded with `randomize(0)`, so the 300 are the same 300 on every run. It is the only
  sampled corpus in this project, and that seed is why its verdict does not vary (CONTRIBUTOR.md,
  "Tests are paramount").

**The check of articles reads the comments of Nim from tokens, as the fixer reads them.**
`linesComment` gives the text of each line that a comment holds, with its markers left out, and
`checkArticles` reports each line that holds an article. A caller that reads comments of another
syntax passes its own lines to the same check. So `curator/overseer` reports each kind in the same
words.

- Verified by hand, 2026-10-06, with a scratch program, on each Nim file that `git ls-files
  '*.nim'` lists. `linesComment` gives the same line and text as the Nim scanner of
  `curator/overseer`.
- Verified by `suites/test_articles.nim`, with the Nim cases of the scanner of `curator/overseer`.

**Commented code holds no article, as comment form reads it (VI.10).** The check and the fixer
skip each line that comment form reads as code (`linesCode` of `outlines.nim`). There `a` names a
value, as in the commented `func` of `pga/cayleys.nim:48`, and no article. The Architect ruled so on
[D3 a of #980](https://github.com/mraxilus/delegations/pull/980#issuecomment-7062317070).
Code commented by hand, with no space after the marker, and by a tool, with one, both read as
code (`## Claims`).

- Verified by `suites/test_articles.nim`: line 48 of `pga/cayleys.nim` of the PGA library reports
  nothing, in either form. A line of code under prose reports nothing, and the fixer leaves it.
- Verified by run on the PGA library at `3d9696e`, 2026-11-21. `knoller --check .`, built at
  `d0d4e976`, leaves one article for hand, `the` at `pga/multivectors.nim:37`. It reports nothing
  at `pga/cayleys.nim:48`.

**The caller says of each file whether its comments drop their articles.** `formatted`,
`checkSource` and `checkFenceHeld` take `should_drop_articles`, which is true by default. Where it
is false, the chain runs no fixer and no check of articles on that file. It runs no check of the
verb of a doc there either (`## Verbs of docs`). There the rule of comment form reads its names
alone (`## Claims`). Every other rule runs.

- A comment in another language can hold a word that reads as an article. In lojban, `a` joins
  two names, as "or" does in English. The fixer would delete it and change what the comment says.
- The mode is the policy of the caller, as the words that a name may take are (`## Names`). So
  knoller holds no list of files, and reads nothing of a repository to decide.
- Rejected: a set of directories that knoller matches against each path. The caller already holds
  the path of each file that it passes, so one flag for each file is the smaller input.
- Cost: the command line sets no mode, so it drops the articles of every comment that it reads.
  A file whose comments keep another language needs a caller that sets the mode.
- Verified by `suites/test_chain.nim`: in each dialect, the mode off keeps the word in the fixer,
  the check and the note of a fence. The fix of spacing still runs, and the default drops the word.
- Verified by `suites/test_command.nim`: the check of the command line reports the word and exits
  1, and its fix writes the word away.

## Outlines

**A nuance stands two spaces past where the text of its parent starts (VI.2). A line that
continues a sentence stands four spaces past where the text of the first line of that sentence
starts.** VI.2 gives both steps, from the ruling D1 a on #1235, so that the eye tells a
continuation from a nuance by the indent alone. A tag such as `TODO:`, `Cost:` or `Rejected:` is
text of its line, as the Architect ruled on #1020. So a nuance below `# TODO: Implement …` stands
two spaces past where `TODO:` starts, and a continuation four.

- The `-` of a bullet is text of its line too. So a continuation of a bullet stands four spaces past
  the `-`, and two past the text after it.
- A sentence takes at most two lines, so that a continuation stays rare, as the Architect ruled on
  #1490. The rule `sentence-lines` reads it (`## Sentences`). Where a move would widen a line past
  `LINE_MAX`, the fixer leaves the comment for the hand, and the hand splits the line.
- Rejected: a nuance past each leading tag, as the ruling on tags of rule 3 of #443 read it. A
  nuance then hung off the width of its tag, and the Architect wants one step under any line.

- A comment is a doc as the lexer joins it: a `##` line and each next line that opens with `##`.
  That next line can stand at any column (`scanComment` of `compiler/lexer.nim` of 2.4.0). A
  comment is also a run of own-line `#` lines at one column, or a trailing `#` comment alone. A
  block comment, a fence marker and a shebang (`#!`) are none.
- The step of a line is the count of spaces between its marker and its text. The parent of a line
  is the nearest line above it in its comment at a smaller step that opens its sentence. A
  continuation is no claim (VI.2), so it is the parent of no line.
- A table row (`|`), a diagram and code between fences of three backticks hold no step. So does a
  blank line. A rule of reStructuredText holds none either, under a title or round a table
  (`isRule`). Nor does a directive, or the block under it or under `::`.
- Commented code holds no step, as comment form reads it (`linesCode`, `## Claims`). So a `# TODO:`
  line above code keeps its outline, and the code below it holds none (#1475). A `#` comment whose
  first line stands at two spaces is code only where its text reads as code (`isCode`). Else it is a
  doc that Nim does not read, whose outline and summary read as those of a doc (Marks of docs).
- The reading of commented code stands in `outlines.nim` (`reading`). `claims.nim`, `articles.nim`
  and `sentences.nim` reach it there, so each rule reads one decision. It cannot stand in
  `claims.nim`, since `claims.nim` imports `outlines.nim`.
- Rejected: commented code by the step of the first line of a comment alone. Code below a prose
  line then reads as prose, and the fix moves it four spaces deeper, as a continuation.
- Verified by `suites/test_outlines.nim`, with the commented test of #1475, and a prose line that
  moves between lines of code. Verified too by knoller at `fa7191ac0` over `contributor` and
  `curator` on 2026-12-18. The rules of comments report the same findings there as at `7f6014656`.
- A diagram holds one item, a name or a bracket group, each side of each arrow `->` outside
  backticks. A bracket group alone above an arrow is a line of it too. So an arrow that prose
  quotes in backticks, or writes between measures, marks no diagram (`isDiagram`). Verified by
  `suites/test_outlines.nim`, with the diagram of `pga.nim` at `3d9696e`.

**One routine reads the end of a sentence, and both the outline and the claim check call it.**
`isSentenceEnd` of `outlines.nim` reads a sentence as closed where its text ends in `.`, `?` or
`!`. It reads that mark past closing brackets, quotes and trailing spaces. A period of `e.g.` or
`i.e.` closes none. `claims.nim` reaches it, with `body`, `isAbbreviated`, `isBullet` and
`CHARS_CLOSER`, through an import of `outlines {.all.}`, and none of them is exported (I.6).

- Rejected: a reading of its own in each module, since two readings disagree on `i.e.` and on a
  mark inside a closing quote. The fix then moves a continuation after `i.e.` back to two spaces,
  as at lines 57 and 58 of `bound.nim` of `pga_benchmark` at `4b400b6db`.
- Cost: a sentence that closes inside emphasis or a backtick span reads as one that runs on, since
  `*` and a backtick close no sentence. Lines 391 and 403 of `design/rules.nim` of `dance_ontology`
  at `19c1af317` close so, and the fix moves lines 392 and 404 below them as continuations.
- Verified by `suites/test_outlines.nim`, test of `i.e.` and `e.g.`: it quotes `bound.nim`, and
  holds a period inside a quote and inside a bracket before a nuance.

**A line continues a sentence only right below a line of that sentence that runs on.** That line
above is the first line of the sentence or a continuation of it, and closes no sentence. A blank
line, a table row or a diagram between them ends the run. Below it, `isContinuation` reads the
line by its depth, that is its step less the step of the first line of its sentence:

- A bullet, and a line at a depth below zero, continue no sentence. A claim ends before a bullet
  (`## Claims`).
- A line at depth four continues, as the hand wrote it.
- A line that opens in lowercase continues at any depth, after `:` and `…` too, since a claim
  opens with a capital (VI.10). So the fix moves a lowercase line at depth zero four spaces
  deeper. Line 70 of `articles.nim` of knoller at `4686e2149` stood so.
- A line at depth zero that opens with a capital of any script (`isCapital`) continues its sentence
  or opens a claim. The hand alone tells which, as the Architect ruled in D1 b on #1280. Knoller
  reports it for the hand (`isAmbiguous`), and the fix keeps it as a sibling of the first line.
  Where that first line stands off its step, the capital line takes a report of its own step too, so
  each move counts.
- Below `:` or `…` it opens a claim, as a list does, and takes no report. In the first paragraph of
  a doc, a line at the step of the summary reads as part of the summary. There the one report of
  `doc-summary` stands for it, however many lines the summary runs on.
- Each other line continues, unless the line above ends in `:` or `…`. After those, a claim may
  open, as a list does. So a line that opens with a backtick, a bracket or a digit continues, and
  so does a capital at two spaces deep. `PRIMITIVES` and `GEONORM` of `suites/test_outlines.nim`
  hold lists after `:`.
- The fix sets a continuation four spaces past the step that the first line of its sentence takes
  once fixed. A continuation at the step of the summary of a doc also shows a summary that runs
  on. One finding of `doc-summary` reports it, and the fix clears both.
- Rejected: a continuation wherever the line above runs on. It reads each list after `:` as a
  continuation, and each item of a list after `;` that opens with a capital.
- Rejected: a fix that moves a capital at depth zero as a continuation (D1 c on #1280). A scratch
  program outside this repository read each Nim file of the tree at `5954e25f3` outside
  `contributor/bangu/` through `outlines.nim`, 2026-12-10. It listed 42 such lines below a line that
  runs on. Read by hand, 31 continue their sentence, most on a proper noun, as Nim, Earth or OpenGL.
  11 open a claim: an item of a list after `;`, a sentence that closes inside a backtick span, or a
  line below code. A move would write each of those 11 as a continuation, which changes what the
  comment says.
- Cost: a continuation at depth zero that opens with a capital stays until the hand moves it.
  Where the line above it stands deeper, as a continuation does, the claim check reads the claim
  as ended on that line. It then reports a cut, or its fix writes a period where the sentence does
  not end. Line 245 of `compilers.nim` of knoller at `d01ed48bc` shows that period. Knoller holds
  no such line, since the check below reports none in `curator/knoller`.
- Cost: a continuation at two spaces that opens with no lowercase below `:` or `…` reads as a
  nuance, and stays there.
- Verified by `suites/test_outlines.nim`, tests of continuation. Their cases quote
  `pga/operators.nim` of the PGA library at `3d9696e`, and `articles.nim` and `wrapping.nim` of
  knoller at `4686e2149`. A case of a capital quotes `image.nim` of `pga_visualiser` at `85ff80641`.
  Each case names its cut.
- Verified by breaks, 2026-12-10. Each break is one edit of `outlines.nim`. It breaks one condition
  of `isContinuation`, `isAmbiguous`, `isCapital` or `isSentenceEnd`, or one step of `outline`. That
  step places a continuation, reports a capital or reads the mode. For each such break,
  `nim c -r tests/suites/test_outlines.nim` fails a test.
- Verified by `knoller --check --form:line --rules:doc-outline,doc-summary` over the folders that
  `ls -d contributor/*/* curator/*` lists outside `contributor/bangu/`, and `koch.nim`, with
  knoller built at `46240cbc4`, 2026-12-10. It gives 12,486 reports of `doc-outline`, 906 of them
  for the hand, and none of `doc-summary`. Knoller built at its parent gives 39 fewer, each for
  the hand. They are the 42 lines of the scratch program above, less the 3 of knoller.
- Verified by hand: of 40 moves drawn at random with seed 1235 from the same check with knoller
  built at `19c1af317`, each continues its sentence.
- No check of `koch check` reads this rule yet. The static pass reads the summary alone, and the
  outline waits with step 4 of #443 (`prose.nim` of `curator/overseer`).
- The fixer sets each line two or four spaces past where the text of its parent starts, as the
  parent stands once moved. So the lines below a moved line move with it. A comment whose move
  would widen a line past `LINE_MAX` stays for hand, whole, and its reports stay.
- Cost: a line of a table, a diagram or code stays where its parent moves.

**Where the comments of a file keep their own language, indent alone decides, as the Architect
ruled in D3 a on #1235.** There a line four spaces past the text of the first line of its sentence
continues it, and a line two past is a nuance. Knoller reads no end of a sentence and no capital
there, and learns no grammar of any language. The caller says so (`should_read_sentences =
false`), as it says the mode of articles (`chain.nim`). It holds the list of such files, and
`curator/overseer` passes the mode for each project of `bangu` that it lists.

- A doc there still holds one summary line (VI.1), so a line at the step of the summary in its
  first paragraph is reported. Indent alone tells no nuance from a continuation, so the hand places
  that line. A scratch driver that calls `checkOutlines` in that mode gives one report in each of
  `live_text.nim` and `reader_prose.nim` of `ricysoho` at `bfd157dbc`, 2026-12-10.
- Rejected: a rule that a line which opens with `.` never continues, since lojban opens each
  sentence with `.i`. The mode holds those files. Over the folders above, with knoller built at
  `19c1af317` and with that build plus the rule, the check above gives the same output,
  2026-12-10. So no file outside `bangu` needs the rule.
- Cost: the bare `knoller` command knows no list, so it reads lojban by sentences of English. Over
  `contributor/bangu/ricysoho` at `19c1af317`, 2026-12-10, the check above gives 6,212 reports with
  knoller built there, and 13 with that build plus the rule on `.`. On the same day, `koch fix
  --dry-run` in the scope of that project, with `BRANCH` set to a branch of it, fixed no outline
  there. A delegate of such a project runs `koch fix`.
- Verified by `suites/test_outlines.nim`, test of own language. It quotes lines 1 to 3 of
  `forms.nim` of `ricysoho` at `bfd157dbc`, and lines 13 to 17 of `draw.nim`. The English reading
  takes the quote mark `gy.` of `forms.nim` for an end.
- Verified by `suites/test_chain.nim`: the check, the fix and the note of a fence read the mode in
  each dialect.

**A doc holds one summary line, and its sentence ends in a period (VI.1).** The first line of a
doc is its summary. One check reads both rules. Each reports under a rule of its own, since each
cites an article of its own (D1 c of #563).

- In the first paragraph of a doc, a line at the summary step after a line that closes a sentence
  is a second summary. It moves two spaces past where the text of the summary starts, with the
  lines below it.
- Below a second summary whose sentence runs on, a line at the summary step reads as it reads below
  any sentence (#1221). A lowercase line continues that sentence, so it moves with the second
  summary, four spaces past its text, with the nuances below it. A capital line goes to the hand, as
  ruled in D1 b on #1280. It stands as the sibling of the second summary, and moves with it. Left at
  the summary step, such a line would read as a summary that runs on, and comment form would cut the
  sentence.
- A summary that ends its sentence never reads as one that runs on. A line at the summary step below
  a sentence end is a second summary. So is a claim below `:` or `…` of a sentence that is not the
  summary's. Any other line there below such a sentence that runs on goes to the hand, with no move.
  Moved two spaces deep, it could stand where it continues a nuance, so a second fix would move it
  again.
- A line that the run on of the summary takes joins the sentence of the summary. So a capital line
  below it takes no report of its own.
- Verified by `suites/test_outlines.nim` and `suites/test_chain.nim`. The suites alone hold the
  reading below a second summary, since no file below changes with it. Over the folders that the
  check of outlines above reads, knoller built at `db0457b57` and at `dd8d8da81` print the same
  12,467 reports, 2026-12-11. On a copy of `dance_ontology` at `664bb39ab`,
  `knoller --check --form:line --rules:comment-form,doc-summary` over its 90 Nim files printed
  `570 findings in 68 files: 7 auto, 563 manual`. Knoller built at `db0457b57` and at `751734632` of
  `main` print the same lines.
- Below a summary that runs on, a lowercase line at the summary step is a continuation. The fix
  moves it four spaces deeper. A line there that opens with a capital stays for hand, since the
  hand alone knows where the summary ends.
- A paragraph after a blank `##` line can hold lines at the summary step. The header of a module
  in the example of Article I holds them so.
- A generated doc is the string that a call passes as the argument `docs`, by name. The check
  reads the value that Nim builds from it (`docsGenerated`), by the ruling of the Architect on
  #443. It joins each plain literal of an `&` chain, and resolves the escapes `\n`, `\l`, `\t`,
  `\\`, `\"` and `\'`. The first line of that value is the summary. It ends in a period, or wraps
  four spaces deeper to a line that does, as a continuation stands. Else it stays for hand, since a
  fix of its string changes its value.
- A chain that joins any other operand, as a name or a call, gives no finding. Its text is known
  only when the program runs.
- The help names both fixes: end the summary line with a period, or wrap it four spaces deeper
  inside one string of `"""`.
- The generated doc of line 226 of `pga/operators.nim` at `7ef9f4db` is a chain of two literals.
  Their joined summary ends in a period, so it gives no finding. At `3d9696e`, the doc of line 222
  wraps four spaces deeper, so it gives none either. With that wrap two spaces deep, it stays for
  hand. Verified by `suites/test_outlines.nim`, for each.
- Cost: a generated doc passed by place, and not by name, is unread, and so is its outline past
  the summary.

## Verbs of docs

**Each doc opens with a verb that states the purpose of its declaration, and the doc of a type
opens with `Define` (VI.1).** `docsUnverbed` of `verbs.nim` reads each doc whose first word breaks
that. A doc that opens with `TODO:` passes, since `TODO:` stands in place of the verb. Rule
`doc verb` (`VerbDoc`) reports each place at its first word (`checkDocsUnverbed`), and no fix
reaches it. The command line and the note of a fence read it where comments drop articles
(`checkStatic` of `chain.nim`). The static pass of `curator/overseer` reads it there too, beside the
articles.

- The rule, its citation and its call in the static pass are the root curator's, as the Architect
  ruled on #1165.
- A doc is each comment that `outlines.nim` reads as a doc. That is a `##` doc, or a doc that Nim
  does not read, after `#` and two spaces. The header of a module, a field, a member and a section
  count too.
- A generated doc counts by the first line of its value that holds text (`docsGenerated`). A
  triple-quoted literal drops its first newline, so its first line can be empty. Its column is
  where its first word stands inside its first literal.
- The doc of a type is the doc that `declarations.nim` places in place of a type, or of a section
  of types (`linesDocType`). Only `Define` opens it. The doc of a section stands in place of the
  docs of its types (VI.1).
- The first word is the run of letters, hyphens and apostrophes that opens the first line. A doc
  that opens with a name in backticks opens with no word, so the reader reports it.
- The list `VERBS` holds verbs, in lowercase and in order. Its seed is the first word of each of
  the 14,101 docs of the tree at `815ec08c`, outside `ricysoho`. Each word that is common as a
  command stays on it. A scratch program read the seed on 2026-12-06, over the files that git
  lists.
- Common English verbs widen the list, as the Architect asked on #1476. So a doc passes that opens
  with a verb that no doc of the tree used, as `Borrow` or `Populate` do. The curator wrote them on
  2026-12-18, from two sources. One is the first words of the docs of the standard library of Nim
  2.4.4, with the ending of the third person cut. The other is common usage.
- Each verb in `-ize` stands beside its twin in `-ise`, as `initialize` and `initialise`, since the
  tree writes both spellings. `resize` has no twin, since `size` is no ending.
- Rejected for the widening: a verb that opens a noun phrase in most of its docs, as for the seed.
  In the docs of the standard library of Nim 2.4.4, `Slice` opens 8 of 8 so, and `Dereference` 2
  of 2. In the docs of the tree at `815ec08c`, `Claim`, `Couple`, `Guide`, `Limit` and `Tie` open
  noun phrases in most of theirs. A scratch program found these docs on 2026-12-18, and the
  curator read each one by hand.
- Rejected too: a verb that opens a noun or adjective phrase more often than a command in common
  usage. `Stream`, `Coordinate`, `Mask`, `Lower` and `Empty` are such verbs. No doc of either
  source opens with these words, so the curator judged each by hand, with no count.
- Rejected: a word that opens a noun phrase in most of its docs. A doc that opens with such a word
  names a value. At `815ec08c`, `Help` does so in 37 of 41 docs, `Index` in 35 of 47 and `Seed`
  in 27 of 27. A scratch program counted them on 2026-12-06.
- That count takes a doc as a noun phrase where its second word is a preposition or a relative
  word. These words are `of`, `for`, `that`, `which`, `whose`, `where`, `when`, `to`, `in`, `on`,
  `at`, `from`, `by`, `with`, `between` and `per`.
- Rejected for the same reason: `Call`, `Indent`, `Label`, `Offset`, `Rename`, `Share`, `Spread`,
  `Use` and `Work`. Their docs at `815ec08c`, read by hand on 2026-12-06, open a noun phrase in
  most cases. The count of the second word finds fewer, as 4 of 16 for `Call`.
- Rejected: a dictionary of verbs from outside the repository. It would be a dependency (II.8),
  and it would pass each noun that is also a verb.
- At `e32717c8d`, outside `ricysoho`, the reader reports 4,782 docs, and none in `knoller`. That
  is 1,515 in `dance_ontology`, 1,148 in `audit`, 789 in `rictadni` and 671 in `pga_visualiser`.
  It is also 579 in `pga_benchmark`, 76 in `assayer` and 4 at the root. 210 of them are docs of
  types.
- A scratch program measured these figures on 2026-12-06 with `docsUnverbed` at that commit. It
  read each `.nim`, `.nims` and `.nimble` file that git lists. It counts a file under
  `contributor/<domain>/<project>` or `curator/<project>` for that project, and any other file for
  the root.
- Verified by `suites/test_verbs.nim`, `suites/test_parts.nim` and `suites/test_chain.nim`: the
  reader, and the rule with its word, its column in runes, its help and its mode.
- Verified by `suites/test_verbs.nim`. The verbs of #1476 and each twin in `-ise` stand on the list
  there, and each rejected word stays off it.
- Cost: a word that is a verb and a noun passes as either, as `Name` or `Report`. Reading holds
  that it states a purpose.
- Cost: a verb that is not on the list is reported. The list grows by a pull request of knoller.
- Cost: a word outside the first literal takes the column of the first byte of that literal. That
  holds for a chain that opens with an empty literal, and for a word behind an escape.
- Cost: the reader does not know which project keeps its prose in its own language. Its caller
  skips each such project (`prose_own.nim` of `curator/overseer`).
- Cost: the mode of articles (`should_drop_articles`) also drops the verb. VI.1 binds no doc of a
  project whose prose stays in its own language (`D1 a` on #1165). A caller cannot keep one check
  and drop the other.
- Cost: no fix writes a verb, since only a reader knows what a declaration exists to do.

**A doc is read with no copy and no climb.** `commentAbove` calls no inner routine, since one that
captures a parameter copies it at each call. In the generated C, each call copied every line of the
file. `sections` finds in one pass the line that encloses each line, where it climbed from each line
before. `linesDocType` leaves a source that never says `type`. In `outlines.nim`, `isAligned` leaves
a line with no two spaces together, and `isDiagram` leaves a line with neither `>` nor `[`.

- `checkProse` of `curator/audit` took 48.1 s before and 32.5 s after, over the tree at `8c433d3`
  and a copy of it with more findings. Both gave the same 74,749 findings, compared by hash.
- The whole static pass took 40.5 and 46.1 s before, and 34.1 and 36.2 s after, in alternating runs.
  Those are processor times of debug builds of Nim 2.4.4, on the container of 2026-12-22 with 4
  processors, beside other work.
- Not done: one reading of a source that its checks share. Each of them blanks and splits it again,
  which the profile puts at about a tenth of the pass. It would change the signature of each check
  that reads a source.

## Claims

**A comment opens with a capital and closes with a period, and each path, literal and name in it
stands in backticks (VI.10).** The Architect ruled so on rule 2 of #443, with four answers. A
lowercase line deeper than the line above is a wrap of the sentence above, and no claim of its own.
A line with no closing mark before a capitalised line takes no report. A citation of the charter
stands bare. The rule reads no string that a generator passes as a doc.

- The comments are those that `comments` of `outlines.nim` gives, so both rules read one grouping.
- Commented code holds no prose. It is a `#` comment whose first line stands at an even step but
  two, or reads as code at any step (`isCode` of `outlines.nim`). Code there is a call or index
  glued to a name, to an operator name or export marker, or to a name in backticks. So
  `# func <=(a, b: Order)` reads as code. So does an assignment or comparison after a name. It is
  also a line that ends in `=`, a keyword line that ends in `:`, or a nested marker.
- A command call is code too, as `echo &"…"` or `check |⊘𝐦` (`isCommand`, #1475). It is a name in
  lowercase and one space, then `&`, `$` or `|` glued to its operand, or `@[`. A name before a
  quote whose literal closes the line is one too, as `echo "x"`. The quotes hide all of
  `echo &"…"` but its name, so no other test reads it.
- Another operator opens prose, as `and *never*`, `with @mention` or `point -> point` do. So does
  a quote that text follows, as `see "README" for usage.` does. The prose lines of the tree that
  stand close to a command call stand in a test, beside those that the review of #1475 found.
- Rejected: any operator or quote after the name. It read lowercase prose as code, as `see "x" for
  y` and `and *never* this`. Each held its fix for hand, with the rest of its claim (#1213).
- Cost: a claim in lowercase that closes with a quoted literal reads as code, as `say "hi"` does.
  VI.10 asks a capital there. Where such a line continues a claim, its fix stays for hand.
- A doc after `#` and two spaces holds prose, as a `##` doc does, unless its text reads as code
  (Marks of docs).
- The hand comments code with no space after the marker, and a tool leaves one. So both read as
  code, as the Architect ruled on
  [D3 a of #980](https://github.com/mraxilus/delegations/pull/980#issuecomment-7062317070).
  The check of articles reads the same lines (`linesCode`, `## Articles`).
- A line without a step holds no prose, as the outline reads it (`isStepless`). Nor does an
  aligned column, that is two spaces or more between words outside backticks and quotes. Nor does
  a deeper line that continues one, or a `#` line that reads as code.
- A `#` line that reads as code still holds prose where it continues a claim, as #1213 asks. The
  line above it holds prose and ends with no closing mark, and the line stands at its step or
  deeper. Such a wrap may open with an issue number, as `#1017).`, or hold a call or math, as
  `ln(0.2 / 0.0045)`. It may also open with a keyword and end with `:`, as `and so … Domain:`.
  Read as code, each such line would end the claim above it, which would then read as cut short.
- Two spaces after a closing mark, a comma or a semicolon stand between the clauses of a sentence,
  and align no column. The header of `simulation/rig.nim` of `dance_ontology` writes them so, and
  `suites/test_claims.nim` quotes it as found at `e9ac1be1`.
- A path is a word with a file extension of `EXTENSIONS_FILE`, as `cayleys.nim`, or a folder that
  a slash closes, as `draw/`. Backticks replace its double quotes, as EXAMPLES.md, I.6 writes it.
  A capitalised name with an extension and no folder, as Node.js, names a product, and stands
  bare.
- A literal is a range, a typed literal or a hex literal, as `E1..E4`, `1'e1` and `0xFF`. Literals
  with only operators and fillers between them take one pair, as in `1'e1 ∧ 1'e2 ∧ ... ∧ 1'en`. A
  possessive, as `7's`, is none.
- A name is a Nim type that is no English word (`TYPES_BARE`), as `seq` and `int`. It is also an
  identifier that the file declares in a shape that no English word takes. That shape holds `_`, a
  digit after a letter, or an inner capital. So a name in capitals alone takes `_` or a digit,
  since RGB reads as a word. A dotted name takes backticks where the file declares a part of it,
  each part two letters or more.
- A word that a reader cannot tell from a word of English stays bare. Such a word is one
  lowercase word, as `sqrt`, or one capitalised word, as `Basis`. So is an enum member alone, and
  a word with a letter outside ASCII, which is formal notation.
- A citation is a Markdown file named in capitals alone, as STYLE.md or PROVENANCE.md, and it
  stands bare. A record file stands bare too, since the ruling on rule 2 of #443 answers for
  charter and record files together. A path with a folder takes backticks.
- Cost: a name that another file declares stays bare, since a check of knoller reads one file.
- Verified by `suites/test_claims.nim`. Its cases quote each library line that a report names, and
  each case names its cut.

**A backtick span is as CommonMark reads it, and runs on across the lines of its paragraph.** A
run of backticks closes at the next run of the same length, so ``# Used in `x.nim`.`` is one
span. A span that a line leaves open runs on to the next line. It does so where a later line of
its paragraph closes its run (`runOpen` and `isClosingSpan` of `outlines.nim`). So a path in
backticks may wrap. A line without a step ends the span, so a span ends with its paragraph.

- A word inside a span that the reader reads takes no report, so the fixer writes no backticks
  there.
- `reading` reads the lines of one comment in order, once. `linesRun` gives each line the run
  that it opens inside, and the check of commented code and the aligned column read it too.
- A span in backticks reads before any double quote (#1310). CommonMark 0.31.2, section 6.1, ranks
  a code span over each of its inline marks but an HTML tag and an autolink. It has no mark of a
  quote, so the rank over a quote is a choice of knoller by analogy, and no rule of CommonMark.
- Double quotes pair in order outside each span. So quoted text may hold a span, and a quote
  inside a span pairs with none.
- The last quote with no pair, as the mark of an inch in `5"`, is plain text. So each reader reads
  the text after it.
- Cost: double-quoted text that wraps reads as prose on each of its lines. So a path or a name in
  it takes backticks there.
- Cost: two marks of an inch on one line pair as a quote, so the text between them reads as a
  quote. A span in backticks between them stays a code string.
- Cost: a quote shields no backtick. So a lone backtick in quotes opens a run, as a lone one
  outside quotes does. Write such a backtick in a span of two, as `messages.nim` does.
- Verified by the default run of knoller over each project of the tree, 2026-12-12. This reading
  and the reading that opens a span to the end of the text give the same findings.
- Verified by `suites/test_outlines.nim` and `suites/test_claims.nim`. They read the text after a
  lone quote, a span that holds a quote or stands between two, and a pair that holds a span.
- Verified by a law in `suites/test_outlines.nim`, over each text of up to 6 bytes of a letter, a
  space, a quote and a backtick. A quote moves no backtick span, and each pair holds a span whole
  or stands apart from it. Each quote outside the spans pairs, but the last of an odd count.
- Cost: a run that no line of its paragraph closes masks the rest of its own line. CommonMark
  reads such a run as literal backticks.
- Verified by `suites/test_claims.nim`, with a path that wraps, a span that a blank line ends, and
  a run of two backticks that holds single ones. A law wraps one paragraph at each space, and the
  bare spans stay those of the paragraph on one line.

**A claim ends where its sentence must close, and a wrap reads no end.** A claim ends at the last
line of a comment, before a shallower line, before a line without a step, and before a bullet.
There it closes with `.`, `?`, `!`, `:` or `…`, past a closing bracket or quote. Before a bullet,
or before the next item of the list that it continues, it closes with `,` or `;` too. A line that
runs on to a line of the same depth or deeper is a wrap. The rule reads no mark at its end.

- A claim starts at the first line of a paragraph, and after a claim end. There it opens with a
  capital, and a leading tag, as `TODO:`, opens it so. A lowercase line deeper than the line above
  it continues that sentence (VI.2).
- A bullet opens as it will. A bullet that ends the sentence of the line above may open in
  lowercase, as the headers of knoller write their lists.
- A label carries neither a capital nor a period (VI.10). It is a trailing plain `#` comment, and
  no doc after `#` and two spaces. It is also an own-line plain comment of one line that opens with
  no capital, or that hangs under the code that it labels. A comment of one line that holds one
  word or opens with a citation is a label too.
- A line ends its sentence where `isSentenceEnd` of `outlines.nim` reads an end, so the claim check
  and the outline read one end (`## Outlines`). A lowercase line after that end is cut.
- `e.g.` and `i.e.` close no sentence, so a line that ends on one is cut.
- Verified by `suites/test_claims.nim`. It quotes the library lines of each answer: lines 163 and
  165 of `pga/algebra.nim`, and lines 30 and 229 of `pga.nim`.

**The fix writes each backtick, period and capital, and leaves each cut for hand.** A claim that
ends on a function word (`WORDS_CUT`), on another mark, or on `e.g.` is cut. So is a lowercase line
after a sentence end. A fix would hide the cut, so each one stays for hand. Backticks and a period
that would widen a line past `LINE_MAX` stay for hand too. A capital widens nothing, so the fix
writes it.

- The check and the fixer share one reading (`prose`), so one place holds the rule (Article II.1).
- The fix of a `#` line that reads as code and yet holds prose stays for hand too. So does the
  fix of each line after it in its claim, up to the end of its sentence. Code that the hand left
  under a line that runs on reads as such lines, and a fix would change that code. The fixer of
  articles reads the same lines (`linesHeld`), and both checks still report them.
- The fixer runs after the fixer of articles, so a claim whose article goes takes its capital
  after (`chain.nim`).
- Verified by hand with knoller at `048c3c36` on the PGA library at `3d9696e`, 2026-11-20. A driver
  imports `knoller` and runs `checkClaims` and `fixClaims` alone on each file that
  `git ls-files '*.nim' '*.nims' '*.nimble'` lists. It gives 13 reports. The fix changes the 12
  lines of the diff on the library that D1 a of #443 accepted. A second run writes nothing, and
  `knoller --check` keeps the count of each other rule.
- Cost: two spaces between words, outside backticks and quotes and after no closing mark, comma or
  semicolon, read as an aligned column. So a sentence with two such spaces holds no prose.
- Verified over the tree at `e1ab8cbef` and at `6644fee7f`, 2026-12-07. A driver calls
  `checkClaims`, `checkArticles`, `fixClaims` and `fixArticles` on each of the 601 Nim files of an
  archive of each commit. It is built once with the sources of knoller at `6644fee7f`, and once
  with the sources of knoller 0.7.1. The sources of 0.7.1 give no report and no fix that the older
  ones do not. At `e1ab8cbef`, they drop 16 reports and 9 fixes, and at `6644fee7f`, 3 reports and
  2 fixes. Each one dropped is a wrap or a span that the older sources read wrongly.
- The driver reads `ricysoho` by the full rule, though the chain reads its comments by names
  alone. No report or fix that changes falls there.
- Cost: a `#` comment of code at an odd step that reads as no code, as `# echo x`, reads as prose.
  A `#` line of prose that opens a claim and reads as code, as a call glued to a name does, takes
  no report.

**A comment in its own language reads names alone.** Where the caller says that the comments of a
file keep their articles, the chain runs `checkBackticks` and `fixBackticks` in place of the full
forms. VI.10 lets such a language set its own capitals and periods, and a name takes backticks in
every language.

- Verified by `suites/test_claims.nim`: the chain reports a capital, a name and a period in the
  default mode, and the name alone in the other mode.

## Sentences

**A sentence of a comment takes at most two lines (VI.2).** The rule `sentence-lines` reports each
sentence of three lines or more at its first line, with its count of lines. It has no fix, so the
hand splits each such sentence, as the Architect ruled on #1235 (D5 b). Each line keeps the bound
of 100 characters, which `line-width` holds (X.1).

- The Architect ruled on #1490 (D1 b) that the bound of 100 holds the width of a line, and not the
  characters of a sentence. So a sentence of two short lines passes, whatever its count of
  characters. Two lines keep a continuation rare (VI.2), since each sentence wraps once at most.
- Rejected: no bound on a sentence, with the bound of a line alone. Then nothing keeps a
  continuation rare.
- Rejected: a bound of 100 characters on the text of a sentence, with its lines joined. The ruling
  on #1490 (D1 b) replaced it, since it reported sentences of two short lines. The table below
  gives what each bound reports.
- A sentence runs over the prose lines of one comment, as comment form reads them
  (`linesStepless` of `outlines.nim`). It opens at the start of a claim. It ends at a line that ends
  a sentence (`isSentenceEnd`), or that opens a list with `:` or `…`. It ends too before a bullet,
  a line shallower than its first line, or a line that holds no prose. Its lines join with one
  space.
- A sentence ends inside a line too, at `.`, `?` or `!` outside backticks. A space follows the
  mark, then a capital, a digit, a backtick, a quote or `*`. An abbreviation ends none, as `e.g.`
  does not. A reference ends none, as `p. 55` and `et al. 2023` do not
  (`ABBREVIATIONS_REFERENCE`). A mark after a period ends none, so `0 .. 22` stays whole.
- A sentence takes each line that holds a part of it. So a line that holds the end of one sentence
  and the start of the next counts in both.
- A line that holds a code string alone counts as no line of the sentence (`isCodeString`). A code
  string is a span in backticks or a URL, as the ruling on #1272 (D1 b) gave for the old bound. So
  a long code string on a line of its own forces no report.
- A round or a square bracket, or a double quote, before the code string stands aside. So do a
  closing mark, a bracket and a double quote after it.
- A span opens and closes with one run of backticks, and holds no run as long inside. So a span in
  double backticks may hold a backtick. A line that holds two spans holds prose between them.
- A URL opens with its scheme and holds no space. A scheme is a letter, then letters, digits, `+`,
  `-` or `.`, as RFC 3986 gives (3.1). So a word joined before it by another mark, as in
  `see:https://…`, holds prose, and so does a word after it.
- Cost: a word glued before a scheme with no mark, as in `seehttps://…`, reads as a part of the
  scheme.
- Cost: a code string beside a word on its line counts that line. The hand then moves the word, or
  puts the code string on a line of its own.
- A span in backticks is a code string wherever double quotes stand, since it reads before them
  (`## Claims`). So a period inside it ends no sentence. A `#` line whose quotes hold a call and a
  span reads as prose, since the quotes hide the call. Verified by `suites/test_sentences.nim`,
  with lines in the shape of the cases of #1310 and #1402.
- Where the comments of a file keep their own language, the rule reads no sentence, as the
  Architect ruled on #1235 (D3 a). The chain runs the check only where its caller says that it
  reads sentences (`should_read_sentences`).
- The rule is fast (`## Classes of rules`), so each caller of the library takes its findings. The
  static pass of `curator/overseer` reads it beside the form of a claim (`## Prose` there).
- Verified by `suites/test_sentences.nim`. Each of 22 breaks of the rule fails a test there, by
  script on the code of `d8f4030f2`, 2026-12-18. The test walks each mark that may stand beside a
  code string, and each form of scheme.
- The breaks drop the exemption of a code string, the bracket and the marks around it, and the
  quote before a span. They drop the check of one span, the run of backticks, the scheme of a URL
  and its guard against a space.
- They count a line of a code string alone where it is the first or the last line of a sentence.
  They take the first line of the run for the first line of a sentence, and for the line that
  reports it. They take the line where a sentence opens for its last line. They leave out the line
  where a sentence ends inside a line.
- They move the bound to three. They drop each end of a sentence: inside a line, at a line that
  ends one, and before a shallower line. They drop the mask of backticks, the skip of a bullet
  marker, the skip of lines with no prose, and the guard of the chain.
- Counted on the tree of `1831307a1`, 2026-12-18, by the command line. It is built at `bdb400d54`
  for the bound of characters, and at `1831307a1` and `3fc1a2492` for the bound of lines. Both
  builds of the bound of lines give each count of the table. Each run takes
  `--check` with this rule alone (`--rules:sentence-width` in those builds), over `contributor`,
  `curator` and `koch.nim`.
- The command line reads `ricysoho`, and the static pass reads no sentence there, since it keeps
  its own language (`isProseOwn` of `curator/overseer`).

| Project | Bound of 100 characters | Bound of two lines |
| --- | ---: | ---: |
| `contributor/bangu/ricysoho` | 2,341 | 1,725 |
| `contributor/bangu/rictadni` | 0 | 0 |
| `contributor/ronri/pga_benchmark` | 0 | 2 |
| `contributor/ronri/pga_visualiser` | 0 | 1 |
| `contributor/sincopa/dance_ontology` | 0 | 23 |
| each project of `curator` | 0 | 0 |
| `koch.nim` | 0 | 0 |

- On the PGA library at `681633c` of `mraxilus/replications`, the bound of characters gives 3
  findings and the bound of lines gives none. Each of those 3 sentences takes two lines.
- Verified by hand on 5 findings of the bound of lines, one or more in each project outside
  `ricysoho`. Each is one sentence over three lines, and each opens inside its first line.
- Each of the 26 findings outside `ricysoho` opens inside its first line. A count that leaves
  that line out gives none of them. The Architect ruled on #1490 (D2 a) that the line counts, so
  each of those sentences wraps twice and stays a finding.
- The static pass holds those 26 findings apart until each project next moves (`CURATOR.md`, duty
  3). An issue on each project quotes its findings: #1506, #1507 and #1508.
- Cost: a claim that runs on to a capitalised line of its step joins it, as comment form reads a
  wrap. So two claims read as one sentence where the hand closed the first with no mark.
- Cost: a mark inside a line before a lowercase word, as `etc. and`, ends no sentence there.

## Names

**Every declared name in Nim is read, and its words are held to the table and to the words the
caller gives.** A declaration is a binding, a routine, a type, a field, a parameter, an enum
member or a placeholder. `declared.nim` reads them after comments and strings are blanked. A
binding comes from `let`, `var`, `const`, `for` or `except … as`. A word is a run between
underscores and case changes. The table pairs each coined abbreviation with its one full word.

Knoller reads no glossary, because a glossary belongs to a repository, and knoller runs on any. So
the acronym rule of V.9, which passes an acronym only where a glossary lists it, is a check of
`curator/overseer` (D2 of #572). The words that a name may take beyond the table are the words of
the caller. `curator/overseer` gives those that its glossaries list, and the command line gives
none. The jargon list of V.6 always passes. Verified by `suites/test_names.nim`.

- Each finding names a rule of its own: `abbreviation`, `action-verb`, `boolean-name`,
  `lookup-table`, `name-case`, `member-case`, `placeholder-letter`, `notation`, `global-word`,
  `representation-head`, `routine-suffix`, `generic-suffix` and `collection-name`.
  The case of a name takes three rules, because V.1, V.11 and V.12 state it by kind.
- This module gives the rename that each rule asks (`renamesAbbreviation`, `renamesCase`). A
  rename reaches each use of a name, and only the semantic pass of the compiler finds each use. So
  `rewrites.nim` plans it, as Semantic pass describes.
- Rejected by the Architect: the acronym rule in knoller, with the words of the caller. The
  command line would report each acronym of another repository, which has no glossary to list it.

**A foreign name keeps the spelling that foreign code reads.** A routine whose pragmas hold a word
of `MARKS_FOREIGN`, such as `importc` or `exportc`, declares such a name, so it is skipped. By the
ruling of the Architect, its parameters are ours, and they are read. So `wake: bool` takes a
boolean prefix like any other parameter. The pragma block may stand on its own line after the
signature, and the scanner joins it.

- `MARKS_FOREIGN` is the one list of these words. `{.push.}` reads it too, and so do the rename
  fixers of `curator/overseer` and the move of an entry block. Each reader takes the words among
  pragmas (`wordsPragma`), never a part of another name.
- Rejected: a list for each reader, since copies drift apart, and a substring match, which reads
  `dynlib_path` as a mark.
- Verified by `suites/test_names.nim` and `suites/test_idioms.nim`, for each pragma of the list.
  `JsRoot` is no pragma, and `suites/test_names.nim` of `curator/overseer` verifies it.

**The case of a name follows its kind (V.1, V.11, V.12).** A type and an enum member are
Pascal, and a routine is camel. A local, a parameter and a field are snake, and a global is
SCREAMING. A placeholder in generic brackets, or after `concept`, is one capital letter. Each
case is a fact about letters, so the check needs no list of words:

- Pascal opens on a capital and holds no underscore. Camel opens on no capital and holds no
  underscore.
- Snake holds no capital. SCREAMING holds no lowercase letter.
- One letter fits by its own case. A capital passes a type, a global and a placeholder. A
  lowercase letter passes a routine, a local, a parameter and a field.

**A variable in the notation of its source keeps that notation (III.5).** A binding, field or
parameter whose name holds a non-ASCII letter is notation, such as `𝐦`, `𝐮` or `𝐌`. At any
scope, notation holds over the case of V.1, so the check does not read its case. At module
scope, notation holds only for an immutable global. So a mutable global in notation is one
finding, of the rule `notation`.

- A type, a routine, an enum member and a placeholder are no variable, so their case is read.
  `std/unicode` gives no case to the mathematical alphanumeric letters. So `caseLetter` reads
  them by their block, where each style runs its capitals first.
- An operator is backticked, so it is never read as a name.

**A one-letter capital local is a finding, by the ruling of the Architect.** Plain ASCII is
never notation. So `N` or `M` as a local, a parameter or a field takes the snake case of V.1.

**A parameter of type `typedesc` alone takes the one capital letter of a placeholder, by the
ruling of the Architect on #443.** Such a parameter stands for any type, as a generic does, so
V.12 binds it. `declared.nim` marks it as generic (`is_generic`), and `type` alone too, since Nim
reads it as the same type. `casing` gives a generic parameter the letter of a placeholder. A
parameter of `typedesc[I]` keeps the snake case of V.1, since `I` is its placeholder, as
`scalar*[I: Basis](t: typedesc[I])` shows. `STYLE.md` spells its borrow template with `T`.

**The letter is the only form of a generic parameter.** Snake case fails as any other form
does, so one file never spells two generic parameters two ways. Each project names such a
parameter with one capital, as in `timeKind(K: typedesc, …)`.

**No rename of case touches a generic parameter.** The letter is the initial of what the
parameter ranges over, which is a choice. So `renamesCase` gives none, as it gives none for a
placeholder. A name in another form, such as `kind` or `Kind`, is one finding of
`placeholder-letter`, and the hand renames it. A rename that spells out a coined abbreviation
(V.6) still reaches it, as it reaches every kind.

- Rejected: a kind of its own in `KindName`. Each reader of `KindName.Parameter` then has to
  learn it, such as the foreign mark, the notation of III.5 and the subject of each message. A
  flag on `Declared` reaches the casing alone.
- Cost: a reader of the kind alone sees a parameter, so `casing` and `isMiscased` read the flag
  beside it.
- Cost: the scanner reads the type as the signature spells it, so an alias of `typedesc` is
  unread.
- Verified by `suites/test_names.nim` and `suites/test_declared.nim`.

**One function decides the reach of a binding.** The case of a binding marks its reach, and not
its mutability (V.1). So `reach` of `declared.nim` reads the blocks that enclose the binding:

- A routine makes it local.
- The entry block, which is a top-level `when isMainModule:`, makes it an entry binding.
- A binding that opens its own scope, such as `for` or `except … as`, is local.
- It is global where every enclosing block opens no scope. Those blocks are a `when` chain, and
  a bare `let`, `var`, `const` or `type`. Any other block makes it local.

**The entry block holds no binding (V.10), and that is the rule of the entry block alone.** Where
a module runs as a program, code that binds goes in `proc main`, and the block calls it. A binding
in the entry block reaches the whole module, because `when` opens no scope. A routine makes it a
true local in every language.

- By the ruling of the Architect, every binding in the entry block outside a routine is a
  finding, at any depth. The reason is that code that binds moves to `main`.
- So a `for`, an `except … as`, and a `let` inside a loop of the block are findings too.
- Rejected by the Architect: an exception that makes such a binding a local of its block.
- Each binding there is one finding of `entry-block`, which `checkBlockEntry` reports beside the
  fixer of the block, and its case is not judged. A block of plain calls passes, and so does a
  routine inside it.
- Rejected: a finding of the names check beside it. The rule would stand twice, under two names.
  Verified by `suites/test_entry.nim` and `suites/test_names.nim`.
- The fixer leaves the block where code below it reads a name that it declares. A name inside the
  braces of any string counts, since `fmt("…")` reads those too. It leaves the block where an
  `include` stands below it, because the text of that file is unread.
- It leaves a block where a routine takes a calling convention other than a closure, or runs as a
  thread (`CONVENTIONS`). Nim lets no such routine read a local.
- It leaves a block that declares a routine with a parameter. Nim instantiates a generic at module
  level, so the `$`, `==`, `hash` or `<` of a local routine is unread there. `echo @[foo]` then
  printed the fields of `foo`, with no error. Rejected: a list of such names, since a `mixin` can
  take any name. Verified by hand on 7 programs with Nim 2.4.4, 2026-12-24.
- The help of the finding gives the reason of each.
- Cost: a generic can read any name of the block by `mixin`, as a routine without parameters, a
  binding or a type. The fix moves those, so such a generic then reads another name, or none.
- Cost: a name that a template binds in the block, and a name qualified by its own module, are
  unread. The build then fails.
- Cost: a value of the block is destroyed where `main` ends, and not where the program does. So a
  `=destroy` prints earlier. A pointer to the value that code below the block reads is stale.
- Cost: a routine of the block that reads a binding becomes a closure in `main`. A parameter that
  takes no closure then refuses it, and the build shows that.
- Cost: such a convention keeps the block for the hand even where its routine reads no binding.

**A boolean is a proposition or a mode (V.4).** A boolean binding, field or parameter opens
with `is`, `as`, `should`, `found` or `has`, and a word follows it. A `func` that returns `bool`
is a predicate, and its name opens with `is`. The Architect ruled on the routines that are no
predicate:

- A `proc` that returns `bool` reports the success of an action (V.3), so it is unread.
- A `func` that writes a `var` parameter and returns `bool` is an action too, so it is unread.
- `contains` keeps its name, because `in` and `notin` call it by that spelling.

- V.3 is held as the first word of a routine of two words or more: never `get`, `compute` or
  `new`. V.5 is held as `_by_` once in a name that opens with `lut` and has more words. V.10
  is held as a global SCREAMING name that equals a type name without case or underscores.
- Rejected: a parser, which costs a dependency and a compiler version. The scanner reads the
  line forms that this charter prescribes.
- A name that a template substitutes declares nothing of that name. So `type name = object`
  inside `template declareKind(name: untyped)` is no type, and the check reads its fields.
- A `static` parameter of a generic is a placeholder, so it takes one capital letter, as V.12
  says (`[N: static int]`).
- Rejected by the Architect: snake case for a `static` parameter, against the text of V.12.
- Rejected: a capital letter that passes every kind. It would pass `N` as a local, which the
  Architect ruled a finding.
- Cost: a declaration shape outside those forms is unread. Examples are a tuple type in
  brackets, and a name that `{.inject.}` makes.
- Cost: a boolean is read only where its declaration shows it, by the type `bool` or by the
  value `true` or `false`. A boolean that a call returns holds by reading.
- Cost: a Pascal name of capitals alone, such as `ANTI`, passes the case of a type. Reading holds
  it.

## Names and what they name

These rules hold the words of a name to the thing that it names. That thing is the kind of a
routine, the value of a binding, a generic type or the member of a collection. Each rule reads one
file, as the rules under Names do.

**Each verb of generation fixes the kind of its routine (V.3).** A `construct…` is a `func` or a
`proc` that runs at compile time and returns a value. A `define…` is a macro, and an `emit…`
is a `func` or a `proc` that returns `NimNode`, and never a macro. The Architect ruled that the
kind never fixes the verb. So a macro of another name, or a helper that builds a syntax tree under
another name, passes. The scanner reads the keyword of each routine, the type it returns before
its pragmas, and whether it runs at compile time.

- Compile time is read from the routine's own `{.compileTime.}`, as STYLE.md §2 applies it, or
  from the body around it. Only compile time runs the body of a macro, of a `static:` block or of
  a compile-time routine. A template body runs where it expands, so it marks nothing.
- Rejected: the pragma alone, which reports a helper nested in a macro, such as
  `constructLutKvector` of the PGA library.
- `NimNode` alone marks an `emit…`, since only a compile-time routine can return one. So an
  `emit…` needs no pragma.
- Verified by `suites/test_names.nim`, over every keyword, pragma, return type, verb and body
  around a routine. Verified by `suites/test_declared.nim` for the facts that the scanner reads.

**A name that holds a value in another representation leads with that value (V.2), by the
ruling of the Architect on #443.** V.2 asks that each cut of the last qualifier of a name still
describes the thing, but more generally. Where both orders pass the cut, the value that the code
names leads. A change of representation always passes both ways, since `a_flags =
a.basis.toFlags` holds `a`, and it holds flags. So the tie-breaker settles it, and syntax shows
it.

The check reads `$`, a `to<Target>` call (V.3) or a type conversion at the end of a chain of
steps from one root (`namesConverted`). A step is a field, or a call of one input. It stands by
dot or by prefix call, so `toFlags(dual(c))` reads as `c.dual.toFlags`. Where the name holds a
name of the chain after its head, and none at its head, the rule `representation-head` reports
it (`namesLater`).

**Each step keeps the root in another representation, by the ruling of the Architect on #608.**
The dual of `c` is `c` in the dual space. So `c_dual_flags = c.dual.toFlags` passes, and
`flags_c` is reported. A step can also make a new thing, as `m.grade` makes a grade, and syntax
cannot tell the two apart. So where a step follows the root, the finding lists each name of the
chain. Reading picks the name that passes the cut, as `grade_m_int` for `int_m =
m.grade.get.toInt`.

- Rejected: the last name of the chain alone. It reports `c_dual_flags`, which the ruling keeps.
- Rejected: a finding that names the root alone. For `point_camera =
  camera.rig.target.toMultivector`, it asks for `camera` first, though a target is no camera.
- A type that roots the chain is no value, so `Basis.scalarAnti.toFlags` holds `scalarAnti`
  alone.
- A property, a lookup, a second input and a compound are no change of a named value:
  `m.grade.get`, `dual[c].toFlags`, `toFlags(a, mask)` and `toFlags(a + b)`. An index and a call
  of a second input end a chain too: `c.dual[0].toFlags` and `camera.eye(0).toMultivector`. The
  cut holds by reading there, as it does for every other name.
- A wrong name of the chain at the head passes. `m_grade_int` leads with `m`, though a grade is
  no `m`, and reading holds it.
- The check renames nothing. A name with the value first can still need a reading: `is_moved =
  moved.toHashSet` would read `moved_is`.
- `declared.nim` keeps the value of each binding on its own line, with each line below it that
  opens `.`. It keeps its element where a tuple gives one to each name. A value that runs past
  its line otherwise is unread.
- Rejected: a check of the cut itself, since "still describes the thing" asks what a word means.
- Verified by `suites/test_names.nim` and `suites/test_declared.nim`.

**A routine never closes with `Of`, and keeps it only where its name spells a generic type (V.3,
V.13).** The Architect ruled this on #649. A property drops `Of` for the bare noun, a conversion
takes `to<Target>`, and an action takes its verb. A generic type can stand in another module,
and knoller reads one file. So the check reads the spelling from the words of the name alone. A
verb of V.3 that takes a type opens the name, and two words or more follow it, the last `Of`.

- The verbs are `to`, `init`, `emit`, `construct` and `define` (`VERBS_TYPE`). So
  `toMultivectorOf` passes, and `gradeOf` and `headOf` are findings.
- The finding is of `routine-suffix`, which cites V.3. The rule `action-verb` keeps the first word
  of a routine alone, so `newMeshOf` is one finding of each rule.
- The word `Of` is read without case, so `grade_of` is a finding too, beside its finding of case.
- `Of` inside a name, as in `basesOfGrade`, is unread.
- Rejected: an exemption where the same file declares the type that the words spell. A generic
  type and a routine that spells it can stand in two modules, and the check then reads no type.
- Cost: the check reads the verb, and never the type. So `toGradeOf`, which spells no type,
  passes, and reading holds it. A routine that spells a generic type after another verb, such as
  `sampleMultivectorOf`, is a finding.
- Verified by `suites/test_names.nim`, over each keyword of a routine, each first word, and none,
  one or two words between that word and `Of`.

**A type closes with `Of` only where an alias of its instance takes its bare name (V.13).** The
rule `generic-suffix` reports each other type that closes with `Of`, and cites V.13. The check
reads the alias in the same file, such as `Multivector = MultivectorOf[…]`. `declared.nim`
keeps the value of each type on its line. The head of the value of the alias is the generic type,
then `[`.

- So a proc type with no alias, such as `ProverOf`, is a finding. So is a generic with no alias,
  or with an alias of another name or of no instance. So is a generic whose bare name another type
  takes.
- Cost: an alias in another module of the project is unread, so its generic type is a finding. An
  alias that wraps past its line is unread too.
- Verified by `suites/test_names.nim` and `suites/test_declared.nim`.

**A collection type takes the plural of its member (V.6).** A word for its form closes the name
only where two collection types would share it. The rule `collection-name` reports a type whose
name is a type of the same file and a word for a form, and cites V.6. So `MeshSet` beside `Mesh`
is a finding, and V.6 gives it the name `Meshes`.

- The words for a form are `Set`, `Seq`, `Array` and `Table`, as V.6 lists them
  (`FORMS_COLLECTION`). A word outside that list, such as `List`, is unread.
- A plural before the word for its form passes, as `BasesSet` beside `Basis` does. V.6 asks for
  that name where two collection types would share one.
- A type that the file declares as a collection is no member, so a word for a form after it
  passes. The check reads that from the opening of its value, such as `set[` or `Table[`
  (`OPENINGS_COLLECTION`). So `BasesSet` beside `Bases = set[Basis]` passes, and `MeshSet` beside
  `Mesh = object` is a finding.
- Cost: the member is read only where the same file declares it, and only where the word for its
  form follows it at once. A member of another module, or a qualifier between them, passes.
- Cost: a collection whose value opens in another way reads as a member. An alias of another
  alias, such as `Bases = Grades`, is one, and so is `distinct set[Basis]`. A word for a form
  after it is a finding.
- Verified by `suites/test_names.nim`, for each word for a form.

**A name opens with its head where its words decide the order (V.2), by D1 a of #443.** V.2 cuts
the qualifiers of a name from its end, and each shorter name still names the thing. Most orders
need the meaning of the words, as `c_complement` does, so reading holds them, as it holds the cut
of `representation-head`. Three shapes need no meaning, so the rule `name-cut` reads them
(`cuts.nim`):

- A property follows a value of one letter, as `m_norm_bulk` and `𝐦_grade` do. The property
  leads, so the names become `norm_bulk_m` and `grade_𝐦`. The properties are `grade`, `norm`,
  `centroid`, `parity` and `order` (`PROPERTIES`).
- A word glued after `anti` is a word of the names of the package, as in `antibasis`. That word
  leads, so the name becomes `basis_anti`, as V.2 spells `scalarAnti`. The word holds three
  letters or more (`LENGTH_GLUED_MIN`), so a short word of the package, as a value of one letter,
  never reads as glued. The floor of 3 over 2 is a choice.
- An axis value opens the name, and a word that is no axis value follows it, as in `left_name`.
  The axis values go last, so the name becomes `name_left`.

**An axis value is a field of a wrapper that the package declares (V.7).** A wrapper is a generic
object of one placeholder and two fields or more (`axesDeclared`). Its name closes with `-al`, and
each of its fields takes that placeholder. One field names no axis, since an axis value names one
of several values. So `Chiral[T]` gives `left` and `right`. A name of axis values alone
passes, since its first value names the thing, as `bulkFlat` does.

- A word of a library that the package imports is no axis value, so the caller reads the modules
  of the package alone (`## Names of a package`).
- Rejected: the type word first, as in `FLOAT_WIDTH`, as a fourth shape. Each such name is a
  choice of design (D1 a of #443).
- Cost: the shapes read words, and never meaning. A word of one letter that names no value, or a
  property word that names another noun, reads as a shape too.

**The rename writes the new order at every use, through the semantic pass, as the case rename
does (`## Renames`).** `renamesCut` writes the words in the case of the kind of the name,
and spells out each coined abbreviation (V.6). `composed` joins it with the case rename of the
same declaration, so one new name settles both rules, under the rule of the case. The rename
reaches a name in the notation of its source too, since no letter changes its case.

- `renamesCut` refuses the rename before the semantic pass where `renamesCase` refuses it, as for
  a name that foreign code reads. It also refuses a constant that a define gives, since the fix
  never renames a define (D1 a of #443).
- The planner refuses the rest. `antiscalar` becomes `scalar_anti`, which Nim reads as the
  template `scalarAnti`. So the finding stays for hand, and that binding needs a name for what it
  holds.
- Verified by `suites/test_cuts.nim`, and through the semantic pass by `suites/test_packages.nim`.
- Verified by the run of `## Names of a package`: the check reports 20 names of the library, 12
  properties, 4 glued `anti` and 4 axis values. The fix renames 17 of them over 24 lines, as the
  ruling counts. Of these lines, 20 are the diff of the page of rule 8, line for line. The renames
  of `m_order` and `c_order` give the other 4, since D1 a of #443 makes `order` a property.
- Line 617 of `pga/cayleys.nim` takes the prefix call of rule 15 too. The fix leaves the 3
  `antiscalar` for hand, and the help of each gives the reason.
- In the projects of the repository at `ea44619d`, the check reports 1 name in `knoller`, 5 in
  `pga_benchmark`, 1 in `pga_visualiser` and 1 in `dance_ontology`. Each is a glued `anti`.

## Idioms

**Each idiom of STYLE.md and Article X.5 that one line shows is read on the code-only view.** So a
string or a comment never trips it, and a page template held in a string reads as text. The module
states each rule in its header, and the list here gives the reasons. `checkIdioms` reads each
idiom that the static pass of `curator/overseer` reads.

- `strictFuncs` stands in its exact form before the first import, in every module. The fix writes
  it after the directives that open the module. A directive is one whole pragma alone on its line
  (`isDirective`). So the fix never writes inside a pragma that is still open, or between a pragma
  that heads a block and its body. A module whose first line of code is indented stays for hand.
- Cost: `strictFuncs` refuses a `func` that writes through a `ref` parameter, so the module no
  longer builds. A run under `--full` turns that `func` into a `proc` (`purity.nim`), and a run
  without it leaves the error for the hand.
- A bracket import is alphabetised in dictionary order (X.10), and the standard library comes
  before packages, then local modules. A statement that an open bracket or a last comma continues
  is read whole. A statement with two brackets, or with a `;`, stays unread for the merge, since an
  item never moves from one bracket into the other.
- Cost: modules run their code at import in the order of the imports. So a sort changes that order
  where two of them write at their top level.
- Two consecutive single bindings of one keyword share it, reported once for each run. A `let`
  beside a `var` passes, because they cannot share one keyword. A run with a `;` outside a bracket
  stays for hand, since a section takes none.
- A `{.used.}` carries a comment that names its consumer. A `{.push.}` stands only over foreign
  bindings, where a word of `MARKS_FOREIGN` stands among the pragmas of the block. `return
  result` never appears, because a bare `return` exits with `result`.
- Under `tests/` of a package, a suite that imports `std/random` seeds it, and a stub carries its
  testament header, without `-r`, `batchable` or `joinable`.
- No fixer reaches `{.used.}`, `{.push.}`, the seed, the header of a stub or debug output. Each
  needs knowledge that the text does not hold.

**`return result` stays where the routine binds its own `result` above it (`returnsResult`).** That
binding hides the `result` of the routine, so a bare `return` would hand back another value. The
check reports none there.

- The text of the names decides (`isBinding`). The list of declarations misses nested tuples, a name
  in backticks and a second binding on a line.
- It stays in a template and in a macro too, since their `return` leaves the routine that calls
  them.
- It stays in the block of a call that takes `result`, since that call can bind it (`isGiven`). The
  call stands in parentheses or in command form, alone or after `=`, `discard` or `else:`. Its head
  can run over lines. The block of an `if` or a `for` is its own, so `result` in its head binds
  nothing.
- A routine opens on the nearest line above, at a smaller indent, that opens with its keyword.
- The line at the end of a routine goes, unless the statement before it can give a value
  (`isValued`). Nim takes the value of the last statement for `result`, as of a discardable call.
  So the line becomes a bare `return` there, which exits with `result` still.
- That statement gives no value where it opens with a keyword and no branch of it can. No statement
  gives one where the body assigns `result = …`, alone, in a loop or in a branch. An assignment
  under `finally`, under `defer` or in a branch of `when` does not count.
- Rejected: the finding left for the hand, since the hand that deletes the line meets the same
  fault in silence.
- Cost: that bare `return` ends a routine, which `STYLE.md` §5 keeps for an early exit. It also
  stands where the call before it gives nothing, since no type is at hand.
- Cost: a binding in a block or a routine beside the line counts too, so a `return result` that
  could go stays. Where no line above opens with such a keyword, as for `let g = proc …`, a binding
  anywhere above counts.
- Cost: three cases are unread, and in each one the fixer still changes the value of the routine:
  - a binding that a template injects, where its call does not name `result`;
  - a call that takes `result`, stands alone and opens no block, as `mk(result)` for a template
    `mk` that expands to `var result = 5`;
  - a macro that takes `result` out of `result.each:` or out of an argument `result.x`.
- Cost: a call on `result` is read as one that gives no value, as `result.add x`.
- Verified by `suites/test_idioms.nim`. Verified by hand with Nim 2.4.4, 2026-12-24, by two sets:
  - 351 programs, each compiled and run before and after the four rules of #1693. Three returned
    another value, each through a call that stands alone, as above.
  - 572 bodies that end on `return result`, each compiled and run with the line and without it. The
    fixer deletes the line in 444 of them, and the value stays in each one. In 54 of the 128
    others, the deletion would keep the value too.

**A module takes every idiom, and a script or a package takes those of any Nim code.** Bindings,
pragmas, `return result` and the rules of a test read any Nim code, so `.nims` and `.nimble` take
them, checks and fixers both. `strictFuncs`, import order and the keys and header of a stub stay
with a module. STYLE.md §2 asks `strictFuncs` of a module, koch runs testament over
`tests/t*.nim`, and a script keeps its imports as written.

- Rejected: the idioms on a module alone, which leave a script and a package unread.
- Verified by run, 2026-10-06: the wider check reports nothing on the tree.
- Cost: the imports of a script stay unordered.
- Verified by `suites/test_chain.nim`: each dialect reports and fixes the idioms of any Nim code,
  and `strictFuncs` reads in a module alone.

**Debug output is told from a report by its shape alone.** An `echo` in a test that prints a
value with no label, outside a condition, is the shape that debug output takes. A labelled
`echo` passes as the report of a measured figure, and one under a condition passes as a failure
diagnostic.

- Rejected: every `echo` in a test, which reports a deliberate measurement as debug output.
- Cost: labelled debug output passes, and reading holds it. A seeded `initRand` passes as
  `randomize(0)` does, because both fix the sequence.
- Verified by `suites/test_idioms.nim`, each rule by its breach and by its form.

**Other debug output gives a note, and fails no check (VIII.5).** The Architect ruled so on rule
19 of #443. A fix would change what the code prints, so knoller fixes none (`warnDebug`). The note
fails no check, as the note of a fence does. The command line and the audit print each note
beside those of fences.

- A build-time printer gives a note in any file: `expandMacros`, `dumpTree`, `dumpAstGen` and
  `dumpLisp`. So do an echo of a syntax tree, as `echo n.treeRepr`, and `debugEcho`.
- An `echo` at the top level of a library module gives a note, since it prints on each import. A
  library module lies outside `tests` and `tools` of its package. A module with an entry block,
  or one that quits at its top level, is a program, which no import runs.
- A commented-out print is no code, and passes.
- Verified by `suites/test_debugs.nim`, which quotes the build-time printer of
  `pga/multivectors.nim` at `3d9696e`. Verified by `curator/overseer/tests/suites/test_fixes.nim`
  too. Each printer gives a note in a module, a test, a script and a nimble file. A module that
  breaks no other rule exits clean with its note. A fix writes none of it, and the fix of overseer
  leaves no finding.
- Verified by hand with knoller at `44b16354` on the PGA library at `3d9696e`, 2026-11-20. A driver
  imports `knoller` and runs `warnDebug` alone on each file that
  `git ls-files '*.nim' '*.nims' '*.nimble'` lists, with a nimble file at the root of the
  library. It gives 1 report, at line 83 of `pga/multivectors.nim`, as the ruling counts.
- Verified by hand with that driver over the repository at `44b16354`, 2026-11-20. It gives no
  report. The one top-level `echo` of `pga_benchmark` stands in a program that quits.
- Cost: an echo inside a routine passes, since the text cannot tell output from debug output.
  An echo of a tree by `repr` there passes too, since `repr` prints any value.

## Skips

**Each gap of coverage shows in the run (IX.9).** The Architect ruled so on rule 17 of #443, and
ruled that no fix writes a reason. A skip gives its reason after it on its line, as STYLE.md §6
writes it. The reason may also stand on the comment line right above the skip, at its indent. It
may stand in an echo of text there too, which the run prints. Each report stays for hand, since
no text gives the reason (`checkSkips`).

- The check reads each file under `tests` of its package. The static pass of `koch check` does
  not read its reports yet. Knoller's command line and the notes of fences read them, as they
  read each check of the chain.
- A skip that is the whole body of a branch may give its reason right above the head of that
  branch. This is knoller's reading, and the ruling does not name it. On one line, as
  `when IS_CONFORMAL: skip()`, the reason above the head is the reason above the skip, and two
  lines read alike. Its cases are lines 120 to 122 and 219 to 221 of
  `tests/suites/test_picking.nim` of `pga_visualiser`, which pass.
- A placeholder test, whose code is `skip()` alone, gives its reason in a name that opens with
  `TODO:`.
- A comment that opens with `TODO` inside a test that runs names a gap that the run never shows,
  so it reports. A comment that gives the reason of a skip is no gap. A test whose body skips at
  its own level shows in the run as skipped, so it holds no gap.
- A comment that holds a placeholder of a fixer alone, as `TODO: Document.`, waits for its text. So
  it names no gap. The fixers of docs and of stages write one inside a test, for a helper, a section
  of types or a stage of that test. Verified by `suites/test_skips.nim`, over the text that each of
  these fixers writes.
- A test under a `when` with no other branch leaves the run where its condition is false, so it
  reports, once for each test. `when isMainModule:` names no configuration.
- A gate around a whole suite configures the suite, and skips no test in it, so a test under it
  passes (D3 a of #980). The read of the gates above a test ends at its suite. So a gate inside
  the suite reports, and so does a gate above a test with no suite between them.
- A test under `quote do:` is generated code, and so is a skip under it. So neither reports.
- Verified by `suites/test_skips.nim`. Its cases quote `tests/suites.nim` of the PGA library at
  `3d9696e`, and each case names its cut. Its cases of a gate around a suite and of a gate inside
  one quote `tests/suites/test_arenas_frame.nim` and `tests/suites/test_share.nim` of
  `pga_visualiser` at `16a573cc`.
- Verified by hand with knoller at `44b16354` on the PGA library at `3d9696e`, 2026-11-20. A driver
  imports `knoller` and runs `checkSkips` alone on each file that
  `git ls-files '*.nim' '*.nims' '*.nimble'` lists, with a nimble file at the root of the
  library. It gives 8 reports, as the ruling counts. They are lines 288, 308, 331, 346, 358, 371,
  380 and 432 of `tests/suites.nim`. Knoller at `1bed07fd` gives the same 8, verified by hand on
  a copy of the library at `3d9696e`, 2026-11-21.
- A gate inside a suite counts too, as over `the sampler counts a loop of PGA calls as PGA's`, in
  `tests/suites/test_share.nim` of `pga_visualiser`. That test stands under `when
  IS_SAMPLER_BUILT:`, inside `when not defined(js):`, and its report names the inner gate. The
  constant is `defined(linux) and compileOption("stacktrace")` (`src/desktop/sampler.nim:25`), so
  the test leaves the run on each other build. Verified by `suites/test_skips.nim`, for the inner
  gate.
- Cost: knoller reads the lines with a scanner, and never with a parser. A test reads from a line
  that opens with `test` and ends in `:`, and a line at its indent or shallower ends it. So a
  test on one line, as `test "a": skip()`, and a head as `test("a"):` are unread. A line of a
  string at column 0 inside a test ends its body there. A suite reads alike from a line that
  opens with `suite`, so a gate around `suite("a"):` reports each test under it.
- Cost: any comment right above a skip reads as its reason, a commented-out line of code too.

## Staging

**A routine that compile time alone runs is a member of the compile-time family, and each member
carries its own `compileTime` (STYLE.md §2).** `checkFamilies` reads the members of one module. A
member is one of these routines:

- A routine whose pragmas hold `compileTime`, or that nests in a macro, a `static:` block or a
  compile-time routine. `is_compile_time` of `declared.nim` reads it so, as `action-verb` does,
  in the same walk that reads the head of each routine (`heads`).
- A private routine whose every use lies in a member, a macro, a `static:` block or the value of
  a `const`. That is the incidental const evaluation of STYLE.md §2. The greatest such set holds,
  so two members that call each other stay members.

A routine that code outside Nim or the compiler calls by name, as one with `exportc` or
`compilerproc`, is no member (`PRAGMAS_FOREIGN`). Its uses in the module never say when it runs.
Nor do they in a module that includes a file, since that file can use each private routine. A module
that pushes such a pragma, or names it in a `{.pragma.}` of its own, reads so too. There the pragma
or the nesting alone makes a member.

- Cost: a pragma that another module names so is unread. Its routine can then read as a member.

The rule reads the uses and the module so:

- A use of a routine is a mention of its name outside its own block. A line that declares the name
  again, as a forward declaration does, is no use. It is one where it names the routine twice, as an
  overload that calls it on that line does.
- An operator has no name that a use spells. So the rule reads its uses by the mentions of the type
  of its first parameter. A mention in a `type` section, an iterator or a template defines that
  type, and is no use. Such code runs where it is used. So `==` on `Order` of `pga/cayleys.nim` is
  a member.
- The body of `quote` or `genAst` is code that a macro emits. A use there is a runtime use, and a
  routine that it declares is no member, though it nests in a macro.
- The family is staged where one routine of the module carries its own `compileTime`. A module
  where no routine carries it passes, as `pga/multivectors.nim` does.
- An iterator and a template pass, since Nim refuses `compileTime` on both. A macro runs by its
  keyword, and carries no pragma for it.
- Rejected: a family of the whole project, which reports a helper of one macro in a module that
  stages nothing else (rule 10 of #443).
- Rejected: a nested routine under the pragma of its parent, since STYLE.md §2 asks the family
  to carry the pragma "the same way".
- Cost: a field, a binding or a parameter that spells the name of a routine reads as a use. So
  it keeps the routine out of the family. That gives fewer findings, never a false one.
- Cost: a runtime use of an operator through a field, as `w.o == w.o`, names no type of it. So the
  operator reads as a member, and the fix stages a routine that runtime calls. The build fails.
- Cost: two private routines that call each other, with no use outside the pair, read as members.
  So the fix stages code that no build runs.
- Verified by `suites/test_staging.nim`, which pins each cost above.

**A member of a staged family carries no runtime pragma.** The runtime pragmas are `inline`,
`noinit`, `noinline` and `codegenDecl`. Each acts on generated code alone, and the compiler
generates no code for a compile-time routine (the Nim manual, the `compileTime` pragma). So each of
them is superstition there.

- Cost: a module that stages nothing passes. So a routine that nests in its macro or its `static:`
  block keeps its runtime pragma.

**The fix writes on the line that the pragmas stand on, else on the line that closes the
parameters (`Head.last`).** It drops each runtime pragma, and puts `compileTime` among the bare
pragmas in dictionary order, before the pragmas that take an argument (X.10). So `{.borrow.}`
becomes `{.borrow, compileTime.}`. Where the line holds no pragma block, the fix opens
`{.compileTime.}` before the `=` of the body, whatever spaces stand beside that `=`.

- The fix widens its line, so it is a widener (`## Wraps`). Off a held line it writes freely, and
  the wrapping after it lays the line out.
- The chain runs it after the idioms and before the wrapping, on a module alone. A script and a
  nimble file run in the VM alone, so no pragma there acts on generated code.
- Cost: a pragma block that spans lines is unread, so its routine stays for hand.
- Verified by `suites/test_staging.nim`. Verified by `suites/test_regressions.nim`: each snippet of
  the library with `noinit` on a compile-time routine loses it in the output of the chain.
- Verified by hand with Nim 2.4.0, 2026-11-20. An iterator or a template with the pragma gives
  `invalid pragma: compileTime`. A `when` on a static parameter in a macro gives `cannot evaluate
  at compile time`.

**A branch on what the build fixes is `when`, and never `if` (STYLE.md §3).** `checkBranches`
reports an `if` where its condition, and each `elif` of its chain, read only these:

- literals and operators, and the type after `is` or `isnot`;
- each name that a `const` binds at module level in the file;
- each local `const` above the branch in its routine;
- each constant that another module of the package exports;
- static and typedesc parameters, and placeholders, of each routine around the branch;
- `defined`, `declared`, `compileOption`, `compiles` and `sizeof`, whatever their argument;
- `len`, `high`, `low`, `ord` and `card` of a static value.

Any other name or call reads as runtime, so its chain passes.

- A runtime parameter, a loop variable, and a `let` or `var` shadow a constant of the same name,
  so that name reads as runtime. A `let` or `var` shadows from above the branch in its routine,
  or from module level. The names compare as Nim compares them.
- An `if` in the value of a `const`, a macro, a `static:` block or a compile-time routine passes,
  since it is no runtime branch. Nim 2.4.0 cannot evaluate a static parameter of a macro in
  `when`, so `if not as_unary` of `pga/operators.nim` stays.
- The fix writes `when` for `if`, and keeps each `elif` and `else`. A fix that widens a narrow line
  past `LINE_MAX` stays for hand.
- A branch that holds what its scope bounds stays for hand, since `when` opens no scope (STYLE.md
  §1, `isBound`). Such a branch declares a name, or defers an act that would then wait for the end
  of the block around it. A name inside a statement that opens a scope of its own, as `for`, never
  reaches that far, so it holds nothing back. An `elif` or an `else` takes the scope of the
  statement that it continues, so one after `when` has none (`isScope`).
- A branch that names code its template takes stays too, because that code can do both. A parameter
  takes code where its type holds `untyped` or `typed`, or where it has no type.
- A branch that names a template of the file stays too, where that template declares a name or
  defers an act. So does one that names a macro of the file (`writingCode`). A template can declare
  the name that it takes, or one with `inject`. `when` then lets that name out, so a line below the
  branch reads another value.
- Cost: a false fix, where that template stands in another module. An argument that declares a name
  in a bracket gives one too, where its parameter takes no code by its type. The build can pass, and
  the program then prints another value. The text of one file never shows it. The rule would
  otherwise leave each branch with an unknown call for hand.
- Cost: a branch that only passes such code on, as to `astToStr`, stays for hand. So does one with a
  lambda or a field that a keyword names, as `q.type`, though the fix would be right. So does a name
  that a template keeps to itself, and a name in the body of a call, as `test "a":`. That body can
  open a scope or none, and the text never says which.
- Rejected: a constant read from the case of its name. A global `let` or `var` takes that case
  too, as `IS_TALLYING` of `pga_visualiser` does, and the build fixes neither.
- Cost: a constant of a package that the run does not read, such as the library that a project
  imports, reads as runtime. So `if IS_CONFORMAL` of `pga_benchmark` passes. A missing constant
  adds no false report.
- Cost: a constant counts in each file of its package, whether the file imports its module or
  not. So a runtime name of the same spelling that a dependency gives reads as fixed by the build.
  The fix then writes a `when` that the build refuses. A parameter of a lambda does the same.
- Cost: a condition that spans lines is unread.
- Verified by `suites/test_staging.nim`.

**The caller gives the constants that the other modules of the package export.** The rule reads
one file, as each rule of knoller does. So the caller reads the constants of each module
(`constantsExported`), and passes them in (`constants`). A step of the kind `Reading` takes them,
as a placed step takes the nimble file (`## Layout of a package`).

- The command line reads them from each module of the run, by the nimble file of its package
  (`constantsPackage`).
- The audit reads them from each `.nim` file of the tree, by the nimble file of its project
  (`initContext` of `fixes.nim`). The fix and the note of a fence of each entry take those of
  its project.
- Verified by `suites/test_staging.nim`, over two modules of one package and one module alone.
  Verified by `curator/overseer/tests/suites/test_fixes.nim`, over two modules of one project.

**Verified by run, 2026-11-20, on the PGA library at `3d9696e`, with a nimble file at its root.**
A driver ran `checkFamilies` and `fixFamilies`, then `checkBranches` and `fixBranches`, each
alone, on a copy of the library, with the code of knoller at `8088d980`. `knoller --check` lists
the same lines.

- Compile-time family: 21 reports over 21 lines, and the fix writes +21 −21 lines. That is the
  diff of the page of rule 10, line for line. The check finds nothing on the fixed copy.
- Branch on what the build fixes: 3 reports over 3 lines of `tests/suites.nim`, and the fix
  writes +3 −3 lines. The check finds nothing on the fixed copy.
- Each fixed copy builds with Nim 2.4.0 and passes its suites. rga3d gives 33 OK, 0 failed and
  5 skipped, and cga3d gives 28 OK, 0 failed and 10 skipped. For the branch, rga4d, where
  `DIMENSIONS != 3` holds, gives 33 OK, 0 failed and 5 skipped.
- The driver read each project of the repository at `8088d980` as one package, by `git ls-files`
  of its `.nim` files. The projects take 18 reports of the family: `ricysoho` 14,
  `dance_ontology` 3 and `pga_benchmark` 1. They take 3 reports of the branch: `pga_benchmark` 2
  and `pga_visualiser` 1.

## Names of a package

**A rule of one file that needs the names of its package takes them from the caller
(`NamesPackage`).** Rule 8 of #443 reads the axis values and the words of the names of the
package. Rule 9 reads the aliases of the package and of its library, and rule 15 reads the calls
of each constructor. Each rule reads one file, as each rule of knoller does. So the caller reads
the package, as it reads the constants of the staging rules (`## Staging`).

- `namesPackage` reads the names from the modules of the package, and the aliases from the modules
  of its library too.
- `checkFormatting`, `checkSource` and `checkFenceHeld` take the names (`names`). Empty names
  report none, so a caller that passes none keeps these rules silent.
- The command line reads the names from the modules of the run, by the nimble file of their
  package (`namesByPackage`). The files with no nimble file above read as one package. So the
  PGA library, which holds no nimble file, reads whole where the run names its root.
- It reads the library of each package from each directory that the `nim.cfg` beside its nimble
  file adds to the search path (`modulesLibrary`). A path that holds a variable, or names no
  directory, reads none, as a library that no lock restored does.
- It writes the alias of each landmark before the chain, beside the renames and the type
  conversions. It plans each cut rename with the case rename of its declaration (`composed`).
- Cost: where the planner refuses a composed rename, its case part goes too (`composed` of
  `cuts.nim`). So a name that breaks both rules keeps the case of another kind, and the help of
  its finding says why. Verified by `suites/test_packages.nim`.
- `koch fix` passes the names of each project too, through `namesPackage` (`## Content fixes` of the
  record of `curator/overseer`). So it writes the name cut and the landmark alias, and leaves each
  constructor call for hand. The static pass of `koch check` reads none of these rules until step 4
  of #443.
- Cost: a run that names some files of a package reads the names of those files alone. Run
  knoller on `.` at the root of a project to read them all.
- Verified by `suites/test_packages.nim`, on modules of two packages in one run, and on a library
  under `nim.cfg` in a fresh tree. It holds that the check of the chain and the note of a
  fence read the names, so what the fix leaves reports.

**Verified by run, 2026-11-20, on the PGA library at `3d9696e`.** A copy of the library stood in
the index of a fresh git repository, with no commit and no nimble file. `knoller --check .` and
`knoller .` ran at its root with the code of `ea44619d` and Nim 2.4.0. A driver counted each check
on the library as given. It counted each project of the repository at `ea44619d` too, from the
`.nim` files that git lists there. The PGA projects took the copy of the library as their library.

- A diff against the copy that knoller of `0cc02bf4` fixes holds the lines of rules 8, 9 and 15
  alone. The type conversion of a global gives one line more, against knoller of `d018a6c0`.
- On the fixed copy, these rules find nothing more to fix. They leave the 3 `antiscalar` and the
  2 calls of `initElement` for hand, and `knoller --check` finds no change due.
- The fixed copy builds with Nim 2.4.0 and passes its suites. rga3d gives 33 OK, 0 failed and 5
  skipped, and cga3d gives 28 OK, 0 failed and 10 skipped.
- The driver gives the same counts on the projects at `3a6cf5e9`. At `c8a7a413`, it gives the
  counts of the page of #443 for rules 9 and 15. Rule 15 takes 42 reports there, and rule 9
  takes 3. That tree holds the call that the page cites at line 810 of `test_camera.nim`, and
  the trees above hold it at line 860.
- For rule 8, the driver gives 4 in `pga_benchmark` at `c8a7a413`, where the page gives 8. The
  cause is unmeasured.

## Landmarks

**A landmark index that a conversion writes bare becomes the alias of its type (V.8), by D1 a of
#443.** `landmarks.nim` reads each alias. An alias is a template or a routine at module level whose
body is one expression. Its one parameter is `typedesc[T]`, and it returns `T`. The module reads
the body for each type that `T` stands for. So `Grade(1)` becomes `Grade.vector`, and
`GradeAnti(1)` becomes `GradeAnti.vectorAnti`.

- The body takes its branch of `when` on the type, as `when G is GradeAnti`, and reads another
  alias through, as `I.low`. A walk longer than the count of aliases reads one of them twice, so
  that count ends a cycle. Verified by `suites/test_landmarks.nim`, through two aliases that name
  each other, and through 20 aliases in turn.
- An index is a constant: a literal, a name, or arithmetic of them (`CHARS_INDEX`). So `sample`
  of `pga_benchmark`, whose body converts `rand(-1.0..1.0)`, names no index.
- An alias that branches on the configuration names no index, as `origin` does. An alias under
  `when` exists in one configuration alone, as `infinity` does, so the fix never writes it.
- The bare form is a conversion `T(…)` whose argument, spaces aside, is the index of an alias of
  `T`. The body of the alias itself passes.
- Where two aliases name one index, the fix writes `low` or `high`, so `Grade(0)` becomes
  `Grade.low`. The Architect ruled so in D1 a of #443. By `git grep`, the library at `3d9696e`
  names these two indexes of `Grade` in 21 places, and 20 of them write `low` or `high`. V.8 cites
  `Grade.high`. Any other choice stays for hand.
- The edits apply before the chain, on the source as given, as the type conversions do. An edit on
  a fenced line or on a span that another edit writes stays for hand. So does one that would widen
  a narrow line past `LINE_MAX`, and one above the alias in the file that declares it.
- Rejected: `Basis.low` and `Basis.high` as indexes. Both are builtin, and `ord(Basis.high) + 1`
  counts the bases in other projects.
- Cost: where no alias names an index, as for `Basis.scalar.succ`, the rule is silent. A new
  alias is a choice of design.
- Cost: the fix reads no import. A module that sees the type and not its alias would fail to
  build, and the build of the fixed tree reads it. `low` and `high` would build there, because
  both are builtin, and give another index with no error. So the fix writes either in two cases
  alone (`is_apart`). A module that declares the type declares the alias too, or the file declares
  it above the index. A `from` import that takes the type alone from such a module is unread.
- A type or an index whose name a parameter or a local of the file takes stays for hand.
- Verified by `suites/test_landmarks.nim` and `suites/test_regressions.nim`.
- Verified by the run of `## Names of a package`: the aliases of the library name 9 indexes. The
  check reports 7 bare indexes over 5 lines of `tests/suites.nim`. The fix writes each alias over
  +5 −5 lines, the diff of the page of rule 9, line for line.
- In the projects of the repository at `ea44619d`, the check reports 2 in `pga_benchmark` and 1 in
  `pga_visualiser`. Verified by hand with knoller at `ea44619d`, 2026-11-20, on a copy of
  `pga_visualiser`. Its library stood at the path that its `nim.cfg` names, and the fix wrote
  `Grade.low` for `Grade(0)` at `objects.nim:139`.

## Conversion prefix

**A `to<Target>` call by dot on a compound argument becomes a prefix call (STYLE.md §5), by D1 a
of #443.** A compound argument is a group in parentheses that holds an expression with an
operator. The call takes the parentheses of the group, so `(not b.toFlags and mask).toBasis`
becomes `toBasis(not b.toFlags and mask)` (`prefixes.nim`). A group of one plain operand, or of
one literal, is no compound. A tuple is no group. Nor is the value of a `cast`, or the argument of
a call, `type(…)` included.

- The fixer runs in the chain before the needless parentheses, so `^((|𝐦).toMultivector)`
  becomes `^toMultivector(|𝐦)` in one run.
- It is the reverse of `to<Target>` subject first, which leaves a compound argument as a prefix
  call. So neither fixer undoes the other.
- `fixNested` writes the calls that nest, for this fixer, for `to<Target>` subject first and for the
  calls of generation (`nests.nim`). Each pass writes the calls whose spans hold no other call, so
  the inner call goes first, and its text carries outward.
- The count of calls bounds the passes, since each pass writes one call at least, and no rewrite
  makes a new one. So one run settles a nest of any depth. Verified by `suites/test_nests.nim`, with
  each of the three fixers, at each depth up to 20.
- A generic call, a command call and a call over lines report, and stay for hand. A move of the
  parentheses would take the argument of a command call from it: `(a + b).toX c`.
- An `@` before the group moves into the call with it, as `@(a & b).toY` becomes `toY(@(a & b))`.
- Verified by `suites/test_prefixes.nim` and `suites/test_regressions.nim`.
- Verified by hand with Nim 2.4.4, 2026-12-24, for each rule that reads operands, in two ways:
  - A grid joins 72 operands, 25 openings and 27 endings, and 19,702 of its expressions compile.
    Each one gives the same value before and after eight rules of knoller.
  - Two generators wrote 472,110 random sources that parse. After the fix, the parser reads the same
    tree in each one, but for forms that mean nothing to Nim. Such are `(if …)` as a type, an
    index on `nil`, `ref` before a condition, a command call in a pragma and `x.int c`.

**A dotted type conversion of a global becomes `T(x)`.** A global is in `SCREAMING_SNAKE_CASE`
(V.1), so it is a value, and never a type or a module. So a receiver that ends on a global of two
characters or more stays a candidate of `type-conversion`, and the semantic pass settles it. One
capital is a placeholder (V.12), and asks nothing.

- `checkConversions` passes over the conversion of a global until the static pass reads the rule
  (step 4 of #443). So `knoller` and `koch fix` write it, and `koch check` reports it in no
  project. Cost: until then, the check and the fix disagree for a global.
- Verified by `suites/test_conversions.nim`.

**A constructor that the package calls both ways reports for hand.** A constructor is an `init…`
routine that the package declares (V.3). A call takes the dot on a plain receiver, or a prefix
call on a plain first argument (`constructors.nim`). The check reports each call of the form that
fewer calls across the package take, or of both forms where they tie. No fix writes a form, since
text cannot tell whether the first argument is the subject (D1 a of #443).

- A prefix call whose first argument is compound takes neither form, since the dot cannot take it
  without parentheses. A generic call, a command call and a prefix call of no argument take
  neither form too.
- Rejected: a reading of the call forms of every routine (D1 a of #443). On the page of #443, it
  adds calls of `len`, `countSetBits` and `abs` in the library, which the library borrows or
  overloads.
- Verified by `suites/test_constructors.nim`.
- Verified by the run of `## Names of a package`: the library takes 5 reports, as the ruling
  counts. The check of compound arguments and constructors gives 4 of them. The fix writes the 2
  compound arguments and, through the type conversion, the global of `pga/algebra.nim:88`, over
  +3 −3 lines. It leaves the 2 calls of `initElement` for hand, beside 4 dotted calls.
- In the projects of the repository at `ea44619d`, the check of compound arguments and
  constructors reports 4 in `knoller` and 2 in `audit`. It reports 18 in `pga_benchmark`, 23 in
  `pga_visualiser`, 12 in `dance_ontology`, 6 in `rictadni` and 5 in `ricysoho`. The conversions
  of globals there are unmeasured.

## Fixed waits

**A fixed wait in drive code is a finding, and the caller decides which file is drive code.** The
names are `sleep` and `sleepAsync` of Nim, and `waitForTimeout` of Playwright, each with what
replaces it (`checkWaits`). The rule comes from IX.12 alone, so knoller holds the names. The
paths of drive code are a habit of one repository, so the caller gives them, and knoller holds
none.

- The chain reads fixed waits where its caller says the file is drive code (`is_drive`). It reads
  them in the checks of the source and in the note of a fence. `curator/overseer` says so of
  `tests/` and `tools/` of each project. The command line says so of no file.
- Nim names compare as the compiler compares them (`identity`), so `sleep_async` is `sleepAsync`.
  Nim source is read with comments and strings blanked.
- A caller that reads another kind passes the identifiers of each line, less those of its
  comments. Only the name of Playwright reads there, exactly, since `sleep` of TypeScript is the
  helper of a drive.
- Cost: `knoller --dry-run` alone reports no fixed wait. A repository that wants the rule runs
  knoller through a caller that names its drive code, as `koch` does.
- Verified by `suites/test_waits.nim`. Verified by `suites/test_chain.nim`: the word of the caller
  reads at any path, and no path reads without it. Verified by `suites/test_command.nim`: a fixed
  wait under `tests`, `tools` and `src/tools` passes the command line.

## Platforms

**Runners hold knoller on Linux and on Windows, and koch on Linux alone.** The Architect runs
knoller on Windows, with Nim built from source on `PATH`. So `test-windows` of `check.yml` runs the
suites of knoller on Windows, whenever a change names knoller. No runner holds macOS, so knoller
there is unverified.

- Verified on the runner, 2026-10-08: every suite of knoller passes on Windows. That includes the
  semantic pass through `cmd`, the real compiler, and checkouts under the global
  `core.autocrlf=true` of the runner.

- The command line compiles for Windows, which `nim c --os:windows --compileOnly` shows on any
  host. Before this, knoller compiled for no Windows target.
- Trap: the runner of the suites finds them by a walk at compile time, and that walk finds none
  for another target. So a cross-compile of the runner proves nothing, and a file that imports
  each suite by name stands in for it.
- Each test that skips on Windows says why. The stub compilers and toolchains are `sh` scripts,
  and `sha256sum` is no tool of Windows. So a pin served from the cache, its prover and each stub
  compiler are proven on POSIX alone.
- Cost: paths compare by case on Windows too, where the file system ignores case.

## Open questions

- Why does rule 11 make 49 routines a `func` where the ruling counts 22? `pga_visualiser` takes
  33 against 16, and `dance_ontology` 13 against 6. The tree and the compiler do not explain it
  (`## Pure routines`).
  - Depth of nesting, strict funcs over the whole build, the backend and `doAssert` each fit a
    part. They give 22 at `16a573cc`, but the page cites line 810 of `test_camera.nim`. Only
    `c8a7a413` holds that line there (`## Names of a package`), and depth gives 15 on it.
  - A second set gives 6 in `dance_ontology` with no strict funcs. A routine inside a routine
    drops `facingNote`, and `doAssert` and the backend drop six more.
  - The count of rule 17 fits the tree of the day of the ruling, and not `c8a7a413` (`## Skips`).
    So the counts of #443 may not all read one tree.
  - The 22 names of the page, or its short list, would decide it. Until one comes to light, the
    question stays open.
- Should the fast rules that ask the compiler where a file asks be expensive? That holds 1 s on
  each input, and takes these rules out of each default run. One such file takes the standard run
  of the library past 1 s (`## Classes of rules`).
