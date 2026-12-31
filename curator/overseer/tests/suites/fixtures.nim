## Build fixtures checker tests drive: synthetic trees, temporary git repositories.
##   Checker writes its own fixtures (Article IX.8).
##     `treeGood` is smallest tree passing every static check.
##     So each negative test mutates one thing and names what broke.
##   It holds each project list of own prose names (`prose_own.nim`), as it holds each domain
##       `DOMAINS` names.
##     It holds them since check of that list reports entry whose project tree lacks.
##
##   Cost: `treeGood` repeats layout rules as data.
##     When layout grows, fixture grows with it, and `test_overseer.nim` proves they still agree.

{.experimental: "strictFuncs".}

import std/[algorithm, json, os, osproc, sequtils, strutils, sugar, tempfiles]
import ../../../knoller/src/knoller
import ../../src/[domains, findings, kinds, layout, markdown, prose_own, provenance, toolchain]


func entry*(path, content: string): Entry =
  ## Construct tree entry with kind classified from path.
  Entry(path: path, kind: path.classify, content: content)


func textProvenance*(stamp: string): string =
  ## Render minimal PROVENANCE.md header carrying stamp.
  "# Provenance\n\n| Field | Value |\n|---|---|\n| Harness | Test |\n| Author | Test |\n" &
    "| Date | 2026-01-01 |\n| Style | CONSTITUTION.md and STYLE.md, followed. |\n" &
    "| Rules | " & stamp & " |\n| Review | **Unreviewed.** |\n"


