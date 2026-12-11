## Enforce provenance header and rules stamp (Article VIII.6, provenance guide).
##   Header is first pipe table in file, `| Field | Value |`, with rows Harness, Author, Date,
##       Style, Rules, Review.
##   Rules value is stamp of rules of content.
##     So stale audit fails, and change of such rule cannot merge half-propagated.
##   Stale stamp is propagation, so finding is curator's in any project.
##
##   Stamp is FNV-1a 64-bit over `RULES` documents in order, each without its sections of process
##       (`SECTIONS_PROCESS`).
##     CR stripped, NUL between files, rendered as 16 lowercase hex digits.
##   Section of process says what delegate does, never what project holds.
##     So its edit binds no project and moves no `Rules` row (D1 d of #843).
##     `check-drift` still names it to every older branch, since delegate forgets (`base.nim`).
##   List names sections of process, never sections of content, so it fails closed.
##     New or renamed heading stays stamped until list names it.
##     Section that mixes both stays stamped whole, as Boundaries and Glossary process do.
##       Split would move what contributor code cites.
##     Listed heading its document lacks is finding, so rename leaves no dead row.
##   Cost: edit of mixed section, or of opening above first `##` heading, re-stamps every
##     project as before.
##   Rejected: `std/sha1` (deprecated in Nim 2, warns on every build).
##   Rejected: `checksums` package (nimble install in CI for one digest).
##   Rejected: `std/hashes` (unstable across Nim versions).
##   Cost: FNV-1a is change detector, not signature; collision needs adversary, none here.
##   CR stripped so Windows autocrlf checkouts stamp identically.
##
##   `Ported` row is optional.
##     Project distilling root files, as `curator/portable_charter` does, names there stamp of
##         `SOURCES_PORT` it last ported.
##     Row that differs from tree is finding (D9 of #1169).
##     Only root curator writes those files, and finding inside curator project blocks it
##         (`scope.nim`).
##     So its change cannot merge before it ports.
##   Sources are read whole, since distillation carries rules of commits and of sign-off.
##     Sections of process are included.
##   Entry file and root glossary join rules documents.
##     One holds rule that whole record never narrates, other holds acronyms layman knows.
##   Finding is project's, never propagation, so branch that can port nothing holds it.
##   Rejected: `koch stamp --write` moving row too. Port is reading, and verb that moves row
##     unread would pass check without it.
##   Rejected: test of project holding stamp. Planner runs it only where code of project
##     changes, never on branch that changes source alone (`plan.nim`).
##   Cost: each change of source asks for read and new row, even of rule that port drops.
##
##   Review row is only human-written line.
##     Check demands presence, never content, because checker cannot know whether human read
##         anything.
##
##   Claim citing test is checked to cite real one: `Verified by \`x.nim\`` must name file
##     under project's `tests/`. That is only substance check in audit, and it is narrow one:
##     it proves citation resolves, never that named test makes claim beside it. Rest holds
##     by Architect's reading.
##   Citation not ending `.nim` is left alone, so backticked command such as
##     `atlas changed` passes.
##   Cost: claim verified by hand, in browser or by tool absent from repository cannot be checked
##       at all.
##     GUIDE.md asks such claim to name its tool and date instead.

{.experimental: "strictFuncs".}

import std/[options, sequtils, sets, strutils, tables]
import ./[findings, markdown]


const  #  TODO: Document.
  RULES* = ["CONSTITUTION.md", "STYLE.md", "CONTRIBUTOR.md", "EXAMPLES.md", "GUIDE.md"]
    ## List documents stamp covers, in digest order; CURATOR.md is excluded as curator-only.
  SECTIONS_PROCESS* = [
    ("CONTRIBUTOR.md", "## Read first, in this order"),
    ("CONTRIBUTOR.md", "## Every delegate begins here"),
    ("CONTRIBUTOR.md", "## Carry the unchecked list in the open"),
    ("CONTRIBUTOR.md", "## Branch and commits"),
    ("CONTRIBUTOR.md", "## Before you open a pull request"),
    ("GUIDE.md", "## The queue and the shared allowance"),
    ("GUIDE.md", "## Work for subagents"),
    ("GUIDE.md", "## How to build on a project"),
    ("GUIDE.md", "## Output contract"),
  ]
    ## List sections of process that stamp leaves out, as rules document and heading line.
    ##   Every other section is stamped, every article among them (#1188).
    ##   CONSTITUTION.md, STYLE.md and EXAMPLES.md list none.
  FIELDS* = ["Harness", "Author", "Date", "Style", "Rules", "Review"]
    ## List header rows every PROVENANCE.md carries.
  SOURCES_PORT* = @RULES & @["AGENTS.md", "GLOSSARY.md"]
    ## List root files project distilling them reads whole, in digest order.
    ##   Rules documents come first, then entry file and root glossary.
  PORTED* = "Ported"
    ## Name optional header row naming stamp of `SOURCES_PORT` project last ported.
  CITATION* = "verified by `"
    ## Spell opening of claim naming test that repeats it; matched without case.
  EXT_NIM* = ".nim"  ## Name extension citation must carry to be read as file rather than command.
  FNV_OFFSET = 0xcbf29ce484222325'u64
  FNV_PRIME = 0x100000001b3'u64


static:
  # Row outside rules documents, or off `##` heading, matches no section.
  #   So stamp would read that section whole while list claims it left out.
  #   Article is never row, as no check exempts article (#1188).
  for (document, heading) in SECTIONS_PROCESS:
    doAssert document in RULES, "Section of process lies in rules document; got `" & document &
      "`."
    doAssert heading.startsWith("## "), "Section of process opens at `## ` line; got `" &
      heading & "`."
    doAssert not heading.startsWith("## Article "), "Section of process is never article, as " &
      "no check exempts one (#1188); got `" & heading & "`."


