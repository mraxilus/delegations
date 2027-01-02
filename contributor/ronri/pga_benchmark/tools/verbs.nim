## Run every verb of this project that compiles project code, as `tools/build.nim` hands it on.
##   Dispatcher `tools/build.nim` imports `std/` alone. So `koch check-types` compiles none of
##     this (CONTRIBUTOR.md, TypeScript and Node). It runs its `types` on koch's compiler.
##     Dispatcher runs this file through `nim r` on compiler on PATH, which koch sets to pin.
##   Run through dispatcher alone. Its header table names every verb, its arguments and effect.
##     It checks arguments before any verb reaches here. Before `drive`, it type-checks and
##     emits harness and fetches browser, which `drive` here then runs.
##   Exit: 0 done, 1 command failed or finding, 2 verb unknown here.
##   Runs from project directory, since every path is relative.
##     Runs on compiler nimble file pins, since every build compiles library.
##     `drive` compares static counts only, no timing, so runner's verdict on measurements is
##         same as local one.
##   Inspector of tallier is dependency, since `batches` compares it with tracer here (II.8).
##   `head` alone reads library head over network. So its verdict moves with library and not
##     with this project. `head.yml` runs it daily, and no merge waits on it (CONTRIBUTOR.md).
##   Cost: `drive` compiles bench, inspect and machine entries once per algebra, seconds each.
##     It runs machine entry under valgrind, about one second each.
##   Cost: `drive` renders through node and Chromium, which dispatcher readies. Render reads
##     computed style, not clock.
##   Cost: `bench` and `evaluate` measurements name machine they were taken on. Committing them
##     records that run and nothing more, as `PROVENANCE.md` says of every pair.

{.experimental: "strictFuncs".}

when compileOption("profiler"): import std/nimprof

import std/[algorithm, json, options, os, osproc, sequtils, strutils, tables, times]

import ../src/pga_benchmark/[
  changes, files, gaps, guard, head, inspector, model, notes, proposals, trace
]
from ../src/pga_benchmark/clock import CLOCK_TIMES
from ../src/pga_benchmark/report import
  combineRuns, document, machineNow, nodeAlgebra, takenNow, IMPLEMENTATIONS
import ../src/pga_benchmark/pages/[
  completion, docket, home, lineages, listing, marginalia, render, rows, shell, words
]
when IS_LONG: import ../src/pga_benchmark/pages/worded  # Serves verb of that build alone.
import ../src/pga_benchmark/pages/proposal as page_proposal
import ../src/pga_benchmark/pages/evaluation as page_evaluation
from tallier/inspections import nil
from ../src/pga_benchmark/evaluations import
  BUILDS_EVALUATION, RUNS_EVALUATION, Candidate, Toolchain, algebrasEvaluated, digestCache,
  chosen, digestEdits, binaryPristine, suitesPristine, prepareCopy, readLibrary, runEvaluation


const  # Name directories, paths, entries, flags and titles every verb reads.
  BUILD = "build"
    ## Name directory caches, binaries and fresh documents land in; root `.gitignore` covers it.
  BASELINE = "baseline"  ## Name directory committed documents live in.
  PATH_GAPS = "gaps.md"  ## Locate rendered list, committed.
  PATH_DOCKET = BASELINE / "docket.json"  ## Locate identifier docket, committed.
  PATH_SWEEP = BASELINE / "sweep.json"
    ## Locate medians of last sweep, committed and stamped with pin.
  PATH_UNITIZED = BASELINE / "unitized.json"
    ## Locate medians of last two takes of `unitized`, committed; stamped with no library commit.
  PATH_LOCK = "atlas.lock"  ## Lock naming library commit.
  ENTRY_BENCH = "src/pga_benchmark/bench.nim"
    ## Locate entry reaching every measurand; its cache is what inspect reads.
  ENTRY_INSPECT = "src/pga_benchmark/inspect.nim"
    ## Locate entry reading cache, compiled per algebra for its catalogue.
  ENTRY_MACHINE = "src/pga_benchmark/machine.nim"
    ## Locate entry calling every measurand once in wrapper of its own, which tracer counts.
  ENTRY_BATCHES = "src/pga_benchmark/batches.nim"
    ## Locate entry timing and counting every measurand through tallier.
  FLAGS_MACHINE = [
    "-d:pga_benchmark.objects=2",
    "--cc:gcc",
    "--passC:-fno-inline-functions-called-once",
    "--passC:--param=large-unit-insns=1000000000",
    "--passC:--param=ipa-cp-unit-growth=1000000",
  ]
    ## List flags machine build adds, which its documents name (VII.11).
    ##   Flags give pools of `m` and `n` alone, and C compiler `noipa` needs.
    ##   They lift each limit gcc sets over whole C file.
    ##   Every wrapper shares one C file, where gcc inlines callee called once. It stops inlining
    ##     and cloning where file has grown by its limit. Either makes count of one wrapper move
    ##     with others. Without these flags, wrappers of identical C read other counts. Dropping
    ##     half of wrappers moved 5 counts at rga4d and 10 at cga5d.
  TRACER = ["--tool=lackey", "--trace-mem=yes", "--vex-guest-chase=no"]
    ## List arguments of valgrind tracing every instruction and access of machine build.
  ENTRY_UNITIZED = "src/pga_benchmark/unitized.nim"
    ## Locate program timing point operations of Lengyel's code, homogeneous against unitized.
  ENTRY_FIND = "src/pga_benchmark/pages/find.nim"
    ## Locate script of docket's search box, compiled to JavaScript for page.
  ENTRY_WALKER = "src/pga_benchmark/pages/walker.nim"
    ## Locate script of selection on library map, compiled to JavaScript for Progress page.
  ENTRY_GUARD_PAGES = "tests" / "browser" / "guard_pages.nim"
    ## Locate suite that holds acts of one page to their counts, run once for each page.
  ENTRY_RECOUNT = "dependencies/tallier/curator/tallier/tools/guard.nim"
    ## Locate command of tallier that writes counts of one page.
    ##   This program imports no counts, so it writes new ones also where old ones compile no more.
  PAGES_COUNTED = ["docket", "progress", "proposals"]
    ## Name pages whose acts are counted; each has `tests/probes_<name>.nim` and its counts.
    ##   Page of proposal acts by card of layers alone, as Proposals does with more cards.
  FLAGS = "-d:release"  ## List build flags every measured build carries; documents name them.
  CONFIGS = [("rga4d", 4, false), ("cga5d", 5, true), ("rga3d", 3, false), ("cga4d", 4, true)]
    ## List algebras driven, typed ones first: name, dimensions, conformal.
  SWEEP = 2..6  ## Span dimensions swept, rigid metric, general measurands only.
  USAGE = "Usage: nim r tools/build.nim <verb> [arguments]; this file runs through it alone.\n"
    ## Spell text printed where verb is unknown here; dispatcher's own usage names every verb.
  CHECKOUT = "dependencies" / "replications.mraxilus.gitlab.com"
    ## Locate Atlas checkout of library's repository.
  DIRECTORY_LIBRARY = "lengyel/projective_geometric_algebra_illuminated"
    ## Locate library's directory inside its repository, as git names trees.
  LIBRARY = CHECKOUT / DIRECTORY_LIBRARY  ## Locate library at pin, as `nim.cfg` names it.
  DIRECTORY_CHANGES = "changes"  ## Locate changes, one Markdown file each (`changes.nim`).
  DIRECTORY_PROPOSALS = "proposals"
    ## Locate proposal explorations, one directory each (`proposals.nim`).
  DIRECTORY_EVALUATIONS = "evaluations"
    ## Locate evaluation documents, one per change or proposal, committed.
  PATH_NOTES = "marginalia" / "notes.md"  ## Locate notes on library source (`notes.nim`).
  PATH_SHELL = "pages" / "shell.html"  ## Locate shell every page is assembled in.
  PATH_MAP = "pages" / "derivation-map.svg"
    ## Locate library map of Progress page, laid out by hand; its boxes name what they stand
    ##   for (`completion.nim`).
  PATH_ROUTES = DIRECTORY_PROPOSALS / "01-cayley-derivation" / "change.md"
    ## Locate change of P01, whose suite builds each route that map draws dashed
    ##   (`completion.nim`).
  PATH_PUBLICATIONS = "pages" / "published.json"
    ## Locate publications: page name to URL and digest at its last publish.
  PATH_README = "README.md"  ## Locate file that must name every published URL.
  PATH_KOCH = ".." / ".." / ".." / "koch.nim"  ## Locate repository driver, asked for font faces.
  PATH_HARNESS = "tools" / "drive" / "main.ts"  ## Locate harness source, where its finding points.
  ENTRY_HARNESS = BUILD / "drive" / "main.js"
    ## Locate harness as dispatcher's `types` emits it, run by node.
  BUILD_HOSTED = BUILD / "hosted"
    ## Name directory each page lands in as it goes up, for harness to render.
  BUILD_WORDED = BUILD / "worded"
    ## Name directory each page in false language lands in, as it goes up, for harness to render.
  PATH_WORDED = BUILD / "worded.json"
    ## Locate findings of words that no table holds, as build in false language writes them.
  PATH_SPILLED = BUILD / "spilled.json"
    ## Locate messages harness found outside their box in false language, page by page, as data
    ##   (`render.nim`).
  VARIABLE_CHROMIUM = "PGA_CHROMIUM"
    ## Name environment variable that names Chromium; twin of one in `tools/build.nim`.
  PATH_VERBS = "tools" / "verbs.nim"  ## Locate this program, which `drive` builds again there.
  FLAGS_VERBS = ["--hints:off", "--stackTrace:off"]
    ## List flags of each build of this program.
    ##   Twin of `FLAGS_VERBS` in `tools/build.nim`, which imports `std/` alone and gives reason.
  FLAGS_WORDED = ["-d:pga_benchmark.words_long", "--nimcache:build/cache_worded"]
    ## List flags of build whose pages show false language (`words.nim`), with cache of its own.
    ##   Twin of `FLAGS_WORDED` in `tools/build.nim`, which imports `std/` alone.
  PATH_CROWDED = BUILD / "crowded.json"
    ## Locate pairs of blocks of card harness found too close, page by page, as data (`render.nim`).
  PATH_CLIPPED = BUILD / "clipped.json"
    ## Locate boxes of layers harness found clipping what they hold, page by page, as data
    ##   (`render.nim`).
  PATH_PICKED = BUILD / "picked.json"
    ## Locate cards of layers harness found faulty when it clicked them, page by page, as data.
    ##   Card scrolls page, or draws what is not its own (`render.nim`).
  PATH_WALKED = BUILD / "walked.json"
    ## Locate taps on library map and its walker harness found faulty, page by page, as data.
    ##   Tap leaves its box out of view, or rings other box (`render.nim`).
  PATH_SEARCHED = BUILD / "searched.json"
    ## Locate texts typed in search box whose rows are not those that hold their words, page by
    ##   page, as data (`render.nim`).
  BUILD_FONT_FACES = BUILD / "font-faces"
    ## Name directory `koch drive` writes its control page into.
    ##   `koch drive` resolves what harness writes there too.
    ##   Twin of `DIRECTORY_FONT_FACES` in `curator/overseer/src/font_stacks.nim`, as are names of
    ##     both files below.
  PATH_CONTROL_FONT_FACES = BUILD_FONT_FACES / "control.html"
    ## Locate control page of font faces `koch drive` writes before `drive`; absent outside it.
  PATH_WRITTEN = BUILD_FONT_FACES / "written.json"
    ## Locate what harness read of each page, in shape `koch drive` resolves.
  PATH_CONTROL = "tests" / "fixtures" / "control_render.json"
    ## Locate fixture control page of layout is built from; under `tests/`, as `render.nim`
    ##   says why.
  RATIO_SHOWN = TOLERANCE
    ## Bound ratio of two times that `batches` prints by name, above it or below its inverse.
    ##   Follows factor that opens gap on time, so notice names shift that alone would open one.
  RUNS_BENCH = 5
    ## Count timed runs of each algebra's bench and batches, and of each swept dimension.
    ##   Runs alternate algebras, so drift lands on all alike.
    ##   Odd, so median of bench and of sweep is one run. With two runs slowed, it is still one
    ##     that was not. Batches take least of five instead (`guard.nim`).
  LINES_SHOWN = 40
    ## Count lines of one function this driver prints before naming file rest sits in.
    ##   About one screen of terminal, for C and again for machine code. Set by eye (intended).
  WIDTH_SHOWN = 150
    ## Count characters of one line this driver prints before cutting it.
    ##   Names of C run long, so cut line still shows operation and its operands (intended).



