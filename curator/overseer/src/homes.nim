## Build home page of each project that publishes pages, and pages of domains and repository.
##   Architect opens one page, and reaches each published page from it (#2008).
##   Table of pages in README.md of project is one source.
##     Row is any table row there whose first cell links published page.
##       Its cells give title with address, state, and what page is or why it exists.
##       First cell may name picture after link, as `[Title][home] ![][home.svg]`.
##         GitHub then shows that picture in table too, and path starts at folder of README.md.
##       Each further cell is project's own, as file that builds page.
##       Row right below it whose first cell is `en` gives its text in English.
##     First row is home page itself, and its title and text open that page.
##       Project of one page has one row, and that page is its home.
##     Koch reads two words of table, so project writes rest in its own language.
##       They are `en` above, and state `tool` of page that person uses as program (`isProgram`).
##   Pages of repository and of domains are in English whole, as Architect asked (#2008).
##     Row of project whose records keep other language gives its text in English too (`described`).
##     Rejected: control for language on those pages.
##       It needs text of each project and domain in each language, and skilled reader of each.
##   Page of repository shows one row for each domain: picture beside list of its projects.
##     Picture and name open page of domain, and name of project opens its home page.
##     Order is curator, then common, then each other domain in order of `DOMAINS`, which is that
##         of alphabet.
##     Architect set that order: what serves every project stands first.
##     Project with no page stands on line below list, with link to its folder.
##     Domain with no project yet has row too, and line there says so.
##     Its own address is first one that root README.md links.
##   Page of domain shows one card for each of its projects, from first row of its table.
##     Card takes name of project, since each one is delegate, and no title of page.
##     Its own address is first one that README.md of domain links.
##     Its picture, on both pages, is file of overseer named as folder of domain (`pathDrawing`).
##   Picture of card is drawing that row names, or screenshot where person uses page as program.
##     Project says so by definition `[shot]: shot.png` in its README.md (`LABEL_SHOT`).
##       GitHub shows no definition that nothing uses, so table stays as it was.
##     Screenshot is file beside page of domain, `shots/<project>.png`, and stands nowhere in
##         repository.
##       Project publishes it beside its home page, and server copies it from there.
##     Cost: builder never sees it, so card whose screenshot is missing shows bare ground.
##   Picture goes into page as `img` with its file as data, never as markup of page itself.
##     So it runs no script, and its names meet those of no other picture.
##     Cost: it takes no colour or font face of page, so it holds no text and its own ground.
##     Ground is that of its domain (`colours.nim`), so page that shows other one is not built.
##   Check holds each address that record of project links to tables of all projects (`checkHomes`).
##     So page that no table names is finding, where some record links it.
##     Both forms of address name one page, so they compare by identifier (`identity`).
##     Cost: page that no record links goes unseen, since account alone lists it.
##       Delegate reads that list by hand (GUIDE.md, How to build home pages).
##   Second file of same shape gives rows that repository never holds, as pages made from film.
##   Title of each page is its whole path: repository, domain, project, page (`titlePath`).
##     List of artifacts and tab show it, so page there says where it belongs.
##     Path comes from folder and table, so nobody types it.
##     Heading of page stays short, and path stands above it as links (`bar`).
##       Page that person uses as program leaves them out, as Architect asked (#2008).
##         Its row has state `tool`, also where it is home page.
##     Hook refuses call that publishes page under other title (`checkPublished`).
##     Cost: narrow tab cuts end of title, which is part that differs, so page takes icon too.
##   Page ships each font face that it draws whole, as Article X.8 asks, so it weighs 1.9 MB.
##     Text that one of its Noto faces lacks is refused, since font face of system would draw it.
##   Cost: footer names commit that is checked out, so tree with edits builds page that names
##       commit without them.

{.experimental: "strictFuncs".}

import std/[base64, intsets, json, options, os, sequtils, strutils, tables, unicode]
import ./[colours, domains, findings, font_files, kinds, layout, markdown, prose_own]


