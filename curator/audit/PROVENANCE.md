# Provenance

| Field   | Value |
|---------|-------|
| Harness | Claude Code |
| Author  | Claude |
| Date    | 2026-09-06 |
| Style   | CONSTITUTION.md and STYLE.md, followed. |
| Rules   | e944bbb503ad5941 |
| Review  | **Unreviewed.** Nothing here has been read line by line by a human. |
| Pruned  | 49360aebef674d8a04ed951bbd4dccd1d75bd76e |

Origin: built from the brief of the Architect, the constitution, the Nim style guide and the
provenance guide, all supplied by the Architect. Its shape is the direction of the Architect:
two project roots, driven by koch, with Atlas for dependencies. There is no vendored source.

This file describes the checker as it is. The log holds how each part came to be (Article
XI.2), and the `Pruned` row names the commit before the last prune. A trap that a later curator
would otherwise find again sits beside the decision that carries it.

## Build glue

**One compiled program, `koch.nim` at the root, as the repository of Nim itself builds.** It
holds dispatch only. Every check is a library module here, and is tested here. A project that
needs more verbs carries its own driver, `tools/build.nim`, which `koch check-types`, `koch drive`
and `koch list-packages` reach through.

- Rejected: make, which is a second toolchain with recipe tabs and untested glue.
- Rejected: NimScript `config.nims` tasks. They run in the VM of the compiler on a subset of
  the standard library, and load on every compile in the tree. They can shadow compiler
  commands such as `check`, and they cannot be unit-tested.
- Rejected: nimble tasks, which need nimble as a runner.
- Cost: one bootstrap compile for each checkout, and `koch` is a code file outside any
  project. The warm cost of the static pass is in Figures.

**Each verb names its action and its object.** `check` runs every check that a pull request
runs, and each `check-<object>` runs one of them. The other verbs act (`test`, `drive`, `head`,
`fix`, `fetch-deps`, `fetch-assets`, `stamp`) or print (`list-packages`, `list-projects`). A CI job
carries the name of the verb that it runs, so a red job names the command to run locally.
`./koch` alone prints every verb and option with its effect.

- Every verb that takes projects reads the one named, else `--recent`, else `--all`, else the
  projects whose code changed. One rule serves all of them.
- A verb refuses an option or an argument that it does not read, with usage and exit 2. So a
  typo never passes as an input that nothing reads.
- Rejected: a verb and its object as two words, such as `koch check files`. That puts a second
  dispatch inside the first, and makes the project the third argument.
- Rejected: `lint` for `check-files`, because the glossary avoids that word for Audit.
- Cost: the required checks carry the names of verbs. So a rename of a checking verb is also
  a change that the Architect makes to branch protection.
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

- Rejected: a Makefile kind. The registry admits no second build verb, so no recipe tab is
  exempt, and any tab is a finding.
- Rejected: content sniffing, which lets an unknown kind in silently.
- Cost: matching is by basename or extension only, so `nimble.paths` or `.mk` is unread.
- Verified by `suites/test_kinds.nim`, which reads the header table from the source and holds each
  row to the registry. Every match classifies at the root and in a folder, and the Syntax,
  Prose and Gate cells equal the rule of the kind. It also covers the last extension of
  `koch.nim.cfg`, and a set of unregistered names. `test_layout.nim` yields one finding on
  `data.csv`, which names `curator/audit/src/kinds.nim`.

**A kind whose language has a style guide is the only kind that `koch fix` writes.** The `Guide`
column of the table is `RuleKind.has_guide`. STYLE.md is the guide of Nim, so Nim, NimScript and
nimble carry it, and they are the kinds that read as Nim syntax. No other language has a guide.

- Verified by `suites/test_kinds.nim`: the column equals the registry, and the guide marks the
  kinds of Nim syntax and no other kind.

**A gated kind argues for itself in its header, and the gate is checked rather than trusted.**
`Cpp` and `C` join TypeScript as languages admitted only where Nim cannot serve. `.hpp` reads
as C++ and `.h` as C, because the name alone cannot tell them apart. `justification.nim`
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
- TypeScript and protobuf schemas: `//`, `/* */`, the string forms, and doc stars stripped.
- Markup: `<!-- -->`, which may span lines.

Whitespace runs collapse, so texts compare stably.

- Rejected: real parsers, which cost dependencies for a question that needs no syntax tree.
- Cost, assumed: a TypeScript regex literal that holds `//` opens a false comment.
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
suite that holds them, and the audit demands that suite where `should_demand_suite` is true
(`## Prose in its own language`).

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
- Verified by `suites/test_english.nim`, `test_glossary.nim`, `test_hooks.nim` and `test_audit.nim`:
  each form, each reader, and each glossary, of the root or of a project.

## Prose in its own language