const  #  Hold smallest files of tree that passes each check.
  TEXT_GLOSSARY* = "# Fixture\n\nFixture glossary.\n\n## Standards\n\n## Language\n\n" &
    "**Term**:\nOne thing.\n"
    ## Hold minimal glossary passing shape check.
  PIN* = "2.2.4"
    ## Name compiler version fixture projects pin, and checker version fixture workflow states.
  COMMIT* = "295bafc0d7e9a0c9a3ba0d9b39b5b0b6a4c1d2e3"
    ## Name compiler commit, forty lowercase hex, standing where test pins commit, not version.
  TEXT_NIMBLE* = "# Package description; requirements live here.\n\nversion = \"0.1.0\"\n" &
    "srcDir = \"src\"\n\nrequires \"nim == " & PIN & "\"\n"
    ## Hold minimal nimble file pinning compiler exactly and requiring no package.
  TEXT_WORKFLOW* = "# Run checks.\nname: check\n\nenv:\n  NIM_VERSION: '" & PIN & "'\n"
    ## Hold minimal workflow stating checker version, which must equal `curator/overseer` pin.
  TEXT_LOCK* = "{\n  \"items\": {\n    \"replications.example.invalid\": {\n" &
    "      \"dir\": \"$deps/replications.example.invalid\",\n" &
    "      \"commit\": \"0123456789abcdef\"\n    }\n  }\n}\n"
    ## Hold minimal Atlas lock naming one checkout directory.
  TEXT_RULES* = [
    "# Constitution\n\nRules.\n## Article XII: Claims and evidence\n\nWeigh.\n",
    "# Style\n\nSpelling.\n", "# Contributor\n\nDuties.\n", "# Examples\n\nCases.\n",
    "# Guide\n\nSteps.\n",
  ]
    ## List contents of rules documents in fixture tree, in `RULES` order.
  TEXT_PROCESS* = [
    "",
    "",
    "## Read first, in this order\n\nRead.\n\n## Every delegate begins here\n\nBegin.\n\n" &
      "## Carry the checklist in the open\n\nCarry.\n\n## Branch and commits\n\n" &
      "Branch.\n\n## Before you open a pull request\n\nCheck.\n",
    "",
    "## The queue and the shared allowance\n\nWait.\n\n## Work for subagents\n\nHand off.\n\n" &
      "## How to build on a project\n\nBuild.\n\n## Output contract\n\nSign off.\n",
  ]
    ## List sections of process that follow `TEXT_RULES` in each rules document of fixture tree.
    ##   They stand in `RULES` order, one for each row of `SECTIONS_PROCESS`.
    ##   Stamp leaves them out, so tree stamps as `TEXT_RULES` alone.
    ##   Row added there without section here is finding of good tree, which names its heading.
  TEXT_CURATOR* = "# Curator\n\nDuties.\n\n## Read first, in this order\n\nRead.\n"
    ## Hold curator prompt of fixture tree, which holds reading order of role under its heading.
  DIRECTORY_ALPHA* = CONTRIBUTOR & "/ronri/alpha"  ## Name contributor project in fixture tree.
  DIRECTORY_PARSER* = CONTRIBUTOR & "/bangu/ricysoho"
    ## Name one project that list of own prose names; fixture tree holds each of them.
  DIRECTORY_TAGGER* = CONTRIBUTOR & "/bangu/rictadni"
    ## Name project of same domain that list of own prose leaves out; fixture tree holds none of it.
  PROSE_LOJBAN* =
      "mi klama le zarci .i do klama le zdani .i le gerku cu viska le mlatu .i le mlatu\n" &
      "cu bajra .i mi tavla do le zarci .i do ciska lo xatra mi .i le xatra cu cmalu\n"
    ## Hold paragraph of record in lojban, 38 words.
    ##   `.i` opens each sentence, and no stop closes one, so English check reads one sentence.
  DIRECTORIES_GOOD* = (
    collect(for p in PROJECTS_PROSE_OWN: p.directory) & @[DIRECTORY_ALPHA, DIRECTORY_OVERSEER]
  ).sorted
    ## List each project of `treeGood`, in order that tree lists them.
    ##   Entry added to list of own prose adds project here, so no assertion on projects moves.
  BODY_EXAMPLE* =
      "**Role:** contributor/ronri/pga_benchmark\n\n" &
      "## What\n" &
      "This adds the change `maps-noalias`, which marks the operand of each map `noalias`. " &
      "The body of each map keeps its form, and the Proposals page gains the change.\n\n" &
      "- One edit to `defineOperator` in `pga/operators.nim` gives the operand of each " &
      "map the pragma `noalias`.\n" &
      "- The evaluation, `evaluations/maps-noalias.json`, is taken under Nim 2.4.0 at " &
      "rga4d and cga5d.\n" &
      "- The marginalia tab of Proposals gains the change. No other page changes.\n\n" &
      "## Why\n" &
      "Under Nim 2.4.0, each map writes its result in place while it reads its operand. " &
      "Where gcc cannot tell the result from the operand, it emits no vector instruction. " &
      "[The map-form decision (#783)](https://github.com/mraxilus/delegations/issues/783) " &
      "ruled for this mark over a change to the form of each map.\n\n" &
      "- Rejected: read first, `maps-read-first`, as that ruling says. It changes the " &
      "form of each map, and in loops it sets the order of loads and stores by hand.\n" &
      "- The gain shows where a routine takes a multivector through its parameters. In " &
      "a loop over arrays, gcc already sees the two apart.\n\n" &
      "## Evidence\n" &
      "The change cuts the instructions of 142 of 451 measured functions, and adds to " &
      "none. No timed function changes, and every result stays the same.\n\n" &
      "- `nim r koch check` at `f134e361`: 0 findings. Run 1530 of `check` is green.\n" &
      "- Machine counts under valgrind and gcc 13.3.0, on 2026-11-01: `reverse` at cga5d " &
      "falls from 87 instructions to 46, and `dual_weight` at cga5d from 83 to 66.\n" &
      "- The timed functions compare equal under `objdump`: 111 of 111 at rga4d, and " &
      "135 of 135 at cga5d.\n" &
      "- Results hold: where one multivector is both operand and result, Nim 2.4.0 copies " &
      "through a temporary. The suites pass, 33 of 33 at rga4d and 28 of 28 at cga5d.\n" &
      "- Published again: [Proposals](https://claude.ai/artifact/CW9ZL5eotsVYrZPjMnTLoG).\n\n" &
      "<details><summary>Worked example: the machine counts, at pin and with the " &
      "change</summary>\n\n" &
      "Each cell counts the instructions of one call.\n\n" &
      "| Figure | Pin | `noalias` |\n" &
      "|--------|----:|----------:|\n" &
      "| Measurands with fewer instructions, of 451 | | 142 |\n" &
      "| Measurands with more instructions, of 451 | | 0 |\n" &
      "| `reverse` at rga4d | 45 | 27 |\n" &
      "| `reverse` at cga5d | 87 | 46 |\n" &
      "| `dual_weight` at cga5d | 83 | 66 |\n" &
      "| `complement_left` at cga5d | 87 | 63 |\n\n" &
      "- The cases that hold the promise: `a = ☆a`, `p[] = ☆q[]` with two pointers to " &
      "one multivector, `x = \\y` with one multivector as both, and `s[1] = ☆s[1]`.\n" &
      "- The time ratios run ×0.94 to ×1.04 at rga4d and ×0.82 to ×1.11 at cga5d, on " &
      "code that does not change. The spread of the pages stays ×0.85 to ×1.10, now over " &
      "3 403 ratios in place of 3 157.\n" &
      "- The evaluation ran on a core of family 6, model 207. The machine counts and " &
      "the timed functions were read on model 85. Neither depends on the core, since " &
      "gcc builds them without `-march`.\n\n" &
      "</details>\n\n" &
      "## Next steps\n" &
      "Nothing remains on this branch. After the merge, the change waits on the Architect, " &
      "who decides whether the library takes it.\n\n" &
      "- Closes #783, the map-form decision, when this merges.\n" &
      "- The library takes `maps-noalias` only when the Architect applies it there, as " &
      "with each change on the marginalia tab.\n"
    ## Quote body #845 gives as example of form, applied to #790, byte for byte as Architect wrote
    ##   it.
  SIGNOFF* = """
Done.

## Sign-off

**Role:** contributor/ronri/pga_benchmark, branch `gap-list`

**Context:** This branch adds the gap list. The Architect asked for baselines. #331 was a draft.

---

**[The gap list (#331)](https://github.com/mraxilus/delegations/pull/331), draft, run 412 green.**
The gap list reads the baseline of each algebra.

| Item | Evidence, or who acts |
| --- | --- |
| ☑️ 1. Draft since it opened, another commit intended | checklist 3, #331 draft |
| ✅ 2. Gap list reads each baseline | `koch check` green |
| ✅ 3. A worked example shows the gap rows | checklist 5, in the pull request body |
| ⚠️ 4. Names in the tests | checklist 6, #310D1 |
| ⬜ 5. cga5d baseline | this delegate |

**Outside a pull request.**

| Item | Evidence, or who acts |
| --- | --- |
| ☑️ 6. The answered issue is closed | checklist 1, #320 |
| ✅ 7. The request of the curator is answered | checklist 2, #330 |
| ⛔ 8. `koch drive` red in pga_visualiser | contributor/ronri/pga_visualiser, fix on #332 |
| ➖ 9. Not needed: page link | checklist 4: no page changed |

**Summary:** The gap list is done. Row 4 waits on #310D1.

**State:** blocked, at `3f2a9c1`, pushed

**Decisions:**

**⚠️ #310D1. Keep the names `rga4d` and `cga5d` in the tests?** It blocks this delegate, and
its ruling goes on #310. The authority names its algebras so.

- **a. Keep** (75%): the tests stay as they are. Each suite reads as the book does.
- **b. Rename** (25%): twelve suites change. A reader new to the book needs no glossary.

**I predict you choose a**, because you kept the names of the authority before.

**I recommend a (85%)**, because both names are the names of the authority.

**Delay costs:** #331 stays a draft.

**ℹ️ #331D1. The cga5d baseline runs on the machine of this delegate.** A fact on #331, which
you can still overturn.

- **Chose:** a machine of 16 GB runs the baseline, since the runner has 7 GB.
- **Alternatives:** a larger runner costs money, and a smaller baseline drops cga5d.

**Next step:** Architect: rule on #310D1.
"""
    ## Hold whole sign-off, with decision and fact, that passes its check.
    ##   `probes.nim` reads it too, so edit moves costs that `koch check-costs` compares.
  PREDICTION_TABLES* = """## Prediction

**Subagent:** builder of the weekly release check, fresh context.
**Basis:** what this delegate knows, with no new read.

**Judgements.** Five claims of yes or no about the work, at a confidence of 55% to 80%.

| # | % | Form | Judgement | Resolution criterion |
| --- | :---: | :---: | --- | --- |
""" & "| 1 | 80% | none | Its last commit passes `nim r koch check` with 0 findings. | " &
    "The log of `koch check`. |\n" &
    "| 2 | 80% | none | Its notice names each of the five contributor projects as lagging " &
    "2.4.2. | Its output. |\n" &
    "| 3 | 75% | none | It adds no network call to the start hook. | No HTTP request in code " &
    "of `start`. |\n" & """
| 4 | 75% | some | It tests the search for the latest release with no network. | A test. |
""" & "| 5 | 55% | some | The critic finds a claim of its report that the evidence does " &
    "not hold. | Its report. |\n" & """

**Estimates.** The size of the work, 5M to 45M tokens, $2.50 to $20.00 and 20 to 120 min, as
its 90% range.

| # | Estimate @ 90% | 5th | 50th | 95th | Resolution criterion |
| --- | --- | ---: | ---: | ---: | --- |
| 6 | The builder uses 5M to 45M tokens. | 5M | 15M | 45M | The line `**Subagent:**`. |
| 7 | The builder costs $2.50 to $20.00. | $2.50 | $7.00 | $20.00 | The line `**Subagent:**`. |
| 8 | The builder takes 20 to 120 min. | 20 min | 50 min | 120 min | The line `**Subagent:**`. |

**Working:** a timer of 5 s wakes this delegate, and the next turn starts the builder.
"""
    ## Hold block of builder of #1050 in layout of comment 7200557915 on #1028.
    ##   Design of tables rules that layout.
    ##   Each criterion stands in row of its claim, as #1466 rules.
    ##   Block holds lines of subagent and basis that example of that comment leaves out.
    ##   Text of each estimate names its range, as #1175 rules.
  REFLECTION_TABLES_POSTED* = "## Reflection\n\n**Subagent:** builder of the weekly release " &
    "check, 39,100,000 tokens and $14.40 at list price,\n120 calls, 47 min.\n\n" & """
**Judgements.** All five claims held, the one at 55% too.

| # | State | % | Judgement | Result | Cause |
| --- | :---: | :---: | --- | --- | --- |
""" & "| 1 | ✅ | 80% | Its last commit passes `nim r koch check` with 0 findings. | " &
    "0 findings at `8b5b5a2b`. |\n" & """
| 2 | ✅ | 80% | Its notice names each of the five contributor projects. | It prints the five pins. |
| 3 | ✅ | 75% | It adds no network call to the start hook. | `start` reads nimble files alone. |
| 4 | ✅ | 75% | It tests the search with no network. | 8 tests over 31 releases. |
""" & "| 5 | ✅ | 55% | The critic finds a claim that the evidence does not hold. | It fails two " &
    "claims. | I doubted that the critic checks each claim against its evidence. |\n" & """

**Estimates.** Each result fell inside its 90% range: 39.1 million tokens, $14.40 and 47 minutes.

| # | State | Estimate @ 90% | Result | Cause |
| --- | :---: | --- | --- | --- |
| 6 | ✅ | The builder uses 5M to 45M tokens. | 39.1M, inside | It read the whole record. |
| 7 | ✅ | The builder costs $2.50 to $20.00. | $14.40, inside | It read the whole record. |
| 8 | ✅ | The builder takes 20 to 120 min. | 47 min, inside | It ran the suites twice. |
"""
    ## Hold reflection on `PREDICTION_TABLES` as comment 7200557915 posts it, with line of subagent:
    ##   rows 2, 4 and 5 quote part of their claim.
    ##   Row 5, hit at 55%, gives its cause under `Cause`, which #1216 adds to that post.
    ##     Rows of no cause end before that cell, which reads as empty.
    ##     Rows 6 to 8 give one too, as hit may, so test that marks one of them 🚫 needs no cause
    ##         of its own.
  QUOTES_PART* = [
    ("Its notice names each of the five contributor projects.",
      "Its notice names each of the five contributor projects as lagging 2.4.2."),
    ("It tests the search with no network.",
      "It tests the search for the latest release with no network."),
    ("The critic finds a claim that the evidence does not hold.",
      "The critic finds a claim of its report that the evidence does not hold."),
  ]
    ## Pair part of claim that rows 2, 4 and 5 of `REFLECTION_TABLES_POSTED` quote with whole claim.


