## Count copies, fills and allocations of compiled program, from import alone.
##   Linker sends each call of `memcpy` and its kin through wrapper here (`--wrap` of GNU `ld`).
##     So no line of program changes, and code of C that program links is counted too.
##     Nim exports each wrapper by its C name, so project holds no file of C.
##   Wrapper jumps through pointer, which holds real routine until tally starts.
##     So stopped wrapper does what stub of linker did before it. Release build of gcc then runs
##         no instruction more for any call (`test_valgrind.nim`).
##       Round of 841 instructions that calls each routine takes 8 more from clang, and one of 1,342
##           takes 277 more from gcc with no optimiser (callgrind, 2026-12-24).
##     Rejected: wrapper that asks flag, which took 1.10 of time where program copies texts alone.
##
##   |--------------------------------|-----------------------|--------------------------------|
##   | Routine wrapped                | Measure               | Reason                         |
##   |--------------------------------|-----------------------|--------------------------------|
##   | `memcpy`, `memmove`            | Copies, BytesCopied   | each large copy ends there     |
##   | `__memcpy_chk`, `__memmove_chk`| Copies, BytesCopied   | gcc of Ubuntu checks size known|
##   |                                |                       | only at runtime by these       |
##   | `memset`, `__memset_chk`       | Fills, BytesFilled    | default value of large type    |
##   | `malloc`, `calloc`, `realloc`  | Allocations and bytes | `-d:useMalloc`, and code of C  |
##   |--------------------------------|-----------------------|--------------------------------|
##
##   Copy or fill that compiler writes inline makes no call, so both count at least.
##     It joins loop of copies into one call too, so bytes say more than count does.
##   Nim takes its memory with no `malloc` by default, so allocations are absent then.
##     `-d:nimAllocStats` has Nim count them itself, and keeps allocator that ships.
##       Cost: Nim counts new block alone, so list that grows in place or moves escapes.
##         It gives no bytes, and counts nothing under collector of `--mm:refc`.
##       It counts blocks of tallier too, so each routine that makes some says how many (`storing`).
##     `-d:useMalloc` counts both, and changes allocator that program runs on.
##   Memory held comes from allocator of Nim, which knows it at each moment, for thread that asks.
##     So it is whole in build with no threads alone, since each thread has heap of its own.
##     Under `-d:useMalloc` nobody knows it, so it is absent.
##   Each thread counts in block of its own, and reader sums blocks.
##     So no count races, and program that waits on its threads reads work of each.
##     Rejected: one count for all with atomic add, which took 8 ns for each copy while measuring.
##     Cost: work of thread in background falls in stage that main thread has open.
##   Reader can ask for routine behind each count too, and wrapper then reads stack
##       (`stacks_program.nim`).
##   `counters.nim` takes this module where linker is known to hold `--wrap`, i.e. on Linux alone.
##     C library must hold each routine wrapped, as glibc does. With musl, linker stops at
##         `__real___memcpy_chk`, and nobody asked for it yet.

{.experimental: "strictFuncs".}

import std/options
when compileOption("exceptions", "goto"):
  from system {.all.} import nimErrorFlag  # Tells that exception flies, and is private there.

import ./[measures, routines, stacks_program]


{.passL: "-Wl,--wrap=memcpy,--wrap=memmove,--wrap=memset,--wrap=malloc,--wrap=calloc".}
{.passL: "-Wl,--wrap=realloc,--wrap=__memcpy_chk,--wrap=__memmove_chk,--wrap=__memset_chk".}


const  #  Choose who counts allocations, and bound threads.
  IS_COUNTED_BY_NIM =
    defined(nimAllocStats) and defined(gcDestructors) and not defined(useMalloc)
    ## Say whether Nim counts allocations that no call of `malloc` shows.
    ##   Collector of `--mm:refc` takes its memory past that count.
  THREADS_MAX = 64
    ## Bound threads with block of their own; each later one shares last block, by atomic add.


type  #  Define what one thread counted.
  MeasureCounted = range[Measure.Copies..Measure.BytesAllocated]
    ## Define measures that wrappers count.

  Block = object  ## Define counts of one thread, alone on its cache line.
    counts {.align: 64.}: array[MeasureCounted, int]

  Storage* = object  ## Define memory that one tally keeps, left out of what program holds.
    bytes: int


