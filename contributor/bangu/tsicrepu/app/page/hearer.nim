## Turn speech into leaves in worker of page: load model, then take samples as they come.
##   Worker serves one ask, then looks for new ones.
##     So speech that person cleared leaves queue at once, however much of it waits.
##   Pace of live speech follows machine (`paces.nim`), as time of each window tells it.
##     Clock is read twice for each window, also while nobody asks for times (VII.4).
##   Recording is heard at steady pace, and so is live speech that waited, as for model that loads.
##     Model then runs half as often, so machine that keeps up with quick pace needs it for 55% of
##         its time.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[asyncjs, deques, jsffi, options]

import tallier

import ../../src/tsicrepu
import ../../src/tsicrepu/runtimes_page
import ./[browser, exchanges, paces]


const  #  Fix how worker measures its machine.
  STEPS_FULL = 495
    ## Fix steps of whole window at quick pace; those that open speech hold fewer, and tell less.
  TRIALS = 3  ## Count windows of trial; first ones warm library, and last one is timed.

type Hearer = object  ## Define state of worker.
  recogniser: Recogniser
  listener: Listener
  resampler: Resampler
  queue: Deque[Ask]  ## Hold asks that wait.
  turn: int  ## Give turn that worker hears.
  rate: int  ## Give rate of samples of that speech.
  is_live: bool  ## Tell whether person says it now.
  pacer: Pacer
  is_open, is_working: bool  ## Tell whether model is open, and whether queue is walked.
  tally: Tally[Work]  ## Hold times of work, while page asks for them.

var STATE: Hearer  ## Hold state of worker, which each message reaches.

proc say(answer: Answer) = SELF.post answer.toJs
  ## Send answer to page.


func secondsWaiting(hearer: Hearer): float =
  ## Count seconds of speech that worker hears which wait for it, up to first that is late.
  ##   So queue of long wait is not walked for each of its asks.
  for ask in hearer.queue:
    if ask.kind != AskKind.Samples or result > SECONDS_BEHIND: return
    result += ask.samples.count / hearer.rate


func pace(hearer: Hearer): Pace =
  ## Give pace of speech that worker hears.
  if hearer.is_live: hearer.pacer.pace(hearer.secondsWaiting) else: Pace.Steady


proc hearWeighed(spectrum: Spectrum): seq[Shares] =
  ## Give chances of one window through model, and weigh time of whole one.
  ##   Window at steady pace holds more steps, so its time counts as that of quick one.
  let start = now()
  result = STATE.tally.stage(Work.Model): STATE.recogniser.hear(spectrum)
  let milliseconds = now() - start
  if spectrum.steps >= STEPS_FULL: STATE.pacer.weigh(milliseconds * (STEPS_FULL / spectrum.steps))


proc fail(reason: string) =
  ## Say that model did not open.
  say Answer(turn: STATE.turn, kind: AnswerKind.Failed, reason: reason)


proc open(files: Files) {.async.} =
  ## Load model, time it, and choose first pace.
  ##   Browser raises errors of its own kind, which are no `CatchableError`.
  try:
    let model = await initModel(
      files.library, files.parts,
      proc (bytes: int) = say Answer(turn: STATE.turn, kind: AnswerKind.Loaded, bytes: bytes)
    )
    STATE.recogniser = initRecogniser(model, files.symbols)
    var milliseconds = 0.0
    for _ in 1..TRIALS:
      let start = now()
      discard STATE.recogniser.hear(Spectrum(values: newSeq[float32](STEPS_FULL * BANDS)))
      milliseconds = now() - start
    STATE.pacer = initPacer(milliseconds)
    STATE.is_open = true
    say Answer(turn: STATE.turn, kind: AnswerKind.Opened)
  except CatchableError as error: fail(error.msg)
  except JsError as error: fail($error.message)


proc answerLeaves(leaves: seq[Leaf], seconds: float) =
  ## Send leaves that last act settled, and split its time between model and code around it.
  var times: Times
  if STATE.tally.isMeasuring and STATE.tally.len(Unit.Act) > 0:
    let
      reading = STATE.tally.reading(Unit.Act).get
      whole = reading.whole[Measure.Time].get(0)
      model = reading.rows[Work.Model].own[Measure.Time].get(0)
    times = Times(is_taken: true, model: model, sounds: whole - model)
  say Answer(
    turn: STATE.turn, kind: AnswerKind.Heard, leaves: leaves, seconds: seconds,
    pace: STATE.listener.pace, times: times
  )


proc serve(ask: Ask) =
  ## Do what one ask of this turn wants.
  case ask.kind
  of AskKind.Drop, AskKind.Open, AskKind.Time: discard  # Each is taken as it comes.
  of AskKind.Start:
    (STATE.rate, STATE.is_live) = (ask.rate, ask.is_live)
    STATE.resampler = initResampler(ask.rate)
  of AskKind.Samples:
    STATE.listener.pace = STATE.pace
    let leaves = STATE.tally.act(Work.Hearing):
      STATE.listener.listen(STATE.resampler.resample(ask.samples.toSamples), hearWeighed)
    answerLeaves(leaves, ask.samples.count / STATE.rate)
  of AskKind.Finish:
    let leaves = STATE.tally.act(Work.Hearing):
      STATE.listener.listen(STATE.resampler.finish, hearWeighed) & STATE.listener.pause(hearWeighed)
    answerLeaves(leaves, 0)
    say Answer(turn: STATE.turn, kind: AnswerKind.Finished, next: STATE.listener.time)


proc walk() =
  ## Serve one ask, then look for new messages before next one.
  STATE.is_working = STATE.is_open and STATE.queue.len > 0
  if not STATE.is_working: return
  STATE.queue.popFirst.serve
  soon walk


proc startHearer*() =
  ## Take each ask of page.
  SELF.onMessage(proc (message: JsObject) =
    let ask = message.to(Ask)
    if ask.kind == AskKind.Open:
      discard open(ask.files).then(proc () = soon walk)
      return
    if ask.kind == AskKind.Time:
      if ask.is_timed: STATE.tally.start(is_counting = false) else: STATE.tally.stop()
      return
    if ask.kind == AskKind.Drop:
      STATE.turn = ask.turn
      STATE.listener = Listener()
      STATE.queue.clear
      return
    STATE.queue.addLast ask
    if not STATE.is_working: walk())
