## Run tag page, compiled to JavaScript: shell around tagging part, and ask for gismu.
##   Tagging part (`tagging.nim`) tags thing in front, reads word chosen and finds things.
##   This shell asks for gismu, opens panel of search, wires keys, and keeps index.
##   Ask `sample` of Artifact runtime, or let form post to `suggester --serve`.
##   Show what `shown.nim` reads (II.9: page holds no script but this and its parts).
##   One source serves both front ends: prompt is `toPromptAlone`, and reader `readAnswer`.
##   `suggester` builds and reads them same way.
##     Cost: page carries gismu list twice, in prompt and in reader; size read in PROVENANCE.md.
##   Without runtime, form posts natively.
##   Served page holds run of child in hidden elements `served`, `served-output` and attribute
##       `data-code`.
##   Page shows that run.
##   Elsewhere page shows worked example that build put in `example-text` and `example-answer`.
##   Same reader as live answer reads it.
##   Index stays in storage of browser, as text index file holds (`toText`, `readIndex`).
##     Cost: it lasts only where browser keeps storage, and one viewer alone sees it.
##     Text there that `readIndex` refuses stays as it is, as `tagger` leaves such file.
##     Pages of one browser share index, and each takes change that other made.
##
##   |-------------|---------------------------------------------------------------------------|
##   | Routine     | Effect                                                                    |
##   |-------------|---------------------------------------------------------------------------|
##   | `show`      | show gismu of what page shows as toggles, its report and its status      |
##   | `suggest`   | ask `sample` once for text in box, and show its answer                    |
##   | `copy`      | copy command of `tagger`, or select it where clipboard is refused         |
##   | `openFind`  | open panel of search on query, and list what it finds                     |
##   | `closeFind` | close panel of search, and give focus back                                |
##   |-------------|---------------------------------------------------------------------------|

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[asyncjs, jsffi, strutils]

import ../src/rictadni/[index, suggestions]
import ./[browser, shown, tagging]


const  #  Name place of index in storage, and what page says where storage does not keep it.
  KEY_INDEX = "rictadni index"  ## Hold key storage keeps index under, as index file holds it.
  PROBLEM_INDEX = "This page cannot read the index that this browser keeps, so it leaves that " &
      "index as it is. New tags last for this visit alone. "
    ## Hold warning shown before reason `readIndex` gives.
  PROBLEM_STORE = "This browser does not keep the index, so new tags last for this visit alone."
    ## Hold warning shown where browser refuses write.

proc called(function: JsObject, prompt: cstring, options: JsObject): JsObject {.importjs:
    "#(#, #)".}
  ## Apply function of runtime to prompt and options.

proc isEditable(element: JsObject): bool {.importjs:
    "((e) => !!e && !!e.closest('input, textarea, [contenteditable=\"true\"]'))(#)".}
  ## Test element takes typing, so key there types rather than acts.



#[ Rendering ]#

proc setStatus(text: string, is_fail: bool) =
  ## Show status beside button, as failure or not.
  byId("status").textContent = cstring(text)
  byId("status").className = cstring(if is_fail: "status fail" else: "status")


proc setStatusReady() =
  ## Say beside button who answers it, before any ask.
  setStatus(if WINDOW.claude.isTruthy: STATUS_RUNTIME else: STATUS_SERVER, is_fail = false)


proc warn(text: string) =
  ## Show warning on index under tags; empty text hides it.
  ##   Line is its own, since line of refused words goes at next key, and cause of warning stays.
  ##   Same warning is not written again, since screen reader would then speak it at each tag.
  if byId("warning").textContent.toText == text: return
  byId("warning").textContent = cstring(text)
  byId("warning").hidden = text.len == 0


proc show(shown: Shown) =
  ## Show gismu of what page shows as toggles of tagging part, then report and status.
  ##   Report opens where page kept no gismu, since it says why.
  suggest(shown.pairs)
  byId("report").textContent = cstring(shown.report)
  byId("report-box").open = shown.is_fail
  setStatus(shown.status, shown.is_fail)


proc clearText() =
  ## Empty what belongs to last thing alone: its text, its suggestions and their report.
  ##   Cost: text pasted for last thing goes, since page keeps text of no thing.
  byId("text").value = cstring("")
  show(Shown())
  byId("example").hidden = true
  setStatusReady()



