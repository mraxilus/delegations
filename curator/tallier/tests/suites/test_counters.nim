## Test counts of compiled program against work whose copies and bytes are known.
##   Counters run on real program, so each law holds for flags that built this suite alone.
##     Stub gives them as matrix: each allocator, with checks and without.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[locks, typedthreads, unittest]

import ../../src/tallier/[counters, measures]
import ./works


const  #  Bound work of suite.
  TIMES = 1000  ## Count copies of each case.
  THREADS = 70  ## Count threads, more than have block of their own.
  BLOCKS_MADE = 200_000  ## Count blocks that thread makes while other one runs quiet work.
  TEXTS = 2000  ## Count short texts copied, as trial of #1698 did.


type  #  Define what copy moves in case as found.
  Multi = object  ## Define object of 128 bytes, as multivector of trial is.
    coefficients: array[16, float]


var  #  Hold work of suite, global so compiler cannot leave it out.
  POOL, SHOWN: array[1000, Multi]
  BYTES_LATE {.volatile.} = 16  ## Hold size of copy known only at runtime.
  TEXTS_FROM, TEXTS_INTO: seq[string]
  INTO, FROM: array[THREADS, array[4096, byte]]
  LOCK: Lock  ## Guard count of threads below.
  CHANGED: Cond  ## Tell each thread of change of it.
  THREADS_READY = 0  ## Count times that thread came to gate.
  GATE = 0  ## Hold number of gate that stands open.
  IS_MAKING {.volatile.} = false  ## Say that thread makes blocks still.


proc copyLate(times: int) {.noinline.} =
  ## Copy so often, at size known only at runtime, into object whose room compiler knows.
  ##   That is `works.nim` of trial, found on 2026-12-24: gcc of Ubuntu sends it to `__memcpy_chk`.
  for index in 0..<times:
    copyMem(addr SHOWN[index mod 900], addr POOL[index mod 900], BYTES_LATE)


proc standAt(gate: int) =
  ## Tell that thread stands at gate, and wait until it opens.
  withLock LOCK:
    inc THREADS_READY
    broadcast(CHANGED)
    while GATE < gate: wait(CHANGED, LOCK)


proc awaitThreads(count: int) =
  ## Wait until threads came to gates so often.
  withLock LOCK:
    while THREADS_READY < count: wait(CHANGED, LOCK)


proc open(gate: int) =
  ## Open gate.
  withLock LOCK:
    GATE = gate
    broadcast(CHANGED)


proc shutGates() =
  ## Shut each gate again, for next case.
  THREADS_READY = 0
  GATE = 0


proc workThread(index: int) {.thread.} =
  ## Copy so often in thread of its own, between two gates.
  ##   Allocator of Nim copies region of 10,920 bytes as thread starts or ends, now and then.
  ##     So counts are read while each thread stands at gate, and never around its life.
  standAt(1)
  for _ in 0..<TIMES: copyMem(addr INTO[index], addr FROM[index], BYTES_LATE)
  standAt(2)


proc makeThread(blocks: int) {.thread.} =
  ## Make and drop so many blocks in thread of its own, between two gates.
  standAt(1)
  for _ in 0..<blocks: dealloc(alloc(BYTES_LATE))
  IS_MAKING = false
  standAt(2)


proc holdThread(unread: int) {.thread.} =
  ## Hold one block in thread of its own, between two gates.
  standAt(1)
  let held = alloc(BYTES_LATE)
  standAt(2)
  dealloc(held)


template taken(body: untyped): Amounts =
  ## Get what body took.
  var before, after: Amounts
  quietly: readCounts(before)
  body
  quietly:
    readCounts(after)
    for measure in Measure: after[measure] -= before[measure]
  after


initLock(LOCK)
initCond(CHANGED)