var  #  Hold counts and readers, global since linker reaches wrappers from everywhere.
  READERS = 0  ## Count tallies that measure, since two can cut same time.
  TRACERS = 0  ## Count tallies that ask for routine behind each count.
  TRACES = 0  ## Count traces begun, each of which forgets one before.
  BLOCKS: array[THREADS_MAX, Block]
  BLOCKS_CLAIMED = 0  ## Count threads that asked for block.
  BLOCK_MINE {.threadvar.}: ptr Block  ## Locate block of this thread, once it counted.
  DEPTH_QUIET {.threadvar.}: int  ## Count open stretches of tallier's own work.
  BLOCKS_OWN = 0  ## Count blocks that Nim counted for tallier itself.
  BYTES_OWN {.threadvar.}: int  ## Hold memory that tallier itself keeps, for thread that asks.
  SIZE_CONTROL {.volatile.} = 48  ## Hold size that compiler cannot see, for control.



#[ Storage ]#

when defined(gcDestructors):  # Collector frees storage some time later, so nobody can say when.
  proc `=destroy`*(storage: Storage) = BYTES_OWN -= storage.bytes
    ## Take storage back into what program holds, as its tally dies and gives memory back.
  proc `=copy`*(storage: var Storage, source: Storage) =
    ## Leave storage of copied tally out too, in place of what stood there.
    BYTES_OWN += source.bytes - storage.bytes
    storage.bytes = source.bytes



#[ Counts ]#

# Mark routine that runs inside wrapper, where frame of trace would cost each call.
#   Pragma can hold none against checks, so sums below wrap (`+%`) and sizes are cast.
#     Check that failed would raise in program itself.
#   It looks at no flag of exception (`quirky`), since program can copy while one flies.
#     Nim leaves that flag set in `finally` that calls nothing that can raise, and in destructor.
#     Wrapper that looked at it would leave after its count, and never make copy itself.
{.pragma: bare, quirky, raises: [], stackTrace: off.}


proc claimBlock() {.bare.} =
  ## Give this thread block of its own, or last one once each is taken.
  let index = atomicFetchAdd(addr BLOCKS_CLAIMED, 1, ATOMIC_RELAXED)
  BLOCK_MINE = addr BLOCKS[min(index, THREADS_MAX - 1)]


proc trace(measure: Measure, bytes: int) {.bare, noinline.} =
  ## Keep stack behind count, with work of unwinder left out.
  inc DEPTH_QUIET
  noteStack(measure, bytes)
  dec DEPTH_QUIET


proc charge(measure, measure_bytes: MeasureCounted; bytes: csize_t) {.bare, noinline.} =
  ## Count one call and its bytes in block of this thread.
  ##   Store is atomic with no ordering, so reader on other thread sees no half of it.
  ##   Trace comes last and apart, so count alone keeps no register for it.
  if DEPTH_QUIET > 0: return
  if BLOCK_MINE == nil: claimBlock()
  let (count, sum) = (addr BLOCK_MINE.counts[measure], addr BLOCK_MINE.counts[measure_bytes])
  if BLOCK_MINE == addr BLOCKS[THREADS_MAX-1]:
    discard atomicFetchAdd(count, 1, ATOMIC_RELAXED)
    discard atomicFetchAdd(sum, cast[int](bytes), ATOMIC_RELAXED)
  else:
    atomicStoreN(count, count[] +% 1, ATOMIC_RELAXED)
    atomicStoreN(sum, sum[] +% cast[int](bytes), ATOMIC_RELAXED)
  if TRACERS > 0: trace(measure, cast[int](bytes))



#[ Wrappers ]#

# Mark routine that linker keeps under its real name, and one that it calls in its place.
{.pragma: real, cdecl, raises: [].}
{.pragma: wrapper, cdecl, noinit, quirky, raises: [], stackTrace: off.}

type  #  Define shape of each routine wrapped.
  Copier = proc(into, source: pointer, bytes: csize_t): pointer {.real.}
    ## Define `memcpy` and `memmove`.
  CopierChecked = proc(into, source: pointer; bytes, room: csize_t): pointer {.real.}
    ## Define both, where they check room.
  Filler = proc(into: pointer, value: cint, bytes: csize_t): pointer {.real.}
    ## Define `memset`.
  FillerChecked = proc(into: pointer, value: cint; bytes, room: csize_t): pointer {.real.}
    ## Define it where it checks room.
  Allocator = proc(bytes: csize_t): pointer {.real.}
    ## Define `malloc`.
  AllocatorZero = proc(count, bytes: csize_t): pointer {.real.}
    ## Define `calloc`.
  Reallocator = proc(old: pointer, bytes: csize_t): pointer {.real.}
    ## Define `realloc`.


