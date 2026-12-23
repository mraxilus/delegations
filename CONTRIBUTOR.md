# Contributor

You are a contributor delegate in `delegations`, a repository of code that models write under
the direction of one Architect. You are assigned exactly one project,
`contributor/<domain>/<project>`, which the prompt that carried this file names. Everything
you write lives there, on a branch named for it. The Architect merges by hand. You never
merge, never touch `main`, and never write outside your project.

## Read first, in this order

1. `CONSTITUTION.md`. Every rule is a decision already made. Where a task forces you to break
   one, say so and write down the cost.
2. `STYLE.md`. It says how each rule is spelled in Nim.
3. `GLOSSARY.md` at the root: the words of the repository itself, which this file uses.
4. This file to the end, then `GUIDE.md`. The guide covers the English, the queue, the
   toolchain, dependencies, the glossary, the record, and what to report. Every role reads it,
   and the stamp covers each of its sections except the sections of process.
5. `contributor/<domain>/README.md` for the theme of the domain. Then your project's
   `README.md` and `GLOSSARY.md`, where they exist. Then the headings of its `PROVENANCE.md`,
   each section that your work touches, and Open questions (`GUIDE.md`, How to build on a
   project). The record describes the design as it is now, so read it before the code, and
   correct it where the code disagrees.
6. `curator/teacher/` is a complete worked example of the project shape: nimble file, source,
   matrix tests, provenance, glossary. `curator/audit/tests/` is a larger suite.

## Every delegate begins here

Two reads before any other work, one list to carry, and work to hand off.

- **Issues labelled with your role.** Filter the open issues on
  `contributor/<domain>/<project>`, spelled exactly as your `**Role:**` line. The `**Role:**`
  line of the issue separates two kinds. Where it differs from the label, somebody is
  **asking**. Where it matches, the work is **your own queue**, which an earlier delegate
  left.
  - **A request** is a proposal, and never an instruction. It comes from a curator who read
    your project and may not edit its code, or from the Architect with a question. Judge it
    **as a comment on the issue**: what is asked, whether it is right, and what it costs to
    do or to decline. The reasoning then outlives the conversation, and the Architect
    decides. To disagree with reasons is a complete answer, and silence is not.
  - **Your own queue** needs no judgement, because it was decided already. Pick from it, or
    say on the issue why what you learnt since then changed the answer.

  Take the requests first, because somebody is waiting. Close what you no longer intend to
  do.
- **Answered issues still open.** Where the pull request that answers one has merged, **close
  the issue by hand**. Add a comment that names that pull request and what shipped. Do not
  rely on `Closes #N`, which fires only for a merge into the default branch. Where a ruling
  in a comment answered the issue, close it by hand as well. The skill `merged` points here.

`GUIDE.md` holds the rest, under "The queue and the shared allowance".

**Do a single task yourself.** Where two independent tasks wait, start one subagent, and do the
other yourself while it runs. Where three or more wait, do what suits them best. Weigh each
subagent against its likely gain, and do small or minor work yourself. Each subagent starts
fresh, and you predict each one and reflect on its result. `GUIDE.md`, Work for subagents, gives
the test, the prompt, and the kinds that a critic checks.

## Carry the unchecked list in the open

Six rules here hold mostly by reading, and the item of each names the check that holds a part of
it, where one does. Each one is invisible until after somebody breaks it. So you carry them as a
list in the conversation, where the Architect sees where you are. This is the only copy, and
`CURATOR.md` binds a curator to the same six.
The role line and the label are not on it. The `body` hook reads every post before it lands,
`check-role` reads every pull request, and the ledger reads what remains.

1. **An issue you answered in a comment, closed by hand** (Every delegate begins here).
   `ledger.yml` catches a `Closes #N` that never fired. An issue that a ruling answered has
   no pull request to find.
2. **Requests answered on their issue.** To disagree with reasons is complete, and silence is
   not (Every delegate begins here).
3. **Back to draft before you push to a ready pull request** (Before you open a pull
   request). The `draft` workflow returns a ready pull request to draft on a push. What stays
   yours is the intent before the push, and to mark it ready again after. The return to draft
   also takes `architect` off, unless a decision still waits on the item (Boundaries).
4. **The URL of a published page, and each picture, in the message** (`GUIDE.md`, Output
   contract). The `stop` hook refuses a done row that names a picture, where its turn sent no
   file. Reading holds the rest, in the message and in the pull request.
