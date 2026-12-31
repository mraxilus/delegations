## Do in tag page what person waits on it for, so guard of tallier can count each act there.
##   `probes.nim` counts subcommand behind act as compiled, and this counts act with its drawing.
##   Program runs in built page, after script of page, and works its controls as person does.
##     Clock of page stands still, so each frame comes where probe asks for it (`passTime`).
##   Probe holds act and next frame alone, since its own words count too.
##     So acts that only bring page back to where it was stand outside probe.
##   Each act must leave its mark on page, else program raises and guard stops.
##     Else act that broke would only look cheaper.
##   `costs_page.nim` holds what each act took, and `browser/guard_page.nim` compares it.
##   Siblings: `tests/probes_page.nim` of `curator/teacher`, and probes of pages of `pga_benchmark`.

{.experimental: "strictFuncs".}

import std/[asyncjs, dom, jsffi]

import tallier/probes

import ./things


const  #  Fix how often each act runs, and length of frame.
  CALLS = 4
    ## Count calls of each act: first one apart, then middle and dearest of later ones.
    ##   Page stands as before at each call, so more calls tell nothing.
  MS_FRAME = 16.0  ## Move clock by one frame of usual screen.
  MODEL_STUB = "claude-stub"  ## Hold name of model that stub of runtime answers as.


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


proc keepOther(key, text: cstring) {.importjs:
    "(localStorage.setItem(#, #), window.dispatchEvent(new Event('storage')))".}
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


proc findTag() {.apart.} =
  ## Write gismu into field of menu, which one thing holds.
  write("#query", LUJVO)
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


proc typeLetter(text: cstring) {.apart.} =
  ## Change text of thing in front, as each key pressed there does.
  write("#text", text)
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


proc isAsking(): bool = "#suggest".find.disabled
  ## Tell whether page waits for answer.


proc drawn(): Future[void] = awaitPage(proc(): bool = true)
  ## Wait until browser drew page once, so no work of last act falls into next one.


proc point(selector: cstring) {.async.} =
  ## Move focus as pointer of person does before its click: to control, else away from last one.
  document.activeElement.blur()
  selector.find.focus()
  await drawn()


proc main() {.async.} =
  ## Run each act as often, and bring page back after each round.
  ##   `openThing` and `openSample` close menu, so `probePage` counts them, with no styles.
  ##     Where part that hides holds focus, browser takes one empty pass of styles more in some runs
  ##         (#2221).
  let
    text_index = cstring(initTextIndex())
    text_example = document.getElementById("example-text").textContent
  stub(document.getElementById("example-answer").textContent)

  # Have page load its faces, which it asks for once it drew, so none comes while act is counted.
  while not hasFaces():
    passTime(MS_FRAME)
    await drawn()
  for _ in 1..CALLS:

    # Take index, then find thing in menu, and tag it.
    await drawn()
    takeIndex(text_index)
    await point("#menu-open")
    openMenu()
    require(count("#found [data-name]") == COUNT_THINGS, "openMenu")  # Index of storage is read.
    await drawn()
    findTag()
    require(count("#found [data-name]") == 1, "findTag")
    await point("#found [data-name]")
    probePage openThing: act("#found [data-name]")
    require("#name".find.value == cstring(THING), "openThing")
    await point("#entry")
    tagThing()
    require(isTagged(), "tagThing")
    act("#card .close")

    # Read its first tag, and remove its last one.
    await point("#tags .chip")
    readTag()
    require(not "#card".find.toJs.hidden.to(bool), "readTag")
    await point("#tags .tag:last-child .remove")
    untagThing()
    require(not isTagged(), "untagThing")

    # Open sample, whose chip stands in menu, then ask for gismu of text of worked example.
    act("#menu-open")
    await point("#samples .chip")
    probePage openSample: act("#samples .chip")
    require("#text".find.value != text_example and count("#tiles .tile") == 0, "openSample")
    await point("#text")
    typeLetter(text_example)
    await point("#suggest")
    probePage askGismu:
      "#suggest".find.click()
      await awaitPage(proc(): bool = not isAsking())
    require(count("#tiles .tile") > 0, "askGismu")


probeLoad openPage
followProgram main()
