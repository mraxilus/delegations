## Take what frame of page costs from tallier, stage by stage, for panel that shows it.
##   Tallier is package (Article II.8): it times stages, counts what each one copies, builds and
##       reads, and keeps frames that person looks back on.
##
##   Each pick is measured in two parts, since counts slow what they count.
##     First part counts, over few frames: copies, arrays, elements, sizes read, runs and steps.
##       They are same in each frame, so few frames give them.
##     Second part takes times alone, for as long as picture plays.
##     Small copy takes about three times as long while it is counted, and frame of many faults
##         takes such copies by million; so one part alone would show cost that nobody pays.
##     Cost: first figures come eight frames later.
##   Rows and medians cover last 480 frames since pick (`READINGS`), and curves 2,048 (`TIMES`).
##     So slow frame stays in curve, and in `1 in 100`, after its row forgot it.
##   Code of frame is stage `Stage.Frame`, which holds answers to events of that frame too.
##     Tallier keeps no such time past its rows, so this module keeps them for curve of code.
##   Share of browser stands in whole reading alone, and one reading takes 0.3 ms in Chromium.
##     So this module reads one frame in seven, and row gives mean of those.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, options]

import pkg/tallier

import ../src/works
import ./[browser, counts, curves]


const  #  Bound frames of each part.
  FRAMES_COUNTED = 8  ## Count frames of first part; hoard keeps state in each fourth one.
  FRAMES_COUNTED_LEAST = 2  ## Count frames that slow picture gives, before `MS_COUNTED` ends part.
  MS_COUNTED = 400.0
    ## Bound length of first part, so that figures of times follow pick in under half second.
  FRAMES_FIRST = 5
    ## Count frames of second part before its first figures.
    ##   Median of five stands over two slow frames, as collector can give, and comes in 0.1 s.
  FRAMES_SAMPLE = 7
    ## Count frames from one reading of browser's share to next.
    ##   Panel draws each 30 or 60 frames, and browser lays out its new words then.
    ##     Seven shares no factor with either, so readings meet such frame as often as it comes.
  SAMPLES = READINGS div FRAMES_SAMPLE  ## Bound shares kept, so they cover frames that rows do.

type  #  Define what panel shows.
  Part {.pure.} = enum  ## Define parts of measurement.
    Stopped, Counting, Timing

  Split* = object  ## Define milliseconds of one frame, or of mean one, by who took them.
    stages*: array[StageShown, float]
    browser*: Option[float]  ## Hold style, layout and paint, none where no reading has them.
    whole*: float

  Costs* = object  ## Define figures of times since pick.
    frames*: int  ## Count frames behind curve.
    code*, interval*: float  ## Hold medians: code of page in frame, and time between two frames.
    axis*: float  ## Hold length of axis of curve, in milliseconds.
    shares_code*, shares_frame*: Shares
    slow*: Option[float]  ## Hold time that slowest hundredth takes, none under 100 frames.
    mean*, slowest*: Split
    longest*: array[StageShown, float]  ## Hold most that each stage took in one frame.

var  #  Hold tally of page and its part; browser calls frame with time alone, so both are global.
  TALLY_PAGE*: Tally[Stage]  ## Hold what tallier measured since pick.
  PART_NOW: Part
  MS_PART: float  ## Hold clock as part began.
  FRAMES_PAGE, CODES: array[TIMES, float]
    ## Hold time of each frame since pick, and of code in it; second is ring, as tallier keeps.
  FRAMES_KEPT: int  ## Count frames whose code stands in ring.
  BROWSERS: array[SAMPLES, float]  ## Hold shares of browser read so far, as ring.
  BROWSERS_KEPT: int


template timed*(name: Stage, steps: untyped) = TALLY_PAGE.stageCounted(name, steps)
  ## Run stage of work under clock of tally of page, and count its steps beside it.



#[ Parts ]#

