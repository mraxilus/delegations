## Run tag page, compiled to JavaScript: shell around tagging part, and ask for gismu.
##   Tagging part (`tagging.nim`) tags thing in front, reads word chosen and finds things.
##   This shell asks for gismu, opens menu, runs acts of menu, wires keys, and keeps index.
##   Ask `sample` of Artifact runtime, or let form post to `suggester --serve`.
##   Show what `shown.nim` reads (II.9: page holds no script but this and its parts).
##   One source serves both front ends: prompt is `toPromptAlone`, and reader `readAnswer`.
##   `suggester` builds and reads them same way.
##     Cost: page carries gismu list twice, in prompt and in reader; size read in PROVENANCE.md.
##   Samples of menu are texts that each page of lojban projects shares (#1605).
##     Text of each stands in field once person opens it, so next ask is for it.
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
##   | `openSample`   | put sample in front as thing of its name, with its text in field       |
##   | `show`         | show gismu of what page shows as toggles, and its status               |
##   | `suggestAsked` | ask `sample` once for text in field, and show its answer               |
##   | `copyCommand`  | copy command of `tagger`, or show it on card where clipboard refuses   |
##   | `readReport`   | show report of last suggestion on card                                 |
##   | `showProfile`  | show times of acts, or hide them                                       |
##   | `openMenu`     | open menu on query, and list things and acts it finds                  |
##   | `closeMenu`    | close menu, and give focus back                                        |
##   |----------------|------------------------------------------------------------------------|

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[asyncjs, jsffi, options, strutils]

import ricysoho/[samples, sidebar]
import ricysoho/samples/citri_lo_glibau
import tallier

import ../src/rictadni/[index, suggestions]
import ./[browser, changes, keeping, profile, shown, tagging, trial, words]


type  #  Define what menu offers beside things.
  Act {.pure.} = enum
    ## Define each act menu lists over things it finds, in order.
    ##   Act that changes tags stands after those that change nothing, since Enter does first one.
    Copy  ## Mark copy of command that tags thing in front.
    Report  ## Mark read of report of last suggestion.
    Undo  ## Mark step that takes last change of tags of thing in front back.
    Redo  ## Mark step that does it again.
    Profile  ## Mark panel of times shown or hidden.

  Sample = object  ## Define lojban text that person can try page on.
    name: string  ## Hold its name, which thing takes too.
    text: cstring  ## Hold its text, in form of browser, since page only passes it on.
    source: string  ## Hold who wrote it and where; empty where `ricysoho/samples` holds text.

const  #  Name place of name in storage, parts behind menu, and address of article.
  KEY_NAME = "rictadni name"
    ## Hold key storage of tab keeps name of thing in front under, while form posts.
  SELECTOR_READ = ".field, .tag, .actions button, .tile"
    ## Hold each thing of text that page can keep in place for person who reads there, in order.
  PARTS_BEHIND = ["main", ".bar", ".frames"]
    ## Hold each part of page that takes no key and no click while menu stands over it.
  ADDRESS_WIKIPEDIA = "https://jbo.wikipedia.org/w/index.php?"
    ## Hold address of lojban Wikipedia, up to query that names revision or history.

var  #  Hold what page has once: opener of menu, report, samples, count of things and warning.
  OPENER_MENU: JsObject  ## Hold element with focus when menu opened, which takes it back.
  REPORT_PAGE = ""  ## Hold report of last suggestion; empty where page shows none for its thing.
  SAMPLES_PAGE: seq[Sample]  ## Hold each sample of menu, in order.
  VISITS_PAGE = 0
    ## Count times that page reset ask, so answer to ask before is told apart.
  WARNING_PAGE: Warning  ## Hold warning page shows.

proc called(function: JsObject, prompt: cstring, options: JsObject): JsObject {.importjs:
    "#(#, #)".}
  ## Apply function of runtime to prompt and options.

proc parsed(text: JsObject): JsObject {.importjs: "JSON.parse(#)".}
  ## Read JSON.

