## Read each module Nim source names, and each file it reads as it compiles.
##   Hold each import by path inside its project, and each build script clear of package (D1 of
##       #927).
##   Reader is one.
##     `plan.nim` reads importers of each folder and file from it (`importersByPath`).
##     Both checks here read same modules.
##     So plan and checks never disagree on what source names.
##   Statement opens its line, past `when` guard on that line, with `import`, `include` or `from`.
##     It runs on while bracket stays open, line ends in comma, or keyword stands alone.
##   Module is each word between commas, or prefix before bracket joined to each member.
##     Quotes, pragma, `as` alias and names after `except` drop.
##     First word alone names module of `from`.
##   Text after `#` is comment, and line opening inside long string is data.
##   Path resolves against folder of source, as compiler tries it before any search path.
##     Bare name resolves there too, so it stays inside project unless `..` stands in it.
##   File is literal that opens call of `staticRead`, and resolves so too (`filesRead`).
##
##   Import by path that leaves its project is finding at its line, naming project it reaches:
##     that project is package that `atlas.lock` pins (CONTRIBUTOR.md, Dependencies). Importer
##     by path compiles whatever checkout holds, and move of either folder breaks it. Path into
##     clone under `dependencies/` stays inside its own project, so it passes.
##     Path to file of no project names that path, as `koch.nim` at root is part of no package.
##   Curator project imports contributor project outside `common` in suites alone (#2153).
##     Its program then never waits on project that curates nothing.
##     Suite may, since test of shown words runs parser of their language.
##   Checker is one exception.
##     Root `koch.nim`, overseer, knoller, crier, bouncer, knower and tallier build as one program
##         from each checkout.
##     So each of them reaches by path what `LUT_REACHES_BY_PROJECT` gives it.
##     Its `PATH_PROBES` alone reaches one module more, mark of probes (`MODULE_PROBES`).
##       So `src/` of crier, of bouncer and of tallier builds from its own folder.
##     Import from them into any other project is finding, as any other.
##   Search path of `nim.cfg`, or of `<module>.nim.cfg`, that leaves its project is same finding.
##     Bare name then compiles what that folder holds, as import by path does.
##
##   Build script compiles before any restore.
##     `koch list-packages` runs its `system` subcommand before runner restores `dependencies/`
##         (#934).
##   So each import of build script is followed through modules of its own project.
##     First package it reaches is finding at line of build script that leads there.
##     Finding names package and module that names it.
##     Module opening `std/` is standard library, as STYLE.md §5 writes it.
##     Module of project is Nim file tree holds inside project, resolved from folder of module
##         naming it.
##     Rest is package:
##       Name folder lacks, which compiler finds on search path of `nim.cfg`.
##       `pkg/` name.
##       Path to file tree lacks, as clone under `dependencies/` or file of `build/`.
##     Module of other project reached by path is read no further: check of paths reports it.
##
##   Rejected: tokens of knoller for reader.
##     They took 1.5 s over each Nim file of tree, built as koch builds, measured 2026-11-15.
##     Against that, check of paths by line took 0.18 s, measured 2026-11-15.
##       Line opening with no keyword and no guard leaves before any split, which cut that check
##           from 0.45 s.
##   Cost: block comment, and `"""` inside one-line string, mislead reader; path macro builds
##     names nothing.
##   Cost: standard module written without `std/` reads as package, as knoller ranks it
##       (`rankImport`).
##     Each build script of tree writes `std/`, read 2026-11-15.
##   Cost: some forms of search path are unread; none stands in tree, read 2026-12-22:
##       Path that opens with `$` or `/`.
##       Second option on one line.
##     Line inside `#[ … ]#` of `nim.cfg` is read, though compiler skips it.
##       So is line inside `@if`, whatever its condition gives.
##     NimScript and nimble files are unread, as plan reads modules alone.
##   Cost: import that stays in its project passes, though install of `src/` alone lacks its file.
##   Cost: import of package that no nimble file requires is no finding here.
##     Compile fails on it where build reaches that line, as runner installs what lock pins alone.

