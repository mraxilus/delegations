## Try proposed change on copy of library at pin: its suites, counts, timings and claims.
##   Evaluation is how change or proposal earns figures page shows. It copies library checkout,
##     and applies edits (base proposal first where proposal builds on one). Then it measures
##     copy against pin:
##     - library's own suites, at rga4d and cga5d or all four when thorough, pristine counts
##       beside;
##     - static measurements of every function change touches, pin's baseline as before;
##     - runtime of every measurand, pristine and changed binaries run alternately. So drift
##       of machine lands on both alike, and ratio per measurand is median over runs;
##     - proposal claims: suites pass, tables equal pristine ones, programs run, counts hold.
##       One more claim: build of library alone costs no more than stated share of pristine build.
##       Build claim runs `BUILDS_EVALUATION` rounds, each compiling both sides, first side
##       alternating. Ratio is median of per-round ratios, as for runtime.
##   Pristine side of tables or build claim is pin by default, so claim of stack bounds whole stack.
##     Claim naming `against` base reads pin with candidate's base: every change but its own last.
##     So it bounds own change alone, and compares table base adds, which pin lacks.
##   Tables compare as JSON, terms in order, unless claim names sorted terms. Table whose cells
##     change only order of terms emits same terms, summed in another order. Claim may allow it.
##   Result is one document in `evaluations/`, taken at pin and naming digest of edits it tried.
##     So `drive` refuses evaluation of another commit or of edits since changed (`head.nim`).
##   Each algebra names digest of C its two timed builds emitted. Restamped evaluation takes
##     every figure again but times. It keeps times where both builds emit same C (`head.nim`).
##   Function keys and module tails are read from path and must match baseline's. So working
##     copy keeps checkout's directory name.
##
##   Cost: every evaluation compiles library four times per algebra (suites, counts, two timed
##     binaries). Pristine binaries are built once per run of driver and shared.
##   Cost: claim against base copies library once more per candidate, where base holds change.
##     Its builds take caches of their own, apart from pin's.
##   Cost: timings are machine's, as every runtime measurement is; evaluation names machine.
##   Cost: build claim runs `BUILDS_EVALUATION` rounds where one round would read value.
##     One round at cga5d spread ×1.93 to ×2.73 of base over five rounds (measured 2026-12-10).
##     Four build claims of P12 took ten minutes, where one round takes two (measured 2026-12-11).
##   Cost: each stage of evaluation serves one or two callers, yet stays at module scope.
##     Stages are `prepareCopy`, `prepareBase`, `inspectStatic`, `runTables` and `buildCost`.
##     Nested, `runEvaluation` and `checkClaims` would pass two hundred lines, which X.4 splits.

{.experimental: "strictFuncs".}

import std/[algorithm, json, math, options, os, osproc, sequtils, strutils, tables]

import ./[changes, guard, head, report]
from ./clock import CLOCK_APART
from ./proposals import commandBackend, extensionBackend, flagsDefine, isAgainstBase


type  # Define algebra, toolchain, cost of one compile and candidate that evaluation reads.
  Algebra* = object  ## Define algebra evaluation measures: name, dimensions, metric.
    name*: string  ## Name algebra briefly, as `rga4d`.
    dimensions*: int  ## Count vector space dimensions.
    is_conformal*: bool  ## Tell metric: conformal where true, rigid else.
  Toolchain* = object  ## Define where evaluation reads and writes, and what build it names.
    library*: string  ## Locate library checkout at pin.
    work*: string  ## Locate directory evaluations build under.
    nim*: string  ## Name compiler commit.
    pga*: string  ## Name library commit: pin.
    flags*: string  ## List build flags every measured build carries.
    runs*: int  ## Count timed runs of each binary, alternating.
    builds*: int  ## Count rounds of build claim, each compiling both sides; at least one.
  CostBuild = tuple[seconds, peak: float, why: string]
    ## Define seconds and peak MiB one compile reports, or why it did not build.
  BuildFailed = tuple[round: int; side, message: string]
    ## Define first round and side that did not build, and last line of compiler.
    ##   Message is empty where compiler ended well and reported no cost.
  Reason* {.pure.} = enum  ## Define what detail of claim says, by name its document holds.
    ##   Page words each one, with fields that stand beside it (`words.nim`).
    Suites = "suites"  # Tests of library failed.
    Build = "build"  # Side did not build.
    Table = "table"  # Table differs from table it is compared with.
    Exit = "exit"  # Program ended with error.
    Cost = "cost"  # What compile of both sides took; claim that holds carries it too.
    Count = "count"  # Count differs from count claimed.
    Kind = "kind"  # Claim is of kind no evaluation knows.
  Candidate* = object  ## Define what one evaluation tries: edits in order, programs and claims.
    name*: string  ## Name evaluation, as file name of its document.
    path*: string  ## Locate change file or proposal directory findings name.
    changes*: seq[Change]  ## List changes applied in order, base proposal first.
    programs*: seq[string]
      ## Hold text of programs claims of proposal and its bases run, so digest moves when one does.
    claims*: JsonNode  ## List claims proposal makes; empty array for change.
    is_apart*: bool  ## Tell whether evaluation leaves it out, since Nim does not build it.


