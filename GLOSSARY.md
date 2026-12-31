# delegations

The words that this repository uses for itself: who works in it, how it is laid out, what it
records, and what the audit reports. It also names the standards that every name in the
repository may draw on. A term enters only when the Architect selects it, and so does a
standard.

## Standards

- **The International System of Units**, BIPM, SI Brochure, 9th edition, 2019: `s` and `m`
  (Table 2), and the astronomical unit `au` (Table 8). Every prefix of Table 7 joins these units,
  as in `km`, `ms` and `ns`.
- **IEC 80000-13**, IEC and ISO, edition 2, 2025: `bit`, `B` for the byte, and the binary
  prefixes `Ki` and `Mi`, so `KiB` and `MiB`. A name takes them in its own case, as `kib` and
  `mib`. A free source with the same symbols is NIST, Prefixes for binary multiples.
- **CSS Values and Units Module Level 3**, W3C, Candidate Recommendation Draft, 2024: `px`
  (section 5.2, absolute lengths).
- **Projective Geometric Algebra Illuminated**, Eric Lengyel, Terathon Software, 2024: `PGA`,
  `RGA` and `CGA`. They are the projective, rigid and conformal geometric algebras, as the wikis
  at `rigidgeometricalgebra.org` and `conformalgeometricalgebra.org` expand them.
- **NIF data format**, nim-lang, version 2027, at commit `a31513c6` of `nifspec`, 2026: `NIF`,
  from the title of `doc/nif-spec.md`. Nimony, the next compiler of Nim, holds its trees in it.
- **RFC 9562**, IETF, Universally Unique IDentifiers (UUIDs), May 2024: `UUID` (section 4), and
  the versions `UUIDv4`, `UUIDv5` and `UUIDv7` (sections 5.4, 5.5 and 5.7).
- **TypeID specification**, Jetify, version 0.3.0 as read on 2026-12-17: `TypeID`, from the title
  of `spec/README.md` at `github.com/jetify-com/typeid`. A TypeID is the prefix of its type, then
  `_`, then a UUID in base32, as `user_01h455vb4pex5vsknk084sn02q`. A TypeID whose prefix is
  empty holds the UUID alone.
- **The Complete Lojban Language**, Logical Language Group, first edition 1997: `C` and `V`.
  `C` is a consonant, and `V` is a vowel other than `y` (4.1). The forms are `CVC`, `CCV`,
  `CVV`, `CVCC`, `CCVC`, `CVCCV` and `CCVCV` (4.4, 4.6). A `/` marks a medial pair that need
  only be permissible, as in `CVC/CV`. The author is John Woldemar Cowan, and the same symbols
  are free at `lojban.github.io/cll`.
- **Acronyms that a layman knows**, selected by the Architect: `3D`, `ID`, `JSON`, `URL`, `UI`,
  `RGB`, `RGBA`, `GIF`, `PNG`, `FOV`, `GL`, `GUI`, `DOM` and `fps`. Article V.9 keeps a layman
  as the test, and this list is the record of what passed it.
- **The LessWrong wiki**, LessWrong, as read on 2026-12-05: each concept that a page at
  `lesswrong.com/w` names, selected by the Architect. Such a term serves as a term of computer
  science does, with the meaning that its page gives. This entry allows the words of each term,
  and no acronym. So an acronym from the wiki stays only where a glossary defines it, as one of
  computer science does (Article V.9).

## Language

**Architect**:
The person who decides what to build and how to build it, reads the work, merges it, and
writes none of the code.
_Avoid_: owner, director, user, reviewer

**Curator**:
The role that keeps the charter, the root files and the curator projects, and never writes
code inside a contributor project.
_Avoid_: maintainer, admin

**Contributor**:
The role that works in one project under `contributor/`, and nowhere else.
_Avoid_: developer, worker, author

**Coordinator**:
The role that starts delegates, relays the rulings of the Architect to them, and
presents to the Architect what waits on them. It decides nothing, rests on the branch
`coordinator`, which takes no commit, and writes no file. At most one root coordinator works at a
time, beside any coordinator of an effort that spans several contributor projects.
_Avoid_: dispatcher, orchestrator, manager, lead

**Delegate**:
One run of a model under one role, which starts from an opening prompt or a brief. It works
on one branch, and the branch of the coordinator takes no commit.
_Avoid_: session, agent, assistant, bot

**Domain**:
One area of interest of the Architect. It is a folder under `contributor/` that holds the
projects which share a subject. The domain `common` is the one exception. Its projects share no
subject, and projects of the other domains import them.
_Avoid_: area, category

**Project**:
One folder that holds its own README, provenance, glossary, package file and tests. It is
the unit that one delegate works in, and does not leave.
_Avoid_: package, repo

**Artifact**:
A file that a build writes under `build/`, and that git never keeps.
_Avoid_: build product, output

