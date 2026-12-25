## Try each kind of work of tag page over index and text of growing size, for panel of profile.
##   Each work is routine that act of person runs: same verb, same storage, same elements drawn.
##     It runs on index made here, with elements off screen, under key of storage of its own.
##     So trial reads and writes no tag of person, and drops its key once it is over.
##     Read of height after each work makes browser lay elements out, so time holds that too.
##   |------|---------------------------------------------|--------------------------------------|
##   | Work | What runs                                   | What grows                           |
##   |------|---------------------------------------------|--------------------------------------|
##   | Load | index read from storage                     | things of index                      |
##   | Tag  | tag kept, or removed, in turn               | things of index                      |
##   | Menu | menu listed for empty query, as key opens it | things of index                      |
##   | Find | menu listed for one gismu                   | things of index                      |
##   | Ask  | prompt written                              | text                                 |
##   |Answer| answer of worked example read and drawn     | text, which report of answer names   |
##   |------|---------------------------------------------|--------------------------------------|

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[asyncjs, jsffi, options, strutils]

import tallier

import ../src/rictadni/[index, suggestions, tags]
import ../src/rictadni/lists/gismu
import ./[browser, keeping, profile, shown, tagging, words]


const  #  Fix sizes, rounds, and what trial works on.
  THINGS_SIZES = [10, 100, 1_000, 10_000]  ## Count things of index, at each size.
  KIBIBYTES_SIZES = [1, 4, 16, 64]  ## Count KiB of text, at each size; reader cuts text past last.
  ROUNDS_SIZES = 3  ## Count runs of each work at each size; panel shows middle one.
  WORKS_THINGS = [Work.Load, Work.Tag, Work.Menu, Work.Find]  ## Hold works that index grows.
  WORKS_TEXT = [Work.Ask, Work.Answer]  ## Hold works that text grows.
  TAGS_THING_MOST = 8  ## Bound tags of thing made here; things take 1 to 8 in turn.
  STRIDE_TAGS = 7  ## Hold step through list of gismu from tag to tag, so things differ.
  KEY_TRIAL = "rictadni trial"  ## Hold key of storage that trial writes and drops.
  TAG_TRIAL = "cukta"  ## Hold gismu that trial tags with and finds.

var TALLY_TRIAL: Tally[Work]
  ## Hold time of each run of work, since each step of trial reaches it.

proc nextFrame(): Future[void] {.importjs:
    "(new Promise((done) => requestAnimationFrame(() => setTimeout(done, 0))))".}
  ## Wait till browser painted, so page answers person between two works.


proc name(at: int): string = "trial/" & align($at, 5, '0')
  ## Name thing of trial by its place, so names sort as they are made.


proc initIndexTrial(count: int): Index =
  ## Make index of so many things, each with 1 to 8 gismu of list, same at each run.
  var tags: seq[Tag]
  for entry in LIST_GISMU:
    let reading = entry.word.readTag
    if reading.is_tag and entry.word != TAG_TRIAL: tags.add reading.tag
  var next = 0
  for at in 0..<count:
    var kept: seq[TagKept]
    for _ in 0 .. at mod TAGS_THING_MOST:
      kept.add TagKept(tag: tags[next], confidence: some(50))
      next = (next + STRIDE_TAGS) mod tags.len
    result.entities.add Entity(name: name(at), kept: kept)


proc initHosts(frame: JsObject): Hosts =
  ## Make elements that tagging part draws into, off screen, in boxes of same style as page.
  let (front, menu) = (make("div", "text"), make("div", "palette"))
  result = Hosts(name: make("input"), tags: make("ul", "strip"), entry: make("input"),
      problem: make("p", "problem"), suggested: make("ul", "tiles"), keep: make("button"),
      card: make("section", "card"), blank: make("p"), terms: make("ul", "terms"),
      found: make("ul", "found"), notice: make("p", "notice"))
  discard front.append(result.name, result.tags, result.entry, result.problem, result.suggested,
      result.keep, result.notice)
  discard menu.append(result.terms, result.found)
  discard frame.append(front, menu, result.card, result.blank)


