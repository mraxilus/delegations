## Drive built tag page in Chromium, in each mode `data-mode` of `body` names, and check what it
##     shows.
##   `tools/page.nim drive` runs this script before script of page.
##
##   |------------|-----------------------------------------------------------------------------|
##   | Mode       | Page as run                                                                 |
##   |------------|-----------------------------------------------------------------------------|
##   | `runtime`  | stub of `window.claude` refuses `sample`, then gives fixed answer; suite    |
##   |            | submits form for each, then keeps gismu suggested as tags, one and all      |
##   | `answered` | no runtime; suite adds run of child that kept gismu, as NIF it prints       |
##   | `none`     | no runtime; suite adds run of child that kept no gismu                      |
##   | `unread`   | no runtime; suite adds run whose output is no NIF, as older build prints it |
##   | `served`   | no runtime; suite adds run of child as `suggester --serve` adds it, and     |
##   |            | storage holds text that is no index, which page must leave as it is         |
##   | `server`   | no runtime, no run: page shows worked example, then suite tags thing, reads |
##   |            | each tag, acts from its card, finds things, removes tag and runs each act,  |
##   |            | each through events of page                                                 |
##   |------------|-----------------------------------------------------------------------------|
##
##   Answer of stub holds what reader must drop and keep.
##   I.e. words around object, cmavo, repeat, word of four letters and gloss holding backtick.
##   Reading report back would miss these.
##   Each act of suite is event page listens for: click, `input`, `keydown` and `submit`.
##     So suite drives wiring of page, and not its routines alone (IX.5).
##   Each message expected comes from `words.nim`, whose table `suites/test_words.nim` holds.
##     So suite passes on page of stretched words too, which `tools/page.nim` drives.
##     After each test, suite looks at each text page shows (`looks.nim`).
##   Each outcome expected comes from `run` of `commands.nim`, code of `tagger`.
##     So suite holds that page answers as command line does.
##   Mode `server` keeps index in storage before page loads, so suite holds that page reads it.
##     That index has form before NIF, and each check after first act reads NIF page wrote.
##     Its tests share one index, and each goes on from that of last, as person does.
##     Suite puts work of its own among samples, since build on runner holds none (`WORK`).
##   Each wait ends on change of status, never on span of time.
##   Drive names width of window in `data-width`, so browser that gives other width fails.
##   Page that never answers ends at `TIMEOUT_PAGE` of `tools/drive.nim`.

{.experimental: "strictFuncs".}

import std/[asyncjs, jsffi, json, math, options, sequtils, strutils]

from ricysoho import `$`
import ricysoho/samples
import ricysoho/samples/citri_lo_glibau

import ../../src/rictadni/[commands, index, nif, suggestions, tags]
import ../../app/[hearing, shown, words]
import ./[looks, report, voice]


type Held {.pure.} = enum  ## Define key held while suite presses other one.
  None  ## Mark key pressed alone.
  Alt  ## Mark key Alt, whose keys belong to browser.
  Control  ## Mark key Control.
  Meta  ## Mark key Command of macOS, which serves as Control does.


const  #  Fix modes of run, stub of mode `runtime`, outcome of mode `served`, and acts of `server`.
  MODE_RUNTIME = "runtime"  ## Hold mode with stub of runtime.
  MODE_ANSWERED = "answered"  ## Hold mode with run of child of server that kept gismu.
  MODE_NONE = "none"  ## Hold mode with run of child of server that kept no gismu.
  MODE_UNREAD = "unread"  ## Hold mode with run of child whose output page cannot read.
  MODE_SERVED = "served"  ## Hold mode with run of child of server that refused to run.
  OUTPUT_UNREAD = "purdi\nbarda\n"  ## Hold output of mode `unread`: list, as older build prints it.
  TEXT_ASKED = "The garden by the fence is big."  ## Hold text suite submits in mode `runtime`.
  ANSWER_STUB = "Here are the tags: {\"tags\": [" &
      "{\"gismu\": \"purdi\", \"gloss\": \"garden\", \"confidence\": 85}, " &
      "{\"gismu\": \"mi\", \"gloss\": \"me\", \"confidence\": 50}, " &
      "{\"gismu\": \"purdi\", \"gloss\": \"garden again\"}, " &
      "{\"gismu\": \"samtc\", \"gloss\": \"four\"}, " &
      "{\"gismu\": \"barda\", \"gloss\": \"big `one`\"}]} Done."
    ## Hold answer stub gives: two gismu kept, three elements dropped, object wrapped in words.
  MODEL_STUB = "claude-opus-5-5"  ## Hold model stub names as applied.
  OUTPUT_ANSWERED = "(.nif27)\n(.lang \"rictadni-1\")\n" &
      "(stidi \"purdi\" \"garden \\28wall\\29\" 85)\n(stidi \"barda\" \"big\")\n"
    ## Hold output of run in mode `answered`, as `suggester --nif` prints it, written apart from it.
  REPORT_ANSWERED = "Answer came from `model-of-suite`."  ## Hold report of that run.
  REPORT_SERVED = "Run refused: setting `RICTADNI_SERVICE` is unset."
    ## Hold report of run in mode `served`; page shows it as given.
  CODE_SERVED = 2  ## Hold exit of run in mode `served`: settings refused.
  KEY_INDEX = "rictadni index"
    ## Hold key page keeps index under; sibling of `KEY_INDEX` of `app/keeping.nim`, written apart
    ##   so suite reads no code it tests (II.9).
  KEY_NAME = "rictadni name"
    ## Hold key page keeps name of thing under while form posts; sibling of `KEY_NAME` there.
  KEY_SETTINGS = "rictadni settings"
    ## Hold key page keeps text of settings under; sibling of `KEY_SETTINGS` of
    ##   `app/settings_page.nim`.
  SETTINGS_KEPT = "# mine #\n(rictadni 1 (times on) (key \"F9\" (menu)))\n"
    ## Hold text of settings that storage holds before page loads, in mode `answered`.
  SETTINGS_TYPED = "(rictadni 1\n  (times on)\n  (effort huge)\n  (key \"F2\" (tag \"purdi\"))\n" &
      "  (key \"Foo\" (menu))\n  (key \"Alt+T\" (times flip))\n  (key \"U\" (undo))\n)\n"
    ## Hold text of settings that suite types: lines 3 and 5 hold what page cannot take.
  SETTINGS_KEYS = "(rictadni 1\n  (key \"Slash\" (menu))\n  (key \"Escape\" (menu))\n" &
      "  (key \"Enter\" (untag \"purdi\"))\n  (key \"Tab\" (menu))\n" &
      "  (key \"Alt+Enter\" (tag \"purdi\"))\n  (key \"Alt+T\" (times flip))\n" &
      "  (key \"F2\" (sample \"kits\"))\n  (key \"F4\" (find \"tag purdi\"))\n)\n"
    ## Hold text whose keys work page already, or name words that read as line of other act.
  SETTINGS_IDLE = "(rictadni 1\n  (key \"F2\" (effort huge))\n  (key \"F5\" (finish))\n" &
      "  (key \"Tab\" (menu))\n  (key \"Shift+Slash\" (menu))\n  (effort huge)\n" &
      "  (key \"/\" (ask))\n  (key \"J\" (next))\n  (key \"Slash\" (menu))\n)\n"
    ## Hold text whose lines 2 to 8 each do nothing on page.
  SETTINGS_WALK = "(rictadni 1\n  (key \"F6\" (next))\n  (key \"F7\" (take))\n" &
      "  (key \"Alt+J\" (leave))\n  (key \"F9\" (previous))\n  (key \"Slash\" (menu))\n)\n"
    ## Hold text that gives keys to walk, and one to act beside it.
  SETTINGS_OTHER = "(rictadni 1 (times off) (key \"F3\" (menu)))\n"
    ## Hold text of settings that other page keeps, and that file holds.
  TEXT_UNREAD = "rictadni index 9\nnotes/text.md\tcukta\n"
    ## Hold text of storage page cannot read as index, i.e. of later version, in mode `served`.
  TEXT_BEFORE = "rictadni index 1\nnotes/text.md\tcukta\n"
    ## Hold text storage holds before page loads, in mode `server`: index in form before NIF.
  NAME_STORED = "notes/text.md"  ## Hold thing storage holds before page loads, and its name.
  TAG_STORED = "cukta"  ## Hold tag of that thing, which worked example also suggests.
  NAME_TAGGED = "notes/timetable.md"
    ## Hold thing suite tags through page; it sorts after `NAME_STORED`, so order of `find` shows.
  NAME_BESIDE = "notes/beside.md"  ## Hold thing suite tags and drops while it reads sidebar.
  WORDS_ROW = [
    "gerku", "mlatu", "cipni", "danlu", "xirma", "bakni", "jipci", "remna", "nanmu", "ninmu",
    "verba", "prenu", "ckule", "tcadu", "zdani", "vorme", "canko", "kumfa", "stizu", "jubme",
  ]
    ## Hold gismu suite tags that thing with in turn, until tag of next one fills one row more.
  NAME_THIRD = "notes/zoo.md"  ## Hold third thing, so each arrow of search leads to its own row.
  WORDS_TAGGED = ["notci", "datnyvreji"]  ## Hold words suite tags it with: gismu, lujvo as written.
  WORD_WRITTEN = "datnyvreji"  ## Hold lujvo as person writes it, in form `$` of tag does not give.
  WORDS_REFUSED = ["datni", "qwzx"]  ## Hold words page refuses whole, since second is no tag.
  TAG_NEW = "jipci"  ## Hold tag that no other test keeps, so typing it changes index.
  TAGS_COPIED = ["selci'a", "cukta"]  ## Hold tags of command copied; shell reads first in quotes.
  QUERY_ENGLISH = "file"  ## Hold English that leads to lujvo `datnyvei`, among others.
  GISMU_TALL = ["purdi", "barda", "cukta", "ractu", "mensi", "kevna"]
    ## Hold gismu whose long glosses make page longer than its window.
  LENGTH_GLOSS_LONG = 200  ## Count letters of gloss that holds no space, as word of no language.
  LENGTH_FIELD = 500  ## Count characters each field of words takes, as shell gives `maxlength`.
  LENGTH_NAME_LONG = 2_000  ## Count characters of name that is long URL; field of name takes any.
  STEP_LAYOUT = 1.0 / 64.0
    ## Hold px of step that Chromium lays out boxes in, so no width has smaller part of pixel.
  WIDTH_SIDE_RAW = 400
    ## Hold px that sidebar takes at least for text of command line, where window has as many.
  PART_COVERED = 0.4  ## Hold part of window that keyboard of phone covers, in this suite.
  FRAMES_FILE = 200  ## Bound frames that suite waits for file, which browser reads in one or two.
  LINES_LONG = 40  ## Count lines of text that field scrolls, since it shows ten.
  CELL_EMPTY = "·"  ## Hold text of cell that trial has not filled.
  ROUNDS_TRIAL = 3
    ## Count runs behind each cell of trial; sibling of `ROUNDS_SIZES` of `app/trial.nim`.
  PARTS_ACT = ["Code", "Storage", "Elements", "Browser"]  ## Hold parts of act, as bar orders them.
  MS_AHEAD = 1_000.0  ## Hold time between event of act and its handler, by clock of suite.
  CONTROLS_FRONT = ["voice", "menu-open", "name", "entry", "text", "suggest", "keep"]
    ## Hold id of each control that front of page shows, beside its tags and gismu suggested.
  FIELDS_FRONT = ["name", "entry", "text"]
    ## Hold id of each field of front, from top; line of its problem closes id with `-problem`.
  QUERY_RANKED = "cukta notci datnyvei"
    ## Hold query each thing satisfies, `NAME_TAGGED` by most terms, so it comes first.
  REASON_STUB = "stub refused"  ## Hold reason stub refuses with.
  WORK = (name: "la .CIpras.", text: "ni'o lo cipra cu <b>&amp;</b> \"cipra\"\n",
      source: "Work of suite, https://example.org/")
    ## Hold work suite puts in page before its script runs.
    ##   Its text holds marks of HTML and of JSON, and its name capitals, which mark stress.
  QUERIES_SAMPLE = [("cipras", WORK.name), ("KITS", "la .kits.")]
    ## Hold each query that name of one sample holds in other case, with that name.
  LINKS_ARTICLE = [
    ("article-revision", "https://jbo.wikipedia.org/w/index.php?oldid=" & $REVISION_ARTICLE),
    ("article-history",
      "https://jbo.wikipedia.org/w/index.php?curid=" & $PAGE_ARTICLE & "&action=history"),
    ("article-licence", "https://creativecommons.org/licenses/by-sa/4.0/"),
  ]
    ## Hold each link that licence of article asks for, by its id.
  ERRORS_STUB = {
    "not_granted": Message.StatusRuntimeRefused.words(LANGUAGE_PAGE),
    "rate_limited": Message.StatusRuntimeLimited.words(LANGUAGE_PAGE),
    "server_error": LANGUAGE_PAGE.statusFailed(REASON_STUB),
  }
    ## Hold each code stub refuses with, and status page should show for it.

let  #  Name globals of browser suite reaches.
  WINDOW {.nodecl, importc: "window".}: JsObject  ## Hold window of page.
  DOCUMENT {.nodecl, importc: "document".}: JsObject  ## Hold document of page.

proc resolved(value: JsObject): JsObject {.importjs: "Promise.resolve(#)".}
  ## Give promise resolved with value.

proc rejected(error: JsObject): JsObject {.importjs: "Promise.reject(#)".}
  ## Give promise rejected with error.

proc rejectedAfter(waited, error: JsObject): JsObject {.importjs:
    "#.then(() => Promise.reject(#))".}
  ## Give promise that is rejected with error once other one ends.

proc textChanged(element: JsObject, text: cstring): Future[void] {.importjs:
    "((e, t) => new Promise((done) => new MutationObserver((_, observer) => { " &
        "if (e.textContent !== t) { observer.disconnect(); done(); } })" &
        ".observe(e, {childList: true, characterData: true, subtree: true})))(#, #)".}
  ## Wait until element changes and then shows other text than text given.

proc toArray(iterable: JsObject): JsObject {.importjs: "Array.from(#)".}
  ## Copy iterable of browser into array.

proc initKeyDown(
  key, code: cstring; is_control, is_meta, is_alt, is_shift, is_repeat = false
): JsObject {.importjs:
    "new KeyboardEvent('keydown', {key: #, code: #, ctrlKey: #, metaKey: #, altKey: #, " &
        "shiftKey: #, repeat: #, bubbles: true, cancelable: true})".}
  ## Make event of key pressed, with its place on keyboard and each key held beside it, as browser
  ##   makes it.

proc afterFrames(value: JsObject, count: int): JsObject {.importjs:
    "((v, n) => new Promise((done) => { let k = 0; const step = () => { " &
        "if (k++ < n) requestAnimationFrame(step); else done(v); }; step(); }))(#, #)".}
  ## Give promise that takes value once so many frames are drawn.

proc stepClock(ahead: float) {.importjs:
    "((ahead) => { const now = Performance.prototype.now.bind(performance); let count = 0; " &
        "performance.now = () => now() + ahead + (count += 1); })(#)".}
  ## Set clock of page ahead by milliseconds, and move it by one more at each look.
  ##   So each part of act takes time, however fast machine is, and no span of time is waited.

proc freeClock() {.importjs: "(delete performance.now)@".}
  ## Give page clock of browser again.

proc isDrawn(element: JsObject): bool {.importjs: "#.checkVisibility({visibilityProperty: true})".}
  ## Test browser draws element, and hides it in no way.

proc linesDrawn(element: JsObject): int {.importjs:
    "((e) => { const range = document.createRange(); range.selectNodeContents(e); " &
        "return new Set(Array.from(range.getClientRects()).map((it) => it.top)).size; })(#)".}
  ## Count lines that browser draws text of element on.

proc coverWindow(part: float) {.importjs:
    "((part) => { if (part) Object.defineProperty(visualViewport, 'height', " &
        "{value: innerHeight * (1 - part), configurable: true}); " &
        "else delete visualViewport.height; " &
        "visualViewport.dispatchEvent(new Event('resize')); })(#)".}
  ## Say that keyboard covers part of window, as browser of phone says it; 0 takes it away.

proc scrollNearest(element: JsObject) {.importjs: "#.scrollIntoView({block: 'nearest'})".}
  ## Scroll page until element is in view, where it is not.

proc isHeld(element: JsObject): bool {.importjs:
    "((e) => { e.scrollIntoView({block: 'nearest'}); const box = e.getBoundingClientRect(); " &
        "return [0.05, 0.5, 0.95].every((share) => e.contains(document.elementFromPoint(" &
        "box.x + box.width * share, box.y + box.height / 2))); })(#)".}
  ## Test person reaches both ends and middle of element once page scrolled to it, as focus scrolls.

proc nextFrame(): Future[void] {.importjs:
    "(new Promise((done) => requestAnimationFrame(() => done())))".}
  ## Wait for next frame.


proc painted(): Future[void] {.importjs:
    "(new Promise((done) => requestAnimationFrame(() => setTimeout(done, 0))))".}
  ## Wait till browser painted, and till page did what it put off until then.
  ##   It is wait of `nextFrame` in `app/browser.nim`, which page uses before it loads faces.
  ##   Page asks before suite does, and browser keeps that order, so no clock decides verdict.

proc initInput(): JsObject {.importjs: "new Event('input', {bubbles: true})".}
  ## Make event of field changed by typing, as browser makes it.

proc readStorage(key: cstring): JsObject {.importjs: "window.localStorage.getItem(#)".}
  ## Read value storage keeps under key.

proc writeStorage(key, value: cstring) {.importjs: "window.localStorage.setItem(#, #)".}
  ## Keep value under key.

proc initStored(key: cstring): JsObject {.importjs: "new StorageEvent('storage', {key: #})".}
  ## Make event of storage that browser gives once other page kept value under key.

proc chooseFile(input: JsObject, text: cstring) {.importjs:
    "((input, text) => { const files = new DataTransfer(); " &
        "files.items.add(new File([text], 'settings.nif.txt')); input.files = files.files; " &
        "input.dispatchEvent(new Event('change')); })(#, #)".}
  ## Choose file that holds text, as person does in list that browser gives.

proc catchDownload(take: proc(name, text: cstring)) {.importjs:
    "((take) => { const click = HTMLAnchorElement.prototype.click; " &
        "HTMLAnchorElement.prototype.click = function () { " &
        "HTMLAnchorElement.prototype.click = click; " &
        "fetch(this.href).then((it) => it.text()).then((text) => take(this.download, text)); }; " &
        "})(#)".}
  ## Give name and text of next file that page has browser save, in place of save itself.

proc addFrame(): JsObject {.importjs:
    "document.body.appendChild(document.createElement('iframe')).contentWindow".}
  ## Add empty frame to page, and give its window: other page of same storage.

proc tallyCalls(host: JsObject, name: cstring): JsObject {.importjs:
    "((host, name) => { const tally = {found: 0, calls: 0}; " &
        "for (const key of Object.getOwnPropertyNames(host)) { " &
        "if (key !== name && !key.startsWith(name + '_')) continue; " &
        "const routine = host[key]; tally.found += 1; " &
        "host[key] = function (...given) { tally.calls += 1; " &
        "return routine.apply(this, given); }; } return tally; })(#, #)".}
  ## Count calls of routine of host from now on, by its name.
  ##   Compiler closes name of routine of page by `_` and more, so name opens it.

proc refusal(): JsObject {.importjs: "(() => { throw new Error('storage is full'); })".}
  ## Give function that throws, as storage does where browser refuses write.

proc readSession(key: cstring): JsObject {.importjs: "window.sessionStorage.getItem(#)".}
  ## Read value storage of this visit keeps under key.

proc writeSession(key, value: cstring) {.importjs: "window.sessionStorage.setItem(#, #)".}
  ## Keep value under key for this visit.

proc putClipboard(write: JsObject) {.importjs:
    "Object.defineProperty(navigator, 'clipboard', {value: {writeText: #}, configurable: true})".}
  ## Put clipboard on browser that calls write, since browser under test may refuse its own.


var  #  Keep what page asked of stub, for checks after it answers.
  PROMPT_ASKED = ""  ## Prompt page gave `sample`.
  OPTIONS_ASKED: JsObject  ## Hold options page gave `sample`.
  CODE_STUB = ""  ## Hold code stub refuses with; empty where it answers.
  COUNT_ASKED = 0  ## Count asks page made of stub.
  ANSWER_GIVEN = ANSWER_STUB  ## Hold answer stub gives.
  FRAMES_WAITED = 0  ## Count frames stub lets pass before it answers.
  FRAMES_ALLOWED = 0  ## Count frames stub waits before it gives `sample`, as person allows ask.
  TEXT_COPIED = ""  ## Hold text page gave clipboard.

type Costs = tuple[reads, parses, writes: int]
  ## Define how often act reads text of index in storage, parses it as index, and writes it.

var  #  Keep state one test leaves next, in mode `server`.
  INDEX_EXPECTED: Index  ## Hold index `run` gives after same acts as page ran.
  TALLIES_INDEX: array[3, JsObject]  ## Hold tally of each field of `Costs`, once suite counts.
  COUNT_REPORTED = 0  ## Count failures of tests reported so far, so each test names its own.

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

proc isShown(id: string): bool = not byId(id).hidden.to(bool)
  ## Test element of page is not hidden.

proc rows(): seq[string] =
  ## Read name of each thing menu lists, in order.
  all("#found .row[data-name]").mapIt($it.getAttribute(cstring("data-name")).to(cstring))

proc countRows(): int = all("#found .row").len
  ## Count rows of acts, samples and things that menu lists.

proc acts(): seq[string] =
  ## Read each act menu lists, in order.
  all("#found .row[data-act]").mapIt($it.getAttribute(cstring("data-act")).to(cstring))

proc rowChosen(): seq[string] =
  ## Read name of each thing whose row menu marks as chosen; one at most.
  all("#found .row[data-name][aria-selected=\"true\"]")
      .mapIt($it.getAttribute(cstring("data-name")).to(cstring))

proc nameInFront(): string = $byId("name").value.to(cstring)
  ## Read name of thing in front.

proc attribute(element: JsObject, name: string): string =
  ## Read attribute of element; empty where absent.
  let value = element.getAttribute(cstring(name))
  if value.isNull: "" else: $value.to(cstring)

proc samplesFound(): seq[string] =
  ## Read name of each sample that menu lists as row.
  all("#found .row[data-sample]").mapIt(it.attribute("data-sample"))

proc ink(element: JsObject): string =
  ## Read colour browser draws text of element in.
  let style = WINDOW.getComputedStyle(element)
  $style.color.to(cstring)

proc lengthRead(length: string): float = length.replace("px", "").parseFloat
  ## Read length of style, as `2px`, as number.

