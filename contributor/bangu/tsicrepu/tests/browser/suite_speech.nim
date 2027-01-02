## Drive built page of speech in Chromium, in mode that `data-mode` of `body` names, and check it.
##   `tools/page.nim drive` runs this script before script of page.
##
##   |--------------|---------------------------------------------------------------------------|
##   | Mode         | Page as run                                                               |
##   |--------------|---------------------------------------------------------------------------|
##   | `recordings` | suite opens each phrase of archive as person opens file, then acts on it  |
##   | `paced`      | machine looks quick, then slow, then quick again, while suite says each   |
##   |              | phrase into microphone, as fast as page hears it                          |
##   | `microphone` | Chromium plays one phrase as microphone, at pace that page chose          |
##   | `cleared`    | microphone says same phrase again and again, while suite clears page and  |
##   |              | stops and starts, also behind recordings that page still hears            |
##   | `first`      | same phrase comes while model still loads, from browser that is slow      |
##   | `lost`       | microphone breaks as it opens, and later as it hears                      |
##   | `refused`    | browser has no microphone, and file holds no audio                        |
##   | `missing`    | server lacks model, while microphone works                                |
##   | `asked`      | server lacks model, which page learns while browser asks for microphone   |
##   | `typed`      | suite runs each action by typed line alone, then by key alone, and works  |
##   |              | file of settings                                                          |
##   | `spoken`     | suite runs each action by voice alone; it answers in place of worker,     |
##   |              | since no recording that is free to take says those lines                  |
##   | `short`      | text is shorter than window of phone, in words of page as they ship       |
##   | `stretched`  | words of page are longer and in brackets, in window of `data-width`       |
##   |--------------|---------------------------------------------------------------------------|
##
##   Each act is event that page listens for, so suite drives wiring of page too (IX.5).
##   Text of each recording comes from list in its archive, since `tools/recordings.nim`, which
##       declares both, runs programs, and no browser does.
##   Sounds are counted, and count is held to floor, since browser changes rate of recording itself.
##     Native listener holds exact counts (`tests/measured/hear_recordings.nim`).
##   Each wait ends on what page shows, and never on span of time.
##     Page that never shows it ends at `TIMEOUT_PAGE` of `tools/drive.nim`.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[asyncjs, jsffi, math, sequtils, strutils]

import ../../app/page/[actions, exchanges, files, words]
from ../../app/page/browser import countBelow, firstBelow, scrollToEnd, topOf
import ../../src/tsicrepu/[leaves, listening, waves]
import ../suites/[scorer, speaker]
import ./[probes, report]


const  #  Fix what each mode reads, and what it expects.
  ADDRESS_RECORDINGS = "/drive/"  ## Fix address of what archive of recordings holds.
  PREFIX_PHRASES = "Jbo-"  ## Fix how name of each recording of phrase starts.
  SPOKEN = "Jbo-xu_do_se_glibau,jbobau.ogg"  ## Name recording that false microphone plays.
  SHORT = "Jbo-coi.ogg"  ## Name recording that is shorter than whole window of model.
  RIGHT_LEAST = 70
    ## Fix least right sounds of 87 in phrases; 74 came at pace `Steady`, and 77 at `Quick`.
  WRONG_MOST = 2  ## Fix most wrong sounds there; none came.
  RIGHT_LEAST_LIVE = 11
    ## Fix least right sounds of `SPOKEN` from microphone; 13 to 16 of 18 came, as pieces of audio
    ##   met windows of model in other places.
  SECONDS_DELAY_MOST = 4.0
    ## Fix budget of slowest live syllable, from its end to page; 1.8 came on 2026-12-28.
    ##   Worker at half speed of speech breaks it, since `SPOKEN` lasts 6 s; slower code may not.
    ##     `tests/measured/hear_recordings.nim` holds delay in time of audio exactly.
  MILLISECONDS_QUICK = 1  ## Fix time of clock at each look, so that machine looks quick.
  MILLISECONDS_SLOW = 1_000  ## Fix it so that machine looks slow; window takes two looks at least.
  STEPS_LOADING_MOST = 15  ## Fix most steps of loading that page says, i.e. one for each 10 MB.
  CONTRAST_LEAST = 4.5  ## Fix least contrast of text, as WCAG 2.2 asks at level AA (1.4.3).
  PEAK_LEAST = 0.8  ## Fix least loudest sample of syllable that card plays, of 1.
  EDGE_MOST = 0.05  ## Fix loudest sample in first and last millisecond of it, since step clicks.
  LIKENESS_LEAST = 0.95  ## Fix least correlation of syllable played with same part of recording.
  RECORDINGS_QUEUED = 2
    ## Fix how often `SPOKEN` waits before live speech, i.e. 12.5 s that slow machine hears in 6.
  SECONDS_SHOWN = 0.011  ## Fix step of times that card shows, and thousandth for their sum.
  COPIES_HEARD = 400
    ## Fix how often suite repeats 7 syllables of `SPOKEN`, so text is longer than three windows.
  ROOM_MOST = 10.0
    ## Fix most pixels that line leaves free past letters that start next one.
    ##   Space after pause takes 6 of them, and margins of two buttons take 3.
  STEP_LAYOUT = 1.0 / 64.0
    ## Hold pixels of step that Chromium lays text out in, so no width has smaller part of pixel.
  SHARE_QUIET = 0.5
    ## Fix level of recording that stands for quiet microphone.
    ##   Loudest sample of `gli` in `SPOKEN` is then 0.009 of 1, beside 0.033 of `BAU`.
  PIXELS_HIDDEN = 10.0  ## Fix how much of chosen syllable bar hides, of 42 that line takes.
  PIXELS_LINE = 42  ## Fix step from one line of syllables to next.
  PIXELS_NEAR = 84
    ## Hold how near its end page follows new syllables, as `app/page/speech.nim` has it.
  PIXELS_RING = 4.0  ## Hold room that `pages/speech.html` gives ring of button that key is at.
  PIXELS_UNDER = 28.0
    ## Hold how far below bar shared sidebar shows syllable that bar would hide as it opens.
    ##   It is `GAP_BAR` of `ricysoho/sidebar`, which exports it to nobody.
    ##   Bar takes second line on phone then.
  LINES_WALKED = 8  ## Fix lines that suite opens and closes times at.
  ASKS_SILENT = 3  ## Count pieces of microphone that suite reads while card plays.
  LEAVES_LIVE = 6
    ## Fix syllables that suite waits for, up to next pause, before it stops microphone.
    ##   `SPOKEN` has 7, of which 5 stand before its second pause, and model can join last two.


type TurnMicrophone = object  ## Define action that opens or stops microphone.
  action: Action
  is_done: proc (): bool  ## Tell whether page shows it.


proc waitFor(is_done: proc (): bool) {.async.} =
  ## Wait until page shows what suite asks for.
  while not is_done(): await nextFrame()


func words(message: Message): string = message.words(LANGUAGE_PAGE)
  ## Give words that page should show for message.
proc isSaid(message: Message): bool = text("status") == message.words
  ## Tell whether page says message now.


