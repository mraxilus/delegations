## Read each module Nim source names.
##   Hold each import by path inside its project, and each driver clear of package (D1 of #927).
##   Reader is one.
##     `plan.nim` reads importers of each folder from it (`importersByFolder`).
##     Both checks here read same modules.
##     So plan and checks never disagree on what source names.
##   Statement opens its line, past `when` guard on that line, with `import`, `include` or `from`.
##     It runs on while bracket stays open, line ends in comma, or keyword stands alone.
##   Module is each word between commas, or prefix before bracket joined to each member.
##     Quotes, pragma, `as` alias and names after `except` drop.
##     First word alone names module of `from`.
##   Text after `#` is comment, and line opening inside long string is data.
##   Path resolves against folder of source, as compiler tries it before any search path. Bare
##     name resolves there too, so only path opening `./` or `../` leaves its folder.
##
##   Import by path from one project into other is finding at its line, naming project it reaches:
##     that project is package that `atlas.lock` pins (CONTRIBUTOR.md, Dependencies). Importer
##     by path compiles whatever checkout holds, and move of either folder breaks it. Path into
##     clone under `dependencies/` stays inside its own project, so it passes.
##   Checker is one exception.
##     Root `koch.nim`, audit, knoller, crier, bouncer and knower build as one program from each
##         checkout.
##     So each of them reaches by path what `LUT_REACHES_BY_PROJECT` gives it, and nothing else.
##     Crier and bouncer reach no sibling, so each builds from its own folder.
##     Import from them into any other project is finding, as any other.
##   Search path of `nim.cfg` that leads into other project is same finding.
##     Bare name then compiles what that folder holds, as import by path does.
##
##   Driver compiles before any restore.
##     `koch list-packages` runs its `system` verb before runner restores `dependencies/` (#934).
##   So each import of driver is followed through modules of its own project.
##     First package it reaches is finding at line of driver that leads there.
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
##     Each driver of tree writes `std/`, read 2026-11-15.
##   Cost: `path=` of `nim.cfg`, its `$` paths and its absolute paths are unread; none stands in
##       tree, read 2026-12-22.
##     NimScript and nimble files are unread, as plan reads modules alone.
##   Cost: import of package that no nimble file requires is no finding here.
##     Compile fails on it, since runner installs what `atlas.lock` pins alone.

{.experimental: "strictFuncs".}

import std/[algorithm, options, sets, strutils, tables]
import ../../knoller/src/knoller
import ./[findings, layout, projects, toolchain]


type Import* = object  ## Define one module statement of Nim source names, and line naming it.
  line*: int  ## Locate path of module by one-based line: that of prefix, for member of bracket.
  target*: string  ## Name module as written, as `../src/x`, `std/os` or `knoller`; quotes dropped.


const  #  TODO: Document.
  KEYWORDS_IMPORT = ["import", "include", "from"]
    ## List words opening statement that names modules.
  PREFIX_STANDARD = "std/"
    ## Spell opening of module of standard library, as STYLE.md §5 writes it.
  STRING_LONG = "\"\"\""  ## Spell delimiter of string spanning lines.
  MARKS_ALONE = {',', '[', ']'}  ## List characters of statement that stand as words of their own.
  LETTERS_OPENING = {'f', 'i', 'w'}  ## List first letters of each keyword and of `when` guard.
  FILE_CONFIG = "nim.cfg"  ## Name file whose search paths compiler reads in folder above source.
  OPTION_PATH = "--path:"  ## Spell opening of line of `nim.cfg` that adds search path.
  LUT_REACHES_BY_PROJECT* = {
    DIRECTORY_DRIVER: @[
      DIRECTORY_CRIER & "/src/crier", DIRECTORY_KNOLLER & "/", DIRECTORY_KNOWER & "/"
    ],
    DIRECTORY_KNOLLER: @[DIRECTORY_CRIER & "/src/crier"],
    DIRECTORY_CRIER: @[],
    DIRECTORY_BOUNCER: @[],
    DIRECTORY_KNOWER: @[DIRECTORY_BOUNCER & "/src/bouncer", DIRECTORY_DRIVER & "/"],
  }.toTable
    ## Give what each project of checker reaches by path, since they build with `koch.nim` as one
    ##     program from each checkout (D1 of #927).
    ##   Path closing with `/` gives each module under it, and any other path gives that module.
    ##     So umbrella alone of crier and of bouncer is reached (Article I.6).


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


