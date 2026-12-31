## Hold what routines do in page to counts that were taken before, as `guards.nim` does compiled.
##   Importer writes small program of probes, whose marked routines each do one act once.
##     Program runs in built page, as script after all of its own, so probe can press its keys.
##       Clock of page stands still, and probe moves it by `passTime`, frame by frame.
##     With no page, program runs in blank document, and calls routines that it imports.
##   `browsers.nim` counts each call in Chromium, and says why its counts hold in any fresh one.
##     So none takes band. Page of `curator/teacher` gave same counts in three browsers at once,
##         over 153 calls (2026-12-27).
##   Work of script is counted in words, since engine tells no instruction and no byte.
##     Cost: work inside browser counts as word that asks for it, as `slice` of long list.
##       Styles with their elements, layouts and nodes are counted beside it, and paint nowhere.
##   Engine runs its interpreter alone, so counted build is not one that runs for person (VII.11).
##   Baseline names engine, browser and window, and is compared with no other build.
##     Cost: new browser asks for new baseline, as new gcc does.
##     Cost: nobody names compiler of script that page itself ships.

{.experimental: "strictFuncs".}

import std/[algorithm, options, os, strutils]

import ./[browsers, guards, inspections, routines]

export browsers.Host
export guards.BaselineOf, guards.ChangeOf, guards.CostOf, guards.VerdictOf, guards.compare,
  guards.findings


type  #  Define counts of page, and types of `guards.nim` that hold them.
  CountPage* {.pure.} = enum  ## Define what guard holds of each routine of page.
    Calls,  # of routine itself, by its probes
    CallsInside,  # of each function of script while it ran, itself among them
    Words,  # of script that ran, each as often (`words.nim`)
    WordsFirst,  # of first call, which can do work that no later one repeats
    WordsMiddle, WordsMost,  # of middle call and of dearest one, first left out
    Copies,  # of values that Nim copied
    Nodes,  # that browser made, elements and texts
    Styles, Layouts,  # that browser worked out, one that call leaves to do among them
    ElementsStyled  # by all those passes of styles

  CostPage* = CostOf[CountPage]  ## Define what one routine costs in page.
  BaselinePage* = BaselineOf[CountPage]  ## Define counts of one program in page.
  ChangePage* = ChangeOf[CountPage]  ## Define one count of page that moved.
  VerdictPage* = VerdictOf[CountPage]  ## Define what comparison of two pages found.

const FLAG_PAGE = "-d:tallier.is_page_guarded=true"
  ## Give each marked routine of script its stops (`probes.nim`).



#[ Counts ]#

func symbolsMarked(script: string): seq[string] =
  ## List each routine of script that is marked, by call that opens it, also where it never ran.
  ##   Nim writes no routine that nothing names, so no list can hold that one.
  const opening = "function "
  for name in NAMES_OPEN:
    let call = name & "()"
    var at = script.find(call)
    while at >= 0:
      let start = script.rfind(opening, last = at) + opening.len
      result.add script[start..<script.find('(', start)]
      at = script.find(call, at + 1)


func toCost(calls: seq[CallPage], title: string): CostPage =
  ## Add up what each call of one routine did, and tell its words apart by call.
  ##   Count that one call lacks is uncounted for whole routine, since sum would be too low.
  result.name = title
  var words: seq[int]
  for call in calls:
    words.add call.words
    result.counts[CountPage.Words] += call.words
    result.counts[CountPage.CallsInside] += call.calls
    result.counts[CountPage.Copies] += call.copies
    result.counts[CountPage.Nodes] += call.nodes
    result.counts[CountPage.Styles] += call.styles
    result.counts[CountPage.Layouts] += call.layouts
    result.counts[CountPage.ElementsStyled] += call.elements_styled
    if call.is_page_alone: result.uncounted.incl {CountPage.Styles..CountPage.ElementsStyled}
    if call.has_collected: result.uncounted.incl CountPage.Nodes
  result.counts[CountPage.Calls] = calls.len
  let (first, middle, most) = words.splitCalls
  result.counts[CountPage.WordsFirst] = first
  result.counts[CountPage.WordsMiddle] = middle
  result.counts[CountPage.WordsMost] = most
  for count in result.uncounted: result.counts[count] = 0