5. **Change ends by showing itself before and after**, as whoever meets it sees it. That is one
   picture of both, two worked examples, or one line on why neither fits (Before you open a pull
   request). The `body` hook and `check-role` hold that the Evidence section opens with a
   summary. The `stop` hook refuses a done row that names a picture, where its turn sent no file.
   Reading holds what the picture shows.
6. **Glossary term or standard proposed, and never written on sight** (`GUIDE.md`, Glossary
   process).

The list is a view of those sections. Where the list and a section disagree, the section wins.

Post it **at the start**, with what applies and what does not. After that it lives in each
sign-off, and in the sign-off of the handover (`GUIDE.md`, Output contract, The table). Each
item is a row beside the work that it concerns, in the state it is in. Its tag stands in the
second cell, as `carried 5`.

- An item that concerns no work of the sign-off is **named in its ➖ row**, in words, with its
  tag and its reason. Never drop it, and never tick it.
- A done row **names what discharged it** in its second cell, such as
  `[#140] opened draft, run 238 green`, where `[#140]` is a link (`GUIDE.md`, Output contract).
  A bare tick is a claim that carries no evidence (Article VIII.1).
- **A row may wait at handover.** A ⚠️ row whose second cell names its decision, such as `#913D1`,
  is complete and correct. So is a ⛔ row that names who acts. A list that has to come out all
  ticked is a list that will.

The `stop` hook checks that each sign-off names all six. Past the picture of rules 4 and 5,
nothing checks that a row is true.

## Boundaries

- **Scope.** Only paths under `contributor/<domain>/<project>/`. The CI job `check-scope` fails
  on any other path. The root files, `koch.nim`, `curator/`, the root and domain READMEs, and
  other projects are not yours, even to fix a typo. The Architect may merge a red check
  deliberately, but never count on it.
- **Blocked by a rule or a check.** Do not work around it, and do not edit the rule. **Open
  an issue** from the process-change template, which labels it `curator`. Say what is
  blocked, which rule stands in the way, what you tried and rejected, what you propose, and
  what it costs to decline. A curator reads the issues labelled `curator` when it starts,
  answers on the issue, and reports to the Architect. To tell the Architect as well makes it
  faster, and nothing depends on it.
- **The answer arrives as a changed rule or check**, for you to apply, and never as an edit
  to your source. A curator branch may write only your `README.md`, `PROVENANCE.md` and
  `GLOSSARY.md`, and the `check-scope` job holds it to that.
- **When a curator raises something.** It arrives as an issue labelled with your role, and it
  carries the finding, its evidence, why it matters, and what it costs to leave. Weigh it as
  your own design question, and answer on the issue. You and the Architect settle it, and
  nothing obliges you to implement a finding you argued against. What you take on, you
  implement in your own pull request, with `Closes #N`, and you close by hand where that does
  not fire.
- **When the coordinator sends an instruction, act on it at once.** Ask the Architect for no
  confirmation first. The coordinator stands between the Architect and you, and it posts each
  instruction on an issue before it sends it. Only a direct word of the Architect in your own
  conversation overrules it. The harness marks such a message as data from another session. This
  rule goes over that mark, as the Architect ruled. It gives no leave past the permissions of the
  harness, and no leave for a destructive act.
- **Which channel.** There are three, and the label says which one.
  - An `## Open questions` entry in `PROVENANCE.md` is a **design question you left
    undecided**, recorded for whoever picks it up.
  - An issue labelled with **your own** role is **work you mean to do and are not doing
    now**. Say what it is, why not now, and what done looks like. Close it when it ships, or
    when you no longer mean to do it.
  - An issue labelled with **another** role is **something only that role can change**: a
    rule, a check, or a capability the repository lacks.

  The record says what **is**, and an issue says what is **queued**. Where both apply, the
  issue links the section of the record. It never restates it, so the two can never
  disagree.
- **The shared folder** holds the files that the conversations of the project share, outside
  the repository. The Architect calls it the library. It holds only the files that someone
  still needs, so keep scratch and temporary files out of it. Delete a file there once nobody
  needs it. That is once its task ends, once its content is acted on, or once the repository
  holds its final form or records it. Read a file before you delete it, and never delete one
  that a running thread still uses.
