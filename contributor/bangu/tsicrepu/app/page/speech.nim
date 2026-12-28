## Show how speech becomes text: page that hears microphone or recording, and writes its syllables.
##   Script runs in two roles: page, and worker that hears (`hearer.nim`).
##     So drawing never waits for model, and compiler checks each message between them.
##   Page tests what this project does alone, so it holds no text, no words and no tree (#1605).
##     It shows leaves as listener gives them, and what each one says of its sound.
##   Speech stays on device: page loads files beside it, and sends nothing.
##   Recording goes same way as live speech, only faster, so both show what listener does live.
##     Cost: page hears it less well than `nim r tools/build.nim listen`, which knows what follows.
##   Audio stays in memory until next speech, so person can play each syllable again.
##     Cost: 11 MB for each minute of microphone at 48,000 samples each second.
##   Times are taken only while their panel is open (VII.4).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, asyncjs, jsffi, options, sequtils]

import tallier

import ../../src/tsicrepu
import ../../src/tsicrepu/runtimes_page
import ./[browser, excerpts, exchanges, files, hearer, shown, words]


const  #  Fix how page feeds worker, and symbols of model.
  PATH_SYMBOLS {.strdefine: "tsicrepu.symbols".} = ""  ## Name list of symbols, which build gives.
  SECONDS_PIECE = 0.96  ## Fix length of each piece of recording, i.e. one window at steady pace.
  PIXELS_NEAR = 80  ## Fix how near its end page follows new syllables.
  BYTES_STEP = 10_000_000  ## Fix how much more of model comes before status says so.
  SECONDS_STEP = 5  ## Fix how much more is heard of recording before status says so.
  SECONDS_ECHO = 0.3
    ## Fix how long page hears silence after sound of card, since loudspeaker and room come late.

type  #  Define what page holds.
  Sums = object  ## Define times of one speech, in milliseconds, over seconds that were timed.
    seconds, model, sounds, drawing: float

  Page = object  ## Define state of page.
    worker: JsObject  ## Hold worker, `nil` until person first asks for speech.
    is_open: bool  ## Tell whether model hears.
    said: string  ## Hold last state that page said.
    is_failed: bool  ## Tell whether model did not load, which only new visit can mend.
    bytes: int  ## Count bytes of model that came.
    turn: int  ## Give number of speech; answers of older ones are dropped.
    asks: int  ## Count asks of person for speech; browser can answer older one late.
    microphone: JsObject  ## Hold microphone while it is heard.
    is_done: bool  ## Tell whether speech is heard to its end.
    pieces: seq[JsObject]  ## Hold audio of speech.
    rate: int  ## Give rate of audio.
    seconds, seconds_heard: float  ## Give length of audio, and how much of it worker heard.
    seconds_waited: float  ## Give length of audio that came before model opened.
    leaves: seq[Leaf]
    at: int  ## Count bytes of text of leaves.
    chosen: int  ## Give leaf whose card is open.
    sound: JsObject  ## Hold last sound that card played, `nil` until first one.
    tally: Tally[Work]  ## Hold times of drawing, while their panel is open.
    sums: Sums
    delays: seq[float]  ## Hold seconds from end of each live syllable to page.

var STATE: Page  ## Hold state of page, which each handler reaches.



#[ Words ]#

proc write(id: cstring, words: string) = byId(id).textContent = cstring(words)
  ## Write words of message into element.
proc say(message: Message) = write("status", message.words(LANGUAGE_PAGE))
  ## Say what page does now.
proc show(id: cstring, is_shown = true) = byId(id).hidden = not is_shown
  ## Show element, or hide it.
proc enable(id: cstring, is_enabled = true) = byId(id).disabled = not is_enabled
  ## Let button be pressed, or not.


func state(page: Page): string =
  ## Give words of what page does now, first of what person waits for longest.
  const whole = BYTES_MODEL + BYTES_LIBRARY
  if page.is_failed: Message.StateNoModel.words(LANGUAGE_PAGE)
  elif page.bytes < whole:
    LANGUAGE_PAGE.loading(page.bytes div BYTES_STEP * BYTES_STEP, whole)
  elif not page.is_open: Message.StateOpening.words(LANGUAGE_PAGE)
  elif not page.microphone.isAbsent: Message.StateListening.words(LANGUAGE_PAGE)
  elif page.pieces.len == 0: Message.StateReady.words(LANGUAGE_PAGE)
  elif page.is_done: Message.StateDone.words(LANGUAGE_PAGE)
  else:
    LANGUAGE_PAGE.hearing(
      int(page.seconds_heard) div SECONDS_STEP * SECONDS_STEP, int(page.seconds + 0.5))