{.experimental: "strictFuncs".}

import std/[algorithm, options, sequtils, sets, strformat, strutils, sugar, tables]
import ../../knoller/src/knoller
import ./[domains, findings, layout, projects, toolchain]


type Import* = object  ## Define one module statement of Nim source names, and line naming it.
  line*: int  ## Locate path of module by one-based line: that of prefix, for member of bracket.
  target*: string  ## Name module as written, as `../src/x`, `std/os` or `knoller`; quotes dropped.


const  #  Spell what reader of imports matches, and list what each project of checker reaches.
  KEYWORDS_IMPORT = ["import", "include", "from"]
    ## List words opening statement that names modules.
  PREFIX_STANDARD = "std/"
    ## Spell opening of module of standard library, as STYLE.md §5 writes it.
  STRING_LONG = "\"\"\""  ## Spell delimiter of string spanning lines.
  MARKS_ALONE = {',', '[', ']'}  ## List characters of statement that stand as words of their own.
  CALL_READ = "staticRead"  ## Name call that reads file as source compiles.
  OPERATORS_PATH = {'&', '/', '%'}  ## List operators that join literal to rest of its path.
  LETTERS_OPENING = {'f', 'i', 'w'}  ## List first letters of each keyword and of `when` guard.
  FILE_CONFIG = "nim.cfg"
    ## Name file whose search paths compiler reads in folder above source.
    ##   `<module>.nim.cfg` beside main module closes so too.
  OPTIONS_PATH = ["p", "path"]
    ## List names of option that adds search path, as `normalize` writes them.
  FOLDER_COMMON = CONTRIBUTOR & "/" & COMMON  ## Name folder whose projects each project may import.
  MODULE_PROBES = DIRECTORY_TALLIER & "/src/tallier/probes"
    ## Locate mark that probes of each project put on its routines.
  LUT_REACHES_BY_PROJECT = {
    DIRECTORY_OVERSEER: @[
      DIRECTORY_CRIER & "/src/crier",
      DIRECTORY_KNOLLER & "/",
      DIRECTORY_KNOWER & "/",
      DIRECTORY_TALLIER & "/src/tallier/guards",
    ],
    DIRECTORY_KNOLLER: @[DIRECTORY_CRIER & "/src/crier"],
    DIRECTORY_CRIER: @[],
    DIRECTORY_BOUNCER: @[],
    DIRECTORY_TALLIER: @[],
    DIRECTORY_KNOWER: @[DIRECTORY_BOUNCER & "/src/bouncer", DIRECTORY_OVERSEER & "/"],
  }.toTable
    ## Give what each project of checker reaches by path, since they build with `koch.nim` as one
    ##     program from each checkout (D1 of #927).
    ##   Path closing with `/` gives each module under it, and any other path gives that module.
    ##     So umbrella alone of crier and of bouncer is reached (Article I.6).

static:  # Each project of checker has its row, so one that joins them states what it reaches.
  for project in @[DIRECTORY_OVERSEER] & @PROJECTS_IMPORTED:
    doAssert project in LUT_REACHES_BY_PROJECT,
      &"Project of checker lacks its reaches; got `{project}`."
  doAssert LUT_REACHES_BY_PROJECT.len == PROJECTS_IMPORTED.len + 1,
    &"Table of reaches names projects of checker alone; got `{LUT_REACHES_BY_PROJECT.len}` rows."


