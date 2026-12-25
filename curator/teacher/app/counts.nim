## Take from tallier what each stage did in one frame of page, or in one round of terminal.
##   Page, terminal and suites read faults by these counts, so all three name fault alike.
##   Count is most that any frame gave, and no mean of them.
##     Reason: frames of one fault do same work, but hoard keeps state in each fourth one alone.
##   Steps are absent where some frame took none, as round of lace comes once in 1.6 s.
##     Else row of lean lace would give 331,298 steps or none, by luck of frames counted.
##   Count that tallier cannot take on target reads as absent, and each reader says so.
##   Tallier is package (Article II.8): it counts what no code here can see from inside, as value
##       that compiler copies.

{.experimental: "strictFuncs".}

import std/options

import pkg/tallier

import ../src/works/stages


type  #  Define counts of stage.
  StageShown* = range[Stage.Compute..Stage.Report]  ## Define stages that take row of list.

  Count* = object  ## Define what stage did in one frame, or in one round.
    runs*: int
    steps*: Option[int]  ## Hold none where some frame took no step in stage.
    amounts*: array[Measure, Option[float]]  ## Hold most of each measure, none where untaken.

  Counts* = array[StageShown, Count]  ## Define counts of each stage.


template stageCounted*(tally: var Tally[Stage]; name: Stage; steps: untyped) =
  ## Run stage of work under clock of tally, and count its steps beside it.
  ##   Each caller binds its own tally to template of two parameters, which `drawStaged` takes.
  let steps_stage = tally.stage(name, steps)
  if steps_stage > 0: tally.count(LUT_STEPS_BY_STAGE[name], steps_stage)


func whole*(count: Count, measure: Measure): int = int(count.amounts[measure].get(0))
  ## Give count as whole number, 0 where tallier cannot take it.


proc takeCounts*(tally: Tally[Stage], unit: Unit): Counts =
  ## Give counts of each stage, over readings of that unit that tally keeps.
  for stage in StageShown.low..StageShown.high:
    for measure in Measure:
      if measure == Measure.Time: continue
      result[stage].amounts[measure] = tally.most(unit, stage, measure, as_own = true)
  var steps_most, steps_least: array[Stage, int]
  for stage in Stage: steps_least[stage] = high(int)
  for age in 0..<tally.len(unit):
    let reading = tally.reading(unit, age).get
    for stage in StageShown.low..StageShown.high:
      result[stage].runs = max(result[stage].runs, reading.rows[stage].calls)
    for stage, steps in LUT_STEPS_BY_STAGE:
      if steps == Stage.Keep: continue
      steps_most[stage] = max(steps_most[stage], reading.rows[steps].calls)
      steps_least[stage] = min(steps_least[stage], reading.rows[steps].calls)
  for stage in StageShown.low..StageShown.high:
    if steps_least[stage] > 0 and steps_most[stage] > 0:
      result[stage].steps = some(steps_most[stage])
