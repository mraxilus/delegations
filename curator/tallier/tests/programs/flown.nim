## Copy in `finally` while exception flies, on each of several threads, and trace each copy.
##   Prints copies that were made, those that trace names, and those that count after it.
##   Copies come from more stacks than first table holds, so table grows while exception flies.
##   Program also asks for block that C library refuses, and calls as deep as Nim lets it.
##     Either one would raise or stop, where work of trace took part in it.

{.experimental: "strictFuncs".}

import std/[options, typedthreads]

import ../../src/tallier


type Stage {.pure.} = enum Work
  ## Define stage of program.


const  #  Bound work of program.
  THREADS = 3  ## Count threads, beside one that waits for them.
  DEPTH = 12  ## Count steps of path, two ways each.
  PATHS = 1 shl DEPTH  ## Count paths, each with stack of its own, on each thread.
  DEPTH_MOST = 1_997  ## Count calls inside each other that build with traces of Nim lets stand.


var  #  Hold work of program, global so compiler cannot leave it out.
  TALLY_FLOWN: Tally[Stage]
  FROM, INTO: array[THREADS, array[4096, byte]]
  SIZE {.volatile.} = 1_600  ## Hold size that compiler cannot see.
  STEPS {.threadvar.}: int  ## Count calls, as work that stands last in each routine.
  MADE: array[THREADS, int]  ## Count copies that brought their bytes.
  TIMES_REFUSED {.volatile.} = 4  ## Count blocks refused, unseen, so one line asks for each.


proc malloc(bytes: csize_t): pointer {.cdecl, importc, header: "<stdlib.h>".}
  ## Ask C library for block.


proc copyFlown(index: int) {.noinline, quirky.} =
  ## Copy bytes of thread.
  copyMem(addr INTO[index], addr FROM[index], SIZE)
  inc STEPS


proc branch(index, depth, path: int) {.noinline, quirky.} =
  ## Copy at end of path of its own.
  ##   Calls differ in work after them, else compiler makes one call of both.
  if depth == 0: copyFlown(index)
  elif (path and 1) == 0: branch(index, depth - 1, path shr 1)
  else:
    branch(index, depth - 1, path shr 1)
    dec STEPS
  inc STEPS


proc fly(index: int) {.thread.} =
  ## Copy along each path in one `finally`, while exception flies, and see whether bytes came.
  ##   New exception fills memory, so one for each path would make table grow before it flies.
  try:
    try: raise newException(ValueError, "Program has exception fly.")
    finally:
      for path in 0..<PATHS:
        INTO[index][0] = 1
        branch(index, DEPTH, path)
        if INTO[index][0] == 0: inc MADE[index]
  except ValueError: discard


proc askRefused(bytes: csize_t) {.noinline.} =
  ## Ask for block that no memory holds, so often that sum of its sizes passes bound of `int`.
  for _ in 0..<TIMES_REFUSED: doAssert malloc(bytes) == nil, "No memory holds such block."


proc dive(depth: int) {.noinline.} =
  ## Copy at bottom of so many calls.
  if depth == 0: copyMem(addr INTO[0], addr FROM[0], SIZE) else: dive(depth - 1)
  inc STEPS


proc main() =
  ## Trace copies of each thread, then count those of one more flight with no trace.
  TALLY_FLOWN.start(should_trace = true)
  for bytes in [csize_t(high(int)), high(csize_t)]: askRefused(bytes)
  dive(DEPTH_MOST)
  var threads: array[THREADS, Thread[int]]
  for index in 0..<THREADS: createThread(threads[index], fly, index)
  joinThreads(threads)
  TALLY_FLOWN.stop
  var made, named = 0
  for count in MADE: made += count
  for caller in TALLY_FLOWN.callers(Measure.Copies).get:
    if caller.routines.len > 0 and caller.routines[0].name == "copyFlown": named += caller.count
  TALLY_FLOWN.start()
  TALLY_FLOWN.run: fly(0)
  let after = TALLY_FLOWN.reading(Unit.Run).get.whole[Measure.Copies].get
  echo made, " made, ", named, " named, ", after, " after"


when isMainModule:
  main()
