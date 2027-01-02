discard """
action: run
targets: "c js"
cmd: "nim $target --hints:off -d:testing $options $file"
matrix: "-d:teacher.modulus=5"
"""
## Verify undo and redo against plain list of all steps, over random acts.
##   Reference keeps each step for ever and moves mark in it, so ring has nothing to share with it.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, random, unittest]

import ../app/[picks, timeline]
import ../src/works


const  #  Fix samples.
  ACTS = 20_000  ## Count random acts.
  TURNS = 5  ## Count places of slider, few enough that same picks come twice in row.

type Reference = object  ## Define steps of person as list that never drops one.
  steps: seq[Picks]
  at: int  ## Mark step that page shows.
  oldest: int  ## Mark oldest step that ring still holds.


proc picksRandom(): Picks =
  ## Give random picks out of few.
  Picks(work: rand(WorkDrawn.low..WorkDrawn.high), turns: [rand(TURNS) / TURNS, 0, 0])


randomize(0)



suite "Timeline":
  test "undo and redo give what list of all steps gives, and new pick drops what was undone":
    let start = picksRandom()
    var
      timeline = initTimeline(start)
      reference = Reference(steps: @[start])
      count_undone = 0
    for _ in 1..ACTS:  # More picks than undos, so ring fills and drops steps.
      check timeline.isUndoable == (reference.at > reference.oldest)
      check timeline.isRedoable == (reference.at < reference.steps.high)
      case rand(9)
      of 0..4:
        let picks = picksRandom()
        timeline.record(picks)
        if picks == reference.steps[reference.at]: continue
        reference.steps.setLen(reference.at + 1)
        reference.steps.add picks
        inc reference.at
        reference.oldest = max(reference.oldest, reference.at - STEPS_MAX + 1)
      of 5..7:
        let picks = timeline.undo
        check picks.isSome == (reference.at > reference.oldest)
        if picks.isNone: continue
        inc count_undone
        dec reference.at
        check picks.get == reference.steps[reference.at]
      else:
        let picks = timeline.redo
        check picks.isSome == (reference.at < reference.steps.high)
        if picks.isNone: continue
        inc reference.at
        check picks.get == reference.steps[reference.at]
    check count_undone > ACTS div 10
    check reference.oldest > STEPS_MAX


  test "ring keeps newest steps, and drops oldest":
    var timeline = initTimeline(Picks(turns: [0.0, 0, 0]))
    for step in 1 .. 3 * STEPS_MAX: timeline.record(Picks(turns: [float(step), 0, 0]))
    for step in countdown(3 * STEPS_MAX - 1, 2 * STEPS_MAX + 1):
      check timeline.undo.get.turns[WorkDrawn.low] == float(step)
    check timeline.undo.isNone


  test "key that person holds Ctrl with goes over steps as in each editor, and other key does not":
    for (letter, is_shift, way) in [
      ("z", false, Way.Undo), ("Z", true, Way.Redo), ("z", true, Way.Redo), ("y", false, Way.Redo),
      ("Z", false, Way.Undo),  # Caps Lock writes capital with no Shift.
    ]:
      check toWay(letter, is_shift) == some(way)
    for letter in ["", "a", "zz", "Undo"]: check toWay(letter, is_shift = false).isNone
