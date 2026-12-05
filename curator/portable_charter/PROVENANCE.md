# Provenance

| Field   | Value |
|---------|-------|
| Harness | Claude Code |
| Author  | Claude |
| Date    | 2026-12-04 |
| Style   | CONSTITUTION.md and STYLE.md, followed. |
| Rules   | 32d8620e4f7836eb |
| Ported  | dda07b02272409e5 |
| Review  | **Unreviewed.** Nothing here has been read line by line by a human. |

Origin: a curator project, from a request of the Architect in a review of the charter. The
Architect asked for one file that guides one delegate who works alone in an isolated
repository. With it, that delegate writes code as the delegates of this repository do. The
project holds that file, `PORTABLE_CHARTER.md`, and the worked example that the file shows. No
authority is replicated, and there is no vendored source.

The name says what the project is. It is a charter that a project carries into a repository of
its own, where it needs nothing from this one.

## The core and the style

**`PORTABLE_CHARTER.md` keeps each rule of content, and drops each rule of coordination.** It keeps
the eleven articles, condensed, with the numbers of the source, so that a citation in code matches
the source. Two sections hold Article XI: The record, and Commits and branches. A rule that the core
folds into another leaves a gap in the numbers.

It keeps the tests, the record, the commits, the toolchain, the data and the prose. It drops the
roles, the labels, the carried list and the sign-off tables. It also drops the subagents, the
stamps, the drift check, the asset store and the log of claims. None of these exists in one isolated
repository, with one delegate.

**`PORTABLE_CHARTER.md` holds each decision, and `STYLE.md` holds how Nim spells it, so a project
changes its language by a change of `STYLE.md` alone.** The Architect asked for this split, so that
one core serves each language. A rule that holds in any language stays in `PORTABLE_CHARTER.md`. A
rule that names syntax, a tool or a library goes to `STYLE.md`. So the doc marks, the banners,
the indent, the idioms, testament, Atlas and the worked example are there. The case of each kind
of name stands in the core too, since it holds over the community of each language (Python
style).

- `PORTABLE_CHARTER.md`, The style file, lists the sections of each style file, in order. The audit
  resolves each section of `STYLE.md` that `PORTABLE_CHARTER.md` cites against
  `curator/portable_charter/STYLE.md`, the nearest file of that name. So a section that the core
  cites and the style lacks fails the audit. Verified by `nim r koch check-files`, 2026-12-03:
  before the style existed, it reported each cited section as absent.
- The core is `PORTABLE_CHARTER.md` and not `AGENTS.md`, so that no harness reads it as the entry
  file of this folder. A project copies it as `AGENTS.md`. The style keeps the name `STYLE.md`, as
  in a project.
- Each file names its version in its first line, and the core also names the date of the charter
  that it distils. The style names the version of the core that it spells. The `Rules` row of a
  project names both versions.
- Cost: a project reads two files and keeps them in step. Where they disagree, the core wins
  until the Architect rules, and the delegate reports it. A style file for another language
  waits for the Architect.
- The `Ported` row ties the core to the charter (Port of the charter).

## Port of the charter

