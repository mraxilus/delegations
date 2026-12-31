## Mark work that Inspect and Guard count alone (`inspections.nim`, `guards.nim`).
##   Compiled program keeps marked routine out of sight of its optimiser.
##     Compiler puts small routine inline, and then no machine code is its own.
##       It also skips work whose operands it knows, or whose result nobody reads.
##     Mark is `noipa` for gcc, which then sees neither through call nor into it.
##       Mark is `noinline` for clang, which has no other.
##     Marked routine stands in section of its own, by which `guards.nim` knows it.
##     Cost: marked routine is not one that ships, where its caller can hold its code.
##   Script has mark only where guard of page builds it (`guards_page.nim`).
##     Routine then stops its page before and after its work, so guard reads counts between both.
##       Its work moves into routine inside it, which opens after first stop, so it counts whole.
##         Cost: mark itself adds few words to each call, alike in each.
##     In each other build of script, routine stands there as it was, and engine alone decides.
##   Program that waits for its page has routines here to count, to wait and to send input.

{.experimental: "strictFuncs".}

import std/[macros, strutils]

import ./symbols


const  #  Spell mark in C, and say whether script has any.
  ATTRIBUTES = "__attribute__((section(\"" & SECTION_APART & "\"), " &
      (when defined(clang): "noinline, used" else: "noinline, noipa") & ")) $# $#$#"
    ## Spell mark in C, before type, name and parameters of routine.
    ##   Clang can leave out call whose result nobody reads, and then `used` keeps routine at least.
    ##     So guard can say that it never ran.
  IS_PAGE_GUARDED* {.booldefine: "tallier.is_page_guarded".} = false
    ## Say that guard of page builds this script, and gives page routines that stop it.

type  #  Define input of person.
  Stroke* {.pure.} = enum  ## Define what finger, button or key does.
    Press, Move, Release

  Button* {.pure.} = enum  ## Define button of mouse.
    Left, Right

