## Run tag page, compiled to JavaScript: shell around tagging part, and ask for gismu.
##   Tagging part (`tagging.nim`) tags thing in front, reads word chosen and finds things.
##   This shell asks for gismu, opens menu, runs acts of menu, wires keys, and keeps index.
##   Menu, line that person types there and key each name act of one table (`settings.nim`).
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
##   | `perform`      | do act that menu, line or key names, with words after it               |
##   | `applySettings`| show settings as text of person gives them now                         |
##   | `openMenu`     | open menu on query, and list things and acts it finds                  |
##   | `closeMenu`    | close menu, and give focus back                                        |
##   |----------------|------------------------------------------------------------------------|

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[asyncjs, jsffi, options, sequtils, strutils]

import ricysoho/[samples, sidebar]
import ricysoho/samples/citri_lo_glibau
import tallier

import ../src/rictadni/[english, index, suggestions]
import ./[
  asides, board_page, boards, browser, changes, chords, hearing, keeping, lines, profile, settings,
  settings_page, shown, tagging, trial, voice_page, words,
]


type Sample = object  ## Define lojban text that person can try page on.
  name: string  ## Hold its name, which thing takes too.
  text: cstring  ## Hold its text, in form of browser, since page only passes it on.
  source: string  ## Hold who wrote it and where; empty where `ricysoho/samples` holds text.

const  #  List acts of menu, and name key of storage, parts behind menu and address of article.
  ACTIONS_LISTED = @[Action.Copy, Action.Report, Action.Lines, Action.Times, Action.Change]
    ## List acts that menu shows before any query, in order.
  ACTIONS_FOUND = @[
    Action.Ask, Action.KeepAll, Action.Listen, Action.Clear, Action.Restore, Action.Sizes,
  ]
    ## List acts that it shows once query names them, since page has button for each.
  LUT_MESSAGE_BY_STEP: array[Direction, Message] = [
    Direction.Back: Message.MenuUndo, Direction.Again: Message.MenuRedo,
  ]
    ## Hold message that names step through changes of tags in menu.
    ##   Steps stand after acts that change nothing, since Enter does first row that query finds.
  LUT_SIGNAL_BY_STEP: array[Direction, Signal] = [
    Direction.Back: Signal.Undo, Direction.Again: Signal.Redo,
  ]
    ## Hold word of `tailor` that line, key and file of settings say for step.
    ##   Table holds no act of that name, since module reads those words by itself.
  LAYERS = ["#palette", "#card", ".page"]
    ## Hold parts of page whose buttons voice names, as they stand over each other.
  ACTIONS_OVER = {Action.Listen, Action.Menu, Action.Times, Action.Lines, Action.Find}
    ## Hold acts that key runs while menu stands open; each other one waits, as page behind does.
  KEY_NAME = "rictadni name"
    ## Hold key storage of tab keeps name of thing in front under, while form posts.
  SELECTOR_READ = ".field, .tag, .actions button, .tile"
    ## Hold each thing of text that page can keep in place for person who reads there, in order.
  PARTS_BEHIND = ["main", ".bar", ".frames"]
    ## Hold each part of page that takes no key and no click while menu stands over it.
  PARTS_OVER = ["#palette-back", "#heard"]
    ## Hold each part that stands over those, and that board of letters covers too.
  SELECTOR_STOPS = "a[href], button, input, textarea, summary"
    ## Hold each control that walk stops on; rows of menu are none, and come beside them.
  ADDRESS_WIKIPEDIA = "https://jbo.wikipedia.org/w/index.php?"
    ## Hold address of lojban Wikipedia, up to query that names revision or history.

var  #  Hold what page has once: opener of menu, report, samples, count of things and warning.
  CHOICES_ASKED: seq[JsObject]
    ## Hold buttons of question that page asked last, which next line that person says can answer.
  OPENER_MENU: JsObject  ## Hold element with focus when menu opened, which takes it back.
  IS_WRITING = false  ## Tell whether each line that person says goes into text.
  REPORT_PAGE = ""  ## Hold report of last suggestion; empty where page shows none for its thing.
  SAMPLES_PAGE: seq[Sample]  ## Hold each sample of menu, in order.
  VISITS_PAGE = 0
    ## Count times that page reset ask, so answer to ask before is told apart.
  WALKED: tuple[control: JsObject, at: int]
    ## Hold control that walk stood on last, and its place, since act can take control away.
  WARNING_PAGE: Warning  ## Hold warning page shows.
  WRITTEN_BEFORE: Asides  ## Hold each text of field that act, voice or other thing took place of.

proc called(function: JsObject, prompt: cstring, options: JsObject): JsObject {.importjs:
    "#(#, #)".}
  ## Apply function of runtime to prompt and options.

proc parsed(text: JsObject): JsObject {.importjs: "JSON.parse(#)".}
  ## Read JSON.

proc isEditable(element: JsObject): bool {.importjs:
    "((e) => !!e && !!e.closest('input, textarea, [contenteditable=\"true\"]'))(#)".}
  ## Test element takes typing, so key there types rather than acts.

proc isDrawn(element: JsObject): bool {.importjs: "(#.getClientRects().length > 0)".}
  ## Test element takes room on page, so person can see it.

