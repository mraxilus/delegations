## Show how speech becomes text: page that hears microphone or recording, and writes its syllables.
##   Script runs in two roles: page, and worker that hears (`hearer.nim`).
##     So drawing never waits for model, and compiler checks each message between them.
##   Page tests what this project does alone, so it holds no text, no words and no tree (#1605).
##     It shows leaves as listener gives them, and what each one says of its sound.
##   Speech stays on device: page loads files beside it, and sends nothing.
##   Recording goes same way as live speech, only faster, so both show what listener does live.
##     Cost: page hears it less well than `nim r tools/build.nim listen`, which knows what follows.
##   Each speech stands behind that before it, so page drops one only where person clears page.
##     Cost: speech that follows long recording waits until that is heard.
##   Audio stays in memory until then too, so person can play each syllable again.
##     Cost: 11 MB for each minute of microphone at 48,000 samples each second.
##   Times are taken only while sidebar shows them (VII.4).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, asyncjs, jsffi, options, sequtils]

import ricysoho/sidebar
import tallier

import ../../src/tsicrepu
import ../../src/tsicrepu/runtimes_page
import ./[actions, browser, excerpts, exchanges, files, hearer, shown, ways, words]


const  #  Fix how page feeds worker, and symbols of model.
  PATH_SYMBOLS {.strdefine: "tsicrepu.symbols".} = ""  ## Name list of symbols, which build gives.
  SECONDS_PIECE = 0.96  ## Fix length of each piece of recording, i.e. one window at steady pace.
  PIXELS_NEAR = 84
    ## Fix how near its end page follows new syllables, i.e. two lines of 42 pixels (`.heard`).
    ##   New syllables add one line at once, and person who scrolled up by more reads there.
  BYTES_STEP = 10_000_000
    ## Fix how much more of model comes before status says so, since screen reader says each.
    ##   Whole model then takes 15 of them, and suite bounds that count.
  SECONDS_STEP = 5
    ## Fix how much more is heard of recording before status says so, as for `BYTES_STEP`.
    ##   Choice: page hears them in 2.4 s at pace `Steady`, while screen reader says one.
  SECONDS_ECHO = 0.3
    ## Fix how long page hears silence after sound of card, since loudspeaker and room come late.
    ##   Choice that nobody measured (`PROVENANCE.md`, Page).

type  #  Define what page holds.
  Sums = object  ## Define times of one speech, in milliseconds, over seconds that were timed.
    seconds, model, sounds, drawing: float

  Speech = object  ## Define audio of one speech, i.e. of one recording or one use of microphone.
    pieces: seq[JsObject]
    rate: int  ## Give rate of audio.

  Page = object  ## Define state of page.
    worker: JsObject  ## Hold worker, `nil` until person first asks for speech.
    is_open: bool  ## Tell whether model hears.
    said: string  ## Hold last state that page said.
    is_failed: bool  ## Tell whether model did not load, which only new visit can mend.
    failure: string
      ## Hold what last act of person could not do; it stands until next act, so answer of worker
      ##     writes nothing over it.
    bytes: int  ## Count bytes of model that came.
    turn: int  ## Count times that person cleared page; answers of older turns are dropped.
    asks: int  ## Count asks of person for speech; browser can give microphone of older one late.
    opened: Future[void]  ## Hold last recording that person opened, until its audio is given.
    count_opening: int  ## Count recordings whose audio browser still reads.
    microphone: JsObject  ## Hold microphone while it is heard.
    speeches: seq[Speech]  ## Hold each speech since page was empty.
    is_given: bool  ## Tell whether last speech still takes audio.
    pace: Option[Pace]  ## Hold pace at which worker heard last, which suite of page reads.
    starts: seq[int]
      ## Give time in milliseconds where each speech starts, up to one that worker hears next.
    seconds, seconds_heard: float  ## Give length of all audio, and how much of it worker heard.
    seconds_done: float  ## Give length of speeches heard to their end.
    is_behind: bool
      ## Tell whether audio waits that came while model opened, or while other speech was heard.
    seconds_waited: float  ## Give length of audio that came until worker caught up with it.
    leaves: seq[Leaf]
    at: int  ## Count bytes of text of leaves.
    chosen: int  ## Give leaf whose card is open.
    held: JsObject  ## Hold syllable that kept its place as lines changed last, `nil` until then.
    top_held: float  ## Give that place, from top of window.
    sound: JsObject  ## Hold last sound that card played, `nil` until first one.
    tally: Tally[Work]  ## Hold times of drawing, while sidebar shows times.
    sums: Sums
    delays: seq[float]  ## Hold seconds from end of each live syllable to page.
    is_parted: bool  ## Tell whether next leaves open new line, since speech before them ended.

