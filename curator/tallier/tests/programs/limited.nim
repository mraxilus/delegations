## Hold two probes, and neighbours that change what gcc does with routines of both.
##   Compiler puts routine inline until file grew by so much, and neighbours take that room first.
##   It copies routine for fixed operands, unless its callers ask for too many such copies.
##   `-d:is_crowded` adds neighbours, and `test_guards.nim` counts it.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/macros

import ../../src/tallier/probes


var
  SUM = 0'u
  FIELD: array[64, uint]
  BOUND {.volatile.} = 7'u


proc stepShared(at: uint): uint {.inline.} =
  ## Step through field once, in work longer than its call.
  FIELD[(at * 5 + 1) and 63] = at xor FIELD[(at * 7) and 63]
  FIELD[(at * 3) and 63] += at * 11
  FIELD[(at * 9 + 5) and 63] += at * 13
  FIELD[at and 63] + at


proc walkShared(bound, step, by: uint): uint {.noinline.} =
  ## Walk through field by so many steps, and mix each element; fixed step makes its code shorter.
  for index in 0'u..<bound:
    if step == 1: FIELD[index and 63] += by
    elif step == 2: FIELD[(index * 2) and 63] = FIELD[(index * 2) and 63] * by
    else:
      FIELD[(index * step) and 63] = FIELD[(index * step + 1) and 63] div (by + 1)
      FIELD[(index * step + 3) and 63] += index mod step
    result += FIELD[(index * step + 5) and 63] div step
  for index in 0'u..<bound: FIELD[(index * step) and 63] += result mod (step + by)
  for index in 0'u..<bound: result = result * step + FIELD[(index * by) and 63]


proc runInline() {.apart.} =
  ## Add up field in loop, then step once; gcc puts step into slow routine last.
  for turn in 0'u..<BOUND:
    for index in 0'u..<BOUND: SUM = SUM * 31 + FIELD[(index * turn) and 63]
  SUM += stepShared(BOUND)


proc runFixed() {.apart.} = SUM += walkShared(BOUND, 3, 5)
  ## Walk by fixed step, for which gcc makes copy of walk.


when defined(is_crowded):
  const
    STEPS = 200
      ## Count routines that step. With gcc 13.3.0, 120 took all room of file, and 80 did not.
    WALKS = 16
      ## Count routines that walk, each by step of its own. With 8, gcc made no more copy for step
      ##     of 3, and with 7 it did.

  macro defineNeighbours(steps, walks: static int): untyped =
    ## Define so many routines that step, and so many that walk, with routine that runs each.
    result = newStmtList()
    let calls = newStmtList()
    for index in 0..<steps:
      let name = ident("runStep" & $index)
      result.add quote do:
        proc `name`() {.noinline.} =
          for turn in 0'u..<BOUND: SUM += stepShared(turn) + stepShared(turn + 1) +
            stepShared(turn + 2) + stepShared(turn + 3)
      calls.add newCall(name)
    for index in 0..<walks:
      let (name, step) = (ident("runWalk" & $index), newLit(uint(4 + index)))
      result.add quote do:
        proc `name`() {.noinline.} = SUM += walkShared(BOUND, `step`, 5)
      calls.add newCall(name)
    result.add newProc(ident"runNeighbours", body = calls)

  defineNeighbours(STEPS, WALKS)


proc main() =
  ## Run each, over field of zeros.
  when defined(is_crowded): runNeighbours()
  (SUM, FIELD) = (0'u, default(array[64, uint]))
  runInline()
  (SUM, FIELD) = (0'u, default(array[64, uint]))
  runFixed()


when isMainModule: main()