proc readTexts(): Future[seq[tuple[file, text: string]]] {.async.} =
  ## Read name and text of each phrase from list of archive.
  let list = $await fetchText(ADDRESS_RECORDINGS & "texts.tsv")
  return list.splitLines.filterIt(it.startsWith(PREFIX_PHRASES)).mapIt(it.split('\t')).mapIt(
    (file: it[0], text: it[1]))


proc hear(file: string) {.async.} =
  ## Open recording, and wait until page heard it behind what it heard before.
  byId("status").textContent = cstring("")
  await giveFile(cstring(ADDRESS_RECORDINGS & file), cstring(file))
  await waitFor(proc (): bool = Message.StateDone.isSaid)



proc typeLine(line: string) =
  ## Write line into field and press Enter.
  writeIn("line", cstring(line))
  submit("line-form")


proc checkCard() =
  ## Open card of syllables by pointer and by key, and hold what it says and where key goes.
  clickAt(".leaf")
  expectThat "card".isShown, "click on syllable opens its card"
  expectThat $byId("card").querySelector(cstring("h2")).textContent.to(cstring) ==
      $DOCUMENT.querySelector(cstring(".leaf")).textContent.to(cstring), "card names its syllable"
  clickAt(".leaf ~ .leaf")
  expectThat isFocused(".leaf ~ .leaf"), "click on next syllable takes key there"
  expectThat count(".leaf[aria-pressed=true]") == 1, "one syllable is chosen"
  clickAt(".leaf ~ .leaf")
  expectThat not "card".isShown, "second click on syllable closes its card"

  # Go by key to card and back.
  discard DOCUMENT.querySelector(cstring(".leaf ~ .leaf")).click()
  expectThat isFocused("#card-play"), "key that opens card goes on in it"
  discard byId("card-play").click()
  press("Escape", "Escape")
  expectThat not "card".isShown, "Escape closes card"
  expectThat isFocused(".leaf ~ .leaf"), "key goes back to its syllable"



proc checkPlayed() {.async.} =
  ## Play each syllable of quiet recording, and hold it against that recording.
  ##   Fault as found by hand on 2026-12-25: syllable played far too quiet, and cut at both ends.
  ##     First repair still left `gli` quiet, since louder `BAU` beside it set level of both.
  quieten(SHARE_QUIET)
  watchPlayed()
  await loadRecording(ADDRESS_RECORDINGS & SPOKEN)
  let count_said = wordsSaid().len
  for _ in 1..2: await hear(SPOKEN)  # Second one holds same syllables, later.
  let
    count = count(".leaf") div 2
    steps = wordsSaid()[count_said..^1].filterIt(($it).startsWith("Hearing"))
  expectThat steps.len > 0 and steps[0 ..< steps.len div 2] == steps[steps.len div 2 .. ^1],
      "status counts each recording from its own start; got `" & steps.mapIt($it).join("`, `") & "`"
  var spans: seq[seq[float]]  # Seconds where each syllable of first one starts and ends.
  for at in 0 ..< 2 * count:
    discard DOCUMENT.querySelectorAll(cstring(".leaf"))[at].click()
    discard byId("card-play").click()
    expectThat countPlaying() == 1, "new sound stops one before it; got `" & $countPlaying() & "`"
    let
      words = $byId("card-parts").querySelector(cstring("p")).textContent.to(cstring)
      times = words.splitWhitespace.filterIt(it[0] in Digits).mapIt(it.parseFloat)
    expectThat times.len == 2, "card says when syllable starts and ends; got `" & words & "`"
    if at < count: spans.add times
    else:
      let later = times[0] - spans[at-count][0] - countRecording() / RATE
      expectThat abs(later) <= SECONDS_SHOWN, "second speech starts where first one ends; got `" &
          $later & "` s after it"
    let
      span = spans[at mod count]
      played = comparePlayed(int(span[0] * RATE + 0.5), int(span[1] * RATE + 0.5))
      figures = ["count", "count_wanted", "likeness", "peak", "peak_all", "peak_said", "edge"]
        .mapIt(it & " " & $played[cstring(it)].to(float)).join(", ")
    report "played\t" & words & "\t" & figures
    expectThat played.rate.to(int) == RATE, "suite compares at rate of page"
    expectThat abs(played.count.to(int) - played.count_wanted.to(int)) <= 1,
        "card plays quarter of second on each side, where recording holds it; got " & figures
    expectThat played.likeness.to(float) >= LIKENESS_LEAST, "card plays syllable; got " & figures
    expectThat played.peak.to(float) >= PEAK_LEAST, "syllable itself is loud; got " & figures
    expectThat played.peak_all.to(float) <= 1, "no part of sound is cut at top; got " & figures
    expectThat played.edge.to(float) <= EDGE_MOST, "sound starts and ends softly; got " & figures
    press("Escape", "Escape")
  await waitFor(proc (): bool = countPlaying() == 0)  # Sound runs, so its count is no empty one.

  # Empty page while sound plays.
  discard DOCUMENT.querySelector(cstring(".leaf")).click()
  discard byId("card-play").click()
  discard byId("clear").click()
  expectThat countPlaying() == 0, "page that is emptied plays nothing"



proc checkGlyphs() =
  ## Hold that browser gives each glyph its true width, as browser of person does.
  ##   Fault that it pins: Chromium of store rounds each to whole pixels, unless flag forbids it.
  ##     Text that person sees leave its box could then pass here (#2139).
  ##   Text can come to whole width by chance, so one with part of pixel is enough.
  ##   Siblings: `curator/knower/tests/browser/suite_page.nim` (#2133), and suite of page of
  ##       `rictadni` (#2142), which hold same (II.9).
  let widths = widthsText(".brand, .row .chip")
  expectThat widths.anyIt(abs(it - round(it)) >= STEP_LAYOUT), "text has part of pixel; got `" &
      $widths & "`"


proc checkWidth() =
  ## Hold that each part is as wide as bar of page, and that line breaks at its edge alone.
  ##   Fault that it pins: text stopped at 828 pixels in every wider window (#1920).
  let heard = byId("heard").getBoundingClientRect()
  for selector in [".brand", ".row", "#status", ".about", ".about summary"]:
    let left = DOCUMENT.querySelector(cstring(selector)).getBoundingClientRect().left.to(float)
    expectThat abs(left - heard.left.to(float)) < 1, "`" & selector & "` starts where text does"
  for selector in [".tools", ".row", ".state", ".about"]:
    let right = DOCUMENT.querySelector(cstring(selector)).getBoundingClientRect().right.to(float)
    expectThat abs(right - heard.right.to(float)) < 1, "`" & selector & "` ends where text does"

  # Read each line of long text.
  let rooms = roomsLeft()
  expectThat rooms.len > 0, "long text takes more than one line"
  if rooms.len == 0: return
  report "lines\t" & $(rooms.len + 1) & "\t" & $rooms.max
  expectThat rooms.allIt(it < ROOM_MOST), "line breaks at edge of page alone; got `" & $rooms.max &
      "` pixels free"