const  # Fix runs, entries and metrics of evaluation, and algebras it measures.
  BUILDS_EVALUATION* = 5
    ## Count rounds of build claim per evaluation; claim reads median of per-round ratios.
    ##   Odd, so each median is one round that ran.
  RUNS_EVALUATION* = 41
    ## Count timed runs of each binary per evaluation, alternating; ratio is median of paired
    ##   ratios.
    ##   Enough that run machine slows as whole seldom moves median (`Internal: Evaluations`).
  PAIRS_STEADY = 19
    ## Count least pairs of one clock that median of ratios reads alone; under it, each pair counts.
    ##   So many still outvote odd pairs (`Internal: Evaluations`). Of 322 loops that P12 leaves
    ##     alone at rga4d and cga5d, each kept 20 of 41 or more (2027-01-01).
  ENTRY_BENCH = "src/pga_benchmark/bench.nim"  ## Locate entry reaching every measurand.
  ENTRY_LIBRARY* = "import pga\n"
    ## Hold text of entry build claim compiles: library alone, so no module of harness sets peak.
  ENTRY_INSPECT = "src/pga_benchmark/inspect.nim"
    ## Locate entry reading cache into static measurements.
  METRICS_COUNTED = [
    "multiplies",
    "adds",
    "subtractions",
    "divides",
    "fills_zero",
    "intermediates",
    "copies",
    "checks",
    "calls",
    "lines",
  ]
    ## List totals evaluation reports where they differ from pin.
  METRICS_MOVED = ["bytes_moved", "bytes_zeroed", "bytes_intermediates"]
    ## List bytes moved that evaluation reports where they differ from pin.
  PATH_STUB = "tests" / "$1" / "test_$1.nim"
    ## Locate library's own stub per algebra, relative to checkout.
  ALGEBRAS_EVALUATED* = ["rga4d", "cga5d"]
    ## List algebras every evaluation measures: 3D Euclidean ones; each more costs builds and runs.
  ALGEBRAS_THOROUGH* = ["rga3d", "cga4d"]
    ## List algebras thorough evaluation adds: 2D Euclidean ones.

static:
  doAssert BUILDS_EVALUATION mod 2 == 1,
    "Count of rounds of build claim should be odd; got `" & $BUILDS_EVALUATION & "`."


func chosen*(candidates, stale: openArray[Candidate], which: string): seq[Candidate] =
  ## Choose candidates that evaluation tries: `all`, `stale`, or one by its name.
  ##   Candidate that stands apart is never chosen, since Nim does not build it.
  for candidate in (if which == "stale": @stale else: @candidates):
    if candidate.is_apart: continue
    if which in ["all", "stale", candidate.name]: result.add candidate


func algebrasEvaluated*(is_thorough: bool; earlier: JsonNode = nil): seq[string] =
  ## Name algebras one evaluation measures: typed ones, and untyped ones too when thorough.
  ##   Each algebra that earlier evaluation holds stays, so no evaluation drops one in silence.
  result = @ALGEBRAS_EVALUATED
  for name in ALGEBRAS_THOROUGH:
    let is_held = not earlier.isNil and not earlier{"algebras", name}.isNil
    if is_thorough or is_held: result.add name


func algebrasEvaluated*(
  candidates: openArray[Candidate], is_thorough: bool, earlier: Table[string, JsonNode]
): Table[string, seq[string]] =
  ## Name algebras of each candidate, by its name, from its own earlier evaluation.
  for candidate in candidates:
    result[candidate.name] =
      algebrasEvaluated(is_thorough, earlier.getOrDefault(candidate.name))



#[ Edits Digest ]#

func digestEdits*(changes: openArray[Change], claims: JsonNode, programs: seq[string]): string =
  ## Digest what evaluation tries: every edit, claims and program text; prose is left out.
  var text = $claims
  for change in changes:
    for edit in change.edits:
      text.add edit.path & "\0" & edit.quote & "\0" & edit.replacement & "\0" & edit.digest
  for program in programs: text.add "\0" & program
  digest(text)



#[ Library Copies ]#

proc readLibrary*(directory: string): Table[string, string] =
  ## Read every Nim file under library directory, keyed by relative path with `/`.
  ##   Checkout holding no Nim file raises, so no page quotes library it could not read.
  for path in walkDirRec(directory, relative = true):
    if path.endsWith(".nim"): result[path.replace('\\', '/')] = readFile(directory / path)
  if result.len == 0:
    raise newException(
      IOError,
      "Library checkout holds no Nim file; restore it with `nim r koch fetch-deps`; got `" &
      directory & "`.",
    )


proc digestCache*(cache, pin: string): string =
  ## Digest C build left in cache, pin's commit left out (`head.nim`).
  var sources: seq[(string, string)]
  for path in walkFiles(cache / "*.c"): sources.add (path.extractFilename, readFile(path))
  if sources.len == 0: raise newException(IOError, "Cache holds no C; got `" & cache & "`.")
  digestSources(sources, pin)


