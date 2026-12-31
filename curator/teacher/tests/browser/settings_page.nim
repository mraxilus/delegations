## Hold that text of settings and page never disagree, whoever changed one of them.
##   Each case is one visit, and next one opens with text that it left (`edge_page.nim`).
##   State of page is what person sees there: controls, words of buttons, and language.

{.experimental: "strictFuncs".}

import std/[asyncjs, jsffi, sequtils, strutils]

import ../../app/[
  settings,
  shown,
]
import ./[
  acts,
  edge_page,
  language_page,
  report,
]


const
  KEY = "teacher.settings"
  TEXTS_MOST = 50  ## Bound presses that go round, so page that never comes back ends run.
  VISITS = 5  ## Count visits: first one, one that comes back, one whose text is broken, one whose
              ##   browser keeps nothing, and one in host that saves files.
  TEXT_BROKEN = "(.nif27)\n(teacher 1\n  (picture lace)\n  (turn 9)\n  (language xx)\n)\n"
    ## Hold text with two lines that nobody can read, beside one that counts.

proc askLessMotion() {.importjs:
    "(window.matchMedia = (query) => ({matches: query.includes('prefers-reduced-motion')}))".}
  ## Answer page as system of person who asked for less motion does.

proc sendKey(element: JsObject; kind, code, key, marks: cstring): bool {.importjs:
    "((element, kind, code, key, marks) => !element.dispatchEvent(new KeyboardEvent(kind, " &
        "Object.assign({code, key, bubbles: true, cancelable: true}, " &
        "...marks.split(' ').filter(Boolean).map((it) => ({[it]: true}))))))(#, #, #, #, #)".}
  ## Send key by its place on board and by what board writes there, with marks of its event.
  ##   Tell whether page took it for itself.

proc pressUndo(element: JsObject): bool {.importjs:
    "(!#.dispatchEvent(new KeyboardEvent('keydown', {key: 'z', ctrlKey: true, bubbles: true, " &
        "cancelable: true})))".}
  ## Press Ctrl+Z at element, and tell whether page took it for itself.


proc holdSettings*() =
  ## Stand at edge of browser before script of page runs, as visit says.
  watchFiles()
  case visitNow()
  of 1: askLessMotion()
  of 2: writeStorage(KEY, TEXT_BROKEN)
  of 3: refuseStorage()
  of 4: offerHost()
  else: discard


proc field(): JsObject = all(".settings textarea")[0]
  ## Find field that holds text.

proc text(): string = $field().value.to(cstring)
  ## Read text of settings, as person sees it.

proc problems(): seq[string] = all(".settings li").mapIt(acts.text(it))
  ## Read what page says of lines that nobody can read.

func written(code: string): string =
  ## Give what English board writes at place; key that writes no letter gives its place again.
  if code.startsWith("Key"): toLowerAscii(code[^1..^1]) else: code

proc press(code: string, marks = ""): bool =
  ## Press key where person types into no field, with marks as `ctrlKey` and `repeat`.
  DOCUMENT.body.sendKey("keydown", cstring(code), cstring(code.written), cstring(marks))

proc letGo(code: string) =
  ## Let key go.
  discard DOCUMENT.body.sendKey("keyup", cstring(code), cstring(code.written), "")

proc line(): string = acts.text(all(".settings > p")[^1])
  ## Read what page says of file.

proc chooseText(text: string): Future[void] =
  ## Choose file, and wait until page answers it: by its text, or by line that refuses it.
  all(".settings input")[0].choose(text, proc (): string = text() & line())


proc state(): string =
  ## Read each setting as page shows it.
  let checked = all("input:checked").mapIt($it.id.to(cstring))
  [checked.join(" "), "turn " & $byId("turn").value.to(cstring),
    acts.text(byId("pause")), "log " & $byId("log").getAttribute("aria-pressed").to(cstring),
    "census " & $byId("census").open.to(bool)].join(", ")


proc write(text: string, is_done = true) =
  ## Write text into field, and leave it where person is done.
  field().value = cstring(text)
  discard field().dispatchEvent(initEvent("input"))
  if is_done: discard field().dispatchEvent(initEvent("change"))


proc breakText*() =
  ## Add lines that nobody can read to text, so page names them.
  write(text().replace("\n)\n", "\n  (turn 9)\n  (nothing on)\n)\n"))


proc expectState(expected, after: string) =
  ## Hold what page shows after act.
  expectThat state() == expected, "page shows `" & expected & "` after " & after & "; got `" &
    state() & "`"


