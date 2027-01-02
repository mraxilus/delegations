## Drive measurement of this project: `nim r tools/build.nim <command>`.
##   Koch runs suites and holds no verb for instruments. So project carries its own driver
##       (CONTRIBUTOR.md, "Directories inside your project are yours"). It runs one level
##       down from koch.
##   `koch check-types` runs `types` of this file on koch's compiler.
##     So this file dispatches, and imports `std/` alone.
##     Type check then compiles no project code (CONTRIBUTOR.md, TypeScript and Node).
##     `types` and `system` run here. Every other verb runs in `tools/verbs.nim`, through
##     `nim r` on compiler on PATH, which koch sets to pin. So project code compiles on pin alone.
##     Rejected: one driver importing project modules. `check-types` then compiled them on
##     koch's compiler rather than pin.
##     Cost: second program, compiled again whenever its sources change.
##
##   |-----------|----------------------------------------------------------------------|
##   | Command   | Effect                                                               |
##   |-----------|----------------------------------------------------------------------|
##   | inspect   | compile bench entry per algebra to C, read it, write static          |
##   |           | measurements as `build/static_<algebra>.json`; compile machine entry |
##   |           | per algebra, trace it under valgrind, write each measurand's         |
##   |           | instructions and bytes as `build/machine_<algebra>.json`             |
##   | bench     | compile and run bench per algebra, plain ones five times alternating |
##   |           | then instrumented, record runtime measurements as                    |
##   |           | `baseline/runtime_<algebra>.json`                                    |
##   | baseline  | inspect, then record static and machine measurements as              |
##   |           | `baseline/static_<algebra>.json` and                                 |
##   |           | `baseline/machine_<algebra>.json`                                    |
##   | guard     | compare last inspect against baselines; any count grown is finding,  |
##   |           | and machine measurements hold zero band                              |
##   | evaluate  | try one change or proposal at pin, `stale` ones, or `all`, and       |
##   |           | record what each measured as `evaluations/<name>.json`; typed        |
##   |           | algebras and those that last record holds, or all four after         |
##   |           | `--thorough`                                                         |
##   | apply     | write library with changes of one proposal and of its bases in it as |
##   |           | `build/libraries/<name>/`, and one with its bases alone in its       |
##   |           | `base/`, so program can build over each by hand; `<name>-nimony`     |
##   |           | takes edits to port                                                  |
##   | restamp   | move every timed record to pin where its builds emit C it was        |
##   |           | timed on, keep its times, and take every other figure of each        |
##   |           | evaluation again; finding where C differs (`head.nim`)               |
##   | pages     | build every page from committed files into `build/<name>.html`       |
##   | worded    | build every page in false language, whose messages run longer and in |
##   |           | brackets, into `build/worded/<name>.worded.html`; finding for each   |
##   |           | word that page shows and no table holds (`worded.nim`)               |
##   | acts      | build pages of Progress, Performance and Proposals, and hold each    |
##   |           | act of reader there, as key press or tap, to counts that `tests/`    |
##   |           | keeps of it; any count that moved is finding                         |
##   | recount   | build those pages, and write those counts again, as                  |
##   |           | `tests/costs_<page>.nim`                                             |
##   | types     | type-check harness `tools/drive/`, and emit it into `build/drive/`;  |
##   |           | no browser, no page                                                  |
##   | published | record URL and digest of page just published, as                     |
##   |           | `published docket <url>`, in `pages/published.json`; builds every    |
##   |           | page for it, and names each other one that changed since             |
##   | drive     | inspect, guard, hold `gaps.md` to regeneration, and hold every       |
##   |           | measurement, evaluation, file, page and checkout to pin (`head.nim`) |
##   |           | then `types`, render every page as host serves it, write what each   |
##   |           | draws and font faces it ships into `build/font-faces/written.json`   |
##   |           | for `koch drive` to judge, and fail where blocks of card touch, or   |
##   |           | card of layers clips at narrowest width of band of shell, or click   |
##   |           | on card of layers scrolls page or draws what is not its own, or      |
##   |           | where search box shows other rows than hold words typed, or control  |
##   |           | page raises other cards than it expects (`render.nim`); runs         |
##   |           | `worded` too, and fails where longer message leaves its box; runs    |
##   |           | `acts` beside render                                                 |
##   | head      | compare pin with library head; finding where library moved since     |
##   | gaps      | regenerate gaps from committed baselines: their list `gaps.md`, and  |
##   |           | docket, `baseline/docket.json`, which numbers each of them           |
##   | show      | print one function's emitted C, its counts, its bytes moved and its  |
##   |           | machine code, as `show ∧` or `show ⟇ cga5d`                          |
##   | sweep     | time general measurands at two to six dimensions, rigid, in five     |
##   |           | alternating runs, and record their medians in `baseline/sweep.json`; |
##   |           | never in CI                                                          |
##   | unitized  | time point operations of Lengyel's code, homogeneous against         |
##   |           | unitized, in two takes, and record their medians in                  |
##   |           | `baseline/unitized.json`; never in CI                                |
##   | batches   | time and count every measurand through tallier, and hold its counts  |
##   |           | to baselines; print each time as ratio to `bench`; never in CI       |
##   | system    | print system packages build needs, one per line, for caller          |
##   | clean     | remove `build`                                                       |
##   |-----------|----------------------------------------------------------------------|
##   Exit: 0 done, 1 command failed or finding, 2 usage error.
##     `nim r` exits 1 for any program that fails, so this file checks usage before handing on.
##   Cost: `types` and `drive` need node and npm. `drive`, `acts` and `recount` need Chromium,
##     which `browser` fetches unless `PGA_CHROMIUM` names one. Counts hold for one Chromium
##     alone, so `acts` then fails, and names both.