proc prepareCopy*(
  toolchain: Toolchain, candidate: Candidate, changes: openArray[Change], directory: string
): (string, seq[Finding]) =
  ## Copy library under `directory`, apply `changes` in order, write copy; copy and findings.
  ##   Findings name candidate's path.
  let copy = directory / toolchain.library.lastPathPart
  removeDir copy
  copyDir(toolchain.library, copy)
  var
    files = readLibrary(toolchain.library)
    findings: seq[Finding]
  for change in changes:
    findings.add applyChange(files, change, candidate.path)
  for path, text in files.pairs:
    createDir (copy / path).parentDir  # Change can add file to directory that library lacks.
    writeFile(copy / path, text)
  (copy, findings)


proc prepareBase(toolchain: Toolchain, candidate: Candidate, directory: string): string =
  ## Copy library claim against base reads under `directory`; path of library it reads.
  ##   Base is pin with every change of candidate but its own last.
  ##   Pin serves where no claim names base, or where base is empty; nothing is copied then.
  ##     Base is empty for change, and for proposal on no other.
  ##   Base is prefix of changes copy took without finding, so it fits too.
  if candidate.changes.len < 2 or not candidate.claims.getElems.anyIt(it.isAgainstBase):
    return toolchain.library
  let (copy, findings) =
    prepareCopy(toolchain, candidate, candidate.changes[0..^2], directory / "base")
  doAssert findings.len == 0, "Base misfits where its candidate fits; got `" &
      findings[0].render & "`."
  copy



#[ Builds ]#

proc runCompiler(arguments: openArray[string]): (string, int) =
  ## Run compiler with arguments, capturing output; output and exit code.
  let command = "nim " & arguments.mapIt(quoteShell(it)).join(" ")
  execCmdEx(command)


func definesAlgebra(algebra: Algebra): seq[string] =
  ## Spell defines selecting algebra.
  @["-d:pga.dimensions=" & $algebra.dimensions, "-d:pga.is_conformal=" & $algebra.is_conformal]


func definesBuild(toolchain: Toolchain, pga: string): seq[string] =
  ## Spell defines naming build in documents it writes, and leaving dense forms out.
  ##   Dense forms read tables by name at pin, and change may rename them.
  @[
    "-d:pga_benchmark.commit_nim=" & toolchain.nim,
    "-d:pga_benchmark.commit_pga=" & pga,
    "-d:pga_benchmark.flags=" & toolchain.flags,
    "-d:pga_benchmark.has_forms_dense=false",
  ]


proc compileAgainst(
  toolchain: Toolchain;
  library, entry, binary, cache: string;
  algebra: Algebra;
  should_stop_at_c: bool
): (string, int) =
  ## Compile project entry against library copy, skipping project `nim.cfg` that names pin's.
  var arguments = @["c", "--hints:off", "--warnings:off", toolchain.flags, "--skipParentCfg:on",
    "--noNimblePath", "--path:" & library, "--nimcache:" & cache, "-o:" & binary]
  arguments.add definesAlgebra(algebra) & definesBuild(toolchain, toolchain.pga)
  if should_stop_at_c: arguments.add "--compileOnly"
  arguments.add entry
  runCompiler(arguments)


proc suites(
  library, cache: string; algebra: Algebra; defines: openArray[string] = []
): JsonNode =
  ## Compile and run library's own suites on copy, with defines claim adds.
  ##   Count passed and failed tests.
  let stub = library / PATH_STUB % algebra.name
  if not fileExists(stub): return %*{"ok": 0, "failed": 0, "built": false}
  var arguments = @["c", "--hints:off", "--warnings:off", "--skipParentCfg:on", "--noNimblePath",
    "-d:testing", "-d:nimUnittestAbortOnError:off", "--nimcache:" & cache,
    "-o:" & cache / "suites", "-r"]
  arguments.add definesAlgebra(algebra)
  arguments.add defines
  arguments.add stub
  let (output, code) = runCompiler(arguments)
  %*{
    "ok": output.count("[OK]"),
    "failed": output.count("[FAILED]"),
    "built": code == 0 or output.contains("[OK]"),
  }


proc inspectStatic(
  toolchain: Toolchain; library, directory: string; algebra: Algebra
): (JsonNode, string) =
  ## Inspect emitted C of bench entry built against library; document and failure text.
  let
    cache = directory / "cache_bench_" & algebra.name
    inspector = directory / "inspect_" & algebra.name
    output = directory / "static_" & algebra.name & ".json"
  removeDir cache
  var (log, code) = compileAgainst(
    toolchain,
    library,
    ENTRY_BENCH,
    directory / "bench_c_" & algebra.name,
    cache,
    algebra,
    should_stop_at_c = true,
  )
  if code != 0: return (nil, log)
  (log, code) = compileAgainst(
    toolchain,
    library,
    ENTRY_INSPECT,
    inspector,
    directory / "cache_inspect_" & algebra.name,
    algebra,
    should_stop_at_c = false,
  )
  if code != 0: return (nil, log)
  (log, code) = execCmdEx(
    quoteShell(inspector) & " " & quoteShell(cache) & " " &
    quoteShell(output) & " " & quoteShell(toolchain.nim) & " " & quoteShell(toolchain.pga) & " " &
    quoteShell(toolchain.flags),
  )
  if code != 0: return (nil, log)
  (parseJson(readFile(output)), "")