proc isPressed(): bool {.importjs: "(navigator.userActivation?.isActive ?? true)".}
  ## Test person pressed key or mouse just now; browser that cannot tell says so.

proc wordsShown(element: JsObject): cstring {.importjs:
    "((e) => { const it = e.cloneNode(true); " &
        "for (const mark of it.querySelectorAll('[aria-hidden=true], .chance, kbd')) " &
        "mark.remove(); " &
        "return it.textContent; })(#)".}
  ## Read words that element shows, with no key and no number beside them.

proc precedes(a, b: JsObject): bool {.importjs: "(!!(#.compareDocumentPosition(#) & 4))".}
  ## Test first element stands before second one on page, and not around it.

proc isControl(element: JsObject): bool {.importjs:
    "(#.closest('a, button, summary') !== null)".}
  ## Test element is button or link, or stands in one, so Enter and Space work it.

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
  ##     It waits in menu while person writes on card, whose field it would take away.
  suggest(shown.suggestions)
  REPORT_PAGE = shown.report
  setStatus(shown.status, shown.is_fail)
  closeStale()
  let is_writing = isBoardOpen() or
      (DOCUMENT.activeElement.isEditable and byId("card").contains(DOCUMENT.activeElement).to(bool))
  if shown.is_fail and not is_writing: readReport(is_asked = false)


proc resetAsk() =
  ## Put ask back as it stood before person gave text: field empty, no report, and status ready.
  ##   Tagging part empties suggestions themselves (`openThing`).
  ##   Answer that is still to come goes unread, so person can ask for new text at once.
  ##   Cost: text pasted for last thing goes, since page keeps text of no thing; `restore` has it.
  WRITTEN_BEFORE.setAside(field("text").input.value.toText, next = "")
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
    showNotice(some(
      if hasGlossFront(): Message.NoticeCopiedBare else: Message.NoticeCopied
    ))
    return
  let
    range = DOCUMENT.createRange()
    selection = WINDOW.getSelection()
  discard range.selectNodeContents(openRaw(Message.CommandTitle, Message.CommandHint,
      proc(): string = commandFront(), is_asked = true))
  discard selection.removeAllRanges()
  discard selection.addRange(range)


proc chordsNamed(name: string): seq[string] =
  ## List keys that call act, or step through changes of tags, by name that file gives it.
  for signal in LUT_SIGNAL_BY_STEP:
    if name == $signal: return chords(signal)
  chords(parseEnum[Action](name))


proc nameKeys() =
  ## Name keys that text of settings gives, wherever page names act with its key.
  ##   Element that names them already is left alone, so page of new person writes none.
  for element in DOCUMENT.querySelectorAll(cstring("[data-key]")).toArray.to(seq[JsObject]):
    var keys = element.getAttribute(cstring("data-key")).toText.chordsNamed
    if element.hasAttribute(cstring("data-key-first")).to(bool) and keys.len > 1: keys.setLen 1
    if element.textContent.toText.splitWhitespace == keys.mapIt(it.toShown): continue
    discard element.replaceChildren()
    for key in keys:
      if key != keys[0]: discard element.append(textNode(cstring(" ")))
      discard element.append(make("kbd", "", key.toShown).asData)
  for element in DOCUMENT.querySelectorAll(cstring("[data-shortcut]")).toArray.to(seq[JsObject]):
    let keys = element.getAttribute(cstring("data-shortcut")).toText.chordsNamed
    discard element.setAttribute(cstring("aria-keyshortcuts"),
        cstring(keys.mapIt(it.toShortcut).join(" ")))


proc placeRead(): JsObject =
  ## Find what person reads in text: what opened card, else first thing under bar; nil where none.
  ##   Line that asks for name of thing goes first where it is in view.
  ##     Gismu pressed brought it there, and it would leave window as text wraps beside card.
  ##   Card opened from menu has button of bar as its opener.
  ##   Opener of older card can be gone, or above window once person read on.
  ##   Style says how far bar reaches beside sidebar, where that of small window has two rows.
  let
    (text, opener) = (DOCUMENT.querySelector(cstring(".text")), TAGGING_PAGE.opener)
    asked = field("name").problem
  if not asked.hidden.to(bool) and asked.topDrawn >= 0 and
      asked.topDrawn < WINDOW.innerHeight.to(float): return asked
  if opener.isTruthy and text.contains(opener).to(bool) and opener.topDrawn >= 0: return opener
  let depth = WINDOW.getComputedStyle(DOCUMENT.documentElement).scrollPaddingTop
  for element in text.querySelectorAll(cstring(SELECTOR_READ)).toArray.to(seq[JsObject]):
    if element.topDrawn >= WINDOW.parseFloat(depth).to(float): return element


proc placeSide() =
  ## Open sidebar where card shows, and close it where none does, as setting `lines` asks.
  ##   What person reads stays where it stands in window, as far as page can scroll.
  ##   Line that says what click on gismu does goes with first card, as that of editor does.
  let
    page = DOCUMENT.querySelector(cstring(".page"))
    is_shown = not byId("card").hidden.to(bool)
    place = placeRead()
  page.toggleSide(is_shown, is_behind = CHOSEN.isBehind, place = place)