proc isSettled(is_open: bool): bool =
  ## Tell whether lines end beside open sidebar, or at edge of page again, and nothing moves.
  ##   Shared routine cuts lines one frame after sidebar opens, and sidebar then still slides in.
  byId("page").matches(cstring(".cut")).to(bool) == is_open and countMoving() == 0


proc expectStill(place: JsObject, top: float, act: string) =
  ## Hold that element stands where it stood in window, within pixel that browser rounds away.
  let moved = place.topOf - top
  expectThat abs(moved) <= 1, act & " leaves text where person reads it; got `" & $moved &
      "` pixels"


proc checkShort() {.async.} =
  ## Hold that text shorter than window stays where it is as sidebar opens.
  ##   Fault that it pins: last syllable moved by 54 pixels on phone, where bar takes second line
  ##       then, since such page could not scroll.
  DOCUMENT.querySelector(cstring("details")).open = false  # Open sources would let page scroll.
  expectThat countBelow() == 0, "short text ends inside window"
  for selector in [".leaf", ".leaf:last-of-type"]:
    let
      leaf = DOCUMENT.querySelector(cstring(selector))
      top = leaf.topOf
    discard leaf.click()
    await waitFor(proc (): bool = isSettled(true))
    leaf.expectStill(top, "card of `" & selector & "` in short text")
    discard byId("card-close").click()
    await waitFor(proc (): bool = isSettled(false))
    leaf.expectStill(top, "closed card of `" & selector & "` in short text")


proc checkSide() {.async.} =
  ## Hold that sidebar hides no syllable, and that text stays where person reads it.
  ##   Faults that it pins: card stood over 45 syllables (#1920). Times opened above text on phone,
  ##       where person who had scrolled down saw nothing of them. `×` of times moved page by 388
  ##       pixels, since key went to bar. Card of syllable that bar hid by half moved text by 2,468
  ##       pixels as it closed.
  let
    bar = byId("bar")
    height = WINDOW.innerHeight.to(int)
    height_row = DOCUMENT.querySelector(cstring(".row")).getBoundingClientRect().height.to(float)

  # Open and close each part of sidebar in middle of text.
  WINDOW.scrollTo(0, height)
  let leaf = midmost(".leaf")
  for (opener, closer) in [(leaf, byId("card-close")), (byId("times-open"), byId("times-close"))]:
    WINDOW.scrollBy(0, height div 8)  # Page holds syllable that it held, until person scrolls.
    let
      place = if opener == leaf: leaf else: firstBelow(".leaf", bar)
      top = place.topOf
    discard opener.click()
    await waitFor(proc (): bool = isSettled(true))
    let top_open = if top < bar.bottomOf: bar.bottomOf + PIXELS_UNDER else: top
    place.expectStill(top_open, "sidebar that opens")
    expectThat isApart("side", "heard"), "text ends beside sidebar"
    expectThat DOCUMENT.querySelector(cstring(".row")).getBoundingClientRect().height.to(float) <=
        height_row + 2 * PIXELS_RING, "buttons take no more lines beside sidebar"
    discard closer.click()
    await waitFor(proc (): bool = isSettled(false))
    place.expectStill(top_open, "sidebar that closes")
    expectThat not "side".isShown, "sidebar goes once it holds nothing"

  # Open times beside card, then close card alone.
  let top = leaf.topOf
  discard leaf.click()
  await waitFor(proc (): bool = isSettled(true))
  discard byId("times-open").click()
  expectThat byId("times").topOf < WINDOW.innerHeight.to(float), "person sees times below card"
  discard byId("card-close").click()
  await waitFor(proc (): bool = isSettled(true))
  leaf.expectStill(top, "card that closes beside times")
  expectThat "side".isShown, "sidebar stays while it holds times"
  discard byId("times-close").click()
  await waitFor(proc (): bool = isSettled(false))

  # Read on until bar hides chosen syllable by half, and then far past it.
  for count in [0, height]:
    discard leaf.click()
    await waitFor(proc (): bool = isSettled(true))
    WINDOW.scrollBy(0, leaf.topOf - bar.bottomOf + PIXELS_HIDDEN + float(count))
    let
      read = firstBelow(".leaf", bar)
      top_read = read.topOf
    discard byId("card-close").click()
    await waitFor(proc (): bool = isSettled(false))
    read.expectStill(top_read, "card of syllable that bar hides")

  # Choose syllable right below bar, then one that bar hides in part, and close its card.
  #   Bar takes more lines on phone as sidebar opens, and would hide both there.
  for pixels in [0.0, PIXELS_HIDDEN]:
    WINDOW.scrollBy(0, leaf.topOf - bar.bottomOf + pixels)
    let (top, bottom) = (leaf.topOf, bar.bottomOf)
    discard leaf.click()
    await waitFor(proc (): bool = isSettled(true))
    let top_open = if bar.bottomOf > bottom: bar.bottomOf + PIXELS_UNDER else: top
    leaf.expectStill(top_open, "card of syllable of which bar hid `" & $pixels & "` pixels")
    discard byId("card-close").click()
    await waitFor(proc (): bool = isSettled(false))
    leaf.expectStill(top_open, "closed card of syllable of which bar hid `" & $pixels & "` pixels")

  # Open and close times at each of several lines.
  #   First syllable of wide line can follow others in short one, which page must not take for it.
  #   Each line starts from same scroll, since text that moved would else bring last line back.
  let start = WINDOW.scrollY.to(int)
  var place_last: JsObject
  for turn in 1..LINES_WALKED:
    WINDOW.scrollTo(0, start + turn * PIXELS_LINE)
    let
      place = firstBelow(".leaf", bar)
      top = place.topOf
    expectThat place != place_last, "line " & $turn & " is next one"
    place_last = place
    discard byId("times-open").click()
    await waitFor(proc (): bool = isSettled(true))
    let top_open = if top < bar.bottomOf: bar.bottomOf + PIXELS_UNDER else: top
    place.expectStill(top_open, "line " & $turn & " as times open")
    discard byId("times-close").click()
    await waitFor(proc (): bool = isSettled(false))
    place.expectStill(top_open, "line " & $turn & " as times close")

  # Stand at end of page, which then follows new syllables; open sources would lengthen that end.
  DOCUMENT.querySelector(cstring("details")).open = false
  scrollToEnd()
  expectThat WINDOW.scrollY.to(float) > 0 and countBelow() == 0, "long page stands at its end"
  for is_open in [true, false]:
    discard byId(if is_open: cstring("times-open") else: "times-close").click()
    await waitFor(proc (): bool = isSettled(is_open))
    expectThat countBelow() < PIXELS_NEAR, "page stays near its end; got `" & $countBelow() &
        "` pixels"



proc checkStatus() =
  ## Hold that status changes only where its words do, since screen reader says each change.
  let
    said = wordsSaid().mapIt($it)
    steps = said.filterIt(it.startsWith("Loading"))
    count_twice = (1..<said.len).toSeq.countIt(said[it] == said[it-1])
  expectThat count_twice == 0, "status says nothing twice; got `" & $count_twice & "` times"
  expectThat steps.len in 1..STEPS_LOADING_MOST, "status counts few steps; got `" & $steps.len & "`"
  expectThat LANGUAGE_PAGE.loading(140_000_000, BYTES_MODEL + BYTES_LIBRARY) in steps,
      "status counts library too; got `" & steps[^1] & "`"