#[ Processes ]#

proc runStatus(command: string, arguments: openArray[string]): int =
  ## Run command with arguments from project directory; exit code.
  ##   Twin of `runStatus` in `tools/build.nim`, which imports `std/` alone and so shares none.
  let process = startProcess(command, args = arguments, options = {poUsePath, poParentStreams})
  result = process.waitForExit
  process.close


proc run(command: string, arguments: openArray[string]) =
  ## Run command with arguments from project directory; raise on non-zero exit.
  let code = runStatus(command, arguments)
  if code != 0:
    raise newException(OSError, command & " failed; got exit `" & $code & "`.")


proc commitNim(): string =
  ## Read commit of compiler on PATH from its version text; `unmeasured` where absent.
  for line in execProcess("nim", args = ["-v"], options = {poUsePath}).splitLines:
    if line.startsWith("git hash: "): return line["git hash: ".len .. ^1].strip
  "unmeasured"


proc commitPga(): string =
  ## Read library commit from lock; `unmeasured` where lock names none.
  let commit = parseJson(readFile(PATH_LOCK)).commitLocked(CHECKOUT.lastPathPart)
  if commit.len > 0: commit else: "unmeasured"


func defines(dimensions: int; is_conformal: bool; nim, pga: string): seq[string] =
  ## Spell defines selecting algebra and naming build for its documents.
  @[
    "-d:pga.dimensions=" & $dimensions,
    "-d:pga.is_conformal=" & $is_conformal,
    "-d:pga_benchmark.commit_nim=" & nim,
    "-d:pga_benchmark.commit_pga=" & pga,
    "-d:pga_benchmark.flags=" & FLAGS,
  ]


proc compile(
  entry, binary, cache: string;
  dimensions: int;
  is_conformal: bool;
  nim, pga: string;
  extra: openArray[string] = [];
) =
  ## Compile entry for algebra into binary with its own cache.
  run(
    "nim",
    @["c", "--hints:off", FLAGS, "--nimcache:" & cache, "-o:" & binary] &
    defines(dimensions, is_conformal, nim, pga) & @extra & @[entry],
  )


proc readDocument(path: string): JsonNode =
  ## Read JSON document at path.
  parseJson(readFile(path))


proc firstLine(command: string): string =
  ## Run command line, and read first line it prints; raise on non-zero exit.
  let (text, code) = execCmdEx(command)
  if code != 0:
    raise newException(OSError, command & " failed; got exit `" & $code & "`.")
  text.splitLines[0].strip



#[ Commands ]#

proc documentMachine(
  name: string; dimensions: int; is_conformal: bool; nim, pga: string; measurands: JsonNode
): JsonNode =
  ## Open machine document of build on this host, whose header names every tool that counts.
  var taken = takenNow()
  taken["nim"] = %nim
  taken["pga"] = %pga
  taken["flags"] = %FLAGS
  taken["flags_machine"] = %FLAGS_MACHINE
  taken["compiler_c"] = %firstLine("gcc --version")
  taken["tracer"] = %(firstLine("valgrind --version") & " " & TRACER.join(" "))
  result = document(
    "machine",
    nodeAlgebra(name, dimensions, is_conformal, 8 shl dimensions),
    taken,
  )
  result["measurands"] = measurands


proc countMachine(name: string; dimensions: int; is_conformal: bool; nim, pga: string) =
  ## Compile machine entry for algebra, and trace it under valgrind.
  ##   Count each wrapper's work into `build/machine_<algebra>.json` (`trace.nim`).
  let
    binary = BUILD / "machine_" & name
    entries = binary & ".tsv"
    log = BUILD / "trace_" & name & ".txt"
  removeDir BUILD / "cache_machine_" & name
  compile(
    ENTRY_MACHINE,
    binary,
    BUILD / "cache_machine_" & name,
    dimensions,
    is_conformal,
    nim,
    pga,
    FLAGS_MACHINE,
  )
  run("valgrind", @TRACER & @["--log-file=" & log, binary, entries])
  let (symbols, code) = execCmdEx("nm -S " & quoteShell(binary))
  if code != 0: raise newException(OSError, "nm failed; got exit `" & $code & "`.")
  var tally = initTally(parseEntries(readFile(entries)), parseSymbols(symbols))
  for line in lines(log): tally.read(line)
  var measurands = newJObject()
  for (id, work) in tally.works: measurands[id] = nodeWork(work)
  let measured = documentMachine(name, dimensions, is_conformal, nim, pga, measurands)
  writeKept(BUILD / "machine_" & name & ".json", pretty(measured) & "\n")
  echo "Counted ", measurands.len, " wrappers into ", BUILD / "machine_" & name & ".json"


proc inspect() =
  ## Compile bench entry per algebra to C only, then read its cache into document.
  ##   Count machine's work of every measurand beside it.
  let
    nim = commitNim()
    pga = commitPga()
  createDir BUILD
  for (name, dimensions, is_conformal) in CONFIGS:
    let cache = BUILD / "cache_" & name
    removeDir cache
    compile(
      ENTRY_BENCH,
      BUILD / "bench_" & name,
      cache,
      dimensions,
      is_conformal,
      nim,
      pga,
      ["--compileOnly"],
    )
    let inspector = BUILD / "inspect_" & name
    compile(
      ENTRY_INSPECT,
      inspector,
      BUILD / "cache_inspect_" & name,
      dimensions,
      is_conformal,
      nim,
      pga,
    )
    run(inspector, [cache, BUILD / "static_" & name & ".json", nim, pga, FLAGS])
    countMachine(name, dimensions, is_conformal, nim, pga)


proc mergeAllocations(plain, instrumented: JsonNode): JsonNode =
  ## Take timings from plain run and allocation counts from instrumented one.
  result = plain
  result["taken"]["is_allocation_measured"] = instrumented{"taken", "is_allocation_measured"}
  for id, measurand in instrumented{"measurands"}.pairs:
    for implementation in IMPLEMENTATIONS:
      let measurement = measurand{implementation}
      if measurement.isNil or measurement.kind != JObject: continue
      if not result["measurands"].hasKey(id): continue
      let target = result["measurands"][id]{implementation}
      if target.isNil or target.kind != JObject: continue
      target["allocations"] = measurement{"allocations"}


