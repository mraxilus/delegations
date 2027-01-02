## Replicate reader, check and pages of published pages (#2008).
##   Trees here are synthetic, and store of font faces gives small files, so suite fetches none.
##     One test reads pages of this repository, since title of their table of words is path too.

{.experimental: "strictFuncs".}

import std/[base64, intsets, json, options, os, sequtils, strutils, tempfiles, unittest]
import ../../src/[colours, domains, findings, homes, layout]
import ./fixtures


const  #  Name repository, project and addresses that tests read.
  ROOT = currentSourcePath().parentDir.parentDir.parentDir.parentDir.parentDir
  DIRECTORY = "contributor/ronri/viewer"
  README = DIRECTORY & "/README.md"
  HOME = "https://claude.ai/artifact/UVdybSYjYs3oHkt6bsR1sU"
  OLD = "https://claude.ai/code/artifact/a523f27b-d74e-4987-9b6e-7b1680e469a6"
  OLD_SHORT = "https://claude.ai/artifact/MPkWJfAdRAhmzL4gqvGpPf"  ## Spell `OLD` in short form.
  TEXT_MARKUP = "<b>\"&"  ## Hold each character that opens markup or closes attribute.
  TEXT_ESCAPED = "&lt;b&gt;&quot;&amp;"  ## Spell `TEXT_MARKUP` as page writes it.
  TABLE = "# viewer\n\n| Page | State | What it shows | Built from |\n| --- | --- | --- | --- |\n" &
    "| [Viewer](" & HOME & ") | home | points, and `lines` | x.html |\n" &
    "| [Old *form*][old] | view | a & b < c |\n\n[old]: " & OLD & "\n"
  ABOVE_OLD = Above(repository: OLD)  ## Name page of repository alone, before domain has page.


func treeWith(readme: string; more: seq[Entry] = @[]): Tree =
  ## Construct tree of one project with README.
  @[entry(README, readme), entry(DIRECTORY & "/viewer.nimble", TEXT_NIMBLE)] & more


func drawingOn(folder: string): string =
  ## Construct drawing on ground of domain at folder, with script that no page may run.
  "<svg><rect fill=\"" & folder.ground & "\"/><script></script></svg>"


proc drawDomains(root: string) =
  ## Write picture of each domain that trees here use.
  for folder in DOMAINS.mapIt(it.folder) & @[CURATOR]:
    let path = root / "curator/overseer/pages/pictures" / folder & ".svg"
    createDir(path.parentDir)
    writeFile(path, folder.drawingOn)



suite "Reading":
  test "row links its page inline or by reference, in either form of address":
    let found = TABLE.pages(README)
    check found.mapIt(it.title) == @["Viewer", "Old *form*"]
    check found.mapIt(it.address) == @[HOME, OLD]
    check found.mapIt(it.state) == @["home", "view"]
    check found.mapIt(it.shows) == @["points, and `lines`", "a & b < c"]
    check found.mapIt(it.line) == @[5, 6] and found.allIt(it.path == README)


  test "table of other things, prose and fenced example give no page":
    # Domain: address in second cell, link beside text, link of other site, and example of guide.
    for text in [
      "| app.html | " & HOME & " |", "[Viewer](" & HOME & ")",
      "| [Nim](https://nim-lang.org) | tool | language |", "```md\n" & TABLE & "```\n",
      "| [Viewer][gone] | home | points |", "",
    ]:
      checkpoint text
      check text.pages(README).len == 0


  test "first of two definitions of one label gives address":
    let found = ("| [Viewer][it] | home | points |\n\n[it]: " & HOME & "\n[IT]: " & OLD).pages("")
    check found.mapIt(it.address) == @[HOME]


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
    # Case: name of project opens that of other one, whose records are none of its own.
    let nimble = entry("contributor/ronri/view/view.nimble", TEXT_NIMBLE)
    check treeWith(TABLE, @[record, nimble]).checkHomes.len == 1
    check found[0].rule == "koch.pages-table" and lost in found[0].message


  test "page passes in both forms of its address, and each unknown page is named by one of them":
    let record = entry(DIRECTORY & "/PROVENANCE.md", "See " & OLD_SHORT & ".\n")
    check treeWith(TABLE, @[record]).checkHomes.len == 0
    check treeWith("See " & OLD & " and " & OLD_SHORT & ".").checkHomes.len == 1


  test "page of other project, pages above projects and address in example pass":
    let
      other = entry("contributor/ronri/view/README.md", "| [View](" & OLD & ") | home | lines |")
      root = entry("README.md", "See [all](" & HOME & ").")
      links = "See " & OLD & " and " & HOME & ".\n```\n" & HOME & "2\n```\n"
      nimble = entry("contributor/ronri/view/view.nimble", TEXT_NIMBLE)
    check treeWith(links, @[other, root, nimble]).checkHomes.len == 0
    # Page of domain stands in README.md of domain alone.
    let above = entry("contributor/ronri/README.md", "[Ronri](" & HOME & "4)")
    check treeWith("See " & HOME & "4.").checkHomes.len == 1
    check treeWith("See " & HOME & "4.", @[above]).checkHomes.len == 0
    # Case: table of nested folder is no table of project, so it lets no page pass.
    let nested = entry(DIRECTORY & "/proposals/README.md", other.content)
    check treeWith("# viewer\n", @[nested]).checkHomes.mapIt(it.path) == @[nested.path]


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



