## Name routines that hand out memory of Nim, and keep them out of those that call them.
##   What allocator runs hangs on each block that program took before, and not on its caller alone.
##     So reader of trace leaves its work out (`traces.nim`), and knows it by its names.
##     Body that compiler put inline in caller has no name, and counted as caller's own (#2266).
##   Header of C makes each of those routines weak, and compiler puts no weak one inline.
##     Linker could choose other body for weak one, so compiler takes none for granted.
##     Name that program lacks says nothing, so one header serves each collector.
##   Names come from source of runtime beside compiler, so each release brings its own.
##     Cost: build of this reads that source, so no module that ships imports it.

{.experimental: "strictFuncs".}

import std/[options, os, parseutils, sequtils, strutils]

import ./routines


type
  Declared = object  ## Define one routine of allocator, as files of runtime declare it.
    name: string
    is_inline: bool
      ## Say that one file at least declares it inline, so it stands in each file of C by itself.
      ##   Such one cannot be weak. Compiler stops at it.
    is_bare: bool  ## Say that C holds its name alone, since compiler itself calls it by that.


const
  FILES_ALLOCATOR = [
    "alloc.nim", "gc.nim", "gc_ms.nim", "memalloc.nim", "mm/malloc.nim", "osalloc.nim"
  ]
    ## List files of runtime whose routines are all those of allocator, in folder of `system`.
  NAMES_SHARED = ["cmpMem", "contains", "copyMem", "equalMem", "excl", "incl", "moveMem", "newSeq",
    "resize", "zeroMem"]
    ## List names there that runtime gives to other routines too, whose work is their caller's own.
    ##   So new list of texts counts each of them, and only its one call into allocator stands out.
    ##   Files of allocator call theirs inside routine that is on list, so nothing is lost by that.
    ##   Cost: `resize` of pointer counts so too, as it hands block on to `realloc`.
  NUMBERS_OVERLOAD = 10
    ## Bound numbers that compiler gives routines of one name, from 0 on; ten builds reached 1.
    ##   Guard refuses program with higher one (`inspections.nim`), once that stands inline.



#[ Names ]#

func readPragma(text: string, start: int): string =
  ## Read pragma of routine whose heading goes on from there; empty where it has none.
  ##   Heading ends where body opens, or at end of line that leaves nothing open.
  var
    at = start
    depth = 0
  while at < text.len:
    if text[at] == '#':
      while at < text.len and text[at] != '\n': inc at
      continue
    if text.continuesWith("{.", at): return text[at+2..<text.find(".}", at)]
    case text[at]
    of '(', '[', '{': inc depth
    of ')', ']', '}': dec depth
    of '=':
      if depth == 0: return ""
    of '\n':
      if depth == 0 and not text.continuesWith("{.", at + text.skipWhitespace(at)): return ""
    else: discard
    inc at


iterator headings(path: string): tuple[name, pragma: string] =
  ## Yield each routine that file of runtime declares, forward declarations too.
  let text = staticRead(FOLDER_SYSTEM & "/" & path)
  var start = 0
  while start < text.len:
    var at = start + text.skipWhitespace(start)
    start = text.find('\n', at) + 1
    if start == 0: start = text.len
    if not text.continuesWith("proc ", at) and not text.continuesWith("func ", at): continue
    at += len("proc ")
    at += text.skipWhitespace(at)
    let name = text.parseIdent(at)
    if name.len > 0: yield (name, text.readPragma(at + name.len))


proc constructAllocator(): seq[Declared] {.compileTime.} =
  ## Build list of routines that hand out memory, as this compiler holds them.
  result.add Declared(name: "collectCycles")  # It starts once enough blocks wait for it.
  for path in FILES_ALLOCATOR:
    for name, pragma in path.headings:
      if not result.anyIt(it.name == name): result.add Declared(name: name)

  # Read each file of runtime, since one collector declares inline what other one does not.
  for path in walkDirRec(FOLDER_SYSTEM, relative = true):
    if not path.endsWith(".nim"): continue
    for name, pragma in path.headings:
      for routine in result.mitems:
        if routine.name != name: continue
        for word in pragma.split(AllChars - IdentChars):
          if word in ["inl", "inline"]: routine.is_inline = true
          if word in ["compilerRtl", "compilerproc", "exportc"]: routine.is_bare = true


const
  ALLOCATOR = constructAllocator()  ## Hold routines whose work hangs on whole program.
  NAMES_ALLOCATOR = ALLOCATOR.mapIt(it.name)  ## Hold each name, as some stand bare in C.
  NAMES_ALONE = NAMES_ALLOCATOR.filterIt(it notin NAMES_SHARED)
    ## Hold names that runtime gives to allocator alone, so each name of trace asks one list.
  NAMES_WEAK = ALLOCATOR.filterIt(not it.is_inline and it.name notin NAMES_SHARED).mapIt(it.name)
    ## Hold those that header makes weak, under name with number and module.
  NAMES_WEAK_BARE = ALLOCATOR.filterIt(not it.is_inline and it.is_bare).mapIt(it.name)
    ## Hold those that it makes weak under their name alone.


func isNamed(symbol: string; names, names_bare: static seq[string]): bool {.inline.} =
  ## Tell whether symbol is routine of `system` by one list, or stands bare in other one.
  let routine = symbol.toRoutine
  if routine.isNone: return symbol in names_bare  # Some have name of their own in C.
  routine.get.module == "system" and routine.get.name in names


func isAllocator*(symbol: string): bool = symbol.isNamed(NAMES_ALONE, NAMES_ALLOCATOR)
  ## Tell whether routine of that symbol hands out memory of Nim, or collects it.


func isWeak*(symbol: string): bool = symbol.isNamed(NAMES_WEAK, NAMES_WEAK_BARE)
  ## Tell whether header keeps routine of that symbol out of each one that calls it.



#[ Header ]#

proc constructHeader(): string {.compileTime.} =
  ## Build header of C that names each routine as C does, by each number that it can have.
  for name in NAMES_WEAK_BARE: result.add "#pragma weak " & name & "\n"
  for name in NAMES_WEAK:
    for number in 0..<NUMBERS_OVERLOAD:
      result.add "#pragma weak " & name & "_u" & $number & "__system\n"


const HEADER_ALLOCATOR* = constructHeader()
  ## Hold header that `guards.nim` gives C file of runtime, so that no neighbour moves its probes.