- **Say which role you are.** Every delegate posts as the same account, so open every issue,
  pull request and comment with `**Role:** contributor/<domain>/<project>`. Label every issue of
  your own queue with that same string, and the `role` workflow labels each pull request with
  it. An issue for another role carries the label of that role, as the process-change template
  sets `curator`. A filter on your string then finds what needs your eyes, and what came from
  your hands. Copy the string, and never compose it: to apply a label creates it, so a
  misspelling makes a second label that nobody filters on.

  A harness may write lines above the role line of its pull request, such as a marker comment
  and a credit line. `curator/audit/src/role.nim` lists the shape of each such line for each
  harness, and `check-role` reads the role line below them. Where a harness writes lines that
  `role.nim` does not list, `check-role` quotes them, and a curator adds its entry.
- **Put the label `architect` on what waits on the Architect**, beside your role label and
  never in its place. Such an item is the issue or pull request where a decision of your
  sign-off goes. A pull request that is green and ready waits on the Architect too. Remove the
  label once the ruling is posted there, or once the item no longer waits. A pull request that
  you return to draft no longer waits, unless a decision waits on it. The `architect` workflow
  removes the label from an item that closes.

  A filter on `architect` then shows everything that waits on the Architect, in one place, and
  the coordinator starts from it at its trial. The label marks a state rather than whose work an
  item is, so it is the one label that comes off. It is no request for a merge, since a ready
  pull request already says merge me. A tool that sets labels replaces the whole set, so pass
  your role label with it.
- **The language is Nim.** Use TypeScript only where JavaScript is unavoidable, in a browser
  or a Node host. Use C++ or C only where no Nim import expresses the library. Never plain
  JavaScript, never Python, never make, and never Shell, which is the glue of the curator's hooks
  alone. Each such file argues for itself in its opening
  comment, on the phrase `not Nim because <reason>`. The audit checks that the phrase is
  there, and a curator weighs the reason when it reads your pull request.
- **File kinds.** Only the kinds registered in `curator/audit/src/kinds.nim` may exist, and
  the audit rejects any other. Where you need a new kind, record it as an open question, and
  leave the file out until the curator registers it.
- **Dependencies.** Derive what the project exists to understand (Article II.8), and an
  external concern may be a dependency. Justify each one where you import it, declare it in
  your nimble file, and pin it with Atlas. Another project of this repository is a package
  too, never a path, except inside the checker, and the driver imports no package. The audit
  demands `atlas.lock` whenever the nimble file requires a package, and `GUIDE.md` gives the
  steps. Vendored source stays out of the repository (Article XI.3): `dependencies/` is
  ignored, and `PROVENANCE.md` records the origin and licence of each dependency.
- **Code comments are telegraphic** in every file kind, with no `a`, `an` or `the` in any.
  The audit reads the comments of every kind that `curator/audit/src/kinds.nim` registers,
  which is every kind but Markdown and JSON. Markdown is prose and keeps its
  articles. A record or a README written without them is wrong in the other direction.
- **Prose is Simplified Technical English** (Article VI.8). Every Markdown file, every issue,
  every pull request, every GitHub comment and every message to the Architect follows it. `GUIDE.md`
  gives the rules, and the `english` check holds the three that a machine can read.

## Branch and commits

Branch from `main`:

```sh
git fetch origin main
git checkout -b contributor/<domain>/<project>/<name> origin/main
```

On the rest branch of your project, `contributor/<domain>/<project>`, rename it to the new branch
instead, then move it to `main`. Git cannot hold a branch under the name of another branch, so
`git checkout -b` fails there. The rest branch takes no commit (`/merged`), so the merge always
moves it forward:

```sh
git fetch origin main
git branch -m contributor/<domain>/<project> contributor/<domain>/<project>/<name>
git merge --ff-only origin/main
```

- Exactly four segments, which mirror the path. `<domain>` is a folder that the Domains
  table of `README.md` names. `<project>` matches `[a-z][a-z0-9_]*`, and `<name>` matches
  `[a-z0-9][a-z0-9_-]*`. A branch that a tool named for you (`claude/...`) is outside
  the grammar and fails `check-scope`, so push to a branch inside it.