proc toWork(work: Work; text, answer: string): proc(round: int) =
  ## Give routine that runs work once.
  case work
  of Work.Load: result = proc(round: int) = discard readKept(KEY_TRIAL)
  of Work.Tag: result = proc(round: int) =
    if round mod 2 == 0: tagWith([TAG_TRIAL]) else: untagWith(TAG_TRIAL)
  of Work.Menu: result = proc(round: int) = findShown("", [])
  of Work.Find: result = proc(round: int) = findShown(TAG_TRIAL, [])
  of Work.Ask: result = proc(round: int) = discard text.toPassage.toPromptAlone.len
  else: result = proc(round: int) =
    suggest(LANGUAGE_PAGE.toShownAnswer(text, answer, MODEL_PAGE).suggestions)


proc cell(work: Work, at: int): JsObject =
  ## Find cell of work at size of index `at`.
  DOCUMENT.querySelector(cstring("#profile-sizes [data-work=\"" & $work & "\"] [data-at=\"" &
      $at & "\"]"))


proc drawSizes*() =
  ## Draw table of sizes, with each cell empty until trial fills it.
  let table = byId("profile-sizes")
  discard table.replaceChildren()
  for (message, sizes, works) in [
    (Message.SizesThings, @THINGS_SIZES, @WORKS_THINGS), (Message.SizesText, @KIBIBYTES_SIZES,
    @WORKS_TEXT),
  ]:
    let (body, head) = (make("tbody"), make("tr"))
    discard head.append(make("th", "", message.words(LANGUAGE_PAGE)))
    for size in sizes: discard head.append(make("th", "", LANGUAGE_PAGE.whole(size)).asData)
    discard body.append(head)
    for work in works:
      let (row, title) = (make("tr"), make("td"))
      title.write(work.message.words(LANGUAGE_PAGE))
      discard row.setAttribute(cstring("data-work"), cstring($work))
      discard row.append(title)
      for at in 0..<sizes.len:
        let cell = make("td", "", "·").asData
        discard cell.setAttribute(cstring("data-at"), cstring($at))
        discard row.append(cell)
      discard body.append(row)
    discard table.append(body)


proc trySizes*(text, answer: string) {.async.} =
  ## Run each work at each size, smallest first, and write middle time into its cell.
  ##   Text is worked example's, repeated up to each size.
  ##   Tagging part holds thing of trial only while one run goes on, and gives page back after it.
  ##   Time of run holds layout of what it drew.
  ##   Button is off while trial runs, so second press starts none.
  byId("profile-try").disabled = true
  drawSizes()
  let (frame, front) = (make("div", "trial"), DOCUMENT.querySelector(cstring(".page")))
  discard frame.setAttribute(cstring("aria-hidden"), cstring("true"))
  discard frame.setAttribute(cstring("translate"), cstring("no"))
  frame.inert = true
  discard front.append(frame)
  let hosts = initHosts(frame)
  for at in 0..<THINGS_SIZES.len:
    let
      index = initIndexTrial(THINGS_SIZES[at])
      text_sized = text.repeat(1024 * KIBIBYTES_SIZES[at] div text.len + 1)
          .substr(0, 1024 * KIBIBYTES_SIZES[at] - 1)
    discard index.keep(KEY_TRIAL)
    var held = TAGGING_PAGE
    initTagging(hosts, index, name(THINGS_SIZES[at] div 2),
        on_change = proc(index: Index) = discard index.keep(KEY_TRIAL), on_find = nil,
        on_open = nil)
    swap(held, TAGGING_PAGE)
    for work in @WORKS_THINGS & @WORKS_TEXT:
      let run_work = toWork(work, text_sized, answer)
      TALLY_TRIAL.start(is_counting = false)
      for round in 0..<ROUNDS_SIZES:
        await nextFrame()
        swap(held, TAGGING_PAGE)
        TALLY_TRIAL.run:
          run_work(round)
          discard frame.offsetHeight.to(int)
        swap(held, TAGGING_PAGE)
      let ms = TALLY_TRIAL.median(Unit.Run, Measure.Time).get(0)
      TALLY_TRIAL.stop
      cell(work, at).textContent = cstring(LANGUAGE_PAGE.milliseconds(ms))
  discard frame.remove()
  unstore(KEY_TRIAL)
  byId("profile-try").disabled = false
