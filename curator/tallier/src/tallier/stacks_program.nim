## Hold stack behind each copy, fill and block of compiled program, while reader asks for it.
##   Unwinder of C library reads stack from table that compiler writes for exceptions.
##     So each build holds what it needs, but for one built with `-fno-asynchronous-unwind-tables`.
##   Same stack counts in one site, which holds its addresses alone.
##     Names come from table of symbols in file that holds tallier, once reader asks.
##       That file is program, or library that program loaded, and `routines.nim` reads each name.
##       File that was stripped holds no such table, so nobody is named there.
##       Cost: routine of any other file is passed over, as program is by its library.
##     Cost: routine that compiler put inline stands in no stack, so its caller is named.
##   Sites stand in storage of fixed size, and one lock guards them for all threads.
##     Cost: stack that finds no place counts with no name.
##   Whole costs far more than count alone, so reader asks for it apart, and for one act.

{.experimental: "strictFuncs".}

import std/[algorithm, options, os, strutils, tables]

import ./[measures, routines]


const
  SITES_MAX = 4096  ## Bound stacks held; power of two, so mask finds place.
  PROBES_MAX = 64  ## Bound places tried for one stack, so full table costs little.
  PATH_MAPS = "/proc/self/maps"  ## Locate list that kernel gives of files loaded.
  PATH_PROGRAM = "/proc/self/exe"  ## Locate link of kernel to program.
  CLASS_64 = '\2'  ## Spell class of file whose addresses take 64 bits.
  ORDER_LITTLE = '\1'  ## Spell order of bytes, lowest first.
  SECTION_SYMBOLS = 2'u32  ## Spell type of section that holds symbols.
  SYMBOL_ROUTINE = 2  ## Spell type of symbol that names routine.


type
  Site = object  ## Define one stack, and what it asked for.
    is_taken: bool
    measure: Measure
    count, bytes: int
    frames_bound: int
    frames: array[FRAMES_MAX, pointer]

  Symbol* = object  ## Define one routine of file: where it starts, where it ends, and its name.
    start*, finish*: uint
    name*: string


var  #  Hold sites, global since each thread adds to them.
  SITES: array[SITES_MAX, Site]
  LOST: array[Measure, tuple[count, bytes: int]]  ## Hold work of stacks that found no place.
  IS_LOCKED: bool  ## Say that thread writes or reads sites.



#[ Bindings ]#

proc backtrace(into: ptr pointer, count: cint): cint {.importc, header: "<execinfo.h>".}
  ## Read return addresses of stack, innermost first.
proc anchor() {.exportc: "tallier_anchor", noinline.} = discard
  ## Stand at address that file names too, so difference tells where program was loaded.



#[ Sites ]#

template locked(body: untyped) =
  ## Run body while no other thread reads or writes sites.
  while atomicTestAndSet(addr IS_LOCKED, ATOMIC_ACQUIRE): cpuRelax()
  body
  atomicClear(addr IS_LOCKED, ATOMIC_RELEASE)


proc noteStack*(measure: Measure, bytes: int) {.raises: [].} =
  ## Count work under stack that asked for it.
  var frames: array[FRAMES_MAX, pointer]
  let bound = int(backtrace(addr frames[0], cint(FRAMES_MAX)))
  var hash = uint(ord(measure)) + 1
  for index in 0..<bound: hash = (hash xor cast[uint](frames[index])) * 0x9E3779B97F4A7C15'u
  locked:
    var place = int((hash shr 32) and uint(SITES_MAX - 1))
    block search:
      for _ in 0..<PROBES_MAX:
        let site = addr SITES[place]
        if not site.is_taken:
          site.is_taken = true
          site.measure = measure
          site.count = 1
          site.bytes = bytes
          site.frames_bound = bound
          for index in 0..<bound: site.frames[index] = frames[index]
          break search
        var is_same = site.measure == measure and site.frames_bound == bound
        for index in 0..<bound:
          if not is_same: break
          is_same = site.frames[index] == frames[index]
        if is_same:
          inc site.count
          site.bytes += bytes
          break search
        place = (place + 1) and (SITES_MAX - 1)
      inc LOST[measure].count
      LOST[measure].bytes += bytes


proc startStacks*() =
  ## Forget each stack held, and have unwinder load what it needs, which takes blocks once.
  locked:
    for site in SITES.mitems: site.is_taken = false
    LOST = default(typeof(LOST))
  var frames: array[2, pointer]
  discard backtrace(addr frames[0], 2)



#[ Names ]#