proc isFailing(): bool = byId("status").ink == byId("entry-problem").ink
  ## Test status is drawn in colour of failure, as line of refused words is.

proc isFocused(element: JsObject): bool = DOCUMENT.activeElement == element
  ## Test element of page holds focus.

proc storageText(): string = $readStorage(cstring(KEY_INDEX)).to(cstring)
  ## Read text storage keeps index as.


proc bare(text: string): string =
  ## Give message as text of its element: marks of lojban and of code hold none.
  text.multiReplace(($MARKS_LOJBAN[0], ""), ($MARKS_LOJBAN[1], ""), ("`", ""))


proc cardRaw(): string =
  ## Read text of command line that open card shows; empty where it shows none.
  let raw = byId("card").querySelector(cstring(".raw"))
  if not isShown("card") or raw.isNull: "" else: raw.text


proc opacityDrawn(element: JsObject): float =
  ## Read opacity browser draws element with.
  ($WINDOW.getComputedStyle(element).opacity.to(cstring)).parseFloat


proc checkNotice(message: Option[Message], told = "") =
  ## Check line of last act shows message, then fades; none where last act did nothing.
  ##   What it tells screen reader alone stands after message, and nobody sees it.
  ##   Check moves time of animation itself, and leaves it at its start, so each look sees line.
  let
    notice = byId("notice")
    animations = notice.getAnimations().toArray.to(seq[JsObject])
  let words = if message.isSome: message.get.words(LANGUAGE_PAGE) else: ""
  expectThat notice.text == (if told.len > 0: words & " " & told else: words),
    "notice names last act; got `" & notice.text & "`"
  expectThat texts("#notice .hidden-text") == (if told.len > 0: @[told] else: @[]),
    "notice shows message alone"
  expectThat animations.len == (if message.isSome: 1 else: 0), "notice moves where it names act"
  if animations.len == 0:
    expectThat notice.opacityDrawn == 0.0, "notice with no act shows nothing"
    return
  discard animations[0].finish()
  expectThat notice.opacityDrawn == 0.0, "notice fades; got `" & $notice.opacityDrawn & "`"
  discard animations[0].pause()
  animations[0].currentTime = 0
  expectThat notice.opacityDrawn == 1.0, "notice shows; got `" & $notice.opacityDrawn & "`"


proc checkProblems(problems: openArray[(string, string)]) =
  ## Check each field that problems name shows its text under itself, and each other one shows none.
  ##   Form is one for all: line in colour of failure, field underlined in it, and mark on field.
  for k, id in FIELDS_FRONT:
    let
      (field, line) = (byId(id), byId(id & "-problem"))
      expected = problems.filterIt(it[0] == id).mapIt(it[1]).join
      is_wrong = expected.len > 0
    expectThat line.text == expected, "line under `" & id & "` says `" & expected & "`; got `" &
        line.text & "`"
    expectThat isShown(id & "-problem") == is_wrong, "line under `" & id & "` shows where it says"
    expectThat (field.attribute("aria-invalid") == "true") == is_wrong,
      "`" & id & "` marks itself wrong only where its line says why"
    if not is_wrong: continue
    let
      (box, box_line) = (field.getBoundingClientRect(), line.getBoundingClientRect())
      style = WINDOW.getComputedStyle(field.closest(cstring(".field")))
    expectThat box.bottom.to(float) <= box_line.top.to(float), "line stands under `" & id & "`"
    if k < FIELDS_FRONT.high:
      let next = byId(FIELDS_FRONT[k + 1]).getBoundingClientRect()
      expectThat box_line.bottom.to(float) <= next.top.to(float),
        "line of `" & id & "` stands over field after it"
    expectThat line.attribute("role") == "alert" and
        field.attribute("aria-errormessage") == $line.id.to(cstring),
      "screen reader speaks line of `" & id & "`, now and as person comes back to field"
    expectThat line.ink == byId("entry-problem").ink and
        $style.borderBottomColor.to(cstring) == line.ink,
      "line of `" & id & "` and line that underlines it have colour of each problem"


proc ghost(id: string): float =
  ## Read how far words over field show: 1 where they do, and 0 where they do not.
  byId(id).parentElement.querySelector(cstring(".ghost")).opacityDrawn


proc checkWidth(place: string) =
  ## Check page scrolls down alone, and never sideways.
  let root = DOCUMENT.documentElement
  expectThat root.scrollWidth.to(int) <= root.clientWidth.to(int), "page fits window, " & place &
      "; it draws `" & $root.scrollWidth.to(int) & "` px"


proc ended(name: string) =
  ## Look at page as test leaves it, then report test as failed where any check failed since last.
  look("at end of test")
  report "  [" & (if countFailures() > COUNT_REPORTED: "FAILED" else: "OK") & "] " & name
  COUNT_REPORTED = countFailures()



#[ Acts ]#

proc typeInto(id, value: string) =
  ## Set value of field, as typing does, and fire its event of input.
  byId(id).value = cstring(value)
  discard byId(id).dispatchEvent(initInput())


proc press(
  element: JsObject; key: string; held = Held.None; code = ""; is_shift, is_repeat = false
): bool {.discardable.} =
  ## Fire key pressed at element, with key held beside it or alone, and with Shift or not.
  ##   Code names place of key on keyboard, for shortcut that reads place and not letter.
  ##   Key that person keeps down repeats.
  ##   Tell whether page left key to browser, since event of script moves no text by itself.
  element.dispatchEvent(initKeyDown(cstring(key), cstring(code), held == Held.Control,
      held == Held.Meta, held == Held.Alt, is_shift, is_repeat)).to(bool)


proc closeCardSuite() =
  ## Close card by its button.
  discard byId("card").querySelector(cstring(".close")).click()


proc clickFocused(element: JsObject) =
  ## Click element that holds focus, as key Enter on it does.
  discard element.focus()
  discard element.click()


proc tagTyped(words: string) =
  ## Put words into field of tags, as typing does, then press Enter.
  typeInto("entry", words)
  byId("entry").press("Enter")


proc sayLine(line: string) =
  ## Put line in menu as typing does, and press Enter there.
  DOCUMENT.body.press("/")
  typeInto("query", line)
  byId("query").press("Enter")


proc lines(): seq[string] =
  ## Read line of each row that menu gives for what person typed.
  all("#found .row[data-line]").mapIt(it.attribute("data-line"))


proc settingsKept(): string =
  ## Read text of settings that storage holds; empty where none.
  let kept = readStorage(cstring(KEY_SETTINGS))
  if kept.isNull: "" else: $kept.to(cstring)


proc choose(act: string) =
  ## Open menu, and click act there.
  DOCUMENT.body.press("/")
  let row = byId("found").querySelector(cstring(".row[data-act=\"" & act & "\"]"))
  expectThat not row.isNull, "menu offers `" & act & "`"
  discard row.click()


proc tiles(): seq[(string, string, string)] =
  ## Read gismu, gloss and confidence of each tile page suggests; confidence empty where none.
  for item in all("#tiles .tile"):
    let chance = item.querySelector(cstring(".chance"))
    result.add (item.querySelector(cstring("b")).text, item.querySelector(cstring(".gloss")).text,
        if chance.isNull: "" else: chance.text)


func toTiles(suggestions: openArray[Suggestion]): seq[(string, string, string)] =
  ## Render suggestions as tiles should read.
  suggestions.mapIt((
    $it.gismu, it.gloss, if it.confidence.isSome: $it.confidence.get & "%" else: "",
  ))


proc pressed(): seq[string] =
  ## Read gismu of each tile page shows as kept.
  for item in all("#tiles .tile[aria-pressed=\"true\"]"):
    result.add item.querySelector(cstring("b")).text


proc works(): seq[string] =
  ## Read each work whose time panel shows, in order.
  all("#profile-acts [data-work]").mapIt(it.attribute("data-work"))


proc parts(work: string): seq[(string, float)] =
  ## Read each part of bar of work, with its share of longest bar, in percent.
  for piece in all("#profile-acts [data-work=\"" & work & "\"] [data-part]"):
    let width = $piece.style.width.to(cstring)
    result.add (piece.attribute("data-part"), width[0..^2].parseFloat)


proc cells(): seq[string] = texts("#profile-sizes td[data-at]")
  ## Read each cell of table of sizes, row by row.


proc tile(gismu: string): JsObject =
  ## Find tile of gismu.
  for item in all("#tiles .tile"):
    if item.querySelector(cstring("b")).text == gismu: return item



#[ Setup ]#

proc stub() =
  ## Put stub of runtime on window: `use("sample")` gives function that keeps what page asks.
  ##   It refuses with `CODE_STUB` where that holds code, else answers `ANSWER_STUB`.
  let claude = newJsObject()
  claude.use = proc(name: cstring): JsObject =
    if name == "dictation": return resolved(makeDictation())
    if name != "sample": return resolved(JsObject(nil))
    let sample = proc(prompt: cstring, options: JsObject): JsObject =
      inc COUNT_ASKED
      PROMPT_ASKED = $prompt
      OPTIONS_ASKED = options
      if CODE_STUB.len > 0:
        let error = newJsObject()
        error.code = cstring(CODE_STUB)
        error.message = cstring(REASON_STUB)
        return newJsObject().afterFrames(FRAMES_WAITED).rejectedAfter(error)
      let answered = newJsObject()
      answered.text = cstring(ANSWER_GIVEN)
      answered.modelApplied = cstring(MODEL_STUB)
      answered.afterFrames(FRAMES_WAITED)
    sample.toJs.afterFrames(FRAMES_ALLOWED)
  WINDOW.claude = claude


proc addServed(printed, reported: string, code: int) =
  ## Add run of child to main, as `suggester --serve` adds it.
  let
    report = DOCUMENT.createElement(cstring("pre"))
    output = DOCUMENT.createElement(cstring("pre"))
  report.id = cstring("served")
  report.hidden = true
  discard report.setAttribute(cstring("data-code"), cstring($code))
  report.textContent = cstring(reported)
  output.id = cstring("served-output")
  output.hidden = true
  output.textContent = cstring(printed)
  discard DOCUMENT.querySelector(cstring("main")).append(report, output)


func indexStored(): Index =
  ## Build index storage holds before page loads, by `run` of `tagger`.
  run(["tag", NAME_STORED, TAG_STORED], Index()).index.get



#[ Suite ]#

proc checkRefusals() {.async.} =
  ## Submit empty text, then text to stub that refuses, and check what page says of each.
  let (tiles_example, status_ready) = (tiles(), byId("status").text)
  typeInto("text", "  ")
  discard byId("form").requestSubmit()
  checkProblems([("text", Message.ProblemText.words(LANGUAGE_PAGE))])
  expectThat byId("status").text == status_ready and not isFailing(),
    "status tells of asks alone, and page asked nothing"
  expectThat PROMPT_ASKED == "", "page asks Claude nothing"
  look("with text asked for")
  typeInto("text", TEXT_ASKED)
  checkProblems([])
  for (code, status) in ERRORS_STUB:
    CODE_STUB = code
    let changed = textChanged(byId("status"), cstring(Message.StatusAsking.words(LANGUAGE_PAGE)))
    discard byId("form").requestSubmit()
    await changed
    expectThat byId("status").text == status, "status of `" & code & "`; got `" &
        byId("status").text & "`"
    expectThat isFailing(), "status shows failure"
    expectThat not byId("suggest").disabled.to(bool), "button asks again"
    expectThat tiles() == tiles_example, "suggestions stay as they are"
    look("with status of `" & code & "`")
  CODE_STUB = ""
  ended "Text left empty asks nothing and says so under field, and status names why each ask failed"

  # Ask where runtime gives no `sample`, then where answer holds no gismu.
  let use = WINDOW.claude.use
  WINDOW.claude.use = proc(name: cstring): JsObject = resolved(JsObject(nil))
  let changed = textChanged(byId("status"), byId("status").textContent.to(cstring))
  discard byId("form").requestSubmit()
  await changed
  expectThat byId("status").text == Message.StatusRuntimeNone.words(LANGUAGE_PAGE),
    "status says that view cannot ask"
  WINDOW.claude.use = use
  look("with no `sample`")
  ANSWER_GIVEN = "{\"tags\": []}"
  let answered = textChanged(byId("status"), cstring(Message.StatusAsking.words(LANGUAGE_PAGE)))
  discard byId("form").requestSubmit()
  await answered
  expectThat byId("status").text == Message.StatusAnswerNone.words(LANGUAGE_PAGE),
    "status says that answer held no gismu"
  expectThat tiles().len == 0 and cardRaw().len > 0, "no tile, and report opens"
  expectThat not byId("card").contains(DOCUMENT.activeElement).to(bool),
    "focus stays where person has it, since page opened report by itself"
  ANSWER_GIVEN = ANSWER_STUB
  ended "Status names view that cannot ask, and answer that holds no gismu"


proc checkRuntime() {.async.} =
  ## Submit text to stub, then check toggles, report and request, then keep gismu as tags.
  ##   Key repeats while it is held, so suite presses it twice before stub answers.
  let
    changed = textChanged(byId("status"), cstring(Message.StatusAsking.words(LANGUAGE_PAGE)))
    count_before = COUNT_ASKED
  for _ in 1..2: byId("text").press("Enter", Held.Control)
  await changed
  expectThat COUNT_ASKED == count_before + 1, "key held asks once; got `" &
      $(COUNT_ASKED - count_before) & "` asks"
  expectThat cardRaw() == "", "report of ask before goes, since answer now is other one"
  expectThat tiles() == @[("purdi", "garden", "85%"), ("barda", "big `one`", "")],
    "tiles are gismu reader kept, each once, with confidence where model gave one; got `" &
        $tiles() & "`"
  expectThat pressed().len == 0, "no gismu kept as tag before person keeps it"
  expectThat byId("status").text == LANGUAGE_PAGE.statusKept(2), "status counts tiles"
  expectThat not isFailing(), "status of answer shows no failure"
  for (line, share) in zip(all("#tiles .line"), @[0.85, 0.0]):
    let
      whole = line.getBoundingClientRect()
      filled = line.querySelector(cstring("i")).getBoundingClientRect()
    expectThat filled.height.to(float) > 0 and
        abs(filled.width.to(float) - share * whole.width.to(float)) < 1,
      "bar is filled as far as confidence goes; got `" & $filled.width.to(float) & "` px of `" &
          $whole.width.to(float) & "`, `" & $filled.height.to(float) & "` px high"
  expectThat not isShown("example"), "note of example hides"
  choose("report")
  expectThat cardRaw() == toShownAnswer(LANGUAGE_PAGE, TEXT_ASKED, ANSWER_STUB, MODEL_STUB).report,
    "report is that of reader"
  expectThat texts("#card .title") == @[Message.ReportTitle.words(LANGUAGE_PAGE)], "card names it"
  expectThat all("#card .title")[0].isFocused, "card person asked for takes focus"
  look("with report on card")
  let (box, width) = (byId("side").getBoundingClientRect(), DOCUMENT.body.clientWidth.to(int))
  expectThat box.width.to(float) >= float(min(width, WIDTH_SIDE_RAW)) - 1 and
      box.left.to(float) >= 0, "report has width to stand in; got `" & $box.width.to(float) & "`"
  ended "Answer of `sample` shows each gismu reader keeps, with gloss and confidence"

  # Read request page made.
  expectThat PROMPT_ASKED == TEXT_ASKED.toPassage.toPromptAlone, "prompt is that of CLI"
  expectThat $OPTIONS_ASKED.model.to(cstring) == MODEL_PAGE, "model named"
  expectThat $OPTIONS_ASKED.effort.to(cstring) == $EFFORT_PAGE, "effort named"
  expectThat $OPTIONS_ASKED.modelTier.to(cstring) == TIER_PAGE, "tier named"
  ended "Page asks `sample` once, with prompt of CLI, model, tier and effort it names"

  # Keep one gismu, then rest, then drop one again.
  discard tile("barda").click()
  expectThat texts("#tags .chip") == @["barda"], "tile clicked is tag of thing"
  expectThat pressed() == @["barda"], "tile shows it kept"
  expectThat byId("card").querySelector(cstring(".title")).text == "barda", "card reads it"
  discard byId("keep").click()
  expectThat texts("#tags .chip") == @["barda", "purdi"], "keep all adds rest, in order"
  expectThat not isShown("keep"), "keep all hides once each is kept"
  discard tile("barda").click()
  expectThat texts("#tags .chip") == @["purdi"], "second click drops tag again"
  ended "Each tile keeps its gismu as tag, or drops it, and keep all keeps each"

  # Read what storage and card say of suggestion each tag came from.
  discard tile("barda").click()
  const text_kept = "(.nif27)\n(.lang \"rictadni-1\")\n" &
      "(dacti \"notes/text.md\" (tcita \"purdi\" \"garden\" 85) " &
      "(tcita \"barda\" \"big `one`\"))\n"
    #  Hold index as its file spells it, written apart from code of page.
  expectThat storageText() == text_kept, "storage keeps gloss and confidence; got `" &
      storageText() & "`"
  discard all("#tags .chip")[1].click()
  expectThat texts("#card .suggested") == @[LANGUAGE_PAGE.cardSuggested("big `one`", none(int))],
      "card names gloss alone where model gave no confidence; got `" &
      $texts("#card .suggested") & "`"
  discard all("#tags .chip")[0].click()
  expectThat not all("#card .suggested")[0].hidden.to(bool) and
      texts("#card .suggested") == @[LANGUAGE_PAGE.cardSuggested("garden", some(85))],
      "card names gloss and confidence; got `" & $texts("#card .suggested") & "`"
  let act = all("#card .actions button")[0]
  discard act.click()
  expectThat all("#card .suggested")[0].hidden.to(bool), "line goes once button drops tag"
  discard act.click()
  expectThat not all("#card .suggested")[0].hidden.to(bool), "line comes back as it is kept again"
  DOCUMENT.body.press("/")
  typeInto("query", "one")
  expectThat rows() == @["notes/text.md"], "menu finds thing by word of gloss of `barda`"
  byId("query").press("Escape")
  discard all("#tags .remove")[1].click()
  tagTyped("purdi")
  expectThat all("#card .suggested")[0].hidden.to(bool), "tag person typed came from no suggestion"
  expectThat "(tcita \"purdi\"))" in storageText(), "nor in storage; got `" & storageText() & "`"
  ended "Tag kept from suggestion holds its gloss and confidence, and tag typed holds neither"

  # Press Control with Enter in field of tags, then in menu: each does one act, and never two.
  let (tags, count) = (texts("#tags .chip"), COUNT_ASKED)
  typeInto("entry", TAG_STORED)
  let asked = textChanged(byId("status"), cstring(Message.StatusAsking.words(LANGUAGE_PAGE)))
  byId("entry").press("Enter", Held.Control)
  await asked
  expectThat texts("#tags .chip") == tags, "words typed stay words, since keys ask for gismu"
  expectThat COUNT_ASKED == count + 1, "keys ask once"
  typeInto("entry", "")
  DOCUMENT.body.press("/")
  byId("query").press("Enter", Held.Control)
  expectThat isShown("palette-back"), "keys choose no row of menu"
  # Page counts ask only after wait, and turns button off at once.
  expectThat not byId("suggest").disabled.to(bool), "keys ask nothing from menu"
  byId("query").press("Escape")
  ended "`Ctrl+Enter` asks for gismu, and does no other act beside it"

  # Take gloss that holds no space: page shows it whole, and never scrolls sideways.
  let gloss = "g".repeat(LENGTH_GLOSS_LONG)
  ANSWER_GIVEN = "{\"tags\": [{\"gismu\": \"purdi\", \"gloss\": \"" & gloss & "\"}]}"
  let glossed = textChanged(byId("tiles"), byId("tiles").textContent.to(cstring))
  byId("text").press("Enter", Held.Meta)
  await glossed
  expectThat tiles() == @[("purdi", gloss, "")], "tile holds gloss whole"
  checkWidth("with long gloss")
  look("with long gloss")
  ANSWER_GIVEN = ANSWER_STUB
  ended "Gloss that holds no space wraps inside its tile"

  # Ask with panel of times open: wait for model stands in row of its own.
  #   Stub lets frames pass, so wait is longer than work of page and would set scale of bars.
  #   Its answer is tall, so page is longer than window and its end would stand under panel.
  FRAMES_WAITED = 10
  ANSWER_GIVEN = "{\"tags\": [" & GISMU_TALL.mapIt("{\"gismu\": \"" & it & "\", \"gloss\": \"" &
      gloss & "\"}").join(", ") & "]}"
  choose("times")
  byId("text").press("Enter", Held.Control)
  while works().len < 3: await textChanged(byId("profile-acts"), cstring("\0"))
  expectThat works() == @["Ask", "Claude", "Answer"], "panel shows each act of ask; got `" &
      $works() & "`"
  expectThat parts("Claude").len == 0, "wait for model takes no bar, since it is no work of page"
  expectThat abs(["Ask", "Answer"].mapIt(it.parts.foldl(a + b[1], 0.0)).max - 100) < 1,
    "longest work of page fills its row, however long wait is"
  expectThat tiles().len == GISMU_TALL.len, "law covers page longer than window"
  if isShown("card"): closeCardSuite()  # sidebar covers panel in small window
  for control in all("#tiles button, #suggest, #keep"):
    expectThat control.isHeld, "panel leaves `" & control.text & "` free"
  discard WINDOW.scrollTo(0, 0)
  look("with times of ask")
  choose("times")
  FRAMES_WAITED = 0
  ANSWER_GIVEN = ANSWER_STUB
  ended "Panel of times shows wait for model apart from work of page"

  # Open other thing while model answers, for text and for refusal: neither comes to that thing.
  #   Each wait is count of frames, since page that is right may change nothing.
  template passFrames(count: int) =
    ## Let count of frames pass.
    for _ in 1..count: await nextFrame()

  FRAMES_WAITED = 10
  for (k, code, frames_allowed) in [(0, "", 0), (1, "rate_limited", 0), (2, "", FRAMES_WAITED)]:
    CODE_STUB = code
    FRAMES_ALLOWED = frames_allowed
    let count = COUNT_ASKED
    byId("text").press("Enter", Held.Control)
    await nextFrame()
    expectThat byId("suggest").disabled.to(bool), "page asks"
    byId("menu-open").clickFocused
    discard all("#samples .chip")[k].click()
    passFrames(3 * FRAMES_WAITED)
    expectThat COUNT_ASKED == count + int(frames_allowed == 0),
      "page asks nothing for text that went before person allowed it"
    expectThat tiles().len == 0, "gismu of text before stay out; got `" & $tiles() & "`"
    expectThat byId("status").text == LANGUAGE_PAGE.statusRuntime(MODEL_PAGE, $EFFORT_PAGE),
      "status is that of new thing; got `" & byId("status").text & "`"
    expectThat not byId("suggest").disabled.to(bool), "person can ask for new thing"
  CODE_STUB = ""
  FRAMES_ALLOWED = 0

  # Open sample in front again, over other text: gismu and answer of that text go with it.
  #   First time answer shows already, and second time it is still to come.
  let status_ready = LANGUAGE_PAGE.statusRuntime(MODEL_PAGE, $EFFORT_PAGE)
  for is_answered in [true, false]:
    typeInto("text", TEXT_ASKED)
    byId("text").press("Enter", Held.Control)
    passFrames(if is_answered: 3 * FRAMES_WAITED else: 1)
    expectThat tiles().len == (if is_answered: 2 else: 0), "law covers answer that shows, and wait"
    byId("menu-open").clickFocused
    discard all("#samples .chip").filterIt(it.text == nameInFront())[0].click()
    passFrames(3 * FRAMES_WAITED)
    expectThat tiles().len == 0 and not isShown("keep"),
      "gismu of text that sample replaced go; got `" & $tiles() & "`"
    expectThat byId("status").text == status_ready, "status is that of sample; got `" &
        byId("status").text & "`"
  ended "Sample opened again takes no gismu of text that it replaced"

  # Ask for new thing while model still answers for last one: page shows answer for new thing alone.
  byId("text").press("Enter", Held.Control)
  await nextFrame()
  byId("menu-open").clickFocused
  discard all("#samples .chip")[0].click()
  FRAMES_WAITED = 40
  byId("text").press("Enter", Held.Control)
  passFrames(FRAMES_WAITED div 2)
  expectThat tiles().len == 0 and byId("suggest").disabled.to(bool),
    "answer for text before ends no ask for new one"
  passFrames(FRAMES_WAITED)
  expectThat tiles().len == 2 and not byId("suggest").disabled.to(bool), "answer for new one shows"
  FRAMES_WAITED = 0
  ended "Answer comes to thing whose text was asked about, and to no other one"


