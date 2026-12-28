## Test counts of compiled program against work whose copies and bytes are known.
##   Counters run on real program, so each law holds for flags that built this suite alone.
##     Stub gives them as matrix: each allocator, with checks and without.

{.experimental: "strictFuncs".}

import std/unittest

import ../../src/tallier/[counters, measures]
import ./works


const  #  Bound work of suite.
  TIMES = 1000  ## Count copies of each case.
  TEXTS = 2000  ## Count short texts copied, as trial of #1698 did.


type  #  Define what copy moves in case as found.
  Multi = object  ## Define object of 128 bytes, as multivector of trial is.
    coefficients: array[16, float]


var  #  Hold work of suite, global so compiler cannot leave it out.
  POOL, SHOWN: array[1000, Multi]
  BYTES_LATE {.volatile.} = 16  ## Hold size of copy known only at runtime.
  TEXTS_FROM, TEXTS_INTO: seq[string]
  INTO, FROM: array[4096, byte]
  PLACE_INTO {.volatile.} = pointer(addr INTO)  ## Hold place that compiler cannot see.
  PLACE_FROM {.volatile.} = pointer(addr FROM)
  BLOCK_GIVEN {.volatile.}: pointer  ## Hold what last routine of C library gave.
  BLOCK_KEPT {.volatile.}: pointer  ## Hold block that no refusal takes away.
  SIZE_REFUSED {.volatile.}: csize_t  ## Hold size of block that no memory holds.
  TIMES_QUIET = 0  ## Count steps of quiet work that ran.


# Reach each routine that tallier wraps by its C name, so no form of it goes untested.
{.pragma: library, cdecl, importc.}
{.emit: """/*TYPESECTION*/
NIM_EXTERNC void* __memcpy_chk(void*, const void*, size_t, size_t);
NIM_EXTERNC void* __memmove_chk(void*, const void*, size_t, size_t);
NIM_EXTERNC void* __memset_chk(void*, int, size_t, size_t);
""".}
proc memcpy(into, source: pointer, bytes: csize_t): pointer {.library, header: "<string.h>".}
proc memmove(into, source: pointer, bytes: csize_t): pointer {.library, header: "<string.h>".}
proc memset(into: pointer, value: cint, bytes: csize_t): pointer {.library, header: "<string.h>".}
proc memcpyChecked(into, source: pointer; bytes, room: csize_t): pointer {.
  cdecl, importc: "__memcpy_chk", nodecl
.}
proc memmoveChecked(into, source: pointer; bytes, room: csize_t): pointer {.
  cdecl, importc: "__memmove_chk", nodecl
.}
proc memsetChecked(into: pointer, value: cint; bytes, room: csize_t): pointer {.
  cdecl, importc: "__memset_chk", nodecl
.}
proc malloc(bytes: csize_t): pointer {.library, header: "<stdlib.h>".}
proc calloc(count, bytes: csize_t): pointer {.library, header: "<stdlib.h>".}
proc realloc(old: pointer, bytes: csize_t): pointer {.library, header: "<stdlib.h>".}
proc free(old: pointer) {.library, header: "<stdlib.h>".}


proc callOnce(routine: string) {.noinline, quirky.} =
  ## Run one routine of C library by name, at size known only at runtime, and none for empty name.
  ##   Each writes other byte or gives other block, so call that did not reach it shows.
  ##   It is `quirky`, since `finally` that calls what can raise clears flag of exception first.
  let
    bytes = csize_t(BYTES_LATE)
    (into, source) = (PLACE_INTO, PLACE_FROM)
  case routine
  of "": discard
  of "memcpy": BLOCK_GIVEN = memcpy(into, source, bytes)
  of "memmove": BLOCK_GIVEN = memmove(into, source, bytes)
  of "memset": BLOCK_GIVEN = memset(into, 7, bytes)
  of "__memcpy_chk": BLOCK_GIVEN = memcpyChecked(into, source, bytes, 4096)
  of "__memmove_chk": BLOCK_GIVEN = memmoveChecked(into, source, bytes, 4096)
  of "__memset_chk": BLOCK_GIVEN = memsetChecked(into, 7, bytes, 4096)
  of "malloc": BLOCK_GIVEN = malloc(bytes)
  of "calloc": BLOCK_GIVEN = calloc(3, bytes)
  of "realloc": BLOCK_GIVEN = realloc(BLOCK_GIVEN, bytes)
  else: doAssert false, "Suite names no such routine; got `" & routine & "`."


proc callFlying(routine: string) {.noinline.} =
  ## Run one routine by name in `finally`, while exception flies and its flag stands.
  try:
    try: raise newException(ValueError, "Suite has exception fly.")
    finally: callOnce(routine)
  except ValueError: return
  doAssert false, "Exception must arrive; got none after `" & routine & "`."


proc stepQuiet() {.noinline.} =
  ## Do one step of quiet work, after which Nim looks for error.
  inc TIMES_QUIET


proc doQuietly() {.enforceNoRaises, noinline.} =
  ## Do quiet work of two steps.
  ##   Pragma has caller leave flag of exception as it stands, and `quirky` would drop checks here.
  quietly:
    stepQuiet()
    stepQuiet()


proc copyLate(times: int) {.noinline.} =
  ## Copy so often, at size known only at runtime, into object whose room compiler knows.
  ##   That is `works.nim` of trial, found on 2026-12-24: gcc of Ubuntu sends it to `__memcpy_chk`.
  for index in 0..<times:
    copyMem(addr SHOWN[index mod 900], addr POOL[index mod 900], BYTES_LATE)