func wordsLine(text: string, line: int): seq[(string, int)] =
  ## Split text of statement on one line into words, each with that line.
  ##   `,`, `[` and `]` stand alone.
  ##   Quoted text is one word without its quotes, and pragma drops.
  var at = 0
  while at < text.len:
    if text[at] in Whitespace: inc at
    elif text[at] in MARKS_ALONE:
      result.add ($text[at], line)
      inc at
    elif text[at] == '"':
      let
        close = text.find('"', at + 1)
        stop = if close < 0: text.len else: close
      result.add (text[at + 1 ..< stop], line)
      at = stop + 1
    elif text.continuesWith("{.", at):
      let close = text.find(".}", at + 2)
      at = if close < 0: text.len else: close + 2
    else:
      var stop = at
      while stop < text.len and text[stop] notin Whitespace + MARKS_ALONE + {'"'} and
          not text.continuesWith("{.", stop):
        inc stop
      result.add (text[at ..< stop], line)
      at = stop


func modules(keyword: string, words: openArray[(string, int)]): seq[Import] =
  ## Read each module statement names from its words.
  ##   Of `from`, first word alone.
  ##   Else each word between commas, or prefix before bracket joined to each member, up to
  ##       `except`.
  if keyword == "from":
    if words.len > 0: result.add Import(line: words[0][1], target: words[0][0])
    return
  var
    prefix = ("", 0)  # Path before bracket open, with its line.
    is_inside = false  # Bracket stands open.
    is_wanted = true  # Next word names module: after keyword, comma or open bracket.
  for k in 0 ..< words.len:
    let (word, line) = words[k]
    case word
    of "[": (is_inside, is_wanted) = (true, true)
    of "]": (is_inside, is_wanted) = (false, false)
    of ",": is_wanted = true
    of "except":
      if not is_inside: return
    else:
      if not is_wanted: continue
      is_wanted = false
      if is_inside: result.add Import(line: prefix[1], target: prefix[0] & word)
      elif k + 1 < words.len and words[k + 1][0] == "[": prefix = (word, line)
      else: result.add Import(line: line, target: word)


func imports*(source: string): seq[Import] =
  ## Read each module `import`, `include` or `from` of Nim source names, in order.
  ##   Each comes with line holding its path.
  var
    keyword = ""  # Keyword of statement still open; empty where none is.
    words: seq[(string, int)]  # Words of that statement, each with its line.
    depth = 0  # Brackets that statement holds open.
    is_string = false  # Next line opens inside long string.
    line = 0
  for text in source.splitLines:
    inc line
    let is_data = is_string
    if '"' in text and text.count(STRING_LONG) mod 2 == 1: is_string = not is_string
    if is_data: continue
    if keyword.len == 0:
      # Line opening with no keyword and no guard leaves before any split, as most lines do.
      var lead = 0
      while lead < text.len and text[lead] in Whitespace: inc lead
      if lead == text.len or text[lead] notin LETTERS_OPENING: continue
    var s = text.split('#')[0].strip
    if keyword.len == 0:
      if s.startsWith("when ") and ':' in s: s = s[s.find(':') + 1 .. ^1].strip
      let first = s.split(Whitespace)[0]
      if first notin KEYWORDS_IMPORT: continue
      (keyword, words, depth) = (first, newSeq[(string, int)](), 0)
      s = s[first.len .. ^1].strip
    words.add wordsLine(s, line)
    depth += s.count('[') - s.count(']')
    if depth > 0 or s.endsWith(",") or words.len == 0: continue
    result.add modules(keyword, words)
    keyword = ""


func filesRead*(source: string): seq[string] =
  ## Read path of each file that call of `staticRead` names by literal, in order, as written.
  ##   Literal stands after bracket or space, on same line or next one.
  ##     So quote right after word closes string that holds word, and opens no literal.
  ##     Operator after it makes it first part of path that expression builds, which names nothing.
  ##   Cost: path that expression builds selects no reader.
  ##     Call inside comment or long string counts, so plan can select one project too many.
  var at = source.find(CALL_READ)
  while at >= 0:
    let opening = at + CALL_READ.len
    at = opening
    while at < source.len and source[at] in Whitespace + {'('}: inc at
    if at > opening and at < source.len and source[at] == '"':
      let close = source.find({'"', '\n'}, at + 1)
      if close >= 0 and source[close] == '"':
        var after = close + 1
        while after < source.len and source[after] in Whitespace: inc after
        if after == source.len or source[after] notin OPERATORS_PATH:
          result.add source[at + 1 ..< close]
    at = source.find(CALL_READ, at)