proc checkAnswered() =
  ## Check run of server that kept gismu: tiles, status and report, then keep each as tag.
  expectThat tiles() == @[("purdi", "garden (wall)", "85%"), ("barda", "big", "")],
    "tiles are suggestions of NIF, with confidence where one has it; got `" & $tiles() & "`"
  expectThat byId("status").text == LANGUAGE_PAGE.statusKept(2), "status counts tiles"
  expectThat not isFailing(), "status of answer shows no failure"
  expectThat not isShown("card"), "report stays closed, since status says enough"
  expectThat isShown("profile"), "setting of last visit shows panel of times"
  expectThat byId("menu-open").querySelector(cstring("kbd")).text == "F9" and
      byId("menu-open").attribute("aria-keyshortcuts") == "F9", "button names key of last visit"
  DOCUMENT.body.press("/")
  expectThat not isShown("palette-back"), "key that text gives to nothing does nothing"
  DOCUMENT.body.press("F9", code = "F9")
  expectThat isShown("palette-back"), "key of last visit opens menu"
  discard all("#found .row[data-act=\"times\"]")[0].click()
  expectThat not isShown("profile"), "act of menu hides panel"
  expectThat settingsKept() == SETTINGS_KEPT.replace("(times on)", "(times off)"),
    "act rewrites one value, and leaves each other byte; got `" & settingsKept() & "`"
  ended "Settings and keys of last visit hold from load on, and act changes one value of their text"
  DOCUMENT.body.press("F9", code = "F9")
  discard all("#found .row[data-act=\"report\"]")[0].click()
  expectThat cardRaw() == REPORT_ANSWERED, "report of child shown whole"
  expectThat not isShown("example"), "note of example hides"
  for line in texts("p"):
    expectThat "Claude" notin line, "no line names Claude, as server can ask other; got `" &
        line & "`"
  DOCUMENT.body.press("F9", code = "F9")
  typeInto("query", Message.SuggestedKeep.words(LANGUAGE_PAGE))
  byId("query").press("Enter")
  expectThat texts("#tags .chip") == @["purdi", "barda"], "keep all keeps each, from menu too"
  expectThat cardRaw() == REPORT_ANSWERED, "report stays open, since tags change none of it"
  ended "Run of server that kept gismu shows each with gloss and confidence, and each is kept"


proc checkKeptNone(message: Message) =
  ## Check run of server that gave no tile: its status, and report, which opens.
  expectThat tiles().len == 0, "no tile"
  expectThat byId("status").text == message.words(LANGUAGE_PAGE), "status says why; got `" &
      byId("status").text & "`"
  expectThat isFailing(), "status shows failure"
  expectThat REPORT_ANSWERED in cardRaw(), "report of child opens, since it says why"
  ended "Run of server that gives no gismu says why"


proc checkServed() =
  ## Check run of server that exits 2: its exit, report, and no gismu.
  expectThat tiles().len == 0, "no tile, since child printed none"
  DOCUMENT.body.press("/")
  expectThat acts() == @["report", "lines", "times", "settings"],
    "menu offers no command, since thing holds no tag"
  byId("query").press("Escape")
  expectThat byId("status").text == LANGUAGE_PAGE.statusRefused(CODE_SERVED),
    "status names exit"
  expectThat isFailing(), "status shows failure"
  expectThat cardRaw() == REPORT_SERVED, "report of child opens whole, since it says why"
  expectThat not isShown("example"), "note of example hides"
  expectThat nameInFront() == NAME_TAGGED, "thing in front when form posted stays; got `" &
      nameInFront() & "`"
  ended "Run of server that exits 2 shows its exit and report, no gismu, and thing asked about"

  # Tag thing where storage holds text page cannot read, which `tagger` refuses to write over.
  expectThat isShown("warning") and "cannot read" in byId("warning").text,
    "page says it cannot read index kept"
  tagTyped(WORDS_TAGGED[0])
  expectThat isShown("warning"), "page still says so after tag"
  expectThat texts("#tags .chip") == @[WORDS_TAGGED[0]], "page still tags, for this visit"
  expectThat storageText() == TEXT_UNREAD, "storage keeps text page cannot read"
  ended "Index page cannot read stays in storage as it is, and page says so"


proc checkExample() =
  ## Check worked example, kept index, and models named.
  let shown = toShownAnswer(LANGUAGE_PAGE, byId("example-text").text, byId("example-answer").text,
      LUT_MODEL_BY_SERVICE[Service.Claude])
  expectThat shown.suggestions.len > 0, "worked example keeps gismu"
  expectThat shown.suggestions.allIt(it.confidence.isSome), "law covers confidence of each"
  expectThat tiles() == shown.suggestions.toTiles, "tiles of worked example; got `" & $tiles() & "`"
  expectThat $byId("text").value.to(cstring) == byId("example-text").text, "text in box"
  expectThat byId("status").text == Message.StatusServer.words(LANGUAGE_PAGE), "status names server"
  expectThat isShown("example"), "note of example shows"
  expectThat nameInFront() == NAME_STORED, "thing in front by default"
  expectThat texts("#tags .chip") == @[TAG_STORED], "tags of thing come from index kept"
  expectThat pressed() == @[TAG_STORED], "tile of tag already kept shows it kept"
  let model_command = LUT_MODEL_BY_SERVICE[Service.Claude]
  expectThat texts("#note-models code") == @[MODEL_PAGE, $EFFORT_PAGE, "suggester", model_command,
      $EFFORT_DEFAULT], "note names each model and effort"
  for selector in ["html", ".page"]:
    expectThat DOCUMENT.querySelector(cstring(selector)).attribute("lang") == $LANGUAGE_PAGE,
      "`" & selector & "` names language of page"
  expectThat all("#tiles .gloss").allIt(it.attribute("lang") == "en"), "gloss names its language"
  ended "Page without runtime shows worked example by same reader, index kept, and models asked"


proc checkFaces() {.async.} =
  ## Check page asks for each of its font faces by itself, before person acts.
  ##   Browser asks for face only once text is drawn with it, so first card would wait for one.
  ##   Face that is asked for and fails is finding of `tools/drive/collector.nim`.
  await painted()
  let faces = DOCUMENT.fonts.toArray.to(seq[JsObject])
  expectThat faces.len > 0, "page holds font faces of its own"
  for face in faces:
    expectThat $face.status.to(cstring) != "unloaded", "face is asked for before first act; got `" &
        $face.family.to(cstring) & " " & $face.weight.to(cstring) & "`, which waits for its text"
  ended "Page asks for each font face once it is painted, so no act waits for one"


proc checkBar() {.async.} =
  ## Check page that scrolls to something leaves it clear of bar, before any card opens.
  ##   Bar of phone takes more rows once notice stands in it.
  let (bar, notice) = (all(".bar")[0], byId("notice"))
  for told in ["", "datni vreji cmene ".repeat(4)]:
    notice.textContent = cstring(told)
    await painted()
    await painted()
    let depth = ($WINDOW.getComputedStyle(DOCUMENT.documentElement).scrollPaddingTop.to(cstring))
        .lengthRead
    expectThat depth > bar.offsetHeight.to(float), "page keeps room for bar; got `" & $depth &
        "` px for `" & $bar.offsetHeight.to(int) & "`"
  notice.textContent = cstring""
  ended "Page scrolls nothing behind bar, however many rows its notice takes, before first card"


proc checkFront() =
  ## Check front of page shows thing, its tags, its text and gismu suggested, and no more control.
  ##   Links of path over name of page stand outside list, since koch gives them (`placePage`).
  ##     Title gives each page above, so new page above this one changes no test here.
  let above = ($DOCUMENT.title.to(cstring)).split(" › ")[0..^2]
  expectThat texts(".bar a") == @above,
    "path links each page above this one, in order; got `" & $texts(".bar a") & "`"
  let whole = texts(".bar .place")[0] & " › " & texts(".bar .brand > :first-child")[0]
  expectThat $DOCUMENT.title.to(cstring) == whole, "tab shows whole path; got `" & whole & "`"
  var controls: seq[string]
  for element in all("button, input, textarea, summary, a"):
    if not element.isDrawn: continue
    if element.closest(cstring("#tags, #tiles, .bar nav")).isNull:
      controls.add $element.id.to(cstring)
  expectThat controls == @CONTROLS_FRONT, "front holds its controls alone; got `" & $controls & "`"
  expectThat byId("start").isDrawn, "line under text says what click does"
  discard all("#tags .chip")[0].click()
  expectThat not byId("start").isDrawn, "line goes once card opens"
  DOCUMENT.body.press("Escape")
  expectThat not byId("start").isDrawn, "line stays away once card closes, since person saw one"
  ended "Front holds thing, its tags, its text and gismu suggested, and every other act is in menu"


proc buttonSettings(message: Message): JsObject =
  ## Find button of card of settings by its words; null where card offers none such.
  for button in all("#card .actions button"):
    if button.text == message.words(LANGUAGE_PAGE): return button


proc checkSettingsFirst() =
  ## Open settings before any change of them: no button brings back text that nobody replaced.
  choose("settings")
  expectThat buttonSettings(Message.SettingsBefore).hidden.to(bool), "nothing stands to bring back"
  closeCardSuite()
  ended "Settings of new person have no text of before"


proc checkTags(name: string) =
  ## Check page shows and keeps index `run` gives, with thing of name in front.
  let
    resource = INDEX_EXPECTED.resource(name)
    tags = if resource.isSome: resource.get.tags.mapIt($it) else: @[]
  expectThat nameInFront() == name, "thing in front is `" & name & "`"
  expectThat texts("#tags .chip") == tags, "tags are those of `run`, in form it prints; got `" &
      $texts("#tags .chip") & "` for `" & $tags & "`"
  expectThat storageText() == INDEX_EXPECTED.toNif, "storage keeps index as index file holds it"


proc checkTagging() {.async.} =
  ## Tag thing through page, then words `tag` refuses, then thing of no name.

  # Read words over field of tags: they show while it is empty alone.
  for (value, shown) in [("", 1.0), ("datni", 0.0), ("", 1.0)]:
    typeInto("entry", value)
    expectThat ghost("entry") == shown, "words over field of `" & value & "`; got `" &
        $ghost("entry") & "`"
  ended "Words over field of tags show while it is empty, and go as person types"

  # Tag thing of new name with gismu and lujvo, as `tag` of `tagger` does.
  typeInto("name", NAME_TAGGED)
  expectThat texts("#tags .chip").len == 0, "new thing holds no tag"
  tagTyped(WORDS_TAGGED.join(" "))
  INDEX_EXPECTED = run(@["tag", NAME_TAGGED] & @WORDS_TAGGED, INDEX_EXPECTED).index.get
  checkTags(NAME_TAGGED)
  checkProblems([])
  expectThat $byId("entry").value.to(cstring) == "", "field empties once words are tags"
  checkNotice(some(Message.NoticeKept))
  expectThat texts("#tags .remove .hidden-text") ==
      texts("#tags .chip").mapIt(LANGUAGE_PAGE.tagRemove(it).bare), "each `×` names its tag"
  ended "Words typed tag thing in front as `tag` does, and index is kept"

  # Tag thing with word it holds: index stays, and notice says so.
  tagTyped(WORDS_TAGGED[0])
  checkTags(NAME_TAGGED)
  checkNotice(some(Message.NoticeHeld))
  ended "Word that thing holds as tag changes nothing, and page says so"

  # Refuse every word where one is no tag, and say why, as `tag` of `tagger` does.
  tagTyped(WORDS_REFUSED.join(" "))
  let refused = run(@["tag", NAME_TAGGED] & @WORDS_REFUSED, INDEX_EXPECTED)
  expectThat refused.code == 1 and refused.index.isNone, "`tag` refuses words whole"
  checkProblems([("entry", refused.report.unmarked)])  # report of `tag`
  byId("entry").press("Enter")
  checkProblems([("entry", refused.report.unmarked)])  # said once, however often person tries
  expectThat WORDS_REFUSED[1] in texts("#entry-problem code"), "word refused shows as code"
  checkNotice(none(Message))
  expectThat $byId("entry").value.to(cstring) == WORDS_REFUSED.join(" "), "field keeps words"
  checkTags(NAME_TAGGED)
  expectThat byId("card").className.to(cstring) == "card problem", "card shows problem"
  expectThat byId("card").querySelector(cstring(".title")).text == "qwzx",
    "card reads first word refused"

  # Tag thing by other act, then change its name: line stays while words refused do, and no longer.
  discard tile(TAG_STORED).click()
  typeInto("name", NAME_THIRD)
  typeInto("name", NAME_TAGGED)
  checkProblems([("entry", refused.report.unmarked)])
  discard all("#tags .remove")[^1].click()
  typeInto("entry", WORDS_REFUSED[0])
  checkProblems([])
  checkTags(NAME_TAGGED)
  ended "Words where one is no tag tag nothing, and page says why as `tag` does, till they change"

  # Type `-`, which stands for input on command line alone: here it is word that is no tag.
  tagTyped("-")
  checkProblems([("entry", run(["tag", NAME_TAGGED, "-"], INDEX_EXPECTED).report.unmarked)])
  expectThat byId("card").querySelector(cstring(".meaning")).text ==
      byId("entry-problem").text.strip, "line and card give one reason"
  checkTags(NAME_TAGGED)
  ended "Word `-` is refused as each other word, since page has no input to read"

  # Paste word far past length of any tag, as browser pastes it: each field takes its start alone.
  for id in ["entry", "query"]:
    if id == "query": DOCUMENT.body.press("/")
    typeInto(id, "")
    discard byId(id).focus()
    discard DOCUMENT.execCommand(cstring("insertText"), false, cstring("datni".repeat(2_000)))
    let length = ($byId(id).value.to(cstring)).len
    expectThat length == LENGTH_FIELD, "`" & id & "` takes `" & $LENGTH_FIELD &
        "` characters; got `" & $length & "`"
  byId("query").press("Escape")
  ended "Each field of words bounds what it takes, since long word reads slowly"

  # Refuse word that holds backtick, which marks code in report: page then shows report as it is.
  for word in ["a`b", "a`b`c"]:
    tagTyped(word)
    let report = run(["tag", NAME_TAGGED, word], INDEX_EXPECTED).report
    checkProblems([("entry", report)])
    expectThat byId("card").querySelector(cstring(".meaning")).text == report.strip,
      "card says why whole"
    DOCUMENT.body.press("/")
    typeInto("query", word)
    expectThat texts("#terms li")[0] == run(["find", word], INDEX_EXPECTED).report.strip,
      "search says how term reads whole"
    byId("query").press("Escape")
  ended "Word that holds backtick shows whole in each report"

  # Tag thing whose name index cannot hold, which `tag` of `tagger` refuses with its usage.
  let problem_name = ("name", Message.ProblemName.words(LANGUAGE_PAGE))
  typeInto("name", "")
  tagTyped(WORDS_TAGGED[0])
  expectThat run(["tag", "", WORDS_TAGGED[0]], INDEX_EXPECTED).code == 2, "`tag` refuses name"
  checkProblems([problem_name])
  expectThat $byId("entry").value.to(cstring) == WORDS_TAGGED[0], "field keeps words for later"
  look("with name asked for")
  expectThat texts("#tags .chip").len == 0, "nothing is tagged"
  expectThat storageText() == INDEX_EXPECTED.toNif, "index stays as it is"
  typeInto("name", NAME_TAGGED)
  checkProblems([])
  ended "Thing of no name takes no tag, and page asks for its name till it has one"

  # Fail in each field while page is scrolled past it: line stands under its own field, in view.
  #   Text comes last here, though its field is lowest, since worked example fills it.
  #   Gismu opens card too, and text wraps beside it one frame later: no card stands open before, and
  #     suite reads line after that frame.
  let
    problem_entry = ("entry",
      run(["tag", NAME_TAGGED, WORDS_REFUSED[1]], INDEX_EXPECTED).report.unmarked)
    text = $byId("text").value.to(cstring)
  typeInto("entry", WORDS_REFUSED[1])
  DOCUMENT.body.style.minHeight = cstring("300vh")
  for (id, problems) in [("entry", @[problem_entry]), ("name", @[problem_name, problem_entry]),
      ("text", @[problem_name, problem_entry,
      ("text", Message.ProblemText.words(LANGUAGE_PAGE))])]:
    if id == "name": typeInto("name", "")
    if id == "text": typeInto("text", "")
    if isShown("card"): closeCardSuite()
    await painted()
    discard WINDOW.scrollTo(0, DOCUMENT.body.scrollHeight)
    expectThat byId(id).getBoundingClientRect().bottom.to(float) < 0, "law covers `" & id &
        "` out of view"
    case id
    of "entry": byId("entry").press("Enter")
    of "name": discard tile(TAG_STORED).click()
    else: DOCUMENT.body.press("Enter", Held.Control)
    checkProblems(problems)
    await painted()
    let
      line = byId(id & "-problem")
      box = line.getBoundingClientRect()
    expectThat line.contains(DOCUMENT.elementFromPoint(box.left.to(float) + 1,
        box.top.to(float) + 1)).to(bool), "line of `" & id & "` comes into view; got `" &
        $box.top.to(float) & "` under bar of `" & $all(".bar")[0].offsetHeight.to(int) & "`"
  look("with three fields wrong")
  DOCUMENT.body.style.minHeight = cstring("")
  discard WINDOW.scrollTo(0, 0)
  typeInto("name", NAME_TAGGED)
  typeInto("entry", "")
  typeInto("text", text)
  checkProblems([])
  ended "Each field says what is wrong with it under itself, and act that fails brings it to view"