type  #  Define published pages, and words that builder itself shows.
  Page* = object  ## Define one published page, as its row gives it.
    title*, address*, state*, shows*: string
    shows_english*: string
      ## Hold same text in English, from row below; empty where none stands there.
    picture*: string  ## Name file of its picture from folder of `path`; empty where row has none.
    drawing*: string  ## Hold that file as address of `img`, once it is read (`drawn`).
    path*: string  ## Name file of its row.
    line*: int  ## Locate row by one-based line of its file.

  Above* = object  ## Define addresses that path of page links above project; empty where none is.
    repository*, domain*: string

  Group* = object  ## Define pages of one domain, as page of repository heads them.
    directory*: string  ## Name folder of domain, as `contributor/ronri`.
    address*: string  ## Name its own page; empty where README.md of domain links none.
    theme*: string
    drawing*: string  ## Hold its picture as address of `img`, once it is read (`drawn`).
    homes*: seq[Home]
    quiet*: seq[string]  ## List folder of each project that names no page.

  Home* = object  ## Define one project by its home page.
    directory*: string
    page*: Page  ## Hold first row of its table.
    count*: int  ## Count pages that table names.
    has_shot*: bool  ## Tell whether project publishes screenshot, which its card then shows.

  LanguageRecords {.pure.} = enum English = "en", Lojban = "jbo"
    ## Define language that records of project keep, by tag that `lang` takes.
    ##   Page of project shows its records, and no text of this module but names of its path.
  Language {.pure.} = enum English = "en"
    ## Define languages that pages of repository and of domains show.
  Message {.pure.} = enum  ## Define each text that those pages show by themselves.
    TitleRepository, IntroductionRepository, ThemeCurator, Quiet, Empty
  Words = array[Language, string]  ## Define text of one message in each language.


const  #  Name address, files and words that pages take.
  ADDRESSES = ["https://claude.ai/artifact/", "https://claude.ai/code/artifact/"]
    ## Open address of each published page, in either form that claude.ai gives.
  HOST = "https://claude.ai/"  ## Open both forms, so search finds each one by it.
  CHARS_IDENTIFIER = Letters + Digits + {'-'}  ## List characters that name page in its address.
  DIGITS_SHORT = "123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz"
    ## List digits of base 58 in order, in which short address spells its identifier.
    ##   Read off three pages whose two forms are known, 2026-12-28.
  README = "/README.md"  ## Close path of file whose table names pages of project.
  FACES = ["NotoSans-Regular.ttf", "NotoSerif-SemiBold.ttf"]
    ## List font faces that draw text of table, so each one must hold it.
  FACE_FIGURE = "commit-mono-latin-400-normal.woff2"
    ## Name font face that draws count and commit, whose characters are ASCII alone.
  PATH_HOME = "build/home.html"  ## Name built page under its project, which git ignores.
  NAME_REPOSITORY = "repository"  ## Name built page of repository, where others take domain.
  FOLDER_BUILD = "curator/overseer/build/"
    ## Hold built page of repository and those of domains, apart from home page of overseer.
  FOLDER_DRAWINGS = "curator/overseer/pages/pictures/"  ## Hold picture of each domain.
  FOLDER_SHOTS = "shots/"  ## Hold screenshot of each project beside published page of its domain.
  LABEL_SHOT = "shot"  ## Name definition by which project says that it publishes screenshot.
  STATE_PROGRAM = "tool"  ## Name state of page that person uses as program, in each language.
  TEMPLATE = staticRead("../pages/home.html")  ## Hold page with tokens in place of its parts.
  SEPARATOR = " › "  ## Separate names in title of page, where slash reads as path of files.
  SEPARATOR_SHOWN = "<span aria-hidden=\"true\">" & SEPARATOR & "</span>"
    ## Separate links of path on page; screen reader leaves it out.
  FOLDERS = "https://github.com/mraxilus/delegations/tree/main/"
    ## Open address of folder of project on GitHub.
  LUT_KIND_BY_EXTENSION = {
    ".jpg": "image/jpeg", ".png": "image/png", ".svg": "image/svg+xml", ".webp": "image/webp",
  }.toTable
    ## Map extension of picture to kind that `img` reads.
    ##   Repository holds pictures as `.svg` alone; others serve file of rows outside it.
  TOOLS_PUBLISH* = ["create_from_type", "edit_version", "publish_files", "publish_version"]
    ## List tools of connector that publish page, as `checkPublished` and settings name them.
  LANGUAGE_PAGE = Language.English  ## Name language that those pages show.
  LUT_WORDS_BY_MESSAGE: array[Message, Words] = [
    Message.TitleRepository: [Language.English: "Delegations"],
    Message.IntroductionRepository: [
      Language.English: "Each project has one delegate, and its name opens its home page.",
    ],
    Message.ThemeCurator: [Language.English: "Tools and rules of this repository."],
    Message.Quiet: [Language.English: "No page yet"],
    Message.Empty: [Language.English: "No project yet."],
  ]
    ## List text of each message, by message and language (Article XIII.1).



#[ Reading ]#

func said(message: Message): string = LUT_WORDS_BY_MESSAGE[message][LANGUAGE_PAGE]
  ## Read text of message in language of page.


