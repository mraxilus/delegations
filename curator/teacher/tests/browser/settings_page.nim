## Hold that text of settings and page never disagree, whoever changed one of them.
##   Each case is one visit: suite loads page anew, and hash of address says which visit comes.
##     So text that one visit left is what next one opens with.
##   State of page is what person sees there: controls, words of buttons, and language.
##   Suite stands at edge of browser: it takes file that page gives, and gives one that person
##       chose.

{.experimental: "strictFuncs".}

import std/[asyncjs, jsffi, sequtils, strutils]

import ../../app/[
  settings,
  shown,
]
import ./[
  acts,
  language_page,
  report,
]


const
  KEY = "teacher.settings"
  VISITS = 5  ## Count visits: first one, one that comes back, one whose text is broken, one whose
              ##   browser keeps nothing, and one in host that saves files.
  TEXT_BROKEN = "(.nif27)\n(teacher 1\n  (picture lace)\n  (turn 9)\n  (language xx)\n)\n"
    ## Hold text with two lines that nobody can read, beside one that counts.
  TURNS_MOST = 2000  ## Bound turns of browser in which it reads file, so lost file ends run.

proc readStorage(key: cstring): JsObject {.importjs: "localStorage.getItem(#)".}
  ## Read value that browser keeps, null where it keeps none.

proc writeStorage(key, value: cstring) {.importjs: "localStorage.setItem(#, #)".}
  ## Keep value in browser.

proc refuseStorage() {.importjs:
    "Object.defineProperty(window, 'localStorage', {get() { throw new Error('refused'); }})".}
  ## Make browser refuse storage at each use.

proc askLessMotion() {.importjs:
    "(window.matchMedia = (query) => ({matches: query.includes('prefers-reduced-motion')}))".}
  ## Answer page as system of person who asked for less motion does.

proc watchFiles() {.importjs:
    "(() => { HELD.files = []; HTMLAnchorElement.prototype.click = function () { " &
        "HELD.files.push({name: this.download, address: this.href}); }; })()".}
  ## Take each file that page gives by link.

proc nameTaken(): cstring {.importjs: "(HELD.files.at(-1).name)".}
  ## Read name of last file that page gave.

proc textTaken(): Future[cstring] {.importjs:
    "fetch(HELD.files.at(-1).address).then((it) => it.text())".}
  ## Read last file that page gave.

proc chooseFile(input: JsObject, text: cstring) {.importjs:
    "((input, text) => { const chosen = new DataTransfer(); " &
        "chosen.items.add(new File([text], 'mine.nif.txt')); input.files = chosen.files; " &
        "input.dispatchEvent(new Event('change', {bubbles: true})); })(#, #)".}
  ## Choose file of that text, as person does in dialogue of browser.

proc offerHost() {.importjs:
    "(() => { const save = async () => { if (HELD.code) throw {code: HELD.code}; }; " &
        "window.claude = {use: async (name) => name === 'downloads' ? {save} : null}; })()".}
  ## Stand for host of claude.ai, which saves files.

proc answerFile(code: cstring) {.importjs: "(HELD.code = #)".}
  ## Let host refuse each file from now on by this code; empty one takes it.

proc sendKey(element: JsObject; kind, code, marks: cstring): bool {.importjs:
    "((element, kind, code, marks) => !element.dispatchEvent(new KeyboardEvent(kind, " &
        "Object.assign({code, bubbles: true, cancelable: true}, " &
        "...marks.split(' ').filter(Boolean).map((it) => ({[it]: true}))))))(#, #, #, #)".}
  ## Send key at place of board, with marks of its event, and tell whether page took it for itself.

proc sendStorage(key: cstring, value: JsObject) {.importjs:
    "window.dispatchEvent(new StorageEvent('storage', {key: #, newValue: #}))".}
  ## Tell page that other tab wrote value, as browser does.