proc checkCard() =
  ## Read tag chosen, English and its meanings, then act from card.

  # Read tag chosen, as `read` of `tagger` explains it.
  discard all("#tags .chip")[1].click()
  let explanation = toExplanation(texts("#tags .chip")[1])
  expectThat isShown("card"), "card shows"
  expectThat byId("card").querySelector(cstring(".title")).text == explanation.preferred,
    "title is preferred form"
  expectThat texts("#card .kind") == @[LANGUAGE_PAGE.cardLujvo(explanation.glosses.len)],
    "card names lujvo, and counts its words"
  expectThat texts("#card .close .hidden-text") == @[Message.CardClose.words(LANGUAGE_PAGE)],
    "`×` of card says that it closes card"
  expectThat texts("#card .key") == @[explanation.glosses.mapIt(it.keyword).join(" · ")],
    "key is English of each word"
  expectThat texts("#card .part")[0] == LANGUAGE_PAGE.cardTag(explanation.tanru).bare,
    "first line under it is tanru"
  expectThat texts("#card .places th") == explanation.glosses.mapIt(it.word), "each word of tag"
  expectThat all("#card .places th").allIt(it.linesDrawn == 1), "each word stands on one line"
  expectThat texts("#card .places td") == explanation.glosses.mapIt(it.definition),
    "definition of each word"
  expectThat all("#card .key, #card .places td").allIt(it.attribute("lang") == "en"),
    "English names itself"
  ended "Tag chosen opens card of what `read` explains of it"

  # Read lujvo in form person writes, which card names beside its rafsi.
  tagTyped(WORD_WRITTEN)
  let written = toExplanation(WORD_WRITTEN)
  expectThat written.text != written.preferred and written.spelled.len > 0, "law covers both lines"
  expectThat texts("#card .part:not([hidden])") == @[
      LANGUAGE_PAGE.cardTag(written.tanru), LANGUAGE_PAGE.cardWritten(written.text),
      LANGUAGE_PAGE.cardSpelled(written.spelled)].mapIt(it.bare),
    "card names form written and its rafsi"
  ended "Card of lujvo names form written, and rafsi that spell it"

  # Read English typed, and read meaning it leads to in turn.
  tagTyped(QUERY_ENGLISH)
  let english = toExplanation(QUERY_ENGLISH)
  expectThat byId("card").querySelector(cstring(".meaning")).text == english.refusal.unmarked,
    "card says why word is no tag"
  expectThat texts("#card .kind") == @[Message.CardRefused.words(LANGUAGE_PAGE)],
    "card says that word is no tag"
  look("with meanings on card")
  expectThat texts("#card .meanings button").len == english.meanings.len,
    "card offers each meaning English leads to"
  expectThat all("#card .meanings [lang=\"en\"]").len == english.meanings.len,
    "English of each meaning names its language"
  expectThat all("#card .meanings button")[0].ink == DOCUMENT.body.ink,
    "meaning shows as text, and never as problem"
  for k, meaning in english.meanings:
    tagTyped(QUERY_ENGLISH)
    discard all("#card .meanings button")[k].click()
    let (preferred, read) = ($Tag(words: meaning.words), texts("#card .title"))
    expectThat read == @[preferred],
      "card reads meaning chosen; got `" & $read & "` for `" & preferred & "`"
  ended "English typed opens card of each meaning it leads to, and each reads in turn"

  # Keep tag card reads, then drop it again, each by button of card.
  let read = $byId("card").querySelector(cstring(".title")).text
  discard all("#card .actions button")[0].click()
  INDEX_EXPECTED = run(["tag", NAME_TAGGED, read], INDEX_EXPECTED).index.get
  checkTags(NAME_TAGGED)
  expectThat read in texts("#tags .chip"), "tag of card is tag of thing"
  expectThat texts("#card .actions button")[0] == LANGUAGE_PAGE.cardDrop(NAME_TAGGED),
    "button drops it"
  discard all("#card .actions button")[0].click()
  INDEX_EXPECTED = run(["untag", NAME_TAGGED, read], INDEX_EXPECTED).index.get
  checkTags(NAME_TAGGED)
  expectThat texts("#card .actions button")[0] == LANGUAGE_PAGE.cardKeep(NAME_TAGGED),
    "button keeps it again"
  ended "Button of card tags thing in front as `tag` does, or drops tag as `untag` does"

  # Change name while card is open: its button acts on thing in front, and never on last one.
  typeInto("name", NAME_STORED)
  expectThat texts("#card .actions button")[0] == LANGUAGE_PAGE.cardKeep(NAME_STORED),
    "button names thing in front; got `" & texts("#card .actions button")[0] & "`"
  discard all("#card .actions button")[0].click()
  INDEX_EXPECTED = run(["tag", NAME_STORED, read], INDEX_EXPECTED).index.get
  checkTags(NAME_STORED)
  expectThat texts("#card .actions button")[0] == LANGUAGE_PAGE.cardDrop(NAME_STORED),
    "button drops it"
  discard all("#tags .remove")[^1].click()
  INDEX_EXPECTED = run(["untag", NAME_STORED, read], INDEX_EXPECTED).index.get
  checkTags(NAME_STORED)
  expectThat texts("#card .actions button")[0] == LANGUAGE_PAGE.cardKeep(NAME_STORED),
    "button follows tag removed elsewhere"
  typeInto("name", NAME_TAGGED)
  ended "Button of open card acts on thing in front, after its name and its tags change"

  # Name thing by long URL while card is open, and tag it: neither card nor page scrolls sideways.
  typeInto("name", "https://example.org/" & "a".repeat(LENGTH_NAME_LONG))
  tagTyped(TAG_STORED)
  for element in [byId("side"), all(".side-body")[0], DOCUMENT.documentElement]:
    let (width, width_drawn) = (element.clientWidth.to(int), element.scrollWidth.to(int))
    expectThat width_drawn <= width, "`" & $element.className.to(cstring) & "` is `" & $width &
        "` px wide; it draws `" & $width_drawn & "`"
  expectThat texts("#card .actions button")[0].contains("a".repeat(LENGTH_NAME_LONG)),
    "button of card names thing whole"
  look("with thing named by long URL")
  discard all("#tags .remove")[^1].click()
  typeInto("name", NAME_TAGGED)
  ended "Card and page hold thing named by long URL"

  # Find things of tag card reads, then close card by its button.
  discard tile(TAG_STORED).click()
  INDEX_EXPECTED = run(["tag", NAME_TAGGED, TAG_STORED], INDEX_EXPECTED).index.get
  expectThat texts("#card .kind") == @[Message.CardGismu.words(LANGUAGE_PAGE)], "card names gismu"
  discard all("#card .actions button")[1].click()
  expectThat isShown("palette-back"), "button opens menu"
  expectThat $byId("query").value.to(cstring) == TAG_STORED, "query is tag of card"
  expectThat rows() == run(["find", TAG_STORED], INDEX_EXPECTED).printed.mapIt(it.name),
    "rows are things tagged so"
  byId("query").press("Escape")
  discard all("#tags .remove")[^1].click()
  INDEX_EXPECTED = run(["untag", NAME_TAGGED, TAG_STORED], INDEX_EXPECTED).index.get
  checkTags(NAME_TAGGED)
  discard byId("card").querySelector(cstring(".close")).click()
  expectThat not isShown("card"), "button closes card"
  ended "Card finds things tagged so, and closes by its button"


proc checkSide() {.async.} =
  ## Press gismu suggested, and read place of sidebar, of text and of that gismu.
  ##   Page is as short as worked example leaves it, so it has no room of its own to scroll.
  ##   No press has focus before it, since Safari gives none to button that person presses.
  ##   Shared sidebar holds rest in its own suite, as each size of window and each keyboard.
  typeInto("name", NAME_BESIDE)
  discard WINDOW.scrollTo(0, 0)
  tile(TAG_STORED).scrollNearest
  await painted()
  let
    (side, text, pressed) = (byId("side"), all(".text")[0], tile(TAG_STORED))
    (width, height) = (DOCUMENT.body.clientWidth.to(float), WINDOW.innerHeight.to(float))
  proc box(element: JsObject): tuple[left, top, right, bottom: float] =
    ## Read sides of element, once it stands still.
    for moving in element.getAnimations().toArray.to(seq[JsObject]): discard moving.finish()
    let box = element.getBoundingClientRect()
    (box.left.to(float), box.top.to(float), box.right.to(float), box.bottom.to(float))
  proc depth(): float = pressed.box.top - text.box.top
    ## Read how far gismu stands under top of text.
  proc press(element: JsObject) =
    ## Press element that has no focus, as person does.
    discard DOCUMENT.activeElement.blur()
    discard element.click()
  proc checkPlace(element: JsObject; place: float; what: string) =
    ## Check element stands as far under top of window as it did.
    let top = element.box.top
    expectThat abs(top - place) < 1, what & "; got `" & $top & "` for `" & $place & "`"
  let (whole, place, depth_whole) = (text.box, pressed.box.top, depth())
  expectThat not side.isDrawn, "sidebar hides while no card is open"
  expectThat abs(whole.left + whole.right - width) < 1, "text takes whole width of window; got `" &
      $whole & "` in `" & $width & "`"

  # Open card: sidebar stands at once, then text wraps beside it under finger of person.
  press(pressed)
  expectThat side.isDrawn and text.box.right == whole.right, "sidebar shows before text wraps"
  expectThat pressed.isFocused, "press gives gismu focus, in each browser"
  await painted()
  let opened = side.box
  expectThat opened.top == 0 and abs(opened.bottom - height) < 1 and abs(opened.right - width) < 1,
    "sidebar stands at edge, as tall as window; got `" & $opened & "`"
  expectThat text.box.right <= opened.left, "text wraps beside sidebar; got `" & $text.box & "`"
  expectThat depth() > depth_whole, "law covers text that grows over gismu"
  pressed.checkPlace(place, "gismu stays under finger")
  look("with sidebar beside text")
  for is_kept in [false, true]:
    press(pressed)
    await painted()
    expectThat (TAG_STORED in pressed()) == is_kept, "next press finds gismu there too"
    pressed.checkPlace(place, "gismu stays there, kept or dropped")

  # Let text run on behind sidebar by key, then wrap again, as menu offers each.
  for (is_behind, offered) in [(true, Message.MenuWrap), (false, Message.MenuBehind)]:
    DOCUMENT.body.press("w", Held.Alt, "KeyW")
    await painted()
    expectThat (text.box.right == whole.right) == is_behind, "key changes what text does; got `" &
        $text.box & "`"
    pressed.checkPlace(place, "gismu stays where it is, behind or beside")
    expectThat (if is_behind: "(lines behind)" else: "(lines wrap)") in settingsKept(),
      "storage keeps setting; got `" & settingsKept() & "`"
    DOCUMENT.body.press("/")
    expectThat offered.words(LANGUAGE_PAGE) in texts("#found .row span:first-child"),
      "menu offers other one"
    byId("query").press("Escape")

  # Go back to each control by keyboard: bar, with two rows beside sidebar on phone, hides none.
  let scrolled = WINDOW.scrollY.to(float)
  for control in all("#name, #entry, #suggest, #tags button, #tiles button"):
    discard WINDOW.scrollTo(0, DOCUMENT.body.scrollHeight)
    expectThat control.isHeld, "bar leaves `" & control.text & "` free beside sidebar"
  discard WINDOW.scrollTo(0, scrolled)

  # Cover foot of window as keyboard does: card keeps clear of it.
  coverWindow(PART_COVERED)
  let foot = ($WINDOW.getComputedStyle(side).paddingBottom.to(cstring)).lengthRead
  expectThat abs(foot - height * PART_COVERED) < 1, "card ends over keyboard; got `" & $foot & "`"
  coverWindow(0)
  expectThat $WINDOW.getComputedStyle(side).paddingBottom.to(cstring) == "0px",
    "card takes that room again"

  # Close card: page stands as before.
  DOCUMENT.body.press("Escape")
  await painted()
  expectThat not side.isDrawn and text.box.right == whole.right, "text takes whole width again"
  pressed.checkPlace(place, "page stands as it did before card")
  ended "Sidebar comes out at edge while card is open, and text wraps beside it or runs on behind"

  # Open card from menu, where nothing of text was pressed: first thing under bar stays.
  #   Gismu is that thing here, since page scrolls it to just under depth that style keeps for bar.
  #   Bar of phone takes second row beside sidebar: thing that it covers then stands at that depth.
  let bar = all(".bar")[0]
  proc depthBar(): float = ($WINDOW.getComputedStyle(DOCUMENT.documentElement).scrollPaddingTop
      .to(cstring)).lengthRead
    ## Read depth under top of window that style keeps for bar, as it is now.
  proc underBar(place: float): float = (if place < bar.box.bottom: depthBar() else: place)
    ## Say where thing at place stands once bar grew: thing that bar covers goes to that depth.
  let reading = depthBar() + 8
  DOCUMENT.body.style.minHeight = cstring("300vh")
  discard WINDOW.scrollBy(0, pressed.box.top - reading)
  await painted()
  putClipboard((proc(text: cstring): JsObject = rejected(newJsObject())).toJs)
  let changed = textChanged(byId("card"), cstring("\0"))
  choose("copy")
  await changed
  await painted()
  expectThat side.isDrawn and abs(text.box.right - whole.right) > 1, "card of command opens"
  let held = reading.underBar
  pressed.checkPlace(held, "what person reads stays as card opens from menu")
  closeCardSuite()
  await painted()
  pressed.checkPlace(held, "what person reads stays as that card closes")

  # Open card from tag and read on, then drop that tag on card: opener is out of view, then gone.
  for is_dropped in [false, true]:
    discard WINDOW.scrollTo(0, 0)
    press(all("#tags .chip")[0])
    await painted()
    if is_dropped: press(all("#card .actions button")[0])
    await painted()
    let reading = depthBar() + 8
    discard WINDOW.scrollBy(0, pressed.box.top - reading)
    await painted()
    expectThat is_dropped or all("#tags .chip")[0].box.bottom < 0, "law covers opener out of view"
    DOCUMENT.body.press("Escape")
    await painted()
    pressed.checkPlace(reading, "what person reads stays, wherever opener of card is")
  ended "Text stays in place as card opens from menu, and as card closes far from its opener"

  # Press gismu right under bar: bar that grows beside sidebar pushes it down, and never hides it.
  #   Sidebar then leaves gap under bar, so person sees gismu whole.
  for _ in 1..2:
    discard WINDOW.scrollBy(0, pressed.box.top - bar.box.bottom - 2)
    await painted()
    let place_high = pressed.box.top
    press(pressed)
    await painted()
    pressed.checkPlace(place_high.underBar, "gismu stands under bar")
    closeCardSuite()
    await painted()
  DOCUMENT.body.style.minHeight = cstring("")
  ended "Gismu pressed right under bar stays in view as bar grows"

  # Press last gismu at foot of page, as first press of visit: line that goes leaves its room.
  let last = all("#tiles .tile")[^1]
  discard all(".page")[0].classList.remove(cstring("met"))
  discard WINDOW.scrollTo(0, DOCUMENT.body.scrollHeight)
  await painted()
  let place_last = last.box.top
  for _ in 1..2:
    press(last)
    await painted()
    last.checkPlace(place_last, "gismu at foot of page stays as card opens")
  closeCardSuite()
  await painted()
  last.checkPlace(place_last, "gismu at foot of page stays as first card closes")
  checkTags(NAME_BESIDE)
  ended "First card that closes at foot of page moves no gismu"

  # Press that gismu as its tag fills one row more, at foot of page, which has no room to scroll.
  #   Each gismu before it takes part of row, so one of them leaves too little for that tag.
  var (is_grown, added) = (false, newSeq[string]())
  for word in WORDS_ROW:
    if is_grown: break
    added.add word
    tagTyped(word)
    if isShown("card"): closeCardSuite()
    await painted()
    discard WINDOW.scrollTo(0, DOCUMENT.body.scrollHeight)
    await painted()
    let (height_before, place_row) = (byId("tags").offsetHeight.to(int), last.box.top)
    press(last)
    is_grown = byId("tags").offsetHeight.to(int) > height_before
    await painted()
    last.checkPlace(place_row, "gismu stays as its tag fills row `" & $added.len & "`")
    press(last)
    closeCardSuite()
    await painted()
  expectThat is_grown, "law covers tag that fills one row more"
  for _ in added: discard all("#tags .remove")[0].click()
  checkTags(NAME_BESIDE)
  typeInto("name", NAME_TAGGED)
  discard WINDOW.scrollTo(0, 0)
  ended "Gismu at foot of page stays as its tag fills one row more"


proc say(text: string) = hear(cstring(text), is_whole = true)
  ## Say line to page, as person who speaks does.


proc saidState(): string = byId("heard-state").text
  ## Read what page says over itself of hearing person.


proc isHearing(): bool =
  ## Test button says that page listens.
  result = byId("voice").attribute("aria-label") == Message.VoiceStop.words(LANGUAGE_PAGE)
  expectThat byId("voice").classList.contains(cstring"on").to(bool) == result,
    "button shows what it says"


proc checkVoice() =
  ## Say lines, buttons and places in lists, and do by voice what other tests do by hand.
  ##   Stand-in hears for browser (`voice.nim`), so it holds page and no recognition of speech.
  typeInto("name", NAME_BESIDE)

  # Show guess of speech, which does nothing yet, then do line once it is whole.
  expectThat isShown("voice") and not isHearing() and saidState().len == 0, "page hears nobody yet"
  discard byId("voice").click()
  expectThat isHearing() and startsHeard() == 1 and $languageHeard() == "en-US",
    "page listens from press"
  expectThat saidState() == Message.VoiceListening.words(LANGUAGE_PAGE), "page says what to say"
  let tags = texts("#tags .chip")
  hear("tag per", is_whole = false)
  expectThat byId("heard-words").text == "tag per" and texts("#tags .chip") == tags,
    "guess shows, and does nothing"
  look("with voice heard")
  say("Tag purdi.")
  INDEX_EXPECTED = run(["tag", NAME_BESIDE, "purdi"], INDEX_EXPECTED).index.get
  checkTags(NAME_BESIDE)
  let tagged = INDEX_EXPECTED
  INDEX_EXPECTED = run(["untag", NAME_BESIDE, "purdi"], INDEX_EXPECTED).index.get
  say("undo")
  checkTags(NAME_BESIDE)
  say("Redo.")
  INDEX_EXPECTED = tagged
  checkTags(NAME_BESIDE)
  say("untag purdi")
  INDEX_EXPECTED = run(["untag", NAME_BESIDE, "purdi"], INDEX_EXPECTED).index.get
  checkTags(NAME_BESIDE)
  closeCardSuite()
  ended "Line that person says does what same line of menu does"

  # Read English, take meaning by its place, then press button of card by part of its words.
  say("read " & QUERY_ENGLISH)
  let meanings = texts("#card .meanings [lang=\"jbo\"]")
  expectThat meanings.len > 1, "law covers word with meanings to choose from"
  say("take two")
  expectThat texts("#card .title") == @[meanings[1]], "place in list names meaning"
  say("okay")
  checkTags(NAME_BESIDE)
  INDEX_EXPECTED = run(["tag", NAME_BESIDE, meanings[1]], INDEX_EXPECTED).index.get
  for _ in 1..2:
    say("keep it")
    checkTags(NAME_BESIDE)
  say(LANGUAGE_PAGE.cardDrop(NAME_BESIDE).bare.toWords[0..1].join(" "))
  INDEX_EXPECTED = run(["untag", NAME_BESIDE, meanings[1]], INDEX_EXPECTED).index.get
  checkTags(NAME_BESIDE)
  say("drop it")
  checkTags(NAME_BESIDE)
  say("take one")
  checkTags(NAME_BESIDE)
  say("close")
  expectThat not isShown("card"), "voice closes card"
  say("okay")
  expectThat not isShown("card") and not isShown("palette-back"),
    "word that person says by chance does nothing where page asks for nothing"
  checkTags(NAME_BESIDE)
  let
    glosses = texts("#tiles .tile .gloss")
    alike = glosses.filterIt(it.toWords[0] == glosses[2].toWords[0])
    (gismu, gloss) = (texts("#tiles .tile b")[^1], glosses[^1])
  expectThat alike.len == 2, "law covers two glosses that open alike; got `" & $glosses & "`"
  say(alike[0].toWords[0])
  expectThat saidState() == LANGUAGE_PAGE.voiceWhich(alike).bare and not isShown("card"),
    "page asks which one; got `" & saidState() & "`"
  look("with question of voice")
  say(gloss)
  expectThat texts("#card .title") == @[gismu] and gismu in texts("#tags .chip"),
    "gloss names gismu suggested; got `" & $texts("#card .title") & "`"
  say("undo")
  checkTags(NAME_BESIDE)
  say("never mind")

  # Answer question by place, since word that parts two buttons can be lojban; then name link.
  say("tag purdi bakni")
  say("close")
  say(LANGUAGE_PAGE.tagRemove("purdi").bare.toWords[0])
  expectThat "purdi" in saidState() and "bakni" in saidState(), "page asks which tag goes"
  say("take two")
  INDEX_EXPECTED = run(["tag", NAME_BESIDE, "purdi"], INDEX_EXPECTED).index.get
  checkTags(NAME_BESIDE)
  say("take the first")
  expectThat tiles()[0][0] in texts("#tags .chip"), "question of before has no answer any more"
  say("undo")
  say("untag purdi")
  INDEX_EXPECTED = run(["untag", NAME_BESIDE, "purdi"], INDEX_EXPECTED).index.get
  checkTags(NAME_BESIDE)
  say("close")
  let link = all(".bar a")[^1]
  say(link.text)
  expectThat link.isFocused, "page leads person to link, and leaves for none"
  ended "Voice names each button that person sees, by its words or by its place"

  # Walk menu, take row, and leave line that is none of act as query.
  say("next")
  expectThat isShown("palette-back"), "menu opens to choose from"
  let chosen = byId("query").attribute("aria-activedescendant")
  say("next")
  say("previous")
  expectThat byId("query").attribute("aria-activedescendant") == chosen, "row after row, and back"
  say("take " & $(acts().find("settings") + 1))
  expectThat texts("#card .title") == @[Message.MenuSettings.words(LANGUAGE_PAGE)],
    "place names row of menu; got `" & $texts("#card .title") & "`"
  say("close")
  say("garden gnome")
  expectThat isShown("palette-back") and $byId("query").value.to(cstring) == "garden gnome",
    "line that names nothing stays query"
  say("close")
  expectThat not isShown("palette-back"), "voice closes menu"
  for (line, id) in [("open the menu", "palette-back"), ("show settings, please", "card")]:
    say(line)
    expectThat isShown(id) and nameInFront() == NAME_BESIDE, "`" & line & "` opens what it names"
    if id == "palette-back":
      let fold = DOCUMENT.querySelector("#palette details")
      say("show " & fold.querySelector("summary").text)
      expectThat fold.open.to(bool), "voice opens fold of menu"
      fold.open = false
    say("close")
  ended "Voice walks menu, and what names nothing there is query"

  # Write text by voice, in which no word acts till person ends it; empty text, and bring it back.
  let written = $byId("text").value.to(cstring)
  say("clear")
  expectThat byId("text").value.to(cstring).len == 0, "voice empties text"
  say("Write Alice was beginning")
  expectThat saidState() == Message.VoiceWriting.words(LANGUAGE_PAGE), "page says how to end it"
  for line in ["to get very tired.", "Close", "tag cukta"]: say(line)
  say("done")
  let dictated = "Alice was beginning to get very tired. Close tag cukta"
  expectThat $byId("text").value.to(cstring) == dictated, "text holds each line; got `" &
      $byId("text").value.to(cstring) & "`"
  checkTags(NAME_BESIDE)
  expectThat saidState() == Message.VoiceListening.words(LANGUAGE_PAGE), "page listens again"
  for line in ["clear", "write over", "done", "clear"]: say(line)
  for expected in ["over", dictated]:
    say(Message.MenuRestore.words(LANGUAGE_PAGE))
    expectThat $byId("text").value.to(cstring) == expected, "voice brings each text back; got `" &
        $byId("text").value.to(cstring) & "`"
  for line in ["clear", "write good line", "wrong line", "scratch that", "done"]: say(line)
  expectThat $byId("text").value.to(cstring) == "good line", "voice takes line back; got `" &
      $byId("text").value.to(cstring) & "`"
  byId("text").value = cstring(written)
  ended "Voice writes text, empties it and brings it back"

  # Open settings, and list of files, which browser serves only after press of key.
  say("settings")
  expectThat texts("#card .title") == @[Message.MenuSettings.words(LANGUAGE_PAGE)], "act by name"
  pressRecently(false)
  say(Message.SettingsOpen.words(LANGUAGE_PAGE))
  expectThat DOCUMENT.activeElement.text == Message.SettingsOpen.words(LANGUAGE_PAGE),
    "page leads person to button that lists files"
  checkNotice(some(Message.NoticePress))
  pressRecently(true)
  say(Message.CardClose.words(LANGUAGE_PAGE))
  expectThat not isShown("card"), "label of button that shows no words names it"
  ended "Voice opens settings, and asks for one press where browser lists files"

  # End session by voice, by silence and by refusal; press that comes early waits for end.
  say("stop")
  expectThat not isHearing() and stopsHeard() == 1 and saidState().len == 0, "voice ends session"
  slowHearing(true)
  for _ in 1..3: discard byId("voice").click()
  expectThat isHearing() and startsHeard() == 2, "press before end of session waits for it"
  endHearing()
  expectThat isHearing() and startsHeard() == 3, "next session starts once last one ended"
  slowHearing(false)

  # Keep silent: page goes on to hear, and still writes; after long silence it stops, and says so.
  let written_before = $byId("text").value.to(cstring)
  say("write one")
  let state = byId("heard-state").firstChild
  failHearing("no-speech")
  endHearing()
  expectThat isHearing() and startsHeard() == 4, "page hears on after silence"
  say("two")
  expectThat ($byId("text").value.to(cstring)).endsWith(" one two"), "page writes on after silence"
  expectThat state.isConnected.to(bool), "state that stays is said once"

  # End session while page writes: words that come late still go into text, and do nothing else.
  lateHearing("close the door")
  discard byId("voice").click()
  expectThat ($byId("text").value.to(cstring)).endsWith(" one two close the door"),
    "late words go into text; got `" & $byId("text").value.to(cstring) & "`"
  expectThat not isHearing() and saidState().len == 0 and not isShown("palette-back"),
    "page that hears nobody says nothing; got `" & saidState() & "`"
  byId("text").value = cstring(written_before)
  discard byId("voice").click()
  expectThat saidState() == Message.VoiceListening.words(LANGUAGE_PAGE), "next one writes nothing"
  lateHearing("next")
  say("stop")
  expectThat isShown("palette-back") and saidState().len == 0, "late line acts, and nobody hears"
  byId("query").press("Escape")

  # Stop by bar of heard words, which stands over menu, and as page goes out of sight.
  discard byId("voice").click()
  say("menu")
  expectThat byId("heard-stop").isHeld, "person by hand reaches it over menu"
  discard byId("heard-stop").click()
  expectThat not isHearing() and isShown("palette-back"), "button of bar stops hearing alone"
  byId("query").press("Escape")
  discard byId("voice").click()
  hidePage(true)
  hidePage(false)
  expectThat not isHearing(), "page out of sight hears nobody"

  # Keep silent for long, then have browser refuse.
  discard byId("voice").click()
  for _ in 1..100: endHearing()
  expectThat not isHearing() and saidState().len > 0, "long silence ends session, and page says so"
  let ended_state = saidState()
  discard byId("heard-stop").click()
  expectThat saidState().len == 0, "person by hand takes that away"
  discard byId("voice").click()
  failHearing("not-allowed")
  endHearing()
  expectThat not isHearing() and saidState() == Message.VoiceFailed.words(LANGUAGE_PAGE) and
      saidState() != ended_state, "page says nothing hears"
  look("with voice refused")
  DOCUMENT.body.press("Escape")
  expectThat saidState().len == 0, "Escape takes that away"
  refuseHearing(true)
  DOCUMENT.body.press("l", Held.Alt, "KeyL")
  expectThat not isHearing() and saidState() == Message.VoiceFailed.words(LANGUAGE_PAGE),
    "key starts session, and page says where it is refused"
  refuseHearing(false)
  DOCUMENT.body.press("Escape")
  typeInto("name", NAME_TAGGED)
  ended "Session ends by press, word, silence or refusal, and page says so"


