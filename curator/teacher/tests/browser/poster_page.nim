## Hold that person can save large file of picture, by each route that page has for it.
##   Mode of page says where it stands: alone, in host that saves files, or in one that does not.
##   Suite stands at edge of browser: it takes click of link, and each worker that page starts.
##     Worker itself is real, so suite waits for its file, and for no span of time (IX.12).

{.experimental: "strictFuncs".}

import std/[asyncjs, jsffi, sequtils, strutils]

import ../../src/works
import ../../src/works/posters
import ./[
  acts,
  language_page,
  report,
]


const  #  Fix line that page opens with, and moment of press.
  LINE_OPEN = "PNG of 2,048 by 2,048 pixels"
  LINE_FAILED = "This browser cannot save the large picture."
  FRAMES_FADING = int(1.5 * SECONDS_ROUND * 1000 / STEP)
    ## Count frames that take lace to middle of second round, where each frame shows other colours.
    ##   Lace fades nothing in its first round, so poster of any moment in it would pass.

proc watchFiles() {.importjs:
    "(() => { const plain = window.Worker; Object.assign(HELD, {workers: 0, ended: 0, " &
        "files: [], fault: ''}); window.Worker = class extends plain { " &
        "constructor(address) { if (HELD.fault === 'refused') throw new Error('refused'); " &
        "const text = {'': '', 'thrown': 'throw 1;', 'unmade': " &
        "'OffscreenCanvas.prototype.convertToBlob = () => Promise.reject(1);'}[HELD.fault]; " &
        "super(URL.createObjectURL(new Blob([text, 'importScripts(', JSON.stringify(address), " &
        "');']))); " &
        "HELD.workers += 1; } " &
        "terminate() { HELD.ended += 1; super.terminate(); } }; " &
        "HTMLAnchorElement.prototype.click = function () { " &
        "HELD.files.push({name: this.download, address: this.href}); }; })()".}
  ## Count workers that page starts and ends, and take each file that it gives by link.
  ##   Each worker runs script of page, after line that plants fault of browser.

proc offerHost(kind: cstring) {.importjs:
    "((kind) => { HELD.answers = []; const save = ({filename, data}) => { " &
        "HELD.files.push({name: filename, address: URL.createObjectURL(data)}); " &
        "const code = HELD.answers.shift(); if (code === 'thrown') throw new Error(code); " &
        "if (code === 'late') return new Promise((go) => { HELD.accept = go; }); " &
        "return code ? Promise.reject({code, message: code}) : Promise.resolve({}); }; " &
        "window.claude = {use: (name) => kind === 'poster_refused' ? Promise.reject(1) : " &
        "Promise.resolve(name === 'downloads' && kind === 'poster_host' ? {save} : null)}; })(#)".}
  ## Stand for host of claude.ai, which saves files, gives none, or answers with error.

proc plantFault(fault: cstring) {.importjs: "(HELD.fault = #)".}
  ## Give each worker from now on this fault of browser; empty text gives none.

proc answerNext(code: cstring) {.importjs: "HELD.answers.push(#)".}
  ## Refuse next file with this code, in place of host; empty code takes it, and `late` waits.

proc acceptFile() {.importjs: "HELD.accept()".}
  ## Accept file that host asks for, as person does.

proc workersStarted(): int {.importjs: "(HELD.workers)".}
  ## Count workers that page started.

proc workersEnded(): int {.importjs: "(HELD.ended)".}
  ## Count workers that page ended.

proc filesTaken(): int {.importjs: "(HELD.files.length)".}
  ## Count files that page gave.

proc nameTaken(at: int): cstring {.importjs: "(HELD.files[#].name)".}
  ## Read name of file that page gave.

proc addressTaken(at: int): cstring {.importjs: "(HELD.files[#].address)".}
  ## Read address of file that page gave.

proc turnReal(): Future[void] {.importjs: "new Promise((go) => setTimeout(go, 0))".}
  ## Let browser hand on messages of workers.