proc isEditable(element: JsObject): bool {.importjs:
    "((e) => !!e && !!e.closest('input, textarea, [contenteditable=\"true\"]'))(#)".}
  ## Test element takes typing, so key there types rather than acts.

proc isUndoing(element: JsObject): bool {.importjs:
    "((e) => !!e && (!!e.closest('textarea') || !!e.closest('input') && e.value !== ''))(#)".}
  ## Test element is field whose undo browser does by itself: text area, or field that holds text.
  ##   Text area counts while empty too, since person who cleared it wants text back.



#[ Rendering ]#

proc setStatus(text: string, is_fail: bool) =
  ## Show status beside button, as failure or not.
  byId("status").write(text)
  byId("status").className = cstring(if is_fail: "status bad" else: "status")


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


proc readReport(is_asked: bool) =
  ## Show report of last suggestion on card, as person asked from menu, or as page does by itself.
  discard openRaw(Message.ReportTitle, Message.ReportHint, proc(): string = REPORT_PAGE, is_asked)


proc show(shown: Shown) =
  ## Show gismu of what page shows as toggles of tagging part, then its status.
  ##   Report opens on card where page kept no gismu, since it says why.
  suggest(shown.suggestions)
  REPORT_PAGE = shown.report
  setStatus(shown.status, shown.is_fail)
  closeStale()
  if shown.is_fail: readReport(is_asked = false)


proc resetAsk() =
  ## Put ask back as it stood before person gave text: field empty, no report, and status ready.
  ##   Tagging part empties suggestions themselves (`openThing`).
  ##   Answer that is still to come goes unread, so person can ask for new text at once.
  ##   Cost: text pasted for last thing goes, since page keeps text of no thing.
  field("text").input.value = cstring("")
  field("text").accept
  REPORT_PAGE = ""
  inc VISITS_PAGE
  byId("suggest").disabled = false
  closeStale()
  byId("example").hidden = true
  setStatusReady()



#[ Actions ]#

proc suggestAsked(event: JsObject) {.async.} =
  ## Ask `sample` once for text in field, then show what reader keeps of answer.
  ##   Field with no text says so under itself, and nothing goes out.
  ##   Button is off before first wait, so key that repeats asks once.
  ##   Without runtime, form posts to server of `suggester --serve` instead.
  ##     Page then loads again, so tab keeps name of thing whose text was asked about.
  ##   Answer and refusal go unread once page reset ask, since `Keep all` would then tag thing in
  ##       front by text of other one.
  ##     Cost: person paid for such answer.
  let text = $field("text").input.value.to(cstring)
  if text.strip.len == 0:
    discard event.preventDefault()
    field("text").refuse(Message.ProblemText.words(LANGUAGE_PAGE))
    return
  if not WINDOW.claude.isTruthy:
    discard store(KEY_NAME, cstring(TAGGING_PAGE.name), Storage.Visit)
    return
  discard event.preventDefault()
  byId("suggest").disabled = true
  let
    visit = VISITS_PAGE
    used =
      if WINDOW.claude.use.isTruthy: await WINDOW.claude.use(cstring("sample")).settled
      else: JsObject(nil)
  if visit != VISITS_PAGE: return
  if used.isNil or not used.ok.to(bool) or not used.value.isTruthy:
    byId("suggest").disabled = false
    setStatus(Message.StatusRuntimeNone.words(LANGUAGE_PAGE), is_fail = true)
    return
  setStatus(Message.StatusAsking.words(LANGUAGE_PAGE), is_fail = false)
  let options = newJsObject()
  options.model = cstring(MODEL_PAGE)
  options.modelTier = cstring(TIER_PAGE)
  options.effort = cstring($EFFORT_PAGE)
  var prompt: cstring
  timed(Work.Ask, proc() =
    TALLY_PAGE.stage(Work.Subcommand): prompt = cstring(text.toPassage.toPromptAlone))
  let
    wait = beginWait()
    answered = await used.value.called(prompt, options).settled
  endWait(wait)
  if visit != VISITS_PAGE: return
  byId("suggest").disabled = false
  if answered.ok.to(bool):
    timed(Work.Answer, proc() =
      let shown = TALLY_PAGE.stage(Work.Subcommand):
        LANGUAGE_PAGE.toShownAnswer(text, answered.value.text.toText,
            answered.value.modelApplied.toText)
      show(shown)
      byId("example").hidden = true)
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
  discard range.selectNodeContents(openRaw(Message.CommandTitle, Message.CommandHint,
      proc(): string = commandFront(), is_asked = true))
  discard selection.removeAllRanges()
  discard selection.addRange(range)