{.experimental: "strictFuncs".}

when compileOption("profiler"): import std/nimprof

import std/[os, osproc]


const  # Name program of verbs, configuration, browser, system dependencies and usage.
  PATH_VERBS = "tools" / "verbs.nim"
    ## Locate program every verb but `types` and `system` runs in, on compiler on PATH.
  PATH_TSCONFIG = "tsconfig.json"  ## Locate type-checker configuration of harness.
  FLAGS_VERBS = ["--hints:off", "--stackTrace:off"]
    ## List flags of each build of verbs.
    ##   Without stack trace, `pages` ran in 6.1 s for 9.6, and build took as long (2026-12-28).
    ##     Release build ran in 3.0 s, but took 23 s for 6, so somebody waits longer after change.
    ##   Cost: verb that raises names no line. Then run `nim r tools/verbs.nim <verb>`, which does.
    ##   Twin of `FLAGS_VERBS` in `tools/verbs.nim`: this file imports `std/` alone.
  FLAGS_WORDED = ["-d:pga_benchmark.words_long", "--nimcache:build/cache_worded"]
    ## List flags of build whose pages show false language (`words.nim`), with cache of its own.
    ##   Twin of `FLAGS_WORDED` in `tools/verbs.nim`: this file imports `std/` alone.
  VARIABLE_CHROMIUM = "PGA_CHROMIUM"
    ## Name environment variable that names Chromium to drive; empty fetches Playwright's own.
  SYSTEM = [
    ("git", "read library head and trees `drive` holds pin to"),
    ("curl", "fetch font faces asked of shared store, one level down through `koch fetch-assets`"),
    ("binutils", "`objdump` disassembles object files `show` reads machine code from"),
    ("gcc", "C compiler of every build; machine build names its version (VII.11)"),
    ("valgrind", "`lackey` traces machine build, whose instructions and bytes `inspect` counts"),
    ("coreutils", "`sha256sum` store checks those font faces with"),
    ("util-linux", "`setpriv` starts program that tallier traces for `batches`, and browser that " &
      "it counts for `acts`"),
    ("nodejs", "run type-checker `types` drives and harness `drive` runs"),
    ("libbrotli1", "`koch drive` decodes Commit Mono, which pages ship as `woff2`, through Brotli"),
  ]
    ## List system packages build needs beyond compiler.
    ##   Compiler is toolchain, pinned in nimble file.
    ##   Library is Atlas checkout, pinned in lock.
    ##   Font faces come from repository's store.
    ##   Type-checker and Playwright are node packages, pinned by `package-lock.json`.
    ##   `libbrotli1` serves `koch drive`, whose verdict reads each font face page ships. Its job
    ##     installs only what project declares (CONTRIBUTOR.md, Pages and assets).
  USAGE = "Usage: nim r tools/build.nim " &
      "<inspect|bench|baseline|guard|evaluate|apply|restamp|pages|worded|acts|recount|types|" &
      "published|drive|head|gaps|show|sweep|unitized|batches|system|clean> " &
      "[name|symbol] [url|algebra|--thorough]\n"
    ## Spell text printed on usage error; trailing words serve `apply`, `evaluate`, `published`
    ##   and `show`.
  FLAG_THOROUGH = "--thorough"  ## Flag after `evaluate <name>` that measures 2D algebras too.



