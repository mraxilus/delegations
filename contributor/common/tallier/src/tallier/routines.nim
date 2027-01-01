## Name routine that stands in stack of program, as its source spells it.
##   Compiler of Nim spells routine as `name_u<number>__<module>` in C and in JS alike.
##     |----------------------------------|--------------------|-------------------------------|
##     | Symbol                           | Target             | Routine                       |
##     |----------------------------------|--------------------|-------------------------------|
##     | `copyPoints_u0__names`           | both               | `copyPoints` of `names`       |
##     | `eqcopy__u3__names`              | C                  | `=copy` of `names`            |
##     | `starteq__u0__names`             | C                  | `start=` of `names`           |
##     | `XE2X88XA7__u1__algebra`         | C                  | `∧` of `algebra`              |
##     | `HEX2B_u0__names`                | JS                 | `+` of `names`                |
##     | `_ZN5names10copyPointsE3int`     | C, for debugger    | `copyPoints` of `names`       |
##     | `_Z20copyPoints_u0__names3int`   | C++                | `copyPoints` of `names`       |
##     |----------------------------------|--------------------|-------------------------------|
##     Tried with Nim 2.4.0 and 2.4.4; other release may spell names another way, and suite of
##         callers then fails (`test_callers.nim`).
##   Compiler drops some of source, so three spellings read back as likeliest one alone.
##     `bareq_` stands for `|=` and for setter `bar=`, and reads as operator.
##     `step1` stands for `step_1` too, since C holds no `_` before digit.
##     Digits of module can stand for capital, for `-` or for `_`, and read so before letter.
##   Routine of runtime, of tallier, and hook that compiler writes say nothing to reader, so each
##       is passed by, and routine that called it stands in its place.
##     Cost: hook that project wrote itself is passed by too.

{.experimental: "strictFuncs".}

import std/[algorithm, compilesettings, options, os, sequtils, strutils]


type
  Routine* = object  ## Define routine that asked for work.
    name*: string  ## Name it as its source does, operator too.
    module*: string  ## Give path of its module from main one, empty for routine of other language.

  Caller* = object  ## Define what one chain of routines asked for since start.
    routines*: seq[Routine]
      ## Name routine that asked, then those that called it, nearest first.
      ##   Empty where none has name, as in code at top level.
    count*: int
    bytes*: Option[int]  ## Give bytes of all, none for work that has no size.


const
  ROUTINES_MAX* = 3  ## Bound routines named for each caller, as probe of pga_visualiser does.
  FRAMES_MAX* = 24  ## Bound frames read of each stack, those of runtime and of tallier too.
  WORDS_OPERATOR = [
    ("backslash", '\\'), ("percent", '%'), ("dollar", '$'), ("emark", '!'), ("minus", '-'),
    ("qmark", '?'), ("colon", ':'), ("slash", '/'), ("tilde", '~'), ("plus", '+'), ("roof", '^'),
    ("star", '*'), ("amp", '&'), ("bar", '|'), ("dot", '.'), ("at", '@'), ("eq", '='), ("gt", '>'),
    ("lt", '<'),
  ]
    ## List word for each sign of operator, as compiler of Nim writes it in C, longest word first.
  HOOKS = ["=copy", "=deepcopy", "=destroy", "=dup", "=sink", "=trace", "=wasMoved"]
    ## List hooks that compiler writes for types.
  MODULES_TALLIER = [
    "counters_program", "stacks_program", "tallier/counters_page", "tallier/counters_program",
    "tallier/pages", "tallier/readings", "tallier/stacks_page", "tallier/stacks_program",
    "tallier/tallies",
  ]
    ## List modules of tallier that can stand in stack; build for debugger names them with no path.
  FOLDER_SYSTEM = querySetting(SingleValueSetting.libPath) & "/system"
    ## Locate modules that make up `system`, in compiler that builds this.
    ##   Joined as text, since `/` of `std/os` would write path as system built for does.