proc measureBar() {.async.} =
  ## Start measure of bar by sidebar once browser painted page, so page scrolls nothing behind it.
  ##   Sidebar starts that with its first request, and notice can fill bar of phone before any card.
  await nextFrame()
  placeSide()


proc message(action: Action): Message =
  ## Name act in menu; that of setting with two values says what it does now.
  case action
  of Action.Lines: (if CHOSEN.isBehind: Message.MenuWrap else: Message.MenuBehind)
  of Action.Listen: (if isListening(): Message.VoiceStop else: Message.VoiceStart)
  of Action.Times: (if CHOSEN.isOn(action): Message.MenuProfileHide else: Message.MenuProfile)
  else: LUT_MESSAGE_BY_ACTION[action]


proc nameRows() =
  ## Say in each row of setting in open menu what its click does now; choice of row stays.
  if byId("palette-back").hidden.to(bool): return
  for action in ACTIONS_LISTED:
    if not action.described.has_value: continue
    let name = byId("found").querySelector(cstring(".row[data-act=\"" & $action & "\"] span"))
    if not name.isNull: name.write(action.message.words(LANGUAGE_PAGE))


proc applySettings(before: Chosen; is_rekeyed: bool) =
  ## Show panel of times, or hide it, and let text wrap or run on, where settings changed that;
  ##   name keys that text gives, where they changed.
  ##   Table of sizes stands empty until person tries them.
  if CHOSEN.isOn(Action.Times) != before.isOn(Action.Times):
    toggleProfile()
    if byId("profile-sizes").firstChild.isNull: drawSizes()
  if CHOSEN.isBehind != before.isBehind: placeSide()
  nameRows()
  if is_rekeyed: nameKeys()


proc flipTimes() = discard change(Action.Times, initThing(FLIP))
  ## Show panel of times, or hide it, as setting that next visit takes too.



#[ Samples ]#

proc samplesOffered(): seq[Sample] =
  ## List each sample: those of `ricysoho/samples`, then each work that build put in page.
  ##   Build finds work only where person fetched it (`tools/page.nim`).
  for (name, text) in SAMPLES: result.add Sample(name: name, text: cstring(text))
  for work in parsed(byId("works").textContent).to(seq[JsObject]):
    result.add Sample(name: work.name.toText, text: work.text.to(cstring),
        source: work.source.toText)


proc replaceWritten(text: string) =
  ## Put text into field in place of that of person, which act `restore` then brings back.
  let
    field = field("text")
    written = field.input.value.toText
  if written == text: return
  WRITTEN_BEFORE.setAside(written, next = text)
  field.input.value = cstring(text)
  field.accept


proc restoreWritten() =
  ## Bring last text back into field, where that of now goes behind each other one.
  let field = field("text")
  field.input.value = cstring(WRITTEN_BEFORE.takeBack(field.input.value.toText))
  field.accept


proc addWritten(words: string) =
  ## Add words to text in field, after space; text before them comes back by act `restore`.
  let
    written = field("text").input.value.toText
    is_apart = written.len == 0 or written[^1] in Whitespace
  replaceWritten(written & (if is_apart: "" else: " ") & words)


proc samplesNamed(words: string): seq[Sample] =
  ## List each sample whose name holds words, in order of menu; line and key name one alike.
  SAMPLES_PAGE.filterIt(words.toLowerAscii in it.name.toLowerAscii)


proc openSample(sample: Sample) =
  ## Put sample in front as thing of its name, with its text in field, and close menu.
  ##   Sample can stand in front already, over text that person typed there.
  ##     So gismu, report and answer still to come of that text go here, as `openThing` clears
  ##         those of other thing alone.
  openThing(sample.name)
  suggest([])
  resetAsk()
  replaceWritten($sample.text)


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

# Declare menu before acts of its rows, since act can list menu again.
proc openMenu(query: string)
  ## Open menu on query, and list what it finds; page behind it then takes no key and no click.
proc searchMenu(query: string)
  ## Put query in field of menu, which opens where it is closed, and list what it finds.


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


proc unselect() =
  ## Mark no row as chosen, so walk stands on field of menu itself.
  let last = selected()
  if last.isSome: rowAt(last.get).mark(is_chosen = false)
  discard byId("query").removeAttribute(cstring("aria-activedescendant"))


proc closeMenu() =
  ## Close menu, and give focus back to what opened it.
  if byId("palette-back").hidden.to(bool): return
  byId("palette-back").hidden = true
  for selector in PARTS_BEHIND: DOCUMENT.querySelector(cstring(selector)).inert = false
  discard OPENER_MENU.focus()


proc isOffered(action: Action): bool =
  ## Test act has something to act on: tag of thing in front, report, gismu suggested, or text.
  case action
  of Action.Ask: not byId("suggest").disabled.to(bool)
  of Action.Clear: byId("text").value.to(cstring).len > 0
  of Action.Copy: commandFront().len > 0
  of Action.KeepAll: isKeeping()
  of Action.Listen: isHearing()
  of Action.Report: REPORT_PAGE.len > 0
  of Action.Restore: WRITTEN_BEFORE.len > 0
  else: true


