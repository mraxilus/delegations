## Name each routine that project imports from other one and that none of its probes reaches.
##   Count of importer protects only what its probes run, so routine that none reaches can slow
##       down with no finding (#2310).
##   Compiler tells both halves, since name alone says little.
##     Field, local and routine of standard library can each share name of imported routine.
##       By name, 5 routines of `rickuhi` read as unreached, and none of them was (2027-01-01).
##     Use: copy of each imported project marks its routines deprecated, and `nim check` warns
##         at each place that names one.
##     Reach: probes are compiled to C, and each function there names those that it calls.
##       Function that marked probe reaches gives lines of source that it came from.
##         So template and iterator count too, though each leaves no function of its own.
##     Routine is reached where such line stands in it, or in routine that uses it.
##       Compiler warns of no use inside imported project, so first way finds those.
##   Line `Unprobed: toPlace, word: <reason>` in comment of `tests/probes.nim` explains routines
##       that it names.
##     Most imported routines cost nothing that anybody waits for, and probe of each would be noise.
##     Cost: line stays once routine is reached or gone, since nothing asks for it back.
##   Tallier is left out, since instrument runs only where somebody measures (Article VII.4).
##   Project of checker is left out, since it reaches its siblings by path (`imports.nim`).
##     Plan counts its probes with each change of those already.
##   Cost: name stands for each routine of that name, so one that probe reaches hides overload, and
##       routine of other project too.
##   Cost: generic routine of importer that nothing builds tells no use.
##   Cost: reach is that of code and not of one run, so branch that probe never takes counts.
##   Cost: module that stops compiler early, as one that asks for option of its build, is read up
##       to there, and run says so.

{.experimental: "strictFuncs".}

import std/[algorithm, os, sequtils, sets, strscans, strutils, sugar, tables, tempfiles]
from ../../knoller/src/knoller/pools import mapParallel
import ../../knoller/src/knoller
import ./[
  checker, domains, findings, importers, imports, layout, package, projects, toolchain, tree]
from ../../../contributor/common/tallier/src/tallier/guards import FLAGS_GUARD


const  #  Spell what copy of imported project gains, and what compiler prints and writes.
  MARK_OPEN = "{.push deprecated.}"
    ## Spell line before routine that marks it.
    ##   It gives no reason, since compiler refuses reason at type that routine declares inside.
  MARK_CLOSE = "{.pop.}"  ## Spell line after routine that ends its mark.
  MARK_WARNING = ") Warning: "  ## Spell what stands between place and message of warning.
  MARK_DEPRECATED = " is deprecated [Deprecated]"  ## Spell what closes warning of use.
  MARK_PROBE = "section(\"tallier_apart\")"
    ## Spell what C of marked probe holds (`symbols.nim` of tallier).
  MARK_CONSTANT = " NIM_CONST "  ## Spell what line of constant holds in C.
  MARK_FUNCTION = ")("  ## Spell what stands between name of function and its parameters in C.
  MARK_REASON = "Unprobed: "  ## Open line of `tests/probes.nim` that explains routines.
  CHARS_INSIDE = {'#', ')', ']', '}', '.'}
    ## List characters that open no statement; `.}` closes pragma on line of its own.
  DIRECTORIES_APART = ["build", "dependencies", "tests", "tools"]
    ## Name folders of importer that hold no code of its own which somebody waits for.
    ##   Tests and tools check it or build it, and restore and build write other two.
  EXT_C = ".c"  ## Name extension of file that compiler writes for each module.
  FLAG_SILENT = "--hints:off"  ## Keep compiler from saying more than its warnings.
  OPTION_SCRIPT = "--backend:js"  ## Ask compiler to read module for JavaScript.
  FAULT_RAISE = "only a 'ref object' can be raised"
    ## Spell error that `nim check` gives for JavaScript where code is right.
    ##   Nim 2.4.4 gives it at `raise` of library itself, and `nim js` takes same module.
  FOLDER_RUN = "/"  ## Name folder that compiler starts in, since each path here is absolute.

type  #  Define copy of module, and what compiler tells of uses and of C that it wrote.
  Place = tuple[path: string, line: int]  ## Define line of source, by number from one.

  Marked* = object  ## Define module whose exported routines are marked.
    source*: string
    numbers*: seq[int]  ## Give number of each line of `source` in module as it was.
    names*: seq[tuple[name: string, number: int]]
      ## Name each routine that is marked, operators too, with number of its line as it was.

  Exported = object  ## Define routine that pinned project exports.
    project: string
    place: Place

  Copied = object  ## Define copies of pinned projects, with their routines marked.
    options: seq[string]  ## Build with copies in place of pins.
    modules: Table[string, tuple[path: string, numbers: seq[int]]]
      ## Give module in clone of each copied one, and number there of each line.
    exported: Table[string, seq[Exported]]  ## Give each routine of each name.

  Use = object  ## Define one place that names exported routine.
    place: Place
    name: string

  FunctionC = object  ## Define one function of C that compiler of Nim wrote, or one constant.
    is_probe: bool  ## Tell whether its source marks it as probe.
    words: HashSet[string]  ## Hold each name in its body, those of functions that it calls too.
    places: seq[Place]  ## List lines of source that its body came from.


