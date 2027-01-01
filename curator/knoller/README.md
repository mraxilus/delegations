# knoller

The fixers and the checks of Nim source, most of which read the text of one file alone. The fixers
of type conversions and of renames, and the rule of markers, ask the semantic pass of the compiler.
The rule of pure routines asks `nim check`, and the rule of needless parentheses asks the parser.
The checks are those that the fixers clear, and those of form, names, idioms, articles and fixed
waits that the static pass of `curator/overseer` reads.

`koch fix` runs the fixers through `curator/overseer`, which gives the words that its glossaries
admit. `overseer` imports knoller by a relative path. Knoller also runs alone, on a file or a
directory of any repository.

Authority replicated: none. The rules are those of `CONSTITUTION.md` and `STYLE.md`.

## Use

```sh
knoller [--dry-run] [--nim:path] [--form:terminal|line] [--full] [--rules:id,...] [--skip:id,...] \
  path...
```

- Each rule is fast, expensive or experimental. A run with no option of rules takes the fast rules
  alone. The expensive rules are `marker-used`, `func-pure` and `name-cut`, since each can ask the
  compiler for seconds. On the PGA library the first two do. There text refuses each cut rename
  before any call, since its new name stands in its file.
- No rule is experimental. A rule of that class gates no push, so a new rule can wait there while
  the curator projects still break it.
- The rule `sentence-lines` counts the lines of a sentence, and not its characters. It has no fix,
  so the hand splits each sentence that it reports.
- `--full` takes every rule but an experimental one. `--rules:name-case,tab` takes those rules
  alone, or adds them to `--full`. `--skip:missing-doc` takes every rule of the run but that one.
  An experimental rule runs only where `--rules` names it. Each option takes the ids of the table
  under Rules, with a comma between ids, and each can repeat.
- An id that names no rule is a usage error, and its line names the id. A rule that a run both
  takes by name and skips is a usage error too, and its line names the rule.
- An option that lacks its value, a value that an option does not take, and an unknown option are
  usage errors. Each one prints a line that names the option.
- `--help`, or `-h`, prints the usage on stdout and exits 0.
- The classes choose the default of this command line alone. `koch fix` calls knoller as a library
  and takes every rule but an experimental one. The static pass of `curator/overseer` reads the
  checks that it wires, and `koch check` runs that pass.
- A path names a file or a directory. A directory stands for the `.nim`, `.nims` and `.nimble`
  files that `git ls-files` lists under it. A file that git lists and the work tree lacks is left
  out. What git writes on stderr never reaches a path.
- A directory that gives no Nim file is a usage error. Its message says why: the directory is
  outside a git work tree, or the work tree holds no Nim file that git lists under it.
- A file with another extension is passed over beside a Nim file. A run whose paths name no Nim file
  at all is a usage error, and so is a run whose every file `atlas.lock` holds.
- A file that two paths name, as `.` and `a.nim`, is read once, and prints as the first path names
  it. Where a symbolic link names it too, the path that ends most like the path on disk names it.
  On Windows, a link reads as a file of its own.
- Knoller reads each path whole, from the directory where you run it. So a test file, a stub and
  an umbrella get the same rules from any directory. The output prints each path as you name it,
  and the files of a directory with `/`, on every platform.
- Knoller takes the folder of the nearest nimble file at or above a file as the root of its
  package. A test file lies under `tests` of that folder. The umbrella is `src/<name>.nim` beside
  `<name>.nimble`, whatever the folder is called, so a package whose `srcDir` is not `src` has no
  umbrella here. A file with no nimble file above it takes no rule of tests, stubs or umbrella.
  Neither does a file whose nearest folder with a nimble file holds more than one.
- Knoller runs on Linux and Windows, and a runner holds each. Where git checks a file out with
  CRLF that a commit turns back into LF, knoller reads LF and writes CRLF back. Git for Windows
  does so by default. CRLF that a commit keeps stays a finding.
