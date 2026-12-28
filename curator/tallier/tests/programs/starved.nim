## Trace copies from more stacks than fit, while kernel gives program no more memory.
##   Prints copies of known stacks that keep their name, and those of new ones, named in part.
##     Then says whether each caller holds bytes of its copies, whether program still reads error
##         that it had before each copy, and whether growing table lost no copy.
##   Limit stands on addresses of program, so table that program keeps by mistake fills it too.

{.experimental: "strictFuncs".}

import std/[options, posix, strutils]

import ../../src/tallier


type Stage {.pure.} = enum Work
  ## Define stage of program.


const  #  Bound work of program.
  DEPTH = 12  ## Count steps of path, two ways each.
  PATHS_KNOWN = 3_000  ## Count paths that first table holds, up to 3,072 of its 4,096 places.
  PATHS_NEW = 200  ## Count paths after them, some of which find room there.
  TRACES = 40  ## Count traces before, each of which gives its table back.
  PATHS_GROWING = 1 shl DEPTH  ## Count paths that make table grow once more than its first time.
  BYTES_SPARE = 12_000_000  ## Bound memory past start, for few tables of 0.9 MB, and not for 40.
  RESOURCE_ADDRESSES = 9.cint  ## Number limit of addresses, as `RLIMIT_AS` of Linux.


var  #  Hold work of program, global so compiler cannot leave it out.
  TALLY_STARVED: Tally[Stage]
  FROM, INTO: array[4096, byte]
  SIZE {.volatile.} = 1_600  ## Hold size that compiler cannot see.
  TIMES_GROWING {.volatile.} = 2
    ## Count copies of each growing path in turn, unseen, so both come from one line.
    ##   Stack that made table grow needs its new place. Else it stands twice once it comes again,
    ##       and next growth keeps one count of both.
  STEPS = 0  ## Count calls, as work that stands last in each routine.
  IS_ERROR_KEPT = true  ## Say that each copy left error of last call of system as it was.


proc copyKnown() {.noinline.} =
  ## Copy bytes.
  copyMem(addr INTO[0], addr FROM[0], SIZE)
  inc STEPS

proc copyNew() {.noinline.} =
  ## Copy them for path that nobody took before, as program does before it reads its last error.
  errno = EINTR
  copyMem(addr INTO[0], addr FROM[0], SIZE)
  if errno != EINTR: IS_ERROR_KEPT = false
  inc STEPS


proc branch(depth, path: int, is_new: bool) {.noinline.} =
  ## Copy at end of path of its own.
  ##   Calls differ in work after them, else compiler makes one call of both.
  if depth == 0: (if is_new: copyNew() else: copyKnown())
  elif (path and 1) == 0: branch(depth - 1, path shr 1, is_new)
  else:
    branch(depth - 1, path shr 1, is_new)
    dec STEPS
  inc STEPS


proc limitAddresses(bytes: int) =
  ## Bound memory that program can ask kernel for, up to hard limit of person.
  var limit: RLimit
  doAssert getrlimit(RESOURCE_ADDRESSES, limit) == 0
  limit.rlim_cur = bytes
  doAssert setrlimit(RESOURCE_ADDRESSES, limit) == 0


proc countKnown(): int =
  ## Count copies that trace names.
  for caller in TALLY_STARVED.callers(Measure.Copies).get:
    if caller.routines.len > 0 and caller.routines[0].name == "copyKnown": result += caller.count


proc main() =
  ## Fill table, take memory away, and copy from stacks that it knows and from new ones.
  var limit: RLimit
  TALLY_STARVED.start(should_trace = true)
  for path in 0..<PATHS_GROWING:
    for _ in 0..<TIMES_GROWING: branch(DEPTH, path, is_new = false)
  TALLY_STARVED.stop
  let is_whole = countKnown() == TIMES_GROWING * PATHS_GROWING
  doAssert getrlimit(RESOURCE_ADDRESSES, limit) == 0
  let pages = readFile("/proc/self/statm").split(' ')[0].parseInt
  limitAddresses(pages * sysconf(SC_PAGESIZE) + BYTES_SPARE)
  for _ in 0..<TRACES:
    TALLY_STARVED.start(should_trace = true)
    for path in 0..<PATHS_KNOWN: branch(DEPTH, path, is_new = false)
    TALLY_STARVED.stop
  TALLY_STARVED.start(should_trace = true)
  for turn in 0..<4:  # One line calls in each turn, else each turn would have stacks of its own.
    let is_new = turn == 2
    if turn == 1: limitAddresses(0)  # Nothing more, though program keeps what it has.
    for path in 0..<(if is_new: PATHS_NEW else: PATHS_KNOWN): branch(DEPTH, path, is_new)
  TALLY_STARVED.stop
  limitAddresses(limit.rlim_cur)
  let known = countKnown()
  var
    found, unnamed = 0
    has_bytes = true
  for caller in TALLY_STARVED.callers(Measure.Copies).get:
    if caller.bytes != some(caller.count * SIZE): has_bytes = false
    if caller.routines.len == 0: unnamed += caller.count
    elif caller.routines[0].name == "copyNew": found += caller.count
  echo known, " known, ", found + unnamed, " new, named in part: ", found > 0 and unnamed > 0
  echo "bytes whole: ", has_bytes, ", error kept: ", IS_ERROR_KEPT, ", growth whole: ", is_whole


when isMainModule:
  main()