proc checkVoiceOpening() =
  ## Find things by voice, and open one by its place in menu.
  discard byId("voice").click()
  say("find " & TAG_STORED)
  let found = rows()
  expectThat found.len > 0 and found == run(["find", TAG_STORED], INDEX_EXPECTED).printed
      .mapIt(it.name), "voice finds as line does"
  say("take one")
  expectThat nameInFront() == found[0] and not isShown("palette-back"), "voice opens thing found"
  say("open " & NAME_TAGGED)
  expectThat nameInFront() == NAME_TAGGED, "voice names thing; got `" & nameInFront() & "`"

  # Open thing by name as speech writes it, and sample by its place.
  say("open " & NAME_STORED.toWords.join(" ").capitalizeAscii)
  expectThat nameInFront() == NAME_STORED, "voice finds name of thing by its words; got `" &
      nameInFront() & "`"
  say("sample")
  let samples = texts("#found .row")
  expectThat samples.len == all("#samples .chip").len, "each sample stands in list; got `" &
      $samples & "`"
  say("take two")
  expectThat nameInFront() in samples[1], "place names sample; got `" & nameInFront() & "`"

  # Open sample and other thing over text of person: text comes back from each.
  for line in ["sample kits", "open " & NAME_STORED]:
    byId("text").value = cstring"text of person"
    say(line)
    expectThat $byId("text").value.to(cstring) != "text of person", "`" & line & "` has other text"
    say("restore")
    expectThat $byId("text").value.to(cstring) == "text of person", "text comes back after `" &
        line & "`; got `" & $byId("text").value.to(cstring) & "`"
  typeInto("name", NAME_TAGGED)
  say("stop")
  ended "Voice finds things, and opens one by its place or by its name"


proc checkVoiceHost() {.async.} =
  ## Listen to person through host of page, which has form of its own.
  expectThat isShown("voice"), "page offers voice of host"
  discard byId("voice").click()
  expectThat isHearing() and startsHeard() == 1 and $languageHeard() == "en-US", "host listens"
  hear("menu", is_whole = false)
  expectThat not isShown("palette-back") and byId("heard-words").text == "menu", "guess shows"
  say("menu")
  expectThat isShown("palette-back"), "line of host acts"
  say("close")
  discard byId("voice").click()
  expectThat not isHearing() and stopsHeard() == 1, "press ends session"

  # End session from host, which starts next one by press alone, and refuse one.
  discard byId("voice").click()
  endHearing()
  expectThat not isHearing() and startsHeard() == 2 and saidState().len > 0,
    "page says that host stopped"
  refuseHearing(true)
  discard byId("voice").click()
  for _ in 1..3: await nextFrame()
  expectThat not isHearing() and saidState() == Message.VoiceFailed.words(LANGUAGE_PAGE),
    "page says that host refused"
  DOCUMENT.body.press("Escape")
  ended "Page hears through its host"


proc checkFocus() =
  ## Act by keyboard on each button that page then draws again, and check where focus goes.

  # Keep and drop suggestion, then keep all: focus stays on toggle, then goes to its list.
  tile(TAG_STORED).clickFocused
  expectThat tile(TAG_STORED).isFocused, "toggle keeps focus once it keeps its gismu"
  tile(TAG_STORED).clickFocused
  expectThat tile(TAG_STORED).isFocused, "toggle keeps focus once it drops its gismu"
  byId("keep").clickFocused
  expectThat byId("tiles").isFocused, "list of suggestions takes focus of button that hides"
  ended "Keyboard keeps its place in suggestions, as each is kept or dropped"

  # Act from card, read meaning in it, then close it.
  all("#tags .chip")[0].clickFocused
  all("#card .actions button")[0].clickFocused
  expectThat all("#card .actions button")[0].isFocused, "button of card keeps focus"
  discard byId("entry").focus()
  tagTyped(QUERY_ENGLISH)
  all("#card .meanings button")[0].clickFocused
  expectThat byId("card").querySelector(cstring(".title")).isFocused, "title of new card takes it"
  byId("card").querySelector(cstring(".close")).clickFocused
  expectThat byId("entry").isFocused, "field that opened card takes focus back"
  tile(TAG_STORED).clickFocused
  discard byId("card").querySelector(cstring(".close")).focus()
  byId("card").press("Escape")
  expectThat tile(TAG_STORED).isFocused, "toggle that opened card takes focus back from Escape"
  ended "Keyboard keeps its place in card, and goes back where it was once card closes"

  # Remove each tag: focus goes to button of next one, then to list once none is left.
  while texts("#tags .chip").len > 1: all("#tags .remove")[0].clickFocused
  expectThat all("#tags .remove")[0].isFocused, "button of next tag takes focus"
  all("#tags .remove")[0].clickFocused
  expectThat byId("tags").isFocused, "list takes focus once thing holds no tag"
  INDEX_EXPECTED = run(@["untag", NAME_TAGGED] &
      INDEX_EXPECTED.resource(NAME_TAGGED).get.tags.mapIt($it), INDEX_EXPECTED).index.get
  checkTags(NAME_TAGGED)
  tagTyped(WORDS_TAGGED.join(" "))
  INDEX_EXPECTED = run(@["tag", NAME_TAGGED] & @WORDS_TAGGED, INDEX_EXPECTED).index.get
  checkTags(NAME_TAGGED)
  ended "Keyboard keeps its place in tags, as each is removed"


proc checkUndoKept() =
  ## Keep every suggestion at once, and take that back as one change, with confidence of each.
  ##   Test runs before first one that opens thing, since worked example goes with that.
  let bare = INDEX_EXPECTED
  expectThat tiles().len > 1, "law covers several suggestions"
  byId("keep").clickFocused
  INDEX_EXPECTED = storageText().readIndex.index
  let kept = INDEX_EXPECTED.resource(NAME_TAGGED).get.kept
  for suggestion in tiles():
    expectThat kept.anyIt($it.tag == suggestion[0] and
        $it.confidence.get(-1) & "%" == suggestion[2]), "`" & suggestion[0] & "` has its confidence"
  let whole = INDEX_EXPECTED
  for (key, index) in [("z", bare), ("y", whole), ("z", bare)]:
    if key == "y": discard byId("keep").focus()
    DOCUMENT.activeElement.press(key, Held.Control)
    INDEX_EXPECTED = index
    checkTags(NAME_TAGGED)
    if key == "y": expectThat byId("tiles").isFocused, "list takes focus of button that step hides"
  ended "Every suggestion kept at once is one change, and comes back with its confidence"


proc checkOpening() =
  ## Open thing in front again, then other thing, and check what stays of text and suggestions.
  ##   Test runs before each other that opens thing, since worked example goes with first.
  byId("text").value = cstring(TEXT_ASKED)
  DOCUMENT.body.press("/")
  discard all("#found .row[data-name]")[1].click()  # thing in front already
  expectThat $byId("text").value.to(cstring) == TEXT_ASKED, "thing opened again keeps its text"
  expectThat tiles().len > 0, "thing opened again keeps its suggestions"
  choose("report")
  expectThat cardRaw().len > 0, "law covers card of report that is open"
  DOCUMENT.body.press("/")
  discard all("#found .row[data-name]")[0].click()
  expectThat cardRaw() == "", "report of last thing goes"
  expectThat nameInFront() == NAME_STORED, "other thing comes in front"
  expectThat $byId("text").value.to(cstring) == "", "text of last thing goes"
  expectThat tiles().len == 0 and not isShown("keep"), "suggestions for last thing go"
  expectThat not isShown("example"), "note of them goes"
  expectThat byId("status").text == Message.StatusServer.words(LANGUAGE_PAGE),
    "status says again what button does"
  DOCUMENT.body.press("/")
  expectThat acts() == @["copy", "lines", "times", "settings", "undo"],
    "menu offers no report, since that was of last thing; got `" & $acts() & "`"
  discard all("#found .row[data-name]")[1].click()
  checkTags(NAME_TAGGED)
  ended "Thing opened from menu brings no text or suggestion of last thing"


proc checkMenu() =
  ## Find things and acts by query, walk rows by keys, and open and close menu each way.

  # Tag third thing, then go back to thing in front.
  typeInto("name", NAME_THIRD)
  tagTyped(TAG_STORED)
  INDEX_EXPECTED = run(["tag", NAME_THIRD, TAG_STORED], INDEX_EXPECTED).index.get
  checkTags(NAME_THIRD)
  typeInto("name", NAME_TAGGED)

  # Open menu by each key, from page and from field, where `/` types itself.
  byId("name").press("/")
  expectThat not isShown("palette-back"), "`/` in field types itself"
  for element in [byId("name"), DOCUMENT.body]:
    for held in [Held.Control, Held.Meta]:
      element.press("k", held)
      expectThat isShown("palette-back"), "`" & $held & "` with `k` opens menu"
      byId("query").press("Escape")
  for held in [Held.Control, Held.Meta, Held.Alt]:
    DOCUMENT.body.press("/", held)
    expectThat not isShown("palette-back"), "key of browser with `" & $held & "` opens no menu"
  ended "`Ctrl+K` opens menu from field too, where `/` types itself"

  # Find things by tag and English, as `find` of `tagger` does, from key of page.
  DOCUMENT.body.press("/")
  expectThat isShown("palette-back"), "`/` opens menu"
  expectThat DOCUMENT.activeElement == byId("query"), "field of menu takes focus"
  expectThat ghost("query") == 1.0, "words over field of menu show while it is empty"
  expectThat rows() == INDEX_EXPECTED.resources.mapIt(it.name),
    "empty query lists every thing, as `show` does"
  expectThat acts() == @["copy", "lines", "times", "settings", "undo"],
    "menu offers each act that has something to act on; got `" & $acts() & "`"
  expectThat all("#found .row")[0].attribute("data-act") == "copy",
    "acts stand over things, however many things there are"
  expectThat rowChosen() == @[rows()[0]], "first thing is chosen all the same"
  expectThat all("#found [role=\"option\"]").len == acts().len + rows().len,
    "line between acts and things is no option"
  byId("about").open = true
  look("with keys and sources open")
  byId("about").open = false
  for query in [QUERY_RANKED, QUERY_ENGLISH]:
    typeInto("query", query)
    let found = run(@["find"] & query.splitWhitespace, INDEX_EXPECTED)
    expectThat rows() == found.printed.mapIt(it.name), "rows are things `find` gives, in its order"
    expectThat texts("#found .tags-found") == found.printed.mapIt(it.tags.mapIt($it).join(" ")),
      "each row shows tags of its thing"
    expectThat texts("#terms li") == found.report.strip.splitLines.mapIt(it.unmarked),
      "how each term reads is report of `find`"
    expectThat not byId("about").checkVisibility().to(bool), "keys and sources go as person types"
    look("with menu open on `" & query & "`")
  typeInto("query", QUERY_RANKED)
  expectThat ghost("query") == 0.0, "words over field of menu go as person types"
  expectThat rows() == @[NAME_TAGGED, NAME_STORED, NAME_THIRD],
    "law covers order other than that of index"
  ended "Menu finds things as `find` does, in its order, and says how each term reads"

  # Walk rows by arrows, round both ends, and open thing of row chosen by Enter.
  template named(): string =
    ## Read thing of row that field of menu names to screen reader as chosen.
    let id = byId("query").attribute("aria-activedescendant")
    if id.len == 0: "" else: byId(id).attribute("data-name")

  expectThat rowChosen() == @[NAME_TAGGED], "first row is chosen"
  expectThat named() == NAME_TAGGED, "field names row chosen to screen reader"
  for (key, name) in [("ArrowDown", NAME_STORED), ("ArrowDown", NAME_THIRD),
      ("ArrowDown", NAME_TAGGED), ("ArrowUp", NAME_THIRD), ("ArrowUp", NAME_STORED)]:
    byId("query").press(key)
    expectThat rowChosen() == @[name], key & " chooses `" & name & "`; got `" & $rowChosen() & "`"
    expectThat named() == name, "field names row chosen; got `" & named() & "`"
  byId("query").press("Enter")
  expectThat not isShown("palette-back"), "Enter on row closes menu"
  expectThat byId("entry").isFocused, "field of tags takes focus, so person tags thing at once"
  checkTags(NAME_STORED)
  ended "Arrows walk rows of menu, and Enter puts thing of row in front"

  # Find path of page over its name, on one line, both in height that bar has with no path.
  #   Notice can make bar higher by itself, so it is empty while suite reads that height.
  #   Beside sidebar, bar of small window has two rows, so card is closed.
  if isShown("card"): closeCardSuite()
  let
    (bar, notice) = (all(".bar")[0], byId("notice"))
    (path, name) = (all(".bar nav")[0], all(".bar h1")[0])
    size = ($WINDOW.getComputedStyle(path).fontSize.to(cstring)).lengthRead
  expectThat path.offsetHeight.to(float) < 2 * size, "path stays on one line beside notice"
  expectThat path.getBoundingClientRect().bottom.to(float) <=
      name.getBoundingClientRect().top.to(float) + 0.5, "path stands over name of page"
  let said = notice.textContent
  notice.textContent = cstring""
  let height = bar.offsetHeight.to(int)
  path.hidden = true
  let height_bare = bar.offsetHeight.to(int)
  path.hidden = false
  expectThat height == height_bare,
    "path makes bar no higher; got `" & $height & "` px in place of `" & $height_bare & "`"

  # Reach each link of path by finger from edge of page, and by key with whole ring in window.
  for link in all(".bar nav a"):
    let (box, shown) = (link.getBoundingClientRect(), $link.textContent.to(cstring))
    expectThat DOCUMENT.elementFromPoint(box.left.to(float) + box.width.to(float) / 2, 1) == link,
      "finger hits link `" & shown & "` of path from edge of page on"
    discard link.focus()
    let
      ring = WINDOW.getComputedStyle(link)
      reach = ($ring.outlineWidth.to(cstring)).lengthRead +
          ($ring.outlineOffset.to(cstring)).lengthRead
      top = link.getBoundingClientRect().top.to(float) - reach
    expectThat link.matches(cstring(":focus-visible")).to(bool),
      "link `" & shown & "` that has focus shows ring"
    expectThat top >= 0,
      "ring of link `" & shown & "` stays in window; got top of `" & $top & "` px"
    discard link.blur()
  notice.textContent = said
  ended "Path of page stands over its name on one line, and finger and key reach each link"

  # Open thing of row by click, from button of bar.
  discard byId("menu-open").click()
  expectThat isShown("palette-back"), "button opens menu"
  discard all("#found .row[data-name]")[1].click()
  expectThat not isShown("palette-back"), "click on row closes menu"
  checkTags(NAME_TAGGED)
  ended "Button of bar opens menu, and click on row puts its thing in front"

  # Close menu by Escape and by click beside it, each leaving thing in front as it is.
  byId("menu-open").clickFocused
  for part in all("main, .bar, .frames"):
    expectThat part.inert.to(bool), "page behind menu takes no key"
  byId("query").press("Escape")
  expectThat not isShown("palette-back"), "Escape closes menu"
  for part in all("main, .bar, .frames"):
    expectThat not part.inert.to(bool), "page takes keys again"
  expectThat byId("menu-open").isFocused, "button that opened menu takes focus back"
  DOCUMENT.body.press("/")
  discard byId("palette").click()
  expectThat isShown("palette-back"), "click in panel leaves it open"
  discard byId("query").blur()
  discard DOCUMENT.querySelector(cstring("#palette kbd")).click()
  expectThat byId("query").isFocused, "click beside field of menu gives it focus"
  discard byId("palette-back").click()
  expectThat not isShown("palette-back"), "click beside panel closes it"
  checkTags(NAME_TAGGED)
  ended "Escape, and click beside panel, close menu"

  # Find nothing by word of no list, and say why.
  DOCUMENT.body.press("/")
  typeInto("query", WORDS_REFUSED[1])
  expectThat rows().len == 0, "no row"
  expectThat byId("query").attribute("aria-activedescendant") == "", "field names no row"
  expectThat byId("query").attribute("aria-expanded") == "false", "field says it lists none"
  expectThat all("#palette .empty").len == 1, "menu says it found nothing"
  look("with menu that finds nothing")
  typeInto("query", "")
  look("with field of menu empty")
  typeInto("query", WORDS_REFUSED[1])
  byId("query").press("Enter")
  expectThat isShown("palette-back"), "Enter with no row opens nothing"
  byId("query").press("Escape")
  ended "Query that finds nothing says so, and Enter opens nothing"


proc checkSamples() =
  ## Open each sample from its chip, and one from search, and check what page says of its source.
  let given = @SAMPLES.mapIt((it[0], it[1])) & @[(WORK.name, WORK.text)]
  byId("menu-open").clickFocused
  expectThat texts("#samples .chip") == given.mapIt(it[0]), "menu offers each sample, in order"
  expectThat all("#samples .chip").allIt(it.attribute("lang") == "jbo"),
    "name of each sample names its language"
  expectThat all("#samples .chip").allIt(it.checkVisibility().to(bool)), "chips show"
  expectThat samplesFound().len == 0, "empty query lists no sample twice"
  byId("query").press("Escape")

  # Open sample while each field is wrong: it brings name and text, and words refused stay.
  tagTyped(WORDS_REFUSED[1])
  typeInto("name", "")
  byId("entry").press("Enter")
  typeInto("text", "")
  discard byId("form").requestSubmit()
  let problem_entry = ("entry",
    run(["tag", NAME_TAGGED, WORDS_REFUSED[1]], INDEX_EXPECTED).report.unmarked)
  checkProblems([("name", Message.ProblemName.words(LANGUAGE_PAGE)), problem_entry,
      ("text", Message.ProblemText.words(LANGUAGE_PAGE))])
  look("with each field wrong")
  byId("menu-open").clickFocused
  discard all("#samples .chip")[0].click()
  checkProblems([problem_entry])
  typeInto("entry", "")
  ended "Sample opened puts name and text right, and leaves what is wrong with words of tags"

  # Open each sample from its chip, over text that person typed, and with gismu suggested.
  for k, (name, text) in given:
    typeInto("text", TEXT_ASKED)
    byId("menu-open").clickFocused
    discard all("#samples .chip")[k].click()
    expectThat not isShown("palette-back"), "click on sample closes menu"
    expectThat byId("menu-open").isFocused, "button that opened menu takes focus back"
    expectThat nameInFront() == name, "sample comes in front under its name"
    expectThat $byId("text").value.to(cstring) == text, "field holds text of `" & name & "`"
    expectThat tiles().len == 0 and not isShown("example"), "no gismu of other text stays"
    expectThat run(["tag", name, TAG_STORED], INDEX_EXPECTED).code == 0,
      "name of sample is one that index takes"
  ended "Chip of menu puts its sample in front, with its text and no gismu of other text"

  # Find sample by part of its name, and open it by key.
  for (query, name) in QUERIES_SAMPLE:
    DOCUMENT.body.press("/")
    typeInto("query", query)
    expectThat samplesFound() == @[name], "query finds sample by part of its name; got `" &
        $samplesFound() & "`"
    expectThat all("#found .row[data-sample] .kind").mapIt(it.text) ==
        @[Message.MenuSample.words(LANGUAGE_PAGE)], "row says that it is sample"
    expectThat not all("#samples .chip")[0].checkVisibility().to(bool), "chips go as person types"
    expectThat all("#palette .empty").len == 0, "menu that finds sample never says it found nothing"
    look("with sample found")
    byId("query").press("Enter")
    expectThat nameInFront() == name, "Enter opens sample found"
  ended "Menu finds sample by its name, and Enter opens it"

  # Open sample in front again, over text that person changed.
  let text = $byId("text").value.to(cstring)
  typeInto("text", TEXT_ASKED)
  discard byId("menu-open").click()
  discard all("#samples .chip").filterIt(it.text == nameInFront())[0].click()
  expectThat $byId("text").value.to(cstring) == text, "sample opened again brings its text back"
  ended "Sample opened again brings its text back"

  # Name source of each text that others wrote, as its licence asks.
  for (id, address) in LINKS_ARTICLE:
    expectThat byId(id).attribute("href") == address and byId(id).text.len > 0,
      "`" & id & "` leads where licence asks"
  expectThat byId("article-revision").text == LANGUAGE_PAGE.noteRevision(REVISION_ARTICLE),
    "link names revision"
  expectThat TITLE_ARTICLE in SAMPLES.mapIt(it[0]) and TITLE_ARTICLE in byId("note-article").text,
    "note names article that samples hold"
  expectThat texts("#note-works p") == @[LANGUAGE_PAGE.noteWork(WORK.name, WORK.source).bare],
    "note names source of each work, and what page leaves out"
  expectThat texts("#note-works [lang=\"jbo\"]") == @[WORK.name], "note marks lojban name"
  typeInto("name", NAME_TAGGED)
  ended "Fold of menu names source of each sample that others wrote"