proc sayState(is_asked = false) =
  ## Say what page does now, where that changed since page last said it.
  ##   Screen reader says each change, so page writes no words again.
  ##   Act of person asks for words in any case, since other ones can stand there.
  let words = STATE.state
  if words == STATE.said and not is_asked: return
  STATE.said = words
  write("status", words)



#[ Times ]#

proc drawTimes() =
  ## Draw time of each work for each second of speech, then speed and delay.
  if byId("times").hidden.to(bool): return
  let
    sums = STATE.sums
    rows = {
      "model": sums.model, "sounds": sums.sounds, "drawing": sums.drawing,
    }
    whole = sums.model + sums.sounds
    is_any = sums.seconds > 0
  show("times-blank", not is_any)
  show("times-rows", is_any)
  if not is_any: return
  let most = rows.mapIt(it[1]).max
  for (name, value) in rows:
    write(cstring("times-" & name), LANGUAGE_PAGE.milliseconds(value / sums.seconds))
    byId(cstring("times-" & name & "-bar")).style.width = cstring($(100 * value / most) & "%")
  write("times-speed", LANGUAGE_PAGE.speed(sums.seconds * 1_000 / whole))
  show("times-delay", STATE.delays.len > 0)
  if STATE.delays.len > 0:  # Person notices slowest one first (VII.13).
    write("times-delay",
      LANGUAGE_PAGE.delay(STATE.delays.max, STATE.delays.sorted[STATE.delays.len div 2]))


proc post(ask: Ask) =
  ## Ask worker, where it stands.
  if not STATE.worker.isAbsent: STATE.worker.post ask.toJs


proc toggleTimes() =
  ## Open panel of times, or close it, and time work only while it is open.
  ##   Beside panel, text takes more lines, so page that stood at its end goes there again.
  ##     Else it would follow new syllables no more.
  let
    is_shown = byId("times").hidden.to(bool)
    is_near = countBelow() < PIXELS_NEAR
  show("times", is_shown)
  if is_near: scrollToEnd()
  discard byId("times-open").setAttribute(cstring("aria-pressed"), cstring($is_shown))
  STATE.sums = Sums()
  if is_shown: STATE.tally.start(is_counting = false) else: STATE.tally.stop()
  post Ask(turn: STATE.turn, kind: AskKind.Time, is_timed: is_shown)
  drawTimes()



#[ Syllables ]#

proc closeCard() =
  ## Close card, let its syllable go, and take key back there.
  if byId("card").hidden.to(bool): return
  let button = byId("heard").querySelector(cstring("[aria-pressed=true]"))
  if not button.isAbsent:
    discard button.setAttribute(cstring("aria-pressed"), cstring("false"))
    discard button.focus()
  show("card", false)


proc toggleCard(button: JsObject, is_by_key: bool) =
  ## Open card of syllable that person chose, or close it where it is open already.
  ##   Card stands last in page, so key goes there at once; pointer leaves key at syllable.
  let is_open = button.matches(cstring("[aria-pressed=true]")).to(bool)
  closeCard()
  if is_open: return
  STATE.chosen = button.getAttribute(cstring("data-leaf")).toCount
  discard button.setAttribute(cstring("aria-pressed"), cstring("true"))
  byId("card-leaf").innerHTML = cstring(STATE.leaves[STATE.chosen].toCard(LANGUAGE_PAGE))
  show("card")
  showWhole(button)
  discard (if is_by_key: byId("card-play") else: button).focus()


proc stopSound() =
  ## Stop sound of card, where one plays; page still asks it whether room holds its echo.
  if not STATE.sound.isAbsent: STATE.sound.stop


proc playChosen() =
  ## Play audio of syllable whose card is open, with some of what stands around it.
  stopSound()
  let
    leaf = STATE.leaves[STATE.chosen]
    count = STATE.pieces.foldl(a + b.count, 0)
    cut = excerpt(leaf.time_start, leaf.time_finish, STATE.rate, count)
    samples = STATE.pieces.join(cut.around.a, cut.around.len).sounding(cut, STATE.rate)
  STATE.sound = samples.play(STATE.rate, SECONDS_FADE, SECONDS_ECHO)


