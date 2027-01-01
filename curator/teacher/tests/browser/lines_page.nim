## Hold that typed or spoken line does what control of page does, and that page answers it.
##   `tests/test_searches.nim` holds words of settings; here line meets page itself.
##   Mode says what can hear person: browser, host of page, or nothing.
##   Suite stands in place of each: no microphone and no server of speech takes part.

{.experimental: "strictFuncs".}

import std/[asyncjs, jsffi, strutils]

import ./[
  acts,
  report,
]


proc offerSpeech(kind: cstring) {.importjs:
    "((kind) => { HELD.heard = null; HELD.starts = 0; HELD.stops = 0; HELD.language = ''; " &
        "delete window.webkitSpeechRecognition; delete window.SpeechRecognition; " &
        "const start = (language) => { if (HELD.fault) throw new Error('refused'); " &
        "HELD.language = language; HELD.starts += 1; }; " &
        "if (kind === 'lines') window.SpeechRecognition = class { " &
        "constructor() { HELD.heard = this; } start() { start(this.lang); } " &
        "stop() { HELD.stops += 1; if (!HELD.is_slow) this.onend({}); } }; " &
        "if (kind === 'lines_host') window.claude = {use: async (name) => " &
        "name !== 'dictation' ? null : (HELD.heard = { " &
        "onPartial(f) { this.partial = f; }, onFinal(f) { this.final = f; }, " &
        "onState(f) { this.state = f; }, async start({language}) { start(language); }, " &
        "stop() { HELD.stops += 1; if (!HELD.is_slow) this.state({state: 'idle'}); }})}; })(#)".}
  ## Stand for browser that hears, for host that does, or for neither.

proc hear(text: cstring, is_whole: bool) {.importjs:
    "((text, whole) => { const it = HELD.heard; if (it.onresult) it.onresult({resultIndex: 1, " &
        "results: [null, Object.assign([{transcript: text}], {isFinal: whole})]}); " &
        "else (whole ? it.final : it.partial)({text}); })(#, #)".}
  ## Say words to whatever hears for page.

proc failHearing(error: cstring) {.importjs: "HELD.heard.onerror({error: #})".}
  ## Tell page that browser stopped hearing.

proc endHearing() {.importjs:
    "((it) => it.onend ? it.onend({}) : it.state({state: 'idle'}))(HELD.heard)".}
  ## End hearing without any press, as browser does after long silence.

proc slowHearing(is_slow: bool) {.importjs: "(HELD.is_slow = #)".}
  ## Let hearing end moment after page asks, as real one does, once suite says so.

proc refuseHearing(is_refused: bool) {.importjs: "(HELD.fault = #)".}
  ## Make next start fail, as where person refuses microphone.

proc startsHeard(): int {.importjs: "(HELD.starts)".}
  ## Count starts of hearing.

proc stopsHeard(): int {.importjs: "(HELD.stops)".}
  ## Count ends of hearing.

proc languageHeard(): cstring {.importjs: "(HELD.language)".}
  ## Read language that page asked for.

proc allowFiles(is_pressed: bool) {.importjs:
    "((is_pressed) => { HELD.opened = 0; HTMLInputElement.prototype.click = function () { " &
        "HELD.opened += 1; }; Object.defineProperty(navigator, 'userActivation', " &
        "{value: {isActive: is_pressed}, configurable: true}); " &
        "HELD.focus ??= HTMLElement.prototype.focus; HELD.is_shown = false; " &
        "HTMLElement.prototype.focus = function (options) { " &
        "HELD.is_shown = !!options?.focusVisible; HELD.focus.call(this, options); }; })(#)".}
  ## Stand for browser that lists files of person only after they pressed something.
  ##   It also keeps whether page asked for ring at focus, since browser draws none after mouse.

proc isFocusShown(): bool {.importjs: "(HELD.is_shown)".}
  ## Tell whether page asked for ring at element that it moved focus to last.

proc filesOpened(): int {.importjs: "(HELD.opened)".}
  ## Count lists of files that page asked browser for.

proc submit(form: JsObject) {.importjs: "#.requestSubmit()".}
  ## Send form, as Enter in its field does.