proc placeRead(): JsObject =
  ## Find what person reads in text: what opened card, else first thing under bar; nil where none.
  ##   Card opened from menu has button of bar as its opener.
  ##   Opener of older card can be gone, or above window once person read on.
  ##   Style says how far bar reaches beside sidebar, where that of small window has two rows.
  let (text, opener) = (DOCUMENT.querySelector(cstring(".text")), TAGGING_PAGE.opener)
  if opener.isTruthy and text.contains(opener).to(bool) and opener.topDrawn >= 0: return opener
  let depth = WINDOW.getComputedStyle(DOCUMENT.documentElement).scrollPaddingTop
  for element in text.querySelectorAll(cstring(SELECTOR_READ)).toArray.to(seq[JsObject]):
    if element.topDrawn >= WINDOW.parseFloat(depth).to(float): return element


proc placeSide() =
  ## Open sidebar where card shows, and close it where none does.
  ##   What person reads stays where it stands in window, as far as page can scroll.
  ##   Line that says what click on gismu does goes with first card, as that of editor does.
  let
    page = DOCUMENT.querySelector(cstring(".page"))
    is_shown = not byId("card").hidden.to(bool)
    place = placeRead()
  page.toggleSide(is_shown, place = place)
  if is_shown: discard page.classList.add(cstring("met"))
  if not place.isNil: place.holdAt(place.topDrawn)


proc showProfile() =
  ## Show panel of times, or hide it; its table of sizes stands empty until person tries them.
  toggleProfile()
  if byId("profile-sizes").firstChild.isNull: drawSizes()



#[ Samples ]#

proc samplesOffered(): seq[Sample] =
  ## List each sample: those of `ricysoho/samples`, then each work that build put in page.
  ##   Build finds work only where person fetched it (`tools/page.nim`).
  for (name, text) in SAMPLES: result.add Sample(name: name, text: cstring(text))
  for work in parsed(byId("works").textContent).to(seq[JsObject]):
    result.add Sample(name: work.name.toText, text: work.text.to(cstring),
        source: work.source.toText)


proc openSample(sample: Sample) =
  ## Put sample in front as thing of its name, with its text in field, and close menu.
  ##   Sample can stand in front already, over text that person typed there.
  ##     So gismu, report and answer still to come of that text go here, as `openThing` clears
  ##         those of other thing alone.
  openThing(sample.name)
  suggest([])
  resetAsk()
  byId("text").value = sample.text


proc wired(element: JsObject, sample: Sample): JsObject =
  ## Open sample at click on element, i.e. on its chip or on its row.
  ##   Each is made in its own call, since handlers made in one loop share its variables.
  discard element.setAttribute(cstring("data-sample"), cstring(sample.name))
  element.listen("click", proc(event: JsObject) =
    timed(Work.Find, event, proc() = openSample(sample)))
  element


proc drawSamples() =
  ## Make chip of each sample in menu, and name source of article and of each work.
  ##   Licence of article asks for its name, its authors, its licence and what changed.
  for sample in SAMPLES_PAGE:
    let chip = make("button", "chip", sample.name).asLojban.wired(sample)
    chip.`type` = cstring("button")
    discard byId("samples").append(chip)
    if sample.source.len == 0: continue
    let note = make("p", "credit")
    note.write(LANGUAGE_PAGE.noteWork(sample.name, sample.source))
    discard byId("note-works").append(note)
  byId("note-article").write(LANGUAGE_PAGE.noteArticle(TITLE_ARTICLE))
  byId("article-revision").write(LANGUAGE_PAGE.noteRevision(REVISION_ARTICLE))
  byId("article-revision").href = cstring(ADDRESS_WIKIPEDIA & "oldid=" & $REVISION_ARTICLE)
  byId("article-history").href =
    cstring(ADDRESS_WIKIPEDIA & "curid=" & $PAGE_ARTICLE & "&action=history")



