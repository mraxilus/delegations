discard """
action: run
targets: "c js"
cmd: "nim $target --hints:off -d:testing $options $file"
matrix: "-d:teacher.modulus=5"
"""
## Verify that no two pictures or faults that page showed share revision, however they came back.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[random, unittest]

import ../app/picks
import ../src/works

const CHANGES = 2_000  ## Count random changes and restores.


proc picksRandom(): Picks =
  ## Give random picks, with two faults at most, so that some come twice.
  result.work = rand(WorkDrawn.low..WorkDrawn.high)
  for _ in 1..2:
    if rand(1) == 0: result.faults.incl rand(Fault.low..Fault.high)
  for turn in result.turns.mitems: turn = rand(1.0)


randomize(0)



suite "Picks":
  test "each other picture or fault takes revision that none had, and restore does too":
    var
      picked: Picked
      kept: seq[Picks]
      count = 0
    for _ in 0..<CHANGES:
      let
        before = picked.now
        chosen = (if kept.len > 0 and rand(1) == 0: kept.sample else: picksRandom())
        revision_before = picked.revision
      kept.add before
      picked.put(chosen)
      check picked.now == chosen
      if chosen.work == before.work and chosen.faults == before.faults:
        check picked.revision == revision_before  # Figures of panel stay.
      else:
        inc count
        check picked.revision > revision_before
    check count > CHANGES div 2


  test "turn of colours keeps revision, and turns picked picture alone":
    var picked: Picked
    picked.put picksRandom()
    let (before, revision_before) = (picked.now, picked.revision)
    picked.turnTo(0.25)
    check picked.revision == revision_before
    check picked.turn == 0.25
    for work, turn in picked.now.turns:
      check turn == (if work == before.work: 0.25 else: before.turns[work])
