## Make each planned run, all in parallel: compile it, execute what compile writes, and judge it.
##   Run is judged as testament judges it (`testSpecHelper` of `testament/testament.nim`, same in
##       2.4.0, 2.4.2 and 2.4.4).
##   Threads, `jobs` of them at most, take runs off one channel and send each outcome back
##     on another (`runAll`). Channel copies value whole, so no thread frees memory of another.
##   Each command starts under one lock (`Pool.lock_pipes`).
##     Pipe of child carries no close-on-exec flag.
##     So child started meanwhile by other thread would inherit write end of pipe.
##       Reader would then wait on both children.
##   Input of child closes under same lock, for same reason.
##   Process closes under that lock too.
##     With stderr joined, `close` of `std/osproc` frees one descriptor twice.
##       Number freed between could meanwhile name pipe of other thread.
##   No command takes working directory of its own.
##     Spawn on POSIX gives one by changing directory of whole process, under every other thread.
##     Every path run holds is absolute.
##   Output is read to end before exit is waited on, so pipe never fills and blocks child.
##   Stderr joins stdout, as testament joins them.
##   Compile runs through shell, since command is shell text, as testament runs it.
##   Program runs with no shell between.
##   Program left by earlier run is deleted before compile.
##     So compile writing none fails run rather than runs stale program.
##   Verdict (`failure`):
##     - `run` passes where compile exits 0 printing no error, then program exits 0;
##     - `compile` passes where compile exits 0 printing no error;
##     - `reject` passes where compile exits 1, its last error naming test file.
##     Error is line testament reads as one (`errorLast`).
##     Reason of failure is lowercase with no period, as message after `error:` of rustc is.
##       Reason takes that form since report prints it after colon.
##   Each step carries its duration, read on monotonic clock for report alone; no verdict reads it.
##   Outcomes arrive in any order.
##     Each outcome is released in plan order once every run before it has one (`released`).
##     So report prints same lines in same order every time.
##
##   Cost: run that never ends holds its thread forever.
##     It does so since no limit on time decides verdict (Article IX.12).

{.experimental: "strictFuncs".}

import std/[
  locks, monotimes, options, os, osproc, parseutils, streams, strutils, times, typedthreads,
]
import ./[headers, plans]


type  #  Define what commands and runs give back, and what threads share.
  Step* = object  ## Define what one command did.
    command*: string  ## Hold command as run.
    output*: string  ## Hold its stdout and stderr together.
    code*: int  ## Hold its exit code.
    failure*: string  ## Say why command could not start; empty where it started.
    duration*: Duration  ## Measure time from start to exit, for report alone.

  Outcome* = object  ## Define what one run did.
    compile*: Step  ## Hold step of compile.
    execution*: Option[Step]
      ## Hold step running program; `none` where compile wrote none or action asks none.

  Pool = object  ## Define what threads share, in shared memory.
    jobs: Channel[(int, Run)]
      ## Hold runs waiting for thread, each with place in plan; negative stops.
    outcomes: Channel[(int, Outcome)]
      ## Hold outcomes waiting for release, each with place in plan.
    lock_pipes: Lock  ## Guard pipes while command starts or closes (`captured`).


func errorLast*(output: string): Option[string] =
  ## Read file named by last line of compile output testament reads as error.
  ##   `some("")` where that line names no file, `none` where no line is error.
  ##   Error line is first of these, as testament tries `pegLineError`, then `pegOtherError`:
  ##     `<file>(<line>, <column>) Error: ...`, its file holding no `(`.
  ##     Line opening `Error:`.
  for line in output.splitLines:
    let
      opening = line.find('(')
      digits_line = if opening < 0: 0 else: line.skipWhile(Digits, opening + 1)
      column = opening + 1 + digits_line + 2
      digits_column = if digits_line == 0: 0 else: line.skipWhile(Digits, column)
      is_positioned =
          digits_column > 0 and line.continuesWith(", ", opening + 1 + digits_line) and
          line.continuesWith(") Error:", column + digits_column)
    if is_positioned: result = some(line[0..<opening].extractFilename)
    elif line.startsWith("Error:"): result = some("")