- A stub is a file `tests/test_*.nim`, with or without a testament header. A file `t*.nim` in a
  testament category is a stub too, where a testament header opens it. That category is a folder
  directly under `tests` of the package, and the file can stand at any depth inside it. Testament
  reads a category the same way. A file there that opens with no header is a suite, and no rule of
  a stub reads it. The rules `stub-keys`, `stub-header` and `profiler-import` read a stub this way.
- Knoller writes only the files that change. With `--dry-run`, it writes no file and reports each
  change that is due.
- Where the system refuses to write one of those files, the run writes none of them. A full disk
  does so, and so does a file that you may not write. Each file is then as it was, and the run says
  why on stderr and exits 2. Where a file can hold a part of both texts all the same, a second line
  names it.
- After the fix, every check reads the text that the fixers leave. Each finding there stays for
  the hand, and fails the run. A fence keeps its lines from the fixers, and from the checks of
  layout that `koch fix` clears, with `not-over-binary`. It never keeps them from a check that the
  static pass of `koch` reads, such as width, names or idioms.
- Knoller reads no glossary, since a glossary belongs to a repository. So it runs no rule that
  needs one, and the acronym rule of V.9 stays with `koch`. The names check takes no word as exempt
  beyond the jargon of V.6. A caller such as `koch` adds the words that its glossaries list.
- Knoller reads no file as drive code, so it reports no fixed wait alone. Which files are drive
  code is a habit of a repository, so a caller such as `koch` names them. For the same reason the
  semantic pass passes no define, such as `-d:testing`. A file compiles as the configuration of
  its project compiles it.
- Knoller passes over a nimble file whose copy `atlas.lock` holds, because a rewrite would leave
  that copy stale.
- A group of needless parentheses goes only where the parser of the compiler reads the same tree
  without it. Knoller takes that compiler for each file in this order:
  1. the compiler that `--nim` names;
  2. else the compiler of the pin in the nearest nimble file at or above the directory of the
     file, written `requires "nim == <pin>"` or `requires "nim#<commit>"`;
  3. else `nim` on `PATH`.
- So each project takes its own pin with no option. That matters where two pins lex glyphs apart,
  as 2.2.12 lexes as names the glyph operators that 2.4.0 lexes as operators. `koch fix` passes the
  pin of each project too. For a file at
  the root, koch takes the pin of `curator/overseer`, and knoller takes `nim` on `PATH`.
- Knoller takes the compiler of a pin from `PATH` where that one serves it, else from
  `~/.cache/knoller/nim/<pin>/`. Else it fetches a release, or builds a commit, into that cache.
  `$KNOLLER_NIM_DIR` moves the cache, for koch too. The first run on a new pin pays the fetch, in
  seconds, or the build, in minutes, once. What a fetch prints goes to stderr, so the output below
  is all that stdout holds. On Windows, knoller fetches and builds nothing, so a pin comes from
  `PATH` or the cache there, else it prints a note.
- Where no compiler answers, knoller removes no parentheses in those files and prints one note
  that says why. A pin that no compiler serves gives that note, and so does a directory that
  holds more than one nimble file. Knoller never takes another compiler in silence.
- A type conversion `x.T` becomes `T(x)` where the semantic pass of the compiler settles it.
  Knoller asks `nimsuggest` only about a file that holds a candidate, so a clean tree costs no
  compile. The pass runs in the nearest directory that holds a nimble file, with the compiler that
  proves parentheses. A file that the pass cannot resolve keeps its conversions, and prints one
  note that says why. A toolchain with no `nimsuggest` beside its compiler, or on `PATH`,
  resolves no file, and the note names the tool. A receiver in `SCREAMING_SNAKE_CASE` is a
  global, so a value, and its conversion is a candidate too, as `FLOAT_TOLERANCE.float` is.
