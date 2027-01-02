# Provenance

| Field   | Value |
|---------|-------|
| Harness | Claude Code |
| Author  | Claude |
| Date    | 2026-12-04 |
| Style   | CONSTITUTION.md and STYLE.md, followed. |
| Rules   | ef778f1bf315d854 |
| Review  | **Unreviewed.** Nothing here has been read line by line by a human. |

Origin: a curator project, from a request of the Architect in a review of the charter. The
Architect asked for one file that guides one delegate who works alone in an isolated
repository. With it, that delegate writes code as the delegates of this repository do. The
project holds that file, `PORTABLE_CHARTER.md`, and the worked example that the file shows. No
authority is replicated, and there is no vendored source.

The name of the project is that of a person who travels with what they carry, as each project under
`curator/` takes one (`curator/README.md`). A project carries this charter into a repository of its
own, where it needs nothing from this one. The document keeps the name `PORTABLE_CHARTER.md`, since
it is a charter, and only its project takes the name of a person (#1565).

## The core and the style

**`PORTABLE_CHARTER.md` keeps each rule of content, and drops each rule of coordination.** It keeps
the thirteen articles, condensed, with the numbers of the source, so that a citation in code matches
the source. Two sections hold Article XI: The record, and Commits and branches. Article XII keeps
each rule, and drops its pointer to the rules of prediction, since the core drops the log of claims.
A rule that the core folds into another leaves a gap in the numbers. The core names no source,
and says only that a citation names a rule by its number (D15 a of #1228).

**The core condenses the words of a rule, and keeps each condition that changes what a delegate
does.** So it drops a sentence that only explains, and an example that a second one covers. The test
of a port is whether a delegate who follows the core alone would do another thing. No check holds
that, so a read of both texts does. Read whole against the charter on 2026-12-24.

- Out by that test: the row `Pruned`, since git gives each earlier state of the record. The fence
  `#!fix off` is out too, since only the formatter of this repository reads it.
- Cost: the core is long, and a delegate reads it at each start.

The choice of NIF for data between programs stays out. NIF is the native format of Nim 3, and no
style file here is for Nim 3.

The core keeps the tests, the record, the commits, the toolchain, the steps of a profile, the data
and the prose. It drops the roles, the labels, the checklist and the sign-off tables. It also
drops the subagents, the stamps, the drift check, the asset store and the log of claims. None of
these exists in one isolated repository, with one delegate. The steps of a profile name no profiler
and no fault of this repository, for the same reason. They name `callgrind` and three names of the
browser, which stand outside each language of a style.

**`PORTABLE_CHARTER.md` holds each decision, and a style file holds how one language spells
it.** So a project changes its language by a change of its style file alone, and one core serves
each language, as the Architect asked. A rule that holds in any language stays in
`PORTABLE_CHARTER.md`. A rule that names syntax, a tool or a library goes to the style. So the doc
marks, the banners, the indent, the idioms, the toolchain and the worked example are there.

- The case of each kind of name stands in the core too, since it holds over the community of each
  language (Python style).
- `styles/` holds one style file for each language, named for it, as `styles/STYLE_NIM.md`. The
  Architect asked for that folder, and ruled its name as D13 a of #1171. A project copies one
  style as `STYLE.md`, which is the name that the core cites.
- `PORTABLE_CHARTER.md`, The style file, lists the sections of each style file, in order. The
  audit holds each section of `STYLE.md` that a file of this project cites in each file of
  `styles/` (`curator/overseer/PROVENANCE.md`, Citations of sections). So a section that the core
  cites and one style lacks fails the audit at the citation. Verified by `nim r koch check-files`
  on 2026-12-05: with the heading Gate of the Python style renamed, it reported the three
  citations of that section.
- The core is `PORTABLE_CHARTER.md` and not `AGENTS.md`, so that no harness reads it as the entry
  file of this folder. A project copies it as `AGENTS.md`.
- Cost: a project reads two files and keeps them in step. Where they disagree, the core wins
  until the Architect rules, and the delegate reports it. A style file for another language
  waits for the Architect.
- `koch check` ties the core to the charter (Port of the charter).

**A copy stands alone, so the core and its styles name no source, version, date or commit of this
repository.** The Architect asked for it, and ruled D14 a to D18 a of
[the standalone copy (#1228)](https://github.com/mraxilus/delegations/issues/1228). A project can
lack the network and this repository, so such a name sends its reader where the reader cannot go.
This record and `README.md` hold the provenance instead.

- Each example of the core and of the styles takes neutral names (D16 a). So no name from a
  project of this repository reaches a copy.
- The `Rules` row of a project names the last commit of its own repository that changed
  `AGENTS.md` or `STYLE.md` (D18 a). Git gives that commit in any repository.
- `styles/STYLE_NIM.md` gives the size over which a parameter is a pointer. Probes of `nim c` and
  `nim cpp` confirmed it on 2026-12-12, on Nim 2.4.2.
- Each worked example names the commands of the gate that it passes. This record says where and
  with which tools each one passed (Worked example, Python style, TypeScript style).
- Rejected: a version line in each file. A copy can do nothing with a version of this repository.
  `git log` gives the state of the root files at each commit of the core.
- Rejected: numbers without gaps. Each port would then map each number of the source by hand.
- Cost: a copy cannot tell which state of this folder it came from. Compare it with each state
  that `README.md`, Status, says how to list.

## Port of the charter

**A branch that changes a root file that the core distils ports the change, or says that nothing
ports.** `SOURCES_PORT` in `curator/overseer/src/provenance.nim` lists those files: the documents of
the charter (`CURATOR.md`, duty 1), `AGENTS.md` and `GLOSSARY.md`. `koch check` reads the commits
of the branch. The commit that changes such a file, or a later one, changes `PORTABLE_CHARTER.md`
or a style file. Else it closes with the trailer `Port: none` (`curator/overseer/PROVENANCE.md`,
Commits).

Only a root curator branch writes a root file, so `CURATOR.md`, duty 1, binds that branch.
`README.md`, Follow the charter, gives the steps. Each of those files is a source of the core. The
documents of the charter say that `PROVENANCE.md` never narrates, and `AGENTS.md` alone says it of
the whole record. `GLOSSARY.md` alone lists the acronyms that a layman knows.

Sections of process count, because the core carries rules from several of them. Its rules of
commits come from `CONTRIBUTOR.md`, Branch and commits. Its rules of report and decisions come from
`GUIDE.md`, Output contract. The `Rules` row leaves both sections out (`SECTIONS_PROCESS`).

- Cost: each change of those files, even of a rule of coordination that the core drops, asks for
  a read and one line.
- Cost: the check holds that a delegate weighed the port, and never that the port is whole.
- Cost: a rule that the checker holds, and no root file states, reaches the core by reading alone.
- Rejected: a row of this record that names the stamp of those files, moved by hand. Each two
  branches that changed a root file conflicted on that row. 22 of 32 moves of the row changed
  nothing else, counted with `git log -p` on 2026-12-21.
- Rejected: a test of this project that holds a stamp of those files. The planner runs a suite only
  where code of its project changes (`plan.nim`), so it runs on no branch that changes a root file
  alone.
- Rejected: a commit in the first line of the core, as the link. A port reaches `main` as a squash
  merge, which no branch can name before it lands.
- Rejected: `CURATOR.md` and `COORDINATOR.md`, which hold rules of coordination alone.

## Gate and rules of form

**The gate needs no network and no other repository, so the delegate checks form by reading.** The
Architect ruled this, as D2 c of #1170, because a project can lack access to the network and to
this repository. So the rules of form stand in words. `PORTABLE_CHARTER.md`, Article X, holds each
one that holds in any language, and `STYLE.md`, Form, holds those of its language. The gate runs
the tests, the commit rules, and the drive of a page where one exists.

Rejected: knoller from a clone of this repository at a fixed commit, and knoller from `PATH`,
since each needs access that a project can lack. Cost: layout holds by reading alone. Under
that condition, the worked example drifted by 10 findings of knoller, measured with
`knoller --check` on 2026-12-03.

Two rules of form of the Nim style follow what knoller reads, rather than the wider text of the
root `STYLE.md`. The count of blank lines holds between two definitions alone, since knoller reads
no other gap. Import groups keep their order, with no blank line asked between them. The
repository splits them on that blank line, and the worked example has none.

**A style file may name the standard formatter of its language, or one that the Architect chose,
and its output then wins.** The Architect ruled this, as D5 a of #1170, and chose ruff for Python
(Python style). A language with a standard formatter, such as Go or Rust, would otherwise fight
the core at each run of that formatter. The output replaces each rule of Article X that the
formatter settles, and the rest of the article stands. The gate runs the mode of the formatter
that only checks, with no network, since the formatter comes with the toolchain or the lock.
Cost: two projects in two languages can differ in layout.

The Nim style names no formatter, so each rule of Article X holds there. `nimpretty` ships with
Nim 2.4.2, but it drops one of the two spaces before a trailing doc, which X.9 asks for. Verified
by a run of `nimpretty` on a copy of `src/ring.nim`, 2026-12-03: it rewrote three lines, each in
that way.

**A label that trails code takes no capital and no period.** The Architect ruled this, as D2 a of
[the review of the portable charter (#1238)](https://github.com/mraxilus/delegations/issues/1238).
The source exempts a citation, a bare name and a table cell, and the checker of this repository
also passes a label (`curator/knoller/PROVENANCE.md`, Claims). Each worked example writes such a
label on a loop of its suite, as `` `MODULUS`² pairs ``. Cost: the core states a rule that the root
text does not.

**The English check of the audit reads the core and each style.** The Architect ruled this, as D3
a of #1238. A copy has no checker, so its prose rule holds there by reading alone. Here the check
holds it before each merge (`curator/overseer/PROVENANCE.md`, English).

## Branch and missing network

**The delegate works on a branch, never commits to `main`, and the Architect merges each
delivery.** The Architect ruled this, as D1 a of #1170, because the merge is the one point where the
Architect reads each delivery before it lands. Cost: each delivery waits for the Architect.

**Where nothing can supply a package, a font face or a browser, that is a finding.** The Architect
ruled this, as D4 a of #1170. It extends the rule on a compiler pin that nothing can serve, and it
keeps the rule against vendored source. Cost: a project with no network stops at its first missing
dependency until the Architect acts.

## Worked example

**The code of this project is the worked example of `styles/STYLE_NIM.md`, byte for byte.**
`src/ring.nim`, `tests/suites.nim` and `tests/test_modulus_4.nim` equal the code blocks of that
file. The stubs for rings of 2, 5 and 16 steps are the twins that it names. So the tests of this
repository run the example, and `nim r koch check` reads its form as it reads each project. The
module is `ring` and not `wayfarer`, to match the example, so the project has no umbrella named
after it.

Verified by the four stubs, over every pair and triple of each ring size: commutativity,
associativity, identity, inverse and involution. Cost: only reading holds the equality of the code
blocks and the files (Open questions).

**The check of ring size gives both limits, in each example (II.5).** The check holds 2..16, and a
stub runs at each end of it. A ring of one step makes each law trivial, and the suites walk every
triple, so their cost is cubic. The limits of the code differ by language. Verified by hand on
2026-12-24, on copies with the check lifted:

| Language | Code allows | Past it |
|----------|-------------|---------|
| Nim 2.4.4 | 1 .. `high(int) div 2 + 1`, tried at both ends | `over- or underflow` |
| Python 3.15.2 | 1 and more, tried to 10³⁰ | no upper limit |
| Node 22.23.5 | 1 .. 2²⁷ − 1, tried at both ends | `Invalid array length` |

**The Nim suite walks the ring through `items` over its type**, so `for a in Step:` reads as the
domain, as the idiom Storage of the style asks. The iterator stays in the suite, since only the
tests need it (IX.11).

The command that the style names, `testament pattern 'tests/test_*.nim'`, passes the stubs of 4 and
5 steps in a copy of this project. Verified by hand on 2026-12-17, with Nim 2.4.4 on `PATH`. The
four stubs of the other two examples pass too. Verified by hand on 2026-12-27, on Node 22.23.5 and
on Python 3.14.6. That Python lacks `lazy from`, so its copy held `from` in place.

## Toolchain

**The compiler is pinned exactly, at the version that this project was verified on**:
`requires "nim == 2.4.4"` in `wayfarer.nimble`. The pin moves with `curator/overseer`, which
holds the version that builds koch. Verified by the four stubs of `tests/` on Nim 2.4.4.

**The Nim style names no tool that reads advisories, since Atlas has no such command.** GitHub also
reviews no advisory for Nim, so no fix of Nim meets the conditions that shorten the wait. Verified
by hand on 2026-12-24: `atlas --help` of Atlas 0.16.3 lists no such command. The documentation of
the GitHub Advisory Database lists the ecosystems that it reviews, without Nim. A search there for
`nim-lang` gave 3 advisories, each unreviewed.

## Python style

**`styles/STYLE_PYTHON.md` spells `PORTABLE_CHARTER.md` in Python, with uv, ruff, ty, pytest and
hypothesis.** The Architect named uv, ruff and hypothesis, and ruled ty the checker of types (D6 b
of #1170). This delegate chose pytest. The file has the sections of `PORTABLE_CHARTER.md`, The style
file, in order.

- The example pins Python 3.15.2, uv 0.13.12, ruff 0.17.6, ty 1.1.0, pytest 9.2.0 and
  hypothesis 6.170.27. Each was the newest release that uv and PyPI listed on 2026-12-03.
- `ruff check` runs every rule, except each rule that `ignore` lists in the manifest of the
  example. The reason of each stands beside it. A rule is off where it contradicts the core or
  the formatter, or where it asks for text that the core does not ask for.

**A callable is `lowerCamelCase`, and a member of an enum is `PascalCase`, as in each other
language (D11 a of #1170).** PEP 8 spells a callable as a local, and a member of an enum as a
global. Then only the call tells a callable from a local. The source adopts its cases even where
the community of the language differs, because a mixed scheme destroys the signal. So the core
states the case of each kind again, with that sentence, and each style follows it.

- Its rule N802 asks a callable for `snake_case`, so the example turns it off, and reading holds
  the case of a callable. Verified on 2026-12-05: with N802 on, `ruff check` reported six
  findings in the example, each N802. With N802 off, each step of the gate passed.
- The rules of names of ruff refuse `mixedCase` alone in a field, a member of an enum and a
  global. Verified on 2026-12-05 with ruff 0.17.6: `DarkRed`, `DARK_BLUE` and `modulus_default`
  passed, and `darkGreen` and `modulusDefault` failed.
- A name that Python or a library calls by its spelling keeps that spelling, as `__add__` does.
  pytest collects each method whose name opens with `test`. Verified on 2026-12-05: it collected
  each test of the example, all in `lowerCamelCase`.
- Cost: a call of a library keeps the `snake_case` of that library, so a file shows two cases of
  callable. A reader of Python meets a look that PEP 8 does not give.
- Rejected: the cases of PEP 8, with an exception in the core for Python (D11 b). Rust also
  spells a callable as a local, so its style would ask for the same exception.

**The worked example lives only as code blocks, so no test of this repository runs it.** The checker
refuses each kind of file that it does not read, such as `.py` and `.toml` (check `KindFile`). The
Architect ruled that the example stays checked by hand (D7 a of #1170). A test here would need the
repository to admit Python for one example.

Verified by hand on 2026-12-07, in a copy outside this repository. A script wrote each code block
of `styles/STYLE_PYTHON.md` into an empty folder, so the files are the blocks, byte for byte. The
cache of uv held each package, `.venv` was absent, and each request to the network was refused.
Each command of the Worked example then passed.

- The manifest turns off INP001, S603 and T201 for `tools/`, so the build script that the style asks
  for passes `ruff check`. Verified on 2026-12-07 with ruff 0.17.6: a minimal build script gave
  those three findings, and none once the manifest turned them off.
- The ring size fails with a message for each reason. Its text must be decimal digits, since `int`
  also reads a sign, spaces and `_`. Verified on 2026-12-08: an empty size, `+4` and `1_0` each
  gave the message of an integer, which shows the text. `1` gave the message of the range.

**ty checks the types, as the Architect ruled (D6 b of #1170), so a tempting operator takes a
parameter of type `Never`.** ty does not see a deprecated operator method through its operator. A
parameter of type `Never` makes ty refuse each use, and the body raises the message that names the
alternative at run. Verified on 2026-12-03: ty 1.1.0 refused `Step(0) < Step(1)`, and the run raised
the message. Cost: the message of ty names no alternative, so the alternative shows at run alone.

- Rejected by that ruling: mypy, which reports a deprecated operator method through its operator
  once its code `deprecated` is on. Verified on 2026-12-03 with mypy 2.4.1, where ty 1.1.0
  reported a direct call of `__lt__` alone.
- The test of the poison holds it, because ty fails on an ignore that it does not need. Verified
  on 2026-12-03: with the parameter of `__lt__` typed `Step`, ty reported the
  `# ty: ignore[unsupported-operator]` of that test as unused. ty reports no unused ignore in the
  form `# type: ignore[...]`, so the test takes the form of ty.
- `error-on-warning` makes each warning of ty fail the gate. ty 1.1.0 exits 1 on a warning
  without it too, and the setting states that intent in the manifest.
- Rejected: pyright, since its package on PyPI installs Node through nodeenv at its first run,
  outside the lock of uv. Read in `pyright/node.py` of pyright 1.1.414.

**A ring size is an environment variable that the module reads once, at import, because Python
has no build time.** So each stub runs in its own process, and asserts the size that it set.
Verified on 2026-12-03: both stubs in one process of pytest failed at collection, with the
message of the second stub. Cost: the matrix starts one process for each configuration.

**The profile of hypothesis draws the same samples on each run, and no verdict reads the clock.**
Verified on 2026-12-03: two runs of one stub drew identical samples, and two runs without
`derandomize` did not. The profile also turns off the deadline, which reads the clock.

**`uv audit` reads advisories, and does not say whether GitHub reviewed one.** Verified by hand on
2026-12-24 with uv 0.13.12, on a lock that holds jinja2 2.10. Its text named each fault by an
identifier that opens with `PYSEC`, and it exited 1. Its JSON gave a `GHSA` identifier for each.
With `--offline` it refused to run. It calls itself experimental, so the style keeps it out of the
gate.

**The words that a page shows stand in a mapping of mappings, and a loop at import finds each gap.**
Verified by hand on 2026-12-24 with ty 1.5.0 and Python 3.13.18. ty passed a table with a missing
cell, and the import raised on it. ty refused `assert_never` where a language had no branch.

Cost: the audit reads only the sections of the Python style that the core cites, and runs none of
its code. So a change of the core can leave its rules behind in silence, and only a read of both
files finds it.

## TypeScript style

**`styles/STYLE_TYPESCRIPT.md` spells `PORTABLE_CHARTER.md` in TypeScript, on Node, with `tsc` and
the test runner of Node.** The Architect asked for it, and ruled that it lands with the move of the
styles (D12 a of #1171). It keeps the packages that this repository allows: `typescript`,
`@types/node`, and `@playwright/test` for a page (`CONTRIBUTOR.md`, TypeScript and Node). So the
suite samples from a generator of its own, and reading holds form.

- The example pins Node 22.23.5, TypeScript 7.0.2 and `@types/node` 22.20.2. TypeScript and the
  types are the pins of the projects of this repository, and Node is the one of this container.
- Node runs the sources of a program, since it strips the types. So `erasableSyntaxOnly` refuses
  `enum`, and a closed domain is a union of string literals, as the example of II.9 in
  `EXAMPLES.md` writes.
- Rejected: a formatter, a linter and a library of property tests, as Prettier and fast-check
  are. Each is a package outside that list. Cost: form holds by reading alone.
- Cost: Node 22 is the version that this container holds. A newer release waits for a check of
  the example on it.
- The style says how npm reads the conditions of the core on a security fix. Verified by hand on
  2026-12-24 with npm 10.9.9, on a lock that holds minimist 1.2.0. `npm audit` cited two pages of
  `github.com/advisories`, and exited 1. With `--offline` it printed `found 0 vulnerabilities`, and
  exited 0. `npm audit signatures` counted signatures and attestations apart, and named no package.
  `npm view` printed the attestation of semver 7.6.3, and nothing for minimist 1.2.8.

Verified by hand on 2026-12-07, in a copy outside this repository. A script wrote each code block of
`styles/STYLE_TYPESCRIPT.md` into an empty folder, so the files are the blocks, byte for byte. The
cache of npm held each package, `node_modules/` was absent, and each request to the network was
refused. Each command of the Worked example then passed, and `node --test` reported no failure at
either size. Two faults put in on purpose each failed the suite at both sizes, on 2026-12-05. They
were a guard that skipped each draw, and a `Step` without `valueOf`.

- `tsc` reads `tools/`, so a type error in the build script fails the gate. Verified on 2026-12-07
  with `tsc` 7.0.2: a build script that gave a string to a number failed with TS2322.
- The ring size fails with a message for each reason. Its text must be decimal digits, since
  `Number` reads empty text as 0 and `1e1` as 10. Verified on 2026-12-08: an empty size, `0x10`
  and `1e1` each threw a `TypeError` that shows the text. `1` threw a `RangeError` that names the
  range.

**`tsc` lets `<` and unary `-` through on objects, so the order and the negation of a value type
are poisoned at run alone.** `valueOf(): never` throws a message that names each alternative:
`advance`, `inverse`, or a sort by `position`. A test holds both. Verified on 2026-12-05 with
`tsc` 7.0.2: it refused `+` and `*` on two steps, and a call of a parameter of type `never`. It
let `<` and unary `-` through. Cost: no check refuses a comparison or a negation before the run,
against IV.1.

**Each position is one interned step, so `===` compares positions.** JavaScript compares two
objects by identity, and no type can change that. So `assert.equal` holds each law of the ring
on identity. Cost: interning fits a small closed domain alone. Each other value type takes a
method `equals`, and reading holds each `===` on it.

**A ring size is an environment variable that the module reads once, at load, as in Python.**
`node --test` runs each stub in its own process. Verified on 2026-12-05: with both stubs in one
process, under `--experimental-test-isolation=none`, the second stub failed with its message.

- `engine-strict` refuses each other Node or npm at `npm ci`. Verified on 2026-12-05: with the pin
  of Node moved to 22.23.4, `npm ci --offline` failed with `EBADENGINE`. With the pin of npm moved
  to 10.9.8, it failed with `Unsupported engine`.
- `--throw-deprecation` fails the run on a deprecation. Verified on 2026-12-05: a call of
  `new Buffer(1)` passed `node --test` without it, and failed the run with it. Cost: each other
  warning prints and passes, since no flag of `node --help` on Node 22.23.5 fails it.
- An expensive check runs under an option of its own, `<LIBRARY>_ASSERT`, since Node has no switch
  that drops a check. Verified on 2026-12-05: `node --help` lists none.
- `import.meta.main` is true where Node runs the module, and false where another module imports
  it. Verified on 2026-12-05 on Node 22.23.5, where `tsc` typed it too.
- `rewriteRelativeImportExtensions` writes the import of `./tool.ts` as `./tool.js` at emit, for a
  page. Verified on 2026-12-05 with `tsc` 7.0.2.
- The words that a page shows stand in a `Record` of `Record`s. Verified on 2026-12-24 with `tsc`
  7.1.2 under `--strict`: a missing cell failed with `TS2741`, and a language with no branch of the
  `switch` with `TS2366`.
- JavaScript folds no name, so `𝐱` and `x` are two names, and a variable keeps the glyph of its
  equation (III.5). Verified on 2026-12-07 with `tsc` 7.0.2 and Node 22.23.5. Python folds both
  into one name, so its style keeps each name in ASCII.
- A brace takes one space inside, as `{ length: MODULUS }`. That exception to X.9 follows the
  TypeScript of this repository, as `contributor/ronri/pga_visualiser/tools/drive/view.ts` writes.

## Open questions

- Should a check compare the code blocks of `styles/STYLE_NIM.md` with the files of this project?
- Should a check hold the order of the sections of each style against `PORTABLE_CHARTER.md`, The
  style file? The audit holds each section that a file of this project cites, in each style, and
  neither their order nor the section Worked example.