#[ Comparisons ]#

func stem(key: string): string =
  ## Read key without number of its instance, e.g. `index(Basis)` of `index(Basis)#u7695`.
  let at = key.rfind("#u")
  if at < 0: key else: key[0..<at]


func functionsChanged*(before, after: JsonNode): JsonNode =
  ## Compare static documents function by function; keep those whose counts differ.
  ##   Function on one side only is JSON null on other, never nil, so document prints.
  ##   Dense form changed build leaves out is no move. Changed build omits dense forms, since
  ##     change may rename tables they read. Pristine counts hold them.
  ##   Instance whose number alone moved is no move. Compiler numbers instance of generic
  ##     among every symbol before it. So change above it moves that number. Key gone and key
  ##     new that share stem and counts pair, first with first in order of keys.
  ##
  ##   Cost: instance whose number and counts both moved reads gone and new, never moved.

  func reportCounts(function: JsonNode): JsonNode =
    ## Build totals and bytes moved that evaluation reports for one function.
    ##   Count document lacks is JSON null, never nil.
    result = newJObject()
    for key in METRICS_COUNTED:
      let node = function{"total", key}
      result[key] = if node.isNil: newJNull() else: node
    for key in METRICS_MOVED:
      let node = function{"movement", key}
      result[key] = if node.isNil: newJNull() else: node

  result = newJObject()
  let
    was = before{"functions"}
    now = after{"functions"}
  if was.isNil or now.isNil: return
  var forms_dense: seq[string]
  if not before{"measurands"}.isNil:
    for _, measurand in before{"measurands"}.pairs:
      let name = measurand{"dense"}.getStr
      if name.len > 0: forms_dense.add name
  var keys = was.keys.toSeq
  for key in now.keys:
    if key notin keys: keys.add key
  keys.sort
  var gone, added, renumbered: seq[string]
  for key in keys:
    if not now.hasKey(key):
      if key notin forms_dense: gone.add key
    elif not was.hasKey(key): added.add key
  for key in gone:
    var at = -1
    for i, twin in added:
      if twin.stem == key.stem and reportCounts(now[twin]) == reportCounts(was[key]):
        at = i
        break
    if at >= 0:
      renumbered.add [key, added[at]]
      added.delete at
  for key in keys:
    if key in forms_dense and not now.hasKey(key): continue
    if key in renumbered: continue
    let
      counts_before = if was.hasKey(key): reportCounts(was[key]) else: newJNull()
      counts_after = if now.hasKey(key): reportCounts(now[key]) else: newJNull()
    if counts_before != counts_after:
      result[key] = %*{"before": counts_before, "after": counts_after}


func pairsSteady(
  pristine, candidate: seq[JsonNode]; id: string
): tuple[pairs: seq[(float, float)], is_steady: bool] =
  ## Pair times of measurand by run, pin first, and tell whether each pair ran at one clock.
  ##   Time is cycles of loop, and few loops take other count of them at other clock. So pair whose
  ##     runs met two clocks is left out, where `PAIRS_STEADY` or more are left.
  ##   Run that names no clock reads as steady, as one that this project took before it read any.
  ##   Cost: loop that met two clocks in nearly each pair keeps that fault, and is named apart.
  var steady, every: seq[(float, float)]
  for i in 0..<min(pristine.len, candidate.len):
    let
      (before, after) = (
        pristine[i]{"measurands", id, "library"}, candidate[i]{"measurands", id, "library"},
      )
      (ns_before, ns_after) = (before{"ns_median"}, after{"ns_median"})
    if ns_before.isNil or ns_after.isNil: continue
    if ns_before.kind != JFloat or ns_after.kind != JFloat: continue
    let
      pair = (ns_before.getFloat, ns_after.getFloat)
      clock_before = before{"clock"}.getFloat(1.0)
    every.add pair
    if abs(after{"clock"}.getFloat(clock_before) / clock_before - 1.0) <= CLOCK_APART:
      steady.add pair
  let is_steady = steady.len == every.len or steady.len >= PAIRS_STEADY
  (pairs: if is_steady: steady else: every, is_steady: is_steady)


func pairTimes*(pristine, candidate: seq[JsonNode]): JsonNode =
  ## Pair runs of both binaries by measurand; median ns of each and median of per-run ratios.
  ##   Pairs that ran at one clock alone count, where enough do (`pairsSteady`).
  result = newJObject()
  if pristine.len == 0 or candidate.len == 0: return
  for id, _ in pristine[0]{"measurands"}.pairs:
    var ns_before, ns_after, ratios: seq[float]
    for (before, after) in pairsSteady(pristine, candidate, id).pairs:
      ns_before.add before
      ns_after.add after
      if before > 0: ratios.add after / before
    if ratios.len == 0: continue
    result[id] = %*[ns_before.median.round(2), ns_after.median.round(2), ratios.median.round(4)]