proc letTurn(place: string) =
  ## Move slider to place, and let it go.
  turnTo(place)
  discard byId("turn").dispatchEvent(initEvent("change"))


proc checkControls() {.async.} =
  ## Hold that each control writes its setting into text, and nothing else.
  expectThat readStorage(KEY).isNull, "page keeps no text that nobody changed"
  expectThat text() == TEXT_FIRST, "text is first one; got `" & text() & "`"
  discard button("Start over").click()
  expectThat not button("Bring my text back").isShown, "page offers no text that never went"
  pick("work", "Julia")
  var expected = TEXT_FIRST.replace("\n  (picture attractor)", "\n  (picture julia)")
  expectThat text() == expected, "pick writes picture; got `" & text() & "`"
  turnTo("0.25")
  expectThat text() == expected, "drag writes nothing before person lets go"
  discard byId("turn").dispatchEvent(initEvent("change"))
  expected = expected.replace("(turn 0)", "(turn 0.25)")
  expectThat text() == expected, "slider writes its place; got `" & text() & "`"
  discard byId("log").click()
  expected = expected.replace("(log off)", "(log on)")
  expectThat text() == expected, "scale writes itself; got `" & text() & "`"
  for is_open in [true, false]:
    discard all("#census summary")[0].click()
    await turnReal()
    expected = expected.replace("(brightness " & (if is_open: "off" else: "on") & ")",
      "(brightness " & toSwitch(is_open) & ")")
    expectThat text() == expected, "list of brightness writes itself; got `" & text() & "`"
  for (act, node) in [
    (proc () = plant("Rebuilt"), "(rebuilt on)"),
    (proc () = discard byId("pause").click(), "(motion off)"),
    (proc () = pick("language", "jbo"), "(language jbo)"),
  ]:
    act()
    expected = expected.replace("\n)\n", "\n  " & node & "\n)\n")
    expectThat text() == expected, "act writes `" & node & "`; got `" & text() & "`"
  pick("language", "en")
  discard button("Undo").click()
  expected = expected.replace("(language jbo)", "(language en)").replace("(rebuilt on)",
    "(rebuilt off)")
  expectThat text() == expected, "undo writes itself too; got `" & text() & "`"
  expectThat $readStorage(KEY).to(cstring) == text(), "browser keeps text"
  ended "Each control writes its setting into text"


proc checkText() {.async.} =
  ## Hold that page follows text, letter by letter, and that wrong line loses itself alone.
  let before = state()
  write("(.nif27)\n(teacher 1 # mine #\n  (picture lace) (turn 0.5)\n  (copied on)\n)\n",
    is_done = false)
  expectState("language-en work-Lace fault-Copied, turn 0.5, Pause, log false, census false",
    "text")
  expectThat "# mine #" in text(), "comment stays"
  write(text().replace("(turn 0.5)", "(turn 0.75)"))
  discard button("Undo").click()
  expectState(before.replace("Play", "Pause").replace("log true", "log false"),
    "one undo of all that person typed")
  discard button("Redo").click()
  expectThat "(turn 0.75)" in text() and "# mine #" in text(), "text follows redo"

  # Break two lines; page keeps what stood, names both, and takes line after them.
  write(text().replace("(turn 0.75)", "(turn 7)").replace("(copied on)", "(cop on) (log on)"))
  expectState("language-en work-Lace, turn 0.75, Pause, log true, census false", "broken lines")
  expectThat problems() == @["Line 3: This goes from 0 to 1, in steps of 0.005.",
    "Line 4: No action is called `cop`."], "page names both lines; got `" & $problems() & "`"
  let row = all(".settings [role=status] > ul > li")[0]
  write(text() & " ")
  discard button("Undo").click()
  expectThat row.isConnected.to(bool), "page writes same words once, since each write is heard"
  pick("language", "jbo")
  expectThat problems()[1] == "4moi linji: no da se cmene zoi gy. cop .gy.",
    "page names them in its language; got `" & problems()[1] & "`"
  pick("language", "en")
  turnTo("0.25")
  discard byId("turn").dispatchEvent(initEvent("change"))
  expectThat "(turn 0.25)" in text() and problems().len == 1, "control mends its line"

  # Open list of brightness by text, which browser tells page of later.
  write("(teacher 1 (brightness on))")
  await turnReal()
  expectThat byId("census").open.to(bool), "text opens list"
  discard button("Start over").click()
  await turnReal()
  expectThat text() == TEXT_FIRST, "act gives first text again"
  expectState("language-en work-Attractor, turn 0, Pause, log false, census false", "first text")
  ended "Page follows text as person types, and names each line that it passes over"