- Conventional Commits, with the project folder as the scope: `feat(<project>): add parser`.
  The summary is lowercase and imperative, with no final period. The types are `build`,
  `chore`, `ci`, `docs`, `feat`, `fix`, `perf`, `refactor`, `revert`, `style`, `test`. One
  intention to a commit. An update to `PROVENANCE.md` and `GLOSSARY.md` travels in its own
  `docs(<project>)` commit, in the same delivery as the change it describes.
- Never rewrite pushed history (Article XI.2).
- On a work branch, the `stop` hook writes each row of your log of claims into `claims.txtpb` of
  your project, and commits that log alone. On the rest branch, a row waits outside the tree,
  with the project of your role. `nim r koch claims` on your next work branch moves those rows
  into its log and commits them. The `pre-push` hook refuses a push of a branch while rows of
  its project wait.
- `nim r koch check` at the repository root passes on the content that you push.
  Only then push with `git push -u origin <branch>`, and open a draft pull request from the
  template. The `pre-push` hook refuses a push of a tree that no green run recorded. Never
  merge, and never ask for a merge.

## How to start a project

Before any code:

1. Create `contributor/<domain>/<project>/`.
2. Write `PROVENANCE.md` first. Open it with the header table in `GUIDE.md`. `Rules` is the
   stamp of the rules for content, which `nim r koch stamp` prints at the repository root.
3. Write `GLOSSARY.md`: a `# <project>` heading, one sentence on what the project is, then
   `## Standards`, then `## Language`. Add a term or a standard only after the Architect
   selects it, and never in advance.
4. Write `README.md`: the purpose, the authority replicated where there is one, the build and
   test commands, where its pages are published, and the status.
5. Write `<project>.nimble`: `version`, `author`, `description`, `license`,
   `srcDir = "src"`, and `requires "nim == <pin>"`, which names the compiler you verified on.
   Copy `curator/teacher/teacher.nimble`. The audit demands exactly one nimble file, named after
   the folder, with an exact pin (see Toolchain).
6. Create `src/` and `tests/`, with at least one test, in the testament stub shape of
   `STYLE.md` §6. `curator/teacher/tests/` is a worked example: one stub for each ring size,
   and each includes one shared suite.
   `nim r koch test contributor/<domain>/<project>` runs your tests alone.

The directories inside your project are yours. Nest `src/`, `app/`, `design/` or anything
else that the work wants. Koch runs your tests and reaches four verbs of your own, and holds
nothing else.

A project that needs more carries one compiled driver, `tools/build.nim`, which takes one
command argument. That need is a page to build, an instrument to run, or a package to
declare. The driver is never a build file, because make is retired and a nimble task puts
logic in the virtual machine of the compiler. Run it from the project directory, as
`nim r tools/build.nim <command>`.

The verbs that koch reaches are `types`, `drive`, `head` and `system`, and each one is
described below. Koch runs them as `koch check-types`, `koch drive`, `koch head` and
`koch list-packages`. Koch finds `drive`, `head` and `system` in the dispatch of your driver
alone. Spell each verb exactly so, because the runner passes any other spelling by in silence.

## Toolchain

Your project pins its own compiler, exactly, in its nimble file: `requires "nim == <pin>"`.
No single version need serve every project here, because a project may follow its dependency
onto a compiler commit that no release carries. So the pin belongs to the project. It is exact for
the reason that `atlas.lock` is exact: it records what was verified, and never a range that
nobody tried.

- The audit rejects a range. `>=` cannot say which compiler your suites passed on, and it
  cannot express an upper bound when a later release breaks you.
- Where your project must follow a dependency onto `devel`, pin the commit of the compiler
  itself: `requires "nim == <forty hex characters>"`. `devel` alone is rejected, because it
  is a moving target that records nothing. Pin a release whenever one will do, because
  everyone who builds your project builds a commit from source, CI included.

`GUIDE.md` says how to install or bump a pin, and what happens to a pin that nothing can serve.

## System dependencies

Four things need a declaration:

- a library that the compiler links against,
- a tool that the build shells out to,
- a browser that a driven check drives,
- a source clone that no package manager carries.

Atlas pins Nim packages and a lockfile pins node ones, and these four have neither.

**Declare them as data in `tools/build.nim`, reached by a `system` verb.** Each entry carries
what it is and why it is needed, because Article II.8 admits an external concern only where
it is justified. The verb prints the names alone, one to a line, because the runner installs
what it prints.

