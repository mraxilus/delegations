## Drive built tag page in Chromium, in each mode `data-mode` of `body` names, and check what it
##     shows.
##   `tools/page.nim drive` runs this script before script of page.
##
##   |-----------|------------------------------------------------------------------------------|
##   | Mode      | Page as run                                                                  |
##   |-----------|------------------------------------------------------------------------------|
##   | `runtime` | stub of `window.claude` gives fixed answer to `sample`; suite submits form,  |
##   |           | then keeps gismu suggested as tags, one and all                              |
##   | `served`  | no runtime; suite adds run of child as `suggester --serve` adds it, and      |
##   |           | storage holds text that is no index, which page must leave as it is          |
##   | `server`  | no runtime, no run: page shows worked example, then suite tags thing, reads  |
##   |           | each tag, finds things, and removes tag, each through events of page         |
##   |-----------|------------------------------------------------------------------------------|
##
##   Answer of stub holds what reader must drop and keep.
##   I.e. words around object, cmavo, repeat, word of four letters and gloss holding backtick.
##   Reading report back would miss these.
##   Each act of suite is event page listens for: click, `input`, `keydown` and `submit`.
##     So suite drives wiring of page, and not its routines alone (IX.5).
##   Each outcome expected comes from `run` of `commands.nim`, code of `tagger`.
##     So suite holds that page answers as command line does.
##   Mode `server` keeps index in storage before page loads, so suite holds that page reads it.
##   Each wait ends on change of status, never on span of time.
##   Page that never answers ends at `TIMEOUT_PAGE` of `tools/drive.nim`.

{.experimental: "strictFuncs".}

import std/[asyncjs, jsffi, options, sequtils, strutils]

import ../../src/rictadni/[commands, index, suggestions, tags]
import ../../app/shown
import ./report


const  #  Fix modes of run, stub of mode `runtime`, outcome of mode `served`, and acts of `server`.
  MODE_RUNTIME = "runtime"  ## Hold mode with stub of runtime.
  MODE_SERVED = "served"  ## Hold mode with run of child of server.
  TEXT_ASKED = "The garden by the fence is big."  ## Hold text suite submits in mode `runtime`.
  ANSWER_STUB = "Here are the tags: {\"tags\": [" &
      "{\"gismu\": \"purdi\", \"gloss\": \"garden\"}, {\"gismu\": \"mi\", \"gloss\": \"me\"}, " &
      "{\"gismu\": \"purdi\", \"gloss\": \"garden again\"}, " &
      "{\"gismu\": \"samtc\", \"gloss\": \"four\"}, " &
      "{\"gismu\": \"barda\", \"gloss\": \"big `one`\"}]} Done."
    ## Hold answer stub gives: two gismu kept, three elements dropped, object wrapped in words.
  MODEL_STUB = "claude-opus-5-5"  ## Hold model stub names as applied.
  REPORT_SERVED = "Run refused: setting `RICTADNI_SERVICE` is unset."
    ## Hold report of run in mode `served`; page shows it as given.
  CODE_SERVED = 2  ## Hold exit of run in mode `served`: settings refused.
  KEY_INDEX = "rictadni index"
    ## Hold key page keeps index under; sibling of `KEY_INDEX` of `app/page.nim`, written apart
    ##   so suite reads no code it tests (II.9).
  TEXT_UNREAD = "rictadni index 9\nnotes/text.md\tcukta\n"
    ## Hold text of storage page cannot read as index, i.e. of later version, in mode `served`.
  NAME_STORED = "notes/text.md"  ## Hold thing storage holds before page loads, and its name.
  TAG_STORED = "cukta"  ## Hold tag of that thing, which worked example also suggests.
  NAME_TAGGED = "notes/plan.md"  ## Hold thing suite tags through page.
  WORDS_TAGGED = ["notci", "datnyvreji"]  ## Hold words suite tags it with: gismu, lujvo as written.
  WORDS_REFUSED = ["datni", "qwzx"]  ## Hold words page refuses whole, since second is no tag.
  QUERY_ENGLISH = "file"  ## Hold English that leads to lujvo `datnyvei`, among others.

let  #  Name globals of browser suite reaches.
  WINDOW {.nodecl, importc: "window".}: JsObject  ## Hold window of page.
  DOCUMENT {.nodecl, importc: "document".}: JsObject  ## Hold document of page.