func messages*(found: seq[Finding]): seq[string] =
  ## Read messages of findings, as each suite compares them.
  found.mapIt(it.brief)


func tableHeader*(source: string): seq[seq[string]] =
  ## Read pipe table of module header, i.e. `##   |` lines with prefix cut, heading row first.
  ##   Suites read it from `staticRead` source, so table is checked against declarations it
  ##       describes (Article I.4).
  ##     So `src` exports no reader that nothing else needs.
  var table: string
  for line in source.splitLines:
    if line.startsWith("##   |"): table.add line["##   ".len .. ^1] & "\n"
  table.rowsTable


func textReadme*(): string =
  ## Render root README.md holding domain table derived from `DOMAINS`.
  result = "# Fixture\n\n| Folder | Name | Theme |\n|---|---|---|\n"
  for d in DOMAINS: result.add "| " & d.folder & " | " & d.name & " | " & d.theme & " |\n"


func bodyPull*(line_role: string): string =
  ## Render pull request body below role line in form of template.
  ##   I.e. four sections, each opening with summary of one sentence, and one point.
  line_role & "\n\n## What\n\nThis adds one check.\n\n- One point.\n\n## Why\n\n" &
    "Each role is typed twice.\n\n## Evidence\n\nThe suites pass.\n\n## Next steps\n\n" &
    "Nothing remains.\n"