proc bench() =
  ## Compile bench per algebra, plain for timings and instrumented for allocations.
  ##   Run plain ones in turn, algebra after algebra, `RUNS_BENCH` times.
  ##     Machine drift then lands on every algebra alike.
  ##   Record combined measurements into `baseline/`.
  let
    nim = commitNim()
    pga = commitPga()
  createDir BUILD
  createDir BASELINE
  for (name, dimensions, is_conformal) in CONFIGS:
    removeDir BUILD / "cache_" & name
    removeDir BUILD / "cache_alloc_" & name
    compile(
      ENTRY_BENCH,
      BUILD / "bench_" & name,
      BUILD / "cache_" & name,
      dimensions,
      is_conformal,
      nim,
      pga,
    )
    compile(
      ENTRY_BENCH,
      BUILD / "bench_alloc_" & name,
      BUILD / "cache_alloc_" & name,
      dimensions,
      is_conformal,
      nim,
      pga,
      ["-d:nimAllocStats"],
    )
  var runs: Table[string, seq[JsonNode]]
  for index in 1..RUNS_BENCH:
    for (name, _, _) in CONFIGS:
      let output = BUILD / "bench_" & name & "_" & $index & ".json"
      run(BUILD / "bench_" & name, [output])
      runs.mgetOrPut(name, @[]).add readDocument(output)
  for (name, _, _) in CONFIGS:
    let instrumented = BUILD / "bench_alloc_" & name
    run(instrumented, [instrumented & ".json"])
    let
      measurements = mergeAllocations(combineRuns(runs[name]), readDocument(instrumented & ".json"))
      recorded = BASELINE / "runtime_" & name & ".json"
    measurements["digest_c"] = %*{
      "plain": digestCache(BUILD / "cache_" & name, pga),
      "alloc": digestCache(BUILD / "cache_alloc_" & name, pga),
    }
    writeKept(recorded, pretty(measurements) & "\n")
    echo "Recorded ", recorded


proc baseline() =
  ## Inspect, then record every algebra's counts, static and machine, as its baselines.
  inspect()
  createDir BASELINE
  for (name, _, _) in CONFIGS:
    for kind in ["static", "machine"]:
      let recorded = BASELINE / kind & "_" & name & ".json"
      writeKept(recorded, readFile(BUILD / kind & "_" & name & ".json"))
      echo "Recorded ", recorded


proc guarded(): seq[Finding] =
  ## Compare last inspect of every algebra against its baselines, static and machine; print
  ##   improvements. Machine findings name static count of same inspect beside them.
  for (name, _, _) in CONFIGS:
    let
      fresh_static = BUILD / "static_" & name & ".json"
      statics = if fileExists(fresh_static): readDocument(fresh_static) else: newJNull()
    for kind in ["static", "machine"]:
      let
        path = BASELINE / kind & "_" & name & ".json"
        fresh = BUILD / kind & "_" & name & ".json"
      if not fileExists(path):
        result.add Finding(path: path, message: "No baseline recorded; run `baseline`.")
        continue
      if not fileExists(fresh):
        result.add Finding(path: path, message: "No inspect output to compare; run `inspect`.")
        continue
      let verdict =
        if kind == "static": compare(readDocument(path), statics, path)
        else: compareMachine(readDocument(path), readDocument(fresh), statics, path)
      for line in verdict.improvements: echo "notice: ", line
      result.add verdict.findings


proc report(findings: seq[Finding]) =
  ## Print findings and count, and fail where any.
  for f in findings: echo f.render
  echo $findings.len & " finding(s)."
  if findings.len > 0: quit 1


proc guard() =
  ## Compare and report.
  report(guarded())


proc algebras(): seq[Algebra] =
  ## Read every algebra's committed documents, in driven order; bench nil where absent.
  for (name, _, _) in CONFIGS:
    let path = BASELINE / "static_" & name & ".json"
    if not fileExists(path): continue
    var a = Algebra(name: name, measurements_static: readDocument(path))
    let path_runtime = BASELINE / "runtime_" & name & ".json"
    if fileExists(path_runtime): a.measurements_runtime = readDocument(path_runtime)
    result.add a


proc generated(): (string, string) =
  ## Generate list and docket text from committed documents.
  let
    ids =
      if fileExists(PATH_DOCKET): toDocket(readDocument(PATH_DOCKET)) else: toDocket(nil)
    (text, grown) = generate(algebras(), ids)
  (text, pretty(grown.toJson) & "\n")


proc gaps() =
  ## Regenerate gaps: their list, and docket that numbers each of them.
  let (text, ids) = generated()
  createDir BASELINE
  writeKept(PATH_GAPS, text)
  writeKept(PATH_DOCKET, ids)
  echo "Wrote ", PATH_GAPS, " and ", PATH_DOCKET



#[ Changes And Proposals ]#

proc readChanges(findings: var seq[Finding]): seq[(string, Change)] =
  ## Read every change file, in name order; malformed ones add findings.
  var paths = walkFiles(DIRECTORY_CHANGES / "*.md").toSeq
  paths.sort
  for path in paths:
    let (change, why) = parseChange(path, readFile(path))
    findings.add why
    result.add (path.splitFile.name, change)


proc readProposals(findings: var seq[Finding]): seq[Proposal] =
  ## Read every proposal directory, in number order.
  ##   Malformed ones, numbers taken twice or skipped, and figures naming no file add findings.
  var directories: seq[string]
  for kind, path in walkDir(DIRECTORY_PROPOSALS):
    if kind == pcDir: directories.add path
  directories.sort
  for directory in directories:
    let
      argument = directory / "proposal.md"
      change = directory / "change.md"
      change_nimony = directory / "change_nimony.md"
      claims = directory / "claims.json"
    var parsed: JsonNode = nil
    if fileExists(claims):
      try: parsed = parseJson(readFile(claims))
      except JsonParsingError: parsed = nil
    let (proposal, why) = parseProposal(
      if fileExists(argument): readFile(argument) else: "",
      if fileExists(change): readFile(change) else: "",
      parsed,
      directory,
      if fileExists(change_nimony): readFile(change_nimony) else: "",
    )
    findings.add why
    for node in proposal.body:
      let figure = node.figure(proposal.directory)
      if figure.isSome and not fileExists(figure.get.path):
        findings.add Finding(
          path: argument,
          line: figure.get.line,
          message: "Figure names no file; got `" & figure.get.path & "`.",
        )
    result.add proposal
  findings.add checkNumbers(result)


proc candidates(
  changes: seq[(string, Change)], proposals: seq[Proposal], findings: var seq[Finding]
): seq[Candidate] =
  ## Build one evaluation candidate per change and per proposed proposal.
  ##   Proposal carries changes of what it builds on first, less any library already implements.
  ##   Candidate's programs are program texts, its bases' first, so digest moves when one does.
  ##     Program may import program of base.
  ##   Frozen proposal shapes none: library holds or dropped its edits, so they no longer apply.
  ##   One for Nimony shapes one that evaluation leaves out, so its edits still hold to pin.
  ##     So do edits to port that proposal carries beside those at pin, over port and its bases.
  for (name, change) in changes:
    result.add Candidate(
      name: name,
      path: DIRECTORY_CHANGES / name & ".md",
      changes: @[change],
      claims: newJArray(),
    )
  for proposal in proposals:
    let directory = proposal.directory
    if changes.anyIt(it[0] == proposal.name):
      findings.add Finding(
        path: directory,
        message: "Proposal shares name with change; got `" & proposal.name & "`.",
      )
    if proposal.isFrozen: continue
    let (dependencies, why) = dependencies(proposals, proposal)
    findings.add why
    var programs: seq[string]
    for path in programs(dependencies):
      if fileExists(path): programs.add readFile(path)
    for path in programs(proposal):
      if fileExists(path): programs.add readFile(path)
      else: findings.add Finding(
        path: directory,
        message: "Claim runs no such program; got `" & path & "`.",
      )
    result.add Candidate(
      name: proposal.name,
      path: directory,
      changes: dependencies.mapIt(it.change) & @[proposal.change],
      programs: programs,
      claims: proposal.claims,
      is_apart: proposal.isTestedApart,
    )
    if proposal.change_nimony.edits.len == 0: continue
    let (below, why_nimony) = changesNimony(proposals, proposal)
    findings.add why_nimony
    result.add Candidate(
      name: proposal.name & "-nimony",
      path: directory / "change_nimony.md",
      changes: below & @[proposal.change_nimony],
      claims: newJArray(),
      is_apart: true,
    )


proc readEvaluations(): Table[string, JsonNode] =
  ## Read every committed evaluation, keyed by name.
  for path in walkFiles(DIRECTORY_EVALUATIONS / "*.json"):
    result[path.splitFile.name] = readDocument(path)



#[ Library Head ]#

proc git(arguments: openArray[string]): (string, int) =
  ## Run git in library checkout with arguments; output and exit code.
  execCmdEx("git -C " & quoteShell(CHECKOUT) & " " & arguments.mapIt(quoteShell(it)).join(" "))