- A sibling can reach a private symbol through `{.all.}`. Where its own module never uses it, the
  symbol takes `{.used.}` and a comment that names the sibling (`marker-used`). An `{.all.}` that
  reaches no private symbol goes. Knoller asks `nimsuggest` where each use of each private symbol
  stands, in the entry of each file that opens its module with `{.all.}`. A suite needs no marker,
  and an import of another project is not read. An `{.all.}` goes only where its file also checks
  clean without it.
- A `proc` whose body shows no effect becomes a `func` where the compiler checks it as one under
  `strictFuncs` (`func-pure`). A lock, a wait and a signal count as effects, and so does an effect
  in a default argument. A parameter of a `ref` or `ptr` type keeps the `proc`, since another
  holder can change its object during the call. A `func` that takes one reports, and the fix
  writes `proc`. The compiler reads the file from stdin in its own directory, so nothing is
  written there.
  A file that checks clean on no backend keeps each `proc`, and prints one note that says why.
- A name in the case of another kind (V.1, V.11), or one that coins an abbreviation (V.6), is
  renamed at every use. Knoller reads each Nim file that git lists under the nearest directory
  that holds a nimble file, and writes only the files you name. A rename that would write another
  file stays as written, and its finding gives the reason as its help. Run knoller on
  `.` at the root of a project to let such a rename write every file it reaches.
- Knoller renames a name whose words break the cut of V.2 at every use too. A property leads its
  value of one letter, so `𝐦_grade` becomes `grade_𝐦`. A word glued after `anti` leads it, so
  `antibasis` becomes `basis_anti`. An axis value goes last, so `left_name` becomes `name_left`.
  An axis value is a field of a wrapper that the package declares, as `Chiral[T]` holds `left`.
  Where the name also breaks its case, one rename settles both.
- A name that holds a value in another representation leads with a name of its chain, where it
  holds one (V.2): `c_dual_flags = c.dual.toFlags`, never `flags_c`. A `to<Target>` call, a type
  conversion or `$` at the end of a chain of steps changes the representation. A step is a field
  or a call of one input, by dot or by prefix call. A chain may run over lines that open `.`.
  Where a step follows the root, the finding lists each name of the chain, since a step can make
  a new thing, as `m.grade` does. Knoller renames nothing, since the new name can need a reading.
- Each verb of generation fixes the kind of its routine (V.3). A `construct…` is a `func` or a
  `proc` that returns a value and runs at compile time. Its own `{.compileTime.}` says so, or the
  macro, `static:` block or compile-time routine that it nests in. A `define…` is a macro, and an
  `emit…` is a `func` or a `proc` that returns `NimNode`. The kind never fixes the verb, so a
  macro of another name passes. Knoller renames nothing here either.
- A landmark index that a conversion writes bare becomes the alias of its type (V.8), so
  `Grade(1)` becomes `Grade.vector`. Where two aliases name one index, knoller writes `low` or
  `high`, so `Grade(0)` becomes `Grade.low`. An alias is a template or a routine whose one
  parameter is `typedesc[T]`. Knoller reads aliases from the package and from the library under
  each `--path` of the `nim.cfg` beside its nimble file.
- A routine closes with `Of` only where its name spells a generic type (V.3). Knoller reads that
  from the words alone. The first word is `to`, `init`, `emit`, `construct` or `define`, and two
  words or more follow it, as in `toMultivectorOf`. A type closes with `Of` only where an alias of
  its instance takes its bare name, in the same file (V.13). An example is
  `Multivector = MultivectorOf[…]`. Knoller renames neither.
- A collection type takes the plural of its member (V.6). A word for its form, such as `Set`,
  closes a name only where two collection types would share it. So `MeshSet` beside a type `Mesh`
  of the same file is a finding, and `BasesSet` beside `Basis` is not. Nor is `BasesSet` beside
  `Bases = set[Basis]`, since its member is a collection itself. Knoller renames nothing here.
