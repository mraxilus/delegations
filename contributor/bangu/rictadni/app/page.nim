## Run tag page, compiled to JavaScript: shell around tagging part, and ask for gismu.
##   Tagging part (`tagging.nim`) tags thing in front, reads word chosen and finds things.
##   This shell asks for gismu, opens menu, runs acts of menu, wires keys, and keeps index.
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
##   |----------------|------------------------------------------------------------------------|
##   | Routine        | Effect                                                                 |
##   |----------------|------------------------------------------------------------------------|
##   | `show`         | show gismu of what page shows as toggles, and its status               |
##   | `suggestAsked` | ask `sample` once for text in field, and show its answer               |
##   | `copyCommand`  | copy command of `tagger`, or show it on card where clipboard refuses   |
##   | `readReport`   | show report of last suggestion on card                                 |
##   | `openMenu`     | open menu on query, and list things and acts it finds                  |
##   | `closeMenu`    | close menu, and give focus back                                        |
##   |----------------|------------------------------------------------------------------------|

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

type  #  Define acts of menu, and warning of page.
  Act {.pure.} = enum  ## Define each act menu lists after things it finds, in order.
    Copy  ## Mark copy of command that tags thing in front.
    Report  ## Mark read of report of last suggestion.

  Warning = object  ## Define what page says of index that storage does not keep.
    message: Option[Message]  ## Hold message; `none` where storage keeps index.
    reason: string  ## Hold reason that reader of index gives, where it refuses text of storage.

const LUT_MESSAGE_BY_ACT: array[Act, Message] = [Message.MenuCopy, Message.MenuReport]
  ## Hold message that names each act in menu.

var  #  Hold what page has once: opener of its menu, its report, and its warning.
  OPENER_MENU: JsObject  ## Hold element with focus when menu opened, which takes it back.
  REPORT_PAGE = ""  ## Hold report of last suggestion; empty where page shows none for its thing.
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


proc rawOnCard(title, kind: Message; text: string): JsObject =
  ## Open card of message on text of command line, which stands there as it is; give its element.
  openCard(make("h2", "title", title.words(LANGUAGE_PAGE)), kind.words(LANGUAGE_PAGE))
  result = make("pre", "raw", text)
  discard byId("card").append(result)


proc readReport() =
  ## Show report of last suggestion on card.
  discard rawOnCard(Message.ReportTitle, Message.ReportHint, REPORT_PAGE).asReport


proc show(shown: Shown) =
  ## Show gismu of what page shows as toggles of tagging part, then its status.
  ##   Report opens on card where page kept no gismu, since it says why.
  suggest(shown.suggestions)
  REPORT_PAGE = shown.report
  setStatus(shown.status, shown.is_fail)
  if shown.is_fail: readReport()


proc clearText() =
  ## Clear what belongs to last thing alone: its text, and report of its suggestions.
  ##   Tagging part empties suggestions themselves (`openThing`).
  ##   Cost: text pasted for last thing goes, since page keeps text of no thing.
  byId("text").value = cstring("")
  REPORT_PAGE = ""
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
  ## Ask `sample` once for text in field, then show what reader keeps of answer.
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


proc copyCommand() {.async.} =
  ## Copy command of `tagger` that tags thing in front, or show it selected on card, for keyboard,
  ##   where clipboard is refused.
  let
    command = commandFront()
    copied = await clipped(cstring(command)).settled
  if copied.ok.to(bool):
    showNotice(some(Message.NoticeCopied))
    return
  let
    range = DOCUMENT.createRange()
    selection = WINDOW.getSelection()
  discard range.selectNodeContents(
    rawOnCard(Message.CommandTitle, Message.CommandHint, command).asData
  )
  discard selection.removeAllRanges()
  discard selection.addRange(range)



#[ Menu ]#

proc rowsFound(): seq[JsObject] =
  ## Read each row of thing and of act that menu lists, in order.
  byId("found").querySelectorAll(cstring(".row")).toArray.to(seq[JsObject])


proc select(at: int) =
  ## Mark row at index as chosen, each other as not, and name it in field of menu.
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
  ## Find index of row chosen; `none` where menu lists no row.
  let rows = rowsFound()
  for k in 0..<rows.len:
    if rows[k].getAttribute(cstring("aria-selected")).toText == "true": return some(k)


proc closeMenu() =
  ## Close menu, and give focus back to what opened it.
  if byId("palette-back").hidden.to(bool): return
  byId("palette-back").hidden = true
  for selector in ["main", ".bar"]: DOCUMENT.querySelector(cstring(selector)).inert = false
  discard OPENER_MENU.focus()


proc isOffered(act: Act): bool =
  ## Test act has something to act on: tag of thing in front, or report.
  case act
  of Act.Copy: commandFront().len > 0
  of Act.Report: REPORT_PAGE.len > 0