proc checkRemoval() =
  ## Remove tag, as `untag` of `tagger` does.
  let removed = texts("#tags .chip")[0]
  discard all("#tags .remove")[0].click()
  INDEX_EXPECTED = run(["untag", NAME_TAGGED, removed], INDEX_EXPECTED).index.get
  checkTags(NAME_TAGGED)
  checkNotice(some(Message.NoticeRemoved))
  discard all("#tags .chip")[0].click()
  DOCUMENT.body.press("Escape")
  expectThat not isShown("card"), "Escape closes card"
  ended "Button of tag removes it as `untag` does, and Escape closes card"


proc checkUndo() =
  ## Take changes of tags back and do them again, by key and from menu, on thing in front alone.

  # Remove two tags of three, then take both back by key from button that holds focus.
  tagTyped("finti prenu")
  INDEX_EXPECTED = run(["tag", NAME_TAGGED, "finti", "prenu"], INDEX_EXPECTED).index.get
  let
    before = INDEX_EXPECTED
    (first, second) = (texts("#tags .chip")[0], texts("#tags .chip")[1])
    once = run(["untag", NAME_TAGGED, first], before).index.get
    twice = run(["untag", NAME_TAGGED, second], once).index.get
  for index in [once, twice]:
    all("#tags .remove")[0].clickFocused()
    INDEX_EXPECTED = index
    checkTags(NAME_TAGGED)
  for (key, is_shift, held, index) in [
    ("z", false, Held.Control, once), ("z", false, Held.Meta, before),
    ("Z", true, Held.Control, once), ("y", false, Held.Control, twice),
    ("Z", true, Held.Meta, twice), ("z", false, Held.Control, once),
    ("z", false, Held.Control, before),
  ]:
    let
      is_changed = INDEX_EXPECTED != index
      is_left = DOCUMENT.activeElement.press(key, held, is_shift = is_shift)
    expectThat not is_left, "browser does nothing at key of undo, also where page takes no step"
    INDEX_EXPECTED = index
    checkTags(NAME_TAGGED)
    expectThat all("#tags .remove")[0].isFocused, "focus stays on first tag, where person left it"
    if is_changed:
      checkNotice(some(if key == "z": Message.NoticeUndone else: Message.NoticeRedone),
          LANGUAGE_PAGE.noticeTags(texts("#tags .chip").join(" ")).bare)
  ended "`Ctrl+Z` takes each change of tags back, and `Ctrl+Shift+Z` and `Ctrl+Y` do it again"

  # Take change back from word of tag, which then keeps focus, and never its button `×`.
  #   Enter would else remove tag that person only wanted to read.
  for (at, left) in [(1, 1), (2, 1)]:
    all("#tags .remove")[0].clickFocused
    DOCUMENT.activeElement.press("z", Held.Control)
    discard all("#tags .chip")[at].focus()
    DOCUMENT.activeElement.press("Z", Held.Control, is_shift = true)
    expectThat all("#tags .chip")[left].isFocused, "word of tag, or of last one, keeps focus"
    DOCUMENT.activeElement.press("z", Held.Control)
    expectThat all("#tags .chip")[left].isFocused, "word of tag at same place keeps focus"
    checkTags(NAME_TAGGED)
  ended "Step from word of tag leaves focus on word, so next Enter reads it and removes nothing"

  # Leave undo of field that holds text, that of text area and that of open menu to browser.
  #   Text area keeps it while empty too, since person who cleared it wants text back.
  expectThat byId("name").press("z", Held.Control), "field of name keeps undo of browser"
  typeInto("entry", "datni")
  expectThat byId("entry").press("z", Held.Control), "field of tags with text keeps it"
  typeInto("entry", "")
  let text = $byId("text").value.to(cstring)
  for value in ["datni", ""]:
    typeInto("text", value)
    expectThat byId("text").press("z", Held.Control), "text area of `" & value & "` keeps it"
  typeInto("text", text)
  checkTags(NAME_TAGGED)
  DOCUMENT.body.press("/")
  expectThat byId("query").press("z", Held.Control), "field of menu keeps it"
  expectThat acts() == @["copy", "lines", "times", "settings", "undo", "redo"],
    "menu offers both steps; got `" & $acts() & "`"
  byId("query").press("Escape")
  checkTags(NAME_TAGGED)
  ended "Field that holds text keeps undo of browser, and menu takes no step by key"

  # Keep key down, or hold other keys beside it: no step follows.
  #   Browser gets no key that stays down either, since Chromium goes on to letters of other field.
  #     It would take back name that person typed, and so put other thing in front.
  for element in [DOCUMENT.body, byId("entry")]:
    expectThat not element.press("z", Held.Control, is_repeat = true), "key kept down does nothing"
  expectThat DOCUMENT.body.press("Y", Held.Control, is_shift = true), "Shift with `y` is no redo"
  for key in ["y", "z"]:
    expectThat DOCUMENT.body.press(key, Held.Alt), "Alt with `" & key & "` takes no step"
    expectThat DOCUMENT.body.press(key), "`" & key & "` alone takes no step"
  checkTags(NAME_TAGGED)
  ended "Key of undo that stays down takes one step, and no key near it takes any"

  # Take change back from menu, then from empty field, where person tags next.
  choose("redo")
  INDEX_EXPECTED = once
  checkTags(NAME_TAGGED)
  choose("undo")
  INDEX_EXPECTED = before
  checkTags(NAME_TAGGED)
  tagTyped("cukta")
  INDEX_EXPECTED = run(["tag", NAME_TAGGED, "cukta"], before).index.get
  checkTags(NAME_TAGGED)
  DOCUMENT.body.press("/")
  expectThat "redo" notin acts(), "new change drops those taken back"
  byId("query").press("Escape")
  byId("entry").press("z", Held.Control)
  INDEX_EXPECTED = before
  checkTags(NAME_TAGGED)
  ended "Menu takes change back too, and empty field of tags leaves `Ctrl+Z` to page"

  # Go to other thing, whose own changes alone step takes back.
  let name = "notes/undo.md"
  typeInto("name", name)
  DOCUMENT.body.press("/")
  expectThat acts() == @["lines", "times", "settings"],
    "thing that nobody tagged has no change to take back"
  byId("query").press("Escape")
  for element in [DOCUMENT.body, byId("entry")]:
    expectThat not element.press("z", Held.Control), "key with no change to take back does nothing"
  checkTags(name)
  tagTyped("cukta")
  byId("entry").press("z", Held.Control)
  checkTags(name)
  checkNotice(some(Message.NoticeUndone), LANGUAGE_PAGE.noticeTags(""))
  typeInto("name", NAME_TAGGED)
  ended "Each thing keeps changes of its own, so step changes thing in front alone"


proc checkRefusedWrite() =
  ## Tag thing where browser refuses write: page says so till write holds again.
  let (prototype, write) = (WINDOW.Storage.prototype, WINDOW.Storage.prototype.setItem)
  prototype.setItem = refusal()
  tagTyped("cipni")
  expectThat "cipni" in texts("#tags .chip"), "page still tags, for this visit"
  expectThat isShown("warning"), "page says browser keeps nothing"
  look("with warning on storage")
  typeInto("name", NAME_STORED)
  typeInto("name", NAME_TAGGED)
  expectThat isShown("warning"), "warning stays while its cause does"
  prototype.setItem = write
  tagTyped("finpe")
  INDEX_EXPECTED = run(["tag", NAME_TAGGED, "cipni", "finpe"], INDEX_EXPECTED).index.get
  checkTags(NAME_TAGGED)
  expectThat not isShown("warning"), "warning goes once browser keeps index"
  ended "Page says so where browser refuses to keep index, till it keeps it again"


proc checkOtherPage() {.async.} =
  ## Tag thing in front from other page of same storage, then here: index keeps both tags.
  let
    other = addFrame()
    changed = textChanged(byId("tags"), byId("tags").textContent.to(cstring))
  INDEX_EXPECTED = run(["tag", NAME_TAGGED, "gerku"], INDEX_EXPECTED).index.get
  discard other.localStorage.setItem(cstring(KEY_INDEX), cstring(INDEX_EXPECTED.toNif))
  await changed
  checkTags(NAME_TAGGED)
  DOCUMENT.body.press("z", Held.Control)
  checkTags(NAME_TAGGED)
  tagTyped("mlatu")
  INDEX_EXPECTED = run(["tag", NAME_TAGGED, "mlatu"], INDEX_EXPECTED).index.get
  checkTags(NAME_TAGGED)
  ended "Tag kept by other page of browser shows here, and no undo and no next tag writes over it"

  # Let other page write with no event of it heard, as while browser held this page for its Back.
  #   First it changes thing in front, so step gives way, then other thing, so step goes on.
  INDEX_EXPECTED = run(["tag", NAME_TAGGED, "danlu"], INDEX_EXPECTED).index.get
  writeStorage(cstring(KEY_INDEX), cstring(INDEX_EXPECTED.toNif))
  DOCUMENT.body.press("z", Held.Control)
  checkTags(NAME_TAGGED)
  let stood = run(["tag", NAME_THIRD, "danlu"], INDEX_EXPECTED).index.get
  writeStorage(cstring(KEY_INDEX), cstring(stood.toNif))
  tagTyped("cladu")
  INDEX_EXPECTED = run(["tag", NAME_TAGGED, "cladu"], stood).index.get
  checkTags(NAME_TAGGED)
  writeStorage(cstring(KEY_INDEX), cstring(run(["untag", NAME_THIRD, "danlu"],
      INDEX_EXPECTED).index.get.toNif))
  DOCUMENT.body.press("z", Held.Control)
  INDEX_EXPECTED = run(["untag", NAME_THIRD, "danlu"], stood).index.get
  checkTags(NAME_TAGGED)
  ended "Change that other page kept unheard stays after next tag here, and after next step back"

  # Put text page cannot read into storage between two acts, as page of later version could.
  #   Page hears no event of it, so write itself must look at what storage holds.
  let text_known = storageText()
  for (text, tag) in [(TEXT_UNREAD, "cinfo"), ("cukta", "xarju")]:
    writeStorage(cstring(KEY_INDEX), cstring(text))
    tagTyped(tag)
    INDEX_EXPECTED = run(["tag", NAME_TAGGED, tag], INDEX_EXPECTED).index.get
    expectThat storageText() == text, "page never writes over text it cannot read; got `" &
        storageText() & "`"
    expectThat isShown("warning"), "page says that it keeps nothing"
  writeStorage(cstring(KEY_INDEX), cstring(text_known))
  tagTyped("tirxu")
  INDEX_EXPECTED = run(["tag", NAME_TAGGED, "tirxu"], INDEX_EXPECTED).index.get
  checkTags(NAME_TAGGED)
  expectThat not isShown("warning"), "warning goes once storage holds text page can read"
  ended "Text page cannot read stays, though it came to storage between two acts"


proc costsIndex(): Costs =
  ## Read how often page read text of index in storage, parsed text as index, and wrote it.
  ##   First call starts tallies, so page counts nothing before this suite asks.
  if TALLIES_INDEX[0].isNil:
    TALLIES_INDEX = [tallyCalls(WINDOW.Storage.prototype, "getItem"),
        tallyCalls(WINDOW, "readIndex"), tallyCalls(WINDOW.Storage.prototype, "setItem")]
    for tally in TALLIES_INDEX: expectThat tally.found.to(int) == 1, "law covers each routine"
  (TALLIES_INDEX[0].calls.to(int), TALLIES_INDEX[1].calls.to(int), TALLIES_INDEX[2].calls.to(int))


template costs(act: string; expected: Costs; body: untyped) =
  ## Check act reads text of index, parses it and writes it so many times.
  let before = costsIndex()
  body
  let
    after = costsIndex()
    found: Costs = (after.reads - before.reads, after.parses - before.parses,
        after.writes - before.writes)
  expectThat found == expected, act & " costs `" & $expected & "`; got `" & $found & "`"


proc checkCostsTagging() =
  ## Count what each act that tags thing asks of index that storage keeps, whose size sets its cost.
  ##   Parse before each write takes most of time of one tag (`PROVENANCE.md`, Profile of tag page).
  ##   Counts are same on each machine, so each has no band (VII.12).
  ##   Test runs before first one that opens thing, since worked example goes with that.
  const
    quiet: Costs = (0, 0, 0)  # act that changes no index
    looked: Costs = (1, 0, 0)  # act that could, which first looks at text there
    kept: Costs = (1, 0, 1)  # act that does
    heard: Costs = (1, 1, 1)  # first act after other page wrote
  costs("tag typed", kept): tagTyped(TAG_NEW)
  costs("tag that thing holds", looked): tagTyped(TAG_NEW)
  costs("tag refused", looked): tagTyped(WORDS_REFUSED[1])
  typeInto("entry", "")
  costs("tag read", quiet): discard all("#tags .chip")[0].click()
  costs("tag removed", kept): discard all("#tags .remove")[^1].click()
  costs("suggestion kept", kept): discard tile(TAG_STORED).click()
  costs("tag dropped by card", kept): discard all("#card .actions button")[0].click()
  costs("tag kept by card", kept): discard all("#card .actions button")[0].click()
  costs("each other suggestion kept", kept): discard byId("keep").click()
  for suggestion in tiles():
    costs("suggestion dropped", kept): discard tile(suggestion[0]).click()

  # Put index of other page into storage with no event of it: next act alone parses it, once.
  writeStorage(cstring(KEY_INDEX), cstring(INDEX_EXPECTED.toNif & "\n"))
  costs("tag after other page wrote", heard): tagTyped(TAG_NEW)
  costs("tag after that", kept): discard all("#tags .remove")[^1].click()
  checkTags(NAME_TAGGED)
  ended "Act that tags parses index of storage only where other page wrote it, and writes it once"


proc checkCostsFinding() =
  ## Count what each act that finds or opens thing asks of index that storage keeps: nothing.
  const
    quiet: Costs = (0, 0, 0)
    written: Costs = (1, 0, 1)  # act that changes setting, in text of its own
  costs("menu opened", quiet): DOCUMENT.body.press("/")
  costs("query typed", quiet): typeInto("query", TAG_STORED)
  costs("thing opened", quiet): byId("query").press("Enter")
  costs("sample opened", quiet): discard all("#samples .chip")[0].click()
  costs("thing named", quiet): typeInto("name", NAME_TAGGED)
  discard all("#tags .chip")[0].click()
  costs("things sought from card", quiet): discard all("#card .actions button")[1].click()
  byId("query").press("Escape")
  closeCardSuite()
  costs("times shown", written): choose("times")
  costs("times hidden", written): choose("times")
  ended "Act that finds or opens thing asks nothing of index of storage"


proc checkCommand() {.async.} =
  ## Copy command from menu, found by its name, through clipboard that takes it, then through one
  ##   that refuses it.
  typeInto("name", NAME_STORED)
  tagTyped(TAGS_COPIED.join(" "))
  let command = toCommand(NAME_STORED, texts("#tags .chip"))
  expectThat "'" in command, "law covers tag that shell reads in quotes"
  for is_refusing in [false, true]:
    putClipboard((proc(text: cstring): JsObject =
      TEXT_COPIED = $text
      if is_refusing: rejected(newJsObject()) else: resolved(newJsObject())).toJs)
    byId("menu-open").clickFocused
    typeInto("query", Message.MenuCopy.words(LANGUAGE_PAGE))
    expectThat acts() == @["copy"] and rows().len == 0, "query finds act by its name"
    expectThat all("#palette .empty").len == 0, "menu that lists act says never that it is empty"
    let changed = textChanged(byId(if is_refusing: "card" else: "notice"), cstring("\0"))
    byId("query").press("Enter")
    expectThat not isShown("palette-back"), "act closes menu"
    await changed
    expectThat TEXT_COPIED == command, "clipboard takes command whole; got `" & TEXT_COPIED & "`"
    if not is_refusing:
      checkNotice(some(Message.NoticeCopied))
      continue
    expectThat cardRaw() == command, "card shows command"
    expectThat texts("#card .kind") == @[Message.CommandHint.words(LANGUAGE_PAGE)],
      "card says why, and what to do"
    expectThat $WINDOW.getSelection().toString().to(cstring) == command,
      "command is selected, for keyboard"
    expectThat all("#card .title")[0].isFocused, "card person asked for takes focus"
    look("with command on card")
    discard byId("card").querySelector(cstring(".close")).focus()
    byId("card").press("Escape")
    expectThat byId("menu-open").isFocused, "what opened menu takes focus back from card of its act"
  ended "Command goes from menu to clipboard, or to card where browser refuses that"

  # Change thing in front while card shows its command, by its tags and by its name.
  for is_name in [false, true]:
    let changed = textChanged(byId("card"), cstring("\0"))
    choose("copy")
    await changed
    expectThat cardRaw() == toCommand(NAME_STORED, texts("#tags .chip")), "card shows command"
    if is_name: typeInto("name", NAME_TAGGED) else: discard all("#tags .remove")[0].click()
    expectThat not isShown("card"), "card goes once command is other one"
  ended "Card of command goes once name or tags change, so it never shows command of before"

  # Let other page tag thing in front from suggestion, so command leaves gloss of that tag out.
  let suggested = "(.nif27)\n(.lang \"rictadni-1\")\n(stidi \"brife\" \"wind\")\n"
  writeStorage(cstring(KEY_INDEX), cstring(run(["tag", NAME_TAGGED, "-"],
      storageText().readIndex.index, some(suggested)).index.get.toNif))
  tagTyped("carvi")
  putClipboard((proc(text: cstring): JsObject = resolved(newJsObject())).toJs)
  let copied = textChanged(byId("notice"), cstring("\0"))
  choose("copy")
  await copied
  checkNotice(some(Message.NoticeCopiedBare))
  ended "Page says so where command leaves out English that came with tag"


proc checkProfile() {.async.} =
  ## Show times, do acts, then try each work at growing sizes while person goes on.

  # Show panel from menu, then hide and show it by its key, whose letter Alt can change.
  expectThat not isShown("profile"), "panel is hidden until person asks for it"
  typeInto("name", NAME_TAGGED)
  choose("times")
  expectThat isShown("profile"), "act of menu shows panel"
  DOCUMENT.body.press("π", Held.Alt, "KeyP")
  expectThat not isShown("profile"), "key hides panel"
  byId("entry").press("p", Held.Alt, "KeyP")
  expectThat isShown("profile") and isShown("profile-blank"),
    "key shows panel, which says what to do"
  expectThat not isShown("profile-parts"), "colours of parts wait for first act"
  expectThat cells().len > 0 and cells().allIt(it == CELL_EMPTY), "sizes are named, and not tried"
  look("with times of no act")

  # Leave panel by Escape: card goes first, unless focus stands in panel.
  discard all("#tags .chip")[0].click()
  byId("text").press("Escape")
  expectThat not isShown("card") and isShown("profile"), "Escape closes card first"
  byId("text").press("Escape")
  expectThat not isShown("profile"), "then Escape hides panel"
  DOCUMENT.body.press("p", Held.Alt, "KeyP")
  discard all("#tags .chip")[0].click()
  discard byId("profile-try").focus()
  byId("profile-try").press("Escape")
  expectThat isShown("card") and not isShown("profile"), "Escape in panel hides panel"
  expectThat byId("menu-open").isFocused, "button that shows panel again takes its focus"
  DOCUMENT.body.press("/")
  expectThat Message.MenuProfile.words(LANGUAGE_PAGE) in texts("#found .row span:first-child"),
    "menu offers panel"
  byId("query").press("Escape")
  choose("times")
  DOCUMENT.body.press("/")
  expectThat Message.MenuProfileHide.words(LANGUAGE_PAGE) in texts("#found .row span:first-child"),
    "menu offers to hide panel, while it shows"
  byId("query").press("Escape")

  # Let page end each act of this test, then show panel anew, which forgets them.
  for _ in 1..2: await nextFrame()
  for _ in 1..2: DOCUMENT.body.press("p", Held.Alt, "KeyP")
  expectThat works().len == 0 and isShown("profile-blank"), "panel shown again starts anew"
  ended "Panel of times shows and hides from menu and by key, and says what fills it"

  # Do each act, from its event: panel names it, and splits its time.
  #   Clock of suite moves at each look, so each part that page measures takes time.
  #   Event of first act stands before clock jumps ahead, so act counts from event, and not from
  #     its handler.
  for work in ["Tag", "Read", "Menu", "Find"]:
    let
      changed = textChanged(byId("profile-acts"), cstring("\0"))
      key = initKeyDown("Enter", "Enter")
    stepClock(if work == "Tag": MS_AHEAD else: 0.0)
    case work
    of "Tag":
      typeInto("entry", "jisra")
      discard byId("entry").dispatchEvent(key)
    of "Read": discard all("#tags .chip")[0].click()
    of "Menu": DOCUMENT.body.press("/")
    else: typeInto("query", QUERY_ENGLISH)
    await changed
    freeClock()
    expectThat work in works(), "panel shows `" & work & "`; got `" & $works() & "`"
    let parts_expected = PARTS_ACT.filterIt(it != "Storage" or work == "Tag")
    expectThat work.parts.mapIt(it[0]) == parts_expected, "bar of `" & work & "` holds `" &
        $parts_expected & "`; got `" & $work.parts & "`"
    if work == "Tag":
      let ms = texts("#profile-acts b")[0].replace(",", "").parseFloat
      expectThat ms > MS_AHEAD, "act counts from its event; got `" & $ms & "` ms"
  let changed = textChanged(byId("profile-acts"), cstring("\0"))
  discard all("#samples .chip")[0].click()  # opens as thing found does, so it counts as `Find`
  await changed
  typeInto("name", NAME_TAGGED)
  expectThat works() == @["Tag", "Read", "Menu", "Find"], "each act stands once, in one order"
  let shares = works().mapIt(it.parts.foldl(a + b[1], 0.0))
  expectThat abs(shares.max - 100) < 1 and shares.min > 0,
    "parts of each bar add up to its act, and longest act fills row; got `" & $shares & "`"
  for bar in all("#profile-acts .frames-bar"):
    let split = bar.attribute("aria-label")
    expectThat [Message.PartCode, Message.PartStorage, Message.PartElements, Message.PartBrowser]
        .allIt(it.words(Language.English).strip(chars = {'[', ']'}).split(' ')[0] in split),
      "bar names each part of its time, for person who sees no colour; got `" & split & "`"
  expectThat not isShown("profile-blank") and isShown("profile-parts"), "panel names colours"
  look("with times of acts")

  # Reach each control while panel is open: those of card, then those of front once card is closed.
  #   Panel is as tall as its style lets it be, and text is longer than its field.
  byId("profile").style.height = cstring("100vh")
  typeInto("text", "mi tavla\n".repeat(LINES_LONG))
  tagTyped(WORD_WRITTEN)
  for control in all("#card button"):
    expectThat control.isHeld, "panel leaves `" & control.text & "` of card free"
  closeCardSuite()
  for control in all("#name, #entry, #suggest, #tags button, #tiles button, #menu-open"):
    expectThat control.isHeld, "panel leaves `" & control.text & "` of front free"
  byId("profile").style.height = cstring("")
  discard WINDOW.scrollTo(0, 0)
  ended "Person reaches each control of page while panel is open"
  # Try sizes, and tag thing while trial runs: neither touches what is of other.
  #   Page of stretched words runs same trial, so one page tries it.
  if IS_STRETCHED: return
  let things = all("#profile-sizes tbody")[0].querySelectorAll(cstring("th")).toArray
      .to(seq[JsObject])[1..^1].mapIt(it.text.replace(",", "").parseInt)
  INDEX_EXPECTED = storageText().readIndex.index  # last test tagged things without `run`
  let filled = textChanged(byId("profile-sizes"), byId("profile-sizes").textContent.to(cstring))
  for _ in 1..2: byId("profile-try").clickFocused
  expectThat all(".trial").len == 1, "second press starts no second trial"
  let trial = all(".trial")[0]
  expectThat trial.inert.to(bool) and trial.attribute("aria-hidden") == "true" and
      trial.getBoundingClientRect().right.to(float) <= 0, "person meets no element of trial"
  await filled
  tagTyped("jmive")
  INDEX_EXPECTED = run(["tag", NAME_TAGGED, "jmive"], INDEX_EXPECTED).index.get
  checkTags(NAME_TAGGED)
  var listed: seq[int]
  while CELL_EMPTY in cells():
    let count = cells().count(CELL_EMPTY)
    await textChanged(byId("profile-sizes"), byId("profile-sizes").textContent.to(cstring))
    expectThat WINDOW.localStorage.length.to(int) == 2, "trial takes no room in storage"
    let menus = texts("#profile-sizes [data-work=\"Menu\"] td[data-at]")
    if menus.countIt(it != CELL_EMPTY) > listed.len: listed.add all(".trial .row").len
    expectThat cells().count(CELL_EMPTY) < count, "each step fills cell"
  expectThat listed == things, "menu of trial lists each thing of its size; got `" & $listed & "`"
  let times = all("#profile-sizes td[data-at]").mapIt(it.querySelectorAll(cstring("span")).toArray
      .to(seq[JsObject]).mapIt(it.text.replace(",", "").parseFloat))  # raises where it is no number
  expectThat times.allIt(it.len == 2 and it[0] >= it[1]),
    "each cell holds slowest run, then middle one; got `" & $times & "`"
  expectThat times.anyIt(it[0] > it[1]), "law covers cell whose runs differ"
  expectThat texts("#profile-sizes caption") == @[LANGUAGE_PAGE.noteRounds(ROUNDS_TRIAL)],
    "table says which run each figure is"
  checkTags(NAME_TAGGED)
  expectThat byId("profile-try").attribute("aria-disabled") == "", "person can try again"
  expectThat byId("profile-try").isFocused, "button keeps focus through trial"
  expectThat all(".trial").len == 0, "trial leaves nothing on page"
  look("with times of sizes")
  ended "Trial fills each size, and leaves index, tags and page of person as they are"

  # Hide panel while trial runs: it stops there, since nobody reads it.
  let first = textChanged(byId("profile-sizes"), byId("profile-sizes").textContent.to(cstring))
  discard byId("profile-try").click()
  await first
  while cells().count(CELL_EMPTY) == cells().len:
    await textChanged(byId("profile-sizes"), byId("profile-sizes").textContent.to(cstring))
  choose("times")
  while all(".trial").len > 0: await nextFrame()
  expectThat CELL_EMPTY in cells(), "trial stops once panel is hidden"
  checkTags(NAME_TAGGED)
  ended "Trial stops once person hides panel"


