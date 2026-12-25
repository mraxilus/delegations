## Drive built page of speech in Chromium, in mode that `data-mode` of `body` names, and check it.
##   `tools/page.nim drive` runs this script before script of page.
##
##   |--------------|---------------------------------------------------------------------------|
##   | Mode         | Page as run                                                               |
##   |--------------|---------------------------------------------------------------------------|
##   | `recordings` | suite opens each phrase of archive as person opens file, then acts on it  |
##   | `microphone` | Chromium plays one phrase as microphone, which page hears at its own pace |
##   | `first`      | same phrase comes while model still loads, from browser that is slow      |
##   | `lost`       | microphone breaks as it opens, and later as it hears                      |
##   | `refused`    | browser has no microphone, and file holds no audio                        |
##   | `missing`    | server lacks model, while microphone works                                |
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

import std/[asyncjs, jsffi, sequtils, strutils]

import ../../app/page/[exchanges, files, words]
import ../suites/scorer
import ./[probes, report]


const  #  Fix what each mode reads, and what it expects.
  ADDRESS_RECORDINGS = "/drive/"  ## Fix address of what archive of recordings holds.
  PREFIX_PHRASES = "Jbo-"  ## Fix how name of each recording of phrase starts.
  SPOKEN = "Jbo-xu_do_se_glibau,jbobau.ogg"  ## Name recording that false microphone plays.
  RIGHT_LEAST = 70  ## Fix least right sounds of 87 in phrases; 74 came at steady pace.
  WRONG_MOST = 2  ## Fix most wrong sounds there; none came.
  RIGHT_LEAST_LIVE = 11
    ## Fix least right sounds of `SPOKEN` from microphone; 13 to 16 of 18 came, as pieces of audio
    ##   met windows of model in other places.
  STEPS_LOADING_MOST = 15  ## Fix most steps of loading that page says, i.e. one for each 10 MB.
  CONTRAST_LEAST = 4.5  ## Fix least contrast of text, as WCAG 2.2 asks at level AA (1.4.3).
  SECONDS_AROUND_LEAST = 0.2
    ## Fix least sound that card plays before syllable, and after it.
    ##   Voice starts up to 0.08 s before syllable that listener gives, so that part alone is cut.
  PEAK_LEAST = 0.8  ## Fix least loudest sample of what card plays, of 1.
  EDGE_MOST = 0.01  ## Fix greatest sample at ends of it, since step there clicks.
  SHARE_QUIET = 0.25
    ## Fix level of recording that stands for quiet microphone.
    ##   `SPOKEN` is soft itself, so its loudest sample around syllable is then 0.016 of 1.
  LEAVES_LIVE = 6
    ## Fix syllables that suite waits for, up to next pause, before it stops microphone.
    ##   `SPOKEN` has 7, of which 5 stand before its second pause, and model can join last two.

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
  ## Open recording, and wait until page heard it.
  byId("status").textContent = cstring("")
  await giveFile(cstring(ADDRESS_RECORDINGS & file), cstring(file))
  await waitFor(proc (): bool = Message.StateDone.isSaid)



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
  ## Play syllable of quiet recording, and hold how loud it is, and how much sounds around it.
  ##   Syllable stands in middle of phrase, so audio reaches past both of its ends.
  quieten(SHARE_QUIET)
  watchPlayed()
  await hear(SPOKEN)
  let button = DOCUMENT.querySelectorAll(cstring(".leaf"))[count(".leaf") div 2]
  discard button.click()
  discard byId("card-play").click()
  let
    words = $byId("card").querySelector(cstring("p:not([class])")).textContent.to(cstring)
    times = words.splitWhitespace.filterIt(it[0] in Digits).mapIt(it.parseFloat)
    sound = soundPlayed()
    seconds = sound.seconds.to(float)
    peak = sound.peak.to(float)
    edge = sound.edge.to(float)
  report "played\t" & words & "\t" & $seconds & " s, peak " & $peak
  expectThat times.len == 2, "card says when syllable starts and ends; got `" & words & "`"
  expectThat seconds >= times[1] - times[0] + 2 * SECONDS_AROUND_LEAST,
      "card plays sound around syllable; got `" & $seconds & "` s of `" & words & "`"
  expectThat peak in PEAK_LEAST..1.0, "card plays quiet speech loud; got `" & $peak & "`"
  expectThat edge <= EDGE_MOST, "sound starts and ends without click; got `" & $edge & "`"

  # Play again at once, as impatient person does.
  discard byId("card-play").click()
  expectThat countPlaying() == 1, "new sound stops one before it; got `" & $countPlaying() & "`"
  press("Escape", "Escape")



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



#[ Modes ]#

