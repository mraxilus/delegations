## Do on page of speech what person waits on it for, so guard of tallier can count each act there.
##   `probes.nim` counts listener as compiled, and this counts page with what browser does for it.
##   Program runs in built page, after script of page, and works its controls as person does.
##     Clock of page stands still, so each frame comes where probe asks for it (`passTime`).
##   Stand-in takes place of worker, so no model is loaded, and program says what worker would.
##     Model and listener run in worker, whose work guard counts nowhere.
##   Text is as long as passage, since drawing and copying cost more on longer one.
##   Script clicks each control, so what pointer moves, as style under it and focus, counts nowhere.
##   What page leaves to promise counts nowhere either, as what it says once clipboard answers.
##   Each act must leave its mark on page, else program raises and guard stops.
##     Else act that broke would only look cheaper, and next `recount` would take it so.
##   `costs_page.nim` holds what each act took, and `browser/guard_page.nim` compares it.
##   Sibling: `rictadni/tests/probes_page.nim`, whose form this file takes (II.9).

{.experimental: "strictFuncs".}

import std/[asyncjs, jsffi, sequtils, strutils]

import tallier/probes

import ../app/page/exchanges
import ../src/tsicrepu
import ../src/tsicrepu/[listening, waves]
import ./suites/speaker


const  #  Fix how often each act runs, length of frame, and what page holds.
  CALLS = 4
    ## Count calls of each act: first one apart, then middle and dearest of later ones.
  MS_FRAME = 16.0  ## Move clock by one frame of usual screen.
  SPOKEN = "lo,ci,cy,RAC,t¿u?. "  ## Hold sentence of text, whose last syllable is not clear.
  SENTENCES = 186  ## Count times that text holds it: 930 syllables, where passage has 926.
  LEAVES_PIECE = 3
    ## Count leaves that one answer of worker brings: each holds 0.48 s, so six syllables in second.
  LEAVES_KEPT = CALLS * LEAVES_PIECE  ## Count leaves that come piece by piece, at end of text.

let LEAVES = SPOKEN.repeat(SENTENCES).toHeards.toLeaves  ## Hold leaves of whole text.


func countSyllables(leaves: openArray[Leaf]): int = leaves.countIt(it.kind != KindLeaf.Pause)
  ## Count leaves that page draws as buttons.


proc require(is_done: bool, act: string) =
  ## Raise where act did not leave its mark on page.
  if not is_done: raise newException(ValueError, "Act should do its work; `" & act & "` did not.")



#[ Page ]#

proc find(selector: cstring): JsObject {.importjs: "document.querySelector(#)".}
  ## Find element that selector names.
proc count(selector: cstring): int {.importjs: "document.querySelectorAll(#).length".}
  ## Count elements that selector names.
proc words(selector: cstring): cstring {.importjs: "document.querySelector(#).textContent".}
  ## Read words that element shows.
proc isHidden(selector: cstring): bool {.importjs: "document.querySelector(#).hidden".}
  ## Tell whether page hides element.
proc click(element: JsObject) {.importjs:
  "#.dispatchEvent(new MouseEvent('click', {detail: 1, bubbles: true}))".}
  ## Click element as pointer does, since page tells key from pointer by count of clicks.
proc scrollToMiddle(element: JsObject) {.importjs: "#.scrollIntoView({block: 'center'})".}
  ## Bring element into middle of window, where person reads.
proc isAtEnd(): bool {.importjs:
  "(scrollY + innerHeight >= document.documentElement.scrollHeight - 1)@".}
  ## Tell whether window shows end of page.
proc scrollOn() {.importjs: "window.scrollBy(0, innerHeight / 4)@".}
  ## Read on, so page looks for syllable that person reads now, and takes no one that it held.
proc scrollToEnd() {.importjs: "window.scrollTo(0, document.documentElement.scrollHeight)@".}
  ## Bring end of page into window, as person who speaks has it.
proc hasFaces(): bool {.importjs:
  "([...document.fonts].every((face) => face.status !== 'loading'))@".}
  ## Tell whether each font face that page asked for came, since one that comes later styles page
  ##     again.


proc write(selector, text: cstring) {.importjs: """((selector, text) => {
  const field = document.querySelector(selector);
  field.value = text;
  field.form.requestSubmit();
})(#, #)""".}
  ## Write text into field, and send its form as Enter does.


proc leaf(at: int): JsObject = find(cstring("[data-leaf='" & $at & "']"))
  ## Find button of syllable.


proc isPressed(at: int): bool = count(cstring("[data-leaf='" & $at & "'][aria-pressed=true]")) == 1
  ## Tell whether card is that of this syllable.


proc isCut(): bool = count(".page.cut") == 1
  ## Tell whether lines end beside open sidebar.


proc drawFrames() =
  ## Draw two frames: lines are cut after first one (`toggleSide` of `ricysoho/sidebar`).
  for _ in 1..2: passTime(MS_FRAME)


proc drawn(): Future[void] = awaitPage(proc(): bool = hasFaces())
  ## Wait until browser drew page once, so no work of last act falls into next one.



#[ Worker ]#

proc standIn() {.importjs: """(globalThis.Worker = class {
  constructor() { globalThis.WORKER = this; }
  postMessage() {}
})@""".}
  ## Put stand-in in place of worker, which takes each message and does nothing.
