## Take what frame of page costs from tallier, stage by stage, for panel that shows it.
##   Tallier is package (Article II.8): it times stages, counts what each one copies, builds and
##       reads, and keeps frames that person looks back on.
##
##   Each pick is measured in two parts, since counts slow what they count.
##     First part counts, over few frames: copies, arrays, elements, sizes read, runs and steps.
##       They are same in each frame, so few frames give them.
##     Second part takes times alone, for as long as picture plays.
##     Copied value of Julia set takes 0.1 s in frame, and about three times that while it is
##         counted; so one part alone would show cost that nobody pays.
##     Cost: first figures come eight frames later.
##   Figures of times cover last `READINGS` frames since pick, and curve covers more of them.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/options

import pkg/tallier

import ../src/works
import ./[browser, counts, curves]


const  #  Bound frames of each part.
  FRAMES_COUNTED = 8  ## Count frames of first part; hoard keeps state in each fourth one.
  FRAMES_COUNTED_LEAST = 2  ## Count frames that slow picture gives, before `MS_COUNTED` ends part.
  MS_COUNTED = 400.0  ## Bound length of first part.
  FRAMES_FIRST = 5  ## Count frames of second part before its first figures.
  FRAMES_BROWSER = 3
    ## Count last frames whose share of browser panel shows, as mean.
    ##   Such share stands in reading alone, and one reading takes 0.2 ms in Chromium.

type  #  Define what panel shows.
  Part {.pure.} = enum  ## Define parts of measurement.
    Stopped, Counting, Timing

  Split* = object  ## Define milliseconds of one frame, or of mean one, by who took them.
    stages*: array[StageShown, float]
    browser*: float  ## Hold style, layout and paint, 0 where browser gives no message.
    whole*: float

  Costs* = object  ## Define figures of times since pick.
    frames*: int  ## Count frames behind curve.
    code*, interval*: float  ## Hold medians: code of page in frame, and time between two frames.
    axis*: float  ## Hold length of axis of curve, in milliseconds.
    shares_code*, shares_frame*: Shares
    slow*: float  ## Hold time that one frame of hundred takes at least.
    mean*, slowest*: Split
    longest*: Split  ## Hold most that each stage took in one frame.

var  #  Hold tally of page and its part; browser calls frame with time alone, so both are global.
  TALLY_PAGE*: Tally[Stage]  ## Hold what tallier measured since pick.
  PART_NOW: Part
  MS_PART: float  ## Hold clock as part began.


template timed*(name: Stage, steps: untyped) =
  ## Run stage of work under clock of tally, and count its steps beside it.
  let steps_stage = TALLY_PAGE.stage(name, steps)
  if steps_stage > 0: TALLY_PAGE.count(LUT_STEPS_BY_STAGE[name], steps_stage)



#[ Parts ]#

proc begin(part: Part) =
  ## Forget last part, and begin this one.
  ##   Part that counts opens its first frame at once, so act that began it is counted too.
  ##     Part that times waits for next frame of browser, since shorter one would bend curve.
  TALLY_PAGE.stop
  TALLY_PAGE.start(is_counting = part == Part.Counting)
  if part == Part.Counting: TALLY_PAGE.frame
  TALLY_PAGE.follow
  PART_NOW = part
  MS_PART = now()


proc measureAgain*() = begin(Part.Counting)
  ## Measure from first part on, as after each pick.


proc stopMeasuring*() =
  ## Stop to measure, as where page is paused and draws nothing more.
  TALLY_PAGE.stop
  PART_NOW = Part.Stopped


proc isTimed*(): bool = PART_NOW == Part.Timing and TALLY_PAGE.len(Unit.Frame) >= FRAMES_FIRST
  ## Tell whether second part has frames enough for figures.


proc isCounted*(): bool =
  ## Tell whether first part has frames enough for counts.
  if PART_NOW != Part.Counting: return false
  let frames = TALLY_PAGE.len(Unit.Frame)
  frames >= FRAMES_COUNTED or
      (frames >= FRAMES_COUNTED_LEAST and now() - MS_PART >= MS_COUNTED)


proc endCounting*(): Counts =
  ## Give counts of first part, and begin second one.
  result = TALLY_PAGE.takeCounts(Unit.Frame)
  begin(Part.Timing)



#[ Times ]#

proc takeCosts*(): Costs =
  ## Give figures of second part, over its frames so far.
  ##   Runs seldom, and never in part that counts.
  let slowest = TALLY_PAGE.slowest(Unit.Frame).get

  proc msOwn(reading: Reading[Stage], stage: Stage): float =
    ## Give time that stage took in reading, without stages inside it.
    reading.rows[stage].own[Measure.Time].get(0)

  # Take mean, most and slowest of each stage.
  result.interval = TALLY_PAGE.median(Unit.Frame, Measure.Time).get(0)
  result.code = TALLY_PAGE.median(Unit.Act, Measure.Time).get(0)
  result.mean.whole = TALLY_PAGE.mean(Unit.Frame, Measure.Time).get(0)
  result.slowest.whole = slowest.whole[Measure.Time].get(0)
  result.longest.whole = result.slowest.whole
  for stage in StageShown.low..StageShown.high:
    result.mean.stages[stage] =
      TALLY_PAGE.mean(Unit.Frame, stage, Measure.Time, as_own = true).get(0)
    result.longest.stages[stage] =
      TALLY_PAGE.most(Unit.Frame, stage, Measure.Time, as_own = true).get(0)
    result.slowest.stages[stage] = slowest.msOwn(stage)

  # Take share of browser, which stands in readings alone.
  let ages = min(FRAMES_BROWSER, TALLY_PAGE.len(Unit.Frame))
  for age in 0..<ages:
    let ms = TALLY_PAGE.reading(Unit.Frame, age).get.ms_browser.get(0)
    result.mean.browser += ms / float(ages)
    result.longest.browser = max(result.longest.browser, ms)
  result.slowest.browser = slowest.ms_browser.get(0)
  result.longest.browser = max(result.longest.browser, result.slowest.browser)

  # Take curve of frames, and of code of page inside them.
  result.axis = axis(result.slowest.whole)
  let marks = times(result.axis)
  result.frames = TALLY_PAGE.shares(Unit.Frame, marks, result.shares_frame)
  discard TALLY_PAGE.shares(Unit.Act, marks, result.shares_code)
  result.slow = result.shares_frame.timeSlow(marks, 0.01)