func nameMarked(line: string): string =
  ## Read name of routine that line opens and exports, operator without its backticks.
  result = line.nameExported
  if result.len > 0 or not line.isRoutine: return
  let parts = line.split('`')
  if parts.len == 3 and parts[2].startsWith("*"): return parts[1]


func toDeprecated*(source: string): Marked =
  ## Mark each exported routine of module as deprecated, also inside `when`.
  ##   Mark closes at indent of its routine, so each branch of `when` closes what it opened.
  let
    quoted = source.linesQuoted
    lines = source.splitLines
  var
    indent = -1  # Indent of routine whose mark stands open; below 0 where none does.
    written: seq[string]

  template addLine(line: string, number: int) =
    ## Write line, and remember where it stood.
    written.add line
    result.numbers.add number

  for k, line in lines:
    let
      depth = line.len - line.strip(trailing = false).len
      is_statement = not quoted[k] and depth < line.len and line[depth] notin CHARS_INSIDE
    if is_statement and depth <= indent:
      addLine(' '.repeat(indent) & MARK_CLOSE, k + 1)
      indent = -1
    if is_statement and indent < 0 and line.nameMarked.len > 0:
      addLine(' '.repeat(depth) & MARK_OPEN, k + 1)
      indent = depth
      result.names.add (line.nameMarked, k + 1)
    addLine(line, k + 1)
  if indent >= 0: addLine(' '.repeat(indent) & MARK_CLOSE, lines.len)
  result.source = written.join("\n")


func openings(source: string): seq[int] =
  ## Give line that opens routine or top-level statement of each line, both from one.
  ##   Routine inside `when` is one of its own, and routine inside other one belongs to that.
  let
    quoted = source.linesQuoted
    lines = source.splitLines
  var
    opening = 0
    indent = -1  # Indent of routine that stands open; below 0 where none does.
  for k, line in lines:
    let depth = line.len - line.strip(trailing = false).len
    if not quoted[k] and depth < line.len and line[depth] notin CHARS_INSIDE:
      let is_outside = depth <= indent or indent < 0
      if is_outside and (line.isRoutine or depth == 0 or indent >= 0): opening = k + 1
      if is_outside: indent = if line.isRoutine: depth else: -1
    result.add opening


func uses(output: string): seq[Use] =
  ## Read each place where compiler warns of deprecated routine, with words before its name.
  for line in output.splitLines:
    let
      opening = line.find(EXTENSIONS[Dialect.Module] & "(")
      said = line.find(MARK_WARNING)
    if opening < 0 or said < opening or not line.endsWith(MARK_DEPRECATED): continue
    let place = opening + EXTENSIONS[Dialect.Module].len
    result.add Use(
      place: (line[0..<place], line[place+1..^1].split(',')[0].parseInt),
      name: line[said + MARK_WARNING.len ..< ^MARK_DEPRECATED.len],
    )


func addWords(function: var FunctionC, text: string) =
  ## Add each name that text of C holds.
  var at = 0
  while at < text.len:
    var stop = at
    while stop < text.len and text[stop] in IdentChars: inc stop
    if stop > at: function.words.incl text[at..<stop]
    at = stop + 1