proc copyReal(into, source: pointer, bytes: csize_t): pointer {.real, importc: "__real_memcpy".}
  ## Reach `memcpy` of C library.
proc moveReal(into, source: pointer, bytes: csize_t): pointer {.real, importc: "__real_memmove".}
  ## Reach `memmove` of C library.
proc fillReal(into: pointer, value: cint, bytes: csize_t): pointer {.
  real, importc: "__real_memset"
.}
  ## Reach `memset` of C library.
proc copyCheckedReal(into, source: pointer; bytes, room: csize_t): pointer {.
  real, importc: "__real___memcpy_chk"
.}
  ## Reach `memcpy` that checks room.
proc moveCheckedReal(into, source: pointer; bytes, room: csize_t): pointer {.
  real, importc: "__real___memmove_chk"
.}
  ## Reach `memmove` that checks room.
proc fillCheckedReal(into: pointer, value: cint; bytes, room: csize_t): pointer {.
  real, importc: "__real___memset_chk"
.}
  ## Reach `memset` that checks room.
proc allocateReal(bytes: csize_t): pointer {.real, importc: "__real_malloc".}
  ## Reach `malloc` of C library.
proc allocateZeroReal(count, bytes: csize_t): pointer {.real, importc: "__real_calloc".}
  ## Reach `calloc` of C library.
proc reallocateReal(old: pointer, bytes: csize_t): pointer {.real, importc: "__real_realloc".}
  ## Reach `realloc` of C library.


# Declare real routines above variables that open with them, where Nim would declare them below.
{.emit: """/*TYPESECTION*/
NIM_EXTERNC void* __real_memcpy(void*, void*, size_t);
NIM_EXTERNC void* __real_memmove(void*, void*, size_t);
NIM_EXTERNC void* __real_memset(void*, int, size_t);
NIM_EXTERNC void* __real___memcpy_chk(void*, void*, size_t, size_t);
NIM_EXTERNC void* __real___memmove_chk(void*, void*, size_t, size_t);
NIM_EXTERNC void* __real___memset_chk(void*, int, size_t, size_t);
NIM_EXTERNC void* __real_malloc(size_t);
NIM_EXTERNC void* __real_calloc(size_t, size_t);
NIM_EXTERNC void* __real_realloc(void*, size_t);
""".}


var  #  Hold where each wrapper goes now: real routine, or counted one while tally measures.
  COPY {.codegenDecl: "$# $# = __real_memcpy".}: Copier
    ## Hold real `memcpy` at first; C sets it as program loads, since copies come before Nim runs.
  MOVE {.codegenDecl: "$# $# = __real_memmove".}: Copier
  FILL {.codegenDecl: "$# $# = __real_memset".}: Filler
  COPY_CHECKED {.codegenDecl: "$# $# = __real___memcpy_chk".}: CopierChecked
  MOVE_CHECKED {.codegenDecl: "$# $# = __real___memmove_chk".}: CopierChecked
  FILL_CHECKED {.codegenDecl: "$# $# = __real___memset_chk".}: FillerChecked
  ALLOCATE {.codegenDecl: "$# $# = __real_malloc".}: Allocator
  ALLOCATE_ZERO {.codegenDecl: "$# $# = __real_calloc".}: AllocatorZero
  REALLOCATE {.codegenDecl: "$# $# = __real_realloc".}: Reallocator


proc copyWrapped(into, source: pointer, bytes: csize_t): pointer {.
  wrapper, exportc: "__wrap_memcpy"
.} = COPY(into, source, bytes)
  ## Stand for `memcpy` in each call of program.
proc moveWrapped(into, source: pointer, bytes: csize_t): pointer {.
  wrapper, exportc: "__wrap_memmove"
.} = MOVE(into, source, bytes)
  ## Stand for `memmove`.
proc fillWrapped(into: pointer, value: cint, bytes: csize_t): pointer {.
  wrapper, exportc: "__wrap_memset"
.} = FILL(into, value, bytes)
  ## Stand for `memset`.