- A dotted call of a `define…` or `emit…` routine becomes a prefix call, with the receiver as the
  first argument (STYLE.md §5). A module path, such as `tessellate.emitObject`, stays. Knoller
  cannot rewrite four shapes in place, so each is a finding for hand. They are a receiver above
  the dot, a generic call, a command call, and arguments that open below the bracket.
- A `to<Target>` call by dot on a compound argument in parentheses becomes a prefix call
  (STYLE.md §5), so `(a + b).toX(c)` becomes `toX(a + b, c)`. A constructor `init…` that the
  package declares takes one call form. Knoller reports each call in the form that fewer calls
  across the package take, or in both forms where they tie, and writes neither form.
- Knoller reads the names of a package from its modules that the run names, by the nimble file
  of the package. Files with no nimble file above read as one package.
- Knoller has no style option. A fence, from a line `#!fix off` to a line `#!fix on`, keeps its
  lines as written. Each run prints one note for each fence, which names each rule that breaks
  inside it. So you always see what the fence keeps, and knoller writes none of it.

Each finding takes one of three groups. A finding is `auto` where a run of knoller fixes it. It
is `manual` where a person fixes it, since its rule has no fix or its fix is refused there. A `note`
asks for no fix: a fence, debug output, or a pass that could not run.

Where knoller refuses a fix, its reason is the help of the finding, so each problem prints once.
Where the new name of a rename clashes with a name that stands, the help asks for another name. No
finding then expects the name that knoller refused.

At a terminal, a run prints the findings of `auto` as rows first. Each row gives the path once for
each file, then the lines, the rule and the count. A list of lines wraps under its column. An
unsettled file comes next, then each `manual` finding and each `note` as a block, then a table and
one sentence:

```text
a.nim    :3, 9  doc-position  2 auto
         :12    missing-doc   1 auto
b/c.nim  :4     doc-outline   1 auto

b/c.nim:20:1  debug-output note

  code leaves no debug output, which nothing reads

    20 │ debugEcho x
       │ ───────────

  actual  debugEcho x

              auto  manual  note
doc-position     2       ·     ·
doc-outline      1       ·     ·
missing-doc      1       ·     ·
debug-output     ·       ·     1
────────────────────────────────
total            4       0     1

5 findings in 2 files: 4 auto, 1 note.
```

After a run that writes its fixes, each row and the sentence read `fixed` in place of `auto`. The
sentence leaves out each group that holds none, and a clean run prints `0 findings.` alone. The
sentence counts each unsettled file last, as `0 findings; 1 file unsettled.`, since such a file
fails the run.

In a pipe or a log, each line names a path, a line and a rule id, and the output is sorted in that
order. An unsettled file names its path alone. Each rewrite and each unsettled file takes one line.
Each `manual` finding comes after them, then each `note`. The last line is the sentence of the
terminal form, with no table, so it counts each group:

```text
path:line: <rule-id> fixed
path: unsettled: <message>
<each manual finding, then each note>
N findings in M files: A fixed, B manual, C notes; U files unsettled.
```

With `--dry-run`, each `fixed` reads `to fix` in a row, and `auto` in the sentence.

A finding prints through the renderer of `curator/crier`, in a form of STYLE.md §3. The terminal
form shows the line as given, and the line form takes one line for each finding. `--form:terminal`
or `--form:line` forces one form. Color shows at a terminal alone, and `NO_COLOR` set to any text or
a `TERM` of `dumb` turns it off. The location is bold, the rule is dim, `actual` is red and `expect`
green, and the label `help` is cyan. One finding reads as follows in the terminal form:

```text
a.nim:8:101  line-width

  line exceeds 100 characters

     8 │ …es are given, as product of its width and its height, in square units of pixels.
       │                                                              ────────────────────

  actual  120
  expect  at most 100

  help: break the line by hand, or put a block of fixed shape between `#!fix off` and `#!fix on`