#[ Menu ]#

func toIndex(id: string): int = id.split('-')[1].parseInt
  ## Read index of row out of its id, which `listFound` gives.


proc countRows(): int =
  ## Count rows of acts, of samples and of things that menu lists, from index of last one.
  ##   List ends in row wherever it holds any (`findShown`), so no key walks rows in browser either.
  let last = byId("found").lastElementChild
  if last.isTruthy: last.id.toText.toIndex + 1 else: 0


proc rowAt(at: int): JsObject = byId("found-" & $at)
  ## Find row at index, by id that `listFound` gave it.


proc mark(row: JsObject, is_chosen: bool) =
  ## Mark row as chosen, or as not.
  discard row.setAttribute(cstring("aria-selected"), cstring($is_chosen))


proc selected(): Option[int] =
  ## Read index of row chosen out of its id, which field of menu names; `none` where it names none.
  let id = byId("query").getAttribute(cstring("aria-activedescendant")).toText
  if id.len > 0: result = some(id.toIndex)


proc select(at: int) =
  ## Mark row at index as chosen, last one as not, and name it in field of menu.
  ##   Only these two rows change, so arrow key runs same script however many things menu lists.
  ##   Focus stays in field, so screen reader learns row from that name alone.
  let (last, row) = (selected(), rowAt(at))
  if last.isSome: rowAt(last.get).mark(is_chosen = false)
  row.mark(is_chosen = true)
  discard byId("query").setAttribute(cstring("aria-activedescendant"), row.id)
  let options = newJsObject()
  options.`block` = cstring("nearest")  # list moves only where row is out of sight
  discard row.scrollIntoView(options)


proc closeMenu() =
  ## Close menu, and give focus back to what opened it.
  if byId("palette-back").hidden.to(bool): return
  byId("palette-back").hidden = true
  for selector in PARTS_BEHIND: DOCUMENT.querySelector(cstring(selector)).inert = false
  discard OPENER_MENU.focus()


proc isOffered(act: Act): bool =
  ## Test act has something to act on: tag of thing in front, or report.
  case act
  of Act.Undo: Direction.Back.isTurnable
  of Act.Redo: Direction.Again.isTurnable
  of Act.Copy: commandFront().len > 0
  of Act.Report: REPORT_PAGE.len > 0
  of Act.Profile: true


proc message(act: Act): Message =
  ## Name act in menu; act of panel says what it does now.
  case act
  of Act.Undo: Message.MenuUndo
  of Act.Redo: Message.MenuRedo
  of Act.Copy: Message.MenuCopy
  of Act.Report: Message.MenuReport
  of Act.Profile:
    if byId("profile").hidden.to(bool): Message.MenuProfile else: Message.MenuProfileHide


proc itemAct(act: Act): JsObject =
  ## Make row of act, which closes menu and runs act.
  ##   Menu closes first, so card that act opens takes opener of menu as its own.
  result = make("li", "row")
  discard result.setAttribute(cstring("role"), cstring("option"))
  discard result.setAttribute(cstring("data-act"), cstring($act))
  result.write(act.message.words(LANGUAGE_PAGE))
  result.listen("click", proc(event: JsObject) =
    closeMenu()
    case act
    of Act.Undo: turnChange(Direction.Back)
    of Act.Redo: turnChange(Direction.Again)
    of Act.Copy: discard copyCommand()
    of Act.Report: readReport(is_asked = true)
    of Act.Profile: showProfile())


