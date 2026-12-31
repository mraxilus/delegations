## Hold stack behind each copy, fill and block of compiled program, while reader asks for it.
##   Unwinder of C library reads stack from table that compiler writes for exceptions.
##     So each build holds what it needs, but for one built with `-fno-asynchronous-unwind-tables`.
##   Same stack counts in one site, which holds its addresses alone.
##     Names come from table of symbols in file that holds tallier, once reader asks.
##       That file is program, or library that program loaded, and `routines.nim` reads each name.
##       File that was stripped holds no such table, so nobody is named there.
##       Cost: routine of any other file is passed over, as program is by its library.
##     Cost: routine that compiler put inline stands in no stack, so its caller is named.
##   Sites stand in table that grows, and one lock guards it for all threads.
##     Rejected: table of 4,096 stacks. Fixers of knoller, which run on four threads, made more of
##         them, and 53% of 41 million copies then stood with no name (#1698, 2026-12-25).
##     Kernel gives its pages, so neither allocator of program counts them as its own.
##     Cost: each stack takes 300 to 600 bytes until next trace begins, however long program runs.
##       Its place takes 224, and quarter of table or more stays free.
##   Whole costs far more than count alone, so reader asks for it apart, and for one act.

{.experimental: "strictFuncs".}

import std/[options, os, posix, strutils, tables]

import ./[measures, routines, symbols]


const
  ROOM_LEAST = 4096  ## Count places of new table; power of two, so mask finds place.
  PATH_MAPS = "/proc/self/maps"  ## Locate list that kernel gives of files loaded.
  PATH_PROGRAM = "/proc/self/exe"  ## Locate link of kernel to program.


type
  Site = object  ## Define one stack, and what it asked for.
    is_taken: bool
    measure: Measure
    count, bytes: int
    frames_bound: int
    frames: array[FRAMES_MAX, pointer]


var  #  Hold sites, global since each thread adds to them.
  SITES: ptr UncheckedArray[Site]  ## Locate table of stacks, in pages of kernel.
  ROOM = 0  ## Count places of table.
  SITES_BOUND = 0  ## Count places taken.
  LOST: array[Measure, tuple[count, bytes: int]]
    ## Hold work whose new stack found no place, since kernel gave no page.
  IS_LOCKED: bool  ## Say that thread writes or reads sites.



#[ Bindings ]#

proc backtrace(into: ptr pointer, count: cint): cint {.importc, header: "<execinfo.h>".}
  ## Read return addresses of stack, innermost first.
proc anchor() {.exportc: "tallier_anchor", noinline.} = discard
  ## Stand at address that file names too, so difference tells where program was loaded.



#[ Sites ]#

# Mark routine that runs under lock while program copies, maybe while exception flies.
#   With flag of exception looked at, it would leave with lock held (`counters_program.nim`).
#     Check that failed would leave so too, so sums of bytes wrap (`+%`).
#   It takes no frame of trace, since program can stand near bound of its own calls.
{.pragma: bare, quirky, raises: [], stackTrace: off.}


template locked(body: untyped) =
  ## Run body while no other thread reads or writes sites.
  while atomicTestAndSet(addr IS_LOCKED, ATOMIC_ACQUIRE): cpuRelax()
  body
  atomicClear(addr IS_LOCKED, ATOMIC_RELEASE)


proc isSame(a, b: Site): bool {.bare.} =
  ## Tell whether both are one stack behind one measure.
  if a.measure != b.measure or a.frames_bound != b.frames_bound: return false
  for index in 0..<a.frames_bound:
    if a.frames[index] != b.frames[index]: return false
  true


proc place(site: Site): int {.bare.} =
  ## Find place of stack, or free one where it has none; table has one, since it grows before full.
  var hash = uint(ord(site.measure)) + 1
  for index in 0..<site.frames_bound:
    hash = (hash xor cast[uint](site.frames[index])) * 0x9E3779B97F4A7C15'u
  result = int((hash shr 32) and uint(ROOM - 1))
  while SITES[result].is_taken and not SITES[result].isSame(site):
    result = (result + 1) and (ROOM - 1)


proc grow(): bool {.bare.} =
  ## Move stacks into table of twice as many places, and tell whether kernel gave its pages.
  ##   Called only under lock.
  let
    (sites_old, room_old) = (SITES, ROOM)
    room = max(ROOM_LEAST, 2 * room_old)
    pages = mmap(
      nil, room * sizeof(Site), PROT_READ or PROT_WRITE, MAP_PRIVATE or MAP_ANONYMOUS, -1, 0
    )
  if pages == MAP_FAILED: return false
  SITES = cast[ptr UncheckedArray[Site]](pages)  # Kernel fills them with 0, so each place is free.
  ROOM = room
  for index in 0..<room_old:
    if sites_old[index].is_taken: SITES[sites_old[index].place] = sites_old[index]
  if sites_old != nil: discard munmap(sites_old, room_old * sizeof(Site))
  true


proc noteStack*(measure: Measure, bytes: int) {.bare.} =
  ## Count work under stack that asked for it.
  ##   Error of last call of system stays as it was, though kernel refuses pages, since program can
  ##       copy between its call and its read of that error.
  let error = errno
  var site = Site(is_taken: true, measure: measure, count: 1, bytes: bytes)
  site.frames_bound = int(backtrace(addr site.frames[0], cint(FRAMES_MAX)))
  locked:
    # Quarter of table stays free, so search for place ends soon; stack that has one needs no room.
    let has_room = 4 * SITES_BOUND < 3 * ROOM
    var index = if ROOM > 0: site.place else: 0
    if ROOM > 0 and SITES[index].is_taken:
      inc SITES[index].count
      SITES[index].bytes = SITES[index].bytes +% bytes
    elif has_room or grow():
      if not has_room: index = site.place  # Table is new one, so each place moved.
      SITES[index] = site
      inc SITES_BOUND
    else:
      inc LOST[measure].count
      LOST[measure].bytes = LOST[measure].bytes +% bytes
  errno = error


proc openLock() {.noconv.} = atomicClear(addr IS_LOCKED, ATOMIC_RELEASE)
  ## Open lock in child of `fork`, whose one thread did not close it.
  ##   Other thread can have written there as program forked, so child can miss names of stacks.
  ##     Rejected: `fork` that waits for lock, since signal can fork inside this module.
  ##   Handlers of child run in order that they were given, and one of program can copy.
  ##     So this one is given as module loads, before program gives its own.

discard pthread_atfork(nil, nil, openLock)


proc startStacks*() =
  ## Forget each stack held, and have unwinder load what it needs, which takes blocks once.
  ##   Table goes back to kernel, so trace that ended keeps its pages until next one begins.
  locked:
    if SITES != nil: discard munmap(SITES, ROOM * sizeof(Site))
    SITES = nil
    ROOM = 0
    SITES_BOUND = 0
    LOST = default(typeof(LOST))
  var frames: array[2, pointer]
  discard backtrace(addr frames[0], 2)



#[ Names ]#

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
    for index in 0..<ROOM:
      if SITES[index].is_taken and SITES[index].measure == measure: sites.add SITES[index]
  let lost = LOST[measure]

  # Name each stack once, since several stacks share their routines.
  var
    named: Table[uint, Option[Routine]]
    works: seq[Caller]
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
    works.add Caller(routines: routines, count: site.count, bytes: some(site.bytes))
  if lost.count > 0: works.add Caller(count: lost.count, bytes: some(lost.bytes))
  some(works.joinCallers)