func entriesProject*(directory: string, stamp: string): seq[Entry] =
  ## Build entries of one complete project directory.
  @[
    entry(directory & "/README.md", "# Project\n\nPurpose.\n"),
    entry(directory & "/PROVENANCE.md", textProvenance(stamp)),
    entry(directory & "/GLOSSARY.md", TEXT_GLOSSARY),
    entry(directory & "/" & directory.nameProject & EXTENSIONS[Dialect.Package], TEXT_NIMBLE),
    entry(
      directory & "/tests/tall.nim",
      "## Test everything.\n\n" & STRICT_FUNCS & "\n\ndiscard\n",
    ),
    entry(directory & "/tests/probes.nim", "## Do once.\n\n" & STRICT_FUNCS & "\n\ndiscard\n"),
  ]


func treeGood*(): Tree =
  ## Build smallest tree passing every static check, with projects in both roots.
  let stamp_now = stamp(TEXT_RULES)
  result = @[
    entry("README.md", textReadme()),
    entry("LICENSE.md", "# Licence\n\nText.\n"),
    entry("AGENTS.md", "# Entry\n\nRead file of role.\n"),
    entry("CLAUDE.md", "# Claude Code\n\nImport entry file.\n\n@AGENTS.md\n"),
    entry(
      "GLOSSARY.md",
      "# Fixture\n\nWords.\n\n## Standards\n\n## Language\n\n**Term**:\nOne thing.\n",
    ),
    entry("CURATOR.md", TEXT_CURATOR),
    entry("koch.nim", "## Drive checks.\n\n" & STRICT_FUNCS & "\n\ndiscard\n"),
    entry("koch.nim.cfg", "# Flags for koch.\nhints:off\n"),
    entry(".gitignore", "# Build products.\nbin/\n"),
    entry(".gitattributes", "# Endings.\n* text=auto eol=lf\n"),
    entry(".github/workflows/check.yml", TEXT_WORKFLOW),
  ]
  for k, rule in RULES: result.add entry(rule, TEXT_RULES[k] & TEXT_PROCESS[k])
  for root in ROOTS: result.add entry(root & "/README.md", "# " & root & "\n\nProjects.\n")
  for d in DOMAINS:
    result.add entry(
      CONTRIBUTOR & "/" & d.folder & "/README.md",
      "# " & d.name & "\n\n" & d.theme & "\n",
    )
  result.add entriesProject(DIRECTORY_OVERSEER, stamp_now)
  result.add entriesProject(DIRECTORY_ALPHA, stamp_now)
  for p in PROJECTS_PROSE_OWN:
    result.add entriesProject(p.directory, stamp_now)
    result.add entry(p.directory & "/" & p.suite, "## Hold prose.\n\n" & STRICT_FUNCS & "\n")


