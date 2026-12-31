## Try each kind of work of tag page over index and text of growing size, for panel of profile.
##   Each work is routine that act of person runs: same verb, same elements drawn.
##     It runs on index made here, with elements off screen, and writes nothing to storage.
##       So it takes no room there, where person may have little left.
##       Cost: trial leaves out write itself, about 2 ms at 10,000 things (`PROVENANCE.md`).
##     Read of height after each work makes browser lay elements out, so time holds that too.
##   Trial stops once panel is hidden, since nobody reads it then (VII.3).
##   Tally of page stands aside while work of trial runs, so act of person takes none of its stages.
##     Such act still waits for that work, and shows wait as time of browser.
##   |------|----------------------------------------------|--------------------------------------|
##   | Work | What runs                                    | What grows                           |
##   |------|----------------------------------------------|--------------------------------------|
##   | Load | text of index read                           | things of index                      |
##   | Tag  | tag kept, or removed, in turn                | things of index                      |
##   | Menu | menu listed for empty query, as key opens it | things of index                      |
##   | Find | menu listed for one gismu                    | things of index                      |
##   | Ask  | prompt written                               | text, on smallest index              |
##   |Answer| answer of worked example read and drawn      | text, on smallest index              |
##   |------|----------------------------------------------|--------------------------------------|

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, asyncjs, jsffi, options, strutils]

import tallier

import ../src/rictadni/[index, nif, suggestions, tags]
import ../src/rictadni/lists/gismu
import ./[browser, profile, shown, tagging, words]


const  #  Fix sizes, rounds, and what trial works on.
  THINGS_SIZES = [10, 100, 1_000, 10_000]
    ## Count things of index, at each size: tenfold each time, so growth with index reads off row.
    ##   Last is size of index that search is timed on too (PROVENANCE.md, Figures).
  KIBIBYTES_SIZES = [1, 4, 16, BYTES_PASSAGE_MAX div 1024]
    ## Count KiB of text, at each size: fourfold each time, up to cap that reader cuts text at.
  ROUNDS_SIZES = 3
    ## Count runs of each work at each size; panel shows slowest, then middle one.
    ##   Three is fewest whose middle is neither slowest nor fastest, and person waits for each.
  WORKS_THINGS = [Work.Load, Work.Tag, Work.Menu, Work.Find]  ## Hold works that index grows.
  WORKS_TEXT = [Work.Ask, Work.Answer]  ## Hold works that text grows.
  TAGS_THING_MOST = 8
    ## Bound tags of thing made here; things take 1 to 8 in turn, as those of that index do.
  STRIDE_TAGS = 7
    ## Hold step through list of gismu from tag to tag, so things that stand together differ.
    ##   It shares no factor with 1,341 gismu walked, so walk meets each before it repeats one.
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


proc initField(): Field =
  ## Make field with its line, hidden as that of page is.
  result = Field(input: make("input"), problem: make("p", "problem"))
  result.problem.hidden = true


proc initHosts(frame: JsObject): Hosts =
  ## Make elements that tagging part draws into, off screen, in boxes of same style as page.
  let (front, menu) = (make("div", "text"), make("div", "palette"))
  result = Hosts(name: initField(), tags: make("ul", "strip"), entry: initField(),
      suggested: make("ul", "tiles"), keep: make("button"), card: make("section", "card"),
      blank: make("p"), terms: make("ul", "terms"), found: make("ul", "palette-list"),
      notice: make("p", "notice"))
  discard front.append(result.name.input, result.name.problem, result.tags, result.entry.input,
      result.entry.problem, result.suggested, result.keep, result.notice)
  discard menu.append(result.terms, result.found)
  discard frame.append(front, menu, result.card, result.blank)


proc routine(work: Work; index_text: cstring; count: int; text, answer: string): proc(round: int) =
  ## Give routine that runs work once, over text of index that holds count of things, or over text.
  case work
  of Work.Load: result = proc(round: int) =
    let loaded = ($index_text).readIndex
    doAssert loaded.index.entities.len == count, "Trial should read each thing it made; got `" &
        $loaded.index.entities.len & "` for `" & $count & "`."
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
  let (table, note) = (byId("profile-sizes"), make("caption"))
  note.write(LANGUAGE_PAGE.noteRounds(ROUNDS_SIZES))
  discard table.replaceChildren(note)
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
  ## Run each work at each size, smallest first, and write its slowest time and its middle one.
  ##   Slowest stands first, since person who repeats act notices that one (VII.13).
  ##   Text is worked example's, repeated up to each size.
  ##   Tagging part holds thing of trial only while one run goes on, and gives page back after it.
  ##   Button says that it is off while trial runs, and keeps focus, so keyboard keeps its place.
  let button = byId("profile-try")
  if button.getAttribute(cstring("aria-disabled")).toText == "true": return
  discard button.setAttribute(cstring("aria-disabled"), cstring("true"))
  drawSizes()
  let frame = make("div", "trial")
  discard frame.setAttribute(cstring("aria-hidden"), cstring("true"))
  discard frame.setAttribute(cstring("translate"), cstring("no"))
  frame.inert = true
  discard DOCUMENT.querySelector(cstring(".page")).append(frame)
  let hosts = initHosts(frame)
  TALLY_TRIAL.start(is_counting = false)
  block trial:
    for at in 0..<THINGS_SIZES.len:
      for (works, count) in [(@WORKS_THINGS, THINGS_SIZES[at]), (@WORKS_TEXT, THINGS_SIZES[0])]:
        let
          index = initIndexTrial(count)
          index_text = cstring(index.toNif)
          size = 1024 * KIBIBYTES_SIZES[at]
          text_sized = text.repeat(size div text.len + 1).substr(0, size - 1)
        var
          held = TAGGING_PAGE
          idle: Tally[Work]  # Tally that never starts, so stages of trial charge nobody.
        initTagging(hosts, index, name(count div 2), on_change = proc(index: Index) =
          discard cstring(index.toNif), on_find = nil, on_open = nil)
        swap(held, TAGGING_PAGE)
        for work in works:
          let run_work = work.routine(index_text, count, text_sized, answer)
          var times: array[ROUNDS_SIZES, float]
          for round in 0..<ROUNDS_SIZES:
            await nextFrame()
            if byId("profile").hidden.to(bool): break trial
            swap(held, TAGGING_PAGE)
            swap(idle, TALLY_PAGE)
            TALLY_TRIAL.run:
              run_work(round)
              discard frame.offsetHeight.to(int)
            swap(idle, TALLY_PAGE)
            swap(held, TAGGING_PAGE)
            times[round] = TALLY_TRIAL.reading(Unit.Run).get.whole[Measure.Time].get(0)
          times.sort(SortOrder.Descending)
          discard cell(work, at).replaceChildren(
            make("span", "", LANGUAGE_PAGE.milliseconds(times[0])),
            make("span", "", LANGUAGE_PAGE.milliseconds(times[ROUNDS_SIZES div 2])),
          )
  TALLY_TRIAL.stop
  discard frame.remove()
  discard button.removeAttribute(cstring("aria-disabled"))