proc copyCheckedWrapped(into, source: pointer; bytes, room: csize_t): pointer {.
  wrapper, exportc: "__wrap___memcpy_chk"
.} = COPY_CHECKED(into, source, bytes, room)
  ## Stand for `memcpy` that checks room.
proc moveCheckedWrapped(into, source: pointer; bytes, room: csize_t): pointer {.
  wrapper, exportc: "__wrap___memmove_chk"
.} = MOVE_CHECKED(into, source, bytes, room)
  ## Stand for `memmove` that checks room.
proc fillCheckedWrapped(into: pointer, value: cint; bytes, room: csize_t): pointer {.
  wrapper, exportc: "__wrap___memset_chk"
.} = FILL_CHECKED(into, value, bytes, room)
  ## Stand for `memset` that checks room.
proc allocateWrapped(bytes: csize_t): pointer {.wrapper, exportc: "__wrap_malloc".} =
  ## Stand for `malloc`.
  ALLOCATE(bytes)
proc allocateZeroWrapped(count, bytes: csize_t): pointer {.wrapper, exportc: "__wrap_calloc".} =
  ## Stand for `calloc`.
  ALLOCATE_ZERO(count, bytes)
proc reallocateWrapped(old: pointer, bytes: csize_t): pointer {.
  wrapper, exportc: "__wrap_realloc"
.} = REALLOCATE(old, bytes)
  ## Stand for `realloc`.



#[ Counted Routines ]#

proc copyCounted(into, source: pointer, bytes: csize_t): pointer {.wrapper.} =
  ## Count one copy, then make it.
  charge(Measure.Copies, Measure.BytesCopied, bytes)
  copyReal(into, source, bytes)


proc moveCounted(into, source: pointer, bytes: csize_t): pointer {.wrapper.} =
  ## Count one copy whose ends may overlap, then make it.
  charge(Measure.Copies, Measure.BytesCopied, bytes)
  moveReal(into, source, bytes)


proc fillCounted(into: pointer, value: cint, bytes: csize_t): pointer {.wrapper.} =
  ## Count one fill, then make it.
  charge(Measure.Fills, Measure.BytesFilled, bytes)
  fillReal(into, value, bytes)


proc copyCheckedCounted(into, source: pointer; bytes, room: csize_t): pointer {.wrapper.} =
  ## Count one copy whose room is checked, then make it.
  charge(Measure.Copies, Measure.BytesCopied, bytes)
  copyCheckedReal(into, source, bytes, room)


proc moveCheckedCounted(into, source: pointer; bytes, room: csize_t): pointer {.wrapper.} =
  ## Count one copy whose ends may overlap and whose room is checked, then make it.
  charge(Measure.Copies, Measure.BytesCopied, bytes)
  moveCheckedReal(into, source, bytes, room)


proc fillCheckedCounted(into: pointer, value: cint; bytes, room: csize_t): pointer {.wrapper.} =
  ## Count one fill whose room is checked, then make it.
  charge(Measure.Fills, Measure.BytesFilled, bytes)
  fillCheckedReal(into, value, bytes, room)


proc allocateCounted(bytes: csize_t): pointer {.wrapper.} =
  ## Ask for block, then count it.
  ##   One that C library refuses counts nowhere, and nor does one below.
  ##     Program can ask for `high(csize_t)` bytes, and no sum would hold them beside others.
  result = allocateReal(bytes)
  if result != nil: charge(Measure.Allocations, Measure.BytesAllocated, bytes)


proc allocateZeroCounted(count, bytes: csize_t): pointer {.wrapper.} =
  ## Ask for block of zeros, then count it.
  result = allocateZeroReal(count, bytes)
  if result != nil: charge(Measure.Allocations, Measure.BytesAllocated, count * bytes)


proc reallocateCounted(old: pointer, bytes: csize_t): pointer {.wrapper.} =
  ## Ask for block that grows or shrinks, then count it as new one.
  result = reallocateReal(old, bytes)
  if result != nil: charge(Measure.Allocations, Measure.BytesAllocated, bytes)