proc headChecked(pin: string): seq[Finding] =
  ## Hold pin to library head: library directory's tree at pin equals its tree at head.

  proc headLibrary(pin: string): (string, string, string) =
    ## Read tree of library directory at pin, and head commit of library repository with tree.
    ##   Empty where git cannot read one.
    ##   Fetches only when head is not pin.
    let
      (output_pin, code_pin) = git(["rev-parse", pin & ":" & DIRECTORY_LIBRARY])
      tree_pin = if code_pin == 0: output_pin.strip.splitLines[^1] else: ""
      (remote, code_remote) = git(["ls-remote", "origin", "HEAD"])
    if code_remote != 0: return (tree_pin, "", "")
    var commit_head = ""
    for line in remote.splitLines:
      if line.endsWith("\tHEAD"): commit_head = line.split('\t')[0]
    if commit_head.len == 0: return (tree_pin, "", "")
    if commit_head == pin: return (tree_pin, commit_head, tree_pin)
    let (_, code_fetch) = git(["fetch", "--quiet", "origin", "HEAD"])
    if code_fetch != 0: return (tree_pin, commit_head, "")
    let (output_head, code_head) = git(["rev-parse", "FETCH_HEAD:" & DIRECTORY_LIBRARY])
    (tree_pin, commit_head, if code_head == 0: output_head.strip.splitLines[^1] else: "")

  let (tree_pin, commit_head, tree_head) = headLibrary(pin)
  checkHead(pin, tree_pin, commit_head, tree_head, PATH_LOCK)


proc checkoutChecked(): seq[Finding] =
  ## Hold checkout to pin: no local edit under library directory.
  let (edited, code) = git(["status", "--porcelain", "--", DIRECTORY_LIBRARY])
  if code != 0 or edited.strip.len > 0:
    result.add Finding(
      path: LIBRARY,
      message: "Library checkout differs from pin; restore it with `git -C " & CHECKOUT &
          " checkout -- .`; got `" & edited.strip.splitLines[0] & "`.",
    )



#[ Pages ]#

proc fontFacesFromStore(): Table[string, DataUrl] =
  ## Ask `koch fetch-assets` for each font face shell draws with, and encode each for every page.
  ##   Store checks digest. Count of paths is asserted, since verb prints nothing for font face
  ##   it could not serve. Short list would pair wrong bytes with right name.
  let (written, code) = execCmdEx(
    "nim r --hints:off --warnings:off " & quoteShell(PATH_KOCH) & " fetch-assets " &
    FONT_FACES.quoteShellCommand,
  )
  if code != 0:
    raise newException(
      OSError,
      "`koch fetch-assets` would not serve every font face; got exit `" & $code & "`.",
    )
  var paths: seq[string]
  for line in written.strip.splitLines:
    if line.strip.len > 0 and fileExists(line.strip): paths.add line.strip
  if paths.len != FONT_FACES.len:
    raise newException(
      OSError,
      "`koch fetch-assets` named " & $paths.len & " paths for " & $FONT_FACES.len & " font faces.",
    )
  for index, font_face in FONT_FACES:
    result[font_face] = readFile(paths[index]).toDataUrl(font_face)


proc publications(): JsonNode =
  ## Read publication of every published page; empty where none.
  if fileExists(PATH_PUBLICATIONS): readDocument(PATH_PUBLICATIONS) else: newJObject()


proc compileScript(entry: string): string =
  ## Compile page script from Nim to JavaScript under `FLAGS`, and read it.
  ##   Script lands inside `<script>`, so text closing that element would break page.
  ##   Each language compiles in directory of its own, since `drive` builds both at once.
  let
    directory = when IS_LONG: BUILD_WORDED else: BUILD
    name = entry.splitFile.name
    output = directory / name & ".js"
  createDir directory
  var arguments = @["js", "--hints:off", FLAGS, "--out:" & output,
      "--nimcache:" & directory / "cache_" & name]
  when IS_LONG: arguments.add FLAGS_WORDED[0]
  run("nim", arguments & @[entry])
  result = readFile(output)
  if "</script" in result.toLowerAscii:
    raise newException(ValueError, "Script closes its element; got `" & output & "`.")


proc pagesBuilt(font_faces: Table[string, DataUrl]): OrderedTable[string, string] =
  ## Build every page from committed files.
  ##   Pages are home, Progress, Performance, Proposals, then one per proposal.
  ##   Each page opens with bar of its path and every view (`htmlBar`).
  var ignored: seq[Finding]
  let
    pin = commitPga()
    published = publications()
    text_shell = readFile(PATH_SHELL)
    changes = readChanges(ignored)
    proposals = readProposals(ignored)
    evaluations = readEvaluations()
    files = readLibrary(LIBRARY)
    (notes, _) = parseNotes(PATH_NOTES, readFile(PATH_NOTES))
    svg = svgWorded(readFile(PATH_MAP))
    ids = readDocument(PATH_DOCKET)
    rows = rows(readFile(PATH_README))
  var
    sheets: seq[Sheet]
    baselines: Table[string, JsonNode]
    overlays: seq[Overlay]
    documents: seq[JsonNode]
    urls: Table[string, string]
  for name, entry in published.pairs: urls[name] = entry{"url"}.getStr

  func rowProposal(proposal: Proposal): Row =
    ## Give row of proposal; one with no row yet takes what its own record says.
    result = rows.row(urls.getOrDefault(proposal.name))
    if result.title.len == 0:
      result = Row(
        title: proposal.citation & " " & proposal.name.replace('-', ' ').capitalizeAscii,
        state: WORDS_STATUS[ord(proposal.status)],
        shows: proposal.title,
      )

  for (name, dimensions, is_conformal) in CONFIGS:
    let path = BASELINE / "static_" & name & ".json"
    if not fileExists(path): continue
    baselines[name] = readDocument(path)
    sheets.add Sheet(
      name: name,
      title: textAlgebra(is_conformal, dimensions),
      dimensions: dimensions,
      measurements_static: baselines[name],
      measurements_runtime: readDocument(BASELINE / "runtime_" & name & ".json"),
    )
  for _, document in evaluations.pairs: documents.add document
  let
    spread = spread(documents, baselines)
    library = toLibrary(files, toSeq(baselines.values))
  for proposal in proposals:
    if proposal.isFrozen or proposal.name notin evaluations: continue
    var overlay = Overlay(
      name: proposal.name,
      title: proposal.citation & ": " & proposal.title,
      url: urls.getOrDefault(proposal.name),
    )
    for algebra, measured in evaluations[proposal.name]{"algebras"}.pairs:
      overlay.functions[algebra] = measured{"functions"}
    overlays.add overlay
  var changes_evaluated: seq[ChangeEvaluated]
  for (name, change) in changes:
    changes_evaluated.add ChangeEvaluated(
      name: name,
      change: change,
      evaluation: evaluations.getOrDefault(name),
    )
  var figures: Table[string, string]
  for proposal in proposals:
    for node in proposal.body:
      let figure = node.figure(proposal.directory)
      if figure.isSome and fileExists(figure.get.path):
        figures[figure.get.path] = readFile(figure.get.path)
  var drawings: Table[string, string]
  for row in rows:
    if row.picture.len > 0 and fileExists(row.picture):
      drawings[row.picture] = readFile(row.picture)

  func card(row: Row, figure = "", measure = ""): Card =
    ## Build card of home from row of page, with headline figure where page is view.
    Card(
      row: row, drawing: drawings.getOrDefault(row.picture), figure: figure, measure: measure
    )

  let
    boxes = boxes(svg).filterIt(not it.is_input)
    (at_bound, bounded) = if sheets.len > 0: countAtBound(sheets[0], ids) else: (0, 0)
    views = [
      card(
        rows.row(urls.getOrDefault("progress")),
        figure =
          grouped(boxes.countIt(it.state(library) == StateBox.Tabled)) & "/" & grouped(boxes.len),
        measure = words(Message.CardProgressMeasure),
      ),
      card(
        rows.row(urls.getOrDefault("docket")),
        figure = grouped(at_bound) & "/" & grouped(bounded),
        measure = textBoundedAt(if sheets.len > 0: sheets[0].title else: ""),
      ),
      card(
        rows.row(urls.getOrDefault("proposals")),
        figure =
          grouped(proposals.countIt(not it.isFrozen)) & "/" & grouped(proposals.len),
        measure = words(Message.CardProposalsMeasure),
      ),
    ]
  result["home"] = assemble(
    text_shell,
    titlePath(),
    htmlBar(urls, "home") & bodyHome(
      card(rows.row(urls.getOrDefault("home"))),
      views,
      proposals.mapIt(card(rowProposal(it))),
      pin,
    ),
    font_faces,
  )
  result["progress"] = assemble(
    text_shell,
    titlePath(words(Message.ViewProgress)),
    htmlBar(urls, "progress") &
        bodyCompletion(
          svgLineages(svg),
          library,
          pin,
          urls.getOrDefault("cayley-derivation"),
          compileScript(ENTRY_WALKER),
        ),
    font_faces,
  )
  result["docket"] = assemble(
    text_shell,
    titlePath(words(Message.ViewPerformance)),
    htmlBar(urls, "docket") & bodyDocket(
      sheets,
      ids,
      overlays,
      pin,
      compileScript(ENTRY_FIND),
    ),
    font_faces,
  )
  result["proposals"] = assemble(
    text_shell,
    titlePath(words(Message.ViewProposals)),
    htmlBar(urls, "proposals") & bodyListing(
      proposals,
      changes_evaluated.len,
      notes.items.len,
      htmlListing(proposals, evaluations, files, figures, baselines, spread, urls, pin),
      htmlMarginalia(changes_evaluated, notes, files, baselines, spread),
      pin,
    ),
    font_faces,
  )
  for proposal in proposals:
    result[proposal.name] = assemble(
      text_shell,
      titlePath(toData(rowProposal(proposal).title)),
      htmlBar(urls, "proposals", is_view = false) & bodyProposal(
        proposal,
        proposals,
        evaluations.getOrDefault(proposal.name),
        files,
        figures,
        baselines,
        spread,
        urls,
        pin,
        "",
      ),
      font_faces,
    )


