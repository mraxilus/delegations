## Hold probes that guard counts, with flags that change program in one way each.
##   `-d:is_crowded` adds routines that call same large one and take memory before others do.
##   `-d:is_many` adds twelve routines of one name.
##   `-d:is_dearer` adds work, and `-d:is_unsteady` adds it to one call of ten alone.
##   `-d:is_idle` leaves marked routine uncalled.
##   Rest name how program fails: `-d:is_failing` by its code, `-d:is_threaded` by second thread.
##   `test_guards.nim` counts it.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/macros

import ../../src/tallier/probes


type Many = object  ## Define value of 16 floats.
  floats: array[16, float]


const TURNS = 500
  ## Count statements of large routine, enough for gcc to put it inline for one caller alone.


var
  A, B, PRODUCT, SQUARE: Many
  LIST, LIST_INTO, LIST_GROWN: seq[int]
  LIST_OTHER: seq[seq[int]]
  STEPS {.volatile.} = 0
  KEYS {.volatile.} = 0  ## Count keys answered.
  DIGITS {.volatile.} = cstring("1949")  ## Hold number that C library reads.
  KEY_SLOW {.volatile.} = when defined(is_unsteady): 7 else: 99
    ## Name key that takes more steps; both builds run same code, so other calls stay as they were.


macro unrolled(turns: static int; index, body: untyped): untyped =
  ## Write body so many times, each with its own index, so no loop holds it.
  result = newStmtList()
  for turn in 0..<turns:
    result.add newBlockStmt(newStmtList(newConstStmt(index, newLit(turn)), copyNimTree(body)))


func mix(a, b: Many): Many {.inline.} =
  ## Mix two values in one large routine, which gcc puts inline where it is called once alone.
  unrolled(TURNS, index):
    result.floats[index mod 16] += a.floats[7 * index mod 16] * b.floats[(5 * index + 3) mod 16]


func mixTwo(a, b: Many): Many {.apart.} = mix(a, b)
  ## Mix through large routine.


proc copyList() {.apart.} =
  ## Copy list through C library.
  LIST_INTO = LIST


proc copyList(bound: int) {.apart.} =
  ## Copy so many numbers one by one, under name that routine above has too.
  for index in 0..<bound: LIST_INTO[index] = LIST[index]


func squareUnread(number: uint): uint {.apart.} = number * number
  ## Give square that nobody reads, so compiler that saw into routine would leave call out.
  ##   Unsigned number raises nothing, and no loop runs, so call has no effect to keep.


proc growList() {.apart.} =
  ## Add numbers one by one, so list asks for memory again and again.
  for index in 0..<20: LIST_GROWN.add index


proc countDown() {.apart, exportc: "count_down".} =
  ## Take one off, under name of C.
  A.floats[0] -= 1.0


proc answerKey() {.apart.} =
  ## Take ten steps for one key, and more for first one, as code that fills its table once does.
  let steps =
    if KEYS == 0: 30
    elif KEYS == KEY_SLOW: 25
    else: 10
  for _ in 0..<steps: inc STEPS
  inc KEYS


proc walkFar(bound: int) {.apart.} =
  ## Take so many steps, each of same work.
  for _ in 0..<bound: inc STEPS


proc toNumber(digits: cstring): cint {.header: "<stdlib.h>", importc: "atoi".}
  ## Read number by C library, for which tallier has no routine of its own.


proc readNumber() {.apart.} = STEPS = toNumber(DIGITS)
  ## Read number through C library.


when defined(is_crowded):
  func mixSame(a: Many): Many {.apart.} = mix(a, a)
    ## Mix value with itself, as neighbour that calls large routine too.


  proc growOther() {.apart.} =
    ## Take memory of many sizes before others do.
    for index in 0..<100: LIST_OTHER.add newSeq[int](index)


when defined(is_many):
  proc stepBy[N: static int]() {.apart.} =
    ## Take so many steps; each number makes instance of its own, all of one name.
    for _ in 0..<N: inc STEPS


when defined(is_idle):
  proc neverRun() {.apart.} = A.floats[1] += 1.0
    ## Stand marked, with nobody to call it.


when defined(is_threaded):
  proc runApart(_: int) {.thread.} = A.floats[2] += 1.0
    ## Run in thread of its own.


proc main() =
  ## Run each probe once.
  for index in 0..<16: (A.floats[index], B.floats[index]) = (float(index), 0.5)
  for index in 0..<1_000: LIST.add index
  when defined(is_crowded): growOther()
  PRODUCT = mixTwo(A, B)
  when defined(is_crowded): SQUARE = mixSame(A)
  copyList()
  for bound in [10, 11]: copyList(bound)
  readNumber()
  growList()
  for _ in 0..<11: answerKey()
  for bound in [3, 9, 5, 11, 7]: walkFar(bound)
  discard squareUnread(5)
  countDown()
  probe countUp:
    for index in 0..<(when defined(is_dearer): 17 else: 16): A.floats[index mod 16] += 1.0
  if PRODUCT.floats[3] + SQUARE.floats[2] + A.floats[1] < 0.0: stdout.writeLine "never"
  when defined(is_threaded):
    var thread: Thread[int]
    createThread(thread, runApart, 0)
    joinThread(thread)
  when defined(is_many):
    unrolled(12, index): stepBy[index+1]()
  when defined(is_idle):
    if LIST_OTHER.len > 1_000: neverRun()
  when defined(is_failing): quit(3)


when isMainModule: main()