proc turnReal(): Future[void] {.importjs: "new Promise((go) => setTimeout(go, 0))".}
  ## Let host answer page.


proc holdLines*(mode: string) = offerSpeech(cstring(mode))
  ## Stand at edge of browser before script of page runs, as mode says.


proc answer(): string = acts.text(all(".line [role=status]")[0])
  ## Read what page answers, which person who hears page hears too.

proc buttonsSpeak(): seq[JsObject] = all(".line button")
  ## Find button that starts to hear; none where nothing hears.


proc typeLine(line: string): string =
  ## Send line as person types it, and give answer of page.
  byId("line").value = cstring(line)
  all(".line")[0].submit()
  expectThat byId("line").value.to(cstring).len == 0, "field is empty after line"
  answer()


proc askWhich*() =
  ## Send line that fits many settings, so page asks which, in longest answer that it gives.
  expectThat typeLine("again").len > 0, "page asks which"


proc checkTyped() =
  ## Hold lines that press buttons, change settings, ask back, and lead nowhere.
  for (line, expected, selector) in [
    ("undo", "“Undo” has nothing to do now.", "#work-Attractor:checked"),
    ("clear", "“Clear” has nothing to do now.", "#work-Attractor:checked"),
    ("julia", "(picture julia)", "#work-Julia:checked"),
    ("go back", "Undo", "#work-Attractor:checked"),
    ("go back", "“Undo” has nothing to do now.", "#work-Attractor:checked"),
    ("julia", "(picture julia)", "#work-Julia:checked"),
    ("Plant BLUR", "(blurred on)", "#fault-Blurred:checked"),
    ("undo", "Undo", "#faults:not(:has(:checked))"),
    ("redo", "Redo", "#fault-Blurred:checked"),
    ("clear", "Clear", "#faults:not(:has(:checked))"),
    ("pause", "Pause", "#pause[data-word=NamePlay]"),
    ("play", "Play", "#pause[data-word=NamePause]"),
    ("log scale", "log scale", "#log[aria-pressed=true]"),
    ("log off", "(log off)", "#log[aria-pressed=false]"),
    ("storage", "Storage for each item: off, on", "#fault-Built:not(:checked)"),
    ("storage", "Storage for each item: off, on", "#fault-Built:not(:checked)"),
    ("on", "(built on)", "#fault-Built:checked"),
    ("colours", "Turn the colours: 0 … 1", "#turn"),
    ("turn 0.5", "(turn 0.5)", "#turn"),
    ("nobody", "Which one: Work for nobody, Blur that nobody sees?", "#fault-Built:checked"),
    ("plant",
      "Which one: Copied value, Storage for each item, List grown from empty, Zeros first …?",
      "#fault-Built:checked"),
    ("purple", "I know no “purple” here.", "#work-Julia:checked"),
    ("next", "Picture?", "#work-Julia:checked"),
    ("previous", "Clear?", "#fault-Built:checked"),
    ("next", "Picture?", "#work-Julia:checked"),
    ("take", "Picture: Attractor, Julia set, Lace", "#work-Julia:checked"),
    ("previous", "(picture attractor)", "#work-Attractor:checked"),
    ("next", "(picture julia)", "#work-Julia:checked"),
    ("leave", "", "#work-Julia:checked"),
    ("next", "Picture?", "#work-Julia:checked"),
    ("previous", "Clear?", "#work-Julia:checked"),
    ("take", "(clear)", "#faults:not(:has(:checked))"),
    ("undo", "Undo", "#fault-Built:checked"),
    ("next", "Picture?", "#fault-Built:checked"),
    ("previous", "Clear?", "#fault-Built:checked"),
    ("redo", "Redo", "#faults:not(:has(:checked))"),
    ("undo", "Undo", "#fault-Built:checked"),
    ("take", "Clear?", "#fault-Built:checked"),  # Answer said other thing, so it asks again.
    ("purple", "I know no “purple” here.", "#fault-Built:checked"),
    ("take", "Clear?", "#fault-Built:checked"),
    ("leave", "", "#fault-Built:checked"),
    ("keep this view", "Keep this view", ".views li:only-child"),  # Views_page too.
    ("lace", "(picture lace)", "#work-Lace:checked"),
    ("view 1", "View 1: Julia set, colours at 50%, 1 fault", "#work-Julia:checked"),  # Views_page.
    ("view 2", "I know no “2” here.", ".views li:only-child"),  # Views_page too.
    ("view lace", "I know no “view” here.", ".views li"),  # Views_page too.
    ("remove",  # Views_page too.
      "Which one: Motion, log scale, Brightness of the picture, Copied value …?", ".views li"),
    ("remove view 1", "Remove", ".views ol:empty"),  # Views_page too.
    ("la .lojban.", "(language jbo)", "#language-jbo:checked"),
    ("purpla", "mi na jimpe zoi gy. purpla .gy.", "#work-Julia:checked"),
    ("ralte le vi se catlu", "ralte le vi se catlu", ".views li:only-child"),  # Views_page too.
    ("1moi se catlu",  # Views_page too.
      "1moi se catlu: julias. zei selcmi · skari: 50% · cfila: 1", ".views li"),
    ("vimcu le 2moi se catlu", "mi na jimpe zoi gy. 2moi .gy.", ".views li"),  # Views_page too.
    ("cliva", "", "#work-Julia:checked"),  # Line before last one still waits for next language.
    ("next", "se cuxna: pixra", "#work-Julia:checked"),
    ("vimcu", "vimcu", "#faults:not(:has(:checked))"),
    ("vimcu le 1moi se catlu", "vimcu", ".views ol:empty"),  # Views_page too.
    ("english", "(language en)", "#language-en:checked"),
  ]:
    let answered = typeLine(line)
    expectThat answered == expected, "page answers `" & line & "` by `" & expected & "`; got `" &
      answered & "`"
    expectThat all(selector).len == 1, "`" & line & "` gives `" & selector & "`"
  expectThat $byId("turn").value.to(cstring) == "0.5", "line turns colours"
  discard typeLine("storage")
  pick("language", "jbo")
  expectThat answer() == "cnino datnyvau be ro dacti: mipri, jarco",
    "answer follows language; got `" & answer() & "`"
  pick("language", "en")
  discard typeLine("(turn\v\f0.5)")
  expectThat answer() == "(turn 0.5)", "page reads line whatever its spaces are"
  let word = 'x'.repeat(400)
  expectThat typeLine(word) == "I know no “" & word & "” here.", "page answers long word"
  let box = all(".line p")[0]
  expectThat box.scrollWidth.to(int) <= box.clientWidth.to(int), "long word stays in its box"
  let before = answer()
  expectThat typeLine("  ") == before, "empty line says nothing new"
  plant("Grown")
  discard typeLine("lace")
  expectThat all("#fault-Grown:checked").len == 1, "line keeps what control did since last one"
  ended "Typed line does what control does, and page answers it"