func addresses*(line: string): seq[string] =
  ## List each address of published page in line, in order.
  var at = 0
  while true:
    at = line.find(HOST, at)  # Page of megabytes holds few addresses.
    if at < 0: return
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


func target(cell: string; definitions: Table[string, string]): (string, string) =
  ## Read text of link that opens cell and what it leads to, inline or by reference.
  ##   What it leads to is empty where cell opens with no link, or its label has no definition.
  ##   Cost: link in bold, with title of its own or with bracket in its text reads as none.
  let shut = cell.find(']')
  if not cell.startsWith("[") or shut < 0: return
  let
    text = cell[1 ..< shut]
    rest = cell[shut + 1 .. ^1]
  if rest.startsWith("(") and ')' in rest: return (text, rest[1 ..< rest.find(')')])
  let label = if rest.startsWith("[") and ']' in rest: rest[1 ..< rest.find(']')] else: ""
  (text, definitions.getOrDefault((if label.len > 0: label else: text).toLowerAscii))


func picture(cell: string; definitions: Table[string, string]): string =
  ## Read path of picture that cell names, inline or by reference; empty where it names none.
  let at = cell.find("![")
  if at < 0: "" else: cell[at + 1 .. ^1].target(definitions)[1]


func pages*(markdown, path: string): seq[Page] =
  ## Read each row of file that names published page, in order; cell that row lacks reads empty.
  ##   Row right below page that opens with tag of English gives text of that page in English.
  ##   Cost: row reads so in HTML comment too, and heading row whose first cell links page.
  let
    shown = markdown.fencedOut
    definitions = shown.definitions
  for i, line in shown.splitLines.toSeq:
    let cells = line.cellsRow
    if cells.len == 0: continue
    if cells.len > 2 and cells[0].replace("`", "") == $Language.English and result.len > 0 and
        result[^1].line == i:
      result[^1].shows_english = cells[2]
      continue
    let (title, address) = cells[0].target(definitions)
    if address.addresses != @[address]: continue
    result.add Page(
      title: title,
      address: address,
      state: (if cells.len > 1: cells[1] else: ""),
      shows: (if cells.len > 2: cells[2] else: ""),
      picture: cells[0].picture(definitions),
      path: path,
      line: i + 1,
    )


func isProgram(page: Page): bool = page.state.replace("`", "") == STATE_PROGRAM
  ## Decide whether person uses page as program, which shows no path.


func pagesProject*(tree: Tree, directory: string): seq[Page] =
  ## Read each page that table of project names, in order; empty where it names none.
  tree.filterIt(it.path == directory & README).mapIt(it.content.pages(it.path)).concat


func language(directory: string): LanguageRecords =
  ## Read language that records of project keep.
  if (directory & README).isProseOwn: LanguageRecords.Lojban else: LanguageRecords.English


func described(home: Page, directory: string): string =
  ## Read what project is in English, which each page above projects shows, from its first row.
  ##   Empty where records keep other language and no row below gives English.
  case directory.language
  of LanguageRecords.English: home.shows
  of LanguageRecords.Lojban: home.shows_english


func addressFirst(tree: Tree, path: string): string =
  ## Read first published page that file links; empty where it links none, or tree lacks it.
  for e in tree:
    if e.path == path:
      let found = e.content.addresses
      return if found.len > 0: found[0] else: ""


func groups*(tree: Tree): seq[Group] =
  ## Read projects by domain, each by its home page or as quiet: curator, common, then others.
  ##   Domain with no project gives group too, whose lists are empty.
  func group(theme, folder: string): Group =
    ## Read projects under folder.
    result = Group(directory: folder, address: tree.addressFirst(folder & README), theme: theme)
    for directory in tree.directoriesProject:
      if directory.parentDir != folder: continue
      let pages = tree.pagesProject(directory)
      if pages.len == 0:
        result.quiet.add directory
        continue
      result.homes.add Home(
        directory: directory,
        page: pages[0],
        count: pages.len,
        has_shot: tree.anyIt(
          it.path == directory & README and LABEL_SHOT in it.content.fencedOut.definitions),
      )

  result.add group(Message.ThemeCurator.said, CURATOR)
  for is_common in [true, false]:
    for domain in DOMAINS:
      if (domain.folder == COMMON) == is_common:
        result.add group(domain.theme, CONTRIBUTOR & "/" & domain.folder)


func addressRepository*(tree: Tree): string =
  ## Read address of page of repository, which root README.md links first; empty where none.
  tree.addressFirst("README.md")