func failure*(run: Run, outcome: Outcome): string =
  ## Read why run failed, as testament judges it; empty where it passed.
  if run.refusal.len > 0: return run.refusal
  let
    compile = outcome.compile
    error = compile.output.errorLast
  if compile.failure.len > 0: return "compile cannot start: " & compile.failure
  if run.action == Action.Reject:
    if compile.code == 0: return "compiles, where the header asks for rejection"
    if compile.code != 1: return "compile exits " & $compile.code & ", where rejection exits 1"
    if error.isNone: return "compile exits 1 with no error line"
    if error.get.len == 0: return "compile rejects with an error that names no file"
    if error.get != run.file.extractFilename:
      return "compile rejects in `" & error.get & "`, not in the test file"
    return ""
  if compile.code != 0: return "compile exits " & $compile.code
  if error.isSome: return "compile exits 0, yet prints an error"
  if run.action == Action.Compile: return ""
  if outcome.execution.isNone: return "compile writes no program at `" & run.executable & "`"
  let execution = outcome.execution.get
  if execution.failure.len > 0: return "program cannot start: " & execution.failure
  if execution.code != 0: return "program exits " & $execution.code
  ""


func duration*(outcome: Outcome): Duration =
  ## Read time run took: compile, then program where it ran.
  result = outcome.compile.duration
  if outcome.execution.isSome: result += outcome.execution.get.duration


proc captured(
  command: string, arguments: openArray[string], lock_pipes: var Lock, as_shell = false
): Step =
  ## Run command, read its output to end, then wait for its exit code.
  ##   With `as_shell`, shell reads command and `arguments` is empty; otherwise command is program.
  result.command = if as_shell: command else: quoteShellCommand(@[command] & @arguments)
  let started = getMonoTime()
  var process: Process
  try:
    withLock lock_pipes:
      process = startProcess(
        command,
        args = arguments,
        options = if as_shell: {poEvalCommand, poStdErrToStdOut} else: {poStdErrToStdOut},
      )
      process.inputStream.close
  except OSError as e:
    result.failure = e.msg
    return
  try:
    result.output = process.outputStream.readAll
    result.code = process.waitForExit
    result.duration = getMonoTime() - started
  finally:
    withLock lock_pipes: process.close


proc runOne*(run: Run, lock_pipes: var Lock): Outcome =
  ## Compile run, then execute what compile writes where action asks it; refused run does neither.
  if run.refusal.len > 0: return
  try: removeFile(run.executable)
  except OSError as e:
    result.compile.failure = e.msg
    return
  result.compile = captured(run.command, [], lock_pipes, as_shell = true)
  let is_clean =
      result.compile.failure.len == 0 and result.compile.code == 0 and
      result.compile.output.errorLast.isNone
  if run.action != Action.Run or not is_clean or not fileExists(run.executable): return
  result.execution = some(captured(run.execution[0], run.execution[1 .. ^1], lock_pipes))


proc work(pool: ptr Pool) {.thread.} =
  ## Make each run channel brings, sending each outcome back, until negative place arrives.
  while true:
    let (place, run) = pool.jobs.recv
    if place < 0: break
    pool.outcomes.send (place, runOne(run, pool.lock_pipes))


func released*(arrived: openArray[bool], next: int): int =
  ## Read place of first run left to release.
  ##   Place is read once each run from `next` on whose outcome arrived is released, in plan order.
  result = next
  while result < arrived.len and arrived[result]: inc result


func countThreads*(jobs, runs: int): int =
  ## Read threads `runAll` starts: `jobs`, but never more than runs, and never fewer than one.
  max(1, min(jobs, runs))


proc runAll*(
  runs: openArray[Run], jobs: int, release: proc(place: int, outcome: Outcome)
): seq[Outcome] =
  ## Make every run, `jobs` at once at most, and return outcomes in plan order.
  ##   `release` takes each outcome in plan order, once every run before it has one.
  if runs.len == 0: return
  let pool = cast[ptr Pool](allocShared0(sizeof(Pool)))
  pool.jobs.open
  pool.outcomes.open
  initLock pool.lock_pipes

  # Queue every run, then one stop for each thread, before any thread starts.
  for place, run in runs: pool.jobs.send (place, run)
  var threads = newSeq[Thread[ptr Pool]](countThreads(jobs, runs.len))
  for _ in 1..threads.len: pool.jobs.send (-1, Run())
  for thread in threads.mitems: createThread(thread, work, pool)

  # Release each outcome in plan order, as soon as every run before it has one.
  var
    arrived = newSeq[bool](runs.len)
    next = 0
  result = newSeq[Outcome](runs.len)
  for _ in runs:
    let (place, outcome) = pool.outcomes.recv
    result[place] = outcome
    arrived[place] = true
    let after = arrived.released(next)
    for k in next..<after: release(k, result[k])
    next = after

  # Stop threads, then free what they shared.
  joinThreads(threads)
  deinitLock pool.lock_pipes
  pool.jobs.close
  pool.outcomes.close
  deallocShared(pool)