proc isNamed(message: Message, sought: string): bool =
  ## Test name of act in menu holds query, which is in small letters; empty one finds each act.
  ##   Ask this before whether act is possible, since reading tags for that costs more.
  sought.len == 0 or sought in message.words(LANGUAGE_PAGE).toLowerAscii


proc perform(action: Action; given: openArray[Parameter]; event: JsObject) =
  ## Do act that menu or key names, with what it gives after name.
  ##   Act that lacks means does nothing.
  if not action.isOffered: return
  let words = if given.len > 0 and given[0].kind == Kind.Text: given[0].text else: ""
  if action.described.has_value:
    let keeping = change(action, given[0])
    if keeping == Keeping.Lost: showNotice(some(Message.NoticeLost))
    elif keeping == Keeping.Kept and action in ACTIONS_COMMAND:
      showNotice(some(Message.NoticeSetting))
    return
  case action
  of Action.Ask: discard byId("form").requestSubmit()
  of Action.Change: openSettings()
  of Action.Clear: replaceWritten("")
  of Action.Copy: discard copyCommand()
  of Action.Find: timed(Work.Find, event, proc() = searchMenu($action & " " & words))
  of Action.KeepAll: timed(Work.Tag, event, proc() = keepSuggested())
  of Action.Listen: turnVoice()
  of Action.Menu: timed(Work.Menu, event, proc() = openMenu(""))
  of Action.Open: timed(Work.Find, event, proc() = openThing(words))
  of Action.Read: timed(Work.Read, event, proc() = read(words.strip))
  of Action.Report: readReport(is_asked = true)
  of Action.Restore: restoreWritten()
  of Action.Sample:
    let samples = samplesNamed(words)
    timed(Work.Find, event, proc() =
      if samples.len > 0: openSample(samples[0]) else: searchMenu($action & " " & words))
  of Action.Sizes:
    if not CHOSEN.isOn(Action.Times): flipTimes()
    discard byId("profile-try").click()
  of Action.Tag: timed(Work.Tag, event, proc() = tagTyped(words.splitWhitespace))
  of Action.Untag: timed(Work.Tag, event, proc() = untagWith(words.splitWhitespace))
  of Action.Write: addWritten(words)
  else: discard


proc doListed(action: Action, event: JsObject) =
  ## Do act that takes nothing, or flip setting, as its row in menu does.
  ##   Menu closes first, so card that act opens takes opener of menu as its own.
  closeMenu()
  perform(action, (if action.described.has_value: @[initThing(FLIP)] else: @[]), event)


proc step(direction: Direction, event: JsObject) =
  ## Take step through changes of tags, as its row in menu does, which closes first.
  closeMenu()
  timed(Work.Tag, event, proc() = turnChange(direction))


proc rowAct(mark, name: string): JsObject =
  ## Make row of act: `data-act` marks one that menu lists, and `data-line` line that person types.
  result = make("li", "row")
  discard result.setAttribute(cstring("role"), cstring("option"))
  discard result.setAttribute(cstring(mark), cstring(name))


proc addKeys(row: JsObject, chords: openArray[string]) =
  ## Show at end of row which key calls act too.
  let keys = make("span", "keys")
  for key in chords: discard keys.append(make("kbd", "", key.toShown).asData)
  discard row.append(keys)


proc itemAct(action: Action): JsObject =
  ## Make row of act that takes nothing, or of setting that act flips; it closes menu and runs act.
  let name = make("span")
  name.write(action.message.words(LANGUAGE_PAGE))
  result = rowAct("data-act", $action)
  discard result.append(name)
  result.listen("click", proc(event: JsObject) = action.doListed(event))
  result.addKeys(chords(action))


proc itemStep(direction: Direction): JsObject =
  ## Make row of step through changes of tags, which closes menu and takes step.
  let name = make("span")
  name.write(LUT_MESSAGE_BY_STEP[direction].words(LANGUAGE_PAGE))
  result = rowAct("data-act", $LUT_SIGNAL_BY_STEP[direction])
  discard result.append(name)
  result.listen("click", proc(event: JsObject) = direction.step(event))
  result.addKeys(chords(LUT_SIGNAL_BY_STEP[direction]))


proc itemOffer(offer: Offer): JsObject =
  ## Make row of line that person types: what line says, and what it does.
  ##   Row that lacks words puts name of act in field, and waits there.
  let help = make("span", "kind")
  help.write(LUT_MESSAGE_BY_ACTION[offer.action].words(LANGUAGE_PAGE))
  result = rowAct("data-line", offer.toLine)
  discard result.append(make("code", "", offer.toLine.strip).asData, help)
  result.listen("click", proc(event: JsObject) =
    if not offer.is_whole:
      searchMenu(offer.toLine)
      return
    closeMenu()
    perform(offer.action, [offer.action.described.toParameter(offer.words)], event))


proc itemSample(sample: Sample): JsObject =
  ## Make row of sample that query finds, which opens it as its chip does.
  result = make("li", "row").wired(sample)
  discard result.setAttribute(cstring("role"), cstring("option"))
  discard result.append(make("span", "", sample.name).asLojban,
      make("span", "kind", Message.MenuSample.words(LANGUAGE_PAGE)))