func number(text: string; at, bytes: int): uint =
  ## Read number of so many bytes in file, lowest first; 0 past its end.
  if at < 0 or at + bytes > text.len: return 0
  for index in countdown(bytes - 1, 0): result = result shl 8 or uint(ord(text[at+index]))


func readSymbols*(file: string): seq[Symbol] =
  ## Read each routine that table of symbols names, in order of address; none where file has none.
  ##   Fields stand where ELF puts them, for file of 64 bits.
  ##   Reached by `test_callers.nim`, which writes small file by hand, as is `findCaller`.
  if file.len < 64 or file[0..3] != "\x7FELF": return
  if file[4] != CLASS_64 or file[5] != ORDER_LITTLE: return
  let
    sections = int(file.number(40, 8))
    bytes_section = int(file.number(58, 2))
  for section in 0..<int(file.number(60, 2)):
    let at = sections + section * bytes_section
    if uint32(file.number(at + 4, 4)) != SECTION_SYMBOLS: continue
    let
      start = int(file.number(at + 24, 8))
      bytes = int(file.number(at + 32, 8))
      at_names = sections + int(file.number(at + 40, 4)) * bytes_section
      names = int(file.number(at_names + 24, 8))
    for symbol in countup(start, start + bytes - 24, 24):
      if int(file.number(symbol + 4, 1) and 15) != SYMBOL_ROUTINE: continue
      let
        at_name = names + int(file.number(symbol, 4))
        address = file.number(symbol + 8, 8)
      var name = ""
      for index in at_name..<file.len:
        if file[index] == '\0': break
        name.add file[index]
      result.add Symbol(start: address, finish: address + file.number(symbol + 16, 8), name: name)
  result.sort(func(a, b: Symbol): int = cmp(a.start, b.start))


func findCaller*(symbols: seq[Symbol], address_return: uint): Option[Symbol] =
  ## Get routine that holds call before that return address.
  ##   Call can stand last in its routine, and then its return address opens next one.
  let
    address = address_return - 1
    index = symbols.upperBound(address, func(symbol: Symbol, address: uint): int =
      cmp(symbol.start, address)) - 1
  if index < 0 or address >= symbols[index].finish: none(Symbol) else: some(symbols[index])


func findFile(maps: string, address: uint): string =
  ## Get path of file loaded at address, from lines that kernel gives; empty where none is.
  ##   Line reads `start-finish rights offset device number path`, and path can hold spaces.
  for line in maps.splitLines:
    let parts = line.splitWhitespace(maxsplit = 5)
    if parts.len < 6: continue
    let bounds = parts[0].split('-')
    try:
      if address in fromHex[uint](bounds[0]) ..< fromHex[uint](bounds[1]): return parts[5]
    except ValueError:
      continue


proc readFileOwn(): string {.raises: [IOError, OSError].} =
  ## Read file that holds tallier, i.e. program, or library that program loaded.
  ##   Program is read through link of kernel, which stands though its file was replaced since.
  let path = readFile(PATH_MAPS).findFile(cast[uint](anchor))
  readFile(if path == expandSymlink(PATH_PROGRAM): PATH_PROGRAM else: path)


proc readCallers*(measure: Measure): Option[seq[Caller]] =
  ## Name routines behind work of that measure, none where file names no routine.
  var symbols: seq[Symbol]
  try: symbols = readFileOwn().readSymbols
  except IOError, OSError: return none(seq[Caller])
  var shift = none(uint)
  for symbol in symbols:
    if symbol.name == "tallier_anchor": shift = some(cast[uint](anchor) - symbol.start)
  if shift.isNone: return none(seq[Caller])

  # Copy sites out first, since work below would add to them.
  var sites: seq[Site]
  locked:
    for site in SITES:
      if site.is_taken and site.measure == measure: sites.add site
  let lost = LOST[measure]

  # Name each stack once, since several stacks share their routines.
  var
    named: Table[uint, Option[Routine]]
    callers: seq[Caller]
  for site in sites:
    var routines: seq[Routine]
    for index in 0..<site.frames_bound:
      let address = cast[uint](site.frames[index]) - shift.get
      if address notin named:
        let symbol = symbols.findCaller(address)
        named[address] = if symbol.isSome: symbol.get.name.toRoutine else: none(Routine)
      let routine = named[address]
      if routine.isNone or not routine.get.isShown: continue
      routines.add routine.get
      if routines.len == ROUTINES_MAX: break
    callers.addWork(routines, site.count, some(site.bytes))
  if lost.count > 0: callers.addWork(@[], lost.count, some(lost.bytes))
  callers.sortByCount
  some(callers)