proc constructModulesSystem(): seq[string] {.compileTime.} =
  ## Build list of modules that make up `system`, as this compiler holds them.
  ##   So folder `system` of importer is not among them.
  ##   Private modules that `system` imports are among them, as one that writes number into text.
  ##     Others stand behind `std/os`, as `copyFile` does, so they say something to reader.
  const mark = "std/private/"
  result.add "system"
  var texts = @[staticRead(FOLDER_SYSTEM & ".nim")]
  for path in walkDirRec(FOLDER_SYSTEM, relative = true):
    if not path.endsWith(".nim"): continue
    result.add "system/" & path[0..^5].replace('\\', '/')
    texts.add staticRead(FOLDER_SYSTEM & "/" & path)
  for text in texts:
    for line in text.splitLines:
      let at = line.find(mark)
      if at < 0 or "import" notin line: continue
      for name in line[at+mark.len..^1].split({'[', ']', ',', ' '}):
        if name.len > 0 and mark & name notin result: result.add mark & name


proc constructNamesRuntime(): seq[string] {.compileTime.} =
  ## Build list of routines that runtime of JS holds, which stand in script with no module.
  for line in staticRead(FOLDER_SYSTEM & "/jssys.nim").splitLines:
    if not line.startsWith("proc ") and not line.startsWith("func "): continue
    var name = ""
    for sign in line.splitWhitespace[1]:
      if sign notin IdentChars: break
      name.add sign
    if name.len > 0: result.add name


proc constructNamesAllocator(): tuple[all, inline: seq[string]] {.compileTime.} =
  ## Build list of routines that hand out memory, as this compiler holds them.
  ##   Those that source declares inline stand in second list too, `inl` as runtime also spells it.
  const lines_header = 8  # Of routine, before its body; longest one there has six.
  for file in ["alloc.nim", "osalloc.nim", "memalloc.nim", "mm/malloc.nim", "gc.nim", "gc_ms.nim"]:
    let lines = staticRead(FOLDER_SYSTEM & "/" & file).splitLines
    for index, line in lines:
      let words = line.splitWhitespace
      if words.len < 2 or words[0] notin ["proc", "func"]: continue
      var name = ""
      for sign in words[1]:
        if sign notin IdentChars: break
        name.add sign
      if name.len == 0: continue
      if name notin result.all: result.all.add name

      # Read header on until its body opens, since pragma can stand on later line.
      for later in index..min(index + lines_header, lines.high):
        let text = lines[later].split('#')[0].strip
        if "inl" in text and name notin result.inline: result.inline.add name
        if text.endsWith("=") or " = " in text.split(')')[^1] or text.len == 0: break
  result.all.add "collectCycles"  # Collector of cycles starts once enough blocks wait for it.


const
  (NAMES_ALLOCATOR, NAMES_INLINE) = constructNamesAllocator()
    ## Hold routines whose work hangs on whole program, then those of them declared inline.
  NAMES_SHARED = ["cmpMem", "contains", "copyMem", "equalMem", "excl", "incl", "moveMem", "newSeq",
    "resize", "zeroMem"]
    ## List names there that runtime gives to other routines too, whose work is their caller's own.
    ##   So new list of texts counts each of them, and only its one call into allocator stands out.
    ##   Files of allocator call theirs inside routine that is on list, so nothing is lost by that.
  NAMES_ALONE = NAMES_ALLOCATOR.filterIt(it notin NAMES_SHARED)
    ## Hold names that runtime gives to allocator alone, so each name of trace asks one list.
  NUMBERS_OVERLOAD = 10
    ## Bound numbers that compiler gives routines of one name; 2 is most that any program here had.
  MODULES_SYSTEM = constructModulesSystem()  ## Hold modules that say nothing to reader.
  NAMES_RUNTIME = constructNamesRuntime() & @["tallierWrapper"]
    ## Hold routines of script that say nothing either, with wrapper of tallier.



#[ Names ]#

func readSigns(name: string): Option[string] =
  ## Read name that holds nothing but words of operators, none where it holds anything else.
  var
    signs = ""
    at = 0
  while at < name.len:
    let at_word = at
    if name[at] == 'X' and at + 2 < name.len and name[at+1..at+2].allCharsInSet(HexDigits):
      signs.add char(parseHexInt(name[at+1..at+2]))
      at += 3
      continue
    for (word, sign) in WORDS_OPERATOR:
      if not name.continuesWith(word, at): continue
      signs.add sign
      at += word.len
      break
    if at == at_word: return none(string)
  if signs.len == 0: none(string) else: some(signs)


