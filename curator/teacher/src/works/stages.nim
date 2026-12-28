## Name stages of frame, so that page, terminal and test time frame of each work by same names.
##   Work gives its frame as template (`drawStaged`), which hands each stage to routine of caller.
##     So library reads no clock and imports no profiler, and still says where its time goes.
##     Rejected: tally as parameter, since each project that takes works would then need tallier.
##     Cost: template is compiled again for each caller.
##   Stage gives count of its steps, and caller counts them beside its time.
##     Step is what loops of stage do: one point moved, one turn of map, one cell coloured, one
##         level compared, one zero written, one item listed or passed on, or one answer derived.
##     So walk that goes too far, or answer derived again, shows as steps where time alone is vague.
##     Steps of lean loops come from its bounds, so count costs nothing there.

{.experimental: "strictFuncs".}

import std/strformat


type Stage* {.pure.} = enum  ## Define stages of frame, and what caller counts beside them.
  Compute  ## Derive what frame shows: places of points, turns of map, rounds or texts found.
  Light  ## Add glow to cell of each point, and fade it.
  Keep  ## Keep past state (`Fault.Hoarded`).
  Colour  ## Turn palette, and give each cell its colour.
  Census  ## Count cells at each level, or letters of texts.
  Canvas  ## Put picture on canvas of browser, or read it back; page alone.
  Elements  ## Write or build elements of page, or draw chart of census; page alone.
  Report  ## Draw figures of profiler itself; page alone.
  Frame  ## Hold each stage above but `Report`, in frame or in answer to event; page alone.
  StepsCompute  ## Count steps of `Compute`; it takes no time of its own, and nor do those below.
  StepsLight
  StepsColour
  StepsCensus

const LUT_STEPS_BY_STAGE*: array[Stage.Compute..Stage.Census, Stage] = [
  Stage.StepsCompute,
  Stage.StepsLight,
  Stage.Keep,  # Copy of state is no step, and its caller counts it as copy.
  Stage.StepsColour,
  Stage.StepsCensus,
]
  ## Hold member that counts steps of each stage of work.

static:
  for stage, steps in LUT_STEPS_BY_STAGE:
    doAssert stage == Stage.Keep or $steps == &"Steps{stage}",
      &"Steps of stage should be counted under its own name; got `{steps}` for `{stage}`."


template untimed*(stage: Stage, steps: untyped) =
  ## Run stage with nothing beside it, for `draw` of each work.
  discard steps
