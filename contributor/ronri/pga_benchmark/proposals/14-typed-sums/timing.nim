## Measure time of sum, difference and negation in two settings (`typed-sums`).
##   Evaluation compiles this against changed library at each algebra its claim names.
##   Exit code says it ran, and figures it prints are evidence that never gates.
##   Built against pin too, one program gives each pair proposal reports. Library at pin lacks
##     difference and negation of narrower types, so it prints none for them.
##   Settings differ, since form that wins in one can lose in other:
##     - inlined, in loop of caller over `seq`, as caller of `{.inline.}` operation gets it;
##     - alone, through volatile pointer, so compiler sees neither caller nor its memory.
##       JS backend has no such pointer, so it times inlined setting only.
##   Each timed loop sits in procedure of its own, so compiler estimates it hot, as caller's.
##   `timeRounds` mirrors that of `timing.nim` in P04; fix to one reaches each.
##
##   Cost: figures are median nanoseconds per object, over 1024 objects and 41 rounds. Time of
##     setting alone holds call, and copy of its result into `seq`.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, monotimes, random, strutils, times]

import pga


const  # Fix objects each round walks, rounds timed, and seed that draws objects.
  OBJECTS = 1024  ## Count objects each round walks.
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


template timePair(name: static string, act: string, pool, results, operate: untyped) =
  ## Measure time of `operate` inlined, then alone, over element i paired with (7i + 3).
  block:
    type T = typeof(pool[0])
    proc run(objects: seq[T], sums: var seq[T]) {.noinline.} =
      ## Measure time of operation that compiler inlines into loop.
      timeRounds("inlined " & act & " " & name):
        for i in 0..<OBJECTS: sums[i] = operate(objects[i], objects[(i * 7 + 3) mod OBJECTS])
    run(pool, results)

    when not defined(js):
      proc operateAlone(m, n: T): T {.nimcall.} = operate(m, n)
        ## Run operation behind pointer.
      proc runAlone(objects: seq[T], sums: var seq[T]) {.noinline.} =
        ## Measure time of operation that compiler cannot see through.
        var operation {.volatile.} = operateAlone
        timeRounds("alone " & act & " " & name):
          for i in 0..<OBJECTS: sums[i] = operation(objects[i], objects[(i * 7 + 3) mod OBJECTS])
      runAlone(pool, results)


proc timeType[T](name: static string, bases: static set[Basis]) =
  ## Measure time of each operation that library has for `T`.
  var
    pool = newSeq[T](OBJECTS)
    results = newSeq[T](OBJECTS)
  for m in pool.mitems:
    for b in bases: m[b] = gauss()

  template sum(m, n: T): T = m + n
    ## Add pair.
  template difference(m, n: T): T = m - n
    ## Subtract pair.
  template negation(m, n: T): T = -m
    ## Negate first of pair.
  timePair(name, "sum", pool, results, sum)
  when compiles(pool[0] - pool[0]): timePair(name, "difference", pool, results, difference)
  when compiles(-pool[0]): timePair(name, "negation", pool, results, negation)


func basesIn(grades: set[0..15]): set[Basis] {.compileTime.} =
  ## Collect bases whose grade is in set.
  for b in Basis:
    if int(b.grade) in grades: result.incl b


proc main() =
  ## Measure time of operations on whole multivectors and on three narrower types.
  randomize(SEED)
  timeType[Multivector]("Multivector", {Basis.low..Basis.high})
  timeType[MultivectorEven]("MultivectorEven", basesIn({0, 2, 4}))
  timeType[Multivector2]("Multivector2", basesIn({2}))
  timeType[Multivector1]("Multivector1", basesIn({1}))


main()