func above*(tree: Tree, directory: string): Above =
  ## Read addresses of pages that stand above project, as its path links them.
  Above(
    repository: tree.addressRepository, domain: tree.addressFirst(directory.parentDir & README))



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


func checkDescribed(directory: string, pages: openArray[Page]): seq[Finding] =
  ## Report project whose first row gives no text that page of its domain can show.
  ##   Row with no text at all is finding of `checkRows`, so only language is read here.
  if pages.len == 0 or pages[0].shows.len == 0 or pages[0].described(directory).len > 0: return
  @[finding(
    pages[0].path, pages[0].line, Check.RowPage,
    "Text of project whose records keep other language stands in English too, in row below its " &
      "first; got none.",
    help = "add row `| `en` | home | `<text>` |`, since pages of repository and of domains are " &
      "in English",
  )]


func checkHomes*(tree: Tree): seq[Finding] =
  ## Report each published page that record of project links and no table names, once for each
  ##   project, and each row that lacks part or repeats page.
  ##   Page of other project passes where its own table names it, and so do pages above projects.
  ##   Address in fenced code is example, so it passes too.
  let
    directories = tree.directoriesProject
    readmes = directories.mapIt(it & README)
    tables = tree.filterIt(it.path in readmes).mapIt(it.content.pages(it.path))
  var known = tables.concat.mapIt(it.address.identity)
  for address in tree.groups.mapIt(it.address) & @[tree.addressRepository]:
    if address.len > 0: known.add address.identity
  for pages in tables: result.add pages.checkRows
  for page in tables.concat:
    if page.picture.len == 0: continue
    if tree.anyIt(it.path == page.path.parentDir / page.picture): continue
    result.add finding(
      page.path, page.line, Check.RowPage,
      "Row of page names picture that stands in its project; got `" & page.picture & "`.",
      help = "write path from folder of `README.md`, as `[home.svg]: pages/pictures/home.svg`",
    )

  for directory in directories:
    result.add checkDescribed(directory, tree.pagesProject(directory))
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



#[ Naming ]#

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


func nameDomain(directory: string): string =
  ## Read name of domain at folder, with capital letter, as `Síncopa` or `Curator`.
  let folder = directory.lastPathPart
  for domain in DOMAINS:
    if domain.folder == folder: return domain.name.capitalize
  folder.capitalize


func nameProject(home: Page): string =
  ## Read name of project as people write it: title of its home page, up to colon.
  home.title.plain.split(": ", maxsplit = 1)[0]


func titleShort(page: Page, project: string): string =
  ## Read title of page without name of project that opens it, since page around it gives that name.
  result = page.title.plain
  for opening in [project & ": ", project & " "]:
    if result.startsWith(opening): return result[opening.len .. ^1]


func titleDomain(directory: string): string =
  ## Name page of domain at folder by its path, i.e. `Delegations › Síncopa`.
  Message.TitleRepository.said & SEPARATOR & directory.nameDomain


func titlePath*(directory: string; pages: openArray[Page]; i: int): string =
  ## Name page `i` of project by its path, i.e. `Delegations › Síncopa › Dance Ontology › Explorer`.
  ##   First page is home of project, so its path ends at project.
  let name = pages[0].nameProject
  result = directory.parentDir.titleDomain & SEPARATOR & name
  if i > 0: result.add SEPARATOR & pages[i].titleShort(name)


func isPath(title: string): bool =
  ## Decide whether title opens as path of page: repository, domain of registry, then any project.
  ##   Path that ends at domain is title of page of that domain.
  let parts = title.split(SEPARATOR)
  parts.len >= 2 and parts[0] == Message.TitleRepository.said and parts.allIt(it.len > 0) and
    parts[1] in DOMAINS.mapIt(it.name.capitalize) & CURATOR.capitalize


func titled(page: string): string =
  ## Read text of `title` element of page, without its escapes; empty where it has none.
  let
    opening = "<title>"
    at = page.find(opening)
    stop = if at < 0: -1 else: page.find("</title>", at)
  if stop < 0: return
  page[at + opening.len ..< stop].strip.multiReplace(
    ("&amp;", "&"), ("&lt;", "<"), ("&gt;", ">"), ("&quot;", "\""), ("&#64;", "@")
  )


func pathIndex*(input: JsonNode): string =
  ## Read path of file that call publishes as page itself; empty where call names none.
  for file in input{"files"}.getElems:
    if file{"as"}.getStr == "index.html": return file{"path"}.getStr
  input{"file_path"}.getStr