proc checkRows() =
  ## Hold line that reaches row of view, whose words hold value (`views_page.nim`).
  let part = all(".views")[0]
  part.open = false
  for is_open in [true, false]:
    discard typeLine("kept views")
    expectThat part.open.to(bool) == is_open, "line opens list by its heading, and closes it again"
  discard typeLine("keep this view")
  expectThat part.open.to(bool), "list opens, so person sees what button says there"
  discard typeLine("view 1")
  let shown = acts.text(all(".views li button")[0])
  expectThat answer() == shown, "answer names view; got `" & answer() & "`"
  pick("language", "jbo")
  expectThat answer() != shown and answer() == acts.text(all(".views li button")[0]),
    "answer follows language; got `" & answer() & "`"
  pick("language", "en")
  discard byId("line").focus()
  discard typeLine("remove view 1")
  expectThat $DOCUMENT.activeElement.id.to(cstring) == "line", "person types on in field"
  ended "Line reaches row of view, and leaves person where they type"


proc checkSpoken() =
  ## Hold that page hears between two presses alone, shows words as they come, and runs whole ones.
  let button = buttonsSpeak()[0]
  expectThat acts.text(button) == "Speak" and startsHeard() == 0, "page hears nobody unasked"
  discard button.click()
  expectThat startsHeard() == 1 and $languageHeard() == "en-US", "press starts to hear"
  expectThat acts.text(button) == "Stop listening", "button says that page hears"
  let before = answer()
  hear("play", is_whole = false)
  expectThat $byId("line").value.to(cstring) == "play" and answer() == before,
    "field shows words that are not whole, and none of them runs"
  hear("lace", is_whole = true)
  expectThat answer() == "(picture lace)" and all("#work-Lace:checked").len == 1,
    "whole words run; got `" & answer() & "`"
  expectThat byId("line").value.to(cstring).len == 0, "field is empty again"
  hear("undo", is_whole = true)
  expectThat all("#work-Lace:checked").len == 0, "voice presses button too"
  let openings = all("[data-press]")
  expectThat openings.len > 0, "page marks each button that opens file"
  for opening in openings:
    let name = acts.text(opening)
    allowFiles(is_pressed = false)
    hear(cstring(name), is_whole = true)
    expectThat answer() == "Press “" & name & "” yourself. A browser lists your files only then.",
      "page asks for press, and claims no more; got `" & answer() & "`"
    expectThat filesOpened() == 0 and acts.text(DOCUMENT.activeElement) == name,
      "next press of person meets that button"
    expectThat isFocusShown(), "person sees which button that is"
    allowFiles(is_pressed = true)
    hear(cstring(name), is_whole = true)
    expectThat filesOpened() == 1 and answer() == name, "words open file once person pressed"
  byId("line").value = cstring("clear bl")
  hear("la", is_whole = false)
  hear("lace", is_whole = true)
  expectThat $byId("line").value.to(cstring) == "clear bl" and answer() == "(picture lace)",
    "voice leaves what person types"
  byId("line").value = cstring("")
  discard button.click()
  expectThat stopsHeard() == 1 and acts.text(button) == "Speak", "next press ends it"
  discard button.click()
  endHearing()
  expectThat acts.text(button) == "Speak", "button says that hearing ended by itself"

  # Press again before session ended, and hold that button never says other than what page does.
  slowHearing(true)
  for _ in 1..3: discard button.click()
  expectThat startsHeard() == 3 and acts.text(button) == "Stop listening",
    "page waits for end of session before next one"
  endHearing()
  expectThat startsHeard() == 4 and acts.text(button) == "Stop listening",
    "next session starts then"
  for _ in 1..2: discard button.click()
  discard button.click()
  expectThat stopsHeard() == 3, "page asks session once to end"
  endHearing()
  expectThat startsHeard() == 4 and acts.text(button) == "Speak", "page hears no more"
  slowHearing(false)
  ended "Voice reaches what line reaches, between two presses"