proc begin(part: Part) =
  ## Forget last part, and begin this one.
  ##   Part that counts opens its first frame at once, so act that began it is counted too.
  ##     Part that times waits for next frame of browser, since shorter one would bend curve.
  ##   Tallier takes memory at each start for all that it may keep, so unit keeps what part reads.
  ##     Press on fault then takes 6 ms, where defaults took 17 (Chromium 153, 2026-12-31).
  TALLY_PAGE.stop
  for unit in Unit: TALLY_PAGE.keep(unit, rows = 1, times = 1)  # Panel reads frames alone.
  if part == Part.Counting:
    TALLY_PAGE.keep(Unit.Frame, rows = FRAMES_COUNTED, times = FRAMES_COUNTED)
  else: TALLY_PAGE.keep(Unit.Frame, rows = READINGS, times = TIMES)
  TALLY_PAGE.start(is_counting = part == Part.Counting)
  if part == Part.Counting: TALLY_PAGE.frame
  TALLY_PAGE.follow
  PART_NOW = part
  MS_PART = now()
  FRAMES_KEPT = 0
  BROWSERS_KEPT = 0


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

proc keepFrame*() =
  ## Keep time of code in frame that closed last, and share of browser in one frame of seven.
  ##   Hot path: page calls it once in each frame, and it reads one cell of tally.
  let frames = TALLY_PAGE.numberFrame
  if PART_NOW != Part.Timing or frames == FRAMES_KEPT: return
  FRAMES_KEPT = frames
  CODES[(frames-1) mod TIMES] =
    TALLY_PAGE.most(Unit.Frame, Stage.Frame, Measure.Time, count = 1).get(0)
  if frames mod FRAMES_SAMPLE != 1: return
  let browser = TALLY_PAGE.reading(Unit.Frame).get.ms_browser
  if browser.isNone: return
  BROWSERS[BROWSERS_KEPT mod SAMPLES] = browser.get
  inc BROWSERS_KEPT


proc takeCosts*(): Costs =
  ## Give figures of second part, over its frames so far.
  ##   Runs seldom, and never in part that counts.
  let slowest_frame = TALLY_PAGE.slowest(Unit.Frame).get

  # Take medians, and mean, most and slowest of each stage.
  result.interval = TALLY_PAGE.median(Unit.Frame, Measure.Time).get(0)
  result.code = TALLY_PAGE.median(Unit.Frame, Stage.Frame, Measure.Time).get(0)
  result.mean.whole = TALLY_PAGE.mean(Unit.Frame, Measure.Time).get(0)
  result.slowest.whole = slowest_frame.whole[Measure.Time].get(0)
  for stage in StageShown.low..StageShown.high:
    result.mean.stages[stage] =
      TALLY_PAGE.mean(Unit.Frame, stage, Measure.Time, as_own = true).get(0)
    result.longest[stage] = TALLY_PAGE.most(Unit.Frame, stage, Measure.Time, as_own = true).get(0)
    result.slowest.stages[stage] = slowest_frame.rows[stage].own[Measure.Time].get(0)

  # Take share of browser, from frames read for it.
  let samples = min(BROWSERS_KEPT, SAMPLES)
  if samples > 0: result.mean.browser = some(sum(BROWSERS.toOpenArray(0, samples - 1)) /
      float(samples))
  result.slowest.browser = slowest_frame.ms_browser

  # Take curve of frames, and of code inside them, over all frames that ring holds.
  result.frames = TALLY_PAGE.times(Unit.Frame, FRAMES_PAGE)
  result.axis = axis(FRAMES_PAGE.toOpenArray(0, result.frames - 1).slowest(1))
  let marks = times(result.axis)
  result.shares_frame = FRAMES_PAGE.toOpenArray(0, result.frames - 1).shares(marks)
  result.shares_code = CODES.toOpenArray(0, min(FRAMES_KEPT, TIMES) - 1).shares(marks)
  if result.frames >= 100:
    result.slow = some(FRAMES_PAGE.toOpenArray(0, result.frames - 1).slowest(result.frames div 100))
