# Provenance

| Field   | Value |
|---------|-------|
| Harness | Claude Code |
| Author  | Claude |
| Date    | 2026-12-17 |
| Style   | CONSTITUTION.md and STYLE.md, followed. |
| Rules   | ef778f1bf315d854 |
| Review  | **Unreviewed.** Nothing here has been read line by line by a human. |

Origin: a curator project, from the request of the Architect on #1454 for one shared TypeID in
Nim. The Architect named it `bouncer`, since it checks identifiers. It replicates two
authorities, and section Tests names each file read, with its date and hash. There is no vendored
source.

## Package

**Bouncer is a nimble package that requires its compiler and nothing else.** `src/bouncer.nim` is
the umbrella, and the modules sit under `src/bouncer/`. So a project can pin it through Atlas, as
`curator/assayer` pins `curator/knoller`. A project that koch compiles can import the umbrella by
a relative path instead, as `overseer` reaches crier. Knower imports it so, and no project pins it
yet.

- Cost: Atlas writes a `--path` that drops the subfolder of the package (#1463). So a project that
  pins bouncer writes that path into its own `nim.cfg`, as `curator/assayer` does.

**No import of bouncer reaches a sibling project.** An install of the package does not carry one.
The check `koch.project-import` holds it, from a table of reaches
(`curator/overseer/PROVENANCE.md`, Imports).

- Cost: a project that imports the umbrella also takes `std/times` and `std/sysrand`. The maker of
  each UUIDv7 needs both.

**Each build of bouncer fails on an unused import.** `nim.cfg` at the root of the package makes
the warning `UnusedImport` an error, as it does for crier and knoller.

## UUID

**`uuids.nim` holds the 128 bits of RFC 9562 as 16 octets, in network byte order.** That is the
order in which §4 saves the binary form. So equality reads all 16 octets, and the order of the
octets of a UUIDv7 is the order of time (§6.11). The header of the module maps each code name to
the field of the RFC.

**The fields of version 7 work on two halves of 64 bits, as Figure 11 lays them out.** So no octet
of the layout takes an index of its own (Article V.8). `typeids.nim` reads the same halves for its
base32.

**Text is written in lowercase, and read in any case.** §4 allows either case, and the note under
its grammar reads any case. Lowercase output gives each identifier one text. Text that breaks the
grammar of §4 reads as none, and so do the URN form of Figure 4 and a form in braces. Verified by
`suites/test_uuids.nim`.

**Each UUIDv7 fills `rand_a` with the fraction of its millisecond, as Method 3 of §6.2 does.** So
identifiers that one process makes sort by time to one 4096th of a millisecond, about 244 ns.
Verified by `suites/test_uuids.nim`, which steps time past one such tick.

- Cost: 62 random bits stay, where 74 stand without the method. So two identifiers made in one
  tick match with a chance of 1 in 2^62.
- Cost: no counter, as Method 1 or 2 keeps. So two identifiers made in one tick sort at random.
- Cost: a clock that steps back breaks the order. §6.1, Reliability, leaves that case to the
  maker. The maker keeps no last identifier, so it skips the check that §6.2, Monotonic Error
  Checking, says it SHOULD make (#1454D3).

**The clock is `getTime` of `std/times`, and the random bits come from `urandom` of
`std/sysrand`.** The milliseconds keep their 48 low bits, as §6.1 truncates. So a clock past the
year 10889 wraps, and so does a time before the Unix epoch. The maker raises `OSError` where the
random source of the system fails. Verified by `suites/test_uuids.nim`.

## TypeID

**`TypeId[T]` is keyed by a Nim type, which declares its prefix beside its name.** The type reads
`type User* {.typeid: "user".} = object`, as #1454D5 a asks. So an identifier of one type where the
code asks for another fails the build, and the prefix takes no byte at run time. The name of the
type resolves as each name of Nim does. Verified by `suites/test_typeids.nim`, which holds each
misuse with `compiles`.

- Each call takes the type that declares the prefix, as `initTypeId(User)`, `User.prefix`,
  `text.flaw(User)` and `text.toTypeId(User)`. The Architect asked for this form (fact #1473D1).
  `TypeId[User]` in place of `User` fails at the line of a direct call. An overload with the
  pragma `error` refuses it, and gives the form of the call with `User` as its example (IV.1).
- Cost: each of the four calls keeps a second overload that only refuses. Nim adds its own
  words, "usage of … is an {.error.}", after the message.
- Cost: the text of the pragma `error` is a constant. So the message names `User` whatever type
  the caller wrote. A template could name that type, but its error would stand in bouncer, and not
  at the caller (#1454D6). Through a generic, the error stands in the generic, below the line of
  the caller.
- `TypeId[User]()` gives the nil ID, `user_00000000000000000000000000`, which the case `nil` of
  `valid.yml` holds. Only `initTypeId(User)` makes a new ID. The Architect ruled to keep this form
  and document it (#1473D2 a).
- Cost: two IDs made with it are one ID. The pragma `requiresInit` would refuse it, but its
  message names the field `uuid` and not the call to write. It would also bind each type that
  holds an ID, and `default(TypeId[User])` would still give the nil ID. Nim runs the default of a
  field at build time, so no form of the constructor can make a new ID.
- The pragma is `typeid`, as the Architect asked (fact #1473D1), and `prefix` reads the prefix.
  The pragma is a noun and not a verb (V.3), since it reads as a property of the type. Cost: the
  pragma `typeid` and the type `TypeId` differ only in the case of their first letter.
- Two types of one name in two modules take the name of their module, as `TypeId[users.User]` and
  `TypeId[admins.User]`. Each reads its own prefix.
- Two modules whose types hold the IDs of each other import each other with `{.cyclic.}`. The
  manual of Nim 2.4.4 gives that pragma in section Cyclic imports, and no marker type is needed.
- Two types that declare one prefix fail the build at the second, as #1521D1 a asks. A reader
  could not tell their IDs apart. The `typeid` macro keeps each prefix with the name and place of
  its type, in a table at build time. The error names the first type and its place. The empty
  prefix counts too, since two types of it both write a bare suffix.
- The check compares both the name and the place. A macro can give each type that it declares one
  place, so the place alone let two types of one macro share a prefix. Verified by
  `suites/test_typeids.nim`, over names that `genSym` and `ident` make.
- Cost: the table holds within one program. Two programs that declare one prefix can still write
  one stored file, and only a check of the whole tree would catch that.
- A second read of one name at one place passes. Nim reads the body of a generic routine again for
  each instance, so a type that such a routine declares would otherwise refuse itself. Verified by
  `suites/test_typeids.nim`, which builds one routine for two instances.
- Cost: a type that one template declares in two blocks keeps its name and its place, so both
  pass.
- Cost: each instance of a generic type shares the prefix of that type. So `Box[int]` and
  `Box[string]` write one prefix, and a reader cannot tell their IDs apart.
- Cost: `compiles` keeps the prefix that its probe declared, since Nim does not undo a global of
  build time. A later type of that prefix then fails. So each probe of the suite that builds takes
  a prefix that no other type of the suite declares.
- Cost: a prefix read from text at run time has no type. `flaw` names what the text breaks, and
  the caller picks the type.
- Cost: the rules of the text read the prefix as text (`toText`, `reading`). So the suite drives
  them over drawn prefixes, and the typed form over one declared type for each prefix of a case.
- Trap: some builds wrote the name of the type as its prefix (Open questions). `prefix` reads the
  prefix as a constant, and the build fails where that constant breaks section Type Prefix. So
  each routine that reads the prefix stops the build, and no identifier takes the fault. Verified
  by `suites/test_typeids.nim`, which plants such a prefix past the macro.

**Each error of the build is one error of Nim, at the line of the caller.** It says what is wrong,
and then how to fix it. The Architect ruled so as #1454D6, and crier renders none of them.

- A prefix that breaks section Type Prefix fails at its own text, as the `typeid` macro checks it.
  The message names the character or the length at fault, and gives a valid prefix where one
  follows. That prefix is the text in snake case, as `user_account` for `UserAccount` (#1454D9 a).
  An acronym ends a word before its last capital, as `http_server` for `HTTPServer`. A text that
  holds a letter outside ASCII gives no prefix, and the message asks for that letter in a to z.
- Each value that a message echoes stands in backticks, as IV.4 asks, so an empty value shows.
  A control character shows by its code, as `\x09` for a tab.
- A type that a template declares takes its name as written, with no mark of the template. Its
  place is the place of its pragma, since Nim gives the name of such a type the place of its `=`.
- Cost: where a macro makes a name with `genSym` and gives no prefix, the message shows the number
  that Nim adds to that name.
- A prefix with capital letters fails, and the library never writes it in lowercase itself
  (#1454D8 a). So the text in the code is the prefix of each stored identifier.
- A type that declares no prefix fails at its name, once the first routine reads its prefix. The
  message gives the pragma to add. A generic type takes it after its parameters, as
  `Box[T] {.typeid: "box".}`.
- Cost: above that error, the compiler prints one line for each instantiation. No library cuts it.
- A type built into Nim, as `int` or `seq[int]`, has no declaration to mark. So its error stands in
  bouncer, below the line of the caller, and names a type to pass in its place.
- Cost: a type with no name, as `ref User` or a tuple, fails inside `std/macros`, before bouncer
  reads it. The build stops, and its error says "node is not a symbol". Verified by hand with
  Nim 2.4.4, 2026-12-24.
- Cost: the error of a prefix stands in the body of the type, as a `typeof` of a block. A macro of
  a pragma of a type returns a definition of a type alone, so no plain error pragma fits there.
  The `error` of `std/macros` would print a stack trace of bouncer first.
- Verified by `suites/test_typeids.nim`, which writes each source into a new folder and reads the
  last line of the compiler, as knoller does in `test_purity.nim`. Each build takes a cache of its
  own folder, since Nim names a cache after the main module.

**The reader names the first rule that a text breaks, in the order of `Flaw`.** It reads the
separator, then the length, the characters and the edges of the prefix. Then it reads the
characters of the suffix, its length and its first character, and last the type. Characters come
before length in the suffix, so each case of `invalid.yml` reads as the flaw that its description
names. Verified by `suites/test_typeids.nim`.

**The suffix holds 128 bits of any version and variant, and the maker writes UUIDv7 alone.**
Section Compatibility with UUID asks for both. A prefix of 1 or 2 letters passes, as the
specification allows. Its advice of 3 letters or more binds the caller.

**Base32 shifts 5 bits at a time through the two halves of 64 bits.** It takes 26 steps for each
identifier.

- Cost: unmeasured. No caller makes identifiers on a hot path yet.

## Tests

**Each suite replicates one authority, and transcribes its cases, so no suite reads the network.**
Each assertion cites its section, figure or table. Each source was read on 2026-12-17:

- RFC 9562, IETF, May 2024, in text form from `www.rfc-editor.org/rfc/rfc9562.txt`: sha256
  `041870106b8701d9fa9261dcbc1679a6b7ab18cb179b37b69d7232431eac8042`. `suites/test_uuids.nim`
  replicates it.
- TypeID specification 0.3.0 of Jetify, from branch `main` of `github.com/jetify-com/typeid`,
  under the Apache License 2.0 of its `LICENSE`. `suites/test_typeids.nim` replicates it.
  - `spec/README.md`: sha256 `c48f563a66b0e176874d1a6195032a4801ba72e572b90bcfefae08ce894081a8`.
  - `spec/valid.yml`: sha256 `2b712a1323875eceb00a4cfd574d865e95d6aa17070e40f5a7ec783aaa9fd4df`.
  - `spec/invalid.yml`: sha256 `ab01bad4be62eda6783805cfcf9644acdfab02ce57a3b061d54653361dde0759`.
  - `LICENSE`: sha256 `43070e2d4e532684de521b885f385d0841030efa2b1a20bafb76133a5e1379c1`. Its
    line of copyright stays a blank template.

**A law holds each module against a reference that reads the authority, and not the module.** The
base32 of the module is held against `toSuffixReference`. It splits 130 bits written as text, by
the table of section Base32 Encoding. The rule of the prefix is held against `isMatch`, which
reads the regex of section Type Prefix group by group. Verified by `suites/test_typeids.nim`.

**Each law runs over seeded samples, and over every value where the domain is small.**
`samples.nim` draws the identifiers that both suites sample. Nil, Max and each single bit come
first, then random identifiers from a seed. Each suite names its count of samples as a constant.

**The suite carries the cases of TypeID as data, with no copy of their licence (#1454D4).** The
cases are short strings of test, and this record names their origin, hashes and licence.
Rejected: a copy of the Apache License 2.0 in this folder, which Section 4 of that licence asks
for with each derivative work. Cost: where short cases of test make such a work, the copy is
missing.

**A mutation of each rule below fails the suite of its module.** Each mutation was one change of
text in a copy of the module, then a run of that suite. Verified by hand with Nim 2.4.4,
2026-12-24. A rule that this list lacks was not probed.

- The maker, in `uuids.nim`: its clock, and the count of its random bits. Also a fraction that
  rounds down.
- The reader and writer of a UUID, in `uuids.nim`: an edge of the variant, the place of the version,
  and lowercase text.
- The reader of a TypeID, in `typeids.nim`: the order of the rules of the prefix, and that of the
  suffix. Also the type after both, the bound of 63 characters, and a `_` at the end of a prefix.
  Also the symbols of base32, and the first character of a suffix.
- The declaration, in `typeids.nim`: the check of its prefix, and the refusal of a shared prefix by
  name and by place. Also the second read that passes, and the guard in `prefix`.
- The messages, in `typeids.nim`: each kind of refused character, the length, and the end of a
  prefix. Also each word break of the fix, the export marker, the mark of a template, and a type
  built into Nim.

**`tests/probes.nim` does once what somebody waits on bouncer for, so `koch check-costs` holds its
cost** (`curator/overseer/PROVENANCE.md`, Costs of probes).

- It reads one identifier, refuses two, and writes one. A new UUIDv7 has no probe, since it reads
  the clock and the random source of the machine.
- Cost: that file marks its routines with a module of tallier, by a relative path. So it builds
  beside tallier alone, and `src/` still builds from its own folder.

## Open questions

- Why did some builds write the name of a type as its prefix? Three probes did so, each on the
  first build after an edit of `typeids.nim`, on a shared cache. The review of #1473 saw it in
  2 of 47 fresh builds of a caller with no edit. 22 other fresh builds wrote the declared prefix.
  - The guard in `prefix` stops such a build. A build that shows it again gives the case to reduce.

- Should the maker keep its last identifier, and check each new one against it? §6.2, Monotonic
  Error Checking, says it SHOULD. Two identifiers made in one tick would then also sort in the
  order made.
  - The question waits on a caller that needs that order.
- Should `toUuid` read the URN form of Figure 4, or a form in braces? Each now reads as none.
  - The question waits on a caller that holds such text.
