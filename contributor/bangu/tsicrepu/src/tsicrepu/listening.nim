## Listen to speech while its audio arrives, and give each leaf as soon as nothing can change it.
##   Recogniser is given with each call, so any model that gives `Shares` can hear (`hear`).
##   Recogniser hears window again and again, and `STEPS_EACH` new steps of each window are judged,
##       or twice as many at steady pace:
##
##     |-- STEPS_BEFORE --|-- STEPS_EACH --|-- STEPS_AFTER --|
##     heard, for sense   judged now       heard, judged next
##
##   Model hears worse with less on either side (`PROVENANCE.md`, Live speech).
##     Cost: leaf comes `STEPS_AFTER` later, and each second of audio is heard about ten times.
##   Judge, collector and rules are those of recorded speech, so nothing here knows lojban.
##     Bounds of quiet and voice come from last `STEPS_KEPT` steps, since rest is not known yet.
##   Speech gives same leaves however its audio is cut into parts (`suites/test_listening.nim`).
##   Storage of listener is bounded, though it is `seq`: each hearing drops what no later one reads.
##   Recorded speech is heard whole here too, in windows that overlap (`hearWhole`).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ./[hearing, leaves, phones, spectra, waves]
from ./recognisers import STEPS_HEARD


type Pace* {.pure.} = enum  ## Define how often recogniser hears next window of live speech.
  Quick  ## Ask for window each `STEPS_EACH` steps, so each syllable comes soonest.
  Steady  ## Ask half as often, for machine that would fall behind; as much comes out right.

const  #  Fix window that recogniser hears, in steps of 10 ms; `app/teaching/corpora.nim` reads it.
  STEPS_BEFORE = 416  ## Fix steps before new ones; shorter past made more sounds unclear.
  STEPS_EACH = 48  ## Fix new steps of each window; fewer cost more hearings.
  LUT_STEPS_EACH_BY_PACE = [Pace.Quick: STEPS_EACH, Pace.Steady: 2 * STEPS_EACH]
    ## Give new steps of each window at each pace.
  STEPS_AFTER = 24  ## Fix steps after new ones; fewer made more sounds unclear.
  STEPS_WINDOW = 7_000  ## Fix most steps of recording that recogniser hears at once, i.e. 70 s.
  STEPS_AROUND = 500  ## Fix steps that window of recording hears on each side of those it judges.
  STEPS_KEPT = 1_000  ## Fix steps whose loudness bounds quiet and voice, i.e. 10 s.
  STEPS_MARGIN = STEPS_HEARD - STEPS_FRAME  ## Fix steps that last frame hears past its own two.

static:
  doAssert STEPS_AROUND mod STEPS_FRAME == 0, "Speech around window should be whole frames."
  doAssert STEPS_WINDOW > 4 * STEPS_AROUND, "Window should judge more than it hears twice."
  doAssert STEPS_EACH mod STEPS_FRAME == 0, "Window should hold whole frames."
  doAssert STEPS_BEFORE mod STEPS_FRAME == 0, "Window should open with whole frame."
  doAssert STEPS_KEPT >= REACH_JUDGE + LUT_STEPS_EACH_BY_PACE.max + STEPS_AFTER + STEPS_MARGIN,
    "Listener should keep each level that judge looks back on."

type  #  Define what hears, and what it listens with.
  Hear* = proc (spectrum: Spectrum): seq[Shares]
    ## Define what gives chances of each reading in each frame of spectrum.

  Listener* = object  ## Define listener to one speech, open until `finish` closes it.
    pace*: Pace  ## Give how often recogniser hears; caller can change it between two calls.
    samples: seq[float32]  ## Keep samples from step before next one, or from start of speech.
    spectrum: Spectrum  ## Keep steps that next window holds.
    first, steps: int  ## Give first step of `spectrum`, and count steps taken from audio.
    count: int  ## Count samples of speech, taken or not.
    count_before: int  ## Count samples of speeches before this one, which `pause` closed.
    frames: int  ## Count frames judged.
    loudness: Loudness
    judge: Judge
    collector: Collector