proc resolved(value: JsObject): JsObject {.importjs: "Promise.resolve(#)".}
  ## Give promise resolved with value.

proc statusChanged(status: JsObject, asking: cstring, observed: JsObject): Future[void] {.importjs:
    "new Promise((done) => new MutationObserver((_, observer) => { " &
        "if (#.textContent !== #) { observer.disconnect(); done(); } })" &
        ".observe(#, {childList: true, characterData: true, subtree: true}))".}
  ## Wait until status shows other text than asking; status and observed are one element.

proc toArray(iterable: JsObject): JsObject {.importjs: "Array.from(#)".}
  ## Copy iterable of browser into array.

proc initKeyDown(key: cstring): JsObject {.importjs:
    "new KeyboardEvent('keydown', {key: #, bubbles: true, cancelable: true})".}
  ## Make event of key pressed, as browser makes it.

proc initInput(): JsObject {.importjs: "new Event('input', {bubbles: true})".}
  ## Make event of field changed by typing, as browser makes it.

proc readStorage(key: cstring): JsObject {.importjs: "window.localStorage.getItem(#)".}
  ## Read value storage keeps under key.

proc writeStorage(key, value: cstring) {.importjs: "window.localStorage.setItem(#, #)".}
  ## Keep value under key.


var  #  Keep what page asked of stub, for checks after it answers.
  PROMPT_ASKED = ""  ## Prompt page gave `sample`.
  OPTIONS_ASKED: JsObject  ## Hold options page gave `sample`.

proc byId(id: string): JsObject = DOCUMENT.getElementById(cstring(id))
  ## Find element of page by id.

proc text(element: JsObject): string = $element.textContent.to(cstring)
  ## Read text of element.

proc all(selector: string): seq[JsObject] =
  ## Find each element of page selector names, in order.
  DOCUMENT.querySelectorAll(cstring(selector)).toArray.to(seq[JsObject])

proc texts(selector: string): seq[string] = all(selector).mapIt(it.text)
  ## Read text of each element selector names, in order.

proc unmarked(text: string): string = text.replace("`", "")
  ## Drop backticks of report, as page shows each span between them as code.



#[ Acts ]#

proc typeInto(id, value: string) =
  ## Set value of field, as typing does, and fire its event of input.
  byId(id).value = cstring(value)
  discard byId(id).dispatchEvent(initInput())


proc press(element: JsObject, key: string) =
  ## Fire key pressed at element.
  discard element.dispatchEvent(initKeyDown(cstring(key)))


proc tiles(): seq[(string, string)] =
  ## Read gismu and gloss of each tile page suggests.
  for item in all("#tiles .tile"):
    result.add (item.querySelector(cstring("b")).text, item.querySelector(cstring("span")).text)


proc pressed(): seq[string] =
  ## Read gismu of each tile page shows as kept.
  for item in all("#tiles .tile[aria-pressed=\"true\"]"):
    result.add item.querySelector(cstring("b")).text


proc tile(gismu: string): JsObject =
  ## Find tile of gismu.
  for item in all("#tiles .tile"):
    if item.querySelector(cstring("b")).text == gismu: return item



#[ Setup ]#

proc stub() =
  ## Put stub of runtime on window: `use("sample")` gives function that keeps what page asks,
  ##   and answers `ANSWER_STUB`.
  let claude = newJsObject()
  claude.use = proc(name: cstring): JsObject =
    let sample = proc(prompt: cstring, options: JsObject): JsObject =
      PROMPT_ASKED = $prompt
      OPTIONS_ASKED = options
      let answered = newJsObject()
      answered.text = cstring(ANSWER_STUB)
      answered.modelApplied = cstring(MODEL_STUB)
      resolved(answered)
    resolved(sample.toJs)
  WINDOW.claude = claude


proc addServed() =
  ## Add run of child to main, as `suggester --serve` adds it.
  let
    report = DOCUMENT.createElement(cstring("pre"))
    output = DOCUMENT.createElement(cstring("pre"))
  report.id = cstring("served")
  report.hidden = true
  discard report.setAttribute(cstring("data-code"), cstring($CODE_SERVED))
  report.textContent = cstring(REPORT_SERVED)
  output.id = cstring("served-output")
  output.hidden = true
  discard DOCUMENT.querySelector(cstring("main")).append(report, output)