proc collect() =
  ## Give back what nobody keeps, where build has collector.
  when not defined(gcDestructors): GC_fullCollect()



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
    for measure in Measure.Copies..Measure.high:  # Tally itself takes both times before them.
      check (coverage[measure] == Coverage.Whole) == (gaps[measure] == {})
    for measure in Measure.Elements..Measure.high:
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
    elif defined(nimAllocStats) and defined(gcDestructors):
      check coverage[Measure.Allocations] == Coverage.Least
      check gaps[Measure.Allocations] == {Gap.Build}
      check coverage[Measure.BytesAllocated] == Coverage.Absent
    else:  # Found by reviewer on 2026-12-24: collector of `refc` read 0 blocks, and said whole.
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


  test "each routine that is wrapped counts once, with its bytes, and does its work":
    # Found by reviewer on 2026-12-24: five of nine could count nothing, and each test passed.
    const routines = [
      ("memcpy", Measure.Copies, 1),
      ("memmove", Measure.Copies, 1),
      ("memset", Measure.Fills, 1),
      ("__memcpy_chk", Measure.Copies, 1),
      ("__memmove_chk", Measure.Copies, 1),
      ("__memset_chk", Measure.Fills, 1),
      ("malloc", Measure.Allocations, 1),
      ("realloc", Measure.Allocations, 1),  # grows block that `malloc` gave
      ("calloc", Measure.Allocations, 3),  # asks for three times size
    ]
    for (form, call) in [("plain", callOnce), ("flying", callFlying)]:
      # Exception takes blocks of its own, and work counts and is done while it flies too.
      let own = taken: call("")
      for measure in Measure.Copies..Measure.BytesAllocated:
        check form == "flying" or own[measure] == 0.0
      for bytes in [48, 700]:
        BYTES_LATE = bytes
        for (routine, measure, parts) in routines:
          checkpoint form & " " & routine
          INTO[bytes-1] = 1  # neither what copy brings nor what fill writes
          let counted = taken: call(routine)
          for other in [Measure.Copies, Measure.Fills, Measure.Allocations]:
            let
              more = counted[other] - own[other]
              more_bytes = counted[succ(other)] - own[succ(other)]  # bytes stand beside their count
            check more == (if other == measure: 1.0 else: 0.0)
            check more_bytes == (if other == measure: float(parts * bytes) else: 0.0)
          case measure
          of Measure.Copies: check BLOCK_GIVEN == PLACE_INTO and INTO[bytes-1] == 0
          of Measure.Fills: check BLOCK_GIVEN == PLACE_INTO and INTO[bytes-1] == 7
          else: check BLOCK_GIVEN != nil and BLOCK_GIVEN != PLACE_INTO
          if routine in ["realloc", "calloc"]: free(BLOCK_GIVEN)


  test "block that C library refuses counts nowhere, however large":
    # Found by reviewers on 2026-12-28: it raised in program, or as next start summed its bytes.
    BLOCK_KEPT = malloc(16)
    for bytes in [csize_t(high(int)), high(csize_t)]:
      SIZE_REFUSED = bytes
      for ask in [
        proc (): pointer = malloc(SIZE_REFUSED),
        proc (): pointer = calloc(3, SIZE_REFUSED),
        proc (): pointer = realloc(BLOCK_KEPT, SIZE_REFUSED)
      ]:
        let refused = taken: BLOCK_GIVEN = ask()
        check BLOCK_GIVEN == nil
        check refused[Measure.Allocations] == 0.0 and refused[Measure.BytesAllocated] == 0.0
    free(BLOCK_KEPT)


  test "work of tallier runs whole while exception flies, and count goes on after it":
    proc isArriving(): bool =
      ## Do quiet work in `finally`, where call would leave with flag of exception set.
      try:
        try: raise newException(ValueError, "Suite has exception fly.")
        finally: doQuietly()
      except ValueError: result = true
    TIMES_QUIET = 0
    check isArriving() and TIMES_QUIET == 2
    let copied = taken: copyOnce()
    check copied[Measure.Copies] == 1.0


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
    if coverage[Measure.Allocations] != Coverage.Absent:
      check copied[Measure.Allocations] == float(TEXTS + 1)


  test "count of blocks says whole only where it holds list that grows":
    # Found by reviewer on 2026-12-24: `-d:nimAllocStats` read 1 block here, `-d:useMalloc` 25.
    let grown = taken:
      var list: seq[int]
      for index in 0..<1_000_000: list.add index
    check list.len == 1_000_000
    let blocks = grown[Measure.Allocations]
    case coverage[Measure.Allocations]
    of Coverage.Whole: check blocks >= 10.0  # list doubles at most, so it grows this often
    of Coverage.Least: check blocks >= 1.0
    of Coverage.Absent: check gaps[Measure.Allocations] == {Gap.Build}


  test "memory held grows by what program keeps, and falls as it gives that back":
    if coverage[Measure.BytesHeld] == Coverage.Absent: skip()  # `malloc` tells no such figure.
    else:
      var kept: seq[seq[byte]]
      collect()
      let grown = taken:
        for _ in 0..<100: kept.add newSeq[byte](1000)
      check grown[Measure.BytesHeld] >= 100_000.0  # each block takes few bytes more than asked
      let fallen = taken:
        kept = @[]
        collect()
      when defined(gcDestructors): check fallen[Measure.BytesHeld] == -grown[Measure.BytesHeld]
      else: check fallen[Measure.BytesHeld] <= -100_000.0  # Collector may keep one on stack.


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