proc itemAct(act: Act): JsObject =
  ## Make row of act, which closes menu and runs act.
  ##   Menu closes first, so card that act opens takes opener of menu as its own.
  result = make("li", "row")
  discard result.setAttribute(cstring("role"), cstring("option"))
  discard result.setAttribute(cstring("data-act"), cstring($act))
  result.write(LUT_MESSAGE_BY_ACT[act].words(LANGUAGE_PAGE))
  result.listen("click", proc(event: JsObject) =
    closeMenu()
    case act
    of Act.Copy: discard copyCommand()
    of Act.Report: readReport())


proc listFound() =
  ## List things query finds, then each act whose name holds query, and choose first row.
  ##   Say in field whether menu lists any.
  ##   Fold of keys and sources stands under list while query is empty.
  let query = $byId("query").value.to(cstring)
  findShown(query)
  let sought = query.strip.toLowerAscii
  var is_first = true
  for act in Act:
    if not act.isOffered: continue
    if sought notin LUT_MESSAGE_BY_ACT[act].words(LANGUAGE_PAGE).toLowerAscii: continue
    if is_first and rowsFound().len > 0:
      let rule = make("li", "rule")
      discard rule.setAttribute(cstring("role"), cstring("presentation"))
      discard byId("found").append(rule)
    is_first = false
    discard byId("found").append(itemAct(act))
  byId("palette").className = cstring(if sought.len > 0: "palette searched" else: "palette")
  let is_found = rowsFound().len > 0
  byId("found").hidden = not is_found
  discard byId("query").setAttribute(cstring("aria-expanded"), cstring($is_found))
  if is_found: select(0)
  else: discard byId("query").removeAttribute(cstring("aria-activedescendant"))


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


proc openMenu(query: string) =
  ## Open menu on query, and list what it finds; page behind it then takes no key and no click.
  if not byId("palette-back").hidden.to(bool): return
  OPENER_MENU = DOCUMENT.activeElement
  for selector in ["main", ".bar"]: DOCUMENT.querySelector(cstring(selector)).inert = true
  byId("query").value = cstring(query)
  byId("palette-back").hidden = false
  listFound()
  discard byId("query").focus()


proc rowKeyPressed(event: JsObject) =
  ## Answer keys of field of menu: arrows walk rows, and Enter chooses row as click on it does.
  let
    (key, at) = ($event.key.to(cstring), selected())
    rows = rowsFound()
  if key notin ["ArrowDown", "ArrowUp", "Enter"] or at.isNone: return
  discard event.preventDefault()
  case key
  of "Enter":
    let is_thing = rows[at.get].hasAttribute(cstring("data-name")).to(bool)
    discard rows[at.get].click()
    if is_thing: discard byId("entry").focus()  # person who opens thing goes on to type its tags
  else: select((at.get + (if key == "ArrowDown": 1 else: rows.len - 1)) mod rows.len)


proc keyPressed(event: JsObject) =
  ## Answer keys of page: `/` and Control with `k` open menu, Escape closes it, else card, and
  ##   Control with Enter asks for gismu for text.
  ##   Meta serves as Control does, since keyboard of macOS has it there.
  ##   `/` types itself in field, since name of thing is often path; editor opens its menu there.
  ##   Each other key pressed with Control, Meta or Alt belongs to browser.
  let
    is_control = event.ctrlKey.to(bool) or event.metaKey.to(bool)
    is_open = not byId("palette-back").hidden.to(bool)
    key = $event.key.to(cstring)
  if event.altKey.to(bool): return
  if is_control and key.toLowerAscii == "k": openMenu("")
  elif is_control and key == "Enter" and not is_open:
    if not byId("suggest").disabled.to(bool): discard byId("form").requestSubmit()
  elif is_control: return
  elif key == "Escape":
    if is_open: closeMenu() else: closeCard()
    return
  elif key == "/" and not is_open and not event.target.isEditable: openMenu("")
  else: return
  discard event.preventDefault()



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
  ##   worked example, then wire form, menu and keys.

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
      card: byId("card"), blank: byId("card-blank"), terms: byId("terms"), found: byId("found"),
      notice: byId("notice"))
  initTagging(hosts, index, if name.len > 0: name else: NAME_DEFAULT, on_change = keep,
      on_find = proc(query: string) = openMenu(query),
      on_open = proc(is_other: bool) =
    if is_other: clearText()
    closeMenu())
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

  # Wire form, menu and keys.
  byId("form").listen("submit", proc(event: JsObject) = discard suggestAsked(event))
  byId("menu-open").listen("click", proc(event: JsObject) = openMenu(""))
  byId("query").listen("input", proc(event: JsObject) = listFound())
  byId("query").listen("keydown", rowKeyPressed)
  WINDOW.listen("storage", storageChanged)
  byId("palette-back").listen("click", proc(event: JsObject) =
    if event.target == byId("palette-back"): closeMenu())
  DOCUMENT.listen("keydown", keyPressed)


load()