proc pages() =
  ## Build every page into `build/`, and print each with its digest.
  createDir BUILD
  for name, page in pagesBuilt(fontFacesFromStore()).pairs:
    writeFile(BUILD / name & ".html", page)
    echo "Built ", BUILD / name & ".html", "  ", digestPage(page), "  ", page.len div 1024,
      " KiB"


proc worded() =
  ## Build every page in false language, and name each word that no table holds.
  ##   Runs in build under `FLAGS_WORDED`, which dispatcher and `drive` give it. Pages stay for
  ##     harness to render, and findings for `drive` to read.
  when IS_LONG:
    createDir BUILD_WORDED
    var
      findings: seq[Finding]
      written = newJArray()
    for name, page in pagesBuilt(fontFacesFromStore()).pairs:
      let path = BUILD_WORDED / name & ".worded.html"
      writeFile(path, hosted(page))
      findings.add checkWorded(page, path)
    for finding in findings: written.add %*{"path": finding.path, "message": finding.message}
    writeFile(PATH_WORDED, pretty(written) & "\n")
    echo "Built every page in false language into ", BUILD_WORDED
    report(findings)
  else: raise newException(
    ValueError,
    "Verb `worded` runs in build under `" & FLAGS_WORDED[0] & "`; got build without it.",
  )


proc startWorded(): Process =
  ## Start build of every page in false language, beside everything else `drive` does.
  ##   Compiler takes flag of its own and cache of its own, so neither build reads other's.
  removeFile PATH_WORDED
  startProcess(
    "nim",
    args = @["r"] & @FLAGS_VERBS & @FLAGS_WORDED & @[PATH_VERBS, "worded"],
    options = {poUsePath, poParentStreams},
  )


proc wordedChecked(process: Process): seq[Finding] =
  ## Wait for build in false language, and read words it found that no table holds.
  let code = process.waitForExit
  if not fileExists(PATH_WORDED):
    return @[Finding(
      path: PATH_VERBS,
      message: "Build in false language failed, as it printed above; got exit `" & $code & "`.",
    )]
  for entry in readDocument(PATH_WORDED).getElems:
    result.add Finding(path: entry{"path"}.getStr, message: entry{"message"}.getStr)


proc renderedChecked(
  built: OrderedTable[string, string], font_faces: Table[string, DataUrl]
): seq[Finding] =
  ## Render every built page and control pages as they go up.
  ##   Write what each page draws for `koch drive` to judge.
  ##   Judge where blocks of card touch, and where box of layers clips (`render.nim`).
  ##   Judge where click on card of layers scrolls page, or draws what is not its own.
  ##   Judge where tap on library map or its walker leaves its box out of view, or rings other.
  ##   Judge where search box shows rows that lack words typed, or hides rows that hold them.
  ##   Judge where message of page in false language leaves its box.
  ##   Hold each control to cards, boxes, rows and messages it expects.
  ##   Harness and browser are dispatcher's to ready, before `drive` reaches here.

  # Write each page as it goes up, and control page of layout in same skeleton.
  let
    control = readDocument(PATH_CONTROL)
    (cards, boxes, picks, walks) = (cards(control), boxes(control), picks(control), walks(control))
    (rows, messages) = (rows(control), messages(control))
    text_shell = readFile(PATH_SHELL)
    widths = widthsNarrowest(text_shell)
  createDir BUILD_HOSTED
  var paths: seq[string]
  for name, page in built.pairs:
    let path = BUILD_HOSTED / name & ".html"
    writeKept(path, hosted(page))
    paths.add path
  var paths_worded: seq[string]
  for name in built.keys: paths_worded.add BUILD_WORDED / name & ".worded.html"
  paths_worded.add BUILD_WORDED / CONTROL_WORDED & ".html"
  writeFile(
    paths_worded[^1],
    hosted(assemble(text_shell, "Words Control", bodyWorded(messages), font_faces)),
  )
  let path_control = BUILD_HOSTED / CONTROL & ".html"
  writeFile(
    path_control,
    hosted(assemble(
      text_shell,
      "Render Control",
      bodyControl(
        cards, boxes, picks, walks, htmlWalker(compileScript(ENTRY_WALKER)), rows,
        compileScript(ENTRY_FIND),
      ),
      font_faces,
    )),
  )

  # Read control page of font faces where `koch drive` wrote one, and say where none stands.
  let control_font_faces =
    if fileExists(PATH_CONTROL_FONT_FACES): some(PATH_CONTROL_FONT_FACES) else: none(string)
  if control_font_faces.isNone:
    echo "No control page at ", PATH_CONTROL_FONT_FACES, ", which `koch drive` writes; ",
      PATH_WRITTEN, " holds pages alone."

  # Render, then judge each file but written one, which `koch drive` judges after.
  const paths_read = [PATH_WRITTEN, PATH_CROWDED, PATH_CLIPPED, PATH_PICKED, PATH_WALKED,
    PATH_SEARCHED, PATH_SPILLED]
  for path in paths_read: removeFile path
  let
    arguments = argumentsHarness(
      PATH_WRITTEN, PATH_CROWDED, PATH_CLIPPED, PATH_PICKED, PATH_WALKED, PATH_SEARCHED,
      PATH_SPILLED, path_control, widths, paths, paths_worded, control_font_faces,
    )
    code = runStatus("node", @[ENTRY_HARNESS] & arguments)
  if code != 0:
    return @[Finding(
      path: PATH_HARNESS,
      message: "Render of pages failed, as harness printed above; got exit `" & $code & "`.",
    )]
  checkCrowded(readDocument(PATH_CROWDED), crowdedExpected(cards), CONTROL, BUILD_HOSTED) &
    checkClipped(
      readDocument(PATH_CLIPPED), clippedExpected(boxes), widths, CONTROL, BUILD_HOSTED
    ) &
    checkPicked(
      readDocument(PATH_PICKED), pickedExpected(picks), widthsPicked(widths), CONTROL, BUILD_HOSTED
    ) &
    checkWalked(
      readDocument(PATH_WALKED), walkedExpected(walks), widthsPicked(widths), CONTROL, BUILD_HOSTED
    ) &
    checkSearched(readDocument(PATH_SEARCHED), searchedExpected(rows), CONTROL, BUILD_HOSTED) &
    checkSpilled(
      readDocument(PATH_SPILLED), spilledExpected(messages), widths, CONTROL_WORDED, BUILD_WORDED
    ) &
    checkWritten(readDocument(PATH_WRITTEN), toSeq(built.keys), BUILD_HOSTED, PATH_WRITTEN)


proc chromium(): string =
  ## Give path of Chromium that pages are counted in: one that variable names, or Playwright's own.
  result = getEnv(VARIABLE_CHROMIUM)
  if result.len == 0:
    result = execProcess(
      "node",
      args = ["--print", "require('@playwright/test').chromium.executablePath()"],
      options = {poUsePath},
    ).strip


proc startActs(built: OrderedTable[string, string], options: openArray[string]): seq[Process] =
  ## Write pages that are counted, and start program once for each, beside everything else.
  ##   Program is built once: suite that holds counts, or command that writes them.
  ##     `options` open its command line, and `$1` in each stands for name of page.
  createDir BUILD_HOSTED
  for name in PAGES_COUNTED: writeKept(BUILD_HOSTED / name & ".html", hosted(built[name]))
  for name in PAGES_COUNTED:
    result.add startProcess(
      options[0], args = options[1..^1].mapIt(it.replace("$1", name)), options = {poParentStreams}
    )


proc startGuarded(built: OrderedTable[string, string]): seq[Process] =
  ## Start suite that holds acts of each counted page to counts that `tests/` keeps.
  let program = BUILD / "guard_pages"
  run("nim", ["c", "--hints:off", "--nimcache:" & program & "_cache", "--out:" & program,
    ENTRY_GUARD_PAGES])
  startActs(built, [program, chromium(), BUILD_HOSTED / "$1.html"])


proc actsChecked(processes: openArray[Process]): seq[Finding] =
  ## Wait for suite of each counted page, and name each page whose acts cost other than before.
  for index, process in processes:
    let code = process.waitForExit
    if code != 0:
      result.add Finding(
        path: "tests" / "costs_" & PAGES_COUNTED[index] & ".nim",
        message: "Act of page costs other than its counts, as suite printed above; got exit `" &
            $code & "`.",
      )


proc acts() =
  ## Hold each act of counted pages to its counts, and print each that moved.
  report(actsChecked(startGuarded(pagesBuilt(fontFacesFromStore()))))