proc pressUndo(element: JsObject): bool {.importjs:
    "(!#.dispatchEvent(new KeyboardEvent('keydown', {key: 'z', ctrlKey: true, bubbles: true, " &
        "cancelable: true})))".}
  ## Press Ctrl+Z at element, and tell whether page took it for itself.

proc turnReal(): Future[void] {.importjs: "new Promise((go) => setTimeout(go, 0))".}
  ## Let browser hand on what it does later, as `toggle` of element that opens.


proc visitNow(): int =
  ## Give place of visit, which hash of address holds.
  let hash = $WINDOW.location.hash.to(cstring)
  if hash.len > 1: hash[1..^1].parseInt else: 0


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

proc button(name: string): JsObject =
  ## Find button by its words.
  all("button").filterIt(acts.text(it) == name)[0]

proc press(code: string, marks = ""): bool =
  ## Press key where person types into no field, with marks as `ctrlKey` and `repeat`.
  DOCUMENT.body.sendKey("keydown", cstring(code), cstring(marks))

proc letGo(code: string) =
  ## Let key go.
  discard DOCUMENT.body.sendKey("keyup", cstring(code), "")

proc line(): string = acts.text(all(".settings > p")[^1])
  ## Read what page says of file.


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


proc fileChosen(text: string) {.async.} =
  ## Choose file, and wait until page answers it: by its text, or by line that refuses it.
  let before = (text(), line())
  all(".settings input")[0].chooseFile(cstring(text))
  for _ in 1..TURNS_MOST:
    if (text(), line()) != before: return
    await turnReal()


proc checkControls() {.async.} =
  ## Hold that each control writes its setting into text, and nothing else.
  expectThat readStorage(KEY).isNull, "page keeps no text that nobody changed"
  expectThat text() == TEXT_FIRST, "text is first one; got `" & text() & "`"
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
  expectThat problems()[1] == "linji 4: no da se cmene zoi gy. cop .gy.",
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
    expectThat not typed.sendKey("keydown", "KeyP", ""), "letter of field is no key"
    expectThat not typed.pressUndo, "field keeps undo of its own"
  expectState(opening, "keys of others")
  write(text().replace("\"P\"", "\"Shift+Q\"").replace("\"L\"", "\"Ctrl+Alt+Up\""))
  expectThat not press("KeyP") and press("KeyQ", "shiftKey"), "person moves key"
  expectThat "Play" in state(), "key acts at its new place"
  expectThat press("ArrowUp", "metaKey altKey") and "log true" in state(),
    "key takes others that person holds, and Command stands for Ctrl"

  # Name key that can never act, by name that board lacks or by value that its setting lacks.
  write(TEXT_FIRST.replace("\"P\"", "\"p\"").replace("\"L\" (log flip)", "\"L\" (log flop)"))
  expectThat problems() == @["Key p: No key has this name. Write it as P, Comma or Ctrl+Shift+K.",
    "Key L: This takes one of these: off, on."], "page names both keys; got `" & $problems() & "`"
  discard button("Start over").click()
  ended "Keys stand in text, and person moves each one there"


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
  discard before.click()
  expectThat text() == TEXT_FIRST, "next press takes it back again"
  discard before.click()

  # Open what is no file of page, and one with marks at which reader of tailor never ended.
  await fileChosen("\xEF\xBF\xBDPNG\r\n")
  expectThat line() == "That file holds no settings of this page." and text() == mine,
    "page refuses picture, and keeps text"
  line.expectLojban("le datnyvei cu vasru no se cuxna")
  await fileChosen("(teacher 1 (picture lace))\f\v")
  expectThat "work-Lace" in state() and line().len == 0, "page reads file whatever its spaces are"
  discard before.click()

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
    await fileChosen("(teacher 1 (picture julia))")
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
  if countFailures() > 0 or at == VISITS - 1:
    reportEnd(if countFailures() > 0: 1 else: 0)
    return
  WINDOW.location.hash = cstring($(at + 1))
  WINDOW.location.reload()