func clocksApart*(pristine, candidate: seq[JsonNode]): JsonNode =
  ## Give clock of each build, pin first, and ratio in wall time, where they met two clocks.
  ##   Each is median over runs. Measurand stands here where too few pairs ran at one clock, so its
  ##     ratio in cycles reads every pair (`pairsSteady`).
  ##   Core rests before each measurand. So change that lowers clock of its own code stands here,
  ##     and its wall time moves by that much more than its cycles.
  result = newJObject()
  if pristine.len == 0 or candidate.len == 0: return
  for id, _ in pristine[0]{"measurands"}.pairs:
    if pairsSteady(pristine, candidate, id).is_steady: continue
    var clocks_before, clocks_after, ratios: seq[float]
    for i in 0..<min(pristine.len, candidate.len):
      let
        (before, after) = (
          pristine[i]{"measurands", id, "library"}, candidate[i]{"measurands", id, "library"},
        )
        (clock_before, clock_after) = (before{"clock"}.getFloat, after{"clock"}.getFloat)
      if before{"ns_median"}.getFloat <= 0.0 or clock_before <= 0.0 or clock_after <= 0.0: continue
      clocks_before.add clock_before
      clocks_after.add clock_after
      ratios.add after{"ns_median"}.getFloat / before{"ns_median"}.getFloat *
          clock_before / clock_after
    if ratios.len == 0: continue
    result[id] =
      %*[clocks_before.median.round(2), clocks_after.median.round(2), ratios.median.round(4)]


func compareNan*(pristine, candidate: seq[JsonNode]): JsonNode =
  ## Compare share of NaN results per measurand, first run of each side; keep those that differ.
  ##   Share is property of samples and code, never of machine, so one run of each suffices.
  result = newJObject()
  if pristine.len == 0 or candidate.len == 0: return
  for id, _ in pristine[0]{"measurands"}.pairs:
    let
      share_pristine = pristine[0]{"measurands", id, "library", "share_nan"}
      share_changed = candidate[0]{"measurands", id, "library", "share_nan"}
    if share_pristine.isNil or share_changed.isNil: continue
    if share_pristine.kind != JFloat or share_changed.kind != JFloat: continue
    if share_pristine.getFloat != share_changed.getFloat:
      result[id] = %*[share_pristine.getFloat, share_changed.getFloat]


func termsSorted*(table: JsonNode): JsonNode =
  ## Sort terms in each cell of table `cells` reads, so cells compare as multisets of terms.
  ##   Order of terms then counts for nothing; each term, its sign and its count still count.
  result = newJObject()
  for key, terms in table.pairs:
    result[key] = %sorted(terms.elems.mapIt($it))


func compileCost*(output: string): (float, float) =
  ## Read seconds and peak memory in MiB from compiler's success line; zeros where absent.
  for line in output.splitLines:
    if not line.contains("[SuccessX]"): continue
    var seconds, peak: float
    for part in line.split("; "):
      if part.endsWith("MiB peakmem"):
        peak = parseFloat(part[0..<part.len-"MiB peakmem".len])
      elif part.endsWith("s") and part.len > 1 and part[0].isDigit:
        try: seconds = parseFloat(part[0 ..< ^1])
        except ValueError: discard
    return (seconds, peak)


proc timed(toolchain: Toolchain; pristine, candidate, directory: string): JsonNode =
  ## Run both binaries alternately `runs` times each, and read figures of those runs.
  ##   They are times and NaN shares per measurand, and both clocks where builds met two.

  proc runTimed(binary, output: string): JsonNode =
    ## Run one timed binary into output; its document, nil where run failed.
    let (_, code) = execCmdEx(quoteShell(binary) & " " & quoteShell(output))
    if code == 0: parseJson(readFile(output)) else: nil

  var before, after: seq[JsonNode]
  for run in 1..toolchain.runs:
    let
      run_pristine = runTimed(pristine, directory / "pristine_" & $run & ".json")
      run_changed = runTimed(candidate, directory / "changed_" & $run & ".json")
    if run_pristine.isNil or run_changed.isNil: continue
    before.add run_pristine
    after.add run_changed
  %*{
    "times": pairTimes(before, after),
    "nan": compareNan(before, after),
    "clocks_apart": clocksApart(before, after),
  }



#[ Claims ]#

const TABLES_PROGRAM = """
import std/json
import pga/[algebra {.all.}, cayleys {.all.}, multivectors]
import pga_benchmark/cells

var tables = newJArray()
$1
echo tables
"""
  ## Hold program printing tables as JSON, one `tables.add cells(<expression>)` line per table.
  ##   Serialiser is `cells.nim`, which suites run against pin. So it reads both cell types
  ##   and program itself holds nothing to test.