proc pixelsAt(address: cstring): Future[JsObject] {.importjs:
    "(async (address) => { const file = await (await fetch(address)).blob(); " &
        "const image = await createImageBitmap(file); " &
        "const canvas = new OffscreenCanvas(image.width, image.height); " &
        "const context = canvas.getContext('2d'); context.drawImage(image, 0, 0); " &
        "const {data} = context.getImageData(0, 0, image.width, image.height); " &
        "return {width: image.width, height: image.height, kind: file.type, " &
        "pixels: new Uint32Array(data.buffer)}; })(#)".}
  ## Read picture file at address as browser shows it.

proc isKept(address: cstring): Future[bool] {.importjs:
    "fetch(#).then(() => true, () => false)".}
  ## Tell whether browser still holds file at address.

proc pixelsShown(canvas: JsObject): JsObject {.importjs:
    "((canvas) => new Uint32Array(canvas.getContext('2d').getImageData(" &
        "0, 0, canvas.width, canvas.height).data.buffer))(#)".}
  ## Read each pixel that canvas shows.

proc countUnlike(large, small: JsObject; side, scale: int): int {.importjs:
    "((large, small, side, scale) => { let count = 0; " &
        "for (let row = 0; row < side * scale; row++) " &
        "for (let column = 0; column < side * scale; column++) " &
        "if (large[row * side * scale + column] !== " &
        "small[Math.floor(row / scale) * side + Math.floor(column / scale)]) count += 1; " &
        "return count; })(#, #, #, #)".}
  ## Count pixels of large picture that differ from cell of small one under them.

proc buttonPoster(): seq[JsObject] = all("#acts button").filterIt("large picture" in it.text)
  ## Find button that saves poster; none where page shows none.

proc line(): string = all("#acts p")[0].text
  ## Read line under acts.


proc isDrawing(): bool =
  ## Tell whether button says that worker draws.
  $buttonPoster()[0].getAttribute("aria-disabled").to(cstring) == "true"


proc save(): Future[int] {.async.} =
  ## Press button, play on until its poster came, and count frames that page drew meanwhile.
  var frames = 0  # On this target, `result` of such routine is promise.
  discard buttonPoster()[0].click()
  while isDrawing():
    stepClock(STEP)
    inc frames
    await turnReal()
  return frames


proc checkLink() {.async.} =
  ## Hold file that page gives alone in browser: its pixels, its name, and its worker.
  pick("work", "Lace")
  for _ in 1..FRAMES_FADING: stepClock(STEP)
  expectThat line() == LINE_OPEN, "line says what file holds; got `" & line() & "`"
  line.expectLojban("PNG · mokca: 2,048 × 2,048")
  let shown = byId("picture").pixelsShown
  discard buttonPoster()[0].click()
  expectThat isDrawing() and filesTaken() == 0, "press returns before poster is there"
  expectThat line() == "The page draws the large picture now.", "line says that page draws"
  line.expectLojban("le papri ca'o zbasu le barda pixra")
  let frames = await save()  # Second press, while worker draws, asks for nothing.
  expectThat workersStarted() == 1, "page starts one worker for both presses"
  expectThat frames > 0, "picture plays on while worker draws"
  expectThat byId("picture").pixelsShown.countUnlike(shown, SIDE, 1) > 0, "picture moved on"
  expectThat workersEnded() == 1, "worker ends with its poster"
  expectThat filesTaken() == 1 and $nameTaken(0) == "Lace.png", "file is named after picture"
  expectThat line() == "Your browser has Lace.png.", "line names file; got `" & line() & "`"
  line.expectLojban("se ralte datnyvei: Lace.png")

  # Read file back, and hold it against picture that stood there when person pressed.
  let file = await pixelsAt(addressTaken(0))
  expectThat $file.kind.to(cstring) == "image/png", "file is PNG"
  expectThat file.width.to(int) == SIDE_POSTER and file.height.to(int) == SIDE_POSTER,
    "file has size that line named"
  let count = file.pixels.countUnlike(shown, SIDE, SCALE)
  expectThat count == 0, "file shows picture of that moment; got `" & $count & "` other pixels"

  # Save next picture and pick another one meanwhile; browser drops file before.
  pick("work", "Julia")
  stepClock(STEP)
  discard buttonPoster()[0].click()
  pick("work", "Attractor")
  discard await save()
  expectThat $nameTaken(1) == "Julia set.png", "file is named after picture of its press"
  expectThat (await isKept(addressTaken(1))) and not (await isKept(addressTaken(0))),
    "browser keeps last file alone"
  ended "Page gives poster by link, and plays on while worker draws it"

  # Plant each fault of browser, and then none.
  for fault in ["refused", "thrown", "unmade"]:
    plantFault(cstring(fault))
    discard await save()
    expectThat line() == LINE_FAILED, "line says that `" & fault & "` failed; got `" & line() & "`"
    expectThat filesTaken() == 2 and not isDrawing(), "button can be pressed after `" & fault & "`"
    line.expectLojban("le vi samtci cu na ka'e ralte le barda pixra")
  plantFault("")
  discard await save()
  expectThat filesTaken() == 3, "next press saves poster"
  expectThat workersEnded() == workersStarted(), "page ends each worker, one that failed too"
  ended "Page says that browser made no poster, whatever fails there"