#[ Index ]#

proc readKept(): tuple[index: Index, problem: string] =
  ## Read index storage keeps: empty where none; problem says why page cannot read text there.
  let text = stored(KEY_INDEX)
  if text.len == 0: return
  let loaded = text.readIndex
  if loaded.is_loaded: result.index = loaded.index
  else: result.problem = PROBLEM_INDEX & loaded.problem


proc keep(index: Index) =
  ## Keep index in storage, and warn where storage does not keep it.
  ##   Page never writes over text it cannot read, since that text may be index of later version.
  ##     So each write reads text there first. Cost: each change of index reads and writes it whole.
  let problem = readKept().problem
  warn(
    if problem.len > 0: problem
    elif store(KEY_INDEX, index.toText): ""
    else: PROBLEM_STORE
  )



#[ Actions ]#

proc suggestAsked(event: JsObject) {.async.} =
  ## Ask `sample` once for text in box, then show what reader keeps of answer.
  ##   Without runtime, form posts to server of `suggester --serve` instead.
  if not WINDOW.claude.isTruthy: return
  discard event.preventDefault()
  let text = $byId("text").value.to(cstring)
  if text.strip.len == 0:
    setStatus(STATUS_BLANK, true)
    return
  let used =
    if WINDOW.claude.use.isTruthy: await WINDOW.claude.use(cstring("sample")).settled
    else: JsObject(nil)
  if used.isNil or not used.ok.to(bool) or not used.value.isTruthy:
    setStatus(STATUS_NO_RUNTIME, true)
    return
  byId("suggest").disabled = true
  setStatus(STATUS_ASKING, false)
  let options = newJsObject()
  options.model = cstring(MODEL_PAGE)
  options.modelTier = cstring(TIER_PAGE)
  options.effort = cstring($EFFORT_PAGE)
  let answered = await used.value.called(cstring(text.toPassage.toPromptAlone), options).settled
  byId("suggest").disabled = false
  if answered.ok.to(bool):
    show(toShownAnswer(text, answered.value.text.toText, answered.value.modelApplied.toText))
    byId("example").hidden = true
    return
  let
    error = answered.error
    code = if error.isTruthy: error.code.toText else: ""
    message = if error.isTruthy and error.message.isTruthy: error.message.toText else: "none"
  case code
  of "not_granted": setStatus(STATUS_REFUSED, true)
  of "rate_limited": setStatus(STATUS_LIMITED, true)
  else: setStatus("Claude gave no answer: " & message, true)


proc copy() {.async.} =
  ## Copy command of `tagger`, or select it for keyboard where clipboard is refused.
  let copied = await clipped(byId("command").textContent.to(cstring)).settled
  if copied.ok.to(bool):
    byId("copied").textContent = cstring("Copied.")
    return
  let
    range = DOCUMENT.createRange()
    selection = WINDOW.getSelection()
  discard range.selectNodeContents(byId("command"))
  discard selection.removeAllRanges()
  discard selection.addRange(range)
  byId("copied").textContent = cstring("Selected. Copy it with your keyboard.")



#[ Search ]#

proc rowsFound(): seq[JsObject] =
  ## Read each row of thing found, in order.
  byId("found").querySelectorAll(cstring(".row")).toArray.to(seq[JsObject])


proc select(at: int) =
  ## Mark row at index as chosen, and each other as not.
  let rows = rowsFound()
  for k in 0..<rows.len:
    discard rows[k].setAttribute(cstring("aria-selected"), cstring($(k == at)))
  if at >= 0 and at < rows.len: discard rows[at].scrollIntoView(newJsObject())


proc selected(): int =
  ## Find index of row chosen; -1 where none is.
  let rows = rowsFound()
  for k in 0..<rows.len:
    if rows[k].getAttribute(cstring("aria-selected")).toText == "true": return k
  -1


proc listFound() =
  ## List what query finds, and choose first row.
  findShown($byId("query").value.to(cstring))
  select(0)


