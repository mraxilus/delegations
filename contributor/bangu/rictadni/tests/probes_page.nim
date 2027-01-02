## Do in tag page what person waits on it for, so guard of tallier can count each act there.
##   `probes.nim` counts subcommand behind act as compiled, and this counts act with its drawing.
##   Program runs in built page, after script of page, and works its controls as person does.
##     Clock of page stands still, so each frame comes where probe asks for it (`passTime`).
##   Probe holds act and next frame alone, since its own words count too.
##     So acts that only bring page back to where it was stand outside probe.
##   Each act must leave its mark on page, else program raises and guard stops.
##     Else act that broke would only look cheaper, and next `recount` would take it so.
##   Acts are those that page listens for: each `listen` and each `button` of `app/`.
##     `PROVENANCE.md`, Drive of tag page, names those that no probe counts.
##   `costs_page.nim` holds what each act took, and `browser/guard_page.nim` compares it.
##   Siblings: `tests/probes_page.nim` of `curator/teacher`, and probes of pages of `pga_benchmark`.

{.experimental: "strictFuncs".}

import std/[asyncjs, dom, jsffi, strutils]

import tallier/probes

import ./things


const  #  Fix how often each act runs, and length of frame.
  CALLS = 4
    ## Count calls of each act: first one apart, then middle and dearest of later ones.
    ##   From second call on, page stands as before at each, so more calls tell nothing.
  MS_FRAME = 16.0  ## Move clock by one frame of usual screen.
  MODEL_STUB = "claude-stub"  ## Hold name of model that stub of runtime answers as.
  ROWS = "#found [data-name]"  ## Select each thing that menu lists.
  LINE = "read " & GISMU  ## Hold line that names act and its word.
  KEYS_WALK = "  (key \"F6\" (next))\n  (key \"F7\" (take))\n"
    ## Hold lines of settings that give keys to walk of person with few of them.
  ENGLISH = "book"  ## Hold English word that is no tag, and that leads to gismu.


proc require(is_done: bool, act: string) =
  ## Raise where act did not leave its mark on page.
  if not is_done: raise newException(ValueError, "Act should do its work; `" & act & "` did not.")


proc find(selector: cstring): Element =
  ## Find element that selector names, and raise where page has none, since act would do nothing.
  result = document.querySelector(selector)
  if result.isNil: raise newException(ValueError, "Page should hold `" & $selector & "`.")


proc write(field, text: cstring) =
  ## Write text into field, and tell page so, since event of script types no letter.
  let element = field.find
  element.value = text
  element.dispatchEvent(newEvent("input"))


proc press(element: Element, key: cstring) {.importjs:
    "#.dispatchEvent(new KeyboardEvent('keydown', {key: #, bubbles: true, cancelable: true}))".}
  ## Press key at element.


proc pressControl(element: Element, key: cstring, is_shift: bool) {.importjs:
    "#.dispatchEvent(new KeyboardEvent('keydown', {key: #, shiftKey: #, ctrlKey: true, " &
        "bubbles: true, cancelable: true}))".}
  ## Press key at element with Control held, and with Shift or not.


proc keepOther(key, text: cstring) {.importjs:
    "((key, text) => { localStorage.setItem(key, text); " &
        "window.dispatchEvent(new StorageEvent('storage', {key})); })(#, #)".}
  ## Keep text in storage, and tell page so, as browser does once other page of it kept text.


proc resolved(value: JsObject): JsObject {.importjs: "Promise.resolve(#)".}
  ## Give promise resolved with value.


proc act(selector: cstring) =
  ## Click control, and draw next frame.
  selector.find.click()
  passTime(MS_FRAME)


proc count(selector: cstring): int = document.querySelectorAll(selector).len
  ## Count elements that selector names.


proc isTagged(): bool =
  ## Tell whether thing in front holds `GISMU`.
  for chip in document.querySelectorAll("#tags .chip"):
    if chip.textContent == cstring(GISMU): return true



#[ Acts ]#

proc takeIndex(text: cstring) {.apart.} =
  ## Read index of `COUNT_THINGS` things that other page kept, and draw thing in front.
  keepOther("rictadni index", text)
  passTime(MS_FRAME)


proc openMenu() {.apart.} = act("#menu-open")
  ## Open menu, which lists each thing of index.


proc stepMenu() {.apart.} =
  ## Choose next row of whole list, as arrow key does.
  "#query".find.press("ArrowDown")
  passTime(MS_FRAME)


proc findEnglish() {.apart.} =
  ## Write English word of most meanings into field of menu.
  write("#query", ENGLISH_BROAD)
  passTime(MS_FRAME)


proc findTag() {.apart.} =
  ## Write tag into field of menu, which one thing holds.
  write("#query", LUJVO)
  passTime(MS_FRAME)


proc typeLine() {.apart.} =
  ## Write line of act into field of menu, which finds no thing then.
  write("#query", LINE)
  passTime(MS_FRAME)


proc typeName(name: cstring) {.apart.} =
  ## Name thing in front, as each key pressed there does.
  write("#name", name)
  passTime(MS_FRAME)