proc checkKeys() =
  ## Hold each key of first text, and key that person gives other place.
  let opening = state()
  for (code, shown) in {
    "Digit2": "work-Julia", "Digit3": "work-Lace", "KeyP": "Play", "KeyL": "log true",
    "KeyB": "census true", "Period": "turn 0.05", "KeyJ": "language-jbo",
  }:
    expectThat press(code), "page takes `" & code & "`"
    expectThat shown in state(), "`" & code & "` gives `" & shown & "`; got `" & state() & "`"
  expectThat "(turn 0.05)" in text() and "(motion off)" in text(), "keys write into text; got `" &
    text() & "`"
  expectThat acts.text(byId("planted")) == Language.Lojban.plantedShown(0),
    "key of language changes sentence that holds value too"
  for code in ["Comma", "KeyJ", "KeyB", "KeyL", "KeyP", "Digit1"]: discard press(code)
  expectState(opening, "same keys again")
  expectThat press("Comma"), "page takes key that can go no further"
  expectState(opening, "that key")

  # Hold what page leaves alone: other keys, keys held with one, and letters of fields.
  for (code, marks) in {"KeyX": "", "KeyP": "ctrlKey", "KeyL": "shiftKey", "KeyB": "altKey",
      "KeyJ": "metaKey", "Digit2": "isComposing"}:
    expectThat not press(code, marks), "page leaves `" & code & "` alone with `" & marks & "`"
  for typed in [field(), byId("line")]:  # Field of lines_page too.
    expectThat not typed.sendKey("keydown", "KeyP", "p", ""), "letter of field is no key"
    expectThat not typed.sendKey("keydown", "KeyC", "c", ""), "nor is letter of button"
    expectThat not typed.pressUndo, "field keeps undo of its own"
  expectState(opening, "keys of others")
  write(text().replace("\"P\"", "\"Shift+Q\"").replace("\"L\"", "\"Ctrl+Alt+Up\""))
  expectThat not press("KeyP") and press("KeyQ", "shiftKey"), "person moves key"
  expectThat "Play" in state(), "key acts at its new place"
  expectThat press("ArrowUp", "metaKey altKey") and "log true" in state(),
    "key takes others that person holds, and Command stands for Ctrl"
  expectThat DOCUMENT.body.sendKey("keydown", "KeyA", "Q", "shiftKey") and "Pause" in state(),
    "key goes by letter, as on French board that has Q in place of A"
  expectThat press("KeyQ", "shiftKey") and "Play" in state(), "letter acts at each place"

  # Name key that can never act, by name that board lacks or by value that its setting lacks.
  write(TEXT_FIRST.replace("\"P\"", "\"p\"").replace("\"L\" (log flip)", "\"L\" (log flop)"))
  expectThat problems() == @["Key p: No key has this name. Write it as P, Comma or Ctrl+Shift+K.",
    "Key L: This takes one of these: off, on."], "page names both keys; got `" & $problems() & "`"
  discard button("Start over").click()
  ended "Keys stand in text, and person moves each one there"


proc checkButtons() =
  ## Hold key that presses button of table, and key of editors that person gave to other act.
  plant("Blurred", "Copied")
  let planted = state()
  expectThat press("KeyC") and all("#faults input:checked").len == 0, "key clears each fault"
  expectThat "(blurred off)" in text(), "text follows key that clears; got `" & text() & "`"
  discard button("Undo").click()
  expectState(planted, "one undo of key that clears")
  write(TEXT_FIRST.replace("\"2\"", "\"Ctrl+Z\""))
  expectThat DOCUMENT.body.pressUndo() and "work-Julia" in state(),
    "key that person gave to other act does that act alone; got `" & state() & "`"
  discard button("Start over").click()
  ended "Key presses button of table, and does one act alone"


