## Build home page of each project that publishes pages, and page of repository that links them.
##   Architect opens one page, and reaches each published page from it (#2008).
##   Table of pages in README.md of project is one source.
##     Row is any table row there whose first cell links published page.
##       Its cells give title with address, state, and what page shows.
##       Each further cell is project's own, as file that builds page.
##     First row is home page itself, and its title and text open that page.
##       Project of one page has one row, and that page is its home.
##     So koch reads no word of table, and project writes it in its own language.
##   Page of repository takes first row of each project, in order of `DOMAINS`, curator last.
##     Its own address is first one that root README.md links.
##   Check holds each address that record of project links to tables of all projects (`checkHomes`).
##     So page that no table names is finding, where some record links it.
##     Both forms of address name one page, so they compare by identifier (`identity`).
##     Cost: page that no record links goes unseen, since account alone lists it.
##       Delegate reads that list by hand (GUIDE.md, How to build home pages).
##   Second file of same shape gives rows that repository never holds, as pages made from film.
##   Page ships font faces of Article X.8 whole, so each one weighs about 2.7 MB.
##     Text that one of its Noto faces lacks is refused, since font face of system would draw it.
##   Cost: footer names commit that is checked out, so tree with edits builds page that names
##       commit without them.

{.experimental: "strictFuncs".}

import std/[base64, intsets, options, os, sequtils, strutils, tables, unicode]
import ./[domains, findings, font_files, kinds, layout, markdown, prose_own]


type  #  Define published pages, and words that builder itself shows.
  Page* = object  ## Define one published page, as its row gives it.
    title*, address*, state*, shows*: string
    path*: string  ## Name file of its row.
    line*: int  ## Locate row by one-based line of its file.

  Group* = object  ## Define pages of one domain, as page of repository heads them.
    name*, theme*: string
    homes*: seq[Home]

  Home* = object  ## Define one project by its home page.
    directory*: string
    page*: Page  ## Hold first row of its table.
    count*: int  ## Count pages that table names.

  LanguageRecords {.pure.} = enum English = "en", Lojban = "jbo"
    ## Define language that records of project keep, by tag that `lang` takes.
    ##   Page of project shows its records, and no text of this module but title of repository.
  Language {.pure.} = enum English = "en"  ## Define languages that page of repository shows.
  Message {.pure.} = enum  ## Define each text that page of repository shows by itself.
    TitleRepository, IntroductionRepository, ThemeCurator
  Words = array[Language, string]  ## Define text of one message in each language.


const  #  Name address, files and words that pages take.
  ADDRESSES = ["https://claude.ai/artifact/", "https://claude.ai/code/artifact/"]
    ## Open address of each published page, in either form that claude.ai gives.
  CHARS_IDENTIFIER = Letters + Digits + {'-'}  ## List characters that name page in its address.
  DIGITS_SHORT = "123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz"
    ## List digits of base 58 in order, in which short address spells its identifier.
    ##   Read off three pages whose two forms are known, 2026-12-28.
  README = "/README.md"  ## Close path of file whose table names pages of project.
  FACES = ["NotoSans-Regular.ttf", "NotoSans-SemiBold.ttf", "NotoSerif-SemiBold.ttf"]
    ## List font faces that draw text of table, so each one must hold it.
  FACE_FIGURE = "commit-mono-latin-400-normal.woff2"
    ## Name font face that draws count and commit, whose characters are ASCII alone.
  PATH_HOME = "build/home.html"  ## Name built page under its project, which git ignores.
  PATH_REPOSITORY = "curator/overseer/build/repository.html"
    ## Name built page of repository, apart from home page of overseer, which stands beside it.
  TEMPLATE = staticRead("../pages/home.html")  ## Hold page with tokens in place of its parts.
  LANGUAGE_PAGE = Language.English  ## Name language that page of repository shows.
  LUT_WORDS_BY_MESSAGE: array[Message, Words] = [
    Message.TitleRepository: [Language.English: "Delegations"],
    Message.IntroductionRepository: [
      Language.English: "Each card opens the home page of one project.",
    ],
    Message.ThemeCurator: [Language.English: "Tools and rules of this repository."],
  ]
    ## List text of each message, by message and language (Article XIII.1).



#[ Reading ]#

func said(message: Message): string = LUT_WORDS_BY_MESSAGE[message][LANGUAGE_PAGE]
  ## Read text of message in language of page.


func addresses*(line: string): seq[string] =
  ## List each address of published page in line, in order.
  var at = 0
  while at < line.len:
    let opening = ADDRESSES.filterIt(line.continuesWith(it, at))
    if opening.len == 0:
      inc at
      continue
    var stop = at + opening[0].len
    while stop < line.len and line[stop] in CHARS_IDENTIFIER: inc stop
    if stop > at + opening[0].len: result.add line[at ..< stop]
    at = stop