func resolve*(folder, target: string): string =
  ## Resolve module path against folder holding source, repository-relative.
  ##   Compiler tries it so before any search path.
  ##   Empty where path climbs past root.
  var parts = if folder.len == 0: newSeq[string]() else: folder.split('/')
  for part in target.split('/'):
    if part == "..":
      if parts.len == 0: return ""
      parts.setLen(parts.len - 1)
    elif part.len > 0 and part != ".": parts.add part
  parts.join("/")


func folderHolding(path: string): string =
  ## Read folder holding path; empty at root.
  let cut = path.rfind('/')
  if cut < 0: "" else: path[0 ..< cut]


func isReached(importer, source, path: string): bool =
  ## Decide whether source of project of checker reaches module by path.
  ##   Table of reaches gives what each source of project reaches, and probes reach their mark too.
  ##   Path may close with extension of module, as compiler takes both.
  if importer notin LUT_REACHES_BY_PROJECT: return
  let module = path.dup(removeSuffix(EXTENSIONS[Dialect.Module]))
  if module == MODULE_PROBES: return source == importer & "/" & PATH_PROBES
  for reach in LUT_REACHES_BY_PROJECT[importer]:
    if module == reach or (reach.endsWith("/") and module.startsWith(reach)): return true


func isConfiguration*(path: string): bool =
  ## Decide whether compiler reads search paths from file at path.
  ##   I.e. `nim.cfg` of folder above source, or `<module>.nim.cfg` beside main module.
  path.endsWith("/" & FILE_CONFIG) or path.endsWith("." & FILE_CONFIG)


func searches*(config: string): seq[Import] =
  ## Read each search path of text of `nim.cfg`, with its line, quotes dropped.
  ##   Line is option: dashes or none, name in any case and with any `_`, `:` or `=`, then path.
  ##     Spaces stand around either mark, and `r` before quote.
  var line = 0
  for text in config.splitLines:
    inc line
    let
      cut = text.find({':', '='})
      name = text[0 ..< max(cut, 0)].strip(chars = {' ', '\t', '-'})
    if name.normalize notin OPTIONS_PATH: continue
    var target = text[cut + 1 .. ^1].strip
    if target.startsWith("r\""): target = target[1 .. ^1]
    result.add Import(line: line, target: target.strip(chars = {'"'}))


func checkImportsProject*(tree: Tree): seq[Finding] =
  ## Report each line of project whose path leaves it.
  ##   Line is import of Nim source, or search path of `nim.cfg`.
  ##   Finding names other project path reaches, else path itself where it reaches none.
  ##   Report it once for each project it reaches.
  ##   Import that table of reaches gives project of checker stands.
  for e in tree:
    let is_config = e.path.isConfiguration
    if not is_config and not e.path.endsWith(EXTENSIONS[Dialect.Module]): continue
    let importer = e.path.split('/').directoryProject
    if importer.len == 0: continue
    var named: seq[(int, string)]  # Line and project of each finding of file.
    for one in (if is_config: e.content.searches else: e.content.imports):
      if one.target.len == 0 or one.target[0] in {'$', '/'}: continue
      let path = resolve(e.path.folderHolding, one.target) & "/"  # It may end at folder of project.
      if path.startsWith(importer & "/"): continue
      if not is_config and isReached(importer, e.path, path[0 ..< ^1]): continue
      let
        imported = path.split('/').directoryProject
        got = (if imported.len > 0: imported else: one.target)
      if (one.line, got) in named: continue
      named.add (one.line, got)
      result.add finding(
        e.path,
        one.line,
        Check.ImportProject,
        "Path of import or of `" & FILE_CONFIG & "` stays inside its project (CONTRIBUTOR.md, " &
          "Dependencies); got `" & got & "`.",
        help =
          if importer in LUT_REACHES_BY_PROJECT:
            "reach only what `LUT_REACHES_BY_PROJECT` of `imports.nim` gives this project"
          else:
            "require it as package that `atlas.lock` pins",
      )