var STATE = Page(starts: @[0])  ## Hold state of page, which each handler reaches.



#[ Words ]#

proc write(id: cstring, words: string) = byId(id).textContent = cstring(words)
  ## Write words of message into element.
proc show(id: cstring, is_shown = true) = byId(id).hidden = not is_shown
  ## Show element, or hide it.
proc enable(id: cstring, is_enabled = true) = byId(id).disabled = not is_enabled
  ## Let button be pressed, or not.


func state(page: Page): string =
  ## Give words of what page does now, first of what person waits for longest.
  const whole = BYTES_MODEL + BYTES_LIBRARY
  if page.is_failed: Message.StateNoModel.words(LANGUAGE_PAGE)
  elif page.failure.len > 0: page.failure
  elif page.worker.isAbsent:  # Page loads nothing before it has audio.
    if page.count_opening > 0: Message.StateReading.words(LANGUAGE_PAGE) else: ""
  elif page.bytes < whole:
    LANGUAGE_PAGE.loading(page.bytes div BYTES_STEP * BYTES_STEP, whole)
  elif not page.is_open: Message.StateOpening.words(LANGUAGE_PAGE)
  elif not page.microphone.isAbsent: Message.StateListening.words(LANGUAGE_PAGE)
  elif page.starts.high < page.speeches.len:
    LANGUAGE_PAGE.hearing(
      int(page.seconds_heard - page.seconds_done) div SECONDS_STEP * SECONDS_STEP,
      int(page.seconds - page.seconds_done + 0.5)
    )
  elif page.count_opening > 0: Message.StateReading.words(LANGUAGE_PAGE)
  elif page.speeches.len == 0: Message.StateReady.words(LANGUAGE_PAGE)
  else: Message.StateDone.words(LANGUAGE_PAGE)


proc sayState(is_asked = false) =
  ## Say what page does now, where that changed since page last said it.
  ##   Screen reader says each change, so page writes no words again.
  ##   Act of person asks for words in any case, since other ones can stand there.
  let words = STATE.state
  if words == STATE.said and not is_asked: return
  STATE.said = words
  write("status", words)


proc forgetFailure() =
  ## Forget what last act could not do, as person starts next one, so page says its state again.
  ##   Model that failed serves no act, so page says that at each one.
  STATE.failure = ""
  sayState(is_asked = STATE.is_failed)


proc sayFailure(words: string) =
  ## Say what act of person could not do, until next act.
  STATE.failure = words
  sayState(is_asked = true)


proc sayFailure(message: Message) = sayFailure(message.words(LANGUAGE_PAGE))
  ## Say message so.


proc allowClear() = enable("clear", STATE.speeches.len > 0 or STATE.count_opening > 0)
  ## Let person clear page where it holds speech, also before first syllable of it.



#[ Sidebar ]#

proc isCardOpen(): bool = not byId("card").hidden.to(bool)
  ## Tell whether sidebar holds card, which it does only while syllable is chosen.
proc isTimesOpen(): bool = not byId("times").hidden.to(bool)
  ## Tell whether sidebar holds times.
proc isSettingsOpen(): bool = not byId("settings").hidden.to(bool)
  ## Tell whether sidebar holds settings.


proc buttonChosen(): JsObject = byId("heard").querySelector(cstring("[aria-pressed=true]"))
  ## Give button of syllable that person chose, `null` where none.