func identity(address: string): string =
  ## Read identifier of page, which both forms of its address share, as digits of base 16.
  ##   Long form spells it as text of RFC 9562, and short form in base 58.
  ##   Address that holds no identifier of 128 bits gives itself, so it equals itself alone.
  let name = address[address.rfind('/')+1 .. ^1]
  if '-' in name: return name.replace("-", "").toLowerAscii
  var bytes: array[16, int]
  for c in name:
    var carry = DIGITS_SHORT.find(c)
    if carry < 0: return address
    for i in countdown(bytes.high, 0):
      carry += bytes[i] * DIGITS_SHORT.len
      bytes[i] = carry and 0xff
      carry = carry shr 8
    if carry > 0: return address
  for b in bytes: result.add b.toHex(2).toLowerAscii


func definitions(markdown: string): Table[string, string] =
  ## Read each reference definition, `[label]: address`, by its label in lowercase.
  ##   First of two definitions of one label holds, as in CommonMark.
  for line in markdown.splitLines:
    let shut = line.find("]:")
    if line.startsWith("[") and shut > 0:
      discard result.hasKeyOrPut(line[1 ..< shut].toLowerAscii, line[shut + 2 .. ^1].strip)


func link(cell: string, definitions: Table[string, string]): Option[(string, string)] =
  ## Read text and address of link that opens cell, inline or by reference.
  ##   Cost: link in bold, with title of its own or with bracket in its text reads as none.
  let shut = cell.find(']')
  if not cell.startsWith("[") or shut < 0: return
  let
    text = cell[1 ..< shut]
    rest = cell[shut + 1 .. ^1]
  if rest.startsWith("(") and ')' in rest: return some((text, rest[1 ..< rest.find(')')]))
  let
    label = if rest.startsWith("[") and ']' in rest: rest[1 ..< rest.find(']')] else: ""
    address = definitions.getOrDefault((if label.len > 0: label else: text).toLowerAscii)
  if address.len > 0: some((text, address)) else: none((string, string))


func pages*(markdown, path: string): seq[Page] =
  ## Read each row of file that names published page, in order; cell that row lacks reads empty.
  ##   Cost: row reads so in HTML comment too, and heading row whose first cell links page.
  let
    shown = markdown.fencedOut
    definitions = shown.definitions
  for i, line in shown.splitLines.toSeq:
    let cells = line.cellsRow
    if cells.len == 0: continue
    let found = cells[0].link(definitions)
    if found.isNone or found.get[1].addresses != @[found.get[1]]: continue
    result.add Page(
      title: found.get[0],
      address: found.get[1],
      state: (if cells.len > 1: cells[1] else: ""),
      shows: (if cells.len > 2: cells[2] else: ""),
      path: path,
      line: i + 1,
    )


func groups*(tree: Tree): seq[Group] =
  ## Read home page of each project that names one, by domain in order of `DOMAINS`, curator last.
  func homes(prefix: string): seq[Home] =
    ## Read homes of projects under folder.
    for directory in tree.directoriesProject:
      if not directory.startsWith(prefix): continue
      for e in tree:
        if e.path != directory & README: continue
        let pages = e.content.pages(e.path)
        if pages.len > 0:
          result.add Home(directory: directory, page: pages[0], count: pages.len)

  for domain in DOMAINS:
    let found = homes(CONTRIBUTOR & "/" & domain.folder & "/")
    if found.len > 0: result.add Group(name: domain.name, theme: domain.theme, homes: found)
  let found = homes(CURATOR & "/")
  if found.len > 0:
    result.add Group(name: CURATOR, theme: Message.ThemeCurator.said, homes: found)


func addressRepository*(tree: Tree): string =
  ## Read address of page of repository, which root README.md links first; empty where none.
  for e in tree:
    if e.path == "README.md":
      let found = e.content.addresses
      return if found.len > 0: found[0] else: ""



#[ Checking ]#

func checkRows(pages: openArray[Page]): seq[Finding] =
  ## Report each row that lacks part, or names page of row before it.
  var named: seq[string]
  for page in pages:
    if page.address.identity in named:
      result.add finding(
        page.path, page.line, Check.RowPage,
        "Table of pages names each page once; got `" & page.address & "` again.",
      )
    named.add page.address.identity
    if page.title.len == 0 or page.state.len == 0 or page.shows.len == 0:
      result.add finding(
        page.path, page.line, Check.RowPage,
        "Row of page gives its title, its state and what it shows; got `" & page.address &
          "` without one.",
        help = "fill first three cells of row",
      )