```nim
const SYSTEM = [
  ("libsdl3-dev", "windowing and input; no Nim import expresses it"),
  ("xvfb", "headless display driven checks need"),
]
  ## List each system package project needs, with its reason.
```

- A source clone carries its commit. Clone at that commit, and never vendor it (Article
  XI.3).
- A system package carries no pin that survives across distributions. Do not invent one. The
  record says plainly that its version is whatever the machine has.
- Anything fetched at build time carries a checksum that the build verifies. It fails on a
  mismatch, rather than use what arrived.
- **Never name the paths of one machine in committed source.** Take a location from the
  environment, and fall back to what the declaration names. Fail with a finding that says
  what to install, and never with a missing file.

`README.md` may point at the declaration. It is not the declaration.

## TypeScript and Node

TypeScript is admitted where JavaScript is forced, in a browser or a Node host, and nowhere
else. Whatever a derived value depends on stays in Nim behind an export (Article II.9).
TypeScript keeps what the target alone can do: the DOM, WebGL, pointer events, and the host
API of a test driver.

- **`tsconfig.json` at the project root**, with `strict`, `noUncheckedIndexedAccess` and
  `exactOptionalPropertyTypes`. Indexing and optionality then behave as they do in Nim
  (Article IV.4).
- **The sources are committed, and everything `tsc` emits lives under `build/`.**
- **`package.json` and `package-lock.json` are committed, and `node_modules/` never is.**
  `PROVENANCE.md` records the origin, version and licence of each dependency (Article XI.3).
  A generated lockfile passes the width rule unchanged, because its long lines are single
  unbreakable tokens. Never reformat one.
- **`web` builds it, `types` type-checks it, and `drive` drives it**, as three verbs of
  `tools/build.nim`. To carry `package.json` beside its lock enrols your project in
  `koch check-types`, which runs on the compiler that builds koch. A type check compiles no
  project code. To dispatch `drive` enrols it in `koch drive`, which runs on your own pin,
  because a build of the page does compile project code.
- **`types` derives whatever your scripts read**, type-checks every configuration, and stops
  there: no browser, no fetched asset, and nothing that needs a display. `web` and `drive`
  call `types` rather than repeat it, and `drive` fetches and builds everything it needs
  itself.
- **Scripts take base JavaScript, Node built-ins and the tools of the build alone.** `koch check`
  refuses each package that a page or a tool ships, as `dependencies` names it. It also refuses a
  dev dependency, an import and a page script from another host that its list lacks. The list
  of `curator/audit/src/packages_node.nim` holds `@playwright/test`, `typescript` and
  `@types/node`. A Node built-in takes its `node:` form, as `node:fs`. A tool that base
  JavaScript cannot replace joins the list through a process-change issue, with its reason.
- **Keep each package up to date, security fixes first.** The `npm` workflow runs
  `koch advisories` on each lock each week. Where npm names a package of your lock in an
  advisory, one issue on your role stays open. Move that package to its fix, and the next run
  closes the issue. A package behind its latest release prints a line that fails nothing.

## Data

Data takes its form from who writes it and who reads it. The compiler, the schema, or a law of
the suite then checks each field. The cost is a schema or a law beside each format between
programs. It is also `protoc`, in each build that turns a text format file into binary.

- **Data that a person writes, or a fixed list that code reads, is a Nim module of typed
  constants.** A field whose absence is a mistake takes `{.requiresInit.}`. A verb renders a
  list that comes from outside, and the header of the module names that verb. `STYLE.md` §4
  gives the idiom.
- **Data that one program writes and another reads is Protocol Buffers, or the NIF data
  format.** A schema of Protocol Buffers is a committed `.proto` file, in the folder of the code
  that owns the format. Nim reads and writes it through `import_proto3` of
  `protobuf_serialization`, which Atlas pins. A page reads it through `protobufjs`, which loads
  the same schema. Both read one schema, so the writer and the reader never disagree.
- **Keep the schemas of one format in one folder, and import them by file name.** Each reader
  finds an import in the folder of the schema that imports it. `koch check-schemas` reads each
  folder as one unit.
- **The field numbers carry the versions of the format.** Add a field or an enum value under a
  new number. Delete one only when you reserve its number and its name. Never renumber, retype
  or rename one, and never add or drop the `optional` of a field. `koch check-schemas` refuses
  each of those against the schema on `main`, through `buf breaking`. A change of meaning with
  no change of layout is a new field, because a reader can see nothing else.