func indexStored(): Index =
  ## Build index storage holds before page loads, by `run` of `tagger`.
  run(["tag", NAME_STORED, TAG_STORED], Index()).index



#[ Suite ]#

proc checkRuntime() {.async.} =
  ## Submit text to stub, then check toggles, report and request, then keep gismu as tags.
  byId("text").value = cstring(TEXT_ASKED)
  let changed = statusChanged(byId("status"), cstring(STATUS_ASKING), byId("status"))
  discard byId("form").requestSubmit()
  await changed
  expectThat tiles() == @[("purdi", "garden"), ("barda", "big `one`")],
    "tiles are gismu reader kept, each once, gloss with backtick whole"
  expectThat pressed().len == 0, "no gismu kept as tag before person keeps it"
  expectThat byId("status").text == "Kept 2 gismu.", "status counts tiles"
  expectThat byId("report").text == toShownAnswer(TEXT_ASKED, ANSWER_STUB, MODEL_STUB).report,
    "report is that of reader"
  expectThat byId("example").hidden.to(bool), "note of example hides"
  report "  [" & (if countFailures() > 0: "FAILED" else: "OK") & "] " &
      "Answer of `sample` shows each gismu reader keeps, with its gloss, and drops rest"
  let before = countFailures()
  expectThat PROMPT_ASKED == TEXT_ASKED.toPassage.toPromptAlone, "prompt is that of CLI"
  expectThat $OPTIONS_ASKED.model.to(cstring) == MODEL_PAGE, "model named"
  expectThat $OPTIONS_ASKED.effort.to(cstring) == $EFFORT_PAGE, "effort named"
  expectThat $OPTIONS_ASKED.modelTier.to(cstring) == TIER_PAGE, "tier named"
  report "  [" & (if countFailures() > before: "FAILED" else: "OK") & "] " &
      "Page asks `sample` once, with prompt of CLI, model, tier and effort it names"
  let kept = countFailures()
  discard tile("barda").click()
  expectThat texts("#tags .chip") == @["barda"], "tile clicked is tag of thing"
  expectThat pressed() == @["barda"], "tile shows it kept"
  expectThat byId("card").querySelector(cstring(".title")).text == "barda", "card reads it"
  discard byId("keep").click()
  expectThat texts("#tags .chip") == @["barda", "purdi"], "keep all adds rest, in order"
  expectThat byId("keep").hidden.to(bool), "keep all hides once each is kept"
  expectThat byId("command").text == toCommand(NAME_STORED, ["barda", "purdi"]),
    "command tags thing in front by each tag"
  discard tile("barda").click()
  expectThat texts("#tags .chip") == @["purdi"], "second click drops tag again"
  report "  [" & (if countFailures() > kept: "FAILED" else: "OK") & "] " &
      "Each tile keeps its gismu as tag, or drops it, and keep all keeps each"


proc checkServed() =
  ## Check run of server that exits 2: its exit, report, and no gismu.
  expectThat tiles().len == 0, "no tile, since child printed none"
  expectThat byId("command").text == "", "no command, since thing holds no tag"
  expectThat byId("status").text == "Suggester refused to run, with exit 2; report says why.",
    "status names exit"
  expectThat byId("status").className.to(cstring) == "status fail", "status shows failure"
  expectThat byId("report").text == REPORT_SERVED, "report of child shown whole"
  expectThat byId("report-box").open.to(bool), "report opens, since it says why"
  expectThat byId("example").hidden.to(bool), "note of example hides"
  report "  [" & (if countFailures() > 0: "FAILED" else: "OK") & "] " &
      "Run of server that exits 2 shows its exit and report, and no gismu"

  # Tag thing where storage holds text page cannot read, which `tagger` refuses to write over.
  let before = countFailures()
  expectThat "cannot read" in byId("problem").text, "page says it cannot read index kept"
  typeInto("entry", WORDS_TAGGED[0])
  byId("entry").press("Enter")
  expectThat texts("#tags .chip") == @[WORDS_TAGGED[0]], "page still tags, for this visit"
  expectThat $readStorage(cstring(KEY_INDEX)).to(cstring) == TEXT_UNREAD,
    "storage keeps text page cannot read"
  report "  [" & (if countFailures() > before: "FAILED" else: "OK") & "] " &
      "Index page cannot read stays in storage as it is, and page says so"