func checkHomes*(tree: Tree): seq[Finding] =
  ## Report each published page that record of project links and no table names, once for each
  ##   project, and each row that lacks part or repeats page.
  ##   Page of other project passes where its own table names it, and so does page of repository.
  ##   Address in fenced code is example, so it passes too.
  let
    directories = tree.directoriesProject
    readmes = directories.mapIt(it & README)
    tables = tree.filterIt(it.path in readmes).mapIt(it.content.pages(it.path))
  var known = tables.concat.mapIt(it.address.identity)
  known.add tree.addressRepository.identity
  for pages in tables: result.add pages.checkRows

  for directory in directories:
    var said: seq[string]
    for e in tree:
      if e.kind != some(Kind.Markdown) or not e.path.startsWith(directory & "/"): continue
      for i, line in e.content.fencedOut.splitLines.toSeq:
        for address in line.addresses:
          let page = address.identity
          if page in known or page in said: continue
          said.add page
          result.add finding(
            e.path, i + 1, Check.TablePages,
            "Table of pages in `README.md` names each published page that project links; got `" &
              address & "`.",
            help = "add row `| [Title](address) | state | what it shows |`, whose first cell " &
              "opens with plain link, or delete link of page that is gone (GUIDE.md, How to " &
              "build home pages)",
          )



#[ Rendering ]#

func escaped(text: string): string =
  ## Escape characters that open markup, close attribute or open token of template.
  text.multiReplace(
    ("&", "&amp;"), ("<", "&lt;"), (">", "&gt;"), ("\"", "&quot;"), ("@", "&#64;")
  )


func plain*(cell: string): string =
  ## Read text of cell as person reads it: link gives its text, and marks of code and bold go.
  ##   Cost: emphasis, link by reference and entity show as typed.
  var i = 0
  while i < cell.len:
    if cell[i] == '[':
      let
        shut = cell.find("](", i)
        stop = if shut < 0: -1 else: cell.find(')', shut)
      if stop > 0:
        result.add cell[i + 1 ..< shut]
        i = stop + 1
        continue
    if cell[i] != '`' and not cell.continuesWith("**", i): result.add cell[i]
    elif cell[i] == '*': inc i
    inc i


func tile(page: Page; heading, line: string; language, language_page: LanguageRecords): string =
  ## Render card of page as one link: title, line under it, then what page shows.
  ##   Words of project carry `lang` where page around them has other one (Article XIII.6).
  let lang = if language == language_page: "" else: " lang=\"" & $language & "\""
  "<li><a href=\"" & page.address.escaped & "\"><" & heading & lang & ">" &
    page.title.plain.escaped & "</" & heading & ">" & line & "<p class=\"shows\"" & lang & ">" &
    page.shows.plain.escaped & "</p></a></li>\n"


func pagesCounted(language: Language, count: int): string =
  ## Say how many pages project has, each language with its own plural.
  case language
  of Language.English: (if count == 1: "1 page" else: $count & " pages")


func footer(commit, day: string): string =
  ## Render commit and day that page was built from.
  "<footer>" & commit.escaped & " · <time>" & day.escaped & "</time></footer>"


func language(directory: string): LanguageRecords =
  ## Read language that records of project keep.
  if (directory & README).isProseOwn: LanguageRecords.Lojban else: LanguageRecords.English


func filled(language: LanguageRecords; title, search, body: string): string =
  ## Fill page but its font faces.
  TEMPLATE.multiReplace(
    ("@LANGUAGE@", $language),
    ("@TITLE@", title.escaped),
    ("@SEARCH@", search.escaped),
    ("@BODY@", body),
  )


func pageProject*(
  directory: string; pages: openArray[Page]; repository, commit, day: string
): string =
  ## Render home page of project from its rows, first of which is that page itself.
  ##   Bar leads back to page of repository, where root README.md names one.
  let
    language = directory.language
    (title, shows) = (pages[0].title.plain, pages[0].shows.plain)
  var body = ""
  if repository.len > 0:
    body.add "<nav><a href=\"" & repository.escaped & "\" lang=\"en\">" &
      Message.TitleRepository.said & "</a></nav>\n"
  body.add "<header><h1>" & title.escaped & "</h1><p>" & shows.escaped &
    "</p></header>\n<main><ul class=\"pages\">\n"
  for page in pages[1 .. ^1]:
    let line = "<p class=\"state\">" & page.state.plain.escaped & "</p>"
    body.add page.tile("h2", line, language, language_page = language)
  body.add "</ul></main>\n" & footer(commit, day)
  let search = title & ": " & shows & " " & pages[1 .. ^1].mapIt(it.title.plain).join(", ") & "."
  language.filled(title, search, body)