proc listFound() =
  ## List what query says as line, each act and each sample whose name holds it, then things that it
  ##   finds; choose first thing, else first row.
  ##   Line of act with its words, as `tag cukta`, stands alone, since person means no query then.
  ##     Line `find` gives things that its words find, and no act, though words name one.
  ##     Cost: query of two words that opens with name of act needs `find` before it.
  ##   Empty query lists no sample, since chip of each stands over list then.
  ##     Name of act `sample` alone lists each one, so person who speaks takes one by its place.
  ##   Say in field whether menu lists any.
  ##   Fold of keys and sources stands under list while query is empty.
  let
    query = $byId("query").value.to(cstring)
    sought = query.strip.toLowerAscii
    offers = CHOSEN.offers(query)
    is_finding = offers.len > 0 and offers[0].is_whole and offers[0].action == Action.Find
  var
    offered: seq[JsObject]
    is_line = is_finding  # Tell whether query is act with its words, so no other act stands there.
  for offer in offers:
    if is_finding: break
    if offer.action == Action.Sample and (offer.is_whole or offer.action.isNamedBy(sought)):
      for sample in samplesNamed(offer.words): offered.add itemSample(sample)
    elif offer.is_whole or offer.action notin ACTIONS_LISTED: offered.add itemOffer(offer)
    is_line = offer.is_whole and ' ' in sought
  for action in ACTIONS_LISTED & ACTIONS_FOUND:
    if is_line or (sought.len == 0 and action in ACTIONS_FOUND): continue
    if (action.message.isNamed(sought) or action.isCalled(sought)) and action.isOffered:
      offered.add itemAct(action)
  for direction in Direction:
    if is_line: continue
    if LUT_MESSAGE_BY_STEP[direction].isNamed(sought) and direction.isTurnable:
      offered.add itemStep(direction)
  if sought.len > 0 and not is_finding:
    for sample in samplesNamed(sought): offered.add itemSample(sample)
  if is_line and offered.len > 0: listShown(offered)
  else: findShown(if is_finding: offers[0].words else: query, offered)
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
  ## Take index or settings other page of browser kept, so page shows them at once.
  ##   Browser gives this event to each page of same storage but one that wrote.
  ##     Event names no key where other page cleared storage, so both count then.
  ##     Page that browser brings back by its button Back heard none, and takes it at next act.
  if not event.key.isTruthy or event.key.toText == KEY_SETTINGS: joinSettings()
  if event.key.isTruthy and event.key.toText != KEY_INDEX: return
  let (index, warning) = readKept()
  take(index, warning)
  if not byId("palette-back").hidden.to(bool): listFound()


proc searchMenu(query: string) =
  ## Put query in field of menu, which opens where it is closed, and list what it finds.
  openMenu(query)
  discard byId("query").focus()
  if $byId("query").value.to(cstring) == query: return
  byId("query").value = cstring(query)
  listFound()


proc openMenu(query: string) =
  ## Open menu on query, and list what it finds; page behind it then takes no key and no click.
  if not byId("palette-back").hidden.to(bool): return
  OPENER_MENU = DOCUMENT.activeElement
  for selector in PARTS_BEHIND: DOCUMENT.querySelector(cstring(selector)).inert = true
  byId("query").value = cstring(query)
  byId("palette-back").hidden = false
  listFound()
  discard byId("query").focus()


proc stepRow(at: Option[int], by: int) =
  ## Choose row that stands so many after chosen one `at`, or before it, round whole list.
  ##   Walk can stand on field, with no row chosen; first row comes next there, and last one before.
  let count = countRows()
  if count == 0: return
  select(
    if at.isSome: (at.get + by + count) mod count
    elif by > 0: 0
    else: count - 1
  )


proc pressRow(at: int) =
  ## Choose row at place for person, who goes on to type tags of thing that it opens.
  let
    row = rowAt(at)
    is_thing = row.hasAttribute(cstring("data-name")).to(bool)
  discard row.click()
  if is_thing: discard byId("entry").focus()


proc rowKeyPressed(event: JsObject) =
  ## Answer keys of field of menu: arrows walk rows, and Enter chooses row as click on it does.
  ##   Key held with Control or Alt belongs to text of settings, which can give it to act.
  let
    (key, at) = ($event.key.to(cstring), selected())
    is_held = event.isControlled or event.altKey.to(bool)
  if key notin ["ArrowDown", "ArrowUp", "Enter"] or is_held: return
  if at.isNone and key == "Enter": return
  discard event.preventDefault()
  case key
  of "Enter": pressRow(at.get)
  else: stepRow(at, by = (if key == "ArrowDown": 1 else: -1))


proc showHeard(words: string) =
  ## Show over page what became of hearing person, and take bar away where that is nothing.
  ##   Words that stand there already stay, since screen reader says each new one.
  discard byId("heard").classList.toggle(cstring("open"), words.len > 0)
  if byId("heard-state").textContent.toText != words: byId("heard-state").write(words)


proc closeHeard(): bool =
  ## Stop hearing person, or take away what page said last of it; tell whether either stood there.
  result = byId("heard-state").hasChildNodes().to(bool)
  if isListening(): turnVoice()
  else: showHeard("")