func functions(source: string): Table[string, FunctionC] =
  ## Read each function that one file of C defines, by its name, and each constant.
  ##   Line of source that stands before function is its first one.
  ##     Body of one line has no other, as most one-line routines have.
  ##   Constant can hold functions, as table of acts does, so it names what reaches them.
  var
    paths: Table[string, string]  # By name that file gives each path.
    name = ""  # Function whose body stands open; empty where none does.
    function: FunctionC
    place: Place  # Last line of source that file named since last function.
  for line in source.splitLines:
    var
      number: int
      alias, path: string
    if line.scanf("#line $i $w", number, alias):
      place = (paths.getOrDefault(alias), number)
      if name.len > 0: function.places.add place
    elif line == "}" and name.len > 0:
      result[name] = function
      name = ""
      place = ("", 0)
    elif name.len > 0: function.addWords(line)
    elif line.scanf("#define $w \"$*\"$.", alias, path): paths[alias] = path
    elif MARK_CONSTANT in line and " = " in line:
      let parts = line.split(" = ", maxsplit = 1)
      var constant: FunctionC
      constant.addWords(parts[1])
      result[parts[0].split(' ')[^1]] = constant
    elif line.len > 0 and line[0] in IdentStartChars and line.endsWith("{") and '(' in line and
        '=' notin line:
      let
        is_probe = MARK_PROBE in line
        head = if is_probe: line[line.find(")) ") + 3 .. ^1] else: line
        stop = if MARK_FUNCTION in head: head.find(MARK_FUNCTION) else: head.find('(')
      name = head[0..<stop]
      name = name[name.rfind(AllChars - IdentChars) + 1 .. ^1]
      function = FunctionC(is_probe: is_probe, places: @[place])


func namesReached(functions: Table[string, FunctionC]): seq[string] =
  ## Name each function that marked probes reach, in C, and each probe itself.
  ##   Function whose address is taken counts as called, since its name stands in body, or in
  ##       constant that body names.
  var
    names = functions.pairs.toSeq.filterIt(it[1].is_probe).mapIt(it[0])
    seen = names.toHashSet
  while names.len > 0:
    result.add names.pop
    for word in functions[result[^1]].words:
      if word in functions and not seen.containsOrIncl(word): names.add word


func namesUnprobed(source: string): seq[string] =
  ## Read routines that file of probes explains, each line with its reason.
  for line in source.splitLines:
    let said = line.strip(chars = {' ', '#'})
    if not said.startsWith(MARK_REASON): continue
    let parts = said[MARK_REASON.len..^1].split(": ", maxsplit = 1)
    if parts.len == 2 and parts[1].strip.len > 0: result.add parts[0].split(',').mapIt(it.strip)


func isShipped(path, importer: string): bool =
  ## Tell whether file lies in folder of importer whose code somebody runs.
  path.startsWith(importer & "/") and
    path[importer.len+1..^1].split('/')[0] notin DIRECTORIES_APART


func rootsShipped(modules: openArray[tuple[path, content: string]]): seq[string] =
  ## Name each shipped module that no other one imports, since check of it reads those below it.
  let extension = EXTENSIONS[Dialect.Module]
  var imported: HashSet[string]
  for (path, content) in modules:
    for one in content.imports:
      let target = one.target.dup(removeSuffix(extension))
      for folder in [path.parentDir, path.split("/src/")[0] & "/src"]:
        let module = resolve(folder, target) & extension
        if module != path: imported.incl module
  modules.mapIt(it.path).filterIt(it notin imported)


proc copyMarked(root, folder: string; swapped: openArray[Swap]): Copied =
  ## Copy each pinned project into folder with its routines marked.
  for swap in swapped:
    let
      directory = (swap.beside & "/").split('/').directoryProject
      rest = swap.beside[directory.len..^1]
      pinned = root / swap.pinned[0 ..< ^rest.len]
      copy = folder / directory.nameProject
    if directory == DIRECTORY_TALLIER or dirExists(copy) or not dirExists(pinned & rest): continue
    copyDir(pinned, copy)
    result.options.add optionsSwap(root / swap.pinned, copy & rest)
    for path in walkDirRec(copy & rest):
      if not path.endsWith(EXTENSIONS[Dialect.Module]): continue
      let
        marked = readFile(path).toDeprecated
        origin = pinned & path[copy.len..^1]
      writeFile(path, marked.source)
      result.modules[path] = (origin, marked.numbers)
      for (name, number) in marked.names:
        result.exported.mgetOrPut(name, @[]).add Exported(
          project: directory, place: (origin, number))


func origin(copied: Copied, place: Place): Place =
  ## Give place as it stands before copy, where it lies in one.
  if place.path notin copied.modules: return place
  let (path, numbers) = copied.modules[place.path]
  (path, if place.line in 1..numbers.len: numbers[place.line-1] else: 0)


proc runCompiler(arguments: seq[string]): tuple[output: string, code: int] {.gcsafe.} =
  ## Run compiler of checker beside other runs of it.
  runCaptured(FOLDER_RUN, "".pathNim, arguments)