proc placeRead(): JsObject =
  ## Give syllable that should keep its place in window as lines change: one that person reads.
  ##   It is chosen one where person sees it.
  ##   At end of page it is last one, so end stays as near, and page goes on to follow new ones.
  ##   Elsewhere it is first one below bar, save where person scrolled nowhere since last change.
  ##     It is then one that was held before, since other one starts that line once lines changed.
  ##       Text would else move by one line each time that sidebar opens and closes.
  let (button, bar) = (buttonChosen(), byId("bar"))
  if not button.isAbsent and button.isBelow(bar): return button
  if countBelow() < PIXELS_NEAR: return byId("heard").querySelector(cstring(".leaf:last-of-type"))
  if not STATE.held.isAbsent and abs(STATE.held.topOf - STATE.top_held) <= 1: return STATE.held
  firstBelow(".leaf", bar)


proc layOut(place: JsObject) =
  ## Open sidebar where it holds something, else close it, and keep place as lines change.
  ##   Shared routine shows sidebar at once, and cuts lines one frame later.
  ##   Place is read after it, since it moves syllable that taller bar of phone would hide.
  byId("page").toggleSide(
    is_shown = isCardOpen() or isTimesOpen() or isSettingsOpen(), place = place)
  STATE.held = place
  if not place.isAbsent: STATE.top_held = place.topOf



#[ Times ]#

proc drawTimes() =
  ## Draw time of each work for each second of speech, then speed and delay.
  if not isTimesOpen(): return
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


proc showTimes(is_shown: bool) =
  ## Open times in sidebar, or close them, and time work only while they are open.
  ##   Key that stood in times goes to button that opens them.
  if is_shown == isTimesOpen(): return
  let
    place = placeRead()
    is_within = byId("times").contains(DOCUMENT.activeElement).to(bool)
  show("times", is_shown)
  layOut(place)
  discard byId("times-open").setAttribute(cstring("aria-pressed"), cstring($is_shown))
  STATE.sums = Sums()
  if is_shown: STATE.tally.start(is_counting = false) else: STATE.tally.stop()
  post Ask(turn: STATE.turn, kind: AskKind.Time, is_timed: is_shown)
  drawTimes()
  if is_within: byId("times-open").takeKey


proc closeTimes() =
  ## Close times, and take key to button that opens them.
  ##   Safari gives no key to button that pointer presses, so this asks nobody where key stands.
  ask(Action.Times)
  byId("times-open").takeKey



#[ Settings ]#

proc toggleSettings() =
  ## Open settings in sidebar, or close them, and take key along.
  ##   Card stands last in page, so key goes there at once, past each syllable.
  let (is_shown, place) = (not isSettingsOpen(), placeRead())
  show("settings", is_shown)
  layOut(place)
  discard byId("settings-open").setAttribute(cstring("aria-pressed"), cstring($is_shown))
  drawSettings()
  takeKey(if is_shown: byId("settings-title") else: byId("settings-open"))



#[ Syllables ]#

proc closeCard() =
  ## Close card, let its syllable go, and take key back there.
  if not isCardOpen(): return
  let (button, place) = (buttonChosen(), placeRead())
  if not button.isAbsent:
    discard button.setAttribute(cstring("aria-pressed"), cstring("false"))
    button.takeKey
  show("card", false)
  layOut(place)


proc toggleCard(button: JsObject, is_by_key: bool) =
  ## Open card of syllable that person chose, or close it where it is open already.
  ##   Card stands last in page, so key goes there at once; pointer leaves key at syllable.
  let former = buttonChosen()
  if button.matches(cstring("[aria-pressed=true]")).to(bool):
    closeCard()
    return
  if not former.isAbsent: discard former.setAttribute(cstring("aria-pressed"), cstring("false"))
  STATE.chosen = button.getAttribute(cstring("data-leaf")).toCount
  discard button.setAttribute(cstring("aria-pressed"), cstring("true"))
  let leaf = STATE.leaves[STATE.chosen]
  byId("card-titles").innerHTML = cstring(leaf.toTitles(LANGUAGE_PAGE))
  byId("card-parts").innerHTML = cstring(leaf.toParts(LANGUAGE_PAGE))
  show("card")
  layOut(button)
  takeKey(if is_by_key: byId("card-play") else: button)