proc checkLines() =
  ## Check what row each act gives as line of menu, and what it does.
  INDEX_EXPECTED = storageText().readIndex.index  # last test tagged things without `run`
  typeInto("name", NAME_TAGGED)

  # Read row while person types, then run it.
  DOCUMENT.body.press("/")
  typeInto("query", "unt")
  expectThat lines() == @["untag "], "name in part gives its act; got `" & $lines() & "`"
  byId("query").press("Enter")
  expectThat isShown("palette-back") and $byId("query").value.to(cstring) == "untag ",
    "act that lacks words waits for them in field"
  typeInto("query", "effort")
  expectThat lines().len == 5 and texts("#terms li").len > 0,
    "word alone gives values of setting, and stays query too"
  look("with values of setting in menu")
  typeInto("query", "tag bakni xirma")
  expectThat lines() == @["tag bakni xirma"] and all("#found .row").len == 1,
    "line of act stands alone"
  expectThat texts("#terms li").len == 0, "line of act is no query"
  look("with line of act in menu")
  byId("query").press("Enter")
  INDEX_EXPECTED = run(["tag", NAME_TAGGED, "bakni", "xirma"], INDEX_EXPECTED).index.get
  checkTags(NAME_TAGGED)
  expectThat not isShown("palette-back") and texts("#card .title") == @["xirma"],
    "line tags thing as field of tags does"
  checkNotice(some(Message.NoticeKept))
  ended "Line of menu says what it will do, then does it"

  # Run each other act that takes words.
  sayLine("untag bakni xirma")
  INDEX_EXPECTED = run(["untag", NAME_TAGGED, "bakni", "xirma"], INDEX_EXPECTED).index.get
  checkTags(NAME_TAGGED)
  checkNotice(some(Message.NoticeRemoved))
  let removed = INDEX_EXPECTED
  for (line, index) in [
    ("undo", run(["tag", NAME_TAGGED, "bakni", "xirma"], removed).index.get), ("redo", removed),
  ]:
    sayLine(line)
    INDEX_EXPECTED = index
    checkTags(NAME_TAGGED)
  sayLine("untag bakni")
  checkTags(NAME_TAGGED)
  checkNotice(some(Message.NoticeAbsent))
  sayLine("untag " & WORDS_REFUSED[1])
  checkProblems([("entry", run(["untag", NAME_TAGGED, WORDS_REFUSED[1]], INDEX_EXPECTED).report
      .unmarked)])
  typeInto("entry", "")
  sayLine("read " & TAG_STORED)
  expectThat texts("#card .title") == @[TAG_STORED], "line reads word"
  sayLine("open " & NAME_STORED)
  checkTags(NAME_STORED)
  for words in [QUERY_RANKED, "tag " & TAG_STORED, "effort"]:  # last two read as line alone
    DOCUMENT.body.press("/")
    typeInto("query", "find " & words)
    expectThat lines().len == 0 and acts().len == 0, "line finds, and offers no act; got `" &
        $lines() & "`"
    expectThat rows() == run(@["find"] & words.splitWhitespace, INDEX_EXPECTED).printed
        .mapIt(it.name), "line finds `" & words & "` as `find` does"
    byId("query").press("Escape")
  sayLine("sample kits")
  expectThat nameInFront() == "la .kits.", "line opens sample whose name holds its words"
  typeInto("name", NAME_TAGGED)
  typeInto("name", "")
  sayLine("untag " & TAG_STORED)
  checkProblems([("name", Message.ProblemName.words(LANGUAGE_PAGE))])
  typeInto("name", NAME_TAGGED)
  ended "Each act that takes words runs from line of menu"

  # Name act that takes nothing, as file does, and tap row that waits for words.
  for (typed, act) in [("ask", "ask"), ("suggest", "ask"), ("sizes", "sizes"), ("lin", "lines")]:
    DOCUMENT.body.press("/")
    typeInto("query", typed)
    expectThat act in acts(), "`" & typed & "` gives row of `" & act & "`; got `" & $acts() & "`"
    byId("query").press("Escape")
  DOCUMENT.body.press("/")
  typeInto("query", "tag ")
  discard byId("query").blur()
  discard all("#found .row[data-line]")[0].click()
  expectThat byId("query").isFocused, "tap on row that waits for words keeps keyboard of phone"
  byId("query").press("Escape")
  ended "Act answers to its name of file, and row that waits for words keeps field"

  # Change settings by line: page shows its own, and keeps each other one for `suggester`.
  sayLine("times on")
  expectThat isShown("profile"), "line shows panel"
  sayLine("times flip")
  expectThat not isShown("profile"), "line flips setting"
  sayLine("effort low")
  checkNotice(some(Message.NoticeSetting))
  expectThat "(effort low)" in settingsKept() and "(times off)" in settingsKept(),
    "storage keeps each setting; got `" & settingsKept() & "`"
  ended "Line of menu changes each setting, and storage keeps it"

  # Type value that setting has: row says what setting does, and not what its act would do now.
  for (line, help) in [
    ("times off", Message.HelpTimes), ("lines wrap", Message.HelpLines),
  ]:
    DOCUMENT.body.press("/")
    typeInto("query", line)
    expectThat texts("#found .row[data-line] .kind") == @[help.words(LANGUAGE_PAGE)],
      "row of `" & line & "` says what line does; got `" &
          $texts("#found .row[data-line] .kind") & "`"
    byId("query").press("Escape")
  ended "Row of line that gives setting its value says what setting does"

  # Press key of setting over open menu: its row says what it does now, and choice of row stays.
  for (action, key, shown, hidden) in [
    ("times", "P", Message.MenuProfileHide, Message.MenuProfile),
    ("lines", "W", Message.MenuWrap, Message.MenuBehind),
  ]:
    DOCUMENT.body.press("/")
    byId("query").press("ArrowDown")
    let
      row = byId("found").querySelector(cstring(".row[data-act=\"" & action & "\"]"))
      chosen = byId("query").attribute("aria-activedescendant")
    for message in [shown, hidden]:
      byId("query").press(key.toLowerAscii, Held.Alt, "Key" & key)
      expectThat row.querySelector(cstring("span")).text == message.words(LANGUAGE_PAGE),
        "row of `" & action & "` follows key; got `" &
            row.querySelector(cstring("span")).text & "`"
      expectThat byId("query").attribute("aria-activedescendant") == chosen,
        "choice of row stays"
    byId("query").press("Escape")
  ended "Row of setting in open menu follows key that changes it"


proc checkSettings() {.async.} =
  ## Change text of settings on its card, by hand, by file and from other page, and use its keys.
  choose("settings")
  let field = all("#card .settings")[0]
  proc text(): string = $field.value.to(cstring)
    ## Read text that card shows.
  proc typeText(text: string) =
    ## Put text into field, as typing does.
    field.value = cstring(text)
    discard field.dispatchEvent(initInput())
  proc button(message: Message): JsObject =
    ## Find button of card by its words.
    for button in all("#card .actions button"):
      if button.text == message.words(LANGUAGE_PAGE): return button
  expectThat text() == settingsKept(), "card shows text that storage keeps"
  expectThat all("#card .title")[0].isFocused, "card person asked for takes focus"
  look("with settings on card")

  # Type text: each line that page can take counts at once, and each other one is named.
  typeText(SETTINGS_TYPED)
  expectThat settingsKept() == SETTINGS_TYPED, "storage keeps text as it is typed"
  expectThat isShown("profile"), "setting counts at once"
  expectThat all("#card .problems li").mapIt(it.text.strip(chars = {'['}).split(':')[0]) ==
      @["Line 3", "Line 5"], "card names each line it passes over; got `" &
      $texts("#card .problems li") & "`"
  look("with problems of settings on card")
  field.press("/")
  DOCUMENT.body.press("/")
  expectThat not isShown("palette-back"), "key that text no longer gives does nothing"
  DOCUMENT.body.press("F2", code = "F2")
  INDEX_EXPECTED = run(["tag", NAME_TAGGED, "purdi"], INDEX_EXPECTED).index.get
  checkTags(NAME_TAGGED)

  # Undo by key that text gives it, which types itself in field, and by no other key.
  for element in [DOCUMENT.body, byId("entry")]:
    expectThat element.press("z", Held.Control), "key that text no longer gives is left to browser"
  expectThat byId("entry").press("u"), "letter types itself in field"
  checkTags(NAME_TAGGED)
  expectThat not DOCUMENT.body.press("u"), "letter that text gives takes step"
  INDEX_EXPECTED = run(["untag", NAME_TAGGED, "purdi"], INDEX_EXPECTED).index.get
  checkTags(NAME_TAGGED)
  DOCUMENT.body.press("t", Held.Alt, "KeyT")
  expectThat not isShown("profile"), "key flips setting"
  expectThat settingsKept() == SETTINGS_TYPED.replace("(times on)", "(times off)"),
    "key rewrites one value of text"
  expectThat byId("menu-open").querySelector(cstring("kbd")).isNull,
    "button of act with no key names none"
  ended "Text of settings counts as person types it, its keys act, and card names each wrong line"

  # Start over, then bring text back.
  discard byId("menu-open").click()
  discard all("#found .row[data-act=\"settings\"]")[0].click()
  let (field_new, before) = (all("#card .settings")[0], settingsKept())
  discard button(Message.SettingsReset).click()
  expectThat "(key \"Slash\" (menu))" in $field_new.value.to(cstring), "first text comes back"
  discard button(Message.SettingsBefore).click()
  expectThat $field_new.value.to(cstring) == before and settingsKept() == before,
    "text of person comes back whole"
  look("with text of before on card")
  ended "Person starts over, and brings text back"

  # Save text as file, and open other one; file with no settings changes nothing.
  var given = ("", "")
  let said = textChanged(byId("card"), byId("card").textContent.to(cstring))
  catchDownload(proc(name, text: cstring) = given = ($name, $text))
  discard button(Message.SettingsSave).click()
  await said
  while given[0].len == 0: await nextFrame()
  expectThat given == ("settings.nif.txt", before), "file holds text; got `" & $given & "`"
  let
    input = all("#card input[type=\"file\"]")[0]
    refused = textChanged(byId("card"), byId("card").textContent.to(cstring))
  input.chooseFile("no settings")
  await refused
  expectThat settingsKept() == before, "file with no settings changes nothing"
  expectThat Message.SettingsForeign.words(LANGUAGE_PAGE) in texts("#card .part"), "card says why"
  let opened = textChanged(byId("card"), byId("card").textContent.to(cstring))
  input.chooseFile(cstring(SETTINGS_OTHER))
  await opened
  expectThat settingsKept() == SETTINGS_OTHER and $field_new.value.to(cstring) == SETTINGS_OTHER,
    "file takes place of text"
  ended "Text of settings goes out as file, and comes in again"

  # Take text that other page of browser keeps.
  let
    other = addFrame()
    heard = textChanged(byId("menu-open"), byId("menu-open").textContent.to(cstring))
  discard other.localStorage.setItem(cstring(KEY_SETTINGS), cstring(SETTINGS_TYPED.replace(
      "(key \"Foo\"", "(key \"F4\"")))
  await heard
  expectThat isShown("profile"), "setting of other page holds here"
  DOCUMENT.body.press("F4", code = "F4")
  expectThat isShown("palette-back"), "key of other page acts here"
  byId("query").press("Escape")
  discard button(Message.SettingsReset).click()
  expectThat not isShown("profile"), "first text hides panel"
  closeCardSuite()
  ended "Settings that other page of browser keeps hold here at once"

  # Flip setting by key where other page flipped it with no event heard here: its text stays whole.
  #   Key does what person sees here, and not opposite of what other page chose.
  for is_shown in [true, false]:
    let text = SETTINGS_KEPT.replace("(key", "(key \"Alt+P\" (times flip)) (key")
        .replace("(times on)", if is_shown: "(times on)" else: "(times off)")
    writeStorage(cstring(KEY_SETTINGS), cstring(text))
    DOCUMENT.body.press("p", Held.Alt, "KeyP")
    expectThat isShown("profile") == is_shown, "key flips what person sees"
    expectThat settingsKept() == text, "text of other page stays; got `" & settingsKept() & "`"
  ended "Change of setting leaves text that other page of browser kept unheard"

  # Clear storage in other page: first text holds here again, as no tag does.
  INDEX_EXPECTED = run(["tag", NAME_TAGGED, "purdi"], INDEX_EXPECTED).index.get
  tagTyped("purdi")
  let
    index = storageText()
    dropped = textChanged(byId("tags"), byId("tags").textContent.to(cstring))
  discard other.localStorage.clear()
  await dropped
  expectThat byId("menu-open").querySelector(cstring("kbd")).text == "/",
    "first text gives menu its key again"
  let filled = textChanged(byId("tags"), byId("tags").textContent.to(cstring))
  discard other.localStorage.setItem(cstring(KEY_INDEX), cstring(index))
  await filled
  checkTags(NAME_TAGGED)
  discard all("#tags .remove")[^1].click()
  INDEX_EXPECTED = run(["untag", NAME_TAGGED, "purdi"], INDEX_EXPECTED).index.get
  checkTags(NAME_TAGGED)
  ended "First settings hold again once other page of browser clears storage"


proc typeSettings(text: string) =
  ## Put text into card of settings, as typing does, and close card.
  discard byId("menu-open").click()
  discard byId("found").querySelector(cstring(".row[data-act=\"settings\"]")).click()
  let field = all("#card .settings")[0]
  field.value = cstring(text)
  discard field.dispatchEvent(initInput())
  closeCardSuite()


proc checkKeys() =
  ## Press keys that text of settings gives, where page or browser already has use for them.
  let kept = settingsKept()
  typeSettings(SETTINGS_KEYS)
  checkTags(NAME_TAGGED)

  # Press key whose words read as line of other act: they find, and no Enter after it acts.
  DOCUMENT.body.press("F4", code = "F4")
  expectThat $byId("query").value.to(cstring) == "find tag purdi", "field shows what key finds"
  for _ in 1..2: byId("query").press("Enter")
  if isShown("palette-back"): byId("query").press("Escape")
  checkTags(NAME_TAGGED)
  ended "Key that finds runs no act that its words name"

  # Press key with Alt over chosen row: neither row nor act of key runs.
  DOCUMENT.body.press("/")
  typeInto("query", "tag purdi")
  byId("query").press("Enter", Held.Alt, "Enter")
  expectThat isShown("palette-back"), "menu stays open"
  checkTags(NAME_TAGGED)
  ended "Key with Alt over open menu runs no row and no act"

  # Press Escape, which text gives to menu: it still closes menu and card, and then opens menu.
  byId("query").press("Escape")
  expectThat not isShown("palette-back"), "Escape closes menu"
  sayLine("read " & TAG_STORED)
  DOCUMENT.body.press("Escape")
  expectThat not isShown("card") and not isShown("palette-back"), "Escape closes card"
  DOCUMENT.body.press("Escape")
  expectThat isShown("palette-back"), "Escape does its act where nothing stands on top"
  byId("query").press("Escape")
  ended "Escape closes what stands on top before its act counts"

  # Press Enter and Tab: each works control that has focus, and Enter does its act elsewhere.
  expectThat byId("menu-open").press("Enter"), "button keeps Enter"
  for element in [DOCUMENT.body, byId("menu-open")]:
    expectThat element.press("Tab"), "Tab moves focus, whatever text says"
  expectThat not isShown("palette-back"), "Tab does no act"
  expectThat not DOCUMENT.body.press("Enter"), "Enter does its act where no control has focus"
  checkNotice(some(Message.NoticeAbsent))
  ended "Enter and Tab keep working each control"

  # Keep key down, then press key that names sample by part of its name, as line does.
  DOCUMENT.body.press("t", Held.Alt, "KeyT", is_repeat = true)
  expectThat not isShown("profile"), "key that stays down flips nothing again"
  DOCUMENT.body.press("F2", code = "F2")
  expectThat nameInFront() == "la .kits.", "key opens sample as line does"
  typeInto("name", NAME_TAGGED)
  typeSettings(kept)
  ended "Key acts once, and names sample as line does"


proc stop(): JsObject = DOCUMENT.activeElement
  ## Give control that walk stands on.


proc next(count = 1) =
  ## Press key of next step so many times, wherever focus is.
  for _ in 1..count: stop().press("F6", code = "F6")


proc take() = stop().press("F7", code = "F7")
  ## Press key that takes what walk stands on.


proc leave() = stop().press("j", Held.Alt, "KeyJ")
  ## Press key that leaves what stands on top.


proc usable(): seq[JsObject] =
  ## List each control that person can use now, in order of page.
  all("a[href], button, input, textarea, summary").filterIt(
    it.isDrawn and not it.disabled.to(bool) and it.closest(cstring"[inert]").isNull)


proc precedes(a, b: JsObject): bool {.importjs: "(!!(#.compareDocumentPosition(#) & 4))".}
  ## Test first element stands before second one on page, and not around it.


proc expectNext(place: JsObject, name: string) =
  ## Step once, and check walk goes on from place, as Tab does, though control there can be gone.
  let following = usable().filterIt(place.precedes(it))
  next()
  expectThat following.len > 0 and stop() == following[0], "walk goes on after " & name &
      "; got `" & stop().text & "`"


proc reach(element: JsObject, name: string): int =
  ## Step until walk stands on element, and count presses; each one steps once round page at most.
  let most = all("a[href], button, input, textarea, summary").len + countRows()
  while stop() != element:
    if result > most:
      expectThat false, "walk reaches " & name
      return
    next()
    inc result


proc spell(letters: string): int =
  ## Take each letter from board, by its group first, and count presses.
  for letter in letters:
    for is_group in [true, false]:
      let found = all("#board-keys button").filterIt(it.translate.to(bool) == false and
          letter in it.text and (it.text.len > 1) == is_group)
      expectThat found.len == 1, "board offers `" & letter & "` once; got `" & $found.len & "`"
      if found.len != 1: return
      result += reach(found[0], "letter `" & letter & "`") + 1
      take()