proc usesImporter(root, importer: string; options: seq[string]): seq[Use] =
  ## Read each place that names marked routine, in what importer ships and in its probes.
  ##   Module for JavaScript alone is read again for that target.

  func commands(programs, options_more: openArray[string]): seq[seq[string]] =
    ## Write one check for each program; option after program would reach program itself.
    programs.mapIt(@["check", FLAG_SILENT] & @options_more & options & (root / it))

  let
    modules = root.listPaths.filterIt(
      it.endsWith(EXTENSIONS[Dialect.Module]) and it.isShipped(importer))
    programs = rootsShipped(modules.mapIt((it, readFile(root / it)))) & (
      importer & "/" & PATH_PROBES)
  var
    outputs = commands(programs, []).mapParallel(runCompiler)
    places_script: seq[int]  # Place among programs of each one for JavaScript alone.
  for k, (output, _) in outputs:
    if MARKS_SCRIPT.anyIt(it in output): places_script.add k
  let again = commands(places_script.mapIt(programs[it]), [OPTION_SCRIPT]).mapParallel(runCompiler)
  for k, output in again: outputs[places_script[k]] = output

  # Compiler goes on past most errors, so uses count either way, and reader learns of first error.
  for k, (output, _) in outputs:
    result.add output.uses
    let errors = output.splitLines.filterIt(MARK_ERROR in it and FAULT_RAISE notin it)
    if errors.len > 0:
      echo "Module may be read in part, so it can name more routines; got `" & errors[0] &
          "` for `" & programs[k] & "`."


proc checkUnprobed*(root, importer: string): seq[Finding] =
  ## Report routines of each project that importer pins, which its code names and no probe reaches.
  ##   Dependencies of importer are restored already, as its count needs them too.
  let
    place = root.absolutePath
    directories = place.listPaths.mapIt(Entry(path: it)).directoriesProject
    folder = createTempDir("unprobed_", "")
  defer: removeDir(folder)
  let copied = copyMarked(place, folder, swapsBuilt(place, importer, directories))
  if copied.options.len == 0: return

  # Ask compiler for each use, and for C of probes, which one run each gives.
  let
    cache = folder / "cache"
    (output, code) = runCompiler(
      @["c", "--compileOnly", "--lineDir:on", FLAG_SILENT, "--warnings:off"] &
      FLAGS_GUARD.splitWhitespace & @["--nimcache:" & cache, place / importer / PATH_PROBES])
  if code != 0:
    echo "Probes of `" & importer & "` build not, so none is asked what it reaches; got `" &
        output.strip.splitLines[^1] & "`."
    return
  var functions_all: Table[string, FunctionC]
  for path in walkFiles(cache / "*" & EXT_C):
    for name, function in readFile(path).functions: functions_all[name] = function

  # Join both by statement that holds them, since call on second line has line of its own.
  var openings_by_path: Table[string, seq[int]]

  proc statement(place: Place): Place =
    ## Give line that opens routine or top-level statement of place.
    if place.path notin openings_by_path:
      openings_by_path[place.path] =
        if fileExists(place.path): readFile(place.path).openings else: @[]
    let lines = openings_by_path[place.path]
    (place.path, if place.line in 1..lines.len: lines[place.line-1] else: 0)

  # Learn what probes reach, and what their file explains.
  let
    names_c = functions_all.namesReached
    reached = names_c.mapIt(functions_all[it].places).concat.mapIt(it.statement).toHashSet
    explained = readFile(place / importer / PATH_PROBES).namesUnprobed
  var
    names_reached: HashSet[string]
    first: OrderedTable[string, Place]  # First use in what importer ships, by name.


  # Probe can reach routine from inside its own project, where compiler warns of no use.
  for name, all in copied.exported:
    if all.anyIt(it.place.statement in reached): names_reached.incl name
  for use in usesImporter(place, importer, copied.options):
    if use.name notin copied.exported: continue
    let at = copied.origin(use.place)
    if at.statement in reached: names_reached.incl use.name
    if at.path.isShipped(place / importer):
      if use.name notin first or at < first[use.name]: first[use.name] = at

  # Write one finding for each project, since one line of reason can answer for all its routines.
  var said: OrderedTable[string, seq[string]]
  for name in first.keys.toSeq.sorted:
    if name in names_reached or name in explained: continue
    let
      at = first[name]
      projects = copied.exported[name].mapIt(it.project).deduplicate
    said.mgetOrPut(projects.join("` or `"), @[]).add name & " (" &
        at.path.relativePath(place / importer) & ":" & $at.line & ")"
  for owner, names in said:
    result.add finding(
      importer & "/" & PATH_PROBES,
      0,
      Check.CostUnprobed,
      "Some probe reaches each routine imported from `" & owner & "`; got none for `" &
      names.join(", ") & "`.",
      help = "add probe of what somebody waits for, and explain others there in comment, as `" &
          MARK_REASON & "toPlace, word: <why nobody waits>` (GUIDE.md, How to keep a project " &
          "from getting slower)",
    )