proc itemSample(sample: Sample): JsObject =
  ## Make row of sample that query finds, which opens it as its chip does.
  result = make("li", "row").wired(sample)
  discard result.setAttribute(cstring("role"), cstring("option"))
  discard result.append(make("span", "", sample.name).asLojban,
      make("span", "kind", Message.MenuSample.words(LANGUAGE_PAGE)))


proc listFound() =
  ## List each act whose name holds query, each sample whose name does, then things query finds;
  ##   choose first thing, else first row.
  ##   Empty query lists no sample, since chip of each stands over list then.
  ##   Say in field whether menu lists any.
  ##   Fold of keys and sources stands under list while query is empty.
  let
    query = $byId("query").value.to(cstring)
    sought = query.strip.toLowerAscii
  var offered: seq[JsObject]
  for act in Act:
    let is_named = sought.len == 0 or sought in act.message.words(LANGUAGE_PAGE).toLowerAscii
    if is_named and act.isOffered:  # Name first, since it costs less than reading tags does.
      offered.add itemAct(act)
  for sample in SAMPLES_PAGE:
    if sought.len > 0 and sought in sample.name.toLowerAscii: offered.add itemSample(sample)
  findShown(query, offered)
  byId("palette").className = cstring(if sought.len > 0: "palette searched" else: "palette")

  # Give each row its id, and choose one of them; last list named row that is gone.
  let
    rows = byId("found").querySelectorAll(cstring(".row")).toArray.to(seq[JsObject])
    is_found = rows.len > 0
  for k in 0..<rows.len:
    rows[k].id = cstring("found-" & $k)
    rows[k].mark(is_chosen = false)
  byId("found").hidden = not is_found
  discard byId("query").setAttribute(cstring("aria-expanded"), cstring($is_found))
  discard byId("query").removeAttribute(cstring("aria-activedescendant"))
  if is_found: select(if rows.len > offered.len: offered.len else: 0)


proc take(index: Index, warning: Warning) =
  ## Take index that other page of browser kept, or say why page cannot read it.
  if warning.message.isNone: takeIndex(index)
  warn(warning)


proc takeOther() =
  ## Take index that other page kept with no event heard here, so act goes on from it.
  let other = readOther()
  if other.isSome: take(other.get.index, other.get.warning)


proc storageChanged(event: JsObject) =
  ## Take index other page of browser kept, so page shows it at once.
  ##   Browser gives this event to each page of same storage but one that wrote.
  ##     Page that browser brings back by its button Back heard none, and takes it at next act.
  if event.key.isTruthy and event.key.toText != KEY_INDEX: return
  let (index, warning) = readKept()
  take(index, warning)
  if not byId("palette-back").hidden.to(bool): listFound()


proc openMenu(query: string) =
  ## Open menu on query, and list what it finds; page behind it then takes no key and no click.
  if not byId("palette-back").hidden.to(bool): return
  OPENER_MENU = DOCUMENT.activeElement
  for selector in PARTS_BEHIND: DOCUMENT.querySelector(cstring(selector)).inert = true
  byId("query").value = cstring(query)
  byId("palette-back").hidden = false
  listFound()
  discard byId("query").focus()


proc rowKeyPressed(event: JsObject) =
  ## Answer keys of field of menu: arrows walk rows, and Enter chooses row as click on it does.
  let (key, at) = ($event.key.to(cstring), selected())
  if key notin ["ArrowDown", "ArrowUp", "Enter"] or at.isNone or event.isControlled: return
  discard event.preventDefault()
  case key
  of "Enter":
    let
      row = rowAt(at.get)
      is_thing = row.hasAttribute(cstring("data-name")).to(bool)
    discard row.click()
    if is_thing: discard byId("entry").focus()  # person who opens thing goes on to type its tags
  else:
    let count = countRows()
    select((at.get + (if key == "ArrowDown": 1 else: count - 1)) mod count)


