## Replicate reader, check and pages of published pages (#2008).
##   Trees here are synthetic, and store of font faces gives small files, so suite fetches none.

{.experimental: "strictFuncs".}

import std/[intsets, os, sequtils, strutils, tempfiles, unittest]
import ../../src/[domains, findings, homes, layout]
import ./fixtures


const  #  Name project and addresses that each test reads.
  DIRECTORY = "contributor/ronri/viewer"
  README = DIRECTORY & "/README.md"
  HOME = "https://claude.ai/artifact/UVdybSYjYs3oHkt6bsR1sU"
  OLD = "https://claude.ai/code/artifact/a523f27b-d74e-4987-9b6e-7b1680e469a6"
  TABLE = "# viewer\n\n| Page | State | What it shows | Built from |\n| --- | --- | --- | --- |\n" &
    "| [Viewer](" & HOME & ") | home | points, and `lines` | x.html |\n" &
    "| [Old *form*][old] | tool | a & b < c |\n\n[old]: " & OLD & "\n"


func treeWith(readme: string; more: seq[Entry] = @[]): Tree =
  ## Construct tree of one project with README.
  @[entry(README, readme), entry(DIRECTORY & "/viewer.nimble", TEXT_NIMBLE)] & more



suite "Reading":
  test "row links its page inline or by reference, in either form of address":
    let found = TABLE.pages
    check found.mapIt(it.title) == @["Viewer", "Old *form*"]
    check found.mapIt(it.address) == @[HOME, OLD]
    check found.mapIt(it.state) == @["home", "tool"]
    check found.mapIt(it.shows) == @["points, and `lines`", "a & b < c"]
    check found.mapIt(it.line) == @[5, 6]


  test "table of other things, prose and fenced example give no page":
    # Domain: address in second cell, link beside text, link of other site, and example of guide.
    for text in [
      "| app.html | " & HOME & " |", "[Viewer](" & HOME & ")",
      "| [Nim](https://nim-lang.org) | tool | language |", "```md\n" & TABLE & "```\n",
      "| [Viewer][gone] | home | points |", "",
    ]:
      checkpoint text
      check text.pages.len == 0


  test "address ends where its characters do, and address without name is none":
    check ("see " & HOME & ", or `" & OLD & "`.").addresses == @[HOME, OLD]
    check "https://claude.ai/artifact/ and https://claude.ai/chat/abc".addresses.len == 0



suite "Checking":
  test "page that record links and table lacks is named once, where it first stands":
    let
      lost = HOME & "2"
      record = entry(DIRECTORY & "/PROVENANCE.md", "# Provenance\n\nSee " & lost & ".\n" & lost)
      found = treeWith(TABLE, @[record]).checkHomes
    check found.len == 1
    check found[0].path == record.path and found[0].line == 3
    check found[0].rule == "koch.pages-table" and lost in found[0].message


  test "table whose pages stand in second cell is reported, as that of four projects was":
    let found = treeWith("| app.html | " & HOME & " |\n").checkHomes
    check found.mapIt(it.rule) == @["koch.pages-table"]


  test "row without part, and page named twice, are reported":
    for row in [
      "| [Viewer](" & HOME & ") | home |", "| [Viewer](" & HOME & ") | | points |",
      "| [](" & HOME & ") | home | points |",
    ]:
      checkpoint row
      check treeWith(row & "\n").checkHomes.mapIt(it.rule) == @["koch.page-row"]
    let row = "| [Viewer](" & HOME & ") | home | points |\n"
    check treeWith(row & row).checkHomes.mapIt(it.line) == @[2]


  test "whole table passes, and so does project that publishes nothing":
    check treeWith(TABLE).checkHomes.len == 0
    check treeWith("# viewer\n").checkHomes.len == 0



suite "Pages":
  test "home page opens with first row, links page of repository, and gives card to each other":
    let page = DIRECTORY.pageProject(TABLE.pages, OLD, "0123abcd", "2026-12-28")
    check "<html lang=\"en\">" in page and "<title>Viewer</title>" in page
    check "<nav><a href=\"" & OLD & "\" lang=\"en\">Delegations</a></nav>" in page
    check "<h1>Viewer</h1><p>points, and lines</p>" in page  # mark of code goes
    check page.count("<li>") == 1  # no card of page itself
    check "<p class=\"shows\">a &amp; b &lt; c</p>" in page  # text of table opens no markup
    check "0123abcd · <time>2026-12-28</time>" in page
    check "@TITLE@" notin page and "@BODY@" notin page and "@SEARCH@" notin page
    check "<nav>" notin DIRECTORY.pageProject(TABLE.pages, "", "0123abcd", "2026-12-28")


  test "page of repository gives each project one card, by domain in order, curator last":
    let
      row = "| [Name](" & HOME & ") | home | what |\n"
      tree = @[
        entry("curator/teacher/README.md", row), entry("curator/teacher/teacher.nimble", ""),
        entry("contributor/sincopa/dance/README.md", row & row),
        entry("contributor/sincopa/dance/dance.nimble", ""),
        entry("contributor/bangu/ricysoho/README.md", row),
        entry("contributor/bangu/ricysoho/ricysoho.nimble", ""),
        entry("contributor/ronri/quiet/README.md", "# quiet\n"),
        entry("contributor/ronri/quiet/quiet.nimble", ""),
      ]
      groups = tree.groups
      page = groups.pageRepository("0123abcd", "2026-12-28")
    check groups.mapIt(it.name) == @["bangu", "síncopa", "curator"]  # none without page
    check groups.mapIt(it.homes[0].count) == @[1, 2, 1]
    check page.count("<li>") == 3
    check "<p class=\"figure\">1 page</p>" in page and "<p class=\"figure\">2 pages</p>" in page
    check page.count("lang=\"jbo\"") == 2  # title and text of project in Lojban alone
    check CURATOR in groups[^1].homes[0].directory


  test "address of repository page is first one that root README links":
    check treeWith(TABLE, @[entry("README.md", "See [all](" & OLD & "), " & HOME)])
      .addressRepository == OLD
    check treeWith(TABLE).addressRepository == ""


  test "link gives its text, and marks of code and bold go":
    for (cell, text) in {
      "**Bold** and `code`": "Bold and code", "[Text](address) after": "Text after",
      "a [b] c": "a [b] c", "2 * 3": "2 * 3", "": "",
    }:
      checkpoint cell
      check cell.plain == text


  test "character that font faces lack is refused with its row, once":
    let held = toSeq(32..126).toIntSet
    var pages = TABLE.pages
    check README.checkCovered(pages, held).len == 0
    pages[1].shows = "𝟙 and 𝟙"
    let found = README.checkCovered(pages, held)
    check found.mapIt(it.rule) == @["koch.font-coverage"] and found[0].line == 6
    check "U+1D7D9" in found[0].message


  test "each font face goes into page as data, and missing one gives no page":
    let
      directory = createTempDir("overseer_", "_homes")
      page = DIRECTORY.pageProject(TABLE.pages, "", "0123abcd", "2026-12-28")
    defer: removeDir(directory)
    let whole = page.embedded(
      proc(file: string): string =
        result = directory / file
        writeFile(result, file)
    )
    check "@EMBED:" notin whole and whole.count(";base64,") == 4
    check page.embedded(proc(file: string): string = "") == ""


  test "project with no table gets finding, and no page":
    let (path, found) = buildHome(
      treeWith("# viewer\n"), "/nowhere", DIRECTORY, "", "0123abcd", "2026-12-28",
      proc(file: string): string = ""
    )
    check path == "" and found.mapIt(it.rule) == @["koch.pages-table"]