proc checkEscape() =
  ## Hold that Escape closes what is open: card first, then times, and times first where key is.
  for is_in_times in [false, true]:
    let ids = if is_in_times: [cstring("times"), "card"] else: [cstring("card"), "times"]
    discard byId("times-open").click()
    clickAt(".leaf")
    if is_in_times: discard byId("times-close").focus()
    expectThat ids[0].isShown and ids[1].isShown, "card and times are open"
    press("Escape", "Escape")
    expectThat not ids[0].isShown and ids[1].isShown, "Escape closes `" & $ids[0] & "` first"
    press("Escape", "Escape")
    expectThat not ids[1].isShown, "Escape closes `" & $ids[1] & "` next"
    expectThat isFocused(if is_in_times: cstring(".leaf") else: "#times-open"),
        "key goes where it came from"



#[ Modes ]#

proc hearLive(files: varargs[string]) {.async.} =
  ## Say recordings into microphone, one after other, and wait until page heard them to their end.
  discard byId("listen").click()
  await waitFor(proc (): bool = text("listen") == Message.SpeechStop.words)
  for file in files: await sayLive(cstring(ADDRESS_RECORDINGS & file))
  discard byId("listen").click()
  await waitFor(proc (): bool = Message.StateDone.isSaid)


proc countPhrases(hear: proc (file: string): Future[void]): Future[string] {.async.} =
  ## Give page each phrase alone, hold count of sounds, and give text of last one.
  var all: Score
  for phrase in await readTexts():
    discard byId("clear").click()
    await hear(phrase.file)
    let score = score(text("heard"), phrase.text)
    report phrase.file & "\t" & text("heard") & "\t" & score.toLine
    all += score
    result = text("heard")
  report "all\t" & all.toLine
  expectThat all[Right] >= RIGHT_LEAST,
      "page hears `" & $RIGHT_LEAST & "` sounds; got " & all.toLine
  expectThat all[Wrong] <= WRONG_MOST, "page writes few wrong sounds; got " & all.toLine


proc expectPaces(paces: varargs[Pace]) =
  ## Hold which paces page took since `watchPaces`, in order.
  let seen = pacesSeen().mapIt($it)
  expectThat seen == paces.mapIt($it), "page takes paces `" & paces.mapIt($it).join("`, `") &
      "`; got `" & seen.join("`, `") & "`"


proc runPaced() {.async.} =
  ## Hold which pace page takes, as its machine looks quick, then slow, then quick again.
  ##   Recording comes first, too short for whole window, so pace of machine is that of trial.
  setClock(MILLISECONDS_QUICK)
  watchPaces()
  feedMicrophone(ord(AskKind.Samples), ord(AskKind.Finish), ord(AnswerKind.Heard))
  await hear(SHORT)
  expectPaces Pace.Steady
  await hearLive(SHORT)
  expectPaces Pace.Steady, Pace.Quick
  discard await countPhrases(proc (file: string): Future[void] = hearLive(file))
  expectPaces Pace.Steady, Pace.Quick

  # Let machine get slow, then quick again, and open recording there.
  setClock(MILLISECONDS_SLOW)
  await hearLive(SPOKEN, SPOKEN)
  expectPaces Pace.Steady, Pace.Quick, Pace.Steady
  setClock(MILLISECONDS_QUICK)
  await hearLive(SPOKEN, SPOKEN)
  expectPaces Pace.Steady, Pace.Quick, Pace.Steady, Pace.Quick
  await hear(SHORT)
  expectPaces Pace.Steady, Pace.Quick, Pace.Steady, Pace.Quick, Pace.Steady


proc runRecordings() {.async.} =
  ## Give page each phrase, and act on what it shows of last one.
  setClock(MILLISECONDS_QUICK)
  watchPage()
  expectThat "copy-text".isShown and byId("copy-text").disabled.to(bool), "nothing to copy yet"
  expectThat byId("clear").disabled.to(bool), "nothing to clear yet"
  press("p", "KeyP", has_alt = true)
  expectThat "times".isShown, "Alt+P opens times"
  expectThat "times-blank".isShown, "times say that none came yet"

  watchPaces()
  let text_last = await countPhrases(hear)
  expectPaces Pace.Steady

  # Read times, then card of syllable, and close both.
  expectThat not "times-blank".isShown and "times-rows".isShown, "times appear"
  for id in ["times-model", "times-sounds", "times-drawing", "times-speed"]:
    expectThat text(cstring(id)).len > 0, "`" & id & "` holds time"
    report id & "\t" & text(cstring(id))
  expectThat text("times-model") != LANGUAGE_PAGE.milliseconds(0), "model takes time"
  expectThat not "times-delay".isShown, "recording has no delay"
  discard byId("times-close").click()
  expectThat not "times".isShown, "button closes times"
  expectThat isFocused("#times-open"), "key goes on from button that opens times"
  checkCard()
  checkEscape()
  for selector in [".leaf", ".leaf.gap", ".break", ".stop", "#status", "#blank"]:
    let contrast = readContrast(cstring(selector))
    expectThat contrast >= CONTRAST_LEAST,
        "text `" & selector & "` stands out; got `" & $contrast & "`"

  # Read what status said, then copy text and NIF.
  checkStatus()
  discard byId("copy-text").click()
  await waitFor(proc (): bool = Message.SpeechCopied.isSaid)
  expectThat $textCopied() == text("heard").replace(" ", ""), "page copies its text"
  discard byId("copy-nif").click()
  await nextFrame()
  expectThat ($textCopied()).startsWith("(.nif") and "(slaka " in $textCopied(), "page copies NIF"

  # Clear page while browser still decodes recording, which then never comes.
  let last = (await readTexts())[^1].file
  await giveFile(ADDRESS_RECORDINGS & SPOKEN, SPOKEN)
  discard byId("clear").click()
  await hear(last)
  expectThat text("heard") == text_last, "page holds nothing that came before it was cleared"

  # Open two recordings, of which browser decodes second one sooner.
  let first = (await readTexts())[0].file
  discard byId("clear").click()
  holdDecode()
  await giveFile(cstring(ADDRESS_RECORDINGS & last), cstring(last))
  await giveFile(cstring(ADDRESS_RECORDINGS & first), cstring(first))
  await waitFor(proc (): bool = countDecoded() == 1)
  await nextFrame()
  expectThat text("heard") == "" and kindAsked() == ord(AskKind.Drop), "second one waits for first"
  releaseDecode()
  await waitFor(proc (): bool = count("br ~ .leaf") > 0 and Message.StateDone.isSaid)
  expectThat text("heard").startsWith(text_last) and count("#heard br") == 1,
      "recordings stand in order of person"

  # Open last phrase again while it is heard, then empty page while that one is.
  for is_cleared in [false, true]:
    discard byId("clear").click()
    await giveFile(cstring(ADDRESS_RECORDINGS & last), cstring(last))
    await waitFor(proc (): bool = count(".leaf") > 0)
    if is_cleared: break
    await hear(last)
    expectThat text("heard") == text_last & text_last, "new speech stands behind speech before it"
    expectThat count("#heard br") == 1, "each speech opens line of its own"
  discard byId("clear").click()
  expectThat text("heard") == "" and "blank".isShown, "page is empty again"
  expectThat byId("copy-nif").disabled.to(bool), "nothing to copy any more"
  expectThat byId("clear").disabled.to(bool), "nothing to clear any more"
  expectThat kindAsked() == ord(AskKind.Drop), "worker hears no more of it"
  expectThat Message.StateReady.isSaid, "page is ready for next speech"
  await checkPlayed()