**The `Ported` row names the stamp of the root files that the core distils, and the audit fails
it once they move.** The Architect ruled this, as D9 a of
[#1169](https://github.com/mraxilus/delegations/issues/1169). Only a root curator branch writes a
root file, and a finding inside a curator project blocks it (`curator/audit/src/scope.nim`). So a
change of a root file cannot merge before that branch ports it. `CURATOR.md`, duty 1, binds that
branch, and `README.md`, Follow the charter, gives the steps.

The stamp reads seven root files whole, which `SOURCES_PORT` in `curator/audit/src/provenance.nim`
lists. These are the five documents of the charter (`CURATOR.md`, duty 1), `AGENTS.md` and
`GLOSSARY.md`. Each of them is a source of the core. The five documents say that `PROVENANCE.md`
never narrates, and `AGENTS.md` alone says it of the whole record. `GLOSSARY.md` alone lists the
acronyms that a layman knows.

Sections of process count, because the core carries rules from several of them. Its rules of
commits come from `CONTRIBUTOR.md`, Branch and commits. Its rules of report and decisions come from
`GUIDE.md`, Output contract. The `Rules` row leaves both sections out (`SECTIONS_PROCESS`).

- The suite `test_audit.nim` of `curator/audit` holds the stamp to each source whole, in order. It
  also holds that an edit of a section of process, of `AGENTS.md` or of `GLOSSARY.md` gives the
  finding at the record alone. That finding blocks a root curator branch and a branch of the
  project, and every other branch holds it.
- Cost: each change of those files, even of a rule of coordination that the core drops, asks for
  a read and a new row.
- Cost: a rule that the checker holds, and no root file states, reaches the core by reading alone.
- Rejected: a test of this project that holds the stamp. The planner runs a suite only where code
  of its project changes (`plan.nim`), so it runs on no branch that changes a root file alone.
- Rejected: a commit in the first line of the core, as the link. A port reaches `main` as a squash
  merge, which no branch can name before it lands.
- Rejected: `CURATOR.md` and `COORDINATOR.md`, which hold rules of coordination alone.

## Gate and rules of form

**The gate needs no network and no other repository, so the delegate checks form by reading.** The
Architect ruled this, as D2 c of #1170, because a project can lack access to the network and to
this repository. So the rules of form stand in words. `PORTABLE_CHARTER.md`, Article X, holds each
one that holds in any language, and `STYLE.md`, Form, holds those of Nim. The gate runs the tests,
the commit rules, and the drive of a page where one exists.

Rejected: knoller from a clone of this repository at a fixed commit, and knoller from `PATH`,
since each needs access that a project can lack. Cost: layout holds by reading alone. Under
that condition, the probe drifted by 10 findings of knoller, measured with `knoller --check`
on 2026-12-03.

Two rules of form follow what knoller reads, rather than the wider text of `STYLE.md`. The
count of blank lines holds between two definitions alone, since knoller reads no other gap.
Import groups keep their order, with no blank line asked between them, since the repository
splits on that blank line and the probe has none.

**A style file may name the standard formatter of its language, and its output then wins.** The
Architect ruled this, as D5 a of #1170. A language with a standard formatter, such as Go or Rust,
would otherwise fight the core at each run of that formatter. The output replaces each rule of
Article X that the formatter settles, and the rest of the article stands. The gate runs the mode of
the formatter that only checks, since the formatter comes with the toolchain and needs no network.
Cost: two projects in two languages can differ in layout.

The Nim style names no formatter, so each rule of Article X holds there. `nimpretty` ships with
Nim 2.4.2, but it drops one of the two spaces before a trailing doc, which X.9 asks for. Verified
by a run of `nimpretty` on a copy of `src/ring.nim`, 2026-12-03: it rewrote three lines, each in
that way.

## Branch and missing network

**The delegate works on a branch, never commits to `main`, and the Architect merges each
delivery.** The Architect ruled this, as D1 a of #1170, because the merge is the one point where the
Architect reads each delivery before it lands. Cost: each delivery waits for the Architect.

**Where nothing can supply a package, a font face or a browser, that is a finding.** The Architect
ruled this, as D4 a of #1170. It extends the rule on a compiler pin that nothing can serve, and it
keeps the rule against vendored source. Cost: a project with no network stops at its first missing
dependency until the Architect acts.

## Worked example

**The code of this project is the worked example of `STYLE.md`, byte for byte.** `src/ring.nim`,
`tests/suites.nim` and `tests/test_modulus_4.nim` equal the code blocks of that file, and
`tests/test_modulus_5.nim` is the twin that it names. So the tests of this repository run the
example. The module is `ring` and not `portable_charter`, to match the example, so the project has
no umbrella named after it. Verified by `test_modulus_4.nim` and `test_modulus_5.nim`, over every
pair and triple of each ring size: commutativity, associativity, identity, inverse and involution.
Cost: only reading holds the equality of the code blocks and the files (Open questions).

## Toolchain

**The compiler is pinned exactly, at the version that this project was verified on**:
`requires "nim == 2.4.2"` in `portable_charter.nimble`. The pin moves with `curator/audit`, which
holds the version that builds koch. Verified by `test_modulus_4.nim` and `test_modulus_5.nim` on Nim
2.4.2.

## Python style

**`python/STYLE.md` spells version 7 of `PORTABLE_CHARTER.md` in Python, with uv, ruff, ty, pytest
and hypothesis.** The Architect named uv, ruff and hypothesis, and ruled ty the checker of types (D6
b of #1170). This delegate chose pytest. The file has the sections of `PORTABLE_CHARTER.md`, The
style file, in order.

- The Python style lives in `python/`, so that the Nim style stays the nearest `STYLE.md` to
  `PORTABLE_CHARTER.md`. So the audit holds the sections of the Nim style alone, and reading holds
  those of the Python style.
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
  the five tests of the example, each in `lowerCamelCase`.
- Cost: a call of a library keeps the `snake_case` of that library, so a file shows two cases of
  callable. A reader of Python meets a look that PEP 8 does not give.
- Rejected: the cases of PEP 8, with an exception in the core for Python (D11 b). Rust also
  spells a callable as a local, so its style would ask for the same exception.

**The worked example lives only as code blocks, so no test of this repository runs it.** The checker
refuses each kind of file that it does not read, such as `.py` and `.toml` (check `KindFile`). The
Architect ruled that the example stays checked by hand (D7 a of #1170). A test here would need the
repository to admit Python for one example.

Verified by hand on 2026-12-05, in a copy outside this repository. A script wrote each code block
of `python/STYLE.md` into an empty folder, so the files are the blocks, byte for byte. The cache of
uv held each package, `.venv` was absent, and each request to the network was refused. Each
command of the Worked example then passed.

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

Cost: no check of this repository reads the Python style. So a change of the core can leave it
behind in silence, and only its version line says which core it spells.

## Open questions

- Should a check compare the code blocks of `STYLE.md` with the files of this project?
- Should a check hold the sections of `python/STYLE.md` against `PORTABLE_CHARTER.md`, The style
  file?