proc stopSound() =
  ## Stop sound of card, where one plays; page still asks it whether room holds its echo.
  if not STATE.sound.isAbsent: STATE.sound.stop


proc showSyllable(words: string) =
  ## Open card of syllable that person named by its number or its place.
  let
    chosen = if isCardOpen(): some(STATE.chosen) else: none(int)
    at = STATE.leaves.findSyllable(chosen, words)
  if at.isNone:
    sayFailure Message.LineNoSyllable
    return
  if at == chosen: return
  toggleCard(
    byId("heard").querySelector(cstring("[data-leaf='" & $at.get & "']")), is_by_key = true)


proc playChosen() =
  ## Play audio of syllable whose card is open, with some of what stands around it.
  stopSound()
  let
    leaf = STATE.leaves[STATE.chosen]
    at = STATE.starts.countIt(it <= int(leaf.time_start)) - 1
    (speech, start) = (STATE.speeches[at], STATE.starts[at])
    cut = excerpt(
      Moment(int(leaf.time_start) - start), Moment(int(leaf.time_finish) - start), speech.rate,
      speech.pieces.foldl(a + b.count, 0)
    )
    samples = speech.pieces.join(cut.around.a, cut.around.len).sounding(cut, speech.rate)
  STATE.sound = samples.play(speech.rate, SECONDS_FADE, SECONDS_ECHO)


proc draw(answer: Answer) =
  ## Write next leaves, and count their time and their delay.
  let heard = byId("heard")
  if STATE.pace != some(answer.pace):
    STATE.pace = some(answer.pace)
    discard heard.setAttribute(cstring("data-pace"), cstring($answer.pace))
  STATE.seconds_heard += answer.seconds
  if STATE.is_behind:
    STATE.seconds_waited = STATE.seconds
    STATE.is_behind = STATE.seconds - STATE.seconds_heard > SECONDS_PIECE
  if answer.leaves.len > 0:
    STATE.tally.act(Work.Drawing):
      let is_near = countBelow() < PIXELS_NEAR
      show("blank", false)
      discard heard.insertAdjacentHTML(
        cstring("beforeend"),
        cstring(answer.leaves.toMarkup(STATE.leaves.len, STATE.at, STATE.is_parted))
      )
      STATE.is_parted = false
      if is_near: scrollToEnd()
      discard countBelow()  # Lay page out now, inside time of drawing.
    STATE.leaves.add answer.leaves
    STATE.at = STATE.leaves[^1].finish
    for id in ["copy-text", "copy-nif"]: enable(cstring(id))
    if not STATE.microphone.isAbsent:  # Clock of speech stands still once microphone stops.
      for leaf in answer.leaves:
        let finish = int(leaf.time_finish) / 1_000
        if leaf.kind != KindLeaf.Pause and finish >= STATE.seconds_waited:
          STATE.delays.add STATE.seconds - finish  # Audio that waited delays no listener.
  if answer.times.is_taken:
    STATE.sums.seconds += answer.seconds
    STATE.sums.model += answer.times.model
    STATE.sums.sounds += answer.times.sounds
    if answer.leaves.len > 0 and STATE.tally.len(Unit.Act) > 0:
      STATE.sums.drawing += STATE.tally.reading(Unit.Act).get.whole[Measure.Time].get(0)
  drawTimes()


proc closeNext() =
  ## Close part of sidebar that holds focus, else card, then times, then settings.
  ##   Original: `keyPressed` of `rictadni/app/page.nim`, whose Escape does same (II.10).
  let focus = DOCUMENT.activeElement
  if isSettingsOpen() and (byId("settings").contains(focus).to(bool) or
      not (isCardOpen() or isTimesOpen())): toggleSettings()
  elif isTimesOpen() and (byId("times").contains(focus).to(bool) or not isCardOpen()):
    closeTimes()
  else: closeCard()