proc readLive(before = "", count_before = 0) {.async.} =
  ## Wait for syllables of phrase from microphone, stop it, and count what came right.
  ##   They stand behind text that page held before, and its syllables.
  await waitFor(proc (): bool =
    count(".leaf") >= count_before + LEAVES_LIVE and count(".stop:last-child") > 0)
  discard byId("listen").click()
  let delay = text("times-delay")
  expectThat text("listen") == Message.SpeechListen.words, "button offers to listen again"
  expectThat not Message.StateReady.isSaid, "page still hears what waits"
  await waitFor(proc (): bool = Message.StateDone.isSaid)
  expectThat text("times-delay") == delay, "delay counts live speech alone"
  expectThat text("heard").startsWith(before), "text that stood on page stays"
  let
    phrases = await readTexts()
    heard = text("heard")[before.len..^1]
    score = score(heard, phrases.filterIt(it.file == SPOKEN)[0].text)
  report "microphone\t" & heard & "\t" & score.toLine & "\t" & $pacesSeen()
  expectThat score[Right] >= RIGHT_LEAST_LIVE, "page hears microphone; got " & score.toLine


proc expectBudget() =
  ## Hold that times give slowest live syllable first, and hold budget of that one.
  let delays = text("times-delay").splitWhitespace.filterIt(it[0] in Digits).mapIt(it.parseFloat)
  expectThat delays.len == 2 and delays[0] >= delays[1],
      "slowest syllable stands before middle one; got `" & text("times-delay") & "`"
  expectThat delays[0] <= SECONDS_DELAY_MOST,
      "slowest syllable keeps budget; got `" & $delays[0] & "` s"


proc runMicrophone() {.async.} =
  ## Open false microphone until some syllables came, then stop it.
  ##   Recording comes first, so model is open once microphone starts, and delay is that of speech.
  watchPage()
  watchPaces()
  press("p", "KeyP", has_alt = true)
  await hear(SPOKEN)
  let (before, count_before) = (text("heard"), count(".leaf"))
  discard byId("listen").click()
  await waitFor(proc (): bool = text("listen") == Message.SpeechStop.words)
  await waitFor(proc (): bool = count(".leaf") >= count_before + LEAVES_LIVE div 2)
  expectThat Message.StateListening.isSaid, "page says that it listens"
  expectThat "times-delay".isShown, "times show delay of live speech"
  report "times\t" & text("times-model") & "\t" & text("times-speed") & "\t" & text("times-delay")
  expectBudget()
  discard byId("copy-text").click()
  await waitFor(proc (): bool = count(".leaf") >= count_before + LEAVES_LIVE)
  expectThat Message.SpeechCopied.isSaid, "word of copy stays while page goes on"
  await readLive(before, count_before)


proc runCleared() {.async.} =
  ## Clear page while microphone hears, then stop and go on.
  ##   Faults that it pins: `Clear` also stopped microphone, and `Listen` also dropped syllables.
  ##   It hears for longest by clock of machine, so it prints which paces that one took.
  watchTracks()
  watchPaces()
  discard byId("listen").click()
  await waitFor(proc (): bool = count(".leaf") >= LEAVES_LIVE)
  discard byId("clear").click()
  expectThat text("heard") == "" and "blank".isShown, "page is empty"
  expectThat countLive() == 1 and text("listen") == Message.SpeechStop.words,
      "microphone still hears"
  expectThat Message.StateListening.isSaid, "page says that it listens"

  # Stop, then go on.
  await waitFor(proc (): bool = count(".leaf") >= LEAVES_LIVE)
  expectThat not text("heard").startsWith(","), "text opens anew"
  discard byId("listen").click()
  await waitFor(proc (): bool = Message.StateDone.isSaid)
  expectThat countLive() == 0, "microphone is given back"
  let (before, count_before) = (text("heard"), count(".leaf"))
  discard byId("listen").click()
  await waitFor(proc (): bool = count(".leaf") >= count_before + LEAVES_LIVE)
  expectThat text("heard").startsWith(before), "speech goes on behind text of page"
  expectThat count("#heard br") == 1, "it opens line of its own"
  discard byId("listen").click()
  await waitFor(proc (): bool = Message.StateDone.isSaid)

  # Clear recording that browser still reads, then listen: speech waits for nothing dropped.
  discard byId("clear").click()
  holdDecode()
  await giveFile(ADDRESS_RECORDINGS & SPOKEN, SPOKEN)
  expectThat Message.StateReading.isSaid, "page says that browser reads recording"
  expectThat not byId("clear").disabled.to(bool), "person can drop it before its first syllable"
  discard byId("clear").click()
  expectThat Message.StateReady.isSaid and byId("clear").disabled.to(bool), "page holds nothing"
  discard byId("listen").click()
  await waitFor(proc (): bool = count(".leaf") >= LEAVES_LIVE)
  releaseDecode()
  discard byId("listen").click()
  await waitFor(proc (): bool = Message.StateDone.isSaid)

  # Listen while recordings are still read: microphone waits for them.
  discard byId("clear").click()
  discard byId("times-open").click()
  holdDecode()
  let count_tracks = countTracks()
  for _ in 1..RECORDINGS_QUEUED: await giveFile(ADDRESS_RECORDINGS & SPOKEN, SPOKEN)
  discard byId("listen").click()
  await waitFor(proc (): bool = countDecoded() == RECORDINGS_QUEUED - 1)
  await nextFrame()
  expectThat text("listen") == Message.SpeechListen.words and countTracks() == count_tracks,
      "microphone is off while recordings are read"
  releaseDecode()

  # Hear them, then speech that waited for them, which comes late by no fault.
  await waitFor(proc (): bool = "times-delay".isShown)
  await waitFor(proc (): bool = count("br ~ br ~ .leaf") >= LEAVES_LIVE)
  expectThat Message.StateListening.isSaid, "page still listens"
  expectThat text("heard").toUpperAscii.count("GLI") >= RECORDINGS_QUEUED + 1,
      "each recording is heard"
  expectBudget()

  # Stop, and hear recording alone, which has no delay.
  discard byId("listen").click()
  discard byId("clear").click()
  await hear(SPOKEN)
  expectThat "times-rows".isShown and not "times-delay".isShown, "page forgot delay with speech"
  report "cleared\t" & text("times-model") & "\t" & pacesSeen().mapIt($it).join(" ")