proc checkRefused(is_browser: bool) {.async.} =
  ## Hold what page says where nothing hears after all.
  let button = buttonsSpeak()[0]
  refuseHearing(true)
  discard button.click()
  await turnReal()
  expectThat answer() == "This page cannot hear you. Type the same words." and
    acts.text(button) == "Speak", "page says that it hears nothing; got `" & answer() & "`"
  refuseHearing(false)
  if is_browser:
    discard typeLine("julia")
    discard button.click()
    for error in ["no-speech", "aborted"]:  # Person said nothing, or pressed again.
      failHearing(cstring(error))
      expectThat answer() == "(picture julia)", "`" & error & "` is no fault"
    failHearing("not-allowed")
    expectThat acts.text(button) == "Speak", "page hears no more once browser refuses"
    endHearing()
    expectThat acts.text(button) == "Speak", "end that follows changes nothing"
  ended "Page says so where it cannot hear"


proc checkLines*(mode: string) {.async.} =
  ## Hold lines of page in mode, then post end of run.
  await turnReal()  # Host answers after page opened.
  if mode == "lines_none":
    expectThat buttonsSpeak().len == 0, "page shows no button where nothing hears"
    expectThat typeLine("lace") == "(picture lace)", "typed line works alone"
    ended "Page offers no voice where nothing hears"
  else:
    if mode == "lines": checkTyped()
    if mode == "lines": checkRows()
    checkSpoken()
    await checkRefused(is_browser = mode == "lines")
  reportEnd(if countFailures() > 0: 1 else: 0)