proc closeTop(): bool =
  ## Close board of letters, else menu, else card, else panel of times, and tell whether one of them
  ##   stood open.
  ##   Panel goes before card where it holds focus.
  if leaveBoard(): return true
  let
    (card, panel) = (byId("card"), byId("profile"))
    is_card = not card.hidden.to(bool)
    is_panel = not panel.hidden.to(bool)
  result = true
  if not byId("palette-back").hidden.to(bool): closeMenu()
  elif is_panel and (not is_card or panel.contains(DOCUMENT.activeElement).to(bool)): flipTimes()
  elif is_card: closeCard()
  else: result = not isListening() and closeHeard()


proc controlsWalked(): seq[JsObject] =
  ## List each control that person can use now, in order that Tab walks.
  ##   Cost: step asks browser of each control, and of no row, since each thing of index has one.
  DOCUMENT.querySelectorAll(cstring(SELECTOR_STOPS)).toArray.to(seq[JsObject]).filterIt(
    it.isDrawn and not it.disabled.to(bool) and it.closest(cstring("[inert]")).isNull)


proc haltNow(controls: openArray[JsObject], field: int): Halt =
  ## Say where walk stands: on row, on control, or between two where act took control away.
  ##   Act can give focus to title or to list, which is no control; walk goes on after that.
  ##   Browser gives page itself focus where control goes off or hides, so place of last one counts.
  let
    focused = DOCUMENT.activeElement
    at = controls.find(focused)
    row = if field >= 0 and at == field: selected() else: none(int)
  if row.isSome: return Halt(is_row: true, at: row.get)
  if at >= 0: return Halt(at: at)
  let place = if focused == DOCUMENT.body: WALKED.control else: focused
  Halt(is_between: true, at:
    if place.isTruthy and place.isConnected.to(bool): controls.countIt(it.precedes(place))
    else: min(WALKED.at, controls.len))


proc stepWalk(by: int) =
  ## Give focus to control so many after that one which has it, or choose such row of open menu.
  ##   Rows come after field of menu, whose arrows walk them.
  let
    query = byId("query")
    controls = controlsWalked()
    field = controls.find(query)
    at = controls.find(DOCUMENT.activeElement)
    halt = controls.haltNow(field).stepped(by, controls.len, if field >= 0: countRows() else: 0,
        if field >= 0: some(field) else: none(int))
  if halt.isNone: return
  if halt.get.is_row:
    if at != field: query.focusShown
    select(halt.get.at)
    return
  if halt.get.at == field: unselect()
  WALKED = (controls[halt.get.at], halt.get.at)
  WALKED.control.focusShown


proc takeWalk() =
  ## Press control that walk stands on, or row that menu has chosen; in field, open its letters.
  ##   Field of tags offers gismu that letters open, and field of name offers things of index.
  ##   Menu that walk opens chooses no row, so walk stands on its field, before each act and thing.
  ##     Else person would pass each thing of index before they reach field that narrows them.
  let (control, chosen) = (DOCUMENT.activeElement, selected())
  if control != WALKED.control: WALKED = (control, max(0, controlsWalked().find(control)))
  if control == byId("query") and chosen.isSome: pressRow(chosen.get)
  elif control.isEditable:
    let
      id = control.id.toText
      names = if id == "entry": listGismu() elif id == "name": namesKept() else: @[]
    openBoard(control, (PARTS_BEHIND.toSeq & PARTS_OVER.toSeq).mapIt(
        DOCUMENT.querySelector(cstring(it))), proc(): seq[Completed] =
      if names.len > 0:  # Long text has none, so nobody reads it whole.
        result = control.value.toText.completed(names, is_word = id == "entry"))
  elif control.isControl:
    let is_closed = byId("palette-back").hidden.to(bool)
    discard control.click()
    if is_closed and not byId("palette-back").hidden.to(bool): unselect()


proc walkPressed(key: Key[Action], event: JsObject) =
  ## Take step of walk that key says, for person with few keys.
  ##   Key that stays down steps on, and takes or leaves once.
  discard event.preventDefault()
  let is_first = not event.repeat.to(bool)
  case key.signal.get
  of Signal.Next: stepWalk(1)
  of Signal.Previous: stepWalk(-1)
  of Signal.Take: (if is_first: takeWalk())
  of Signal.Leave: (if is_first: discard closeTop())
  else: discard


proc stepPressed(key: Key[Action], event: JsObject) =
  ## Take step through changes of tags that key calls.
  ##   Text area and field that holds text keep undo of browser (`isUndoing`), and menu does too.
  ##   Key that stays down takes one step, so it never goes on from letters of field to tags.
  ##   Elsewhere browser never gets key, also where page has no step to take.
  ##     Chromium would take back letters of other field, as name, and so open other thing.
  ##   Cost: person who emptied field of tags by hand brings back no word there.
  let direction = if key.signal == some(Signal.Undo): Direction.Back else: Direction.Again
  if not byId("palette-back").hidden.to(bool) or event.target.isUndoing: return
  if key.chord.isTyping and event.target.isEditable: return
  discard event.preventDefault()
  if not event.repeat.to(bool) and direction.isTurnable:
    timed(Work.Tag, event, proc() = turnChange(direction))


