## Test counts of compiled program where other threads work beside one that asks.
##   Each case waits at gates, so counts are read while no thread starts or ends.

{.experimental: "strictFuncs".}

import std/unittest

import ../../src/tallier/counters


const  #  Bound work of suite.
  TIMES = 1000  ## Count copies of each thread.
  THREADS = 70  ## Count threads, more than have block of their own.
  BLOCKS_HELD = 1000  ## Count blocks that thread makes while other one holds quiet stretch open.
  STRETCHES = 100_000  ## Count quiet stretches of other thread, some ms, as thread makes blocks.


when compileOption("threads"):
  import std/[locks, options, typedthreads]

  import ../../src/tallier/[measures, routines]
  import ./works

  var  #  Hold work of suite, global since each thread reaches it.
    INTO, FROM: array[THREADS, array[4096, byte]]
    BYTES_LATE {.volatile.} = 16  ## Hold size known only at runtime.
    LOCK: Lock  ## Guard count of threads below.
    CHANGED: Cond  ## Tell each thread of change of it.
    THREADS_READY = 0  ## Count times that thread came to gate.
    GATE = 0  ## Hold number of gate that stands open.
    BLOCKS_MADE = 0  ## Count blocks that thread made, read once it stands at gate.
    IS_MAKING {.volatile.} = false  ## Say that thread makes blocks still.
    STRETCHES_RUN {.volatile.} = 0  ## Count quiet stretches that other thread ran meanwhile.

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
    ## Make and drop so many blocks in thread of its own, then more beside stretches of other one.
    ##   Second loop ends by those stretches, since bound of its own came first on loaded machine.
    standAt(1)
    for _ in 0..<blocks: dealloc(alloc(BYTES_LATE))
    standAt(2)
    BLOCKS_MADE = blocks
    while STRETCHES_RUN < STRETCHES:
      dealloc(alloc(BYTES_LATE))
      inc BLOCKS_MADE
    IS_MAKING = false
    standAt(3)

  proc holdThread(unread: int) {.thread.} =
    ## Hold one block in thread of its own, between two gates.
    standAt(1)
    let held = alloc(BYTES_LATE)
    standAt(2)
    dealloc(held)

  initLock(LOCK)
  initCond(CHANGED)



suite "Internal: Threads":
  setup:
    let (coverage, _) = startCounters()

  teardown:
    stopCounters()


  test "memory held leaves out what other thread holds, so it claims no whole":
    when not compileOption("threads"): skip()  # Build holds no thread.
    else:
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


  test "threads lose no copy, those past last block too":
    when not compileOption("threads"): skip()  # Build holds no thread.
    else:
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


  test "callers of each thread sum to what threads copied":
    when not compileOption("threads"): skip()  # Build holds no thread.
    else:
      var threads: array[THREADS, Thread[int]]
      BYTES_LATE = 3000
      shutGates()
      discard startCounters(should_trace = true)
      for index in 0..<THREADS: createThread(threads[index], workThread, index)
      awaitThreads(THREADS)
      let copied = taken:
        open(1)
        awaitThreads(2 * THREADS)
      open(2)
      joinThreads(threads)
      stopCounters(should_trace = true)
      var count = 0
      for caller in readCallers(Measure.Copies).get:
        if caller.routines.len > 0 and caller.routines[0].name == "workThread":
          count += caller.count
      check copied[Measure.Copies] == float(THREADS * TIMES)
      check count == THREADS * TIMES


  test "thread loses no block while other one runs work of tallier":
    when not compileOption("threads"): skip()  # Build holds no thread.
    else:
      # Found by reviewer on 2026-12-24: count read 33,560 of 4,000,000 blocks, and claimed whole.
      #   Stage of tally opens and closes such quiet stretch four times.
      if coverage[Measure.Allocations] == Coverage.Absent: skip()  # Nobody counts blocks here.
      else:
        var thread: Thread[int]
        BYTES_LATE = 48
        (BLOCKS_MADE, STRETCHES_RUN, IS_MAKING) = (0, 0, true)
        shutGates()
        createThread(thread, makeThread, BLOCKS_HELD)
        awaitThreads(1)
        let made = taken:
          # Hold one stretch open while thread works, which needs no luck of scheduler.
          quietly:
            open(1)
            awaitThreads(2)
          # Open and close many beside its work, so that both write at once.
          open(2)
          while IS_MAKING:
            quietly: inc STRETCHES_RUN
          awaitThreads(3)
        open(3)
        joinThread(thread)
        check made[Measure.Allocations] == float(BLOCKS_MADE)