#[ Speech ]#

proc give(samples: JsObject, rate: int, is_live = false) =
  ## Give worker next samples; first ones of speech open it, and say their rate.
  if not STATE.is_given:
    (STATE.is_given, STATE.is_behind) = (true, true)  # Next answer tells whether anything waits.
    STATE.speeches.add Speech(rate: rate)
    allowClear()
    post Ask(turn: STATE.turn, kind: AskKind.Start, rate: rate, is_live: is_live)
  STATE.speeches[^1].pieces.add samples
  STATE.seconds += samples.count / rate
  post Ask(turn: STATE.turn, kind: AskKind.Samples, samples: samples)


proc giveLive(samples: JsObject, rate: int) =
  ## Give worker next samples of microphone, and silence while card plays.
  ##   Loudspeaker comes back through microphone, so page would write its own sound as speech.
  ##     Cost: what person says meanwhile is lost.
  let is_heard = not STATE.sound.isAbsent and STATE.sound.isHeard
  give(if is_heard: samples.silence else: samples, rate, is_live = true)


proc finish() =
  ## End speech that takes audio, so that worker settles what still waits.
  if not STATE.is_given: return
  STATE.is_given = false
  post Ask(turn: STATE.turn, kind: AskKind.Finish)


proc stop() =
  ## Give microphone back, and end its speech.
  ##   Every way that live speech ends goes through here, so microphone never stays on.
  if STATE.microphone.isAbsent: return
  close(STATE.microphone)
  STATE.microphone = nil
  write("listen", Message.SpeechListen.words(LANGUAGE_PAGE))
  finish()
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
    STATE.is_open = true
    sayState()
  of AnswerKind.Failed: fail(cstring(answer.reason))
  of AnswerKind.Heard:
    if answer.turn != STATE.turn: return
    draw(answer)
    sayState()
  of AnswerKind.Finished:
    if answer.turn != STATE.turn: return
    STATE.starts.add int(answer.next)
    STATE.seconds_done = STATE.seconds_heard
    STATE.is_parted = STATE.leaves.len > 0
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
  ## Forget each speech, also one that browser still reads, and start new turn.
  ##   Microphone stays as it is, so speech that goes on opens next text.
  ##     Cost: `Listen` that waits for recording waits on, until person presses it again.
  closeCard()
  stopSound()
  inc STATE.turn
  byId("heard").textContent = cstring("")
  STATE.speeches.setLen 0
  STATE.starts = @[0]
  STATE.leaves.setLen 0
  STATE.delays.setLen 0
  STATE.opened = nil
  STATE.held = nil
  (STATE.count_opening, STATE.failure) = (0, "")
  (STATE.is_given, STATE.is_parted, STATE.at) = (false, false, 0)
  (STATE.seconds, STATE.seconds_heard, STATE.seconds_done) = (0.0, 0.0, 0.0)
  (STATE.seconds_waited, STATE.sums) = (0.0, Sums())
  post Ask(turn: STATE.turn, kind: AskKind.Drop)
  for id in ["copy-text", "copy-nif"]: enable(cstring(id), false)
  allowClear()
  show("blank")
  drawTimes()


proc toggleMicrophone() {.async.} =
  ## Open microphone, or stop it.
  ##   New speech stands behind that on page, so person can stop and go on.
  ##   Recordings that person opened before are read first, and only then browser is asked.
  ##     So no microphone is on while page shows `Listen`.
  forgetFailure()
  if not STATE.microphone.isAbsent:
    stop()
    return
  inc STATE.asks
  let ask = STATE.asks
  await STATE.opened
  if STATE.is_failed or ask != STATE.asks: return
  let microphone = await openMicrophone()
  if STATE.is_failed or ask != STATE.asks:  # Model failed, or person chose other speech meanwhile.
    if not microphone.isAbsent: close(microphone)
    return
  if microphone.isAbsent:
    sayFailure Message.StateNoMicrophone
    return
  STATE.microphone = microphone
  startWorker()
  microphone.start(giveLive, stop)
  write("listen", Message.SpeechStop.words(LANGUAGE_PAGE))
  sayState(is_asked = true)