proc keyPressed(event: JsObject) =
  ## Do act that text of settings gives to key, and close what stands on top at Escape.
  ##   Key that types something, as `/`, types itself in field, since name of thing is often path.
  ##   Key that text gives to nothing belongs to browser.
  ##   Escape closes first, Enter and Space work control that has focus, and Tab moves focus.
  ##     So no text of settings locks person by keyboard out of page.
  ##   Key that stays down acts once, since act that turns panel on would turn it off again.
  if event.isComposing.to(bool): return
  let
    pressed = settings_page.keyPressed(event)
    is_held = event.isControlled or event.altKey.to(bool)
  if not is_held and $event.key.to(cstring) == "Escape" and closeTop(): return
  if pressed.isNone: return
  let
    key = pressed.get
    is_open = not byId("palette-back").hidden.to(bool)
  if key.chord.isMoving or (key.chord.isWorking and event.target.isControl): return
  if key.signal.isSome and key.signal.get in SIGNALS_WALK:
    walkPressed(key, event)
    return
  if isBoardOpen(): return
  if key.signal.isSome:
    stepPressed(key, event)
    return
  if (key.chord.isTyping and event.target.isEditable) or
      (is_open and key.action.get notin ACTIONS_OVER): return
  discard event.preventDefault()
  if not event.repeat.to(bool): perform(key.action.get, key.parameters, event)



#[ Voice ]#

proc say(session: Session) =
  ## Say on button and over page what came of hearing person.
  ##   Words that say that nobody is heard stay until next press, or until person closes them.
  ##   Last words of session can come after its end, so they still go into text that person writes.
  let is_on = session == Session.Listening
  if is_on: IS_WRITING = false
  discard byId("heard").classList.remove(cstring("asking"))
  discard byId("voice").classList.toggle(cstring("on"), is_on)
  discard byId("voice").setAttribute(cstring("aria-label"), cstring(
    (if is_on: Message.VoiceStop else: Message.VoiceStart).words(LANGUAGE_PAGE)))
  byId("heard-stop").write(
    (if is_on: Message.VoiceStop else: Message.VoiceClose).words(LANGUAGE_PAGE))
  discard byId("heard-words").replaceChildren()
  showHeard(
    case session
    of Session.Silent: ""
    of Session.Listening: Message.VoiceListening.words(LANGUAGE_PAGE)
    of Session.Ended: Message.VoiceEnded.words(LANGUAGE_PAGE)
    of Session.Failed: Message.VoiceFailed.words(LANGUAGE_PAGE)
  )


proc ask(words: string) =
  ## Say over page what it waits for, beside words that it heard; empty once it waits for nothing.
  ##   Page that hears nobody any more asks for nothing, though last words still come.
  if not isListening(): return
  discard byId("heard").classList.toggle(cstring("asking"), words.len > 0)
  showHeard(if words.len > 0: words else: Message.VoiceListening.words(LANGUAGE_PAGE))


proc names(control: JsObject): seq[string] =
  ## List each name by which person can call button: words that it shows, its label, and gismu and
  ##   gloss of gismu suggested.
  result = @[$control.wordsShown, control.getAttribute(cstring("aria-label")).toText]
  for part in control.querySelectorAll(cstring("b, .gloss")).toArray.to(seq[JsObject]):
    result.add part.textContent.toText


proc controlsNamed(
    words: openArray[string], is_whole: bool
): seq[tuple[button: JsObject, name: string]] =
  ## List buttons that person sees and that words name, with that name, from topmost part of page
  ##   that has one.
  for layer in LAYERS:
    for button in DOCUMENT.querySelectorAll(cstring(layer & " :is(button, summary, a)")).toArray
        .to(seq[JsObject]):
      if not button.isDrawn or button.closest(cstring("[inert]")).isTruthy: continue
      let names = button.names.filterIt(words.isNaming(it, is_whole))
      if names.len > 0: result.add (button, names[0].strip)
    if result.len > 0: return


proc press(control: JsObject) =
  ## Press button for person who said its name.
  ##   Voice is no press to browser, which then lists no file, and says so to nobody.
  ##     So page takes person to that button, and Enter there opens it.
  ##   Link leaves page, with text of person and with voice that could come back, so it waits too.
  let
    is_link = control.hasAttribute(cstring("href")).to(bool)
    is_file = control.hasAttribute(cstring(MARK_PRESSED)).to(bool) and not isPressed()
  if is_link or is_file:
    control.focusShown
    showNotice(some(if is_link: Message.NoticeLink else: Message.NoticePress))
  else: discard control.click()


proc takeAt(at: Option[int], choices: openArray[JsObject]) =
  ## Press button that person named by its place: of question that page asked last, else of list in
  ##   front, which is menu, then meanings of open card, then gismu suggested.
  ##   Open card stands for itself alone, so place past its meanings tags nothing behind it.
  ##   With no place, row that menu has chosen goes; with no menu, word said by chance does nothing.
  let is_open = not byId("palette-back").hidden.to(bool)
  if at.isNone and not is_open: return
  let
    list =
      if choices.len > 0: @choices
      else:
        DOCUMENT.querySelectorAll(cstring(
          if is_open: "#found .row"
          elif not byId("card").hidden.to(bool): "#card .meanings button"
          else: "#tiles .tile"
        )).toArray.to(seq[JsObject])
    place = if at.isSome: at.get else: selected().get(list.len)
  if place < list.len: press(list[place]) else: ask(Message.VoiceNothing.words(LANGUAGE_PAGE))


