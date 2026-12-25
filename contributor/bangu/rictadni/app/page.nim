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
##   Index stays in storage of browser, as text index file holds (`toNif`, `readIndex`).
##     Cost: it lasts only where browser keeps storage, and one viewer alone sees it.
##     Text there that `readIndex` refuses stays as it is, as `tagger` leaves such file.
##     Pages of one browser share index, and each takes change that other made.
##   Each message comes from `words.nim`, and build writes those of shell from there too.
##     Script names language on root, since host of page writes that element (XIII.6).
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

import std/[asyncjs, jsffi, options, strutils]

import ../src/rictadni/[index, nif, suggestions]
import ./[browser, shown, tagging, words]


const  #  Name place of index and of name in storage.
  KEY_INDEX = "rictadni index"  ## Hold key storage keeps index under, as index file holds it.
  KEY_NAME = "rictadni name"
    ## Hold key storage of tab keeps name of thing in front under, while form posts.

type Warning = object  ## Define what page says of index that storage does not keep.
  message: Option[Message]  ## Hold message; `none` where storage keeps index.
  reason: string  ## Hold reason that reader of index gives, where it refuses text of storage.

var  #  Hold what page has once: opener of its search, and its warning.
  OPENER_FIND: JsObject  ## Hold element with focus when search opened, which takes it back.
  WARNING_PAGE: Warning  ## Hold warning page shows.

proc called(function: JsObject, prompt: cstring, options: JsObject): JsObject {.importjs:
    "#(#, #)".}
  ## Apply function of runtime to prompt and options.

proc isEditable(element: JsObject): bool {.importjs:
    "((e) => !!e && !!e.closest('input, textarea, [contenteditable=\"true\"]'))(#)".}
  ## Test element takes typing, so key there types rather than acts.



#[ Rendering ]#

proc setStatus(text: string, is_fail: bool) =
  ## Show status beside button, as failure or not.
  byId("status").write(text)
  byId("status").className = cstring(if is_fail: "status fail" else: "status")


proc setStatusReady() =
  ## Say beside button who answers it, before any ask.
  let text =
    if WINDOW.claude.isTruthy: LANGUAGE_PAGE.statusRuntime(MODEL_PAGE, $EFFORT_PAGE)
    else: Message.StatusServer.words(LANGUAGE_PAGE)
  setStatus(text, is_fail = false)


proc warn(warning: Warning) =
  ## Show warning on index under tags; none hides it.
  ##   Line is its own, since line of refused words goes at next key, and cause of warning stays.
  ##   Same warning is not written again, since screen reader would then speak it at each tag.
  if warning == WARNING_PAGE: return
  WARNING_PAGE = warning
  let line = byId("warning")
  line.write(if warning.message.isSome: warning.message.get.words(LANGUAGE_PAGE) else: "")
  if warning.reason.len > 0:
    discard line.append(textNode(cstring(" ")), make("span", "", warning.reason).asReport)
  line.hidden = warning.message.isNone


proc show(shown: Shown) =
  ## Show gismu of what page shows as toggles of tagging part, then report and status.
  ##   Report opens where page kept no gismu, since it says why.
  suggest(shown.suggestions)
  byId("report").textContent = cstring(shown.report)
  byId("report-box").open = shown.is_fail
  setStatus(shown.status, shown.is_fail)


proc clearText() =
  ## Clear what belongs to last thing alone: its text, and report of its suggestions.
  ##   Tagging part empties suggestions themselves (`openThing`).
  ##   Cost: text pasted for last thing goes, since page keeps text of no thing.
  byId("text").value = cstring("")
  byId("report").textContent = cstring("")
  byId("report-box").open = false
  byId("example").hidden = true
  setStatusReady()



#[ Index ]#

proc readKept(): tuple[index: Index, warning: Warning] =
  ## Read index storage keeps: empty where none; warning says why page cannot read text there.
  let text = stored(KEY_INDEX)
  if text.len == 0: return
  let loaded = text.readIndex
  if loaded.is_loaded: result.index = loaded.index
  else: result.warning = Warning(message: some(Message.ProblemIndex), reason: loaded.problem)


proc keep(index: Index) =
  ## Keep index in storage, and warn where storage does not keep it.
  ##   Page never writes over text it cannot read, since that text may be index of later version.
  ##     So each write reads text there first. Cost: each change of index reads and writes it whole.
  let warning = readKept().warning
  warn(
    if warning.message.isSome or store(KEY_INDEX, index.toNif): warning
    else: Warning(message: some(Message.ProblemStorage))
  )



#[ Actions ]#

