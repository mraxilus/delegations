## Test guard of page in Chromium: `nim r tests/browser/suite_guards_page.nim <path of browser>`.
##   `tools/build.nim drive` runs it, since `koch test` has no browser.
##   Page is that of `acted.nim`, built once for each fault, and probes press its button.
##   No baseline is committed here, so suite passes with any version of browser.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, osproc, sequtils, strutils, tables, unittest]

import ../../src/tallier/[browsers, guards_page, inspections]


const  #  Locate programs, and list what each fault raises.
  FOLDER_PROJECT = currentSourcePath().parentDir.parentDir.parentDir
  FOLDER_PROGRAMS = FOLDER_PROJECT / "tests" / "programs"
  PATH_PAGE = FOLDER_PROGRAMS / "acted.nim"
  PATH_PROBES = FOLDER_PROGRAMS / "probed_page.nim"
  PATH_CLOCKED = FOLDER_PROGRAMS / "clocked.nim"
  PATH_COMMAND = FOLDER_PROJECT / "tools" / "guard.nim"
  WORDS_ALL = {CountPage.Words, CountPage.WordsFirst, CountPage.WordsMiddle, CountPage.WordsMost}
  DRAWING = {CountPage.Styles, CountPage.Layouts}
  LUT_COUNTS_BY_FAULT = {
    "Copied": WORDS_ALL + {CountPage.CallsInside, CountPage.Copies},
    "Called": WORDS_ALL + {CountPage.CallsInside},
    "Walked": WORDS_ALL,
    "LaidOut": WORDS_ALL + DRAWING,
    "Styled": WORDS_ALL + {CountPage.Styles},
    "Rebuilt": WORDS_ALL + {CountPage.CallsInside, CountPage.Nodes},
    "Unsteady": {CountPage.CallsInside, CountPage.Words, CountPage.WordsMost},
  }.toTable
    ## Hold counts of one frame that each fault raises, and no other one.
    ##   Page is built with no checks, since each of those is call.


proc run(command: string): string =
  ## Run command, and give what it printed; suite stops where it failed.
  let (output, code) = execCmdEx(command)
  doAssert code == 0, "Command must pass; got `" & command & "` with:\n`" & output & "`."
  output


let  #  Locate folder of suite, and browser that it starts.
  FOLDER = getTempDir() / "tallier_guards_page_" & $getCurrentProcessId()
    ## Locate folder of suite, which each test shares and end of file removes.
  CHROMIUM = paramStr(1)
  BROWSER = FOLDER / "browser"
    ## Locate link to browser, so test sees whether anything removed it.
    ##   Trap of shell once took it for folder of its own, and removed it (2026-12-27).
disableParamFiltering()  # Else path of browser names no test, and none runs.
createDir(FOLDER)
createSymlink(CHROMIUM, BROWSER)


proc build(fault: string): Host =
  ## Build page with one fault, and give host that opens it.
  let path = FOLDER / fault & ".html"
  if not fileExists(path):
    let script = FOLDER / fault & ".js"
    discard run("nim js --hints:off -d:danger -d:acted.fault=" & fault & " --nimcache:" &
      quoteShell(FOLDER / "cache_" & fault) & " -o:" & quoteShell(script) & " " &
      quoteShell(PATH_PAGE))
    writeFile(path, "<!DOCTYPE html><meta charset=\"utf-8\"><title>Acted</title>" &
      "<body><button>Add</button></body><script>" & readFile(script) & "</script>")
  Host(chromium: BROWSER, page: path)


proc compileCommand(): string =
  ## Compile command once for tests that run it, and give its path.
  ##   `nim r` shares its cache with each other run of same name, so two at once can break it.
  result = FOLDER / "guard"
  discard run("nim c --hints:off --nimcache:" & quoteShell(FOLDER / "cache_command") & " -o:" &
    quoteShell(result) & " " & quoteShell(PATH_COMMAND))


let  #  Hold what several tests read.
  COMMAND = compileCommand()
  BEFORE = takeBaselinePage(PATH_PROBES, build("None"))  ## Hold counts of page with no fault.


proc find(baseline: BaselinePage, name: string): CostPage =
  ## Get cost of routine of that name; suite stops where there is none.
  for cost in baseline.costs:
    if cost.name == name: return cost
  doAssert false, "Baseline must hold routine; got none for `" & name & "`."


proc told(program: string, host: Host, flags = ""): string =
  ## Give error that guard raises in place of baseline; suite stops where it gives one.
  try: discard takeBaselinePage(program, host, FLAGS_DEFAULT & flags)
  except OSError, ValueError: return getCurrentExceptionMsg()
  doAssert false, "Guard must raise; it gave baseline."