proc route(is_counting: bool) =
  ## Send each wrapper to counted routine, or to real one.
  if is_counting:
    COPY = copyCounted
    MOVE = moveCounted
    FILL = fillCounted
    COPY_CHECKED = copyCheckedCounted
    MOVE_CHECKED = moveCheckedCounted
    FILL_CHECKED = fillCheckedCounted
    ALLOCATE = allocateCounted
    ALLOCATE_ZERO = allocateZeroCounted
    REALLOCATE = reallocateCounted
  else:
    COPY = copyReal
    MOVE = moveReal
    FILL = fillReal
    COPY_CHECKED = copyCheckedReal
    MOVE_CHECKED = moveCheckedReal
    FILL_CHECKED = fillCheckedReal
    ALLOCATE = allocateReal
    ALLOCATE_ZERO = allocateZeroReal
    REALLOCATE = reallocateReal



#[ Reader ]#

func unseen*(): set[Unseen] = {Unseen.Painting}
  ## List work that no figure shows here.


proc countNim(): int =
  ## Read count of allocations that Nim keeps itself, 0 where build has it keep none.
  ##   Object of Nim hides its two fields, so cast reads first one.
  ##     Suite holds that field to count of blocks made (`test_counters`).
  when IS_COUNTED_BY_NIM: cast[array[2, int]](getAllocStats())[0] else: 0


proc openQuiet*() {.enforceNoRaises, inline.} = inc DEPTH_QUIET
  ## Open stretch of tallier's own work, of which wrappers count nothing.
  ##   Program can open one while exception flies, and Nim would then leave before it closes.
  ##     So routine holds `enforceNoRaises`, since its sum has check that Nim would look at.
  ##   Nim counts its blocks through it, where it counts them, so such stretch makes none; take
  ##       `storing` for one that does.
  ##     Rejected: growth of that count taken off, which took blocks of each other thread too.
  ##     Suite of tallies holds that no stage, unit or sum makes block (`test_tallies.nim`).


proc closeQuiet*() {.inline.} = dec DEPTH_QUIET
  ## Close stretch of tallier's own work.


proc readCounts*(into: var Amounts) =
  ## Write running count of each measure but time, over each thread.
  for measure in MeasureCounted:
    var sum = 0
    for index in 0..<min(BLOCKS_CLAIMED, THREADS_MAX):
      sum += atomicLoadN(addr BLOCKS[index].counts[measure], ATOMIC_RELAXED)
    into[measure] = float(sum)
  into[Measure.BytesHeld] = float(getOccupiedMem() - BYTES_OWN)
  into[Measure.Allocations] += float(countNim() - BLOCKS_OWN)


proc holdFlag(): bool {.inline.} =
  ## Put away flag that says whether exception flies, and tell what it said.
  when compileOption("exceptions", "goto"):
    result = nimErrorFlag()[]
    nimErrorFlag()[] = false


proc giveFlag(is_flying: bool) {.inline.} =
  ## Put flag back.
  when compileOption("exceptions", "goto"):
    if is_flying: nimErrorFlag()[] = true


template quietly*(body: untyped) =
  ## Run work of tallier itself, of which nothing is counted.
  ##   Program can open or close stage while exception flies, as destructor does.
  ##     Nim leaves each routine there after its first call, and count would stay off for good.
  ##     So work runs with flag put away, as `finally` runs that Nim shelters itself.
  ##   Body raises nothing, since count would then stay off.
  let is_flying = holdFlag()
  openQuiet()
  body
  closeQuiet()
  giveFlag(is_flying)


template storing*(storage: var Storage, blocks: int, body: untyped) =
  ## Run work of tallier itself that makes so many blocks and keeps them, and count none of it.
  ##   Storage of tally remembers its bytes, so they come back to count as tally dies.
  ##   Growth of count of Nim would hold blocks of other threads too, so caller says how many.
  let held = getOccupiedMem()
  quietly: body
  when IS_COUNTED_BY_NIM: BLOCKS_OWN += blocks
  let grown = getOccupiedMem() - held
  BYTES_OWN += grown
  storage.bytes += grown


template quiet*(work: untyped): untyped =
  ## Get value of work of tallier itself, of which nothing is counted.
  ##   Value goes straight to where caller wants it, before stretch closes, so no copy counts.
  ##   Flag of exception stays as it is, and Nim leaves after `try` where it is set.
  ##     Rejected: flag put away as above. Nim gave back flag of its own after `finally`, which
  ##         said that nothing flies, and exception of program was gone.
  openQuiet()
  try: work
  finally: closeQuiet()