proc suggestAsked(event: JsObject) {.async.} =
  ## Ask `sample` once for text in box, then show what reader keeps of answer.
  ##   Without runtime, form posts to server of `suggester --serve` instead.
  ##     Page then loads again, so tab keeps name of thing whose text was asked about.
  if not WINDOW.claude.isTruthy:
    discard store(KEY_NAME, TAGGING_PAGE.name, Storage.Visit)
    return
  discard event.preventDefault()
  let text = $byId("text").value.to(cstring)
  if text.strip.len == 0:
    setStatus(Message.StatusBlank.words(LANGUAGE_PAGE), is_fail = true)
    return
  let used =
    if WINDOW.claude.use.isTruthy: await WINDOW.claude.use(cstring("sample")).settled
    else: JsObject(nil)
  if used.isNil or not used.ok.to(bool) or not used.value.isTruthy:
    setStatus(Message.StatusRuntimeNone.words(LANGUAGE_PAGE), is_fail = true)
    return
  byId("suggest").disabled = true
  setStatus(Message.StatusAsking.words(LANGUAGE_PAGE), is_fail = false)
  let options = newJsObject()
  options.model = cstring(MODEL_PAGE)
  options.modelTier = cstring(TIER_PAGE)
  options.effort = cstring($EFFORT_PAGE)
  let answered = await used.value.called(cstring(text.toPassage.toPromptAlone), options).settled
  byId("suggest").disabled = false
  if answered.ok.to(bool):
    show(LANGUAGE_PAGE.toShownAnswer(text, answered.value.text.toText,
        answered.value.modelApplied.toText))
    byId("example").hidden = true
    return
  let
    error = answered.error
    code = if error.isTruthy: error.code.toText else: ""
    reason = if error.isTruthy: error.message.toText else: ""
    refusal =
      case code
      of "not_granted": Message.StatusRuntimeRefused.words(LANGUAGE_PAGE)
      of "rate_limited": Message.StatusRuntimeLimited.words(LANGUAGE_PAGE)
      else: LANGUAGE_PAGE.statusFailed(reason)
  setStatus(refusal, is_fail = true)


proc copy() {.async.} =
  ## Copy command of `tagger`, or select it for keyboard where clipboard is refused.
  let copied = await clipped(byId("command").textContent.to(cstring)).settled
  if copied.ok.to(bool):
    byId("copied").write(Message.CommandCopied.words(LANGUAGE_PAGE))
    return
  let
    range = DOCUMENT.createRange()
    selection = WINDOW.getSelection()
  discard range.selectNodeContents(byId("command"))
  discard selection.removeAllRanges()
  discard selection.addRange(range)
  byId("copied").write(Message.CommandSelected.words(LANGUAGE_PAGE))



#[ Search ]#

proc rowsFound(): seq[JsObject] =
  ## Read each row of thing found, in order.
  byId("found").querySelectorAll(cstring(".row")).toArray.to(seq[JsObject])


proc select(at: int) =
  ## Mark row at index as chosen, each other as not, and name it in field of search.
  ##   Focus stays in field, so screen reader learns row from that name alone.
  let rows = rowsFound()
  for k in 0..<rows.len:
    rows[k].id = cstring("found-" & $k)
    discard rows[k].setAttribute(cstring("aria-selected"), cstring($(k == at)))
  discard byId("query").setAttribute(cstring("aria-activedescendant"), rows[at].id)
  let options = newJsObject()
  options.`block` = cstring("nearest")  # list moves only where row is out of sight
  discard rows[at].scrollIntoView(options)


proc selected(): Option[int] =
  ## Find index of row chosen; `none` where search lists no row.
  let rows = rowsFound()
  for k in 0..<rows.len:
    if rows[k].getAttribute(cstring("aria-selected")).toText == "true": return some(k)


proc listFound() =
  ## List what query finds, and choose first row; say in field whether it lists any.
  findShown($byId("query").value.to(cstring))
  let is_found = rowsFound().len > 0
  byId("found").hidden = not is_found
  discard byId("query").setAttribute(cstring("aria-expanded"), cstring($is_found))
  if is_found: select(0)
  else: discard byId("query").removeAttribute(cstring("aria-activedescendant"))


proc setBehind(is_inert: bool) =
  ## Keep page behind search from each key and click while search is open, or give them back.
  for selector in ["main", ".bar"]: DOCUMENT.querySelector(cstring(selector)).inert = is_inert


proc storageChanged(event: JsObject) =
  ## Take index other page of browser kept, so next act here goes on from it and writes over none.
  ##   Browser gives this event to each page of same storage but one that wrote.
  ##     Cost: page that browser brings back by its button Back heard no change made meanwhile.
  ##     Next act there writes over that change.
  if event.key.isTruthy and event.key.toText != KEY_INDEX: return
  let (index, warning) = readKept()
  if warning.message.isNone: takeIndex(index)
  warn(warning)
  if not byId("palette-back").hidden.to(bool): listFound()


proc openFind(query: string) =
  ## Open panel of search on query, and list what it finds.
  OPENER_FIND = DOCUMENT.activeElement
  setBehind(is_inert = true)
  byId("query").value = cstring(query)
  byId("palette-back").hidden = false
  listFound()
  discard byId("query").focus()


proc closeFind() =
  ## Close panel of search, and give focus back to what opened it.
  if byId("palette-back").hidden.to(bool): return
  byId("palette-back").hidden = true
  setBehind(is_inert = false)
  discard OPENER_FIND.focus()