proc recount() =
  ## Write counts of each counted page again, by command of tallier.
  let program = BUILD / "recount"
  createDir BUILD
  run("nim", ["c", "--hints:off", "--nimcache:" & program & "_cache", "--out:" & program,
    ENTRY_RECOUNT])
  for process in startActs(pagesBuilt(fontFacesFromStore()), [
    program, "--chromium:" & chromium(), "--page:" & BUILD_HOSTED / "$1.html",
    "tests/probes_$1.nim", "tests/costs_$1.nim",
  ]):
    if process.waitForExit != 0:
      raise newException(OSError, "Counts of each page should be written; one failed, as above.")


proc publishedAt(name, url: string) =
  ## Record page just published: its URL, and digest of page as built now.
  let built = pagesBuilt(fontFacesFromStore())
  if name notin built:
    raise newException(ValueError, "No page named `" & name & "`.")
  var entries = publications()
  entries[name] = %*{"url": url, "digest": digestPage(built[name])}
  writeKept(PATH_PUBLICATIONS, pretty(entries) & "\n")
  echo "Recorded ", name, " at ", url
  for other, page in built.pairs:
    if other != name and entries{other, "digest"}.getStr != digestPage(page):
      echo "notice: ", other, " differs from its publication; publish it and record it too."



#[ Evaluations ]#

proc tried(
  selected: seq[Candidate],
  names_algebra: Table[string, seq[string]],
  taken: JsonNode,
  before: Table[string, JsonNode],
  findings: var seq[Finding],
) =
  ## Try each candidate at pin on algebras named for it, and write each evaluation document.
  ##   Candidate `before` names keeps times of that evaluation, with its stamp moved to pin.
  ##     Every other candidate is timed, stamped `taken`.
  let toolchain = Toolchain(
    library: LIBRARY,
    work: BUILD / "evaluations",
    nim: commitNim(),
    pga: commitPga(),
    flags: FLAGS,
    runs: RUNS_EVALUATION,
    builds: BUILDS_EVALUATION,
  )
  var
    algebras: seq[evaluations.Algebra]
    baselines: Table[string, JsonNode]
    pristine: Table[string, string]
  for (name, dimensions, is_conformal) in CONFIGS:
    if not selected.anyIt(name in names_algebra[it.name]): continue
    let algebra =
      evaluations.Algebra(name: name, dimensions: dimensions, is_conformal: is_conformal)
    algebras.add algebra
    baselines[name] = readDocument(BASELINE / "static_" & name & ".json")
    pristine[name] = binaryPristine(toolchain, algebra)
  let suites_pin = suitesPristine(toolchain, algebras)
  createDir DIRECTORY_EVALUATIONS
  for candidate in selected:
    echo "Trying ", candidate.name
    let
      earlier = before.getOrDefault(candidate.name)
      (document, why) = runEvaluation(
        toolchain,
        candidate,
        algebras.filterIt(it.name in names_algebra[candidate.name]),
        baselines,
        pristine,
        suites_pin,
        if earlier.isNil: taken else: stampMoved(earlier{"taken"}, toolchain.pga),
        earlier,
      )
    removeDir toolchain.work / candidate.name
    if document.isNil:
      findings.add why
      continue
    writeKept(DIRECTORY_EVALUATIONS / candidate.name & ".json", pretty(document) & "\n")
    echo "Recorded ", DIRECTORY_EVALUATIONS / candidate.name & ".json"


proc evaluate(which: string, is_thorough: bool) =
  ## Try one change or proposal at pin, and write each evaluation document.
  ##   `all` tries every one that Nim 2 builds, and `stale` tries those `drive` would name.
  ##   Evaluate rga4d and cga5d, each algebra that last evaluation holds, and all four when
  ##     thorough.
  var findings: seq[Finding]
  let
    changes = readChanges(findings)
    proposals = readProposals(findings)
    candidates = candidates(changes, proposals, findings)
  if findings.len > 0: report(findings)
  let
    pin = commitPga()
    tried_before = readEvaluations()
    stale = candidates.filterIt(
      it.name notin tried_before or checkEvaluation(
        tried_before[it.name], pin, digestEdits(it.changes, it.claims, it.programs), "").len > 0,
    )
    selected = candidates.chosen(stale, which)
  if selected.len == 0 and which == "stale":
    echo "Every evaluation is current."
    return
  if selected.len == 0: raise newException(
    ValueError,
    "No change or proposal that Nim 2 builds has name `" & which & "`.",
  )
  let taken = %*{"date": now().format("yyyy-MM-dd"), "machine": machineNow(), "nim": commitNim(),
    "pga": pin, "flags": FLAGS, "runs": RUNS_EVALUATION, "builds": BUILDS_EVALUATION,
    "clock": CLOCK_TIMES}
  tried(
    selected,
    algebrasEvaluated(selected, is_thorough, tried_before),
    taken,
    initTable[string, JsonNode](),
    findings,
  )
  report(findings)


proc applyTo(name: string) =
  ## Write library with edits of one change or proposal in it, and library with those of its bases.
  ##   Neither is built: reader builds program of `comparison.md` over each by hand.
  var findings: seq[Finding]
  let
    changes = readChanges(findings)
    proposals = readProposals(findings)
    candidates = candidates(changes, proposals, findings).filterIt(it.name == name)
  if findings.len > 0: report(findings)
  if candidates.len == 0:
    raise newException(ValueError, "No change or proposal at pin has name `" & name & "`.")
  let
    candidate = candidates[0]
    written = BUILD / "libraries" / name
  for (edits, directory) in [
    (candidate.changes, written), (candidate.changes[0..^2], written / "base")
  ]:
    let (copy, misfits) = prepareCopy(Toolchain(library: LIBRARY), candidate, edits, directory)
    if misfits.len > 0: report(misfits)
    echo "Wrote ", copy


proc restamp() =
  ## Restamp every timed record to pin where its builds emit C it was timed on (`head.nim`).
  ##   Runtime baselines and sweep compile to C alone. Evaluations are tried again with times
  ##     kept, so every other figure of theirs is taken at pin. Record whose C differs, or
  ##     that names no digest away from pin, is finding. Its verb takes it again.
  ##   Record at pin without digest takes digest of its builds, and keeps every figure.
  ##   Evaluation already at pin with its digests is left alone, so run cut short resumes.
  let
    nim = commitNim()
    pin = commitPga()
  var findings: seq[Finding]

  proc restampTo(path: string, digests: JsonNode, again: string, findings: var seq[Finding]) =
    ## Restamp one record to pin, or find why it cannot move.
    let
      document = readDocument(path)
      why = checkRestamp(
        document{"digest_c"},
        digests,
        document{"taken", "pga"}.getStr,
        pin,
        path,
        again,
      )
    findings.add why
    if why.len > 0: return
    let moved = restamped(document, digests, pin)
    if moved != document:
      writeKept(path, pretty(moved) & "\n")
      echo "Restamped ", path

  proc digestOfBuild(
    name: string, dimensions: int, is_conformal: bool, extra: openArray[string]
  ): JsonNode =
    ## Compile bench entry to C alone in fresh cache; digest of C.
    let cache = BUILD / "cache_carry_" & name
    removeDir cache
    compile(
      ENTRY_BENCH,
      BUILD / "carry_" & name,
      cache,
      dimensions,
      is_conformal,
      nim,
      pin,
      @["--compileOnly"] & @extra,
    )
    %digestCache(cache, pin)

  createDir BUILD
  for (name, dimensions, is_conformal) in CONFIGS:
    let path = BASELINE / "runtime_" & name & ".json"
    if not fileExists(path): continue
    let digests = %*{
      "plain": digestOfBuild(name, dimensions, is_conformal, []),
      "alloc": digestOfBuild("alloc_" & name, dimensions, is_conformal, ["-d:nimAllocStats"]),
    }
    restampTo(path, digests, "run `bench`", findings)
  if fileExists(PATH_SWEEP):
    var digests = newJObject()
    for dimensions in SWEEP:
      digests[$dimensions&"d"] = digestOfBuild(
        "sweep_" & $dimensions & "d",
        dimensions,
        false,
        [],
      )
    restampTo(PATH_SWEEP, digests, "run `sweep`", findings)
  let
    changes = readChanges(findings)
    proposals = readProposals(findings)
    candidates = candidates(changes, proposals, findings)
    before = readEvaluations()
  var names_algebra: Table[string, seq[string]]
  for name, document in before.pairs: names_algebra[name] = document{"algebras"}.keys.toSeq
  tried(
    candidates.filterIt(not it.is_apart and it.name in before and not before[it.name].isRestamped(
      pin,
      digestEdits(it.changes, it.claims, it.programs),
    )),
    names_algebra,
    nil,
    before,
    findings,
  )
  report(findings)


