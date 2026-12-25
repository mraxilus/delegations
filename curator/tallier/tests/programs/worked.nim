## Do work of each shape that reader of trace must follow, and stop inside routine.
##   `test_inspections.nim` counts it, and holds each count to callgrind.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ../../src/tallier/probes

import ./trees


type Many = object  ## Define value of 16 floats, which registers of two hold in eight turns.
  floats: array[16, float]


var
  TEXTS, TEXTS_INTO: seq[string]
  FROM, INTO: array[4096, byte]
  SIZE {.volatile.} = 3_000  ## Hold size that compiler cannot see, so copy stays call.
  A, B, SUM: Many
  FACTOR = 3.0
  STEPS {.volatile.} = 0
  SEEN: proc(): int  ## Hold closure.
  FOREST: Tree
  NUMBER {.volatile.} = 12  ## Hold number that compiler cannot see, so sum is not known to it.


proc copyLast() {.apart.} =
  ## Copy texts by call that stands last, which compiler makes jump of.
  TEXTS_INTO = TEXTS


proc copyShared() {.apart.} =
  ## Copy bytes in shared library, and work after it.
  copyMem(addr INTO, addr FROM, SIZE)
  inc STEPS


proc countCalls(depth: int): int {.apart.} =
  ## Count calls of routine that calls itself twice at each depth.
  if depth == 0: 1 else: countCalls(depth - 1) + countCalls(depth - 1)


proc sumBefore(number: int): int =
  ## Add two sums before number, by calls that compiler puts inline in routine itself.
  if number < 2: number else: sumBefore(number - 1) + sumBefore(number - 2)


func add(a, b: Many): Many {.apart.} =
  ## Add floats two at once, after fill of result.
  for index in 0..<16: result.floats[index] = a.floats[index] + b.floats[index]


proc scale(value: float): float {.apart.} = value * FACTOR
  ## Multiply one float.


proc callOften() {.apart.} =
  ## Do small work through one routine five times, and through closure once.
  for _ in 0..<5: FACTOR = scale(FACTOR)
  STEPS = STEPS + SEEN()


proc raiseDeep(depth: int) {.apart.} =
  ## Raise error out of several routines.
  if depth == 0: raise newException(ValueError, "deep")
  raiseDeep(depth - 1)
  inc STEPS


proc catchDeep() {.apart.} =
  ## Catch error, and work after it.
  try: raiseDeep(3)
  except ValueError: inc STEPS
  copyShared()


proc stop() {.apart.} =
  ## Stop program from inside, so no return closes this routine.
  if STEPS > 0: quit(if SUM.floats[3] + FACTOR > 0.0: 0 else: 1)


proc main() =
  ## Do each work once, and copy twice.
  for index in 0..<100: TEXTS.add "text number " & $index
  for index in 0..<16: (A.floats[index], B.floats[index]) = (float(index), 2.0)
  let offset = STEPS + 1
  SEEN = proc(): int = STEPS + offset
  copyLast()
  copyShared()
  copyShared()
  STEPS = STEPS + countCalls(6) + countCalls(2)
  STEPS = STEPS + sumBefore(NUMBER)
  FOREST = Tree(branches: @[Tree(branches: @[Tree(), Tree()]), Tree()])
  STEPS = STEPS + height(FOREST) + heightTwice(FOREST)
  SUM = add(A, B)
  probe negate:
    for index in 0..<16: A.floats[index] = -A.floats[index]
  callOften()
  catchDeep()
  stop()


when isMainModule: main()