proc tagThing() {.apart.} =
  ## Tag thing in front by gismu that it lacks, and read that gismu.
  write("#entry", GISMU)
  "#entry".find.press("Enter")
  passTime(MS_FRAME)


proc readTag() {.apart.} = act("#tags .chip")
  ## Read first tag of thing in front.


proc untagThing() {.apart.} = act("#tags .tag:last-child .remove")
  ## Remove last tag of thing in front.


proc undoTag() {.apart.} =
  ## Take last change of tags back by key.
  document.body.pressControl("z", is_shift = false)
  passTime(MS_FRAME)


proc redoTag() {.apart.} =
  ## Do change taken back again by key.
  document.body.pressControl("Z", is_shift = true)
  passTime(MS_FRAME)


proc refuseTag() {.apart.} =
  ## Tag thing in front by English word, which card refuses with gismu that it leads to.
  write("#entry", ENGLISH)
  "#entry".find.press("Enter")
  passTime(MS_FRAME)


proc readMeaning() {.apart.} = act("#card button.meaning")
  ## Read first gismu that English word of card leads to.


proc keepRead() {.apart.} = act("#card .actions button")
  ## Keep word of card as tag of thing in front.


proc findRead() {.apart.} = act("#card .actions button:last-child")
  ## Find things that hold tag of card, in menu.


proc typeText(text: cstring) {.apart.} =
  ## Change text of thing in front, as paste does; key pressed there asks same of page.
  write("#text", text)
  passTime(MS_FRAME)


proc typeSettings(text: cstring) {.apart.} =
  ## Change text of settings on its card, as each key pressed there does.
  write("#card .settings", text)
  passTime(MS_FRAME)


proc stepWalk() {.apart.} =
  ## Step to next control of page, as person with few keys does.
  document.activeElement.press("F6")
  passTime(MS_FRAME)


proc keepSuggested() {.apart.} = act("#tiles .tile")
  ## Keep first gismu suggested as tag of thing in front, and read it.


proc keepAll() {.apart.} = act("#keep")
  ## Keep each gismu suggested, by button that then goes.


proc closeMenu() {.apart.} = act("#palette-back")
  ## Close menu by press beside it.


proc openThing() {.apart.} = act(ROWS)
  ## Put thing of first row in front, which closes menu.


proc openSample() {.apart.} = act("#samples .chip")
  ## Put first sample into field of text, which closes menu.


proc closeCard() {.apart.} = act("#card .close")
  ## Close card by its button.


proc openSettings() {.apart.} = act("#found [data-act=settings]")
  ## Open card of settings from menu.


proc runLine() {.apart.} =
  ## Run line of act that field of menu holds.
  "#query".find.press("Enter")
  passTime(MS_FRAME)


proc openBoard() {.apart.} =
  ## Open letters for field of tags, by key of settings.
  "#entry".find.press("F7")
  passTime(MS_FRAME)


proc takeLetter() {.apart.} =
  ## Take first letter of board, by same key.
  for _ in 1..2: document.activeElement.press("F7")  # Group, then letter of it.
  passTime(MS_FRAME)



#[ Run ]#

proc stub(answer: cstring) =
  ## Put runtime of Artifact on window, whose `sample` gives answer at once.
  let claude = newJsObject()
  claude.use = proc(name: cstring): JsObject =
    let sample = proc(prompt: cstring, options: JsObject): JsObject =
      resolved(JsObject{text: answer, modelApplied: cstring(MODEL_STUB)})
    resolved(sample.toJs)
  window.toJs.claude = claude


proc hasFaces(): bool {.importjs:
    "([...document.fonts].every((face) => face.status === 'loaded'))@".}
  ## Tell whether each font face of page came, since one that comes later styles page again.


proc isHidden(selector: cstring): bool = selector.find.toJs.hidden.to(bool)
  ## Tell whether page hides element.


proc isAsking(): bool = "#suggest".find.disabled
  ## Tell whether page waits for answer.


proc rowChosen(): cstring = "#query".find.getAttribute("aria-activedescendant")
  ## Name row that menu has chosen.


proc drawn(): Future[void] = awaitPage(proc(): bool = true)
  ## Wait until browser drew page once, so no work of last act falls into next one.


proc point(selector: cstring) {.async.} =
  ## Move focus as pointer of person does before its click: to control, else away from last one.
  document.activeElement.blur()
  selector.find.focus()
  await drawn()


proc bringBack() {.async.} =
  ## Put `THING` in front with `GISMU` among its tags, so next index of other page shows there.
  act("#menu-open")
  write("#query", LUJVO)
  act(ROWS)
  require(isHidden("#palette-back"), "openThing")
  if not isTagged(): (write("#entry", GISMU); "#entry".find.press("Enter"))
  if not isHidden("#card"): act("#card .close")
  require(isTagged() and "#name".find.value == cstring(THING), "bringBack")
  await drawn()