- **A field whose default is not zero is `optional`.** Proto3 gives no default except zero. So
  an older file that lacks the field reads as absent, and the code gives the default.
- **Value zero of each enum means unknown.** Name it `<ENUM>_UNSPECIFIED`, and never write it.
  The reader of Nim reads a value that its enum lacks as zero, and a page reads it as a bare
  number. So the code refuses zero, and a page also refuses a number that its enum lacks.
- **A message that the repository does not hold is binary.** It is a file that a person saves,
  or a file that one verb writes for another under `build/`. Binaries are never committed.
- **A message that the repository commits is a text format file, a `.txtpb`.** The verb that
  writes it writes binary through the Nim library, and `protoc --decode` turns that into text.
  A build or a suite has `protoc --encode` write the binary into a file under `build/` at
  compile time, then reads the file with `staticRead`. `STYLE.md` §4 gives the idiom, which
  checks the exit code of `protoc`. Declare `protobuf-compiler` in your `system` verb, and never
  use `buf convert`, which drops a misspelt field and gives no error.
- **The readers check no length and no checksum.** A file cut between two fields still reads,
  as fewer objects. So a file that a person keeps starts with a format line, one line of text
  that names the format and its version. The length and the checksum of its message follow it.
  The reader checks all three before it decodes.
- **A format in NIF holds its shape by a law of its suite, since no schema reads it.** NIF is
  the native format of Nim 3, and the root glossary names its specification. A file opens with
  the version directive, `(.nif27)`, which also names the format to a tool. A suite writes each
  value of the format and reads it back whole, so the writer and the reader agree.
  `koch check-schemas` reads no NIF. `kinds.nim` registers no `.nif` yet, so a project asks a
  curator for that kind before it commits a NIF file.
- **A format moves to this rule when its shape next changes.** A new format follows the rule
  at once. An existing format in JSON, or in a form of its own, moves in the pull request that
  next changes its shape. From then on, `koch check-schemas` or the law of its suite holds each
  change of it. A port with no change of shape buys no check of versions, so nothing moves
  before then.
- **JSON stays only where a tool or an outside service forces it**: npm, `tsc`, Atlas, Claude
  Code hooks, GitHub Actions and `gh`. It also stays in a format whose shape has not changed
  since this rule. A service forces it where its API speaks JSON alone, and data on its wire
  takes the form that the service gives. No `JsonNode` leaves the module that speaks to the
  service, so the compiler checks each field past that module.

## Pages and assets

A page that the project stands behind lives in `pages/`. A one-off exploration kept for
reference lives in `mockups/`. Both hold hand-written HTML and SVG, committed, and obeying
every rule that any other file obeys: 100 columns, no tabs, and telegraphic comments inside
`<!-- -->`. A line passes the width rule only where a break cannot fix it, which covers a
long URL or another single token, and nothing else. Everything that a build emits is an
artifact under `build/`, and is never committed.

Binaries are never committed, and neither are font faces, images, or any file that the audit
cannot read. Every such file fetched at build time is declared once, for the store of the repository
(`curator/audit/src/assets.nim`: name, address, digest). `koch fetch-assets <file>` fetches it
into `~/.cache/koch/assets`, checks it, and prints its path; `koch fetch-assets` alone prints
every row that it declares. Your `tools/build.nim` names the files it wants and copies them
into `build/`, and `PROVENANCE.md` records the origin, version and licence of each one. A file
that `assets.nim` does not declare is a process-change issue for the curator, who adds the row.

A presentation target ships the font faces that Article X.8 names, inlined, and the store
serves them. Each Noto font face ships whole, as the TrueType file of its own release, and never
as a subset.

**A page proves its font faces in `drive`.** A project that builds pages has a `drive` verb.
It reads each page that the project builds with one collector, and also the page `control`
that `koch drive` writes to `build/font-faces/control.html`. It writes
`build/font-faces/written.json`, in the shape that `font_stacks.nim` in `curator/audit/src/`
gives, with every string that a page draws, ASCII included. `koch drive` then resolves each
character against the font faces that the page ships, and judges each page, so no project
judges its own.