func placed(
  tree: Tree, address: string
): tuple[path: string; line: int; title: string; links: seq[string]] =
  ## Read row that names page of address, title that page takes, and pages that its path links.
  ##   Title is empty where no table names page.
  ##   Page of repository links none, and page of domain links that of repository alone.
  ##   Page that person uses as program links none either.
  let (page, repository) = (address.identity, tree.addressRepository)
  if page == repository.identity: return ("README.md", 0, Message.TitleRepository.said, @[])
  for group in tree.groups:
    if group.address.len == 0 or group.address.identity != page: continue
    return (group.directory & README, 0, group.directory.titleDomain, @[repository])
  for directory in tree.directoriesProject:
    let pages = tree.pagesProject(directory)
    for i, row in pages:
      if row.address.identity != page: continue
      var links: seq[string]
      if not row.isProgram:
        links = @[repository, tree.above(directory).domain]
        if i > 0: links.add pages[0].address
      return (row.path, row.line, directory.titlePath(pages, i), links.filterIt(it.len > 0))


func checkPublished*(
  tree: Tree; tool: string; input: JsonNode; page: string
): seq[Finding] =
  ## Report call that publishes page under title other than its path, or page without that path.
  ##   Tool of connector that publishes none passes, since harness sends it here too.
  ##     Case as found: `guide`, which matcher of settings leaves out (#2119).
  ##   `page` is markup that call publishes; empty where it sends none, so its links go unread.
  ##   Page that table names takes its path whole; other one takes any path of right form.
  ##     So page made from film is held too, with no row of its own in repository.
  ##   Call that edits page keeps title unless it gives one.
  ##     Cost: other call that leaves title out is refused, also where page keeps right one, since
  ##       hook cannot read page that is published.
  ##   Links count wherever they stand in markup, so page that hides them passes.
  ##     So program that shows its path passes too, since link to same page can stand in its text.
  ##   Tool of harness itself takes title from page, so `title` element serves there.
  ##     Cost: its form is assumed, and call of it that names no file passes.
  let
    is_connector = tool.startsWith("mcp__")
    given = input{"title"}.getStr
    title = if given.len == 0 and not is_connector: page.titled else: given
    given_address = if input{"slug"} != nil: input{"slug"}.getStr else: input{"url"}.getStr
    address = (given_address.addresses & @[given_address])[0]  # Pasted link can carry tail.
    help = "`nim r koch name-pages <project>` prints title and path of each page of table"
  if is_connector and not TOOLS_PUBLISH.anyIt(tool.endsWith("__" & it)): return
  if tool.endsWith("edit_version") and title.len == 0: return
  if not is_connector and input{"file_path"} == nil: return

  # Hold title first, since list of artifacts shows it alone.
  let (path, line, expected, links) =
    if address.len > 0: tree.placed(address) else: ("", 0, "", @[])
  if (if expected.len > 0: title != expected else: not title.isPath):
    result.add finding(
      path, line, Check.PathPage,
      "Title of published page is its whole path; got `" & title & "`.",
      expected = some(
        if expected.len > 0: expected
        else: [Message.TitleRepository.said, "<Domain>", "<Project>", "<Page>"].join(SEPARATOR)
      ),
      help = "give it as `title`; " & help,
    )
  if page.len == 0: return
  let linked = page.addresses.mapIt(it.identity)
  for link in links:
    if link.identity in linked: continue
    result.add finding(
      path, line, Check.PathPage,
      "Path of page to read stands above its heading as links; got no link to `" & link & "`.",
      help = "give row state `tool` where person uses page as program, which shows no path; " &
        "else " & help,
    )



#[ Rendering ]#

func escaped(text: string): string =
  ## Escape characters that open markup, close attribute or open token of template.
  text.multiReplace(
    ("&", "&amp;"), ("<", "&lt;"), (">", "&gt;"), ("\"", "&quot;"), ("@", "&#64;")
  )


func linkRepository(repository: string): string =
  ## Render link to page of repository, which opens each path.
  "<a href=\"" & repository.escaped & "\" lang=\"en\">" & Message.TitleRepository.said & "</a>"


func bar*(directory: string; pages: openArray[Page]; i: int; above: Above): string =
  ## Render path of page `i` as links, which stand above its heading.
  ##   Domain is text alone where README.md of domain links no page of it.
  ##   Page itself is left out, since heading below names it.
  let domain = directory.parentDir.nameDomain.escaped
  result = "<nav>" & above.repository.linkRepository & SEPARATOR_SHOWN & (
    if above.domain.len == 0: domain
    else: "<a href=\"" & above.domain.escaped & "\">" & domain & "</a>"
  )
  if i > 0:
    result.add SEPARATOR_SHOWN & "<a href=\"" & pages[0].address.escaped & "\">" &
      pages[0].nameProject.escaped & "</a>"
  result.add "</nav>"