proc runTables(
  library, directory, side: string; expressions: seq[string]; algebra: Algebra
): (JsonNode, string) =
  ## Compile and run table program against library; tables in order and failure text.
  let
    source = directory / "tables_" & side & "_" & algebra.name & ".nim"
    lines = expressions.mapIt("tables.add cells(" & it & ")").join("\n")
  writeFile(source, TABLES_PROGRAM.replace("$1", lines))
  var arguments = @["c", "--hints:off", "--warnings:off", "--skipParentCfg:on", "--noNimblePath",
    "-d:release", "--path:" & library, "--path:" & getCurrentDir() / "src",
    "--nimcache:" & directory / "cache_" & side & "_" & algebra.name,
    "-o:" & directory / "tables_" & side & "_" & algebra.name, "-r"]
  arguments.add definesAlgebra(algebra)
  arguments.add source
  let (output, code) = runCompiler(arguments)
  if code != 0: return (nil, output)
  let last = output.strip.splitLines[^1]
  (parseJson(last), "")


proc buildCost(
  toolchain: Toolchain; library, directory, side: string; algebra: Algebra
): CostBuild =
  ## Compile library alone to C from empty cache; seconds and peak MiB compiler reports.
  ##   Bench entry put harness in measured build. One change to its inspector moved peak of
  ##     changed side by fifty MiB, and pristine side by none. Pristine derivation peaks higher.
  let
    cache = directory / "cache_build_" & side & "_" & algebra.name
    entry = directory / "build_" & side & ".nim"
  removeDir cache
  writeFile(entry, ENTRY_LIBRARY)
  var arguments = @["c", "--hints:on", "--warnings:off", toolchain.flags, "--skipParentCfg:on",
    "--noNimblePath", "--path:" & library, "--nimcache:" & cache, "--compileOnly",
    "-o:" & directory / "build_" & side & "_" & algebra.name]
  arguments.add definesAlgebra(algebra) & definesBuild(toolchain, toolchain.pga)
  arguments.add entry
  let (output, code) = runCompiler(arguments)
  if code != 0: return (0.0, 0.0, output.strip.splitLines[^1])
  let (seconds, peak) = compileCost(output)
  (seconds, peak, "")


func median(costs: openArray[tuple[seconds, peak: float]]): tuple[seconds, peak: float] =
  ## Get median seconds and median peak over rounds, each measure apart.
  (median(costs.mapIt(it.seconds)), median(costs.mapIt(it.peak)))


proc buildCosts(
  toolchain: Toolchain;
  library_pristine, library_changed, directory, side: string;
  algebra: Algebra;
  compile: proc (
    toolchain: Toolchain; library, directory, side: string; algebra: Algebra
  ): CostBuild = buildCost,
): tuple[before, after, ratio: tuple[seconds, peak: float], failed: Option[BuildFailed]] =
  ## Run `toolchain.builds` rounds of both sides; median of each side and of per-round ratios.
  ##   Each round pairs its two compiles, so slow period spanning round moves its ratio less.
  ##   Odd rounds compile pristine side first, even rounds changed side, so no side always leads.
  ##   Stops at first round where compile fails or reads no success line; names round and side.
  doAssert toolchain.builds >= 1,
    "Build claim needs one round at least; got `" & $toolchain.builds & "`."
  var costs_before, costs_after, ratios: seq[tuple[seconds, peak: float]]
  for round in 1..toolchain.builds:
    let (before, after) =
      if round mod 2 == 1:
        let before = compile(toolchain, library_pristine, directory, side, algebra)
        (before, compile(toolchain, library_changed, directory, "changed", algebra))
      else:
        let after = compile(toolchain, library_changed, directory, "changed", algebra)
        (compile(toolchain, library_pristine, directory, side, algebra), after)

    # Name first side that failed, or that read no success line, so claim never holds on zero.
    for (name, cost) in [(side, before), ("changed", after)]:
      if cost.why.len == 0 and cost.seconds > 0 and cost.peak > 0: continue
      result.failed = some((round, name, cost.why))
      return

    # Pair round's two compiles into its ratio; keep each side for page.
    costs_before.add((before.seconds, before.peak))
    costs_after.add((after.seconds, after.peak))
    ratios.add((after.seconds / before.seconds, after.peak / before.peak))
  (median(costs_before), median(costs_after), median(ratios), none(BuildFailed))