#[ Processes ]#

proc runStatus(command: string, arguments: openArray[string]): int =
  ## Run command with arguments from project directory; exit code.
  ##   Twin of `runStatus` in `tools/verbs.nim`: this file imports `std/` alone, so shares none.
  let process = startProcess(command, args = arguments, options = {poUsePath, poParentStreams})
  result = process.waitForExit
  process.close


proc run(command: string, arguments: openArray[string]) =
  ## Run command with arguments from project directory; raise on non-zero exit.
  let code = runStatus(command, arguments)
  if code != 0:
    raise newException(OSError, command & " failed; got exit `" & $code & "`.")


proc delegated(flags: openArray[string] = []): int =
  ## Run verb command line names in `tools/verbs.nim`, with its arguments; exit code of run.
  ##   Build of verbs takes `flags` besides its own.
  ##   Compiler is one on PATH, which koch sets to pin, so project code compiles on pin alone.
  var arguments = @["r"] & @FLAGS_VERBS & @flags & @[PATH_VERBS]
  for index in 1..paramCount(): arguments.add paramStr(index)
  runStatus("nim", arguments)



#[ Commands ]#

proc types() =
  ## Type-check harness, and emit it into `build/drive/`; no browser, no page, no Nim.
  run("npx", ["tsc", "--project", PATH_TSCONFIG])


proc browser() =
  ## Fetch Chromium Playwright pins, unless `PGA_CHROMIUM` names browser outright.
  ##   Pin is version: `package-lock.json` fixes `@playwright/test`, and version fixes browser
  ##   revision. Playwright publishes no checksum, so bytes arrive on TLS alone.
  ##   Costs nothing warm: `playwright install` keeps build already at pinned revision.
  let named = getEnv(VARIABLE_CHROMIUM)
  if named.len > 0:
    echo "Kept ", named, ", named by ", VARIABLE_CHROMIUM
    return
  run("npx", ["playwright", "install", "chromium"])


proc system() =
  ## Print every system package this build needs, one per line and nothing else.
  for (package, _) in SYSTEM: echo package



#[ Entry Point ]#

proc main(): int =
  ## Run verb named on command line; exit code, 2 on usage error and 1 on failure.
  let
    verb = if paramCount() > 0: paramStr(1) else: ""
    arguments =
      case verb
      of "show": 2..3
      of "evaluate": 2..3
      of "apply": 2..2
      of "published": 3..3
      else: 1..1
  if paramCount() notin arguments or
      (verb == "evaluate" and paramCount() == 3 and paramStr(3) != FLAG_THOROUGH):
    stderr.write USAGE
    return 2
  try:
    case paramStr(1)
    of "show": return delegated()
    of "inspect": return delegated()
    of "bench": return delegated()
    of "baseline": return delegated()
    of "guard": return delegated()
    of "evaluate": return delegated()
    of "apply": return delegated()
    of "restamp": return delegated()
    of "pages": return delegated()
    of "worded": return delegated(FLAGS_WORDED)
    of "acts":
      browser()
      return delegated()
    of "recount":
      browser()
      return delegated()
    of "types": types()
    of "published": return delegated()
    of "drive":
      # Ready harness and browser here, so `drive` there compiles project code once.
      types()
      browser()
      return delegated()
    of "head": return delegated()
    of "gaps": return delegated()
    of "sweep": return delegated()
    of "unitized": return delegated()
    of "batches": return delegated()
    of "system": system()
    of "clean": return delegated()
    else:
      stderr.write USAGE
      return 2
  except CatchableError as e:
    stderr.write e.msg & "\n"
    return 1
  0


when isMainModule:
  quit main()