func isRelative*(target: string): bool =
  ## Decide whether module path leaves folder of source by its own text: it opens `./` or `../`.
  target.startsWith("./") or target.startsWith("../")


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


func isReached(importer, path: string): bool =
  ## Decide whether project of checker reaches module by path, as table of reaches gives it.
  for reach in LUT_REACHES_BY_PROJECT.getOrDefault(importer):
    if path == reach or (reach.endsWith("/") and path.startsWith(reach)): return true


func searches(config: string): seq[Import] =
  ## Read each search path of text of `nim.cfg`, with its line, quotes dropped.
  var line = 0
  for text in config.splitLines:
    inc line
    let s = text.strip
    if s.startsWith(OPTION_PATH):
      result.add Import(line: line, target: s[OPTION_PATH.len .. ^1].strip(chars = {'"'}))


func checkImportsProject*(tree: Tree): seq[Finding] =
  ## Report each line of project whose path reaches into other project.
  ##   Line is import of Nim source, or search path of `nim.cfg`.
  ##   Report it once for each project it reaches.
  ##   Import that table of reaches gives project of checker stands.
  for e in tree:
    let is_config = e.path.endsWith("/" & FILE_CONFIG)
    if not is_config and not e.path.endsWith(EXTENSIONS[Dialect.Module]): continue
    let importer = e.path.split('/').directoryProject
    if importer.len == 0: continue
    var named: seq[(int, string)]  # Line and project of each finding of file.
    for one in (if is_config: e.content.searches else: e.content.imports):
      if not one.target.isRelative: continue
      let path = resolve(e.path.folderHolding, one.target)
      if path.len == 0: continue
      let imported = (path & "/").split('/').directoryProject  # Path may end at folder of project.
      if imported.len == 0 or imported == importer or (one.line, imported) in named: continue
      if not is_config and isReached(importer, path): continue
      named.add (one.line, imported)
      result.add finding(
        e.path,
        one.line,
        Check.ImportProject,
        "Import by path reaches into other project (CONTRIBUTOR.md, Dependencies); got `" &
          imported & "`.",
        help =
          if importer in LUT_REACHES_BY_PROJECT:
            "reach only what `LUT_REACHES_BY_PROJECT` of `imports.nim` gives this project"
          else:
            "require it as package that `atlas.lock` pins",
      )


func checkImportsDriver*(tree: Tree): seq[Finding] =
  ## Report each import of driver of project that reaches package.
  ##   It reaches package itself, or through modules of its project.
  ##   Finding stands at line of driver that leads there.

  func reached(
    modules: Table[string, string]; directory, driver: string; first: Import
  ): Option[(string, string)] =
    ## Follow import through modules of project, depth first in order source names them.
    ##   Read first package reached, and path of module naming it inside project.
    ##   None where none is.
    var
      stack = @[(driver, first)]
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
    let driver = directory & "/" & FILE_DRIVER
    if driver notin modules: continue
    for one in modules[driver].imports:
      let found = reached(modules, directory, driver, one)
      if found.isNone: continue
      result.add finding(
        driver,
        one.line,
        Check.ImportDriver,
        "Driver imports no package, itself or through module of its project, since `koch " &
          "list-packages` runs it before any restore (CONTRIBUTOR.md, Dependencies); got `" &
          found.get[0] & "` in `" & found.get[1] & "`.",
      )