proc storageChanged(event: JsObject) =
  ## Take index other page of browser kept, so next act here goes on from it and writes over none.
  ##   Browser gives this event to each page of same storage but one that wrote.
  ##     Cost: page that browser brings back by its button Back heard no change made meanwhile.
  ##     Next act there writes over that change.
  if event.key.isTruthy and event.key.toText != KEY_INDEX: return
  let (index, problem) = readKept()
  if problem.len == 0: takeIndex(index)
  warn(problem)
  if not byId("palette-back").hidden.to(bool): listFound()


proc openFind(query: string) =
  ## Open panel of search on query, and list what it finds.
  byId("query").value = cstring(query)
  byId("palette-back").hidden = false
  listFound()
  discard byId("query").focus()


proc closeFind() =
  ## Close panel of search, and give focus to field of tags.
  if byId("palette-back").hidden.to(bool): return
  byId("palette-back").hidden = true
  discard byId("entry").focus()


proc keyPressed(event: JsObject) =
  ## Answer keys of page: `/` opens search, Escape closes, arrows and Enter walk rows found.
  let
    key = $event.key.to(cstring)
    is_open = not byId("palette-back").hidden.to(bool)
  if is_open:
    case key
    of "Escape": closeFind()
    of "ArrowDown", "ArrowUp":
      let rows = rowsFound()
      if rows.len == 0: return
      let step = if key == "ArrowDown": 1 else: rows.len - 1
      select((max(selected(), 0) + step) mod rows.len)
    of "Enter":
      let (rows, at) = (rowsFound(), selected())
      if at >= 0 and at < rows.len: openThing(rows[at].getAttribute(cstring("data-name")).toText)
    else: return
    discard event.preventDefault()
    return
  if key == "/" and not event.target.isEditable:
    discard event.preventDefault()
    openFind("")
  elif key == "Escape":
    byId("card").hidden = true



#[ Load ]#

proc load() =
  ## Name models asked, wire tagging part to kept index, show run server put in page or worked
  ##   example, then wire form, copy, search and keys.

  # Name models and efforts asked, from constants of code.
  for (id, text) in [("model-page", MODEL_PAGE), ("effort-page", $EFFORT_PAGE),
      ("model-cli", LUT_MODEL_BY_SERVICE[Service.Claude]), ("effort-cli", $EFFORT_DEFAULT)]:
    for element in DOCUMENT.querySelectorAll(cstring("." & id)).toArray.to(seq[JsObject]):
      element.textContent = cstring(text)

  # Wire tagging part to index storage keeps, and warn where page cannot read text there.
  let (index, problem) = readKept()
  let hosts = Hosts(name: byId("name"), tags: byId("tags"), entry: byId("entry"),
      problem: byId("problem"), suggested: byId("tiles"), keep: byId("keep"),
      command: byId("command"), card: byId("card"), terms: byId("terms"), found: byId("found"),
      notice: byId("notice"))
  initTagging(hosts, index, NAME_DEFAULT, on_change = keep,
      on_find = proc(query: string) = openFind(query),
      on_open = proc(is_other: bool) =
    if is_other: clearText()
    closeFind())
  warn(problem)

  # Show run of server, else worked example, by same reader as live answer.
  let served = byId("served")
  if served.isTruthy:
    var code = 2  # Exit of run refused, where attribute reads as no number.
    try: code = parseInt(served.getAttribute(cstring("data-code")).toText)
    except ValueError: discard
    show(toShownServed(byId("served-output").textContent.toText, served.textContent.toText, code))
    byId("example").hidden = true
  else:
    let text = byId("example-text").textContent.toText
    byId("text").value = cstring(text)
    show(toShownAnswer(text, byId("example-answer").textContent.toText,
        LUT_MODEL_BY_SERVICE[Service.Claude]))
    setStatusReady()

  # Wire form, copy, search and keys.
  byId("form").listen("submit", proc(event: JsObject) = discard suggestAsked(event))
  byId("copy").listen("click", proc(event: JsObject) = discard copy())
  byId("find-open").listen("click", proc(event: JsObject) = openFind(""))
  byId("query").listen("input", proc(event: JsObject) = listFound())
  WINDOW.listen("storage", storageChanged)
  byId("palette-back").listen("click", proc(event: JsObject) =
    if event.target == byId("palette-back"): closeFind())
  DOCUMENT.listen("keydown", keyPressed)


load()