proc checkWalk() {.async.} =
  ## Reach each control, spell words and take rows by three keys alone, as person with few does.
  let kept = settingsKept()
  typeSettings(SETTINGS_WALK)
  typeInto("name", NAME_TAGGED)

  # Walk once round page: each control that person can use comes once, in order, and back again.
  let controls = usable()
  discard stop().blur()
  var seen: seq[JsObject]
  for _ in 1..controls.len:
    next()
    seen.add stop()
  expectThat seen == controls, "walk stops once on each control, as Tab does; got `" &
      $seen.len & "` for `" & $controls.len & "`"
  next()
  expectThat stop() == controls[0], "walk comes round"
  for _ in 1..2: stop().press("F9", code = "F9")
  expectThat stop() == controls[^2], "walk goes back"
  discard stop().blur()
  take()
  expectThat not isShown("board"), "key that takes does nothing where walk stands nowhere"
  ended "Walk by three keys stops once on each control of page"

  # Tag thing by letters alone: gismu that they open stand first, and one of them ends line.
  discard reach(byId("entry"), "field of tags")
  take()
  expectThat isShown("board") and not byId("entry").isHeld, "board takes page's place"
  expectThat byId("board-name").text == Message.TagsEntry.words(LANGUAGE_PAGE) and
      byId("board").attribute("aria-describedby") == "board-name board-text",
    "board names field that it writes into; got `" & byId("board-name").text & "`"
  let capitals = all("#board-keys button").filterIt(it.text == "A B C D E F G")
  expectThat capitals.len == 1 and capitals[0].attribute("aria-label") ==
      LANGUAGE_PAGE.boardCapitals('A', 'G'), "screen reader tells capitals from small letters"
  look("with board of letters")
  let count = spell("cuk")
  expectThat $byId("entry").value.to(cstring) == "cuk" and byId("board-text").text == "cuk" and
      byId("board-said").text == "cuk", "field and board show letters taken"
  expectThat count < 40, "three letters take few presses; got `" & $count & "`"
  look("with names that letters open")
  let names = all("#board-keys button").filterIt(it.text == "cukta")
  expectThat names.len == 1, "board offers gismu; got `" & $texts("#board-keys button") & "`"
  discard reach(names[0], "gismu")
  take()
  INDEX_EXPECTED = run(["tag", NAME_TAGGED, "cukta"], INDEX_EXPECTED).index.get
  checkTags(NAME_TAGGED)
  expectThat not isShown("board") and stop() == byId("entry"), "field has focus again"
  INDEX_EXPECTED = run(["untag", NAME_TAGGED, "cukta"], INDEX_EXPECTED).index.get
  sayLine("untag cukta")
  checkTags(NAME_TAGGED)
  ended "Letters alone tag thing in front"

  # Write text with space and new line, take letter back, and leave letters, then board.
  let written = $byId("text").value.to(cstring)
  typeInto("text", "û𝐦")  # last letter takes two units of browser, and four bytes
  discard reach(byId("text"), "text")
  take()
  proc reachKey(message: Message) =
    ## Step to button of board that words name.
    discard reach(all("#board-keys button").filterIt(
        it.text == message.words(LANGUAGE_PAGE))[0], $message)
  reachKey(Message.BoardBack)
  take()
  expectThat $byId("text").value.to(cstring) == "û", "board takes whole letter back; got `" &
      $byId("text").value.to(cstring) & "`"
  expectThat stop().text == Message.BoardBack.words(LANGUAGE_PAGE),
    "next letter goes back by one press more"
  stop().press("F7", code = "F7", is_repeat = true)
  expectThat $byId("text").value.to(cstring) == "û", "key that stays down takes once"
  for message in [Message.BoardSpace, Message.BoardLine]:
    reachKey(message)
    take()
  discard spell("Hi!'")
  reachKey(Message.BoardBack)
  take()
  expectThat $byId("text").value.to(cstring) == "û \nHi!", "text holds each letter; got `" &
      $byId("text").value.to(cstring) & "`"
  let groups = texts("#board-keys button")
  discard reach(all("#board-keys button")[1], "second group")
  take()
  expectThat texts("#board-keys button") == groups[1].split(' '), "letters of group stand there"
  leave()
  expectThat texts("#board-keys button") == groups and stop().text == groups[1],
    "first press leaves letters, and walk stands on their group"
  DOCUMENT.body.press("/")
  expectThat not isShown("palette-back"), "no other key acts under board"
  leave()
  expectThat not isShown("board") and stop() == byId("text"), "second press leaves board"
  typeInto("text", written)
  ended "Letters write text, and each step back leaves one thing"

  # Open menu, step through its rows and onto its field, and run line that letters spell.
  discard reach(byId("menu-open"), "button of menu")
  take()
  proc chosen(): string = byId("query").attribute("aria-activedescendant")
    ## Read id of row that menu has chosen.
  let
    rows = countRows()
    is_on_field = stop() == byId("query") and
        all("#found .row[aria-selected=\"true\"]").len == 0
  expectThat isShown("palette-back") and rows > 1 and is_on_field,
    "walk stands on field of menu that it opens, and not past each act"
  next()
  expectThat chosen() == "found-0", "walk goes by rows"
  next()
  expectThat chosen() == "found-1", "row after row"
  for _ in 1..2: stop().press("F9", code = "F9")
  expectThat stop() == byId("query") and all("#found .row[aria-selected=\"true\"]").len == 0,
    "walk stands on field of menu"
  stop().press("ArrowDown")
  expectThat chosen() == "found-0", "arrow chooses first row from there"
  stop().press("F9", code = "F9")
  stop().press("ArrowUp")
  expectThat chosen() == "found-" & $(rows - 1), "other arrow chooses last one"
  next(2)
  discard reach(byId("query"), "field of menu")
  next(rows + 1)
  expectThat stop() != byId("query"), "walk goes on after last row"
  stop().press("F9", code = "F9")
  expectThat chosen() == "found-" & $(rows - 1), "walk comes back to last row"
  next(1)
  discard reach(byId("query"), "field of menu")
  take()
  discard spell("settin")
  look("with board of letters over menu")
  discard reach(all("#board-keys button").filterIt(
      it.text == Message.BoardDone.words(LANGUAGE_PAGE))[0], "end of line")
  take()
  expectThat isShown("card") and not isShown("board") and not isShown("palette-back"),
    "line that letters spell runs"
  expectNext(all("#card .title")[0], "title of card that menu opened")
  expectThat stop() == all("#card .close")[0], "card comes next, and not top of page"
  take()
  expectThat not isShown("card"), "walk reaches buttons of card"
  ended "Three keys walk menu, and letters write its line"

  # Name thing by letters, where index offers its names, and fill field to its bound.
  discard reach(byId("name"), "name of thing")
  typeInto("name", "notes/t")
  take()
  let offered = texts("#board-keys button").filterIt(it.startsWith("notes/"))
  expectThat NAME_STORED in offered and NAME_TAGGED in offered, "board offers names of index"
  discard reach(all("#board-keys button").filterIt(it.text == NAME_TAGGED)[0], "name of index")
  take()
  expectThat nameInFront() == NAME_TAGGED, "name comes in front"
  let full = repeat('a', 495) & " cukt"
  typeInto("entry", full)
  discard reach(byId("entry"), "field of tags")
  take()
  for word in ["a b c d e f g", "cukta"]:
    discard reach(all("#board-keys button").filterIt(it.text == word)[0], "`" & word & "`")
    take()
    if stop().text == "a": take()
    expectThat $byId("entry").value.to(cstring) == full and isShown("board"),
      "field takes no `" & word & "` past its bound, and its line goes nowhere"
  expectThat not isShown("entry-problem"), "word that is not whole is no tag of anybody"
  DOCUMENT.body.press("Escape")
  expectThat not isShown("board"), "Escape leaves board too"
  typeInto("entry", "")
  ended "Board offers names of index, and keeps bound of field"

  # Remove last tag, and take meaning on card: each control goes away under walk.
  tagTyped("purdi")
  closeCardSuite()
  let count_tags = texts("#tags .chip").len
  discard reach(all("#tags .remove")[^1], "last tag")
  take()
  expectThat texts("#tags .chip").len == count_tags - 1, "walk removes tag"
  next()
  expectThat stop() == byId("entry"), "walk goes on after tag that is gone"
  tagTyped(QUERY_ENGLISH)
  discard reach(all("#card .meanings button")[0], "first meaning")
  take()
  expectThat all("#card .title")[0].isFocused, "card reads meaning"
  expectNext(all("#card .title")[0], "title of card")
  typeInto("entry", "")

  # Let text run on behind card: control under it stays where it is once walk leaves card.
  sayLine("lines behind")
  tagTyped("purdi")
  # Sidebar slides in, and text wraps or runs on only after that begins, so let both stand.
  for _ in 1..3: await nextFrame()
  for moving in byId("side").getAnimations().toArray.to(seq[JsObject]): discard moving.finish()
  let under = usable().filterIt(not byId("side").contains(it).to(bool) and not it.isHeld)
  expectThat under.len > 0, "card stands over text"
  let covered = if under.len > 0: under[0] else: byId("text")
  discard reach(covered, "control under card")
  leave()
  expectThat not isShown("card") and stop() == covered and covered.isHeld,
    "walk keeps its place as card closes over it"
  sayLine("lines wrap")
  sayLine("untag purdi")
  INDEX_EXPECTED = indexStored()
  ended "Walk keeps its place where control goes away or stands under card"

  # Say line while board stands open: voice closes it, and nobody presses what stands under it.
  discard byId("voice").click()
  discard reach(byId("entry"), "field of tags")
  take()
  expectThat byId("heard").inert.to(bool), "board covers heard words too"
  say("garden gnome")
  expectThat not isShown("board") and isShown("palette-back"), "voice needs no board"
  say("close")
  say("stop")
  ended "Voice takes over from board"

  # Start over, and open text of other page: neither one gives keys of walk, so last ones stay.
  choose("settings")
  let (field, walked) = (all("#card .settings")[0], settingsKept())
  discard reach(buttonSettings(Message.SettingsReset), "button that starts over")
  take()
  let first = settingsKept()
  expectThat "(next)" notin first, "first text gives walk no key"
  expectThat all("#card .problems li").len == 1, "card says that keys of before stay"
  look("with keys of walk that text gives no more")
  discard reach(buttonSettings(Message.SettingsBefore), "button that brings back")
  take()
  expectThat settingsKept() == walked and all("#card .problems li").len == 0,
    "walk brings its own keys back"

  # Keep text from other page while board stands over settings: next letter goes after that one.
  discard reach(field, "text of settings")
  take()
  take()
  let other = SETTINGS_WALK & "# other #"
  writeStorage(cstring(KEY_SETTINGS), cstring(other))
  discard WINDOW.dispatchEvent(initStored(cstring(KEY_SETTINGS)))
  take()
  expectThat settingsKept() == other & "a", "letter goes after text of other page; got `" &
      settingsKept() & "`"
  leave()
  typeSettings(kept)
  ended "No text takes keys of walk away while page stands open"


proc checkWalkAsked() {.async.} =
  ## Ask for gismu by three keys: button that goes off and one that hides leave walk its place.
  let kept = settingsKept()
  typeSettings(SETTINGS_WALK)
  typeInto("name", "notes/walk.md")
  (ANSWER_GIVEN, FRAMES_WAITED) = (ANSWER_STUB, 2)
  typeInto("text", TEXT_ASKED)
  discard reach(byId("suggest"), "button that asks")
  let asked = textChanged(byId("status"), cstring(Message.StatusAsking.words(LANGUAGE_PAGE)))
  take()
  expectThat byId("suggest").disabled.to(bool), "button goes off while page asks"
  expectNext(byId("suggest"), "button that is off")
  await asked
  discard reach(byId("keep"), "button that keeps all")
  take()
  expectThat not isShown("keep"), "button hides once each is kept"
  next()
  expectThat stop() == all("#tiles .tile")[0], "first gismu comes next"

  # Give answer with no gismu while letters stand over settings: report waits in menu.
  ANSWER_GIVEN = "{\"tags\": []}"
  let answered = textChanged(byId("status"), cstring(Message.StatusAsking.words(LANGUAGE_PAGE)))
  discard byId("form").requestSubmit()
  choose("settings")
  let field = all("#card .settings")[0]
  discard reach(field, "text of settings")
  take()
  await answered
  expectThat field.isConnected.to(bool) and isShown("board"), "no report takes card away"
  leave()
  expectThat field.isFocused, "walk stands on text again"
  closeCardSuite()
  choose("report")
  expectThat cardRaw().len > 0, "menu holds report"
  closeCardSuite()
  ANSWER_GIVEN = ANSWER_STUB
  typeSettings(kept)
  ended "Answer and button that go away leave walk its place"


proc checkTexts() {.async.} =
  ## Replace text of settings twice, have storage refuse it, and have other page change it unheard.
  let
    kept = settingsKept()
    mine = SETTINGS_KEPT.replace("(key", "(key \"Slash\" (menu)) (key")
  typeSettings(mine)
  choose("settings")
  let
    field = all("#card .settings")[0]
    (list, said) = (all("#card .problems")[0], all("#card .part")[^1])
  proc text(): string = $field.value.to(cstring)
    ## Read text that card shows.
  proc typeText(text: string) =
    ## Put text into field, as typing does.
    field.value = cstring(text)
    discard field.dispatchEvent(initInput())
  for status in [list, said]:
    expectThat $WINDOW.getComputedStyle(status).display.to(cstring) != "none",
      "region of status stands before its first words, so screen reader hears them"

  # Start over, then open file: button brings each text back in turn, comments of person too.
  discard buttonSettings(Message.SettingsReset).click()
  let first = text()
  expectThat said.text.len > 0, "card says that other text counts now"
  all("#card input[type=\"file\"]")[0].chooseFile(cstring(SETTINGS_OTHER))
  for _ in 1..FRAMES_FILE:
    if text() == first: await nextFrame()
  var seen: seq[string]  # Each text of tests before this one comes after these.
  while text() notin seen:
    seen.add text()
    expectThat settingsKept() == text(), "text that comes back counts"
    discard buttonSettings(Message.SettingsBefore).click()
  expectThat seen[0 ..< min(seen.len, 3)] == [SETTINGS_OTHER, first, mine],
    "button brings back last text first; got `" & $seen & "`"
  expectThat text() == SETTINGS_OTHER, "button comes round to text that it left"
  ended "Each text that other one took place of comes back"

  # Type after other page wrote text with no event heard here: that text comes back too.
  let other = "# other #\n" & SETTINGS_OTHER
  writeStorage(cstring(KEY_SETTINGS), cstring(other))
  typeText(mine & " ")
  expectThat settingsKept() == mine & " ", "text of person counts"
  discard buttonSettings(Message.SettingsBefore).click()
  expectThat text() == other, "text of other page comes back; got `" & text() & "`"
  ended "Text that other page of browser wrote unheard comes back"

  # Name each line that does nothing, in order of text, and say it once while person types on.
  typeText(SETTINGS_IDLE)
  expectThat all("#card .problems li").mapIt(it.text.strip(chars = {'['}).split(':')[0]) ==
      (2..8).mapIt("Line " & $it), "card names each idle line; got `" &
      $texts("#card .problems li") & "`"
  look("with each idle line named on card")
  let item = all("#card .problems li")[0]
  typeText(SETTINGS_IDLE & " ")
  expectThat item.isConnected.to(bool), "list of same problems stays, so nobody hears it again"
  let notice = byId("notice").text
  DOCUMENT.body.press("F2", code = "F2")
  expectThat byId("notice").text == notice, "key with refused value says nothing of keeping"
  ended "Card names each line and key that does nothing"

  # Refuse each write: page says that it keeps no setting, and holds each change till write holds.
  typeText(mine)
  let (prototype, write) = (WINDOW.Storage.prototype, WINDOW.Storage.prototype.setItem)
  prototype.setItem = refusal()
  typeText(mine.replace("mine", "yours"))
  expectThat texts("#card .problems li").len == 1, "card says that browser keeps nothing"
  look("with settings that browser refuses to keep")
  for line in ["effort low", "times off"]:
    sayLine(line)
    expectThat byId("notice").text notin ["", Message.NoticeSetting.words(LANGUAGE_PAGE)],
      "page says that it did not keep `" & line & "`; got `" & byId("notice").text & "`"
  for part in ["# yours #", "(effort low)", "(times off)"]:
    expectThat part in text(), "text holds `" & part & "`; got `" & text() & "`"
  prototype.setItem = write
  sayLine("effort high")
  checkNotice(some(Message.NoticeSetting))
  expectThat texts("#card .problems li").len == 0 and "# yours #" in settingsKept(),
    "text is kept once browser keeps it again"
  closeCardSuite()
  ended "Page says where browser refuses to keep settings, and loses none of them meanwhile"

  # Give file through host, which asks person: card says what came of each answer.
  var code = ""
  let (host, claude) = (newJsObject(), newJsObject())
  host.save = proc(options: JsObject): JsObject =
    if code.len == 0: return resolved(newJsObject())
    let error = newJsObject()
    error.code = cstring(code)
    rejected(error)
  for is_granted in [true, false]:
    claude.use = proc(name: cstring): JsObject =
      if is_granted: resolved(host) else: rejected(host)
    WINDOW.claude = claude
    choose("settings")
    for _ in 1..3: await nextFrame()
    expectThat buttonSettings(Message.SettingsSave).isNull != is_granted,
      "card offers file only where host takes it"
    if not is_granted: break
    for (answer, message) in [
      ("", Message.SettingsGiven.words(LANGUAGE_PAGE)), ("declined", ""),
      ("unavailable", Message.SettingsFailed.words(LANGUAGE_PAGE)),
    ]:
      code = answer
      discard buttonSettings(Message.SettingsSave).click()
      expectThat all("#card .part")[^1].text == Message.SettingsAsked.words(LANGUAGE_PAGE),
        "card says that host asks"
      for _ in 1..3: await nextFrame()
      expectThat all("#card .part")[^1].text == message, "card says what came of file; got `" &
          all("#card .part")[^1].text & "`"
    closeCardSuite()
  closeCardSuite()
  WINDOW.claude = jsUndefined

  # Change value twice by line: text of settings before each change comes back.
  for model in ["one", "two"]: sayLine("model " & model)
  choose("settings")
  discard buttonSettings(Message.SettingsBefore).click()
  expectThat "(model \"one\")" in settingsKept(), "value that line wrote over comes back; got `" &
      settingsKept() & "`"
  closeCardSuite()
  typeSettings(kept)
  ended "Text of settings goes out through host, and card says what came of it"


proc checkPost() =
  ## Submit form where page has no runtime: it posts, once page keeps name of thing in front.
  var is_posted = false
  byId("form").addEventListener(cstring("submit"), proc(event: JsObject) =
    is_posted = not event.defaultPrevented.to(bool)
    discard event.preventDefault())  # Post would leave page, so suite stops it here.
  typeInto("text", " ")
  discard byId("form").requestSubmit()
  expectThat not is_posted, "form with no text posts nothing"
  checkProblems([("text", Message.ProblemText.words(LANGUAGE_PAGE))])
  typeInto("text", TEXT_ASKED)
  discard byId("form").requestSubmit()
  expectThat is_posted, "form posts to server"
  let kept = readSession(cstring(KEY_NAME))
  expectThat not kept.isNull and $kept.to(cstring) == nameInFront(), "page keeps name for next load"
  ended "Form posts to server, and page keeps name of thing till server answers"


proc runSuite(mode: string) {.async.} =
  ## Check page in mode, then post end of run.
  let width = $WINDOW.innerWidth.to(int)
  report "[Suite] Internal: Tag page, mode " & mode & ", " & width & " px"
  expectThat width == $DOCUMENT.body.dataset.width.to(cstring), "window has width drive names"

  # Find true width of glyphs on texts of bar, whose boxes add whole pixels alone to them.
  #   One text can come to whole width by chance, so one of them with part of pixel is enough.
  #   Sibling: `curator/knower/tests/browser/suite_page.nim` (#2133), which holds same (II.9).
  let widths = all(".bar nav a, .bar h1 [lang], .bar button")
      .mapIt(it.getBoundingClientRect().width.to(float))
  expectThat widths.anyIt(abs(it - round(it)) >= STEP_LAYOUT),
    "browser rounds no glyph to whole pixels; got widths `" & $widths & "`"
  ended "Browser has window that drive names, and draws each glyph at its true width"

  # Check page as mode leaves it.
  case mode
  of MODE_RUNTIME:
    await checkRefusals()
    await checkRuntime()
    await checkVoiceHost()
    await checkWalkAsked()
  of MODE_ANSWERED: checkAnswered()
  of MODE_NONE: checkKeptNone(Message.StatusRunNone)
  of MODE_UNREAD: checkKeptNone(Message.StatusRunUnread)
  of MODE_SERVED: checkServed()
  else:
    INDEX_EXPECTED = indexStored()
    checkExample()
    await checkFaces()
    await checkBar()
    checkFront()
    checkSettingsFirst()
    await checkTagging()
    checkCard()
    await checkSide()
    checkVoice()
    checkFocus()
    checkUndoKept()
    checkCostsTagging()
    checkOpening()
    checkMenu()
    checkVoiceOpening()
    checkSamples()
    checkCostsFinding()
    checkRemoval()
    checkUndo()
    checkRefusedWrite()
    await checkOtherPage()
    await checkCommand()
    await checkProfile()
    checkLines()
    await checkSettings()
    checkKeys()
    await checkTexts()
    await checkWalk()
    checkPost()
  reportEnd(if countFailures() > 0: 1 else: 0)

let MODE = $DOCUMENT.body.dataset.mode.to(cstring)  ## Hold mode of run, from `data-mode` of `body`.
initReporter()
DOCUMENT.querySelector(cstring(".page")).lang = cstring("")  # shell names it, and script must too
if MODE == MODE_RUNTIME: stub()
if MODE in [MODE_RUNTIME, MODE_SERVED, MODE_ANSWERED, MODE_NONE, MODE_UNREAD]: standNothing()
else: standBrowser()
if MODE == MODE_SERVED:
  addServed("", REPORT_SERVED, CODE_SERVED)
  writeStorage(cstring(KEY_INDEX), cstring(TEXT_UNREAD))
  writeSession(cstring(KEY_NAME), cstring(NAME_TAGGED))
if MODE == MODE_ANSWERED:
  addServed(OUTPUT_ANSWERED, REPORT_ANSWERED, 0)
  writeStorage(cstring(KEY_SETTINGS), cstring(SETTINGS_KEPT))
if MODE == MODE_NONE: addServed("", REPORT_ANSWERED, 1)
if MODE == MODE_UNREAD: addServed(OUTPUT_UNREAD, REPORT_ANSWERED, 0)
if MODE notin [MODE_RUNTIME, MODE_SERVED, MODE_ANSWERED, MODE_NONE, MODE_UNREAD]:
  writeStorage(cstring(KEY_INDEX), cstring(TEXT_BEFORE))
  byId("works").textContent = cstring($ %*[{"name": WORK.name, "text": WORK.text,
      "source": WORK.source}])
WINDOW.addEventListener(cstring("load"), proc(event: JsObject) = discard runSuite(MODE))
