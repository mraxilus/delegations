# Provenance

| Field   | Value |
|---------|-------|
| Harness | Claude Code |
| Author  | Claude |
| Date    | 2026-12-03 |
| Style   | CONSTITUTION.md and STYLE.md, followed. |
| Rules   | 3f758f030ddff165 |
| Review  | **Unreviewed.** Nothing here has been read line by line by a human. |

Origin: a curator project, from a request of the Architect in a review of the charter. The
Architect asked for one file that guides one delegate who works alone in an isolated
repository. With it, that delegate writes code as the delegates of this repository do. The
project holds that file, `SOLO.md`, and the worked example that the file shows. No authority is
replicated, and there is no vendored source.

## The core and the style

**`SOLO.md` keeps each rule of content, and drops each rule of coordination.** It keeps the
eleven articles, condensed, with the numbers of the source, so that a citation in code matches
the source. It keeps the tests, the record, the commits, the toolchain, the data and the prose.
It drops the roles, the labels, the carried list and the sign-off tables. It also drops the
subagents, the stamps, the drift check, the asset store and the log of claims. None of these
exists in one isolated repository, with one delegate.

**`SOLO.md` holds each decision, and `STYLE.md` holds how Nim spells it, so a project changes
its language by a change of `STYLE.md` alone.** The Architect asked for this split, so that one
core serves each language. A rule that holds in any language stays in `SOLO.md`. A rule that
names syntax, a tool or a library goes to `STYLE.md`. So the case of each kind of name, the doc
marks, the banners, the indent, the idioms, testament, Atlas and the worked example are there.

- `SOLO.md`, The style file, lists the sections of each style file, in order. The audit resolves
  each section of `STYLE.md` that `SOLO.md` cites against `curator/solo/STYLE.md`, the nearest
  file of that name. So a section that the core cites and the style lacks fails the audit.
  Verified by `nim r koch check-files`, 2026-12-03: before the style existed, it reported each
  cited section as absent.
- The core is `SOLO.md` and not `AGENTS.md`, so that no harness reads it as the entry file of
  this folder. A project copies it as `AGENTS.md`. The style keeps the name `STYLE.md`, as in a
  project.
- Each file names its version in its first line, and the core also names the commit that it
  distils. The style names the version of the core that it spells. The `Rules` row of a project
  names both versions.
- Cost: a project reads two files and keeps them in step. Where they disagree, the core wins
  until the Architect rules, and the delegate reports it. A style file for another language
  waits for the Architect.
- Cost: nothing detects drift between the core and the charter (Open questions).

## Gate and rules of form

**The gate needs no network and no other repository, so the delegate checks form by
reading.** The Architect ruled this, as D2 c of the review, because a project can lack access
to the network and to this repository. So the rules of form stand in words. `SOLO.md`, Article
X, holds each one that holds in any language, and `STYLE.md`, Form, holds those of Nim. The gate
runs the tests, the commit rules, and the drive of a page where one exists.

Rejected: knoller from a clone of this repository at a fixed commit, and knoller from `PATH`,
since each needs access that a project can lack. Cost: layout holds by reading alone. Under
that condition, the probe drifted by 10 findings of knoller, measured with `knoller --check`
on 2026-12-03.

Two rules of form follow what knoller reads, rather than the wider text of `STYLE.md`. The
count of blank lines holds between two definitions alone, since knoller reads no other gap.
Import groups keep their order, with no blank line asked between them, since the repository
splits on that blank line and the probe has none.

**A style file may name the standard formatter of its language, and its output then wins.**
The Architect ruled this, as D5 a. A language with a standard formatter, such as Go or Rust,
would otherwise fight the core at each run of that formatter. The output replaces each rule of
Article X that the formatter settles, and the rest of the article stands. The gate runs the mode
of the formatter that only checks, since the formatter comes with the toolchain and needs no
network. Cost: two projects in two languages can differ in layout.

The Nim style names no formatter, so each rule of Article X holds there. `nimpretty` ships with
Nim 2.4.2, but it drops one of the two spaces before a trailing doc, which X.9 asks for. Verified
by a run of `nimpretty` on a copy of `src/ring.nim`, 2026-12-03: it rewrote three lines, each in
that way.

## Branch and missing network

**The delegate works on a branch, never commits to `main`, and the Architect merges each
delivery.** The Architect ruled this, as D1 a, because the merge is the one point where the
Architect reads each delivery before it lands. Cost: each delivery waits for the Architect.

**Where nothing can supply a package, a font face or a browser, that is a finding.** The
Architect ruled this, as D4 a. It extends the rule on a compiler pin that nothing can serve,
and it keeps the rule against vendored source. Cost: a project with no network stops at its
first missing dependency until the Architect acts.

## Worked example

**The code of this project is the worked example of `STYLE.md`, byte for byte.** `src/ring.nim`,
`tests/suites.nim` and `tests/test_modulus_4.nim` equal the code blocks of that file, and
`tests/test_modulus_5.nim` is the twin that it names. So the tests of this repository run
the example. The module is `ring` and not `solo`, to match the example, so the project has no
umbrella named after it. Verified by `test_modulus_4.nim` and `test_modulus_5.nim`, over every
pair and triple of each ring size: commutativity, associativity, identity, inverse and
involution. Cost: only reading holds the equality of the code blocks and the files (Open
questions).

## Toolchain

**The compiler is pinned exactly, at the version that this project was verified on**:
`requires "nim == 2.4.2"` in `solo.nimble`. The pin moves with `curator/audit`, which holds the
version that builds koch. Verified by `test_modulus_4.nim` and `test_modulus_5.nim` on Nim
2.4.2.

## Open questions

- Should a check compare the code blocks of `STYLE.md` with the files of this project?
- Should a check compare the commit that `SOLO.md` names with the charter on `main`?
