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

when defined(js) and IS_PAGE_GUARDED:
  import std/asyncjs

  proc stopBefore() {.importjs: "tallierOpen()".}
    ## Stop page before work of marked routine (`browsers.nim`).

  proc stopAfter() {.importjs: "tallierClose()".}
    ## Stop page after it.

  proc stopBeforePage() {.importjs: "tallierOpenPage()".}
    ## Stop page before work that page does while program waits.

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

  proc awaitPage*(is_ready: proc (): bool) {.error:
    "Probe waits for page only in script that guard of page builds (`guards_page.nim`)."
  .}
    ## Refuse wait that nobody would follow.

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