func pageRepository*(groups: openArray[Group]; commit, day: string): string =
  ## Render page of repository: one part for each domain, one card for each project.
  var
    body = "<header><h1>" & Message.TitleRepository.said & "</h1><p>" &
      Message.IntroductionRepository.said & "</p></header>\n<main>\n"
    titles: seq[string]
  for group in groups:
    body.add "<section><div><h2>" & group.name.escaped & "</h2><p>" & group.theme.escaped &
      "</p></div><ul>\n"
    for home in group.homes:
      let line = "<p class=\"figure\">" & LANGUAGE_PAGE.pagesCounted(home.count) & "</p>"
      body.add home.page.tile(
        "h3", line, home.directory.language, language_page = LanguageRecords.English
      )
      titles.add home.page.title.plain
    body.add "</ul></section>\n"
  body.add "</main>\n" & footer(commit, day)
  LanguageRecords.English.filled(
    Message.TitleRepository.said,
    Message.TitleRepository.said & ": " & Message.IntroductionRepository.said & " " &
      titles.join(", ") & ".",
    body,
  )


func checkCovered*(pages: openArray[Page], held: IntSet): seq[Finding] =
  ## Report each character of rows that font faces of page lack, once.
  var said: seq[Rune]
  for page in pages:
    for text in [page.title, page.state, page.shows]:
      for rune in text.plain.runes:
        if int(rune) in held or rune in said: continue
        said.add rune
        result.add finding(
          page.path, page.line, Check.CoverageFont,
          "Font face of home page draws each character of its table; got `" & $rune & "`, " &
            int(rune).toNotation & ".",
          help = "write it another way in table of pages",
        )


proc held*(paths: openArray[string]): IntSet =
  ## Read characters that every font face at paths holds.
  for k, path in paths:
    let own = readFile(path).cmap.codepoints.toIntSet
    result = if k == 0: own else: result * own


proc embedded*(page: string, serve: proc(file: string): string): string =
  ## Put each font face into page as data, from file that store serves; empty where one is missing.
  result = page
  for file in @FACES & @[FACE_FIGURE]:
    let path = serve(file)
    if path.len == 0: return ""
    let kind = if file.endsWith(".woff2"): "font/woff2" else: "font/ttf"
    result = result.replace(
      "@EMBED:" & file & "@", "data:" & kind & ";base64," & readFile(path).encode
    )


proc buildHome*(
  tree: Tree; root, directory: string; extra: openArray[Page]; commit, day: string;
  serve: proc(file: string): string
): tuple[path: string, found: seq[Finding]] =
  ## Write home page of project, or that of repository where directory is empty.
  ##   `extra` gives rows of second file, after those of table.
  ##   Path is empty where finding stands, since page then lacks part.
  let
    groups = if directory.len == 0: tree.groups else: @[]
    own = tree.filterIt(it.path == directory & README).mapIt(it.content.pages(it.path)).concat
    shown = if directory.len == 0: groups.mapIt(it.homes.mapIt(it.page)).concat else: own & @extra

  # Refuse page that would hold no card.
  if shown.len == 0:
    return ("", @[finding(
      directory & README, 0, Check.TablePages, "Home page takes its cards from table of pages.",
      help = "write row of home page first, then one row for each other page",
    )])
  if directory.len > 0 and shown.len == 1:
    return ("", @[finding(
      directory & README, shown[0].line, Check.TablePages,
      "Home page links each other page of project; got one row, whose page is its home.",
      help = "build none, until project publishes second page",
    )])

  # Refuse row that page would show with hole or with letter of other font face.
  var faces: seq[string]
  for file in FACES:
    let path = serve(file)
    if path.len == 0: return ("", @[finding(
      "curator/overseer/src/assets.nim", 0, Check.FetchAsset,
      "Font face of home page could not be fetched; got `" & file & "`.",
    )])
    faces.add path
  result.found = shown.checkCovered(faces.held)
  if directory.len > 0: result.found.add shown.checkRows
  if result.found.len > 0: return

  # Write page only now, so refused one leaves last page as it was.
  let page =
    if directory.len == 0: groups.pageRepository(commit, day)
    else: directory.pageProject(shown, tree.addressRepository, commit, day)
  result.path = root / (if directory.len == 0: PATH_REPOSITORY else: directory / PATH_HOME)
  createDir(result.path.parentDir)
  writeFile(result.path, page.embedded(serve))