proc hearWhole*(spectrum: Spectrum, hear: Hear): seq[Shares] =
  ## Give chances of each reading in each frame of recording, which is heard in windows.
  ##   Model weighs each moment against each other one.
  ##     So its memory grows with square of length: 120 s took 5.6 GB (`PROVENANCE.md`, Recogniser).
  ##   Neighbours overlap, and each frame comes from window that holds more speech around it.
  ##     Cost: 10 s around each border are heard twice.
  var first = 0  # Step where window starts.
  while true:
    let
      finish = min(first + STEPS_WINDOW, spectrum.steps)
      shares = hear(Spectrum(values: spectrum.values[first*BANDS..<finish*BANDS]))
      is_last = finish == spectrum.steps
      dropped = if is_last: 0 else: STEPS_AROUND div STEPS_FRAME
    result.add shares[result.len-first div STEPS_FRAME..<shares.len-dropped]
    if is_last: return
    first = result.len * STEPS_FRAME - STEPS_AROUND


func take(listener: var Listener, count: int) =
  ## Take next `count` steps from samples, or each step left where fewer are.
  ##   Step hears samples on both sides, so piece holds one more step at each end.
  let
    before = min(listener.steps, 1)
    piece = Wave(samples: listener.samples[0..<min(listener.samples.len, (before+count+1)*STEP)])
    (spectrum, levels, levels_lifted) = (piece.toSpectrum, piece.levels, piece.lift.levels)
    taken = min(count, spectrum.steps - before)
    known = min(before + taken, levels.len)
  listener.spectrum.values.add spectrum.values[before*BANDS..<(before+taken)*BANDS]
  listener.loudness.add(levels[before..<known], levels_lifted[before..<known], most = STEPS_KEPT)
  listener.steps += taken

  # Drop samples that no later step hears.
  listener.samples = listener.samples[
    min(listener.samples.len, max(0, before+taken-1)*STEP)..^1]


func time*(listener: Listener): Moment {.inline.} =
  ## Give time where speech starts that listener hears now, after those that `pause` closed.
  Moment(listener.count_before div (RATE div 1_000))


func later(heard: Heard, time: Moment): Heard =
  ## Give sound that comes so much later.
  result = heard
  result.time_start = Moment(int(heard.time_start) + int(time))
  result.time_finish = Moment(int(heard.time_finish) + int(time))


proc judge(listener: var Listener, hear: Hear, count = int.high): seq[Leaf] =
  ## Judge next `count` frames of window, or each one left.
  ##   Steps that next window does not hold are dropped then.
  let
    shares = hear(listener.spectrum)
    skipped = listener.frames - listener.first div STEPS_FRAME
  for i in skipped..<min(shares.len, skipped + min(count, shares.len)):
    for heard in listener.judge.gather(shares[i], listener.loudness):
      result.add listener.collector.gather(heard.later(listener.time))
    inc listener.frames
  let first = max(0, listener.frames * STEPS_FRAME - STEPS_BEFORE)
  listener.spectrum.values = listener.spectrum.values[(first-listener.first)*BANDS..^1]
  listener.first = first


proc listen*(listener: var Listener, samples: openArray[float32], hear: Hear): seq[Leaf] =
  ## Take next samples of speech, at `RATE`, and give each leaf that they settle.
  ##   Few samples settle none, and wait for more; `hear` runs once for each window of its pace.
  let each = LUT_STEPS_EACH_BY_PACE[listener.pace]
  listener.samples.add samples
  listener.count += samples.len
  while true:
    let
      finish = listener.frames * STEPS_FRAME + each + STEPS_AFTER + STEPS_MARGIN
      count = finish - listener.steps
    if listener.samples.len < (min(listener.steps, 1) + count + 1) * STEP: return
    listener.take(count)
    result.add listener.judge(hear, each div STEPS_FRAME)


proc pause*(listener: var Listener, hear: Hear): seq[Leaf] =
  ## Give each leaf that still waits, as speech ends here, and other speech may follow.
  ##   Next speech stands behind this one, in text and in time.
  ##     It is heard anew else, since it can come from other room, or other microphone.
  listener.take(listener.samples.len)
  if listener.spectrum.steps >= STEPS_HEARD: result = listener.judge(hear)
  for heard in listener.judge.finish(listener.loudness):
    result.add listener.collector.gather(heard.later(listener.time))
  result.add listener.collector.pause
  listener = Listener(
    pace: listener.pace, count_before: listener.count_before + listener.count,
    collector: listener.collector
  )


proc finish*(listener: var Listener, hear: Hear): seq[Leaf] =
  ## Give each leaf that still waits, as last speech ends here, i.e. `pause`.
  ##   Listener is then as new, at its pace.
  result = listener.pause(hear)
  listener = Listener(pace: listener.pace)