proc pinnedChecked(pin: string, built: OrderedTable[string, string]): seq[Finding] =
  ## Hold everything to pin.
  ##   It holds stamps, evaluations, changes, proposals, notes, library map, pages and publications.
  ##   Pages come built, so `drive` builds them once for digests and render alike.
  for (name, _, _) in CONFIGS:
    for kind in ["static", "machine", "runtime"]:
      let path = BASELINE / kind & "_" & name & ".json"
      if fileExists(path): result.add checkStamp(readDocument(path), pin, path)
  if fileExists(PATH_SWEEP): result.add checkStamp(readDocument(PATH_SWEEP), pin, PATH_SWEEP)
  let
    changes = readChanges(result)
    proposals = readProposals(result)
    candidates = candidates(changes, proposals, result)
    files = readLibrary(LIBRARY)
    evaluations = readEvaluations()
  for candidate in candidates:
    var copy = files
    for change in candidate.changes: result.add applyChange(copy, change, candidate.path)
    let path = DIRECTORY_EVALUATIONS / candidate.name & ".json"
    if candidate.is_apart:
      if candidate.name in evaluations: result.add Finding(
        path: path,
        message: "Evaluation leaves this proposal out, so its file is of older change; delete it.",
      )
      continue
    if candidate.name notin evaluations:
      result.add Finding(
        path: path,
        message: "No evaluation yet; run `evaluate " & candidate.name & "`.",
      )
      continue
    let digest = digestEdits(candidate.changes, candidate.claims, candidate.programs)
    result.add checkEvaluation(evaluations[candidate.name], pin, digest, path)
  for name in evaluations.keys:
    if not candidates.anyIt(it.name == name) and not proposals.anyIt(it.name == name):
      result.add Finding(
        path: DIRECTORY_EVALUATIONS / name & ".json",
        message: "Evaluation names no change or proposal; got `" & name & "`.",
      )
  let (notes, why) = parseNotes(PATH_NOTES, readFile(PATH_NOTES))
  result.add why
  result.add checkAnchors(notes, files, PATH_NOTES)
  var catalogues: seq[JsonNode]
  for (name, _, _) in CONFIGS:
    let path = BASELINE / "static_" & name & ".json"
    if fileExists(path): catalogues.add readDocument(path)
  let
    svg = readFile(PATH_MAP)
    library = toLibrary(files, catalogues)
  result.add checkMap(boxes(svg), library, PATH_MAP)
  result.add checkIds(svg, PATH_MAP)
  result.add checkWrong(svg, library, PATH_MAP)
  result.add checkRoutes(svg, readFile(PATH_ROUTES), PATH_MAP)
  result.add checkHeads(svg, PATH_MAP)
  result.add checkCrossings(svg, PATH_MAP)
  result.add checkEquations(svg, PATH_MAP)
  result.add checkNotation(svg, PATH_MAP)
  var digests: Table[string, string]
  for name, page in built.pairs: digests[name] = digestPage(page)
  let (published, readme) = (publications(), readFile(PATH_README))
  result.add checkPublished(digests, published, readme, PATH_PUBLICATIONS)
  var urls, states: Table[string, string]
  for name, entry in published.pairs: urls[name] = entry{"url"}.getStr
  for proposal in proposals: states[proposal.name] = WORDS_STATUS[ord(proposal.status)]
  result.add checkRows(rows(readme), urls, states, PATH_README)


proc drive() =
  ## Inspect, check against baselines, and hold committed list and docket to regeneration.
  ##   Hold every measurement, evaluation, file, page and checkout to pin; read no head.
  ##   Render every page, and write what each draws and font faces it ships. `koch drive` judges
  ##     that, with control page it writes. Hold each card to its spacing. Hold control of
  ##     layout to cards it expects crowded, so blind read is finding.
  ##   Build every page in false language too, find words no table holds, and hold each longer
  ##     message to its box (XIII.9). That build runs beside rest, once font faces stand in store.
  ##   Hold each act of reader on counted pages to its counts, beside render (VII.14).
  let
    pin = commitPga()
    font_faces = fontFacesFromStore()
    process_worded = startWorded()
  var
    findings: seq[Finding]
    processes_acts: seq[Process]
  try:
    findings.add checkoutChecked()
    inspect()
    findings.add guarded()
    let (text, ids) = generated()
    if not fileExists(PATH_GAPS) or readFile(PATH_GAPS) != text:
      findings.add Finding(
        path: PATH_GAPS, message: "List differs from regeneration; run `gaps`."
      )
    if not fileExists(PATH_DOCKET) or readFile(PATH_DOCKET) != ids:
      findings.add Finding(
        path: PATH_DOCKET,
        message: "Docket differs from regeneration; run `gaps`.",
      )
    let built = pagesBuilt(font_faces)
    findings.add pinnedChecked(pin, built)
    processes_acts = startGuarded(built)
    findings.add wordedChecked(process_worded)
    findings.add renderedChecked(built, font_faces)
    findings.add actsChecked(processes_acts)
  finally:  # Failure above leaves no process running.
    for process in process_worded & processes_acts:
      if process.running: process.terminate
      process.close
  report(findings)


proc sweep() =
  ## Measure time of general measurands at every swept dimension, rigid metric.
  ##   Print medians, and record them in `PATH_SWEEP`, stamped as bench stamps its own.
  ##   Run binaries in turn, dimension after dimension, `RUNS_BENCH` times, as bench runs
  ##     algebras. Keep median of run medians.
  let
    nim = commitNim()
    pga = commitPga()
  createDir BUILD
  var
    runs: Table[int, seq[JsonNode]]
    documents: seq[JsonNode]
    swept = newJObject()
    digests = newJObject()
  for dimensions in SWEEP:
    let name = "sweep_" & $dimensions & "d"
    removeDir BUILD / "cache_" & name
    compile(ENTRY_BENCH, BUILD / name, BUILD / "cache_" & name, dimensions, false, nim, pga)
    digests[$dimensions&"d"] = %digestCache(BUILD / "cache_" & name, pga)
  for index in 1..RUNS_BENCH:
    for dimensions in SWEEP:
      let
        binary = BUILD / "sweep_" & $dimensions & "d"
        output = binary & "_" & $index & ".json"
      run(binary, [output])
      runs.mgetOrPut(dimensions, @[]).add readDocument(output)
  for dimensions in SWEEP:
    let document = combineRuns(runs[dimensions])
    documents.add document
    var medians = newJObject()
    for id, measured in document{"measurands"}.pairs:
      let library = measured{"library"}
      if not library.isNil and library.kind == JObject: medians[id] = library{"ns_median"}
    swept[$dimensions&"d"] = medians
  var (taken, clocks) = (documents[0]{"taken"}.copy, newJObject())
  for index, dimensions in SWEEP.toSeq:
    clocks[$dimensions&"d"] = documents[index]{"taken", "clock_read"}
  taken["clock_read"] = clocks  # Each dimension runs at clock of its own.
  let recorded = %*{"schema": 1, "kind": "sweep", "taken": taken,
      "runs": RUNS_BENCH, "dimensions": swept, "digest_c": digests}
  writeKept(PATH_SWEEP, pretty(recorded) & "\n")
  echo "Recorded ", PATH_SWEEP
  var header = "measurand".alignLeft(26)
  for dimensions in SWEEP: header.add ($dimensions & "d").align(10)
  echo header
  for id, _ in documents[0]{"measurands"}.pairs:
    var line = id.alignLeft(26)
    for document in documents:
      let measurement = document{"measurands", id, "library"}
      line.add(
        if measurement.isNil or measurement.kind != JObject: "–".align(10)
        else: formatFloat(measurement{"ns_median"}.getFloat, ffDecimal, 1).align(10),
      )
    echo line


func shortened(text, stem, plain: string): string =
  ## Replace mangled type name and its hash with plain one, wherever stem appears.
  var i = 0
  while true:
    let at = text.find(stem & "__", i)
    if at < 0:
      result.add text[i .. ^1]
      break
    result.add text[i..<at]
    result.add plain
    var j = at + stem.len + 2
    while j < text.len and (text[j].isAlphaNumeric or text[j] == '_'): inc j
    i = j


func unindexed(text: string): string =
  ## Replace `(((Basis) n) - 0)` with `n`, which is what compiler spells there.
  const
    opening = "(((Basis) "
    closing = ") - 0)"
  var i = 0
  while true:
    let at = text.find(opening, i)
    if at < 0:
      result.add text[i .. ^1]
      break
    let close = text.find(closing, at)
    if close < 0:
      result.add text[i .. ^1]
      break
    result.add text[i..<at]
    result.add text[at+opening.len..<close]
    i = close + closing.len


func readable(text: string): string =
  ## Rewrite emitted C so reader sees types and indexes rather than hashes.
  ##   Reading aid alone: cache holds exact text every count is read from.
  text.shortened(STEM_MULTIVECTOR, "Multivector")
    .shortened(STEM_MULTIVECTOR & "Scalars", "MultivectorScalars")
    .shortened("tyEnum_Basis", "Basis").unindexed


proc disassembled(cache, name: string): seq[string] =
  ## Read machine code of one function from whichever object file in cache holds it.
  for path in walkFiles(cache / "*.o"):
    let (text, code) = execCmdEx("objdump -d --no-show-raw-insn " & quoteShell(path))
    if code != 0: raise newException(OSError, "objdump failed; got exit `" & $code & "`.")
    var is_inside = false
    for line in text.splitLines:
      if line.contains("<" & name & ">:"): is_inside = true
      if not is_inside: continue
      result.add line
      if line.contains("\tret"): return
    if result.len > 0: return