proc main() {.async.} =
  ## Run each act as often, and bring page back before each round.
  ##   Act that waits for answer goes into `probePage`, which counts no styles.
  let
    text_index = cstring(initTextIndex())
    text_example = document.getElementById("example-text").textContent
  stub(document.getElementById("example-answer").textContent)

  # Have page load its faces, which it asks for once it drew, so none comes while act is counted.
  while not hasFaces():
    passTime(MS_FRAME)
    await drawn()
  keepOther("rictadni index", text_index)

  # Add keys of walk to first text of settings for good, since page keeps those that text drops.
  act("#menu-open")
  act("#found [data-act=settings]")
  let text_first = $"#card .settings".find.value
  keepOther("rictadni settings", cstring(text_first[0..<text_first.rfind(')')] & KEYS_WALK & ")\n"))
  act("#card .close")
  for _ in 1..CALLS:

    # Take index of other page, then walk menu, search it, and leave it.
    await bringBack()
    takeIndex(text_index)
    require(not isTagged(), "takeIndex")
    await point("#menu-open")
    openMenu()
    require(count(ROWS) == COUNT_THINGS, "openMenu")
    await drawn()
    let row = rowChosen()
    stepMenu()
    require(rowChosen() != row, "stepMenu")
    await drawn()
    findEnglish()
    require(count("#terms li") > 0 and count(ROWS) != COUNT_THINGS, "findEnglish")
    await point("#palette-back")
    closeMenu()
    require(isHidden("#palette-back"), "closeMenu")

    # Find thing by its tag, put it in front, and name other one there.
    act("#menu-open")
    await drawn()
    findTag()
    require(count(ROWS) == 1, "findTag")
    await point(ROWS)
    openThing()
    require("#name".find.value == cstring(THING) and isHidden("#palette-back"), "openThing")
    await point("#name")
    typeName(THING & "0")
    require(count("#tags .tag") == 0, "typeName")
    write("#name", THING)

    # Tag thing, close card of that tag, read its first tag, and remove its last one.
    await point("#entry")
    tagThing()
    require(isTagged(), "tagThing")
    await point("#card .close")
    closeCard()
    require(isHidden("#card"), "closeCard")
    await point("#tags .chip")
    readTag()
    require(not isHidden("#card"), "readTag")
    await point("#tags .tag:last-child .remove")
    untagThing()
    require(not isTagged(), "untagThing")
    undoTag()
    require(isTagged(), "undoTag")
    redoTag()
    require(not isTagged(), "redoTag")

    # Have English word refused, read gismu that it leads to, keep that one, and find it.
    await point("#entry")
    refuseTag()
    require(not isHidden("#entry-problem") and count("#card button.meaning") > 0, "refuseTag")
    await point("#card button.meaning")
    readMeaning()
    require(count("#card .actions button") == 2, "readMeaning")
    let count_tags = count("#tags .tag")
    await point("#card .actions button")
    keepRead()
    require(count("#tags .tag") == count_tags + 1, "keepRead")
    await point("#card .actions button:last-child")
    findRead()
    require(not isHidden("#palette-back") and count(ROWS) > 0, "findRead")

    # Open sample, whose chip stands in menu, then give text of worked example in place of none.
    write("#query", "")
    await point("#samples .chip")
    openSample()
    require("#text".find.value != text_example and count("#tiles .tile") == 0 and
        isHidden("#palette-back"), "openSample")
    write("#text", "")
    act("#suggest")
    require(not isHidden("#text-problem"), "emptyText")
    await point("#text")
    typeText(text_example)
    require(isHidden("#text-problem"), "typeText")

    # Ask for gismu of that text, keep first one, then rest.
    await point("#suggest")
    probePage askGismu:
      "#suggest".find.click()
      await awaitPage(proc(): bool = not isAsking())
    require(count("#tiles .tile") > 1, "askGismu")
    await point("#tiles .tile")
    keepSuggested()
    require(count("#tiles [aria-pressed=true]") == 1, "keepSuggested")
    await point("#keep")
    keepAll()
    require(isHidden("#keep"), "keepAll")

    # Say act as line, then open settings and change their text; page keeps none of it after.
    act("#menu-open")
    await drawn()
    typeLine()
    require(count("#found [data-line]") == 1 and count("#found .row") == 1, "typeLine")
    await drawn()
    runLine()
    require(not isHidden("#card") and isHidden("#palette-back"), "runLine")
    act("#menu-open")
    await point("#found [data-act=settings]")
    openSettings()
    let text_settings = "#card .settings".find.value
    await point("#card .settings")
    typeSettings(text_settings & "(")
    require(count("#card .problems li") > 0, "typeSettings")
    write("#card .settings", text_settings)
    require(count("#card .problems li") == 0, "typeSettings")
    act("#card .close")

    # Step to next control, and take letter from board, by keys that text of settings gives.
    await point("#name")
    stepWalk()
    require(document.activeElement != "#name".find, "stepWalk")
    write("#entry", "")
    await point("#entry")
    openBoard()
    require(not isHidden("#board"), "openBoard")
    await drawn()
    takeLetter()
    require("#entry".find.value == "a", "takeLetter")
    document.activeElement.press("Escape")
    write("#entry", "")


probeLoad openPage
followProgram main()