func with*(tree: Tree, entries: varargs[Entry]): Tree =
  ## Copy tree plus entries, for fixture holding file good tree has none of.
  result = tree
  for e in entries: result.add e


func without*(tree: Tree, path: string): Tree =
  ## Copy tree minus entry at path.
  for e in tree:
    if e.path != path: result.add e


func replaced*(tree: Tree; path, content: string): Tree =
  ## Copy tree with entry at path carrying new content.
  for e in tree:
    result.add (if e.path == path: entry(path, content) else: e)


proc git*(root: string, arguments: string): string =
  ## Run git in root with fixed identity; raise on failure, return stdout.
  let command = "git -C " & root.quoteShell &
    " -c user.name=Test -c user.email=test@example.invalid -c commit.gpgsign=false " & arguments
  let (output, code) = execCmdEx(command)
  doAssert code == 0, "git failed; got `" & output & "`."
  output


proc writeInto*(root, path, content: string) =
  ## Write file under root, creating directories.
  createDir(root / path.parentDir)
  writeFile(root / path, content)


func bits*(value: float): uint64 =
  ## Read bits of float, so that compare holds to last bit, and `-0.0` stands apart from `0.0`.
  cast[uint64](value)


proc repoTemp*(): string =
  ## Create temporary git repository on branch `main` with one empty commit.
  result = createTempDir("delegations_", "_fixture")
  discard result.git("init -q -b main")
  discard result.git("commit -q --allow-empty -m 'chore(curator): init'")