when defined(js) and IS_PAGE_GUARDED:
  import std/[asyncjs, jsffi, tables]

  proc stopBefore() {.importjs: "tallierOpen()".}
    ## Stop page before work of marked routine (`browsers.nim`).

  proc stopAfter() {.importjs: "tallierClose()".}
    ## Stop page after it.

  proc stopBeforePage() {.importjs: "tallierOpenPage()".}
    ## Stop page before work that page does while program waits.

  proc stopAtLoad() {.importjs: "tallierOpenLoad()".}
    ## Stop page where program asks for its load.

  template probePage*(name, body: untyped) =
    ## Count all that script of page does until body ends, as probe of that name.
    ##   Body can wait for page, so what page does with answer counts too.
    ##     Without wait, promise of page runs after body, so it counts in no body or in next one.
    ##   Script of program counts no call and no word here, since wait asks page again and again.
    ##     Node that it makes counts, as each other one.
    ##     So question of wait reads document alone: function of page that it calls would count.
    ##   Styles and layouts count nowhere either, and cost names them under `uncounted`.
    block:  # Body can call routine of that name, so it never sees this one.
      proc name() = stopBeforePage()
        ## Open count under that name.
      name()
    try: body
    finally: stopAfter()

  template probeLoad*(name: untyped) =
    ## Count all that script of page did as it opened, as probe of that name.
    ##   Count ends one picture after its files and messages came.
    ##   Page opened before program began, so place of this line changes nothing, and one is enough.
    ##   What page asked of timer or frame comes later, in `passTime`.
    ##   Styles, layouts and nodes count nowhere, and cost names them under `uncounted`.
    block:  # Program can have routine of that name.
      proc name() = stopAtLoad()
        ## Ask for load under that name.
      name()

  proc passTime*(ms: float) {.importjs: "tallierPass(#)".}
    ## Move clock of page by so many milliseconds, and run what page asked for until then.
    ##   Timers run in order of their time, each once it is due, then each callback that waits for
    ##       animation frame runs once. So 16 milliseconds make one frame.
    ##   Clock of guarded page stands still else, so no work runs that no probe asked for.

  proc awaitPage*(is_ready: proc (): bool): Future[void] {.importjs: "tallierAwait(#)".}
    ## Wait until page says that it is ready, as once its worker answered.
    ##   Page goes on meanwhile, though its clock stands still, and `passTime` alone moves that.
    ##   Page is asked again and again, so `is_ready` only reads.
    ##   Wait ends after next picture of browser, so observers of page ran too.

  proc sendMouse(name: cstring; x, y: float; given: JsObject): Future[void] {.
    importjs: "tallierMouse(#, #, #, #)"
  .}
    ## Pass guard event of mouse, under name that browser gives it, with what it bears beside.

  proc sendTouch(name: cstring, points: seq[JsObject]): Future[void] {.
    importjs: "tallierTouch(#, #)"
  .}
    ## Pass guard event of fingers, under name that browser gives it.

  proc sendInput(name: cstring, given: JsObject): Future[void] {.importjs: "tallierSend(#, #)".}
    ## Pass guard event of key, under name of its command.

  proc sendMouse*(stroke: Stroke; x, y: float; button = Button.Left): Future[void] =
    ## Press, move or release button of mouse at that place of window, as person does.
    ##   Wait ends one picture after page took event, so what browser derives from it came too.
    ##     Await each one, since browser joins moves that wait together.
    ##   Button stays down from its press to next release, and moves between both drag with it.
    ##   Each press is click of its own, so two of them make no double click.
    const
      lut_name_by_stroke: array[Stroke, cstring] = [
        Press: cstring"mousePressed", Move: "mouseMoved", Release: "mouseReleased"]
      lut_name_by_button: array[Button, cstring] = [Left: cstring"left", Right: "right"]
    sendMouse(lut_name_by_stroke[stroke], x, y, JsObject{button: lut_name_by_button[button]})

  proc sendWheel*(x, y, down: float): Future[void] =
    ## Turn wheel of mouse at that place of window, by so many pixels down, or up where below 0.
    ##   One notch of usual mouse is 100 pixels or 120.
    sendMouse("mouseWheel", x, y, JsObject{deltaX: 0, deltaY: down})

  proc sendTouch*(stroke: Stroke, places: openArray[tuple[x, y: float]]): Future[void] =
    ## Put fingers down at once at those places of window, move all of them, or lift all.
    ##   Release takes no place, since each finger leaves where it stood.
    const lut_name_by_stroke: array[Stroke, cstring] = [
      Press: cstring"touchStart", Move: "touchMove", Release: "touchEnd"]
    var points: seq[JsObject]
    for index, place in places: points.add JsObject{id: index, x: place.x, y: place.y}
    sendTouch(lut_name_by_stroke[stroke], points)

  proc sendKey*(stroke: Stroke, key: string, is_shifted = false): Future[void] =
    ## Press key or release it, as person does, under name that `KeyboardEvent.key` gives it.
    ##   Key stays down from press to release, and types once.
    ##   Letter and digit types itself, and letter under shift its capital.
    ##   Digit under shift is refused, since each keyboard types other sign there.
    const
      lut_number_by_key = {  # Browser knows key by number that Windows gives it.
        "Backspace": 8, "Tab": 9, "Enter": 13, "Escape": 27, " ": 32, "PageUp": 33, "PageDown": 34,
        "End": 35, "Home": 36, "ArrowLeft": 37, "ArrowUp": 38, "ArrowRight": 39, "ArrowDown": 40,
        "Delete": 46}.toTable
      shift = 8  # Bit that browser gives this key among those that are held.
    let
      is_letter = key.len == 1 and key[0] in Letters
      is_digit = key.len == 1 and key[0] in Digits
    if stroke == Move:
      raise newException(ValueError, "Key must be pressed or released; got `Move`.")
    if not (is_letter or key in lut_number_by_key or (is_digit and not is_shifted)):
      raise newException(ValueError, "Key must be letter, digit with no shift, or one that has " &
        "name here; got `" & key & "`.")
    let
      typed = if is_shifted and is_letter: key.toUpperAscii else: key
      code =
        if is_letter: "Key" & key.toUpperAscii
        elif is_digit: "Digit" & key
        elif key == " ": "Space"
        else: key
      number = if is_letter or is_digit: ord(key[0].toUpperAscii) else: lut_number_by_key[key]
      given = JsObject{
        `type`: if stroke == Press: cstring"keyDown" else: cstring"keyUp",
        key: cstring(typed), code: cstring(code), windowsVirtualKeyCode: number,
        modifiers: if is_shifted: shift else: 0}
    if is_letter or is_digit or key in [" ", "Enter"]:
      given["text"] = cstring(if key == "Enter": "\r" else: typed)
    sendInput("Input.dispatchKeyEvent", given)

  proc sendKey*(key: string, is_shifted = false): Future[void] {.async.} =
    ## Press key and release it at once.
    await sendKey(Press, key, is_shifted)
    await sendKey(Release, key, is_shifted)

  proc followProgram*(program: Future[void]) {.importjs: "tallierFollow(#)".}
    ## Tell guard to follow program that waits until it ends, so calls after its waits count too.
    ##   Such program may wait for any promise of page too.