proc hasWorker(): bool {.importjs: "('WORKER' in globalThis)@".}
  ## Tell whether page started it.
proc say(answer: Answer) {.importjs: "WORKER.onmessage({data: #})".}
  ## Give page answer, as worker would.
proc giveRecording(bytes: string) {.importjs: """(bytes => {
  const files = new DataTransfer(), input = document.getElementById('file');
  files.items.add(new File([new Uint8Array(bytes)], 'quiet.wav'));
  input.files = files.files;
  input.dispatchEvent(new Event('change', {bubbles: true}));
})(#)""".}
  ## Give page recording, as person who chooses it does.


proc say(leaves: openArray[Leaf]) =
  ## Say that worker heard leaves.
  say Answer(kind: AnswerKind.Heard, leaves: @leaves, seconds: 0.48, pace: Pace.low)



#[ Acts ]#

proc drawText() {.apart.} =
  ## Draw whole text at once, as it comes from recording.
  say LEAVES.toOpenArray(0, LEAVES.high - LEAVES_KEPT)
  passTime(MS_FRAME)


proc drawPiece(turn: int) {.apart.} =
  ## Draw next syllables at end of long text, which page follows.
  ##   Microphone is off, so delay of each syllable counts nowhere, as page takes it in live speech.
  let first = LEAVES.len - LEAVES_KEPT + turn * LEAVES_PIECE
  say LEAVES.toOpenArray(first, first + LEAVES_PIECE - 1)
  passTime(MS_FRAME)


proc openCard(at: int) {.apart.} =
  ## Press syllable in middle of text, so sidebar opens and each line is cut.
  leaf(at).click
  drawFrames()


proc openNext(at: int) {.apart.} =
  ## Press syllable that is not clear while card stands open, since its card says most.
  leaf(at).click
  drawFrames()


proc closeCard() {.apart.} =
  ## Close card, so sidebar goes and each line is whole again.
  "#card-close".find.click
  drawFrames()


proc openTimes() {.apart.} =
  ## Open times, so sidebar opens too.
  "#times-open".find.click
  drawFrames()


proc closeTimes() {.apart.} =
  ## Close times.
  "#times-close".find.click
  drawFrames()


proc openSettings() {.apart.} =
  ## Open settings, so page writes each action, its keys and file.
  "#settings-open".find.click
  drawFrames()


proc closeSettings() {.apart.} =
  ## Close settings.
  "#settings-close".find.click
  drawFrames()


proc typeLine(line: cstring) {.apart.} =
  ## Write line into field and press Enter, so page reads it and changes file.
  write("#line", line)
  drawFrames()


proc copyNif() {.apart.} =
  ## Write NIF of whole text for clipboard; page says later whether browser took it.
  "#copy-nif".find.click
  passTime(MS_FRAME)


proc clearText() {.apart.} =
  ## Forget whole text.
  "#clear".find.click
  passTime(MS_FRAME)



#[ Run ]#

proc main() {.async.} =
  ## Bring text on page, then run each act as often.
  const
    middle = SENTENCES div 2 * 6  # Sentence has five syllables and pause.
    unclear = middle + 4
  standIn()
  giveRecording(Wave(samples: newSeq[float32](RATE div 10)).toFile)
  await awaitPage(proc(): bool = hasWorker())
  say Answer(kind: AnswerKind.Opened)
  await drawn()
  drawText()
  require(count(".leaf") == LEAVES[0 ..< ^LEAVES_KEPT].countSyllables, "drawText")
  await drawn()

  # Press syllables and controls in middle of text.
  for _ in 1..CALLS:
    leaf(middle).scrollToMiddle
    await drawn()
    openCard(middle)
    require(isPressed(middle) and not isHidden("#card") and isCut(), "openCard")
    await drawn()
    openNext(unclear)
    require(isPressed(unclear) and count("#card .reasons li") > 0 and isCut(), "openNext")
    await drawn()
    closeCard()
    require(isHidden("#card") and not isCut(), "closeCard")
    scrollOn()
    await drawn()
    openTimes()
    require(not isHidden("#times") and isCut(), "openTimes")
    await drawn()
    closeTimes()
    require(isHidden("#times") and not isCut(), "closeTimes")
    await drawn()
    openSettings()
    require(count("#settings-actions li") > 0 and isCut(), "openSettings")
    await drawn()
    closeSettings()
    require(isHidden("#settings") and not isCut(), "closeSettings")
    await drawn()
    typeLine("times on")
    require(not isHidden("#times") and isCut(), "typeLine")
    await drawn()
    "#times-close".find.click
    drawFrames()
    await drawn()

  # Speak on at end of text, then copy it, and forget it.
  scrollToEnd()
  for turn in 0..<CALLS:
    await drawn()
    drawPiece(turn)
    require(isAtEnd(), "drawPiece")
  require(count(".leaf") == LEAVES.countSyllables, "drawPiece")
  let said = words("#status")
  copyNif()
  await awaitPage(proc(): bool = words("#status") != said)  # Clipboard answers in its own time.
  clearText()
  require(count(".leaf") == 0, "clearText")


probeLoad openPage
followProgram main()