func readBytes(name, mark: string): string =
  ## Read name in which mark and two digits stand for byte, as each part of `Δ` does.
  var at = 0
  while at < name.len:
    let at_digits = at + mark.len
    if name.continuesWith(mark, at) and at_digits + 2 <= name.len and
        name[at_digits..<at_digits+2].allCharsInSet({'0'..'9', 'A'..'F'}):
      result.add char(parseHexInt(name[at_digits..<at_digits+2]))
      at = at_digits + 2
    else:
      result.add name[at]
      inc at


func readNameC(name: string): string =
  ## Read name as C holds it, whose last `_` says that it holds signs.
  ##   Signs stand alone in operator, before name in hook, and after it in setter.
  if not name.endsWith("_"): return name
  let
    spelled = name[0..^2]
    signs = spelled.readSigns
  if signs.isSome: return signs.get
  if spelled.startsWith("eq") and "=" & spelled[2..^1] in HOOKS: return "=" & spelled[2..^1]
  if spelled == "colonanonymous": return ":anonymous"
  if spelled.endsWith("eq"): spelled[0..^3].readBytes("X") & "=" else: spelled.readBytes("X")


func readDigits(digits: string, is_before_letter: bool): string =
  ## Read run of digits in name of module, whose last pairs can stand for capital, `-` or `_`.
  ##   One pair alone does so before letter only, so `x86` and `rga4` stay as they are.
  var
    bound = digits.len
    signs = ""
  while bound >= 2:
    let code = parseInt(digits[bound-2..<bound])
    if code notin {ord('-'), ord('_')} + {ord('A')..ord('Z')}: break
    signs = char(code) & signs
    bound -= 2
  if signs.len == 1 and not is_before_letter: digits else: digits[0..<bound] & signs


func readModule(module: string): string =
  ## Read path of module.
  var at = 0
  while at < module.len:
    let start = at
    while at < module.len and module[at] in Digits: inc at
    if at > start:
      result.add module[start..<at].readDigits(at < module.len and module[at] in LowercaseLetters)
      continue
    result.add (case module[at]
      of 'Z': '/'
      of 'O': '.'
      else: module[at])
    inc at


func toRoutine*(symbol: string, is_script = defined(js)): Option[Routine]
  ## Read routine that compiler of Nim spelled so; C++ holds that spelling inside its own.


func readNested(symbol: string): Option[Routine] =
  ## Read name that C++ spells, with length before each part, as build for debugger does.
  var
    parts: seq[string]
    at = "_ZN".len
  while at < symbol.len and symbol[at] in Digits:
    var length = 0
    while at < symbol.len and symbol[at] in Digits and length < symbol.len:
      length = 10 * length + ord(symbol[at]) - ord('0')
      inc at
    if length == 0 or at + length > symbol.len: return none(Routine)
    parts.add symbol[at..<at+length]
    at += length
  if parts.len != 2: return none(Routine)
  let inner = parts[1].toRoutine  # Routine that compiler wrote itself holds its spelling in C.
  if inner.isSome: return inner
  let at_number = parts[1].rfind("_u")
  if at_number > 0 and parts[1][at_number+2..^1].allCharsInSet(Digits):
    parts[1].setLen(at_number)
  some(Routine(name: parts[1].readNameC, module: parts[0]))


func readCounted(symbol: string): Option[Routine] =
  ## Read name that C++ backend spells, with its length before it and types after it.
  var
    length = 0
    at = "_Z".len
  while at < symbol.len and symbol[at] in Digits and length < symbol.len:
    length = 10 * length + ord(symbol[at]) - ord('0')
    inc at
  if length == 0 or at + length > symbol.len: none(Routine)
  else: symbol[at..<at+length].toRoutine