else:
  proc passTime*(ms: float) {.error:
    "Clock of page moves by hand only in script that guard of page builds (`guards_page.nim`)."
  .}
    ## Refuse clock that no page here holds still.

  template probePage*(name, body: untyped) {.error:
    "Page is counted only in script that guard of page builds (`guards_page.nim`)."
  .} = discard
    ## Refuse count that nobody reads.

  template probeLoad*(name: untyped) {.error:
    "Load of page is counted only in script that guard of page builds (`guards_page.nim`)."
  .} = discard
    ## Refuse load that nobody reads.

  proc awaitPage*(is_ready: proc (): bool) {.error:
    "Probe waits for page only in script that guard of page builds (`guards_page.nim`)."
  .}
    ## Refuse wait that nobody would follow.

  proc sendMouse*(stroke: Stroke; x, y: float; button = Button.Left) {.error:
    "Input is sent only in script that guard of page builds (`guards_page.nim`)."
  .}
    ## Refuse mouse that no browser would take.

  proc sendTouch*(stroke: Stroke, places: openArray[tuple[x, y: float]]) {.error:
    "Input is sent only in script that guard of page builds (`guards_page.nim`)."
  .}
    ## Refuse fingers that no browser would take.

  proc sendWheel*(x, y, down: float) {.error:
    "Input is sent only in script that guard of page builds (`guards_page.nim`)."
  .}
    ## Refuse wheel that no browser would take.

  proc sendKey*(stroke: Stroke, key: string, is_shifted = false) {.error:
    "Input is sent only in script that guard of page builds (`guards_page.nim`)."
  .}
    ## Refuse key that no browser would take.

  proc sendKey*(key: string, is_shifted = false) {.error:
    "Input is sent only in script that guard of page builds (`guards_page.nim`)."
  .}
    ## Refuse same key, pressed and released at once.

  proc followProgram*[T](program: T) {.error:
    "Guard follows program only in script that guard of page builds (`guards_page.nim`)."
  .}
    ## Refuse program that nobody would follow.


proc splitStopped(routine: NimNode): NimNode {.compileTime, used.} =  # By `apart` of page.
  ## Move body of routine into one inside it, and stop page before its call and after its work.
  ##   Inner one takes each parameter again, since closure may hold no `var` or open array.
  ##   It stops page itself at its end, so copy of its result into outer one counts nowhere.
  ##   Routine that waits is refused, since it returns before its work is done.
  ##     `async` of Nim leaves its own name there, or word that opens routine of script.
  for pragma in routine.pragma:
    if pragma.eqIdent("async") or (pragma.kind == nnkExprColonExpr and
        pragma[1].kind == nnkStrLit and pragma[1].strVal.startsWith("async ")):
      error("Marked routine must be done as it returns, so it is not `async`.", routine)
  let name = genSym(nskProc, "work")
  var
    inner = copyNimTree(routine)
    call = newCall(name)
  for definition in routine.params[1..^1]:
    for index in 0 ..< definition.len - 2:
      let given = definition[index]  # Holds name, name in backticks, or either one with pragma.
      call.add(if given.kind == nnkPragmaExpr: copyNimTree(given[0]) else: copyNimTree(given))
  inner[0] = name  # In place of name with its export marker, which no inner routine may have.
  inner[2] = newEmptyNode()  # Outer routine holds each parameter of type for both.
  inner.pragma = newEmptyNode()
  let work = inner.body
  inner.body = quote do:
    try: `work`
    finally: {.cast(noSideEffect).}: stopAfter()
  result = copyNimTree(routine)
  result.body = quote do:
    `inner`
    {.cast(noSideEffect).}: stopBefore()
    `call`


macro apart*(routine: untyped): untyped =
  ## Keep routine out of sight of its callers, as pragma: `proc join(m, n: M): M {.apart.}`.
  when defined(js) and IS_PAGE_GUARDED: result = routine.splitStopped
  elif defined(js): result = routine
  else:
    result = routine
    result.addPragma newColonExpr(ident"codegenDecl", newLit(ATTRIBUTES))


template probe*(name, body: untyped) =
  ## Run body once, in routine of that name which is kept apart.
  ##   Operands stand in variables of module, so compiler knows none of them.

  proc name() {.apart.} = body
    ## Hold body alone.

  name()