proc runFirst() {.async.} =
  ## Listen on page that loaded nothing yet, so first sounds wait for model.
  ##   Machine looks quick, and still takes steady pace until it caught up with them.
  setClock(MILLISECONDS_QUICK)
  delayResume()
  watchPaces()
  discard byId("listen").click()
  await readLive()
  expectThat pacesSeen()[0] == cstring($Pace.Steady), "speech that waited is heard at steady pace"


proc runLost() {.async.} =
  ## Hold that page gives microphone back whenever it can use it no more, and keeps speech heard.
  await hear(SPOKEN)
  let heard = text("heard")
  watchTracks()
  breakTap(true)
  discard byId("listen").click()
  await waitFor(proc (): bool = Message.StateNoMicrophone.isSaid)
  expectThat countTracks() == 1 and countLive() == 0, "microphone that breaks at once hears no more"
  expectThat text("heard") == heard, "speech stays where microphone does not come"
  await giveFile(ADDRESS_RECORDINGS & "CREDITS.md", "CREDITS.md")
  await waitFor(proc (): bool = Message.StateNoAudio.isSaid)
  expectThat text("heard") == heard, "speech stays where file holds no audio"

  # File that holds no audio comes behind recording, which page still hears.
  let count_before = count(".leaf")
  await giveFile(ADDRESS_RECORDINGS & SPOKEN, SPOKEN)
  await giveFile(ADDRESS_RECORDINGS & "CREDITS.md", "CREDITS.md")
  await waitFor(proc (): bool = count(".leaf") == 2 * count_before)
  await nextFrame()
  expectThat Message.StateNoAudio.isSaid, "page still says what file lacked; got `" &
      text("status") & "`"

  # Microphone ends before page hears it.
  breakTap(false)
  breakTracks(true)
  discard byId("listen").click()
  await waitFor(proc (): bool = Message.StateNoMicrophone.isSaid)
  expectThat text("listen") == Message.SpeechListen.words and countLive() == 0,
      "page listens to no microphone that ended"
  breakTracks(false)

  # Card plays while microphone hears, and page must not hear that.
  watchPlayed()
  watchPage()
  discard byId("listen").click()
  await waitFor(proc (): bool = count(".leaf") > 0 and loudnessAsked(1) > 0)  # Word is said now.
  let count_asked = kindsAsked()
  discard DOCUMENT.querySelector(cstring(".leaf")).click()
  discard byId("card-play").click()
  await waitFor(proc (): bool = kindsAsked() >= count_asked + ASKS_SILENT)
  expectThat loudnessAsked(ASKS_SILENT) == 0, "page hears silence while its card plays"

  # Microphone ends by itself.
  endTracks()
  expectThat text("listen") == Message.SpeechListen.words, "page stops with its microphone"
  expectThat countLive() == 0, "microphone that ended is given back"


proc runRefused() {.async.} =
  ## Hold that page says what does not work, and loads nothing for it.
  discard byId("listen").click()
  await waitFor(proc (): bool = Message.StateNoMicrophone.isSaid)
  expectThat text("listen") == Message.SpeechListen.words, "button still offers to listen"
  await giveFile(ADDRESS_RECORDINGS & "CREDITS.md", "CREDITS.md")
  await waitFor(proc (): bool = Message.StateNoAudio.isSaid)
  expectThat text("heard") == "" and "blank".isShown, "page stays empty"


proc runMissing() {.async.} =
  ## Hold that page says so where model does not come, and says so again for next speech.
  ##   Microphone that page can no more use hears no more, and page asks for it no more.
  watchTracks()
  discard byId("listen").click()
  await waitFor(proc (): bool = Message.StateNoModel.isSaid)
  expectThat text("listen") == Message.SpeechListen.words, "page stops with its model"
  expectThat countTracks() == 1 and countLive() == 0, "microphone is given back"
  discard byId("listen").click()
  await nextFrame()
  expectThat Message.StateNoModel.isSaid and countTracks() == 1, "page asks for no microphone"
  for _ in 1..2:
    byId("status").textContent = cstring("")
    await giveFile(ADDRESS_RECORDINGS & SPOKEN, SPOKEN)
    await waitFor(proc (): bool = Message.StateNoModel.isSaid)

  # Work what needs no model, whose words stand until next act.
  typeLine("fly")
  expectThat "“fly”" in text("status"), "page answers line; got `" & text("status") & "`"
  typeLine("")
  expectThat Message.StateNoModel.isSaid, "next act says again that model does not work"


proc runAsked() {.async.} =
  ## Hold that page keeps no microphone that person allows once model failed.
  watchTracks()
  holdMicrophone()
  await giveFile(ADDRESS_RECORDINGS & SPOKEN, SPOKEN)
  discard byId("listen").click()
  await waitFor(proc (): bool = countHeld() == 1 and Message.StateNoModel.isSaid)
  releaseMicrophone()
  await waitFor(proc (): bool = countTracks() == 1 and countLive() == 0)
  expectThat text("listen") == Message.SpeechListen.words, "page does not listen"
  expectThat Message.StateNoModel.isSaid, "page still says that model does not work"


proc expectEach(
  way: string; ask: proc (action: Action); turns: varargs[TurnMicrophone]
) {.async.} =
  ## Hold that one way of input alone reaches each action, by what page shows after it.
  ##   Caller orders `turns`, and holds `reset` and `before`, which take other text of settings.
  ##   Text holds syllables and nothing is open, as before first action; last one clears page.
  ##   Two actions ask browser for file, which it lists only after press of person.
  ##     Event of script is no press, and nor is voice, so page says what to press (#1935).
  template expectIs(is_done: bool, action: Action) =
    ## Hold that action left its mark.
    expectThat is_done, way & " runs `" & $action & "`"
  let count_played = countPlayed()
  ask(Action.Syllable)
  expectIs "card".isShown and count("[data-leaf='0'][aria-pressed=true]") == 1, Action.Syllable
  ask(Action.Play)
  await waitFor(proc (): bool = countPlayed() > count_played)
  ask(Action.Close)
  expectIs not "card".isShown, Action.Close
  for is_open in [true, false]:
    ask(Action.Times)
    expectIs "times".isShown == is_open and not Message.ActionTimes.isSaid, Action.Times
    ask(Action.Change)
    expectIs "settings".isShown == is_open, Action.Change
  ask(Action.Line)
  expectIs isFocused("#line"), Action.Line
  ask(Action.Text)
  await waitFor(proc (): bool = Message.SpeechCopied.isSaid)
  expectIs $textCopied() == text("heard").replace(" ", ""), Action.Text
  ask(Action.Nif)
  await nextFrame()
  expectIs ($textCopied()).startsWith("(.nif"), Action.Nif
  ask(Action.Save)
  await waitFor(proc (): bool = Message.SettingsGiven.isSaid)
  for (action, button) in {Action.Open: "#open", Action.Load: "#settings-open-file"}:
    ask(action)
    expectIs Message.LinePress.isSaid and isFocused(cstring(button)), action
  ask(Action.Change)
  for turn in turns:
    ask(turn.action)
    await waitFor(turn.is_done)
  ask(Action.Clear)
  expectIs count(".leaf") == 0, Action.Clear


