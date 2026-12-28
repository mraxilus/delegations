## Turn speech into leaves in worker of page: load model, then take samples as they come.
##   Worker serves one ask, then looks for new ones.
##     So speech that person cleared leaves queue at once, however much of it waits.
##   Pace follows machine: model hears one window of silence, and slow one asks half as often.
##     Window of `Pace.Quick` holds 0.48 s of new speech, so model that takes longer falls behind.
##     Pace is chosen once, as model opens, so one visit hears each speech alike.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[asyncjs, deques, jsffi, options]

import tallier

import ../../src/tsicrepu
import ../../src/tsicrepu/runtimes_page
import ./[browser, exchanges]


const  #  Fix how worker measures its machine.
  STEPS_TRIAL = 495  ## Fix steps of window that trial hears, i.e. those of live speech.
  TRIALS = 3  ## Count windows of trial; first ones warm library, and last one is timed.
  MILLISECONDS_QUICK = 300.0
    ## Fix most time of window at quick pace, which leaves third of its 480 ms free.

type Hearer = object  ## Define state of worker.
  recogniser: Recogniser
  listener: Listener
  resampler: Resampler
  queue: Deque[Ask]  ## Hold asks that wait.
  turn: int  ## Give turn that worker hears.
  rate: int  ## Give rate of samples of that speech.
  pace: Pace  ## Give pace that machine keeps up with.
  is_open, is_working: bool  ## Tell whether model is open, and whether queue is walked.
  tally: Tally[Work]  ## Hold times of work, while page asks for them.

var STATE: Hearer  ## Hold state of worker, which each message reaches.

proc say(answer: Answer) = SELF.post answer.toJs
  ## Send answer to page.


proc hear(spectrum: Spectrum): seq[Shares] =
  ## Give chances of one window through model.
  STATE.tally.stage(Work.Model): STATE.recogniser.hear(spectrum)


proc fail(reason: string) =
  ## Say that model did not open.
  say Answer(turn: STATE.turn, kind: AnswerKind.Failed, reason: reason)


proc open(files: Files) {.async.} =
  ## Load model, time it, and choose pace.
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
      discard hear(Spectrum(values: newSeq[float32](STEPS_TRIAL * BANDS)))
      milliseconds = now() - start
    STATE.pace = if milliseconds <= MILLISECONDS_QUICK: Pace.Quick else: Pace.Steady
    STATE.listener = Listener(pace: STATE.pace)
    STATE.is_open = true
    say Answer(turn: STATE.turn, kind: AnswerKind.Opened, pace: STATE.pace)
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
    turn: STATE.turn, kind: AnswerKind.Heard, leaves: leaves, seconds: seconds, times: times
  )


proc serve(ask: Ask) =
  ## Do what one ask of this turn wants.
  case ask.kind
  of AskKind.Drop, AskKind.Open, AskKind.Time: discard  # Each is taken as it comes.
  of AskKind.Start:
    STATE.rate = ask.rate
    STATE.resampler = initResampler(ask.rate)
  of AskKind.Samples:
    let leaves = STATE.tally.act(Work.Hearing):
      STATE.listener.listen(STATE.resampler.resample(ask.samples.toSamples), hear)
    answerLeaves(leaves, ask.samples.count / STATE.rate)
  of AskKind.Finish:
    let leaves = STATE.tally.act(Work.Hearing):
      STATE.listener.listen(STATE.resampler.finish, hear) & STATE.listener.pause(hear)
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
      STATE.listener = Listener(pace: STATE.pace)
      STATE.queue.clear
      return
    STATE.queue.addLast ask
    if not STATE.is_working: walk())