proc checkExample() =
  ## Check worked example, kept index, and models named.
  let shown = toShownAnswer(byId("example-text").text, byId("example-answer").text,
      LUT_MODEL_BY_SERVICE[Service.Claude])
  expectThat shown.pairs.len > 0, "worked example keeps gismu"
  expectThat tiles() == shown.pairs.mapIt((it.gismu, it.gloss)), "tiles of worked example"
  expectThat $byId("text").value.to(cstring) == byId("example-text").text, "text in box"
  expectThat byId("status").text == STATUS_SERVER, "status names server"
  expectThat not byId("example").hidden.to(bool), "note of example shows"
  expectThat $byId("name").value.to(cstring) == NAME_STORED, "thing in front by default"
  expectThat texts("#tags .chip") == @[TAG_STORED], "tags of thing come from index kept"
  expectThat pressed() == @[TAG_STORED], "tile of tag already kept shows it kept"
  for (name, value) in [("model-page", MODEL_PAGE), ("effort-page", $EFFORT_PAGE),
      ("model-cli", LUT_MODEL_BY_SERVICE[Service.Claude]), ("effort-cli", $EFFORT_DEFAULT)]:
    let named = all("." & name)
    expectThat named.len > 0, name & " present"  # page that drops element fails, never passes
    for element in named: expectThat element.text == value, name & " named"