proc isMicrophoneOpen(): bool = text("listen") == Message.SpeechStop.words
  ## Tell whether button offers to stop microphone.
proc isMicrophoneClosed(): bool = text("listen") == Message.SpeechListen.words
  ## Tell whether button offers to open it.
let TURNS = [
  TurnMicrophone(action: Action.Listen, is_done: isMicrophoneOpen),
  TurnMicrophone(action: Action.Listen, is_done: isMicrophoneClosed),
  TurnMicrophone(action: Action.Hear, is_done: isMicrophoneOpen),
  TurnMicrophone(action: Action.Stop, is_done: isMicrophoneClosed),
]
  ## Hold actions of microphone in order that lines and keys run them.


func toLine(action: Action): string =
  ## Write line that runs action, and that turns switch.
  case action
  of Action.Syllable: $action & " 1"
  of Action.Times: $action & " " & FLIP
  else: $action


proc runTyped() {.async.} =
  ## Reach each action by typed line alone, then by key alone, and change, lose and bring back file.
  watchPage()
  watchPlayed()

  # Ask empty page, type what nobody knows, and let slip of finger wait for yes.
  for (line, message) in {
    "text": Message.LineNothing, "play": Message.LineNoCard, "syllable 1": Message.LineNoSyllable
  }:
    typeLine(line)
    expectThat message.isSaid, "`" & line & "` has nothing to take; got `" & text("status") & "`"
  typeLine("stop")
  expectThat Message.LineNotListening.isSaid and isMicrophoneClosed(), "`stop` opens no microphone"
  typeLine("syllable")
  expectThat Message.ActionSyllable.isSaid, "`syllable` says what it lacks"
  typeLine("fly")
  expectThat "“fly”" in text("status"), "page knows no `fly`; got `" & text("status") & "`"
  typeLine("")
  typeLine("before")
  expectThat Message.SettingsFirst.isSaid, "no text came before first one"
  await hear(SPOKEN)
  typeLine("cleer")
  expectThat count(".leaf") > 0 and "clear" in text("status"), "near miss empties nothing, but asks"
  typeLine("yes")
  expectThat count(".leaf") == 0, "`yes` lets it run"

  # Reach each action by lines, then by keys that file gives.
  await hear(SPOKEN)
  await expectEach("line", proc (action: Action) = typeLine(action.toLine), TURNS)
  await hear(SPOKEN)
  var keys: seq[Key[Action]]
  for action in Action:
    let chord = "Alt+" & chr(ord('A') + ord(action))
    keys.add initKey(chord, action, (
      case action
      of Action.Syllable: @[initText("1")]
      of Action.Times: @[initThing(FLIP)]
      else: @[]))
  let given = initSettings[Action]().toFile(ROOT, [Action.Times], keys)
  proc pressAlt(action: Action) =
    ## Press key that file gives to action.
    let letter = $chr(ord('A') + ord(action))
    press(cstring(letter.toLowerAscii), cstring("Key" & letter), has_alt = true)
  await giveText("settings-file", cstring(given))
  await expectEach("key", pressAlt, TURNS)

  # Take text of new person by key and by line, and bring back each one that stood there.
  for action in [Action.Before, Action.Reset]:
    pressAlt(action)
    expectThat $textStored() == TEXT_FIRST, "key runs `" & $action & "`"
    await giveText("settings-file", cstring(given))
  typeLine("reset")
  expectThat $textStored() == TEXT_FIRST, "line runs `reset`"
  typeLine("before")
  expectThat $textStored() == given, "line runs `before`"
  typeLine("reset")

  # Change file by hand and by line, and read what browser keeps.
  typeLine("settings")
  typeLine("times on")
  expectThat "(times on)" in "settings-text".written and "times".isShown, "line writes into file"
  expectThat $textStored() == "settings-text".written, "browser keeps file"
  writeIn("settings-text", cstring(TEXT_FIRST.replace("Alt+P", "F2") & "(oops"))
  expectThat not "times".isShown, "file closes times"
  expectThat text("times-key") == "F2", "button shows key of file; got `" & text("times-key") & "`"
  expectThat text("settings-problems").len > 0, "page names line that it cannot read"
  press("F2", "F2")
  expectThat "times".isShown, "key of file opens times"
  let own = "settings-text".written
  await giveText("settings-file", "ni'o")
  expectThat Message.SettingsForeign.isSaid and "settings-text".written == own,
      "file with no settings changes nothing"
  typeLine("reset")
  for text in [own, given, TEXT_FIRST, own]:
    discard byId("settings-before").click()
    expectThat "settings-text".written == text, "button goes round over each text of before"

  # Give key that page uses itself to other action.
  discard byId("times-close").click()
  writeIn("settings-text", cstring(TEXT_FIRST.replace("Alt+P", "Escape")))
  press("Escape", "Escape")
  expectThat "times".isShown and "settings".isShown, "file gives Escape to other action"

  # Type into field, where letter calls no action, and let browser refuse to keep text.
  pressIn("line", "/", "Slash")
  expectThat not isFocused("#line"), "key that types something stays with field"
  press("/", "Slash")
  expectThat isFocused("#line"), "it reaches field from elsewhere"
  breakStorage()
  writeIn("settings-text", cstring(TEXT_FIRST))
  expectThat text("settings-problems") == Message.SettingsLost.words, "page says that text is lost"


var BYTES_SAID = 0
  ## Count bytes of all that listener heard in turn, as worker does; mutable, since each line that
  ##   `say` says adds to them.


func said(words: string): seq[Leaf] =
  ## Give leaves of words, with pause after them.
  toHeards(words & ".").toLeaves


proc tell(leaves: seq[Leaf]) =
  ## Give page leaves behind those before, as worker gives ones that it heard.
  ##   Leaves of one speech come in order, so their bytes start at 0 in `said`.
  var leaves = leaves
  for leaf in leaves.mitems:
    inc leaf.start, BYTES_SAID
    inc leaf.finish, BYTES_SAID
  answerAs(Answer(turn: turnFed(), kind: AnswerKind.Heard, leaves: leaves).toJs)


proc say(words: string) =
  ## Say words into microphone, and have page hear them at once.
  let leaves = words.said
  tell leaves
  inc BYTES_SAID, leaves[^1].finish


proc sayAction(action: Action) =
  ## Say line that runs action; page asks before it empties itself.
  let line =
    case action
    of Action.Syllable: "ko jarco lo krasi"
    of Action.Times: (if "times".isShown: "ko mipri lo temci" else: "ko jarco lo temci")
    else: SAYINGS.filterIt(it.line == $action)[0].said
  let count_before = count(".leaf")
  say(line)
  if action != Action.Clear: return
  expectThat count(".leaf") == count_before, "page asks before voice empties it"
  say("go'i")


proc hearSpoken(file: string) {.async.} =
  ## Say recording into microphone, and wait until page heard all of it.
  await sayLive(cstring(ADDRESS_RECORDINGS & file))
  await waitFor(proc (): bool = countWaiting() == 0)


