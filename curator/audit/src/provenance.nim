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
##   Files that portable charter distils are listed here too (`SOURCES_PORT`).
##     `commits.nim` asks each commit that changes one to port it, or to say that nothing ports.
##     Sections of process count, since distillation carries rules of commits and of sign-off.
##     Entry file and root glossary join rules documents.
##       One holds rule that whole record never narrates, other holds acronyms layman knows.
##
##   Review row is only human-written line.
##     Check demands presence, never content, because checker cannot know whether human read
##         anything.
##
##   Claim citing tests is checked to cite real ones: each name of list after `Verified by` must
##     stand in project's `tests/`, in their `suites/`, or as path of test from root.
##     That is only substance check in audit, and it is narrow one:
##     it proves citation resolves, never that named test makes claim beside it. Rest holds
##     by Architect's reading.
##   Citation not ending `.nim` is left alone, so backticked command such as
##     `atlas changed` passes.
##   Cost: claim verified by hand, in browser or by tool absent from repository cannot be checked
##       at all.
##     GUIDE.md asks such claim to name its tool and date instead.

{.experimental: "strictFuncs".}

import std/[options, parseutils, sequtils, sets, strutils, tables]
import ./[findings, markdown]


const  #  List what stamp covers, and what header and claims of record hold.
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
    ## List root files that portable charter distils, and that skill `refresh` reads whole.
    ##   Rules documents come first, then entry file and root glossary.
  WORD_VERIFIED = "verified"
    ## Open claim naming tests that repeat it, where `by` follows; matched without case.
  WORDS_CITATION = ["and", "both", "by", "here", "suite", "suites", "the", "too"]
    ## List words that join one test of claim to next one.
  DIRECTORY_TESTS = "/tests/"  ## Name folder that path of test holds, wherever its project stands.
  DIRECTORY_SUITES = "suites/"  ## Name folder of tests that bare name of claim can stand in.
  PREFIX_TEST = "test_"  ## Open file name of each test.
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


func citations*(source: string): seq[tuple[line: int, name: string]] =
  ## Collect each test file claims cite, with its line, in order of appearance.
  ##   Claim cites list, i.e. each code span after `verified by`, joined by spaces, commas and words
  ##       of `WORDS_CITATION`.
  ##     List ends at blank line, or at first other word or mark, so test cited past it is unread.
  let lower = source.toLowerAscii
  var
    line = 1
    counted = 0  # Offset up to which `line` counts, so each byte is counted once.
    at = lower.find(WORD_VERIFIED)
  while at >= 0:
    at += WORD_VERIFIED.len
    at += lower.skipWhitespace(at)
    let is_claim = lower.continuesWith("by", at)
    while is_claim and at < source.len and not source.continuesWith("\n\n", at):
      if source[at] in Whitespace + {','}: inc at
      elif source[at] == '`':
        let close = source.find('`', at + 1)
        if close < 0: break
        let name = source[at + 1 ..< close]
        if name.endsWith(EXT_NIM):
          line += source.toOpenArray(counted, at).count('\n')
          counted = at + 1
          result.add (line, name)
        at = close + 1
      else:
        var stop = at
        while stop < source.len and source[stop] in Letters: inc stop
        if lower[at ..< stop] notin WORDS_CITATION: break
        at = stop
    at = lower.find(WORD_VERIFIED, at)


func isPathTest(name: string): bool =
  ## Decide whether name is path of test from root, so that no source file passes for one.
  DIRECTORY_TESTS in name and name.rsplit('/', 1)[^1].startsWith(PREFIX_TEST)


func checkCitations*(path, source, prefix_tests: string; paths: HashSet[string]): seq[Finding] =
  ## Report each cited test that stands nowhere.
  ##   Name reads in tests of project, then in their `suites/`, then as path from root.
  ##     So test of other project takes its whole path, since two projects can share name.
  for (line, name) in source.citations:
    let is_found = prefix_tests & name in paths or
      prefix_tests & DIRECTORY_SUITES & name in paths or (name.isPathTest and name in paths)
    if is_found: continue
    result.add finding(
      path,
      line,
      Check.TestCited,
      "Claim cites test that is absent; got `" & name & "`.",
      help = "write verification that can be repeated, or name tool and date instead; test of " &
        "other project takes its path from root",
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