proc draw(answer: Answer) =
  ## Write next leaves, and count their time and their delay.
  let heard = byId("heard")
  if answer.leaves.len > 0:
    STATE.tally.act(Work.Drawing):
      let is_near = countBelow() < PIXELS_NEAR
      show("blank", false)
      discard heard.insertAdjacentHTML(
        cstring("beforeend"), cstring(answer.leaves.toMarkup(STATE.leaves.len, STATE.at)))
      if is_near: scrollToEnd()
      discard countBelow()  # Lay page out now, inside time of drawing.
    STATE.leaves.add answer.leaves
    STATE.at = STATE.leaves[^1].finish
    for id in ["copy-text", "copy-nif", "clear"]: enable(cstring(id))
    if not STATE.microphone.isAbsent:  # Clock of speech stands still once microphone stops.
      for leaf in answer.leaves:
        let finish = int(leaf.time_finish) / 1_000
        if leaf.kind != KindLeaf.Pause and finish >= STATE.seconds_waited:
          STATE.delays.add STATE.seconds - finish  # Model that still opens delays no listener.
  STATE.seconds_heard += answer.seconds
  if answer.times.is_taken:
    STATE.sums.seconds += answer.seconds
    STATE.sums.model += answer.times.model
    STATE.sums.sounds += answer.times.sounds
    if answer.leaves.len > 0 and STATE.tally.len(Unit.Act) > 0:
      STATE.sums.drawing += STATE.tally.reading(Unit.Act).get.whole[Measure.Time].get(0)
  drawTimes()



#[ Speech ]#

proc give(samples: JsObject, rate: int) =
  ## Give worker next samples; first ones of speech say their rate.
  if STATE.pieces.len == 0:
    STATE.rate = rate
    post Ask(turn: STATE.turn, kind: AskKind.Start, rate: rate)
  STATE.pieces.add samples
  STATE.seconds += samples.count / rate
  post Ask(turn: STATE.turn, kind: AskKind.Samples, samples: samples)


proc giveLive(samples: JsObject, rate: int) =
  ## Give worker next samples of microphone, and silence while card plays.
  ##   Loudspeaker comes back through microphone, so page would write its own sound as speech.
  ##     Cost: what person says meanwhile is lost.
  let is_heard = not STATE.sound.isAbsent and STATE.sound.isHeard
  give(if is_heard: samples.silence else: samples, rate)


proc stop() =
  ## Give microphone back, and settle what still waits.
  ##   Every way that live speech ends goes through here, so microphone never stays on.
  if STATE.microphone.isAbsent: return
  close(STATE.microphone)
  STATE.microphone = nil
  write("listen", Message.SpeechListen.words(LANGUAGE_PAGE))
  if STATE.pieces.len > 0: post Ask(turn: STATE.turn, kind: AskKind.Finish)
  sayState()


proc fail(reason: cstring) =
  ## Say that model did not load or stopped, and write why for person who works on page.
  logError(reason)
  STATE.is_failed = true
  stop()
  sayState()


proc take(answer: Answer) =
  ## Take one message of worker.
  case answer.kind
  of AnswerKind.Loaded:
    STATE.bytes += answer.bytes
    sayState()
  of AnswerKind.Opened:
    (STATE.is_open, STATE.seconds_waited) = (true, STATE.seconds)
    discard byId("heard").setAttribute(cstring("data-pace"), cstring($answer.pace))
    sayState()
  of AnswerKind.Failed: fail(cstring(answer.reason))
  of AnswerKind.Heard:
    if answer.turn != STATE.turn: return
    draw(answer)
    sayState()
  of AnswerKind.Finished:
    if answer.turn != STATE.turn: return
    STATE.is_done = true
    sayState()


proc startWorker() =
  ## Start worker and load model, once person first asks for speech.
  if not STATE.worker.isAbsent: return
  STATE.worker = startWorker("script")
  STATE.worker.onMessage(proc (message: JsObject) = message.to(Answer).take)
  STATE.worker.onFailure(fail)
  post Ask(kind: AskKind.Open, files: Files(
    library: LIBRARY.cstring.toAddress,
    symbols: static(staticRead(PATH_SYMBOLS)),
    parts: PARTS.mapIt(PartModel(
      address: it.name.cstring.toAddress, skip: it.bytes.header.len, bytes: it.bytes
    ))
  ))
  post Ask(turn: STATE.turn, kind: AskKind.Drop)
  post Ask(kind: AskKind.Time, is_timed: STATE.tally.isMeasuring)