proc runRecordings() {.async.} =
  ## Give page each phrase, and act on what it shows of last one.
  watchPage()
  expectThat "copy-text".isShown and byId("copy-text").disabled.to(bool), "nothing to copy yet"
  press("p", "KeyP", has_alt = true)
  expectThat "times".isShown, "Alt+P opens times"
  expectThat "times-blank".isShown, "times say that none came yet"

  # Count sounds of each phrase.
  var
    all: Score
    text_last = ""
  for phrase in await readTexts():
    await hear(phrase.file)
    let score = score(text("heard"), phrase.text)
    report phrase.file & "\t" & text("heard") & "\t" & score.toLine
    all += score
    text_last = text("heard")
  report "all\t" & all.toLine & ", at pace " &
      $byId("heard").getAttribute(cstring("data-pace")).to(cstring)
  expectThat all[Right] >= RIGHT_LEAST,
      "page hears `" & $RIGHT_LEAST & "` sounds; got " & all.toLine
  expectThat all[Wrong] <= WRONG_MOST, "page writes few wrong sounds; got " & all.toLine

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

  # Open last phrase again while it is heard, then empty page while that one is.
  let last = (await readTexts())[^1].file
  for is_cleared in [false, true]:
    discard byId("clear").click()
    await giveFile(cstring(ADDRESS_RECORDINGS & last), cstring(last))
    await waitFor(proc (): bool = count(".leaf") > 0)
    if is_cleared: break
    await hear(last)
    expectThat text("heard") == text_last, "new speech holds nothing of speech before it"
  discard byId("clear").click()
  expectThat text("heard") == "" and "blank".isShown, "page is empty again"
  expectThat byId("copy-nif").disabled.to(bool), "nothing to copy any more"
  expectThat kindAsked() == ord(AskKind.Drop), "worker hears no more of it"
  expectThat Message.StateReady.isSaid, "page is ready for next speech"
  await checkPlayed()


proc readLive() {.async.} =
  ## Wait for syllables of phrase from microphone, stop it, and count what came right.
  await waitFor(proc (): bool = count(".leaf") >= LEAVES_LIVE and count(".stop:last-child") > 0)
  discard byId("listen").click()
  let delay = text("times-delay")
  expectThat text("listen") == Message.SpeechListen.words, "button offers to listen again"
  expectThat not Message.StateReady.isSaid, "page still hears what waits"
  await waitFor(proc (): bool = Message.StateDone.isSaid)
  expectThat text("times-delay") == delay, "delay counts live speech alone"
  let
    phrases = await readTexts()
    score = score(text("heard"), phrases.filterIt(it.file == SPOKEN)[0].text)
  report "microphone\t" & text("heard") & "\t" & score.toLine
  expectThat score[Right] >= RIGHT_LEAST_LIVE, "page hears microphone; got " & score.toLine


proc runMicrophone() {.async.} =
  ## Open false microphone until some syllables came, then stop it.
  ##   Recording comes first, so model is open once microphone starts, and delay is that of speech.
  watchPage()
  press("p", "KeyP", has_alt = true)
  await hear(SPOKEN)
  discard byId("listen").click()
  await waitFor(proc (): bool = text("listen") == Message.SpeechStop.words)
  await waitFor(proc (): bool = count(".leaf") >= LEAVES_LIVE div 2)
  expectThat Message.StateListening.isSaid, "page says that it listens"
  expectThat "times-delay".isShown, "times show delay of live speech"
  report "times\t" & text("times-model") & "\t" & text("times-speed") & "\t" & text("times-delay")
  discard byId("copy-text").click()
  await waitFor(proc (): bool = count(".leaf") >= LEAVES_LIVE)
  expectThat Message.SpeechCopied.isSaid, "word of copy stays while page goes on"
  await readLive()


proc runFirst() {.async.} =
  ## Listen on page that loaded nothing yet, so first sounds wait for model.
  delayResume()
  discard byId("listen").click()
  await readLive()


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

  # Microphone ends by itself.
  breakTap(false)
  discard byId("listen").click()
  await waitFor(proc (): bool = text("listen") == Message.SpeechStop.words)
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


proc runStretched() {.async.} =
  ## Hold that each word shown comes from table, and that none leaves its box or window.
  let width = $DOCUMENT.body.getAttribute(cstring("data-width")).to(cstring)
  expectThat $WINDOW.innerWidth.to(int) == width, "window is `" & width & "` wide"
  discard byId("times-open").click()
  await hear(SPOKEN)
  discard DOCUMENT.querySelector(cstring(".leaf.gap")).click()
  DOCUMENT.querySelector(cstring("details")).open = true
  expectThat measureHidden() <= 0, "card hides no syllable at end of page"
  let found = toSeq(readOutside().items)
  expectThat found.len == 0, "no words outside table, and none past its box; got `" &
      found.mapIt($it).join("`, `") & "`"


proc run() {.async.} =
  ## Run mode that `body` names, then end run.
  let mode = $DOCUMENT.body.getAttribute(cstring("data-mode")).to(cstring)
  case mode
  of "recordings": await runRecordings()
  of "microphone": await runMicrophone()
  of "first": await runFirst()
  of "lost": await runLost()
  of "refused": await runRefused()
  of "missing": await runMissing()
  of "stretched": await runStretched()
  else: expectThat false, "mode has suite; got `" & mode & "`"
  report "Mode `" & mode & "` ended with `" & $countFailures() & "` failures."
  reportEnd(ord(countFailures() > 0))


initReporter()
WINDOW.addEventListener(cstring("load"), proc () = discard run())