suite "Internal: Guards of Page":
  test "page with no fault gives same counts in each fresh browser, and guard finds nothing":
    for _ in 0..<3: check guardPage(PATH_PROBES, build("None"), BEFORE) == VerdictPage()


  test "each act counts its calls, and what its work asked of browser":
    let (frame, press) = (BEFORE.find("drawFrame of probed_page").counts,
      BEFORE.find("pressButton of probed_page").counts)
    check BEFORE.costs.len == 2
    check (frame[CountPage.Calls], press[CountPage.Calls]) == (11, 3)
    check frame[CountPage.Layouts] == 11 and press[CountPage.Layouts] == 3
    check frame[CountPage.Nodes] == 0 and press[CountPage.Nodes] == 6  # element and its text
    check frame[CountPage.WordsMiddle] > 0 and frame[CountPage.Copies] == 0


  test "each fault raises counts that name it, and no other act gets dearer by it":
    for fault, counts in LUT_COUNTS_BY_FAULT:
      checkpoint fault
      let verdict = guardPage(PATH_PROBES, build(fault), BEFORE)
      check verdict.cheaper.len == 0 and verdict.builds.len == 0
      check verdict.dearer.allIt(it.name == "drawFrame of probed_page")
      var raised: set[CountPage]
      for change in verdict.dearer: raised.incl change.count
      check raised == counts


  test "clock moves by hand alone, and mark takes routine of each shape":
    # Program raises where clock breaks its law, or where marked routine gives other result.
    let clocked = takeBaselinePage(PATH_CLOCKED, Host(chromium: BROWSER))
    var names: seq[string]
    for cost in clocked.costs:
      names.add cost.name
      check cost.counts[CountPage.Copies] == 0 and cost.counts[CountPage.Words] > 0
    check names == @["countDown of clocked", "countUp of clocked", "fill of clocked",
      "fill of clocked#2", "first of clocked", "join of clocked", "leaveNodes of clocked",
      "passNothing of clocked", "shown of clocked", "walkDrawn of clocked"]
    check clocked.find("countDown of clocked").counts[CountPage.Calls] == 1
    check clocked.find("fill of clocked").counts[CountPage.Calls] == 2
    check guardPage(PATH_CLOCKED, Host(chromium: BROWSER), clocked) == VerdictPage()


  test "call pays for its own work alone, and not for clock, garbage or layout of work before it":
    let
      clocked = takeBaselinePage(PATH_CLOCKED, Host(chromium: BROWSER))
      nothing = clocked.find("passNothing of clocked").counts
      leaving = clocked.find("leaveNodes of clocked").counts
    check nothing[CountPage.CallsInside] == 1 and nothing[CountPage.Layouts] == 0
    check leaving[CountPage.Calls] == 14
    check leaving[CountPage.Nodes] == 14 * 4_000


  test "guard raises where it would hold less than its reader thinks":
    let host = build("None")
    for (flags, words) in [
      (" -d:is_idle", "got none for `neverRun of probed_page`"),
      (" -d:is_nested", "got `drawFrame of probed_page` in `drawTwice of probed_page`"),
      (" -d:is_raising", "Probe raised on purpose."),
      (" -d:is_bare", "must mark routine"),
    ]:
      checkpoint flags
      check words in told(PATH_PROBES, host, flags)
    let path = FOLDER / "raising.html"
    writeFile(path, "<!DOCTYPE html><script>throw new Error('Page raised.')</script>" &
      readFile(host.page))
    check "Page raised." in told(PATH_PROBES, Host(chromium: BROWSER, page: path))
    check "must open" in told(PATH_PROBES, Host(chromium: BROWSER, page: FOLDER / "none.html"))
    check "must answer" in told(PATH_PROBES, Host(chromium: FOLDER / "none", page: host.page))
    var bare: Host
    bare.chromium = BROWSER
    check "Window must have size" in told(PATH_PROBES, bare)
    check "Flags of engine must stay" in
        told(PATH_PROBES, Host(chromium: BROWSER, arguments: @["--js-flags=--no-opt"]))


  test "page that is gone ends guard, and nobody waits for it":
    # Script stands for browser whose engine has little memory, so page is gone soon.
    let small = FOLDER / "small"
    writeFile(small, "#!/bin/sh\nexec " & quoteShell(BROWSER) & " \"$@\" " &
      quoteShell("--js-flags=" & FLAGS_ENGINE & " --max-old-space-size=40") & "\n")
    setFilePermissions(small, {fpUserRead, fpUserExec})
    check "it is gone" in
        told(PATH_PROBES, Host(chromium: small, page: build("None").page), " -d:is_greedy")


  test "animation of page stands still, so it changes no count":
    let path = FOLDER / "moving.html"
    writeFile(path, "<!DOCTYPE html><style>@keyframes grow { to { width: 900px } } " &
      "button { width: 90px; animation: grow 50ms infinite alternate }</style>" &
      readFile(build("None").page))
    let
      host = Host(chromium: BROWSER, page: path)
      moving = takeBaselinePage(PATH_PROBES, host)
    for _ in 0..<3: check guardPage(PATH_PROBES, host, moving) == VerdictPage()
    check moving.find("drawFrame of probed_page").counts == BEFORE.find("drawFrame of probed_page")
      .counts


  test "page has window that its host names":
    let path = FOLDER / "sized.html"
    writeFile(path, "<!DOCTYPE html><script>if (`${innerWidth} ${innerHeight}` !== '360 640') " &
      "throw new Error('Window has other size.')</script>" & readFile(build("None").page))
    var host = Host(chromium: BROWSER, page: path)
    check "Window has other size." in told(PATH_PROBES, host)
    (host.width, host.height) = (360, 640)
    check takeBaselinePage(PATH_PROBES, host).costs.len == 2


  test "baseline names engine, browser and window, and one of other window is not compared":
    check BEFORE.compiler.startsWith("V8 ") and FLAGS_ENGINE in BEFORE.compiler
    check BEFORE.tracer.endsWith(" 1280x800")
    var host = build("None")
    host.width = 360
    host.arguments = @["--force-dark-mode"]
    let verdict = guardPage(PATH_PROBES, host, BEFORE)
    check verdict.builds.mapIt(it.part) == @["tracer"] and verdict.dearer.len == 0
    check verdict.builds[0].after.endsWith(" 360x800 --force-dark-mode")


  test "command writes baseline of page, and guard finds nothing by it":
    let path = FOLDER / "costs.nim"
    discard run(quoteShellCommand(
      [COMMAND, "--chromium:" & BROWSER, "--page:" & build("None").page,
        PATH_PROBES, path]
    ))
    writeFile(FOLDER / "reader.nim", "import tallier/guards_page\nimport ./costs\n" &
      "stdout.write COSTS.toModule(" & PATH_PROBES.escape & ")\n")
    check run("nim c -r --hints:off --warnings:off --path:" & quoteShell(FOLDER_PROJECT / "src") &
      " --nimcache:" & quoteShell(FOLDER / "cache_reader") & " " &
      quoteShell(FOLDER / "reader.nim")) == readFile(path)
    check readFile(path) == BEFORE.toModule(PATH_PROBES)
    for option in ["--chromium:", "--page:", "--page:" & build("None").page]:
      checkpoint option  # Page wants browser, and option wants name.
      let (output, code) = execCmdEx(quoteShellCommand([COMMAND, option, PATH_PROBES, path]))
      check code == 2 and output.startsWith("Usage: ")


  test "guard that is killed stops its browser, and leaves no folder":
    let pipe = FOLDER / "pipe"
    discard run("mkfifo " & quoteShell(pipe))
    # Each process that guard starts holds pipe, so its end says that none runs any more.
    let
      guard = startProcess(
        "sh",
        args = ["-c", "exec 9>\"$1\"; shift; exec \"$@\"", "sh", pipe,
          COMMAND, "--flags:-d:is_endless", "--chromium:" & BROWSER, "--page:" & build("None").page,
          PATH_PROBES, FOLDER / "never.nim"],
        options = {poUsePath, poStdErrToStdOut}
      )
      held = open(pipe)
      folder = getTempDir() / "tallier_page_" & $guard.processID
    while guard.running and not dirExists(folder / "profile" / "Default"): cpuRelax()
    check guard.running
    guard.kill
    discard guard.waitForExit
    check held.readAll == ""
    check not dirExists(folder)
    check not dirExists(getTempDir() / "tallier_guard_page_" & $guard.processID)
    held.close
    guard.close


  test "browser stands where it stood, and no folder of guard is left":
    check symlinkExists(BROWSER) and fileExists(CHROMIUM)
    check walkDirs(getTempDir() / "tallier_page_" & $getCurrentProcessId() & "*").toSeq.len == 0


removeDir(FOLDER)