proc runSpoken() {.async.} =
  ## Reach each action by voice alone, and hold that text loses nothing else.
  watchPage()
  watchPlayed()
  feedMicrophone(ord(AskKind.Samples), ord(AskKind.Finish), ord(AnswerKind.Heard))
  discard byId("listen").click()
  await waitFor(isMicrophoneOpen)
  await hearSpoken(SPOKEN)
  proc readText(): string = text("heard").replace(" ")
    ## Read text of page as it goes to parser.
  BYTES_SAID = readText().len
  say("")
  var before = readText()
  let
    first = DOCUMENT.querySelector(cstring(".leaf"))
    top = first.topOf
  template expectText(words: string) =
    ## Hold whole text of page, and that it did not move.
    expectThat readText() == before, words & "; got `" & readText() & "`"
    expectThat abs(first.topOf - top) < 1, words & ", and text stays in its place"

  # Say line among more words, which is text, then let question lapse.
  say("ko vimcu fa do")
  before.add "ko,vim,cu,fa,do."
  expectText "line among more words is text"
  say("ko vimcu")
  expectText "line leaves text as page asks"
  expectThat "voice".isShown and "clear" in text("status"), "page names what it asks about"
  say("mi klama.go'i")
  before.add "mi,kla,ma.go'i."
  expectThat not "voice".isShown, "question lapses as person goes on"
  expectText "answer without question is text"

  # Say line with doubt, which stays in text until yes.
  say("ko sosta")
  before.add "ko,so,sta."
  expectText "line that page half heard stays in text"
  say("na go'i")
  expectThat not "voice".isShown, "no ends question"
  expectText "no changes nothing"
  say("ko mapra")
  say("go'i")
  expectText "yes takes line that page half heard out of text"

  # Change setting and take it back, then close card of syllable that leaves.
  say("ko jarco lo temci")
  expectThat "times".isShown, "voice opens times"
  say("ko xruti")
  expectThat not "times".isShown, "voice takes change back"
  let leaves = "ko jarco lo temci".said
  tell leaves[0..1]
  discard DOCUMENT.querySelector(cstring(".leaf:last-of-type")).click()
  expectThat "card".isShown, "syllable of command has its card until pause"
  tell leaves[2..^1]
  inc BYTES_SAID, leaves[^1].finish
  expectThat not "card".isShown and "times".isShown, "card goes with its syllable"
  say("ko mipri lo temci")

  # Let page rest, which writes nothing and waits for its word, also inside one answer.
  say("ko sisti")
  expectThat Message.StateResting.isSaid and "voice".isShown, "page rests, and says what wakes it"
  for words in ["mi klama", "ko jarco lo temci", "ko sisti"]: say(words)
  expectThat not "times".isShown, "page that rests takes nothing else"
  expectText "page that rests writes nothing"
  say("ko tirna.coi.ko sisti.mi klama.ko tirna.ua nai")
  before.add "coi.ua,nai."
  expectThat Message.StateListening.isSaid and not "voice".isShown, "its word wakes page"
  expectText "page writes what stands between its words alone"

  # Reach each action, and take text of new person and one before.
  typeLine("settings")
  writeIn("settings-text", cstring(TEXT_FIRST & "#mine#"))
  let own = $textStored()
  for (action, text) in {Action.Reset: TEXT_FIRST, Action.Before: own}:
    sayAction(action)
    expectThat $textStored() == text, "voice runs `" & $action & "`"
  typeLine("settings")
  await expectEach("voice", sayAction, [
    TurnMicrophone(
      action: Action.Stop, is_done: proc (): bool = Message.StateResting.isSaid),
    TurnMicrophone(
      action: Action.Hear, is_done: proc (): bool = Message.StateListening.isSaid),
  ])
  expectThat isMicrophoneOpen(), "voice leaves microphone open throughout"

  # Clear page and stop microphone while page rests, whose last words come after that.
  BYTES_SAID = 0
  await hearSpoken(SHORT)
  BYTES_SAID = readText().len
  say("")
  say("ko sisti")
  discard byId("clear").click()
  await hearSpoken(SPOKEN)
  expectThat Message.StateResting.isSaid and count(".leaf") == 0, "page rests on once it is clear"
  discard byId("listen").click()
  tell "mi klama".said
  expectThat isMicrophoneClosed() and count(".leaf") == 0, "rest holds for words that come late"
  await waitFor(proc (): bool = Message.StateDone.isSaid)
  expectThat count(".leaf") == 0, "rest holds to end of its speech"
  discard byId("listen").click()
  await waitFor(isMicrophoneOpen)
  expectThat Message.StateListening.isSaid, "next speech is written again"


proc runShort() {.async.} =
  ## Hold that text of one phrase, and of four, stays in place beside sidebar on phone.
  ##   Fault that it pins: buttons took one line in place of two there, and text went up by 37
  ##       pixels as card closed. Stretched words take more lines, and hide it.
  await hear(SPOKEN)
  await checkShort()
  repeatHeard(4)
  await checkShort()


proc runStretched() {.async.} =
  ## Hold that each word shown comes from table, and that none leaves its box or window.
  let width = $DOCUMENT.body.getAttribute(cstring("data-width")).to(cstring)
  expectThat $WINDOW.innerWidth.to(int) == width, "window is `" & width & "` wide"
  discard byId("times-open").click()
  discard byId("settings-open").click()
  writeIn("settings-text", "(oops")  # Page then says what is wrong with it.
  await hear(SPOKEN)
  discard DOCUMENT.querySelector(cstring(".leaf.gap")).click()
  DOCUMENT.querySelector(cstring("details")).open = true
  await waitFor(proc (): bool = isSettled(true))
  let found = toSeq(readOutside().items)
  expectThat found.len == 0, "no words outside table, and none past its box; got `" &
      found.mapIt($it).join("`, `") & "`"

  # Read long text with sidebar closed, then with each part of it open.
  discard byId("card-close").click()
  discard byId("times-close").click()
  discard byId("settings-close").click()
  await waitFor(proc (): bool = isSettled(false))
  await checkShort()
  repeatHeard(COPIES_HEARD)
  checkWidth()
  await checkSide()


proc run() {.async.} =
  ## Run mode that `body` names, then end run.
  let mode = $DOCUMENT.body.getAttribute(cstring("data-mode")).to(cstring)
  checkGlyphs()
  case mode
  of "recordings": await runRecordings()
  of "paced": await runPaced()
  of "microphone": await runMicrophone()
  of "cleared": await runCleared()
  of "first": await runFirst()
  of "lost": await runLost()
  of "refused": await runRefused()
  of "missing": await runMissing()
  of "asked": await runAsked()
  of "typed": await runTyped()
  of "spoken": await runSpoken()
  of "short": await runShort()
  of "stretched": await runStretched()
  else: expectThat false, "mode has suite; got `" & mode & "`"
  report "Mode `" & mode & "` ended with `" & $countFailures() & "` failures."
  reportEnd(ord(countFailures() > 0))


initReporter()
WINDOW.addEventListener(cstring("load"), proc () = discard run())