proc checkSignals() =
  ## Hold three keys that reach each setting, and keys of undo and redo, by signals of lines_page.
  plant("Copied")
  let planted = state()
  discard press("KeyC")
  let cleared = state()
  expectThat press("KeyU"), "page takes key of undo"
  expectState(planted, "key of undo")
  expectThat press("KeyR"), "page takes key of redo"
  expectState(cleared, "key of redo")
  for step in 1..2: discard press("KeyU", if step == 1: "" else: "repeat")
  expectThat all("#faults input:checked").len == 0, "key of undo that stays down goes on"
  for step in 1..2: discard press("KeyR", if step == 1: "" else: "repeat")
  expectState(cleared, "key of redo that stays down")

  # Walk with three keys alone to each setting that has values, and take its next value.
  write("(teacher 1 (key \"F2\" (next)) (key \"F3\" (take)) (key \"F4\" (leave)))")
  expectThat problems().len == 0, "page takes keys of signals; got `" & $problems() & "`"
  for at, shown in ["work-Julia", "turn 0.005", "Play", "log true", "census true", "language-jbo"]:
    discard WINDOW.scrollTo(0, 1_000_000)  # From end of page, person sees no answer yet.
    for _ in 0..at: discard press("F2")
    expectThat all(".line [role=status]")[0].standsInWindow, "person sees where walk stands"
    expectThat shown notin state(), "walk over names changes nothing; got `" & state() & "`"
    discard press("F3")
    discard press("F2")
    expectThat shown in state(), "three keys give `" & shown & "`; got `" & state() & "`"
    discard press("F4")
    discard press("F4")
  discard button(Message.NameSettingsReset.words(Language.Lojban, is_false = false)).click()
  ended "Three keys that person gives to signals reach each setting"


proc checkHeld() =
  ## Hold key that stays down, key in middle of drag, and key that picks picture.
  discard press("KeyP")
  for _ in 1..3:
    expectThat press("KeyP", "repeat") and "Play" in state(), "key that stays down flips once"
  discard press("KeyP")
  letTurn("0.1")
  for i in 1..5: discard press("Period", if i == 1: "" else: "repeat")
  letGo("Period")
  expectThat "turn 0.35" in state() and "(turn 0.35)" in text(), "key that stays down steps on"
  discard button("Undo").click()
  expectThat "turn 0.1," in state(), "all its steps are one act; got `" & state() & "`"

  # Press key while slider is down, and pick picture that has turn of its own.
  turnTo("0.7")
  discard press("KeyL")
  expectThat "turn 0.7" in state() and "(turn 0.7)" in text(), "key leaves drag where it stands"
  discard press("KeyL")
  letTurn("0.7")
  discard press("Comma")
  turnTo("0.8")
  letGo("Comma")
  expectThat "turn 0.8" in state() and "(turn 0.8)" in text(),
    "drag goes on as person lets key go; got `" & state() & "`"
  letTurn("0.7")
  pick("work", "Julia")
  letTurn("0.6")
  discard press("Digit1")
  expectThat "work-Attractor" in state() and "turn 0.7" in state(), "picture keeps its turn"
  discard press("Digit2")
  expectThat "turn 0.6" in state() and "(turn 0.6)" in text(), "each picture keeps its own"
  write("(teacher 1 (picture lace) (turn 0.6))")
  expectThat "work-Lace" in state() and "turn 0.6" in state(), "whole text gives turn it names"
  discard button("Start over").click()
  pick("work", "Julia")
  expectThat "turn 0," in state(), "each picture starts over; got `" & state() & "`"
  discard button("Undo").click()
  ended "Key that person holds is one act, and leaves what others did"


proc checkLost() {.async.} =
  ## Hold that no act of page loses text that person wrote.
  let mine = TEXT_FIRST.replace("\n)\n", "\n  # mine #\n  (key \"7\" (picture lace))\n)\n")
  write(mine)
  let before = button("Bring my text back")
  for _ in 1..2: discard button("Start over").click()
  expectThat text() == TEXT_FIRST and before.isShown, "page offers text that went"
  discard before.click()
  expectThat text() == mine, "one press brings it back; got `" & text() & "`"

  # Start over twice, with pick between, so two texts wait to come back.
  discard button("Start over").click()
  pick("work", "Julia")
  discard button("Start over").click()
  discard before.click()
  expectThat "(picture julia)" in text(), "last text comes back first; got `" & text() & "`"
  let julia = text()
  discard before.click()
  expectThat text() == mine, "next press brings text before it; got `" & text() & "`"

  # Press on until text comes round, so each one that went stands there.
  var seen: seq[string]
  while text() notin seen and seen.len < TEXTS_MOST:
    seen.add text()
    discard before.click()
    expectThat text() != seen[^1], "each press brings other text"
  expectThat text() == mine and TEXT_FIRST in seen and julia in seen,
    "presses go round over each text; got " & $seen.len & " of them"
  discard button("Start over").click()
  write(mine)
  discard before.click()
  expectThat text() != mine, "press brings other text than person wrote again by hand"
  write(mine)

  # Open what is no file of page, and one with marks at which reader of tailor never ended.
  await chooseText("\xEF\xBF\xBDPNG\r\n")
  expectThat line() == "That file holds no settings of this page." and text() == mine,
    "page refuses picture, and keeps text"
  line.expectLojban("le datnyvei cu vasru no se cuxna")
  await chooseText("(teacher 1 (picture lace))\f\v")
  expectThat "work-Lace" in state() and line().len == 0, "page reads file whatever its spaces are"
  discard before.click()
  expectThat "# mine #" in text(), "text that file took place of comes back"

  # Take text of other tab, whose values are not those of this one.
  let other = mine.replace("\n  (picture attractor)", "\n  (picture julia)").replace(
    "mine", "yours")
  write(mine)
  let (shown, own) = (state(), text())
  sendStorage("other", cstring(other).toJs)
  sendStorage(KEY, jsNull)
  expectThat text() == own, "page passes over other values of browser"
  sendStorage(KEY, cstring(other).toJs)
  expectState(shown, "text of other tab")
  expectThat text() == own.replace("mine", "yours"),
    "comments and keys come, and values stay; got `" & text() & "`"
  expectThat press("Digit7") and "work-Lace" in state(), "key of other tab acts here"
  discard button("Start over").click()
  ended "Text of person outlives each act that replaces it, and act of other tab"