suite "Naming":
  test "title of page is its path: repository, domain, project, page":
    # Domain: name with colon, page that repeats its project, and folder that is no name of domain.
    for (directory, titles, path) in [
      ("contributor/sincopa/dance", @["Dance Ontology"], "Delegations › Síncopa › Dance Ontology"),
      ("contributor/sincopa/dance", @["Dance Ontology", "Dance Ontology Explorer"],
        "Delegations › Síncopa › Dance Ontology › Explorer"),
      ("contributor/sincopa/dance", @["Dance Ontology", "Turns of the map"],
        "Delegations › Síncopa › Dance Ontology › Turns of the map"),
      ("contributor/bangu/tagger", @["ricyso'o: trees", "ricyso'o: `words`"],
        "Delegations › Bangu › ricyso'o › words"),
      ("curator/knower", @["Knower: forecasts of delegates"], "Delegations › Curator › Knower"),
    ]:
      checkpoint path
      check directory.titlePath(titles.mapIt(Page(title: it)), titles.high) == path


  test "page of knower and of teacher holds its path as title in its table of words":
    # Drive of each page holds that its path reads as that title.
    #   Row holds cell for each language, on one line or on several (#2166).
    #   Case as found: teacher gained cell of Lojban, so its row took four lines and test read none.
    # Title may come from koch instead, and no copy is then left to compare.
    #   Table has no row of it then, and source of page asks koch for it.
    #   Nor does table then hold path under other name, since nothing would compare that one.
    #     Cost: title typed in other file passes here, and drive of page alone holds that one.
    const mark = "Message.Title: ["
    for directory in ["curator/knower", "curator/teacher"]:
      let
        title = directory.titlePath(
          readFile(ROOT / directory / "README.md").pages(directory & "/README.md"), 0)
        shown = readFile(ROOT / directory / "app" / "shown.nim")
      checkpoint directory & ": " & title
      if mark notin shown:
        let sources = ["app", "tools"].mapIt(toSeq(walkFiles(ROOT / directory / it / "*.nim")))
        check sources.concat.anyIt(readFile(it).contains("titlePath(") or
          readFile(it).contains("\" name-pages "))
        check "Delegations ›" notin shown
        continue
      let cells = shown.split(mark)[1].split(']')[0].split("Language.")[1..^1]
      checkpoint $cells
      check cells.len > 0 and cells.allIt("\"" & title & "\"" in it)


  test "path above heading links page of repository and home page, and leaves page itself out":
    let pages = TABLE.pages(README)
    let
      separator = "<span aria-hidden=\"true\"> › </span>"
      named = DIRECTORY.names(pages, ABOVE_OLD)
    check DIRECTORY.bar(pages, 1, ABOVE_OLD) ==
      "<nav><a href=\"" & OLD & "\" lang=\"en\">Delegations</a>" & separator & "Ronri" & separator &
        "<a href=\"" & HOME & "\">Viewer</a></nav>"
    check named.count("\n") == 6
    check "\nDelegations › Ronri › Viewer › Old *form*\n  " & OLD in named
    # Domain is link once README.md of domain links its page, and text alone until then.
    let other = "https://claude.ai/artifact/7yhPDdmoCd8m2VXqmVgMsN"
    check DIRECTORY.bar(pages, 0, Above(repository: OLD, domain: other)) ==
      "<nav><a href=\"" & OLD & "\" lang=\"en\">Delegations</a>" & separator &
        "<a href=\"" & other & "\">Ronri</a></nav>"
    let tree = treeWith(TABLE, @[
      entry("README.md", OLD),
      entry("contributor/ronri/README.md", "[Ronri](" & other & "), " & HOME),
    ])
    check tree.above(DIRECTORY) == Above(repository: OLD, domain: other)
    check treeWith(TABLE).above(DIRECTORY) == Above()


  test "call that publishes page gives its path as title, in either form of its address":
    let
      other = "https://claude.ai/artifact/7yhPDdmoCd8m2VXqmVgMsN"  # page of repository
      tree = treeWith(TABLE, @[entry("README.md", "See [all](" & other & ").")])
      slug = "a523f27b-d74e-4987-9b6e-7b1680e469a6"  # slug of `OLD`
      (publish, edit) = ("mcp__claude-artifacts__publish_files", "mcp__a__edit_version")
      (create, guide) = ("mcp__a__create_from_type", "mcp__claude-artifacts__guide")
      path = "Delegations › Ronri › Viewer › Old *form*"
      linked = "<nav><a href=\"" & other & "\">x</a><a href='" & HOME & "'>y</a></nav>"

    proc rules(tool: string; input: JsonNode; page = ""): seq[string] =
      ## Read rule of each finding that call gives.
      tree.checkPublished(tool, input, page).mapIt(it.rule)

    for (tool, input, count) in [
      (publish, %*{"slug": slug, "title": path}, 0),
      (publish, %*{"slug": OLD_SHORT, "title": path}, 0),
      (publish, %*{"slug": slug, "title": "Old form"}, 1),
      (publish, %*{"slug": slug}, 1),  # tool keeps old title then
      (publish, %*{"slug": HOME, "title": path}, 1),  # title of other page
      (publish, %*{"slug": other, "title": "Delegations"}, 0),
      (publish, %*{"slug": other, "title": path}, 1),
      (publish, %*{"title": "Delegations › Síncopa › Dance Ontology › Steps"}, 0),
      (publish, %*{"title": "Delegations › Curator › Overseer"}, 0),
      (publish, %*{"title": "Delegations › Sincopa › Dance"}, 1),  # folder is no name of domain
      (publish, %*{"title": "Delegations › Ronri"}, 0),  # first publish of page of domain
      (publish, %*{"title": "Delegations › Logic"}, 1),
      (publish, %*{"title": "Delegations"}, 1),
      (publish, %*{"title": "Delegations › Ronri › "}, 1),
      (publish, %*{"title": "Steps"}, 1),
      (edit, %*{"slug": slug}, 0),  # edit keeps title of page
      (edit, %*{"slug": slug, "title": "Old form"}, 1),
      (edit, %*{"slug": slug, "title": ""}, 0),
      # Pasted link can carry tail, and still names its page.
      (publish, %*{"slug": OLD & "/", "title": path}, 0),
      (publish, %*{"slug": OLD & "?a=1", "title": "Delegations › Ronri › Viewer › New"}, 1),
      (create, %*{"title": "Steps"}, 1),
      # Harness sends other tools of connector too, and they publish nothing (#2119).
      (guide, %*{}, 0),
      (guide, %*{"topic": "pages"}, 0),
      ("mcp__a__db_write", %*{"slug": slug, "title": "Old form"}, 0),
    ]:
      checkpoint tool & " " & $input
      check tool.rules(input) == newSeqWith(count, "koch.page-path")
    let found = tree.checkPublished(publish, %*{"slug": slug, "title": "Old form"}, "")
    check found[0].expected == some(path) and (found[0].path, found[0].line) == (README, 6)

    # Page that call sends links its path; call with no page leaves links unread.
    let call = %*{"slug": slug, "title": path}
    check publish.rules(call, linked).len == 0
    check publish.rules(call, linked.replace(HOME, OLD)) == @["koch.page-path"]
    check publish.rules(call, "<h1>Old form</h1>") == @["koch.page-path", "koch.page-path"]
    let untitled = %*{"slug": slug}  # tool keeps old title, whatever page says
    check publish.rules(untitled, "<title>" & path & "</title>" & linked) == @["koch.page-path"]
    let home = %*{"slug": HOME, "title": "Delegations › Ronri › Viewer"}
    check publish.rules(home, linked.replace(HOME, OLD)).len == 0  # home page names no home
    # Page of repository opens every path, so it links none.
    check publish.rules(%*{"slug": other, "title": "Delegations"}, "<h1>x</h1>").len == 0

    # Page of domain takes its own path, and links page of repository; projects then link both.
    let
      address = "https://claude.ai/artifact/6GF2uGVac5PPzAhY5Cnf1c"
      placed = tree & @[entry("contributor/ronri/README.md", "[Ronri](" & address & ")")]
      call_domain = %*{"slug": address, "title": "Delegations › Ronri"}
    check placed.checkPublished(publish, call_domain, linked).len == 0
    check placed.checkPublished(publish, call_domain, "<h1>Ronri</h1>").len == 1
    check placed.checkPublished(publish, %*{"slug": address, "title": path}, linked).len == 1
    check placed.checkPublished(publish, call, linked).mapIt(address in it.message) == @[true]
    check placed.checkPublished(publish, call, linked & "<a href=\"" & address & "\">").len == 0

    # Tool of harness takes title from page, and call of it that names no file publishes none.
    let file = %*{"file_path": "/x/index.html", "url": OLD}
    check "Artifact".rules(file, "<title>" & path & "</title>" & linked).len == 0
    check "Artifact".rules(file, "<title>Old</title>" & linked) == @["koch.page-path"]
    check "Artifact".rules(file, "<title>" & path & " 2</title>" & linked) == @["koch.page-path"]
    let escaped = treeWith(TABLE.replace("Old *form*", "This & that"))
    check escaped.checkPublished(
      "Artifact", %*{"file_path": "/x"}, "<title>Delegations › Ronri › Viewer › A &amp; b</title>"
    ).len == 0
    check escaped.checkPublished(
      "Artifact", %*{"file_path": "/x", "url": OLD},
      "<title>Delegations › Ronri › Viewer › This &amp; that</title><a href=\"" & HOME & "\">",
    ).len == 0
    check "Artifact".rules(%*{"action": "open"}).len == 0


  test "page that person uses as program takes its path as title, and is asked for no link":
    let
      more = @[
        entry("README.md", "See [all](https://claude.ai/artifact/7yhPDdmoCd8m2VXqmVgMsN)."),
        entry("contributor/ronri/README.md", "[Ronri](" & HOME & "4)"),
      ]
      title_home = "Delegations › Ronri › Viewer"
      title_old = title_home & " › Old *form*"

    proc counts(readme: string): seq[int] =
      ## Count findings for home page, then for other page, where neither links any page.
      for (address, title) in {HOME: title_home, OLD: title_old}:
        result.add treeWith(readme, more).checkPublished(
          "mcp__a__publish_files", %*{"slug": address, "title": title}, "<h1>x</h1>").len

    # Domain: each row by turn, both, mark of code, and words that only hold that state.
    for (home, old, count) in [
      ("home", "view", @[2, 3]), ("home", "tool", @[2, 0]), ("tool", "view", @[0, 3]),
      ("tool", "tool", @[0, 0]), ("`tool`", "view", @[0, 3]), ("tools", "a tool", @[2, 3]),
    ]:
      checkpoint home & ", " & old
      check TABLE.replace("| home |", "| " & home & " |").replace("| view |", "| " & old & " |")
        .counts == count
    # Case: word in other cell is no state, and row of one cell has none.
    check TABLE.replace("| a & b < c |", "| tool |").counts == @[2, 3]
    check ("| [Viewer](" & HOME & ") |").counts == @[2, 0]  # no row names other page
    # Refusal names state, since delegate of program would else put links back.
    check treeWith(TABLE, more).checkPublished(
      "mcp__a__publish_files", %*{"slug": HOME, "title": title_home}, "<h1>x</h1>",
    ).allIt("state `tool`" in it.help)
    # Title still holds, so that of other page is refused, and page that shows its path passes.
    let program = treeWith(TABLE.replace("| view |", "| tool |"), more)
    for (title, page, count) in [
      (title_home, "<h1>x</h1>", 1), (title_old, "<a href=\"" & HOME & "\">x</a>", 0),
    ]:
      check program.checkPublished(
        "mcp__a__publish_files", %*{"slug": OLD, "title": title}, page).len == count


  test "call names file that it publishes as page itself":
    for (input, path) in {
      """{"files": [{"as": "a.css", "path": "/a"}, {"as": "index.html", "path": "/b"}]}""":
        "/b",
      """{"files": [{"as": "a.css", "path": "/a"}]}""": "",
      """{"file_path": "/c"}""": "/c", "{}": "",
    }:
      checkpoint input
      check input.parseJson.pathIndex == path



