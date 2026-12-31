## Do small work, then end as flag says, so test sees what inspection makes of each end.
##   `-d:ended.how=<way>` names way, and `-d:ended.path=<path>` gives folder or pipe that it takes.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, posix]

import ../../src/tallier/probes


const
  HOW {.define: "ended.how".} = "exit"  ## Name way to end.
  PATH {.define: "ended.path".} = ""  ## Locate folder or pipe that way takes.
  TURNS = 40_000_000  ## Count turns of program that nobody stops, as long as test can bear.


var STEPS {.volatile.} = 0  ## Count steps, so no work is left out.


proc work() {.apart.} =
  ## Do small work.
  for _ in 0..<10: inc STEPS


proc startChild() {.apart.} =
  ## Run other program to its end, and work after it.
  ##   C library waits in one call, so count is same on busy machine, which loop of reads is not.
  if execShellCmd("true") != 0: quit(5)
  inc STEPS


proc leaveChild() {.apart.} =
  ## Leave process behind that outlives program, and write its number.
  discard execShellCmd("sleep 60 & echo $! > " & quoteShell(PATH))
  inc STEPS


proc workApart(_: int) {.thread.} = work()
  ## Do small work in thread of its own.


proc turnLong() =
  ## Tell pipe that program runs, turn for long, then tell it that nobody stopped program.
  let pipe = open(PATH, fmWrite)
  pipe.writeLine "running"
  pipe.flushFile
  for _ in 0..<TURNS: inc STEPS
  pipe.writeLine "outlived"
  pipe.close


proc main() =
  ## Do work, then end as flag says.
  work()
  case HOW
  of "exit": quit(3)
  of "input":
    var line = ""
    if stdin.readLine(line): quit(4)  # Nobody gives input, so it must end at once.
  of "folder":
    if getCurrentDir() != PATH: quit(4)
  of "alone": discard kill(getppid(), SIGKILL)  # Shell that carries its trace.
  of "child": startChild()
  of "behind": leaveChild()
  of "long": turnLong()
  of "thread":
    var thread: Thread[int]
    createThread(thread, workApart, 0)
    joinThread(thread)
  else: discard


when isMainModule: main()