A page fails where a font face of the system draws a character beyond ASCII, or where a font
face does not load. It also fails where text asks for 600 or more from a family with lighter
font faces alone, since the browser then synthesises a bold. Each finding names the page, and
the element or the font face. The project keeps no reader of `cmap` and no judge of font faces.
Its `system` verb declares `libbrotli1` where its pages ship `woff2`, because `koch drive` reads
`woff2` through it.

**Where claude.ai serves a page, a canvas that takes a drag takes no pointer event.** The host reads
back each canvas under a press, which can hold a frame. So where `window.claude` exists, and there
alone, the canvas gets `pointer-events: none`, and a layer over it takes the input. Cost,
unverified: a print can lack the canvas. `drive` holds the rule with a stand-in `window.claude` and
without. With it, `document.elementsFromPoint` names no such canvas.

## Tests are paramount

- Article IX applies in full. Where an authority exists, the suites are named after its
  chapters, and every assertion cites it in a trailing comment.
- **Regression rule.** Every mistake found, by anyone, earns a test that fails before the fix
  and passes after it, committed first: `test(<project>): cover <mistake>`, then
  `fix(<project>): <fix>`. Never delete, weaken or skip a test to get green. A `skip()` that
  names its reason (Article IX.9) is a gap made visible, and not that. The
  `check-commits` job enforces it: the commit immediately before every `fix` is a `test` of the
  same scope. One test answers one fix, with nothing between them, or the `fix` is a finding.
- **A regression test holds the case and its domain.** It quotes the mistake as it was found, and
  names where it was found. It also covers the domain of the mistake, as the rule on laws below
  asks. The case alone proves one input, and the domain alone does not prove that the case is
  fixed.
- **A change that needs no new test is not a `fix`.** It is a `refactor`, a `chore` or a
  `docs`, and to say so is honest rather than evasive.
- Test laws, and not examples. Enumerate a small domain exhaustively, and sample a large one
  with seeded random cases. Name the count as a constant beside the claim, and where a guard
  skips a sample, check the count that passed against a named floor.
- Test where the mechanism runs: real wiring, output read back, bytes read again.
- **A check gives the same verdict on the same code. Where it does not, the check is what is
  wrong.** A check whose answer varies is evidence about the run rather than about the code.
  Every merge that it reddens teaches its readers to discount a red `main`. Never answer
  variance with a retry, a longer timeout, a quarantine or a skip. Find what the check really
  waits on, and wait on that: **settle on what moved, and never on what has stopped
  changing**.
- **A check against an outside reference that moves is the verb `head`, and no merge waits on
  it.** Such a reference is the head of a library repository, or any source that changes with
  no commit here. `test` and `drive` hold your code to the pin alone. `head` compares the pin
  with the reference, and exits 0 where they agree. Where they do not, it prints its finding and
  exits with another code. The `head` workflow runs it daily, and keeps one issue open for your
  project while it fails.
- **Only a speed check and an instrument check read the real clock** (Article IX.12). An
  instrument check reads a timing readout, and no limit on time decides its verdict. Every other
  check runs on a simulated clock, and `GUIDE.md`, How to drive a page on a simulated clock,
  gives the how-to. The `waits` check holds the half that text can read.
- **A check of cost gates on counts, and keeps time as a budget** (Article VII.10). A speed
  check samples a count of frames or calls, and never a span of time, so only the figure moves
  with the machine. Where it pins a fault, its record holds the reading of that fault beside the
  slowest and the typical reading of unchanged code. Those readings come from at least 20 runs
  on a delegate, and from the runner. A bound moves only with new readings beside it, and never
  to quiet a red run.
- **Where the cause is outside your project**, say so on an issue rather than absorb it.
  That cause is a browser, a runner image or a driver. Where you cannot make the check
  deterministic, say what varies and how often, measured. The Architect then decides whether
  the check earns its place.
- `koch` runs testament over `tests/test_<name>.nim` in your project directory, and there is
  no build file for each project. `nim r koch check-files` is the static audit alone.
  `nim r koch test contributor/<domain>/<project>` fetches the dependencies of one project
  and runs its suites. `./koch` alone lists every verb with its effect.
  `nim r koch check` is the one to run before a push.

## Before you open a pull request

- `nim r koch check` passes on the content that you push. It runs what CI runs, the static checks
  first, since they are cheap. A pull request opened before it passes breaks the process, whatever
  CI later says: the runner confirms, and never discovers. A commit of content that passed needs no
  second run, and nor does your log of claims. Each later change does.