proc checkClaims(
  toolchain: Toolchain;
  copy, directory: string;
  candidate: Candidate;
  counted, suited: JsonNode;
  algebras: openArray[Algebra];
): JsonNode =
  ## Check each claim proposal makes; one verdict per claim, with detail.
  ##   Detail is list of reasons, each with fields of its own and no sentence (XIII.1).
  ##   Pristine side of tables or build claim reads pin, or base where claim names it.

  func algebraNamed(name: string, algebras: openArray[Algebra]): Algebra =
    ## Find algebra by name; one no evaluation measures is read from name, as `rga6d`.
    for algebra in algebras:
      if algebra.name == name: return algebra
    Algebra(name: name, dimensions: parseInt(name[3 .. ^2]), is_conformal: name.startsWith("cga"))

  func sidePristine(claim: JsonNode; library, base: string): (string, string) =
    ## Name library pristine side of claim reads, and side its builds are named by.
    ##   Side of base keeps its builds apart from pin's.
    if claim.isAgainstBase: (base, "base") else: (library, "pristine")

  proc add(detail: JsonNode; reason: Reason; fields: JsonNode) =
    ## Add reason to detail of claim, with its fields after its name.
    let node = %*{"reason": $reason}
    for key, field in fields.pairs: node[key] = field
    detail.add node

  # Copy base once, before first claim, where claim compares against it.
  let base = prepareBase(toolchain, candidate, directory)
  result = newJArray()
  for claim in candidate.claims:
    let kind = claim{"kind"}.getStr
    var
      is_holding = true
      detail = newJArray()
    case kind
    of "suites":
      var held = suited
      if claim.hasKey("defines"):
        held = newJObject()
        for algebra in algebras:
          held[algebra.name] = suites(
            copy,
            directory / "cache_suites_defined_" & algebra.name,
            algebra,
            flagsDefine(claim),
          )
      for name, node in held.pairs:
        if not node{"built"}.getBool:
          is_holding = false
          detail.add(Reason.Build, %*{"algebra": name, "side": "changed", "message": ""})
        elif node{"failed"}.getInt > 0:
          is_holding = false
          detail.add(Reason.Suites, %*{"algebra": name, "failed": node{"failed"}.getInt})
    of "tables":
      let
        pairs = claim{"pairs"}
        (library_pristine, side) = sidePristine(claim, toolchain.library, base)
      var expressions_pristine, expressions_changed: seq[string]
      for pair in pairs:
        expressions_pristine.add pair[0].getStr
        expressions_changed.add pair[1].getStr
      for name in claim{"algebras"}:
        let algebra = algebraNamed(name.getStr, algebras)
        let
          (before, why_before) =
            runTables(library_pristine, directory, side, expressions_pristine, algebra)
          (after, why_after) = runTables(copy, directory, "changed", expressions_changed, algebra)
        if before.isNil or after.isNil:
          let (side_failed, why) =
            if before.isNil: (side, why_before) else: ("changed", why_after)
          is_holding = false
          detail.add(
            Reason.Build,
            %*{
              "algebra": algebra.name,
              "side": side_failed,
              "message": why.strip.splitLines[^1],
            },
          )
          continue
        let should_sort = claim{"terms"}.getStr == "sorted"
        for i in 0..<pairs.len:
          let is_equal =
            if should_sort: termsSorted(before[i]) == termsSorted(after[i])
            else: before[i] == after[i]
          if not is_equal:
            is_holding = false
            detail.add(
              Reason.Table, %*{"algebra": algebra.name, "table": expressions_changed[i]}
            )
    of "program":
      let
        program = candidate.path & "/" & claim{"path"}.getStr  # relative to proposal
        extension = extensionBackend(claim)
      for name in claim{"algebras"}:
        let algebra = algebraNamed(name.getStr, algebras)
        var arguments = commandBackend(claim) & @["--hints:off", "--warnings:off",
          "--skipParentCfg:on", "--noNimblePath", "-d:release", "--path:" & copy,
          "--nimcache:" & directory / "cache_program_" & algebra.name & extension.replace('.', '_'),
          "-o:" & directory / "program_" & algebra.name & extension, "-r"]
        arguments.add definesAlgebra(algebra)
        arguments.add flagsDefine(claim)
        arguments.add program
        let (output, code) = runCompiler(arguments)
        if code != 0:
          is_holding = false
          detail.add(
            Reason.Exit,
            %*{"algebra": algebra.name, "code": code, "message": output.strip.splitLines[^1]},
          )
    of "build":
      let
        algebra = algebraNamed(claim{"algebra"}.getStr, algebras)
        (library_pristine, side) = sidePristine(claim, toolchain.library, base)
        (before, after, ratio_median, failed) =
          buildCosts(toolchain, library_pristine, copy, directory, side, algebra)
      if failed.isSome:
        let (round, side_failed, message) = failed.get
        is_holding = false
        detail.add(
          Reason.Build,
          %*{
            "algebra": algebra.name,
            "side": side_failed,
            "round": round,
            "message": message,
          },
        )
      else:
        let
          ratio = case claim{"metric"}.getStr
            of "seconds": ratio_median.seconds
            else: ratio_median.peak
        is_holding = ratio <= claim{"at_most"}.getFloat
        detail.add(
          Reason.Cost,
          %*{
            "algebra": algebra.name,
            "peak_mib": [before.peak, after.peak],
            "seconds": [before.seconds, after.seconds],
            "ratio": ratio,
            "rounds": toolchain.builds,
          },
        )
    of "count":
      let
        name_algebra = claim{"algebra"}.getStr
        document = counted{name_algebra}
        key = document{"measurands", claim{"measurand"}.getStr, "library"}
        got = if key.isNil: nil else: document{"functions", key.getStr, "total",
          claim{"metric"}.getStr}
      if got.isNil or got.getInt != claim{"value"}.getInt:
        is_holding = false
        detail.add(
          Reason.Count,
          %*{"algebra": name_algebra, "got": if got.isNil: newJNull() else: %got.getInt},
        )
    else:
      is_holding = false
      detail.add(Reason.Kind, %*{"kind": kind})
    var verdict = claim.copy
    verdict["passed"] = %is_holding
    verdict["detail"] = detail
    result.add verdict