func names*(directory: string; pages: openArray[Page]; above: Above): string =
  ## List each page of project by title, then by address and path that stands above its heading.
  ##   Path is empty where root README.md names no page of repository, as `pageProject` has it.
  for i, page in pages:
    result.add directory.titlePath(pages, i) & "\n  " & page.address & "\n  " &
      (if above.repository.len > 0: directory.bar(pages, i, above) else: "") & "\n"


func plate(drawing: string): string =
  ## Render picture of page or of domain, or bare ground where there is none.
  ##   Text for screen reader is empty, since title and text of page stand beside picture.
  ##   File beside page is ground of plate, so missing one shows bare ground and no broken image.
  if drawing.len == 0: "<div class=\"plate\"></div>"
  elif drawing.startsWith(FOLDER_SHOTS):
    "<div class=\"plate\" style=\"background-image: url(" & drawing & ")\"></div>"
  else: "<img class=\"plate\" alt=\"\" width=\"320\" height=\"200\" src=\"" & drawing & "\">"


func tile(page: Page; heading, shows, line: string): string =
  ## Render card of page as one link: picture, heading, what page shows and line under it.
  ##   `heading` and `line` come as markup, and `shows` in language of page around card.
  "<li><a href=\"" & page.address.escaped & "\">" & page.drawing.plate & heading &
    "<p class=\"shows\">" & shows.plain.escaped & "</p>" & line & "</a></li>\n"


func pagesCounted(language: Language, count: int): string =
  ## Say how many pages project has, each language with its own plural.
  ##   Empty for one, since card opens it.
  case language
  of Language.English: (if count == 1: "" else: $count & " pages")


func footer(commit, day: string): string =
  ## Render commit and day that page was built from.
  "<footer>" & commit.escaped & " · <time>" & day.escaped & "</time></footer>"


func filled(language: LanguageRecords; title, search, body: string): string =
  ## Fill page but its font faces.
  TEMPLATE.multiReplace(
    ("@COLOURS_DARK@", STYLES[Theme.Dark]),
    ("@COLOURS_LIGHT@", STYLES[Theme.Light]),
    ("@LANGUAGE@", $language),
    ("@TITLE@", title.escaped),
    ("@SEARCH@", search.escaped),
    ("@BODY@", body),
  )


func pageProject*(
  directory: string; pages: openArray[Page]; above: Above; commit, day: string
): string =
  ## Render home page of project from its rows, first of which is that page itself.
  ##   Bar gives path to it, where root README.md names page of repository.
  let (title, shows) = (pages[0].title.plain, pages[0].shows.plain)
  var body = ""
  if above.repository.len > 0: body.add directory.bar(pages, 0, above) & "\n"
  body.add "<header class=\"plated\"><div><h1>" & title.escaped & "</h1><p class=\"shows\">" &
    shows.escaped & "</p></div>" & pages[0].drawing.plate &
    "</header>\n<main><ul class=\"pages\">\n"
  for page in pages[1 .. ^1]:
    let
      heading = "<h2>" & page.titleShort(pages[0].nameProject).escaped & "</h2>"
      line = "<p class=\"state\">" & page.state.plain.escaped & "</p>"
    body.add page.tile(heading, page.shows, line)
  body.add "</ul></main>\n" & footer(commit, day)
  let search = title & ": " & shows & " " & pages[1 .. ^1].mapIt(it.title.plain).join(", ") & "."
  directory.language.filled(directory.titlePath(pages, 0), search, body)


func linkProject(address, directory: string): string =
  ## Render name of project as link.
  ##   Name belongs to no language, so page asks that nobody translates it.
  "<a href=\"" & address.escaped & "\" translate=\"no\">" & directory.lastPathPart & "</a>"


func quieted(group: Group): string =
  ## Render line of projects with no page, each with link to its folder; empty where none is.
  ##   Domain with no project says so there.
  if group.homes.len + group.quiet.len == 0:
    return "<p class=\"quiet\">" & Message.Empty.said & "</p>"
  if group.quiet.len == 0: return
  let links = group.quiet.mapIt(linkProject(FOLDERS & it, it))
  "<p class=\"quiet\">" & Message.Quiet.said & ": " & links.join(", ") & "</p>"