proc clear() =
  ## Forget speech, and start new turn.
  closeCard()
  stopSound()
  inc STATE.turn
  byId("heard").textContent = cstring("")
  STATE.pieces.setLen 0
  STATE.leaves.setLen 0
  STATE.delays.setLen 0
  (STATE.at, STATE.seconds, STATE.seconds_heard, STATE.sums) = (0, 0.0, 0.0, Sums())
  (STATE.seconds_waited, STATE.is_done) = (0.0, false)
  post Ask(turn: STATE.turn, kind: AskKind.Drop)
  for id in ["copy-text", "copy-nif", "clear"]: enable(cstring(id), false)
  show("blank")
  drawTimes()


proc toggleMicrophone() {.async.} =
  ## Open microphone, or stop it.
  ##   Speech on page stays until new one comes.
  if not STATE.microphone.isAbsent:
    stop()
    return
  if STATE.is_failed:
    sayState(is_asked = true)
    return
  inc STATE.asks
  let
    ask = STATE.asks
    microphone = await openMicrophone()
  if ask != STATE.asks:  # Person chose other speech while browser asked.
    if not microphone.isAbsent: close(microphone)
    return
  if microphone.isAbsent:
    say Message.StateNoMicrophone
    return
  clear()
  STATE.microphone = microphone
  startWorker()
  microphone.start(giveLive, stop)
  write("listen", Message.SpeechStop.words(LANGUAGE_PAGE))
  sayState(is_asked = true)


proc openRecording(file: JsObject) {.async.} =
  ## Give worker recording, piece by piece.
  ##   Speech on page stays until new one comes.
  stop()
  inc STATE.asks
  let
    ask = STATE.asks
    samples = await decode(file, RATE)
  if ask != STATE.asks: return
  if samples.isAbsent:
    say Message.StateNoAudio
    return
  clear()
  if STATE.is_failed:
    sayState(is_asked = true)
    return
  startWorker()
  let piece = int(SECONDS_PIECE * RATE)
  for first in countup(0, samples.count - 1, piece):
    give(samples.part(first, min(samples.count, first + piece)), RATE)
  post Ask(turn: STATE.turn, kind: AskKind.Finish)
  sayState(is_asked = true)


proc copy(text: string) {.async.} =
  ## Copy text, and say whether browser allowed it.
  let is_copied = await copyText(cstring(text))
  say(if is_copied: Message.SpeechCopied else: Message.SpeechNotCopied)



#[ Page ]#

proc wire() =
  ## Give each button and key its act.
  byId("listen").listen("click", proc (event: JsObject) = discard toggleMicrophone())
  byId("open").listen("click", proc (event: JsObject) = discard byId("file").click())
  byId("file").listen("change", proc (event: JsObject) =
    let file = byId("file").files[0]
    if not file.isAbsent: discard openRecording(file)
    byId("file").value = cstring(""))  # Same file can then be chosen again.
  byId("clear").listen("click", proc (event: JsObject) =
    stop()
    clear()
    if not STATE.worker.isAbsent: sayState(is_asked = true))
  byId("copy-text").listen("click", proc (event: JsObject) = discard copy(STATE.leaves.toText))
  byId("copy-nif").listen("click", proc (event: JsObject) = discard copy(STATE.leaves.toNif))
  byId("heard").listen("click", proc (event: JsObject) =
    let button = event.target.closest(cstring("[data-leaf]"))
    if not button.isAbsent: toggleCard(button, event.isByKey))
  byId("card-close").listen("click", proc (event: JsObject) = closeCard())
  byId("card-play").listen("click", proc (event: JsObject) = playChosen())
  byId("times-open").listen("click", proc (event: JsObject) = toggleTimes())
  byId("times-close").listen("click", proc (event: JsObject) =
    toggleTimes()
    discard byId("times-open").focus())
  DOCUMENT.listen("keydown", proc (event: JsObject) =
    if event.key.to(cstring) == "Escape": closeCard()
    elif event.altKey.to(bool) and event.code.to(cstring) == "KeyP":
      discard event.preventDefault()
      toggleTimes())


when isMainModule:
  if IS_WORKER: startHearer() else: wire()