**A project of `bangu` that the Architect approves keeps its records and its comments in its own
language.** `PROJECTS_PROSE_OWN` in `prose_own.nim` names each such project, as ruling D4 a of #818
approves `ricyso'o`. The English check reads none of its three records, and the plan reads each
as code, save a change of its stamp rows alone. Every other check reads the project. Of its
comments, the prose check reads backticks alone (`## Prose`), and `koch fix` drops no article
there (`fixes.nim`). Reading alone holds their capitals and periods, which follow their own
language (VI.10, ruling D1 a on #817).

**A record or a comment in another language breaks a rule of English with no fault of its own.**
In lojban, `a` joins two names as "or" does. So the check reads `# la .alis. a la .bob. cu klama`
as a comment that holds an article, and the fixer deletes `a`, which changes what the comment
says. Lojban closes no sentence with a stop, so a paragraph of lojban reads as one long sentence.
A capital marks stress in lojban (CLL 3.9), and a period marks a pause (CLL 3.3). So a capital
that opens a comment can change how the parser of `ricyso'o` reads the first word.

**Each entry names its project, the issue of its approval, and the suite that holds its prose.**
Such a suite reads the prose of its project in its own language, where no rule of English can.
The entry says whether the audit demands the suite (`should_demand_suite`), and the entry of
`ricyso'o` demands its suite. A change to a record of a listed project runs its suites, so
a record that breaks a suite of its project never merges unseen.

**A change of the `Rules` or `Ported` row alone of a listed project runs none of its suites.** The
curator chose so on #1492 (D1 a, a fact). That suite reads no table, so such a change reaches
nothing that the suite reads. The plan takes a row as a stamp only where its value is 16
lowercase hex digits on each side, as `stamp` writes them.

**A static assertion holds each entry to a project directly under `contributor/bangu/`.**
Language is the subject of that domain alone, so an entry outside it fails the build. The audit
reports an entry whose project the tree lacks at `prose_own.nim`, since the entry is what to
change. It reports a suite that an entry demands and the tree lacks at that suite, inside the
project. So a branch of that project clears it, as duty 3 says.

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
- Cost: the fixture tree holds each listed project, as it holds each domain. So an entry added to
  the list adds a project to that tree, and each assertion that lists its projects names it too.
- Verified by `suites/test_prose_own.nim`: a path inside the listed project keeps its own prose, at
  any depth. A longer name, the domain index and the bare folder do not. An entry whose project the
  tree lacks, and a suite that an entry demands and the tree lacks, are findings at their place.
  Each entry whose project holds its suite demands it, and a suite of the same name in another
  project leaves the demand unmet.
- Verified by `suites/test_english.nim` and `suites/test_audit.nim`: a paragraph of lojban in a
  record of the listed project gives no finding of English. In `rictadni` it gives one. A
  record that lacks its header table or a field, or a glossary that lacks a heading, still fails.
- Verified by `suites/test_prose.nim`, `suites/test_fixes.nim` and `suites/test_audit.nim`: the
  comment of lojban passes in Nim, cfg and TypeScript, and `koch fix` keeps its `a` and its outline.
  The note of a fence counts neither, and the same source elsewhere keeps each finding and fix.
- Verified by `suites/test_plan.nim`: each record of the listed project selects it, and an
  importer of that project reads no record. For each record of each listed project, on real
  branches, a change of its stamp rows alone selects nothing. A change of its prose, alone or beside
  them, selects it. A patch of another field, of a third cell, of a value that is no stamp or of no
  line selects it too. In a real repository, the window of `--recent` skips a re-stamp of each
  listed project, and selects each once its prose changes. So an entry that the list gains later
  is tested with no edit.
- Verified by `suites/test_audit.nim`: the static pass reports an entry whose project is gone.

## Form

**Width is counted in visible characters, as `width` of knoller counts them. Any tab, any CR,
and any ending but exactly one newline is a finding.** An over-long line passes only where a
break cannot fix it. Its longest whitespace-free token, with the indent of the line, already
overruns. That token is within `TOKEN_MAX` (400 visible characters), and the rest fits once it is
removed. A font URL has no whitespace to break at, prose always does, and minified markup is one
run far past the bound.

**Knoller holds these rules, and the audit runs them on every kind.** They read text alone, so
knoller holds one copy of them (`checkForm` there), and its record gives them under Form. The
audit keeps the exemptions from width that name files of this repository: `LICENSE.md`, each
`atlas.lock`, and each `claims.txtpb`, which X.1 names. That log keeps one row to a line, for
`union`. Each finding prints its article where its sentence ends, as `Line holds tab (X.1).` does.

- Each `atlas.lock` takes no width rule, as the Architect ruled (D1 a of #821). Atlas copies each
  line of the nimble file into the lock as a JSON string, behind six spaces, with each quote
  escaped. So a line of the lock runs nine runes past its source, and one more for each quote.
  The nimble file holds its own lines to the width, so the lock adds no line that escapes it.

- Rejected: a copy for Nim in knoller beside a copy for each other kind here. The rule would stand
  twice, and the two copies would drift.
- Verified by `suites/test_form.nim`: each message prints as koch prints it, in Nim, Markdown,
  YAML, HTML, SVG and cfg. `LICENSE.md`, each `atlas.lock` and each `claims.txtpb` take no width
  rule, but a file whose name only ends in either of the last two still does.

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
  `test_audit.nim` proves that fixture clean under every static check.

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

**Only one check reads substance, and it reads a narrow slice.** `checkCitations` resolves
every claim that opens `Verified by` and names a backticked `.nim` file in the `PROVENANCE.md`
of a project, against the `tests/` of that project. The split of verified from assumed claims
is the most valuable property of a provenance file. Without the check, a renamed suite leaves a
citation that points at nothing.

- Rejected: a match of the claim against what the test asserts, which no checker can do.
  Rejected: a flag on every backticked span, which would catch a command such as
  ``atlas changed``; the `.nim` ending is the guard.
- Cost, the honest limit: a delegate can cite a real test beside a claim that it does not
  make. That gap closes by reading.
- Verified by `suites/test_provenance.nim`. A citation renamed to an absent file, to a source file,
  or to the test of another project reports one finding. `koch check-files` resolves every
  citation on each run.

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
- Verified by `suites/test_audit.nim`. An edit of each section of process moves no stamp, and
  neither does text past a heading that a fence quotes. A CRLF checkout stamps the same. An edit
  of the opening, of a section of content or of a mixed section moves it, and so does a new or
  longer heading. A renamed heading is a finding at its document, and so is a document that is
  gone. One byte in CURATOR.md goes stale in no project.
- Verified by `suites/test_markdown.nim`: the parts of a document give it back byte for byte.
  Verified by `suites/test_checker.nim`, for the reader of Glossary process as found.

**`koch stamp --write` sets the `Rules` row of every provenance file itself.** `rewriteRowRules`
rewrites the row in place, and finds it as `fieldsHeader` finds it, so what is written is what the
check then reads. A provenance file already current is not touched, and each path that moved is
printed. So duty 1 takes one verb for the rows, and no hand edit (CURATOR.md, duty 1).

- Rejected: a write of the whole header back, which would reformat a table that its writer padded.
- Verified by `suites/test_provenance.nim`. The new stamp lands, and the padding and every other
  byte stay. A second write is a no-op, and an absent row leaves the source untouched. Only the
  first `Rules` row moves.

**A `Ported` row that differs from the stamp of `SOURCES_PORT` is a finding at its record (D9 a
of #1169).** A branch that owns the project must clear it. Verified by `suites/test_audit.nim`.
A port is a read, so `koch stamp --write` leaves the row. Verified by `suites/test_provenance.nim`.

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
- Verified by `suites/test_audit.nim` on a throwaway repository. After the base prunes, a row that
  a merge of the base keeps from its branch is a finding. So is a later edit that keeps that row.
  A row whose chain reaches the row of the base passes, and so does a branch that lacks its base.
  In a shallow clone, a row past the cut is unread, and so is one whose base row lies past it.

**The log of a record follows renames where the plain log misses the row.** A move of a project
carries its records to a new path, and a `Pruned` row may name a commit from before the move. So
koch reads the plain log first, and `git log --follow` only where the plain log misses the commit.

- Rejected: `--follow` alone. It drops a merge commit that changed the record on both sides. A
  true row can name such a commit, as one row of `pga_benchmark` did.
- Cost: git pairs a deleted file with a similar new file as a rename. So a record written anew in
  the place of another inherits the history of the other.
- Cost: a second log for each row that the plain log misses.
- Verified by `suites/test_audit.nim` on a throwaway repository. A row that names the commit before
  a move, the move itself, or an edit after it passes. So does a row that names a merge commit, or
  a commit of either side of it. A commit beside the record is still a finding.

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
- `identity` is left out, as the word of algebra in `curator/probe`.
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
fences pass, which keeps the carried-list example legal. Verified by `suites/test_prompts.nim`.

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

- The start hook prints no section of `COORDINATOR.md`. The coordinator holds no branch, so it gets
  no reading order until its trial, as ruled on #891, or the curator's where detached at `main`. The
  entry file still sends it to that section, so the check holds the heading there too.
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
The fallbacks after it are free, because the shipped font face is what the viewer gets. A selector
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
  drivers of the three page projects build pages from Nim, TypeScript, Markdown and JSON, as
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
`drive` verb of a project, it writes a control page into `build/font-faces/` of that project. The
project's collector reads each page and the control page, and writes what the browser computed into
`written.json`. Once the verb passes, `koch drive` resolves each character down the font stack of
its element, against the font faces that the page ships. It writes `found.json` beside that file,
and gives the verdict. The Architect ruled this shape on repository issue 671.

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
- **A project that writes no `written.json` is a finding.** The rule asks each project with
  pages for that file, and a verdict over no file would pass pages that nobody read.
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
  package in its `system` verb.
- Verified by `suites/test_font_stacks.nim`, each rule above, and by `suites/test_font_files.nim`,
  each format that the reader reads. On 2026-10-22, code with the rule on an unshipped family
  broken on purpose failed one test. Code with the window from 400 to 500 broken failed
  another. On 2026-10-23, code with each rule of the verdict broken failed at least one test.
- Verified by `suites/test_font_stacks.nim`, over each state of each place: whole, its digit
  dropped, or skipped. Each place at fault takes one finding, which names it, and a digit in a
  run apart from its numeral is a finding too. On 2026-11-12, code with each part of the check
  of the digits broken on purpose failed at least one test.
- Verified by `suites/test_projects.nim`, which drives a project of its own through `runDriven`.
  The control page stands before the verb runs, no verdict follows a verb that failed, and a
  verb that writes no file is a finding. A verb that drops one digit gets one finding.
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
`sincopa` and the name is `síncopa`, the split that `comma_games` and `comma, games` use too. Git
quotes a non-ASCII path by default, so `git ls-files` piped into any shell tool fails on it. An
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
  and `stampRules` of `audit.nim` read and digest each document from the tree. Where such a change
  moves the stamp, the check of the merge reports a stale stamp in each record that the branch
  wrote. `koch stamp` of the branch then writes the old stamp, until the branch merges `main`.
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
- Verified by hand on 2026-11-15, in a throwaway clone at `d4e302682`, whose `main` holds a line
  of `audit.nim` that reports a finding in each tree. A branch older than a change of `audit.nim`
  alone passes `check-drift`, and its `koch check` reports the finding of the base. One older
  than an edit of Output contract stops at drift.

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
of `curator/audit` in the merge names, as `NIM_VERSION` of the merge builds koch on the runner.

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
  branch that changes `curator/audit`. The second tree held 99 MB: the checkout, and 79 MB that
  the suites of `curator/audit` wrote. Its build held 27 MB.
- Assumed: a second tree takes on what the suites of each project restore, as the branches it
  judges touch that project. Measured with `du` on 2026-11-15, the ignored state of the primary
  checkout of the same container held 573 MB.
- Cost: two runs of `koch check` at once in one checkout share one second tree and one build.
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
- Cost: no suite runs `main` of koch, so parts of `koch.nim` hold by hand alone. They are the
  checks of `checkInPlace`, their order, and its call of `recordMark` after a green run. They are
  also the `check` arm: its fetch of `origin/main`, and the proc that gives `checkInPlace` its
  branch and base.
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

## Commits

**`type(scope)!?: summary`, with the commit types as data. On a project branch the scope must equal
the project.** The curator root accepts any valid scope, because a rules change propagates under the
scope of each project. A branch outside the grammar still gets format checking. Cost: the imperative
mood is unverified. Verified by `suites/test_commits.nim`: every type with several scopes, the
breaking marker, rejected forms, and scope enforcement on both project branch forms.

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
  ledger's. A comment is unreachable, and that is what remains of the first carried rule.
- Cost: the labels are searched for the expected string rather than compared whole. A role
  label joins when work hands across, and role labels are never removed. The `architect` label
  marks a state and comes off, and the search passes over it.
- Cost: `check` cannot run this verb, because it has no pull request to read. It is the one check
  that a delegate meets on the runner rather than before a push.
- Verified by `suites/test_role.nim` on the line reader, the cut, and each arm of the grammar.
- Verified by hand with `nim r koch check-role`, recorded 2026-09-14. Pull requests replayed as they
  stood before they were fixed, with neither line nor label, report both findings each. Pull
  requests of each role, as they stand, report none.

**The coordinator holds no branch, so `check-role` never reads it.** It opens issues and
comments, and no pull request. Its role string is `coordinator`, which `isStringRole` in the
`body` hook accepts (section Hooks on messages).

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
- Cost: the merge adds ` (#N)` to the title, so a subject on `main` can pass `SUBJECT_MAX` by a
  few runes. `check-commits` reads no subject of a merge commit, so no check reads that width.
- Verified by `suites/test_role.nim`. Titles in form pass, and so does a branch outside the
  grammar. The title of #463 fails, as do a final period, a capital summary, a scope off its
  branch, and a width over the limit.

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
the class: *"binaries are never committed, and neither are fonts, images or any file the audit
cannot read"*. Each one is recorded with origin, version, licence and checksum. The store is
that class kept once, rather than once for each project.

Font faces are the only rows, and the rows say so by grouping and by one column. The shape is file,
address, digest and the codepoints that the file maps. The first three are what any such file
needs, and the fourth is the font face's own. **An asset that wants a field this row lacks is a
change, and not something this shape answers.** Such a field is unpacking or a variant set, and
an asset that is no font face changes the fourth column too. The header says so, rather than implies
that the shape is settled for all time.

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
  alone. The `test` job of `curator/audit` restores an entry of its own (`## Driven checks`).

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
- Cost: the store grows and nothing prunes it. A font face is less than 1 MB, where a fetched
  compiler is about 140 MB and a built one about 2.4 GB. So what is unbounded is the number of pins
  the repository has ever held, and not the bytes.
- Cost: an upstream that moves bytes under one address fails every project at once, rather than one.
  That is the same failure that a digest exists to make loud, and it is louder shared.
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
  row. **A row never reads as a path, and the suite holds it so.** The verb prints paths where
  files are named, and rows where none are. Both contributor builds tell those apart by shape
  alone: one keeps the lines that `fileExists`, and the other the lines that start with `/`.
- A row that looked like an absolute path would be copied as a font face by one build, and counted
  as served by the other. Neither project can check that. The store owns the shape of the row,
  so the store holds the law.

**A fetch that fails names its cause, and a run of the suite waits on the bytes that the digests
pin.** The routine `fetchLanding` takes a landing path, an address and a digest. It gives why the
bytes did not land, and an empty answer means that they landed. One removal clears the landing
path for both causes of a failure.

A fetch that fails writes one line, `lineFailure`, to the log that `assetIn` takes, which is
stdout unless its caller names another. The line names the file, its address and the cause. The
cause is what curl printed, with its lines joined by one space in `causeCurl`, or the digest that
the bytes carry. Curl 8.5.0 prints error 60 over six lines, so the join keeps the line whole.
Where curl prints nothing, the cause is its exit code. So the log of a run names the cause of each
fetch that fails.

- Rejected: a retry of the fetch. A check that waits on the network would then answer variance
  with a retry, which `CONTRIBUTOR.md`, Tests are paramount, forbids. That rule asks a check to
  wait on what it really waits on. The suite waits on the bytes of each font face, which their
  digests pin, so the runner keeps those bytes.
- **The `test` job of `curator/audit` alone restores the store, under a key of its own.** Its
  suite is the only one that reads the store, and it fetches each font face row that the store
  lacks. `actions/cache` saves only where the key missed and the job passed. So each entry that
  this job saves holds every font face row, and it is the one writer of its key.
- The key `assets-audit-<os>-<hash>` and the key `assets-<os>-<hash>` of `drive` differ at their
  eighth character. So neither `restore-keys` reaches the entries of the other job. The rules of
  each save are read in the `README.md` and the `action.yml` of `actions/cache` v6, 2026-11-17.
- No step makes the path. A restore makes it. The log of `drive` shows that the restore runs
  `tar -xf -P -C`, and in a probe on 2026-11-17 that made a missing path. Where the restore
  misses, the suite writes the store itself.
- Rejected: the key of `drive` in each `test` job. The first job to finish takes each new key. So a
  job that fetched nothing would save it without the new rows. On the runner, 2026-11-16, `test` of
  `curator/assayer` took 30 s, where `drive` of ricyso'o took 105 s. Each `test` job would also
  restore 122,461,885 B, in about 2.6 s, as `drive` of ricyso'o did on the runner that day.
- Rejected: `actions/cache/restore` of the entry of `drive`. That entry holds what the first
  `drive` job to save had fetched, which need not be every row that the suite reads. So the suite
  would fetch the rest on each run.
- Cost: one more entry, of the font faces alone, 5,670,612 bytes raw. On the runner, 2026-11-17,
  its first save sent 2,467,703 B in about 0.9 s, and a restore of it took about 1.2 s. After that
  exact hit, the post step saved nothing, as the log of the job shows.
- Verified by `suites/test_assets.nim`. A fetch that curl fails gives the error of curl, and a
  fetch of other bytes names both digests. No bytes stay at the landing path in either case.
  The suite also joins the six lines of error 60 into one, and holds that the line names the
  file, the address and the cause.
- Verified by `suites/test_assets.nim` through a fake `curl` first on `PATH`, which fails with no
  network. Through it, `fetchLanding` gives the cause that `causeCurl` reads, and `assetIn` writes
  the line to its log. The flush after the line is not held: the test closes the log, and that
  flushes it. Where the fake cannot run, as from a mount `noexec`, both tests skip with that
  reason, and reach no network.
- Verified by hand at `32b589292` with curl 8.5.0, in the cloud container of Claude Code,
  2026-11-17. The network was cut by `unshare -n`, `https_proxy` and `HTTPS_PROXY` were unset,
  and the store was empty. Then `koch fetch-assets NotoSans-Regular.ttf` failed with the line,
  which names `curl: (6) Could not resolve host: cdn.jsdelivr.net`, and the store stayed empty.
  With either one set, the line names `curl: (7) Failed to connect to 127.0.0.1 port <p>`
  instead, where `<p>` is the port of the proxy.
- Cost: a cold store still waits on the network. On the same machine and date, a cold run of the
  suite failed through the proxy. Its line named `curl: (18) Transferred a partial file` for
  `NotoSansSymbols2-Regular.ttf`, and the store kept no bytes of it.

**The store holds archives too, in a table of their own.** `drive` of ricyso'o runs the headless
shell of Chrome for Testing, pinned, by ruling D1 a of #864.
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
  the store on the hash of `assets.nim` in `drive`, and in the `test` job of `curator/audit`. So
  the new row starts a new entry of each cache.
- Cost: each new release of the browser is a new row, with a new name and digest, by a curator.

**A `/common/` tree is deferred.** The bar for admitting anything to one: the curator and at
least two contributor projects use it, and each of them is named. A later refactor can then
tell a common project nobody needs from one everybody does.

The store is the only thing in the repository that clears that bar. Compilers, Atlas checkouts and
npm are pinned for each project deliberately, and a tree with one inhabitant is a rename with a
migration attached. So the published contract above serves, and the tree waits for a second case.

**If it is ever built, the curator writes it and contributors only read it.** A shared tree
that a contributor may write is a scope boundary the branch grammar cannot check.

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

**A verb writes a text format file through `protoc --decode`, and a suite reads it through a file
that `protoc --encode` writes.** The Architect ruled this on 2026-11-03 (D2 a of #793). The Nim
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
- Rejected: a verb of the project that `koch test` runs first, to encode each text format file into
  `build/`. It changes `koch`, and a suite run by hand would read binary that no verb renewed.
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

- **Each carried rule that the ledger reads stays on the carried list, narrowed to its other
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
convention is a check, and never a carried rule. The convention sits in each issue template,
beside the section that each title comes from.

- **Issues alone, and not pull requests.** A pull request title takes the commit form by rule,
  because the merge commit takes the title as its subject. An issue is no change, and its label
  and its template already say whose it is and what kind.
- **The shape is read, and not the list of commit types.** `^[a-z]+(\([^)]*\))?!?: ` names
  `bug:` and `koch:` as well as `feat(audit):`. Each one takes the commit form, and the
  convention asks for none.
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
- Cost: `curator/audit` may not pin a commit, because every other job waits on the one that the
  setup action installs. `checkDriver` reports it.

**The compiler of koch is derived, and never a second pin.** `NIM_VERSION` in `check.yml`
builds koch and runs the whole-tree pass. `checkDriver` fails the audit unless it equals the
pin of `curator/audit`, because koch compiles the modules of that project. It is the same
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

- `koch check` and the start hook name each release pin below the pin of `curator/audit`
  (`noticesPin`), from nimble files, with no network. A commit pin takes no line. Versions compare
  number by number, since text reads `2.4.10` below `2.4.2`. Cost: a branch that forked before the
  curators moved learns of the lag at `koch check`, which judges the merge with `main`.
- `koch releases` sends a HEAD request for the `linux_x64` tarball that koch fetches, so a release
  counts once koch can serve it. 200 reads as published, 404 as missing, and else as unread. Cost:
  three asks where nothing is newer, four with `--newer`, each 0.18 s to 0.55 s, 2026-11-26.
- In the series of `X.Y.Z`, it asks each patch from `Z + 1` until two in a row are missing. From 1.6
  to 2.4, each series leaves out one patch number at most (HEAD of patches 0 to 24, 2026-11-26).
  Cost: a later gap of two would read as the end of the series, and exit 0.
- The default run exits 1 where the pin of `curator/audit` lags its series, or names no release. A
  failed search exits 2 in either mode, so it edits no issue and closes none. An unread answer, a
  pin the host lacks, or 50 patches with no two misses in a row fail it (`ASKS_SERIES_MAX`).
- `--newer` asks `X.(Y + 1).0`, `X.(Y + 2).0` and `(X + 1).0.0` in place of the patches of the pin,
  and walks the patches of each that exists. It exits 1 where one exists, with a finding for its
  latest release, so each later patch changes the finding. Each mode asks only what it reads, so an
  unread answer for one never fails the other. It fails on a driver of no release pin, which the
  default run finds. Cost: a release past `X.(Y + 2)` changes no finding, so its rerun waits until
  the pin moves.
- Verified by `suites/test_releases.nim` over a fake host. It fails on each of 34 faults put on
  purpose into the search and the notice, 2026-11-26. It fails on each of 7 put into the modes,
  2026-12-12. `askRelease`, which no suite reaches, holds by reading.
- By hand, `koch releases` names 2.4.2 and exits 0 in 1.31 s, and 1.03 s with `--newer`, 2026-12-12.
  It exits 1 on a copy whose driver pins 2.4.0, and 2 through a proxy that answers nothing,
  2026-11-26. With `--newer`, it exits 1 on a driver at 2.2.14, and 2 on a commit pin.

**The `nim` workflow runs both verdicts each Monday, as the Architect asked, and keeps an issue open
for each while it exits 1.** The second issue is the ruling `#1311D5 a`, since a log alone hides a
newer series from the rerun of Nim faults (CURATOR.md, duty 8). A matrix runs each verdict as its
own job, so a failure of one never edits the issue of the other. Each issue is labelled `curator`,
edited to the latest run, commented where the output changed, and closed by exit 0. Each other exit
turns the job red, as does exit 1 with no count of findings, which a crash of koch gives.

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

- What stays in audit is the policy of this repository (CURATOR.md duty 8). That is
  `checkPin`, `checkDriver`, `checkPinImported` and `versionWorkflow`, with the constants of the
  driver and of the workflow. `missing` stays too, because it returns the `Finding` of audit, and
  knoller returns none.
- Resolution lives in knoller, because the `knoller` command takes the compiler of a pin as well.
  Audit imports knoller, and never the reverse (D3 of #548). Rejected: a copy in each project. The
  umbrella of knoller exports everything, so a name in both makes each call ambiguous.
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
- Verified by `suites/test_toolchain.nim` and `test_projects.nim` here, and by the suites
  `test_pins.nim` and `test_compilers.nim` of knoller. Verified by hand, 2026-09-06:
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
- A restore needs the network only where its checkouts are cold, since the verdict reads no cache.
  Verified by hand on the same copy, with the cache warm and the network cut. `atlas --noexec rep`
  and `atlas changed` each exited 0, also where `rep` moved the checkout from another commit to the
  commit of the lock. Warm, `rep` took 0.10 s to 0.12 s in three runs on that copy, from the tree at
  `eace8f13c`. `date +%s.%N` timed them on the four-core Intel Xeon 2.10 GHz container of Figures.
  A run of 2026-11-15 without `dependencies/` exited 1, as it could not clone.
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
- Cost: one run of git for each item of each lock, at each restore. Its time is unmeasured on Nim
  2.4.4, the pin of the audit (VII.6).
- Verified by `suites/test_dependencies.nim` over a project with and without the directory, and
  over a lock that is not JSON. It also holds a checkout at the commit of its lock, at another
  commit and at none, through real git.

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
  and its project moves it when it wants what changed (`GUIDE.md`, How to add a dependency).
- `koch check` prints the lines after the held findings, from the tree that it judges. So the koch
  of a merge prints them in the second tree. The start hook prints the same lines after the drift,
  since both print `noticesLag`. Verified by hand, 2026-11-16: `nim r koch check` at `eace8f13c`
  merged the branch with `origin/main` at `81dcf9a33`. The koch of that merge printed the heading
  and the item of knoller, before the suites ran.
- Cost: no suite runs `main` of koch, so its two calls of `noticesLag` hold by hand alone. The run
  above holds the call of `check`, and the run of the start hook below holds the other.
- Rejected: the address of the remote `origin`, which a person may spell for SSH or a proxy. Cost:
  a fork or a rename of the repository names another address, and the notice falls silent.
- Rejected: a count for an address with no folder, which names the whole repository. Atlas finds no
  one package there (`curator/assayer/PROVENANCE.md`, Package).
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

**An import by path from one project into another is a finding at its line.** The finding names the
project that the import reaches, and asks for a package that `atlas.lock` pins (`CONTRIBUTOR.md`,
Dependencies). An importer by path compiles whatever the checkout holds, and a move of either
folder breaks it. A path into the clone under `dependencies/` stays inside its own project, so it
passes. The compiler tries a bare name in the folder of its source first, so only a path that opens
`./` or `../` leaves a project.

- The checker is the one exception, as the Architect ruled on D1 of #927. Root `koch.nim` and the
  projects `audit`, `knoller`, `crier` and `bouncer` of `curator/` build as one program from each
  checkout. An import by path among them stands (`PROJECTS_CHECKER`). An import from any of them
  into another project is a finding, as any other.
- A line takes one finding for each project that it reaches, so a bracket of modules is one.
- Cost: a `--path` of `nim.cfg` into another project is unread, and none stands in the tree, read
  on 2026-11-15. NimScript and nimble files are unread, as the plan reads modules alone.
- Verified by `suites/test_imports.nim`, for the imports of lojban_tagger as found, each form of
  statement, and the exception of the checker. Verified by `suites/test_audit.nim`: the finding
  reaches `auditTree`.

**A driver imports no package, itself or through a module of its project.** `koch list-packages`
runs the verb `system` of each driver before the runner restores `dependencies/`. So a driver that
imports a package does not compile there, and the runner installs none of what it declares (#934).
The check follows each import of the driver through the modules of its project. The first package
that it reaches is a finding at the line of the driver that leads there. The finding names the
package and the module that imports it.

- The test for a package: a module that opens `std/` is the standard library, as STYLE.md §5 writes
  it. A module of the project is a Nim file that the tree holds there. It resolves from the folder
  of the module that names it. Any other module is a package. That is a name that the folder lacks,
  which a search path of `nim.cfg` finds, or a `pkg/` name. It is also a file that the tree lacks,
  as in the clone under `dependencies/`.
- A module of another project that the driver reaches by path is read no further, since the check
  of paths reports that import.
- Cost: a module of the standard library written without `std/` reads as a package, as knoller
  ranks it (`rankImport`). Each driver of the tree writes `std/`, read on 2026-11-15.
- Verified by `suites/test_imports.nim`, for the case as found and its domain. The domain is the
  standard library, and modules of the project by path, by bare name and by `include`. It is also a
  cycle, a name of a package, a `pkg/` name, a file the tree lacks, and a module of another project.
- Cost: inside one process, the check of drivers took 47 ms, 40 ms and 40 ms over the tree.

## Scoped checks

**The static pass stays whole-tree, and only compilation is scoped.** A project enters the test
set when a changed path under it is anything but its records (`FILES_PROJECT`). The records of a
project that keeps its own prose are its code, save their stamp rows (`## Prose in its own
language`). A change to `koch.nim`, `koch.nim.cfg` or `curator/audit/src/` selects
`curator/audit` alone. Its suites read koch, and the check sources are its code. Nothing selects
every project.

The push run on `main` plans against the base of that push, and the weekly run against its
window. So every run compiles what changed and nothing else (CURATOR.md duty 11). The suite of
a contributor is the contributor's to run. A path inside no project selects nothing by itself.
So rules propagation compiles no project, while every stamp is still checked.

- Rejected: a scope on the static pass. The static pass costs about 54 s, against about 66 s
  warm for the suites of `curator/audit`, which a change to the checker selects (Figures). A
  scope saves a part of the 54 s, and costs a second code path and the whole-tree layout and
  stamp guarantees.
- Cost: a change to the checker can leave an unchanged project red until it next changes, and
  nothing compiles it sooner. To run that suite is the work of that project, as the rule intends.
- Cost: `projectsTest` reads the path, and never the content. So a comment edit in `koch.nim`
  compiles `curator/audit`: one project, about 66 s warm (Figures). `comments.nim` already
  extracts comments for each kind, so `list-projects` could ask whether anything but comments
  changed. The plan reads one content alone: a stamp row of a record that keeps its own prose,
  which `koch stamp` writes.
- Rejected: that comment detector, because it errs toward compiling too little. A wrong
  "comments only" reports green for work it never did, which is the failure this repository
  refuses everywhere else.
- Verified by `suites/test_plan.nim`: a README-only change plans `[]`, and a one-line source change
  plans that project alone. A change to `koch.nim` plans `curator/audit` alone. `--recent` plans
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

- Measured on 2026-11-16 by `importersByFolder` over the tree at `17f439c14`: `curator/audit`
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

**A project that requires another project as a package is no importer of it.** It imports by the
name of the package, and it compiles the commit that its `atlas.lock` pins. So a change to the
other project does not select it, and a move of its lock does, as any change of its code does.
`curator/assayer` requires knoller so (`curator/assayer/PROVENANCE.md`, Package).

- Cost: a change to knoller that breaks assayer shows when the lock of assayer next moves.
- Verified by `suites/test_plan.nim`, on a fixture of the case. A change to a source or to the
  nimble file of knoller plans `curator/audit` and not a project that requires knoller as a
  package. A change to the lock of that project plans it, and an import by path plans it again.
- Verified by the import suite of assayer, `test_imports.nim` in `curator/assayer/tests/suites/`.
  A path import that a change to assayer brings back fails that suite in the same change.

**The weekly run fires, and it promises a day rather than an hour.** Verified on the runner,
2026-09-07: every project planned, each on its own pin, and its jobs started within one second.
The phase finished in about four minutes, against about nine summed. It fired **6 h 09 m after
its 06:00 slot**, which is what GitHub does with `schedule` under load. So a curator who reads
the cron and returns at 06:05 finds nothing. To wait is part of a read of this signal.

**The weekly run plans what merged inside `DAYS_RECENT`**, and nothing in a quiet week. It
judges "code" by the record-file exclusion that scoped runs use. Rot arrives with merges, and
to compile a project that nothing touched is runner time for no information.

- Rejected, by the rule of the Architect that every run covers what changed: a weekly run of
  every project whenever anything merged. Cross-project rot from a checker change surfaces when
  that project next changes.
- Cost: rot from outside the repository goes unseen through a quiet week, such as a runner
  image that moves under a pinned compiler.
- The window is named twice, as the cron and as `DAYS_RECENT`, and `checkWindow` holds the two
  together (Watching main).
- A repository younger than the window has every commit inside it. So the skip is verified by
  suite rather than by a live Monday. `test_plan.nim` drives `recentFor` on a throwaway repository,
  and drives the decision of `jobs` over code, record-only and empty changes. `test_tree.nim` drives
  `revBefore` at both ends.

## Project runner

**`testament --nim:<absolute> pattern "tests/t*.nim"` in each project directory, serially, with the
output streamed.** Koch holds the verb once, and no build file for each project exists. The compiler
path is absolute, because testament resolves `--nim` against its working directory. A failure is a
finding at the `tests` directory of the project, and it echoes the exit code.

Each project carries a `Target`: its directory, and the `bin` of the toolchain that serves its
pin. Tools come from that `bin` rather than from `PATH`, because two projects on two pins
would otherwise share one compiler in silence. Verified by `suites/test_projects.nim` with a
passing and a failing fixture, driven through real testament.

- Cost: projects and stubs run one by one. A project in another language needs its own runner arm.
- Rejected: one testament for each stub, four at a time. It took `dance_ontology` without
  `trigid` from 52 s to 17 s, measured 2026-09-24 on the Figures machine. But concurrent runs
  share `testresults/` and interleave their output, and the slowest stub bounds each project.

## System packages

**System packages are installed from the declaration of each project, and never from names in
a workflow.** `koch list-packages` runs the `system` verb of each selected project, and prints the
union, sorted and deduplicated. The job pipes it into `apt-get`. Koch prints and never
installs, because which package manager serves a name is the business of the machine, while
the list is the project's.

- Rejected: `koch list-packages` for each verb. The install took 32% of the `drive` job on the
  runner, 2026-09-08, which bounds what it could save.

Only bare names survive the read. The contract is one name to a line. The one other thing
that reaches that stream is the compiler complaining, which always spells a position first. So
a line that carries whitespace is dropped.

**A driver that fails is a finding that names it, and `koch list-packages` exits 1.** A driver that
fails gives no package. The finding carries the exit code and the last line of the stderr of the
driver, where the compiler says why. It goes to stderr, since the runner pipes stdout into
`apt-get`.

- Rejected: a failed driver that gives no finding. The verb then prints nothing and exits 0, so the
  runner installs nothing, and a suite stops at the tool it lacks (`protoc: not found`, #934).
- The exit is 1, so the install step of the runner goes red. The step names no `shell`, so GitHub
  Actions runs it as `bash -e {0}`. Under `-e`, the assignment of the packages fails the step where
  koch exits 1. Verified by hand, 2026-11-16, under `bash -e`, with the lines of that step, `echo`
  in place of `apt-get`. The clone was at `eace8f13c`, with `tools/build.nim` and `tools/lists.nim`
  of lojban_tagger at `c83a6a204`. The step stopped at the assignment, before any install.
- Cost: no suite runs `main` of koch, so its print of the finding and its exit hold by hand.
  Verified by hand in the same clone: koch named the driver on stderr and exited 1, with
  lojban_tagger named and with no project named. With the driver as committed, it printed the
  packages of lojban_tagger, wrote nothing to stderr, and exited 0.
- `nim r` exits 1 for each failure of the verb, so the code in the finding is 1.
- Each driver that compiles prints what it printed, and the verb exits 0 for it. Verified by hand,
  2026-11-15, for each project with a `system` verb, on a checkout with no `dependencies/`, as the
  runner holds one.
- Verified by `suites/test_projects.nim`, for a driver that prints, one that the compiler refuses, a
  verb that exits other than 0, and one that prints nothing. Verified by `suites/test_plan.nim`: the
  form that reads the tree and `systemRepository`, which koch calls, each give the finding.
- Cost: stderr is read once stdout ends. So a driver that writes a pipe's worth to stderr before it
  closes stdout waits on that pipe.

**Koch declares its own system packages, as the rule it enforces asks of every project.**
`SYSTEM_KOCH` in `projects.nim` pairs each one with its reason. It holds git and curl, `tar` for the
tarball that `fetchRelease` unpacks, and `coreutils` for `sha256sum`. It also holds `libbrotli1`,
because `koch drive` and the suite of the store read `woff2` font faces through `font_files.nim`.
The runner holds it: verified by run 906 of `check`, whose `test` job ran that suite and passed.

`koch list-packages` with no project prints those and every project's, unscoped, so one
command answers what a machine needs before any of this runs. To name a project keeps the
meaning for each job that the runner asks for.

**The jobs `test` and `drive` each install what their project declares.** A suite can load a
library or run a command that the `system` verb declares. The suites of rictadni load
`libssl3` and run `openssl` (#780), so without the install they pass only on an image that holds
both. A project that declares nothing installs nothing, so the jobs of
`curator/audit` and `curator/knoller` keep their time.

- Cost: a job whose project declares packages spends an `apt-get update` and an install. The
  same step took 1 m 47 s in `drive`, measured 2026-09-08, and that figure includes the compile
  of koch, which `test` shares with `koch test`.
- Unverified on the runner for `test` until a job of a project that declares packages runs it.
  The lines are the ones that `drive` runs.

**The jobs `test` and `drive` run on `ubuntu-24.04`, the release that the machine baselines
name.** They build and run the code of a project, so the toolchain of the image reaches what they
measure. The machine baselines of pga_benchmark name gcc 13.3.0 and valgrind 3.22.0 of Ubuntu
24.04, and the delegate containers run that release too. `ubuntu-latest` moved to Ubuntu 26.04,
with gcc 15.2.0, between 2026-11-04 and 2026-11-09. On it, `koch drive` of pga_benchmark gave 8
findings: `compiler_c` and `tracer` differ in each of four machine baselines (#848).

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
absence by name. The root `README.md` points at the verb rather than names packages, so the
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
  so it saves about 15 s (Figures). But concurrent runs share `testresults/` and interleave their
  output, as one testament for each stub does (Project runner).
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

**The runner reaches the TypeScript of every project through the verb of that project.**
`koch check-types` restores node tools from the lock of the project, and runs
`tools/build.nim types`. That verb derives whatever those scripts read, and type-checks every
configuration, and it stops before anything that needs a browser. Koch names the verb and
nothing else, because what a check needs differs for each project, while the name need not.

- **Enrolment is derived, and never listed.** `directoriesNode` selects the projects that hold
  `package.json` beside `package-lock.json`. So a project enrols by carrying them, and no
  second list can drift. The lock is demanded because `npm ci` needs one, and unpinned tools
  would be the one thing here that nothing pins.
- **No pin is resolved and no toolchain fetched**, because `tools/build.nim` compiles no
  project code. It derives declarations by a read of source as text. To build a commit-pinned
  compiler to run a build script would cost minutes for no checking. Cost, and the condition
  it rests on: this holds only while a `types` verb compiles no project code. One that did
  would need its pin, and would become a matrix job.
- **Scoped as `test` is, though with no matrix.** The scope lives in the verb, which takes
  the projects that one change asks for, by the `projectsTest` rule. `--recent` scopes it to the
  window of the weekly run.
- **Absent npm is a finding that names it, and never a skip.** A check that quietly does
  nothing reports green for work it never did.
- Verified by hand against the regression it exists for, 2026-09-07. A rename of
  `nimSceneHandles` to `nimSceneSlots`, with nothing else touched, reports one finding over
  `TS2304` at four sites in `construct_section.ts`. Reverted, it reports 0 findings.
- Cost, unmeasured on the current pin: the whole verb, with `npm ci` included.

## Node packages

**Scripts take base JavaScript, Node built-ins and three tools alone** (CONTRIBUTOR.md, TypeScript
and Node). `checkPackagesNode` runs in the static pass. A manifest refuses each runtime package, and
each dev dependency off `PACKAGES_ALLOWED`. A TypeScript import names a path, a `node:` built-in or
a listed package. A page or SVG refuses each `<script>` from another host, or with a body (#1078).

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

**`koch advisories` asks npm for each lock, and the `npm` workflow runs it each Monday.** The
answer moves with no commit here, so `check` never runs it. `npm audit --package-lock-only
--include=dev --json` reads the lock alone, and each package that it names is a finding at the
lock, so the verb exits 1. Without `--include=dev`, `NODE_ENV=production` or `omit=dev` reads a
lock of tools as clean. `npm view` gives the latest release of each dev dependency, and one locked
below it prints a line that fails nothing. An answer that cannot stand exits 2, and so does a
named project with no lock, so the issue never closes for work not done.

- Each project takes one issue, labelled with its role and `curator`, as `head` does. Exit 1 opens
  it only beside the count of findings, since a crash of koch exits 1 too. The issue leaves out
  the lines of tools behind, so a new release of a tool never comments. Cost: a project that drops
  its lock leaves the matrix, so a curator closes its open issue by hand.
- Rejected: `npm outdated`, which prints `{}` over a lock with no `node_modules` (npm 10.9.9).
- Cost: one ask for each lock and for each dev dependency, 4.8 s over the three locks, 2026-11-27.
- Verified by `suites/test_packages_node.nim`, and by `nim r koch check` at `e6936a30`, 2026-11-28,
  whose one finding is held for `pga_visualiser`. By hand on 2026-11-27, the suite caught 131 of 132
  faults planted by the curator and six reviews, and the one missed changes no verdict. With npm
  10.9.9, the verb exits 0 over the tree, and `list-projects --all --node` names the three. It exits
  1 on a copy whose lock holds `lodash` 4.17.15. It exits 2 with the registry at a dead address, and
  on a named project with no lock. The issue step held in ten cases under a stub `gh`, bash 5.2.21.

## Driven checks

**The runner drives what the suites cannot reach, through the verb of that project.** `koch drive`
restores the checkouts and node tools of a project, then runs `tools/build.nim drive`. The verb
builds the page and drives it through held keys, wheels, right-button pans, two-finger pinches and
long presses. Testament tests rules, such as what a slide does to the pivot, and nothing in it
presses a key. So a rule wired to the wrong event is a defect that no suite here can see. A driven
check that the runner never runs is evidence only that its writer ran it (Article IX.6).

**Enrolment is the verb, read from the driver of the project itself.** `directoriesVerb` reads the
dispatch of `tools/build.nim` and selects the projects that name `drive`, the derivation that
`directoriesNode` uses one step earlier. `verbsDispatch` reads the dispatch of koch and of a project
driver alike, with the opening line as an argument. Koch cases over parsed options, and a
project driver over its first argument. Cost: a project that spells the verb otherwise is
passed by in silence, which is why CONTRIBUTOR.md names `drive`, `head` and `system` outright.

**It is a matrix, each project on its own pin, where `check-types` is one plain job.** `drive` calls
`web`, which runs `nim js` over `bridge.nim`, and that compiles project code and everything it
imports. So a project whose code only its own pin can compile fails on the compiler of koch.

The type check rests on a verb that compiles no project code, and `drive` breaks that condition.
So `koch drive` is planned like `test`, and `list-projects --drive` filters what `list-projects`
already selected. It inherits the scoping, `--all` and `--recent` from there.

- Rejected: one plain job on the compiler of koch, as `check-types` runs.

**The shared store is cached, and `build/fonts` is not.** `koch fetch-assets` fetches into
`~/.cache/koch/assets`, and that store is the repository's. So the cache keys on its
declaration, `curator/audit/src/assets.nim`, and the entry of `drive` serves each `drive` job.
The `test` job of `curator/audit` keeps an entry of its own. On the runner the
fetch is 6.6 s cold, and the copy into `build/fonts` is milliseconds, recorded 2026-09-11.

- Verified on the runner, 2026-11-16: the `drive` job of ricyso'o restored the entry of its key
  whole, 122,461,885 B, in about 2.6 s.
- Rejected: a cache of `build/fonts` keyed on the driver of a project, which keeps the cheap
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
forbids that for a check of the code. So the project carries that read as its own verb, `head`,
and `test` and `drive` hold the pin alone. `koch head` restores the project and runs
`tools/build.nim head` on its own pin, as `koch drive` does, and `check` never calls it.

**Enrolment is the verb, as for `drive`.** `carryingOnly` keeps the projects that `list-projects`
selected and whose driver dispatches the verb, and `drivenOnly` is that filter for `drive`.
`head.yml` asks `list-projects --all --head`, because a reference moves whether or not code changed.

**One issue stands for each project while its verb fails.** `head.yml` edits the open issue that
carries the marker of the project to the latest run. It comments only where the finding
changed, so a subscriber hears of a new head once. A run where the verb passes closes the
issue, and the next failure opens a new one. The finding is the output from the line
`== <project>`, which koch prints before the verb, so restore output never reads as a change.

- A failing verb is a finding for the issue, and the job stays green. The job goes red only
  where it cannot set up or post, and `watch.yml` reads that.
- Rejected: a lane on each push that may fail without blocking. It repeats one finding on each
  push, and a mark that never blocks is read by nobody.
- Rejected: a read of head inside `drive`. One commit then passes and later fails, and each merge
  of that project waits on a bump.
- Cost: the reference is read daily, so a pin may lag its head up to a day before the issue says so.
- Cost: the compiler arms, packages and Atlas cache of `head.yml` copy those of `drive` in
  `check.yml`. A workflow shares steps only through an action of its own.
- Verified by `suites/test_plan.nim` and `suites/test_projects.nim`: the filter, and a real
  driver whose `head` exits 1.
- Verified by hand against a stub `gh`, GNU bash 5.2, 2026-10-02. A failing verb with no issue opens
  one. The same finding the next day edits it and adds no comment. A new finding edits it and adds
  one comment. A passing verb closes an open issue, and posts nothing where none is open.

## Names

**The names check is knoller's, and the acronym check is the audit's, because it reads the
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
- The rename fixers of V.6, V.1 and V.11 stay in the audit, because they plan through the semantic
  pass (`## Semantic pass`). They read the spellings that knoller gives, `respelled` and `cased`.
  Issue #558 holds their move to knoller.
- Verified by `suites/test_names.nim`. Each rule of names prints its article where its sentence
  ends, as koch prints it. A word that a glossary lists passes.
- Verified by `suites/test_audit.nim`: the static pass reads the root and the project glossary for
  the acronyms of a module, a script and a package.

## Idioms

**The idioms of STYLE.md and Article X.5 are knoller's, and the audit keeps two of its own.**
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
- Verified by `suites/test_idioms.nim` and `suites/test_audit.nim`. Each rule prints as koch prints
  it, and each kind of Nim takes the idioms of any Nim code. The case as found on #753 passes, and
  a path after each kind of opener, a flag included, stays a finding.

## Knoller

**The fixers and the checks that read the text of one file alone are a project of their own,
`curator/knoller`.** Each module of audit that needs one imports the umbrella of knoller by a
relative path, as `koch.nim` imports audit. A sibling imported by its path is not a package, so it
needs no lock. The record of knoller holds the design of those fixers and checks.

- The checks of form, articles, names, idioms and fixed waits read one Nim file, and their rules
  come from `CONSTITUTION.md` and `STYLE.md` alone. So knoller holds them, as D3 a of #548 rules,
  and `knoller --check` reports them on any repository. Fixed waits are the one exception, since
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
- Knoller also reads the pin of a nimble file and serves the compiler of each pin. Audit imports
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

**The checker holds knoller, crier and bouncer as it holds itself, because koch compiles each.**

- The rebuild key of `.claude/hooks.sh` holds the source and the nimble file of knoller, then of
  crier, then of bouncer. `git rev-parse` prints the first path that HEAD lacks and stops. So the
  newest project comes last, each source before its nimble file, and an older branch keeps its key.
  Verified by `suites/test_hooks.nim`: a commit of the source of each alone builds the binary
  again. The key of the koch of the merge holds the same paths (Merge with base).
- A change to the source or the nimble file of each is a change of the checker. So it reaches a
  branch through the merge that `koch check` judges, and drift names it not. It selects that
  project for test, and each project that imports it, as a folder that another project imports
  does (Scoped checks). So a change to crier selects audit and knoller too. A change to a suite
  selects its own project alone. Verified by `suites/test_plan.nim` and `suites/test_base.nim`.
- Each pins the driver version, and `checkPinImported` reports a pin that differs, as
  `koch.imported-pin`. Verified by `suites/test_toolchain.nim`.
- The rule on dead exports reads the modules and suites of each too. Both rules read one list,
  `PROJECTS_IMPORTED`. Verified by `suites/test_checker.nim`.

## Findings

**Each check of koch names its rule by an id, and each finding prints through the renderer of
crier.** `checks.nim` names each check, and its id is `koch.` and the slug of its name, as
`koch.commit-subject-width` (D4 a of #1002). One check holds one id, whatever messages it gives.
A report of knoller keeps the id of its own rule (`toFinding`). `toNotice` reads a finding as a
notice, and `initNotice` cuts it into summary and actual (Renderer, in the record of knoller).

- Each verb of koch that reports takes the terminal form at a terminal, and else the line form.
  `--form` forces either one, and `koch check` passes it on to the koch of the merge.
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

- No suite runs the verb itself. Verified by hand with koch at `d17c0d8b`, 2026-11-30, in the folder
  of the PGA library at `7ef9f4db`: `koch fix --dry-run --root:. --branch:main pga.nim pga tests`
  wrote nothing and exited 1. In a pipe, it printed a row with its article at each line that
  `knoller --check` names. Then came 3 findings of `koch.compile-backend`, 3 of `name-cut`, and
  `39 findings in 6 files: 33 auto, 6 manual.` A real run in a copy, then a dry run, exited 0.
  With no `--branch`, on a detached `HEAD`, it ended `7 findings in 3 files: 7 manual.`, exit 1.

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
fixer of audit keeps the width guard, so a rename or a conversion that would widen a line stays.

**The verb refuses every write outside the scope of the branch.** Each path that a fix would write
goes through `checkScope` of `scope.nim`, for the branch that `--branch`, `BRANCH` or git names. One
path outside refuses the whole run, so a run writes all that it planned or nothing. So a curator
branch never writes contributor code, because `checkPropagation` refuses it. `main` passes scope as
the merge target, so a fix there writes freely.

- A refused run prints `Nothing written` where its rows would stand, and exits 1. Its sentence
  counts each finding of scope as `manual`, so it stays the last line and counts each finding, as
  in knoller. Verified by `suites/test_fixes.nim`, and by the run by hand above with no `--branch`.

**The verb reads what every verb that takes projects reads.** It reads named files or directories,
else the projects that `--recent`, `--all` or the change selects. A name that matches no file is a
finding, so a typo never passes as a fix of nothing. A root file such as `koch.nim` is in no
project, so only a name reaches it.

- Rejected: nimpretty, which sets one space before a trailing comment, where X.9 asks two, and a
  `;` between parameters, where STYLE.md §5 asks a `,`.
- Rejected: a fork of the layouter of nimpretty, a second formatter that drifts from the checks.
- Rejected: an AST printer, which loses the place of each comment and each layout that a hand chose.
- The Architect rejected these three, because each holds a rule twice: as a check and as a layout.
- Cost: a fix reaches only what a check names, and reading holds every other rule of layout.
- Cost: an aligned column of trailing comments loses its alignment, by the ruling above.
- Cost: a sorted bracket item changes the width of its line by the difference in length.
- Verified by `suites/test_form.nim`, `suites/test_idioms.nim`, `suites/test_blanks.nim`,
  `suites/test_declarations.nim`, `suites/test_wrapping.nim` and `suites/test_fixes.nim`, and by
  the suites of knoller for each fixer that moved there. For each fixer, its output has no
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
- A cut rename keeps each word that the glossaries list, as the case rename of the audit keeps it.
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
through `nimsuggest`, and the fixer of conversions, live in knoller, whose record holds them. The
audit gives the lookup what its tree holds (`symbols.nim`). The project of each file is its
directory, whose nimble file names the pin, and a root file takes the pin of the driver. The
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

**`koch fix` renames through the planner of knoller, with the scope and the words of the
audit.** `fixes.nim` reads each rename that the names check asks, with the words that the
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
alike (Article II.1). The fix verb of `koch.nim` passes the facts to `initContext`, as it passes
the answers of the semantic pass. The record of knoller gives each rule (`## Sibling markers`,
`## Pure routines` and `## Names of a package`).

- Each reader reads the project of a file as git lists it, with the checkouts of its lock.
- A file at the root lies in no project, so it asks for no fact. The readers of knoller read the
  whole tree as the project of such a file.
- The readers name no define, as D2 a of #886 rules for the command line. So rules 7 and 11 read a
  file under `tests/` without `-d:testing`, but the conversion pass names it (`## Semantic pass`).
- Rejected: a second reading in the audit with the defines of the stubs, since the counts of the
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

- The pin is that of the project that holds the file, and that of `curator/audit` for a file at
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
The rule stays in the audit, once, and the hook reads the fact of its event and names the check
that holds it. The events, each one a verb argument:

- `path` refuses a write inside the repository but outside the scope of the branch, before the
  write. It passes the name line of a moved lock, as `check-scope` does.
- `edit` runs the static checks after a write inside the repository, and returns the findings
  of that file as context. It splits them by the branch of the checkout and the lines that the
  branch changed, as `koch check` does. So a held finding never stands under "fix before push".
- `bash` refuses a commit or a push on `main` or outside the grammar, and a rewrite of pushed
  history. It holds a post made through `gh api` as `body` holds the post of a tool.
- `body` refuses a post that lacks the role line, or breaks the three English counts. It also
  refuses an issue titled as a commit, or one with no role label or with the label `coordinator`. It
  refuses a pull request body out of the form of the template, on each create and each update (Body
  of a pull request). It refuses a closing keyword before an issue outside a line of its own.
- `stop` refuses the end of a turn that pushed or posted and closes with neither the sign-off nor
  the working line. It logs a sign-off out of shape in any turn, or one whose group holds fewer
  items than the last that passed. It logs `#N` outside a link, and an article or a duty cited with
  no description (#1300). It refuses a sign-off whose turn read no queue, or sent no picture that a
  done row names (section Sign-off). It refuses a turn of `refresh` that reads a file of the charter
  in no copy whole (section Skills). At the end of each model turn, it holds some of the steps for a
  subagent of a kind (section Blocks of subagents).
- `agent` refuses an `Agent` call that no block serves, before the call runs (#1501). Its rule is
  that of `stop`, so a miss that the transcript shows never runs (section Blocks of subagents).
- `start` prints the role, the read order, each finding of drift, and each commit of a lock that
  lags `main` (section Dependencies). Then it prints the headings of the record that the branch
  works on, and the carried list. It prints at the start, at resume and after each compaction.
- `prompt` reads each message of the Architect, and names the skill of its moment (section Skills).

**`start` prints the reading order from the file of the role, so the list lives once.** The section
Read first of `CURATOR.md` serves a curator branch of either form, and that of `CONTRIBUTOR.md` a
contributor branch (`pathPrompt`). A line that names the file opens the list, since its item "This
file to the end" names no file out of its document. A checkout detached at a commit of `main` reads
as the root curator, who keeps it so (#1246). Its role line sends a delegate of another role, as the
coordinator, to its opening prompt. Prompts says what holds each role file to its heading.

- Rejected: a copy of the list in the hook, which drifts from the file of the role unseen.
- `hooks.nim` reads the file of the role (`readPrompt`), since no suite runs `main` of koch.
- Verified by `suites/test_hooks.nim`, for each arm of the grammar, a role file that lacks the
  heading, and a branch outside the grammar. It holds a checkout detached at `main`, off it, and
  with no `origin/main`. It reads the role file of a curator, a contributor and a detached checkout.

**A harness without these hooks gets the start context by a command, and reading holds the
rest.** `AGENTS.md` tells it to run `nim r koch hook start < /dev/null` at each start. That is
because `koch hook` reads standard input to its end, and `start` uses none of it. The git hooks
hold its commits and pushes, once a verb of koch sets the hooks path. Verified by hand on
2026-11-15, in a fresh clone at `c89a916f8`. There that command printed the start context of a
curator branch, with the reading order from `CURATOR.md`, and exited 0.

**`start` prints the headings of the record that the branch works on, each with the line where it
opens.** A contributor branch and a branch of one curator project read the record of their
project. `curator/<name>` reads the record of the audit (`pathRecord`). A delegate then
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
  reference. Cost: a commit message closes on a keyword too, and no hook reads it for this rule.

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
- Verified by `suites/test_tree.nim`, for the commit in a scratch repository of #380 as found.
  The suite also holds the root, a subdirectory, a path not yet written, a worktree and a
  directory in no repository. Fake inputs to the built koch use a detached checkout as the
  primary. They refuse a commit and a write there, and pass both in a scratch repository.
- Cost: only the first git command of a shell line is read. A second one with another `-C`
  is held to the branch of the first.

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
- No suite runs `main` of koch, so its call of the routine holds by hand. Verified by hand on
  2026-11-17, by fake inputs to the built koch in the repository of the figures. At `7b26e4b0e` koch
  refuses the name line with exit 2, and at `d1fe51d42` it passes it with exit 0. Another line still
  exits 2, as does the name line after `mv` alone, until `git add`. `koch check-scope` then passes
  the committed line.
- Verified by hand on 2026-11-17: 16 of 17 faults put on purpose into `hooks.nim` fail a test of
  #950. The one that passes drops the guard on the shape of the path, which changes no verdict.

**`hooks.sh` is the one shell file Claude Code runs, and it exists because no Nim can run
before it.** It reads the pin from the nimble file of this project, so the pin is stated once.
At the start it fetches the release tarball where no `nim` is on `PATH`. It writes PATH to
`CLAUDE_ENV_FILE` where that variable exists. Every hook command runs the koch that it built
into `binaries/`, and falls back to `nim r`.

The tarball is linux_x64, which is what the cloud runner of Claude Code uses. Verified by hand
on 2026-10-01, by a fake input to each event, before any delegate ran under the settings file.

**The built koch is keyed on its source at HEAD, so no hook runs a checker older than the
checkout.** The key is the object ids of `koch.nim`, `koch.nim.cfg`, the nimble file of this
project and `src/` at HEAD, kept in `binaries/koch.key`. A hook whose key differs builds again
first, so a commit, a merge or a switch of branch reaches the next hook. The key reads HEAD and
never the working tree, so an edit in progress builds nothing. The build writes beside the
binary and then renames it. A directory lock lets one build run, while a concurrent hook runs
the binary that it finds.

- Rejected: a key of file times, which builds again after each edit of the checker in the main
  checkout. Half-made code then fails that build on every hook.
- Cost: about five seconds of build where the key moved, and one `git rev-parse` on each hook.
  A lock older than ten minutes is one that a killed build left, and the next hook removes it.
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

## Git hooks

**The git hooks hold the push and the commit from any tool in the checkout.** `koch check`
writes the tree hash it passed on into `koch-check` in the git directory when the working tree
is clean. `pre-push` refuses a push whose tree differs. The git directory is the one that
`git rev-parse --git-dir` names, so a worktree, whose `.git` is a file, keeps its own mark.

A merge with the base can pass in the second tree (Merge with base). Then the checkout records
the tree of the branch, and never the tree of the merge. A push sends the commits of the
branch, so only that tree matches. A detached HEAD records no mark on either path, since no
branch holds its tree, and the second tree is detached. `suites/test_merge.nim` holds the mark
of the merge path, which `judgeMerged` writes.

`commit-msg` refuses a commit where `bash` does, a merge among them (#1248). Then it runs the commit
check over the new subject and the ladder. A merge passes that check, because git writes its subject
and the check excludes merges. Both hooks are two-line shell wrappers that call `hooks.sh`, because
git runs a hook as an executable and a binary is never committed. A clone reads them once a verb of
koch sets `core.hooksPath`. A tool that never runs koch reaches CI unchecked, so CI stays the gate.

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

**Each verb of koch points git at `.githooks`, so each harness that runs koch gets the git
hooks.** `main` calls `setPathHooks` before it dispatches, whatever the verb, as the Architect
ruled on #891. The setter reads `core.hooksPath` first, and writes it only where it differs.
So hooks that run at the same time take no lock once it is set. It prints nothing, because CI
reads the output of `list-projects`, and a hook answers on standard output. A failure of git
fails no verb, and that covers a lock that another run holds.

- The path is relative, so git finds `.githooks` at the top of each worktree, and one write
  serves each one. A write of the config leaves the tree clean, so the mark of `koch check`
  stays safe. No workflow commits or pushes, so CI runs no git hook.
- Rejected: a verb of its own, which reaches only a harness that follows an instruction.
- Cost: one read of git on each run of koch. A person who removes the value gets it back at the
  next verb. A harness that sets a global hooks path of its own loses it in this checkout.
- Verified by `suites/test_tree.nim`, over real git in scratch repositories. It covers a path
  unset, another path, the same path, and a lock that another run holds. It also covers a
  directory in no repository, no git on `PATH`, and a worktree. Under that lock, in that
  directory and with no git, the setter raises nothing and writes nothing to descriptor 1 or 2.
- No suite runs `main` of koch, so a check by hand holds its call of the setter. Verified by
  hand on 2026-11-15, in a fresh clone at `c89a916f8`: `koch list-projects --all`, with koch
  built from that clone, set the value. It printed its JSON alone, wrote nothing to standard
  error, and left the tree clean.

## Paths of write hooks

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
  or a block. Rejected: a diff of each error, which showed the Architect each error twice.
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
- The role line reads the branch of the primary checkout, as `body` does, and not the checkout
  of the call. A subagent never posts, so each post speaks for the delegate.
- Cost: a mutation through `gh api graphql` reads as no post, so reading holds its body.
- Cost: `stop` reads no file, so an `--input` file counts as a body where its JSON holds none.
- Verified by `suites/test_hooks.nim`: each endpoint of the map, each source of a body, and each
  body that the hook cannot read. Real files are read, refused and fixed.
- Verified by hand through koch built from the branch, 2026-10-04. A body file with a sentence
  of 27 words is refused, and the fixed file passes.

**`coordinator` is a role string that no branch names.** `isStringRole` accepts it, so a sign-off
row or a decision class may name the coordinator as the role that acts. A hook compares a role line
with the branch only where the branch is in the grammar, and the coordinator holds no branch. An
issue that carries the label `coordinator` is refused. A brief carries the label of the role that it
starts, and no item is the work of the coordinator. Verified by `suites/test_hooks.nim`.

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
- The label of an option and the letter of the pick may stand in bold, as the card of #844 sets
  them. The check reads each item with bold taken out, since bold changes no word that it reads.
- Rejected: a fenced block of YAML, which renders as no table and skips the `english` check.
- Cost: the check reads shape, and never whether a decision says anything or an option is honest.
- Cost: `stop` cannot tell the coordinator, with no branch, from a delegate. A turn of the
  coordinator that posted, whose message is the digest, is asked once for a sign-off, then passes.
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
  carried tag. A ⚠️ row names a decision of the block by its whole name, and a ⏸️ row names none.
- `GUIDE.md`, State markers, gives each marker its family, meaning and places, and a suite holds
  that table to the hook (#1425). Choice: what concluded sorts first, then what waits on time, an
  event, a ruling, an act and a fix, then the next step. Cost: a delegate learns an order of 13
  states, and a row out of it takes a finding. Cost of the families: Noto Color Emoji draws ⏭️
  and ⏸️ orange, outside their blue family, as measured on 2026-12-12 (7657197720 of #1425).
- The tag of a carried rule stands in the second cell, as `carried 5` or `carried 3 and 4`. Each of
  the six rules stands beside an item, or by its tag in the ➖ row outside a pull request, never in
  both. A rule may stand beside two items, since one rule can concern two pull requests.
- Past twelve rows, the done rows of one pull request fold into one row that names its first and
  last item, as `☑️ 1–5.`. A fold holds done rows alone. No check holds the ceiling, since rows
  that wait cannot fold, and a cap would report a sign-off that no fold can bring under it.
- A table with a header out of shape is named once. Then the check reads no row of any table and
  no carried rule. So the table of five columns gives one finding, for its header alone.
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
sign-off. The coordinator reads `architect` instead, since no item carries its role. The check reads
every turn, as the check of `#N` does, because a sign-off can close a turn that posted nothing.

- A read is a call of `mcp__github__list_issues` whose `labels` hold the role, or none, and
  whose `state` is not closed. That tool returns both states where none is given. A shell read
  counts through `gh issue list`, and through a `gh api` list of issues with its query. `stop`
  reads their filters as `gh` reads them, and each of them lists open issues alone by default.
- A refusal asks for the read, and no diff. What waits in the queue can change the sign-off, so
  the delegate takes it first, and names it in one line.
- Rejected: a ledger report of an unanswered request, which lands a day late in an unread queue.
- Cost: the hook sees that a read happened, and never that the delegate took what it showed.
- Cost: a read through any other tool, as a search, counts for nothing.
- Verified by `suites/test_hooks.nim`: the case as found, each form of read, a closed state and
  another label, the coordinator, and the reason of a refusal.

**A done row of carried rule 4 or 5 that names a picture follows a file sent in the turn of its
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
- The hook matches a group by the number of its pull request, and counts its items. An item
  keeps its place when its words change, as the Architect ruled (#844, question 2). So a row
  that moves to another group leaves the group that it left one item short. The work outside a
  pull request is a group too. A fold counts as each item that it names, and the ➖ row as none.
- A sign-off whose groups do not read, as one that lacks a part or links no pull request, takes
  the findings of its shape alone. Each group that it holds would read as dropped. So a group
  that it drops goes unnamed until the next sign-off, which is compared with the base before it.
- Koch reads the subjects only where an earlier sign-off exists, which `isSignoffEarlier`
  decides. A failure of git reads as no subject. Verified by `suites/test_hooks.nim` for that
  decision, since no suite compiles koch.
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

## Blocks of subagents

**`stop` holds steps for each subagent of a kind at the end of each model turn.** `GUIDE.md`,
Prediction, critic and reflection, gives the steps of #962, #969 and #1028. `checkBlocks` holds a
prediction and its tables before each call, a reflection after each report that asks for one, and
a quote in each row. It reads each turn, as a prediction writes nothing. Reading holds the rest.

**A model turn ends where the model stops**: at the last entry of a message, by `message.id`, whose
`stop_reason` is a string other than `tool_use`. The harness writes each item as an entry. An entry
with no id is its own message. Each entry after the last message stays in the turn.

- A `user` entry of text opens no model turn. The harness writes a skill body, a compaction summary
  and a restart notice that way, inside a turn whose model goes on. So the block checks read model
  turns, and each other check of `stop` reads the turn that `parseTurn` reads.
- An entry with no `stop_reason`, or with one that is no string, ends no turn. Assumed: a harness
  that streams writes no reason before its message ends, and the last entry still ends the turn.
- Verified by `suites/test_hooks.nim`: a skill body after a call, each reason of a stop, and two
  entries of one message. It also holds an entry with no reason, and one whose reason is `null`.

**A kind is the `name:` of the front matter of each `*.md` template under `.claude/agents/`.**
`readKinds` reads them at each stop, so a new template is a kind at once, and no list goes stale. A
missing folder gives no kinds, and an indented `name:`, of an inner map, names none. A type that no
template names, as `web-fetch`, is tool use, with no step. The read is in `hooks.nim`, as no suite
runs koch's `main`. Verified by `suites/test_hooks.nim`, over a scratch root and its templates.

**A block is a heading line `## Prediction` or `## Reflection`, stripped, in an `assistant` item of
type `text`, outside a fence.** It runs to a heading of level 1 or 2, a working line, or the end of
its item. A heading is `#` or `##` then a space, so `#962 holds` ends nothing. Fences of `fencedOut`
read over the joined text of an entry and stay blank in a block, so one over two items reads right.
Verified by `suites/test_hooks.nim`: each end, a fence in a block or over two items, and each
heading that opens none. Cost: a heading in a tilde fence or indented code opens a block.

**A block names a kind in its line `**Subagent:**`** (comment 7017187857): the first word after it,
on the first line that opens with it (`kindNamed`). The label reads in any case, with its colon
inside or outside the bold (comment 7027197745). The word drops case, backticks, bold or italic
marks, and one final comma (comment 7022770415), full stop or colon (7027197745), so
`**subagent:** Builder. of the fix` names `builder`. A block with no such line or word names none.

- Choice: the line may open after an indent, so an indented block serves too. Rejected: the first
  column alone, which refuses such a block. The label keeps its other marks, and the word each other
  mark, as the rulings name these alone. So `__Subagent:__`, `builder;`, `~~builder~~` and
  `builder,,` name no kind, nor a word with a backtick inside it, as a mark drops only at the ends.
- Verified by `suites/test_hooks.nim`: a law of each kind in four cases, in each mark, with each
  final mark or none, after five labels. It holds an indent, no space after the label, and a later
  label line. As no kind, it holds another word first, a plural, other marks and another label.

**A call of a kind takes a block that names its kind, of an earlier model turn, where no subagent
starts between them.** It looks back from the turn before the call, past each turn that starts no
subagent, at any count (comment 7014974932). A turn that starts a subagent ends that look, and its
blocks are no evidence (`D2 a` of comment 6982373798). The call takes the free block of its kind of
the nearest turn, and inside that turn the earliest (comments 7017187857 and 7027197745).

- Each call ends those turns, `web-fetch` too, which stands in for a tool (comment 6974524232).
- Each prediction is the last message of a turn of its own (comment 6980006567). So a block in the
  turn of its call is no evidence (comment 7014974932). A reply to a refusal, or a wake by another
  event, can come between a block and its call, and the block still serves it.
- Calls of one turn take blocks in their order. An exempt call, of `critic` or `resolver`, takes
  only a block of its kind (comment 7017187857). The prediction of a critic is optional (comment
  6975216328). No comment exempts the resolver: that is a choice, since it marks a prediction.
- A missing prediction asks for no block, because a block after the call is no evidence (comment
  6979936148). The finding names the kind and the `description` of the call. Where free blocks of
  the turns that the call looks back over name another kind or none, a hint gives what the nearest
  names. A block before the call, in its turn, adds that a block stands in an earlier turn. Thinking
  with no text before the call adds that a block in thinking reaches neither the chat nor the hook
  (`D3 a` of comment 6982373798). A block or thinking after it adds no hint.
- A call of an earlier turn is held only at its own stop. A change to the prompt of a running
  subagent takes no new prediction (comment 6975348319), so `stop` asks for none.
- Verified by `suites/test_hooks.nim`: the pass, each refusal and hint, and no hint after the call.
  It holds each kind here by name, tool use, and a block of one kind before a call of another. It
  holds a reply, hand-back or message of the Architect before the call, up to nine turns back. It
  holds a call of each type or none between, and each layout of one or two blocks to a turn or two
  text items. An exempt call takes no block before a builder, and the nearer of two of its kind.

**An `Agent` call whose result has `is_error` and no `agentId` is skipped** (comment 7022770415). So
it takes no block, ends no turns that a later call looks back over, asks for no block, and its
result is no report. `usesRejected` reads it, and `toSubagents` drops the call before it reads that
entry as a report. A call that launched names its subagent, so it keeps its effect, also with
`is_error`. Cost: a call that starts a subagent and then fails with such a result is skipped too.

- Assumed: the harness writes such a result only for a call that it rejects, so the call starts no
  subagent. Probe Q5 gives the shape. The copy of the transcript read on #962 holds no `Agent`
  result with `is_error`.
- Choice: `agentId` is read from `toolUseResult`, as for a report, and `is_error` from the item of
  the result, as `true` alone. A text, an empty id or no field names none.
- Verified by `suites/test_hooks.nim`: probe Q5 of the critic of D1 c, each call type against each
  result, and a critic in the foreground. A launch before a rejected call keeps its block.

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
  read and no id each exit 0. No suite runs `main` of koch, so its call of `checkAgent` holds by
  hand alone.

**Each report of a kind in `KINDS_REFLECTED` takes a `## Reflection` heading of its own after it**
(comment 6974524232, `D1 b` of #1117). Reports take headings earliest first, so n reports need n
headings. The kinds are `critic` and the four with no critic: `reviewer`, `researcher`, `surveyor`
and `driver`. A report is a `user` entry whose `origin` holds kind `peer`, such a name and
`handback` true. It is also an attachment `queued_command` whose `origin` holds both, for a
hand-back in a turn. Or it is a result of a call of such a kind whose `run_in_background` is false.

- A result with the status `async_launched` is a launch notice, and no report. A result whose
  `agentId` is the `from` of a later hand-back points at it, so the pair is one report. A hand-back
  of another subagent points at no result, and a result with no `agentId` at no hand-back.
- In the last text of the turn, a heading counts only above the first `## Sign-off` or working line
  (comment 6974524232). The working line also ends a block, so one read serves both.
- Choice: a builder, an investigator and a measurer ask for none, as the report of their critic asks
  for it. Reason for the other four: a lost reflection would drop its rows in silence.
- Cost: a batch of reports reflected once takes a refusal at each stop of the batch. The hook cannot
  tell a hand-back that asks a question from a report, so it asks for a reflection there too.
- Cost: a call with no `run_in_background` runs in the background, so its hand-back, and not its
  result, reports. Rejected: no field as the foreground, which makes each launch a report.
- Verified by `suites/test_hooks.nim`: each shape and entry that is no report, a pair, a hand-back
  of another subagent, two reports, and the five kinds. It holds each order of sign-off and working
  line, a fence, two sign-offs, and two working lines around a reflection.

**The block findings take a part of their own in the refusal, after the closing line and the
queue.** Each thing that it asks for is new text, so it asks for no diff. It asks that the reply
name each missing prediction as a miss, with no block (comment 6979936148). It asks for each
missing reflection now, and each part refused again. Verified by `suites/test_hooks.nim`.

**Costs, which reading holds:**

- A block in a turn after its call serves a later call of its kind, where no subagent starts between
  them. A block in the turn of its call serves none. A cell may quote a block of another call.
- A block of a later turn replaces one of its kind of an earlier turn (comments 7022770415 and
  7027197745). So of two blocks for two subagents of one kind, the first call takes the block of the
  nearer turn. Verified by `suites/test_hooks.nim` (probe F4, and C12 inside one turn).
- The block check reads headers, columns that quote, `State` and `Result` of a number and the line
  `**Subagent:**`, not whether the resolver ran. It holds two rules for forecasting of `D1 a`
  (comment 6982373798). Estimate cells rise, each judgement holds its side, 51% to 98% (#1117), and
  the state of an estimate fits its value (#1175). Each judgement names `some`, `none` or `other`
  under `Form` (#1515), as `formCell` reads it exactly. It never checks whether a judgement meets
  its criterion (comment 6982623146), or the effort of a critic (comment 6977822742). Nor does it
  check that a quantity in a range stands as an estimate (#1413).
- The hook never reads one choice of the guide that no comment holds. The delegate answers the
  resolver in the turn of its report, after the reflection.
- A reply to a refusal passes unread, as the stop branch of `koch.nim` reads `stop_hook_active`. So
  the hook never holds a call, a report or a reflection in it (`D4 a` of comment 7016134603). The
  next stop holds only its own turn. No suite runs `main` of koch, so a run by hand verified this,
  which `Pruned` holds. A `builder` with no block in a reply passes, as does the next stop.
- A call of a tool other than `Agent` is no call, so a harness that names it otherwise gives none.

## Quotes of claims

**A block of tables gives each claim a row of its own, as D1 a of #1028 rules (comment
7218520265).** The design is that of comment 7200557915, on comments 7194411522 and 7196051993.
Each table takes the columns of its form, as `GUIDE.md` names them, and each claim holds its
criterion in its own row (#1466). The hook reads each claim and its criterion from its row.

- A table is a run of lines that open with `|`, and the hook reads columns by name, in any order. So
  the bold label and sentence above a table read as no row. The claim is the whole cell of its text,
  collapsed. A judgement takes the confidence of its `%`, and an estimate 90%. A table of claims
  holds `#`, `Judgement`, `Estimate @ 90%` or `Resolution criterion`, as `GUIDE.md` says, and
  refusals of one name them. Choice: `#` makes one, so a header one character off is refused.
- At the stop of its turn, `findingsPrediction` refuses each part of a block that `GUIDE.md` lists.
  A block written again in the reply serves the call (comment 7027197745).
- A block holds at most 5 judgements and 5 estimates (`D1 b` of #1413). It holds at least the three
  numbers and 2 claims beside them (`D2 c`). A count whose 5th and 50th stand at 0 does not rise, so
  a claim of none stays a judgement (`D3 a`). Only the numbers take tokens and cost (`D4 a`). They
  close the estimates by number, as the log reads them (`D6 a`). Choice: `findingsCount` runs once
  the tables read whole, as the unit of each estimate names its number.
- Choice: a block after its call is no evidence, so the stop of the call is too late. The cells rise
  strictly, as a number that does not rise takes no score. A bullet and a row share keys of the log.
  Each bullet with no indent reads as a claim, one with no mark too (comment 7017902016), so one of
  the basis is refused too. Rejected: a check of the sentences, and a key of its own for each form.
  Rejected too: a table of criteria apart (comment 7196051993), read by number, as #1466 rules.
- Cost: an unmended block serves its call, and the log keeps one of a bullet and a row of one
  number. A header with none of those columns, as `| No. | % | Judgements |`, reads as no table.
  A block of bullets takes no count, so an older charter escapes it. A block with criteria apart,
  the form before #1466, takes one refusal, and later reads as one with no claim.
- Verified by `suites/test_hooks.nim`: the case found, with no sentence, each refusal and each block
  written again, samples of `GUIDE.md`, and each order. It holds each column of a form dropped or a
  character off, and each that makes a table of claims or none. It holds each cell under `#` and
  each cost above. It holds the count of each set of numbers beside up to 6 judgements and 3 counts.
  It holds each order of the numbers by row and by number, and a count or time on each side.

**A value is `$` of cost, digits, `k` or `M` of scale, then `s`, `min` or `h` of time** (comment
7194411522). A space stands before that symbol, as SI writes it (#1090). `valueAt` reads it, and
refuses both marks of cost and time, or a letter or a digit after it. The scale moves the point
before the digits parse, so `39.1M` reads 39,100,000 exactly. Time reads in minutes. Bare cells are
tokens where the text holds `tokens`, else a count.

- A group of three digits follows a comma or one space, and a scale may follow one space, as `M` or
  `million`. Choice: `39.1 M` and `39 100 000` read whole, as a refusal costs a reply. Rejected: a
  refusal of each. `isRunOn` refuses a result whose value a space and a digit, or a word of one
  letter, of time or scale, follow. A rune of no width reads as a space.
- Choice: a mark and a digit after a value make none, as `39 100,000` or `1.234.567`, and a space of
  Unicode opens no group or scale. Tokens and counts take a point only where a scale moves it, so
  `170.000` gives none. A glued mark of time, as `12m`, gives none (SI Brochure, 5.4.3). So does `m`
  after a space, the metre of SI. Cost: a scale it lacks, as `bn`, is text, and a space joins three
  digits of another figure as a group, as `5 100-line files`.
- Verified by `suites/test_hooks.nim`: each mark, form of digits and scale, glued or after a space,
  and a letter, digit or mark after it. It holds each unit, mix and order of the cells of an
  estimate, and each cost above. It holds four spaces of Unicode and six runes of no width.

**A row of a table with column `#` names its claim by number, and quotes its text whole.**
`isQuoting` holds both, as D5 b of #969 holds a cell to a whole claim. A row of `No prediction`
passes whatever its number. An estimate marked ✅ or 🚫 opens its cell under `Result` with a value in
its unit (`outcomeResult`), so `15, inside` gives no minutes. One marked ➖ or ⬜ needs none. A table
with `#`, `Judgement` or `Estimate @ 90%` whose header holds no form of a reflection is refused.

- Choice of the delegate: a row that quotes a part of its claim is refused, as no ruling lets a row
  quote a part. Rejected: a match by number alone, which design c of #1028 offered.
- Verified by `suites/test_hooks.nim`: a number of another claim or none, a part, whitespace, an
  empty row, and `No prediction`. It holds no table, an empty one, each state, result and header.

**An estimate names its range in its text, and a missed result the side of its value** (#1175).
`findingsPrediction` refuses an estimate whose text lacks a value, ` to `, then a value, each equal
to its cell (`isRanging`, D1 a). `isSided` holds a hit with no arrow between the bounds, each bound
inside. A miss takes `↑` right after its value above its 95th, or `↓` below its 5th (D2 b).

- Choice: a first value may stand bare, as `5 to 30 min`. A text may name its 50th or a second
  range too. The state is held too, so a miss inside its range is refused. A word such as `inside`
  passes. Cost: a range in other words, as `5 to 30 minutes` or `100k–300k`, takes a refusal.
- Verified by `suites/test_hooks.nim`: each unit, each bound off or swapped, and other words
  between. It holds each side, bound, state and mark after the value.

**The hook still reads a block of bullets alone, and the first table of a reflection with column
`Predicted`, which `GUIDE.md` names.** Choice of the delegate: a delegate at the merge may hold one,
and no block written after its call replaces it. A row with `#` quotes a bullet by its position, and
a cell under `Predicted` a claim of either form. Its refusals cite this section. Cost: two readers.

- A hit or missed number of bullets opens its result with its value in the unit of its text
  (`unitText`). The value is bare, as its percentiles are, or marked (`outcomeBullets`). A bare
  value with a scale is no cost and no time, as `15 M`. The hook refuses each other result, as a
  label, marker or word before a value has no closed form. The log reads it as none.
- The log holds 351 scored numbers at `eb79c7ef` (`fixtures_claims.nim`). Of their results, 148 read
  the logged value, and 17 four places of a row of cents. The hook refuses 186, each opened by a
  label or marker. Verified by `suites/test_hooks.nim` and `suites/test_claims_log.nim`.

**A cell under `Predicted` is one whole claim of a block that a call took, or `No prediction`.**
Comment 6975486646 rules the quote, and 6980006567 that it quotes only a block that a call used.
Comment 7016134603 holds a cell to one whole claim, with or without its label, and 7015791554 rules
`No prediction`. Comments 7018501890, 7022872980, 7023048202 and 7027197745 rule where a claim of
bullets ends and its label. The check reads each reflection of the turn, below the sign-off too.

- A cell equals a claim, or the claim without its label, and no other run of words. So a part, a
  claim with its confidence, another label before it, and a change in the case of one letter are
  each a finding. A part passes only where it is itself a claim of a block that a call took.
- `No prediction` passes in that case of letters alone, with a block or none. No table of claims, a
  table with no row, and an empty cell are each a finding: a choice, since each quotes no claim. The
  finding of an empty cell names `No prediction`, as a row of a miss.
- A cell and a claim read whitespace runs as one space, and `\|` as `|` (comments 7016134603 and
  7022872980). Two backslashes before a pipe read as one. `No prediction` collapses, a choice.

**A claim of bullets is a bullet with no indent that opens with `- `, `* ` or `+ `.** It runs to
the next blank line, bullet at any indent, other item, or the end of its block. No comment names
this read, which takes a bullet at the top level, as Markdown reads it.

- Choice: each marker opens a claim, as Markdown opens a bullet with each. A line with no indent
  goes on with the bullet above. A nested bullet, below the top level, ends a claim and opens none.
- Choice of the delegate: a line right under a claim that Markdown opens as an item ends it, as
  Markdown reads a new item there. `isItem` reads a marker, or one to nine digits then `.` or `)`,
  then a space, a tab or the end. From an indent of two columns, only a marker or a number of value
  1 with text after it breaks the claim, as Markdown does. Rejected: each number at each indent,
  which cuts a wrap of `2. `, and the text `1` alone, which keeps `01. c` in its claim.
- Verified by hand with pandoc 3.1.3 of GFM, on 2026-11-19, for each form at each indent up to six
  columns. On 2026-11-20, pandoc gives the verdict of the law for each of its cases, which the test
  counts as `lines`. Verified by `suites/test_hooks.nim`, for each form at each indent up to five
  columns, a tab as four. The law runs under a claim on one line, and under one that wraps once.
- Cost: from six columns, Markdown reads such a line as text of the claim, yet it ends the claim.
  An indent of one to three spaces, `1.`, or a tab after the marker opens no claim. A bullet that
  is no claim, as a question, reads as one. Verified by `suites/test_hooks.nim`.

**A claim with percentiles ends at them, and no percentage in brackets ends it** (comment
7023048202), since its percentiles state its confidence. Choice: they end it only as the first mark
of its bullet, since after the criterion they belong to it. Rejected: percentiles wherever they
stand, which run a claim on into its criterion. Verified by `suites/test_hooks.nim` (probe F11).

**Each other claim of bullets ends at its confidence, the last percentage in brackets before its
criterion or its end** (comment 7018501890). Else it ends at its criterion (comment 7016134603),
else before one final full stop (comment 7017902016). So `- a (4%) b (70%).` gives `a (4%) b`.

- A percentage in brackets is a space, `(`, digits, a point and digits where it has a decimal part,
  then `%)`, as `(62.5%)`. Choice: `(70 %)`, `(about 70%)` and `(.5%)` are none, since a looser read
  ends a claim at a figure of its text. Probes M1, M2 and M6 hold the confidence.
- Choice: `, as the 5th` and `, as the 10th` open percentiles (comment 7191274618), in lower case.
- `. Resolution criterion` opens a criterion, plain or with up to three marks of emphasis (comment
  7027197745). Choice of the delegate: it reads in any case, so no percentage after it ends a claim.
  Rejected: the words of the samples alone, which end a claim at a percentage of such a criterion.
- Cost: a criterion in another form is no mark. Such a form follows a semicolon or a comma, opens
  the next line with no full stop, or is plural. So is one with no space after its full stop, four
  marks or more, or a strike. Verified by `suites/test_hooks.nim` (probes F02, F03 and F07).
- Cost: `` `. **Resolution criterion:**` `` in a claim ends it. Verified by `suites/test_hooks.nim`.
- Rejected: the first percentage as the end, which refuses a claim with a percentage in its text.
- Cost: a percentage in brackets after the confidence, before a mark or the end, is the last one.
  So the claim of `- a (70%), as 2 of 54 (4%).` is `a (70%), as 2 of 54`. Verified by
  `suites/test_hooks.nim` (probe F20 of the critic of the claim build).

**A label is any run with no space that opens with a capital from `A` to `Z`, then `: `**. It stands
plain or in a bold form of `FORMS_LABEL` (comments 7022872980 and 7027197745). So `__Judgement__:`,
`***Judgement***:` or italics make none. A cell may drop it from its quote (comment 7016134603).

- Choice: a label opens a claim, as no comment says where it stands, and each bullet of the form
  opens with one. Rejected: a label anywhere, which drops words before a capital word and colon in a
  sentence. Rejected: the text before the first `: `, which passes the part after an inner colon.
- Cost: a capital word and a colon that open a claim make a label, as `Koch: the check passes`. So a
  cell may drop that word. Verified by `suites/test_hooks.nim`, with probes M3 to M5, F21 and F22 as
  found, and each refusal, whitespace, `\|`, each mark, wrap and marker.

## Log of claims

**`stop` adds each scored claim of a reflection to the log of its role.** A log is `claims.txtpb`, a
`Log` of `src/claims.proto` as text, one `Claim` to a line, beside the record (#964, comment
7016211726). A row names as project the role of its branch, and its delegate by `sessionId`.

- Each UUID of a new row is a TypeID of its field (#1454): `delegate` of `sessionId`, `entry` of the
  `uuid` of the reflection. The reader derives key and address from `delegate`, `entry`, `row` and
  `position`. `claims.proto` reserves the fields `key` and `address`, so no hand edit makes a stored
  copy disagree with the fields (#1442). A key keeps its UUID in the text of RFC 9562, so each hash
  of a prior names its row. By `cmp` on 2026-12-18, each of the 1,821 rows of the three curator logs
  derives its stored key and address.
- A judgement stores its form in field 23, and the figure of the map of its form in field 24
  (#1515). Section Scores of claims gives both.
- Each earlier row stays as written, since `D3 a` of #1491 asks for a new version of the schema and
  no rewrite. The reader reads its bare delegate beside its stored key and address, and refuses one
  that differs, or a bare delegate with no key. A `sessionId` or `uuid` of no UUID gives no row.
  Verified by `suites/test_claims_log.nim`.
- Rejected: a rewrite of each log. It changes each line, so `union` keeps both forms where a branch
  forked before it adds rows. Cost: earlier rows keep bare UUIDs until a roll folds them, and
  `protoc` 3.21.12 drops a reserved field.
- A claim is a row of a table of claims of a `## Reflection` of the current model turn, below a
  sign-off too. It quotes a claim of a block that a call took (`isQuoting`). `No prediction`, a row
  that quotes no claim, and a cell under `State` with no marker give none. The hook refuses such a
  cell, as `❌` (#1420). Rejected: a log that reads `❌` as a miss, which no rule gives. Cost: a turn.
- A ⬜ row with a cause or an arrow takes a finding, as its claim has no result yet, and a miss
  takes 🚫 (#1425). The log stores states by name, as `STATE_MISS`, so it needs no rewrite.
- The claim takes the latest call before the reflection whose block holds it, of the kind that its
  line `**Subagent:**` names, else of any kind. A claim of a block of a critic takes the critic.
- The kind is the `subagent_type` of the call, and the effort is its input `effort`, else the
  `effort:` of its template. The model stays empty, as D1 b of #1025 rules. The state is the marker
  under `State`. The confidence is that of the row of the block, `%` or 90% (comment 7200557915).
  Else it is that under `Confidence` or `%` of the reflection, since a bullet states none apart.
- The tokens are the value right before ` tokens` on the line `**Subagent:**`, and the cost the
  value at `$`. Each reads as a cell reads it, after a space and in no mark of emphasis or code. The
  tokens take no group after a space. A `critic` that the line does not name reads `**Critic:**`.
- The hook refuses a line `**Subagent:**` of no tokens or no cost, or two of either, as the log
  writes neither. A full stop, a blank line, a label, a break, HTML or another block ends the line.
  Cost: a line with no full stop runs on into a sentence under it. Rejected: groups after a space,
  as `round 2 170 000 tokens` reads 2,170,000. It passes the line `**Critic:**` and a reflection
  with none. Verified by `suites/test_hooks.nim` and `suites/test_claims_log.nim`.
- An estimate takes the percentiles and the unit of its cells, and the value that opens its result.
  `Number` holds the unit under field 5, as the design gives it to the cells (comment 7194411522),
  and the text need not name it. A number of bullets takes the last three numbers and unit of its
  text, and its result alike. So one claim in either form gives one row but its text, with a result
  of the form of the tables. The scorer reads the unit of an older row from its text.
- A row takes the cause of a miss, or of a hit at 60% or less, under `Cause`, apart from `Result`
  (XII.14, #1216). The hook refuses an empty cell or a placeholder, as `-` (IV.4), also in a row of
  `No prediction` (comment 7466945693). `Cause` stays out of each form, as a table with no such row
  needs none. Rejected: a table `| # | Cause |`, read as claims. Cost: older rows hold no cause.
- Verified by `suites/test_claims_log.nim`, over a `reviewer` and `critic`, a `critic`, three calls
  of one claim, the case as found, and one claim in both forms. By hand on 2026-11-20,
  `koch hook stop` at `176d9e7a` read the input `effort` of a background call on #963. Assumed: so
  does a foreground call. Both suites hold the cause, and `suites/test_hooks.nim` each refusal.

**`stop` adds a row of kind `pick` for each ruling on a ⚠️ decision of the last sign-off before
it.** D2 b of #1435 rules it (comment 7685360788). `choice` holds each option as one block of its
chance and label (#1441D3 a), and the letter ruled (#1441D2 b). The confidence is the chance of
option a. `rulingsIn` reads a ruling where `GUIDE.md` says. Rejected: a claim of the recommendation.

- A block ties each chance to its label, and a letter shows the option ruled, `a` too. Rejected:
  two lists, which a writer can fill to two lengths, and an index from 0, which text format leaves
  out for `a`. Each repeated field takes one list, in a prior too (#1441D6, #1441D7).
- Cost: a ruling in other words, as `Go with D1 b`, gives no row, nor does one on a decision whose
  chances fail the sign-off check. A later `a` reads as an article, so `D1 b, unless a is cheaper`
  rules `b`. Assumed: a harness may write a typed `/rule` in tags, as `suites/test_hooks.nim`
  models, though each transcript read on 2026-12-14 holds plain text.
- Verified by `suites/test_hooks.nim` and `suites/test_claims_log.nim`. By hand on 2026-12-17,
  `koch hook stop` at `eafaaacb0` wrote one row for `/rule 35D1 b` and committed the log alone. A
  second stop and a reply wrote none.

**The branch of the checkout names the log, in the scope that its role may write.**
`contributor/<domain>/<project>/<name>` and `curator/<project>/<name>` write `claims.txtpb` at the
root of the project. A root branch `curator/<name>` writes `curator/audit/claims.txtpb`, as
`checkLayout` takes only the index right under `curator/`. Each other checkout writes
`~/.cache/koch/claims/waiting.txtpb`, with the project that its role names (`projectBranch`). A
rest branch names its role, so the rows of a resting delegate keep its project (#1491D4 a). A
checkout that names no role gives `curator`: the detached checkout of the root curator, and a tool
branch.

- `nim r koch claims` on a work branch moves the waiting rows of its project into its log, and
  commits that log alone. A branch of a curator project takes the rows of `curator` too, so the
  rows of the root curator ride in it (#1494). A moved row keeps its project.
- Each row leaves the waiting file once `HEAD` holds it, and the file goes once it holds no row.
  The push hook refuses a push of each work branch while rows of its project wait. So the rows
  ride in the current pull request, or in the next one (#1491). Verified by
  `suites/test_claims_log.nim`, but for the read of the file in `koch.nim`.
- Cost: a push after a turn that wrote rows runs `koch claims`, then `koch check` again. A tool
  branch names no role, so a row that a contributor writes there takes `curator`. A row that
  another delegate writes while `koch claims` writes the file is lost.
- Rejected: `stop` commits the rows into the worktree whose branch holds the newest commit. A ready
  pull request may take no more pushes, so that commit can stay local.
- Rejected: a rest branch writes its rows into the log in the tree, with no commit (#1491D4 c). The
  rest branch then shows a change, and `git merge --ff-only` refuses it where `main` changed that
  log.
- A new log opens with a comment that names its schema. `stop` writes no row whose key the log or
  the waiting file holds, and a failed write refuses no turn.
- A stop that refuses writes no row (#1380). Its reply always passes (`verdictStop`), and reads the
  refused turn too, since a refused turn ends where the model stops (`turnsModel`). The latest row
  of each claim of those turns stands, with its result and cause. Verified by
  `suites/test_claims_log.nim`. No suite drives `koch hook stop`, which ran by hand on a refusal and
  its reply in a transcript of Claude Code 2.1.346, 2026-12-12.
- Rejected: rows at each stop, which kept a refused state and lost a cause that the reply added.
  Rejected: a row that replaces a row of its key, which writes each row again and cannot change a
  committed one. Cost: a refusal with no reply logs no row. A reply that drops a row, or writes no
  reflection, logs its refused state and cause. A stop that another hook refuses keeps its rows.
- Each row is one line, so `.gitattributes` gives each log the merge driver `union`. Two branches
  that add rows to one log then merge clean, by `git merge-tree` too. Git reads the attribute
  from the working tree, or from `HEAD` in a bare repository, and never from the merged commits.
  Verified by hand with git 2.43.0 in scratch repositories, on 2026-11-20.
- Verified by `suites/test_claims_log.nim`, in scratch roots.
- Cost: the log of the audit project holds the rows of the root curator too, each with its project.

**`stop` commits each new row of the log of the branch, as D1 a of #1059 rules.** After
`logStop`, `commitClaims` commits the log alone, by its path, where the log holds rows that `HEAD`
lacks and lost none of its rows. Its subject, `chore(<project>): log the claims of the <kinds>`,
names each new kind where it fits `SUBJECT_MAX`, and else the subagents.

- A detached checkout, a branch outside the grammar, and a merge, cherry-pick, revert or rebase in
  progress commit nothing. Nor does a `HEAD` that is a `test` commit, since its `fix` must come
  right after it. The rows then wait in the tree, and a later stop commits them.
- The commit takes the path alone (`--only`), so a change staged for another path stays staged. A
  commit that git refuses prints its error, refuses no turn, and unstages the log that it staged.
- During a merge, git refuses the partial commit too, so no test tells that guard from git.
- Verified by `suites/test_claims_log.nim`, in scratch repositories, with the checks that the commit
  hook runs on the message. Verified by hand on 2026-11-27 with `koch hook stop` in a scratch
  worktree on a branch of `rictadni`. It wrote 8 rows of a `reviewer`, and committed the log alone.
- Cost: a commit appears that the delegate did not type, and its subject names it. It moves the
  tree, so a push after it needs `koch check` again, as each commit does.
- Rejected: a tree hash that skips the log (proposal 2 of #1059), so no check judges pushed rows.

**The log of the root curator holds the 372 claims of the effort study of #963.** D3 a of #964
(comment 7065645801) filled them by a script, which read each reflection and report of a resolver.
It wrote a row by `lineClaim` for each marker. No row names a model (#1025), and each run used one.
By hand on 2026-11-26, `protoc` and `koch figures` read each of the 767 rows, and no key repeats. On
2026-11-21, each count of a batch agrees with #963, and each of 150 outcomes with its usage.

**`lineClaim` writes the text format, and `protoc` reads it back in the suite.** This is an
exception to `CONTRIBUTOR.md`, Data, which the Architect ruled on #989 (comment 7053329096). The
hook needs no library and no `protoc` at each stop, and one row stays one line, as `union` needs.
`lineClaim` escapes each `\`, `"` and control character, and keeps UTF-8 as it is.

- `protoc --encode` reads each line against the schema, and refuses a misspelt field. Then the suite
  compares each field that `protoc --decode` prints. Verified by `suites/test_claims_log.nim`, and
  by hand on 2026-11-20: a field name misspelt in `lineClaim` fails that test.
- `tools/build.nim` declares `protobuf-compiler` through its verb `system`, so the runner installs
  `protoc` for the suite. Cost: each other machine that runs the suite needs it too.
- Rejected: bytes, then `protoc --decode`, as Data asks. By hand on 2026-11-21, `protoc` 3.21.12
  prints a row over 14 lines, and `union` joins two such rows into one block that it refuses.
  Rejected: tokens summed from the transcript of a subagent, whose cost needs a price in code.
- Cost: a cell that `stop` refuses gives no row until a reflection quotes its claim whole. A claim
  in blocks of calls of one kind takes the latest, so a replay at another level needs its own
  reflection. Rows outside the tree are lost if the machine ends before `koch claims`. Whether
  GitHub merges by `union` is unmeasured, so a branch it refuses merges `main` itself.

**`claimLine` reads each row back by hand, as D1 a of #964 rules (comment 7189788889).** A row that
names no marker reads as marked by the delegate, and `priorLine` reads a prior the same way.
Verified by `suites/test_claims_log.nim`: `protoc` and the reader read the same value of each field.

**`nim r koch roll` rolls each row that can change no more into the prior at the head of the log.**
The role that writes a log rolls it, as D2 a of #1049 rules (comment 7200192998). The prior names
the first and last day of its rows, for the decay of #1051, and the FNV-1a hash of each key. It
holds a tally for each model, effort, project, kind, marker, band and doubt (#1191). Each sum of a
tally is exact, so each figure but those by `delegate` stays to the last bit. A rolled claim weighs
as a new one, as D4 a rules.

- A log holds at most 5,000 rows, as D3 a rules, and `koch check` names a log past that cap. That is
  about 3 MB, at the 606 bytes of a mean row of the audit log on 2026-11-27.
- A claim that waits stays with its rows until a row before the cutoff marks it. So does a row from
  the cutoff on, of no key, of no real day, or of a prefix for an open study.
- Each row of a call stays where one row of that call stays, by delegate and id of call. So each
  tally keeps the mark of its doubted claim (Scores of claims, #1191). Cost: a claim that waits
  holds each row of its call. No call of `1554d7e4d` spans two days or two logs, so none splits.
- The cutoff is the first day of the month that holds the day 30 days before the latest day of the
  log. So each row of the last 30 to 60 days stays. The prior names no field of a branch, and its
  keys, tallies and partials are canonical. So two rolls of one set of rows write one line.
- Each key counts once, in the prior that names it, else in its first row. So a row that `union`
  brings back, or that a replay writes again, counts none, and the next roll drops it.
- Two priors read as the one whose keys hold those of the other. Where none does, `koch check` names
  the log, so a merge of `main` fails its branch. Since branches need not be up to date, two green
  pull requests can still put such a log on `main`. Then revert one roll, merge, and roll.
- A rolled row stays in each commit before its roll. `git log -S` of its entry names that roll: of
  its TypeID, or of the bare UUID that an earlier row holds in `address`.
  The verb refuses a log that differs from `HEAD`. Verified by hand with git 2.43.0 on 2026-11-27.
- An exact sum is one integer in units of `2^-1074`, and rounds once, as `math.fsum` rounds. Past
  the largest float it gives an infinity, and NaN or an infinity of each sign gives NaN. The header
  of `sums_exact.nim` gives its cost in time.
- Cost: figures by `delegate` read the prior as one delegate, `prior`. Two keys whose hashes agree
  count as one, at an expected chance near n² / 2^65. A copy counts toward the cap until the next
  roll. A probe in scratch measured 26 bytes for the key that each rolled row leaves, 2026-11-27. So
  the prior and its read at each start grow with no bound.
- Rejected: a cutoff 30 days back, and a prior that names `HEAD`, which differ on each branch.
- Verified by `suites/test_claims_prior.nim`, `suites/test_sums_exact.nim` against `test_fsum` of
  CPython and exact rationals of Python 3.13.18, and `suites/test_claims_log.nim`. Expected: a
  delegate writes again within 30 days, as one did from 2026-11-21 to 2026-11-27.

## Scores of claims

**`claims_scores.nim` scores each claim as Metaculus does, and gives the figures of each group
(#964).** The baseline score of a claim of yes or no is `100 × (ln p − ln 0.5) / ln 2`, where `p` is
the confidence for a hit, else one minus it. A claim annulled, waiting or unmarked takes none.

- Each band of confidence, 51% to 60% and on in steps of 10 to 98%, gives its count and share of
  hits. Its credible band is the 5th and 95th percentiles of `Beta(hits + 1, misses + 1)`.
- A claim under 50% counts as its other side, at one minus its confidence, with its hit and miss
  swapped. D3 c of #964 rules it (comment 7191274618), and its baseline score stays the same.
- Verified by `suites/test_claims_scores.nim`, against a binomial sum in exact rationals. By hand
  on 2026-11-21, it fails on each of four faults put into the module on purpose.
- Rejected: the bins and the band of a perfect forecaster of Metaculus. Its bins of 0.05 hold 2 to
  6 claims of a kind, where that band runs from 0 to 1.
- A pick scores `100 × ln(N p) / ln N` for `N` options and the chance `p` of the option ruled
  (#1435). `score_math.py` of Metaculus at `a88d843` scores several outcomes so. A chance under 1%
  scores as 1%, with no floor in the source (choice), and one outside 0 to 1 takes none. Verified by
  `suites/test_claims_scores.nim`.

**A number scores as Metaculus scores a continuous question, as D2 a of #964 rules (comment
7189788889).** Each step copies a step of the source of Metaculus at `8e413fb`, which was read
and never run. The unit of a number fixes its range, as `GUIDE.md` gives it. Its confidence is
the mass between its outer two percentiles, so it places them. They are the 5th and 95th at 90%,
and the 10th and 90th at 80% (comment 7191274618). A number takes no baseline score, and no band.

- The join of the steps is a choice, which comment 7189682360 describes and the ruling accepts.
  The curve is that of the form of percentiles, with no mass beyond the range. The floor is that
  of the slider, which Metaculus puts on the slider alone.
- A curve that the form refuses takes no score. `validateUserQuantileData` refuses each step
  under 0.01 / 200 or above 0.59. Narrow percentiles make a curve that falls, and the search of
  the floor never ends on such a curve. A curve that is NaN at a place fails too, as the server
  refuses it. A percentile just above the lower bound makes one. The other checks of the server
  have no copy, since the floor gives each open bound 0.001 and caps each bucket at 0.2.
- Time and a count take their ranges by D5 a and D1 a of #964 (comment 7193361977). A count has
  bare cells, or the label `Count:` in bullets, and scores on the logarithm of the count plus one.
  It runs from a closed bound at 0 to an open bound at 100,000. D1 a names 0 alone as closed, so
  100,000 stays open, as each other bound is. An outcome beyond a closed bound takes no score.
- Verified by `suites/test_claims_scores.nim`, against two copies by hand in Python, made and run
  apart, for each unit at 80% and 90%. By hand on 2026-11-26, a suite fails on 32 of 35 faults put
  on purpose into the steps, the reader and the verb. The other three pass. The first and last
  points of `hydrateQuantiles` lie on places, so its branch for them never runs. No case gives a sum
  of exactly 1 in the search, or a place of exactly 1.
- Rejected: the log score on the logarithm with no range, whose level no other site shares.
- Cost: a number of another unit takes no score until code fixes its range.

**`koch figures` prints the figures of the logs of the tree, and `start` a table of the base rate of
each kind.** The verb keeps the marks of delegate and resolver apart, grouped by the fields that it
names, and `start` reads those of the delegate alone. Its Markdown table gives each kind a row, with
each band's share held, and `↑` or `↓` where the credible band leaves its mean (#1119). Rejected: a
map that corrects each level stated, as it hides the bias. Cost: a delegate can raise each claim to
its row, which only the baseline score charges. Verified by `suites/test_claims_scores.nim`, and by
`suites/test_hooks.nim` for the lines of `start`.

- The column `doubted` holds the claim of the one lowest figure of each call, by whole percent on
  its side. That call holds two judgements or more that held or missed, as D1 d of #1191 rules
  (comment 7517679076). No level of `start` counts it, so each arrow reads the other claims alone,
  and the verb keeps it in its level. A tie at the lowest figure gives none.
- At `1554d7e4d`, level 51% to 60% of `reviewer` mixed two groups, and only its 89 doubted claims
  gave its `↑`. They held 72% at a stated 56%, and its 71 other claims held 56% at 58%.
- Each log marks its own rows, as the roll does, and rows that mark one claim rank as that claim.
  A claim that waits takes no rank until it settles, so the mark of its call can move then.
- Cost: the rank stands in for the doubt that a delegate names. Each level holds fewer claims, so
  its band is wider: 71, down from 160, at 51% to 60% of `reviewer`.

**`start` and `koch figures` print the spread of each kind after its base rates (#1179).** It gives
the 5th, 50th and 95th percentiles of the tokens, cost and time of past calls of the kind. It reads
the last 20 calls of the kind, by date (`D4 a` of #1515). Each call counts once, and its row of last
position gives each figure (`D6 a` of #1413). A last time with no result gives none. A cell under 3
calls takes `-`.

- Choice: a later block of a call gives each figure, as it likely covers more (expected, from one
  call of 403 at `6c97f2e80`). Cost: a later block that numbers its claims from 1 again gives none.
- The percentile runs straight between the two nearest ranks (Hyndman and Fan 1996, definition 7).
- The spread reads the rows alone, since a tally of a prior keeps no figure of a call.
- Cost: `start` and the verb read the logs twice. Over the logs of `b6cb01867`, the rates took
  94 ms, and 105 ms with `doubted`. Over those of `8ed9b01b4`, six alternated pairs put the spread
  at 102 to 113 ms. Reading the last position moved it 1.9 ms on average, and the unchanged rates
  1.8 ms. Each figure is the median of nine runs of nine reads in a debug build of Nim 2.4.2. A
  four-core Xeon ran them at 2.30 GHz on 2026-12-08 and 2.10 GHz on 2026-12-12.
- Rejected: the 50th of each estimate, which states what was predicted, and not what was used.
- Verified by `suites/test_claims_scores.nim`.

**Each judgement names its form, and the log scores each form apart (#1515).** `some` claims that
at least one X exists, `none` that no X exists or that each X holds, and `other` is each other
claim. The first two forms err in opposite ways. At `93b3ce496`, the last 150 judgements of `some`
held 90% at a stated 71%, and those of `none` held 70% at 81%.

- The cell under `Form` of a table of a block gives the form (`D2 a`), and the hook refuses any
  other cell. Field 23 of a row stores it. An older row takes its form from its words
  (`formWords`), and no rewrite gives it one, as `union` keeps both forms of a rewritten row.
- `formWords` ports the rule of the measurer of #1515. On 2026-12-18 it gave the form of that rule
  to each of the 1,252 texts of the logs at `427589778`. That rule was wrong on 2 of 30 claims that
  the critic read. So a new row of a table takes its form from its column. A judgement of bullets
  has no column, so it maps by the form of its words, and its field 23 stays unspecified.
- `stop` fits `σ(a_form + b · logit p)` over the last 150 judgements of each form that held or
  missed (`D3 a`, `D4 a`). One slope serves each form, and an L2 pull of weight 1 holds the fit
  near `a = 0, b = 1`. A form of fewer than 30 judgements takes no map. Field 24 stores the figure
  of the map, and the delegate writes its own figure, so the map always fits on stated figures.
- At `93b3ce496`, the fit gives a slope of 1.00, and intercepts of +1.26 for `some`, −0.60 for
  `none` and +0.21 for `other`. So a `none` at 90% maps to 83%, and a `some` at 70% to 89%.
- Evidence: the measurer of #1515 backtested 12 methods on 1,560 judgements at `427589778`. A map
  of each form beat one map by 0.044 bits a claim, band [+0.024, +0.063], in each of three tests.
  The rate of each form alone trailed it by 0.027, with a band that holds 0. A correction of each
  delegate gained nothing. The research found that forecasting programs on Metaculus fit such a
  map after the forecast. Such a map beats a history given in context (arXiv 2509.24988).
- Rejected: a decay of 4 days. It added +0.000 once training began at 11-30, so its gain was that
  of a window. Rejected: a product of the chances of the places of a `none` claim, which no source
  tests. The guide asks for a search for faults in its place (`D5 a`, arXiv 2602.06948).
- `start` and `koch figures` print the share held of each kind and form, then the gap of each
  form. The gap is `logit((h + 1) / (n + 2)) − logit(mean figure)`, with the 5th and 95th
  percentiles of `Beta(h + 1, n − h + 1)` in log odds. It stands for the stated figure and for
  the figure of the map, over rows that hold one.
- After a reflection that logs rows, `stop` writes the table of gaps to a notice beside the log of
  findings (`noticeStop`). The next `prompt` gives it once (`D6 a`). It reads each delegate, as the
  gap of one delegate rests on few claims. A notice that cannot be written gives none, so it never
  blocks `stop`. `turnFirst` gives the turns of both notice and rows. Cost: a turn that a task
  wakes runs no `prompt`, so the notice waits.
- Cost: `stop` reads each log of the tree twice after such a reflection, once to fit and once for
  the gaps. Each read took 31 to 35 ms in a release build at `93b3ce496`, and the gaps 44 ms.
- Verified by `suites/test_claims_map.nim`, `suites/test_claims_scores.nim`,
  `suites/test_claims_log.nim`, `suites/test_findings_log.nim` and `suites/test_hooks.nim`. The
  map suite fits 3,000 draws of each form of a known map, at seed 1515, and finds it within 0.15.
- By hand on 2026-12-18, a suite failed on each of five faults put on purpose into the code, one
  at a time. Two dropped a window, of the map and of the gaps. The others dropped the refused turn
  of a reply, the guard of the notice and the map of bullets. No suite runs `main` of koch, so its
  calls of `noticeStop` and `takeNotice` rest on reading.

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
| `triage` | The Architect asks for status or duties | Merge order, proven by `git merge-tree` |
| `sync` | Drift, or a conflict with `main` | A Rules row in conflict takes either side |
| `sign-off` | The turn stops | None |
| `propose-term` | A concept needs a word | None |
| `merged` | A pull request merged | Its worktree and branch removed |
| `record` | A design changes | The diff goes to a `reviewer` |
| `enact` | A new check reddens a project | None |
| `steward` | The harness drives a pull request | None |
| `move` | A project takes a new folder or domain | None |
| `refresh` | The Architect asks to read the charter again | A line that names each file read |

**A hook that sees the moment of a skill names the skill, as the Architect ruled on D2 of
#870.** A description leaves the model to notice the moment, and the hook sees it. The line
is a hint, and it refuses nothing.

- `prompt` reads each message of the Architect. A name of a decision, as `#1138D2`, `38D2` or `D2`,
  or one option letter alone, names `rule`. A word of status, duty or merge order names `triage`,
  and `merged` names `merged`. The words `reread`, `re-read` and `refresh` name `refresh`, and so
  do `read` and `again` in one message. A notice of the harness opens with a tag, as the end of a
  background task does. It takes no line, since the Architect asked nothing in it.
- `stop` names `sign-off` where it refuses a message that holds a sign-off.
- `start` names `sync` in its drift line, and `triage` under the carried list.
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
  coordinator holds no branch, so reading holds its file. `prompt` also names `refresh` on a
  message that only talks of a reread.
- Verified by `suites/test_hooks.nim`: parts, a gap, the default limit, copies, roles, loads and
  the window. An enumeration holds each list of up to 3 reads of a file of 4 lines.

## Watching main

**A red `main` opens its own issue, because a duty to remember to look fails in silence.**
`watch.yml` reads each finished run of `check`, `head`, `ledger`, `nim` and `npm` on `main`. It
opens an issue labelled `curator` when the run concludes failure. That issue lands in the queue that
CURATOR.md asks every delegate to read first, so no new rule exists.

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

## Continuous integration

**`check.yml` runs a fixed set of jobs, and a gate stands for the ones whose names vary.** Each job
carries the name of the koch verb that it runs, so a red job names the command to run locally.

`list-projects` emits the matrices, and `check-files` runs the static pass. `test` is one matrix
job for each listed project, on its own pin. `drive` is a second matrix over the subset that
carries that verb, and `check-types` is one plain job on the compiler of koch. `check-scope`,
`check-commits` and `check-drift` run only on pull requests, with full history. `summarize` is a
gate that reads the rest.

The gate exists because matrix job names vary with the change, and can never be required checks. The
required checks are `summarize`, `check-scope`, `check-commits` and `check-role` (CURATOR.md,
"Repository settings the Architect applies"). Every job added to `check.yml` is named in the `needs`
of the gate, or it is a required check by name. `check-scope` and `check-commits` take the second
way. A job that is neither is a red check that cannot block a merge. That mistake is easy to make
and impossible to see afterwards.

- Cost: a rename of a required check makes the Architect reconfigure branch protection in the
  same step. The names follow the verbs anyway, because a job named after its verb tells a
  newcomer what to run. Rejected: a computation of the matrix in shell, which is untested glue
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

**`check-schemas` holds each folder of schemas that the change touched.** It runs on pull requests
and on pushes to `main`, each against its own base. The weekly run skips it, because that run names
no base. `koch` fetches `buf` only where a folder needs it. The gate reads its verdict.

**`test-windows` runs the suites of knoller and crier on Windows, whenever `list-projects` names
knoller or crier.** Knoller runs on Windows and koch does not, and knoller prints through crier. So
the job compiles and runs each suite file itself, with the options of its testament header, on the
pin of `curator/audit`. The gate reads its verdict, and a run that names neither skips it.

- Rejected: `koch test` on Windows, which would port koch as well, where knoller alone runs there.
- Cost: the job runs no `koch check-files`, so a rule of the static pass is held on Linux alone.

**`nim r koch test --all` runs every project, each on its own compiler.** Every verb that takes
projects reads the one named, else `--recent`, else `--all`, else what a change touches. So one
rule serves `test`, `drive`, `head`, `fix`, `check-types`, `fetch-deps` and `list-projects`.
`check` stays scoped to what a change touches. Cost: to check everything locally is two
commands, `check-files` and `test --all`, rather than one.

- Rejected: one verb for the static pass and every suite on the compiler that `PATH` holds. It
  fails whenever the pins differ.

**`nim r koch check` is the local form of the jobs.** It fetches `origin/main`, then runs every
`check-` verb but `check-role`, then `test` and `drive`, in one process. The static checks come
first: the whole-tree pass, scope, commits, drift and schemas. A finding among them stops the
run, except one that duty 3 holds apart. Then come the type check, the restores and suites of
the planned projects, and the driven checks. Every pull request passes it before somebody opens
it, and the runner confirms it.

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
- **Verb mismatch**: one set named three times. The names are the verbs that koch dispatches, the
  verbs that its usage lists, and the rows of the checks table in CURATOR.md. Usage lists one verb
  to a line under `Verbs:`, verb first, so the read takes the first word of each indented line.
- Verbs are read from the command dispatch alone, bounded between `case options.command` and
  its `else`. The option parser cases over labels a few lines above. Without that bound,
  `root`, `all`, `branch` and `recent` would read as verbs. Cost: only the first label of a
  branch counts, so a second label on the same line is a verb that no rule sees.
- **Option mismatch**: one set named twice. The names are the options that koch parses, and the
  `--` options that its usage text prints. Options are read from the one-line branches under
  `case key`, and the read stops at the first line that is not a branch. Usage is read from
  its mark to the close of the string, so header prose that names an option is not usage.
  Cost: a branch of the option parser that spans two lines hides the option under it.
- **Stale mention**: `koch <verb>` written as a command, where koch dispatches no such verb. A
  command is `nim r koch <verb>`, `./koch <verb>`, or a code span that opens with `koch <verb>`, so
  prose that names koch itself passes. Contributor code is not read, because a curator cannot write
  it, and its records are. A rename of a verb is complete when the static pass is clean.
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
- Verified by `suites/test_checker.nim` for the three statements of the verb set. A row deleted
  from the checks table is one finding that names the missing verb. A verb dropped from the
  usage list is one finding that names what usage lists. An option parsed and not printed, or
  printed and not parsed, is one finding on `koch.nim`. A mention of a verb that koch does not
  dispatch is one finding at its line, in each of the three command forms.

**No copy of the module graph is written.** The `import` line of each module is the graph, and
a hand-written copy drifts from it. So `audit.nim` names no module order.

## Figures

Warm means that koch and the test binaries were already compiled. For a compile, warm means that its
nimcache held an earlier build.

**The static pass costs about 54 s, and rule `sentence lines` adds about 4 s of it.** Warm `nim r
koch check-files` took a median of 53.6 s at `dcf3d470e`. It took a median of 49.1 s on a probe of
that commit, whose prose check calls no `checkSentences` (`## Prose`). The runs alternated in six
pairs on 2026-12-18, from separate worktrees. They ran with Nim 2.4.4 on a four-core Intel Xeon
2.30 GHz container, timed with `date +%s.%N`. Rules `comment-form` and `doc-summary` added about
12 s at `78f64f91a`, in two pairs of 2026-12-06.

- With the rule, the runs took 53.51, 57.35, 53.67, 52.84, 56.78 and 51.22 s. Without it, they
  took 52.27, 51.10, 48.47, 48.98, 49.28 and 48.98 s. The probe ran first in the last three pairs.
- Each pair ran slower with the rule, by 1.2 to 7.5 s, and by 4.4 s on average. The runs of one
  build spread over up to 6.1 s. So 4 s is a rough figure, and a cost from 1 to 8 s fits these runs.
- Both builds printed the same findings, except the 26 of the rule, which `koch check` holds for
  their projects.
- In one debug process, `checkClaims` took 4.6 s and `checkOutlines` 3.8 s. Part of the latter
  derives the outline of each doc, which the pass drops until step 4 of #443 reads it (VII.3).
- Warm `nim r koch test curator/audit` took a median of 65.8 s at `954d360ed`, on the same
  container and timer on 2026-12-18. The three warm runs took 66.00, 65.09 and 65.81 s, after a
  cold run of 127.99 s. So the static pass costs less than the suites of `curator/audit`.
- Assumed: the suites of `dance_ontology` and `pga_visualiser`, and each driven check, take
  minutes, so the static pass is cheap next to them. The order of `koch check` rests on it.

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
SDL3, so `sdl3` clones, configures and builds it from source. That is 55.8 s of a 357 s
`drive` job, the largest step that nothing else caches (runner, recorded 2026-09-10).

- The install directory makes the verb return early, because `versionSdl3` reads
  `build/sdl3/lib/pkgconfig`. So a cache of the product is enough, with no cache of the cmake tree.
- The product is also what makes it safe. A cmake build tree carried over from a configure
  that found no X11 goes on reporting `SDL not configured with OpenGL/GLX support` after the
  headers arrive. Verified by hand on a container, recorded 2026-09-10.
- The key holds the project directory and the hash of the `tools/build.nim` of the project,
  with `restore-keys: sdl3-<os>-<project>-`. That file carries `COMMIT_SDL3` and `SYSTEM`, so
  a moved pin or a changed package list misses the exact key. The partial key then restores
  an older entry, and `versionSdl3` reads the restored `.pc` and returns early.
- Rejected: the exact key alone. The file carries everything else that a project driver
  carries, so it changes often, and the exact key misses on each change. A key has to be
  specific enough to be correct and stable enough to hit.
- Rejected: a key without the project directory. Its restore key then matched the prefix of another
  project. So a driven project that builds no SDL3 restored one, and saved it again under its own
  key. The path is made before the step, so such a project saves an empty entry rather than a
  warning about an absent path. Unverified on the runner until a `drive` job runs with this key.
- Verified on the runner, 2026-09-12. The job restored from a key other than the one it saved
  under, and printed `Kept SDL3 3.2.30, already reported by pkg-config`. The SDL3 phase ran in
  about 20 ms, against 55.8 s built, at a restore cost of about 1 s.
- No whole-job pair is quoted, since the jobs on either side ran different driven checks.
- Cost: most runs stop exercising the SDL3 build. Every cache here trades that. The pin is a commit
  rather than a mutable tag, so what the cache hides is a rebuild, and not an upstream that moved.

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
1.4 s, twice, measured 2026-10-25 in a cloud container through `bufbuildIn`. That is small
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
  verb reads projects, so a run can rewrite a file that the branch did not touch (Precedence 2).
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
- Whether the column `doubted` closes the gap of the doubted claims (#1191). From 2026-11-30 to
  `1554d7e4d`, 70 held 74% at a stated 60%, +0.65 in log odds (method of comment 7506619948). The
  check counts only delegates whose earliest row, on `main` or at `03285c331`, is dated 2026-12-08
  or later (D2 b). An older one started before `GUIDE.md` named the column, so the verdict waits for
  new ones. Once 70 stand, +0.4 or more proves D1 d wrong and brings back option `c`, and +0.33 or
  less closes about half the gap. Else a check-in of the curator waits for 70 more.
- How each log of claims, in each project, holds each UUID as a TypeID, as IV.2 asks. The hook
  `stop` writes the field `delegate` as a bare UUIDv5, and `address` with that UUID and the bare
  UUIDv4 of an entry. A TypeID keeps their bits, and the reader then refuses a prefix of another
  type (#1454). The field `call` holds no UUID, so it keeps its form.