proc checkHost() {.async.} =
  ## Hold file that host of page saves, and what page says where person or host refuses it.
  pick("work", "Attractor")
  stepClock(STEP)
  for (code, expected) in [
    ("", "Your browser has Attractor.png."),
    ("declined", LINE_OPEN),
    ("rate_limited", "Too many files. Try again in a moment."),
    ("too_large", LINE_FAILED),
    ("thrown", LINE_FAILED),
  ]:
    let count = filesTaken()
    answerNext(cstring(code))
    discard await save()
    expectThat filesTaken() == count + 1 and $nameTaken(count) == "Attractor.png",
      "host takes file"
    expectThat line() == expected, "line after `" & code & "`; got `" & line() & "`"
    if code == "rate_limited": line.expectLojban("du'e datnyvei .i ko za'u re'u troci ba zi")
  let file = await pixelsAt(addressTaken(0))
  expectThat file.width.to(int) == SIDE_POSTER, "host takes whole picture"

  # Let person think, and press once more meanwhile.
  let (files, workers) = (filesTaken(), workersStarted())
  answerNext("late")
  discard buttonPoster()[0].click()
  while filesTaken() == files: await turnReal()
  expectThat line() == "Confirm the file to save it.", "line says what page waits for"
  line.expectLojban("ko zanru le datnyvei tezu'e lo nu ralte ri")
  expectThat isDrawing(), "button takes no press while host asks person"
  discard buttonPoster()[0].click()
  expectThat workersStarted() == workers + 1, "press while host asks starts no second worker"
  acceptFile()
  await turnReal()
  expectThat line() == "Your browser has Attractor.png." and not isDrawing(), "file ends save"
  ended "Host saves poster, and page says what came of it"


proc holdFiles*(mode: string) =
  ## Stand at edge of browser before script of page runs, and be its host where mode says so.
  watchFiles()
  if mode != "poster": offerHost(cstring(mode))


proc checkPoster*(mode: string) {.async.} =
  ## Hold poster of page in mode, then post end of run.
  await turnReal()  # Host answers after page opened.
  case mode
  of "poster": await checkLink()
  of "poster_host": await checkHost()
  else:
    expectThat buttonPoster().len == 0, "page shows no button where nobody can save file"
    expectThat all("#acts p").len == 0, "page shows no line either"
    ended "Page offers no file that nobody can save"
  reportEnd(if countFailures() > 0: 1 else: 0)