func toRoutine*(symbol: string, is_script = defined(js)): Option[Routine] =
  ## Read routine that compiler of Nim spelled so, none where symbol is of other language.
  ##   Script and C spell signs each their own way, and program can read names of other target.
  if symbol.startsWith("_ZN"): return symbol.readNested
  if symbol.startsWith("_Z"): return symbol.readCounted
  let
    at_clone = symbol.find('.')  # gcc adds such mark to each clone, as `.constprop.0`.
    whole = if at_clone > 0: symbol[0..<at_clone] else: symbol
    at_module = whole.rfind("__")
  if at_module <= 0: return none(Routine)
  let
    head = whole[0..<at_module]
    at_number = max(head.rfind("_u"), head.rfind("_c"))
  if at_number <= 0 or at_number + 2 >= head.len: return none(Routine)
  if not head[at_number+2..^1].allCharsInSet(Digits): return none(Routine)
  let name = head[0..<at_number]
  some(Routine(
    name: if is_script: name.readBytes("HEX") else: name.readNameC,
    module: whole[at_module+2..^1].readModule,
  ))


func numberSource*(symbol: string): int =
  ## Read number by which compiler tells routines of one name apart, in order of source; else 0.
  let at = symbol.rfind("_u")
  if at < 0: return
  for sign in symbol[at+2..^1]:
    if sign notin Digits: break
    result = 10 * result + ord(sign) - ord('0')


func isAllocator*(symbol: string): bool =
  ## Tell whether routine of that symbol hands out memory of Nim, or collects it.
  ##   What it runs depends on each block that program took before, and not on its caller alone.
  let routine = symbol.toRoutine
  if routine.isNone: return symbol in NAMES_ALLOCATOR  # Some have name of their own in C.
  routine.get.module == "system" and routine.get.name in NAMES_ALONE


proc constructHeaderAllocator(): string {.compileTime.} =
  ## Build header of C that keeps allocator out of each routine that calls it.
  ##   It makes each of its routines weak, and compiler puts none of those inline.
  ##     Linker could choose other body for weak one, so compiler takes none for granted.
  ##   It names routine as C does, and name that program lacks says nothing.
  ##     Routine declared inline is left out, since no other file sees it, and none can be weak.
  ##     So is each `GC_…`, which program calls by itself, and which some collectors hold inline.
  for name in NAMES_ALONE:
    if name in NAMES_INLINE or name.startsWith("GC_"): continue
    for number in 0..<NUMBERS_OVERLOAD:
      result.add "#pragma weak " & name & "_u" & $number & "__system\n"


const HEADER_ALLOCATOR* = constructHeaderAllocator()
  ## Hold header that `guards.nim` gives C file of runtime, so that no neighbour moves its probes.


func isShown*(routine: Routine): bool =
  ## Tell whether routine says something to reader: none of runtime, of tallier, and no hook.
  if routine.name in HOOKS or routine.module in MODULES_SYSTEM: return false
  if routine.module.len == 0 and routine.name in NAMES_RUNTIME: return false
  for module in MODULES_TALLIER:
    if routine.module == module or routine.module.endsWith("/" & module): return false
  true



#[ Callers ]#

func compare(a, b: seq[Routine]): int =
  ## Order chains of routines by names, nearest routine first, and shorter chain before longer one.
  for index in 0..<min(a.len, b.len):
    result = cmp(a[index].name, b[index].name)
    if result == 0: result = cmp(a[index].module, b[index].module)
    if result != 0: return
  result = cmp(a.len, b.len)


func joinCallers*(works: seq[Caller]): seq[Caller] =
  ## Add up work of each caller, and put one that asked most often first.
  ##   Several stacks give one caller, as where routine copies on two lines.
  ##     Trace can hold 100,000 stacks, so sort brings those of one caller together.
  ##     Rejected: walk over callers for each stack. One read of 100,000 stacks took 23 s so, and
  ##         takes 0.2 s now (2026-12-28).
  ##     Rejected: table, whose two modules made page that asks for callers 27 kB larger.
  ##   Those that asked as often stand by name.
  var sorted = works
  sorted.sort(proc(a, b: Caller): int = compare(a.routines, b.routines))
  for work in sorted:
    if result.len == 0 or result[^1].routines != work.routines:
      result.add work
      continue
    result[^1].count += work.count
    if work.bytes.isSome: result[^1].bytes = some(result[^1].bytes.get(0) + work.bytes.get)
  result.sort(proc(a, b: Caller): int =
    result = cmp(b.count, a.count)
    if result == 0: result = compare(a.routines, b.routines))