proc doNamed(words: openArray[string]; is_opened: bool; event: JsObject): bool =
  ## Do act or step that words name whole, as its row in menu does; tell whether they name one.
  ##   Word that opens, as `show`, flips no setting, since that can hide what person wants to see.
  ##   Act `listen` is none of them, since person who says so is heard already.
  for action in ACTIONS_LISTED & ACTIONS_FOUND & @[Action.Menu]:
    if action == Action.Listen or (is_opened and action.described.has_value): continue
    if not (action.isNamedBy(words.join(" ")) or words.isNaming(
        action.message.words(LANGUAGE_PAGE), is_whole = true)) or not action.isOffered: continue
    action.doListed(event)
    return true
  for direction in Direction:
    if not (words == [$LUT_SIGNAL_BY_STEP[direction]] or words.isNaming(
        LUT_MESSAGE_BY_STEP[direction].words(LANGUAGE_PAGE), is_whole = true)) or
        not direction.isTurnable: continue
    direction.step(event)
    return true


proc obeyLine(line: string) =
  ## Do what line says: press button of that name, else run act, else find things in menu.
  ##   Name can follow word that opens, as in `open menu`, unless thing of index has that name.
  ##   Part of name presses button too, and page asks where several open so.
  ##   Speech writes name of thing in its own way, so page opens one whose words are those.
  let
    (words, offers) = (line.toWords, CHOSEN.offers(line))
    is_line = words.len > 1 and offers.len == 1 and offers[0].is_whole
    thing =
      if is_line and offers[0].action == Action.Open:
        let sought = offers[0].words.toWords
        thingMeant(offers[0].words, proc(name: string): bool =
          sought.isNaming(name, is_whole = true))
      else: none(string)
    lines = if thing.isSome: @[words] else: @[words, words.toOpened].filterIt(it.len > 0)
    event = newJsObject()
  event.timeStamp = WINDOW.performance.now()

  # Press button, or do act, whose whole name person said.
  for k, said in lines:
    let controls = said.controlsNamed(is_whole = true)
    if controls.len > 0:
      press(controls[0].button)
      return
    if said.doNamed(is_opened = k > 0, event): return

  # Run act with its words, as menu runs line that person types.
  if is_line:
    closeMenu()
    let words = thing.get(offers[0].words)
    perform(offers[0].action, [offers[0].action.described.toParameter(words)], event)
    return

  # Press one button whose name opens so, or ask which; every other line stands in menu.
  for said in lines:
    let controls = said.controlsNamed(is_whole = false)
    if controls.len == 0: continue
    if controls.len == 1: press(controls[0].button)
    else:
      CHOICES_ASKED = controls.mapIt(it.button)
      ask(LANGUAGE_PAGE.voiceWhich(controls.mapIt(it.name)))
    return
  searchMenu(line)


proc hear(text: string, is_whole: bool) =
  ## Show words that voice brings while they come, and do what they say once they are whole.
  byId("heard-words").textContent = cstring(text)
  if not is_whole: return
  closeBoard()  # Voice says words whole, and no button under board answers to it.
  let
    heard = text.toHeard(IS_WRITING)
    is_open = not byId("palette-back").hidden.to(bool)
    choices = CHOICES_ASKED
  CHOICES_ASKED = @[]
  IS_WRITING = heard.asked == Asked.Write or (IS_WRITING and heard.asked == Asked.Scratch)
  ask(if IS_WRITING: Message.VoiceWriting.words(LANGUAGE_PAGE) else: "")
  case heard.asked
  of Asked.Line: obeyLine(heard.words)
  of Asked.Write: (if heard.words.len > 0: addWritten(heard.words))
  of Asked.Scratch: (if WRITTEN_BEFORE.len > 0: restoreWritten())
  of Asked.Done: discard
  of Asked.Next, Asked.Previous:
    if is_open: stepRow(selected(), by = (if heard.asked == Asked.Next: 1 else: -1))
    else: openMenu("")
  of Asked.Take: takeAt(heard.at, choices)
  of Asked.Keep, Asked.Drop:
    if isReading(): keepRead(is_kept = heard.asked == Asked.Keep)
    else: ask(Message.VoiceNothing.words(LANGUAGE_PAGE))
  of Asked.Close: discard closeTop()
  of Asked.Stop: turnVoice()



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
  loadSettings(applySettings)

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
  byId("voice").listen("click", proc(event: JsObject) = turnVoice())
  byId("heard-stop").listen("click", proc(event: JsObject) = discard closeHeard())
  DOCUMENT.listen("visibilitychange", proc(event: JsObject) =
    if DOCUMENT.hidden.to(bool) and isListening(): turnVoice())
  prepareVoice(proc() = byId("voice").hidden = false, say, hear)
  focusPressed()
  discard measureBar()
  discard loadFaces()


load()