proc checkTagging() =
  ## Tag thing through page, read each tag, find things, then remove tag, each as `tagger` does.

  template ended(name: string) =
    ## Report test as failed where any check failed since last test.
    report "  [" & (if countFailures() > failures: "FAILED" else: "OK") & "] " & name
    failures = countFailures()

  var
    failures = countFailures()
    index = indexStored()

  # Tag thing of new name with gismu and lujvo, as `tag` of `tagger` does.
  typeInto("name", NAME_TAGGED)
  expectThat texts("#tags .chip").len == 0, "new thing holds no tag"
  typeInto("entry", WORDS_TAGGED.join(" "))
  byId("entry").press("Enter")
  let tagged = run(@["tag", NAME_TAGGED] & @WORDS_TAGGED, index)
  index = tagged.index
  expectThat texts("#tags .chip") == index.entity(NAME_TAGGED).get.tags.mapIt($it),
    "tags are those of `tag`, in form it prints; got `" & $texts("#tags .chip") & "` for `" &
        $index.entity(NAME_TAGGED).get.tags.mapIt($it) & "`"
  expectThat byId("problem").hidden.to(bool), "no problem"
  expectThat $byId("entry").value.to(cstring) == "", "field empties once words are tags"
  expectThat byId("command").text == toCommand(NAME_TAGGED, texts("#tags .chip")),
    "command tags thing so"
  expectThat readStorage(cstring(KEY_INDEX)).to(cstring) == cstring(index.toText),
    "storage keeps index as index file holds it"
  ended "Words typed tag thing in front as `tag` does, and index is kept"

  # Refuse every word where one is no tag, and say why, as `tag` of `tagger` does.
  typeInto("entry", WORDS_REFUSED.join(" "))
  byId("entry").press("Enter")
  let refused = run(@["tag", NAME_TAGGED] & @WORDS_REFUSED, index)
  expectThat refused.code == 1 and not refused.is_changed, "`tag` refuses words whole"
  expectThat byId("problem").text == refused.report.unmarked, "problem is report of `tag`"
  expectThat not byId("problem").hidden.to(bool), "problem shows"
  expectThat byId("entry").getAttribute(cstring("aria-invalid")).to(cstring) == "true",
    "field marks words refused"
  expectThat texts("#tags .chip").len == WORDS_TAGGED.len, "no word of refused list is tag"
  expectThat byId("card").className.to(cstring) == "card problem", "card shows problem"
  expectThat byId("card").querySelector(cstring(".title")).text == "qwzx",
    "card reads first word refused"
  ended "Words where one is no tag tag nothing, and page says why as `tag` does"

  # Read tag chosen, as `read` of `tagger` explains it.
  discard all("#tags .chip")[1].click()
  let explanation = toExplanation(texts("#tags .chip")[1])
  expectThat not byId("card").hidden.to(bool), "card shows"
  expectThat byId("card").querySelector(cstring(".title")).text == explanation.preferred,
    "title is preferred form"
  expectThat byId("card").querySelector(cstring(".key")).text == "tag " & explanation.tanru,
    "key is tanru"
  expectThat texts("#card .places th") == explanation.glosses.mapIt(it.word), "each word of tag"
  expectThat texts("#card .places td") ==
      explanation.glosses.mapIt(it.keyword & "; " & it.definition), "English of each word"
  ended "Tag chosen opens card of what `read` explains of it"

  # Read English typed, and read meaning it leads to in turn.
  typeInto("entry", QUERY_ENGLISH)
  byId("entry").press("Enter")
  let english = toExplanation(QUERY_ENGLISH)
  expectThat texts("#card .meanings button").len == english.meanings.len,
    "card offers each meaning English leads to"
  discard all("#card .meanings button")[0].click()
  expectThat byId("card").className.to(cstring) == "card", "meaning chosen is tag"
  expectThat byId("card").querySelector(cstring(".key")).text.startsWith("tag "), "card reads it"
  ended "English typed opens card of each meaning it leads to, and each reads in turn"

  # Find things by English, as `find` of `tagger` does, from key of page.
  DOCUMENT.body.press("/")
  expectThat not byId("palette-back").hidden.to(bool), "`/` opens search"
  expectThat DOCUMENT.activeElement == byId("query"), "field of search takes focus"
  expectThat all("#found .row").mapIt($it.getAttribute(cstring("data-name")).to(cstring)) ==
      index.entities.mapIt(it.name), "empty query lists every thing, as `show` does"
  typeInto("query", QUERY_ENGLISH)
  let found = run(["find", QUERY_ENGLISH], index)
  expectThat found.found.len > 0, "`find` finds thing tagged by lujvo English leads to"
  expectThat all("#found .row").mapIt($it.getAttribute(cstring("data-name")).to(cstring)) ==
      found.found.mapIt(it.name), "rows are things `find` gives, in its order"
  expectThat texts("#terms li") == found.report.strip.splitLines.mapIt(it.unmarked),
    "how each term reads is report of `find`"
  typeInto("name", NAME_STORED)
  byId("query").press("Enter")
  expectThat byId("palette-back").hidden.to(bool), "Enter on row closes search"
  expectThat $byId("name").value.to(cstring) == found.found[0].name, "row chosen comes in front"
  ended "Search finds things as `find` does, and row chosen comes in front"

  # Remove tag, as `untag` of `tagger` does.
  let removed = texts("#tags .chip")[0]
  discard all("#tags .remove")[0].click()
  index = run(["untag", NAME_TAGGED, removed], index).index
  expectThat texts("#tags .chip") == index.entity(NAME_TAGGED).get.tags.mapIt($it),
    "tags are those `untag` leaves; got `" & $texts("#tags .chip") & "` for `" &
        $index.entity(NAME_TAGGED).get.tags.mapIt($it) & "`"
  expectThat readStorage(cstring(KEY_INDEX)).to(cstring) == cstring(index.toText),
    "storage keeps index after removal"
  DOCUMENT.body.press("Escape")
  expectThat byId("card").hidden.to(bool), "Escape closes card"
  ended "Button of tag removes it as `untag` does, and Escape closes card"


proc runSuite(mode: string) {.async.} =
  ## Check page in mode, then post end of run.
  report "[Suite] Internal: Tag page, mode " & mode
  case mode
  of MODE_RUNTIME: await checkRuntime()
  of MODE_SERVED: checkServed()
  else:
    checkExample()
    report "  [" & (if countFailures() > 0: "FAILED" else: "OK") & "] " &
        "Page without runtime shows worked example by same reader, index kept, and models asked"
    checkTagging()
  reportEnd(if countFailures() > 0: 1 else: 0)

let MODE = $DOCUMENT.body.dataset.mode.to(cstring)  ## Hold mode of run, from `data-mode` of `body`.
initReporter()
if MODE == MODE_RUNTIME: stub()
if MODE == MODE_SERVED:
  addServed()
  writeStorage(cstring(KEY_INDEX), cstring(TEXT_UNREAD))
if MODE notin [MODE_RUNTIME, MODE_SERVED]:
  writeStorage(cstring(KEY_INDEX), cstring(indexStored().toText))
WINDOW.addEventListener(cstring("load"), proc(event: JsObject) = discard runSuite(MODE))