func card(home: Home): string =
  ## Render card of project on page of its domain, by its screenshot where it publishes one.
  let
    name = home.directory.lastPathPart
    counted = LANGUAGE_PAGE.pagesCounted(home.count)
    line = if counted.len == 0: "" else: "<p class=\"figure\">" & counted & "</p>"
  var page = home.page
  if home.has_shot: page.drawing = FOLDER_SHOTS & name & ".png"
  page.tile("<h2 translate=\"no\">" & name & "</h2>", page.described(home.directory), line)


func pageDomain*(group: Group; repository, commit, day: string): string =
  ## Render page of domain: its picture, then one card for each of its projects with page.
  let name = group.directory.nameDomain
  var body = ""
  if repository.len > 0: body.add "<nav>" & repository.linkRepository & "</nav>\n"
  body.add "<header class=\"plated\"><div><h1>" & name.escaped & "</h1><p>" & group.theme.escaped &
    "</p></div>" & group.drawing.plate & "</header>\n<main><ul class=\"cards\">\n" &
    group.homes.map(card).join & "</ul>" & group.quieted & "</main>\n" & footer(commit, day)
  let names = group.homes.mapIt(it.directory.lastPathPart).join(", ")
  LanguageRecords.English.filled(
    group.directory.titleDomain, name & ": " & group.theme & " " & names & ".", body
  )


func row(group: Group): string =
  ## Render row of domain: its picture, then its name and list of its projects.
  ##   Picture and name open page of domain, where README.md of domain names one.
  ##     Keyboard and screen reader skip picture, since name beside it opens same page.
  let name = group.directory.nameDomain.escaped
  var (plate, heading) = (group.drawing.plate, name)
  if group.address.len > 0:
    let opening = "<a href=\"" & group.address.escaped & "\""
    plate = opening & " aria-hidden=\"true\" tabindex=\"-1\">" & plate & "</a>"
    heading = opening & ">" & name & "</a>"
  var listed = ""
  for home in group.homes:
    listed.add "<li>" & linkProject(home.page.address, home.directory) & "<span class=\"shows\">" &
      home.page.described(home.directory).plain.escaped & "</span></li>\n"
  if listed.len > 0: listed = "<ul class=\"names\">\n" & listed & "</ul>"
  "<section>" & plate & "<div><h2>" & heading & "</h2><p>" & group.theme.escaped & "</p>\n" &
    listed & group.quieted & "</div></section>\n"


func pageRepository*(groups: openArray[Group]; commit, day: string): string =
  ## Render page of repository: one row for each domain.
  var
    body = "<header><h1>" & Message.TitleRepository.said & "</h1><p>" &
      Message.IntroductionRepository.said & "</p></header>\n<main>\n"
    names: seq[string]
  for group in groups:
    body.add group.row
    names.add group.homes.mapIt(it.directory.lastPathPart)
  body.add "</main>\n" & footer(commit, day)
  LanguageRecords.English.filled(
    Message.TitleRepository.said,
    Message.TitleRepository.said & ": " & Message.IntroductionRepository.said & " " &
      names.join(", ") & ".",
    body,
  )


func checkCovered*(pages: openArray[Page], held: IntSet): seq[Finding] =
  ## Report each character of rows that font faces of page lack, once.
  var said: seq[Rune]
  for page in pages:
    for text in [page.title, page.state, page.shows, page.shows_english]:
      for rune in text.plain.runes:
        if int(rune) in held or rune in said: continue
        said.add rune
        result.add finding(
          page.path, page.line, Check.CoverageFont,
          "Font face of home page draws each character of its table; got `" & $rune & "`, " &
            int(rune).toNotation & ".",
          help = "write it another way in table of pages",
        )


proc drawn(path: string): string =
  ## Read picture at path into address of `img`; empty where no page shows its kind, or it lacks.
  if not path.fileExists: return
  let kind = LUT_KIND_BY_EXTENSION.getOrDefault(path.splitFile.ext)
  if kind.len > 0: result = "data:" & kind & ";base64," & path.readFile.encode


proc drawn(page: Page, root: string): Page =
  ## Read picture of page into address of `img`; empty where row names none, or file is missing.
  result = page
  if page.picture.len > 0:
    result.drawing = drawn(root / page.path.parentDir / page.picture)


func fillFirst(drawing: string): string =
  ## Read colour that fills first rectangle of drawing, i.e. its ground; empty where none is.
  ##   `drawing` is address of `img`, which holds file as data.
  let
    markup = drawing[drawing.find(',')+1 .. ^1].decode
    at = markup.find("<rect")
    stop = markup.find('>', max(at, 0))
  if at < 0 or stop < 0: return
  const opening = " fill=\""
  let fill = markup.find(opening, at, stop)
  if fill >= 0: result = markup[fill + opening.len ..< stop].split('"')[0]