proc lockWith*(nimble: string): string =
  ## Render lock storing copy of nimble text, as Atlas writes one on `atlas pin`.
  ##   Lines are split on newline rather than by `splitLines`.
  ##     So joining them reproduces original text exactly, trailing newline included.
  var lines = newJArray()
  for line in nimble.split('\n'): lines.add %line
  pretty(
    %*{
      "items": newJObject(),
      "nimbleFile": {"filename": "teacher" & EXTENSIONS[Dialect.Package], "content": lines},
    },
  ) & "\n"


func bigEndian16(value: int): string =
  ## Render `value` as big-endian `uint16`, as OpenType stores every integer.
  $chr((value shr 8) and 0xFF) & $chr(value and 0xFF)


func bigEndian32(value: int): string =
  ## Render `value` as big-endian `uint32`.
  bigEndian16((value shr 16) and 0xFFFF) & bigEndian16(value and 0xFFFF)


func subtableFormat12*(runs: openArray[(Slice[int], int)]): string =
  ## Render `cmap` subtable of format 12: each run of codepoints onto run of glyphs from its own.
  result = bigEndian16(12) & bigEndian16(0) & bigEndian32(16 + 12 * runs.len) & bigEndian32(0) &
    bigEndian32(runs.len)
  for (codepoints, glyph) in runs:
    result.add bigEndian32(codepoints.a) & bigEndian32(codepoints.b) & bigEndian32(glyph)