```

Each finding gives each part that its check knows. These are the column and span of the text that
breaks its rule, the value that its rule asks for, and help. In the line form, each part stands as a
key and a quoted value, and `help` stands last. So a log keeps the help too. The finding above
reads so, with its message and its help cut here at `…`:

```text
a.nim:8:101: line-width: actual="120" expect="at most 100" message="line exceeds …" help="break …"
```

A note takes `note` after its rule, in both forms. A fence notes (`fence-held`), and so does debug
output (`debug-output`). A semantic pass that cannot run on a file notes at its path alone
(`type-conversion`, `marker-used`, `func-pure`). A compiler that proves no removal notes with no
location (`needless-parentheses`). A note gives no help, since it asks for no fix.

A file that the fixers still change after their last round stays as written, and its line reads
`unsettled` after the path alone. That line names no rule, because the fault is in the tool, and
the source breaks no rule of style there. So `koch fix` prints it as a note, with no article.

Each line number is a line of the file as given, for a finding left too. A line that the fix
inserts has no such number. So a finding there prints with the path alone, as a finding of the
whole file does, and its message gives its text. A finding left keeps its column only where the
fix keeps its line as given up to the end of its span.

The message of the note of a fence names each rule that breaks inside the fence, in the order of
the table under Rules. It gives the count and the first line of each, as in `inside them
expression-spacing breaks 2 times from line 6 and call-wrapping once at line 7`. A clean fence
reads `nothing inside breaks a rule`. The message ends with the lines that the fence keeps,
markers included. A rule that a fixer clears and a rule that a person fixes count alike.

A note changes no exit code. The exit codes are these:

- 0 for a clean run;
- 1 where a finding is left, where a file is unsettled, or where a change is due under `--dry-run`;
- 2 for a usage error, or where the system refuses to write a file.

## Rules

Each rule id is stable, so a tool can read the output. Each line names its rule by the id, and a
message names no article of a charter. A message reads `<sentence>; got <value>.`, or
`<sentence>.` where it gives no value. The renderer prints the sentence as the summary, with its
first letter in lowercase, and the value as `actual`. A caller such as `koch` adds the article of
each rule where the sentence ends, as in
``Bracket import is alphabetised (X.5); got `strutils, os`.``.

| Id | Rule |
|----|------|
| `type-conversion` | A type conversion is a prefix call, `T(x)`, and never `x.T`. |
| `marker-used` | A private symbol only a sibling uses has its marker. An `{.all.}` reaches one. |
| `func-pure` | A routine with no effect beyond its parameters is a `func`. |
| `trailing-whitespace` | A line ends in no space, tab or carriage return. |
| `file-ending` | A file ends in exactly one newline, so an empty file breaks it. |
| `line-ending` | A line holds no carriage return. No fix reaches it. |
| `tab-in-string` | A tab inside a plain string on one line is written `\t`. |
| `tab` | A line holds no tab. A fix reaches a tab in a plain string alone. |
| `line-width` | A line holds at most 100 visible characters, where a break can fix it. |
| `trailing-comment` | Two spaces stand before the marker of a trailing comment. |
| `banner-spacing` | The blank lines beside a banner follow its tier. |
| `entry-block` | An entry block holds no binding, so its body moves into `proc main`. |
| `abbreviation` | A name coins no abbreviation, and its full word stands. |
| `action-verb` | An action is an imperative verb, and a property is the bare noun. |
| `boolean-name` | A boolean opens `is_`, `as_`, `should_`, `found_` or `has_`, a predicate `is`. |
| `lookup-table` | A lookup table reads `lut_<value>_by_<key>`. |
| `name-case` | The case of a name follows its kind. |
| `member-case` | A member of an enum is `PascalCase`, as its type is. |
| `placeholder-letter` | A placeholder, or a bare `typedesc` parameter, is one capital letter. |
| `notation` | The notation of the source holds over case only for an immutable global. |
| `global-word` | A global shares no word with a type. |
| `representation-head` | A name holding a value in another representation leads with it. |
| `name-cut` | A name opens with its head: property first, `anti` after its word, axis value last. |
| `routine-suffix` | A routine closes with `Of` only where its name spells a generic type. |
| `generic-suffix` | A type closes with `Of` only where an alias of it takes its bare name. |
| `collection-name` | A collection type takes the plural of its member, not a word for its form. |
| `landmark-alias` | A landmark index stands as the alias that its type declares, never bare. |
| `article-in-comment` | A comment holds no article. |
| `comment-form` | A claim takes a capital and a period. A path, literal or name takes backticks. |
| `doc-outline` | A nuance stands two spaces past the text of its parent, and a continuation four. |
| `doc-summary` | A doc holds one summary line, whose sentence ends in a period. |
| `doc-verb` | A doc opens with a verb that states its purpose. No fix reaches it. |
| `sentence-lines` | A sentence of a comment takes at most two lines, a code string alone aside. |
| `table-alignment` | A row of ASCII alone fills the columns of its table in a comment. |
| `message-value` | A message echoes its value in backticks. |
| `interpolation-braces` | An interpolated string takes each value in braces, never by `&`. |
| `message-echo` | A message echoes each value in backticks, wherever it stands. |
| `and-with-or` | A condition that mixes `and` with `or` puts each `and` in parentheses. |
| `not-over-binary` | A `not` over a binary expression takes parentheses. No fix reaches it. |
| `needless-parentheses` | Parentheses go where the parser of the compiler reads the same tree. |
| `to-target-subject-first` | A `to<Target>` call takes its plain subject first. |
| `conversion-prefix` | A conversion of a compound is a prefix call. A constructor takes one form. |
| `generation-call` | A call of a `define…` or `emit…` routine is a prefix call. |
| `dotted-command` | A dotted call statement of one call or group argument takes command form. |
| `return-result` | A routine never ends on `return result`. |
| `bracket-import` | A bracket import is in alphabetical order. |
| `import-rank` | The standard library comes first, then packages, then local modules. |
| `import-brackets` | Adjacent imports of one directory share one bracket. |
| `module-bracket` | A bracket of one module drops its bracket. |
| `single-bindings` | Two or more single bindings share one keyword. |
| `strictfuncs` | A module carries `strictFuncs` before its imports. |
| `profiler-import` | Entry, umbrella and stub with no include import the profiler on two lines. |
| `stub-keys` | A stub leaves out `-r`, `batchable` and `joinable`. |
| `used-consumer` | A `{.used.}` carries a comment that names its consumer. No fix reaches it. |
| `push-foreign` | A `{.push.}` stands over foreign bindings alone. No fix reaches it. |
| `compile-time-family` | A compile-time family carries `compileTime`, and no runtime pragma. |
| `when-static` | A runtime branch on what the build fixes is `when`, never `if`. |
| `random-seed` | A suite that imports `std/random` seeds it. No fix reaches it. |
| `stub-header` | A stub `tests/test_*.nim` carries a testament header. No fix reaches it. |
| `debug-output` | A test labels what it prints outside a condition. Other output is a note. |
| `skip-reason` | A skip gives its reason, and a gap is a test that skips. No fix reaches it. |
| `fixed-wait` | Drive code waits on a condition or a clock, and never sleeps. No fix reaches it. |
| `unordered-list` | A list that the language leaves unordered is in alphabetical order. |
| `configuration-block` | Blocks of one configuration join. A default comes before its complement. |
| `test-blank-lines` | The blank lines beside a suite or a test follow its tier. |
| `helper-blank-lines` | A nested helper takes one blank line each side; one-line routines stack. |
| `definition-blank-lines` | Blank lines before a definition follow its kind and the kind above. |
| `doc-position` | A doc stands where its shape puts it, and its mark says whether Nim reads it. |
| `literal-default` | A parameter with a literal default states no type. |
| `expression-spacing` | A space stands only where the expression rule puts it. |
| `parameter-separators` | Commas stand between parameters, and semicolons between groups. |
| `tuple-separators` | A tuple type takes commas between its fields. |
| `signature-wrapping` | A signature wraps only where it must, or where its last separator asks. |
| `call-wrapping` | A call splits only where it must, or where its last comma asks. |
| `operator-wrapping` | A line that fits nowhere else breaks after a binary operator. |
| `continuation-indent` | Each line past its statement line takes four spaces more than it. |
| `missing-doc` | A section and a declaration outside one take a doc where VI.1 asks. |
| `comment-above` | A trailing comment that does not fit moves to its own line above. |
| `stage-comment` | A stage of three lines of code or more opens with a comment if another does. |
| `fence` | A fence closes inside the bracket, string or comment it opens in. No fix reaches it. |
| `fence-held` | A fence keeps its lines as written, and each run names what breaks inside it. |

## What a run costs

`tools/tally.nim` runs the command line whole, with the same options and paths. It gives the same
output and the same exit code. Where no exception ends the run, it then writes a table on stderr,
with a row for each stage that ran.

```sh
nim r koch fetch-deps curator/knoller       # from repository root, once: restores tallier
nim c -o:binaries/tally curator/knoller/tools/tally.nim
binaries/tally --dry-run --full curator/knoller/src
```

Three rows of that report, of nine:

```text
                  time  cores      copies     copied  blocks