proc keyPressed(event: JsObject) =
  ## Answer keys of page: `/` and Control with `k` open menu, Alt with `p` shows times or hides
  ##   them, and Control with Enter asks for gismu for text.
  ##   Control with `z` takes last change of tags back, and with Shift, or with `y`, does it again.
  ##     Text area and field that holds text keep undo of browser (`isUndoing`).
  ##     Key that stays down takes one step, so it never goes on from letters of field to tags.
  ##     Elsewhere browser never gets key, also where page has no step to take.
  ##       Chromium would take back letters of other field, as name, and so open other thing.
  ##     Cost: person who emptied field of tags by hand brings back no word there.
  ##   Escape closes menu, else card, else panel of times; panel goes first where it holds focus.
  ##   `/` types itself in field, since name of thing is often path; editor opens its menu there.
  ##   Each other key pressed with Control, Meta or Alt belongs to browser.
  ##   Alt can write other letter for `p`, so that key goes by its place on keyboard.
  let
    is_control = event.isControlled
    is_open = not byId("palette-back").hidden.to(bool)
    is_shift = event.shiftKey.to(bool)
    key = $event.key.to(cstring)
    letter = key.toLowerAscii  # Shift and lock of capitals give large one.
  if event.altKey.to(bool):
    if is_control or $event.code.to(cstring) != "KeyP": return
    showProfile()
  elif is_control and letter == "k":
    timed(Work.Menu, event, proc() = openMenu(""))
  elif is_control and key == "Enter" and not is_open:
    if not byId("suggest").disabled.to(bool): discard byId("form").requestSubmit()
  elif is_control and (letter == "z" or (letter == "y" and not is_shift)):
    let direction = if letter == "z" and not is_shift: Direction.Back else: Direction.Again
    if is_open or event.target.isUndoing: return
    if not event.repeat.to(bool) and direction.isTurnable:
      timed(Work.Tag, event, proc() = turnChange(direction))
  elif is_control: return
  elif key == "Escape":
    let panel = byId("profile")
    if is_open: closeMenu()
    elif panel.hidden.to(bool): closeCard()
    elif byId("card").hidden.to(bool) or panel.contains(DOCUMENT.activeElement).to(bool):
      showProfile()
    else: closeCard()
    return
  elif key == "/" and not is_open and not event.target.isEditable:
    timed(Work.Menu, event, proc() = openMenu(""))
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
  ##   worked example, then offer samples, wire form, menu and keys, and load faces of font.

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
  let hosts = Hosts(name: field("name"), tags: byId("tags"), entry: field("entry"),
      suggested: byId("tiles"), keep: byId("keep"), card: byId("card"), terms: byId("terms"),
      found: byId("found"), notice: byId("notice"))
  initTagging(hosts, index, if name.len > 0: name else: NAME_DEFAULT,
      on_act = takeOther, on_card = placeSide, on_change = proc(index: Index) = warn(index.keep),
      on_find = proc(query: string) = openMenu(query),
      on_open = proc(is_other: bool) =
    if is_other: resetAsk()
    closeMenu())
  warn(warning)
  byId("side").fitSide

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

  # Offer samples, and wire form, menu and keys.
  SAMPLES_PAGE = samplesOffered()
  drawSamples()
  byId("form").listen("submit", proc(event: JsObject) = discard suggestAsked(event))
  byId("text").listen("input", proc(event: JsObject) = field("text").accept)
  byId("menu-open").listen("click", proc(event: JsObject) =
    timed(Work.Menu, event, proc() = openMenu("")))
  byId("query").listen("input", proc(event: JsObject) =
    timed(Work.Find, event, proc() = listFound()))
  byId("profile-try").listen("click", proc(event: JsObject) =
    discard trySizes(byId("example-text").textContent.toText,
        byId("example-answer").textContent.toText))
  byId("query").listen("keydown", rowKeyPressed)
  WINDOW.listen("storage", storageChanged)
  byId("palette-back").listen("click", proc(event: JsObject) =
    if event.target == byId("palette-back"): closeMenu())
  DOCUMENT.listen("keydown", keyPressed)
  focusPressed()
  discard loadFaces()


load()
