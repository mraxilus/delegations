## Let person save picture of page as poster, i.e. as large file, while picture plays on.
##   Worker draws poster, since it takes longer than frame may, and page has one thread for both.
##     Worker runs script of page itself, from text that page holds, so both sides are one program.
##       Scene goes over as value, and file comes back.
##       Cost: worker reads whole script again for each poster.
##     Worker ends with its poster, so page keeps none of its memory.
##   Rejected: page draws poster in parts between frames, which slows each frame that panel times.
##
##   File reaches person by route that page learns as it opens:
##
##   |-----------------------------------|----------------------------------------------------|
##   | Page stands                       | Route                                              |
##   |-----------------------------------|----------------------------------------------------|
##   | alone in browser                  | link with `download`, which this module clicks     |
##   | in frame of claude.ai             | `downloads` of host, since frame may start no file |
##   | in such frame without `downloads` | none, so page shows no button                      |
##   |-----------------------------------|----------------------------------------------------|
##
##   Module makes its own button and line, so project that leaves it out changes no other file but
##       lines that name it.

{.experimental: "strictFuncs".}

import std/jsffi

import ../src/works/posters
import ./[browser, shown, wording]

type  #  Define what save waits for, and what line says of it.
  Phase {.pure.} = enum  ## Define what save waits for; button takes press at rest alone.
    Rest
    Drawing  ## Wait for worker.
    Asking  ## Wait for person, whom host asks whether to keep file.

  Saying = proc (language: Language): string
    ## Define what line under acts says, in language that page shows when it says so.

var  #  Hold state of module; browser calls each handler with event alone, so it is global.
  SCENE_SHOWN: proc (): Scene  ## Hold routine of page that gives picture as it stands.
  SCRIPT: JsObject  ## Hold element of script of page, whose text worker runs.
  ADDRESS_SCRIPT: cstring  ## Hold address of that text, once person asked for poster.
  HOST: JsObject  ## Hold `downloads` of host, where page stands in its frame.
  ADDRESS: cstring  ## Hold address of last file, since browser reads it after click.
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

proc askHost(give: proc (host: JsObject)) {.importjs:
    "((give) => { const host = window.claude; if (!host || !host.use) return give(undefined); " &
        "host.use('downloads').then((it) => give(it || null), () => give(null)); })(#)".}
  ## Give `downloads` of host; none where host refuses them, undefined where page has no host.

proc save(host: JsObject, name: cstring, file: JsObject, take: proc (code: cstring)) {.importjs:
    "((host, name, file, take) => (async () => host.save({filename: name, data: file}))().then(" &
        "() => take(''), (e) => take(e && e.code || 'unavailable')))(#, #, #, #)".}
  ## Offer file to person through host, and take code of refusal, empty where person has file.

proc toFile(script: cstring): JsObject {.importjs: "new Blob([#], {type: 'text/javascript'})".}
  ## Give script as file that worker can read.

proc toAddress(file: JsObject): cstring {.importjs: "URL.createObjectURL(#)".}
  ## Give address of file, which browser keeps until page drops it.

proc dropAddress(address: cstring) {.importjs: "URL.revokeObjectURL(#)".}
  ## Let browser drop file of address.



#[ Showing ]#

func toSaying(message: Message): Saying =
  ## Give what line says where it says message.
  proc (language: Language): string = message.words(language)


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
  ## Give file to person, by route of page.
  let given: Saying = proc (language: Language): string = language.givenShown(name)
  if not HOST.isUndefined:
    enter(Phase.Asking, Message.LinePosterAsked.toSaying)
    HOST.save(cstring(name), file, proc (code: cstring) =
      case $code
      of "": rest(given)
      of "declined": rest(offered)  # Person knows what they chose.
      of "rate_limited": rest(Message.LinePosterCrowded.toSaying)
      else: rest(Message.LinePosterFailed.toSaying))
    return
  if not ADDRESS.isNil: dropAddress(ADDRESS)
  ADDRESS = file.toAddress
  let link = make("a")
  link.href = ADDRESS
  link.download = cstring(name)
  discard link.click()
  rest(given)



#[ Drawing ]#

proc drawPoster() =
  ## Draw picture as it stands now in worker, then give its file to person.
  if PHASE_SAVE != Phase.Rest: return
  if ADDRESS_SCRIPT.isNil: ADDRESS_SCRIPT = SCRIPT.textContent.to(cstring).toFile.toAddress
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
  askHost(proc (host: JsObject) =
    if host.isNull: return
    HOST = host
    BUTTON = make("button", Message.NamePoster)
    BUTTON["type"] = cstring("button")
    BUTTON.listen("click", proc (event: JsObject) = drawPoster())
    LINE = make("p")
    LINE.setAttribute("role", "status")
    byId("acts").append(BUTTON, LINE)
    rest(offered))
