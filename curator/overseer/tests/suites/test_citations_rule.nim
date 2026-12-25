## Replicate CURATOR.md duty 1 for citation of rule: rule that constitution lacks is finding.
##   Ruled as `D1 a` of #1192: articles may be renumbered, as note of Article XII foresees.
##     Only check then sees each citation left naming nothing.

{.experimental: "strictFuncs".}

import std/[os, sequtils, strutils, unittest]
import ../../src/[citations_rule, findings, layout]
import ./fixtures


const  #  Hold constitutions of fixtures and of tree, and floor of citations read in source.
  CONSTITUTION = "# Constitution\n\n## Article XII: Claims and evidence\n\n" &
    "### Before you look\n\n1. **Write down the question.** Text.\n" &
    "2. **Name two causes.** Text.\n\n### While you look\n\n" &
    "3. **Look for what idea forbids.** Text.\n\n## Output contract\n\n4. Return.\n"
    ## Hold constitution of fixture: rules 1 to 3 across two subsections of one article.
    ##   Item 4 stands under heading that names no article.
  PORTED = "# Port\n\n## Article XII: Claims and evidence\n\n1. **Write down.** Text.\n"
    ## Hold port of fixture: same article holding rule 1 alone, and number of its source.
  CONSTITUTION_REAL = staticRead("../../../../CONSTITUTION.md")
    ## Read constitution of tree, which citations in source of overseer are held to.
  CITATIONS_SOURCE_MIN = 100
    ## Bound count of citations read in source of overseer from below, so walk reading none fails.


func findingsTree(entries: varargs[Entry]): seq[Finding] =
  ## Run check over tree holding entries alone.
  @entries.checkCitationsRule


func cite(path, text: string): seq[Finding] =
  ## Run check over constitution of fixture and one file at path holding text.
  findingsTree(entry("CONSTITUTION.md", CONSTITUTION), entry(path, text))


proc sourcesAudit(): seq[Entry] =
  ## Read each module of source of overseer whole, as Markdown, so check reads its literals too.
  for path in walkFiles(currentSourcePath().parentDir / "../../src/*.nim"):
    result.add entry(path.extractFilename.changeFileExt("md"), readFile(path))