func subtableFormat4*(runs: openArray[(Slice[int], int)]): string =
  ## Render `cmap` subtable of format 4.
  ##   It maps each run of codepoints in first plane onto run of glyphs from its own, through delta.
  ##   It closes with segment at `ffff` that maps nothing.
  var ends, starts, deltas, offsets: string
  for (codepoints, glyph) in runs:
    ends.add bigEndian16(codepoints.b)
    starts.add bigEndian16(codepoints.a)
    deltas.add bigEndian16((glyph - codepoints.a) and 0xFFFF)
    offsets.add bigEndian16(0)
  ends.add bigEndian16(0xFFFF)
  starts.add bigEndian16(0xFFFF)
  deltas.add bigEndian16(1)
  offsets.add bigEndian16(0)
  let count = runs.len + 1
  bigEndian16(4) & bigEndian16(16 + 8 * count) & bigEndian16(0) & bigEndian16(2 * count) &
    bigEndian16(0).repeat(3) & ends & bigEndian16(0) & starts & deltas & offsets


func tableCmap*(subtables: openArray[(int, int, string)]): string =
  ## Render `cmap` table: each subtable under its platform and encoding, in order given.
  result = bigEndian16(0) & bigEndian16(subtables.len)
  var
    offset = 4 + 8 * subtables.len
    body = ""
  for (platform, encoding, subtable) in subtables:
    result.add bigEndian16(platform) & bigEndian16(encoding) & bigEndian32(offset)
    offset += subtable.len
    body.add subtable
  result.add body


func fileFontFace*(tables: openArray[(string, string)]): string =
  ## Render TrueType file holding each table under its tag, as OpenType's table directory lays out.
  result = bigEndian32(0x00010000) & bigEndian16(tables.len) & bigEndian16(0).repeat(3)
  var
    offset = 12 + 16 * tables.len
    body = ""
  for (tag, table) in tables:
    result.add tag & bigEndian32(0) & bigEndian32(offset) & bigEndian32(table.len)
    offset += table.len
    body.add table
  result.add body


func fileFontFace*(codepoints: openArray[Slice[int]]): string =
  ## Render TrueType file mapping each run of codepoints to glyphs from `1`.
  ##   It maps through one Unicode subtable of format 12, as font face of store maps them.
  var
    runs: seq[(Slice[int], int)]
    glyph = 1
  for run in codepoints:
    runs.add (run, glyph)
    glyph += run.len
  fileFontFace([("cmap", tableCmap([(3, 10, subtableFormat12(runs))]))])


template withCurl*(bin, script: string, body: untyped) =
  ## Run body with fake `curl` first on `PATH`: script under `sh`, which fetches nothing.
  ##   So fetch that fails is held as curl fails, with no network.
  ##   Fake answers `--probe` by its full path first, so test skips where it cannot run.
  createDir(bin)
  writeFile(bin / "curl", "#!/bin/sh\n[ \"$1\" = --probe ] && exit 0\n" & script & "\n")
  setFilePermissions(bin / "curl", {fpUserRead, fpUserWrite, fpUserExec})
  if execCmdEx(quoteShellCommand([bin / "curl", "--probe"])).exitCode != 0:
    # Gap: directory mounted `noexec` runs no fake, and shell would reach real curl and network.
    #   So fake fetch is held where directory runs it (Article IX.9).
    skip()
  else:
    let found = getEnv("PATH")
    putEnv("PATH", bin & PathSep & found)
    try: body
    finally: putEnv("PATH", found)