func checkImportsCurator*(tree: Tree): seq[Finding] =
  ## Report each import of curator project that names contributor project outside `common`.
  ##   Suite stands, since test of shown words runs parser of their language (Article XIII.10).
  ##     Reading holds that reason, and check holds folder alone.
  ##   Import names project by its package, as `ricysoho/prose`, or by path into clone of it.
  ##   Cost: module of project itself that has name of such package is finding too.
  let
    projects = tree.directoriesProject.filterIt(
      it.startsWith(CONTRIBUTOR & "/") and not it.startsWith(FOLDER_COMMON & "/"))
    names = projects.mapIt(it.nameProject)
  for e in tree:
    if not e.path.endsWith(EXTENSIONS[Dialect.Module]): continue
    let importer = e.path.split('/').directoryProject
    if not importer.startsWith(CURATOR & "/"): continue
    if e.path.startsWith(importer & "/" & DIRECTORY_TESTS & "/"): continue
    for one in e.content.imports:
      let
        target = one.target.strip(chars = {'"'})
        words = target.split('/').filterIt(it != "pkg")
        named = projects.filterIt(("/" & it & "/") in "/" & target & "/")
        got =
          if named.len > 0: named[0]
          elif words.len > 0 and words[0] in names: projects[names.find(words[0])]
          else: ""
      if got.len == 0: continue
      result.add finding(
        e.path,
        one.line,
        Check.ImportCurator,
        "Curator project imports contributor project outside `" & FOLDER_COMMON &
          "` in suites alone (GUIDE.md, How to add a dependency); got `" & got & "`.",
        help = "move import into suite, or take code from project of `" & FOLDER_COMMON & "`",
      )


func checkImportsScript*(tree: Tree): seq[Finding] =
  ## Report each import of build script of project that reaches package.
  ##   It reaches package itself, or through modules of its project.
  ##   Finding stands at line of build script that leads there.

  func reached(
    modules: Table[string, string]; directory, script: string; first: Import
  ): Option[(string, string)] =
    ## Follow import through modules of project, depth first in order source names them.
    ##   Read first package reached, and path of module naming it inside project.
    ##   None where none is.
    var
      stack = @[(script, first)]
      seen: HashSet[string]
    while stack.len > 0:
      let (path, one) = stack.pop
      if one.target.startsWith(PREFIX_STANDARD): continue
      var module = resolve(path.folderHolding, one.target)
      if not module.endsWith(EXTENSIONS[Dialect.Module]): module.add EXTENSIONS[Dialect.Module]
      if module notin modules: return some((one.target, path[directory.len + 1 .. ^1]))
      if not module.startsWith(directory & "/") or module in seen: continue
      seen.incl module
      for next in modules[module].imports.reversed: stack.add (module, next)

  var modules: Table[string, string]  # Text of each Nim source of tree, by path.
  for e in tree:
    if e.path.endsWith(EXTENSIONS[Dialect.Module]): modules[e.path] = e.content
  for directory in tree.directoriesProject:
    let script = directory & "/" & FILE_SCRIPT
    if script notin modules: continue
    for one in modules[script].imports:
      let found = reached(modules, directory, script, one)
      if found.isNone: continue
      result.add finding(
        script,
        one.line,
        Check.ImportScript,
        "Build script imports no package, itself or through module of its project, since `koch " &
          "list-packages` runs it before any restore (CONTRIBUTOR.md, Dependencies); got `" &
          found.get[0] & "` in `" & found.get[1] & "`.",
      )