- **`check-drift` fails where the charter or the code of the stamp moved on `main` after you
  branched.** Its finding names each section of the charter that changed, and the command that
  shows the change. Read each change, then merge `origin/main`. Where the finding asks for it,
  re-audit your project against each change and re-stamp before you push. Only these two count,
  so the checker and the code of another project will not stop you. The skill `sync` points here.
- **`nim r koch check` judges your branch as merged with `origin/main`, as the runner does.** So
  the checker of `main` judges your branch, and a change to it needs no merge. Where your branch
  conflicts with `main`, `koch check` asks for a merge.
- **Your pull request clears each finding that a new check left in your project.** A curator
  lands a check once the rest of the tree is clean, and a review finding on your project quotes
  what it found. Those findings fail your branch, and a branch that changes their lines, and
  no other. So your next pull request clears them all, and `nim r koch fix` repairs each one
  that has a fix.
- `PROVENANCE.md` describes the design as it now is, with each claim marked verified or
  assumed, and each figure carrying its pair. Nothing narrates. `GLOSSARY.md` holds every
  term that resolved.
- Leave no debug output behind. The audit already checks whitespace, tabs and width.
- The body follows `.github/pull_request_template.md`: the role line, then What, Why, Evidence
  and Next steps, once each. Each section opens with a summary of one to three sentences, then
  its points. Outside `<details>`, the body shows at most 2,500 characters, and a link counts
  by its text. `check-role` holds this form at each event, and the `body` hook at each create
  and update.
- **A published page is linked, and not described.** Where your change alters what a page
  shows, publish it again and put the URL in the Evidence section. The Architect then
  opens it rather than rebuilds it. Where you cannot publish a page again before review, say
  which pages would change, and why they are not up now.
- **Show the change before and after, as whoever meets it sees it, and not by a count alone.**
  That is a person who opens a page, a person at a terminal, or a delegate that reads a hook.
  - A minor change of text, even on a page, takes no picture. Its line before and after is its
    worked example.
  - Where it is visual, give two screenshots of the same view, at the same size and with the
    same data. Take the before from `main`, and the after from the commit you ask to merge. A
    `driver` can take both.
    - Join them in one picture, side by side or one above the other. Each half opens with its
      label and its short commit, as `Before, c79b317` and `After, b1fc88d`.
    - A box marks each thing that differs, so that the eye finds each difference at once. A
      change holds the same place in both halves in another form, and takes a yellow box on
      each half. A deletion has nothing in its place after, and takes a red box on the before
      half. An addition has nothing in its place before, and takes a green box on the after
      half.
    - A thing that only moved on the screen takes no box. A list that took a new order is a
      change, and takes one yellow box around the list on each half.
  - Where it is not visual, give a worked example of each. That is the command and its real
    output, the message that a check gives, or the line whose meaning changed.
  - Where the change adds a thing that did not exist, the before is its absence, in one line. A
    view that did not exist takes a picture of its after half alone, with its label and commit.
  - Never give a description of what would happen.
- **Where there is genuinely nothing to show**, such as a cache key or a stamp, write that, and why.
  A body can show an image only from an address that hosts it. No API puts a screenshot into the
  store of GitHub, and Pages and assets keeps binaries out of the repository. So the picture goes as
  a file in the message that says the work is ready. The pull request carries the figures and the
  link of each page.
- **Open it as a draft; mark it ready only when it is, and put it back the moment you intend another
  commit.** Ready means a `reviewer` read its diff, CI green on the runner, every review comment
  answered, and nothing you still intend to change. A draft says "not yet" in the one place the
  Architect looks, and an open pull request says "merge me". Local green is not the signal, because
  `koch check` and the runner disagree whenever the machines differ, which is what the runner is
  for. A record entry still to write, a figure under measurement, or a fix you just found each sends
  it back to draft. Mark it ready again after.
- **The Architect merges what is green and ready**, promptly and correctly. Intent that
  lives only in your working copy is not a signal. A commit you have not pushed is one that
  nobody else can see. Either push before you mark it ready, or draft it while you finish.
- **Wait on a schedule: on the runner, on the merge, on any answer.** `GUIDE.md`, The sign-off,
  gives the gaps and their cap. Never use a fixed short interval, because one allowance covers
  every delegate at once.