func checkDrawing(drawing, picture, folder, path: string, line: int): seq[Finding] =
  ## Report picture that no page can show, or whose ground is not that of its domain, in `folder`.
  ##   `drawing` is address of `img` that picture was read into, and `path` and `line` hold row.
  let ground = folder.ground
  if drawing.len == 0:
    result.add finding(
      path, line, Check.RowPage,
      "Picture of page is file of kind that page can show; got `" & picture & "`.",
      help = "write path from folder of file that holds row, to file in `.svg`",
    )
    return
  let fill = if picture.endsWith(".svg"): drawing.fillFirst else: ground
  if fill.toLowerAscii != ground:
    result.add finding(
      path, line, Check.RowPage,
      "First rectangle of picture is ground of its domain, `" & ground & "`; got `" & fill &
        "` in `" & picture & "`.",
      help = "take five colours of `" & folder & "` from table in GUIDE.md, How to build home " &
        "pages",
    )


func pathDrawing(directory: string): string =
  ## Name picture of domain at folder.
  FOLDER_DRAWINGS & directory.lastPathPart & ".svg"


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
  ## Write home page of project, page of domain, or that of repository where directory is empty.
  ##   `extra` gives rows of second file, after those of table.
  ##   Path is empty where finding stands, since page then lacks part.
  var groups = tree.groups.filterIt(directory.len == 0 or it.directory == directory)
  let  # Folder of domain gives group, and that of project gives none.
    is_domain = directory.len > 0 and groups.len > 0
    is_project = directory.len > 0 and groups.len == 0
  for group in groups.mitems:
    group.drawing = drawn(root / group.directory.pathDrawing)
    if not is_domain: continue  # Page of repository shows no picture of project.
    for home in group.homes.mitems:
      if not home.has_shot: home.page = home.page.drawn(root)
  let
    own = tree.pagesProject(directory)
    shown =
      if not is_project: groups.mapIt(it.homes.mapIt(it.page)).concat
      else: own.mapIt(it.drawn(root)) & extra.mapIt(it.drawn(""))
    pictured =
      if is_project: shown
      elif is_domain: groups.mapIt(it.homes.filterIt(not it.has_shot).mapIt(it.page)).concat
      else: @[]

  # Refuse page that would hold no card.
  if shown.len == 0:
    return ("", @[finding(
      directory & README, 0, Check.TablePages, "Home page takes its cards from table of pages.",
      help = "write row of home page first, then one row for each other page",
    )])
  if is_project and shown.len == 1:
    return ("", @[finding(
      directory & README, shown[0].line, Check.TablePages,
      "Home page links each other page of project; got one row, whose page is its home.",
      help = "build none, until project publishes second page",
    )])

  # Refuse row that page would show with hole, with letter of other font face or on other ground.
  var faces: seq[string]
  for file in FACES:
    let path = serve(file)
    if path.len == 0: return ("", @[finding(
      "curator/overseer/src/assets.nim", 0, Check.FetchAsset,
      "Font face of home page could not be fetched; got `" & file & "`.",
    )])
    faces.add path
  result.found = shown.checkCovered(faces.held)
  for group in groups:
    for home in group.homes: result.found.add checkDescribed(home.directory, [home.page])
    let path = group.directory.pathDrawing
    if group.drawing.len > 0:
      result.found.add checkDrawing(group.drawing, path, group.directory.lastPathPart, path, 0)
      continue
    result.found.add finding(
      path, 0, Check.RowPage, "Each domain has picture; got none at `" & path & "`.",
      help = "draw one by GUIDE.md, How to build home pages",
    )
  for page in pictured:
    if page.picture.len == 0: continue  # Card of row that names none shows bare ground.
    let folder = (if is_project: directory else: page.path.parentDir).parentDir.lastPathPart
    result.found.add checkDrawing(page.drawing, page.picture, folder, page.path, page.line)
  if is_project: result.found.add shown.checkRows
  if result.found.len > 0: return

  # Write page only now, so refused one leaves last page as it was.
  let page =
    if directory.len == 0: groups.pageRepository(commit, day)
    elif is_project: directory.pageProject(shown, tree.above(directory), commit, day)
    else: groups[0].pageDomain(tree.addressRepository, commit, day)
  result.path = root / (
    if is_project: directory / PATH_HOME
    else: FOLDER_BUILD & (if directory.len == 0: NAME_REPOSITORY else: directory.lastPathPart) &
      ".html"
  )
  createDir(result.path.parentDir)
  writeFile(result.path, page.embedded(serve))