func digest(data: openArray[string]): uint64 =
  ## Digest strings in order with FNV-1a 64-bit, CR removed, NUL between strings.
  result = FNV_OFFSET
  for k, s in data:
    if k > 0: result = (result xor 0'u64) * FNV_PRIME
    for c in s:
      if c == '\r': continue
      result = (result xor uint64(ord(c))) * FNV_PRIME


func stamp*(rules: openArray[string]): string =
  ## Render rules stamp as 16 lowercase hex digits.
  rules.digest.toHex(16).toLowerAscii


func textStamped*(path, source: string): string =
  ## Read rules document as stamp digests it: every part but each section of process
  ##   `SECTIONS_PROCESS` lists for path.
  for part in source.sections:
    if (path, part.heading) notin SECTIONS_PROCESS: result.add part.text


func stampRules*(documents: openArray[string]): string =
  ## Render stamp of rules documents given in `RULES` order, each without its sections of
  ##   process.
  var stamped: seq[string]
  for k, rule in RULES: stamped.add textStamped(rule, documents[k])
  stamped.stamp


func checkSectionsProcess*(path, source: string): seq[Finding] =
  ## Report each section of process `SECTIONS_PROCESS` lists for document at path that it lacks.
  ##   So renamed heading never leaves row that matches nothing.
  let headings = source.sections.mapIt(it.heading)
  for (document, heading) in SECTIONS_PROCESS:
    if document == path and heading notin headings:
      result.add finding(
        path,
        0,
        Check.SectionProcess,
        "Section of process that stamp leaves out is absent; got `" & heading & "`.",
        help = "restore its heading, or rename or drop its row of `SECTIONS_PROCESS` in " &
          "`provenance.nim`",
      )


func fieldsHeader*(source: string): Table[string, string] =
  ## Read first pipe table as field to value; empty when header row is absent.
  let rows = source.rowsTable
  if rows.len == 0 or rows[0] != @["Field", "Value"]: return
  for row in rows[1 .. ^1]:
    if row.len == 2 and row[0] notin result: result[row[0]] = row[1]


func rewriteRowRules*(source, stamp_new: string): string =
  ## Rewrite first `Rules` row's value to stamp, keeping every other byte.
  ##   Source stays unchanged when no such row exists.
  ##   Row is found as `fieldsHeader` finds it, by its first cell, so what `koch stamp --write`
  ##       sets is what check then reads.
  var is_done = false
  for line in source.splitLines(keepEol = true):
    let s = line.strip
    if not is_done and s.len >= 2 and s.startsWith("|") and s.endsWith("|"):
      let cells = s[1 ..< s.high].split('|')
      if cells.len == 2 and cells[0].strip == "Rules":
        let mid = line.find('|', line.find('|') + 1)
        result.add line[0 .. mid] & " " & stamp_new & " " & line[line.rfind('|') .. ^1]
        is_done = true
        continue
    result.add line


func isDateIso*(s: string): bool =
  ## Decide whether `s` is `YYYY-MM-DD`.
  s.len == 10 and s[4] == '-' and s[7] == '-' and
    (s[0 .. 3] & s[5 .. 6] & s[8 .. 9]).allCharsInSet(Digits)


func citations*(source: string): seq[string] =
  ## Collect test files claims cite, in order of appearance.
  let lower = source.toLowerAscii
  var i = 0
  while true:
    let at = lower.find(CITATION, i)
    if at < 0: break
    let
      open = at + CITATION.len
      close = source.find('`', open)
    if close < 0: break
    let name = source[open ..< close]
    if name.endsWith(EXT_NIM): result.add name
    i = close + 1


func checkCitations*(path, source, prefix_tests: string; paths: HashSet[string]): seq[Finding] =
  ## Report cited test absent from project's tests directory.
  for name in source.citations:
    if prefix_tests & name notin paths:
      result.add finding(
        path,
        0,
        Check.TestCited,
        "Claim cites test that is absent; got `" & name & "`.",
        help = "write verification that can be repeated, or name tool and date instead",
      )


func checkProvenance*(path, source, stamp_expected: string): seq[Finding] =
  ## Report missing header fields, malformed date, and stale rules stamp.
  let fields = source.fieldsHeader
  if fields.len == 0:
    return @[finding(
      path,
      0,
      Check.HeaderProvenance,
      "Header table `| Field | Value |` missing or empty.",
    )]
  for f in FIELDS:
    if f notin fields or fields[f].len == 0:
      result.add finding(path, 0, Check.HeaderProvenance, "Header lacks field; got `" & f & "`.")
  if "Date" in fields and not fields["Date"].isDateIso:
    result.add finding(
      path,
      0,
      Check.HeaderProvenance,
      "Date must be `YYYY-MM-DD`; got `" & fields["Date"] & "`.",
    )
  if "Rules" in fields and fields["Rules"] != stamp_expected:
    result.add finding(
      path,
      0,
      Check.StampStale,
      "Rules stamp stale; got `" & fields["Rules"] & "`.",
      expected = some(stamp_expected),
      help = "re-audit project, then set row to stamp expected",
      is_propagation = true,
    )


func checkPorted*(path, source, stamp_expected: string): seq[Finding] =
  ## Report `Ported` row naming stamp other than that of sources as tree holds them.
  ##   Record without row passes, since row is project's own choice.
  let fields = source.fieldsHeader
  if PORTED in fields and fields[PORTED] != stamp_expected:
    result.add finding(
      path,
      0,
      Check.PortStale,
      "Ported stamp stale; got `" & fields[PORTED] & "`.",
      expected = some(stamp_expected),
      help = "port change of sources into project, then set row to stamp expected",
    )