suite "Internal: Counters":
  setup:
    let (coverage, gaps) = startCounters()

  teardown:
    stopCounters()


  test "each measure of this target counts under control, and else says why not":
    check coverage[Measure.Time] == Coverage.Whole
    for measure in Measure.Copies..Measure.BytesFilled:
      check coverage[measure] == Coverage.Least
      check gaps[measure] == {Gap.Compiler}
    for measure in Measure:
      check (coverage[measure] == Coverage.Whole) == (gaps[measure] == {})
    for measure in Measure.Elements..Measure.SizesRead:
      check coverage[measure] == Coverage.Absent
      check gaps[measure] == {Gap.Target}
    if not defined(useMalloc):  # Found by reviewer on 2026-12-24: whole, though thread hid 8 MB.
      check coverage[Measure.BytesHeld] ==
        (if compileOption("threads"): Coverage.Least else: Coverage.Whole)
      check gaps[Measure.BytesHeld] == (if compileOption("threads"): {Gap.Threads} else: {})
    else: check coverage[Measure.BytesHeld] == Coverage.Absent
    when defined(useMalloc):
      check coverage[Measure.Allocations] == Coverage.Whole
      check coverage[Measure.BytesAllocated] == Coverage.Whole
    elif defined(nimAllocStats):
      check coverage[Measure.Allocations] == Coverage.Whole
      check coverage[Measure.BytesAllocated] == Coverage.Absent
    else:
      check coverage[Measure.Allocations] == Coverage.Absent
      check gaps[Measure.Allocations] == {Gap.Build}


  test "copy and fill count once each, with their bytes":
    let copied = taken:
      for _ in 0..<TIMES: copyOnce()
    check copied[Measure.Copies] == float(TIMES)
    check copied[Measure.BytesCopied] == float(TIMES) * BYTES_COPIED_ONCE
    check copied[Measure.Fills] == 0.0
    let filled = taken:
      for _ in 0..<TIMES: fillOnce()
    check filled[Measure.Fills] == float(TIMES)
    check filled[Measure.BytesFilled] == float(TIMES) * BYTES_COPIED_ONCE
    check filled[Measure.Copies] == 0.0


  test "copy whose size is known only at runtime counts, as gcc of Ubuntu checks its room":
    for bytes in [1, 16, 64, 128]:
      BYTES_LATE = bytes
      let copied = taken: copyLate(TIMES)
      check copied[Measure.Copies] == float(TIMES)
      check copied[Measure.BytesCopied] == float(TIMES * bytes)


  test "copy of texts counts each text, and block of each where build counts blocks":
    quietly:
      for index in 0..<TEXTS: TEXTS_FROM.add "text number " & $index
    let copied = taken: TEXTS_INTO = TEXTS_FROM
    check copied[Measure.Copies] == float(TEXTS)
    check copied[Measure.BytesCopied] == 32_890.0  # each text and its closing zero (#1698)
    if coverage[Measure.Allocations] == Coverage.Whole:
      check copied[Measure.Allocations] == float(TEXTS + 1)


  test "memory held grows by what program keeps, and falls as it gives that back":
    if coverage[Measure.BytesHeld] == Coverage.Absent: skip()  # `malloc` tells no such figure.
    else:
      var kept: seq[seq[byte]]
      let grown = taken:
        for _ in 0..<100: kept.add newSeq[byte](1000)
      check grown[Measure.BytesHeld] >= 100_000.0  # each block takes few bytes more than asked
      let fallen = taken: kept = @[]
      check fallen[Measure.BytesHeld] == -grown[Measure.BytesHeld]


  test "memory held leaves out what other thread holds, so it claims no whole":
    if coverage[Measure.BytesHeld] == Coverage.Absent: skip()  # `malloc` tells no such figure.
    else:
      var thread: Thread[int]
      BYTES_LATE = 100_000
      shutGates()
      createThread(thread, holdThread, 0)
      awaitThreads(1)
      let grown = taken:
        open(1)
        awaitThreads(2)
      open(2)
      joinThread(thread)
      check grown[Measure.BytesHeld] == 0.0


  test "quiet work and stopped counters count nothing":
    let quiet = taken: quietly: copyOnce()
    check quiet[Measure.Copies] == 0.0
    stopCounters()
    let stopped = taken: copyOnce()
    check stopped[Measure.Copies] == 0.0
    discard startCounters()


  test "counters run until each reader stops":
    discard startCounters()
    stopCounters()
    let copied = taken: copyOnce()
    check copied[Measure.Copies] == 1.0


  test "threads lose no copy, those past last block too":
    var threads: array[THREADS, Thread[int]]
    BYTES_LATE = 3000
    shutGates()
    for index in 0..<THREADS: createThread(threads[index], workThread, index)
    awaitThreads(THREADS)
    let copied = taken:
      open(1)
      awaitThreads(2 * THREADS)
    open(2)
    joinThreads(threads)
    check copied[Measure.Copies] == float(THREADS * TIMES)
    check copied[Measure.BytesCopied] == float(THREADS * TIMES * 3000)


  test "thread loses no block while other one runs work of tallier":
    # Found by reviewer on 2026-12-24: count read 33,560 of 4,000,000 blocks, and claimed whole.
    #   Stage of tally opens and closes such quiet stretch four times.
    if coverage[Measure.Allocations] != Coverage.Whole: skip()  # Nobody counts blocks here.
    else:
      var
        thread: Thread[int]
        stretches = 0
      BYTES_LATE = 48
      shutGates()
      createThread(thread, makeThread, BLOCKS_MADE)
      awaitThreads(1)
      IS_MAKING = true
      let made = taken:
        open(1)
        while IS_MAKING:
          quietly: inc stretches
        awaitThreads(2)
      open(2)
      joinThread(thread)
      check stretches > 0
      check made[Measure.Allocations] == float(BLOCKS_MADE)