proc control(into, source: pointer, bytes: int): seq[byte] {.noinline.} =
  ## Copy, fill and make list once each, at size that compiler cannot see, and give list.
  ##   List takes block as program does, which `alloc` does not under each collector.
  ##   Empty line of assembler takes each pointer, so compiler keeps work that nobody reads.
  copyMem(into, source, bytes)
  zeroMem(source, bytes)
  result = newSeq[byte](bytes)
  let made = addr result[0]
  {.emit: """__asm__ volatile("" : : "r"(`into`), "r"(`source`), "r"(`made`) : "memory");""".}


proc startCounters*(
  should_trace = false
): tuple[coverage: Coverages, gaps: array[Measure, set[Gap]]] =
  ## Start to count, and say which counters rose under control.
  ##   Tracing also keeps stack behind each count, from first tally that asks for it.
  ##   Control counts in block of this thread, which alone is read and then put back.
  ##     So work of other threads proves nothing, and tally that measures already sees no control.
  openQuiet()
  inc READERS
  route(is_counting = true)
  if BLOCK_MINE == nil: claimBlock()
  let
    counts = BLOCK_MINE.counts
    blocks = countNim()
    held = getOccupiedMem()
    depth = DEPTH_QUIET
    tracers = TRACERS
  var
    into, source: array[64, byte]
    has_risen: array[Measure, bool]

  # Run control as program runs, and see what rose.
  DEPTH_QUIET = 0
  TRACERS = 0
  let made {.used.} =  # Keeps its list until memory held is read below.
    control(addr into, addr source, SIZE_CONTROL)
  DEPTH_QUIET = depth
  TRACERS = tracers
  if should_trace:
    if TRACERS == 0:
      startStacks()
      inc TRACES
    inc TRACERS
  for measure in MeasureCounted:
    let risen = BLOCK_MINE.counts[measure] - counts[measure]
    has_risen[measure] = risen > 0
    discard atomicFetchSub(addr BLOCK_MINE.counts[measure], risen, ATOMIC_RELAXED)
  has_risen[Measure.BytesHeld] = getOccupiedMem() > held
  if countNim() > blocks:
    has_risen[Measure.Allocations] = true
    inc BLOCKS_OWN

  # Say how far each count reaches.
  result.coverage[Measure.Time] = Coverage.Whole
  for measure in Measure.Copies..Measure.BytesFilled:
    result.gaps[measure] = {if has_risen[measure]: Gap.Compiler else: Gap.Build}
    if has_risen[measure]: result.coverage[measure] = Coverage.Least
  for measure in Measure.Allocations..Measure.BytesHeld:
    if has_risen[measure]: result.coverage[measure] = Coverage.Whole
    else: result.gaps[measure] = {Gap.Build}
  if IS_COUNTED_BY_NIM and has_risen[Measure.Allocations]:  # Misses each list that grows.
    result.coverage[Measure.Allocations] = Coverage.Least
    result.gaps[Measure.Allocations] = {Gap.Build}
  if compileOption("threads") and has_risen[Measure.BytesHeld]:
    result.coverage[Measure.BytesHeld] = Coverage.Least
    result.gaps[Measure.BytesHeld] = {Gap.Threads}
  for measure in Measure.Elements..Measure.high: result.gaps[measure] = {Gap.Target}
  closeQuiet()


proc numberTrace*(): int = TRACES
  ## Get number of trace whose stacks are held, so tally can tell whether it is its own still.


proc readCallers*(measure: Measure): Option[seq[Caller]] =
  ## Name routines behind each count of measure, none where nothing here can tell.
  ##   Count that Nim keeps itself passes no wrapper, so nobody stands behind its blocks.
  case measure
  of Measure.Copies, Measure.BytesCopied: stacks_program.readCallers(Measure.Copies)
  of Measure.Fills, Measure.BytesFilled: stacks_program.readCallers(Measure.Fills)
  of Measure.Allocations, Measure.BytesAllocated:
    if IS_COUNTED_BY_NIM: none(seq[Caller])
    else: stacks_program.readCallers(Measure.Allocations)
  else: none(seq[Caller])


proc stopCounters*(should_trace = false) =
  ## Stop to count, once no tally reads.
  if should_trace: TRACERS = max(0, TRACERS - 1)
  READERS = max(0, READERS - 1)
  if READERS == 0: route(is_counting = false)