proc rowKeyPressed(event: JsObject) =
  ## Answer keys of field of search: arrows walk rows found, and Enter opens thing of row chosen.
  let
    (key, at) = ($event.key.to(cstring), selected())
    rows = rowsFound()
  if key notin ["ArrowDown", "ArrowUp", "Enter"] or at.isNone: return
  discard event.preventDefault()
  case key
  of "Enter":
    openThing(rows[at.get].getAttribute(cstring("data-name")).toText)
    discard byId("entry").focus()  # person who types name goes on to type its tags
  else: select((at.get + (if key == "ArrowDown": 1 else: rows.len - 1)) mod rows.len)


proc keyPressed(event: JsObject) =
  ## Answer keys of page: `/` opens search, and Escape closes it, else card.
  ##   Key pressed with Control, Meta or Alt belongs to browser.
  if event.ctrlKey.to(bool) or event.metaKey.to(bool) or event.altKey.to(bool): return
  let is_open = not byId("palette-back").hidden.to(bool)
  case $event.key.to(cstring)
  of "Escape": (if is_open: closeFind() else: closeCard())
  of "/":
    if is_open or event.target.isEditable: return
    discard event.preventDefault()
    openFind("")
  else: discard



#[ Load ]#

proc drawWords(language: Language) =
  ## Write message of each mark of shell in language, over what build wrote there.
  ##   Build writes `LANGUAGE_PAGE`, so only page of other words calls it, as that of drive does.
  for element in DOCUMENT.querySelectorAll(cstring("[data-word]")).toArray.to(seq[JsObject]):
    let message = parseEnum[Message](element.getAttribute(cstring("data-word")).toText)
    element.innerHTML = cstring(message.words(language).toMarkup)
  for attribute in ATTRIBUTES_WORDS:
    let mark = "data-word-" & attribute
    for element in DOCUMENT.querySelectorAll(cstring("[" & mark & "]")).toArray.to(seq[JsObject]):
      let message = parseEnum[Message](element.getAttribute(cstring(mark)).toText)
      discard element.setAttribute(cstring(attribute), cstring(message.words(language)))


proc load() =
  ## Name language and models, wire tagging part to kept index, show run server put in page or
  ##   worked example, then wire form, copy, search and keys.

  # Name language on root and on page, and models and efforts asked, from constants of code.
  DOCUMENT.documentElement.lang = cstring($LANGUAGE_PAGE)
  DOCUMENT.querySelector(cstring(".page")).lang = cstring($LANGUAGE_PAGE)
  when IS_STRETCHED: drawWords(LANGUAGE_PAGE)
  byId("note-models").innerHTML = cstring(LANGUAGE_PAGE.noteModels(MODEL_PAGE, $EFFORT_PAGE,
      LUT_MODEL_BY_SERVICE[Service.Claude], $EFFORT_DEFAULT).toMarkup)

  # Wire tagging part to index storage keeps, and warn where page cannot read text there.
  let
    (index, warning) = readKept()
    name = stored(KEY_NAME, Storage.Visit)
  let hosts = Hosts(name: byId("name"), tags: byId("tags"), entry: byId("entry"),
      problem: byId("problem"), suggested: byId("tiles"), keep: byId("keep"),
      command: byId("command"), copied: byId("copied"), card: byId("card"), terms: byId("terms"),
      found: byId("found"), notice: byId("notice"))
  initTagging(hosts, index, if name.len > 0: name else: NAME_DEFAULT, on_change = keep,
      on_find = proc(query: string) = openFind(query),
      on_open = proc(is_other: bool) =
    if is_other: clearText()
    closeFind())
  warn(warning)

  # Show run of server, else worked example, by same reader as live answer.
  let served = byId("served")
  if served.isTruthy:
    var code = 2  # Exit of run refused, where attribute reads as no number.
    try: code = parseInt(served.getAttribute(cstring("data-code")).toText)
    except ValueError: discard
    show(LANGUAGE_PAGE.toShownServed(byId("served-output").textContent.toText,
        served.textContent.toText, code))
    byId("example").hidden = true
  else:
    let text = byId("example-text").textContent.toText
    byId("text").value = cstring(text)
    show(LANGUAGE_PAGE.toShownAnswer(text, byId("example-answer").textContent.toText,
        LUT_MODEL_BY_SERVICE[Service.Claude]))
    setStatusReady()

  # Wire form, copy, search and keys.
  byId("form").listen("submit", proc(event: JsObject) = discard suggestAsked(event))
  byId("copy").listen("click", proc(event: JsObject) = discard copy())
  byId("find-open").listen("click", proc(event: JsObject) = openFind(""))
  byId("query").listen("input", proc(event: JsObject) = listFound())
  byId("query").listen("keydown", rowKeyPressed)
  WINDOW.listen("storage", storageChanged)
  byId("palette-back").listen("click", proc(event: JsObject) =
    if event.target == byId("palette-back"): closeFind())
  DOCUMENT.listen("keydown", keyPressed)


load()