suite "Duty 1":
  test "citation of rule that constitution lacks is finding at its line":
    let found = cite(
      "GUIDE.md", "# Guide\n\nAs claims hold (XII.3).\nAs stale rule says (XII.23).\n"
    )
    check found.len == 1  # duty 1
    check found[0].line == 4  # duty 1
    check found[0].rule == "koch.cited-rule"  # duty 1
    check "`XII.23`" in found[0].message  # duty 1


  test "citation in comment of code is finding at line of comment":
    let found = cite("koch.nim", "proc run() =\n  ## Run, as rule asks (XIX.3).\n  discard\n")
    check found.mapIt(it.line) == @[2]  # duty 1


  test "citation of rule and article that constitution holds passes":
    check cite("GUIDE.md", "# Guide\n\nHold XII.1, Article XII.2 and XII.3 (Article XII).\n").len ==
      0  # duty 1


  test "citation of article alone that constitution lacks is finding":
    let found = cite("GUIDE.md", "# Guide\n\nSee Article XIII, and Article XII.\n")
    check found.len == 1  # duty 1
    check "`XIII`" in found[0].message  # duty 1


  test "range cites each rule from its first to its last":
    check cite("GUIDE.md", "# Guide\n\nAs looks ask (XII.1-3).\n").len == 0  # duty 1
    let found = cite("GUIDE.md", "# Guide\n\nAs rules ask (XII.2-4).\n")
    check found.len == 1  # duty 1
    check "`XII.2-4`" in found[0].message  # duty 1


  test "numbered item under heading of no article is no rule":
    check cite("GUIDE.md", "# Guide\n\nAs output asks (XII.4).\n").len == 1  # duty 1


  test "heading of level one closes article above it":
    let
      closed = "# Constitution\n\n## Article XII: Claims\n\n1. Rule.\n\n# Appendix\n\n2. Item.\n"
      found = findingsTree(
        entry("CONSTITUTION.md", closed), entry("GUIDE.md", "# Guide\n\nAs item asks (XII.2).\n")
      )
    check found.len == 1  # duty 1


  test "heading inside fence of constitution closes no article":
    let
      fenced = CONSTITUTION.replace("3. **Look", "```md\n## Example\n```\n\n3. **Look")
      found = findingsTree(
        entry("CONSTITUTION.md", fenced), entry("GUIDE.md", "# Guide\n\nAs looks ask (XII.3).\n")
      )
    check found.len == 0  # duty 1


  test "number at line start without stop and space is no rule":
    let
      constitution = "# Constitution\n\n## Article XII: Claims\n\n1. Rule.\n2 rules follow.\n"
      found = findingsTree(
        entry("CONSTITUTION.md", constitution),
        entry("GUIDE.md", "# Guide\n\nAs two ask (XII.2).\n"),
      )
    check found.len == 1  # duty 1


  test "citation inside fence passes unread":
    let fenced = "# Guide\n\n```md\nAs stale rule says (XII.23).\n```\n"
    check cite("GUIDE.md", fenced).len == 0  # duty 1


  test "number after word naming other authority passes":
    let other = "# Guide\n\nAs Chapter II.3 and Equation IX.4 show.\n"
    check cite("GUIDE.md", other).len == 0  # duty 1


  test "numerals joined to word or stop open no citation":
    check cite("GUIDE.md", "# Guide\n\nRead MIX.2, v1.X.2 and XII.2b.\n").len == 0  # duty 1


  test "file of port cites rules of constitution, as port keeps number of each rule":
    let found = findingsTree(
      entry("CONSTITUTION.md", CONSTITUTION),
      entry("curator/port/PORT.md", PORTED),
      entry("curator/port/README.md", "# Port\n\nAs causes ask (XII.2), and Article XII.\n"),
      entry("curator/port/NOTES.md", "# Notes\n\nAs stale rule says (XII.23).\n"),
    )
    check found.mapIt(it.path) == @["curator/port/NOTES.md"]  # duty 1
    check "`CONSTITUTION.md`" in found[0].message  # duty 1


  test "tree without constitution reports nothing":
    let stale = entry("GUIDE.md", "# Guide\n\nAs stale rule says (XII.23).\n")
    check findingsTree(stale).len == 0  # duty 1


  test "rule removed reports each citation of it, and no other":
    let
      removed = CONSTITUTION.replace("3. **Look for what idea forbids.** Text.\n", "")
      files = @[
        entry("GUIDE.md", "# Guide\n\nAs claims hold (XII.3), and (XII.1).\n"),
        entry("koch.nim", "## Look, as rule asks (XII.3).\n"),
      ]
    check (@[entry("CONSTITUTION.md", CONSTITUTION)] & files).checkCitationsRule.len == 0  # duty 1
    let found = (@[entry("CONSTITUTION.md", removed)] & files).checkCitationsRule
    check found.mapIt(it.path) == @["GUIDE.md", "koch.nim"]  # duty 1


  test "each citation in source of overseer, literal included, stands in constitution of tree":
    # Domain: every module of `src`, `CITATIONS` of `findings.nim` among them.
    #   Check reads no literal, so suite holds messages that cite rules.
    #   Fixture holds three rules alone, so nearly each citation of source is finding there.
    #     Floor counts them.
    let sources = sourcesAudit()
    check (@[entry("CONSTITUTION.md", CONSTITUTION)] & sources).checkCitationsRule.len >=
      CITATIONS_SOURCE_MIN  # duty 1
    let stale = (@[entry("CONSTITUTION.md", CONSTITUTION_REAL)] & sources).checkCitationsRule
      .mapIt(it.path & ":" & $it.line & ": " & it.message)
    check stale == newSeq[string]()  # duty 1
