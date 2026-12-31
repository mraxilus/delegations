## Let person save picture of page as poster, i.e. as large file, while picture plays on.
##   Worker draws poster, since it takes longer than frame may, and page has one thread for both.
##     Worker runs script of page itself, from text that page holds, so both sides are one program.
##       Scene goes over as value, and file comes back.
##       Cost: worker reads whole script again for each poster.
##     Worker ends with its poster, so page keeps none of its memory.
##   Rejected: page draws poster in parts between frames, which slows each frame that panel times.
##
##   File reaches person by route of page (`files_page.nim`).
##   Module makes its own button and line, so project that leaves it out changes no other file but
##       lines that name it.

{.experimental: "strictFuncs".}

import std/jsffi

import ../src/works/posters
import ./[browser, files_page, shown, wording]

type Phase {.pure.} = enum  ## Define what save waits for; button takes press at rest alone.
  Rest
  Drawing  ## Wait for worker.
  Asking  ## Wait for person, whom host asks whether to keep file.

var  #  Hold state of module; browser calls each handler with event alone, so it is global.
  SCENE_SHOWN: proc (): Scene  ## Hold routine of page that gives picture as it stands.
  SCRIPT: JsObject  ## Hold element of script of page, whose text worker runs.
  ADDRESS_SCRIPT: cstring  ## Hold address of that text, once person asked for poster.
  BUTTON, LINE: JsObject
  LINE_SAID: Saying  ## Hold what line says, for change of language.
  PHASE_SAVE = Phase.Rest

let SELF {.nodecl, importc: "self".}: JsObject  ## Hold worker itself, as its port to page.

proc isWorker(): bool {.importjs: "(typeof document === 'undefined')".}
  ## Tell whether this script runs in worker.

proc startWorker(address: cstring): JsObject {.importjs:
    "((address) => { try { return new Worker(address); } catch { return null; } })(#)".}
  ## Start worker that runs script at address; none where browser refuses it.

proc encode(pixels: seq[uint32], side: int, give: proc (file: JsObject)) {.importjs:
    "((pixels, side, give) => { const canvas = new OffscreenCanvas(side, side); " &
        "canvas.getContext('2d', {alpha: false}).putImageData(new ImageData(" &
        "new Uint8ClampedArray(Uint32Array.from(pixels).buffer), side, side), 0, 0); " &
        "canvas.convertToBlob({type: 'image/png'}).then(give, () => give(null)); })(#, #, #)".}
  ## Give pixels as PNG file; none where browser cannot make it.



#[ Showing ]#

proc offered(language: Language): string = language.imageShown(SIDE_POSTER)
  ## Say what file button saves.


proc sayPoster*() =
  ## Write line under acts anew, in language that page shows now.
  if not LINE.isNil: LINE.textContent = cstring(LINE_SAID(language()))


proc enter(phase: Phase, saying: Saying) =
  ## Go to phase of save, and show line under acts and whether button takes press.
  PHASE_SAVE = phase
  LINE_SAID = saying
  sayPoster()
  BUTTON.setAttribute("aria-disabled", cstring($(phase != Phase.Rest)))

proc rest(saying: Saying) = enter(Phase.Rest, saying)
  ## End save with line that says what came of it.


proc give(file: JsObject, name: string) =
  ## Give file to person, and say in line what comes of it.
  file.give(name, proc (giving: Giving) =
    case giving
    of Giving.Asked: enter(Phase.Asking, Message.LineFileAsked.toSaying)
    of Giving.Taken: rest(proc (language: Language): string = language.givenShown(name))
    of Giving.Declined: rest(offered)  # Person knows what they chose.
    of Giving.Crowded: rest(Message.LineFileCrowded.toSaying)
    of Giving.Failed: rest(Message.LinePosterFailed.toSaying))



#[ Drawing ]#

proc drawPoster() =
  ## Draw picture as it stands now in worker, then give its file to person.
  if PHASE_SAVE != Phase.Rest: return
  if ADDRESS_SCRIPT.isNil:
    ADDRESS_SCRIPT = SCRIPT.textContent.to(cstring).toFile("text/javascript").toAddress
  let
    scene = SCENE_SHOWN()
    name = language().fileShown(LUT_NAME_BY_WORK[scene.work])
    worker = startWorker(ADDRESS_SCRIPT)

  proc finish(file: JsObject) =
    ## End worker, and give what it drew.
    if not worker.isNull: discard worker.terminate()
    if file.isNull: rest(Message.LinePosterFailed.toSaying)
    else: file.give(name)

  if worker.isNull:
    finish(worker)
    return
  enter(Phase.Drawing, Message.LinePosterDrawn.toSaying)
  worker.onmessage = proc (event: JsObject) = finish(event.data)
  worker.onerror = proc (event: JsObject) =
    event.preventDefault()  # Line on page tells of it, so browser need not.
    finish(jsNull)
  worker.postMessage(scene)


proc servedPoster*(): bool =
  ## Draw each scene that page sends, where this script runs in worker, and tell whether it does.
  result = isWorker()
  if not result: return
  SELF.onmessage = proc (event: JsObject) =
    event.data.to(Scene).draw.encode(SIDE_POSTER, proc (file: JsObject) =
      discard SELF.postMessage(file))


proc preparePoster*(scene: proc (): Scene) =
  ## Add button and line beside acts of person, once page knows route for file.
  ##   Script of page calls this as it runs, since only then browser names it.
  SCENE_SHOWN = scene
  SCRIPT = DOCUMENT.currentScript
  whenGiving(proc () =
    BUTTON = make("button", Message.NamePoster)
    BUTTON["type"] = cstring("button")
    BUTTON.listen("click", proc (event: JsObject) = drawPoster())
    LINE = make("p")
    LINE.setAttribute("role", "status")
    byId("acts").append(BUTTON, LINE)
    rest(offered))
