## Hold probes that guard counts, with flags that change program in one way each.
##   `-d:is_crowded` adds second routine that calls same large one, and `-d:is_dearer` adds work.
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
  LIST, LIST_INTO: seq[int]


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


when defined(is_crowded):
  func mixSame(a: Many): Many {.apart.} = mix(a, a)
    ## Mix value with itself, as neighbour that calls large routine too.


proc main() =
  ## Run each probe once.
  for index in 0..<16: (A.floats[index], B.floats[index]) = (float(index), 0.5)
  for index in 0..<1_000: LIST.add index
  PRODUCT = mixTwo(A, B)
  when defined(is_crowded): SQUARE = mixSame(A)
  copyList()
  copyList(10)
  probe countUp:
    for index in 0..<(when defined(is_dearer): 17 else: 16): A.floats[index mod 16] += 1.0
  if PRODUCT.floats[3] + SQUARE.floats[2] + A.floats[1] < 0.0: stdout.writeLine "never"
  when defined(is_failing): quit(3)


when isMainModule: main()
