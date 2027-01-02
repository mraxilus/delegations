## Measure time of operators in two settings, with index checks and without (`index-checks`).
##   Evaluation compiles this against changed library at each algebra its claim names.
##   Exit code says it ran, and figures it prints are evidence that never gates.
##   Built against pin too, one program gives each pair proposal reports.
##   Settings differ, since check that costs nothing in one can cost in other:
##     - inlined, in loop of caller over `seq`, as caller of `{.inline.}` operator gets it;
##     - alone, through volatile pointer, so compiler sees neither caller nor its memory.
##       JS backend has no such pointer, so it times inlined setting only.
##   `timeRounds` and `timePair` mirror those of `timing.nim` in P14; fix to one reaches each.
##
##   Cost: figures are median nanoseconds per object, over `OBJECTS` objects and 41 rounds. Time
##     of setting alone holds call, and copy of its result into `seq`.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, monotimes, random, strutils, times]

import pga


const  # Fix objects each round walks, rounds timed, and seed that draws objects.
  OBJECTS {.define: "timing.objects".} = 1024
    ## Count objects each round walks. Clock of page is coarse, so page takes 8192.
  ROUNDS = 41  ## Count rounds timed; median is reported.
  SEED = 0  ## Fix seed of sample generator, so every run reads same objects.


template timeRounds(label: string, loop: untyped) =
  ## Run loop `ROUNDS` times and print median nanoseconds per object under label.
  var rounds: array[ROUNDS, float]
  for r in 0..<ROUNDS:
    let started = getMonoTime()
    loop
    rounds[r] = float((getMonoTime() - started).inNanoseconds) / float(OBJECTS)
  rounds.sort
  echo label, " ", formatFloat(rounds[ROUNDS div 2], ffDecimal, 3)


template timePair(act: string, pool, operate: untyped) =
  ## Measure time of `operate` inlined, then alone, over element i paired with (7i + 3).
  block:
    type R = typeof(operate(pool[0], pool[0]))
    proc run(objects: seq[Multivector], results: var seq[R]) {.noinline.} =
      ## Measure time of operator that compiler inlines into loop.
      timeRounds("inlined " & act):
        for i in 0..<OBJECTS: results[i] = operate(objects[i], objects[(i * 7 + 3) mod OBJECTS])
    var results = newSeq[R](OBJECTS)
    run(pool, results)

    when not defined(js):
      proc operateAlone(m, n: Multivector): R {.nimcall.} = operate(m, n)
        ## Run operator behind pointer.
      proc runAlone(objects: seq[Multivector], results: var seq[R]) {.noinline.} =
        ## Measure time of operator that compiler cannot see through.
        var operation {.volatile.} = operateAlone
        timeRounds("alone " & act):
          for i in 0..<OBJECTS:
            results[i] = operation(objects[i], objects[(i * 7 + 3) mod OBJECTS])
      runAlone(pool, results)


proc main() =
  ## Measure time of products and duals over whole multivectors.
  randomize(SEED)
  var pool = newSeq[Multivector](OBJECTS)
  for m in pool.mitems:
    for b in Basis: m[b] = gauss()

  template productGeometric(m, n: Multivector): untyped = m ⟑ n
    ## Multiply pair through geometric product.
  template sandwich(m, n: Multivector): untyped = m ⟑ n ⟑ ~m
    ## Multiply second of pair by first on both sides.
  template wedge(m, n: Multivector): untyped = m ∧ n
    ## Multiply pair through exterior product.
  template wedgeAnti(m, n: Multivector): untyped = m ∨ n
    ## Multiply pair through exterior antiproduct.
  template dot(m, n: Multivector): untyped = m ∙ n
    ## Multiply pair through dot product.
  template dualBulk(m, n: Multivector): untyped = ★m
    ## Take dual of first of pair.
  timePair("m ⟑ n", pool, productGeometric)
  timePair("m ⟑ n ⟑ ~m", pool, sandwich)
  timePair("m ∧ n", pool, wedge)
  timePair("m ∨ n", pool, wedgeAnti)
  timePair("m ∙ n", pool, dot)
  timePair("★m", pool, dualBulk)


main()