**Charter**:
The five documents that every delegate follows: CONSTITUTION.md, STYLE.md, EXAMPLES.md,
GUIDE.md and CONTRIBUTOR.md.
_Avoid_: rules, law, guidelines, policy

**Entry file**:
The one file at the root that each harness reads first. It sends a delegate first to Claims and
evidence in the constitution, then names the reading order and the file of each role.
_Avoid_: agent file, root prompt

**Stamp**:
A short code that ties a file to what it was checked or made against. The stamp of a project
names the version of the rules for its content that the audit last checked.
_Avoid_: seal, hash, fingerprint

**Provenance**:
The record of a project: who made it, from what, how far it is checked, and why the design
is as it is.
_Avoid_: changelog, notes

**Glossary**:
The agreed vocabulary of the repository or of one project.
_Avoid_: dictionary, lexicon, terms

**Audit**:
One run of every check over the repository.
_Avoid_: lint, validation, review

**Check**:
One family of rules inside the audit, such as layout or form.
_Avoid_: validator, linter

**Finding**:
One broken rule that the audit reports, at a path and a line, with a message that ends in
the offending value.
_Avoid_: violation, fault, error

**Scope**:
The folder that a branch may change. The name of the branch fixes it.
_Avoid_: bounds, prefix, boundary

**Commit scope**:
The word inside brackets in a commit subject. It names the project that the commit belongs
to, or the role `curator` for a change outside every project.
_Avoid_: tag

**Project record**:
The three files that every project carries and a curator may write: `README.md`,
`PROVENANCE.md` and `GLOSSARY.md`. A text that names the project already can call them its
record.
_Avoid_: docs, metadata

**Role**:
The string that says who is speaking: `coordinator`, `curator`, `curator/<project>` or
`contributor/<domain>/<project>`. It opens every issue, pull request and comment, and it
labels every issue and pull request.
_Avoid_: identity, persona

**Queue**:
The open issues that carry the string of one role. They hold work that an earlier delegate
decided and left.
_Avoid_: todo, backlog, wish list

**Build script**:
The `tools/build.nim` of a project. It holds every subcommand that the project answers to.
_Avoid_: makefile, build file, task runner

**Driver**:
What works an interface as a person would, by its keys, its pointer and what it shows. The
subagent `driver` is one, and so is the code of a project that presses the keys of its own page.
_Avoid_: robot

**Subcommand**:
One command that a build script or `koch` dispatches, such as `test` or `fetch-assets`.
_Avoid_: verb, task, target

**Pin**:
The exact compiler that a project needs, as a version or a commit. Its package file names
it.
_Avoid_: version, requirement

**Store**:
The shared cache of fetched files, keyed by digest. `koch fetch-assets` fills it, and every
project reads it.
_Avoid_: asset store, cache, vault

**Front-end**:
One presentation target of a project: a browser page, or a desktop window.
_Avoid_: client, build, UI

**Ledger**:
The daily read of what GitHub records about the rules that no check reaches. `ledger.yml`
writes it into one issue.
_Avoid_: sweep

**Checklist**:
The rules that hold by reading, which a delegate posts in the conversation. It posts them at the
start, as each one resolves, and at handover, so the Architect sees where the work stands.
_Avoid_: carried list, todo list

**Handover**:
The moment when a delegate ends. It posts the checklist in full, and what is left.
_Avoid_: end of session, wrap-up, sign-off

**Brief**:
The issue, and the one chat message that points at it, that start a delegate. The issue says in
other words what the Architect asked, and the message may give the exact words. Both name the
role, the branch, and each default that the coordinator chose.
_Avoid_: assignment, task, ticket

**Index**:
The position of an element in an array or a sequence. A sequence counts it from zero, and an
array counts it over its index type, which can be an enum.
_Avoid_: slot, position

**Element**:
One item that an array, a sequence or a set holds. The element of a multivector at one basis is
its coefficient.
_Avoid_: slot

**Offset**:
The distance from one index or address to another, counted in elements or in bytes.
_Avoid_: slot, displacement

**Value**:
What an expression yields, and so what a binding, a field or an element holds. It is distinct
from the name or the index that reaches it, and from a reference to it.
_Avoid_: slot, content

**Slot**:
A place in a pool or a table that holds one element or none, and outlives each element it holds.
_Avoid_: bucket, cell

**Font face**:
One weight and style of one font family, held in one file, as Noto Sans at weight 700. CSS
declares one with `@font-face`.
_Avoid_: face, font, typeface

**Text format file**:
A message of Protocol Buffers that the repository commits as text, in a `.txtpb` file.
_Avoid_: record, committed worked example

**Format line**:
The one line of text that opens a file that a person keeps, and names its format and version.
_Avoid_: tag, magic number, opening
