## Trace copies on threads while program forks, and copy once in each child.
##   Prints children that ended by themselves; one that waits for lock is stopped by its alarm.
##   Child holds one thread alone, so lock that other thread closed as it forked opens never.
##   Program copies in handler of its own too, which it gives before tally starts.
##     Handlers of child run in order that they were given, so lock must open before that one.

{.experimental: "strictFuncs".}

import std/[posix, typedthreads]

import ../../src/tallier


type Stage {.pure.} = enum Work
  ## Define stage of program.


const  #  Bound work of program.
  THREADS = 3  ## Count threads that copy meanwhile.
  CHILDREN = 600  ## Count children, enough for some to fork while lock is closed.
  SECONDS_CHILD = 60  ## Bound child, which ends in no time else, on slow machine too.


var  #  Hold work of program, global since each thread reaches it.
  TALLY_FORKED: Tally[Stage]
  FROM, INTO: array[THREADS + 1, array[4096, byte]]
  SIZE {.volatile.} = 1_600  ## Hold size that compiler cannot see.
  IS_COPYING = true  ## Say that threads go on.


proc copyFrom(index: int) {.noinline.} =
  ## Copy bytes of thread.
  copyMem(addr INTO[index], addr FROM[index], SIZE)


proc work(index: int) {.thread.} =
  ## Copy until program has all its children.
  while atomicLoadN(addr IS_COPYING, ATOMIC_RELAXED): copyFrom(index)


proc workChild() {.noconv.} =
  ## Copy as child begins, before `fork` returns there.
  discard alarm(SECONDS_CHILD)
  copyFrom(THREADS)


proc main() =
  ## Fork so often, and count children that copied and ended, up to first that did not.
  doAssert pthread_atfork(nil, nil, workChild) == 0
  TALLY_FORKED.start(should_trace = true)
  var
    threads: array[THREADS, Thread[int]]
    ended = 0
  for index in 0..<THREADS: createThread(threads[index], work, index)
  for _ in 0..<CHILDREN:
    let child = fork()
    if child == 0:
      copyFrom(THREADS)
      exitnow(0)
    var status: cint
    discard waitpid(child, status, 0)
    if not WIFEXITED(status) or WEXITSTATUS(status) != 0: break  # Each one waits for its alarm.
    inc ended
  atomicStoreN(addr IS_COPYING, false, ATOMIC_RELAXED)
  joinThreads(threads)
  echo ended, " of ", CHILDREN, " children ended"


when isMainModule:
  main()