proc checkFiles() {.async.} =
  ## Hold that file goes out as text stands, and comes in as person chose it.
  pick("work", "Lace")
  let expected = text()
  discard button("Save the file").click()
  expectThat $nameTaken() == "teacher.nif.txt" and $(await textTaken()) == expected,
    "file holds text"
  expectThat line() == "Your browser has teacher.nif.txt.", "line names file"
  for _ in 1..2:  # Same file comes twice.
    await chooseText("(teacher 1 (picture julia))")
    expectThat "work-Julia" in state() and text() == "(teacher 1 (picture julia))",
      "page follows file; got `" & state() & "`"
    expectThat all(".settings input")[0].files.length.to(int) == 0, "browser forgets its choice"
    discard button("Undo").click()
    expectThat "work-Lace" in state(), "file is one step of undo"
  write(TEXT_FIRST.replace("\n  (picture attractor)", "\n  (picture julia)").replace(
    "\n)\n", "\n  (motion on)\n  (unread on)\n)\n"))
  ended "File of settings goes out and comes in again"


proc checkVisit() {.async.} =
  ## Hold visit that address names.
  all(".settings")[0].open = true
  await turnReal()
  case visitNow()
  of 0:
    let help = $field().getAttribute("aria-describedby").to(cstring)
    expectThat acts.text(byId(help)).startsWith("This text holds your settings"),
      "person who hears page hears what text is for"
    await checkControls()
    await checkText()
    checkKeys()
    checkHeld()
    checkButtons()
    checkSignals()
    await checkLost()
    await checkFiles()
  of 1:
    expectState("language-en work-Julia fault-Unread, turn 0, Pause, log false, census false",
      "visit before")
    expectThat $button("Undo").getAttribute("aria-disabled").to(cstring) == "true",
      "visit opens with no step to undo"
    discard press("Period")
    letGo("Period")
    expectThat $button("Undo").getAttribute("aria-disabled").to(cstring) == "false",
      "page offers undo once person lets key go"
    write(text().replace("(motion on)", ""))
    expectThat "Play" in state(), "browser says whether picture moves, once text says nothing"
    ended "Next visit opens as text says"
  of 2:
    expectState("language-en work-Lace, turn 0, Pause, log false, census false", "broken text")
    expectThat problems().len == 2, "page names lines at once; got `" & $problems() & "`"
    ended "Broken text of visit before costs its broken lines alone"
  of 4:
    for (code, expected) in {
      "": "Your browser has teacher.nif.txt.", "rate_limited":
      "Too many files. Try again in a moment.", "broken": "This browser cannot save the file.",
      "declined": "",
    }:
      answerFile(cstring(code))
      discard button("Save the file").click()
      expectThat line() == "Confirm the file to save it.", "line says that host asks"
      await turnReal()
      expectThat line() == expected, "line answers `" & code & "`; got `" & line() & "`"
    ended "Host says what came of file of settings"
  else:
    pick("work", "Julia")
    expectThat "(picture julia)" in text(), "text follows page"
    ended "Page works where browser keeps nothing"


proc checkSettings*() {.async.} =
  ## Hold visit that address names, then load page for next one, or post end of run.
  let at = visitNow()
  if at == 2:
    expectThat all(".settings")[0].open.to(bool), "page opens text that has broken lines"
  await checkVisit()
  visitNext(VISITS)