proc showFunction(symbol, algebra: string) =
  ## Print one emitted function: what it is, what it spends, what it moves, what it becomes.
  ##   Compiles bench entry whole rather than to C alone. So cache holds object file and
  ##   machine code can be read beside C. Reads that cache with same inspector every
  ##   measurement uses. So figures here and figures in `gaps.md` come from one reading.
  var found_algebra = false
  for (name, dimensions, is_conformal) in CONFIGS:
    if name != algebra: continue
    found_algebra = true
    let
      nim = commitNim()
      pga = commitPga()
    createDir BUILD
    let cache = BUILD / "cache_show_" & name
    compile(ENTRY_BENCH, BUILD / "show_" & name, cache, dimensions, is_conformal, nim, pga)
    let size = 8 shl dimensions
    var seen = 0
    # Verb reads C without library, so counts are spelled: 2^n floats, and scalar and antiscalar.
    let stems = [(1 shl dimensions, "Multivector"), (2, "MultivectorScalars")]
    for function in inspectCache(cache, stems):
      if function.symbol != symbol: continue
      inc seen
      let
        counts = function.body.count
        moved = modelBytesMoved(function, counts, size)
      echo ""
      echo "── ", function.symbol, "(", function.parameters.join(","), ") → ", function.stem_result,
        "   ", algebra, ", ", size, "-byte multivector"
      echo "   emitted as ", (if function.is_inline: "static N_INLINE" else: "N_NIMCALL"),
        " `", function.name, "`"
      echo ""
      echo "   counts, callees folded in"
      echo "     multiplies    ", counts.multiplies
      echo "     divides       ", counts.divides
      echo "     zero fills    ", counts.fills_zero, "   of ", counts.bytes_zeroed, " bytes in all"
      echo "     intermediates ", counts.intermediates, "   × ", size, " bytes"
      echo "     copies        ", counts.copies, "   × ", size, " bytes"
      echo "     error checks  ", counts.checks
      echo "     lines of C    ", counts.lines
      echo ""
      echo "   bytes moved = operands read + result written"
      echo "               + zero fills + (intermediates + copies) × width"
      echo "     operands read     ", moved.bytes_read
      echo "     result written    ", moved.bytes_written
      echo "     zero fills        ", moved.bytes_zeroed
      echo "     intermediates     ", moved.bytes_intermediates
      echo "     copies            ", moved.bytes_copied
      echo "     ───────────────── ", moved.bytes_moved
      echo ""
      echo "   emitted C"
      var printed = 0
      for line in function.body.readable.splitLines:
        if printed >= LINES_SHOWN:
          echo "     … ", counts.lines - printed, " more lines; whole body is in ", cache
          break
        echo "     ", (if line.len > WIDTH_SHOWN: line[0..<WIDTH_SHOWN] & " …" else: line)
        inc printed
      echo ""
      echo "   machine code"
      let lines = disassembled(cache, function.name)
      if lines.len == 0:
        echo "     no symbol of its own, since it is inline; read its caller instead."
        continue
      for i, line in lines:
        if i >= LINES_SHOWN:
          echo "     … ", lines.len - i, " more instructions."
          break
        echo "     ", line
    if seen == 0:
      echo "No function spells `", symbol, "` in ", algebra, "."
  if not found_algebra:
    raise newException(ValueError, "No algebra named `" & algebra & "`.")


proc unitized() =
  ## Measure time of point operations of Lengyel's code, homogeneous against unitized.
  ##   Record two takes in `PATH_UNITIZED`, since Article VII.9 takes each pair twice.
  ##   Program imports no library code, so record carries no library commit, and pin never
  ##     moves it. It never runs in CI.
  let
    nim = commitNim()
    pga = commitPga()
    binary = BUILD / "unitized"
  createDir BUILD
  removeDir BUILD / "cache_unitized"
  compile(ENTRY_UNITIZED, binary, BUILD / "cache_unitized", 4, false, nim, pga)
  var takes: seq[JsonNode]
  for index in 1..2:
    let output = binary & "_" & $index & ".json"
    run(binary, [output])
    takes.add readDocument(output)
  var sizes = newJArray()
  for take in takes: sizes.add take{"sizes"}
  let recorded = %*{"schema": 1, "kind": "unitized", "taken": takes[0]{"taken"}, "takes": sizes}
  writeKept(PATH_UNITIZED, pretty(recorded) & "\n")
  echo "Recorded ", PATH_UNITIZED


proc inspected(
  ids: seq[string]; name: string; dimensions: int; is_conformal: bool; nim, pga: string
): JsonNode =
  ## Read work of every wrapper of machine entry through inspector of tallier.
  ##   Build takes flags of `countMachine`, and inspector adds `-gdwarf-5` and `--lineDir:off`.
  ##     Neither moves any count.
  ##   Wrapper it cannot find is absent from document, which `checkInspected` reports.
  var names: seq[string]
  for index in 0..<ids.len: names.add "wrapper" & $index
  let
    flags = @[FLAGS] & defines(dimensions, is_conformal, nim, pga) & @FLAGS_MACHINE
    inspection = inspections.inspect(ENTRY_MACHINE, names, flags.join(" "))
  if inspection.code_exit != 0:
    raise newException(
      OSError, ENTRY_MACHINE & " failed under inspector; got exit `" & $inspection.code_exit & "`.")
  var measurands = newJObject()
  for routine in inspection.routines:
    let work = routine.share.whole
    measurands[ids[names.find(routine.routine.name)]] = %*{
      "instructions": work.instructions,
      "bytes_read": work.bytes_read,
      "bytes_written": work.bytes_written,
    }
  documentMachine(name, dimensions, is_conformal, nim, pga, measurands)


proc batches() =
  ## Hold tallier to instruments of this project, at every measurand of each algebra.
  ##   Its inspector is held to machine baseline, and its counters to `bench` and to that baseline.
  ##   Its times stand beside those of `bench` as ratios, and take no verdict.
  ##   Runs of timed build alternate algebras, as those of `bench` do.
  let
    nim = commitNim()
    pga = commitPga()
  createDir BUILD
  for (name, dimensions, is_conformal) in CONFIGS:
    for (suffix, extra) in [("", @[]), ("_counted", @["-d:useMalloc"])]:
      let stem = "batches" & suffix & "_" & name
      removeDir BUILD / "cache_" & stem
      compile(
        ENTRY_BATCHES,
        BUILD / stem,
        BUILD / "cache_" & stem,
        dimensions,
        is_conformal,
        nim,
        pga,
        extra,
      )
  var runs: Table[string, seq[JsonNode]]
  for index in 1..RUNS_BENCH:
    for (name, _, _) in CONFIGS:
      let output = BUILD / "batches_" & name & "_" & $index & ".json"
      run(BUILD / "batches_" & name, [output])
      runs.mgetOrPut(name, @[]).add readDocument(output)

  # Hold each figure to its twin, and print times as ratios.
  var findings: seq[Finding]
  for (name, dimensions, is_conformal) in CONFIGS:
    let
      binary = BUILD / "batches_counted_" & name
      path_machine = BASELINE / "machine_" & name & ".json"
      path_runtime = BASELINE / "runtime_" & name & ".json"
    run(binary, [binary & ".json"])
    let
      machine = readDocument(path_machine)
      runtime = readDocument(path_runtime)
      ids = toSeq(runs[name][0]["measurands"].keys)
      ratios = ratiosTimed(runs[name], runtime)
    findings.add checkInspected(
      machine, inspected(ids, name, dimensions, is_conformal, nim, pga), path_machine)
    findings.add checkCounted(readDocument(binary & ".json"), runtime, machine, path_runtime)
    let host = hostApart(runs[name], runtime)
    if host.isSome:
      echo "notice: `bench` timed ", name, " on another host, so no ratio stands; got `", host.get,
        "`, baseline `", runtime{"taken", "machine"}.getStr, "`."
    if ratios.len == 0: continue
    echo name, " measurands ", ratios.len, " time of tallier by time of bench: least ",
      ratios[0].ratio.formatFloat(ffDecimal, 2), " median ",
      ratios[ratios.len div 2].ratio.formatFloat(ffDecimal, 2), " most ",
      ratios[^1].ratio.formatFloat(ffDecimal, 2)
    for (ratio, id) in ratios:
      if ratio > RATIO_SHOWN or ratio < 1.0 / RATIO_SHOWN:
        echo "notice: `", id, "` reads ", ratio.formatFloat(ffDecimal, 2), " of bench."
  report(findings)


proc clean() =
  ## Remove every product, leaving only what git holds.
  removeDir BUILD
  echo "Removed ", BUILD



#[ Entry Point ]#

proc main(): int =
  ## Run verb dispatcher hands on; exit code, 1 on failure and 2 on verb unknown here.
  ##   Dispatcher checked arguments of verb already, so each branch reads them unchecked.
  if paramCount() < 1:
    stderr.write USAGE
    return 2
  try:
    case paramStr(1)
    of "show":
      showFunction(paramStr(2), if paramCount() >= 3: paramStr(3) else: CONFIGS[0][0])
    of "inspect": inspect()
    of "bench": bench()
    of "baseline": baseline()
    of "guard": guard()
    of "acts": acts()
    of "recount": recount()
    of "evaluate": evaluate(paramStr(2), paramCount() == 3)
    of "apply": applyTo(paramStr(2))
    of "restamp": restamp()
    of "pages": pages()
    of "worded": worded()
    of "published": publishedAt(paramStr(2), paramStr(3))
    of "drive": drive()
    of "head": report(headChecked(commitPga()))
    of "gaps": gaps()
    of "sweep": sweep()
    of "unitized": unitized()
    of "batches": batches()
    of "clean": clean()
    else:
      stderr.write USAGE
      return 2
  except CatchableError as e:
    stderr.write e.msg & "\n"
    return 1
  0


when isMainModule:
  quit main()