read             24 ms    0.2       8,884     1.3 MB       ·
markers      16,736 ms    0.1   7,545,799   648.0 MB       ·
fixers        1,819 ms    3.4  39,823,138  2746.9 MB       ·
```

- `cores` gives the processor time of knoller over the time of the clock. A stage near 0 waits, as
  `markers` waits on the compiler. The fixers work on each core.
- `copies` and `copied` count the values that knoller copied in memory, and their bytes. The same
  files give the same counts, but for one copy more or less for each thread. So compare counts and
  not times.
- `blocks` counts the blocks of memory that knoller asked for. It needs `-d:nimAllocStats` on the
  build, and that flag can double the time of a run on four cores.
- Both counts are the least that knoller makes. The compiler writes some copies in place, and a list
  that grows in place counts no block.
- `·` marks a figure that the build cannot take. In `cores`, it marks a stage under 1 ms.
- `rest` is what no stage holds. The tool runs on Linux alone.
- `nim r` in place of the build turns each failure into exit code 1.

## Build and test

```sh
nim c -d:release -o:knoller curator/knoller/src/knoller.nim  # from root: the command line
nim r koch test curator/knoller  # this project alone: every suite, as one program
nim r koch check                 # every check a pull request runs
```

The release build holds the standard run of the PGA library at its pin under 1 s. One file that
makes a fast rule ask the compiler takes the run past 1 s. The debug build that `nim c` makes
takes near 3 s on the library (`PROVENANCE.md`, Classes of rules).

This needs the compiler that the project pins in `knoller.nimble`, and git, for the reasons that
`PROVENANCE.md`, Git, gives. To serve the pin of
another project, knoller may also need `curl`, `tar` and `sha256sum`, and a C compiler to build a
commit. `koch list-packages` names the packages that hold the first three.

## Install

Atlas gives you knoller, with every other project of this repository, and nothing to build by hand.
The root README, "Use a project in another repository", gives the two lines. Then `import knoller`
in your program, or run the command line from the clone:

```sh
nim r --hints:off deps/delegations/curator/knoller/src/knoller.nim --dry-run src
```

It checks the files that git lists, so a new file needs `git add` first. Use the compiler that
`knoller.nimble` pins. Atlas comes in the `bin` folder of that release of Nim.
Nimble does not install knoller. It builds a copy of the folder of knoller alone, and that copy
lacks crier (`PROVENANCE.md`, Package).

## Published pages

None. Knoller publishes no page.

## Status

The fixers and the checks that read one file alone live here, with the command line, and the
compiler that serves each pin. A test that also reads a check of `overseer` stays in its suites.
Unreviewed by a human.