proc giveRecording(file: JsObject; before: Future[void]; turn: int) {.async.} =
  ## Give worker recording, piece by piece, once recording before it is given.
  ##   Longer one takes longer to decode, so order of person would be lost else.
  let samples = await decode(file, RATE)
  await before
  if turn != STATE.turn: return  # Person cleared page meanwhile.
  dec STATE.count_opening
  allowClear()
  if samples.isAbsent:
    sayFailure Message.StateNoAudio
    return
  if STATE.is_failed:
    sayState(is_asked = true)
    return
  startWorker()
  let piece = int(SECONDS_PIECE * RATE)
  for first in countup(0, samples.count - 1, piece):
    give(samples.part(first, min(samples.count, first + piece)), RATE)
  finish()
  sayState(is_asked = true)


proc openRecording(file: JsObject) =
  ## Put recording behind speech on page.
  ##   It ends live speech, which would else go on before it for ever.
  stop()
  inc STATE.asks
  inc STATE.count_opening
  allowClear()
  forgetFailure()
  STATE.opened = giveRecording(file, STATE.opened, STATE.turn)


proc copy(text: string) {.async.} =
  ## Copy text, and say whether browser allowed it.
  forgetFailure()
  if STATE.leaves.len == 0:
    sayFailure Message.LineNothing
    return
  if await copyText(cstring(text)): write("status", Message.SpeechCopied.words(LANGUAGE_PAGE))
  else: sayFailure Message.SpeechNotCopied



#[ Page ]#

proc run(action: Action, words: string) =
  ## Do what button, key, line or file asks; `ways.nim` does rest itself.
  case action
  of Action.Listen: discard toggleMicrophone()
  of Action.Open: chooseFile("file", "open")
  of Action.Text: discard copy(STATE.leaves.toText)
  of Action.Nif: discard copy(STATE.leaves.toNif)
  of Action.Clear:
    clear()
    sayState(is_asked = true)
  of Action.Syllable: showSyllable(words)
  of Action.Play: (if isCardOpen(): playChosen() else: sayFailure Message.LineNoCard)
  of Action.Close: closeCard()
  of Action.Change: toggleSettings()
  of Action.Line: discard byId("line").focus()
  of Action.Times, Action.Save .. Action.Before: discard


proc wire() =
  ## Give each button and key its action.
  for (id, action) in {
    "listen": Action.Listen, "open": Action.Open, "clear": Action.Clear, "copy-text": Action.Text,
    "copy-nif": Action.Nif, "card-close": Action.Close, "card-play": Action.Play,
    "times-open": Action.Times, "settings-open": Action.Change, "settings-close": Action.Change,
  }:
    closureScope:
      let asked = action
      byId(cstring(id)).listen("click", proc (event: JsObject) = ask(asked))
  byId("times-close").listen("click", proc (event: JsObject) = closeTimes())
  byId("file").listen("change", proc (event: JsObject) =
    let file = byId("file").files[0]
    if not file.isAbsent: openRecording(file)
    byId("file").value = cstring(""))  # Same file can then be chosen again.
  byId("heard").listen("click", proc (event: JsObject) =
    let button = event.target.closest(cstring("[data-leaf]"))
    if not button.isAbsent: toggleCard(button, event.isByKey))
  DOCUMENT.listen("keydown", proc (event: JsObject) =
    if event.key.to(cstring) == "Escape": closeNext()
    else: discard pressKey(event))
  openWays(Handlers(
    run: run,
    show: proc (chosen: Chosen) = showTimes(chosen.isOn(Action.Times)),
    say: proc (words: string) = (if words.len > 0: sayFailure(words) else: forgetFailure())
  ))


when isMainModule:
  if IS_WORKER: startHearer() else: wire()