proc compileScript(program, flags: string): string =
  ## Compile program to script whose marked routines stop page, and give its text.
  ##   Folder goes before browser starts, so guard that is killed there leaves none.
  ##     Cost: guard that is killed while it compiles leaves folder behind.
  let
    folder = expandFilename(getTempDir()) / "tallier_guard_page_" & $getCurrentProcessId()
    path = folder / "program.js"
  createDir(folder)
  defer: removeDir(folder)
  discard run(quoteShell(getCurrentCompilerExe()) & " js --hints:off --warnings:off " & flags &
    " " & FLAG_PAGE & " --nimcache:" & quoteShell(folder / "cache") & " -o:" & quoteShell(path) &
    " " & quoteShell(program))
  readFile(path)


proc count(script, program, flags: string, host: Host): BaselinePage =
  ## Run script of program once in page of fresh browser, and count each marked routine of it.
  let ran = script.runInPage(host)
  if ran.failures.len > 0:
    raise newException(ValueError, "Page and program must raise nothing; got `" &
      ran.failures.join("`, then `") & "`.")
  result = BaselinePage(nim: NimVersion, compiler: ran.engine, flags: flags, tracer: ran.browser)

  # Take marked routines in order of their source, so number of overload stays.
  var
    marked: seq[tuple[module, name: string, number: int, symbol: string]]
    titles: seq[string]
  for symbol in script.symbolsMarked:
    let routine = symbol.toRoutine(is_script = true).get(Routine(name: symbol))
    marked.add (routine.module, routine.name, symbol.numberSource, symbol)
  for (module, name, _, symbol) in marked.sorted:
    let title = titles.numbered(Routine(name: name, module: module))
    var calls: seq[CallPage]
    for call in ran.calls:
      if call.symbol == symbol: calls.add call
    if calls.len == 0:
      raise newException(ValueError, "Marked routine must run; got none for `" & title & "`.")
    result.costs.add calls.toCost(title)
  if result.costs.len == 0:
    raise newException(ValueError, "Program must mark routine with `{.apart.}`; got none in `" &
      program & "`.")


proc requireSteady(once, again: BaselinePage) =
  ## Raise where two fresh browsers counted one script apart.
  for index, cost in once.costs:
    let taken = again.costs[index].uncounted
    if taken != cost.uncounted:  # Garbage was collected in one of them alone.
      raise newException(ValueError, "Page must count same in each fresh browser; got `" &
        $cost.uncounted & "`, then `" & $taken & "`, as what nobody counts of `" & cost.name & "`.")
    for count, value in cost.counts:
      let other = again.costs[index].counts[count]
      if other != value:
        raise newException(ValueError, "Page must count same in each fresh browser; got `" &
          $value & "`, then `" & $other & "`, for " & $count & " of `" & cost.name & "`.")


proc takeBaselinePage*(program: string, host: Host, flags = FLAGS_DEFAULT): BaselinePage =
  ## Count each routine that is marked `{.apart.}` in page, and name build that gave counts.
  ##   Raises where guard would hold less than its reader thinks: no mark, marked routine that never
  ##       ran or that ran inside other one, and page or program that failed.
  ##   Counts twice, each time in fresh browser, and raises where both differ.
  ##     Cost: count that moves in one browser of six passes so seven times in ten.
  let script = program.compileScript(flags)
  result = script.count(program, flags, host)
  requireSteady(result, script.count(program, flags, host))



#[ Comparison ]#

func isOfCall*(count: CountPage): bool = count in CountPage.WordsFirst..CountPage.WordsMost
  ## Tell whether count is that of one call: first, middle or dearest one.


proc guardPage*(program: string, host: Host, baseline: BaselinePage): VerdictPage =
  ## Count program again in page, with flags of baseline, and tell what moved.
  ##   Counts twice only where something moved, and raises where both differ, since page then moves
  ##       by itself, and no change of it made it dearer.
  let
    script = program.compileScript(baseline.flags)
    counted = script.count(program, baseline.flags, host)
  result = compare(baseline, counted)
  if result.dearer.len + result.cheaper.len > 0:
    requireSteady(counted, script.count(program, baseline.flags, host))


func toModule*(baseline: BaselinePage, program: string): string =
  ## Write baseline of page as module of Nim, which holds it as `COSTS`.
  baseline.toModuleOf(program, "guards_page", "Page")