#[ Evaluation ]#

proc runEvaluation*(
  toolchain: Toolchain;
  candidate: Candidate;
  algebras: openArray[Algebra];
  baselines: Table[string, JsonNode];
  pristine: Table[string, string];
  suites_pin, taken: JsonNode;
  earlier: JsonNode = nil;
): (JsonNode, seq[Finding]) =
  ## Try candidate on every algebra; evaluation document and findings that stopped it.
  ##   With `earlier`, earlier evaluation of candidate, time nothing.
  ##     Keep its times where both timed builds emit C they were timed on.
  ##     Find where they do not.
  ##   Work directory starts empty, so digest reads C of this build alone.
  let directory = toolchain.work / candidate.name
  removeDir directory
  createDir directory
  let (copy, findings) = prepareCopy(toolchain, candidate, candidate.changes, directory)
  if findings.len > 0: return (nil, findings)
  var
    evaluation = %*{
      "schema": 1,
      "kind": "evaluation",
      "name": candidate.name,
      "path": candidate.path,
      "edits_digest": digestEdits(candidate.changes, candidate.claims, candidate.programs),
      "taken": taken,
      "pin_suites": suites_pin,
      "algebras": {},
    }
    counted = newJObject()
    suited = newJObject()
  for algebra in algebras:
    let suite = suites(copy, directory / "cache_suites_" & algebra.name, algebra)
    suited[algebra.name] = suite
    let (after, why) = inspectStatic(toolchain, copy, directory, algebra)
    if after.isNil:
      return (nil, @[Finding(path: candidate.path, message: "Changed library does not " &
        "build at " & algebra.name & "; got `" & why.strip.splitLines[^1] & "`.")])
    counted[algebra.name] = after
    let
      binary = directory / "bench_" & algebra.name
      (log, code) = compileAgainst(
        toolchain,
        copy,
        ENTRY_BENCH,
        binary,
        directory / "cache_timed_" & algebra.name,
        algebra,
        should_stop_at_c = false,
      )
    if code != 0:
      return (nil, @[Finding(path: candidate.path, message: "Timed build failed at " &
        algebra.name & "; got `" & log.strip.splitLines[^1] & "`.")])
    let digests = %*{
      "pristine": digestCache(
        pristine[algebra.name].parentDir / "cache_timed_" & algebra.name,
        toolchain.pga,
      ),
      "changed": digestCache(directory / "cache_timed_" & algebra.name, toolchain.pga),
    }
    var figures: JsonNode
    if earlier.isNil:
      figures = timed(toolchain, pristine[algebra.name], binary, directory)
    else:
      let
        before = earlier{"algebras", algebra.name}
        is_current = earlier{"edits_digest"}.getStr == evaluation["edits_digest"].getStr
        why = checkRestamp(
          if before.isNil: nil else: before{"digest_c"},
          digests,
          if is_current: earlier{"taken", "pga"}.getStr else: "",
          toolchain.pga,
          candidate.path,
          "run `evaluate " & candidate.name & "`",
        )
      if why.len > 0: return (nil, why)
      figures = before
    let clocks_apart = figures{"clocks_apart"}  # Evaluation taken before clock was read has none.
    evaluation["algebras"][algebra.name] = %*{
      "suites": suite,
      "functions": functionsChanged(baselines[algebra.name], after),
      "times": figures{"times"},
      "nan": figures{"nan"},
      "clocks_apart": if clocks_apart.isNil: newJObject() else: clocks_apart,
      "digest_c": digests,
    }
  evaluation["claims"] =
    checkClaims(toolchain, copy, directory, candidate, counted, suited, algebras)
  (evaluation, @[])


proc suitesPristine*(toolchain: Toolchain, algebras: openArray[Algebra]): JsonNode =
  ## Count library's own suites at pin, so evaluation's counts read against them.
  result = newJObject()
  for algebra in algebras:
    let cache = toolchain.work / "pristine" / "cache_suites_" & algebra.name
    result[algebra.name] = suites(toolchain.library, cache, algebra)


proc binaryPristine*(toolchain: Toolchain, algebra: Algebra): string =
  ## Build timed bench against library at pin from empty cache, which digest then reads alone.
  ##   Return path of binary.
  let directory = toolchain.work / "pristine"
  createDir directory
  removeDir directory / "cache_timed_" & algebra.name
  result = directory / "bench_" & algebra.name
  let (log, code) = compileAgainst(
    toolchain,
    toolchain.library,
    ENTRY_BENCH,
    result,
    directory / "cache_timed_" & algebra.name,
    algebra,
    should_stop_at_c = false,
  )
  if code != 0: raise newException(OSError, "Pristine bench failed; got `" & log & "`.")