suite "Pages":
  test "home page opens with first row, links page of repository, and gives card to each other":
    let page = DIRECTORY.pageProject(TABLE.pages(README), ABOVE_OLD, "0123abcd", "2026-12-28")
    check "<html lang=\"en\">" in page and "<title>Delegations › Ronri › Viewer</title>" in page
    check "<body>\n<div lang=\"en\">\n<nav>" in page  # host writes root of its own
    check "<nav><a href=\"" & OLD & "\" lang=\"en\">Delegations</a><span aria-hidden=\"true\"> › " &
      "</span>Ronri</nav>" in page
    check "<h1>Viewer</h1><p class=\"shows\">points, and lines</p>" in page  # mark of code goes
    check page.count("<li>") == 1  # no card of page itself
    let titled = TABLE.replace("Old *form*", "Viewer: old").pages(README)
    check "<h2>old</h2>" in DIRECTORY.pageProject(titled, ABOVE_OLD, "0123abcd", "2026-12-28")
    check "<p class=\"shows\">a &amp; b &lt; c</p>" in page  # text of table opens no markup
    check "0123abcd · <time>2026-12-28</time>" in page
    check "@TITLE@" notin page and "@BODY@" notin page and "@SEARCH@" notin page
    let alone = DIRECTORY.pageProject(TABLE.pages(README), Above(), "0123abcd", "2026-12-28")
    check "<nav>" notin alone


  test "page takes its colours of each look from their rule, and dark ones for each way to ask":
    let
      page = DIRECTORY.pageProject(TABLE.pages(README), ABOVE_OLD, "0123abcd", "2026-12-28")
      whole = treeWith(TABLE).groups.pageRepository("0123abcd", "2026-12-28")
    for built in [page, whole]:
      check built.count(STYLES[Theme.Light]) == 1 and built.count(STYLES[Theme.Dark]) == 2
      check built.find(STYLES[Theme.Light]) < built.find("prefers-color-scheme: dark")


  test "style sheet defines each variable that it reads, ships each face, and shows focus":
    let
      page = treeWith(TABLE).groups.pageRepository("0123abcd", "2026-12-28")
      style = page[page.find("<style>") ..< page.find("</style>")]
    var at, count = 0
    while true:
      at = style.find("var(--", at)
      if at < 0: break
      let name = style[at + 4 ..< style.find(')', at)]
      checkpoint name
      check name & ": " in style
      at += name.len
      inc count
    check count > 10
    for face in ["\"Noto Sans\"", "\"Noto Serif\"", "\"Commit Mono\""]:
      # Face stands once where it is declared, and once in stack that rules read.
      check style.count(face) == 2
    check ":root[data-theme=\"dark\"]" in style and ":focus-visible { outline: 3px solid" in style
    # Row of domain stacks on phone, and takes two columns past it.
    check style.find("section { display: grid;") < style.find("section { grid-template-columns: ")


  test "text of row opens no markup, closes no attribute and names no token, wherever it stands":
    var pages = TABLE.pages(README)
    for i in 0..pages.high:
      pages[i].title = TEXT_MARKUP & $i
      pages[i].state = TEXT_MARKUP
      pages[i].shows = TEXT_MARKUP & "@EMBED:NotoSans-Regular.ttf@"
    let
      page = DIRECTORY.pageProject(pages, ABOVE_OLD, "0123abcd", "2026-12-28")
      home = Home(directory: DIRECTORY, page: pages[0], count: 2)
      group = Group(directory: "contributor/ronri", theme: TEXT_MARKUP, homes: @[home])
      whole = @[group].pageRepository("0123abcd", "2026-12-28")
      domain = group.pageDomain(OLD, "0123abcd", "2026-12-28")
    for text in [page, whole, domain]:
      check TEXT_MARKUP notin text and "<b>" notin text
      check text.count("@EMBED:NotoSans-Regular.ttf@") == 1  # that of template alone
    check "<title>Delegations › Ronri › " & TEXT_ESCAPED & "0</title>" in page
    check "<h1>" & TEXT_ESCAPED & "0</h1>" in page
    check "content=\"" & TEXT_ESCAPED & "0: " & TEXT_ESCAPED in page
    check "<h2>" & TEXT_ESCAPED & "1</h2>" in page
    check "<p class=\"state\">" & TEXT_ESCAPED & "</p>" in page
    # Pages above project take its name, and no title of its page.
    check "translate=\"no\">viewer</a><span class=\"shows\">" & TEXT_ESCAPED in whole
    check "<h2 translate=\"no\">viewer</h2><p class=\"shows\">" & TEXT_ESCAPED in domain
    for text in [whole, domain]:
      check TEXT_ESCAPED & "0" notin text and "<p>" & TEXT_ESCAPED & "</p>" in text


  test "page of repository gives each domain one row: curator first, then common, then others":
    let
      row = "| [Name](" & HOME & ") | home | what |\n"
      lojban = "| [Name](" & HOME & ") | home | le tricu |\n| `en` | home | `what` |\n"
      tree = @[
        entry("curator/teacher/README.md", row), entry("curator/teacher/teacher.nimble", ""),
        entry("contributor/common/tailor/README.md", row),
        entry("contributor/common/tailor/tailor.nimble", ""),
        entry("contributor/sincopa/dance/README.md", row & row),
        entry("contributor/sincopa/dance/dance.nimble", ""),
        entry("contributor/bangu/ricysoho/README.md", lojban),
        entry("contributor/bangu/ricysoho/ricysoho.nimble", ""),
        entry("contributor/ronri/quiet/README.md", "# quiet\n"),
        entry("contributor/ronri/quiet/quiet.nimble", ""),
        entry("contributor/ronri/quiet2/README.md", ""),  # name that opens as other one does
        entry("contributor/ronri/quiet2/quiet2.nimble", ""),
      ]
      groups = tree.groups
      page = groups.pageRepository("0123abcd", "2026-12-28")
    check groups.mapIt(it.directory.lastPathPart) ==
      @["curator", "common", "abstand", "bangu", "ronri", "sincopa"]
    check groups.mapIt(it.homes.mapIt(it.count)) == @[@[1], @[1], @[], @[1], @[], @[2]]
    check page.count("<section>") == 6 and page.count("<li>") == 4
    for (before, after) in {
      "Curator": "Common", "Common": "Abstand", "Abstand": "Bangu", "Bangu": "Ronri",
      "Ronri": "Síncopa",
    }:
      check page.find("<h2>" & before & "</h2>") in 0 ..< page.find("<h2>" & after & "</h2>")
    # Row counts no pages and shows no picture of project, since page of domain does both.
    check "class=\"figure\"" notin page and page.count("class=\"plate\"") == 6
    check "</h1><p>Each project has one delegate, and" in page
    check "</h2><p>Dance and movement.</p>" in page and "</h2><p>Tools and rules" in page
    check "<meta name=\"claude:search\"" in page
    for name in ["teacher", "tailor", "dance", "ricysoho"]: check page.count(name) >= 2
    check page.count("<span class=\"shows\">what</span>") == 4  # each in English
    check CURATOR in groups[0].homes[0].directory
    # Name of project opens its home page, and name of one with no page leads to its folder.
    check page.count("<li><a href=\"" & HOME & "\" translate=\"no\">") == 4
    check groups.mapIt(it.quiet) ==
      @[@[], @[], @[], @[], @["contributor/ronri/quiet", "contributor/ronri/quiet2"], @[]]
    check page.count("No page yet: ") == 1
    check "/tree/main/contributor/ronri/quiet\" translate=\"no\">quiet</a>, <a href=" in page
    # Domain with no project has row that says so, with no list and no link.
    #   Case as found: Architect missed `abstand`, which page left out.
    check "<h2>Abstand</h2><p>Music.</p>\n<p class=\"quiet\">No project yet.</p></div>" in page
    check page.count("No project yet.") == 1 and page.count("<ul class=\"names\">") == 4
    check @[entry("README.md", "")].groups.mapIt(it.homes.len + it.quiet.len) == repeat(0, 6)
    # Name and picture of domain lead to its page, once README.md of domain links one.
    #   Keyboard meets one link to it, and not two.
    let linked = (tree & @[entry("contributor/ronri/README.md", "[Ronri](" & OLD & ")")])
      .groups.pageRepository("0123abcd", "2026-12-28")
    check "<h2><a href=\"" & OLD & "\">Ronri</a></h2>" in linked and linked.count("<h2><a") == 1
    check "<section><a href=\"" & OLD & "\" aria-hidden=\"true\" tabindex=\"-1\"><div" in linked
    check linked.count(OLD) == 2 and OLD notin page


  test "pages above projects are in English whole, also where records keep other language":
    # Case as found: two projects of `bangu` keep Lojban records, so both pages mixed languages.
    let
      row = "| [Tree](" & HOME & ") | home | genturfa'i la lojban. | build.nim |\n"
      english = "| `en` | home | `reads Lojban` |\n"
      files = {
        "contributor/bangu/ricysoho": row & english,
        "contributor/bangu/tsicrepu": "| [Speech](" & OLD & ") | home | speech | hear.nim |\n",
      }
      tree = files.mapIt(@[
        entry(it[0] & "/README.md", it[1]),
        entry(it[0] / it[0].lastPathPart & ".nimble", ""),
      ]).concat
      group = tree.groups.filterIt(it.directory == "contributor/bangu")[0]
      page = group.homes[0].page
    check page.shows == "genturfa'i la lojban." and page.shows_english == "`reads Lojban`"
    check group.homes.mapIt(it.count) == @[1, 1]  # row of English is no page
    for built in [@[group].pageRepository("0123abcd", "2026-12-31"),
        group.pageDomain(OLD, "0123abcd", "2026-12-31")]:
      check "class=\"shows\">reads Lojban</" in built and "class=\"shows\">speech</" in built
      check "genturfa" notin built and "jbo" notin built and "hear.nim" notin built
    # Page of project itself keeps language of its records.
    let own = "contributor/bangu/ricysoho".pageProject(
      [page, Page(title: "b", address: OLD, state: "s", shows: "le tricu")], Above(), "0", "2026"
    )
    check "<html lang=\"jbo\">" in own and "genturfa'i la lojban.</p>" in own
    check "reads Lojban" notin own and ">le tricu</p>" in own
    # Row that gives no English is finding, once, and English record owes none.
    check tree.checkHomes.len == 0
    #   Row counts right below page alone, and only where it names English and holds text.
    for readme in [row, english & row, row & "\n" & english, row & "| `en` | home | |\n",
        row & "| `en` |\n", row & english.replace("en", "jbo")]:
      checkpoint readme
      let found = (@[entry("contributor/bangu/ricysoho/README.md", readme)] &
        tree.filterIt(not it.path.endsWith("ricysoho/README.md"))).checkHomes
      check found.mapIt(it.rule) == @["koch.page-row"]
      check found[0].path == "contributor/bangu/ricysoho/README.md" and
        found[0].line == readme.pages("")[0].line


  test "page of domain gives each of its projects one card, by drawing or by screenshot":
    let
      drawn = TABLE.replace("](" & HOME & ")", "](" & HOME & ") ![](x.svg)")
      more = @[
        entry("contributor/ronri/quiet/README.md", "# quiet\n"),
        entry("contributor/ronri/quiet/quiet.nimble", ""),
        entry("contributor/bangu/parser/README.md", TABLE),
        entry("contributor/bangu/parser/parser.nimble", ""),
      ]

    proc group(readme: string): Group =
      ## Read domain of project whose README is given.
      treeWith(readme, more).groups.filterIt(it.directory == "contributor/ronri")[0]

    let page = group(drawn & "[shot]: shot.png\n").pageDomain(OLD, "0123abcd", "2026-12-28")
    check "<title>Delegations › Ronri</title>" in page and "<h1>Ronri</h1><p>Computing.</p>" in page
    check "<nav><a href=\"" & OLD & "\" lang=\"en\">Delegations</a></nav>" in page
    check page.count("<li>") == 1 and "<img" notin page and "data:image" notin page
    check "style=\"background-image: url(shots/viewer.png)\"" in page  # missing file shows ground
    check "<h2 translate=\"no\">viewer</h2>" in page and "2 pages" in page and "parser" notin page
    check "No page yet: <a href=" in page and ">quiet</a>" in page
    check "<nav>" notin group(drawn).pageDomain("", "0123abcd", "2026-12-28")
    # Project that defines no `shot` keeps drawing of its row, and so does one that shows how.
    for readme in [drawn, drawn & "\n```md\n[shot]: shot.png\n```\n", drawn & "[shots]: x\n"]:
      checkpoint readme
      check not group(readme).homes[0].has_shot
      check "shots/" notin group(readme).pageDomain(OLD, "0123abcd", "2026-12-28")


  test "picture goes from file that row names into its card, and into head of page above":
    let
      root = createTempDir("overseer_", "_homes")
      outside = createTempDir("overseer_", "_films")
      drawn = TABLE.replace(HOME & ")", HOME & ") ![](pages/viewer.svg)")
      film = "| [Steps](" & HOME & "2) ![](steps.png) | film | steps |"
      drawing = "ronri".drawingOn.replace("</svg>", "<path/></svg>")
    defer:
      removeDir(root)
      removeDir(outside)
    drawDomains(root)
    check drawn.pages(README).mapIt(it.picture) == @["pages/viewer.svg", ""]
    let named =
      drawn.replace("![](pages/viewer.svg)", "![][Home.svg]") & "[home.svg]: pages/v.svg\n"
    check named.pages(README).mapIt(it.picture) == @["pages/v.svg", ""]
    check drawn.replace("![](pages/viewer.svg)", "![][gone]").pages(README)[0].picture == ""
    check drawn.pages(README).mapIt(it.title) == @["Viewer", "Old *form*"]
    createDir(root / DIRECTORY / "pages")
    writeFile(root / DIRECTORY / "pages/viewer.svg", drawing)
    writeFile(outside / "steps.png", "png")

    proc built(directory, readme: string; extra: openArray[Page]): (string, seq[Finding]) =
      treeWith(readme).buildHome(
        root, directory, extra, "0123abcd", "2026-12-28",
        proc(file: string): string =
          result = root / file
          writeFile(result, @[0x20 .. 0x7E].fileFontFace)
      )

    # Picture stands as data of image, so its markup is none of page, and card without one is bare.
    let
      viewer = "src=\"data:image/svg+xml;base64," & drawing.encode & "\">"
      page = built(DIRECTORY, drawn, film.pages(outside / "films.md"))[0].readFile
      whole = built("", drawn, @[])[0].readFile
      domain = built("contributor/ronri", drawn, @[])[0].readFile
      domain_shot = built("contributor/ronri", drawn & "[shot]: shot.png\n", @[])[0].readFile
      viewer_domain = "src=\"data:image/svg+xml;base64," & "ronri".drawingOn.encode & "\">"
    check "</div><img class=\"plate\" alt=\"\"" in page and page.count(viewer) == 1
    check "src=\"data:image/png;base64," & "png".encode & "\">" in page
    check page.count("<div class=\"plate\"></div>") == 1 and "<script>" notin page
    # Page of domain opens with its own picture, as its row on page of repository does.
    check whole.count(viewer) == 0 and whole.count(viewer_domain) == 1
    check domain.count(viewer) == 1 and "</div><img class=\"plate\" alt=\"\"" in domain
    check domain.count(viewer_domain) == 1 and "shots/" notin domain
    check domain_shot.count(viewer) == 0 and domain_shot.count("url(shots/viewer.png)") == 1

    # Refuse picture that is missing, or of kind that no page shows.
    for name in ["pages/gone.svg", "viewer.nimble"]:
      checkpoint name
      let (path, found) = built(DIRECTORY, drawn.replace("pages/viewer.svg", name), @[])
      check path == "" and found.mapIt(it.rule) == @["koch.page-row"] and name in found[0].message

    # Refuse picture on ground of other domain, or on none, on page of project and of domain.
    for fill in ["bangu".ground, ""]:
      checkpoint fill
      writeFile(root / DIRECTORY / "pages/viewer.svg", drawing.replace("ronri".ground, fill))
      for directory in [DIRECTORY, "contributor/ronri"]:
        let (path, found) = built(directory, drawn, @[])
        check path == "" and found.mapIt(it.rule) == @["koch.page-row"]
        check "ronri".ground in found[0].message and "`ronri`" in found[0].help

    # Refuse drawing that names ground elsewhere than in its first rectangle, or has none.
    for markup in [
      "<svg><rect fill=\"#ff00ff\" stroke=\"" & "ronri".ground & "\"/></svg>",
      "<svg><circle fill=\"" & "ronri".ground & "\"/></svg>", "<svg><rect/></svg>",
      "<svg><rect fill=\"" & "ronri".ground,
    ]:
      checkpoint markup
      writeFile(root / DIRECTORY / "pages/viewer.svg", markup)
      check built(DIRECTORY, drawn, @[])[1].mapIt(it.rule) == @["koch.page-row"]

    # Row outside repository belongs to project that shows it, so its picture takes same ground.
    writeFile(root / DIRECTORY / "pages/viewer.svg", drawing)
    for (fill, count) in [("ronri".ground, 0), ("bangu".ground, 1)]:
      checkpoint fill
      writeFile(outside / "steps.svg", drawing.replace("ronri".ground, fill))
      let rows = film.replace(".png", ".svg").pages(outside / "films.md")
      check built(DIRECTORY, drawn, rows)[1].len == count

    # Refuse picture of domain on other ground, or none, on each page that shows it.
    let path_domain = root / "curator/overseer/pages/pictures/ronri.svg"
    writeFile(path_domain, "bangu".drawingOn)
    for is_missing in [false, true]:
      checkpoint $is_missing
      if is_missing: removeFile(path_domain)
      for directory in ["", "contributor/ronri"]:
        let (path, found) = built(directory, drawn, @[])
        check path == "" and found.mapIt(it.rule) == @["koch.page-row"]
        check found[0].path == "curator/overseer/pages/pictures/ronri.svg"
        check ("Each domain has picture" in found[0].message) == is_missing
      check built(DIRECTORY, drawn, @[])[1].len == 0  # page of project shows none of it


  test "check names picture that row gives and project lacks":
    let drawn = TABLE.replace(HOME & ")", HOME & ") ![](pages/viewer.svg)")
    check treeWith(drawn).checkHomes.mapIt((it.rule, it.line)) == @[("koch.page-row", 5)]
    check treeWith(drawn, @[entry(DIRECTORY & "/pages/viewer.svg", "")]).checkHomes.len == 0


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
    var pages = TABLE.pages(README)
    check pages.checkCovered(held).len == 0
    pages[1].shows = "𝟙 and 𝟙"
    pages[1].path = "/elsewhere/films.md"
    pages[0].title = "∧"
    let found = pages.checkCovered(held)
    check found.mapIt(it.rule) == @["koch.font-coverage", "koch.font-coverage"]
    check found.mapIt((it.path, it.line)) == @[(README, 5), ("/elsewhere/films.md", 6)]
    check "U+2227" in found[0].message and "U+1D7D9" in found[1].message
    # English text of project in Lojban is drawn too, on pages above it.
    pages = @[Page(title: "a", shows: "le tricu", shows_english: "∧", path: README, line: 3)]
    check pages.checkCovered(held).mapIt(it.line) == @[3]


  test "each font face goes into page as data, and missing one gives no page":
    let
      directory = createTempDir("overseer_", "_homes")
      page = DIRECTORY.pageProject(TABLE.pages(README), Above(), "0123abcd", "2026-12-28")
    defer: removeDir(directory)
    let whole = page.embedded(
      proc(file: string): string =
        result = directory / file
        writeFile(result, file)
    )
    check "@EMBED:" notin whole and whole.count(";base64,") == 3
    check page.embedded(proc(file: string): string = "") == ""


  test "build writes page of project and page of repository, each to file of its own":
    let
      root = createTempDir("overseer_", "_homes")
      extra = ("| [Film](" & HOME & "2) | film | steps |").pages("/elsewhere/films.md")
      other = entry("curator/overseer/README.md", "| [Koch](" & HOME & "3) | home | rules |")
      tree = treeWith(TABLE, @[other, entry("curator/overseer/overseer.nimble", TEXT_NIMBLE)])
    defer: removeDir(root)
    drawDomains(root)
    # Serve small font faces, one of which lacks letter `F` that others hold.
    proc serve(file: string): string =
      result = root / file
      let runs = if "Serif" in file: @[0x20 .. 0x45, 0x47 .. 0x7E] else: @[0x20 .. 0x7E]
      writeFile(result, runs.fileFontFace)

    proc built(directory: string; extra: openArray[Page]): (string, seq[Finding]) =
      tree.buildHome(root, directory, extra, "0123abcd", "2026-12-28", serve)

    let (path, found) = built(DIRECTORY, @[])
    check found.len == 0 and path == root / DIRECTORY / "build/home.html"
    check "<h2>Old *form*</h2>" in path.readFile and "@EMBED:" notin path.readFile
    let (whole, _) = built("", @[])
    check whole == root / "curator/overseer/build/repository.html"
    check whole.readFile.count("<li>") == 2
    for (folder, name) in {"contributor/ronri": "Ronri", "curator": "Curator"}:
      let (page, refused) = built(folder, @[])
      check refused.len == 0
      check page == root / "curator/overseer/build" / folder.lastPathPart & ".html"
      check "<h1>" & name & "</h1>" in page.readFile and page.readFile.count("<li>") == 1

    # Refuse letter that one font face of three lacks, and keep page that stands.
    let refused = built(DIRECTORY, extra)
    check refused[0] == "" and refused[1].mapIt(it.path) == @["/elsewhere/films.md"]
    check "Film" notin path.readFile
    var renamed = extra
    renamed[0].title = "Steps"
    check "<h2>Steps</h2>" in built(DIRECTORY, renamed)[0].readFile
    # Refuse row of second file that lacks part, as one of table.
    renamed[0].state = ""
    check built(DIRECTORY, renamed)[1].mapIt(it.rule) == @["koch.page-row"]


  test "project with no table, or with one page alone, gets finding and no page":
    for readme in ["# viewer\n", "| [Viewer](" & HOME & ") | home | points |\n"]:
      checkpoint readme
      let (path, found) = buildHome(
        treeWith(readme), "/nowhere", DIRECTORY, @[], "0123abcd", "2026-12-28",
        proc(file: string): string = ""
      )
      check path == "" and found.mapIt(it.rule) == @["koch.pages-table"]


  test "project of Lojban records with no English gives finding, and no page above it":
    let root = createTempDir("overseer_", "_homes")
    defer: removeDir(root)
    drawDomains(root)
    let row = "| [Tree](" & HOME & ") | home | le tricu |\n"
    for (readme, rules) in {row: @["koch.page-row"], row & "| `en` | home | tree |\n": @[]}:
      let tree = @[
        entry("contributor/bangu/ricysoho/README.md", readme),
        entry("contributor/bangu/ricysoho/ricysoho.nimble", ""),
      ]
      for directory in ["", "contributor/bangu"]:
        checkpoint directory & ": " & readme
        let (path, found) = tree.buildHome(
          root, directory, @[], "0123abcd", "2026-12-31",
          proc(file: string): string =
            result = root / file
            writeFile(result, @[0x20 .. 0x7E].fileFontFace)
        )
        check found.mapIt(it.rule) == rules and (path.len == 0) == (rules.len > 0)
