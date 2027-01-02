# Provenance

| Field   | Value |
|---------|-------|
| Harness | Claude Code |
| Author  | Claude |
| Date    | 2026-09-06 |
| Style   | CONSTITUTION.md and STYLE.md, followed. |
| Rules   | ef778f1bf315d854 |
| Review  | **Unreviewed.** Nothing here has been read line by line by a human. |
| Pruned  | 49360aebef674d8a04ed951bbd4dccd1d75bd76e |

Origin: built from the brief of the Architect, the constitution, the Nim style guide and the
provenance guide, all supplied by the Architect. Its shape is the direction of the Architect:
two project roots, driven by koch, with Atlas for dependencies. There is no vendored source.

The name is that of a person who watches over the work of others, as each project under `curator/`
takes one (`curator/README.md`). The word audit stays the term for one run of every check (#1565).

This file describes the checker as it is. The log holds how each part came to be (Article
XI.2), and the `Pruned` row names the commit before the last prune. A trap that a later curator
would otherwise find again sits beside the decision that carries it.

## Build glue

**One compiled program, `koch.nim` at the root, as the repository of Nim itself builds.** It
holds dispatch only. Every check is a library module here, and is tested here. A project that
needs more subcommands carries its own build script, `tools/build.nim`, which `koch check-types`,
`koch drive` and `koch list-packages` reach through.

- Rejected: make, which is a second toolchain with recipe tabs and untested glue.
- Rejected: NimScript `config.nims` tasks. They run in the VM of the compiler on a subset of
  the standard library, and load on every compile in the tree. They can shadow compiler
  commands such as `check`, and they cannot be unit-tested.
- Rejected: nimble tasks, which need nimble as a runner.
- Cost: one bootstrap compile for each checkout, and `koch` is a code file outside any
  project. The warm cost of the static pass is in Figures.
- `koch.nims` keeps the cache of the build inside the checkout, and its header gives the choice. The
  default cache of Nim is one folder for every checkout. So two builds at once write the same
  objects, and one link failed on 2026-12-21. Verified by `suites/test_merge.nim`. Cost: a hook that
  builds while `nim r koch` builds in the same checkout can still meet it.
- **`koch.nims` optimises koch for a delegate, and leaves the runner the plain build** (#1953). A
  delegate runs one build many times. The runner builds koch cold in each job, and runs a few short
  subcommands of it there. The figures are in Figures. Verified by `suites/test_merge.nim`, which
  reads what Nim defines for each.
  - Rejected: `-O3`, which Nim takes by default. It gains 0.4 s of the static pass. It takes
    4 s more of a build after a change of the hooks, and 8 s more of a cold one.
  - Cost: a crash of the optimised koch names no line. `nim r -d:debug koch <subcommand>` runs the
    plain build, which names each one. Both builds share one cache, so that run compiles koch anew,
    and the next build does so too.
  - Cost: the plain build stops a recursion at 2,000 calls and says so. The optimised koch has no
    such bound, so a file with 10,000 nested parentheses ends it by a segmentation fault. It passes
    6,000 (by hand, 2026-12-27).
  - Cost: `nim r` compares its command line and its configuration, and never the environment. So
    `CI` set in a checkout that holds an optimised build runs that build. The runner has fresh
    checkouts, so no job meets this.

**Each subcommand names its action and its object.** `check` runs every check that a pull request
runs, and each `check-<object>` runs one of them. The other subcommands act (`test`, `drive`,
`head`, `fix`, `fetch-deps`, `fetch-assets`, `stamp`) or print (`list-packages`, `list-projects`). A
CI job carries the name of the subcommand that it runs, so a red job names the command to run
locally. `./koch` alone prints every subcommand and option with its effect.

- Every subcommand that takes projects reads the one named, else `--recent`, else `--all`, else the
  projects whose code changed. One rule serves all of them. `check-costs` alone refuses `--recent`,
  since it compares each project with its base, and a window of a week has no base.
- The base is the one given, else the environment variable `BASE`, else `origin/main` (`baseNamed`).
  An empty `BASE` counts as none, since the weekly run has no push before it (#2125).
- A subcommand refuses an option or an argument that it does not read, with usage and exit 2. So a
  typo never passes as an input that nothing reads. A line above the usage names what is refused
  and why (`command.nim`). Verified by `suites/test_command.nim`, which sets each option beside
  each other one.
- Rejected: the parser of options inside `koch.nim`, where no suite reaches it.
- Rejected: a subcommand and its object as two words, such as `koch check files`. That puts a second
  dispatch inside the first, and makes the project the third argument.
- Rejected: `lint` for `check-files`, because the glossary avoids that word for Audit.
- Cost: the required checks carry the names of subcommands. So a rename of a checking subcommand is
  also a change that the Architect makes to branch protection.
- Verified by hand, 2026-09-24: `koch check-scope contributor/x`, `koch stamp --drive` and
  `koch check-commits --all` each print usage and exit 2.

## Enumeration

**Git decides what the tree is.** `tree.nim` lists `git ls-files -z --cached --others
--exclude-standard`. It drops the paths absent from disk, and reads content only for registered
kinds. Git runs as a direct process with an argument list, and never through a shell.

**The two streams are read apart.** Git writes a warning to stderr and ends it in a newline,
while the fields it is asked for end in NUL. One stream that carries both leaves the warning
glued to the first field, because the split never cuts at a newline.

`git diff base...HEAD` warns whenever a branch and its base share two merge bases. That is
ordinary: a branch merges `main`, and `main` later takes another branch that merged it
elsewhere. A glued field then opens with `warning:` rather than with a path. The scope check
then reads a file of the branch as outside its own scope. `ls-files` and `log` warn on their
own occasions, so every caller of `fieldsGit` reads the two streams apart.

Stderr is kept rather than dropped, because it is where git says why it failed, and the
`IOError` carries it. Both pipes are drained before the exit is waited on, since a child blocks
where one fills while the other is read.

`fieldsGit` runs git through `runGit` of knoller, which the command line of knoller lists a
directory with too. So the two streams part in one place. The umbrella of knoller exports none of
its command line, so `tree.nim` imports `command.nim` of knoller for this one procedure.

- Rejected: `execCmdEx`, which reads by line, appends a newline to NUL-separated output, and
  joins stderr to stdout.
- Cost: no warning of git is reported anywhere. Git writes it for a person to read, and this
  check reads no person's stream.
- Cost: git must be on `PATH`.
- Verified by `suites/test_tree.nim` on a throwaway repository: an ignored `bin/` is absent, an
  untracked file is present, and a rename shows as its destination alone. On one built with two
  merge bases, no field holds the warning and every field is a path. A second case holds that the
  `IOError` still carries git's own reason.

## File kinds

**An allow-list of kinds is the registry, and an unregistered kind is a finding.** `kinds.nim`
maps a basename or an extension to a comment syntax, and to whether prose is checked. Its
header table is a derived view of `LUT_RULE_BY_KIND`. Nimble files and NimScript read as Nim, and
cfg files as hash comments. `atlas.config` and `atlas.lock` read as JSON, by basename. Markdown
is prose rather than comment, so articles pass while the form rules still apply.

Html and Svg carry hand-written pages, which the layout check confines to `pages/` or
`mockups/`. Generated markup is one long line, and fails width on its own.

- Rejected: a Makefile kind. The registry admits no second build subcommand, so no recipe tab is
  exempt, and any tab is a finding.
- Rejected: content sniffing, which lets an unknown kind in silently.
- Cost: matching is by basename or extension only, so `nimble.paths` or `.mk` is unread.
- Verified by `suites/test_kinds.nim`, which reads the header table from the source and holds each
  row to the registry. Every match classifies at the root and in a folder, and the Syntax,
  Prose and Gate cells equal the rule of the kind. It also covers the last extension of
  `koch.nim.cfg`, and a set of unregistered names. `test_layout.nim` yields one finding on
  `data.csv`, which names `curator/overseer/src/kinds.nim`.

**A print file is the one binary that the repository holds, and `prints.nim` holds it to its
terms**, as the Architect ruled (#2123D1 a). A person prints a `.3mf` with no program of the
repository at hand, and on trust. So a program of the project has the name of the file, a suite
names it, and it takes 1 MB at most. `GUIDE.md`, How to keep a print file, gives the steps.

- `readTree` gives a binary its size and no content, since each check of the tree reads content as
  text. So no check of form, of characters or of citations meets its bytes.
- Rejected: a file that a release serves, since a delegate cannot make a release. Rejected: a print
  file with no program, since nothing then shows that it lags.
- Cost: koch reads the name of the file in a suite, and never whether the suite compares bytes. A
  curator reads that in the pull request.
- Cost: each version of a plate of 0.35 MB stays in the history for good.
- Verified by `suites/test_prints.nim`, for each term broken alone, and both sides of the limit.
  Verified by `suites/test_tree.nim` for the size, and by `suites/test_overseer.nim`: the whole pass
  reports the terms of a print file and nothing else.

**A kind whose language has a style guide is the only kind that `koch fix` writes.** The `Guide`
column of the table is `RuleKind.has_guide`. STYLE.md is the guide of Nim, so Nim, NimScript and
nimble carry it, and they are the kinds that read as Nim syntax. No other language has a guide.

- Verified by `suites/test_kinds.nim`: the column equals the registry, and the guide marks the
  kinds of Nim syntax and no other kind.

**A gated kind argues for itself in its header, and the gate is checked rather than trusted.**
`Cpp`, `C` and Kotlin join TypeScript as languages admitted only where Nim cannot serve. `.hpp`
reads as C++ and `.h` as C, because the name alone cannot tell them apart. `justification.nim`
demands `not Nim because <reason>` in the opening comment run. A gap of one line is allowed,
so an include guard above the block, and a blank line inside it, both keep the run whole.

- Rejected: the gate as a sentence in `CONTRIBUTOR.md` alone. No check reads that sentence, so
  a second gated language would sit under no gate at all.
- Rejected: the marker anywhere in the file, which admits an argument buried at line 900.
  Rejected: the marker on line 1 exactly, which forbids `#pragma once`. Rejected: a separate
  register of justified files, which is a second place for truth to drift from.
- Cost: the check proves that a justification exists where a reader will meet it, and never
  that it is true. A curator still weighs the claim.
- Cost: the one-line gap can reach a comment on the first line of code. That is deliberate,
  because the alternative is a finding on a correct header.
- Verified by `suites/test_justification.nim` and `test_kinds.nim`. Verified by hand over real
  files, 2026-09-06. An unjustified `shim.cpp` and an unjustified `glue.ts` each yield one finding
  at line 1. Each falls silent once the phrase is added.

**Shell is gated as well, and the layout check holds it to `.claude/` and `.githooks/`.** It is
the hook glue of the curator: the command that Claude Code runs, and the scripts that git runs
as hooks. It never enters a project, by the ruling of the Architect (CONTRIBUTOR.md, The
language is Nim). Verified by `suites/test_layout.nim`.

**Kotlin and Swift are the languages of a phone app, each for the classes that the system itself
calls**, as the Architect ruled on #2112. Android starts an app through a class that the app writes,
and answers through others, as for a device that Bluetooth finds. The compiler of Nim writes no such
class. `.kt` has its row, and it is gated as TypeScript is. Every other part of an app stays Nim, as
the page that it shows and the manifest that its build writes.

- `.swift` has no row until an iPhone app starts, since no file needs one before.
- Rejected: a rule for each system that calls classes of its own language. The Architect named these
  two alone.
- Rejected: Java, which needs no compiler beside the one of a Java kit. The Architect ruled for
  Kotlin.
- Rejected: Nim that writes the class files itself, which nobody can read as source.
- Unchecked: that a file of Kotlin holds only classes that Android calls. A curator reads that.

**Protocol Buffers is admitted by rule, and not by gate.** Its schema is the form of data that
one program writes and another reads, as the Architect ruled on #761. No Nim serves a schema
that both Nim and a page read, so no header argues for it. A schema takes the `//` syntax. A
record in text format takes `#` at line start or after whitespace, outside quotes, as YAML does.
Verified by `suites/test_kinds.nim`, which holds both rows, and by `suites/test_comments.nim`.

- Cost: text format also opens a comment at a `#` that follows a value with no space. The
  scanner reads that `#` as text, so that comment goes unchecked.

## Comment extraction

**A hand-written scanner for each comment syntax, and one accumulator for each line.**

- Nim: line, doc and nesting block comments, plain, triple and generalized raw strings, char
  literals, and numeric suffix quotes.
- Configuration: `#`, unless `\#`.
- YAML and protobuf text format: `#` at line start, or after whitespace, outside quotes. Inside
  double quotes, a backslash escapes the next character, as both formats read it.
- Ignore files: a leading `#` only.
- C, C++ and protobuf schemas: `//`, `/* */`, strings and characters, and doc stars stripped. A
  quote inside a number of C++ parts its digits.
- TypeScript: the same comments and strings. A template `${}` holds code again, and a regex literal
  hides its quotes and slashes. A slash opens such a literal only where no value stands before it,
  and only where the literal closes on its line.
- Kotlin: the same comments, where blocks nest. `"""` opens a raw string, each string holds
  templates, and backticks quote a name. It has no regex literal.
- Markup: `<!-- -->`, which may span lines.

Whitespace runs collapse, so texts compare stably.

- Rejected: real parsers, which cost dependencies for a question that needs no syntax tree.
- Cost: the slash after a `}` of TypeScript opens a regex literal, though it can divide an object.
  That misread ends with its line, unless the literal hides the opener of a block comment.
- Cost: a raw string of C++, `R"(…)"`, reads as a plain one, so a quote inside it ends it.
- Cost: the markup scanner reads `<!-- -->` only, so comments inside `<script>` and `<style>`
  stay unread. Markup inside a Nim string has the same blind spot.
- Cost: no escape counts inside single quotes, as in YAML, so `\'` ends a protobuf text string.
- Verified by `suites/test_comments.nim` across the syntaxes, including the testament header string,
  markup comments that span lines, and a quote escaped inside double quotes.

## Prose

**The prose check reads each comment of each kind, and knoller finds the articles in it.** Nim
source takes the check of knoller whole, which reads its comments as the fixer of articles does. The
comments of every other kind go to that same check, so each kind reports in the same words and cites
VI.5. The rule, its data and its fixer are in the record of knoller, under Articles.

**In Nim, the check also reads each doc, claim and sentence.** Rules `doc verb` and `doc summary`
hold the doc (VI.1), `comment form` the claim (VI.10), and `sentence lines` the sentence (VI.2). The
last three skip fenced lines, as `koch fix` does, and run in the static pass before step 4 of #443.
The outline of a doc (VI.2) waits for that step. A project of its own prose takes backticks alone.
Where fix cannot read a fence, the check reports the fence instead.

- Verified by `suites/test_prose.nim`: a line that holds an article is reported in Nim, in cfg and
  in TypeScript. So is a doc of Nim that opens with a noun, and each finding cites its rule. A
  claim with no period, a summary that runs on and a sentence of three lines are reported too,
  off fenced lines. So is a fence that fix cannot read, in their place. A sentence of two lines
  and more than 100 characters passes.

## English

**Some rules of ASD-STE100 are mechanical, and the rest hold by reading.** A sentence holds at
most 25 words, and a paragraph at most 6 sentences. `REPLACEMENTS` is a short table of words,
each with one approved replacement. The dictionary of about 900 words belongs to ASD, so no
check can hold all of it. `GUIDE.md` carries the working subset of the other rules.

**The governed set is half data and half derivation.** `PATHS_ENGLISH` holds every root
Markdown document except `LICENSE.md`, and the issue and pull request templates.
`DIRECTORIES_CHARTER` adds each Markdown file of charter text that other repositories copy, where
no check runs (D3 a of #1238). No rule can derive those. Everything else comes from the layout:
the README of each project root and of each registered domain, and each record directly inside a
project directory. Any other file stays outside the set, as a file below a project directory does.

**The derived half needs no row that somebody must remember.** A list with one row for each
record goes one row short at the next project. The records of that project then go unread, and
the audit stays green over prose it never read. The derivation answers from the path, so the
next project is governed from its first line.

**The records of a project that keeps its own prose stay outside the set.** Its entry names the
suite that holds them, and the audit demands that suite (`## Prose in its own language`).

**A widening measures its findings before the change, so that each review-finding issue can
quote them.** They are held for each project that the branch does not own, as duty 3 says. A
widening costs one finding for every line of prose written between a rewrite and the widening
that follows it. So a widening is taken while it is cheap.

**A quotation is skipped whole.** Quoted text comes from outside this repository, and a
delegate may not rewrite it, so a finding on it could never be fixed. Such a quote can pass 25
words, as the acknowledgement that the NASA Exoplanet Archive asks a record to quote word for word.

- Rejected: an allowlist of exact sentences, the grandfathering that curator duty 3 forbids.
- Cost: the worked example inside the quotation in `GUIDE.md` goes unchecked. It holds by
  reading, as the rest of the guide does.
- Cost: a sentence ends at a stop after a letter, a digit or a closing bracket. A stop after a
  degree sign or a superscript does not end one. Two sentences then read as one, and the finding
  that follows is a long sentence rather than a missed one.
- Verified by `suites/test_english.nim`: each finding kind, the sentence-end cases and the block
  split. It also covers the collapsed span, the skipped quotation, and a path outside the set.
  That path is `gaps.md`, which a generator writes and no delegate may rewrite by hand.
- Verified by `suites/test_english.nim`: the derived arms. A project and a domain that do not exist
  yet are governed. A domain outside the registry is not, and neither is a README below a project
  directory. That arm has its own assertion, because `## Open questions` holds its widening. One
  more assertion holds that a derived path is read, and not merely listed.
- Verified by `suites/test_english.nim`: each Markdown file that `FILES_ROOT` allows is governed,
  except `LICENSE.md`. So a root document that `PATHS_ENGLISH` lacks fails the suite, as the entry
  file would, which each harness reads first.
- Cost: a new directory of charter text joins `DIRECTORIES_CHARTER` by hand. Verified by
  `suites/test_english.nim`: each Markdown file below it is governed, a style not yet written too.

**A word that a glossary defines passes as its term, in each form, as #1149 rules.** The guide puts
the word of the glossary first. So a project keeps its own term where the table names the same word,
as `dance_ontology` keeps `Mend`. The audit hands each file the terms of the root glossary and of
the glossary at the root of its project (`termsPath`). The `body` hook and the stop hook read those
of the project that the branch names (`termsBranch`).

- Rejected: the project of the issue that a post lands on, since a hook knows the branch alone.
- Cost: a form is the term with an ending of plural, past or `-ing`, so an irregular form takes a
  finding. A term passes in each sense, so reading holds the general sense in that project.
- Verified by `suites/test_english.nim`, `test_glossary.nim`, `test_hooks.nim` and
  `test_overseer.nim`: each form, each reader, and each glossary, of the root or of a project.

## Prose in its own language

**A project of `bangu` that the Architect approves keeps its records and its comments in its own
language.** `PROJECTS_PROSE_OWN` in `prose_own.nim` names each such project, as ruling D4 a of #818
approves `ricyso'o`. `rictaigau` takes the editor out of that project, so the same ruling covers it
(#1643D1).

The English check reads none of the three records of such a project. The plan reads each one as
code, save a change of its stamp rows alone. Every other check reads the project. Of its comments,
the prose check reads backticks alone (`## Prose`), and `koch fix` drops no article there
(`fixes.nim`). Reading alone holds their capitals and periods, which follow their own language
(VI.10, ruling D1 a on #817).

**A record or a comment in another language breaks a rule of English with no fault of its own.**
In lojban, `a` joins two names as "or" does. So the check reads `# la .alis. a la .bob. cu klama`
as a comment that holds an article, and the fixer deletes `a`, which changes what the comment
says. Lojban closes no sentence with a stop, so a paragraph of lojban reads as one long sentence.
A capital marks stress in lojban (CLL 3.9), and a period marks a pause (CLL 3.3). So a capital
that opens a comment can change how the parser of `ricyso'o` reads the first word.

**Each entry names its project, the issue of its approval, and the suite that holds its prose.**
Such a suite reads the prose of its project in its own language, where no rule of English can.
The audit demands the suite of each entry. A change to a record of a listed project runs its suites,
so a record that breaks a suite of its project never merges unseen.

- Rejected: a switch in each entry that says whether the audit demands its suite. It had to turn by
  hand once the suite stood. So the merge that added a suite broke a suite here, on `main`, and no
  run showed it.
- Cost: an entry that comes before its project holds the suite is a finding of that project. So is a
  suite that takes a new name, until its entry follows.

**A change of the `Rules` row alone of a listed project runs none of its suites.** The
curator chose so on #1492 (D1 a, a fact). That suite reads no table, so such a change reaches
nothing that the suite reads. The plan takes a row as a stamp only where its value is 16
lowercase hex digits on each side, as `stamp` writes them.

**A static assertion holds each entry to a project directly under `contributor/bangu/`.**
Language is the subject of that domain alone, so an entry outside it fails the build. The audit
reports an entry whose project the tree lacks at `prose_own.nim`, since the entry is what to
change. It reports a suite that the tree lacks at that suite, inside the project. So a branch of
that project clears it, as duty 3 says.

**Knoller holds no list, since a policy of this repository has no place in a tool that runs on
any.** For a file of a listed project, `koch fix` and each note of a fence pass knoller
`should_drop_articles` and `should_read_sentences` false. The first drops the verb of a doc too. By
the second, the outline reads indent alone (D3 a on #1235). The static pass reads no outline there.

- Rejected: the list in knoller, a tool for any repository, so it would hold a policy of this one.
- Rejected: a list of directories with no suite. The prose of each such project then has no reader.
- Cost: the bare `knoller` command knows no list, so it deletes `a` of lojban and reads its
  outline as English. A delegate of a listed project runs `koch fix`, not `knoller` alone.
- Cost: an entry that demands no suite gives no finding where the tree lacks its suite. So an
  entry demands its suite once its project holds one.
- Measured on 2026-12-18 by `koch check` at `311596950`, which re-stamps each record, on the
  container of the curator (4 cores, 15 GB). The suite of `ricyso'o` took 190 s, and its driven
  check about 8 min, of 14 min in all.
- Rejected: the suites and the driven check of a listed project on each re-stamp. That is the
  run measured above, for a change that no suite reads.
- Rejected: its suites alone on each re-stamp. That keeps 190 s on a change that the suite cannot
  see.
- Cost: the plan reads the patch of each changed record of a listed project, with one call of git
  for each. A suite of that project that came to read its table would miss a change of stamp. The
  static pass still checks each stamp.
- The fixture tree holds each listed project, as it holds each domain. So an entry added to the
  list adds a project to that tree, and each assertion on its projects reads the list too.
- Verified by `suites/test_prose_own.nim`: a path inside the listed project keeps its own prose, at
  any depth. A longer name, the domain index and the bare folder do not. An entry whose project the
  tree lacks, and a suite that an entry demands and the tree lacks, are findings at their place.
  Each entry whose project holds its suite demands it, and a suite of the same name in another
  project leaves the demand unmet.
- Verified by `suites/test_english.nim` and `suites/test_overseer.nim`: a paragraph of lojban in a
  record of the listed project gives no finding of English. In `rictadni` it gives one. A
  record that lacks its header table or a field, or a glossary that lacks a heading, still fails.
- Verified by `suites/test_prose.nim`, `suites/test_fixes.nim` and `suites/test_overseer.nim`: the
  comment of lojban passes in Nim, cfg and TypeScript, and `koch fix` keeps its `a` and its outline.
  The note of a fence counts neither, and the same source elsewhere keeps each finding and fix.
- Verified by `suites/test_plan.nim`: each record of the listed project selects it, and an
  importer of that project reads no record. For each record of each listed project, on real
  branches, a change of its stamp rows alone selects nothing. A change of its prose, alone or beside
  them, selects it. A patch of another field, of a third cell, of a value that is no stamp or of no
  line selects it too. In a real repository, the window of `--recent` skips a re-stamp of each
  listed project, and selects each once its prose changes. So an entry that the list gains later
  is tested with no edit.
- Verified by `suites/test_overseer.nim`: the static pass reports an entry whose project is gone.

## Form

**Width is counted in visible characters, as `width` of knoller counts them. Any tab, any CR,
and any ending but exactly one newline is a finding.** An over-long line passes only where a
break cannot fix it. Its longest whitespace-free token, with the indent of the line, already
overruns. That token is within `TOKEN_MAX` (400 visible characters), and the rest fits once it is
removed. A font URL has no whitespace to break at, prose always does, and minified markup is one
run far past the bound.

**Knoller holds these rules, and the audit runs them on every kind.** They read text alone, so
knoller holds one copy of them (`checkForm` there), and its record gives them under Form. The
audit keeps the exemptions from width that name files of this repository. They are `LICENSE.md`,
each `atlas.lock` and each file of a log of claims (`isLog` of knower). Such a file keeps one row to
a line. Each finding prints its article where its sentence ends, as `Line holds tab (X.1).` does.

- Each `atlas.lock` takes no width rule, as the Architect ruled (D1 a of #821). Atlas copies each
  line of the nimble file into the lock as a JSON string, behind six spaces, with each quote
  escaped. So a line of the lock runs nine runes past its source, and one more for each quote.
  The nimble file holds its own lines to the width, so the lock adds no line that escapes it.

- Rejected: a copy for Nim in knoller beside a copy for each other kind here. The rule would stand
  twice, and the two copies would drift.
- Verified by `suites/test_form.nim`: each message prints as koch prints it, in Nim, Markdown,
  YAML, HTML, SVG and cfg. `LICENSE.md`, each `atlas.lock` and each file of a log of claims take no
  width rule. A file whose name only ends in `claims.txtpb` or `atlas.lock` still does.

**The static pass holds X.2 exactly, as knoller reads it and `koch fix` writes it.** Lines split
on LF only, so a CR survives. The syntax of a Nim banner marks its tier: `#[ Title ]#` is the
first tier, and `#[[ Title ]]#` is the second. A first tier takes three blank lines before it, a
second tier two, and either one after. A second tier that follows its parent at once keeps its
own two. The audit runs `checkBanners` of knoller on each kind of Nim syntax.

- X.2 gives no count for a banner that opens the file, or for a run that ends the file. It
  gives none between two banners either, unless they are a parent and its child.
- Rejected: a lenient check beside the exact one, which takes two blank lines before every banner,
  so the rule stands twice.
- Verified by `suites/test_form.nim`: each count of the exact check reads through the static pass
  in `.nim`, `.nims` and `.nimble`, and cfg reads none. A banner at either end of a file, and a
  banner beside a banner, pass.

**`checkForm` also calls `checkAlignment` of knoller on each kind of Nim syntax (I.4).** It reports
each row of ASCII alone that does not fill the columns of its comment table. The record of knoller
gives the rule, under Comment tables.

- Banners and tables are read off fenced lines, as the command line of knoller reads them, since no
  fixer writes inside a fence. A fence costs a read of the tokens, so a file whose source gives no
  finding skips that read.
- Verified by `suites/test_form.nim`: a banner and a table inside a fence pass, and the same ones
  after the fence do not.

- Rejected: an exemption for URLs by pattern, which guesses at intent. Rejected: an exemption
  for any single-token line, which admits machine output of any length. Rejected:
  `splitLines`, which swallows CRLF.
- Cost: a long identifier gets the same exemption that a URL does, because neither one breaks
  at whitespace. `LICENSE.md` is width-exempt, so third-party text stays verbatim.
- Assumed, and not checked: a two-space indent.
- Verified by `suites/test_form.nim`: 100 runes pass, and 101 breakable runes fail. A 202-character
  fonts link passes, while 207 of prose and 400 of minified markup do not. A tab in Nim and in cfg
  fails, and every ending case is covered.
- Verified by hand on real pages, 2026-09-05: hand-written markup and a fonts link whose
  longest token is 179 runes audit clean. A generated drawing of 1,407 characters does not.

**A generated npm lockfile passes the width rule.** Verified by hand with npm 12, 2026-09-06: a
`package-lock.json` of 93 lines, longest 117 runes, audits with 0 findings. Each long line holds
one `sha512-` digest of 95 runes, and fits without it, so the rule passes any such lockfile.

**The static pass reads no gap of a trailing comment yet.** The check and its fixer are in the
record of knoller, under Form. Only Nim syntax is read, so a trailing comment in TypeScript, C,
C++, YAML, cfg or shell stays unread until each kind has a scanner. Verified by
`suites/test_form.nim`: `checkForm` reports no gap.

## Layout

**Two project roots. Each holds README.md and folders only, and every folder is checked at its
depth.** A project is `curator/<project>` or `contributor/<domain>/<project>`. It must hold
README.md, PROVENANCE.md, GLOSSARY.md, exactly one nimble file named after the folder, and at
least one file under `tests/`. A nimble file that requires packages demands `atlas.lock`.

The root README carries one row for each domain, equal to `DOMAINS`. Each root README opens
with its folder name. Each domain README opens with the domain name, and holds the theme line.
A committed page sits under `pages/`, which is what the project stands behind, or under
`mockups/`, which is an exploration kept for reference. The directory declares which one, and
nothing is inferred from content.

An unknown root directory, a stray file in a root or domain folder, and an unregistered domain
are findings, and are never skipped. `.claude` and `.githooks` are root directories beside
`.github`, unchecked inside. The hooks, the permission rules, the skills and the templates of
subagents live in the first, and git's own hooks in the second.

- Rejected: an early return under `curator/`, which drops an unknown head in silence, so a
  misplaced project leaves the audit.
- Rejected: domain READMEs that list projects, which forces a contributor to edit outside their
  scope. Rejected: a theme line for root READMEs, which is a fabricated authority. Rejected: an
  inference of mock-up from generated, which makes the distinction an accident of formatting.
- Cost: empty directories are invisible to git, so `tests/` must hold a file.
- No tracked path lies under `build/`, `dependencies/` or `node_modules/` at any depth (XI.3).
  The ignore file keeps them out, so this catches a forced add. A file that only bears such a
  name, such as `dependencies.nim`, is no directory and passes.
- Verified by `suites/test_layout.nim` over a fixture tree that the tests build. The project list is
  pinned, and the unknown-domain case asserts both the finding and the unchanged list.
  `test_overseer.nim` proves that fixture clean under every static check.

**The entry file stands at the root, and `CLAUDE.md` imports it on a line of its own, outside
code.** `AGENTS.md` is the file that each harness reads first, so its absence is a finding.
Claude Code loads no import inside code, and this repository writes each path in backticks. So
an import in a code span would load nothing, and only a check would see it. The check reads the
line `@AGENTS.md` whole, outside fences, so an import indented as Markdown code counts as none.
A suite alone cannot hold it, because a change to `CLAUDE.md` alone selects no suite.

- Assumed: Claude Code loads no import inside code. Its documentation said so when read on
  2026-11-15: import parsing skips code spans and fenced code blocks.
- A tree without `CLAUDE.md` passes. Assumed: Claude Code then reads `AGENTS.md` itself, as its
  documentation said when read on 2026-11-14. It still advises the import, which loads once.
- Verified by `suites/test_layout.nim`: an import that is missing, of another file, in a code span,
  in a fence and indented. Also an entry file that is missing, with `CLAUDE.md` and without it.

**Only one check reads substance, and it reads a narrow slice.** `checkCitations` reads each claim
of a `PROVENANCE.md` that opens `Verified by`, and resolves each backticked `.nim` file of its list.
A name stands in the `tests/` of the project, or in their `suites/`. A test of another project takes
its path from the root, since two projects can share the name of a suite. The split of verified from
assumed claims is the most valuable property of a provenance file. Without the check, a renamed
suite leaves a citation that points at nothing.

- A path from the root names a file `test_*.nim` under a folder `tests/`, so a source file never
  passes for a test.
- Rejected: a match of the claim against what the test asserts, which no checker can do.
  Rejected: a flag on every backticked span, which would catch a command such as
  ``atlas changed``; the `.nim` ending is the guard.
- Cost: a list ends at a blank line, or at the first word that `WORDS_CITATION` lacks. So a test
  cited past one is unread, unless a second `Verified by` opens its own list.
- Cost, the honest limit: a delegate can cite a real test beside a claim that it does not
  make. That gap closes by reading.
- Verified by `suites/test_provenance.nim`. A citation renamed to an absent file, to a source file,
  or to the bare name of a test of another project reports one finding. `koch check-files` resolves
  every citation on each run.

**A project that keeps a page under `pages/` names an enum `Language` in its code**
(`checkLanguages`). The table of shown words takes that enum as an index (Article XIII.1), so a
page with no such enum lacks that index. The name can stand in any Nim file outside `tests/`, since
a project can take the enum of another one. It counts in code alone, as `codeOnly` of knoller gives
it. Strings of the `bangu` projects name the Logical Language Group, and would else pass them.

- Each project with such a page names it, over the tree of 2026-12-28.
- Rejected: a check of each literal that code gives to a page. A trial script found 41 of them. 27
  were shown words of dance_ontology, whose own issue names them (#1689), and 14 were none. So the
  check would find nothing new, and ask for 14 exemptions.
- Cost: an enum that indexes no table passes, and so does a word that stands beside the table. Seven
  projects find such a word by their drive or their suite. Each reads its page in a second language,
  or in a false one (XIII.9). Dance_ontology has none of these. Nor has overseer, whose page of the
  repository holds four texts of its own.
- Cost: a window passes, and so does a page that a program writes whole, with no file under
  `pages/`. A page that shows no word would need the enum too, and none stands today.
- Verified by `suites/test_layout.nim`.

## Provenance stamp

**FNV-1a 64-bit over CONSTITUTION.md, STYLE.md, CONTRIBUTOR.md, EXAMPLES.md and GUIDE.md**, with CR
stripped, NUL between files, and 16 lowercase hex digits. CURATOR.md is excluded, so a
curator-only edit touches no project.

- Rejected: `std/sha1`, deprecated in Nim 2, which warns on every build. Rejected: the
  `checksums` package, a nimble install in CI for one digest. Rejected: `std/hashes`, unstable
  across Nim versions.
- Cost: it is a change detector and not a signature, so a collision needs an adversary.
- Verified by `suites/test_provenance.nim` for determinism, one-byte, order and boundary
  sensitivity, and CRLF invariance.

**The stamp reads every section of the five documents except the sections of process, as the
Architect ruled (D1 d of #843).** `SECTIONS_PROCESS` in `provenance.nim` lists them by document
and heading line. A section of process says what a delegate does, and never what a project
holds. So its edit binds no project, and moves no `Rules` row. `check-drift` still names it to
each older branch, because a delegate forgets (Drift).

The list names the process, and not the content, so it fails closed. A new or renamed heading stays
stamped until a curator lists it. Boundaries and Glossary process stay stamped whole, because each
holds rules of content beside its process. A listed heading that its document lacks is a finding at
that document, so a rename leaves no dead row. A static assertion holds each row to a rules document
and a `## ` heading. It refuses an article too, as no check exempts one (#1188).

- The stamp cuts each document through `sections` in `markdown.nim`, which skips fenced code.
  Fences in GUIDE.md quote `## Standards`, `## Language` and `## Sign-off`, so a reader blind to
  fences would end Glossary process at the first of them. `section` of the checker reads the
  same cut, and matches a heading as the whole line.
- CONSTITUTION.md, STYLE.md and EXAMPLES.md list none, so the stamp reads each of them whole.
- Rejected: a list of the sections of content. A new or renamed heading of content would then
  move no stamp and give no finding.
- Rejected: a move of the sections of content into a stamped file of their own. It leaves each
  citation in contributor code with no target, and only each contributor may edit that code.
- Rejected: `GUIDE.md` and `CONTRIBUTOR.md` out of the stamp whole. Their rules of content would
  then change with no audit of any project.
- Cost: an edit of a mixed section, or of the opening above the first `##` heading, moves the
  stamp of every project.
- Verified by `suites/test_overseer.nim`. An edit of each section of process moves no stamp, and
  neither does text past a heading that a fence quotes. A CRLF checkout stamps the same. An edit
  of the opening, of a section of content or of a mixed section moves it, and so does a new or
  longer heading. A renamed heading is a finding at its document, and so is a document that is
  gone. One byte in CURATOR.md goes stale in no project.
- Verified by `suites/test_markdown.nim`: the parts of a document give it back byte for byte.
  Verified by `suites/test_checker.nim`, for the reader of Glossary process as found.

**`koch stamp --write` sets the `Rules` row of every provenance file itself.** `rewriteRowRules`
rewrites the row in place, and finds it as `fieldsHeader` finds it, so what is written is what the
check then reads. A provenance file already current is not touched, and each path that moved is
printed. So duty 1 takes one subcommand for the rows, and no hand edit (CURATOR.md, duty 1). The
records are written together, whole or not at all, as `koch fix` writes its files (Fixes).

- Rejected: a write of the whole header back, which would reformat a table that its writer padded.
- Verified by `suites/test_provenance.nim`. The new stamp lands, and the padding and every other
  byte stay. A second write is a no-op, and an absent row leaves the source untouched. Only the
  first `Rules` row moves.

## Provenance shape

**A `PROVENANCE.md` is read as `#` lines with the fenced code blanked, and is held to the forms
that the guide states.** No heading carries a date. `## Open questions` is the last `##`
section. No heading text appears twice. No title is underlined, because every reader here sees
`#` lines, and an underlined title is invisible to all of them.

**A provenance file over `LINES_RECORD`, 10,000, is a finding.** Its remedy is the prune that
the guide asks for. The ceiling is a backstop, and `LINES_SECTION` is the instrument that reads
narration. The Architect chose 10,000 (#1467D1 a).

- Cost: a record grows further before a prune is asked, and the section ceiling catches narration.
  This record grew about 64 lines a day in `git log` from 2026-10-20 to 2026-11-26. At that rate,
  it is expected to meet 10,000 in about 80 days.
- Rejected: 3,000 and 5,000. The largest record stood at 3,000, and two stood at 5,000. So each
  addition had to prune first, and few cuts were left that lost no evidence. A backstop that
  fires on ordinary work reports growth, and not narration.
- Rejected: a split of the hooks, which moves each path of a hook and `.claude/settings.json`.
  Rejected too: no cap, since nothing then reports a record that grows past what a reader reads
  (#1467D1).

**A `##` section over `LINES_SECTION`, 200, is the same finding, on the unit where narration
collects.** The whole-file ceiling is crude. It punishes a wide project and lets a narrow one
narrate freely. Over the sections that the limit was set against, the median is 34 lines and
the ninetieth percentile is 137. The length of a whole file does not say which section
narrates, and the length of a section does.

- Rejected: 150, which flags more sections than 200 does and no more narration.
- A file that ends in a newline leaves an empty last line, which no section counts.

**The header may carry a `Pruned` row that names the commit before the last prune.** The check reads
the form of that row, 7 to 40 hex digits. Koch reads its existence from `git log` on the file
itself, under `check-files` and `check`. Where the branch holds its base, the chain of rows must
reach the commit of the base row. So it passes each prune of the base (#1208).

- Shallow clones leave a row unread where `HEAD` reaches neither its commit nor the base's (#1273).
- Cost: a wrong row passes there, unread, at the cut or past a bound git lacks; CI reads each one.
- Rejected: a fetch in the check, which needs the network.
- Rejected: a bound by ancestry alone. A later edit that keeps the row of the branch passes it,
  and its chain skips each prune of the base.
- A branch that lacks its base takes no bound. It has lost nothing yet, and the row of the base is
  not in its log. `koch check` judges its merge with the base before each push.
- Rejected: a split of a long record by subsystem. The checker names one `PROVENANCE.md` for each
  project, with the stamp in its header. History is git's, and the row says where.
- Cost: line forms, and never a Markdown parse. A heading inside an HTML comment counts, and
  front matter is not skipped. No governed provenance file carries either.
- Cost: one `git show` and two `merge-base` for each step of the chain, and one for HEAD. One
  `rev-parse` runs for each check, and a shallow clone adds one `merge-base` for each row it misses.
- Cost: a branch that prunes lines that its base lacks, and then merges a base that pruned too,
  holds no chain that reaches both prunes. So such a branch makes its prune after the merge.
- Verified by `suites/test_overseer.nim` on a throwaway repository. After the base prunes, a row
  that a merge of the base keeps from its branch is a finding. So is a later edit that keeps that
  row. A row whose chain reaches the row of the base passes, and so does a branch that lacks its
  base. In a shallow clone, a row past the cut is unread, and so is one whose base row lies past it.

**The log of a record follows renames where the plain log misses the row.** A move of a project
carries its records to a new path, and a `Pruned` row may name a commit from before the move. So
koch reads the plain log first, and `git log --follow` only where the plain log misses the commit.

- Rejected: `--follow` alone. It drops a merge commit that changed the record on both sides. A
  true row can name such a commit, as one row of `pga_benchmark` did.
- Cost: git pairs a deleted file with a similar new file as a rename. So a record written anew in
  the place of another inherits the history of the other.
- Cost: a second log for each row that the plain log misses.
- Verified by `suites/test_overseer.nim` on a throwaway repository. A row that names the commit
  before a move, the move itself, or an edit after it passes. So does a row that names a merge
  commit, or a commit of either side of it. A commit beside the record is still a finding.

**A number written before `files`, `suites`, `checks` or `tests` in the prose of a record is a
finding.** A count goes stale by the next commit, and nothing here reads it again, so the guide
asks for the command that counts. Fenced code and code spans are skipped, so a command and its
output may quote a count.

- Cost: a count spelled in words passes, and reading holds it.

- Verified by `suites/test_record.nim`, each form by line. `fencedOut` is verified by
  `suites/test_markdown.nim`.

## Glossary

**Shape only: a heading, `## Standards`, `## Language`, and a definition line after every
`**Term**:`.** The content is the contributor's and the Architect's, and a term enters only
when the Architect selects it. The check cannot know what was agreed, so agreement holds by
reading. It runs on the top-level `GLOSSARY.md` too. Zero terms and zero standards pass,
because the format creates entries lazily. Verified by `suites/test_glossary.nim`.

**A standards entry reads `- **Name**, owner and edition: symbols`, and the root holds what two
projects share.** The check demands the bold name, a comma after it and a colon after that, and
never reads whether the edition is true. Across glossaries, a standard that a project repeats from
the root is a finding at the project. So is one that two projects both list, at the later place, and
the finding names the root as its home. The match is on the bold name, so a standard written two
ways passes, as a paraphrase passes the duplicates check. Verified by `suites/test_glossary.nim`.

**The people words that the glossary avoids are held out of the root Markdown files and the Markdown
under `curator/`.** `WORDS_PEOPLE` is the avoid list under Architect, Delegate, Curator, Contributor
and Role, cut to the words for people. It is read whole and without case, plural included, outside
code spans, fences and tables. A glossary is exempt, because it lists the words it avoids. An import
line of Claude Code, `@` and a path alone on a line, is skipped too, because it holds no prose.

- Rejected: the full avoid list, which holds build, rules and version, plain words everywhere.
- `identity` is left out, as the word of algebra in `curator/teacher`.
- The target of a link and a web address are skipped, since another party chose their words, as in
  `developer.android.com`. The text of a link stays read (#1531). Verified by
  `suites/test_glossary.nim`.
- Contributor prose is not read. Verified by `suites/test_glossary.nim`.
- `CLAUDE.md` imports `@AGENTS.md` outside code, as Layout says, and without the skip the check
  reads `AGENTS` there as a word for people. Verified by `suites/test_glossary.nim`, for that
  line of `CLAUDE.md`. An import inside a sentence stays prose, and so does a line that holds
  prose after its import.
- A path holds `/` or `.` before its last character, as `AGENTS.md` does. So a word alone after
  `@`, as `@agents`, names no file, and the check reads it as prose. Verified by
  `suites/test_glossary.nim`. Cost: an import of a file at the root with no extension reads as
  prose. Rejected: a test that the named file exists, since the check reads one file, not the tree.

## Prompts

**The opening prompts are held to duty 10 by a diary form, a size ceiling and a cap.** A prose line
that names a date, `#N`, `issue N`, `pull request N` or `run N` is a finding. An incident belongs in
this file or in the log, and only the rule belongs in a prompt. A prompt over `BYTES_PROMPT`,
40,000, is a finding, so runaway growth is caught while an ordinary addition is not. Code spans and
fences pass, which keeps the checklist example legal. Verified by `suites/test_prompts.nim`.

- `CLAUDE.md` imports `CONSTITUTION.md`, so `BYTES_CONSTITUTION` caps it, as a ratchet under
  `BYTES_CEILING` (#1192). The header of `prompts.nim` gives each constant with its reason.
- Cost: `II.9`, `duty 10` and a bare year pass by shape, so only a whole date is diary here.

**The entry file is a prompt, and each role file holds its reading order under one heading.**
`PATHS_PROMPT` lists `AGENTS.md` beside the three role files, because each harness reads it at each
start. Each role file holds `## Read first, in this order`, and the entry file sends each role to
that section. The start hook prints it from `CURATOR.md` for a curator branch, and from
`CONTRIBUTOR.md` for a contributor branch (Hooks on tool calls). A role file that lacks it is a
finding, since its delegate would find no list, and nothing else would see it. `SECTIONS_PROCESS`
names that heading in `CONTRIBUTOR.md` alone, because it lists rules documents only.

- The start hook prints the section of `COORDINATOR.md` on the branch `coordinator`, which names the
  coordinator (Hooks of the coordinator). A clone detached at `main` gets the reading order of the
  curator.
- Verified by `suites/test_prompts.nim`, for each file of the pinned list of roles. The suite
  also holds a heading cut to `## Read first`, a heading that a fence quotes, and the entry file.

## Copies

**A paragraph of 25 words or more, written twice, is a finding.** It is reported at its later
place, and it names its first. That holds within one Markdown file, and across two. Fenced
code, table rows and headings are left out, and whitespace is collapsed before the comparison.
Two copies of one rule drift.

- Cost: a paragraph reworded by one word passes. The check catches a copy, and never a paraphrase.
- Verified by `suites/test_duplicates.nim`.

## Citations of sections

**A citation of a section that its document lacks is a finding at the line of the citation
(CURATOR.md, duty 1).** A citation is the name of a Markdown document, a comma, then a
heading, a bold rule or a quote. A heading or a rule that moves leaves each citation of it with
no target, and no reader sees that. `citations_section.nim` holds the check, and the static
pass runs it over every file that the audit reads.

- The name is `NAME.md` in capitals, a path from the root, or a path that opens with `../` or
  `./`. Backticks around the name are optional, and one code span can hold the whole citation.
- After the comma, a heading or a bold rule opens with a capital. A quote is text in double
  quotes or in backticks, and the word `section` or `under` can come before it.
- A further comma and a capital name a subsection, at any depth inside the section before it.
  The word `and` and a capital name a second section beside the first.
- The longest heading that opens the text after the comma wins, because a heading can hold a
  comma, as (`GUIDE.md`, Prune, never narrate) does.
- Verified by `suites/test_citations_section.nim`, for each form of the name, section and quote.

**The match is lenient, as the Architect ruled on #892 with option b.** It does not compare
case, or the articles `a`, `an` and `the`, because a telegraphic comment drops its articles
(Article VI.5). The first words of a heading or of a bold rule pass, up to the first mark. A
quote passes where the text of its document, outside fences, holds its words one after another.

- Rejected: a word-for-word match. It reports each comment that drops an article of the
  heading that it cites, which VI.5 asks for and `koch fix` does.
- Rejected: a quote that must open a heading or a bold rule. Code in pga_benchmark,
  pga_visualiser and dance_ontology quotes the text of a rule, and that match reports each line.
- The words of a document are read at its first quote, and not before, since most documents are
  cited by heading alone (Article VII.3).
- Verified by `suites/test_citations_section.nim`, for each lenient form that passes or fails.

**A heading is two to six `#` at column one, then a space, outside fences.** `headings` in
`markdown.nim` reads it, and the check composes `fencedOut` first, because a fence quotes
example headings. A bold rule is a line or a list item that opens with bold text. Its text
runs to the closing `**`, on a later line of its paragraph where it wraps, without its last
stop or colon. Duties, terms of a glossary and the rules of the guide open that way.

- Rejected: `sections`, which cuts at a `## ` line alone. A citation can name a subsection, as
  (`GUIDE.md`, Prune, never narrate) names one of level three.
- Verified by `suites/test_markdown.nim` for the levels, and by `suites/test_citations_section.nim`
  for a heading inside a fence and for each form of bold rule.

**A document resolves as a reader finds it.** A bare name resolves at the nearest folder above
the file that holds a file of that name or its variants, then at the root. So project code that
cites `PROVENANCE.md` reads its own record. A path reads from the root, and a path that opens
with `../` or `./` reads from the folder of the file.

- A variant of `NAME.md` is each `NAME_<VARIANT>.md` in a folder `<name>s` there, in lower case
  (D13 a of #1171). A project copies one style of the portable charter as `STYLE.md`, so a
  citation must hold in each. The plain name wins, and a file of another name there is no variant.
- Cost: a variant that cites its own plain name is held against each sibling too, though the copy
  in a project names itself alone.
- Cost: a bare name that a project also holds reads the file of that project. So a citation of
  the root glossary from project code reads the glossary of that project.
- Cost: a citation of a document that the tree lacks passes. The root documents name the
  record that each project holds, and the root holds no record of that name.
- Verified by `suites/test_citations_section.nim`.

**The check reads Markdown outside fences, and the comments of each kind through
`comments.nim`.** Markdown is cut into paragraphs at each blank line. Comments of consecutive
lines join, so a citation that wraps reads whole. A comment after code on its line stands
alone. A test can end two lines of code with two comments, and the second never continues the
first. A line end reads as a space, and it ends a citation after a whole name.

- Rejected: a read of string literals. A literal split by `&` reads as two broken halves, and
  the fixtures of the suite would report themselves.
- Cost: a citation in a string literal, as the message of a finding writes, passes unread.
- Cost: (Boundaries) names a heading of its own document and no document, so its rename is unseen.
- Cost: a name with its headings after it in brackets is unread, as `CURATOR.md` writes one.
- Cost: first words pass, so a rename that keeps the first words of a heading keeps its citations. A
  quote passes on any text of its document, so a rule that moves to another section keeps its quote.
- Verified by `suites/test_citations_section.nim`, for Markdown and for each kind of comment.

**An article as VI.5, `duty N`, `section N` and `§N` name no heading, so the check skips them.** It
also skips a lower-case word after the comma, which continues the prose, and a file name, which
opens a list of documents. `citations_rule.nim` holds VI.5 to a rule of the constitution, so a
renumbering shows each stale citation outside a literal (`D1 a` of #1192). Verified by
`suites/test_citations_section.nim` and `suites/test_citations_rule.nim`.

## Font faces

**Every presentation target ships the font faces that Article X.8 names, and line forms hold it.**
A source is read only where it declares `font-family` or the `font` shorthand. The project of
the checker is exempt, because it names the families as data and carries fixture pages. A page
that links a font host is a finding, because the viewer then fetches the font face instead of
receiving it.

The first family of every stack is Noto Serif, Noto Sans or Commit Mono, subset aliases included.
Only a script that no Noto font draws leads with another one, as the end of this section says. The
fallbacks after it are free, because the shipped font face is what the viewer gets. A selector
whose subject is `h1` to `h6` sets the serif, with one level of `var()` resolved from the page's own
custom properties. A selector that styles something inside a heading is not styling the heading. A
source that names Commit Mono enables `calt`, where its functional ligatures live.

- **Nim literals that `&` carries across a line end are joined first.** A stack whose first
  family opens the next literal is then read whole. The joined text lands on the first line,
  and each line that it consumed is left empty, so every other line keeps its number.
- Cost: declarations are read and expressions are not. So a stack built from a variable is
  unseen, and so is a heading styled through a class alone. A finding inside a joined chain
  names the line where the chain opens. The desktop atlas is outside the ligature rule by X.8
  itself, because Dear ImGui shapes no text, and it declares no CSS.
- Verified by `suites/test_font_families.nim`: each rule by line, the label beside a heading too.

**A script that no Noto font draws takes a family of its own, and `FAMILIES_SCRIPT` lists each one
(#2346).** A row names the family, and the codepoints of its script. A family passes where it opens
with the name of a row, as `Zbalermorna Crisa` does. So a page can offer several fonts of one script
under one row. Zbalermorna, a script for Lojban, is the first row.

- **The suite holds each row to the fonts of the store.** No Noto font there maps a codepoint of
  that script, and another font there maps each of them.
- **A heading in that script takes its family too**, since Noto Serif cannot draw it.
- Cost: the suite sees no Noto font that the store lacks, and never which font a family names. So
  the curator who adds a row reads both.
- Cost: the check reads which family leads a stack, and never what a page shows with it. So Latin
  text that leads with such a family, and shows as Latin letters, passes. Reading holds it. A page
  can keep Latin letters below the script, as the editor of `rictaigau` does.
- Rejected: a name that opens with Noto Sans, as `Noto Sans Zbalermorna`. It passes the check by its
  prefix, and it is false.

## Coverage

**Each character beyond ASCII that the files of a project use has a font face that the project
ships, and `coverage.nim` holds it.** Article X.8 merges font faces by codepoint range, then renders
each codepoint against `.notdef`. A render needs a built page and a browser, and the static pass
has neither. So this check holds the static half: what the sources write, against what each font
face maps. A character that no font face of the project maps falls to a font face that the
viewer may lack.

- **The font faces of a project are the store font faces whose file names its files hold.** The
  store refuses a file that no row declares, so the name is the only way that a project reaches a
  font face. The check takes the union over the project. Rejected: a check for each page or each
  stack, which repeats the cascade that a render decides.
- Cost: a character that no stack of its element reaches can still pass. The font face that covers
  it may serve another stack, or the desktop atlas alone. The render of `drive` holds that case
  (`CONTRIBUTOR.md`, Pages and assets), as the Architect ruled on 2026-10-04.
- **The check reads every file of the project outside `tests/`, other than its records.** The
  build scripts of the three page projects build pages from Nim, TypeScript, Markdown and JSON, as
  well as from `pages/` and `mockups/`, read 2026-10-04. The static pass cannot trace which file
  a build reads. A test fixture holds a character to prove its absence, so the tests stay out.
- Cost: a character in a file that no page reads is reported too, as a message that a tool prints.
- **A character that a comment alone holds is set aside, line by line**, because it never
  reaches a page. The comments come from `comments.nim`, so the blind spots of that module are
  the blind spots of this check.
- **A reference counts as the character that it names.** `&name;` resolves for each name that HTML
  4.01 defined, to the codepoint that the WHATWG standard gives, which is what a browser draws.
  `&lang;` and `&rang;` are the two names where those differ. `&#n;` and `&#xh;` resolve too.
- A name outside that table is unread rather than reported, because `&` opens no reference in
  most code here. C and C++ read no reference at all, because `&name;` takes an address there.
- **A finding names the file, the line, the codepoint and the spelling**, as in ``got `U+21C4` for
  `&#8644;` ``. A line gets one finding for each codepoint, however often it spells it.
- **A project that names no store font face is skipped.** Nothing tells its page apart from a tool
  that prints text beyond ASCII. Cost: a page that ships no font face at all is unseen here.
- **The checker's own project is exempt**, as the font families check exempts it, because
  `assets.nim` names every font face as data.
- Cost: a codepoint that draws nothing, such as `U+FE0F`, is still reported where no font face maps
  it. Verified by a search on 2026-10-04 at `de0c189`, of each file that the check reads. None
  holds `U+FE0F`, as the character or as a reference.
- Verified by `suites/test_coverage.nim`: each rule, and the law at every bound of Noto Sans ranges.

**The check decides coverage over the whole source before it scans the comments.** The font faces
cover almost every character, and the comment scan is most of the cost. So only a source that
holds an uncovered character, in a comment or not, has its comments scanned.
`suites/test_coverage.nim` holds this path to a full reading of every source.

- Measured with the built koch on 2026-10-04, on the machine of Figures. `check-files` over the
  same tree took a median of 3.70 s from `origin/main` at `de0c189`, and 3.77 s with this check.
  Each median is of ten runs.
- Rejected: a comment scan of every source first. Measured the same way, it added about 0.45 s
  to the median.

## Font stacks

**`koch drive` judges the font faces of each page that a project builds.** Before it runs the
`drive` subcommand of a project, it writes a control page into `build/font-faces/` of that project.
The project's collector reads each page and the control page, and writes what the browser computed
into `written.json`. Once the subcommand passes, `koch drive` resolves each character down the font
stack of its element, against the font faces that the page ships. It writes `found.json` beside that
file, and gives the verdict. The Architect ruled this shape on repository issue 671.

- **The verdict is the curator's.** A collector that misses a kind of text passes a page, and so
  does a judge that lets a finding through. Nothing outside the project would see either.
  Rejected: the verdict in the judge of each project, which trusts that judge. Rejected: the
  whole check inside koch, which would bring Node, a browser and every form of page into koch.
- **The control page proves the collector on each run.** It holds the numerals one to five, each
  in one kind of place. These are a paragraph, the placeholder of a field, a `::before`, SVG text,
  and text that a script writes on load. No font face of the store maps any of the five
  numerals, so each one that the collector reads is found. A numeral that is missing names the
  place that the collector skips. The script builds its string on load, and the numeral from its
  codepoint, so only a reader of the live page finds it.
- **Each place holds the ASCII digit of its value, then its numeral, in one string.** So the
  `::before` holds `3三`. The `characters` of `found.json` hold codepoints past ASCII alone, and a
  digit never reaches them. The check of the digits reads the runs of the control page in
  `written.json` instead. Where runs hold a numeral but none holds its digit too, the finding
  names the place where the collector drops ASCII. A place that the collector skips takes the
  finding for its numeral alone.
- Rejected: the digit after the numeral, since the CSS escape `\4E09` would read that digit as
  one more hex digit. Rejected: a digit anywhere on the control page. A digit elsewhere proves
  nothing about a place, and the source of the style and the script holds digits too.
- **A project with pages that writes no `written.json` is a finding.** A verdict over no file would
  pass pages that nobody read.
- **A project builds pages where one of its page sources is an HTML file, or opens an HTML
  document.** The marks are `<!doctype html` and `<html`, in either case. A page source is each file
  outside `tests/` that is no record, as in Coverage. Each other project gets its subcommand alone,
  with no control page and no verdict. `tsicrepu` needs that, as its subcommand is to hear
  recordings.
- Rejected: an empty `written.json` from a project with no page, which would say that a page was
  read. Rejected: a declaration in the build script, which a project with pages could forget in
  silence.
- `runDriven` stands in `plan.nim` and reads the tree itself, so its suite holds which project is
  judged. Rejected: a list of such projects as an argument, since an empty list there passed each
  suite and judged nobody.
- Cost: a page source that spells neither mark goes unjudged, as a page that `std/htmlgen` builds.
  `koch drive` prints one line for each project that it takes to build no page. No suite reads that
  line.
- Verified by a reading of each project of the tree on 2026-12-23. The five projects with a `drive`
  subcommand each count as building pages, and `tsicrepu` does not. `curator/overseer` counts too,
  as it writes the control page, but it has no `drive` subcommand.
- **A finding names the page, and what failed there.** For a character that a font face of the
  system draws, it names the element and the character. For a font face that does not load, it
  names that font face. For a bold that the browser synthesises, it names the element and the
  weight. The collector reads the control page as page `control`.
- **A family that the page does not ship ends the search.** A font face of that name on the
  machine of the viewer would draw the character, which Article X.8 forbids. Rejected: a step
  over such a family, which passes a page that such a viewer sees in the wrong font face.
- **Where two weight sets hold the weight wanted, each set or a family after them draws the
  character.** The browser picks one of the two by its own rule, so neither may be trusted alone.
- **Weight matching follows CSS Fonts 4 over the bounds that the rules declare.** Inside 400 to
  500, it looks upward to 500, then downward, then upward past 500. Below 400 it looks downward
  first, and above 500 upward first.
- **Text that asks for 600 or more, from a family with lighter font faces alone, draws in a bold
  that the browser synthesises.** The Architect ruled it on 2026-10-24 (D1 a of #730). Each engine
  thickens the glyphs of the lighter font face its own way, so no file of the page holds what it
  draws. CSS Fonts 4 names no bound (2.2.2), and Chromium (`kBoldThreshold`) and Firefox
  (`SupportsBold`) set 600. The family that draws the character is judged once for each element.
- **Each collector writes every run, ASCII included, so that a bold over ASCII is seen.** The
  Architect ruled this on 2026-11-03 (D1 b of #751). The pages of pga_benchmark held 267 runs of
  ASCII that asked a font face of 400 for 600 or 700. The verdict saw none of them. The check of
  characters still judges past ASCII alone, as the rule asks, so ASCII reaches the bold alone.
  Verified by `suites/test_font_stacks.nim`, which holds ASCII at both checks.
- **Above 500 the match looks upward first.** So a weight of 600 or more matches a lighter set
  only where the family holds nothing of 600 or more. Rejected: a finding for each weight that no
  set holds, as 700 against a set at 600. The browser draws that set with no bold of its own, and
  a heading asks for 700 by default.
- **`font_files.nim` reads the `cmap` of each file**, and the suite of the store reads through it
  too. So the store and the pages read font faces through one reader. It also renders each
  codepoint that a finding names, for `coverage.nim` as well.
- Cost: the weight alone is matched, and `font-style` and `font-stretch` are unread. So an
  oblique that the browser synthesises for italic passes. A character is resolved alone, while a
  browser picks a font face for each cluster.
- Cost: a collector writes no `font-synthesis`, so a page that turns synthesis off still gets
  the finding for a bold. Its text then draws lighter than it asks.
- Cost: each string of the control page mixes ASCII with a numeral. So a collector that drops a
  string of ASCII alone, and keeps a mixed string whole, passes, and hides the bold of that text.
- Cost: a collector that writes one string as two runs gets a finding at each place, though it
  writes the ASCII. No collector writes so in the drives verified below.
- Cost: one run that holds the strings of several places serves each of them, in both checks of
  the control page. The collector of pga_visualiser writes two such runs, for text written later,
  and each holds all ten characters.
- Cost: text that a script writes only once a reader acts stands in no place of the control
  page, and the collectors differ there. `coverage.nim` holds such text where a source writes
  it, against every font face that the project ships.
- Cost: a collector that skips a page of its own project, or reads the control page apart,
  passes. Either stands in the diff of that project.
- Cost: `written.json` names each font face by its file. So a page that inlines its font faces
  writes their bytes out first, and the check still reads the bytes that a viewer receives.
- Cost: a machine that runs `koch drive` needs `libbrotli1` for `woff2`. The job of the runner
  installs only what a project declares. So each project whose pages ship `woff2` declares that
  package in its `system` subcommand.
- Verified by `suites/test_font_stacks.nim`, each rule above, and by `suites/test_font_files.nim`,
  each format that the reader reads. On 2026-10-22, code with the rule on an unshipped family
  broken on purpose failed one test. Code with the window from 400 to 500 broken failed
  another. On 2026-10-23, code with each rule of the verdict broken failed at least one test.
- Verified by `suites/test_font_stacks.nim`, over each state of each place: whole, its digit
  dropped, or skipped. Each place at fault takes one finding, which names it, and a digit in a
  run apart from its numeral is a finding too. On 2026-11-12, code with each part of the check
  of the digits broken on purpose failed at least one test.
- Verified by `suites/test_projects.nim`, which drives a project of its own through `runDriven`.
  The control page stands before the subcommand runs, no verdict follows a subcommand that failed,
  and a subcommand that writes no file is a finding. A subcommand that drops one digit gets one
  finding.
- Verified by `koch drive` of each project with a collector, in Chromium 153.0.8010.12, on
  2026-11-12 over the code of `6c894c01`. These are lojban_parser, dance_ontology,
  pga_benchmark and pga_visualiser. Each collector wrote each string of the control page in one
  run, as `3三` in the `::before`, and each verdict gave no finding.
- Verified by a run on font faces of the store, 2026-10-22. Noto Sans and Noto Sans Math drew
  "é", "→" and "∧" down one stack. "é" after `Inter` was reported, and so was an emoji in a
  stack of Noto Sans alone.
- Verified by a run of the resolver over the `written.json` that the drive of each project with
  pages wrote on `main` at `9b6c445d`, 2026-10-24. It reported Noto Sans Math at 600 and 700 in
  pga_benchmark, and Commit Mono at 600 and 700 in the ruler of pga_visualiser. dance_ontology
  gave no finding.

## Branch scope

**The branch grammar mirrors paths: two, three or four segments, and the scope follows from
them.** `curator/<name>` has the whole tree as its scope, so every path passes.
`curator/<project>/<name>` and `contributor/<domain>/<project>/<name>` own their folder. `main`
passes, because a push to it is a merge that the Architect approved.

- Rejected: a special case for the curator root. The whole tree is a scope like any other, and
  one mechanism reads it.
- Cost: fixed segment counts reject a nested branch name. The Architect may merge red
  deliberately, so this is a guard and not a gate.
- Verified by `suites/test_scope.nim` over each branch form and rejected forms. `test_domains.nim`
  covers the rejected forms of the branch grammar.

**Once its work is clean, a delegate rests on its role string (#1248):** `curator`,
`curator/<project>` or `contributor/<domain>/<project>`. `parseBranchRole` reads each for `start`
and the sign-off check, and each other hook refuses work there. `PROJECTS_CURATOR` tells
`curator/<project>` from a root work branch, and a new project adds its name there from a root
branch. Cost: no root work branch takes the name of a project, and rows of claims on a rest branch
reach no log. Cost: git holds no branch beside one under it, so the root curator, who works in
worktrees, deletes `curator` with `-d` after a detach. The layout check reports a folder under
`curator/` that the list lacks, and `suites/test_domains.nim`, `test_hooks.nim` and
`test_layout.nim` verify each rule.

**The reach of a curator into a contributor project stops at its records.** Under
`contributor/`, the only writable paths on a curator branch are `README.md`, `PROVENANCE.md`
and `GLOSSARY.md`. Those are `FILES_PROJECT`, read from `layout.nim` rather than repeated.
Without this, duty 11 holds by reading alone, on the role that runs most often.

- Rejected: `PROVENANCE.md` and `GLOSSARY.md` alone. A rule change can make the README of a
  project false, for example where it names a pin, and that set blocks the fix.
- Cost: the README stays writable. So restraint about a rewrite of a project's prose is duty
  11's to govern by reading, and never the check's.
- Verified by `suites/test_scope.nim`: a curator branch that writes contributor code is a finding,
  and one that writes the records of that project is not.

**A curator may move the files of a contributor, and never edit them, except one line of a
moved lock.** `tree.pathsMoved` reads `--name-status --find-renames`, and `checkScope` exempts
the paths it lists on a curator branch. An exact rename (`R100`) qualifies, so an edit disguised
as a move is still caught. To rename a domain or a project is a registry change, and the registry
is the curator's. To move files is the consequence, and never authorship.

A lock that moved at a lower score is read at the merge base and at HEAD. It qualifies only where
its one changed line is the name of its nimble copy, from the old folder to the new one
(`isLockMoved`). Layout names the nimble file after its folder, and `atlas rep` writes the copy
under the name that the lock stores. So a move of a project must change that line, and no
contributor branch can write both sides of the move. Any other edit of a lock is still a finding.

Cost: a curator may reorder the files of a contributor without asking. Content cannot change
and the move is visible in review, so the cost is disorder rather than damage.

- Rejected: a move that leaves the lock line stale. The next pull request of the project would
  then clear a finding that the move made.
- Rejected: an ignore line for the stray nimble copy, which hides a file from the audit.
- The `path` hook passes the same line before the write, so the Edit tool writes it (Hooks on tool
  calls). It reads the rename from git, staged or committed, and judges the text after the write.
  Verified by `suites/test_hooks.nim`, for the move of `lojban_tagger` to `rictadni` as found.
- Verified by `suites/test_scope.nim`: a moved path is exempt on the curator root alone, and a move
  never widens a project branch. The name line of a lock passes. Another name, a second edit, an
  edit in place and a file other than a lock each fail.
- Verified by `suites/test_tree.nim` on a throwaway repository: an exact rename is a move, and so
  is a lock whose one edit is that line. A lock moved with a second edit is not.

**Domain folders are ASCII slugs, and the accent lives in the display name.** The folder is
`sincopa` and the name is `síncopa`, and a name that holds a space takes a slug too. Git quotes a
non-ASCII path by default, so `git ls-files` piped into any shell tool fails on it. An
ASCII folder needs no `core.quotepath off` instruction for any delegate. macOS stores such a name as
NFD, so the same folder has different bytes there. A `static` assertion in `domains.nim` holds every
folder to `isNameProject`, and fails the build rather than the suite (Article IV.4).

Cost: a path written with the accented folder name does not parse, so an old link to one breaks.

**A finding inside a project blocks a branch of the role that owns that project, and no other branch
that leaves its line alone.** The Architect ruled so (D1 a of #871), since a project at rest would
otherwise keep a check that reddens it waiting without end. So such a check lands once the rest of
the tree is clean, and each project clears its findings when it next moves. `koch check` on the hook
and `check-files` on the runner read the same split, from the branch name and the lines that the
branch changed. Each lists what it holds under one heading, and blocks on the rest.

Held means any path deeper than `contributor/<domain>/<project>/` or `curator/<project>/`, records
included. A branch owns each project whose code it may write. So the root curator owns each curator
project, a curator of one project owns that one, and a contributor owns its own. `main` holds each
project, because some branch holds each one, and a branch that passes must merge into a `main` that
passes. The indexes above a project and the root files are the curator's, so they block each branch.

Two flags block in any project, and each is set where its finding is made. A finding that a
rules change leaves for the curator carries the propagation flag. A path outside the scope of the
branch carries the scope flag, because it is the change of the branch itself, which no project
clears. So it blocks wherever it lies, as `check-scope` does on the runner.

- The propagation flag marks the stale stamp, and a standard that belongs in the root glossary.
- Rejected: a check that waits on each project to fix. One at rest or put off for good never fixes.
- Rejected: clear the findings file by file, in each pull request that changes a file. An
  active project then keeps old findings in each file that it never touches.
- Rejected: a dormant mark that the Architect sets on each project at rest. It needs a ruling
  for each project, and a list to keep true.
- Rejected: `main` holds the contributor projects alone. A branch of one curator project holds
  the others, so a check from it would merge green and leave `main` red.
- Rejected: push past the hook with `--no-verify`, once for each branch. Every merge of the base
  after that first push needs a second one. The `bash` hook refuses `--no-verify` on a push.
- Rejected: match the stale stamp by its message. The flag sits where the finding is made, so
  a reworded message cannot move it into the held set.
- Cost: `main` can carry findings in a project at rest. koch lists them as held, and the review
  finding of each project names them.
- Cost: the first pull request of a project after a check lands clears each finding of it,
  however small its own change. `koch fix` repairs each finding that has a fix.
- Cost: the role is read from the branch name alone, because every delegate posts as one
  account. A contributor that names a branch `curator/...` gets past its own hook and no
  further. On the runner, `check-scope`, `check-role` and `check-files` read the same name.
- Cost: a new check that reports false findings in a project has them held too, so its branch
  merges green. Duty 3 still has the curator read each finding before the issues open.
- Cost: a branch of the root curator blocks on each finding in every curator project, since it
  owns them all. So a check from the branch of one curator project leaves its findings in
  another to the next pull request of the root curator.
- Verified by `suites/test_scope.nim`, which fails with either flag ignored, and by
  `test_hooks.nim`, `test_provenance.nim`, `test_glossary.nim` and `test_findings.nim`.

**A finding on a line that the branch changed blocks that branch, wherever it lies.** The
Architect ruled so (D1 a of #876). So each branch answers for the lines that it writes, as a
curator does in a contributor record. A branch owns each line that it changed since its
merge base, working tree included, because the checks read the working tree. An exact rename
changes no line, so the move of a project owns none of its findings.

A prose finding names the line that its block opens on, so a changed line inside a block owns
that line too. A hunk that only deletes owns the line on each side of it. So two paragraphs that
a deletion joins own the line that their block opens on.

- Rejected: hold such a finding as any other in the project. The contributor then clears a
  finding that it did not write. Measured on 2026-11-11 with `git log --first-parent`, 26 of
  the 566 commits on `main` were curator pull requests that changed contributor prose past a
  Rules row. Of those, 25 came before 2026-10-04, and the largest, #204, gave 7,274 diff lines.
- Rejected: block each finding in a file that the branch changed. A re-stamp changes every
  record, so each project would conform at once, which D1 a of #871 rules out.
- Rejected: block each finding that the base does not hold. A new check that lands with a
  re-stamp would then block on every project, for the same reason.
- Cost: a branch that changes any line of a block owns the line that the block opens on. So a
  finding on that line blocks it, though another line may hold its cause.
- Cost: a finding on line 0 concerns the whole file and lies on no line, so it stays held.
- Cost: a file that git does not track owns no line until it is added. So the `edit` hook calls
  its findings held, and `koch check` reads them once the file is committed.
- Cost: `check-files` reads the base, from the history that its job fetches already. On `main`,
  the base is the head itself, so the run owns no line.
- Cost: git quotes a path in the patch where it holds a quote, a backslash or a control
  character. Such a path owns no line, and on 2026-11-11 no tracked path held one.
- Verified by `suites/test_scope.nim` for the case as found, by `suites/test_tree.nim` on a
  throwaway repository, and by `suites/test_english.nim` for the blocks.

## Drift

**A branch must carry the charter and the code of the stamp of its base before it may merge.**
`check-drift` reads what the base gained since the branch forked. It reports a branch that
predates a change of a charter document or of the code of the stamp. Without it, a branch green
against the `main` it forked from can merge into a later `main`. Its stamp can then be one that a
later change of a rule of content falsified.

Only two kinds of path count. A charter document holds rules of content, which move the stamp,
and sections of process, which move none. A delegate forgets both, so each change of the charter
reaches each older branch, as the Architect asked on #843. The other path is `provenance.nim`
(`PATH_STAMP`), which holds `RULES`, `SECTIONS_PROCESS` and the digest of the stamp. A change of
those can move every stamp, and `koch stamp` of an older branch writes the old one.

The same module holds the checks of a record too, such as `checkProvenance`, `checkCitations`
and `isDateIso`. A path cannot tell which part of the module moved, so drift names each change
of it. Everything else may differ freely. `check-drift` feeds the `summarize` gate that branch
protection requires, so no setting changes. A static assertion in `base.nim` holds `PATH_STAMP`
to the file beside it, so a rename of that module fails the build.

- Cost: an edit of `provenance.nim` that moves no stamp still sends each older branch to merge
  `main`. Measured on 2026-11-15 over the merges that
  `git log --first-parent --merges --since=2026-10-02T00:00:00Z --format=%H 174120b68` lists.
  Each merge was read with `git diff --name-only --no-renames <merge>^1 <merge>`. 5 of them
  changed `provenance.nim`, and 1 of those changed no `Rules` row in any record.
- Assumed: a merge that changes no `Rules` row moves no stamp. Duty 1 writes each row in the pull
  request that moves the stamp.
- Cost: code outside `provenance.nim` feeds the stamp too, and drift names no change of it.
  `sections` of `markdown.nim` cuts each document for the stamp (`textStamped`). `documentsRules`
  and `stampRules` of `overseer.nim` read and digest each document from the tree. Where such a
  change moves the stamp, the check of the merge reports a stale stamp in each record that the
  branch wrote. `koch stamp` of the branch then writes the old stamp, until the branch merges
  `main`.
- Over the same merges, 6 changed `markdown.nim`. 1 of those left the charter alone, and changed
  no `Rules` row. 2 changed the body of `documentsRules` or `stampRules`, read with `git show` at
  each end, and each of those changed the charter too.

**The rest of the checker is no governing path, since `koch check` judges each branch with the
checker of its base.** The Architect ruled so on #893. On a pull request, each job that judges
the tree checks out the merge ref, so the checker of `main` judges there. `koch check` judges
the same merge, with the koch of that merge (Merge with base). So a branch that predates a change
of the checker alone meets the checker of its base, on the runner and on the delegate.

- Rejected: drift of each path of the checker. It sends each open branch to merge `main` for parity
  alone. Measured on 2026-11-15 over the merges to `main` that
  `git log --first-parent --merges --since=2026-10-02T00:00:00Z --format=%H c2e80da35` lists. Each
  merge was read with `git diff --name-only --no-renames <merge>^1 <merge>`. 96 of those 329 merges
  changed the charter or the checker: 17 the charter alone, 44 the checker alone, and 35 both.
- The merges of `main` into a branch are what `git rev-list --merges --since=2026-10-02T00:00:00Z
  c2e80da35` lists, off that first-parent chain, with a second parent on it. Of those 258, 62 took
  changes of the checker alone, by the same `git diff` of each.
- Cost: the hooks, `koch fix` and `koch stamp` keep the checker of the branch until it merges the
  base. A merge in the second tree changes none of them.
- Cost: `check-drift` runs the `base.nim` of each branch. So a branch that predates this rule
  reports drift of the checker until it merges `main` once.

**The finding names each section that changed, and the command that shows the change.** Each charter
document that the base changed is one finding at its path, in the one form of a finding. It names
each changed `##` section by its heading line, in the order that the base holds them, then each
section that the base dropped. It gives `git diff <fork>..<base> -- <document>`, so the delegate
reads the change itself. The code of the stamp is one finding more, which names its path.

- The finding asks to re-audit and re-stamp only where the stamped text of that document moved
  (`textStamped`). A change of process alone asks to read the change and merge.
- A section that moved keeps its text, yet the stamp reads parts in order. So a move names each
  section that changed place. A document that differs while no section does, as a heading
  written twice can hide, names each of its headings. So a changed document never passes.
- The opening above the first heading has no heading, so its first line names it.
- `readDrift` reads the fork, and each rules document at both ends, only where the base gained
  a governing path. Cost: two reads of git for each rules document there.
- The start hook prints each finding under one line of its own (Hooks on tool calls). So a
  delegate reads the same lines at the start, at resume and after a compaction.
- Rejected: one finding for all paths. It names no section, and asks for a new stamp after any edit.
- Rejected: a message of several lines. Each hook prints one line (CURATOR.md, Checks reference).

On the runner the job checks out the branch head, and never the merge ref that a pull request
offers. The first parent of that ref is the tip of the base. So what it gained over the base is
empty by construction, and the check would report nothing on every fresh run. `check-files`
on the same merge ref is what holds a stale stamp there.

- Rejected: the GitHub setting "require branches to be up to date". It is blanket, and makes
  every open pull request stale on each merge. At this merge rate that costs more than it
  saves: 48 pull requests merged in the week to 2026-09-23, and 16 in its last day.
- Cost: a merge of a change of the charter reddens every open pull request until each one
  merges the base. An edit of process does so too, because the Architect chose a fresh reading
  over a new step for the delegate (#843).
- Cost, the honest limit: this reads at pull request time, and never at merge time. So a branch
  green at ten can merge at five past, after another one lands. Only a merge queue closes that.
- Verified by `suites/test_base.nim`, for the case as found: a branch older than an edit of
  GUIDE.md, Output contract. The suite also holds its domain, and drives `readDrift` through
  real git on a throwaway repository. There a branch older than a change of the checker alone
  passes. One older than a change of the charter, or of the code of the stamp, fails. Verified
  by `suites/test_hooks.nim`: the start hook prints each finding.
- Verified by hand, 2026-11-12: a merge of a stale head into `main`, with `main` as the first
  parent, reported nothing.
- Verified by hand on 2026-11-15, in a throwaway clone at `d4e302682`, whose `main` holds a line of
  `audit.nim` that reports a finding in each tree. A branch older than a change of `audit.nim`
  alone passes `check-drift`, and its `koch check` reports the finding of the base. One older than
  an edit of Output contract stops at drift.

## Merge with base

**`koch check` judges a clean branch that lacks the base as merged with it, with the koch of that
merge, as the Architect ruled on #893.** On a pull request, each job that judges the tree checks
out the merge ref, except `check-drift`. So the checker of the base judges there, and a local run
with the checker of the branch could pass where the runner fails. `koch check` merges HEAD with
the base in a second tree, builds koch there, and runs `check` in it. The mark of the `pre-push`
hook, drift, the name of the branch and the hooks read the checkout itself (`merge.nim`).

- The second tree is a worktree at `koch-merge` in the git dir of the checkout, so the checkout
  lists none of its files. Each checkout keeps its own, as each worktree of a subagent does.
- HEAD of the second tree is a merge commit of its own, with the base as its second parent. So
  `linesOwned` there reads the lines that the branch owns. No branch holds that commit.
- Rejected: `git merge --no-commit`, which leaves HEAD at the tip of the branch. Then
  `linesOwned` diffs the merged tree from the old fork, and reads lines that the base gained as
  lines of the branch. A finding on such a line would block a branch that never wrote it.
- `merge-tree --write-tree` reads the merge before the second tree moves. So a conflict leaves
  the second tree as it was. It is one finding that asks for a merge of the base.
- The second tree stays between runs. The suites restore ignored state there, such as
  `dependencies/`, `node_modules/` and `build/`, so a tree that stays restores it once. Each run
  forces the checkout to the merge, and cleans the untracked files, but not the ignored ones.
- The clean runs only where git names the second tree as the top of its own worktree. Elsewhere
  it could reach the files of another tree, so a finding asks the person to remove the folder.

**The koch of the merge builds beside the second tree, with a cache of its own.** Its binary, its
key and its `nimcache` sit at `koch-merge-build` in the git dir. The key is the object ids of the
sources of koch in the merge, on the paths that `.claude/hooks.sh` keys. So a warm run builds
nothing, and a change of the checker on the base builds once. The compiler is the one that the pin
of `curator/overseer` in the merge names, as `NIM_VERSION` of the merge builds koch on the runner.

- Rejected: `nim r` of the merge. It turns each exit of koch into 1, and prints a line of its own,
  so a failed build reads as findings. Here a failed build is one finding. Verified by hand on
  2026-11-15 with Nim 2.4.0: a program that quits with 3 made `nim r` exit with 1.
- `git ls-tree` reads the key, since it lists each path that HEAD holds. `rev-parse` stops at the
  first path that HEAD lacks.
- The koch of the merge takes the commit of the base as its base, which its HEAD holds. So it
  judges in place, and merges nothing again. It fetches nothing, since `check` fetches only where
  its base is `origin/main`.

**A dirty checkout, and one that holds the base, are judged in place.** `readTree` reads uncommitted
and untracked files, which a merge of commits misses. So a dirty checkout is judged on the branch,
with its own checker, and records no mark. A checkout that holds the base is its own merge.

A detached HEAD records no mark on either path, since no branch holds its tree. The second tree
is detached, so its own run records none. The checkout records the tree of the branch where the
merge passes, as `judgeMerged` decides.

- Cost: a conflict blocks each push, since no mark is written. Assumed from GitHub documentation:
  GitHub runs no `pull_request` workflow on a conflicting pull request, so the runner agrees.
- Cost: the second tree holds one more checkout and what the suites restore there. Measured with
  `du` on 2026-11-15, on the four-core Intel Xeon 2.10 GHz container, after one `koch check` of a
  branch that changes `curator/audit`. The second tree held 99 MB: the checkout, and 79 MB that the
  suites of `curator/audit` wrote. Its build held 27 MB.
- Assumed: a second tree takes on what the suites of each project restore, as the branches it
  judges touch that project. Measured with `du` on 2026-11-15, the ignored state of the primary
  checkout of the same container held 573 MB.
- Cost: two runs of `koch check` at once in one checkout share one second tree and one build.
- Two runs at once in two worktrees both write `origin/main`. Where `main` moves as both fetch it,
  git refuses to lock that ref for one of them. So `fetchMain` tries at most three times, and raises
  any other failure at once. A test of `suites/test_tree.nim` moves the ref behind a fetch of git.
  - Measured on 2026-12-22 with git 2.43.0: a plain fetch failed in 118 of 180 runs, and `fetchMain`
    in none. Those were 60 rounds of three worktrees that fetched at once as `main` moved.
  - Cost: it reads the words of git. Assumed from the source of git: 2.51 to 2.53 word the refusal
    otherwise. The test prints those words itself, and no run drove such a git.
- Rejected: a ref of its own for each run, since each reader of `origin/main` would then change.
- Cost: `merge-tree --write-tree` needs git 2.38 or newer. Assumed from the release notes of git
  2.38.0, which add that mode.
- Cost: a move of the main checkout breaks the link of its second tree. Run in the moved
  checkout, `git worktree repair <second tree>` repairs it, and `git worktree repair` alone does
  not. A linked worktree that moves keeps its second tree, since the git dir that holds it stays.
  Verified by hand on 2026-11-15, in a throwaway repository with git 2.43.0.
- Cost: `git worktree list` names each second tree. `git worktree remove` of a checkout deletes
  its second tree with its git dir, and leaves the entry of that tree as prunable. Then
  `git worktree prune`, or `git gc`, clears it. Verified by hand on 2026-11-15, in a throwaway
  repository with git 2.43.0.
- Verified by `suites/test_merge.nim`, over real git on throwaway repositories. It holds the case
  of #893: the second tree holds the checker of the base, and lines of the branch alone. It also
  holds a conflict, a dirty checkout, a checkout that holds the base, a worktree, and a tree that
  stays. A stub compiler holds the build, its pin, its cache and each path of its key.
- Verified by `suites/test_merge.nim` for `judgeMerged`, the path that `koch check` takes. Drift
  comes first, and a failed run of the koch of the merge records no mark. A passed run records the
  tree of the branch, and a detached HEAD records none. A failed build, and a pin that no compiler
  serves, each give one finding, exit 1 and no mark. A deleted second tree is added again.
- Verified by `suites/test_merge.nim` for `judgeCheckout`, which chooses between the second tree
  and the path in place. It holds `recordMark`, the mark of a run in place, too. `koch.nim` calls
  the first, and its path in place calls the second.
- Cost: no suite runs subcommand `check` of koch, so parts of `koch.nim` hold by hand alone. They
  are the checks of `checkInPlace`, their order, and its call of `recordMark` after a green run.
  They are also the `check` arm: its fetch of `origin/main`, and the proc that gives `checkInPlace`
  its branch and base.
- Verified by hand on 2026-11-15, by a read of those parts and two runs of `nim r koch check`
  on `curator/second-tree`, the branch of #893. Before a merge of `origin/main`, it merged in the
  second tree and recorded the tree of the branch. After that merge, it ran in place and
  recorded the tree of HEAD.
- Verified by hand on 2026-11-15: the suite fails on each of these faults, put on purpose into a
  scratch copy of `merge.nim`. They key `koch.nim` and `koch.nim.cfg` alone, build inside the second
  tree, or clean with no `-d`. They clean a folder that is no worktree, or add with no `--force`.
  They mark on each exit, drop or zero the exit of a finding, or skip the run of a detached HEAD.
  They judge in place no checkout, mark a detached HEAD in place, or merge each checkout.
- Verified by hand on 2026-11-15, in the throwaway clone that Drift names. A passed merge records
  the tree of the branch, so `koch hook push` passes its head and refuses the merge commit. A
  conflict gives one finding, and no mark.

## Merges in order

**`koch merges` merges the pull requests that it names in their order, each one into the result of
those before it (`merges.nim`).** A merge can bring a second common ancestor into `main`. A pull
request that merged alone then conflicts, so a test of two branches on `main` as it stands misses
it. Row 61 of #1525 records that case, and asks for a test that a hook enforces.

- **Each best common ancestor is tried alone, with no merge driver, and a conflict from any one
  counts.** Git joins several ancestors into one before it merges. In the case of row 61, that
  joined ancestor hides both conflicts, and each ancestor alone gives one.
- Which ancestor GitHub takes is unresolved. Over the 1,094 merges on `main` that GitHub made, 2 had
  two ancestors. One of those (#16) conflicts from the first ancestor, and GitHub made the tree that
  the second one gives. In the case of row 61, GitHub refused #1796, which the joined ancestor
  merges.
- So a run can name a conflict that GitHub would not find, 1 time in those 1,094 merges. The line of
  such a pull request then says from how many ancestors it conflicts. Rejected: a conflict only
  where each ancestor gives one, since GitHub can take the one that conflicts.
- For each other merge of the 1,094, the run gives the tree that GitHub made. Measured on 2026-12-25
  at `39b3d735`, by a script over each first parent of `main`, with git 2.43.0.
- **Each merge is a commit in a store of its own, which the run removes.** Git then finds the
  ancestors of the next merge itself. The clone keeps none of these commits, so the coordinator can
  run the subcommand. A fetch moves `origin/main` alone, and brings the heads named, which no ref
  holds. Rejected: the merged tree in memory over `git merge-file`, as the script of the coordinator
  had it. That one reads a rename as a delete and an add.
- A pull request that conflicts is left out, and the next ones merge without it. So one run also
  gives the order that merges.
- **The run names each pull request whose commits another one of the run holds**, and each holder.
  A merge of a holder alone then lands both. So a message that gives a part of a chain is found,
  also where the run held the whole chain. A holder that conflicts lands nothing, so no line names
  it. The line stands above both orders, so the last line stays the order that merges.
  - Cost: two pull requests on one commit hold each other, so the run names neither.
- **A shallow clone fetches the whole history first**, since its cut can hide an ancestor. The clone
  that a cloud container starts with is shallow. Rejected: a refusal that asks for the fetch, which
  each delegate would then make by hand.
- Cost: that first run took 9.9 s in a cloud container on 2026-12-25, and a later run over five pull
  requests took 1.3 s. The history of all branches adds about 40 MB to the clone.
- Cost: the run reads no state of a pull request, so a closed one merges as any other. It takes each
  one as opened on `main`. Whether GitHub finds each rename that git finds is unread.
- Settings of the clone that change a verdict take their default there: `merge.default`,
  `core.attributesFile` and `merge.directoryRenames`. Cost: the file `info/attributes` of the git
  dir still names a driver, since git gives no switch for it.
- Cost: a run that a signal ends leaves its folder `koch-merges-…` in the temporary folder.
- Cost: git 2.41 or newer runs it, for `--attr-source`. Assumed from the release notes of git.
- Verified by `suites/test_merges.nim`, over real git in throwaway repositories. It holds the shape
  of the case, the other order, one ancestor of two, a driver, a rename, and settings of the clone.
  It holds a shallow clone, a linked worktree, and a path with a colon. It also holds that the clone
  and the environment stay as they were, after a failure too.
- A subagent compared the subcommand with `git merge` by hand on 2026-12-25, over 20 kinds of
  change. No verdict was wrong. A head with three common ancestors is untested.
- Verified by hand on 2026-12-25 with the built koch. On `096a2d3e`, the chain `1d4f8d54`,
  `939e8668`, `46a5dad7` stops at the third head, in the two files that row 61 names.
- **`stop` refuses a message that gives two merges or more where no run tested them in their order,
  as row 61 of #1525 asks.** That run is one of `koch merges`. For the coordinator, the merges are
  the acts that open with `Merge`, in its table and in its sign-off. For each other role, they are
  the ready pull requests that the next step of its sign-off gives the Architect
  (`checkMergesTested`).
- The run stands in the turn of the message, since each merge moves `main`. The hook reads the order
  that the run printed. So a run in the background, whose output stands in a file, counts for none.
  A run that gave more merges after them serves too.
- A merge that conflicts there is refused as well. The coordinator gives it no more, and a sign-off
  passes where a sentence says so of each one, as `#340 conflicts`. Rejected: the word anywhere in
  the message, since `with no conflict` passed so in the review of #1836.
- Choice: the sign-off of the coordinator counts too, since the Architect merges from it. Cost: one
  more run for each sign-off where two merges wait.
- Cost: these pass unread. An order stands outside a sign-off, or the next step names no number, as
  `merge all four`. So does a pull request of another role that the step gives with no link. Words
  that turn the order round, as `#2 after #1`, read as they stand.
- Cost: these are refused though nothing is wrong. The coordinator takes a merge back in the same
  turn, or the output of the run lacks its last line. A next step that names a second ready pull
  request before `this delegate` reads as two merges.
- Verified by `suites/test_hooks.nim`. Read by hand over 38 past sign-offs of the root curator that
  gave two merges or more: each order was read as written.
- **A message that gives two merges, where one pull request holds the other, is refused too, as row
  67 of #1525 asks** (`koch.held-merge`). The Architect makes each merge by hand. From 23 December
  2026 to 00:02 UTC on 28 December, 222 pull requests took 212 merges. Where each delegate had given
  all that it had ready as one merge, they would have taken 133. That is the most that the rule can
  save, since it joins one subject alone. Read from GitHub on 2026-12-28.
- What a merge says that it holds is no merge of its own, as `merge #340, which holds #331`
  (`dropHeld`). Cost: a merge that follows with `and` alone goes unread too.
- Rejected: a field that names the group of each pull request. Nothing could check it, and each
  delegate would fill it for the few that have a group. Cost: related pull requests that no branch
  joins pass unread, so reading holds the rest of that rule.
- Two pull requests of different subjects can stand on each other. Each one that changes the code of
  a project raises its version, and that line conflicts otherwise. Such a message passes once a
  sentence says of the inner one that it stays apart. Rejected: no way past the refusal, since the
  outer one would then wait for a message of its own.
- **A `reviewer` reads a join only where git needed a hand.** `main` holds 94 merges from 20 to 28
  December 2026 whose subject names another branch than `main`. For 74 of them,
  `git show --remerge-diff` prints nothing. So the full check on the last branch carries the weight,
  since a clean join can break the build as well.
  - Cost: two faults pass both. Two parts can raise one version to the same value, and two rules in
    different sections can contradict each other.
- **A joined merge is as easy to undo as separate ones.** For #1958 with #1898, #1955, #1961 and
  #1971, both ways gave one tree. To take one of these four out then conflicts in 7, 1, 2 and 0
  files, and those are the same files both ways. Read on 2026-12-28, in a throwaway clone.

## Commits

**`type(scope)!?: summary`, with the commit types as data. On a project branch the scope must equal
the project.** The curator root accepts the scope of each project, because a rules change propagates
under the scope of each project. A branch outside the grammar still gets format checking. Cost: the
imperative mood is unverified. Verified by `suites/test_commits.nim`: every type with several
scopes, the breaking marker, rejected forms, and scope enforcement on both project branch forms.

**On a root branch, a scope names a project that the tree of its commit holds, or is `curator`.** So
no new commit takes the old name of a project that moved, as `audit` (#1565). The names come from
the folders of the tree (`namesProject`). The commit hook reads those of the index, which holds what
the commit adds and lacks what it moves away. The push hook, `check` and `check-commits` read those
of each commit. `check-role` reads the title of a pull request against the tree that its merge
gives, since the merge commit takes the title as its subject.

- A commit from before a move keeps the name that its tree had. So a branch that merges the move
  gets no finding that nobody can clear.
- A project branch keeps its one scope, so this rule adds no second finding there.
- Rejected: a list of old names, since each move would need a row there.
- Cost: one more call of git for each commit of the branch. A commit that removes a whole project
  takes `curator`, since its tree holds that name no more.
- Cost: the scope of another project that stands still passes on a root branch.
- Verified by `suites/test_commits.nim`, `suites/test_tree.nim`, `suites/test_hooks.nim` and
  `suites/test_role.nim`. No suite runs the subcommands of koch, so none holds that koch passes the
  names on.

**A subject is at most `SUBJECT_MAX` runes, which is `LINE_MAX`, the limit of a line of source
(XI.1).** Branch commits carry no ` (#N)` from a squash merge, so the check counts the subject as
the delegate wrote it. Cost: subjects on `main` from before the cap run to 136 runes. They stay,
because the check reads one branch. Verified by `suites/test_commits.nim`: a subject at the limit,
one over it, and a subject counted in runes and not in bytes.

**The regression rule is enforced, and not hoped for.** `check-commits` reads the subjects
newest first. It demands that the commit immediately before every `fix` is a `test` of the same
scope, one test to one fix, with nothing between them. So the priority of the Architect,
"every mistake becomes a test", holds by a check and not by prose alone.

- The subjects keep each line of history together (`git log --topo-order`). In order of date, a
  merge of a branch built at the same time puts its commits between a test and its fix. Verified
  by `suites/test_tree.nim`, with two branches whose dates interleave.
- Rejected: any earlier `test` of the scope on the branch. One token test then satisfies every
  later fix, so it measures the order of kinds and nothing of the pairing.
- Rejected: a match across the history of `main`, which needs the whole log. It would still
  pass a fix whose test landed years earlier under a different intent.
- Cost: a fix whose test already sits on `main` needs a test here, or another type. The escape
  is honest, because a change that needs no new test is not a `fix`.
- Cost: a `revert` or a `docs` between the pair breaks it, and so does a second fix on one
  test. Three tests and then one fix pass, because only the commit before is read.
- Verified by `suites/test_commits.nim`. The pair passes, and tests before the test pass. One
  finding comes from a fix alone, from a test after its fix, and from the test of another scope. One
  comes from a second fix on one test, and from a commit or a revert between them.

**A body is in sentence case, with one sentence to a line (XI.4).** Each line opens with a
capital, a digit or a code span. It ends on `.`, `!`, `?` or `:`, and holds no second sentence.
The trailer block is skipped, and so are fenced and indented code. A list marker is read past,
so each list item is held as a sentence too.

- Measured before the check, over the last three hundred commits on `main`. Half of the bodies
  with text wrapped a sentence across lines, the curator's own included. The check reads a
  branch, never the history, so it holds from the next commit on.
- Cost: a sentence boundary is a stop, a space and a capital outside a code span. An
  abbreviation such as `No. 3` then reads as two sentences, and STE writes such words out.
- Verified by `suites/test_commits.nim`. A wrapped line, two sentences on one line and a
  lowercase line each fail. A list, a code span, a version number and a fenced block pass.

**The record travels in a `docs` commit of its own.** A commit that touches `PROVENANCE.md` and
any file but Markdown is a finding. Measured over the same history, one commit in twenty mixed
them, most of them renames that the record cites. A rename and its record then take two commits.

- The message hook reads the body and the staged paths, so a delegate hears both before the
  commit lands. `check` and `check-commits` read each commit of the branch through `diff-tree`.
- Verified by `suites/test_commits.nim` and `suites/test_hooks.nim`.

**Each change of a file that the portable charter distils ports, or says that nothing ports.** The
check reads the commits of the branch, newest first, for a change of a file in `SOURCES_PORT`. That
commit or a later one changes the core or a style, or closes with the trailer `Port: none`. A port
or a trailer speaks for its commit and for each earlier one of the branch. The finding rests on the
whole branch, so it names no path, and duty 3 holds none of it.

- Rejected: a stamp of those files in a row of the record of the portable charter, moved by hand
  (`curator/wayfarer/PROVENANCE.md`, Port of the charter).
- Cost: the check holds that a delegate weighed the port, and never that the port is whole.
- Cost: in a stack, a port of the later branch covers a change of the earlier one. The check of the
  earlier branch reads its own commits alone, so it still holds that change. A port on one side of a
  merge can cover a change on the other side too, since git lists each side apart.
- Cost: a change that only a merge commit makes passes unread. A change that a later commit reverts
  still takes a trailer.
- Verified by `suites/test_commits.nim`, for each source. It holds a port and a trailer before, in
  and after the change, a record that ports nothing, and forms that are no such trailer.

**Each merge keeps each `##` section that one parent added to a `PROVENANCE.md`, as the Architect
ruled D5 a on #1086.** A merge is each commit of two parents or more in `origin/main..HEAD`, and
`check-commits` alone runs the check. A heading that a parent holds and no merge base holds is one
that it added, so a heading that one parent removed passes. The finding names the record, the
heading and the merge (`sections_kept.nim`). The check reads no text in a kept section.

- Choice: where a parent deleted a record that the merge lacks, the merge takes that deletion. A
  move of a project deletes the record at its old path. Cost: a section that the other parent added
  goes with it. A merge that deletes a record both parents hold passes too, where neither added one.
- The finding names no path, so duty 3 holds none of it, and it names no line. In the case as found,
  a curator branch lost sections of a contributor record, and a finding at that path is held.
- Cost: the check reads each merge and not HEAD, so a later commit that restores the section clears
  no finding (by hand, git 2.43.0, 2026-11-28). Only an amend before the push clears it.
- Cost: an octopus merge takes the base of all its parents, so it can name a loss that two merges
  would not. A heading in a `~~~` fence reads as a section, as it does for the stamp.
- Assumed: the merge ref of the runner and the second tree pass, as a clean merge keeps added lines.
- Over the 14 merges of `curator/walk-rules-int` at `1c103001` past `6c833a6b`, `koch check-commits`
  took a median of 1.50 s before the check and 2.69 s with it. Each took ten alternating runs, with
  `date +%s.%N`, git 2.43.0 and Nim 2.4.2 on 2026-11-28. The time `koch check` adds is unmeasured.
- Verified by `suites/test_sections_kept.nim`, over real git. It holds the case as found, each state
  of one heading at the merge base, each parent and the merge, and merges of other branches. By hand
  on 2026-11-28, it fails on two faults put into `sections_kept.nim` on purpose. One puts the
  finding at the path of the record, and one takes no deletion. At `5ffcb104`, against `5068b537`,
  `koch check-commits` names `## Live replies` and `## Tag page` of `rictadni`, and
  `## Node packages` of the audit.

## Role

**The opening line of a pull request and its labels are the role that its branch names.** The
runner holds it to that before the merge. The role line says who speaks, and the label says
whose work it is. On a pull request both are the role of the branch itself. So `parseBranch`
derives one string through `nameRole`, and the check is equality rather than presence.

**The job `label` adds the role label before `check-role` reads the labels, as the Architect
ruled on #845.** It cuts the last part of the branch, for the three shapes of the grammar alone.
It holds `issues: write` and `pull-requests: write`, and it checks out no code. `check-role`
checks out koch and holds no scope that writes. So no code of a pull request runs with a token
that can write, as `watch.yml` and `ledger.yml` hold for their own events.

- The label goes through the REST endpoint of the labels of an issue. Assumed: that endpoint
  creates a label that a new project lacks, as `CONTRIBUTOR.md` says of each label applied.
- Assumed, from GitHub documentation (Triggering a workflow): an event of the token of a run
  starts no other run. So the label starts no second run of `role`, and `check-role` reads it
  in the same run.
- `check-role` runs after `label` unless the run is cancelled. Assumed, from GitHub
  documentation (Using jobs in a workflow): without that condition, a failed `label` skips
  `check-role`. Assumed, from GitHub documentation (Using conditions to control job execution):
  a skipped job counts as passed, even as a required check.
- `labeled` and `unlabeled` start `role`, so the job adds again a role label that a person
  removes. A label that a person adds runs the check again.
- The event is `pull_request`, and never `pull_request_target`. The workflow then comes from
  the branch, so a pull request tests its own jobs on the runner (duty 2). Each branch comes
  from the one account that can already write, so no code of a pull request gains a power.
- Cost: the shell holds a second copy of the grammar, and it reads no list of domains, because
  it checks out nothing. A branch that names a domain that does not exist gets a stray label,
  and `check-scope` still fails it.
- Cost: no suite reads the pattern of the branch in `label`, or the condition `!cancelled()` of
  `check-role`. The runner and the hand check below hold both.
- Cost: a pull request from a fork gets a token that only reads, so a person adds its label.
- Cost: `workflows.nim` reads the `permissions` block at the top of a workflow alone. So no check
  reads the grant of `label`, and no check holds that `check-role` writes nothing.
- Verified by hand on 2026-11-15. The step of `label`, read from the workflow file, ran under
  `bash` with a stub for `gh`. Each of the three shapes posted its role, and a branch with a
  domain that does not exist posted a stray one. Each branch outside the grammar posted nothing.
  `yq` read the jobs, their grants and the condition of `check-role` as written.
- Unverified on the runner: only a stub for `gh` drives the step.

**The body comes from the event payload, and the labels come from the API.** The job passes
the body as `ROLE_BODY`, and the label names as `ROLE_LABELS`, a JSON array. `gh pr view` with
`--json labels` reads the labels that stand at the moment the check runs. The read is its own
shell assignment. Under `set -e`, a failed substitution that only sets a variable for one
command goes unseen. Koch would then read the empty list as a missing label.

- Rejected: the label list of the event payload. It holds the labels from before `label` ran,
  so it is empty on `opened`.
- Cost: the `pull-requests: read` scope, and one API call for each run. The read is shell
  inside `role.yml`, so no suite drives it.

**`role.yml` is its own workflow, apart from `check.yml`.** It must fire on a label event, and
in `check.yml` that event would run every job again. Its `concurrency` group carries the action
of the event. So `opened`, `labeled` and `ready_for_review` do not cancel each other, while a
stale run of one action still cancels. A cancelled run is not a success, and where it lands
last, the required check stays blocked with nothing to fire it again.

`ready_for_review` is a trigger, because a delegate fixes the line in a draft, and a pull
request marked ready must be asked again. An unfilled template opens `**Role:** <!-- … -->`.
So the line is read with any trailing comment dropped, and it then fails equality rather than
passes as a line that names nothing. The echoed line is cut at `ECHO_MAX` runes, because a body
may open with a whole paragraph, and the finding is read in a log.

- Rejected: the daily read of the ledger alone. It samples open items once a day and reports
  after the merge. Of 123 pull requests merged in the week to 2026-09-14, 14 were open at any
  of its runs, because half live under half an hour.
- Rejected: `opened` dropped from the trigger. The check then says nothing to a delegate who
  opened a pull request wrongly, which is the reason it exists.
- A missing role label takes one finding, which names the job `label` as what adds it. The finding
  stays red, because a green run on an empty list would let a pull request merge with no label.
- Cost: an issue carries no branch, so which label it needs stays a judgement, and stays the
  ledger's. A comment is unreachable, and that is what remains of the first checklist rule.
- Cost: the labels are searched for the expected string rather than compared whole. A role
  label joins when work hands across, and role labels are never removed. The `architect` label
  marks a state and comes off, and the search passes over it.
- Cost: `check` cannot run this subcommand, because it has no pull request to read. It is the one
  check that a delegate meets on the runner rather than before a push.
- Verified by `suites/test_role.nim` on the line reader, the cut, and each arm of the grammar.
- Verified by hand with `nim r koch check-role`, recorded 2026-09-14. Pull requests replayed as they
  stood before they were fixed, with neither line nor label, report both findings each. Pull
  requests of each role, as they stand, report none.

**The coordinator opens no pull request, so `check-role` never reads it.** It opens issues and
comments, and its branch takes no commit. Its role string is `coordinator`, which `isStringRole` in
the `body` hook accepts (section Hooks on messages).

**The role line may stand below the block that a harness writes above it, as the Architect
ruled on #845.** `HARNESSES` in `role.nim` holds one entry for each harness that writes such a
block, and each entry lists the shape of each of its lines. A shape is known by its two ends,
and never by the words of the harness. The entry of Claude Code is one line of HTML comment,
then one italic line. A harness that writes nothing above the role line needs no entry.

- `lineRole` passes a block only whole and in its place. So a lone marker, a lone credit line or
  any other comment reads as the opening line, and fails.
- Where a line that no listed block holds stands above the role line, the finding quotes each
  line above it. A curator then adds the entry of the new harness. The quote holds the role
  line, and at most `LINES_QUOTED` lines above it, twice the longest listed block. A body with no
  role line quotes its opening line alone.
- The opening is read outside fenced code, so a role line that a fence quotes is no role line.
- Rejected: the words of the harness, held as data. Each change of its words fails every such
  pull request, while the suite stays green, because its fixture copies them.
- Rejected: a skip of every leading comment and every italic line. Any count of stray lines
  would then pass where the role line belongs.
- Rejected: a request to each delegate to leave the block out. The harness marks the block as
  required, so the delegate would meet two rules that disagree.
- Cost: stray lines in the shapes of a listed block pass above the role line, as the block does.
  An italic line in asterisks is another shape, so a harness that turns to it fails until its
  entry changes.
- Cost: a marker with no credit line fails, as a block that is not whole.
- The `body` hook reads the line through `lineRole` too, and quotes through `openingQuoted`. So
  hook and runner agree. The ledger reads the block more loosely (section Ledger).
- Verified by `suites/test_role.nim`: a body below the block reads as the body alone, with `\n`
  or `\r\n` line ends. So does a body below a block in other words. Each stray part of a block
  reads as the opening line. The bound is twice the block of Claude Code, and a quote up to it
  shows no cut. A body with no role line quotes its opening line alone.
- Verified by hand with `koch check-role`, built from the branch, on 2026-11-15. The body of
  #449, below the block of Claude Code, takes no finding on its role line.

**The title of a pull request holds the grammar of a commit subject.** The merge commit takes
the title as its subject, and `main` takes no rewrite after. So `checkTitle` holds the title to
what `checkCommits` holds for each commit: the grammar, the scope that the branch requires, and
`SUBJECT_MAX`. The job passes the title as `ROLE_TITLE`, from the event payload. The `edited`
event runs the check again after a rename. The Architect ruled this check on 2026-10-04.

- `scopeRequired` in `commits.nim` names the scope for both checks, so the two cannot drift.
- The form of a title is its grammar, its width, and no closing keyword before an issue. The title
  alone decides each of them, so `checkTitleForm` holds them. The hooks `body` and `bash` call it
  before a title is posted, on a create, an update and a rename (section Hooks on messages).
- The hooks read no scope, since only a create names the branch that the scope needs. Of the 86
  runs of `role.yml` that failed up to 2026-12-31, 73 still have a log. The width of a title failed
  in 33 of them, its grammar in 7, and its scope in none.
- Cost: a rename through the `issues` endpoint names no pull request, so the hook reads no title
  there. `check-role` reads it at the `edited` event.
- Cost: the merge adds ` (#N)` to the title, so a subject on `main` can pass `SUBJECT_MAX` by a
  few runes. `check-commits` reads no subject of a merge commit, so no check reads that width.
- Verified by `suites/test_role.nim`. Titles in form pass, and so does a branch outside the
  grammar. The title of #463 fails, as do a final period, a capital summary, a scope off its
  branch, and a width over the limit. Verified by `suites/test_hooks.nim`: a title of each fault
  is refused before each call, and a title that only the shell knows is refused as unread.
- Verified by hand through koch built from the branch, on 2026-12-31. `koch hook body` refuses a
  rename by the GitHub tool to 105 characters, and passes one in form. No suite reads that call of
  `koch.nim`.

## Body of a pull request

**A pull request body holds the form of the template, as the Architect shaped it on #845.** It
holds What, Why, Evidence and Next steps, once each and in that order. Each section opens with a
summary of one to three sentences, then its points. At most `CHARACTERS_BODY` characters show
while each fold is closed, and a link counts by its text. So the Architect skims the whole of
what merges at the gate, and evidence costs no room.

`checkBodyPull` in `role.nim` holds the form. `check-role` calls it at each event, and the `body`
hook calls it at each create and each update of a pull request. So the rule lives once, and the hook
and the runner agree. The hook holds no rule of its own (section Hooks on tool calls).

- Cost: no suite drives `koch check-role`, so no suite reads its call of `checkBodyPull`. The
  runner and the hand check of #449 below hold it.
- The headings are read through `sections`, outside fenced code and comments. So a sign-off that
  a fence quotes, as the body of #895 does, cuts no section.
- A summary is the first prose block of a section, on its first line that holds text. A list
  item, a table, a quotation, a heading, fenced code or an HTML tag there opens no summary.
  `sentences` of `english.nim` counts the sentences of the summary.
- Every open body is read by the same rules at its next event, as the Architect ruled on #845.
  No cutoff by date or number stands in `role.nim`.
- Rejected: a limit of 2,000 characters, too tight once each section opens with a summary (#845).
- The example of #845 keeps two refusals of the hook: a keyword that closes #783 inside a point,
  and a point of 26 words. So the template asks for `Closes #N` alone on the last line.
- Verified by `suites/test_role.nim`: each heading missing, doubled, or turned with the next,
  and a heading in a fence or a comment. It also holds each shape that opens no summary, and a
  summary of four sentences. Verified by `suites/test_hooks.nim`, for the form on each tool and
  for the example.

**The count reads what shows while each fold is closed.** `textShown` drops each comment, since a
comment renders as nothing. A fold, from `<details>` to its `</details>`, shows the text of its
`<summary>` alone. A link shows its text alone. The last italic line below a `---` rule is the
footer that the proxy appends after the hook reads the body, so it shows nothing. A `\r` shows
nothing, since a body edited on GitHub ends each line with `\r\n`.

- Each mark is read outside code. So a tag of a fold, a comment or a link inside a code span or
  a fence shows whole.
- A closing tag of a fold with no fold open does nothing, so the next fold shows its summary alone.
- Blank lines may stand between the `---` rule and the footer.
- The credit of the harness at the end of a body counts, at 85 characters by its link text, as
  the Architect ruled on #845. So `role.nim` holds no words of a harness.
- The example of #845 applies the form to #790, and shows 2,108 characters. That is 2,046 outside
  its fold by link text, as the review on #845 counts them, and the summary of the fold.
- Cost: a fold marked `open` shows its points, and they count as folded. A last italic line
  below a `---` rule counts nothing, whoever wrote it.
- Cost: a link written as a reference counts in full. So do a link and a code span that wrap over
  a line end, since `markdown.nim` reads both inside one line.
- Verified by `suites/test_role.nim`, for each law above, the fold marked `open`, the credit and
  the example. The bound counts characters, and the suite fills it with a character of two bytes.
- Verified by hand with `koch check-role`, built from the branch, on 2026-11-15. The example of
  #845 takes no finding. The body of #449 takes the finding of its five old headings, and one
  for its 4,908 characters shown.

## Assets

**One declaration of every file fetched at build time, in `assets.nim`.** CONTRIBUTOR.md names
the class: a font face, an image or any other binary, which is never committed. Each one is
recorded with origin, version, licence and checksum. The store is that class kept once, rather
than once for each project.

Two tables hold the rows: `ASSETS` each font face, and `ARCHIVES` each other file. The row of a
font face is file, address, digest and the codepoints that the file maps. The first three are what
any such file needs, and the fourth is the font face's own. **An asset that wants a field neither
row holds is a change, and not something these shapes answer.** A variant set is such a field. The
header says so too.

**Each address names a version or a commit, so the bytes behind it stay.** A test of
`suites/test_assets.nim` reads each folder of each address of both tables. One of them must be a
whole commit, or end with a version of two numbers or more. The test also refuses eleven addresses
that move, as one that names a branch, `HEAD`, or `@latest`.

- Cost: an address that pins its bytes by other means, as by a time, needs a change of the test.
- Unchecked: a version that its host reads as a range, as `@5.2` of jsDelivr. The digest then
  refuses the new bytes, as it does where a release replaces its file.

- **Each font face row carries the codepoints that its file maps, as ranges.** The coverage check
  reads rows and never bytes, because the static pass fetches nothing. `suites/test_assets.nim`
  reads the `cmap` of each file and holds the row to it. So a new digest with old ranges fails,
  and the failure prints the ranges to take.
- Verified by a fault put in on purpose, 2026-10-04. One bound of the Noto Sans Math row, one
  codepoint short, fails that test, which prints the true row beside the stale one.
- The ranges take the spelling of `fc-query --format='%{charset}'`, so a curator can check a row
  with a second reader. Fontconfig 2.15.0 printed the same text as the reader of the suite for
  every file of the store, 2026-10-04. Control characters are left out, because none draws.
- Font faces that map one set share one constant. Upright Noto Sans and Noto Serif map one set at
  every weight, and the three files of Commit Mono map one set. A font face whose bytes move splits
  from its constant.
- **`font_files.nim` reads `woff2` through `libbrotlidec`, which it loads at run.** No Nim import
  decodes Brotli, and a codec is an external concern (Article II.8). A machine without the library
  fails each read of `woff2` by name, and every other suite still runs. Rejected: `fc-query` as the
  reader, which adds fontconfig to every machine and reads its charset rather than the `cmap`.
- Cost: the test fetches each font face that the store lacks. Measured on 2026-11-17 in the cloud
  container of Claude Code, at `32b589292`. Each range holds three runs, from the start of the
  suite to its exit. Into an empty store, it fetched 5,670,612 bytes in 3.8 to 5.0 s, and warm it
  took 0.078 to 0.085 s. With one entry removed, it took 0.32 to 0.47 s, and wrote that entry
  alone. The `test` job of `curator/overseer` restores an entry of its own (`## Driven checks`).

The name is general, and names no class of file. So a second class needs no rename across
projects that a curator may not edit.

The store exists because Article X.8 gives the same families to every presentation target, so
a second target repeats the pins of the first. Two pins of one file, each in its own
`tools/build.nim`, are a copy that no real constraint forces (Article II.9). Nothing tells such
a copy from two different font faces.

- **The digest is the curator's, and the choice is the project's.** The store says what bytes
  `NotoSans-Regular.ttf` is. It never says which font faces a target wants, and the targets differ:
  one draws maths and symbols, and the other italic serif. What stops being written twice is
  only what is identical, so the autonomy that CONTRIBUTOR.md argues for is untouched.
- The store is the **first shared build input** of the repository, and the binary of `buf` is
  the second. Compilers are pinned for each project in nimble files, Atlas checkouts for each
  project, and npm for each project, all deliberately. The bytes of a font face, or of an
  archive, are the same file for whoever fetches them.
- **Keyed by digest, and never by name.** Two projects that ask for one font face share one entry
  by construction. A moved pin is a different entry rather than a stale one. `check.yml`
  gets the same property from a cache keyed on the file that holds the digests, one layer
  down. The store sits at `~/.cache/koch/assets`, outside the checkout, because the audit reads
  untracked files. It is the store of koch, while the cache of compilers, `~/.cache/knoller/nim`,
  belongs to knoller and koch uses it.
- **Pages and the desktop atlas embed whole Noto font faces, from the Noto release (Article X.8).**
  Noto was chosen so that no character of a page falls outside its font faces, and a subset undoes
  that. The rows hold each whole font face that a page draws, as TrueType, which `@fontsource` does
  not ship. Where two projects pin one file, they pin one digest.
- **The store declares no Noto subset, and `suites/test_assets.nim` holds it so.** Every Noto
  row is a TrueType file of the Noto release. `koch fetch-assets` refuses a file that no row
  declares, so no page can ship a Noto subset.
- **The fonts of zbalermorna come from one commit of `jackhumbert/zbalermorna`**, since that
  repository tags none of them. `contributor/bangu/rictaigau` asks for them (#2346), and its record
  takes the licence of each with the page. Read on 2027-01-02, in the files and at that commit:
  - The file of Balvi says that it changes Exo, and the file of Crisa that it changes Lato. Each one
    names the SIL Open Font License 1.1.
  - The files of Manri and Drakono name no licence, and say `Copyright (c) 2019, Jack`. The file
    `LICENSE` of their repository puts its software into the public domain.
  - The file of Dunda says that it changes a font of Johan Winge. Its field of licence holds the
    words of Lato, which are no leave from Winge.
    [The page of the fonts](https://jackhumbert.github.io/zbalermorna/fonts/) names that font as
    Tengwar Annatar.
  - The readme of Tengwar Annatar gives free use in work that is not commercial. It lets others pass
    on the unmodified files alone, all of them and for no fee. It says nothing of a changed copy.
    The card of #2342D3 links that readme, on a site of fonts.
  - The Architect ruled Dunda in with that known (#2342D3), and its row can leave again. No copy of
    it stands in this repository.
- **Commit Mono keeps its Latin subset.** Article X.8 binds Noto alone, and Commit Mono is no
  Noto. Its two `woff2` rows are the only subsets of `@fontsource` in the store.
- Cost: a whole font face is 610 to 780 KB of TrueType, where its Latin subset is about 13 KB. A
  page that inlines it as base64 carries about a third more again.
- One digest reader serves both fetches. `fetchLanding` reads the bytes that it fetched through
  `digest` of knoller, so the parse that the suites of knoller test also guards the store.
- Verified by `suites/test_assets.nim`. Verified by hand with the built `binaries/koch fetch-assets`
  on 2026-10-04, in the cloud container of Claude Code, into an empty store. Three whole font faces,
  2.0 MB, fill it in **1.5 s**. The same call warm takes **0.002 s**, and fetches nothing.
- Verified by faults put in on purpose, on 2026-09-10. A font face that nobody declares is a
  finding, which names the table to add a row to. Alter one declared digest in its last character,
  and the fetch refuses the bytes and **leaves the store empty** rather than keeps them.
- Cost: the store grows and nothing prunes it. A font face is less than 1 MB, and an archive or a
  model is 2 MB to 132 MB. A fetched compiler is about 140 MB, and a built one about 2.4 GB. So
  one pin of a browser or a model outweighs all the font faces, which hold 5.9 MB.
- **The Nim tarball is deliberately not here.** It is fetched and checksummed too, but its
  digest comes from the sidecar of upstream at fetch time, rather than from this table. It is
  stored *unpacked by pin*, because the rest of koch resolves toolchains by pin. The trust
  model and the key both differ, so `compilers.nim` of knoller keeps it, rather than this table
  pretends that one shape serves both.
- **The declaration is published, so no consumer parses this source.** `koch fetch-assets` that
  names no file writes every row as `<file> <digest>`, one to a line. Rejected: a consumer that
  reads `assets.nim` as text, which is a second parser for a format that only this module owns.
- Two columns rather than three: the address is the business of the fetcher, and the digest is
  what a consumer checks bytes against. Neither column can hold a space, so `split` reads a
  row. **A row never reads as a path, and the suite holds it so.** The subcommand prints paths where
  files are named, and rows where none are. Both contributor builds tell those apart by shape
  alone: one keeps the lines that `fileExists`, and the other the lines that start with `/`.
- A row that looked like an absolute path would be copied as a font face by one build, and counted
  as served by the other. Neither project can check that. The store owns the shape of the row,
  so the store holds the law.

**A fetch that fails names its cause, and a run of the suite waits on the bytes that the digests
pin.** The routine `fetchLanding` takes a landing path, an address and a digest. It gives why the
bytes did not land, and an empty answer means that they landed. One removal clears the landing
path for both causes of a failure.

A fetch that fails writes one line, `lineFailure`, to the log that `serveAsset` takes, which is
stdout unless its caller names another. The line names the file, its address and the cause. The
cause is what curl printed, with its lines joined by one space in `causeCurl`, or the digest that
the bytes carry. Curl 8.5.0 prints error 60 over six lines, so the join keeps the line whole.
Where curl prints nothing, the cause is its exit code. So the log of a run names the cause of each
fetch that fails.

- Rejected: a retry of the fetch. A check that waits on the network would then answer variance
  with a retry, which `CONTRIBUTOR.md`, Tests are paramount, forbids. That rule asks a check to
  wait on what it really waits on. The suite waits on the bytes of each font face, which their
  digests pin, so the runner keeps those bytes.
- **The `test` job of `curator/overseer` alone restores the store, under a key of its own.** Its
  suite is the only one that reads the store, and it fetches each font face row that the store
  lacks. `actions/cache` saves only where the key missed and the job passed. So each entry that
  this job saves holds every font face row, and it is the one writer of its key.
- The key `assets-overseer-<os>-<hash>` and the key `assets-<os>-<project>-<hash>` of `drive`
  differ at their eighth character. So neither `restore-keys` reaches the entries of the other job.
  The rules of each save are read in the `README.md` and the `action.yml` of `actions/cache` v6,
  2026-11-17.
- No step makes the path. A restore makes it. The log of `drive` shows that the restore runs
  `tar -xf -P -C`, and in a probe on 2026-11-17 that made a missing path. Where the restore
  misses, the suite writes the store itself.
- Rejected: the key of `drive` in each `test` job. The first job to finish takes each new key, so a
  job that fetched nothing would save it without the new rows. `check.yml` gives the figures.
- Rejected: `actions/cache/restore` of the entry of `drive`. That entry holds what one
  project fetches, which need not be every row that the suite reads. So the suite would fetch the
  rest on each run.
- Cost: one more entry, of the font faces alone, 5,670,612 bytes raw. On the runner, 2026-11-17,
  its first save sent 2,467,703 B in about 0.9 s, and a restore of it took about 1.2 s. After that
  exact hit, the post step saved nothing, as the log of the job shows.
- Verified by `suites/test_assets.nim`. A fetch that curl fails gives the error of curl, and a
  fetch of other bytes names both digests. No bytes stay at the landing path in either case.
  The suite also joins the six lines of error 60 into one, and holds that the line names the
  file, the address and the cause.
- Verified by `suites/test_assets.nim` through a fake `curl` first on `PATH`, which fails with no
  network. Through it, `fetchLanding` gives the cause that `causeCurl` reads, and `serveAsset`
  writes the line to its log. The flush after the line is not held: the test closes the log, and
  that flushes it. Where the fake cannot run, as from a mount `noexec`, both tests skip with that
  reason, and reach no network.
- Verified by hand with curl 8.5.0, in a cloud container, 2026-11-17, with the network cut by
  `unshare -n` and no proxy set. `koch fetch-assets NotoSans-Regular.ttf` failed with the line,
  which names `curl: (6) Could not resolve host: cdn.jsdelivr.net`, and the store stayed empty.
- Cost: a cold store still waits on the network. On the same machine and date, a cold run of the
  suite failed through the proxy. Its line named `curl: (18) Transferred a partial file` for
  `NotoSansSymbols2-Regular.ttf`, and the store kept no bytes of it.

**A `/common/` tree is deferred.** The bar for admitting anything to one: the curator and at
least two contributor projects use it, and each of them is named. A later refactor can then
tell a common project nobody needs from one everybody does.

The store is the only thing in the repository that clears that bar. Compilers, Atlas checkouts and
npm are pinned for each project deliberately, and a tree with one inhabitant is a rename with a
migration attached. So the published contract above serves, and the tree waits for a second case.

**If it is ever built, the curator writes it and contributors only read it.** A shared tree
that a contributor may write is a scope boundary the branch grammar cannot check.

## Archives in the store

**The store holds archives beside font faces, in a table of their own.** `drive` of ricyso'o runs
the headless shell of Chrome for Testing, pinned, by ruling D1 a of #864.
Each delegate pins each browser that its project drives. An archive maps no codepoints, so its
row is the name, the whole address and the digest. Its name carries its version, since each
release keeps one upstream file name, `chrome-headless-shell-linux64.zip`. The project unpacks
it under `build/`, so the store holds its bytes alone, and trusts them as it trusts a font face.

- Verified on 2026-11-11. `koch fetch-assets` filled an empty store with the 119,809,080 bytes of
  the archive in 4.8 s, under its digest, and served it warm in 0.13 s. Unpacked, it prints
  `Google Chrome for Testing 153.0.8010.12`. The Playwright of a delegate container carries the
  same version, as `chromium_headless_shell-1243`.
- Rejected: the Chrome of the image of the runner, and the package `chromium` of Ubuntu, which
  installs a snap. No pin holds either. Rejected: the Chromium that Playwright fetches, since it
  comes through node, which the ruling on #859 takes away from ricyso'o.
- Cost: the suite fetches no archive. So a wrong digest shows at the first fetch of its project,
  which refuses the bytes. The digest of this row was read from the bytes by hand on 2026-11-11.
- Cost: a cold store of a job that asks for the archive takes 119.8 MB more. `check.yml` caches
  the store on the hash of `assets.nim` in `drive`, and in the `test` job of `curator/overseer`. So
  each new row starts a new entry of each cache.

**Two rows let a check compile the Kotlin of an Android app** (#2112). They give the compiler of
Kotlin 2.5.0 (Apache 2.0), and the library of Android 35, revision 2, whose calls it checks. Android
comes under the licence of its own kit. So the repository holds its address alone, and no copy. The
project unpacks both under `build/`, and runs the compiler with a Java runtime of its machine.

- Verified on 2026-12-31. `koch fetch-assets` filled an empty store with the 91,490,731 and
  64,273,788 bytes in 1.5 s, and served them warm. The first digest is the one that JetBrains
  publishes beside its archive. The list of Google gives the size and the SHA-1 of the second.
- Verified by hand on the same day, with Java 21. The compiler took 3.9 to 6.2 s for two classes. It
  refused one misspelled call of `WebSettings`, with its file, line and column.
- The name of the package of Google holds its version and its revision, and its folder holds
  neither. So the test of addresses takes that form for that host alone.

**The same table holds the speech model of `tsicrepu`, which its project reads as it stands**
(#1581). The Architect ruled that a published model hears first (#919D1 a). Three rows give ONNX
Runtime 1.32.0 (MIT), then the small ZIPA model and the list of its symbols (CC BY 4.0). Both files
of the model come from `anyspeech/zipa-small-crctc-500k` on Hugging Face, at the commit `dfe87c97`.
Its card gives the checkpoints of `lingjzhu/zipa` on GitHub as their source. The name of each file
carries that checkpoint, `500k`, and the address alone carries the commit.

- Verified on 2026-12-22: the three addresses gave 13,425,244, 131,607,660 and 769 bytes, whose
  digests are those of the rows. `nim r koch fetch-assets` filled an empty store with them in 4.4 s,
  and served them warm in 0.6 s, in a cloud container. The archive holds the text of the MIT
  licence, and the card of the model names CC BY 4.0.
- Cost: a model is no archive, and nor is the WebAssembly below. Yet the table keeps the name
  `ARCHIVES`, which `ricyso'o` cites.

**One more row gives ONNX Runtime 1.31.1 as WebAssembly, for the page of `tsicrepu`** (#1801). It is
one file of the package `onnxruntime-web`, whose manifest states MIT. The page of #1814 loads it
with code of its own, since a page may run no script of a package (Node packages). So the store
holds no loader.

- The package holds no text of a licence, and MIT asks for its text beside each copy. The archive
  for Linux above holds the licence of ONNX Runtime and the notices of its third parties. These
  notices differ from those of 1.31.1 by one part, on Intel MKL, and no sign of MKL stands in this
  file.
- Those notices lack musl (MIT), the library of C that Emscripten links into this file. Its messages
  stand there, as `Value too large for defined data type`. So the page takes that text too, as asked
  on #1814.
- The version is behind the one for Linux, 1.32.0, since npm serves no stable build of that.
- Verified by hand on 2026-12-25: `koch fetch-assets` filled an empty store with the 14,848,852
  bytes, whose digest is that of the row. The package of npm holds the same file, by `sha256sum`,
  and its integrity value agrees with its bytes.
- Rejected: the package through npm, which `koch check` refuses on a page. Rejected: its script as a
  second row, which hides the same package from that check.
- Cost: no lock names this package, so `koch advisories` never reports on it.
- Cost: the runtime asks for its functions by names that each build makes anew. So a new version
  needs a new list in `tsicrepu`. Expected: `drive` of that project fails on a wrong one.

**A release of this repository serves the recordings that test how `tsicrepu` hears, as the
Architect ruled (#1588D1 a).** The archive `tsicrepu-recordings-1.0.0.tar` holds 17 recordings, what
each one says, and `CREDITS.md`. Each one is a file of Wikimedia Commons, taken from a dated copy at
the Internet Archive. Lukys speaks 15 of them (CC BY-SA 3.0), and Nat Krause speaks the poem and the
prayer (CC BY-SA 2.5). Dániel Arató wrote the poem, and the texts of both are CC BY-SA 4.0. The
subcommand `pack` of `tsicrepu` builds the archive, and refuses any other bytes.

- Rejected: a row for each recording at the Internet Archive, whose copies are dated too. Those
  copies end in about 2016, so a later recording needs another source.
- Verified on 2026-12-22: two cloud containers built the same digest, both with GNU tar 1.35. Each
  credit names the speaker and the licence that the archived page of its recording gives.
- Verified by hand on 2026-12-23: `nim r koch fetch-assets tsicrepu-recordings-1.0.0.tar` over an
  empty store fetched the archive from the release, and its bytes gave the digest of the row.
- Cost: the GitHub access of a cloud delegate refuses to make a release. So the Architect publishes
  each one by hand.

**A release of this repository also serves the model that `tsicrepu` taught to hear Lojban live**
(#919). It changes the weights of the small ZIPA model above, and its release gives the licence, CC
BY 4.0, and the credits. No second course gives the same bytes, on any machine, since threads add
in an order of their own. So a lost file cannot be built again. The course of 2026-12-24 taught it,
with the library of PyTorch, and not with the packages below. The list of its symbols is the one
that the store holds already, as that release says.

- Verified by hand on 2026-12-25: `koch fetch-assets` filled an empty store with the 131,602,886
  bytes, whose digest is that of the row. It is also the one that GitHub gives for the file.
- Cost: the table keeps both models, 263 MB together, since the subcommand `teach` of `tsicrepu`
  starts from the published one.

**LibTorch, which teaches the model of `tsicrepu`, comes as 14 packages of conda-forge** (#1704).
The archive of PyTorch itself holds oneMKL, whose licence is not open, and the Architect lets the
project take in open material alone (#919). The build `cpu_generic` 2.15.0 (BSD-3-Clause) uses
OpenBLAS in its place. The other 13 packages hold each library that it loads. Their licences are
open: Apache-2.0, BSD-3-Clause, BSL-1.0 and Zlib, and GPL-3.0 with the exception for the runtime of
GCC. `rowConda` reads the address of each package from the name of its file.

- Verified on 2026-12-25: `koch fetch-assets` filled an empty store with the 14 packages, 93,173,889
  bytes, in 15.6 s. It served them warm in 0.9 s. The index inside each package gives its licence.
  `ldd` finds each library that LibTorch loads in these packages or in the system.
- Verified the same day: `nm -D` finds no name that opens with `mkl_` in `libtorch_cpu.so`, and the
  text of the file says `ATen not compiled with MKL`. The names `mkldnn` there name oneDNN, whose
  licence is open.
- conda-forge also gives builds `mkl` of LibTorch and of BLAS, and each one needs oneMKL. The suite
  of the store refuses such a name.
- Rejected: the address of the channel, `conda.anaconda.org`, which serves the same bytes. No folder
  of it names a version, so the check of addresses refuses it.
- Rejected: no row, since the check of the trainer then runs before each course alone. The trainer
  would also fetch the files past the store, which `CONTRIBUTOR.md`, Pages and assets, refuses.
- Cost: a new version of LibTorch can move several rows at once, since its packages name each other
  by version.

## Home pages

**`koch build-home` builds each home page from the table of pages in the `README.md` of its
project** (`homes.nim`, #2008). The Architect asked for one place that leads to each published
page. 35 of 67 pages stood in no `README.md` on 2026-12-28, so no list on `main` could lead there.

- **The title of each page is its whole path,** as `Delegations › Ronri › PGA Benchmark › Progress`.
  The Architect asked for it on 2026-12-28 (#2008), since a list of pages showed no project. The
  separator and the capital letter of the domain are defaults of the coordinator.
  - koch derives the path from the folder and the table (`titlePath`). `koch name-pages` prints it,
    with the same path as links for the head of the page. The name of a project is the title of its
    first row, up to a colon.
  - The hook event `page` refuses a call that publishes a page under another title. It refuses a
    page to read of the table that does not link each page above it. Those are the page of the
    repository, the page of its domain where one stands, and its own home page. A page that no table
    names, as one made from film, takes any path of the right form.
  - A page that a person uses as a program shows no path, and its row has the state `tool`. The
    Architect asked so on 2027-01-01 (#2008), since a program is no page to read, and the line
    looked ugly over its name. The Architect spoke of `pga_visualiser` alone. That the rule holds
    for each program is a reading, since the reason given was the kind of page.
    - `tool` stood already in each row of five such pages on that day, so they changed no row.
      Rejected: a new state `app`, which would name the same thing by a second word.
    - Rejected: the mark `[shot]` below, which tells that the card of a project shows a screenshot.
      In a project of several pages, the screenshot can show another page than the first.
    - The hook passes such a page where it shows its path, since a link to the same page can stand
      in its text. So reading alone holds that the line is gone.
    - The refusal names that state, since a delegate whose row lacks it would else put the line
      back.
    - Cost: `koch name-pages` still prints the line for it. The builds of `rictadni`, `ricysoho`,
      `tsicrepu`, `tailor` and `teacher` stop where koch prints none, as read on 2027-01-01.
  - A tool of the server that publishes no page passes. The harness sends `guide` to this hook,
    though the matcher in the settings names four other tools (seen 2026-12-28, #2119).
  - Rejected: a title that koch writes into each built page. Each project builds its page with its
    own code, and the server sets the title of the call in the page anyway.
  - Cost: the hook reads the table of the checkout that Claude Code runs in. So a new title in a
    worktree counts once that checkout holds it.
  - Cost: the form of the tool `Artifact` of the harness is assumed, since no call of it was seen.
  - Cost: the hook refuses a call without a title, also where the page keeps the right one. It
    cannot read a page that is published.
  - Cost: links count wherever they stand in the markup, so a page that hides them passes.
- **A row is any row whose first cell links a published page.** So koch knows no heading of the
  table, and no word of it but `en` and `tool`. A project writes the rest in Lojban where its
  records are.
- **The first row is the home page.** Its title and its text open that page, and its text stands on
  the page of the repository and on that of the domain too.
- **The page of the repository shows one row for each domain,** as the Architect asked on
  2026-12-31 (#2008). A picture stands on one side, and the list of its projects on the other. The
  picture and the name open the page of the domain. The name of a project opens its home page.
  - Each name keeps its text beside it, so a reader who knows no name still finds a project.
    Rejected: names alone, which fit in one line and tell a new reader nothing.
  - The keyboard and a screen reader skip the picture, since the name beside it opens the same page.
  - Rejected: the card of each project, which this page showed first. It needed 1,700 pixels at a
    width of 1280, and the page of each domain now shows those cards.
  - A domain with no project yet has its row too, whose line says so, as the Architect asked the
    same day. Its picture and its name lead nowhere until its page stands.
- **Each page above the projects is in English whole,** as the Architect asked on 2026-12-31
  (#2008). One page shows one language. Two projects keep Lojban records, so a row below the first
  one of their table gives its text in English. Its first cell is `en`, the tag that `lang` takes.
  `checkHomes` asks for that row, and `koch build-home` writes no such page without it.
  - The text stays with the project that it describes. It stands in backticks, since the parser of
    those projects reads each cell as Lojban, and takes code as a quotation. The suite of the prose
    of both passes with it, 2026-12-31.
  - Rejected: a control for the language on these pages. Each project and each domain would then
    need a text in Lojban too, which a skilled reader has to check.
  - Rejected: a fourth cell, since a row of both texts is wider than a line may be (X.1).
  - Rejected: a line of its own below the table, as `shot` has. The parser of both projects reads a
    line with spaces there as Lojban.
- **The page of the repository takes no list of its own.** It walks the curator projects, then
  `common`, then each other domain by name, as the Architect ordered them (#2008). The root
  `README.md` holds its address, which each home page links.
- **Each card holds a picture, a name and a reason,** as the Architect asked on 2026-12-28 (#2008).
  A card of a domain shows the name of the project, since each one is a delegate. A project with no
  page stands on a line below the cards, with a link to its folder.
- **Each domain has a page of its own, with one card for each of its projects,** as the Architect
  ruled on 2026-12-31 (#2008D7 a). The `README.md` of the domain holds its address, which the path
  of each page links. The page opens with the picture of its row on the page of the repository.
- **A card shows a screenshot where a person uses the page as a program, and a drawing elsewhere,**
  as the Architect asked on 2026-12-31 (#2008).
  - The project says so itself, with the line `[shot]: shot.png` in its `README.md`. GitHub shows no
    definition that nothing uses. Rejected: a list in koch, which each such project would wait on.
  - A screenshot stands beside the page as `shots/<project>.png`, and nowhere in the repository.
    Each project publishes its own beside its home page, and the server copies it from there.
  - Rejected: a screenshot in the repository. Each change of a page would add a binary file that
    no check can compare with the page. A picture made from film may not stand on GitHub either.
  - Rejected: a screenshot that koch takes. It would build each project, and choose what to show.
  - Cost: nothing says when a screenshot lags its page, so each project keeps that by hand.
  - Cost: koch never sees the file. So a card whose screenshot is missing shows bare ground.
- **The picture of a domain is a drawing of overseer,** in `pages/pictures/`, since a page of cards
  is no program. Each one draws one idea that its projects share:
  - `curator`: three niches with one exhibit each, as a curator keeps many works in one order.
  - `common`: three circles that share one centre.
  - `bangu`: speech that holds the tree of its sentence.
  - `ronri`: the cells that rule 90 of a cellular automaton grows from one cell.
  - `sincopa`: beats at equal steps, with the accent between two of them.
  - Cost: a new domain needs a drawing before koch builds its page or that of the repository.
- **A picture keeps its own ground, one colour for each domain.** So one file serves light and dark,
  and a domain reads by its colour. Rejected: a cut of the whole page, which does not read at that
  size. Rejected: colours of the page inside the picture, since GitHub shows the file by itself.
- **A picture is abstract, and comes from what its page shows,** as the Architect chose (#2008D4).
  The three here draw the chart of knower, the figure of overseer and circles folded by the map of
  the first work of teacher. Rejected: a drawing with each detail, which is hard to read so small.
- **One rule gives every colour, so the cards match as one set** (`colours.nim`, #2008D5). The
  Architect asked for slightly warmer colours that match, and named the hue of each domain. The hues
  are those of 2026-12-31: teal, green, warm dark grey, red, ochre and purple.
  - A domain gives its ground and its accent. Deep is a shade of that ground. Middles share one
    strength, and so do lights. One warm light then falls on all of them, and on the page itself.
  - One gold is the accent of five domains, as the Architect chose. It ties the cards together. On
    the ochre of `sincopa` it has a contrast of 2.2 to 1, so that domain takes a brown, at 3.1.
  - Rejected by the Architect: an ochre that lets gold stand out. Those were burnt orange, dark
    ochre and umber. Gold as the ground itself went too. Cost: the cards of `sincopa` share no
    accent with the others.
  - The grey of `common` has almost no strength of its own, since the shared light warms it. With
    0.010 it read as brown on the page. Its middle tone takes less strength too, so it stays grey.
  - That grey is dark, at a lightness of 0.30. From 0.32 on, an eye without green cones hardly tells
    it from the green of `bangu`.
  - The table in `GUIDE.md` is a copy for each delegate that draws, and a test compares it with the
    rule. `koch build-home` refuses a drawing whose first rectangle has another colour.
  - The rule changes the first colours little, as measured on the set of 2026-12-28, which held a
    blue and no grey. The comparison takes each colour but the accents against the first colour of
    the same hue. The mean move is 0.020 in Oklab, and one step that an eye sees is 0.02. The
    largest is the middle tone of `bangu`, 0.041.
  - By the model of warmth of Ou and Luo, 21 of those 24 colours are warmer than before. The middle
    tones of teal, ochre and red fell by at most 0.041.
  - The closest two grounds for a person without one kind of cone stood 0.015 apart, and now stand
    0.048 apart. The green and the red of the first set looked alike without red cones.
  - The model of harmony of Ou and Luo hardly moved. Two colours of one card score 0.18, from 0.21.
    Two grounds score -0.58, from -0.59. So one light and one gold make the set, and no score proves
    it.
  - Rejected: colours that a search over that model gives. It turned red to orange, and purple to
    grey. Rejected: each hue turned toward warm, whose score fell to 0.10.
  - Rejected: codes of the Natural Colour System. The atlas belongs to a company, so the rule takes
    its idea of one nuance across hues, and no colour of it.
  - Chromium 158 gives each colour before the light within 1 of 255 for each channel, 2026-12-28.
    Where a colour lies outside sRGB, koch cuts its strength, and Chromium clips its channels.
- **A picture goes into the page as the data of an image, and never as its markup.** It then runs no
  script, and two pictures never share a name.
- **A page ships its font faces whole,** as Article X.8 asks, so it weighs 1.9 MB. A character that
  one of the two Noto faces lacks is refused, with its row. No page here has a script.
- **`koch check-files` reports a page that a record links and no table names.** The branch that
  owns the project clears it (`CURATOR.md`, duty 3). A link to a page of another project passes,
  where the table of that project names it. A row for it here would be a second one.
- **Both forms of an address are one page.** The long form spells a UUID, and the short form spells
  the same 128 bits in base 58. Three pages whose two forms are known gave the digits, 2026-12-28.
- **The pages above the projects and the home page of overseer stand side by side** in
  `curator/overseer/build/`, each under its own name. So none replaces another.
- Verified by `suites/test_homes.nim`. It holds how a row links its page, both forms of an address
  and each finding. It also holds the order of the rows, the picture of each card, their language
  and each file written. It holds the title and the links of a call that publishes, and
  `suites/test_hooks.nim` sends such a call through the hook file. The suite failed for each of 50
  faults planted in `homes.nim` and in `home.html`, one at a time, 2026-12-28. It failed for each of
  10 more in the rows and the cards, 2026-12-31, and of 12 in the state of a program, 2027-01-01.
- Verified by `suites/test_colours.nim`, which replicates the sources that the rule names. It holds
  that the light warms each colour, that grounds look apart, and that text has the contrast that
  WCAG asks. It failed for each of 32 faults planted in `colours.nim`, 2026-12-28.
- Verified by hand in Chromium, 2026-12-31, at 390, 820 and 1280 pixels. No page scrolls sideways,
  in light or in dark.
- Rejected: a home page that each project draws. Ten projects would then hold ten copies of one
  page. A project with live figures still draws its own, as pga_benchmark does.
- Rejected: a list of every page in the root `README.md`. Each new page would then need a merge of
  the root curator.
- Cost: nothing here can read the list of published pages, since only an account opens it. So a page
  that no record links goes unseen, and the guide asks each delegate to read that list.
- Cost: no drive runs these pages, so a fault of their look shows by hand alone.

## Data formats

**Data takes its form from who writes it and who reads it, as the Architect ruled on #755.**
Data that a person writes is a typed Nim module. Data that one program writes and another reads
is Protocol Buffers, as the Architect ruled on #761, or NIF. A committed schema of Protocol
Buffers carries the versions of its format. A record that the repository commits is in text
format, and each build turns it into binary. `CONTRIBUTOR.md`, Data, states the rule.

- Rejected: a Nim module that the writing program emits, for a text format file. The Architect
  ruled against it, because it leaves us to keep our own code for reading and for versions.
- Measured for that option, 2026-10-25: `design/rig.json` of dance_ontology, 1.36 MB, compiled as a
  typed constant in 3.2 s at 203 MiB peak. Read as JSON by `staticRead`, it took 2.9 s at 82 MiB.
- Rejected: a committed binary, because binaries are never committed. A review of one shows
  only that the files differ.
- Rejected: FlatBuffers. Its Nim code has five faults at release 25.12.19, which took seven
  edits to fix, each still on upstream `master` of 2026-10-21. A table inside a table crashed
  the reader, and a value equal to zero read back as the default of the schema. Found
  2026-10-25 on records of this repository, and replicated by the suites of commit `eded0523`.
- Its runtime has no verifier, crashes on an enum value that its enum lacks, and does not compile to
  JavaScript. Measured 2026-10-25 with Nim 2.2.12. A patched `flatc` would be ours to keep (#761).
- Rejected: Cap'n Proto. Its Nim library `capnp.nim` has had no commit since 2021-01-05, and its
  README says that it is not actively maintained. With its dependency `collections.nim`, it
  fails to compile, with 65 errors from `nim check`. Measured 2026-10-25 with Nim 2.2.12.
- Assumed, not verified: no tool compares two versions of a schema of Cap'n Proto, as
  `buf breaking` does for protobuf.
- Rejected: Avro and Thrift, which have no library in the registry of Nim. CBOR, MessagePack and
  BSON have libraries, but no schema. Dhall and CUE each need a foreign toolchain, and KDL and
  TOML each need a new kind and a dependency.

**JSON stays on the wire of an outside service that speaks it alone, as the Architect ruled on
#795.** A schema in this repository binds neither the service nor its replies, so Protocol
Buffers protect nothing there. The module that speaks to such a service exports no `JsonNode`.
So the compiler checks each field past that module, as it does for each other format.

- Rejected: Protocol Buffers on that wire, which no such service reads.
- Rejected: a converter between Protocol Buffers and JSON at the edge. The bytes on the wire stay
  JSON, so it adds code and protects nothing.

**Nim reads and writes protobuf through `protobuf_serialization` of Status, at 0.6.2.** Its
`import_proto3` turns a schema into plain Nim types at compile time, so no generated code is
committed. A page reads the same schema through `protobufjs` 8.8.1. Its `dist/protobuf.min.js`
is one script of 104,182 B, so a page needs no bundler. Measured 2026-10-25 on the scene file of
pga_visualiser, written as a schema at its versions 3, 7 and 8.

- Nested and repeated messages read back whole. Nim and JavaScript each read the bytes of the other.
- A reader of version 7 reads a file of version 3, with the new field absent. A reader of
  version 3 reads a file of version 7, and skips the field that it lacks.
- A cut file is refused, in Nim with `SerializationError`, and in JavaScript with an error.
- Cost: a file cut between two top-level fields reads as fewer objects in both readers, with no
  error. So a file that a person keeps holds a format line, a length and a checksum. The format
  line is one line of text that names the format and its version, as the Architect ruled (D2 a
  of #821). So a person reads it with `head -n 1`, and a raw binary opening, as PNG has, fits no
  file of this rule.
- Cost: the reader of Nim reads an enum value that its enum lacks as zero, with no error, where
  JavaScript keeps the number. So value zero of each enum means unknown.
- Cost: proto3 gives no default except zero. So a field with another default is `optional`, and
  the code gives the default.
- Cost: the library marks itself experimental. It fails 33 cases of the official conformance
  suite, as its `tests/conformance/failure_list.txt` of 2026-10-18 lists. Two are required
  cases of proto3, both on unknown fields when a message is written again.
- Cost: its CI runs the C and C++ backends alone, as its `.github/workflows/ci.yml` states. On
  the JavaScript backend it fails to compile, on `memfiles`, measured 2026-10-25 with Nim
  2.2.12. So a page reads through `protobufjs`.

**The repository commits a text format file, and the build of each project encodes it with
`protoc`.** The glossary names it so, since a record is the three Markdown files of a project.
`protoc --encode` refuses a misspelt field, an unknown enum value and a wrong type, and names
each. Measured 2026-10-25 with `protoc` 3.21.12, the version that Ubuntu 24.04 offers, and with
the newer one of `grpcio-tools` 1.84.1. Both wrote the same bytes.

- Rejected: `buf convert`, which drops a misspelt field of text format, with no error. It
  refuses a bad enum value and a wrong type. Measured 2026-10-25 with `buf` 1.75.0.
- Rejected: JSON for a committed message. `buf convert` reads it leniently: it drops a misspelt
  key, and reads a bad enum value as zero. Measured 2026-10-25 with `buf` 1.75.0.

**A subcommand writes a text format file through `protoc --decode`, and a suite reads it through a
file that `protoc --encode` writes.** The Architect ruled this on 2026-11-03 (D2 a of #793). The Nim
library reads and writes binary alone, with no text format, so `protoc` turns binary to text and
back. A build or a suite has `protoc` write the binary under `build/` at compile time, and reads
that file with `staticRead`. `STYLE.md` §4 gives the idiom.

- `staticExec` never carries the binary itself: it returned 7,973 of 8,003 B of `protoc`'s
  output. Written to a file and read with `staticRead`, the same bytes came back whole. Measured
  2026-11-03 with Nim 2.4.0 and `protoc` 3.21.12.
- The idiom checks the exit code of `protoc`. So a refused text format file stops the compile
  with the message of `protoc`, and no older file under `build/` is read. Measured 2026-11-03 on
  a text format file with a misspelt field.
- Under `nim check`, Nim runs no `gorgeEx`, and returns empty output with exit code 0
  (`compiler/vmops.nim`, line 279, Nim 2.4.0). So the idiom guards its read with `nimcheck`,
  which `nim check` defines (`compiler/main.nim`, line 95). Measured 2026-11-05: unguarded, it
  read a stale file under `build/`, and failed where none stood. Guarded, it read nothing under
  `nim check`, and the fresh bytes under `nim c`.
- Rejected: a subcommand of the project that `koch test` runs first, to encode each text format file
  into `build/`. It changes `koch`, and a suite run by hand would read binary that no subcommand
  renewed.
- Cost: each machine that builds or tests a project with text format files needs `protoc`. The
  project declares `protobuf-compiler`, and the job `test` installs what a project declares.
- Cost: `protoc` prints one value to a line. 1,000 doubles take 1,000 lines and 17,337 B as text,
  against 8,003 B as binary. Measured 2026-11-03 with `protoc` 3.21.12.

**An existing format moves to the rule when its shape next changes.** The Architect ruled this
on 2026-11-03 (D1 b of #793). The check of versions protects a format at the change that would
break it, and the port happens in that same pull request. A new format follows the rule at once.

- Rejected: a port of each project now. A survey of `main` at `0f8a94ad` found what it would
  take. pga_benchmark reads JSON in about 20 modules of its model of measurement. dance_ontology
  keeps a rig of 286,093 numbers. Its stamps hash the source of their writers, so it would record
  again, at 3 to 6 hours a run.
- Cost: JSON stays in each format whose shape has not changed, with no check of versions. The
  scene file of pga_visualiser keeps its own form, with no length and no checksum, until then.
- Cost: no check sees the shape of a JSON format, so review holds that a change of shape ports.

**NIF is a second format between programs, as the Architect ruled on #852 and again on
2026-11-10.** NIF is the native format of Nim 3, so data in it needs no exception to the rule.
Its specification calls it a format for the communication of compilers and for data exchange
between languages. The root glossary names it at commit `a31513c6` of `nifspec`, version 2027
(#856). No schema reads NIF, so a law of the suite of each format holds its writer and its reader
to each other. The writer of `ricyso'o` holds such a law over its corpora (#855).

- Verified by reading `doc/nif-spec.md` of `nim-lang/nifspec` at `a31513c6` on 2026-11-10. Its
  title names the format, and its section Version 2027 gives the directive `(.nif27)`, which
  opens a file and names its format to a tool. Its licence is MIT.
- Cost: `buf breaking` holds no version of a NIF format. So a change of its shape passes every
  check but the law of its own suite.
- Cost: `kinds.nim` registers no `.nif`, so no NIF file is committed until a curator registers
  that kind. The kind needs a reader of the comments of NIF, `#…#` after an atom or a tag, for
  the rule of articles (VI.5).

**`check-schemas` holds each folder of changed schemas to the version that base shipped.** It
runs `buf breaking` with category `WIRE_JSON`, which guards the bytes and the JSON text, and
never the layout of files. It refuses a renumbered enum value, and a deleted, retyped or renamed
field or value. A field or value added under a new number passes. One deleted with its number
and name reserved passes too. The shipped version is the schema at the tip of base.

- Rule `FIELD_SAME_CARDINALITY` also refuses a field that gains or loses `optional`. The bytes stay,
  but `optional` decides whether an absent field reads as zero or as absent. So each older file
  changes meaning. `WIRE_JSON` alone passes both directions, measured 2026-10-25 with `buf` 1.75.0.

- The tip of base holds the newest version that anyone may have written files under, so the
  branch must still read it.
- Each folder that holds a changed schema is one module, read at the tip of base and at `HEAD`.
  So an import between schemas of one folder resolves on both sides, and a message moved between
  them is no deletion.
- Verified by `suites/test_schemas.nim`, over the scene file of pga_visualiser written as a
  schema. Its version 6 dropped `Algebra` and moved every later hue, and the check refuses that.
  Each edit that breaks is held to the message of its own rule.
- Rejected: `protoc`, which compiles a schema and holds none to an older version.
- Rejected: category `FILE` of `buf`, which refuses a message moved to another file, though no
  byte changes. Measured 2026-10-25 with `buf` 1.75.0.
- Cost: an import resolves in the folder of its schema, as both readers resolve it. A schema
  that imports from another folder fails to compile in the check.
- Cost: a message deleted whole passes, because bytes carry no name of a message. A field of its
  type, where one exists, is deleted too, and the check holds that deletion.
- Cost: a folder new on the branch, or gone from base, passes, because nothing shipped holds it.

**`check-schemas` holds a folder that takes a new package against its shipped image under that
package.** `buf` pairs the messages of two sides by their full names, so under a new package it
pairs none. Its rule `FILE_SAME_PACKAGE` holds only a file of the same path, so `buf` alone passes
each break of a renamed file. So the check first builds each side to an image, which holds each
package and each full name as `buf` parsed them. Where one package of base is gone and one new
package stands, `underPackage` writes the shipped image under the new package. The Architect
ruled this on #981 (comment 7053327767).

- Each field whose type the gone package defines takes the new package too, matched by full name.
  So no form of the statement or of a comment reads wrong, and a nested package keeps its name.
  The root package moves both ways.
- The check refuses a new package beside an `Any`, a `service` or an `extend` in the image. There
  the full name reaches data or a path. It also refuses packages that do not map one to one.
- Verified by `suites/test_schemas.nim`: a new package alone, a break under it, and a renamed
  file. It holds the statement and a name in forms that a read of text misses, the root package, a
  nested package and an import. It also holds `Any`, `service` and `extend`, a split and a merge.
  On 2026-11-21, a copy of the code with one step of `underPackage` or its readers removed failed a
  test, for each such step.
- Rejected: a rewrite of the text of each shipped schema. It misses forms that `buf` reads, as a
  comment before the statement, and moves a nested package. Each miss passes a break (#996).
- Rejected: `except: [FILE_SAME_PACKAGE]`. A run of `buf` 1.75.0 on `exchanges.proto` of rictadni
  at `970a233d`, on 2026-11-20, shows the trap. Under it, a new package with a retyped and a
  renumbered field gives 0 findings. Under the new package, the same change gives 3.
- Cost: a package may move its messages into another package that its folder holds already. Only
  `FILE_SAME_PACKAGE` holds that move, so where the file goes, a break passes. A run of `buf`
  1.75.0 at `5dddf336`, on 2026-11-21, gives 1 finding for the same path and 0 for a new one.
- Cost: each side builds to an image first, so `buf` runs three times for each folder held. In the
  cloud container of Claude Code, on 2026-11-21, a folder of one schema took 0.064 s at `14e8939f`
  and 0.137 s at `5dddf336`. Each figure is the mean of 20 runs.

**`buf` 1.75.0 comes from the registry of npm, checked against its SHA-512.** npm serves the
binary of each platform as a tarball, and publishes its digest beside it. `bufbuild.nim` pins
the version and the digest. The tarball is checked before it is unpacked, and the binary moves
into the store whole.

- The binary is the repository's, as the store of assets is, because one check serves every
  schema. It lives in `~/.cache/koch/buf`, named by its version.
- Verified by `suites/test_bufbuild.nim`. The pinned binary reports its version, and a binary
  already in the store is read with no fetch.
- Cost: the tarball is 33 MB, and the binary is 47 MB.
- Cost: Linux on x86-64 alone. Any other machine gets a finding that names what to add.
- Cost: no test fetches a tarball whose digest differs, because its address is a constant.

## Ledger

**The ledger reads what GitHub records about rules that no check reaches.** `ledger.yml` runs
daily and writes one issue labelled `curator`. It names these:

- a pull request left ready without a green run;
- a `Closes #N` that never fired;
- an issue or pull request that opens with no role line, or carries no label;
- an issue whose title takes the form of a commit subject;
- an issue or pull request closed with the `architect` label still on it;
- the rulesets of `main` or the ruleset on every branch drifted from the list in `CURATOR.md`.

The settings read goes through the rulesets endpoints. The classic protection endpoint answers
nothing where the rules are rulesets, so the ledger reads the rules per branch with the token of
a run. That token lacks the administration scope, so GitHub leaves the bypass actors out, and
the secret `TOKEN_DELEGATE` reads them. An anonymous read sees them too, but runners share
addresses and the anonymous limit is sixty per hour. The run token and a fine-grained token
miss the repository merge settings, so `TOKEN_DELEGATE` is a classic token and reads them. A read
that fails turns the run red, because a silent read is the failure the ledger exists to catch.

Its shape is the shape of `watch.yml`: one issue found again by a marker, `gh issue list`
rather than search, and the label as a hardcoded literal. Its schedule idiom is the one in
`check.yml`. It runs daily rather than weekly, because a pull request ready and red for a week
is the failure it exists to catch.

- **Each checklist rule that the ledger reads stays on the checklist, narrowed to its other
  half.** Each one has a half that GitHub does not record. The ledger reads bodies but no
  comment, and cannot tell a copied label from a composed one spelled right.
- It catches a `Closes #N` that misfired, but not an issue that a ruling in a comment left
  open, with no pull request to find. It catches a pull request ready without a green run, but
  not one green now and about to move.
- **The unbolded form passes deliberately.** Issue bodies open `**Role:**`, but a comment is
  written loose, and the Architect writes `Role: architect`. A check that demanded bold would
  name whoever wrote the rule.
- **The role line may follow HTML comments.** An issue that `watch.yml` or the ledger opens
  carries its marker first, and a marker renders as nothing. Rejected: the pattern that read
  from the first character, which named each such issue as having no role line. The same
  pattern still names an unfilled template, whose role line opens `**Role:** <!--`.
- **`posts.yml` reads the role line of each post as it lands, through one `awk` over a
  here-string.** An `awk` that exits at the first line closes its pipe. A writer of a long post
  then fails on that pipe, and `pipefail` fails the job. Verified by
  `suites/test_workflows.nim`: a fake `sed` that outlives its reader fails the piped form.
- **On a pull request, the role line may also follow an italic line**, as the block of Claude
  Code ends (section Role). The ledger passes any italic line after any leading comment, and it
  reads no words of a harness. That is looser than `lineRole`, as the rest of the ledger reading
  is. An issue carries no block, so the pattern for issues does not pass the line.
- The `permissions` block of `ledger.yml` names `actions: read`, `issues: write` and
  `pull-requests: read`, and nothing else. `workflows.nim` marks `gh pr` as a use of
  `pull-requests`, so a block that leaves that scope out is a finding.
- **`watch.yml` watches the ledger as it watches `check`.** A scheduled workflow runs only from
  the default branch, so no run of the ledger is attended. A ledger that stops in silence,
  while the documents say that a runner holds half of those rules, is worse than no ledger.
- The marker of `watch.yml` carries the name of the workflow, `watch:red:<name>`. One shared
  marker would let somebody who closes a red `check` dismiss a broken ledger in silence.
- Verified by hand through a stub for `gh`, recorded 2026-09-12. `gh` is not installed here,
  and a scheduled workflow runs only from the default branch. A draft, a green head and a head
  whose run is still `in_progress` are skipped, and a red head is named.
- The list asks for 200 merged pull requests, newest first, because the window of 14 days must fit
  inside it. Fourteen days held under a hundred merges, counted by `git log --first-parent --merges`
  on 2026-09-24. Rejected: a limit of 60, which the same count showed to end inside the window.
- A merged pull request that names an issue still open is named with its base. One outside the
  window is not. A body that opens `**Role:**` and one that opens
  `Role:` unbolded both pass, while a null body and a missing label are named. A red `ledger`
  beside an open `check` issue opens its own issue.
- **An issue opened again after the merge passes.** GitHub reads a closing keyword in any
  sentence, so a body that says it does not close an issue closes it all the same. The delegate
  who opens that issue again does so on purpose, and `closingIssuesReferences` keeps the link.
  So the ledger reads the events of each issue that it would name, at the cost of one read each.
  It passes an issue with a `reopened` event after the merge, and still names one opened again
  before it. Verified by hand through a stub for `gh` and real `jq` 1.7, 2026-10-03.
- Cost: about 30 runner-minutes a month, free while the repository is public. A private one pays.

**The ledger names an issue titled as a commit.** A title is a fact that GitHub records, so the
convention is a check, and never a checklist rule. The convention sits in each issue template,
beside the section that each title comes from.

- **Issues alone, and not pull requests.** A pull request title takes the commit form by rule,
  because the merge commit takes the title as its subject. An issue is no change, and its label
  and its template already say whose it is and what kind.
- **The shape is read, and not the list of commit types.** `^[a-z0-9_]+(\([^)]*\))?!?: ` names
  `bug:` and `pga_visualiser:` as well as `feat(audit):`. Each one takes the commit form, and the
  convention asks for none. The hooks `body` and `bash` read the same shape as an issue opens
  (`isTitledCommit`), so the ledger finds only a title that came another way.
- **Case is kept.** A title in sentence case that holds a colon passes, such as
  `Rework the camera: free flight with no selection`. Cost: `Feat(audit): …` passes too, and
  holds by reading, as the positive half of the convention does.
- The role-line pattern, verified by hand through real `jq` 1.7 on 2026-09-24. The program was
  read from the workflow file, and it was run over fixture bodies. A marker before the role
  line passes, and an unfilled template, a missing role line and a null body are named.
- The pattern for pull requests, verified by hand through `jq` 1.7 on 2026-11-15. The program was
  read from the workflow file, and it was run over fixture bodies. A role line below the block of
  Claude Code passes, and so does one below a block in other words, also with `\r\n` line ends. A
  block over no role line, an unfilled template and a null body are named. A pattern on the words of
  the harness names the block in other words, so this fixture tells the two apart.
- Verified by hand through a stub for `gh` that serves fixture JSON through real `jq` 1.7,
  2026-09-24. The step runs as the workflow holds it. Over the fixture titles, each expected
  title is named and no other, among them `fix:`, `feat(audit)!:`, `bug:` and `koch:`. Over
  the real titles of that day, the step names nothing.
- Cost: the pattern is `jq` inside shell, as the role-line pattern is, so no suite drives it.

**The ledger names a closed item that still carries the `architect` label.** The label marks a
state, and not a role. A delegate adds it to its own item that waits on the Architect, and
removes it once the ruling is posted (`CONTRIBUTOR.md`, Boundaries). `architect.yml` removes it
from an item that closes, because the delegate that asked has often ended by the merge. So a
closed item that still carries it marks a failed run of that workflow. The next filter on the
label would show a stale queue.

- **The workflow fires on a close alone, and never on a return to draft.** A decision can wait
  on a draft pull request, and a label removed there would hide it from the Architect. Rejected:
  removal on `converted_to_draft`, which `draft.yml` fires on each push to a ready pull request.
- The workflow reads the labels before it removes one, so an item whose label somebody removed
  first is no failure.
- Its grant is `issues: write` and `pull-requests: write`. The reference of the issues endpoint
  says that either grant reaches the labels of a pull request. For the token of a run, that is
  false. Verified by run 1 and run 2 of `architect.yml`, 2026-10-04. Run 1, with
  `issues: write` alone, failed with exit 1 on the merge of #463. Run 2, with both grants and
  the same script, removed the label on the merge of #467.

- Pull requests are read in every state, then filtered, so a closed one and a merged one both count.
- The role-line pattern for issues names `coordinator` beside `curator` and `contributor/`,
  because a brief and a ruling of the coordinator open with its role line. The pattern for pull
  requests does not, because the coordinator opens no pull request.
- Cost: `--limit 100` reads the newest hundred of each kind. A stale label older than those is
  missed. The coordinator removes each label as it goes, so the list stays short (inferred).
- Cost: `gh` filters a label through search, so a label that no item carries yet reads as no
  item. That is inferred from the source of `gh`, and not run against GitHub. A read that fails
  instead turns the run red, by `set -e`, and is never silent.
- Verified by hand through a stub for `gh` that serves fixture JSON through real `jq` 1.7,
  2026-10-03. The step runs as the workflow holds it. The fixture holds two closed issues and
  three pull requests: one open, one closed and one merged. The step names both issues and the
  closed and merged pull requests, and nothing else. Over no item, and over one open pull
  request, it names nothing. Through a stub whose every read fails, the step exits 1.
- The role-line pattern for issues, verified by hand through real `jq` 1.7 on 2026-10-03, over
  fixture bodies read as the workflow holds them. `**Role:** coordinator`, after a marker or
  alone, passes, and so does `Role: coordinator` unbolded. `**Role:** coordinat`, a missing
  role line, a null body and an unfilled template are named.
- Cost: `gh` runs `--jq` through `gojq`, at 0.12.17 in `gh` 2.89.0, and each check of the ledger
  by hand ran `jq` 1.7. That the two agree is inferred. No program calls a builtin that `gojq`
  lacks, and no pattern holds a lookaround or a back-reference.

## Toolchain

**Each project pins its own compiler, and there is no Nim for the whole repository.**
`requires "nim == <version>"` sits in the nimble file of the project. It is read through the
`requireLiterals` scan of knoller (`pins.nim`), which `dependencies.nim` imports too, so
requirements are parsed in one place. No single version need serve every project, because a
project may pin a compiler commit that no release carries.

- Rejected: one pin for the repository, which cannot hold a commit pin and a release pin at
  once. Rejected: `>=`, which cannot express an upper bound, and cannot say which compiler a
  suite passed on. Rejected: a `.nim-version` file, a second place a version lives, beside the
  nimble file that already names one.
- Verified that Atlas accepts an exact compiler pin rather than resolves it as a package.
  `atlas --noexec rep` cloned and set the pinned commit, and `atlas changed` exited 0 (Atlas
  0.9.0, 2026-09-06).

**A pin may name a commit as well as a version**, as forty lowercase hex characters, which is how
`atlas.lock` records commits. A project needs one where its dependency spells operators, on its
head, in a form that no release can lex. Only a lexer change on `devel` serves it. `isCommit` is
tested before `isVersion`, because forty digits satisfy both, and the absurd version loses.

- Rejected: a bare `devel` label, a moving target that records nothing. Rejected: a dated nightly,
  retained only for a window, so an old pin stops installing and the pin stops being reproducible.
- Cost: no action installs a compiler by commit, so it is built from source and cached by commit.
- Cost: `curator/overseer` may not pin a commit, because every other job waits on the one that the
  setup action installs. `checkVersionChecker` reports it.

**The compiler of koch is derived, and never a second pin.** `NIM_VERSION` in `check.yml`
builds koch and runs the whole-tree pass. `checkVersionChecker` fails the audit unless it equals the
pin of `curator/overseer`, because koch compiles the modules of that project. It is the same
derived-view rule that `layout.nim` applies to the domain table.

Every workflow that installs a compiler is held to it, and not `check.yml` alone, because a
second copy drifts. `check.yml` must state it, and a commit pin is one finding, however many
workflows state a version. Verified by `suites/test_toolchain.nim` over both paths.

**A pin moves on evidence, and the evidence is a run rather than a release note.** Nim assigns
no CVE, so the reason to move is what the release notes carry, or a ruling. The curator projects
pin 2.4.4, the second patch release of 2.4. Each project keeps up with the patch releases of that
series, security fixes first, as the Architect asked on 2026-11-26. Nothing fails while a pin
lags, and a project leaves the series only when the Architect asks.

- Verified by each job of `check.yml` at `061b3083`, 2026-12-17, with each curator suite on 2.4.4.
- Atlas moved with the toolchain, from 0.14.7 to 0.16.3. Its claims below were verified on 0.14.7.
  On 0.16.3 a restore of assayer joins `srcDir` to the root of the clone, warns that the remote
  differs, and `atlas changed` exits 0, 2026-11-26. Nim 2.4.4 ships the same Atlas, at `fa19ace5`,
  and a restore with it keeps each byte of `nim.cfg`, the nimble file and the lock, 2026-12-17.
- Cost: koch compiles under each pin, as each project installs its own, which the matrix shows.

**Two mechanisms name a pin that lags, and neither blocks a branch** (CURATOR.md, duty 8).

- `koch check` and the start hook name each release pin below the pin of `curator/overseer`
  (`noticesPin`), from nimble files, with no network. A commit pin takes no line. Versions compare
  number by number, since text reads `2.4.10` below `2.4.2`. Cost: a branch that forked before the
  curators moved learns of the lag at `koch check`, which judges the merge with `main`.
- `koch releases` sends a HEAD request for the `linux_x64` tarball that koch fetches, so a release
  counts once koch can serve it. 200 reads as published, 404 as missing, and else as unread. Cost:
  three asks where nothing is newer, four with `--newer`, each 0.14 s to 0.83 s, 2026-12-31.
  - The ask follows a redirect. nim-lang.org answers 302 for each name, also for one that it lacks.
    The release of `nim-lang/website` on GitHub then answers 200 or 404 (2026-12-31, #2124).
- In the series of `X.Y.Z`, it asks each patch from `Z + 1` until two in a row are missing. From 1.6
  to 2.4, each series leaves out one patch number at most (HEAD of patches 0 to 24, 2026-11-26).
  Cost: a later gap of two would read as the end of the series, and exit 0.
- The default run exits 1 where the pin of `curator/overseer` lags its series, or names no release.
  A failed search exits 2 in either mode, so it edits no issue and closes none. An unread answer, a
  pin the host lacks, or 50 patches with no two misses in a row fail it (`ASKS_SERIES_MAX`).
- `--newer` asks `X.(Y + 1).0`, `X.(Y + 2).0` and `(X + 1).0.0` in place of the patches of the pin,
  and walks the patches of each that exists. It exits 1 where one exists, with a finding for its
  latest release, so each later patch changes the finding. Each mode asks only what it reads, so an
  unread answer for one never fails the other. It fails on a checker of no release pin, which the
  default run finds. Cost: a release past `X.(Y + 2)` changes no finding, so its rerun waits until
  the pin moves.
- Verified by `suites/test_releases.nim` over a fake host. It fails on each of 34 faults put on
  purpose into the search and the notice, 2026-11-26. It fails on each of 7 put into the modes,
  2026-12-12. A fake `curl` that redirects holds `askRelease`, and no suite asks the real host.
- By hand, `koch releases` names 2.4.2 and exits 0 in 1.31 s, and 1.03 s with `--newer`, 2026-12-12.
  It exits 1 on a copy whose checker pins 2.4.0, and 2 through a proxy that answers nothing,
  2026-11-26. With `--newer`, it exits 1 on a checker at 2.2.14, and 2 on a commit pin.

**The `nim` workflow runs both verdicts each Wednesday, as the Architect asked, and keeps an issue
open for each while it exits 1.** The second issue is the ruling `#1311D5 a`, since a log alone
hides a newer series from the rerun of Nim faults (CURATOR.md, duty 8). A matrix runs each verdict
as its own job, so a failure of one never edits the issue of the other. Each issue is labelled
`curator`, edited to the latest run, commented where the output changed, and closed by exit 0. Each
other exit turns the job red, as does exit 1 with no identifier of a finding, which a crash of koch
gives.

- Rejected: one issue for both, which a newer series would edit, and a moved pin would close.
- Cost: a pin may lag a release for a week, and a moved pin adds a comment while its issue is open.
  Koch builds twice each week. Verified by hand against a stub `gh`, GNU bash 5.2.21, 2026-12-12,
  for each verdict. A finding opens its issue, a repeat adds no comment, and a new one adds one.
  Exit 0 closes that issue alone, and 2, a trace, or a branch run posts none.

**Koch runs each project on the compiler of its pin, and knoller serves that compiler.** Koch
imports the resolution of knoller: `PATH` where that already serves, then
`~/.cache/knoller/nim/<pin>/bin`, then a fetch. `$KNOLLER_NIM_DIR` moves the cache. The record
of knoller holds that design, under Compilers. `plan.nim`, `symbols.nim` and `koch fix` each
hold one `Toolchains` of knoller, which resolves each pin once.

So `nim r koch check` stays green as one command over a changed set that spans pins.

- So a delegate need not install a compiler. GUIDE.md, Toolchain, says that, how to install one
  by hand, and how to bump a pin, and this record says how koch serves it. Testament and Atlas
  come from the toolchain that serves the pin, so a lock is never replayed against another
  compiler. CI installs the pin of each project in a job of its own.

- What stays in overseer is the policy of this repository (CURATOR.md duty 8). That is
  `checkPin`, `checkVersionChecker`, `checkPinImported` and `versionWorkflow`, with the constants of
  the checker and of the workflow. `missing` stays too, because it returns the `Finding` of
  overseer, and knoller returns none.
- Resolution lives in knoller, because the `knoller` command takes the compiler of a pin as well.
  Overseer imports knoller, and never the reverse (D3 of #548). Rejected: a copy in each project.
  The umbrella of knoller exports everything, so a name in both makes each call ambiguous.
- `checkPin` demands the form `nim == <pin>`, though knoller also reads `nim#<commit>` as a pin.
  The repository writes one form, which CONTRIBUTOR.md names and `.claude/hooks.sh` reads as
  text. Verified by `suites/test_toolchain.nim`.
- **To name a tool by path is not enough.** Atlas resolves `nim` through `PATH`, so an Atlas
  named by path alone reads whichever compiler `PATH` holds, and warns `environment mismatch`.
  Children run with the `bin` of the toolchain leading `PATH`. A tool absent from a toolchain
  falls back to `PATH` rather than raises, because the tools that Nim's own `koch` builds move
  between Nim versions.
- On CI, the installed compiler of every job already satisfies its pin, so resolution stops at
  `PATH` and never fetches.
- Verified by `suites/test_toolchain.nim` and `test_projects.nim` here, and by
  `curator/knoller/tests/suites/test_pins.nim` and
  `curator/knoller/tests/suites/test_compilers.nim`. Verified by hand, 2026-09-06:
  `curator/probe`, pinned to a release that nothing local served, fetched the tarball and ran. One
  command over projects on two pins gave **0 findings**, and its log held no Atlas mismatch warning.
- A pin that nothing can serve is one finding, which names the pin and the cache it tried, and
  not a crash. Cost, unmeasured on the current pin: the time of a cold fetch.

## Dependencies

**Atlas holds the packages of each project.** Requirements sit in `<project>.nimble`, and
checkouts in the ignored folder that `atlas.config` names. Exact commits sit in a committed
`atlas.lock`, and paths in a committed `nim.cfg`. `koch fetch-deps` runs `atlas --noexec rep` in
every project that holds a lock. It judges success first by each checkout that the lock names,
then by a zero exit of `atlas changed`.

- Rejected: one Atlas project at the root. Atlas 0.9.0 has no shared-workspace model, and a
  root `nim.cfg` would leak every dependency into every project through parent-config lookup.
  The constitution also wants each dependency justified where it is imported (II.8).
- Koch discards the exit of `atlas rep`, since `rep` can fail where each checkout matches the lock.
  Atlas 0.14.7 exits 1 where its list of packages is absent from `dependencies/.cache` and cannot be
  downloaded; 0.16.3 names it `packages.json` (`packageInfosFile`). Verified by hand, 2026-11-16,
  with the checkout of knoller at the commit of the lock, no cache, and the network cut by `unshare
  -n`. On a copy of `curator/assayer`, and in a clone at `3dad30abe`, `rep` exited 1 and `atlas
  changed` exited 0. In that clone, `koch fetch-deps curator/assayer` gave no finding.
- A restore needs the network only where a checkout is absent or lacks the commit of its lock, since
  the verdict reads no cache. Verified by hand on the same copy, with the cache warm and the network
  cut. `atlas --noexec rep` and `atlas changed` each exited 0, also where `rep` moved the checkout
  from another commit to the commit of the lock. Warm, `rep` took 0.10 s to 0.12 s in three runs on
  that copy, from the tree at `eace8f13c`. `date +%s.%N` timed them on the four-core Intel Xeon 2.10
  GHz container of Figures. A run of 2026-11-15 without `dependencies/` exited 1, as it could not
  clone.
- Cost: a dependency used by two projects is cloned twice, since each project restores into its
  own folder. Verified on 2026-11-16 by `git grep deps` over each `atlas.config` at `78c3e19f6`:
  each names `dependencies`, which Atlas reads inside its own project.
- A project with no lock skips Atlas, since it has nothing to restore. Atlas 0.14.7 exits 1 there,
  because it reads no lock, verified by hand on a copy of `curator/probe`, 2026-11-15.
- Verified by `suites/test_dependencies.nim` for the parser and the lock-less skip. The Atlas
  command flow was verified by hand on a throwaway project, 2026-09-05. Assumed, and not verified
  here: the same flow on the runner.

**`atlas changed` alone does not prove that a restore happened.** It exits 0 while it warns `repo
missing!`, and also while it warns that a commit differs. So a restore that fetches nothing, or
that leaves a checkout at another commit, reports success. `checkCheckouts` reads the `dir` and the
`commit` of every lock item, and resolves `$deps` to the directory that the project's
`atlas.config` names. That is `dependencies` (Article V.9), or Atlas's own `deps` when the file
names none. It demands that each directory exists, and that git reads the commit of its item there,
before koch reads the exit of `atlas changed`.

- A checkout at another commit is a finding that names the lock, the item and both commits. A
  directory where git reads no commit is a finding too, since nothing shows that it matches. An item
  that names no commit is a finding too, as `atlas changed` warns `commit differs` there
  (`lockfiles.nim`, Atlas 0.14.7, line 215). An absent checkout reads no commit, so is one finding.
- Git reads the `.git` of the directory alone. A plain directory under the project would read the
  `HEAD` of the repository that holds it. For knoller, that is the repository of the package.
- Rejected: the verdict of `atlas changed` alone, which exits 0 while it warns `commit differs`.
  Verified by hand with Atlas 0.14.7, 2026-11-16, on the container of Figures, with the network cut.
  On a copy of `curator/assayer`, the lock named `0123456789…`, a commit that the clone of knoller
  lacks. `rep` exited 1, and `changed` exited 0 with the warning
  `commit differs; found: c5670c44c… lockfile has: 0123456789…`.
- Verified by hand with Atlas 0.14.7, 2026-11-16, in a clone at `3dad30abe`, on the container of
  Figures. With the network cut, a lock that names a commit that the clone lacks gives one finding,
  which names `knoller`, `c5670c44c` and `0123456789`. With the network cut, the lock of the tree
  gives none, since `rep` moves the checkout to `11403468a`. With the network, `koch fetch-deps
  --all` cloned each package and gave no finding, and each checkout stood at the commit of its lock.
- Verified by hand with Atlas 0.14.7, 2026-11-16, on a copy of `curator/assayer` with no checkout:
  `atlas changed` exited 0, and warned `repo missing!`.
- Cost: koch parses the lock at each restore, beside `rep` and `changed`, which each parse it too.
  One parse of koch serves both demands.
- Cost: two runs of git for each item of each lock, at each restore. One of them took 1.7 ms and
  1.8 ms, as the mean of 50 runs twice, on a four-core Xeon container of 2.30 GHz, 2026-12-25.
- Verified by `suites/test_dependencies.nim` over a project with and without the directory, and
  over a lock that is not JSON. It also holds a checkout at the commit of its lock, at another
  commit and at none, through real git.

**Koch fetches the commit of a lock into a clone that lacks it, before Atlas checks it out
(#1797).** `fetchCommits` asks each clone for the commit of its item, through `git cat-file -e`.
Where the clone lacks it, koch runs `git fetch` for that one commit, from the address of the item.
Atlas 0.16.3 fetches a whole commit under its flag `--shallow` alone, which koch never passes
(`checkoutGitCommitFull` of `gitops.nim`, at `fa19ace5`). So after a pin moved past a clone, `rep`
ended with `unable to convert to full clone`, and the suites built the older code.

- Rejected: a fetch of each branch of the clone, as `atlas update` does. On a copy of
  `curator/assayer`, whose clone lacked `c09d1a75`, it took 5.6 s and the fetch of that commit 1.5
  s, one run each, 2026-12-25. GitHub and GitLab both serve one commit by its name.
- A checkout still apart from its lock gives one finding, with its cause as help. That is what git
  said of a failed fetch, a commit that is not whole, or else a local edit.
- `atlas install` has the same fault, and koch does not run it. So the heading of the lags, below,
  puts `atlas update <name>` before it, as `GUIDE.md`, How to add a dependency, does. Verified by
  hand on 2026-12-25 on two copies of `curator/assayer`. Without `update`, `install` ended with
  `no compatible release of knoller`.
- Cost: under a `GIT_DIR` of a git hook, the fetch reaches the clone and the checkout of Atlas does
  not. No hook of `.githooks` restores.
- Verified by `suites/test_dependencies.nim`, through the Atlas of the toolchain and real git, with
  no network. By hand on 2026-12-25, each of 14 faults in `dependencies.nim` failed a test of it.

**The lock silently reverts an edit to the nimble file.** `atlas.lock` stores a whole copy of
the nimble file under `nimbleFile.content`, and `atlas rep` writes it back over the file. So a
requirement edited without a regenerated lock is undone on the next `koch test` or `koch check`.
Nothing fails at that moment, so the loss surfaces later, as a `koch check-files` finding on a
reverted line that the contributor never wrote. `checkNimbleLock` compares the stored copy
against the committed file, and reports the first differing line.

- The comparison runs in the static pass, over the tree as git holds it. Run after
  `restoreAll`, it would compare the file against the copy it had just been written from, pass
  always, and cover nothing. That is the same trap as `atlas changed`.
- The finding points at the nimble file rather than at the lock, because that is the file the
  restore overwrites, and its line numbers resolve.
- Costs: a project that changes a requirement must regenerate the lock, or make the stored
  copy match. `atlas pin` writes `"items": {}` for a dependency whose repository carries no
  nimble file, so a hand-patch stays necessary until Atlas changes. A lock that stores no copy
  is compared against nothing.
- `auditTree` is a `proc`, because it composes a check that reads JSON, which Nim marks
  effectful. Every rule it composes stays pure, and `layout.nim` still reads paths only.
- Verified by `suites/test_dependencies.nim`.

**The lock names its nimble copy after the nimble file of its project.** `atlas rep` writes the
copy under the name in `nimbleFile.filename`. A lock that names another file writes a second
nimble file beside the real one, and layout refuses two. `checkNameNimble` reports such a lock,
at the line that names the copy.

- A lock that will not parse is `checkNimbleLock`'s to report, so it is reported once.
- Verified by `suites/test_dependencies.nim`: a matching name, another name, a lock that stores no
  name, and a lock that will not parse.

**The lock holds each commit that the nimble file requires.** A restore follows the lock alone. So a
nimble file that names another commit tells its reader of code that no build reads.
`checkCommitsLock` reports such a requirement at its line. It reads five hexadecimal digits or more
after `#` as a commit, as `versions.nim` of Atlas 0.16.3 does. Any other tag, a branch and a range
name no commit, so they pass.

- Cost: the check finds an item by its commit, and not by its name, since Atlas keys an item by a
  name of its own. So two requirements whose commits stand swapped pass.
- Cost: a tag or a branch of hexadecimal digits alone reads as a commit, so a date as a tag is a
  finding.
- Cost: `requireLiterals` reads each line that opens with `requires`, alone. So a requirement on the
  line after it passes. One of a block that the build leaves out is held too.
- Verified by `suites/test_dependencies.nim`: a whole commit, a short one, another one, two wrong
  ones among right ones, and tags, a branch and a range.

**A package in a folder of its repository restores as any other package.** `curator/assayer`
requires knoller so, by a name override in its `atlas.config`. Atlas clones the whole repository,
and `checkCheckouts` finds the folder that the lock names. `atlas changed` then warns that the
remote of the clone lacks the query of the address in the lock. It exits 0, so the verdict stands.

- Verified by `nim r koch test curator/assayer` with Atlas 0.14.7, 2026-11-15, after a delete of
  `dependencies/`.
- Cost: a later Atlas that makes that warning a failure turns the restore of assayer red, and the
  finding names the exit code of `atlas changed`.

**`koch check` and the start hook name each lock whose commit lags `main` in a folder of this
repository.** An item of `atlas.lock` names this repository where its address, with the query cut,
is the address of this repository (`ADDRESS_REPOSITORY` in `lags.nim`). Its folder is the `subdir`
of that query, which Atlas writes into the lock from the name override of `atlas.config`. The lag is
the count of the commits of `main` that changed that folder outside its records, since the commit of
the lock. Git gives it as `git rev-list --count <commit>..origin/main -- <folder>`, with an
`:(exclude)` pathspec for each file of `FILES_PROJECT` in that folder.

- A count of commits is the ruling of the Architect on D2 of #927. To leave out the records is the
  choice of the curator. A re-stamp writes the stamp row into the record of each project and no
  code, so the lock builds as it did.
- Rejected: the plain count of each commit that changed the folder, which a re-stamp alone moves.
  Against the re-stamp `22dd79185`, the plain count gives the pin of lojban_parser in the lock of
  lojban_tagger a lag of 1. This count gives 0. Verified by hand with git, 2026-11-16.
- The records of a project that keeps its own prose are left out too, though the plan reads them as
  its code (`prose_own.nim`). Its own suite reads them, and no project that locks it reads them as
  it compiles. Verified on 2026-11-16 by `git grep` for `staticRead`, `slurp`, `staticExec`, `gorge`
  and `gorgeEx` over the tree at `78c3e19f6`. The one read of a record of the parser is its own
  `tests/suites/test_readme.nim`.
- Cost: a record that the code of a package reads, as by `staticRead`, changes what the lock
  builds, and counts nothing.
- Where `main` no longer holds the folder, the line says that it moved or went. It names the last
  commit of `main` that changed the folder, which removed it, where git names one. A count there
  holds the removal, and says nothing of where the folder went.
- A commit that git lacks leaves the count unread, and the line says so. A base that git lacks
  names no lag at all, since each commit would read as lacked, as in a checkout with no `origin`.
  Verified by `suites/test_lags.nim`.
- The lines fail nothing and add no finding, as the ruling asks. A lock that lags builds as it did,
  and its project moves it when it wants what changed (`GUIDE.md`, How to add a dependency). A
  project that no longer builds beside the rest is a finding (Package of repository). The
  heading names the first command of a move, `atlas update <name>` (#1797).
- `koch check` prints the lines after the held findings, from the tree that it judges. So the koch
  of a merge prints them in the second tree. The start hook prints the same lines after the drift,
  since both print `noticesLag`. Verified by hand, 2026-11-16: `nim r koch check` at `eace8f13c`
  merged the branch with `origin/main` at `81dcf9a33`. The koch of that merge printed the heading
  and the item of knoller, before the suites ran.
- Cost: no suite runs subcommand `check` or event `start` of koch, so its two calls of `noticesLag`
  hold by hand alone. The run above holds the call of `check`, and the run of the start hook below
  holds the other.
- Rejected: the address of the remote `origin`, which a person may spell for SSH or a proxy. Cost:
  a fork or a rename of the repository names another address, and the notice falls silent.
- Rejected: a count for an address with no folder. It names the whole repository, so each commit of
  `main` would count.
- Cost: git lists the tree once and reads the base once. It then runs two times for each item of
  this repository, and once more for each item whose folder the base no longer holds. Its time is
  unmeasured on Nim 2.4.4, the pin of the audit (VII.6).
- Verified by `suites/test_lags.nim`, for each form of address and each line, and by real git on a
  throwaway repository. There it holds a move of the folder, a branch past the base, and each record
  that changes alone. Verified by `suites/test_hooks.nim`: the start hook prints the lines after the
  drift, unchanged.
- Verified by hand, 2026-11-16: `nim r koch hook start < /dev/null` at `eace8f13c` printed two lines
  against `origin/main` at `81dcf9a33`. They are the heading, and the item of `knoller` at
  `11403468a`, 1 commit behind. That commit is `94fe644b1`, which changes a suite of knoller. No
  item named lojban_parser. Against `72a00713c`, which moves the parser to
  `contributor/bangu/ricysoho`, the line of lojban_tagger names that move.

## Package of repository

**One nimble file at the root, `delegations.nimble`, gives each project to another repository.**
Atlas prefers the nimble file that carries the name of the repository, so `atlas use` with the
address of the repository selects it. The install hook of that file clears `build/packages`. Then
it writes one small module there for each project, and one for each module below it. Atlas writes
that folder into the `nim.cfg` of the importer. So `import knoller/pins` finds its module, and
nobody writes a path.

- The hook reads the folders, so the file lists no project, and the repository commits no copy of
  code (Articles II.1 and II.9). Git ignores `build/`.
- Every project of one program comes from one clone at one commit. So a relative import of the
  checker and an import by name reach the same file, and its types are one.
- Rejected: a package for each project, through an override of `atlas.config` with `?subdir=`.
  Atlas 0.16.3 leaves the folder out of the path that it writes (`src/atlas.nim:524`). Of two such
  requirements it installs the first alone, and reports success.
- Rejected: two such clones, each with its path by hand. Knoller of one clone reaches crier of the
  same clone, so its `Notice` is not the `Notice` of the other clone, and the build fails.
- Rejected: the small modules in the tree. They repeat what the folders say.
- Rejected: a change of each relative import to an import by name. One clone holds one file for
  both forms, so the change gives nothing here.
- The README asks for `#head` or a commit after the address. Atlas takes the first commit that holds
  a version as its release, so the address alone stays at that commit while the version stays.
  Verified by hand, 2026-12-22: with `main` four commits further, it gave the first one.
- Rejected: a new version with each change. Each pull request would then change one line of one
  file, so any two of them would conflict.
- Cost: `atlas rep` and `atlas --noexec` run no hook, so `atlas install` follows them. That command
  resolves again, and with `#head` it leaves the commit of the lock.
- Cost: a project takes the module of its name from the importer, as `teacher`. Atlas writes its
  path last, and the compiler searches that path first.
- Cost: only `src/<name>.nim` of a project and the modules below `src/<name>/` are importable. So
  `ring.nim` of `wayfarer` is not, and neither is a module beside the umbrella of `overseer`.
- Cost: the hook copies the walk of `directoriesProject` (`layout.nim`), since a script of another
  repository cannot import it. Each names the other (Article II.9).
- Cost: a project that pins another one here, as assayer pins knoller, builds in its own suite with
  the pinned commit. An importer builds it with the commit of the clone. The suite below compiles
  that second build, and runs none of its tests.
- Verified by `suites/test_package.nim`. It runs the hook over the tree beside a stale module, and
  compares what stands after it with the modules of each project. It checks one program that imports
  each project, save each one that the check below names. It checks a program where knoller and its
  importer share a type of crier.
- Verified by hand with Atlas 0.16.3 and Nim 2.4.4, 2026-12-22, in projects outside this
  repository. In a copy of the PGA library at `681633c`, `atlas use` and one `nim r` of assayer ran
  its nine configurations, and all passed.

**`koch check-package` names each project that no longer builds beside the rest of the tree.** A
project whose lock lags a sibling builds as it did in its own suite, and can still fail here. That
follows a change of the public form of the sibling. The Architect ruled on D1 of #1939 that the
delegate of that project repairs it. So the check runs the install hook over the tree, and then
compiles one program for each project, which imports that project alone (`package.nim`). A break is
a finding inside the project, at the first error of the compiler.

Duty 3 of `CURATOR.md` then does the rest: the finding fails the branch of that project, and each
other branch and `main` list it. A lag that breaks nothing still fails nothing (Dependencies).

- The program imports the umbrella of the project, then each module below it, since an importer can
  import each. Cost: a module for JavaScript ends that read, so it goes unread, and so does each
  module after it. On 2026-12-27, those are modules of `tallier` and `tsicrepu`.
- The first error is the cause, because the compiler reads an import before the module that names
  it. So a project that breaks through another one repeats the finding of that one, and the repeat
  drops.
- The finding lies at the first place that the compiler names for that error. For an error inside a
  generic of a sibling, that is the call, so the caller has the finding. For any other error, it is
  the line itself, so the project of that line has it, whoever imports it.
- `pga_benchmark` and `pga_visualiser` are left out, since each one stops at the import of `pga`.
  The check reads that from the error of the compiler and from the lock, and holds no list. Cost: a
  break that a sibling causes there shows nowhere until the lock of that project moves.
- Each run tests what changed, by a rule of the Architect (Scoped checks). This check reads every
  project on each run instead, because a change of one project breaks another that nothing touched.
  The ruling on D1 of #1939 asks that each branch names it.
- Rejected: a suite that fails for such a project. On 2026-12-27, the new reader of `ricysoho` left
  `rickuhi` and `rictadni` behind, as the plan on #1605 expects. That suite then failed on each
  branch that changed the checker, though none of them could repair it.
- Rejected: a suite that leaves such a project out and skips. Testament prints nothing of a suite
  that passes, so the project could stay broken with no sign.
- Rejected: a verdict from one program that imports every project. On 2026-12-27, the compiler ended
  in a segmentation fault on one such program with errors, so it named no project after that point.
  The suite keeps such a program over the projects that build, so a clash of two still fails there.
- Rejected: the check inside `check-files`, whose name and usage text promise that it compiles
  nothing.
- Cost: every project compiles on each `koch check` and in one job of each run. On 2026-12-27, with
  Nim 2.4.4 on the container of four cores, the check of 16 programs took 10 s, and 32 s of
  processor time.
- Cost: a fault behind the first error shows once that one is repaired.
- Cost: the root curator owns each curator project. So a break in one of them blocks each root
  branch until it is repaired.
- Cost: no suite runs this subcommand of koch, so its call and its split hold by hand, as those of
  `check` do.
- Verified by `suites/test_package.nim`, over a tree of its own whose projects break in each way,
  and by `suites/test_lags.nim` for the lock.
- Verified by hand on 2026-12-27, with faults planted in a clone:
  - A name dropped from crier gave one finding, in knoller, and none in overseer or knower, which
    import knoller.
  - A fault in a module of `ricysoho` that its umbrella never imports gave one finding there. It
    gave none in `rickuhi`, which imports that module.
  - With `ricysoho` renamed, each of the three projects that import it had a finding.

## Costs of probes

**`koch check-costs` counts what each probe of a project costs the machine, at base and at the
branch** (`costs.nim`). A probe is a routine that does once what somebody waits for, as one drawn
frame, one key press or one run of a command. The check names each probe that costs more, and each
one that is gone. A project writes its probes in `tests/probes.nim`, and marks each one `{.apart.}`
of tallier. The Architect asked for a check of each project on 2026-12-27, since code gets slower
where nothing holds it (#1949).

- **Counts gate, and never a time** (Article VII.10). Guard of tallier takes them under valgrind.
  It gives the calls, the instructions and the bytes of each probe, and what it asks of the
  allocator.
- **Both sides are counted in one run, so the repository holds no file of counts.** Rejected: a
  baseline that each project commits. Two branches that move one cost would conflict on it, and each
  new compiler would age every one of them.
- **A rise takes a reason in a commit of the branch**, as the trailer `Cost: <probe>: <reason>`. The
  Architect ruled so on D1 of #1949. A probe that no trailer names still fails. Rejected: one
  trailer for all rises, since a reason for one would then hide the others.
- **A probe that base holds and the branch does not is a finding too**, and takes such a trailer. A
  new name could hide a rise, and so could a probe file that the branch drops.
- **Base is the commit that the branch forked from.** A probe that `main` made cheaper since
  then would blame the branch otherwise.
- **It stands in a second tree**, `koch-costs` in the git dir of the checkout, as the merge does
  (Merge with base). It stays there, so `dependencies/` is restored once.
- **A run of koch counts each side of each project, as many at once as the machine holds cores.**
  Each run holds the Guard of the branch, so a change of Guard moves both sides alike. The mark
  `{.apart.}` comes from the tallier that each tree holds or pins.
- **Each run starts in the same folder, so both sides have one environment.** A shell writes its
  folder into `PWD`, and the environment stands above the stack of a program. So its length moves
  the stack, and with it the bytes that the C library reads. A probe of glazier moved by 128 bytes,
  up or down with each 16 bytes of environment (#2159). Verified by `suites/test_costs.nim`, where
  each side leaves its environment and the two are the same.
- **A shell starts each of these runs, and a file holds what it prints** (`runCaptured`). Nim's
  `startProcess` serves no run beside another one, for three causes:
  - Its `workingDir` moves the whole process, so the run of another thread starts in the wrong
    folder.
  - Each program that starts at the same moment inherits the pipe of a run. The reader of that pipe
    then waits until those programs end too. So runs beside each other took turns.
  - Its `poStdErrToStdOut` closes one handle twice, so the run of another thread can lose its
    output.
  - Cost: a full disk cuts the file, and the run still ends with 0. So the last line of the counts
    gives their number, and output without that line gives no counts (`toCounted`). Verified by
    `suites/test_costs.nim`, with the output cut after each line.
  - Cost: a signal that stops koch stops none of these runs, so each one goes on to its end.
- **Bytes in a shared library take a band of two for each call**, where Guard takes 160 by default.
  That default covers a library that picks its code by processor (Article VII.12). Here both sides
  run on one machine, so only the place of each block on the heap moves them. Changes to the file of
  probes alone moved 2,226 bytes over 2,674 calls, 2026-12-27. The default would pass a rise to four
  times.
- **A probe that base lacks passes**, since it has nothing to rise from. So do the first probes of a
  project, and those of a base that does not build or restore. The run says that nothing was
  compared, since a finding there would blame the branch that repairs base.
- `koch check` runs it after the suites, for each changed project that holds probes. On the runner,
  one job does so for a pull request, and none for `main`, which has no base.
- `koch list-packages` names valgrind and binutils for it.
- Koch compiles tallier by path, so tallier pins the version of the checker. The rule on dead
  exports leaves it out, since other projects import it as a package.
- Cost: each side counts its own probes. So a change to the input of a probe moves its count, up or
  down. The probes of koch read `SIGNOFF` of `fixtures.nim`, which other suites read too.
- Cost: a trailer that names a routine alone explains each one of that name, in each project of the
  branch. It explains a rise of any size, also one that a later commit adds.
- Cost: an edit that touches no probe can move a count. Two globals and another order of the calls
  moved `answerSignoff` from 1,218,442 to 1,218,050 instructions, 2026-12-27. Two routines that
  share a hook of the compiler move so (`guards.nim` of tallier), and three smaller edits moved
  nothing.
- Cost: the compiler of C can move a count by a tenth with no new work. It then puts `realloc`
  inside `prepareAdd` of the runtime of Nim, and Guard counts there what it leaves out elsewhere.
  `answerMessage` rose so from 189,953 to 211,575 instructions, 2026-12-28. Callgrind counted 0.04%
  more for the whole program, and the C code of the routine was the same. `answerSignoff` rose by
  1.6% in Guard and by 0.5% with the allocator counted, 2026-12-28. A trailer explains such a rise.
- Cost: a branch that stands on another one also holds its trailers. So a trailer of that one can
  explain a rise of this one, until the other one merges. `answerSignoff` rose so, and only a run
  after the merge named it, 2026-12-28.
- Cost: Guard builds with the compiler of koch, and not with the pin of the project. All pins are
  one version today.
- Cost: two runs in one checkout share the second tree. The second one can stop with an error, or
  read the wrong commit.
- Cost: a build with optimisation of the probes and of all that they import, twice in each run. The
  probes of koch take 18 s on 4 cores, 2026-12-27. Five projects with six sides took 94 s in turn,
  and 42 s side by side, in one run of each on the same day.
- Cost: a probe that reads a path, a time or a random number moves by itself.
- Cost: the counts see a compiled program alone. A page waits on a guard of its own (#1951).
- **A probe that does no work must fail its run**, where work leaves a trace that the program can
  read. A probe whose input another change empties would else get cheaper, which is no finding. So
  each file of probes checks the answer of each one, also where the right answer is no finding.
- Cost: a sum over many calls hides one slow call. So each slow case takes a probe of its own,
  until Guard tells the most that one call cost (#1951).
- **A project with no `tests/probes.nim` is a finding** (`checkProject`), since the Architect asked
  that a check holds each project to its speed (#1949). `curator/wayfarer` stands on a list of its
  own, since it is a text and nobody runs its example. Rejected: a finding for each project whose
  waits a check cannot see, since only its delegate knows what somebody waits for.
- Verified by `suites/test_layout.nim`, which also holds that list to one project.
- Cost: the finding asks for a file. A file with no mark fails `check-costs`, as `test_guards.nim`
  of tallier and `suites/test_costs.nim` hold. A file that leaves a wait out passes, and so does one
  whose probe does no work. Reading holds both.
- Cost: a count sees the work of the program alone. So a longer wait on another program, on the
  network or on a disk moves no count. A probe that slept 5 ms and one that slept 1500 ms gave the
  same counts, 2026-12-28.
- Rejected: a line on that file in the steps for a new project of `CONTRIBUTOR.md`. It moves the
  stamp of each project, and the finding says as much at the first `koch check`.
- Verified by `suites/test_costs.nim`, over a script that stands for koch. It holds the tree and
  the commit that each side reads, each verdict, the band and the trailer. One run there fails with
  more output than a pipe holds. Another one counts many projects side by side, four times over, and
  it failed at each try with the form before `runCaptured`, 2026-12-27.
- Verified by hand, 2026-12-27, with one read of `checkInstallers` done twice. Its probe rose from
  31,400 to 53,777 instructions, and the check named it with five counts.

## Costs of importers

**`koch check-costs` also counts the probes of each importer, beside base and beside the branch**
(`importers.nim`). A change of a project can slow its importers and leave its own probes as they
were. Two changes of `ricysoho` did so within two days, and nobody saw it for three more. So the
Architect chose this check and the next one (#2310D1 a).

- **The pin of an importer is no side of the comparison.** Each search path into its clone gives way
  to the same project in the tree of base, and then in the tree of the branch. So a branch answers
  for its own change, and not for each version that the importer skipped.
- Every project of this repository gives way at once, since one of them can import another.
- **An importer that fails beside either side gives no count, and the run says so and goes on.**
  `check-package` holds the modules of most importers beside `main`, and never their probes. So it
  can pass where a count fails.
- **Both sides build the importer as base holds it.** A branch that changes the importer too then
  moves no count by that.
- The compiler takes a path of `nim.cfg` before one of the command line, as read with Nim 2.4.4 on
  2027-01-01. So the option `--excludePath` drops the first one. Verified by
  `suites/test_importers.nim`, which builds a program both ways.
- **A rise fails nothing in the run of the branch.** The Architect set that limit, so that an
  importer that lags holds back no project. The importer meets the rise in its own run once it moves
  its pin.
- **An importer counts only where its probes read a changed file.** The reader follows the imports
  and the literal `staticRead` of `tests/probes.nim`. A module that the branch removed counts where
  the importer names it still, so the run says that the importer breaks. With all files of a project
  changed, that gave 5 importers for `ricysoho`, 2 for `crier` and 1 for `rictadni`, 2027-01-01. For
  `tallier`, 13 read `probes.nim`, and at most 1 reads any other module but `symbols.nim`.
- **Instructions alone are compared, and a rise of 5% or less is not told.** Beside six merges of
  `ricysoho`, two rises among eight probes of `rickuhi` were the slowdown of #2310: 48% and 18%.
  Each other rise was at most 2.5%. Bytes that the C library read for one of those rose elevenfold.
- A changed project with no probes leaves its importers counted, since it has nothing of its own
  that would tell. `ricysoho` had none at both changes of #2310.
- On the runner, a build script of an importer that fails is named, and the step that installs
  packages goes on.
- Rejected: a trailer `Cost:` on the branch for each rise of an importer. A run would fail until it
  stands, and the ruling says that none fails.
- Rejected: a count on `main` after the merge, which opens an issue. The slow change is on `main` by
  then.
- Cost: a run that passes can be read by nobody. `GUIDE.md` asks the delegate of the change to post
  the line, and no check holds that.
- Cost: time. One run on the open branch #2284 took 256 s on 4 cores, 2027-01-01. It counted
  `ricysoho` and 4 importers on both sides. Counts of `rickuhi` alone took 110 s for each side.
- Cost: a change of `probes.nim` of `tallier` counts the most importers. That of #2097 took 470 s
  with 11 of them, and none rose past 5%. The job of the runner stops after 30 min.
- Cost: an importer whose probes do not build beside `main` tells nothing. `tailor` is one today,
  since its probes read a type that `rictadni` no longer has.
- Cost: a path that a macro or an expression builds is unread, so an importer can be left out.
- Verified by `suites/test_importers.nim` and `suites/test_costs.nim`.
- Verified by hand on 2027-01-01 with `rickuhi` at `572c691f`, beside the parser before and after
  #1933. `repairQuoted` rose from 53,486,911 to 79,233,980 instructions, and no other probe passed
  5%.

## Imports that no probe reaches

**`koch check-costs` names each routine that a project imports from another one and that no probe of
it reaches** (`unprobed.nim`). The count of an importer protects only what its probes run.

- **The compiler gives both halves, since a name alone says little.** By name, 5 routines of
  `rickuhi` read as unreached on 2027-01-01, and none of them was. Each was a field, a local or a
  routine of the standard library.
  - **Use:** a copy of each imported project marks its routines `deprecated`. `nim check` then warns
    at each place that names one.
  - **Reach:** the probes are compiled to C. A walk starts at each marked probe and follows each
    function and each constant that a body names. Each function gives the lines of source that it
    came from, so a template and an iterator count too.
  - A routine is reached where such a line stands in the routine itself, or in one that uses it. The
    compiler warns of no use inside the imported project, so the first way finds those.
- **A comment line in `tests/probes.nim` explains routines that nobody waits for.** Most imported
  routines are small, and a probe of each one would be work for nobody. Without that line the
  project would hold probes that say nothing.
- On 2027-01-01, the check named 2 routines of `rictaigau`, 2 of `tailor`, 6 of `tsicrepu` and 32
  of `teacher`. It named none of `rickuhi` or `rictadni`, and the comment of `assayer` explains its
  four.
- Each project meets it in its own run alone, once its code changes.
- An import of `tallier` is left out, since an instrument runs only where somebody measures.
- The projects of the checker are left out, since they reach each other by path and build as one
  program. The plan counts each of them with a change of the others. Cost: a routine that one of
  them imports and that no probe reaches stays unnamed.
- Code in `tests/` and `tools/` of an importer is left out, since nobody waits for it.
- Cost: reach is that of code, and not of one run. A branch that no probe takes counts as reached.
- Cost: a name stands for each routine of that name. One that a probe reaches hides another one with
  other parameters, or of another project.
- Cost: a generic routine of the importer that nothing builds tells no use.
- Cost: a line of reasons stays once its routine is reached or gone.
- Cost: a module that stops the compiler early is read up to there, and the run says so.
  `tree_page.nim` of `ricysoho` is one, since it asks for an option of its build.
- Cost: 2 to 18 s for each project that imports another one, 2027-01-01.
- Verified by `suites/test_unprobed.nim`, over a project that the compiler builds there. It holds
  each form that misled an earlier version. Those are a field and a routine of the library with one
  name, a template, an iterator, an operator and a body of one line. A table of routines and a
  routine inside `when` stand there too.

## Imports

**One reader reads each module that Nim source names, and the plan and two checks read it.**
`imports.nim` reads each `import`, `include` and `from` by line. A statement opens its line, past a
`when` guard on that line. It runs on while a bracket stays open, while a line ends in a comma, or
while the keyword stands alone. A module is each word between commas, or the prefix before a
bracket joined to each member. A comment, a string outside such a statement, and each line inside
a long string name nothing.

- Rejected: the tokens of knoller, which took about eight times as long as the read by line. Both
  read each Nim file of `eace8f13c` on the container of Figures, with Nim 2.4.0, on 2026-11-16.
- Cost: a block comment, and `"""` inside a string of one line, mislead the reader. A path that a
  macro builds names nothing.
- Verified by `suites/test_imports.nim`, for each form of statement, and each text that names none.

**An import by path that leaves its project is a finding at its line.** The finding names the
project that the import reaches, and asks for a package that `atlas.lock` pins (`CONTRIBUTOR.md`,
Dependencies). An importer by path compiles whatever the checkout holds, and a move of either
folder breaks it. A path into the clone under `dependencies/` stays inside its own project, so it
passes. The compiler tries each path from the folder of its source first, a bare name too. So
`x/../../../knoller` leaves its project as `../../knoller` does, and the check resolves each one.

- The checker is the one exception, as the Architect ruled on D1 of #927. Root `koch.nim` and the
  projects `overseer`, `knoller`, `crier`, `bouncer`, `knower` and `tallier` of `curator/` build as
  one program from each checkout. The table `LUT_REACHES_BY_PROJECT` gives each of them the paths
  that it reaches, and any other path into a sibling is a finding.
  - The source of crier, bouncer and tallier reaches no sibling, so each builds from its own folder.
    Knoller reaches crier, and overseer reaches
    `guards` and `routines` of tallier.
  - `tests/probes.nim` of each project but tallier reaches the module `probes` of tallier, for the
    mark of its routines (Costs of probes). No other file of these projects reaches it.
  - A sibling reaches crier and bouncer through the umbrella alone (Article I.6). Overseer and
    knower reach the modules of each other, and overseer reaches those of knoller.
- A search path of `nim.cfg`, or of `<module>.nim.cfg`, that leaves its project is the same finding.
  The compiler then takes a bare name from that folder, as an import by path does. The check reads
  each spelling of the option that `nim check` of Nim 2.4.4 took on 2026-12-22, as `-p:` or `path=`.
- A path to a file of no project, as `koch.nim`, is a finding that names the path.
- A line takes one finding for each project that it reaches, so a bracket of modules is one.
- Rejected: a suite in each package that reads its imports. Four copies held 559 lines, and each
  copy asked for each fix again (Article II.9).
- Cost: a new reach among the projects of the checker needs a line of the table first. A build of
  koch fails where a project of `PROJECTS_IMPORTED` lacks its row.
- Cost: an import that leaves `src/` for another folder of its own project is no finding. A clone of
  Atlas carries each folder.
- Cost: an import of a package that no nimble file requires is no finding, and nor is one of a file
  that does not exist. The compile fails on each, where a build reaches its line. A module that no
  build reaches, or a guard as `when defined(js)`, hides it.
- Cost: a module of the standard library written without `std/` is no finding here.
- Cost: a search path that opens with `$` or with `/`, and a second option on one line, are unread.
  None stands in the tree, read on 2026-12-22. A line inside `#[ … ]#` is read, though the compiler
  skips it. NimScript and nimble files are unread, as the plan reads modules alone.
- Verified by `suites/test_imports.nim`, for the imports of lojban_tagger as found and each form of
  statement. It walks each pair of projects of the checker, from sources and from tests. It holds
  eleven spellings of a search path. Verified by `suites/test_overseer.nim`: the finding reaches
  `auditTree`.

**A curator project imports a contributor project outside `common` in its suites alone.**
`checkImportsCurator` reads each Nim file of a curator project outside its `tests/`. An import that
names such a project is a finding at its line. The import names it by its package, by `pkg/`, or by
a path into the clone of it. A program of a curator then never waits on a project that curates
nothing. A test of shown words still runs the parser of their language (Article XIII.10).

- The Architect ruled so on #2153D1, option a.
- Rejected: a move of the parser to `contributor/common/`. Four projects of `bangu` import it, and
  each would change for the suite of one project.
- Cost: a change of the parser can fail that suite, once its project moves its pin.
- Cost: the check holds the folder, and never the reason. A suite that imports such a project for
  another need passes, and a person who reads the diff finds it.
- Cost: a module of the project itself that has the name of such a package is a finding too.
- Verified by `suites/test_imports.nim`, for each form of the name, in a program and in a suite.

**`GUIDE.md` names the shared projects in one table, and no check asks a project to import one.**
Article II.8 sends a project there where the standard library gives no answer. A check of the source
cannot tell a part that somebody wrote twice from a part that only looks like it.

- The Architect ruled so on #2210D1, option a, with a check later.
- Rejected: a gate on settings and input now. `tailor` still changes what an importer sees, and one
  other project alone runs on it, read on 2027-01-01.
- Cost: a project that reads past the table writes its own part, and nothing turns red.
- The check that follows tries each control of a page by each way of input (#2263). It also refuses
  a page that takes keys or keeps settings without `tailor`.
- Verified by `suites/test_domains.nim`: each project of `contributor/common/` has a row with its
  need. Reading alone holds the rows of the other projects, and what each row says.
- Cost: the plan does not run that suite for a new project of `contributor/common/`. So the next
  change that selects overseer fails, unless somebody asked for the row. `GUIDE.md` says so below
  the table.

**A build script imports no package, itself or through a module of its project.**
`koch list-packages` runs the subcommand `system` of each build script before the runner restores
`dependencies/`. So a build script that imports a package does not compile there, and the runner
installs none of what it declares (#934). The check follows each import of the build script through
the modules of its project. The first package that it reaches is a finding at the line of the build
script that leads there. The finding names the package and the module that imports it.

- The test for a package: a module that opens `std/` is the standard library, as STYLE.md §5 writes
  it. A module of the project is a Nim file that the tree holds there. It resolves from the folder
  of the module that names it. Any other module is a package. That is a name that the folder lacks,
  which a search path of `nim.cfg` finds, or a `pkg/` name. It is also a file that the tree lacks,
  as in the clone under `dependencies/`.
- A module of another project that the build script reaches by path is read no further, since the
  check of paths reports that import.
- Cost: a module of the standard library written without `std/` reads as a package, as knoller
  ranks it (`rankImport`). Each build script of the tree writes `std/`, read on 2026-11-15.
- Verified by `suites/test_imports.nim`, for the case as found and its domain. The domain is the
  standard library, and modules of the project by path, by bare name and by `include`. It is also a
  cycle, a name of a package, a `pkg/` name, a file the tree lacks, and a module of another project.
- Cost: inside one process, the check of build scripts took 47 ms, 40 ms and 40 ms over the tree.

## Scoped checks

**The static pass stays whole-tree, and only compilation is scoped.** A project enters the test set
when a changed path under it is anything but its records (`FILES_PROJECT`). The records of a project
that keeps its own prose are its code, save their stamp rows (`## Prose in its own language`). A
change to `koch.nim` or to one of its two configs selects `curator/overseer` alone, since its suites
read koch. Nothing selects every project.

The push run on `main` plans against the base of that push, and the weekly run against its window.
So every run tests what changed and nothing else (CURATOR.md duty 11). `check-package` alone takes
no plan, and compiles every project (Package of repository). The suite of a contributor is the
contributor's to run. A path inside no project selects nothing, unless a source
imports it or a suite reads it. A re-stamp of records alone compiles no project, while every stamp
is still checked.

- Rejected: a scope on the static pass. The static pass takes 10 to 13 s on four cores (Figures).
  The suites of `curator/overseer`, which a change to the checker selects, cost about 66 s warm. A
  scope saves a part of the pass. It costs a second code path, and the whole-tree layout and stamp
  guarantees. The `edit` hook asks for one file, since it reports on one (Hooks on tool
  calls).
- Cost: a change to the checker can leave an unchanged project red until it next changes, and
  nothing compiles it sooner. To run that suite is the work of that project, as the rule intends.
- Cost: `projectsTest` reads the path, and never the content. So a comment edit in `koch.nim`
  compiles `curator/overseer`: one project, about 66 s warm (Figures). `comments.nim` already
  extracts comments for each kind, so `list-projects` could ask whether anything but comments
  changed. The plan reads one content alone: a stamp row of a record that keeps its own prose,
  which `koch stamp` writes.
- Rejected: that comment detector, because it errs toward compiling too little. A wrong
  "comments only" reports green for work it never did, which is the failure this repository
  refuses everywhere else.
- Verified by `suites/test_plan.nim`: a README-only change plans `[]`, and a one-line source change
  plans that project alone. A change to `koch.nim` plans `curator/overseer` alone. `--recent` plans
  every project in a repository younger than its window, and nothing over a window without a commit.

**A change inside a folder that another project imports selects that importer.** An importer
compiles what it imports, so a change there can break it. The folder is the first one below the
project, as `src` or `tools`, since a module there can import any other module of that folder. A
change to the nimble file of the project selects each of its importers too. That file names the pin
and the packages that they compile with. The importers of an importer are selected in turn, until
none is added.

The plan reads each relative `import`, `include` and `from` of each Nim source, through the
reader of section Imports. It resolves the path against the folder of that source. A statement on
several lines, behind a `when` guard, or with a quoted path counts. A comment, a string outside
such a statement, and a line inside a long string import nothing. So a project that adds an import
is selected from then on, with no list to keep.

- **`koch list-importers` names each project that imports one, by that map and by the search paths
  of each `nim.cfg` and `<module>.nim.cfg`** (#2000). The importers of a common project have a say
  in each change that they can see. `GUIDE.md`, How to change a project that others import, gives
  that rule. By the locks alone, `tallier` had 4 importers on 2026-12-28, and by this subcommand it
  had 13. Some reach it through the clone of another package, and the curator projects import it by
  path. Verified by `suites/test_plan.nim`.
- A search path counts by the name of the project, and not by its folder. The clone of an importer
  holds the commit that it pins, and so the folder before a move. Tallier moved, and 11 of its 16
  importers pinned an older commit then. Cost: two projects of one name would read as one.
- Cost: a project that only plans to import another one stays unnamed, since nothing in the tree
  says so. The shared issue names it.
- Cost: the subcommand misreads the forms of a search path that section Imports misreads. A path
  behind `@if` or inside a block comment counts, so a project can stand in the list falsely. A path
  of a `config.nims`, or one that opens with `$` or `/`, counts for nothing. No file of the tree
  held one of these forms on 2026-12-28.
- Measured on 2026-11-16 by `importersByPath` over the tree at `17f439c14`: `curator/audit`
  imports `src` of knoller, and no other project imports another one by its path. The check of
  paths of section Imports holds that, since only the checker may.
- Rejected: knoller alone, by the text of its path, which compiles no importer of another project.
- Rejected: `src` alone, since a tool of one project can import a tool of another, and `src`
  alone would select no importer of that tool.
- Rejected: the importers of a project for each change to any of its code. A suite of the parser is
  no folder that an importer imports, so that compiles more for no gain.
- Cost: an importer turns red on a change to the surface of the folder that it imports, until it
  follows. So that project keeps the old name while its importer moves.
- Cost: the plan reads the text of each import. So a path that a macro builds selects no importer.
- Verified by `suites/test_plan.nim`, for each case as found. A change to the source or the tools
  of the parser selects the tagger, and an importer of the tagger too. Each form of import counts,
  an `include` among them, and a line inside a long string does not. A suite or a record of the
  parser selects no importer.

**A change to a file that a Nim source reads as it compiles selects the project of that source.**
Suites of `curator/overseer` and `curator/knower` hold samples of root files, as those of
`GUIDE.md`. So a change to a sample can break such a suite, and the file lies in no project. The
plan reads each call of `staticRead` whose path is a literal, and resolves it as it resolves an
import. The file is the whole key, and the importers of a reader are selected as those of any other
project.

- Case as found: a change to the figures of one sample of `GUIDE.md` broke a suite of
  `curator/knower`. The plan compiled no suite of it, so the push run of that merge on `main` was
  green.
- Measured on 2026-12-25 over the tree at `3c620c58`, in a debug build, as koch is one. The reads
  take 5 ms, and the imports take 330 ms.
- Rejected: a list of root files with the suites that read each one. A suite that gains a read
  would wait for a line of that list.
- Cost: a change to a root file that a suite reads compiles both projects, since each imports the
  folder of suites of the other. For each such file but `GUIDE.md`, the compile of knower finds
  nothing.
- Cost: a path that an expression builds selects nothing, and nor does a file of a project that a
  suite reads as it runs. These suites miss a change so, as read on 2026-12-25:
  - The suites of `curator/knoller` and `contributor/common/tallier` read their own `README.md`.
  - A suite of `dance_ontology` reads its own `GLOSSARY.md`, and `curator/overseer/src/assets.nim`.
  - `suites/test_package.nim` compiles an import of the umbrella of nearly every project.
- Verified by `suites/test_plan.nim` for the case as found, over the tree of this repository too.
  Each form of call stands in `suites/test_imports.nim`.

**A change inside a folder that a suite reads as it runs selects the project of that suite.** No
literal names a folder, so `LUT_READER_BY_FOLDER` names each one that lies in no project. These are
`.claude/agents/` for `curator/knower`, and `.claude/mods/` and `.github/workflows/` for
`curator/overseer`. A test refuses a row whose folder is gone.

- Cost: a suite that comes to read another such folder needs a row by hand, and no check asks for
  one.

**A change to the `README.md` of a domain selects each project there that shows the path of its
page** (`readersPath` of `plan.nim`). That file links the page of the domain, and koch puts this
link into each path. No source imports it. So #2224 linked five domains, and the run of that change
drove no project whose page got the new link. The drive of `rictadni` then failed on `main`, since
its test held that a path has one link.

- A Nim source or a page that names `name-pages` or `homes.nim` tells of it, in a comment too. A
  project that spells its path by hand says there what it copies, and the same change breaks it. On
  2027-01-01 these were eight contributor projects.
- Rejected: a list of them by hand. A project that gains a page would wait for a line of that list.
- Cost: a source that names one of the two for another reason runs for each such change. Four
  commits touched the `README.md` of a contributor domain from 2026-12-24 to 2026-12-31.
- Cost: a change to `homes.nim` selects none of them, though the path takes its form there. Each
  change of the home pages would else drive each one, and `suites/test_homes.nim` holds the form.
- Cost: the root `README.md` gives the link of the page of the repository, and selects none for it.
  It selects a project whose source reads that file as it compiles, as `dance_ontology` does.
- Verified by `suites/test_plan.nim`, over the tree of this repository too. There it judges each
  project of `bangu` by its own files, since a page can drop its path. Each of six faults planted in
  `plan.nim` failed it, by hand on 2027-01-01.

**A project that requires another project as a package is no importer of it.** It imports by the
name of the package, and it compiles the commit that its `atlas.lock` pins. So a change to the
other project does not select it, and a move of its lock does, as any change of its code does.
`curator/assayer` requires knoller so (`curator/assayer/PROVENANCE.md`, Package).

- Cost: a change to knoller that breaks a test of assayer shows when the lock of assayer next moves.
  `check-package` names a break of its source at once.
- Verified by `suites/test_plan.nim`, on a fixture of the case. A change to a source or to the
  nimble file of knoller plans `curator/overseer` and not a project that requires knoller as a
  package. A change to the lock of that project plans it, and an import by path plans it again.
- The check of imports by path holds assayer to that (`## Imports`). So a path import that a change
  to assayer brings back is a finding of the same change.

**The weekly run fires, and it promises a day rather than an hour.** Verified on the runner,
2026-09-07: every project planned, each on its own pin, and its jobs started within one second.
The phase finished in about four minutes, against about nine summed. It fired **6 h 09 m after
its 06:00 slot**, which is what GitHub does with `schedule` under load. So a curator who reads
the cron and returns at 06:05 finds nothing. To wait is part of a read of this signal.

**The weekly run tests what merged inside `DAYS_RECENT`**, and nothing in a quiet week. It
judges "code" by the record-file exclusion that scoped runs use. Rot arrives with merges, and
to compile a project that nothing touched is runner time for no information.

- Rejected, by the rule of the Architect that every run covers what changed: a weekly run of
  the suites of every project whenever anything merged. Rot that a change of the checker brings to a
  project surfaces when that project next changes.
- Cost: rot from outside the repository goes unseen through a quiet week, such as a runner
  image that moves under a pinned compiler.
- The window is named twice, as the cron and as `DAYS_RECENT`, and `checkWindow` holds the two
  together (Watching main).
- A repository younger than the window has every commit inside it. So the skip is verified by
  suite rather than by a live run. `test_plan.nim` drives `recentFor` on a throwaway repository,
  and drives the decision of `jobs` over code, record-only and empty changes. `test_tree.nim` drives
  `revBefore` at both ends.

## Project runner

**`testament --nim:<absolute> pattern <file>` for each test file of each project, four files at
once.** Koch holds the subcommand once, and no build file for each project exists. The compiler path
is absolute, because testament resolves `--nim` against its working directory. A failure is a
finding at the file, and it echoes the exit code.

- Each file prints a line as it starts, and all of its output as it ends (`runCaptured`, Costs of
  probes). So the order of output varies from run to run. The findings keep the order of the
  projects, then of the files.
- Rejected: the output of every file once all ended. A run that a time limit stops then shows
  nothing.
- Cost: a run that is stopped shows no output of the files that ran. The log of a `test` job on the
  runner shows none of a file until it ends.
- Cost: a signal that stops koch stops no testament. So each one that runs goes on to its end, and
  a second run can meet it in the same `nimcache/`.
- **Each file writes its temporary files to a folder of its own**, which koch makes and names in
  `TMPDIR` (`runHeld`). Two files of `pga_visualiser` run one suite, and that suite writes fixed
  names there. In one folder, 3 of 42 pairs of the two programs broke each other, started 0 to 4 s
  apart. With a folder each, none of 42 did, by hand on 2026-12-28.
- The folder goes once its file passed, or holds nothing. Else koch prints where it stays.
- Rejected: files in turn for each project whose files share a name there. One green run shows no
  such name, since the fault depends on the moment. So a list of them is never known to be whole.
- The runs of one project also share `testresults/pattern.json`, and nobody reads it.
- The files of the project with the most bytes of tests start first, so a long one seldom runs alone
  at the end. Cost: bytes rank time only roughly. They count `tests/browser/` too, which testament
  never runs.
- **One file can build what the other files of its project link, and then it runs before them**
  (`LUT_FIRST_BY_PROJECT`). Each file of `dance_ontology` that links its engine builds it where it
  is absent. Four at once on a fresh checkout cloned it into one folder, and two of them failed,
  2026-12-28. Cost: the files of other projects wait for that file too.
- Where the project lacks the file that its row names, its files run in turn. So a rename there
  breaks nothing, and costs time until the row follows. A test names each row that is out of date.
  Cost: a project that moves leaves its row behind, and duty 13 of `CURATOR.md` alone holds that.
- Cost: two files that write to one path of their project break each other, and nothing checks for
  it. The tests of each project with two files or more were read on 2026-12-28, and only the engine
  of `dance_ontology` is such a path.

Each row is one run of the tests of one project, warm, on a container of four cores, 2026-12-28.

| Project | Files | In turn | Four at once | Its longest file |
| --- | ---: | ---: | ---: | ---: |
| `dance_ontology` | 9 | 428 s | 300 s | 268 s |
| `curator/tallier` | 9 | 268 s | 115 s | 115 s |
| `pga_benchmark` | 4 | 170 s | 59 s | 59 s |
| `curator/teacher` | 8 | 55 s | 30 s | 28 s |

- The 300 s of `dance_ontology` hold the build of its engine, which took 23 s before all other files
  start. The run in turn found that engine built.
- Four files of `pga_benchmark` took 2.6 GB at once, the most of any project. The runner of GitHub
  holds 16 GB.
- `ricysoho`, `pga_visualiser`, `rickuhi`, `rictadni` and `tsicrepu` gain little, since one file of
  each takes most of its time. `curator/wayfarer` and `glazier` take seconds either way.

**The drives of three projects run at once too, and each drive that holds a time of the real clock
runs alone after them** (`runDrives`). A drive waits on one browser at a time, and keeps about one
core busy. So a change that touches several projects waits for the longest drive, and no longer for
their sum. Each row is one run, warm, on a container of four cores at 2.30 GHz, 2027-01-01.

| Drive | In turn | Three at once |
| --- | ---: | ---: |
| `curator/teacher` | 242 s | 248 s |
| `dance_ontology` | 64 s | 67 s |
| `curator/knower` | 16 s | 10 s |
| All three | 322 s | 248 s |

- Each drive gave the same verdict both ways, in one run each. Each server takes a free port, so two
  drives meet on no port.
- **Each drive beside others builds in `nimcache/drive` of its own project** (`envChild`). Five
  projects name their page `tools/page.nim`, so Nim gives all of them the cache `page_d` of the home
  directory. Most drives call koch too, and Nim links koch again where another folder calls it. Two
  builds at once in one cache mix their objects, and one of them fails.
  - Two pages built at once from cold, 2027-01-01: 6 of 8 rounds failed in one cache, and 0 of 8
    with a cache for each. They were the pages of knower and teacher.
  - Three projects that called koch at once: 3 of 90 calls failed, by a review on 2027-01-01.
  - `XDG_CACHE_HOME` moves the caches of Nim, and `KOCH_CACHE_DIR` that of koch (`koch.nims`).
    Playwright seeks its browsers in the first folder, so `PLAYWRIGHT_BROWSERS_PATH` names the
    folder of before.
  - Rejected: `--nimcache` in each build script. Each new page would need it, and no check asks.
  - Cost: the first such drive of a project builds koch from cold. All three drives took 271 s so,
    and 206 s once warm, in one run each. Each cache holds about 60 MB.
- `pga_visualiser` runs alone, since its checks judge calls of its page by the real clock, and its
  record gives the times under load. So does `tsicrepu`, which refuses a syllable that comes later
  than 4 s. Its record gives 1.8 s for one phrase, and no load beside it.
- Rejected: drives beside the test files, which fill the four cores by themselves.
- Cost: nothing finds a new drive that judges by the real clock. Article IX.12 asks such a check to
  say so, and a row of `DRIVES_ALONE` then keeps its drive alone.
- Cost: a drive with others beside it prints nothing until it ends. A `drive` job on the runner
  holds one project, so it still prints as it goes.
- **A program that still writes to the temporary folder of its drive costs no verdict.** A child of
  a browser can do so as it dies. The folder then stays, and the run names it. Else its removal
  raises, and the findings of each run beside it go too.
- Verified by `suites/test_projects.nim`, where three drives wait for each other, and one alone
  meets none. It also reads where Nim built each page. `suites/test_plan.nim` holds one finding for
  each drive that fails, and `suites/test_merge.nim` the folder of koch. Each of 11 faults planted
  in `projects.nim`, `plan.nim` and `koch.nims` failed one of them, by hand on 2027-01-01.

Each project carries a `Target`: its directory, and the `bin` of the toolchain that serves its
pin. Tools come from that `bin` rather than from `PATH`, because two projects on two pins
would otherwise share one compiler in silence. Verified by `suites/test_projects.nim` with a
passing and a failing fixture, driven through real testament.

- Cost: a project in another language needs its own runner arm.

## System packages

**System packages are installed from the declaration of each project, and never from names in
a workflow.** `koch list-packages` runs the `system` subcommand of each selected project, and prints
the union, sorted and deduplicated. The action below reads it and installs. Koch prints and never
installs, because which package manager serves a name is the business of the machine, while the list
is the project's.

- Rejected: `koch list-packages` for each subcommand. The install took 32% of the `drive` job on the
  runner, 2026-09-08, which bounds what it could save.
- **`koch list-packages --costs` prints what `check-costs` needs:** the packages of koch, and of
  each project whose probes it counts. On 2026-12-28 those are 9 names for a branch that touches
  overseer, knower and teacher, and 15 for every project with probes. All projects declare 29.
- Cost: it reads the `system` subcommand of the branch alone, and never that of the base. Where a
  branch drops a package that the probes of the base need, the base gives no counts to compare.

**One action installs packages in every workflow, and no stall of a mirror holds a job.** The mirror
of the runner can stop in the middle of a download, and `apt` waits 30 s for each stop.
`.github/actions/install-packages` holds the design in its header.

- Of 683 such steps from 2026-12-27 22:00 to 2026-12-28 07:00 UTC, the middle one took 33 s. Three
  took over 20 min, and one of them 6 h.
- `apt` waits 5 s here, and asks up to 10 times more. Verified by hand on 2026-12-28, against a
  mirror on the container that stalled 8 times over 12 packages. It took 40 s, and 242 s with
  the defaults of `apt`.
- A runner that holds each package of a project reads no mirror. The three jobs of a project that
  declares `coreutils`, `libbrotli1` and `unzip` alone are such ones.
- Each caller bounds the step at 10 min, and `test` and `check-costs` bound their job too.
- Cost: a package that the image holds keeps its version, where `apt-get install` raised it before.
  The baselines of the machine name gcc and valgrind, and valgrind is not in the image.

Only bare names survive the read. The contract is one name to a line. The one other thing
that reaches that stream is the compiler complaining, which always spells a position first. So
a line that carries whitespace is dropped.

**Each build script compiles into `nimcache/tools` of its own project.** Nim names its default
folder after the file, so each `tools/build.nim` of each checkout shares `build_d` under the home
directory. Two compiles at once mix their objects there, and one of them can fail to link.

- Measured on 2026-12-24 with Nim 2.4.4, on the container with 4 processors. Two checkouts compiled
  the build script of knower at once into an empty shared folder, and 5 of 72 compiles failed. With
  a folder for each project, 0 of 48 failed.
- It turned the suite of knower red once, where two checkouts ran `koch check` at once. The runner
  gives each job its own machine, so this fault reaches a container with several worktrees alone.
- Cost: a build script compiles once for each checkout, and not once for each machine.
- Cost: a person who runs `nim r tools/build.nim` by hand still shares the default folder.
- Cost: `simulation/engine.nim` of `dance_ontology` runs its build script at compile time with no
  folder of its own, so it still shares that folder (#1619).
- Verified by `suites/test_projects.nim`, for a subcommand that prints packages and for any other
  subcommand.

**A build script that fails is a finding that names it, and `koch list-packages` exits 1.** A build
script that fails gives no package. The finding carries the exit code and the last line of the
stderr of the build script, where the compiler says why. It goes to stderr, since the action that
installs reads stdout as the list.

- Rejected: a failed build script that gives no finding. The subcommand then prints nothing and
  exits 0, so the runner installs nothing, and a suite stops at the tool it lacks
  (`protoc: not found`, #934).
- The exit is 1, so the install step of the runner goes red. The action names `shell: bash`, so
  GitHub runs it under `-e -o pipefail`. There, the assignment of the packages fails the step where
  koch exits 1. Verified by hand, 2026-11-16, under `bash -e`, with the lines of that step, `echo`
  in place of `apt-get`. The clone was at `eace8f13c`, with `tools/build.nim` and `tools/lists.nim`
  of lojban_tagger at `c83a6a204`. The step stopped at the assignment, before any install.
- Cost: no suite runs subcommand `list-packages` of koch, so its print of the finding and its exit
  hold by hand. Verified by hand in the same clone: koch named the build script on stderr and exited
  1, with lojban_tagger named and with no project named. With the build script as committed, it
  printed the packages of lojban_tagger, wrote nothing to stderr, and exited 0.
- `nim r` exits 1 for each failure of the subcommand, so the code in the finding is 1.
- Each build script that compiles prints what it printed, and the subcommand exits 0 for it.
  Verified by hand, 2026-11-15, for each project with a `system` subcommand, on a checkout with no
  `dependencies/`, as the runner holds one.
- Verified by `suites/test_projects.nim`, for a build script that prints, and one that
  the compiler refuses. It also holds a subcommand that exits other than 0, and one that prints
  nothing. Verified by
  `suites/test_plan.nim`: the form that reads the tree and `systemRepository`, which koch calls,
  each give the finding.
- Cost: stderr is read once stdout ends. So a build script that writes a pipe's worth to stderr
  before it closes stdout waits on that pipe.

**Koch declares its own system packages, as the rule it enforces asks of every project.**
`SYSTEM_KOCH` in `projects.nim` pairs each one with its reason. It holds git and curl, `tar` for the
tarball that `fetchRelease` unpacks, and `coreutils` for `sha256sum`. It also holds `libbrotli1`,
because `koch drive` and the suite of the store read `woff2` font faces through `font_files.nim`.
Guard of tallier runs valgrind, and `objdump` of `binutils`, for `koch check-costs`.
The runner holds it: verified by run 906 of `check`, whose `test` job ran that suite and passed.

`koch list-packages` with no project prints those and every project's, unscoped, so one
command answers what a machine needs before any of this runs. To name a project keeps the
meaning for each job that the runner asks for.

**The jobs `test` and `drive` each install what their project declares.** A suite can load a
library or run a command that the `system` subcommand declares. The suites of rictadni load
`libssl3` and run `openssl` (#780), so without the install they pass only on an image that holds
both. A project that declares nothing installs nothing, so the jobs of
`curator/overseer` and `curator/knoller` keep their time.

- Cost: a job whose project declares packages spends an `apt-get update` and an install. The
  same step took 1 m 47 s in `drive`, measured 2026-09-08, and that figure includes the compile
  of koch, which `test` shares with `koch test`.
- Unverified on the runner for `test` until a job of a project that declares packages runs it.
  The lines are the ones that `drive` runs.

**The jobs `test`, `drive`, `check-costs` and `build-windows` run on `ubuntu-24.04`, the release
that the machine baselines name.** They build and run the code of a project, so the toolchain of the
image reaches what they measure. The machine baselines of pga_benchmark name gcc 13.3.0 and valgrind
3.22.0 of Ubuntu 24.04, and the delegate containers run that release too. `ubuntu-latest` moved to
Ubuntu 26.04, with gcc 15.2.0, between 2026-11-04 and 2026-11-09. On it, `koch drive` of
pga_benchmark gave 8 findings: `compiler_c` and `tracer` differ in each of four machine baselines
(#848).

- Verified from the logs of the runner. Image `ubuntu-24.04` 20261101.360.1 drove pga_benchmark
  green on 2026-11-04, and image `ubuntu-26.04` 20261101.186.1 gave the 8 findings on 2026-11-09.
- Rejected: new baselines taken on 26.04. A delegate container would then name another build
  than the baselines, and its `koch check` would fail.
- Cost: when GitHub retires the image of 24.04, the jobs, the containers and the baselines move
  together, in one change.
- Every other job runs koch alone, on its own pin, so it stays on `ubuntu-latest`.

Nim is deliberately absent. It is the toolchain that koch runs under, rather than a package
that a machine installs, and `compilers.nim` of knoller resolves each pin itself. npm is absent
because it belongs to the project that carries a node manifest, and `restoreNode` reports its
absence by name. The root `README.md` points at the subcommand rather than names packages, so the
declaration is the only statement and nothing can drift from it.

- Rejected: an exemption stated in `CONTRIBUTOR.md`, which leaves the rule true and the
  repository still answering its own question in prose.
- Cost: the packages of koch are unconditional, so a machine that needs none still installs them.
- Verified by `suites/test_plan.nim`: koch declares what it needs, as the rule asks of each project.

## Tests

**Testament over `tests/t*.nim`, with each stub carrying the header from STYLE.md §6, and without
`-r`.** `-r` would run every test twice, and `--outdir` breaks the search of testament for the
binary. So binaries sit beside sources, and git ignores them everywhere (`**/tests/t*`).

Suites are named after an article of the constitution where one fits, else after the module. The
suite or test name cites the clause that it replicates. A trailing comment labels the case that one
assertion separates. `suites/fixtures.nim` builds the fixtures: a smallest clean tree with a project
under each root, and throwaway git repositories. It also reads the table in the header of a module.

**The suites of this project compile as one program.** Each suite is a module under
`tests/suites/`, and `tests/test_suites.nim` is the one stub. It imports every suite, so the
compiler reads the standard library and `std/unittest` once, and not once for each suite. The
import list is read from the directory at compile time, so a suite that is added also runs.
The stub leaves out `-d:nimUnittestAbortOnError:on`, so every failure shows in one run.

- Rejected: one stub for each suite, as each suite compiles the same standard library again. Warm,
  a compile and run of the joined program takes about 78 s, against about 231 s for each suite in
  turn (Figures).
- Rejected: one testament for each suite, four at a time. Warm on four cores, it takes about 63 s,
  so it saves about 15 s (Figures). That is one compile of the standard library for each suite.
- Rejected: the `joinable` megatest of testament. `pattern` never reads that key, and
  `testament all` reports "output different" for passing `std/unittest` suites.
- Rejected: `-d:nimBetterRun`, which skips a compile whose inputs did not change. The import
  list read from the directory is not such an input, so a new suite would not run.
- Cost: a compile error in one suite, or an exception outside a `test`, stops every suite.
- Verified by hand, 2026-09-24: two failures put in two suites both show, with file and line,
  and the other suites still run. The exit is 1.

`git ls-files '*/tests/t*.nim' '*/tests/suites/t*.nim'` counts the suites. No count is written
here, because a written count goes stale.

**Trap: `koch check` selects suites from committed paths.** `pathsChanged` reads
`git diff <base>...HEAD`, so a change that is not committed selects no project. `koch check` then
passes on a tree that a fresh checkout fails. Commit before `koch check`, or run
`nim r koch test <project>`, which runs that project whatever changed. Testament itself
rebuilds a suite whose source module changed, with a warm `nimcache`. Verified by hand,
2026-09-24: a change to `src/findings.nim` alone is compiled into the next run.

## Type checking

**The runner reaches the TypeScript of every project through the subcommand of that project.**
`koch check-types` restores node tools from the lock of the project, and runs
`tools/build.nim types`. That subcommand derives whatever those scripts read, and type-checks every
configuration, and it stops before anything that needs a browser. Koch names the subcommand and
nothing else, because what a check needs differs for each project, while the name need not.

- **Enrolment is derived, and never listed.** `directoriesNode` selects the projects that hold
  `package.json` beside `package-lock.json`. So a project enrols by carrying them, and no
  second list can drift. The lock is demanded because `npm ci` needs one, and unpinned tools
  would be the one thing here that nothing pins.
- **No pin is resolved and no toolchain fetched**, because `tools/build.nim` compiles no
  project code. It derives declarations by a read of source as text. To build a commit-pinned
  compiler to run a build script would cost minutes for no checking. Cost, and the condition
  it rests on: this holds only while a `types` subcommand compiles no project code. One that did
  would need its pin, and would become a matrix job.
- **Scoped as `test` is, though with no matrix.** The scope lives in the subcommand, which takes
  the projects that one change asks for, by the `projectsTest` rule. `--recent` scopes it to the
  window of the weekly run.
- **Absent npm is a finding that names it, and never a skip.** A check that quietly does
  nothing reports green for work it never did.
- Verified by hand against the regression it exists for, 2026-09-07. A rename of
  `nimSceneHandles` to `nimSceneSlots`, with nothing else touched, reports one finding over
  `TS2304` at four sites in `construct_section.ts`. Reverted, it reports 0 findings.
- Cost, unmeasured on the current pin: the whole subcommand, with `npm ci` included.

## Node packages

**Scripts take base JavaScript, Node built-ins and three tools alone** (CONTRIBUTOR.md, TypeScript
and Node). `checkPackagesNode` runs in the static pass. A manifest refuses each runtime package, and
each dev dependency off `PACKAGES_ALLOWED`. A TypeScript import names a path, a `node:` built-in or
a listed package. A page or SVG refuses each `<script>` from another host, or with a body (#1078).

- A script under `.claude/mods/` also imports `claude-code`, which the engine of a mod holds, so no
  manifest can name it (`## Mods`).
- A scanner reads each import, since koch holds no parser of TypeScript. It holds a stack of
  strings, templates, comments and regular expressions, so `'stands to start from'` names no
  module, and an import inside `${}` names one. Cost: a regular expression after a word or `)`
  reads as division, so its quote can open a string or a template. A specifier on the line after
  its keyword reads as none. Such a miss can import a package that a listed tool pulls in, as
  `playwright-core`. Rejected: a list of the built-ins of Node, which moves with each release.
- A plain path alone passes: before its query, it holds letters, digits and `.-_~%/` alone, and
  opens with no `//`. The rule decodes nothing, since each decode copies the browser in part, and
  each part left out is a way past. `<script>`, `<base>` and `xml:base` take it under any prefix, in
  a comment too, and a tag reads as HTML reads it. `srcdoc`, `<!ENTITY`, `<!ATTLIST` and
  `<?xml-stylesheet`, whose XSLT can build a script, are findings. Cost: a frame, object or embed at
  no plain path reads as none, since its script runs apart from the page.
- A `.js`, `.mjs` or `.cjs` file outside a folder `build/` is a finding, beside that of an unread
  kind. A body of a script but `@SCRIPT@` is one, a script at an address may keep a blank body, and
  a type changes nothing. The doc of `packages_node.nim` names the end of a body and each cost.

**`koch advisories` asks npm for each lock, and the `npm` workflow runs it each Wednesday.** The
answer moves with no commit here, so `check` never runs it. `npm audit --package-lock-only
--include=dev --json` reads the lock alone, and each package that it names is a finding at the
lock, so the subcommand exits 1. Without `--include=dev`, `NODE_ENV=production` or `omit=dev` reads
a lock of tools as clean. `npm view` gives the latest release of each dev dependency, and one locked
below it prints a line that fails nothing. An answer that cannot stand exits 2, and so does a named
project with no lock, so the issue never closes for work not done.

- Each project takes one issue, labelled with its role and `curator`, as `head` does. Exit 1 opens
  it only beside the identifier of a finding, since a crash of koch exits 1 too. The issue leaves
  out the lines of tools behind, by their identifier, so a new release of a tool never comments.
  Cost: a project that drops its lock leaves the matrix, so a curator closes its open issue by hand.
- Rejected: `npm outdated`, which prints `{}` over a lock with no `node_modules` (npm 10.9.9).
- Cost: one ask for each lock and for each dev dependency, 4.8 s over the three locks, 2026-11-27.
- Verified by `suites/test_packages_node.nim`, and by `nim r koch check` at `e6936a30`, 2026-11-28,
  whose one finding is held for `pga_visualiser`. By hand on 2026-11-27, the suite caught 131 of 132
  faults planted by the curator and six reviews, and the one missed changes no verdict. With npm
  10.9.9, the subcommand exits 0 over the tree, and `list-projects --all --node` names the three. It
  exits 1 on a copy whose lock holds `lodash` 4.17.15. It exits 2 with the registry at a dead
  address, and on a named project with no lock. The issue step held in ten cases under a stub `gh`,
  bash 5.2.21.

## Driven checks

**The runner drives what the suites cannot reach, through the subcommand of that project.**
`koch drive` restores the checkouts and node tools of a project, then runs `tools/build.nim drive`.
The subcommand builds the page and drives it through held keys, wheels, right-button pans,
two-finger pinches and long presses. Testament tests rules, such as what a slide does to the pivot,
and nothing in it presses a key. So a rule wired to the wrong event is a defect that no suite here
can see. A driven check that the runner never runs is evidence only that its writer ran it (Article
IX.6).

**Enrolment is the subcommand, read from the build script of the project itself.**
`directoriesSubcommand` reads the dispatch of `tools/build.nim` and selects the projects that name
`drive`, the derivation that `directoriesNode` uses one step earlier. `subcommandsDispatch` reads
the dispatch of koch and of a project build script alike, with the opening line as an argument. Koch
cases over parsed options, and a build script over its first argument. Cost: a project that spells
the subcommand otherwise is passed by in silence. So CONTRIBUTOR.md names `drive`, `head` and
`system` outright, and `GUIDE.md` names `system-windows`.

**It is a matrix, each project on its own pin, where `check-types` is one plain job.** `drive` calls
`web`, which runs `nim js` over `bridge.nim`, and that compiles project code and everything it
imports. So a project whose code only its own pin can compile fails on the compiler of koch.

The type check rests on a subcommand that compiles no project code, and `drive` breaks that
condition. So `koch drive` is planned like `test`, and `list-projects --drive` filters what
`list-projects` already selected. It inherits the scoping, `--all` and `--recent` from there.

- Rejected: one plain job on the compiler of koch, as `check-types` runs.

**The shared store is cached, and `build/fonts` is not.** `koch fetch-assets` fetches into
`~/.cache/koch/assets`, and that store is the repository's. Each project fetches its own part of it.
So the cache of `drive` keys on the project, then on the declaration,
`curator/overseer/src/assets.nim`. The `test` job of `curator/overseer` keeps an entry of its own.
On the runner the fetch was 6.6 s cold, and the copy into `build/fonts` milliseconds, recorded
2026-09-11, before the table held an archive.

- Rejected: one entry for every project. `actions/cache` saves a key once, so the first job to
  finish would fix which files the entry holds. Each other project would fetch the rest on each run.
  It would also restore files that it never asks for, as the 145 MB of the model of `tsicrepu` and
  its library.
- Cost: one entry for each driven project, so a file that two of them ask for stands in both. The
  shell of 119.8 MB stands in three, for `rictadni`, `ricyso'o` and `teacher`. The entries of seven
  projects add up to about 0.5 GB of the 10 GB that GitHub gives a repository (estimated,
  2026-12-25). A branch that misses saves entries of its own.
- Cost: an entry keeps each file that an older one held, since a run restores it, adds to it and
  saves the whole. So a project that opens another model carries both until a run restores nothing.
- Cost: the key names no list of files. A project that asks for one more declared file under an
  unchanged `assets.nim` hits its old entry, and fetches that file on each run. The three files of
  the model took 4.4 s in a cloud container.
- Verified on the runner, 2026-11-16: the `drive` job of ricyso'o restored the entry of its key
  whole, 122,461,885 B, in about 2.6 s.
- Rejected: a cache of `build/fonts` keyed on the build script of a project, which keeps the cheap
  half and misses the expensive one.
- A looser `restore-keys` entry is safe here by construction rather than by check. The store
  names entries by digest, so an entry that no row declares is unreachable rather than wrong.
  `koch fetch-assets` fetches whatever an older restore lacks.
- Verified on the runner, 2026-09-12: with no cache of `build/fonts`, the second `assets` pass of a
  job copies nothing. The first pass puts every font face in place, so that cache saves nothing.

**The browser that a declaration names is the browser that runs, and the snap serves.**
`apt-get install chromium` on `ubuntu-24.04` gives `/snap/bin/chromium`, a wrapper rather than
a plain binary, and Playwright launches it. Where a package does not serve the runner, the
declaration of the project changes. A name is never substituted here in silence.

Verified on the runner, 2026-09-07, the only place where the claim means anything. Each driven check
passed with 0 findings, in a real Chromium over real gestures, with the gate reading its verdict.
Verified by a break on purpose: on the compiler of koch the same command fails in `pga`.

## Head checks

**A check against an outside reference that moves runs daily, and never where a merge waits.**
Such a reference is the head of a library repository, which changes with no commit here. A
check that reads it gives two verdicts on one commit. CONTRIBUTOR.md, Tests are paramount,
forbids that for a check of the code. So the project carries that read as its own subcommand,
`head`, and `test` and `drive` hold the pin alone. `koch head` restores the project and runs
`tools/build.nim head` on its own pin, as `koch drive` does, and `check` never calls it.

**Enrolment is the subcommand, as for `drive`.** `carryingOnly` keeps the projects that
`list-projects` selected and whose build script dispatches the subcommand, and `drivenOnly` is that
filter for `drive`. `head.yml` asks `list-projects --all --head`, because a reference moves whether
or not code changed.

**One issue stands for each project while its subcommand fails.** `head.yml` edits the open issue
that carries the marker of the project to the latest run. It comments only where the finding
changed, so a subscriber hears of a new head once. A run where the subcommand passes closes the
issue, and the next failure opens a new one. The finding is the output from the line `== <project>`,
which koch prints before the subcommand, so restore output never reads as a change.

- A failing subcommand is a finding for the issue, and the job stays green. The job goes red only
  where it cannot set up or post, and `watch.yml` reads that.
- Rejected: a lane on each push that may fail without blocking. It repeats one finding on each
  push, and a mark that never blocks is read by nobody.
- Rejected: a read of head inside `drive`. One commit then passes and later fails, and each merge
  of that project waits on a bump.
- Cost: the reference is read daily, so a pin may lag its head up to a day before the issue says so.
- Cost: the compiler arms, packages and Atlas cache of `head.yml` copy those of `drive` in
  `check.yml`. A workflow shares steps only through an action of its own.
- Verified by `suites/test_plan.nim` and `suites/test_projects.nim`: the filter, and a real
  build script whose `head` exits 1.
- Verified by hand against a stub `gh`, GNU bash 5.2, 2026-10-02. A failing subcommand with no issue
  opens one. The same finding the next day edits it and adds no comment. A new finding edits it and
  adds one comment. A passing subcommand closes an open issue, and posts nothing where none is open.

## Names

**The names check is knoller's, and the acronym check is the overseer's, because it reads the
glossaries.** The rules of names read one file alone, so knoller holds them, and its record gives
their design under Names. A glossary belongs to this repository, and knoller runs on any, so the
acronym rule of V.9 stays here (`checkAcronyms`, D2 of #572). An acronym is a run of two or more
capitals inside a camel or Pascal name. It passes only where the root or the project glossary
lists it, as a symbol under `## Standards` or as a term.

**Through knoller, the static pass holds the words of every name declared in Nim, and the rules
of Article V that one file shows.** It reports a word from the table of coined abbreviations,
each with its one full word, and a run of capitals that no glossary lists. It passes what the
glossaries list under `## Standards`, their terms, and the jargon of V.6. It holds the first word
of a routine (V.3), and the form of a lookup table (V.5). It holds the last word `Of` of a
routine (V.3) and of a type (V.13). It holds a global that shares its word with a type (V.10),
and a collection type named for its member and its form (V.6).

- A binding of the name of a library is skipped, because the name is not ours. GUIDE.md, Names,
  gives the working subset of Article V, and the rest of the article holds by reading.
- `exemptions` reads those two glossaries for each path. The static pass gives their words to
  the acronym check, and to the check of abbreviations of knoller (V.6). The jargon list of V.6
  passes too.
- A SCREAMING name is all capitals, so its acronyms cannot be told from words and hold by reading.
- The binding of an entry block is the rule of the entry block (V.10), which knoller checks
  beside its fixer. So the names check reports no second finding there, and the static pass runs
  both checks on each kind of Nim.
- The prefix call of a `define…` or `emit…` routine (STYLE.md §5) is a rule of knoller with a
  fixer, as the entry block is. The static pass runs its check beside the names check, because
  the Architect ruled it with the verbs of generation (V.3).
- The rename fixers of V.6, V.1 and V.11 stay in overseer, because they plan through the semantic
  pass (`## Semantic pass`). They read the spellings that knoller gives, `respelled` and `cased`.
  Issue #558 holds their move to knoller.
- Verified by `suites/test_names.nim`. Each rule of names prints its article where its sentence
  ends, as koch prints it. A word that a glossary lists passes.
- Verified by `suites/test_overseer.nim`: the static pass reads the root and the project glossary
  for the acronyms of a module, a script and a package.

## Idioms

**The idioms of STYLE.md and Article X.5 are knoller's, and overseer keeps two of its own.**
Knoller reads each idiom that one line or one header shows (`checkIdioms` there), and its record
gives them under Idioms. The static pass runs that check on each kind of Nim, with the dialect of
its kind. A module takes every idiom, and a script or a package takes those that read any Nim code.

- A path of one machine is a finding in every kind but Markdown (CONTRIBUTOR.md, System). The
  checker names such paths as fixtures, so its own project is left out, as the font families check
  leaves it out.
- A prefix names a path only where it opens one. That is where no letter, digit, `_`, `.` or `~`
  stands before it, since a word or a path ends on each of those. A flag of one letter before it
  opens a path too, as `-I/home/me` does. So a word that holds a prefix names no path, as
  `nest/home/abode` in the word list of `rictadni` (#753).
- Rejected: a list of the characters that open a token, as a quote, a space, `=`, `(` and `:`. It
  passes a path after `[`, `,`, a backtick or the third slash of `file:///home/me`.
- Cost: a path written after a letter that opens no flag passes, as `x/home/me`, since the check
  reads it as a word.
- `tsconfig.json` sets its three flags to `true`, read as text, because TypeScript admits
  comments that `std/json` refuses.
- Rejected: the idioms on `.nim` alone, which leave `.nims` and `.nimble` unread, though
  bindings, pragmas and `return result` mean the same there.
- Verified by `suites/test_idioms.nim` and `suites/test_overseer.nim`. Each rule prints as koch
  prints it, and each kind of Nim takes the idioms of any Nim code. The case as found on #753
  passes, and a path after each kind of opener, a flag included, stays a finding.

**No idiom finds a call that Nim runs again, which `STYLE.md` §7 lists.** Such a call is wrong only
where its runs differ, and only the compiler knows which call is pure. An idiom on the text would
report each pure call too, as the `ord(arm)` of an index. So reading alone holds that rule.

- Measured on 2026-12-26 at `277f8025`, by Nim 2.4.4 with a patch that names each such place. It
  read the 37 scripts of the pages and the tests, 120 native programs and 41 builds of tests. In
  native code it named none.
- In the scripts it named five `case rand(…)` of suites and a repeated read of a property. It also
  named two loops of a page of `rictaigau`, and one of a suite of `tallier`. By reading, no value
  there is wrong. Those `case` draw other cases under JavaScript than in C, and still reach each
  branch.
- It names a call that the compiler did not prove pure. So it misses a pure call whose input the
  body of a loop changes, and a `func` that casts its effects away. It also misses a template of
  the standard library that repeats its argument, and code that no build reads.
- Rejected: that patched compiler as a check. Each new version of Nim would need the patch again.
- Cost: a new call of this kind passes until a reader or a wrong value shows it.

## Knoller

**The fixers and the checks that read the text of one file alone are a project of their own,
`curator/knoller`.** Each module of overseer that needs one imports the umbrella of knoller by a
relative path, as `koch.nim` imports overseer. A sibling imported by its path is not a package, so
it needs no lock. The record of knoller holds the design of those fixers and checks.

- The checks of form, articles, names, idioms and fixed waits read one Nim file, and their rules
  come from `CONSTITUTION.md` and `STYLE.md` alone. So knoller holds them, as D3 a of #548 rules,
  and `knoller --dry-run` reports them on any repository. Fixed waits are the one exception, since
  only a caller names drive code. The static pass calls each of them.
- Verified by `suites/test_fences_charter.nim`: each fence of the charter takes these checks too.
- Each of those checks names a rule of knoller with an id of its own, and `CITATIONS` holds its
  article. What reads this repository stays here. That is the glossaries, the paths of drive code
  and the define that its stubs pass. It is also the exemption of `LICENSE.md`, machine paths,
  `tsconfig.json` and `PROJECTS_PROSE_OWN`. Knoller takes the words of a name and the facts of
  each file from its caller (D2 a of #886).
- `toFinding` renders each report of knoller as a finding, and a rewrite as the id of its rule
  and its article, as `expression-spacing (X.9)`. Verified by `suites/test_findings.nim`.
- `kinds.nim` maps each kind of Nim onto a dialect of knoller, a module, a script or a package
  (`dialect`). `fixes.nim` and the static pass both read that map.
- Knoller also reads the pin of a nimble file and serves the compiler of each pin. Overseer imports
  both, and keeps the policy of duty 8 (`## Toolchain`).
- The static pass, each hook and `koch fix` take every rule of knoller but an experimental one
  (`RULES_LIBRARY`, ruling 7258512260 on #1130). Verified by `suites/test_findings.nim`. Each gate
  of `koch fix` reads the rules that its caller passes, and `Context` carries them past
  `initContext`. So `suites/test_fixes.nim` passes every rule but one to each gate.

**Koch gives knoller the facts of each file that its text does not hold.** They are its modes
of articles and sentences (`## Prose in its own language`), its nimble file, whether it is drive
code, and the options of its compile. Each comes from the layout or the habits of this repository,
so knoller holds none of them. The record of knoller says what it reads from each (`Layout of a
package` there).

- The nimble file is that of the project that holds the file (`nimbleProject`), and a root file
  has none. Each project keeps `<project>.nimble` at its root, so koch reads that file from the path
  alone. Knoller reads the tests, the stubs and the umbrella of the file below its folder. Verified
  by `suites/test_layout.nim`.
- Rejected: a lookup of the nearest nimble file over the tree. `fixEntries` would need the tree as
  a new input, and the lookup gives the same file in each project. Cost: a package inside a project
  reads as its project, so its tests, stubs and umbrella take no rule of their own. No project holds
  one, by `git ls-files '*.nimble'`, 2026-11-14.
- A file is drive code where it lies under `tests/` or `tools/` of its project (`isCodeDrive`), as
  the static pass reads fixed waits (`## Fixed waits`). A file under `tests/` of its project
  compiles with `-d:testing` (`## Semantic pass`).
- Each test file, stub and umbrella of a project lies below the folder of its nimble file, as the
  record of knoller verifies (`Layout of a package` there).

**The audit cites the article of each message of knoller, where its sentence ends.** A message of
a check of knoller names no article, and reads `<sentence>; got <value>.`, or `<sentence>.` where
it gives no value (D2 a of #505). `toFinding` puts the article of the rule where its sentence ends
(`sentenceEnd`), so the summary holds it, as `bracket import is alphabetised (X.5)` does.

- The articles belong to the charter of this repository, and knoller runs on any repository.
  `CITATIONS` holds the article of each rule for its rewrite, so one table serves both.
- Verified by `suites/test_findings.nim`. Each message of knoller that the static pass or
  `koch fix` prints renders through its real check to the text that koch prints, article included.
  The messages of checks that no pass of koch runs yet render through their checks too, and so
  does a message with no value.
- Cost: `CITATIONS` gives each rule one article, the one that its rewrite cites. Signature and call
  wrapping cite X.3 alone, though STYLE.md §5 states them too. Operator wrapping cites STYLE.md §5
  alone, though X.1 states it too. The static pass runs none of these three checks, so koch prints
  none of these messages.
- The case of a name cites V.1, V.11 or V.12 by the kind of the name. A bare `typedesc`
  parameter cites V.12, as a placeholder does. So the case takes three rules, `name-case`,
  `member-case` and `placeholder-letter`, and each cites one article.
- Each message of the static pass cites its article, as `Line holds tab (X.1).` does.

**The checker holds knoller, crier, bouncer and knower as it holds itself, because koch compiles
each.** It holds tallier so too, save for the rule on dead exports (Costs of probes).

- The rebuild key of `.claude/hooks.sh` holds the source and the nimble file of five projects. They
  are knoller, crier, bouncer, knower and tallier, in that order. `git rev-parse` prints the first
  path that HEAD lacks and stops. So the newest project comes last, each source before its nimble
  file, and an older branch keeps its key. Verified by `suites/test_hooks.nim`: a commit of the
  source of each alone builds the binary again. The key of the koch of the merge holds the same
  paths (Merge with base).
- A change to the source or the nimble file of each is a change of the checker. So it reaches a
  branch through the merge that `koch check` judges, and drift names it not. It selects that project
  for test, and each project that imports it, as a folder that another project imports does (Scoped
  checks). So a change to crier selects overseer and knoller too, and a change to bouncer selects
  knower, then overseer. Verified by `suites/test_plan.nim` and `suites/test_base.nim`.
- A change to a suite selects its own project, and each project that imports a file of its folder.
  The suites of overseer and knower import the fixtures of each other, so a change to a suite of
  either selects both. Verified by `suites/test_plan.nim`.
- Each pins the checker version, and `checkPinImported` reports a pin that differs, as
  `koch.imported-pin`. Verified by `suites/test_toolchain.nim`.
- The rule on dead exports reads the modules and suites of each too. Both rules read one list,
  `PROJECTS_IMPORTED`. Verified by `suites/test_checker.nim`.

## Findings

**Each check of koch names its rule by an id, and each finding prints through the renderer of
crier.** `checks.nim` names each check, and its id is `koch.` and the slug of its name, as
`koch.commit-subject-width` (D4 a of #1002). One check holds one id, whatever messages it gives.
A report of knoller keeps the id of its own rule (`toFinding`). `toNotice` reads a finding as a
notice, and `initNotice` cuts it into summary and actual (Renderer, in the record of knoller).

- A finding with no id compiles, so `suites/test_checks.nim` reads the source of each module for
  one. `warnUnsettled` alone gives none, since its fault is that of the tool, and of no rule.
- Each subcommand of koch that reports takes the terminal form at a terminal, and else the line
  form. `--form` forces either one, and `koch check` passes it on to the koch of the merge.
- Each hook prints each finding in the line form, help last (`toLine`), as ruling 7197275206 on
  #1002 asks. So a refusal, the stop reason and the start context keep its remedy.
- A finding that asks no fix prints with the mark `note` after its rule, in both forms (#1127).
- A tool prints a refused rename once, with its reason as help. It expects no name where the fix
  refuses the new name itself (`Plan.is_clash`, #1138). Verified by `suites/test_fixes.nim`.
- Verified by `suites/test_findings.nim`, `suites/test_merge.nim` and `suites/test_hooks.nim`.

**A check gives its remedy as help, and its expected value apart from its sentence.** The article
of the rule stays in the sentence (D1 a of #1002). An expected value stands apart only where it is
of the kind of the actual, as in knoller: `101` against `at most 100`. A form or a pattern stays
in its sentence, as `name-case` of knoller keeps its case. An absence gives no actual, since
Article IV.4 never takes an in-range value for it, so no `none` reads as a value.

- Rejected: an expected value for each sentence that says "must", where a pattern stands twice.
- Cost: a limit or a pin stands twice, in the sentence and in the expected value.

**Each suite compares the short text of a finding, and one test of each check holds its id.** The
short text holds no rule (D3 c of #1002), so `suites/test_checks.nim` holds each id in a suite. A
check whose tool no suite runs builds its finding where a suite reaches, as `unfetched` does.

## Fixes

**`koch fix` rewrites in place each finding that has one mechanical fix, and nothing else.** It is
built from the checks. Each fixer sits beside its check, and reads the same spans, runs,
predicates and constants. A fixer that reads the text of one file sits in knoller, and so does the
fixer of conversions. One that reads more sits in `names.nim` or `checker.nim`. So each rule is
written once (Article II.1), and a fixer cannot drift from the check that names its finding.

**`koch fix` prints as a run of knoller prints (`linesFix`, ruling D2 a of #1139).** At a terminal,
its rows of rewrites come first, then each unsettled file, a block for each other finding, then the
table and the sentence. In a pipe, each rewrite reads `path:line: <rule-id> (<article>) fixed`,
then each other line, then the sentence. A row cites its rule as `expression-spacing (X.9)`, and
the table counts the rule by its id, as knoller does. With the layout rules below, `koch fix`
replaces nimpretty. Verified by `suites/test_findings.nim` and `suites/test_fixes.nim`, in both
forms, for a fix, a dry run, each group, an unsettled file, a refusal and each exit 1.

**`nim r koch fix --dry-run` prints each change and writes no file.** Each `fixed` reads `to fix` in
a pipe, and `auto` in a row or the sentence. A run exits 1 where scope refuses or a file is
unsettled, and a dry run also where a change would apply, else 0. A finding left changes no exit
code: the exit says whether the fix could write. The Architect asked for a formatter like black.

- No suite runs a dry run of the subcommand. Verified by hand, 2026-11-30, with koch at `d17c0d8b`
  on the PGA library at `7ef9f4db`. A dry run wrote nothing, named 39 findings and exited 1. A real
  run in a copy, then a dry run, exited 0.

**A run writes its files before it prints any line, each one whole, or none.** `writeFiles` of
knoller writes them, and its record says how (Written files). So `fixed` is true of each file that a
run names. Where the system refuses a file, as on a full disk, the run prints the reason alone on
stderr, and exits 2. `koch stamp --write` does the same. Verified by `suites/test_hooks.nim`, for
both subcommands of a koch that it builds, under a limit on the size of a file.

**The lines between a line `#!fix off` and a line `#!fix on` stay as written (X.1).** Each
marker is a comment alone on its line, and a fence left open runs to the end of the file. No
fixer writes a fenced line, and no layout check reports one. While the fixers run, each fenced
line reads as one comment at its own indent. So a call, a signature or a list that holds a fence
reads as one that holds a comment, and stays as written.

- A fixer whose rewrite would move, indent, split or merge fenced lines is skipped for that file.
  Its finding stays for the hand.
- A fence that closes outside the bracket, string or comment it opens in leaves the whole file
  as written. `koch fix` prints it with its line, and `checkFormatting` reports it alone.
- `koch fix` prints a note for each fence that it reads, with the lines that the fence keeps. The
  note names each rule broken inside the fence, with its count and its first line, as knoller reads
  it (`checkFenceHeld`). So no held line goes unseen or written, and a note changes no exit code.
- Rejected: a fence that each fixer reads itself, since each fixer would carry that code.
- Cost: a skipped fixer is skipped whole for that file, and not for its one rewrite.
- Cost: a file with a line of exactly `#!fix fenced` stays as written, as it reads back fenced.
- Verified by `suites/test_fixes.nim`: fenced rows keep their spaces and their blank line, and
  the call after the fence is fixed. The note of that fence names its two breaks of spacing.
  An open fence runs to the end, and a marker inside a string fences nothing. A fence across a
  bracket leaves its file, and a fixer that would indent a fence is skipped.

**A nimble file whose copy sits in `atlas.lock` stays as written.** A rewrite would leave the
copy in the lock stale, and Atlas reads that as a change of package. `koch fix` prints each such
file with its reason, and no layout check reads it. The lock names its copy in
`nimbleFile.filename`. Verified by `suites/test_fixes.nim`.

**`koch fix` writes Nim files alone.** A fixer applies a style guide, and STYLE.md is the guide
of Nim alone. So `fixSource` runs only on a kind that carries `has_guide`: Nim, NimScript and
nimble. Every other kind passes through unwritten, Markdown, TypeScript, JSON, YAML, cfg and
shell among them. The checks still read every kind, and a finding there stays for a fix by hand.

- Verified by `suites/test_fixes.nim`: Markdown, TypeScript, JSON, YAML, cfg and shell each keep
  their trailing whitespace, which a check still reports. A Nim and a nimble source are fixed.

**The fixers run in one order, and the chain runs again until the source settles.** First come
the fixers that read more than one file: the renames and conversions of the semantic pass, then
the dead exports. They run once, on the source as given, and their edits move no line. Form runs
next, so later fixers read clean line ends and the final gap of each comment. The entry block
moves after form, because the move shifts lines and widens none.

The content fixers follow, because each changes the width of its line. The idioms run next, because
the bindings fixer indents lines, and every later width reads that indent. The blank lines, the doc
position and the literal defaults follow, because a joined doc and a dropped type change widths.
Spacing runs before wrapping, because the spaces it adds are width that wrapping measures.

Wrapping runs separators, then signatures, then calls, then continuations. A layout joins groups
with the separator it reads. No fixer adds a separator after the last item of a list, since that
separator marks the split that the hand wants (D2 of #980).

- A second round catches what a first round enabled, such as a doc that a widened gap pushed
  past `LINE_MAX`. `ROUNDS_MAX` is three, and the tree settles in two. Knoller runs the rounds
  again where a line stays wide, and holds each line that no wrap fits (`## Wraps` of its record).
- A source that the fixers do not settle keeps the edits of the semantic pass and of the dead
  exports alone. `koch fix` prints it as knoller does, `path: unsettled: <message>`, counts it in
  the sentence, and exits 1. It cites no article, because the fault is in the tool (D1 a of #572).
  `suites/test_fixes.nim` builds its fix by hand, since no source there leaves the fixers unsettled.
- Verified by `suites/test_fixes.nim`: one source that breaks each layout rule settles in one
  run. Every check then reports none of it, and a second run writes nothing.

**Each report names a line of the source as given.** A fixer that inserts or deletes lines records
the input line of each output line. `chain` traces every later report through that record.

**The layout checks are written, and the static pass does not run them yet.** Their fixers run,
because a fixer reports nothing new. So each project clears its findings with
`nim r koch fix contributor/<domain>/<project>` on its own branch, and never by hand. A check
that reddens a project lands once the rest of the tree is clean (CURATOR.md, duty 3). So the
wiring waits only until the style rules are complete, as the Architect ruled on #443.

**`checkFormatting` of knoller is the one list of checks that the next pull request wires.**
`fixes.nim` reads it by kind. That pull request adds one call to its form for the tree in
`auditTree`. The static pass reads `checkBanners`, so that pull request wires the rest of this
list. The list on every kind of Nim syntax:

- `checkComments`, the gap before a trailing comment (X.9);
- `checkBlanks`, the blank lines beside a suite, a test (X.2) and a nested helper (STYLE.md §1);
- `checkDocs`, the place of a one-line doc (STYLE.md §5);
- `checkDefaults`, a type that a literal default gives (X.12);
- `checkSpacing`, the spaces inside an expression (X.9);
- `checkSeparators`, `checkSignatures` and `checkCalls` (X.3, STYLE.md §5);
- `checkMessages`, the backticks around a value that a message echoes (IV.4);
- `checkMixtures` and `checkNegations`, the parentheses of a condition (X.4);
- `checkParentheses`, the parentheses that group what the parser groups anyway (X.4);
- `checkTargets`, the subject of a `to<Target>` call (STYLE.md §5);
- `checkCommands`, the command form of a dotted call statement (STYLE.md §5).

On `.nim` alone, as the idiom checks read it, the list adds `checkBracketsImport` (X.5),
`checkLists` (X.10) and `checkProfiler` (STYLE.md §3). The move of a late `strictFuncs` needs no
new check, because `checkIdioms` already reports it. `checkNegations` has no fixer, so a project
clears it by hand before the wiring. The check of a type conversion needs the semantic pass, so
`koch check` and `koch test` run it after the restore, outside the static pass.

**X.9 asks exactly two spaces, by the ruling of the Architect.** An aligned column breaks on a
rename. One longer name moves every comment of the block. So a change of one line rewrites the
whole column, and the history of each line moves with it. Two spaces cost one line of diff for
one line of change.

These findings have a fixer:

- trailing whitespace, and the CR of a CRLF ending with it (VIII.5);
- an ending that is not exactly one newline (VIII.5);
- a gap other than two spaces before a trailing comment (X.9);
- a bracket import out of order, sorted into the slots of its items, so the layout stays (X.5);
- adjacent import lines out of rank, put in order, and stable inside one rank (X.5);
- a run of single bindings, which becomes one keyword over bindings indented two spaces (X.5);
- a missing or late `strictFuncs`, put where X.6 puts directives: after the header docs and
  notes, and before other code (STYLE.md §2);
- `return result`, which goes or becomes `return` by its place (STYLE.md §5);
- each layout rule of the next section: separators, signatures, calls, import brackets,
  unordered lists, spaces, blank lines, doc position and literal defaults;
- each rule of `## Content fixes` and `## Semantic pass`.

**The place of `return result` decides its fix.** STYLE.md §5 allows a bare `return` only for an
early exit. So where the line ends a routine that holds `result`, at the own indent of its body,
the line goes. The blank lines that open its paragraph go with it. Inside a branch, or before more
body, the line becomes a bare `return`, which exits with the same value. The fixer reads the place
from the line that opens its block, on the code view.

- A place that reads no one fix keeps its line and its finding. That is the only statement of a
  routine, because the body would go empty. It is also a line with a comment, or a line after a
  comment, because the comment would lose its line or name nothing.
- The end of a template or a macro keeps its line, because there `return` leaves the caller.
- An opener that the scanner cannot name, such as a lambda bound to `let`, keeps its line.

**A finding with more than one reasonable fix has no fixer.** A tab outside a one-line plain
string has no fixer, because its width is a guess. A lone CR is a line break or a stray byte. A
reflow, a wrap or a rename each fixes a long line that holds no call and no operator to break
after. An empty file has no fixer either.

- An import ranked low across lines of other code has no fixer, since where it lands is a choice.
- A bracket that holds a comment has no fixer, because the comment belongs to an item or to a slot.
- A run whose last binding opens a long string has no fixer, since a new indent changes the string.
- A rule that needs a fact the text does not hold has no fixer. That covers the consumer of
  `{.used.}`, the reach of `{.push.}`, a seed and a missing stub header. It also covers debug
  output, a path of one machine and the flags of TypeScript.

**A fix that widens a line past `LINE_MAX` stays only where a wrap fits.** The record of knoller
gives the wideners, the order of the wraps, and the lines that its chain holds (`## Wraps`). Each
fixer of overseer keeps the width guard, so a rename or a conversion that would widen a line stays.

**The subcommand refuses every write outside the scope of the branch.** Each path that a fix would
write goes through `checkScope` of `scope.nim`, for the branch that `--branch`, `BRANCH` or git
names. One path outside refuses the whole run, so a run writes all that it planned or nothing. So a
curator branch never writes contributor code, because `checkPropagation` refuses it. `main` passes
scope as the merge target, so a fix there writes freely.

- A refused run prints `Nothing written` where its rows would stand, and exits 1. Its sentence
  counts each finding of scope as `manual`, so it stays the last line and counts each finding, as
  in knoller. Verified by `suites/test_fixes.nim`, and by the run by hand above with no `--branch`.

**The subcommand reads what every subcommand that takes projects reads.** It reads named files or
directories, else the projects that `--recent`, `--all` or the change selects. A name that matches
no file is a finding, so a typo never passes as a fix of nothing. A root file such as `koch.nim` is
in no project, so only a name reaches it.

- Rejected: nimpretty, which sets one space before a trailing comment, where X.9 asks two, and a
  `;` between parameters, where STYLE.md §5 asks a `,`.
- Rejected: a fork of the layouter of nimpretty, a second formatter that drifts from the checks.
- Rejected: an AST printer, which loses the place of each comment and each layout that a hand chose.
- The Architect rejected these three, because each holds a rule twice: as a check and as a layout.
- Cost: a fix reaches only what a check names, and reading holds every other rule of layout.
- Cost: an aligned column of trailing comments loses its alignment, by the ruling above.
- Cost: a sorted bracket item changes the width of its line by the difference in length.
- Verified by `suites/test_form.nim`, `suites/test_idioms.nim` and `suites/test_fixes.nim`. The
  suites of knoller hold each fixer that moved there. For each fixer, its output has no
  finding of its check, a second fix changes nothing, and nothing else changes. A clean source
  passes through unchanged. A curator branch that would write contributor code writes nothing.
- Verified by `suites/test_idioms.nim`: `return result` goes at the end of a routine, and becomes
  `return` in a branch and before more body. A wrapped signature reads as one. Each place without
  one fix keeps its line, and a report after a deleted line names the line of the source as given.

## Layout fixes

**Each layout rule is a check and a fixer of knoller, and its record is there, under Layout
fixes.** What follows is what `koch fix` showed over the tree.

**Spaces inside an expression take the count of X.9, and the record of knoller holds the rule.**
No fixer of the chain writes a range out of the form of X.9. Verified by `suites/test_fixes.nim`: a
source in that form goes through every fixer unwritten. A split call, a joined call and a wrapped
signature keep each range.

**Assumed: no layout fix or content fix changes what code means.** Two proofs over the whole tree
held it, at fixers that later commits of `curator/knoller/src` changed (`git log` since 2026-10-03).
The parser of the compiler read each fixed file to the same tree, once normalised. So the claim is
assumed until a proof runs again, and the suites of knoller hold each fixer alone.

## Content fixes

**Each content rule that has one right answer has a check and a fixer, from one reading.** The
rules are the IV.4 messages, the X.4 conditions, the profiler import and the `to<Target>` calls.
The static pass does not run their checks yet, as with the layout checks. So a project clears
their findings with `koch fix` on its own branch (CURATOR.md, duty 3).

**Every entry module, library umbrella and test stub imports the profiler on two lines (STYLE.md
§3).** The import stands on its own line under its guard, by ruling of the Architect on the report
of the PGA library. An entry module holds a `when isMainModule:` block in its code. The umbrella
is `<project>/src/<project>.nim`, and a stub is `tests/test_*.nim` of a project or a file of a
testament category that a header opens (#443). The fixer splits the form on one line. It inserts
the two lines after the last pragma that opens the module, with a blank line on each side.

- Knoller reads the umbrella and the stubs below the folder of the nimble file that koch gives
  (`## Knoller`). Verified by `suites/test_fixes.nim`: `koch fix` fixes a stub, an umbrella and a
  suite of a project, and leaves the same text at the root.
- A `when isMainModule:` inside a string is no code, so `test_checker.nim` is no entry module.
- A stub that includes a file at top level takes the import from that file, since the include
  makes one module of both. The Architect ruled so on the report of the PGA library, whose eight
  stubs include `tests/suites.nim`, and that suite carries the import. The stub of STYLE.md §6
  holds that form too.
- Cost: the check reads no included file, so whether that file carries the import is held by reading
  alone. An include inside a `when` branch serves one configuration alone, so it frees no stub.
- Rejected: the import in both the stub and its suite. The compiler accepts the duplicate, and
  `--profiler:on` still runs (verified by hand with 2.2.12, 2026-10-02). The ruling keeps the
  stub of STYLE.md §6 as it is written instead.
- Both lines of a split import trace to the line of the form on one line. So a later fixer
  reports at its line in the file as given.
- Verified by hand with 2.2.12, 2026-10-08, and with 2.4.0, 2026-10-29. `--profiler:on` builds
  and runs `curator/probe/tests/test_modulus_4.nim`, whose import stands on two lines. The run
  writes `profile_results.txt`.
- Verified by `suites/test_idioms.nim` here and in knoller.

**Four rules that the static pass already holds gain a fixer.**

- A tab inside a one-line string that is neither raw nor long becomes `\t`, which reads as the
  same byte (X.1).
- A lowercase article in a Nim comment goes, outside backticks and quotes, where the next word
  opens a noun phrase (VI.5). So `swap a and b` keeps its `a`, and a capital `A` stays a finding.
- `-r` leaves the `cmd` of a stub, and the lines of `batchable` and `joinable` go (STYLE.md §6).
- A dead export of the checker drops its `*` where its own module calls it. A routine that
  nothing calls stays, because to delete it is a choice.
- An unseeded random in a test keeps a check and no fixer, because the seed is a choice.
- Verified by `suites/test_form.nim`, `suites/test_prose.nim`, `suites/test_idioms.nim` and
  `suites/test_checker.nim`. The tree holds no finding of these four rules.

**The chain joins an interpolated string only in a project that declares no `formatValue`.**
Interpolation calls `formatValue` in place of `$`, so a join could print a value otherwise where a
project declares one (rule 21 of #443). The context of a fix reads each `.nim` file of the tree. It
names the nimble file of each project where a file declares one (`nimbleProject`).

- Verified by `suites/test_fixes.nim`: a join stays split where another file of the project
  declares `formatValue`, and joins where no file of the tree does.
- Cost: a `formatValue` that a dependency declares, outside the tree, is unread.

**The context of a fix reads three more facts of each project for a fixer of one file.** These are
the defaults of its configurations (rule 14 of #443), and the constants that each of its modules
exports (rule 12). The third is the names of its modules (rules 8, 9 and 15). The fix and the note
of each fence of each entry take those of its project. The record of `curator/knoller` gives the
reason of each (`## Configuration blocks`, `## Staging` and `## Names of a package`).

- The names come from `namesPackage` of knoller, once for each project that an entry lies in
  (`namesEntries`). The aliases of its library join them (`## Facts of the compiler`).
- The renames come from those names once, for the queries of the semantic pass and the context. A
  library adds no axis value and no word, so a cut rename asks the pass for each site, as a case
  rename does. It joins the case rename of its declaration into one rename, whose rule is that of
  the case. Verified by `suites/test_fixes.nim`, against the names of the tree and of a library.
- A cut rename keeps each word that the glossaries list, as the case rename of overseer keeps it.
  Knoller takes its jargon alone, so where a glossary lists a word, the two tools can differ.
  Verified by `suites/test_fixes.nim`, with a glossary and with none.
- Verified by `suites/test_fixes.nim`. A two-way `when` swaps, and a branch on a constant of
  another module becomes `when`. Each does so only where the tree holds the module of the constant.
- Verified by `suites/test_fixes.nim`. A landmark index takes an alias of another module of its
  project, or of its library alone, and never one of another project. A glued `anti` renames at
  each use, where another module of the project declares its word.

**An entry block that binds moves into `proc main` (V.10).** The fixer puts the body in
`proc main` above the block, and the block calls `main()`. The routine takes the doc
`TODO: Document.` (VI.1), because only a reader can say what it does. The body keeps its lines
and its indent, since a routine and a block indent a body alike. Each program of the tree of
`main` writes `proc main` at module level too, read by hand on 2026-10-04.

- The fixer reports one rewrite at each binding that the check names.
- A comment that opens its line after the body stays below the block. A comment on the guard line
  and an `else` branch stay with the block.
- A binding of the block that breaks the case of a local takes that case in the same run
  (`## Semantic pass`). Otherwise a second run would rename it.

**The move is refused where a routine would read the body otherwise.** The finding stays for the
hand, with the reason as help in the words of the report of knoller (`checkBlockEntry`, #1138).

- A guard other than `isMainModule` alone, such as `isMainModule and defined(js)`. A routine at
  module level compiles where that guard fails.
- A `{.global.}`, `{.threadvar.}` or foreign pragma in the body, which binds at module level alone.
- An `import`, `include`, `from`, `export`, `method` or `converter` at any depth of the block, or
  an export marker.
- A `quit` with a value at the block's own indent. Its code then belongs in a `main` that returns
  it, through `quit main()`, and that form is a choice.
- Two entry blocks in one module, or a module that names `main` already.
- Rejected: `proc main` inside the block, which V.10 also allows. The block then holds a routine
  and a call, where each program of the tree holds one call.
- Cost: a value that the block binds moves from static storage to the stack. A large array there
  can overflow the stack, and `nim check` never reads that. Inferred from where Nim stores a
  global and a local, and never measured.
- Verified by `suites/test_names.nim` and `suites/test_fixes.nim`. The tree proof is in
  `## Semantic pass`, beside the case rename that runs with it.

## Semantic pass

**Two rules ask what a name means, so `koch` asks the semantic pass of knoller.** The lookup
through `nimsuggest`, and the fixer of conversions, live in knoller, whose record holds them.
Overseer gives the lookup what its tree holds (`symbols.nim`). The project of each file is its
directory, whose nimble file names the pin, and a root file takes the pin of the checker. The
includer of a file is read among the Nim files of the tree.

- A file under `tests/` of a project compiles with `-d:testing`, as each stub of this repository
  passes it (STYLE.md §6). Knoller names no define of its own, so koch names it for each file
  (`defines`). Verified by `suites/test_symbols.nim`: a name that `-d:testing` alone declares
  resolves under `tests/` of a project, and stays unresolved under `src/` and `src/tests/`.
- A file whose project pins no compiler, or whose pin no compiler serves, is answered unresolved
  with its reason, and asks nothing.
- `koch fix` fixes each conversion that the pass settles, and `koch check` and `koch test` report
  each one (D1 a of #558). The two checks run the pass once the restore stands, since a file
  compiles only with the checkouts of its lock. A file the pass cannot resolve prints one note
  with its reason, and the exit code holds.
- Verified by `suites/test_symbols.nim`, against the `nimsuggest` of the running compiler. It
  holds a file of the tree, a file it includes, and a file that compiles nowhere.

**`koch fix` renames through the planner of knoller, with the scope and the words of
overseer.** `fixes.nim` reads each rename that the names check asks, with the words that the
glossaries admit (`exemptions`). It plans each one across the project of the declaring file and
the root files, which import across projects. A rename that would write a file that the run
leaves out is refused, and the finding stays for the hand.

- A rename reports the rule that knoller names, as `name case (V.1)`. One rename settles a name
  that breaks its case and coins an abbreviation, or breaks its case and its cut (V.2).
- Text refuses before the pass, as in knoller (`planText`, D1 a of #1128). `suites/test_fixes.nim`
  holds it under a served pin, on a file no backend compiles and one with a global of the new name.

**Assumed: the entry move keeps what each entry block means, as `## Layout fixes` says.** Its proof
by hand ran at a fixer that later commits changed, so the suites of knoller hold the fixer alone.

## Facts of the compiler

**`koch fix` reads the uses of private symbols, the pure routines and the library of each project
through the readers of knoller's command line.** `readFacts` calls `resolveMarkers`, `resolvePures`
and `modulesLibrary`, which knoller exports for it. So koch and the command line read each fact
alike (Article II.1). The fix subcommand of `koch.nim` passes the facts to `initContext`, as it
passes the answers of the semantic pass. The record of knoller gives each rule
(`## Sibling markers`, `## Pure routines` and `## Names of a package`).

- Each reader reads the project of a file as git lists it, with the checkouts of its lock.
- A file at the root lies in no project, so it asks for no fact. The readers of knoller read the
  whole tree as the project of such a file.
- The readers name no define, as D2 a of #886 rules for the command line. So rules 7 and 11 read a
  file under `tests/` without `-d:testing`, but the conversion pass names it (`## Semantic pass`).
- Rejected: a second reading in overseer with the defines of the stubs, since the counts of the
  two callers would drift apart.
- Cost: rules 7 and 11 read no branch that only `-d:testing` takes.
- Verified by `suites/test_fixes.nim`, through the real compiler on a fresh repository. It holds a
  marker, a `func`, and an alias of a library that only `nim.cfg` names.

**The fix writes the edits of rules 7, 9 and 11 before the chain, in the order of the command
line.** The renames come first, then the conversions, the landmark aliases, the sibling markers and
`func`. A marker that moves a trailing doc to the next line moves that line. So each later report
traces back to the line as given (`originApplied`).

- Each finding of these rules that no edit writes stays for hand, and prints as a finding left. So
  does each call of a constructor that the package calls both ways, since no fix writes a form.
- An edit of a marker or a `func` answers one finding of its rule on its line. Knoller drops each
  report on a line that holds an edit of its rule, so the two tools can differ there. Unverified,
  since no case puts two such findings on one line.
- The fix reads again each index that the alias edits leave, from the source that they wrote,
  which keeps its lines. It reads the calls of constructors on the source as given. Knoller checks
  its fixed text instead. So an index that a conversion writes bare reports in knoller alone, until
  the next run writes its alias.
- Cost: two markers or two `func` on one line match their edits by line and rule alone. So where one
  of them stays, the finding left can name the other one. How often a line holds two is unmeasured.
- A fenced landmark index or constructor call counts in the note of its fence, which reads the
  names. A fenced marker or `proc` prints as left, since the note of a fence reads no use or pure.
- A file whose uses or pures the compiler resolved none prints a note with its reason.
- Verified by `suites/test_fixes.nim`, with uses and pures written by hand, and with the names of
  a tree. It holds an index of several aliases before and after a written one, and a fenced call
  of a constructor.

**Verified by run, 2026-11-20, over the nine projects, with the checkouts of each lock and the
engine of `dance_ontology`.** `koch fix --dry-run --all --branch:main` reports each of the five
rules where `knoller --check <project>` reports it, with the same counts. Both read the files of
`e31b5d15`, with Nim 2.4.0. The dry run over the repository ran at `cbf1e68b`, so both tools ran
again on `curator/audit` and `curator/knoller`, whose files differ there. A script outside the
tree matched each report of the two outputs by rule, path and line.

- The run read the code before `4998481a`, `ea179bdf` and #1127. Each note of rule 11 is of a
  whole file that the compiler proves nothing of, and each tool prints it once.
- Cost: over the files of `curator/knoller` at `2d496af8`, `koch fix --dry-run --branch:main` takes
  65.4 s built there, and 34.9 s built at `8a7b2f61`. That build fixes each entry on the pool, and
  reads the names and the renames once (the profile on #1001). Each figure is the median of three
  alternating runs of a debug build, on 4 cores at 2.10 GHz, 2026-11-26. Both print the same text.
- Cost: with no checkout of a lock, each project prints the same text with both builds, in one run
  of each, alternating. Their times sum to 763.1 s and 475.6 s.

## Parser proof

**`koch fix` proves each group of needless parentheses with the parser of the compiler that the
project pins (X.4).** The chain of knoller asks for each source whose groups it cannot prove yet
(`Fix.asked`). `fixProven` gives every source of one pin to one run of that compiler, holds the
answers by path, and fixes again each entry that asked. The rule and its probe are in the record
of knoller, under Content fixes.

- The pin is that of the project that holds the file, and that of `curator/overseer` for a file at
  the root. `proversPin` of knoller serves it, through a `Toolchains` of its own.
  So each project reads with the grammar of its own pin. 2.2.12 lexes as names the glyph
  operators that 2.4.0 lexes as operators.
- Where no compiler serves a pin, or a project pins none, no group goes. `koch fix` then prints
  one note of rule `needless-parentheses`, and the exit code stays.
- An entry that asked nothing read only sources that hold an answer, and an answer never changes
  once held. So each round fixes again only the entries that asked, and the scope check reads all
  parts joined. The first fix and each round run on the pool of knoller, as its command line does
  (`## Command line` of knoller). The parts keep the order of the entries.
- Verified by `suites/test_fixes.nim`, with the prover of each pin stubbed. One run serves each
  pin, the group that the parser refuses stays, and a second fix writes nothing. `fixProven` gives
  what a loop that fixes every entry again in each round gives (`fixEvery`).

## Fixed waits

**A fixed wait in drive code is a finding, because it reads the real clock in every
context.** The names are `waitForTimeout` of Playwright, and `sleep` and `sleepAsync` of Nim.
The check reads `tests/` and `tools/` of every project, with no exemption, because a speed
check samples a count and never sleeps (Article IX.12). Each name carries its replacement, as
the English check does. Verified by `suites/test_waits.nim`.

**Knoller holds the names and reads Nim, and the audit decides what is drive code.** The rule
comes from the charter alone, so knoller holds its names and their replacements (`checkWaits`
there). Nim source takes that check whole. The identifiers of each line of every other kind,
less those that its comments hold, go to the same check. So each kind reports in the same words.

- `koch fix` gives the same drive code to the note of a fence of knoller (`isCodeDrive`). So the
  note counts a fixed wait where the static pass reports one.
- Verified by `suites/test_fixes.nim`: a fenced `sleep` counts under `tests/` and `tools/` of a
  project, and not under its `src/` or at the root.

**A timer is unread, because one name is both clocks.** Inside a page under the clock of Playwright,
`setTimeout` and `performance.now` are simulated reads. A check over them would report each drive
that runs `setTimeout` inside a page, as every correctness drive of `pga_visualiser` did on
2026-10-01. So the check holds the narrow half, and the rule holds the rest by reading.

- Nim names compare as the compiler compares them, so `sleep_async` is `sleepAsync`. Nim
  source is read with comments and strings blanked, so the suite of the check holds its
  fixtures as strings and reports nothing.
- `sleep` of TypeScript is a helper of a drive. It wraps `setTimeout` inside a page on the
  simulated clock, as that of `pga_visualiser` did on 2026-10-01. So it is unread.
- Verified by hand with `nim r koch check-files` on 2026-10-01: no finding in any project. A
  planted `sleep(10)` in a Nim suite and a planted `waitForTimeout(100)` in a TypeScript drive
  each read as one finding.
- Cost: a drive outside `tests/` and `tools/` is unseen. So is a window built from a page
  timer, and a fixed wait of a language other than Nim and Playwright.

## Hooks on tool calls

**Each hook of `.claude/settings.json` calls `koch hook <event>` and holds no rule of its own.**
The rule stays in overseer, once, and the hook reads the fact of its event and names the check
that holds it. The events, each one a subcommand argument:

- `path` refuses a write inside the repository but outside the scope of the branch, before the
  write. It passes the name line of a moved lock, as `check-scope` does.
- `edit` runs the static checks after a write inside the repository, and returns the findings
  of that file as context. It splits them by the branch of the checkout and the lines that the
  branch changed, as `koch check` does. So a held finding never stands under "fix before push".
- `edit` asks the static pass for that file alone (`only` of `auditTree`). A check that reads one
  file at a time then reads that file, and a check across files still reads the tree. The pass took
  2.6 to 3.3 s so for three files, and 33.5 s for the whole tree. Those are wall times of a debug
  build of Nim 2.4.4 over the tree at `8c433d3`, on the container of 2026-12-22 with 4 processors.
  `suites/test_overseer.nim` holds it to the findings of the whole pass, for each file of one tree.
  That tree breaks a rule of each check that reads other files.
- `bash` refuses a commit or a push on `main` or outside the grammar, and a rewrite of pushed
  history. It holds a post made through `gh api` as `body` holds the post of a tool.
- `bash` also refuses a download that no lock names and nobody read about first (#1525D38). It
  refuses three installers of skills by name, as `npx skills add` (row 38 of #1525). Section Outside
  code gives both, with what passes them.
- `body` refuses a post that lacks the role line, or breaks the three English counts. It also
  refuses an issue titled as a commit, as `fix(pga):` or `pga:`. It refuses one with no role label,
  or with the label `coordinator`. It refuses a pull request body out of the form of the template,
  on each create and each update (Body of a pull request). It refuses a closing keyword before an
  issue outside a line of its own. It refuses a comment that asks another role and does not name it
  in a line (section Requests between delegates).
- `stop` refuses the end of a turn that pushed or posted and closes with neither the sign-off nor
  the working line. It logs a sign-off out of shape in any turn, or one whose group holds fewer
  items than the last that passed. It logs `#N` outside a link, and an article or a duty cited with
  no description (#1300). It refuses a sign-off whose turn read no queue, or sent no picture that a
  done row names (section Sign-off). It refuses a turn of `refresh` that reads a file of the charter
  in no copy whole (section Skills). At the end of each model turn, it holds some of the steps for a
  subagent of a kind (`curator/knower/PROVENANCE.md`, Blocks of subagents).
- `bash` and `body` add one line beside a call that marks a pull request ready, which asks for the
  sign-off at once. `stop` refuses such a turn that closes with none (section Sign-off).
- `agent` refuses an `Agent` call that no block serves, before the call runs (#1501). Its rule is
  that of `stop`, so a miss that the transcript shows never runs (section Hooks on blocks).
- `send` holds the wake of each poll, and what the coordinator sends to a thread. The branch
  `coordinator` names the coordinator to each event (section Hooks of the coordinator).
- `page` refuses a call that publishes a page whose title is not its path, or that does not link
  that path (section Home pages).
- `relay` names faults of form in the cards and blocks of a transcript that the coordinator reads
  (section Hooks of the coordinator).
- `start` prints the role, the read order, each finding of drift, and each commit of a lock that
  lags `main` (section Dependencies). Then it prints the headings of the record that the branch
  works on, and the checklist. It prints at the start, at resume and after each compaction.
- `prompt` reads each message of the Architect, and names the skill of its moment (section Skills).
  With the report of a subagent, it gives what that subagent used (`noticeUsage` of knower). It
  lists to the coordinator each request that waits (section Requests between delegates).

**`start` prints the reading order from the file of the role, so the list lives once.** The section
Read first of `CURATOR.md` serves a curator branch of either form, and that of `CONTRIBUTOR.md` a
contributor branch (`pathPrompt`). A line that names the file opens the list, since its item "This
file to the end" names no file out of its document. A checkout detached at a commit of `main` reads
as the root curator, who keeps it so (#1246). Its role line sends a delegate of another role to its
opening prompt. Prompts says what holds each role file to its heading.

- Rejected: a copy of the list in the hook, which drifts from the file of the role unseen.
- `hooks.nim` reads the file of the role (`readPrompt`), since no suite runs event `start` of koch.
- Verified by `suites/test_hooks.nim`, for each arm of the grammar, a role file that lacks the
  heading, and a branch outside the grammar. It holds a checkout detached at `main`, off it, and
  with no `origin/main`. It reads the role file of a curator, a contributor and a detached checkout.

**A harness without these hooks gets the start context by a command, and reading holds the
rest.** `AGENTS.md` tells it to run `nim r koch hook start < /dev/null` at each start. That is
because `koch hook` reads standard input to its end, and `start` uses none of it. The git hooks
hold its commits and pushes, once a subcommand of koch sets the hooks path. Verified by hand on
2026-11-15, in a fresh clone at `c89a916f8`. There that command printed the start context of a
curator branch, with the reading order from `CURATOR.md`, and exited 0.

**`start` prints the headings of the record that the branch works on, each with the line where it
opens.** A contributor branch and a branch of one curator project read the record of their
project. `curator/<name>` reads the record of overseer (`pathRecord`). A delegate then
reads the sections that its work touches, and Open questions, rather than the whole record
(GUIDE.md, How to build on a project). The line lets it read one section alone. The headings
come through `sections`, so a heading that a fence quotes opens nothing.

- At `ba1986f98`, the record of pga_visualiser holds 4,923 lines (`wc -l`) in 47 sections, as
  `sections` cuts it. Assumed: a task touches two or three of those sections.
- A branch whose record does not exist yet prints no record.
- Rejected: a read in full below a size. That is one more number to keep, for little gain.
- Verified by `suites/test_hooks.nim`, for each form of branch and for a heading in a fence.

**`body` reads no footer, as the Architect ruled on #845.** No post asks for one, and no check
refuses one. The GitHub proxy appends its own footer to a post that does not link its delegate.
So the count of a pull request body leaves that footer out, by its shape (Body of a pull request).

- Verified by `suites/test_hooks.nim`, for a comment and for an issue. Each passes with each
  form of footer: none, the plain one, the one of the proxy, both, and one above the text.

**`path` passes the name line of a moved lock as `check-scope` does, as the Architect ruled on
#950.** A move of a project changes one line of its lock, the line that names its nimble copy
(section Branch scope). Where scope refuses a write of `contributor/<domain>/<project>/atlas.lock`
on a root curator branch, `checkPathEditMoved` reads git in the checkout of the write. It reads the
merge base with the base of koch, which is `BASE`, else `origin/main`. Then it reads each rename
from that merge base to the working tree, so a staged move counts as a committed one. Where a rename
names the lock as its new side, the hook passes the write only where `isLockMoved` holds.

The hook runs before the write, so `textWritten` gives the text after it, as each write tool
applies its input. Each other refusal stays as scope gives it, and so does each refusal where git
or a read fails.

- Rejected: a write of that line by the shell, which takes a ruling of the Architect at each move.
- Cost: the hook copies how each tool applies a change. The Edit tool refuses an `old_string` that
  the file lacks, and one that repeats without `replace_all`. So it replaces the first occurrence
  wherever it writes, and takes a `$` in `new_string` as written. Verified by hand in Claude Code
  2.1.326 on 2026-11-17, on a scratch file on the container of Figures. Where the harness changes
  how a tool applies a change, the hook judges other text, and `check-scope` still judges the lock.
- Cost: a move with `mv` alone leaves the new paths untracked, so git names no rename. The hook then
  refuses the line until git stages the move.
- Cost: a write of such a lock runs up to three more commands of git and one read of a file. A lock
  that no rename names takes two of them and no read. Every other write runs none of them, as
  `checkPathEditMoved` at `d1fe51d42` reads.
- Measured by hand on 2026-11-17, on the container of Figures. Each figure is the mean of 50 runs of
  the built `koch hook path`, in four rounds, at `7b26e4b0e` and then at `d1fe51d42`. In a scratch
  repository with the lock of `lojban_tagger` as found, the name line takes 11.8 to 13.8 ms, then
  18.1 to 21.0 ms. An edit of its moved nimble file takes 12.6 to 13.3 ms, then 11.5 to 14.3 ms, so
  its ranges overlap.
- Verified by `suites/test_hooks.nim`, for the move of `lojban_tagger` to `rictadni` as found, in a
  scratch repository. The name line passes from Write, Edit and MultiEdit with the move staged, and
  from Edit once committed. Another line, another name, a lock that stayed and a file other than a
  lock keep the refusal. So do a branch of another role, a base that git lacks and a directory in no
  repository. The suite also holds the text that each tool leaves, and each input that gives none.
- A suite runs event `path` of koch for a write that scope passes (Hooks of the coordinator), and
  none for a moved lock. So the call of the routine for the name line holds by hand. Verified by
  hand on 2026-11-17, by fake inputs to the built koch in the repository of the figures. At
  `7b26e4b0e` koch refuses the name line with exit 2, and at `d1fe51d42` it passes it with exit 0.
  Another line still exits 2, as does the name line after `mv` alone, until `git add`.
  `koch check-scope` then passes the committed line.
- Verified by hand on 2026-11-17: 16 of 17 faults put on purpose into `hooks.nim` fail a test of
  #950. The one that passes drops the guard on the shape of the path, which changes no verdict.

**`hooks.sh` is the one shell file Claude Code runs, and it exists because no Nim can run
before it.** It reads the pin from the nimble file of this project, so the pin is stated once.
At the start it fetches the release tarball where no `nim` is on `PATH`. It writes PATH to
`CLAUDE_ENV_FILE` where that variable exists. Every hook command runs the koch that it built
into `binaries/`, and falls back to `nim r`.

The tarball unpacks beside the folder of the pin, and moves in once `tar` read it whole (#1668). A
download that stops early can hold the compiler and lack its library. Such a compiler answers its
version, so each later start would pass it. Of two starts at once, the first one moves its tree in,
and the second one drops its own. A start that is killed leaves its tree beside the folder, and a
start more than one hour later removes it.

- The start alone refuses a pin that reads as nothing. Another hook would refuse the edit that
  repairs the pin.
- Cost: a folder of the pin with no compiler is replaced, with each file or link in it.
- Cost: the hook reads no digest, where knoller checks the one that nim-lang.org publishes. The
  digest stands on the host of the tarball, so it would catch a swapped file on the way alone.
- Cost: a cache that an earlier hook left broken stays so, until a person removes its folder.
- Verified by `suites/test_hooks.nim` with real `sh` and `tar`: four cuts, and two starts at once.

The tarball is linux_x64, which is what the cloud runner of Claude Code uses. Verified by hand
on 2026-10-01, by a fake input to each event, before any delegate ran under the settings file.

**The built koch is keyed on its source at HEAD, so no hook runs a checker older than the
checkout.** The key is the object ids of `koch.nim`, its two configs, and the source and nimble file
of each project that koch compiles, at HEAD. `binaries/koch.key` keeps it. A hook whose key differs
builds again first, so a commit, a merge or a switch of branch reaches the next hook. The key reads
HEAD and never the working tree, so an edit in progress builds nothing.

The build writes beside the binary and then renames it. A directory lock lets one build run, while a
concurrent hook runs the binary that it finds.

- Rejected: a key of file times, which builds again after each edit of the checker in the main
  checkout. Half-made code then fails that build on every hook.
- Cost: 7 to 12 s of build where the key moved, and one `git rev-parse` on each hook. A lock older
  than ten minutes is one that a killed build left, and the next hook removes it.
- A build with no cache takes 26 s, and longer beside other work. Claude Code stops a hook of
  `UserPromptSubmit` after 30 s by default (code.claude.com/docs/en/hooks, 2026-12-27). So
  `.claude/settings.json` gives it 600 s, which each other hook has.
- Cost: a binary built from a tree with uncommitted edits keeps them under the key of HEAD. A
  checker bug that this checkout commits reaches the next hook. Checker work in a worktree
  leaves the hooks of the main checkout as they were.
- Verified by `suites/test_hooks.nim`: the real file runs through real git and `sh`, with a stub
  compiler that names the source it read. By hand on 2026-10-03, a first hook built in 2.3 s,
  and a second ran in 0.016 s.

**A hook reaches only Claude Code, and only where it holds this repository alone.** A checkout
of several repositories reads no project settings.

- Rejected: a hook per rule, which puts the rule in two places. Rejected: `nim r` on every
  hook, which recompiles on each source change and costs seconds; the built binary costs
  milliseconds, and `nim r` stays as the fallback.
- Each hook command names the script through `CLAUDE_PROJECT_DIR`, never by a relative path.
  A hook runs in the working directory of the Bash tool, which moves with each `cd`. A
  relative path then fails to open, and every hooked tool is refused.
- The shape rules of the sign-off, the body and the bash refusals are pure functions.
  Verified by `suites/test_hooks.nim`.

## Closing keywords

**A closing keyword stands before an issue only on a line of its own.** GitHub reads `close`,
`fix` and `resolve`, in each of their forms, before an issue reference in any sentence. It reads
no negation, so the sentence `does not close #859` in the body of #860 closed #859 on the merge.
`body` refuses such a keyword in a pull request body or an issue body. It passes one only on a
line whose whole text is the keyword and one reference, as `Closes #859`.

The finding names the phrase and says how to put it right: drop the keyword, or put the issue first,
as `#859 stays open`.

- The reference is `#N`, `<owner>/<repo>#N`, or a URL of an issue on `github.com`. The keyword is
  a whole word in any case, with an optional colon. The whitespace after it may cross a line
  break, because a body wraps its lines and GitHub reads across the break.
- Code spans and fenced code are exempt, because GitHub links no reference there.
- A comment and a review close nothing, so `body` reads their keywords as text.
- Rejected: the same rule in `check-role`, which reads the body of each open pull request. It could
  redden each pull request that is open now, and the hook already reads each body before it lands.
- Verified by `suites/test_hooks.nim`, for the body of #860 as found. The suite also holds its
  domain. That is each kind of reference, a colon, a line break, two references on a line, a
  keyword inside a word, and code. It holds the line of its own that passes too.
- Cost: a list item `- Closes #859` is refused, since its text is more than the keyword and the
  reference.

**A message of a commit takes the rule too, in the hook of commits and in `check-commits`** (#1740).
The subject of `8d0252dd` said that a project `fixes #1635`, and closed that fault on `main`. A
commit closes an issue in a trailer alone, as `Closes: #859`, since each other line of a body is a
sentence (XI.4). The title of a pull request holds no closing keyword at all (`checkTitle`), since
the merge commit takes it as its subject.

- Assumed: GitHub closes an issue from code in a commit message, which its pages leave open. So a
  code span and a fence report there, at the cost of a finding on a phrase that is only quoted.
- Cost: `closes GH-12`, `fixes [#12](…)` and the URL of a pull request pass, since the page of
  GitHub does not say what they do. `check-commits` reads no merge commit, so the hook alone reads
  its message.
- Measured on 2026-12-25: `8d0252dd` alone breaks the rule among 2,527 commits of `main` in this
  clone, and none among 232 commits of the open branches.
- Verified by `suites/test_closing.nim`, for that subject as found. It holds the nine keywords, each
  with the three kinds of reference, and each place of a line. The suites of hooks and of the role
  drive the hook and the title.

## Git hooks

**The git hooks hold the push and the commit from any tool in the checkout.** `koch check`
writes the hash of the content that it passed into `koch-check` in the git directory. `pre-push`
refuses a push whose tree differs. The git directory is the one that `git rev-parse --git-dir`
names, so a worktree, whose `.git` is a file, keeps its own mark.

**The mark names content, and not a commit, so one pass serves each commit of that content.** The
run reads the tree of the working files as it begins, each edit not committed among them
(`treeWorking`). A delegate can then check first and commit after, in as many commits as the change
needs, with no second run.

- Git stages the files into a copy of the index, so what the delegate staged stays. The copy keeps
  the time of the index, since git reads a file again only where the index is no newer. Cost: git
  keeps an object of each file that moved, until it collects garbage.
- The run plans its suites, its scope and its schemas from the same content, through a commit that
  no branch names (`commitWorking`). Without that, a run on edits that are not committed plans no
  suite for them, and still marks them.
- The run records nothing where the files moved while it went on, because a suite reads them late.
  Nor does it where HEAD lacks the base, because nothing judged their merge. Nor where git cannot
  stage a file, as a folder that holds a repository with no commit.
- A log of claims that moved after the check needs no second run (`isChecked`), because `stop`
  commits it on its own. `pre-push` holds its form, its cap and its reader instead (`findingsPush`).
  The Architect approved this on 2026-12-21, and it replaces the part of D1 a of #1059 that kept the
  tree hash as it was.
- A commit made after the check carries a message and paths that the check never read. So `pre-push`
  reads the scope and the commits of each commit that the push sends, for the branch that it lands
  on. The removal of a branch sends none, so it passes. The merge check of `check-commits` stays
  with the runner.
- Rejected: a mark of the clean tree of HEAD alone. A later commit voids such a mark. By a count of
  one transcript on 2026-12-21, about 35 of 79 passes went so, 8 of them by a log of claims.
- Verified by `suites/test_merge.nim`: a clean checkout, a file that git does not track, and an edit
  staged and not staged. It holds the base and its lack, content that moves, and a detached HEAD.
- Verified by `suites/test_tree.nim`: the plan of an edit not committed, an edit in the second of
  the index, and a failure of git. `suites/test_schemas.nim` holds a schema that is not committed.
- Verified by `suites/test_hooks.nim`: a log alone, a log of a wrong form, a log beside another
  file, and no mark. The dispatch test drives `push` with a wrong and a right subject, from another
  branch too, and with the removal of a branch.

A merge with the base can pass in the second tree (Merge with base). Then the checkout records
the tree of the branch, and never the tree of the merge. A push sends the commits of the
branch, so only that tree matches. A detached HEAD records no mark on either path, since no
branch holds its tree, and the second tree is detached. `suites/test_merge.nim` holds the mark
of the merge path, which `judgeMerged` writes.

`commit-msg` refuses a commit where `bash` does, a merge among them (#1248). Then it runs the commit
check over the new subject and the ladder. A merge passes that check, because git writes its subject
and the check excludes merges. Both hooks are two-line shell wrappers that call `hooks.sh`, because
git runs a hook as an executable and a binary is never committed. A clone reads them once a
subcommand of koch sets `core.hooksPath`. A tool that never runs koch reaches CI unchecked, so CI
stays the gate.

Both hooks refuse each commit and each push on the branch `coordinator`, and name `/refresh` (Hooks
of the coordinator).

The subject that `commit-msg` reads is the first paragraph, its lines joined, because git reads
it so. A finding on an earlier subject stays with `check-commits`, because `--amend` keeps the
old head among the earlier subjects. One earlier finding cancels one same finding, so a bad
subject written again still reports. Under `--amend`, the ladder reads the old head as the
commit before the new one, and `check-commits` reads the true order in CI.

- Both git hooks run `.claude/hooks.sh`, a file in the folder of Claude Code, under each
  harness. That works, because the steps for a push and a commit read no variable of Claude
  Code. Rejected: a move of the file, which touches each command of `.claude/settings.json`, the
  suite that reads the file, and the lists of the layout.
- Verified by hand on 2026-11-15, in a fresh clone at `c89a916f8`, under `env -i` with `HOME`,
  `PATH`, `XDG_CACHE_HOME` and `BASE` alone. `BASE` named the base, since the clone held no
  `origin/main`. `commit-msg` refused a subject out of form, and passed one in form. `pre-push` took
  one ref on standard input, as git gives it, and refused a tree that `koch check` did not pass.

**Each subcommand of koch points git at `.githooks`, so each harness that runs koch gets the git
hooks.** `main` calls `setPathHooks` before it dispatches, whatever the subcommand, as the Architect
ruled on #891. The setter reads `core.hooksPath` first, and writes it only where it differs.
So hooks that run at the same time take no lock once it is set. It prints nothing, because CI
reads the output of `list-projects`, and a hook answers on standard output. A failure of git
fails no subcommand, and that covers a lock that another run holds.

- The path is relative, so git finds `.githooks` at the top of each worktree, and one write
  serves each one. A write of the config leaves the tree clean, so the mark of `koch check`
  stays safe. No workflow commits or pushes, so CI runs no git hook.
- Rejected: a subcommand of its own, which reaches only a harness that follows an instruction.
- Cost: one read of git on each run of koch. A person who removes the value gets it back at the
  next subcommand. A harness that sets a global hooks path of its own loses it in this checkout.
- Verified by `suites/test_tree.nim`, over real git in scratch repositories. It covers a path
  unset, another path, the same path, and a lock that another run holds. It also covers a
  directory in no repository, no git on `PATH`, and a worktree. Under that lock, in that
  directory and with no git, the setter raises nothing and writes nothing to descriptor 1 or 2.
- No suite reads what `main` of koch sets, so a check by hand holds its call of the setter. Verified
  by hand on 2026-11-15, in a fresh clone at `c89a916f8`: `koch list-projects --all`, with koch
  built from that clone, set the value. It printed its JSON alone, wrote nothing to standard error,
  and left the tree clean.

## Paths of write hooks

**`path`, `edit` and `bash` read the checkout that the call acts in, and never the primary checkout
alone.** A subagent works in a worktree of its own, on a branch of its own (`GUIDE.md`, Work for
subagents). The checkout of a write is the one that holds the file. The checkout of a git command is
the one that its `-C` or a `cd` before it names, else the working directory of the call.

- A detached head in the primary checkout never decides the branch of a worktree, so it never
  refuses a subagent. Verified by hand on 2026-10-02, by fake inputs to the built koch with the
  primary detached, before and after. A worktree's branch still refuses a write outside its scope.
- A path is read from the top of its checkout, and never from the working directory of the
  call, which may be a subdirectory.
- A call in another repository has no checkout here, so the three hooks pass it unread. That
  repository keeps its own branch, and a hook holds this repository alone. A directory in no
  repository, or a failure of git, reads as the primary checkout, so a failure still holds the
  rule inside it.
- The words of a command split as the shell splits them (`wordsShell`), so quoted text runs no
  git. Git runs by name or by path, as `/usr/bin/git`. The script of `sh -c`, or of another shell
  of `SHELLS`, reads as shell text of its own. `commandsGit` and `commandsJudged` read so for
  each role, since one reader serves each hook that reads git.
- A shell also runs text that it reads from its input or from other words. So the body of a
  heredoc reads as a script where a shell stands on the line that opens it, as `cat <<EOF | sh`.
  The words of `eval` and `watch` read as a script, and so does the word after `-c` of `su`.
  The text of a heredoc that no shell reads reads as no git. A here-string reads as a heredoc does.
- A backtick span, and a `$(` span inside double quotes, run whatever runs them, so each reads as
  a script. A `$(` span closes at its own `)`, past the quotes, comments and heredocs inside it. A
  `$'` quote takes backslash escapes, so `$'it\'s'` closes where the shell closes it.
- Cost: text piped into a shell, as `echo 'git push' | sh`, runs unread, and so does git that a
  variable names, as `$G push`. The shell expands a `$(` span in a heredoc with a bare delimiter,
  and git there runs unread too. So does git after the pattern of a `case` in a quoted `$(` span.
- Cost: a word `git` after a command that runs nothing, as in `echo git push`, reads as git, so a
  refusal errs on the safe side. So does a heredoc that a script reads, as in `bash x.sh <<EOF`.
  A long flag of a shell, as `--rcfile`, ends the read of its flags, so a script after it is
  unread.
- Verified by `suites/test_hooks.nim`: git by name and by path, and the script of each shell and
  flag. It holds a nested script, and quoted text and a heredoc that name git. It holds `-C` and
  `cd` in a script, and a commit message that names `git push --force`, which reads as no push.
  It holds a forced push in a heredoc that a shell reads, under `eval`, `su` and `watch`, and
  after `bash -o pipefail`. It holds a push after a `$'` quote, and after a quoted `$(` whose
  heredoc or comment holds a quote. It holds a push in a here-string, a backtick span and a quoted
  `$(`.
- Verified by `suites/test_tree.nim`, for the commit in a scratch repository of #380 as found.
  The suite also holds the root, a subdirectory, a path not yet written, a worktree and a
  directory in no repository. Fake inputs to the built koch use a detached checkout as the
  primary. They refuse a commit and a write there, and pass both in a scratch repository.
- **Each commit, push and rebase of a line is judged by the branch of its own checkout**
  (`commandsJudged`). A read of another checkout, as `"$(git -C <other> log)"`, judges nothing.
  Verified by `suites/test_hooks.nim`, over two checkouts in both orders.
- Rejected: the branch of the first commit for the whole line. A second commit, on `main`, then
  passed. Verified by a line with two checkouts, given to the built koch by hand on 2026-12-27.
- Cost: a line that commits asks git for two facts of each command that it judges.
- Each refusal names the checkout that it judged, since a line can hold several.
- Cost: some ways to name a folder go unread, and the hook then judges the folder that it read
  last. They are `--git-dir`, `--work-tree`, `GIT_DIR`, `env -C`, `pushd` and `cd -`. So are a `cd`
  with a flag, a `cd` after `{` or `then`, and a path that opens with `~` or holds a variable.

**`path` and `edit` judge only a file inside the repository.** A directory in no repository reads as
the primary checkout, so a write there reaches both hooks. `insideRoot` then hands the file on
whole, and `fileWritten` gives none for it. So `path` passes it, and `edit` returns before it reads
the tree. A file outside the repository cannot reach a commit. `koch check` holds each path that the
branch changed before the push, and `check-scope` holds them on the pull request.

So a scratch file takes the write tools, which these hooks read, and needs no shell. `bash`
reads each command, but it judges no path that the command writes.

- A branch outside the grammar refuses each write inside the repository, and a scoped branch
  refuses each write outside its folder.
- Rejected: a `checkoutAt` that reads a directory in no repository as no checkout. Git fails
  there as it fails for any other reason, so a failure of git would pass a commit on `main`.
- Verified by `suites/test_hooks.nim`, for the scratch file of #847 as found. The suite also holds
  its domain: each form of branch passes the file, and judges a file inside the repository.
- Verified by hand on 2026-11-12, by fake inputs to the built koch on a contributor branch and
  on a detached head. Each branch passes a scratch file, which `ba1986f98` refused.
- Measured by hand on 2026-11-12, in a delegate container, with fake inputs to the built koch
  over this repository. `edit` takes 0.01 s for a scratch file, in each of three runs. The audit
  that it skips there takes from 12.5 s to 14.2 s, in three runs.

**`path` and `edit` read the path that a write names in normal form, through its links.** Both
take these steps through `fileWritten`, which the suite calls too. `pathWritten` reads
`file_path`, else the `notebook_path` that NotebookEdit sends. It drops `.`, `..` and a doubled
slash, and resolves a relative path against the directory of the call. `pathReal` then resolves
each symbolic link through the nearest part of the path that exists.

- `checkoutAt` gives the real path of the checkout that holds the file, as git does, or of the
  root where git fails. So `insideRoot` compares like with like.

- Assumed: each tool of `TOOLS_EDIT` drops `..` as text before it writes, as `pathWritten` does.
  So `<root>/./x`, `<root>//x`, `..` from any folder and a link to the root each read as the
  file that the tool writes. Verified by hand in Claude Code 2.1.322 on 2026-11-12, for Write
  and Edit. With a link `l` to `a/b`, the Write tool put `l/../t.txt` beside `l`, and not in `a`.
  The Edit tool changed that same file, and the suite pins the reading.
- Rejected: `..` read through the link before it, as the kernel reads it. The hook would then
  judge a file that the Write tool never writes.
- Rejected: a path compared as written. Then `<root>//x` reads as `/x`, outside the repository,
  and `..` from a folder of the branch reaches each file of the repository.
- Two forms read as outside: a symbolic link to a file not yet written, and a hard link.
  `koch check` refuses such a file before the push, and `check-scope` on the pull request.
- Cost: on each write, up to two `stat` calls for each part that `pathReal` tries, then one
  `realpath`. A file in no repository takes a second `realpath`, in the fallback of `checkoutAt`.
- Measured by hand on 2026-11-12, on a delegate container with 4 processors, an Intel Xeon
  Processor at 2.10GHz. Each figure is the mean of 50 runs of the built
  `koch hook path`, in two rounds. A scratch file outside the repository takes 9.0 ms and
  9.9 ms at `3eee587bb`, and 7.4 ms and 7.9 ms at `18eafee60`. There `path` makes two git calls
  rather than three, since it reads no branch of the checkout. A new file inside takes 14.3 ms
  and 13.7 ms, then 13.5 ms and 13.6 ms, so the reads cost less than the spread.
- Verified by `suites/test_hooks.nim` and `suites/test_tree.nim`, for the paths, the notebook and
  the root behind a link of #883 as found. They also hold a relative path, a link to a file, and
  paths that a branch may and may not change.
- Verified by hand on 2026-11-12, by fake inputs to the built koch on a contributor branch. It
  refuses `<root>/./x`, `<root>//x`, `..` from a folder inside or outside, a link to the root,
  and a notebook at the top. It passes a notebook in the folder of the branch.
- Verified by hand on 2026-11-12, by eight faults put on purpose into `pathWritten`, `pathReal`,
  `fileWritten` and `checkoutAt` in a scratch worktree of `18eafee60`. Seven fail a suite by an
  assertion. The eighth drops the guard of `fileWritten` for another repository, and only
  `UnpackDefect` fails the suite there, since no assertion holds that guard.

## Hooks on messages

**`body` and `stop` hold what a delegate writes for a person: each post, and the message that ends a
turn.** Section Hooks on tool calls gives the mechanism that both share, and section Sign-off gives
the block that closes a turn. The `stop` hook passes once `stop_hook_active` is set, so a blocked
turn cannot loop. It counts a GitHub write as a post only where the call carried a body, as the
`body` hook does. So a label or a draft update ends no turn with a sign-off.

- **A finding in the text of a message blocks nothing, as the Architect ruled on #1300.** The
  message stands on screen, so `stop` logs the finding, the reply to a refusal too. The next turn
  reads it through `prompt`, or `start` after a compaction, with each kind of the last 10 messages.
  `stop` refuses only for an act that the turn lacks: its closing block or line, a read, a picture
  or a block. A check of the work that it leaves is such an act too, and so is a run over the
  merges that it gives. Rejected: a diff of each error, which showed the Architect each error twice.
- **`stop` refuses a turn that leaves a checkout it wrote with work that `koch check` did not
  pass, as the Architect ruled on #1540.** A turn writes a checkout through a write tool, or
  through a git command that makes a commit, as `commit`, `merge` or `pull`. Such a command counts
  where its call failed, since `commit && check` fails where the check fails. An edit not committed
  is such work, checked or not, since a container that ends takes it. A commit is such work where
  its content differs from the mark, and `main` holds no HEAD of it.
- `koch check` marks no detached HEAD, so the root curator passes at any commit of `main`. The hook
  reads each commit of a call in the checkout that it acts in. The coordinator makes no commit and
  runs no check, so its turn is asked for none.
- The mark is the one that `pre-push` reads (section Git hooks), so the hook runs no suite.
- A check that the turn started in the background after its last write passes too while it runs,
  since its end wakes the delegate. The transcript holds that call (`directoriesChecked`), and the
  notice of its end (`idEnded`). A check that ended inside the turn wakes nobody, so there the mark
  decides, as for any other check.
- That rule came from 17 refusals of the root curator on 2026-12-25, whose check ran or waited in
  the background. Each one cost one more turn, whose reply said that the check runs. All 17 ran from
  a script file, which the hook does not read. So `GUIDE.md` asks for `koch check` in the command.
- Rejected: a file in the git dir that `koch check` holds while it runs. `nim r koch check` compiles
  before it can write one, and a turn can end in that time.
- Cost: these pass although no result comes. The turn stopped the check again, or its command runs
  `nohup … &` and ends at once. Or the words run nothing, as in `echo koch check` and
  `false && nim r koch check`. A call that checks and then commits passes too, and so does a
  `git reset` after the check.
- Cost: a check goes unread in a script file, after `env -C`, or with `--root`. So does one in a
  directory that the shell alone knows, as after `cd $W`. Each such turn is refused as before.
- Cost: where that check fails, the `stop` hook asks for no repair, unless the next turn writes
  there. `pre-push` still refuses the push.
- Cost: a turn that edits code starts `koch check` before it stops, 5 to 10 min (expected, from
  untimed runs in a cloud container). A turn that writes nothing runs no git there. Each write
  runs up to 3 commands of git, each check in the background after one runs 3, and each checkout
  read runs 4. Each command takes about 2 ms (measured on 2026-12-20 in a cloud container, 150
  runs).
- Cost: a turn can stop in the middle of work, as for a subagent or a question. It is refused
  where it leaves an edit not committed. It commits and checks, or replies without the act.
- Cost: a write through the shell, as `>` or `sed -i`, goes unread, unless the turn commits there.
  Git with no `-C` or `cd`, or in a subshell, reads as git in the root, since a call keeps no
  directory. An untracked file that the turn did not write counts as its edit, as the mark
  refuses it too.
- Rejected: `nim r koch check` at each stop, which costs 5 to 10 min on each turn, though most
  turns change no code. Rejected: each worktree of the clone, which refuses a turn while a
  subagent of its delegate edits there.
- Verified by `suites/test_hooks.nim`: an edit not committed, a commit not marked, a commit whose
  check runs, a commit marked and the tree of `main`. It also holds a failed call, a write outside
  each checkout, and a commit through `git -C`, after git in another checkout too. The dispatch test
  drives `stop` for the coordinator and for another role. A reply passes, so a refused turn cannot
  loop.
- `stop` refuses a message whose merges no run tested (Merges in order).
- `findings_log.nim` gives the form of the log and its costs, and `verdictStop` the split. Verified
  by their suites, and by hand through the built hook, 2026-12-11. A bare number passed, a reply to
  a refusal was logged, and `prompt` named the reply as the last message.
- **A message gives each long form once.** Its first mention of an issue or a pull request is
  a link with a short description. After it, the number alone names the same item, as Claude
  Code links it. A row of the sign-off names its item in its own cells. An article or a duty is
  described at its first citation, and cited bare after it. Rejected: the long form at each
  mention, which repeats what the reader read a line before.
- **A message writes each link inline.** Claude Code shows a reference link as raw text where
  its definition stands below it, so `stop` reports each message that defines one. Rejected:
  definitions above their first use, which render, but which a delegate must order by hand.
- Cost: in a project thread, the Architect reads a reply, which is a tool call. `stop` reads the
  text of the turn alone, so reading holds the shape of the reply, as outside Claude Code.
  Verified by hand through the built hook, 2026-10-03: a valid sign-off sent only as a reply
  leaves the turn blocked, with `got none`. The same block as text passes.

**`bash` holds a post made through `gh api` as `body` holds the post of a tool.** A delegate
posts through `gh api` in Bash as well as through the GitHub tools, and one rule binds both.
The hook reads the endpoint, the method, and the fields `body`, `title` and `labels[]` of each
`gh api` command. It maps each write to the tool whose rules it shares, so `checkBody`
applies unchanged. A write with no body is no post, as it is for a tool. `stop` counts a post
through `gh api` as it counts the call of a tool.

- The hook runs before the command, so the body must be readable before the post lands. It is
  inline text, a file that `-F body=@PATH` names, or the JSON of `--input`. A body from a shell
  variable or stdin is refused, and the finding asks for a literal path.
- Cost: a post of a body that the same command writes, as by a heredoc, is refused. The file
  does not exist yet, so the finding asks for it in an earlier call. That post takes two calls.
- The words split as the shell splits them. Quotes are honoured, and the text of a heredoc is
  skipped. A file resolves against the directory of the call, moved by each `cd` before it.
- An edit of a review comment takes the rules of a reply, because both are review comments.
- A rename of a pull request holds no body, so it is no post, and the hook still reads its title
  (section Role).
- The role line reads the branch of the primary checkout, as `body` does, and not the checkout
  of the call. A subagent never posts, so each post speaks for the delegate.
- Cost: a mutation through `gh api graphql` reads as no post, so reading holds its body.
- Cost: `stop` reads no file, so an `--input` file counts as a body where its JSON holds none.
- Verified by `suites/test_hooks.nim`: each endpoint of the map, each source of a body, and each
  body that the hook cannot read. Real files are read, refused and fixed.
- Verified by hand through koch built from the branch, 2026-10-04. A body file with a sentence
  of 27 words is refused, and the fixed file passes.

**`coordinator` is a role string, and the name of a branch outside the grammar.** `isStringRole`
accepts it, so a sign-off row or a decision class may name the coordinator as the role that acts. A
hook compares a role line with the branch where the branch is in the grammar. On the branch
`coordinator`, it compares the line with `coordinator` (Hooks of the coordinator).

An issue that carries the label `coordinator` is refused. A brief carries the label of the role that
it starts, and no item is the work of the coordinator. Verified by `suites/test_hooks.nim`.

**`stop` names each `#N` of the closing message that stands outside a link and outside code.**
Each issue and pull request goes by a short description and its number, as one link (`GUIDE.md`,
Output contract). The Architect ruled this check on 2026-10-04. It reads every turn, and not only
a turn that pushed or posted, because the rule binds every message. Each number reports once.

- A link is `[text](url)`, `[text][label]`, or `[label]` with a definition in the message. A
  definition line is a link too. A bracket with no definition is text, as GitHub shows it.
- Fenced code and code spans are skipped. A code span closes at the next run of backticks of the
  same length, as CommonMark reads it.
- A `#` after a word character, `&` or `/` opens no number, so `&#169;` and a URL fragment pass.
- Cost: `owner/repo#12` passes too, though it names an item of another repository bare.
- Cost: the hook reads the closing message of a turn alone, and no earlier message of the turn.
- Verified by `suites/test_hooks.nim`: three kinds of link, code, an undefined bracket, a
  reference, a fragment, and a number named twice.
- Verified by hand through the hook built from the branch, 2026-10-04. Of three closing messages
  of the curator, one named `#463` outside a link, and the hook found that one alone.

**`stop` names a question that closes a message which lacks the card of that question, as rows 48
and 74 of #1525 ask.** A question that waits on the Architect is a decision, also where its answer
is only yes or no (`GUIDE.md`, A decision). `checkQuestionBare` reads the last paragraph or item of
each part of the message. A sign-off, a block of a subagent and the working line each close a part.
So it reads the line on the next step too.

- Each question of that paragraph counts, and not only its last sentence. A question for leave often
  has a recommendation after it, as `May I load it? I recommend yes.`.
- A question that names no decision passes beside any card of the message, and a fact is no card.
- A question that names a decision passes beside the card of that decision alone. The name sends the
  Architect to an earlier message for the options, their chances and their costs. So an explanation
  closes with the whole card too.
- Choice: a question that names no decision passes by its first word (`WORDS_FREE`). `What does
  GitHub say?` asks for a fact that only the Architect sees. `Will you merge #7?` asks for a step of
  the hand, and 16 of the 318 messages below closed with one.
- Costs, where a question for leave passes: it opens with such a word, or a list of options follows
  it. It passes beside a card on another question too, and so does a request with no question mark.
- Costs, where another question reports: it asks for a fact and opens with another word, or its own
  paragraph answers it. One on what the words of the Architect mean reports too, where it names the
  decision.
- Measured on 2026-12-31 over the 650 closing messages of one curator: 24 findings. The check that
  passed each name of a decision gives 8 of them, so 16 questions named a decision and no more.
- Verified by `suites/test_hooks.nim`, over the wording of three delegates, and through
  `verdictStop` for a delegate and for the coordinator.

**`stop` names each sentence of a turn that praises the Architect or gives thanks, as row 64 of
#1525 asks.** `checkPraise` reads each text of the turn, for each role, and not only the closing
message. The case that set the row stood before the calls of its turn: `Good request, and it touches
every project.`

- A sentence praises by the words that open it, as `Good, that changes it`, `That is a fair point`,
  `Your upload is perfect` or `You are right`. Thanks report too, and `Thanks to the cache` passes.
- Choice: `right`, `correct`, `fair` and `valid` also say that a claim holds. So `Your draft is
  right` is news and passes, and `Your concern is valid` reports.
- Choice: a verdict on work passes, as `The review is good`. So do a question, a quote and a
  recommendation, as `The right choice is b` and `A good plan is b`. So does a verdict with a limit.
- Measured on 2026-12-27 over 1,408 texts of one curator since 2026-12-19, and 73 texts of other
  delegates: 5 findings and 2. A read by hand found praise or thanks in each one.
- Cost: a sign-off takes 665 instructions more, 0.05% of that probe (`koch check-costs`,
  2026-12-28).
- Costs, where praise passes: other words, as `I like that` or `Well spotted`, and another order, as
  `The request is good`. A post on GitHub and the caption of a file go unread.
- Cost: a word of praise for a result reports, as `Good: all tests pass`.
- Rejected: the first sentence of each text alone, which misses one of those 7.
- Verified by `suites/test_hooks.nim`, over the seven recorded texts, each word of the six lists
  and the forms that pass. It drives `verdictStop` for a delegate and for the coordinator.

**`stop` names each article and duty of the closing message that has no description beside it.**
A reference is `X.9`, after `Article` or not, or `duty 3`. It passes inside parentheses after a
word with a letter, on one line, because each example of the rule (`GUIDE.md`, Output contract)
has that form. So `(X.2, X.9)` after text passes whole, and a line or a bullet that opens with
`(` fails. It skips code and links as the check of `#N` does, and reports each reference once.

- A reference is a whole token, so `2.2.12`, `D2`, `§5`, `MIX.3` and `IX.2.1` cite none.
- Cost: a message wrapped by hand that puts the parenthesis at the head of a line fails there.
- Verified by `suites/test_hooks.nim`, where each passing form stands beside a bare reference.
  Verified by hand through the hook built from the branch, 2026-10-04.

## Sign-off

**The sign-off follows the order that the Architect set, and `stop` holds that order.** The
Architect reads the block first: who the delegate is and what it works on, then what happened.
Where it stands and what waits on them come last (`GUIDE.md`, The sign-off). Each decision reads
as a card whose class says what blocks. The coordinator lifts each card unchanged from its trial.

The block carries seven parts in order: `Role`, `Context`, the work, `Summary`, `State`,
`Decisions` and `Next step`. The Architect set the order of the parts on 2026-10-04, and the
rule line `---` that opens the work on #844. The work ends where `Summary` starts.

- The role line gives the role string, then the word `branch` and the last part of the branch. A
  rest branch gives the last part of its role. No other branch outside the grammar fixes a role.
- The state opens with `done`, `waiting` or `blocked`, and it is `blocked` exactly when a
  decision blocks this delegate. Then the line gives the short head and `pushed` or
  `not pushed`, and nothing more. The bold line of each pull request gives its state and its run.
- The block holds no brief line, by the choice of the Architect, until the Architect trials the
  coordinator. No check reports a line above the rule line, so reading holds this rule. Verified
  by hand through the built hook, 2026-11-14: a brief line under the role line passes.
- A decision is a short paragraph (#1433). Its bold heading holds the marker, the name, a period and
  the question, then a first sentence of class and home. Options, a prediction, a recommendation and
  the cost of delay follow. A heading opens a paragraph, and any other passes unread.
- A decision takes a name that holds its home, as `#1138D2`, so an answer fits one decision. A fact
  takes a home too (`#1255D3 a`, `#1255D4 c`, `#1255D5 a`). The hook reports a bare `D2`, a name
  that two decisions share, and a first sentence that names no `#<home>` or `/<home>`. Reading
  holds the number, one past the highest of its home. The label reads `**Decisions:** None.` with
  no decision, and stands alone over its decisions.
- Rejected: numbers across open items (#1240), as a delegate read each to number one. Rejected by
  the Architect: a hyphen, as `#1138-D2`. Cost: a name carries the digits of its home.
- Decisions stand by class, in the order of the queue (#1435): `It blocks this delegate and <role>`,
  `It blocks this delegate`, `It has a workaround: <workaround>`, then a fact. A fact opens
  `A fact on`, and gives `Chose:` and `Alternatives:` alone. A heading opens with ⚠️ for a ruling,
  and ℹ️ for a fact (#1425). Inside one class, any order passes (#1435D4).
- Every other decision asks a question that ends with `?`. It offers two to four options, since
  four is what a card holds, each with a label of at most three words. Their chances of a pick
  descend and sum to 100%, so the prediction names `a`. The recommendation gives its own chance,
  since it can name another option. The log of claims scores each chance of a pick (#1435).
- A decision that proposes a term gives the words of its field, each with a source (#1525D36 a). The
  check knows it by its question, as `Which word` or `as the term`. It also knows it by an option
  that says `the glossary gains`. A source is a link to a page outside this repository and its
  published pages.
  - Measured on 2026-12-28, over the 109 cards of the last 2,670 comments: five proposed a term. The
    phrases find those five, and no other. One of them stood in a second post in other words, which
    they miss.
  - Rejected: any option that names a glossary, since one such card dropped an entry.
  - Cost: a proposal in other words passes, and one link passes for all the words. Only a reader
    can say whether the words are those of the field, and whether our own word has a good reason.
  - Cost: a question such as `Which word order does the parser take?` is reported, though it
    proposes no term. So is an option that says `the glossary gains nothing`. No card did either.
- The label of an option and the letter of the pick may stand in bold, as the card of #844 sets
  them. The check reads each item with bold taken out, since bold changes no word that it reads.
- Rejected: a fenced block of YAML, which renders as no table and skips the `english` check.
- Cost: the check reads shape, and never whether a decision says anything or an option is honest.
- The coordinator sign-off takes a form of its own, and never this shape (Messages of the
  coordinator).
- Verified by `suites/test_hooks.nim`: each rule above that a check holds, the order of the
  parts, and the example sign-off of `GUIDE.md`, read as committed.

**Each pull request takes a group, and the work outside one takes the last table, because the
Architect reads on a phone.** Assumed from the report of the Architect on #844: a phone shows
the first column of a table alone, and no test here measures it. So each table has two columns,
`Item` and `Evidence, or who acts`, and its first cell opens with the state, the number and the
claim. A group opens with a bold line that links its pull request and gives its
state: `draft`, `ready`, `merged` or `closed`. The table under `**Outside a pull request.**`
closes the work of each sign-off, even where the ➖ row is its only row (#844, question 3).

- Rows number from 1 across the tables, and sort by state inside each table, in the order that
  `GUIDE.md`, The table, lists. A first cell with no state is named with each state. Each second
  cell holds text, and a ⛔ row opens it with a role string, `Architect` or `outside`, after any
  checklist tag. A ⚠️ row names a decision of the block by its whole name, and a ⏸️ row names none.
- A ⏳, ⏸️ or ⬜ row whose second cell opens with `Architect` takes a finding. It waits on an act, as
  a merge is (row 28 of #1549). Cost: a row that names the Architect later in the cell passes. A
  next step that waits on a merge reads the same way, and is right.
- `GUIDE.md`, State markers, gives each marker its family, meaning and places, and a suite holds
  that table to the hook (#1425). Choice: what concluded sorts first, then what waits on time, an
  event, a ruling, an act and a fix, then the next step. Cost: a delegate learns an order of 13
  states, and a row out of it takes a finding. Cost of the families: Noto Color Emoji draws ⏭️
  and ⏸️ orange, outside their blue family, as measured on 2026-12-12 (7657197720 of #1425).
- The tag of a checklist rule stands in the second cell, as `checklist 5` or `checklist 3 and 4`.
  Each of the six rules stands beside an item, or by its tag in the ➖ row outside a pull request,
  never in both. A rule may stand beside two items, since one rule can concern two pull requests.
- Past twelve rows, the done rows of one pull request fold into one row that names its first and
  last item, as `☑️ 1–5.`. A fold holds done rows alone. No check holds the ceiling, since rows
  that wait cannot fold, and a cap would report a sign-off that no fold can bring under it.
- A table with a header out of shape is named once. Then the check reads no row of any table and
  no checklist rule. So the table of five columns gives one finding, for its header alone.
- Rejected, by the choice of the Architect: the pull request as the header of its table, or in a
  quote block. The rule line after the context reads clearest.
- Cost: the bold line is read for its link and state alone, and reading holds its run and claim.
- Verified by `suites/test_hooks.nim`: the table of five columns as found, and each rule above.

**A delegate signs off only when it stops, and a turn that ends while work goes on closes with
a working line.** The Architect set this rule on 2026-10-04. A sign-off marks a stop, so one in
the middle of work hides which delegates need the Architect. So each state word is a stop:
`done`, `waiting` or `blocked`. A turn that pushed or posted closes with the sign-off, or with a
last line that opens `**Working:**` and holds text. `stop` reads the sign-off in full where its
heading is present, and else the last line.

- Verified by `suites/test_hooks.nim`. It refuses a working line with no text, a working line
  that is not last, and it reports the state `working`. Its finding points at the line.
- Rejected, by the choice of the Architect: the hook skips the demand while a background task has
  not reported. That ties the hook to the form of a task notification, which the harness can change.
- Rejected, by the same choice: no demand, with the shape read only where a sign-off is
  present. Then a delegate can stop with no word to the Architect.
- Cost: the hook reads that the working line holds text and a time, and never whether anything
  runs. A delegate that stops behind a working line passes, and only a reader sees it.
- Cost: `stop` asks for a sign-off or a working line only from a turn that pushed or posted. A
  turn that reaches its stop by a change of label or draft alone is not asked for one.

**The working line gives the expected time of each wait, as SI writes it (`D1 a`, `D2 a` and
`D4 a` of #1214).** A line with no time hides whether a wait is short. `stop` asks for one time at
least in the last line, where it opens `**Working:**`. Where two or more waits run, a table right
above the line gives each one, with its expected time and 90% range. The first time of the line is
no shorter than the longest row, a bound that waits at once and in a row both meet. The line or row
of a background call of the turn gives the median and range of the last time estimate of its block.

- Verified by `suites/test_hooks.nim`, for minutes, hours, seconds and tables. `5 seconds` and
  `12 m` read as no time, and a table out of shape is found.
- Cost: the hook cannot count waits, so it asks for one time in the line, and never a table.
- Rejected by `D3 a` of #1214: a scored claim for the time of each command.
- Cost: a call of an earlier turn, in the foreground, or handed back takes no demand, since it
  ran part of its time or ended.
- Cost: the hook reads the last line alone, so a working line that wraps ends no turn.

**Each message that holds a sign-off takes the shape check, whatever its turn did.** The
Architect ruled this on #844, since a sign-off can close a turn that wrote nothing, as one after
a wake does. A heading inside a fence is a quoted example, so it opens no sign-off. `isSignoff`
names a sign-off outside fences alone, and the read of the queue and the shape check take that
block. Verified by `suites/test_hooks.nim`: a sign-off out of shape from a turn that wrote
nothing, and a sign-off quoted in a fence.

**A sign-off follows a read of the open issues on its role, in the turn that signs off.** The
Architect ruled this check on 2026-10-24 (D2 a of #742). A request can arrive while a delegate
works, and the reads at the start see none of it. `stop` takes the role from the role line of the
sign-off. The coordinator sign-off holds no role line, so its branch names it, and it reads
`architect`, since no item carries its role. The check reads every turn, as the check of `#N` does,
because a sign-off can close a turn that posted nothing.

- A read is a call of `mcp__github__list_issues` whose `labels` hold the role, or none, and
  whose `state` is not closed. That tool returns both states where none is given. A shell read
  counts through `gh issue list`, and through a `gh api` list of issues with its query. `stop`
  reads their filters as `gh` reads them, and each of them lists open issues alone by default.
- A read whose result came back as an error showed no queue, so it counts for nothing. The help of
  the finding names a read through `gh api`, since the harness closes GraphQL, which `gh issue list`
  sends, to a delegate in the cloud.
- For the coordinator, `start` prints a read through `gh api` of the list of issues. That list
  holds the pull requests of the queue too, and `gh issue list` lists none of them.
- A refusal asks for the read, and no diff. What waits in the queue can change the sign-off, so
  the delegate takes it first, and names it in one line.
- Rejected: a ledger report of an unanswered request, which lands a day late in an unread queue.
- Cost: the hook sees that a read happened, and never that the delegate took what it showed.
- Cost: a read through any other tool, as a search, counts for nothing.
- Verified by `suites/test_hooks.nim`: the case as found, each form of read, a closed state and
  another label, the coordinator, and the reason of a refusal. It also holds a read that failed,
  through a tool, through the shell and through a transcript, and the read that `start` prints.

**A done row of checklist rule 4 or 5 that names a picture follows a file sent in the turn of its
sign-off.** The Architect ruled it on 2026-12-06 (`D2 a` on #1196, and `D1 b` on #1199 for rule 5).
The picture goes as a file in the message that says the work is ready (`CONTRIBUTOR.md`, Before you
open a pull request). `stop` reads the second cell of each ✅ row with the tag of rule 4 or 5, since
that cell names what discharged the row. Where it names a picture, the turn holds a call of
`SendUserFile` that did not fail.

- A word of `WORDS_PICTURE` counts whole and in any case, as `picture` or `gif`. A denial before
  it in its clause, or up to two words after it, takes it out. Code and addresses hold no word.
- A refusal asks for the file and one line, or a line that withdraws a row of no real picture.
- Assumed: a ☑️ row sent its picture with the sign-off that showed it as ✅.
- Cost: the hook sees that a file went, and never what it shows, nor that it is an image.
- Cost: a denial before a word reads to the end of its clause, so `no page but one picture` passes.
- Cost: a file of an earlier turn counts for nothing, since a wake or a compaction starts a turn.
- Verified by `suites/test_hooks.nim`: words, denials, other rules and states, and earlier turns.
- Verified by hand through the built hook, at `6acbb4184` and `b49edd9ab` on 2026-12-06 (#1199).

**A call that marks a pull request ready asks for the sign-off at once, and `stop` holds the end of
its turn.** On 2026-12-25, two delegates marked five pull requests ready and went on with their next
item. The block of one was missing for 54 min at least, as the coordinator found (#1525). A turn
that goes on never meets `stop`. So `contextReady` reads the call before it runs, and koch hands one
line to the model beside its result. `checkSignoffReady` refuses the end of a turn that marked one
ready and closes with no sign-off, also where a working line closes it.

- The next item starts in the turn that a timer opens. The delegate starts that timer before its
  sign-off, and a context past its size compacts in between (Mods).
- Rejected: the notice of GitHub on that act as the wake. It came within 68 s for each of 71 such
  acts in the transcript of the root curator. But a read of the notices in the same turn takes the
  wake away, and a delegate with no subscription gets none.
- Rejected: the block in a text in the middle of the turn, as the coordinator proposed. The app can
  show one line of summary in its place, and `stop` reads the last text alone.
- Rejected: a hook that runs after the call. It would start one more process after each command.
  Cost: the line stands beside a call that then fails too, and `stop` asks nothing for that one.
- A pull request that goes back to draft in the same turn asks for nothing. Its number alone names
  it, so the same number in two repositories reads as one.
- Cost: these pass unread: GraphQL, `curl`, a script, `bash -c`, and a pull request created with no
  draft state. The word `gh` after a command that runs nothing, as `echo gh pr ready 12`, reads as
  the act.
- Cost: a text after the sign-off of the same turn asks for that block again.
- Verified by `suites/test_hooks.nim`, over the endpoint that a delegate in the cloud calls,
  `gh pr ready`, the field `draft` and each close of a turn.
- Verified by hand on 2026-12-25, in a headless run of Claude Code 2.1.358 with a false `gh`. The
  model quoted the line of the built hook whole. The words of that line changed after it.

## Comparison of sign-offs

**A sign-off covers all the work since the last message of the Architect, so the latest one is
enough.** Several sign-offs can arrive before the Architect reads one, and the Architect does not
scroll back. So each group of a pull request in the last sign-off that `stop` passed comes back
in the next one. It comes back whatever the Architect wrote since, as the Architect ruled (D3 a
on #895). The work outside a pull request starts again at each message of the Architect, so its
group comes back inside that span alone.

- `parseTurn` opens the span at the last entry whose `origin.kind` is `human`, as the Architect
  ruled (#844, question 1). A wake, the report of a subagent, a refusal of a hook and the
  summary of a compaction carry another kind, or none.
- The turn starts at the last entry of type `user` that holds text and no tool result, wakes
  included. A push, a post and a read of the queue are read from there.
- The text of a skill and the note of an image are such entries too, inside a turn. The field
  `turnCompanion` marks each one, so no turn starts there. A turn that started there hid each act
  above it, a push too. Cost: a harness that writes no such field hides them.
- Verified by hand on 2026-12-25 over the transcript of the root curator, from 2.1.353 to 2.1.358 of
  Claude Code. Each of its 20 entries of that sort holds the field, and no message or wake does.
- Where no entry carries `origin.kind`, the span starts with the turn, so only the sign-offs of
  that turn are compared. No earlier span reads, since spans cannot be told apart. Where entries
  carry it and none is `human`, the span is the whole transcript. Only a message of the
  Architect starts one, as the Architect ruled (#844, question 4).
- `parseTurn` gives the sign-offs of each earlier span too, one list for each, oldest first, and
  skips a span with none. So the base of a group of a pull request can sit before the last message
  of the Architect. Verified by `suites/test_hooks.nim`: a group that drops whole past the message,
  and one that loses a row there, are found. A row outside a pull request may drop there.
- The field is not the form of a notice, which the Architect rejected for the working line in
  section Sign-off. It is one field of each entry, and its absence falls back to the turn.
- Cost: the span holds one field of the harness. Where the harness writes the field and never
  `human`, the span holds the whole transcript, so each sign-off grows. Where it writes `human` on a
  wake, the span opens at each wake, so a row outside a pull request can drop with no finding.
- Read with `jq` over the transcript of one curator, 2026-11-14. Of 480 entries of type `user` that
  hold text and no tool result, 95 carry `human`, over 12 versions of the harness. The others are
  the kinds above, texts of skills, restarts, reminders, interrupts, an image and a command.
- The group of a pull request comes back, with as many items, until a first-parent subject of
  `origin/main` names its merge. The subject ends with `(#N)` or opens with `Merge pull request #N`.
  Each merge here is a merge commit, so git answers at no cost to the shared allowance. Read with
  git, 2026-11-14: each first-parent commit of `main` after 2026-09-05 has two parents.
- A close shows on GitHub alone. So the group of a closed pull request shows `closed` once on its
  bold line, then may drop. The word `merged` alone lets no group drop, as `main` holds that fact.
- **A part that landed through the merge of another pull request drops too.** No subject of `main`
  names it. So koch asks origin for the head of each such group, and git says whether `origin/main`
  holds it (`pullsLanded`). That costs nothing of the shared allowance.
  - Rejected: the word `merged` on the bold line, which nothing checks.
  - Cost: one call over the network in each later sign-off of that conversation, 0.3 s for one
    group. It asks again of each closed pull request too. Where origin does not answer, the group
    stays. An origin that hangs holds the hook until git gives up.
  - Cost: a shallow clone can lack the history that shows the part, and the group then stays too.
- The hook matches a group by the number of its pull request, and counts its items. An item
  keeps its place when its words change, as the Architect ruled (#844, question 2). So a row
  that moves to another group leaves the group that it left one item short. The work outside a
  pull request is a group too. A fold counts as each item that it names, and the ➖ row as none.
- A sign-off whose groups do not read, as one that lacks a part or links no pull request, takes
  the findings of its shape alone. Each group that it holds would read as dropped. So a group
  that it drops goes unnamed until the next sign-off, which is compared with the base before it.
- Koch reads the subjects only where an earlier sign-off exists, which `isSignoffEarlier`
  decides. A failure of git reads as no subject. Verified by `suites/test_hooks.nim` for that
  decision, since no suite runs event `stop` of koch.
- Cost: the hook counts items, so a new row can take the place of a dropped row of its group.
  Reading holds that, as it holds the words of each row.
- Cost: a stale `origin/main` costs one finding of a group whose pull request merged. A rebase
  merge would lose the subject, and the merge commits above show none.
- Cost: `stop` parses each line of the transcript at each stop. Where the last message holds a
  sign-off, it also replays each earlier sign-off. Measured on 2026-12-11 on 4 cores of an Intel
  Xeon at 2.10 GHz, over a transcript of 219 MB whose last message holds one. Three runs each took
  7.89 to 8.53 s at `78f58c836`, and 7.41 to 7.98 s with the log of findings (#1300).
- Verified by `suites/test_hooks.nim`: two sign-offs after one message of the Architect, where the
  second drops an item, as found. The domain adds a wake of each kind between them, a new message of
  the Architect and the fallback. It also holds each form of merge, a close, a fold and new words.
- Verified by hand through the built hook, 2026-11-14. A wake parts two sign-offs of one
  transcript, and the hook finds the second, which drops a row of a pull request. Its finding
  names the count and the rows of the group. With a message of the Architect in place of the
  wake, it finds the second too. One that drops a row of work outside a pull request passes.

**The base is the last sign-off that `stop` passed, and a replay of its own verdicts finds it.**
A sign-off with a finding of shape or groups can lack items, and no fix of it follows, so it is
no base. The hook replays its verdict on the block of each earlier sign-off, span by span,
oldest first. One passes where its block keeps its shape, and its groups keep those of the one
that passed before it. The hook judges each one by the rule of its own span. Every group counts
where that base sits in that span, and only groups of pull requests elsewhere.

- Rejected: the entry `stop_hook_summary` of a refusal, one more field of the harness to tie to.
- Cost: the replay reads the block alone. So a sign-off with only a bare number, a bare reference,
  an unread queue or a picture not sent still serves as the base. Its rows stand whole.
- Cost: a group that names a wrong pull request stays until one sign-off shows it `closed`.
- Verified by `suites/test_hooks.nim`: a sign-off with a finding between two that pass, the first
  sign-off of a span, and the table of five columns. It holds a sign-off out of shape whose groups
  read, and the last base and not the first. It also holds a sign-off whose groups do not read.
  Across spans, a sign-off with a finding in an earlier span is no base. One that passed past a
  message is the base of its own span.

## Hooks of the coordinator

**The branch `coordinator` names the coordinator to each hook, as a branch names each other role.**
Row 27 of the corrections on #1525 rests the clone of the coordinator on that branch, its role
string. The coordinator makes no commit and no push, so the branch takes neither. A commit or a push
there shows that the coordinator did not follow the charter, so each refusal names `/refresh`.

- `runHook` reads the branch of the root for each event already, so the role costs no run of git.
  Each rule below binds the coordinator alone. The gap of a poll and the picture that Read viewed
  bind each role, as their rulings do.
- The branch is outside the grammar. `findingsCommitBranch` gives it a refusal of its own, whose
  help names `/refresh`. `bash` holds a commit and a push before they run. `commit-msg` and
  `pre-push` hold them under each harness, and `pre-push` refuses each push of a checkout on it.
- Each checkout reads its own branch, so a worktree of another role in the clone reads as that role.
  A checkout detached at `main` reads as the root curator (#1246). A test holds the first.
- The coordinator moves its branch with `git merge --ff-only origin/main` alone. Git refuses that
  merge where the branch holds a commit that `main` lacks, so it writes no commit. Each switch is
  refused, since it leaves the branch.
- Rejected: `git switch -C coordinator origin/main`, which drops a commit that the branch holds.
- Rejected: a key of the configuration of git, as the Architect ruled in row 27 of #1525.
- On drift, `start` names the fast-forward to the coordinator, since `/sync` holds no step of it.
- Cost: a new container lacks the branch, and no hook knows the coordinator until it makes it.
  Reading holds that step (`COORDINATOR.md`, Say which role you are).
- Verified by `suites/test_hooks.nim`, for `bash`, `commit-msg` and `pre-push` on the branch. It
  also holds each other branch that takes no commit, whose remedy names no `/refresh`.

**Each hook before a call refuses an act that `COORDINATOR.md`, What you may do, refuses.** The
finding is `koch.coordinator-act`, and it names the rule and its section.

- `path` refuses each write inside the repository. A write outside it passes, as for each role.
- `bash` refuses each git command that writes the working tree, a commit or a ref. It passes
  `git fetch`, and `git merge --ff-only origin/main`, which moves the branch forward to `main`. The
  list of subcommands that read is closed (`SUBCOMMANDS_READ`). `branch`, `tag`, `config`, `remote`,
  `worktree`, `stash`, `notes` and `reflog` pass in the forms that list or read.
- A fetch whose refspec or `--refmap` names a local ref is refused, and so are `--set-upstream` and
  `--output`. A short form of a long flag reads as the flag, as `--edit-desc`. `merge-tree` passes,
  since it writes objects alone.
- `bash` reads git of the coordinator wherever it runs, in a checkout or outside every checkout.
  Cost: so the fast-forward passes in the worktree of another role too.
- `bash` and `body` refuse a post that opens a pull request, merges, or closes an issue or a pull
  request. That covers the GitHub tools, `gh api`, `gh pr` and `gh issue`. They refuse the removal
  of each label but `architect`, and the addition of the label `coordinator`.
- Writes of `gh api`, `gh` and the GitHub tools are closed lists too, as git is. `gh api` writes
  only under `issues` of one repository, and a DELETE of auto-merge stops a merge. `gh` runs only
  the verbs of `VERBS_GH_COORDINATOR`, and `gh pr edit` only its flags of labels. A tool writes only
  where `TOOLS_GITHUB_COORDINATOR` names it. A review that approves or asks for changes is refused.
- Cost: `gh api graphql` is refused, a query too, since the hook does not read its text. A REST read
  gives each item that the coordinator reads.
- They also refuse a call that replaces the whole set of labels. That is `issue_write` that updates
  with `labels`, and a `PUT`, `PATCH` or `DELETE` of `gh api` that sets them all. The hook reads no
  label that such a call drops, so it cannot hold the rule there. The finding names the two
  endpoints that add and remove one label.
- A PUT on `pulls/N/ccr/auto_merge` merges once the checks pass, so `bash` refuses it as a merge. It
  is the route of auto-merge that the harness of Claude Code gives a delegate. A DELETE there
  passes.
- `gh api` sends POST where a field names no method, so a close with no `-X` is a POST. GitHub takes
  POST in place of PATCH on one item (assumed, as its REST guide on HTTP verbs gave). So `bash`
  reads such a POST of the coordinator as PATCH (`toPatch`), for its state, its labels and its body.
- Each post of the coordinator opens with `**Role:** coordinator`. That covers a post of `gh issue`
  and `gh pr`: `bash` reads its body, its file of body, its title and its labels as `gh` takes them.
  The post takes the rules of the tool whose post it is (`LUT_TOOL_BY_COMMAND_GH`), through the
  check of one post that `gh api` uses (`checkPost`). So an issue that the coordinator opens takes a
  role label too, and never `coordinator`.
- The hook of each other role reads no post of `gh issue` or `gh pr`, and no POST as PATCH, as
  #1525 asks nothing of it.
- `agent` refuses each subagent. Row 1 of the corrections on #1525 replaced choice 5 of the final
  text, which kept a subagent for a tool that the coordinator lacks.
- The git hooks `commit-msg` and `pre-push` refuse each commit and each push on `coordinator`, under
  each harness, and name `/refresh`.
- Rejected: a list of git commands that write. A command that such a list lacks passes, and a
  closed list of reads errs on the safe side.
- Cost: a read that the list lacks is refused, and the finding names it. A word `git` or `gh` after
  a command that runs nothing reads as that command. Git by path and in the script of a shell reads
  as git too (section Paths of write hooks).
- Cost: the close of a pull request is refused too, since GitHub reads a pull request as an issue. A
  post of `gh` with no body passes, since `gh` posts none outside a terminal.
- Verified by `suites/test_hooks.nim`: each form that reads, each form that writes, and each tool
  and form of `gh` for each act. It holds each subcommand of `gh` that posts, and each form and
  source of a body. It holds the title and the labels of an issue, each method on auto-merge, and a
  POST on one item.

**`send` holds what the coordinator sends to a thread, and the wake of each poll.** The file
`.claude/settings.json` runs it before `send_message`, `create_session`, `send_later` and
`create_trigger` of any server of MCP, through `.claude/hooks.sh`, as each other hook runs.

- A thread that the coordinator starts takes a title that opens with the role string of a project
  and a colon (`COORDINATOR.md`, Start a delegate). The role string is never `coordinator`, since
  the coordinator starts no thread of its own (rows 1 and 2 of the corrections). Its prompt links an
  issue.
- A message of the coordinator links a comment on GitHub, as After the brief asks of an
  instruction. A message that names a decision passes, since an answer or a request to explain needs
  no comment. #1525D2 a gives the delegate the record of each answer.
- The wake of a read lies between 1 min and 2 weeks away, for each role (`GUIDE.md`, The sign-off).
  A wake that a person asked for passes, since its `initiation` names it, and it is no read of
  `/poll`. A time in a named zone, as `[Europe/Berlin]`, passes unread, since the standard library
  holds no table of zones.
- A wake is `send_later`, or `create_trigger` with `run_once_at` that wakes the delegate that arms
  it. A trigger that repeats, starts a new delegate or wakes another one wakes no read of this one.
  A fraction of a second drops before the time reads, as the wake truncates seconds.
- Rejected: a refusal of each message that links no comment, as the final text gave it. It would
  refuse each relayed answer, which #1525D2 a sends with no comment.
- Cost: an instruction that names a decision passes unread. Reading holds the step, the time and
  the wait that `/poll` names in its wake.
- Cost: `update_trigger` moves a wake unread. It carries no `initiation`, so a refusal there would
  also refuse a move that a person asked for.
- Verified by `suites/test_hooks.nim`: each role string, a brief with and without an issue, and
  each kind of message. It also holds each bound of the gap, each form of time, and a wake that a
  person asked for. It holds each kind of trigger, and a fraction of each length.

**`start` and `prompt` give the coordinator what its role reads.** `start` prints the role from
the branch, the section Read first of `COORDINATOR.md`, and the command that reads its queue. It
prints no record and no checklist, since the coordinator holds neither. `prompt` prints the time
of each message, from which 🆕 counts. It names `/groups` for a word of a group, and `/triage all`
in place of `/triage`, as row 17 rules. Each line goes to the coordinator alone.

On a wake, and on a merge, `prompt` says that neither asks for a group (Groups of the coordinator).

- Cost: a wake whose text opens with no tag takes the time too, since the hook cannot tell it from a
  message of the Architect.
- Verified by `suites/test_hooks.nim`, for the branch `coordinator`, a detached checkout, and a
  branch of the grammar.

**A suite drives the dispatch of the coordinator through the hook file and koch built from its
checkout.** `suites/test_hooks.nim` builds koch from the source of its own checkout, with the
compiler that built the suite. Then real `sh` runs `.claude/hooks.sh` in a scratch clone, with the
input of each event on stdin, as Claude Code runs it. A stub compiler copies that koch, so the hook
file runs it as a koch that it built. So one test builds, then drives what it built (Article IX.6).

- The calls are a write, `git commit`, a subagent, a message with no comment, a merge and a subject
  in form. Each passes on a branch of the root curator. On `coordinator`, each is refused with its
  finding, and so is a push. `bash`, `msg` and `pre-push` name `/refresh`. A wake 0 min away is
  refused on both branches.
- Rejected: a suite that includes `koch.nim` and calls `runHook`. It skips `main`, the hook file
  and stdin, which each hook goes through.
- Rejected: a build of koch kept between runs of the suite. Two runs of the suite at once would
  share that build. By hand on 2026-12-19, in a cloud container, a warm build took 5.8 s at
  `89a2f26`. A cold one took 11.7 s at `e31d4bb`.
- Cost: the build of koch is most of the time of the hook suite. Measured on 2026-12-20 at
  `106a949`, on a container of 4 cores, with the binary of the suite built before. The test alone
  ran 13.0 s to 14.6 s in 3 runs. The whole suite of hooks ran 14.7 s and 15.5 s in 2 runs.
- Cost: no suite reads the matcher of `.claude/settings.json`, so a tool that the matcher does not
  name reaches no hook, and nothing reports it.
- Verified by hand through koch built from this branch, 2026-12-20, in a scratch clone at
  `106a949`. On `coordinator`, `start` printed the role of the coordinator. Git refused a real
  commit and push with `/refresh`, and `bash` refused a close and a curator post by `gh api`.
  `bash` passed `git fetch` with `git merge --ff-only origin/main`, which then moved the branch to
  a new commit of `main`. `stop` refused a sign-off with no read of the queue, and logged its cell
  `Since (UTC)`. Detached at `main`, `start` printed the role of the root curator.

**`relay` names faults of form in a card or a block as the coordinator reads it.** Row 65 of the
corrections on #1525 asks for that check before the Architect sees the item, and not only after.
`.claude/settings.json` runs the hook after `list_events` and `get_event` of any server of MCP.
`checkFormTaken` reads the last sign-off that the delegate said in the result (`textsSaid`). The
hook hands each fault to the coordinator beside the result. It refuses nothing, and it reads for the
coordinator alone.

- Case as found on 2026-12-27: the bold line of #1938 linked no pull request, and no sentence stood
  below it. The coordinator relayed it, and read its own finding at the next message of the
  Architect.
- The rules are those that `stop` holds a sign-off to: each decision (`findingsDecisions`), the bold
  line (`findingsLine`) and each row (`findingsRow`). A fault in the role or the state stays out,
  since the coordinator relays no words of them.
- Where the sign-off lacks a part, no card and no block reads. So the one finding names the part.
- The last sign-off wins, since each one gives every card and block of its delegate again. Only the
  text of the delegate counts, and never the input of a call, the result of a tool or a summary
  after a compaction. Each of those can quote an older sign-off, or one of a test.
- The coordinator reads its own transcript too, so a sign-off with a part of the coordinator is
  passed over. So is a text that quotes the heading and holds no part below it.
- Rejected: a `stop` hook that refuses a sign-off out of form. The ruling on #1300 keeps a finding
  in the text of a message from blocking it.
- Rejected: a check that a delegate runs over a draft of its sign-off in a file. It is one more step
  at each sign-off, and the coordinator reads each block before the Architect does.
- Cost: a delegate that the Architect reads with no coordinator between still learns of a fault
  after its message.
- Cost: a result that the harness saves to a file can reach the coordinator through Bash or Read,
  and no hook reads it there. A page of older events gives the faults of an older sign-off.
- Cost: what counts over a whole sign-off is left out. That is the number of a row, the count of ➖
  rows, the checklist rules, two blocks for one pull request, and the English.
- Cost: a bold line with no run passes, as at `stop`. A bold line with no link hides that its
  sentence is missing, since `findingsLine` stops at the first of the two.
- The form of an event is as `list_events` and `get_event` gave it on 2026-12-27. A transcript of
  the harness holds each result as a list of parts. That the hook gets the same form is assumed, so
  a string and an object that holds such a list read too.
- Verified by hand on 2026-12-27 over two results of `list_events` from the transcript of rictadni.
  The hook names two faults of the sign-off that set this off, and none of the one after it.
- Verified by `suites/test_hooks.nim`, for each kind of event, each form of a response, and the hook
  file on both branches. It holds nine faults of a block, six of a card and one missing part.

## Requests between delegates

**`prompt` and `stop` of the coordinator read GitHub for each request that it has not forwarded.**
The Architect asked for the rule and for its checks (row 76 of #1525). Two comments of 2027-01-02
asked importers that were at work, and nobody told them for 37 and 49 min. The charter had the
coordinator wake only an importer that was idle. `asks.nim` holds both checks.

- **The line.** A comment that asks another role names it in `**Asks:**`, with a time where silence
  agrees (`GUIDE.md`, How to ask another role). `checkAsks` refuses a line out of its form. It also
  refuses a comment that asks in known words and holds no line. The finding is `koch.post-asks`.
- **The words are measured.** They find 98 of the 743 comments that delegates wrote from 2026-12-28
  to 2027-01-02. Each of the 98 asks another role, read by the line that holds the words. Of 34
  others drawn by lot, one asks in words that the list lacks, read by its first 420 characters. So
  a request can pass.
- **The role knows once a text links the comment.** That text is a comment of the role, or a message
  of the coordinator that names the role first. The role that asks can stand before it, as in
  `A waits for B`. Where no delegate has the role, a comment of the coordinator in the same form
  serves. `prompt` lists each other request, and `stop` refuses each turn that leaves one
  (`koch.forwarded-ask`). A reply to the refusal passes.
- **Why both hooks.** `prompt` names the request while there is a turn to send it in, and `stop`
  holds what that turn did. `stop` reads again, since a request can arrive inside the turn.
- **Only a comment of the account that holds the repository counts.** Each delegate posts through
  that account, so a comment of anybody else sends the coordinator nowhere.
- **A failed read blocks no turn.** `prompt` then says what GitHub gave, and `stop` says nothing.
  Both pages together wait 10 s at most.
- Rejected: one line in each comment, also where it asks nobody. Of the 743 comments, 645 hold none
  of the words, so the line would tell a reader nothing in most of them.
- Rejected: a read of issues beside comments. An issue names its role by its label, and each
  delegate reads that queue before each sign-off. The list of issues also took 1.1 s, where that of
  comments took 0.4 s. So both checks refuse the line in an issue and in a pull request.
- Rejected: a hook of the asked delegate that reads GitHub itself. No hook of an idle delegate runs,
  so the coordinator would still forward, and each turn of each delegate would wait for the read.
- Rejected: a file that holds which requests were forwarded. The transcript holds each message
  already, and a second store can differ from it.
- Cost: each of both hooks takes 0.5 to 1.1 s, where `prompt` took 0.07 s. Measured on 2027-01-02
  over 12 runs each, in a container, with a transcript of 60 MB and no request that waits. Only the
  coordinator pays it.
- Cost: on 2027-01-01, 39 comments asked. Each asked role gets one message, and takes a turn to read
  it.
- Cost: a request in a hold is refused at each turn until the wake. The coordinator replies to the
  refusal, and sends nothing (`GUIDE.md`, A hold until the usage resets).
- Cost: a request older than the conversation of the coordinator belongs to the coordinator before
  it. One that came between two conversations passes unread.
- Cost: a message that names the right role first and goes to another thread passes. So does a
  comment of the coordinator that links the request, names the role first and says something else. A
  comment on a line of a diff stands in another list, so it passes too.
- Cost: a report in the words of a request is refused, as `Silence until 05:45 UTC agreed`. The
  delegate writes it in other words, as the finding says.
- Cost: a role that no project has passes, since the check reads the grammar alone. `prompt` then
  shows its name to the coordinator.
- Verified by `suites/test_asks.nim`, over lines of real comments and a stub of `gh`.
  `suites/test_hooks.nim` holds each tool that posts. It also drives both events through built koch,
  for the coordinator and for another role.

## Messages of the coordinator

**`stop` reads the coordinator by its branch, and logs each finding of form, as the Architect ruled
on #1525D17 a.** The coordinator sign-off holds no role line, so its branch names it. There `stop`
asks for a read of the queue of the label `architect` before the sign-off. A turn of `refresh`
reads `COORDINATOR.md` whole.

`stop` refuses a turn of the coordinator only for an act that the turn lacks, as for each role
(`GUIDE.md`, The sign-off). That act is a close, a read of the queue, a whole read, a picture, or a
block of a subagent. It can also be a run over its merges, a request to forward, or a group to
attach. `stop` never reads the coordinator sign-off with the shape of a delegate. It logs each of
these, and the next turn opens with them:

- A part out of order, and a part that is empty or says `None.`. It is also anything that is no
  entry of the log, no part and no table. Row 37 gave this layout, and dropped the line of counts,
  the groups by topic and the tables of states and acts. A line on a red `main` passes as it
  stands, since the hook does not read `main`.
- A table with other columns, and a cell out of form. That is a cell `#` that holds no number
  as `C58`, or a number out of order. It is also a cell `Delegate` that links no thread, and a
  cell `Since (UTC)` that is no time.
- A working line in the sign-off (row 60). Its last part is `**Next read:**`, since the mod of a
  compaction after a sign-off reads a working line as work that goes on.
- A sign-off where something waits, with no example of a reply, or one that names no act by number.
- A live update whose bold sentence links no thread, or whose context does not hold two or three
  sentences. A live update is a paragraph that opens with a bold 🆕, and stands before the
  sign-off.
  Each text of the turn is read, since an update can stand before a working line. Each entry of the
  log in the sign-off takes the same form.
- A picture that stands right below neither a live update nor the block or card of an act (row 46).
  The last text before the picture decides, and a block ends with its table. So a picture above its
  block, inside it or after a sign-off is a finding. Cost: so is a picture of a relayed explanation,
  since no mark sets one apart. A picture of one act below the block of another passes.
- A text below a picture that opens no next item (row 56). The Architect saw two facts of an item
  under no heading, since its picture stood above them. So a heading, a live update, the list of
  delegates, the example of a reply or the working line follows a picture (`isPastPicture`). A fact
  below a picture reports too, where no block or card stands between. Over the transcript of 00:24
  UTC on 2026-12-25, this check names that text, and passes the message given in its place.
- Cost of that check: it also names a remark on the picture and the next part of a relayed
  explanation. It names a line on an item that waits for its form too. A fact that opens the turn
  after the picture passes, since that turn holds no call of a picture.
- An option with a letter that stands under no name of a decision (row 40). The coordinator had
  asked about security fixes in a form of its own, with no name, class, home or chance.
- A part of a card, or of the block of a pull request, that no tool result holds (rows 4, 9, 10 and
  16). The results count from the last message of the Architect, with whitespace collapsed. A result
  holds the text of a transcript as JSON, so each string of that JSON is read too, two levels deep
  (`leavesJson`). The tool that reads events of another delegate wraps that JSON in its own words.
  So each line that is JSON reads too.
- A post with a block quote (row 6), and a relayed ruling with no time (#1525D2 a). The body of a
  post through `gh api` comes from its file, read against the directory of its call.

- `parseTurn` reads the result of each call and each text of the turn for the coordinator alone.
  No check of another role reads them, and each result reads through `leavesJson` (Article VII.3).
- Rejected: a refusal of a sign-off for its form, option b of #1525D17. The message stands on
  screen, so a refusal shows the Architect two sign-offs.
- Cost: the hook reads form, and never whether a row says anything true. Reading holds each
  explanation that the coordinator relays (row 11), since no mark sets one apart in a message. It
  also holds the order of the domains (row 35), and that the home of a card has its label. By that
  order, an urgent item of a second domain can wait behind a less urgent one of the first.
- Cost: a card that the coordinator writes itself, or one read before the last message of the
  Architect, is logged as not relayed. So is a card out of a result that the harness saved to a
  file, where a read gives that file in parts. The file of a post removed before the stop reads as
  no body.
- Verified by `suites/test_hooks.nim`: each part dropped, moved or empty, and each kind of cell. It
  also drives each part of the older form, and a turn read for another role.

**`stop` logs a picture that no Read of the transcript viewed, for each role, as the Architect ruled
on #1525D15 a.** The coordinator takes each picture from the transcript, where only a read leaves it
(`GUIDE.md`, Output contract). The calls of Read come from the whole transcript, and a relative path
matches a read whose path closes with it. A file whose ending is not in `ENDINGS_PICTURE` is no
picture, as a file of code. Assumed: `SendUserFile` names its files in `files`, as
the suite of a picture of a sign-off models it. Verified by `suites/test_hooks.nim`.

**The app can show a summary in place of a text before a call, so a missing text can be a lost one
(row 55).** The Architect saw a picture with no block above it. Anthropic describes such a summary
in its [reference on progress updates][updates], read on 2026-12-24. On the models that it names, a
note before a call that is longer than a sentence or two is a progress update. The program that
calls the model gets a summary of it, and a shorter remark stays text.

| Length of a text before a call | Kept | Replaced |
| --- | ---: | ---: |
| up to 287 characters | 45 | 0 |
| a live update, one block or two, each before a picture | 0 | 7 |
| from 3,169 characters | 5 | 0 |

The coordinator counted these in its own transcript of 2026-12-24. That the app loses a text for
this cause is an inference, since the page describes the model and never the app.

- The 5 long texts go against the page, and nothing explains them. The bound of 3,500 characters
  rests on them alone, and no text between 287 and 3,169 characters stayed. So `COORDINATOR.md` asks
  the coordinator to read its transcript after each picture.
- Choice: a shorter text ends its turn, and the picture opens the next one. The page places each
  update before a call, and the coordinator saw no last text of a turn replaced. Cost: one turn more
  for each such picture.
- Rejected: a caption that holds the block. The tool asks for a short one, and nobody tried a table
  there. The page advises a tool that sends the reader a message, and the app offers none.

**`parseTurn` carries a message over the timer that its turn started, and over nothing else.** A
background `sleep` with its time alone is that timer (`isTimer`). So the next turn reads the texts
before it (`texts_before`), and the check of the whole message waits until then (`is_unfinished`).

- A command that only opens with `sleep` is other work, as a watch of merges that waits first. Read
  as a timer, it hides the message of its turn from each check of a whole message. It also joins
  that message to a later one. Cost: `sleep 5; echo done` is no timer either.
- A timer whose end arrives inside its turn carries nothing, since no later wake is its own.
- Cost: a `sleep` of any length is a timer. The first wake after it goes on with the message, also
  where it is the end of another command.
- An entry with no origin splits no message, as the feedback of a hook or a picture that Read shows.
  A message of the Architect splits it, since the picture would stand below that message.
- Rejected: the last text of the turn before, whatever that turn did. A turn that closes with a live
  update would then hide a later picture whose own block got lost.
- The transcript holds a summary as thinking with text, right before the call, and other thinking
  with none. In one transcript of 2026-12-24, 165 items were summaries and 1,548 were empty. So a
  picture right after a summary is a finding, whatever stands above it (`is_replaced`).
- That finding and the one on a missing block give the cause and the remedy (`HELP_REPLACED`).
- Cost: a remark of three sentences between a block and its picture is a summary too. So that
  picture reports although its block stands.
- Cost: where the timer never wakes the coordinator, the first part of the message takes no check.
- Verified by `suites/test_hooks.nim`. The turn of 21:20 UTC on 2026-12-24 lost three blocks. Over
  its transcript, the hook names those three acts and the two pictures that stood alone.

[updates]: https://platform.claude.com/docs/en/build-with-claude/thinking/progress-updates/reference

**A bold line of a pull request takes a sentence below it, in each sign-off.** `findingsPull` holds
it for each role, since the coordinator relays that block whole (row 25). Case as found: a sign-off
of 2026-12-21 gave three such lines none, and only the coordinator saw it.

**`checkDelegatesLinked` asks for a link at each name of a delegate, as row 26 of #1525 rules.** A
name is a role string of the tree, a project of a contributor, or `root curator`. Relayed cards and
blocks, tables, code and the text of links are skipped. A link whose whole text is a name must
lead to a thread.

- Cost: a name of a project that means its folder reports too. So does a bare name in an
  explanation that the coordinator relays unchanged.
- Cost: the role string `curator` alone passes unseen. So do a curator project named alone, a name
  in a table and another spelling of a name.
- Koch reads the tree at each stop of the coordinator. That took 40 ms in a debug build at
  `8c433d3`, on the container of 2026-12-22 with 4 processors.
- Verified by `suites/test_hooks.nim`.

**`checkGroupsSuggested` reads the section in which the coordinator suggests a group to add or to
retire (row 77 of #1525).** The Architect had asked each time which group would help. The section
stands once in a message, below the list of delegates or in the sign-off. `COORDINATOR.md`, Suggest
a group, gives its form and says when a suggestion is due.

- The evidence is links, since a reader can open one and no hook can judge words. A new group needs
  two delegates and two cases, and a group that retires needs its shared issue. Each one also needs
  words outside its links.
- `stop` logs each finding as `koch.suggested-group`, and refuses no turn for it. Row 77 asks for a
  refusal, but #1525D17 a has the form of a message go to the log alone.
- Choice: a suggestion takes no number, since each number names a step that waits on the Architect.
  The answer names the group, as `add Voice`.
- Cost: a message that lacks a suggestion that was due passes, since no hook reads that. So reading
  holds the rule that the coordinator suggests with no request.
- Cost: a suggestion that the Architect refused before passes too, since a refusal has no form.
- Cost: a link to any item of GitHub counts as a case, whatever that item says.
- Cost: a suggestion is one paragraph, as its form shows it, so a list or a paragraph inside it
  reports. The section ends at the first paragraph below it, so an item below that passes unread.
- Verified by `suites/test_hooks.nim`, over each place, each count and each link taken out. Over the
  sign-off of 2027-01-02 at 13:04 UTC, it names the one suggestion, which links neither case.

**`stop` refuses a list of delegates that names a group outside [the issue of all groups][groups]
(row 78 of #1525).** The Architect asked for one place that shows each group. That issue holds the
shared issue of each group as a sub-issue, and `groups.nim` reads them from GitHub.

- Choice: `stop` refuses, where it logs each fault of form. An act is missing here. The
  coordinator attaches the shared issue, or withdraws a group that the Architect did not add.
- Choice: only a list that names a group reads that issue. The read of requests runs in each turn
  (section Requests between delegates), and goes before it. Each has 10 s of its own, so a lost
  network holds such a turn 20 s at most.
- A read that fails refuses nothing, since GitHub failed there, and not the coordinator.
- Cost: such a list waits 0.5 to 0.7 s, over 6 reads of a container on 2027-01-02.
- Cost: a group that ended stays a sub-issue, so its line in a later list passes. So does the table
  of that issue, with its purposes and its projects.
- Cost: a group whose line links no issue passes `stop`, and `checkListDelegates` logs it. A link
  that spells the address of the issue otherwise reports, as one with `/` at its end.
- Cost: the number of that issue stands in `groups.nim` and in `COORDINATOR.md`. A test compares
  both.
- Verified by `suites/test_groups.nim`, over each set of two groups against each other set, and a
  stub of `gh`. `suites/test_hooks.nim` drives it through built koch.

[groups]: https://github.com/mraxilus/delegations/issues/2407

## Groups of the coordinator

**`stop` reads each message in which the coordinator gives what waits, as row 34 of #1525 asks.**
`checkGroupsWhole` reads the texts of a turn as one message above its sign-off, since a picture
between two blocks splits it (row 46). The checks of numbers, options, relayed cards and names read
them so too (`messageWhole`). So a link before the picture serves a number after it.

A heading of a place, a card or a block marks such a message. The heading gives the place in the
queue, a table numbers the acts, and a line gives an example of a reply. The delegate stands second
in the table, as in the table of the sign-off (row 45).

Each block and card stands under a heading with the number of its act. That heading also links the
delegate that the table gives for the act (row 44).

**A group comes only where the Architect asks for it (row 62).** Between two groups, news comes as
live updates. Under row 57, the merge of a group brought the next one, so messages ran ahead of the
person who reads them.

- `prompt` says so before the message is written, on each notice of the harness (`LINE_WOKEN`). It
  also says so where the Architect reports a merge and names no group (`LINE_UNASKED`).
- `stop` logs a group that a turn gave where a wake opened it (`checkGroupAsked`). A heading of a
  place shows a group, and so does its table of acts. The hook reads each text as it stands in the
  turn, so a later message of the Architect hides none.
- Choice: `stop` logs it, and refuses no turn for it. A refusal can ask only for an act that the
  turn lacks, and it takes back no message on screen. So the line of `prompt` is what prevents one.
- A wake of the timer of a picture goes on with the message before it. So the second part of a group
  that the Architect asked for passes.
- Cost: a group that the Architect asked for, and that comes at a later wake, is logged too. Of 7
  such groups on 2026-12-25 and 2026-12-26, each came at most 98 s after its request. For 2 of them,
  the events of the conversation show that no turn ended between.
- Cost: an answer that asks for no group opens a turn too, so `stop` passes a group in it. No list
  of words tells a request from a sentence that refuses one, so reading holds it.
- Cost: a wake whose text opens with no tag gets no such line, as a message of another conversation.
  Where that text holds the word `group`, `prompt` names `/groups` there.
- Verified by `suites/test_hooks.nim`, over what opened the turn: the Architect, a notice, another
  conversation, a compaction of the harness, and one of a mod. Its messages hold a group, an update,
  a sign-off and an example in a fence.

**The number of an act opens with the letter C, as `C58` (row 47).** The items of a delegate and the
issues have numbers too, so a bare number can name three things. The letter stands for coordinator,
since the Architect left its choice open. A number with no letter is a finding in a cell `#`, in a
heading and in the example of an answer (`actIn`, `isNamingActs`).

- Cost: a bare number in a sentence passes, so reading holds it there. A count in the example of an
  answer, as `2 of 3`, is a finding.
- Cost: a number that two acts take, a heading over an act with no block, and an act that only the
  example names each pass.
- A fact stands below the block or card of its act, with no heading. One with neither above it is a
  finding.

**`acts.nim` derives the number of each act from the tables that the coordinator gave before, as the
Architect ruled on #1525D30.** A new act takes the lowest free number above each number given that
day, in UTC. An open act keeps its number, also over midnight.

`prompt` prints the next ten numbers, the highest one of the day and each open act (`contextActs`).
So the coordinator copies a number and counts none. `stop` logs a new act with another number, an
open act that moved, and one number over two acts (`checkActsNumbered`).

- `COORDINATOR.md` and each message on this table say step, since the Architect asked what an act is
  (#1967). The code and this record keep act, because step is the next step of a sign-off there.
  Cost: two words for one thing, and the header of `acts.nim` says so too. A message to each role,
  as `LINE_OWED`, keeps act too.
- `stop` reports a table whose column still reads `Act`. `prompt` reads that column in a message
  before the change, so its numbers count.
- The number tells the act, since the coordinator copies it. A row with the number of an open act is
  that act, whatever its words, unless their links and names tell two acts apart. An act that moved
  is told by its verb and its links, or by its text where it holds neither. So two acts on one
  issue stay apart.
- The table of a sign-off lists each act that waits, so it closes each act that it leaves out.
- An act that the Architect puts off takes the lowest number from `C900` up that no open act holds
  (`NUMBER_OFF`). Row 63 of #1525 asks for it. So its number alone tells it, and it comes last in
  each table by number. It raises no count of the day, and once taken up again it counts as a new
  act. `prompt` prints three such numbers too.
- The number that an act leaves, as it finishes or moves, stays used until the day ends. So a
  number names one act in one day. A number from `C900` up is free at once, as row 63 has it. The
  table that frees one still holds it, since `prompt` passed it by.
- `stop` logs an act put off with another number, and one whose suffix `(put off)` stands beside a
  number of the day. Cost: an act from `C900` up with no suffix passes, since its number tells it.
- Cost: an act that is put off and whose verb or links change too stands twice in the line of
  `prompt`, until the next sign-off.
- Cost: a day of 900 new acts would run into that range, and nothing refuses it. The highest number
  in the messages of 2026-12-26 from 17:00 to 17:10 UTC is `C97`.
- Choice: both hooks read the whole transcript again, and no file holds a state. So a hook that
  never ran leaves no gap, and an edit by hand has nothing to break.
- Cost: `prompt` takes 0.21 to 0.28 s more over a transcript of 95 MB. `stop` parses that transcript
  already, in 4.2 to 5.0 s, and 4.3 to 4.7 s without the numbers. Both in a debug build on the
  container of 2026-12-24, three runs each, with 42 tables.
- Cost: an act that finished with no later sign-off counts as open, so a new act passes its number.
- Cost: no new number is judged on the first day of a conversation, since the hooks read no earlier
  thread. `prompt` says so on that day, and the handover gives the numbers (`COORDINATOR.md`, How
  many coordinators).
- Cost: a turn that opens before midnight and gives a new act after it draws a finding. So does a
  wrong number at its first stop alone, where `stop` refuses the turn and the message comes again.
- Cost: two acts on one issue that take one number pass, since their cells share its name.
- Verified by `suites/test_acts.nim`: the example of the ruling, each finding, and 200 random days
  in which each number copied from the rule passes it. Replayed over the four tables that the
  coordinator gave from 15:13 to 15:21 UTC on 2026-12-24: no finding, and `C70` as the next number.
  Verified by hand with the built `koch hook prompt` over them, on the branches `coordinator` and
  `curator/probe`: the line stands on the first alone.

Each card takes the check of a decision, and each block the check of a pull request. So a card out
of form goes back to its delegate, and not to the Architect.

- The check compares the table with the headings below it, both ways. A merge or a decision of the
  table needs its block or card, and each number below needs its act. Any other act needs neither.
- So a card whose heading names no decision, or stands in no bold, is a finding. Such a heading
  reads as no card, and its act then has none.
- An act that opens with `Merge` needs a block under its number, and one with `Decide` a card. Cost:
  two cards, or two blocks, under headings that stand swapped whole pass.
- An act that opens with a verb that asks for an answer, as `Say` or `Allow`, is a finding (row 48).
  So is a `Decide` that names no decision. The cell `You do` of the sign-off takes both checks too.
  Case as found: an act asked the Architect for leave to load a mod, and showed one answer alone.
- Costs: the list of those verbs is closed (`VERBS_ANSWER`), so a question behind another verb
  passes. A step of the hand behind a verb of the list reports, as `Allow the app in System
  Settings`, so it opens with another verb, as `Turn on`.
- Costs: the order of the acts is left to reading, since an act that the Architect put off comes
  last whatever its kind. Two messages in one read as one, so a part that one of them lacks passes.
- Cost: a message that one turn gives twice reads twice, so a finding of its first form stays.
- A block reads by its link, its state, its sentence and the header of its table. The run on its
  bold line, and each row, are left to reading.
- Verified by `suites/test_hooks.nim`, over each part taken out alone, and through `verdictStop`.

**`checkListDelegates` reads the list of delegates that the coordinator gives where no act waits, as
rows 53 and 54 of #1525 ask.** Any heading of `HEADINGS_LIST` marks such a message. The check reads
four things, and logs each finding:

- Each live thread stands above `## Inactive` or in it, and never in both. `parseTurn` reads the
  threads from the results of the tool that lists them, and of the tool that reads one. An archived
  thread drops out, and so does one whose title opens with no role of a delegate.
- The line of each group says what the group is for, in at most 25 words after its bold name.
- Each cell of time has its marker and its form, as the table in `COORDINATOR.md` pairs them.
- Each table is in order, and the groups follow the first row of each one.

The choices and the costs:

- A list with no read of the threads behind it is a finding, since the rule asks for a fresh read.
- Rejected: each result of the turn as a source of threads. A transcript of another delegate that
  the turn reads can quote a list of its own.
- Choice: `**Overdue**` stands right below `**Ready**`, since its time lies before each other one.
  The row names no place for it.
- Choice: `⏳ by 3 Jan` passes too. The row gives a date to a median on a later day, and a maximum on
  a later day needs one as much.
- Choice: a cell with a variation selector and one without it read the same, as in each other table
  of markers.
- Choice: a date names no year, so a month less than half a year ahead counts as later. So `3 Jan`
  stands after `27 Dec`. Cost: two dates half a year apart or more sort wrongly.
- Choice: a read of one thread is no list, so it counts only beside a list. Else a turn whose list
  is lost would hold the message to that thread alone.
- Cost: a list of threads so long that the harness saves it to a file gives none, so its message
  reports a missing read. The list of 18 threads held 9,591 characters on 2026-12-24.
- Cost: the hook never knows whether a cell is true, a median has passed or the list was due. It
  does not compare the line of a group with the line of the list before, and it reads no legend.
- Cost: these pass unread: a second table in one section, a heading in other words, and a time such
  as `99:99`.
- Verified by `suites/test_hooks.nim`. On 2026-12-24 at 21:20 UTC the coordinator gave such a list.
  It gives no finding of this check, over the 16 live threads that its read of 21:03 gave.

**`stop` refuses a list of delegates, and an answer to the Architect that posted, with no sign-off
below it (`checkSignoffOwed`, row 59).** The Architect had no sign-off from 2026-12-24 at 18:40 UTC
to 2026-12-25 at 12:28 UTC. Most turns gave an act or the list, and some recorded a ruling and left
out the sign-off that they owed. A sign-off is an act that the turn lacks, so the finding refuses
the turn, and does not go to the log.

- A turn answers the Architect where their message opened it, or entered it while it ran. It also
  does where its own timer woke it, and the turn before answered them (`calls_answer`).
- A sign-off serves its whole message, over a later call and a wake by its own timer (`is_signed`).
- A message that gives an act owes none, also below the list or after a post. A table of acts whose
  form is wrong gives acts too, since a fault of form goes to the log alone (`#1525D17 a`).
- A post whose call failed is no post.
- The refusal asks for the sign-off alone, with no working line (`owed`). That line below a sign-off
  stops the compaction (row 60). Rejected: the words for each other role, which allow that line.
- Choice: each post of an answer counts, and not a ruling alone, since no form marks a ruling. The
  rule asks for a sign-off below each answer.
- Cost: an answer that posted nothing passes, since the hook reads no meaning of a question. So does
  a wake that finds no delegate at work.
- Cost: a list or a post below the sign-off of its own message passes.
- Cost: a line `## Groups`, `## On their own` or `## Inactive` outside a fence counts as a list,
  also in text that the coordinator relays.
- Cost: the sign-off comes in the reply to the refusal, so it stands below a message with none.
- Verified by `suites/test_hooks.nim`, over what opened the turn, what it posted and what it gave.

## Transcripts

**`transcripts.nim` reads what a transcript says about subagents, by model turn.** It gives each
`Agent` call, each block of prediction or reflection, each report, and each item of thinking or
text, with its place (`toSubagents`). `hooks.nim` reads each turn through it, at `stop` and at
`agent`. The parse of blocks in knower reads the same types, and imports this module in place of
`hooks.nim`. So the parse keeps one direction: `hooks.nim` imports knower, and knower reads this
module (#1522). `curator/knower/PROVENANCE.md`, Blocks of subagents, gives what the parse holds.

- Choice: `parseTurn`, `Turn` and `Call` stay in `hooks.nim`. `parseTurn` reads the sign-offs and
  the rulings of a turn, and `Turn` holds each `Pick` of knower. So a move of either here would
  make this module import `hooks.nim` or knower, and Nim refuses that cycle. `Call` stays beside
  `Turn`, which holds its calls.
- Choice: the heading of a sign-off and the working line live here. A reflection counts above them
  alone in the last text of a turn. `hooks.nim` reads both here, so each stands once.
- `kindReportEntry` and `usesRejected` stand below. Their tests run through `checkBlocks`, so the
  suite of blocks of knower holds each.

**`kindReportEntry` reads each report of a subagent.** A report is a `user` entry whose `origin`
holds kind `peer`, a name and `handback` true. It is also an attachment `queued_command` whose
`origin` holds both, for a hand-back in a turn. Or it is a result of a call whose
`run_in_background` is false.

- A result with the status `async_launched` is a launch notice, and no report. A result whose
  `agentId` is the `from` of a later hand-back points at it, so the pair is one report. A hand-back
  of another subagent points at no result, and a result with no `agentId` at no hand-back.
- Verified by `curator/knower/tests/suites/test_blocks.nim`, which reads `checkBlocks`. It holds
  each shape and entry that is no report, a pair, and a hand-back of another subagent.

**An `Agent` call whose result has `is_error` and no `agentId` is skipped** (comment 7022770415). So
it takes no block, ends no turns that a later call looks back over, asks for no block, and its
result is no report. `usesRejected` reads it, and `toSubagents` drops the call before it
reads that entry as a report. A call that launched names its subagent, so it keeps its effect, also
with `is_error`. Cost: a call that starts a subagent and then fails with such a result is skipped
too.

- Assumed: the harness writes such a result only for a call that it rejects, so the call starts no
  subagent. Probe Q5 gives the shape. The copy of the transcript read on #962 holds no `Agent`
  result with `is_error`.
- Choice: `agentId` is read from `toolUseResult`, as for a report, and `is_error` from the item of
  the result, as `true` alone. A text, an empty id or no field names none.
- Verified by `curator/knower/tests/suites/test_blocks.nim`, which reads `checkBlocks`. It holds
  probe Q5 of the critic of D1 c, and each call type against each result. It holds a critic in the
  foreground, and a launch before a rejected call keeps its block.

**A model turn ends where the model stops**: at the last entry of a message, by `message.id`, whose
`stop_reason` is a string other than `tool_use`. The harness writes each item as an entry. An entry
with no id is its own message. Each entry after the last message stays in the turn.

- A `user` entry of text opens no model turn. The harness writes a skill body, a compaction summary
  and a restart notice that way, inside a turn whose model goes on. So the block checks read model
  turns, and each other check of `stop` reads the turn that `parseTurn` reads.
- An entry with no `stop_reason`, or with one that is no string, ends no turn. Assumed: a harness
  that streams writes no reason before its message ends, and the last entry still ends the turn.
- Verified by `suites/test_transcripts.nim`: a skill body after a call, each reason of a stop, and
  two entries of one message. It also holds an entry with no reason, and one whose reason is `null`.

**A block is a heading line `## Prediction` or `## Reflection`, stripped, in an `assistant` item of
type `text`, outside a fence.** It runs to a heading of level 1 or 2, a working line, or the end of
its item. A heading is `#` or `##` then a space, so `#962 holds` ends nothing. Fences of `fencedOut`
read over the joined text of an entry and stay blank in a block, so one over two items reads right.
Verified by `suites/test_transcripts.nim`: each end, a fence in a block or over two items, and each
heading that opens none. Cost: a heading in a tilde fence or indented code opens a block.

## Hooks on blocks

**`stop` and `agent` hold the blocks of subagents through the parse of knower.** `stop` calls
`checkBlocks` of `blocks.nim` at the end of each model turn, and `agent` calls `checkPredictions`
before each call of a subagent. `curator/knower/PROVENANCE.md`, Blocks of subagents, gives what
each holds, and this section gives the two hooks.

**`prompt` and `stop` read what each subagent used from its transcript, as #2203D1 a rules.**
`prompt` adds the figures beside the report as it arrives. `stop` passes them to `checkBlocks`. It
refuses a reflection whose tokens or cost lie too far from them. `curator/knower/PROVENANCE.md`
gives the count, its prices and the bound.

- Each hook reads only the files of the subagents that the report or the reflection names. So a stop
  with no reflection reads none.
- Verified by `suites/test_hooks.nim`, which runs koch over transcripts as the harness writes them.
  The test fails with either call taken away, tried on 2027-01-01.

**`agent` holds the rule of the prediction before the call runs (#1501).** A miss that `stop` finds
has already run, and its row stands in the log of claims. So `checkAgent` reads the transcript and
adds the call as the harness writes it, last in the current model turn. It adds none where an entry
holds the id of the call already. Then `checkPredictions` reports that call alone. Its help names a
short background timer, then the block as the last message of the turn, then the call again.

`usesRejected` drops the refused call at stop, so the block that ends its turn serves the next call.

- The curator chose so alone, as fact #1501D1, since the change moves a refusal earlier and adds
  no rule. `GUIDE.md` stays as it is. The refusal names the way out, and a sentence in the guide
  would re-stamp each project.
- Verified by hand on 2026-12-18, in Claude Code 2.1.352, in scratch projects whose hook on `Agent`
  saved its input and the transcript. The input held `tool_use_id`, and the transcript held no
  entry of the call. A call that the hook refused got a result entry of its own, with `is_error`
  and no `agentId`.
- A miss passes the hook in three cases, and `stop` still holds each one after it ran. They are a
  call with no id, a transcript that koch cannot read, and the second of two calls of one message.
  In the probe, the hook of each of two such calls read neither call.
- Cost: the hook reads the whole transcript at each call of a subagent, as `stop` reads it at each
  stop. Measured on 2026-12-18, on the container of the curator (4 cores), with koch built at
  `beb9effc1`. Over 3 runs it took 9.3 to 9.9 s on a transcript of 286 MB and 101,032 lines.
  On a transcript of 3 lines it took 8 ms.
- Rejected: a read of the tail of the transcript alone. It would be a second reader beside
  `toSubagents`, and the two would drift (Article II.1).
- Cost: text or thinking of the message of the call adds no hint before the call, since the
  harness has not written it yet (assumed). The refusal holds still.
- Verified by `suites/test_hooks.nim`. Before the call, the finding of each of 90 layouts is the
  finding of `stop` after it, and 28 of them refuse. Half of them carry an id in each message, as
  the harness writes them, since a turn ends by id. The suite also holds a call that the transcript
  holds already, and a call with no id. It holds a refused call in the shape of the probe too.
- Each of six mutations turns that test red. Three of them add no call, add the call always, or
  give it the id of the last message. Three drop the filter by id, the help, or the guard on an
  empty id.
- Verified by hand on 2026-12-18, by fake inputs to koch built at `beb9effc1`. With no block it
  exits 2 and prints the help. A block, a type that no template names, a transcript that it cannot
  read and no id each exit 0. No suite drives event `agent` of koch to `checkAgent`, so that call
  holds by hand alone.

**The block findings take a part of their own in the refusal, after the closing line and the
queue.** Each thing that it asks for is new text, so it asks for no diff. It asks that the reply
name each missing prediction as a miss, with no block (comment 6979936148). It asks for each
missing reflection now, and each part refused again. Verified by `suites/test_hooks.nim`.

**A reply to a refusal passes unread, as the stop branch of `koch.nim` reads `stop_hook_active`.**
So the hook never holds a call, a report or a reflection in it (`D4 a` of comment 7016134603). The
next stop holds only its own turn. No suite runs event `stop` of koch, so a run by hand verified
this, which `Pruned` holds. A `builder` with no block in a reply passes, as does the next stop.

**Each refusal asks for the acts that the delegate still owes, before its reply (`LINE_OWED`).** A
refusal that asks for one line can read as the end of the work, and that reply ends the turn. One
delegate replied so with a push undone, and stood idle until a person asked (#1630).

- Verified by `suites/test_hooks.nim`, in the refusal of each act that `stop` asks for.
- Rejected: a refusal of a working line with no wake in sight. The input of the hook lists the
  background tasks, and never a run on GitHub that an earlier turn started. One transcript of the
  curator holds 136 turns that close with such a line, up to 2026-12-24 11:45 UTC. The check would
  refuse 6 of them, each waiting on such a run, and none stood idle. A script listed the turns with
  no wake. A review read by hand each turn that the script passed on a stopped task.

## Skills

**A skill holds the moment of an act, and points at the section of the charter that binds the act.**
Claude Code loads `.claude/skills/<name>/SKILL.md` when a person types `/<name>`, or when the model
judges that the description of the skill fits the turn. A rule that holds by reading alone then
reaches the delegate at the moment that it applies. Each step lives in one place, as the Architect
ruled on #870. So a skill keeps its moment, its pointers, and only the steps that no section holds.

| Skill | Moment | Steps that no section holds |
| --- | --- | --- |
| `explain` | The Architect asks for the reasons of a decision | None |
| `rule` | The Architect rules | One comment for each item |
| `triage` | The Architect asks for status or duties | Merge order, proven by `koch merges` |
| `sync` | Drift, or a conflict with `main` | A Rules row in conflict takes either side |
| `sign-off` | The turn stops | None |
| `propose-term` | A concept needs a word | None |
| `merged` | A pull request merged | Its worktree and branch removed |
| `record` | A design changes | The diff goes to a `reviewer` |
| `enact` | A new check reddens a project | None |
| `steward` | The harness drives a pull request | None |
| `move` | A project takes a new folder or domain | None |
| `refresh` | The Architect asks to read the charter again | A line that names each file read |
| `groups` | The Architect asks the coordinator for a group | None |
| `poll` | A wait can end with no wake | None |
| `correct` | The Architect corrects a process | One comment for each issue |
| `handover` | A contributor delegate goes idle | Request on its issue, archive before next brief |
| `hold` | Little of the usage of the week is left | None |

**A hook that sees the moment of a skill names the skill, as the Architect ruled on D2 of
#870.** A description leaves the model to notice the moment, and the hook sees it. The line
is a hint, and it refuses nothing.

- `prompt` reads each message of the Architect. A name of a decision, as `#1138D2`, `38D2` or `D2`,
  or one option letter alone, names `rule`. A word of status, duty or merge order names `triage`,
  and `merged` names `merged`. The words `reread`, `re-read` and `refresh` name `refresh`, and so
  do `read` and `again` in one message. A notice of the harness opens with a tag, as the end of a
  background task does. It takes no line, since the Architect asked nothing in it.
- For the coordinator, `prompt` names `/triage all` in place of `triage`, and `groups` for a word
  of a group (Hooks of the coordinator).
- `stop` names `sign-off` where it refuses a message that holds a sign-off.
- `start` names `sync` in its drift line, and `triage` under the checklist.
- `edit` names `propose-term` after a write to a glossary, and `record` after a write to a record.
- The drift finding names `sync`, and the finding of an acronym names `propose-term`.
- koch names `enact` in the heading of the findings that it holds.
- Rejected: a word of `prompt` for `move`. The words `move` and `rename` name many acts that move
  no project, as the move of a lock or of a stamp. So the hint would misfire.
- Verified by `suites/test_hooks.nim`, `suites/test_base.nim` and `suites/test_names.nim`.

- Rejected: the word `decide` for `explain`, which a delegate reads as a request to decide.
- Rejected: a skill that copies the steps of its section. The copy drifts, since Copies catches
  only a paragraph written twice, word for word.
- Rejected: `queue` for `triage`, since the glossary gives that word to the open issues of one
  role. `status` is a command of Claude Code itself.
- Rejected: `duties` as a skill apart, which would read the same queue as `triage`.
- Cost: a skill is no governing path, so a change to it re-stamps no Rules row. Reading holds
  each skill to the section that it points at.
- Cost: Claude Code ignores a key of the front matter that its documentation does not list, as
  it ignores `invokeAs` of `steward`.
- Cost: `prompt` runs before each message of the Architect, so each costs one run of the hook.
- The keys of the front matter are those that the Skills page of Claude Code listed on 2026-11-11.
- Verified by hand in Claude Code at `main`, 2026-11-11: it listed `explain` among its skills,
  with its description and its moment.

**`stop` refuses a turn of `refresh` where a file lacks a whole read (`GUIDE.md`, Output
contract).** Delegates that the Architect asked to read the charter again read a diff of it. The
files are each root file that the port distils, and the file of the role (`namesRefresh`). Calls
of Read that did not fail cover each line of one copy. A call with no offset starts at line 1, and
one with no limit reads 2,000 lines, as the description of Read says (assumed).

- The skill and its reads count from the last message of the Architect. The body of a skill, a
  notice and the feedback of a hook each open a turn.
- The body of a skill is an entry of type `user` that opens with its folder, typed or called.
  Verified by hand in transcripts of Claude Code 2.1.332 and 2.1.341, 2026-12-10.
- A copy in another checkout counts only where its text is that of the root (`copiesRefresh`).
- Rejected: a diff, a search, a summary, or the import of `CLAUDE.md`, which leave out text or leave
  it far back. Rejected: the name `reread`, which a model that saves context reads as a read of a
  diff. The description of `sync` opens with the merge, so a request to read again matches no diff.
- Cost: the hook never sees that a line was taken in, and a read before a compaction counts. The
  branch `coordinator` names the file of the coordinator, `COORDINATOR.md`. `prompt` also names
  `refresh` on a message that only talks of a reread.
- Verified by `suites/test_hooks.nim`: parts, a gap, the default limit, copies, roles, loads and
  the window. An enumeration holds each list of up to 3 reads of a file of 4 lines.

## Mods

**A delegate compacts right after a sign-off, once its last response read 400,000 tokens or more**
(row 33 of #1525). Automatic compaction starts wherever the window fills, so it can drop the state
of work that is half done. After a sign-off, the issues and the pull requests hold that state. The
mod `.claude/mods/compact-after-sign-off/` does this, since no documented result of a hook in
`.claude/settings.json` starts a compaction.

- It compacts only where the turn ended by itself, its last mark is a sign-off, and no work runs in
  the background. A working line after the sign-off wins, and a mark inside a fence counts for
  nothing.
- It runs the command `/compact` once the delegate is idle. The engine has a direct call too,
  `$.session.compact`, but refuses it in a headless run, as each delegate in the cloud is (Claude
  Code 2.1.354).
- A message that arrives as the turn ends can start its turn before that command. The mod then
  drops the command, and the next sign-off asks again. It drops no command of a person or of
  another mod. A message that arrives during a compaction gets its answer after it.
- A notice keeps the sign-off, where its turn ends with neither mark and leaves no work running.
  GitHub reports a pull request that goes ready within a second, so the notice of that act starts a
  turn right after the sign-off (#1655). Each other prompt clears the sign-off, as does a message
  that waited.
- A notice is the end of a background command or a subagent, or an event of GitHub alone. The mod
  reads it from the origin `task-notification` and from its text (`PATTERNS_NOTICE`). The origin
  alone is too wide. In the transcript of one delegate, read on 2026-12-24, 123 turns came from the
  queue of the cloud, each with that origin. Of these, 81 held events of GitHub alone. The other 42
  held a message of another delegate or a scheduled task, and each of those asks for an answer.
- Cost: the text belongs to the engine. Where a release changes it, a notice clears the sign-off,
  and the next sign-off asks again.
- Cost: a comment of a person on a pull request is an event of GitHub too. So the mod can compact
  right after the turn that reads it.
- Rejected: a sign-off that stands through any turn with neither mark. The delegate would then
  compact right after it answers a question of the Architect.
- A mod that fails or does not load changes nothing, so automatic compaction stays as the backstop.
  Claude Code runs the code of a mod only where a flag of its own reads on, as each debug log says.
- Each hook of the mod passes its event on, since the hooks of `.claude/settings.json` run beneath
  it. A mod that keeps the event of the end of a turn switches the stop hook of koch off.
- A delegate loads the mod only where the variable `CLAUDE_CODE_PLUGIN_DIRS` names its folder.
  Rejected: a folder under `.claude/skills/`, which needs no variable. Claude Code loads one only in
  a workspace that a person trusted, and a delegate in the cloud starts with no such trust.
- Cost: the variable belongs to the cloud environment and not to this repository. So a delegate
  elsewhere compacts automatically alone.
- A command whose description opens with `Watch for merges` counts as no work, since it only reads
  and leaves nothing half done (row 60 of #1525). The watch of the coordinator on merges never ends,
  so it stopped each compaction. A subagent counts as work, whatever its description.
- Rejected: each background command as no work. The end of a check brings its result to the delegate
  that started it, and a summary can drop what that delegate needs then.
- Rejected: `Watch for` alone. Each role loads the mod, and a curator can name its wait for a check
  so, as `Watch for run 890`. The words `for merges` name a wait of the coordinator alone.
- So does a command whose description opens with `Wake for next item`. It is the timer that a
  delegate starts before the sign-off of a ready pull request (Sign-off). The context compacts
  before the next item, and the timer still wakes the delegate.
- Cost: the words are those of the delegate, so nothing holds that such a command only reads. Any
  other command that never ends still stops each compaction.
- Cost: a reply to a sign-off reaches a delegate that holds only its summary. So each decision must
  stand whole on its issue.
- `koch check` asks the engine for its verdict only on a branch that changes a mod. A release of the
  engine arrives with no commit here, and must not turn `main` red.
- Cost: no check holds the types of a mod. The engine writes them outside the tree, so a delegate
  runs `tsc` by hand, with the flags of CONTRIBUTOR.md. It found none wrong on 2026-12-24.
- Verified by `suites/test_mods.nim`, which runs the tests of the mod. On 2026-12-22, each of 24
  faults planted in the mod failed one of them. So did 18 of the 22 wrong versions that its review
  wrote. Three of the other four change nothing that a delegate sees, and one is an error of type.
  On 2026-12-24, 17 of 21 wrong versions of the rule of notices failed a test. The other four change
  nothing that a delegate sees.
- Verified by hand on 2026-12-24, in headless runs of Claude Code 2.1.358 with the size at 1,000
  tokens. A background command ended while the turn of the sign-off ran, and its notice started the
  next turn. That turn ended with neither mark, and the mod compacted from 26,502 to 7,174 tokens.
  It compacted too where the command ended after the sign-off, and the mod before this rule did not.
  Neither a working line in that turn nor a message that waited let it compact.
- Unverified: the same with an event of GitHub in a live run. The tests of the mod hold its text, as
  the transcript of a delegate gives it.
- Verified by hand on 2026-12-25, in headless runs of Claude Code 2.1.358 with the size at 1,000
  tokens. Beside `Watch for merges of last message`, the mod compacted from 25,857 to 7,285 tokens.
  The end of that watch woke the delegate 33 s later, and it answered as asked before. Beside
  `Watch for the end of koch check`, it compacted nothing. Neither did the mod before this rule,
  beside the watch.
- Verified by hand on 2026-12-25, in two such runs. Beside `Wake for next item`, the mod compacted
  from 25,788 to 7,278 tokens, and the timer woke the delegate 33 s later. Beside
  `Wake for the end of the run`, it compacted nothing.
- Verified by hand on 2026-12-22, in 23 headless runs of Claude Code 2.1.354 with the size at 1,000
  tokens. A context of 39,000 tokens compacted to about 7,600 in 3.4 to 5.3 s, and the start hook
  ran after each. None compacted below the size, after a working line, or after a stop by hand. Nor
  did one beside a background command or a subagent. In four of nine runs whose message came as the
  turn ended, the mod dropped its command. A broken mod, and a variable that names no folder,
  changed nothing, and automatic compaction still ran with the broken one.
- Verified in a new cloud run on Haiku, 2026-12-22, at `26264058`: from 113,593 to 13,954 tokens in
  11.6 s. A message during it got its answer, and a scheduled message still woke the delegate.
- Verified in the trial of one delegate, 2026-12-24, by its own report (#1655): two sign-offs past
  586,000 tokens compacted to about 35,000.
- Unverified: a turn that an error ends, which the tests of the mod hold, and an event of a pull
  request after a compaction.

## Watching main

**A red `main` opens its own issue, because a duty to remember to look fails in silence.**
`watch.yml` reads each finished run of `check`, `head`, `ledger`, `nim` and `npm` on `main`. It
opens an issue labelled `curator` when the run fails or is stopped. That issue lands in the queue
that CURATOR.md asks every delegate to read first, so no new rule exists.

- A run is red unless it concluded `success` or `skipped`. GitHub cancels a job that passes its
  limit of time, and its run can read `cancelled` too. Run 51070587340 did so on 2026-12-22, once
  its `drive` passed 30 min, although its gate read `failure`.
- Cost: a run that somebody cancels opens an issue too. No such run of the five workflows stood on
  `main` on 2026-12-28.

It is a separate workflow, because a run cannot watch its own outcome. `workflow_run` fires only
from the copy on the default branch, so `workflow_dispatch` drives it from a branch, at a named run.

There is one issue for each workflow rather than one for each red run. A watcher that opened an
issue for each run trains its reader to skim, which is the failure it exists to prevent. The marker
in the body is what makes a later red comment on the first. Open issues are read directly rather
than searched, because a cold search index would produce exactly the duplicate being avoided.

**Only a red run of `main` itself is reported, and two of them never race.**

- `branches: [main]` matches the head branch of the run. A pull request from the `main` of a
  fork carries that name as well. So the job also asks that the run did not come from
  `pull_request`. Rejected: the branch filter alone, which lets a red fork run open a false
  issue with `issues: write`.
- The job carries a `concurrency` group named after the workflow that it reads, and it never
  cancels in progress. Two red runs of one workflow that finish together could each list the
  open issues, find none, and open two. The group sits on the job rather than on the workflow,
  so that only red runs queue in it. A group on the workflow would let a green completion
  replace a red one that still waits.
- Cost: a third red run that arrives while a second waits replaces it, so the issue gains no comment
  for the second. A retry holds the group up to 90 s longer, so such a loss grows more likely.
- Unverified on the runner: the guard on `pull_request` and the group, which act from `main` alone.

**The step tries its whole report up to three times, 30 s and then 60 s apart (#1401).** A GitHub
error on 2026-11-25 lost the report of a red run. A retry reads the open issues again, so an issue
that a failed try opened takes a comment. Rejected: a retry of each call, which opens a second issue
where a create lands and still fails. Cost: that call repeats, so a comment can land twice, and an
error that lasts fails the job 90 s later. Verified by `suites/test_workflows.nim`, with a fake `gh`
that fails once at each call, but not yet on the runner.

**A rule leaves the list of what no check can reach when it turns on a fact that something
already writes down.** The conclusion of a run is such a fact, so `watch.yml` holds it. The
agreement of a glossary term is not. CURATOR.md states that test.

**A `permissions` block is the whole grant, and never an addition to the default.** A scope
left out of it is set to `none`, and not left alone. A block without `actions: read` gets
`Resource not accessible by integration (HTTP 403)` on its first read of a run. The job log
then lists `Contents: read, Issues: write, Metadata: read`, and no Actions. That 403 comes from
the block alone, and not from a repository setting.

`workflows.nim` reports a scope that the steps of a workflow demonstrably use and that its own
block omits, over every file under `.github/workflows/`. It is narrow on purpose. It reads what
steps call, rather than what they might. A workflow that declares no block is left alone,
because to take the default of the repository is somebody's decision rather than drift. Cost:
the marks are text, so a step that reaches the same endpoint by another spelling goes unseen.
That is a floor rather than a ceiling, and the module says so.

The marks of `gh` read only the lines that run, since a comment and a `uses:` line call nothing. So
a local action is no call to the Actions API. Checkout stands on `uses:`, so its mark reads it all.

A workflow may hand `gh` a token other than the run token, a stored secret or one minted in a step.
That token reaches by its own grant, which no block sets, so the `gh` marks are skipped and a
checkout still wants `contents`. The `draft` workflow is the case: GitHub refuses
`convertPullRequestToDraft` to the token of a run and to a fine-grained token, so a classic token
converts. The marks are text here too: `GH_TOKEN: ${{` and the two spellings of the run token.

**The weekly window is named twice, as the cron of `check.yml` and as `DAYS_RECENT`.** So a
workflow that passes `--recent` runs on a cron whose interval is that constant. The interval is
read for two shapes alone, one weekday and every day. Any other shape reads as zero and fails, so
a new shape is taught to `daysCron` first.

- Verified by `suites/test_workflows.nim`. Verified by breaking it on purpose: delete
  `actions: read` from `watch.yml`, and `koch check-files` reports it by name and by what was
  granted. Restore it, and 0 findings return.
- Verified on the runner, 2026-09-09: dispatched at a real red run of `main`, it opened one issue
  that named the run and each failed job. At a second, it commented on that issue instead.
- In the same check, the guard skipped each run that a green completion of `check` started.
- Verified on the runner, 2026-09-26 to 2026-12-07: 15 `workflow_run` firings reported 13 red runs.

**Each weekly workflow runs on Wednesday, as the Architect asked, and `checkWeekday` holds each to
it.** The usage of the delegates resets each Thursday at 09:00 UTC. So a run of Wednesday morning
gives results that are hours old to a delegate that starts after the reset. GitHub starts these runs
late, by 6.1 to 19.2 hours over 24 runs, 2026-09-07 to 2026-12-21. After the longest delay, a run
still ends before 02:00 UTC on Thursday.

- Verified by `suites/test_workflows.nim` and `suites/test_overseer.nim`. They fail on each of
  15 faults put into the check on purpose, 2026-12-24.
- Rejected: a test that asks the three workflows for one common day. It passes where all three move
  to a wrong day, and it gives no reason for the day.
- Cost: a day that is not the digit `3` fails, `WED` and `03` among them.
- Cost: a schedule in another form than five plain fields on one line goes unread, as does a list or
  a range of days.
- Cost: the hour goes unread. A run set after 13:00 UTC on Wednesday can end after the reset. So can
  a run at 06:00 with a delay of more than 26 hours.

## Continuous integration

**`check.yml` runs a fixed set of jobs, and a gate stands for the ones whose names vary.** Each job
carries the name of the koch subcommand that it runs, so a red job names the command to run locally.

`list-projects` emits the matrices, `check-files` runs the static pass, and `check-package` builds
each project beside the rest. `test` is one matrix job for each listed project, on its own pin.
`drive` is a second matrix over the subset that carries that subcommand, and `check-types` is one
plain job on the compiler of koch. `check-scope`, `check-commits` and `check-drift` run only on pull
requests, with full history. `summarize` is a gate that reads the rest.

The gate exists because matrix job names vary with the change, and can never be required checks. The
required checks are `summarize`, `check-scope`, `check-commits` and `check-role` (CURATOR.md,
"Repository settings the Architect applies"). Every job added to `check.yml` is named in the `needs`
of the gate, or it is a required check by name. `check-scope` and `check-commits` take the second
way.

A job that is neither in `needs` nor required by its name is a red check that cannot block a merge.
Nobody sees that mistake afterwards, so `checkGate` reports each way that a failed job could pass:

- a job that the gate does not wait for, or whose verdict it never reads;
- a gate that lacks one of the lines by which it fails, as `if: always()`. Without that line, GitHub
  skips the gate once a needed job fails, and a skipped check counts as passed;
- a job that continues on error;
- a `check.yml` in which the check reads no gate, so that a layout it misreads is no silence.

It holds the lines of the gate as they are written, so a gate worded otherwise asks for a change of
the check. `suites/test_workflows.nim` holds each case.

- Cost: a rename of a required check makes the Architect reconfigure branch protection in the
  same step. The names follow the subcommands anyway, because a job named after its subcommand tells
  a newcomer what to run. Rejected: a computation of the matrix in shell, which is untested glue
  where koch is tested.
- Branch names and the event kind reach koch through the environment, and are never
  interpolated into the script. Nim installs under the temp directory of the runner, and never
  the workspace, and `.gitignore` lists `.nim_runtime/`.
- Rejected: a toolchain inside the checkout. The audit reads untracked files, so it reads that
  toolchain as source, with a finding on each file that breaks a rule.
- `check.yml` declares `permissions: contents: read`, because checkout is the only use of the token
  and nothing in it writes. The caches take their own runtime token, and no step calls `gh`. Cost: a
  step that later reaches the API needs its scope named, which `workflows.nim` reports for the steps
  that it can read. Verified on the runner for each job: in run 50147958754 of 2026-12-17, and
  `drive` in run 50183726086 the same day.
- Verified on the runner, recorded 2026-09-08: a record-only change emits `[]`, `test` is
  skipped, and the gate passes on a skipped dependency. The gate passes on `skipped`, and fails
  on `failure` or `cancelled`.

**Each job of each workflow names its limit of time, and `checkLimits` reports one that names
none.** GitHub stops a job without a limit after 6 hours, and the pull request waits so long.

- The mirror of system packages held one job so on 2026-12-27 (System packages).
- A job whose middle run ends within one minute takes 10 min. The slowest run of such a job took
  314 s, on 2026-12-28, and `actions/checkout` stood still for most of it. A longer job names its
  slowest run beside its limit.
- A job that passes its limit reads `cancelled`, so the gate fails, and `watch.yml` reports it on
  `main` (Watching main).
- Cost: a job that grows past its limit stops, and its pull request waits until somebody raises it.
  The drive of `contributor/ronri/pga_visualiser` comes nearest. It took 1594 s once, of 45 min.
- Cost: `checkout` has no limit of its own, so a stall there can take the whole 10 min.
- Verified by `suites/test_workflows.nim`. A workflow whose jobs the check cannot read is a finding.

**`check-schemas` holds each folder of schemas that the change touched.** It runs on pull requests
and on pushes to `main`, each against its own base. The weekly run skips it, because that run names
no base. `koch` fetches `buf` only where a folder needs it. The gate reads its verdict.

**`test-windows` runs the suites of knoller and crier on Windows, whenever `list-projects` names
knoller or crier.** Knoller runs on Windows and koch does not, and knoller prints through crier. So
the job compiles and runs each suite file itself, with the options of its testament header, on the
pin of `curator/overseer`. The gate reads its verdict, and a run that names neither skips it.

- Rejected: `koch test` on Windows, which would port koch as well, where knoller alone runs there.
- Cost: the job runs no `koch check-files`, so a rule of the static pass is held on Linux alone.

**`build-windows` builds the program of a project for Windows on Linux, and `drive-windows` runs it
on `windows-latest`** (#1969). A project gains both by the subcommand `system-windows` of its build
script, as it gains `drive` by that subcommand. `GUIDE.md`, How to run programs on Windows, says
what a project writes.

- **A person gets this very program,** so the run tests it. The action also refuses a program that
  asks for a library which neither its folder nor Windows holds. The folder of Mesa would else give
  that library here, as `libstdc++-6.dll`. Rejected: a build on Windows itself,
  which tests another program. Rejected: Wine on the runner. Its packages and the compiler take
  1.1 GB, and Wine has its own dialogs, registry and driver.
- **Windows Server 2025 gives a program a desktop,** of 1024 by 768 pixels. Windows alone gives the
  calls of OpenGL 1.1, so the window of `contributor/ronri/pga_visualiser` stops at
  `glCreateShader`. With `opengl32.dll` of Mesa 26.3.3 beside it, each of its 26 runs passed.
  Verified on the runner by runs 52262501227 and 52265212222, 2026-12-28.
- **Mesa comes from MSYS2,** whose `pacman` stands on the runner and checks a signature. Cost: its
  version moves by itself, as that of a package of Ubuntu does.
- The two subcommands of packages stand apart, since the cross compiler weighs 450 MB and no other
  job of the project needs it.
- Cost: two jobs more for a change of such a project, of about 4 min each. Its drive takes longer,
  so a delegate waits no longer.
- Cost: no run sees the driver of a real card, a dialog for a file, or a screen of another scale.
- Cost: `koch check` runs neither job, so only the runner shows their result.
- Cost: where the build of one project fails, GitHub skips the runs of each other one.
- Verified by `suites/test_plan.nim` for the packages and the selection of a project.
- Verified on the runner by run 52267979433, 2026-12-28. It refused a program that asks for
  `libstdc++-6.dll`. A run that never ends stopped at its limit of 40 s, and the two runs beside it
  passed.

**`nim r koch test --all` runs every project, each on its own compiler.** Every subcommand that
takes projects reads the one named, else `--recent`, else `--all`, else what a change touches. So
one rule serves `test`, `drive`, `head`, `fix`, `check-types`, `fetch-deps` and `list-projects`.
`check` stays scoped to what a change touches. Cost: to check everything locally is two commands,
`check-files` and `test --all`, rather than one.

- Rejected: one subcommand for the static pass and every suite on the compiler that `PATH` holds. It
  fails whenever the pins differ.

**`nim r koch check` is the local form of the jobs.** It fetches `origin/main`, then runs every
`check-` subcommand but `check-role`, then `test` and `drive`, in one process. The static checks
come first: the whole-tree pass, scope, commits, drift and schemas. A finding among them stops the
run, except one that duty 3 holds apart. Then come the build of each project beside the rest, the
type check, the restores and suites of the planned projects, and the driven checks. Every pull
request passes it before somebody opens it, and the runner confirms it.

A clean branch that lacks `origin/main` is judged in the second tree, by the koch of its merge
with the base. The runner judges the merge ref so too (Merge with base). Drift runs first, on
the checkout itself.

- The static checks come first because they are cheap next to the jobs that compile and test
  (Figures). A finding among them sends the branch back before those run. Cost: a failure of a
  suite shows only after the static pass is clean.
- Cost: one network fetch for each run, accepted so that the base is the one CI will use.
- Cost: a branch whose change spans projects on several pins needs each pinned compiler, which
  resolution provides. A driven project also needs npm, a browser and its declared packages,
  which resolution does not provide.
- `runJobsCi` resolves the pins once, restores once, runs the suites, and then drives the
  projects that carry driven checks. A failed restore stops the driving alone.
- Rejected: a restore in each of `runJobs` and `runJobsDriven`. The second restore is Atlas
  confirming that nothing moved, which is seconds for each project in each run.

Traps of the merge process:

- **A re-run reuses its original merge commit and workflow file**, so a fix on `main` reaches
  an open pull request only through a new head. Merge `main` into the branch, never re-run and hope.
- **Two stamped changes in flight produce a third stamp that neither one carries.** Each
  re-stamps every project against its own `CONTRIBUTOR.md`. Git merges their edits cleanly
  where they touch different sections, but the merged document digests to a value that matches
  neither. So whichever merged second would leave `main` red on every project. The cure is to
  stack rather than discover. Merge the earlier branch into the later, run
  `nim r koch stamp --write` on the merged rules, and fix the merge order.

## The checker checks itself

**The checker is held to the rules it holds everything else to.** It checks every project, and
nothing else checks it. `checker.nim` makes each of these a rule, so the next case is caught by
the runner rather than by a curator who reads.

- **Dead export**: a routine exported from a check module that no other module and no suite
  names. STYLE.md §5 puts `*` on an intentional export alone, and a routine that only its own
  module calls is not one. A suite counts as a caller, because the pure rules here are covered
  by calls from their suites. Mentions are counted as identifier runs rather than as
  whitespace words, because `tree.auditTree` is a call exactly as `auditTree(tree)` is.
- Each source is counted once, and every export reads those counts. Rejected: a scan of every
  source for each export. Inside koch on 2026-09-24, the static pass took 1.82 s to 1.97 s with
  it, and 0.98 s to 1.15 s with one read.
- A routine opens with any keyword of a routine, `method` among them (`ROUTINES`). Verified by
  `suites/test_checker.nim`: an exported routine of each keyword reads, and its `*` drops where
  its own module calls it.
- A line that opens inside a multi-line string literal is data, and declares no routine. A module
  may quote Nim source in such a literal, and a collector that reads lines alone takes that source
  for routines. `linesQuoted` marks such lines from the tokens of knoller, for the collector and for
  the fixer of dead exports. Verified by `suites/test_checker.nim`, for each keyword.
- **Missing suite**: a check module without `tests/suites/test_<module>.nim`.
- **Subcommand mismatch**: one set named three times. The names are the subcommands that koch
  dispatches, the subcommands that its usage lists, and the rows of the checks table in CURATOR.md.
  Usage lists one subcommand to a line under `Subcommands:`, subcommand first, so the read takes the
  first word of each indented line.
- Subcommands are read from the command dispatch alone, bounded between `case options.command` and
  its `else`. The option parser cases over labels a few lines above. Without that bound,
  `root`, `all`, `branch` and `recent` would read as subcommands. Cost: only the first label of a
  branch counts, so a second label on the same line is a subcommand that no rule sees.
- **Option mismatch**: one set named twice. The names are the options that koch parses, and the
  `--` options that its usage text prints. Options are read from the one-line branches under
  `case key`, and the read stops at the first line that is not a branch. Usage is read from
  its mark to the close of the string, so header prose that names an option is not usage.
  Cost: a branch of the option parser that spans two lines hides the option under it.
- **Stale mention**: `koch <subcommand>` written as a command, where koch dispatches no such
  subcommand. A command is `nim r koch <subcommand>`, `./koch <subcommand>`, or a code span that
  opens with `koch <subcommand>`, so prose that names koch itself passes. Contributor code is not
  read, because a curator cannot write it, and its records are. A rename of a subcommand is complete
  when the static pass is clean.
- Rejected: a count of whitespace words, which reports a live routine as dead. Rejected: a
  flag on an export that only tests use, which is how every pure rule here is covered, and
  would need an exemption list.
- Rejected: a warning rather than a finding, because a warning that nobody must act on is read by
  nobody. Rejected: one suite for each module in contributor projects, which group tests by subject.
- Costs: a routine named in a comment is not dead, so prose that mentions a retired routine
  hides it. That is paid to keep the rule free of false findings. An exported operator is
  skipped, because it is spelled at call sites rather than named. The other columns of the
  table stay prose that no check reads.
- Verified by `suites/test_checker.nim`, and driven. A routine that nothing calls, or that its own
  module alone calls, is one finding that names it. One that a suite alone names takes none.
- Verified by `suites/test_checker.nim` for the three statements of the subcommand set. A row
  deleted from the checks table is one finding that names the missing subcommand. A subcommand
  dropped from the usage list is one finding that names what usage lists. An option parsed and not
  printed, or printed and not parsed, is one finding on `koch.nim`. A mention of a subcommand that
  koch does not dispatch is one finding at its line, in each of the three command forms.

**No copy of the module graph is written.** The `import` line of each module is the graph, and
a hand-written copy drifts from it. So `overseer.nim` names no module order.

## Figures

Warm means that koch and the test binaries were already compiled. For a compile, warm means that its
nimcache held an earlier build.

**What a delegate waits for, with the slowest time first (Article VII.13).** The built koch ran by
hand on 2026-12-28, at `77bcb8e30`, on a container of four cores at 2.30 GHz with no other work.

| Run | Slowest | Middle | Runs |
| --- | ---: | ---: | ---: |
| `koch hook path`, before a write inside the repository | 13.2 ms | 10.2 ms | 400 |
| `koch hook path`, before a write outside it | 8.1 ms | 5.7 ms | 400 |
| `koch check-files`, whole tree | 4.59 s | 4.02 s | 15 |

Each other figure of these two commands compares two builds, so it gives no slowest time
(`GUIDE.md`, How far some rules reach). It is a mean of runs, or the time of each run.

**The static pass takes 10 to 13 s on four cores, about a third of what it took on one.** The
checks that read one file at a time took 28 of its 31 s. So `checkFile` runs them for each file as
one job of `mapParallel` of knoller, and the checks that join files stay on one core (#1953).

- The runs alternated with a build of its parent, over one tree, on 2026-12-27. At `0856890b3` they
  took 10.1, 10.1, 12.8 and 11.5 s. The parent took 31.6 and 39.2 s. They ran with Nim 2.4.4 on a
  container of four cores, timed with `date +%s.%N`.
- Both builds give the same findings in the same order, by hand, over a tree with faults planted in
  every seventh file. That run compared what `auditTree` gives, since `koch check-files` sorts what
  it prints. `suites/test_overseer.nim` holds the order of parts and of files over its fixture
  tree.
- No file is at fault. `checkProse` takes 14 s of the 31, at 0.2 to 0.9 ms for each kB of Nim. No
  routine of it takes more than a tenth of that by itself.
- Cost: the pass takes every core while it runs, so a run beside it waits.
- Cost: a check that raises names its file and its error, and no longer the line of the check. A
  thread hands over the message alone.
- Rejected: fewer copies in the routines of knoller. The dearest one that a rewrite would free,
  `isRule`, takes 7% of the prose check.
- Warm `nim r koch test curator/audit` took a median of 65.8 s at `954d360ed`, on a four-core Intel
  Xeon 2.30 GHz container on 2026-12-18. The three warm runs took 66.00, 65.09 and 65.81 s, after a
  cold run of 127.99 s. The static pass of one core took about 54 s there. So the static pass costs
  less than the suites of `curator/overseer`.
- Assumed: the suites of `dance_ontology` and `pga_visualiser`, and each driven check, take
  minutes, so the static pass is cheap next to them. The order of `koch check` rests on it.

**An optimised koch takes a third of the time of a plain one on long passes, and its build takes
longer** (Build glue). The runs took one tree in turn, on 2026-12-27, with Nim 2.4.4 on a container
of four cores.
The plain build is that of Nim by default, and `-O1` is the form that `koch.nims` gives.

| Run | Plain | `-O1` | `-O3` |
| --- | ---: | ---: | ---: |
| `koch check-files`, whole tree | 11.4 s | 3.75 s | 3.4 s |
| `stop` hook, over a transcript of 164 MB | 4.6 s | 1.47 s | 1.3 s |
| `bash` hook, one command | 41 ms | 39 ms | - |
| Build after a change of `hooks.nim` | 7.9 s | 11.8 s | 16.0 s |
| Build after a change of a module of knoller | 6.3 s | 6.7 s | 6.9 s |
| Build with no cache | 12.4 s | 25.6 s | 34.0 s |

- The root curator ran the `stop` hook 82 times in two days, which took 394 s.
- Each cell is one run or two, so a gap under a tenth says nothing.

**Warm, the joined suites of `curator/audit` compile and run about three times faster than each
suite in turn.** A compile and run of `tests/test_suites.nim` took a median of 77.61 s at
`7a2e6ef10`. One compile and run of each suite under `tests/suites/` in turn took a median of
230.87 s. Four at a time took a median of 62.67 s, about a fifth less than the joined program. Each
build took the flags of the stub and a nimcache of its own, and the builds ran in turn in three
rounds. They ran on 2026-12-18 with Nim 2.4.4 on a four-core Intel Xeon 2.10 GHz container, timed
with `date +%s.%N`.

- The joined program took 129.12, 74.46 and 77.61 s. Each suite in turn took 288.52, 228.37 and
  230.87 s, and four at a time took 69.96, 62.67 and 62.32 s. The first round ran slowest in each
  build, and its cause is unmeasured.
- The compile alone ran in three other rounds, at `37d57db80`. It took medians of 16.26 s joined,
  174.07 s for each suite in turn and 44.90 s four at a time. With each nimcache empty, it took
  80.11 s joined and 312.61 s for each suite in turn.
- The runs call `nim c` and then the binary, and not testament. The time that testament adds to
  each target is unmeasured.
- The 65.8 s of `nim r koch test curator/audit` above also builds koch, at another commit and on
  another container.

**The second tree costs a build of koch where the checker moved, and its warm time is unmeasured.**

**Matrix jobs run in parallel, so the phase costs its slowest job** (Scoped checks, the weekly
run). Cost: they start once `list-projects` reports, 16 s into a run on the runner on 2026-09-06.
That floor is the price of a matrix computed in tested Nim rather than in shell.

## Steps of a profile

**`GUIDE.md`, How to profile code, gives thirteen steps, and each of the first twelve names a case
that `curator/teacher` shows (#1725).** So a delegate follows a step there first, and knows what it
must find. Three points in the steps have no such case, and the second table gives their readings.
The steps come from the lists and the reports on
[the shared issue of the profilers (#1698)](https://github.com/mraxilus/delegations/issues/1698).

- The steps stand inside How to build on a project, which is a section of process. So an edit of
  them moves no stamp (Provenance stamp). Rejected: a section of its own, which needs a row in
  `SECTIONS_PROCESS`, and so a new version of the checker, for the same words.
- They repeat no rule of Article VII whole. Step 11 says how many runs one take of VII.9 needs, and
  leaves the verdict to that article.
- Steps 10 and 11 name no planted fault. They name a wrong reading that the same program gives.
- `--fault:each` starts each row at the opening of its picture, as the teacher holds with a test. So
  the wrong reading of step 10 stands on the page alone.
- Cost: no check ties the names in the steps to the teacher. A fault that takes a new name there
  leaves a stale step.

**Each of the first twelve steps was followed by hand on 2026-12-28, at `4ba94736`, and each one
found its case.** The container has 4 processors, with Nim 2.4.4, gcc 13.3.0, valgrind 3.22 and
Chromium on a software GPU. A time of the terminal program is the least median of ten runs, in turns
with a run of no fault. A subagent repeated steps 1 to 10, with the same counts. The rows of steps
11 and 12 answer its findings, and nobody repeated them.

| Step | Case | Reading, beside the reading with no fault |
| ---: | --- | --- |
| before 1 | `lace`, `copied`, then `overrun` too | 196,608,000 bytes copied, then 268,435,456 |
| 1 | `julia`, `copied` | 0 copies in the terminal, and 131,072 in a frame of the page |
| 2 | `attractor`, `unread` | the stage `census` ran once, and never without the fault |
| 2 | `attractor`, `bursting` and `clocked` | `colour` ran 7 and 513 times in a round, beside 1 |
| 2 | `lace`, `unchanged` | 140,625 steps in `compute`, which rests else |
| 3 | `attractor`, `copied` | 1 copy of 320,000 bytes, beside 0; 0.865 ms, beside 0.806 |
| 3 | `attractor`, `grown` | 15 copies of 556,832 bytes, beside 0; 0.887 ms |
| 4 | `attractor`, `overrun` and `repeated` | 60,001 and 40,001 steps, beside 20,001 |
| 4 | `attractor`, `filled` | 340,001 steps, beside 20,001 |
| 4 | `texts`, `searched` | 4,000,101 steps, beside 20,001; 1,005,051 with half the texts |
| 4 | the same, and `clocked` | 0.954 and 1.716 ms at 10,000 texts, 6.028 and 5.569 at 33,333 |
| 5 | `attractor`, `hoarded` | `keep`: median 0.000 ms, slowest 7.6 ms, 15,466,496 bytes held |
| 6 | `attractor`, `built` | `-` under blocks |
| 7 | `lace`, `called` | 0.087 ms, beside 0.040; Inspect gives one call of `colourCalled` a cell |
| 7 | `texts`, 20,000, `filled` | 1.280 ms, beside 0.507; `toLetters` writes 5,023,000 bytes |
| 7 | `julia`, `copied`, as a script | the `nimCopy` of `initComplex` ran 131,072 times, beside 0 |
| 8 | page, three check boxes | 17 sizes read; 17 elements made; 2 runs of the canvas, beside 1 |
| 9 | page, blur | 10.5 to 11.3 ms of the graphics process for each frame, beside 1.6 to 2.2 |
| 10 | `julia` on one page, `called` | 2.7 ms over 864,444 steps, beside 2.6 over 1,225,804 |
| 10 | the same, on a page loaded anew | 3.0 ms over 1,225,094 steps, beside 2.6 over 1,225,804 |
| 10 | `julia`, `called` | 3.520 ms, beside 2.770, over the same 1,223,182 steps |
| 11 | `attractor`, 30 runs beside tests | 9 slowest rounds of 5.2 to 9.1 ms, 1 median of 1.543 |
| 11 | `lace`, 60 runs beside tests | 3 medians of 0.067 to 0.071 ms, beside 0.041 |
| 12 | `drawJulia` of the probes, `called` | 820,732 instructions, beside 446,173 |

- Eight busy loops beside the runs move no median by more than 5%, and only the slowest round. So
  step 11 asks for the tests of a project. Assumed: they move a median since they use the memory
  too. On a quiet machine, ten medians of a work stay within 8%. The least of five misleads only
  where all five ran under load.
- Against step 11: load that lasts longer than all runs still misleads. So it ends at Article VII.9,
  which takes each pair twice.
- Against step 4: the number that the work needs is a judgement. A round of the Julia set takes
  about five steps for each cell with no fault. The need can also grow faster than a size, as the
  cells of a sheet with twice the side. So the step compares a count with the need, and orders the
  repairs by time.
- Against step 9: with a real GPU, another process or the GPU itself can hold the blur. Nobody
  tried it there.

**Three points rest on small programs, since no fault of the teacher shows them.** The reports on
#1698 asked for them. Read by hand on 2026-12-26, with tallier at `277f8025`, on a container of 4
processors with Chromium 158. A time of the page is the median of seven runs, one of the processor
that of five, and a count comes from one. The page has 20,000 rows.

| Step | Case | Reading |
| ---: | --- | --- |
| 7 | a stage that sleeps 20 ms, and one that works as long | 0.02 and 20.0 ms of the processor |
| 7 | the first of these, beside a thread that works | 20.0 ms of the processor |
| 8 | `focus`, after a new width of each row | 106 ms, 105 of it forced; 1 size read, 0 copies |
| 8 | a new width of each row, then the width of a style | 92 ms, 0 of it forced |
| 8 | the same, with `offsetWidth` right before the style | 94 ms, 78 of it forced |
| 8 | the colour of a style, after a new width of each row | 17 ms, and 71 with that read |
| 10 | a routine that keeps 1,000 numbers | 10,513 instructions in a first call, 2,508 later |

- Rejected: the read of a size before the whole stage. A stage that changes the page itself forces
  its layout again, so nothing moves. The stage of the fourth row then took no less.
- A new colour alone changes no size, so there the read adds no layout, by the counter of the
  browser. But the first new colour after a new width costs one more layout. So a probe of a colour
  lays out new colours once before it reads.
- Against step 8: `showModal` changes the page itself. It takes 86 ms alone, and 186 with the read
  before it, so the read does not show its layout.
- The panel of the teacher shows the sizes that a stage read, and not the layout that it forced. So
  its check box `Layout after each write` shows the first count of step 8 alone.

**Three cases that the lists and the reports ask for stay out, since the teacher shows none of
them:**

- the time from an act of a person to the frame that shows its result
- the work of a `Worker` of a page, which has a thread of its own
- one routine and one batch for each operation that a library times

## Outside code

**An action of a third party names an exact commit, as the Architect ruled (row 39 of #1525).** A
tag can move to other code, and the runner then runs that code with no change here. `checkActions`
reads each `uses:` of the workflows and of the actions of this tree. It passes a whole commit, an
action of this tree, and an action of `actions`, which is GitHub itself.
`jiro4989/setup-nim-action` is the only third party, and it stands at the commit of its release
2.5.2.

- Verified by a reading of that action at that commit on 2026-12-23. With the inputs that we
  give, it fetches the compiler from `nim-lang.org` and sends nothing.
- Cost: the commit fixes the action, and not the compiler that it fetches. The action compares no
  digest of that archive. A new release reaches this repository by hand alone.
- Assumed: a commit for the actions of GitHub guards against no new party, since GitHub also runs
  the machine. Against it: somebody who takes an account at GitHub could move such a tag, and a
  commit there would then hold.
- Verified by `suites/test_workflows.nim`, for each form of a target, and by
  `suites/test_overseer.nim` for a workflow and an action of this tree.

**The `bash` hook refuses a download that nobody read about first (#1525D38).** The Architect ruled
it on 2027-01-01, for each download and in a trial too. A delegate had installed a package of PyPI
in the same command that read who publishes it. `downloads.nim` names what each command downloads: a
package, an `owner/repository`, or the host of an address. It passes a name that a lock of this tree
holds. It also passes one that an earlier call of the delegate asked about, where its answer came
back.

- Each manager is one row of `DOWNLOADERS`, so a new one costs one row. `checkInstallers` reads the
  same names, so each spelling of an install is read in one place.
- Rejected: a list of packages by hand. Each trial would then wait for a pull request on that list,
  and the list could name a package that nobody read about. The locks and the transcript hold the
  same facts, and nobody keeps them by hand.
- Rejected: a refusal where one command reads and installs, and no more. A delegate that reads
  nothing at all then passes.
- Measured over 14,340 commands that one delegate and its subagents ran from 2026-12-19 to
  2027-01-01. It names a download in 33 of them, and by a reading of each name, each one is a
  download. The first form also named eight commands where a delegate only read a page.
- Cost: 0.2 ms for each command. A download that no lock names reads the whole transcript. At 343
  MB, that took 0.3 s for a rare name, and 2.5 s for `git`, which stands in thousands of its lines.
  Each is a time of a debug build on the container, 2027-01-01.
- A call asks where a tool that reaches outside names the download in its own words. Of git, only
  `ls-remote` asks. The first form took any command that held the name beside a `git commit`, and
  the first try of the real hook showed it.
- Cost: a download inside a script or behind a variable passes unread. So does one by a way that no
  row names, as `docker run`, `npm create`, `uv run --with`, `git fetch <address>` or `gh release
  download`. Reading holds those.
- Cost: a file counts by its ending, or by the `chmod` after it. So a program of another ending that
  a later command runs passes unread.
- Cost: one question about a host serves each file of that host, as `registry.npmjs.org` has for
  each of its packages. Only the hosts of `HOSTS_SHARED` name their publishers.
- Cost: the hook knows that a call asked about the name, and not what the delegate read there.
- Assumed: inside a subagent, Claude Code gives `agent_id` beside the transcript of its delegate.
  The text of its program says so, and no run of this hook showed it. Without it, a subagent has its
  question refused as unread, and its delegate asks for it.
- Verified by `suites/test_downloads.nim`, over each form of a command, a question and a lock.

**Each skill is written here, and none is installed from outside (row 38 of #1525).** A skill is
text that a delegate obeys, with scripts that it can run. In December 2026, attackers filled a
public directory with false skills that install a password stealer. Their names copy those of
popular skills, so a name proves nothing. The `bash` hook refuses three installers by name,
through each manager of packages. The layout refuses the files that one leaves at the root, as
`skills-lock.json` and `.agents/`.

- Cost: an installer of another name passes. So does a skill that a plugin, `git clone` or `curl`
  brings, as `claude plugin install` does. Reading holds those.
- The skills that Anthropic gives with the account and with Claude Code stand outside this rule.
- Rejected: a check that no skill holds a `node_modules` folder. Git ignores that folder, so no
  commit brings one.
- Verified by `suites/test_downloads.nim` and `suites/test_layout.nim`.

## Runner caches

**The released compiler is restored from a cache that is keyed on its version.** On 2026-11-20 and
2026-12-17, the download from `nim-lang.org` failed before any check ran, so each run went red on
code that it never read. The first stopped with `curl: (92)`, and in the second one `curl` timed
out after 120 s, with no second try. `.github/actions/setup-nim` holds the design in its header.

- Rejected: a retry of the download (CONTRIBUTOR.md, Tests are paramount).
- Verified on the runner for Linux, 2026-12-17: six jobs restored the entry and ran `nim -v`, and
  the suite of the audit passed on it. Of four jobs that missed, one saved, and three lost the race.
- Cost: the entry holds 45,170,526 B. A restore took 1.2 s and 2.5 s, and an install 1.6 s and
  2.1 s, so the cache saves no time. Unverified on Windows: `test-windows` was skipped.

**The compiler is the cache that matters on the `drive` job.** The job restores the store of
npm, the Atlas checkouts, the commit-pinned compiler, and the font faces. To restore the compiler is
seconds, where a build from source is fifteen minutes. Every other cache is noise beside it:
`npm ci` runs in 2 s cached, and the font faces of one project take 1.5 s uncached. Measured on the
runner, recorded 2026-09-07.

- Unmeasured, and not owed: npm cold on the runner, which needs a key poisoned on purpose.
- The Atlas cache sits at the folder that `atlas.config` names, else at `deps`, the default of
  Atlas. The step before the cache reads that folder, so the cache restores where Atlas
  restores. Verified by hand on 2026-10-02, by the step run under `bash -e` for each project.

**The install directory of SDL3 is cached, and its build tree is not.** No package carries
SDL3, so each project that opens a window fetches, configures and builds it from source. In
`pga_visualiser`, with SDL3 3.2.30, that was 55.8 s of a 357 s `drive` job, the largest step that
nothing else caches (runner, recorded 2026-09-10).

- The install directory makes the step return early, because it says which version it holds. In a
  project on `glazier`, `made.txt` gives the version, the digest and the parts. So a cache of the
  product is enough, with no cache of the cmake tree.
- Cost: `made.txt` gives no option of cmake. So a change of an option alone keeps the old build on
  the runner, until the version moves too.
- The product is also what makes it safe. A cmake build tree carried over from a configure
  that found no X11 goes on reporting `SDL not configured with OpenGL/GLX support` after the
  headers arrive. Verified by hand on a container, recorded 2026-09-10.
- The key holds the project directory, and the hash of each file that can name the version. Those
  are `tools/build.nim`, `atlas.lock`, which pins `glazier`, and `src/glazier/builds.nim` in
  `glazier` itself. A file that a project lacks adds nothing to the hash (#2380).
- So a moved pin misses the exact key. `restore-keys: sdl3-<os>-<project>-` then restores an older
  entry, and the project keeps it or builds anew. A job that passes saves what stands then.
- The lock counts because a hit of the exact key saves nothing. With `tools/build.nim` alone, a
  pin of `glazier` that brings another SDL3 would build it in each job until that script changed.
- Cost: each change of the lock saves an entry, a new version number of the project too. The entry
  of `pga_visualiser` with SDL3 3.4.22 holds 2,214,603 B (runner, 2027-01-02).
- Rejected: the exact key alone. These files carry everything else that a build script and a lock
  carry, so they change often, and the exact key misses on each change. A key has to be
  specific enough to be correct and stable enough to hit.
- Rejected: a key without the project directory. Its restore key then matched the prefix of another
  project. So a driven project that builds no SDL3 restored one, and saved it again under its own
  key. The path is made before the step, so such a project saves an empty entry rather than a
  warning about an absent path. `dance_ontology` restored its own, of 229 B (runner, 2027-01-02).
- Verified on the runner, 2026-09-12. The job restored from a key other than the one it saved
  under, and printed `Kept SDL3 3.2.30, already reported by pkg-config`. The SDL3 phase ran in
  about 20 ms, against 55.8 s built, at a restore cost of about 1 s.
- No whole-job pair is quoted, since the jobs on either side ran different driven checks.
- Cost: most runs stop exercising the SDL3 build. Every cache here trades that. The pin is a commit
  or a digest, and no mutable tag. So what the cache hides is a rebuild, and not an upstream that
  moved.

**`nimcache` is not cached on the runner.** A cache of it can skip Nim compilation alone: at
most about 16 s of a 357 s `drive` job. The steps that dominate such a job are the ones it
cannot serve. Measured from one `drive` job on the runner, recorded 2026-09-10.

- Rejected: a cache of `nimcache`, which costs a key and a step for at most 16 s of 357 s.
- Staleness is not the reason. A restored `nimcache` does not let a check pass without a
  compile of what it claims, because Nim decides by content and not by mtime.
- Verified by hand, recorded 2026-09-10. An ordinary rebuild, a cache six years newer than
  backdated sources, and a full save, mutation and restore each rebuilt correctly.

**Apt archives are not cached.** A cache saves the download and not the install: 2.8 s of the
same 357 s job, 0.8%, for a root-owned directory and one key.

**`buf` is not cached on the runner.** A cold fetch of its tarball, checked and unpacked, took
1.4 s, twice, measured 2026-10-25 in a cloud container through `serveBufbuild`. That is small
beside any job that runs it, as the download of apt archives is. Unverified on the runner.

## The shared allowance

**GitHub meters one allowance for each account, and every delegate spends it.** Every delegate
posts as one account, so one allowance covers every delegate that runs at once. No delegate can
see what the others spent. REST allows 5,000 requests per hour per account. A second meter allows
80 requests that create content per minute, and 500 per hour, as read on 2026-09-12.

**A delegate reaches GitHub through `gh api` REST alone, so each call takes the REST meter.**
Verified on 2026-12-05: `gh issue list` returns 403, as the harness closes GraphQL to a delegate.

- So no delegate can route around the allowance by a choice of tools. `GUIDE.md`, "The queue
  and the shared allowance", gives the observable rule: try the call you need before you
  decide that GitHub is shut.

## Open questions

- Whether a run that authenticates as `GITHUB_TOKEN` spends the allowance of the repository or
  the allowance of the account. The repository's would keep the ledger off the budget that
  every delegate shares. Nothing here has measured it.
- Whether `koch fix` with no name reads the changed files rather than the changed projects. Each
  subcommand reads projects, so a run can rewrite a file that the branch did not touch (Precedence
  2).
- Whether a rename should read the uses of its declaration through `dus`, as a second answer for
  each site. The uses of `WINDING` in `mesh.nim` at `c5c65db` hold the site that `def` answers
  with `items`. So a rename that an implicit call refuses could be planned, at one more command.
- Whether NIF replaces Protocol Buffers once every project moves to Nim 3 (Architect, 2026-11-10).
  A law of each suite would then hold the versions of each format, as `buf breaking` does now.
- Whether the English set should take each Markdown file below a project directory, except a
  generated one such as `gaps.md`. On 2026-11-11, three such files of `dance_ontology` in
  `PATHS_ENGLISH` gave 5 findings of `nim r koch check-files`, all in `simulation/verdicts.md`.
  Until duty 3 lets a widening land, that prose holds Article VI.8 by reading alone.
- Whether drift should cover the root `GLOSSARY.md`. The acronym check reads its standards and terms
  as words that a name may take (`exemptions`), so it acts as a rule of content. Neither the stamp
  nor drift reads it, so a standard that `main` drops reaches no older branch before the merge.
