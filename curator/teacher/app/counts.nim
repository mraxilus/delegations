## Take from tallier what each stage did in one frame of page, or in one round of terminal.
##   Page, terminal and suites read faults by these counts, so all three name fault alike.
##   Count is most that any frame gave, and no mean of them.
##     Reason: each frame of fault does same work, and hoard alone keeps state in each fourth one.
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
    runs*, steps*: int
    amounts*: array[Measure, Option[float]]  ## Hold most of each measure, none where untaken.

  Counts* = array[StageShown, Count]  ## Define counts of each stage.


func whole*(count: Count, measure: Measure): int = int(count.amounts[measure].get(0))
  ## Give count as whole number, 0 where tallier cannot take it.


proc takeCounts*(tally: Tally[Stage], unit: Unit): Counts =
  ## Give counts of each stage, over readings of that unit that tally keeps.
  for stage in StageShown.low..StageShown.high:
    for measure in Measure:
      if measure == Measure.Time: continue
      result[stage].amounts[measure] = tally.most(unit, stage, measure, as_own = true)
  for age in 0..<tally.len(unit):
    let reading = tally.reading(unit, age).get
    for stage in StageShown.low..StageShown.high:
      result[stage].runs = max(result[stage].runs, reading.rows[stage].calls)
    for stage, steps in LUT_STEPS_BY_STAGE:
      if steps == Stage.Keep: continue
      result[stage].steps = max(result[stage].steps, reading.rows[steps].calls)
