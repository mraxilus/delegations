## Write measurements as JSON, schema 1, and read them back; tool side only.
##   One document stands per configuration and kind. `runtime` holds timing measurements of
##   every measurand in each of `IMPLEMENTATIONS`. `static` holds counts read from emitted C.
##   Both open with same `algebra` and `taken` objects. So any file says what it measured, on
##   what, and when (Article VII.6). Keys are measurand ids, ASCII, stable across runs.
##
##   Cost: `std/json` allocates freely; runs once per file, never on timed path.

{.experimental: "strictFuncs".}

import std/[algorithm, cpuinfo, json, math, sequtils, strutils, times]

import ./[inspector, model]


const  # Fix schema, name build and implementations, and name source of processor and its fallback.
  SCHEMA* = 1  ## Mark schema version written into every document; reader refuses another.
  COMMIT_NIM* {.strdefine: "pga_benchmark.commit_nim".} = "unmeasured"
    ## Name compiler commit driver passes at build; "unmeasured" where built by hand.
  COMMIT_PGA* {.strdefine: "pga_benchmark.commit_pga".} = "unmeasured"
    ## Name library commit driver reads from `atlas.lock` at build.
  FLAGS* {.strdefine: "pga_benchmark.flags".} = "unrecorded"
    ## List build flags driver passes, so measurements name their build.
  IMPLEMENTATIONS* = ["library", "reference", "dense"]
    ## List keys runtime document gives each implementation of measurand.
  PATH_CPUINFO = "/proc/cpuinfo"  ## Locate file Linux describes each processor in, one block each.
  PROCESSOR_UNRECORDED* = "processor unrecorded"
    ## Fill processor part of machine where host describes none, as macOS and Windows do.


func processor*(cpuinfo: string): string =
  ## Name processor of first block of `/proc/cpuinfo` naming it: model name, family, model.
  ##   Cloud host may give processors of several generations one model name. So family and
  ##     model tell them apart, as `family 6 model 173` does.
  ##   Text that names neither reads `PROCESSOR_UNRECORDED`, so stamp says what it lacks.
  var name, family, model: string
  for line in cpuinfo.splitLines:
    if line.strip.len == 0:
      if name.len > 0 or family.len > 0 or model.len > 0: break
      continue
    let colon = line.find(':')
    if colon < 0: continue
    let value = line[colon + 1 .. ^1].strip
    case line[0 ..< colon].strip
    of "model name": name = value
    of "cpu family": family = value
    of "model": model = value
    else: discard
  var parts: seq[string]
  if name.len > 0: parts.add name
  if family.len > 0 and model.len > 0: parts.add "family " & family & " model " & model
  if parts.len == 0: PROCESSOR_UNRECORDED else: parts.join(", ")


proc machineNow*(): string =
  ## Describe machine of this run: system, architecture, cores and processor.
  ##   Hosts that share first three can time pin at half of each other's time. So processor
  ##     names which one timed record.
  let cpuinfo =
    when defined(linux):
      try: readFile(PATH_CPUINFO)
      except IOError: ""
    else: ""
  hostOS & " " & hostCPU & ", " & $countProcessors() & " cores, " & processor(cpuinfo)


proc takenNow*(): JsonNode =
  ## Describe this run: date, machine with its processor, compiler and library commits, flags.
  %*{
    "date": now().utc.format("yyyy-MM-dd"),
    "machine": machineNow(),
    "nim": COMMIT_NIM,
    "pga": COMMIT_PGA,
    "flags": FLAGS,
  }


func nodeAlgebra*(name: string, dimensions: int, is_conformal: bool, size: int): JsonNode =
  ## Describe algebra measured: name, dimensions, metric, multivector size in bytes.
  %*{
    "name": name,
    "dimensions": dimensions,
    "is_conformal": is_conformal,
    "sizeof_multivector": size,
  }


func document*(kind: string; algebra, taken: JsonNode): JsonNode =
  ## Open document of given kind with shared header.
  %*{"schema": SCHEMA, "kind": kind, "algebra": algebra, "taken": taken}


func checkSchema*(node: JsonNode, kind: string): string =
  ## Read why document cannot be used, empty when it can.
  if node.kind != JObject: return "Document is not object."
  if not node.hasKey("schema") or node["schema"].getInt != SCHEMA:
    return "Schema differs; got `" & $node{"schema"} & "`."
  if node{"kind"}.getStr != kind:
    return "Kind differs; got `" & node{"kind"}.getStr & "`, wanted `" & kind & "`."
  ""


func nodeCounts*(counts: Counts): JsonNode =
  ## Build counts as object with one field per count.
  %*{
    "multiplies": counts.multiplies,
    "adds": counts.adds,
    "subtractions": counts.subtractions,
    "divides": counts.divides,
    "fills_zero": counts.fills_zero,
    "intermediates": counts.intermediates,
    "copies": counts.copies,
    "checks": counts.checks,
    "calls": counts.calls,
    "allocations": counts.allocations,
    "lines": counts.lines,
  }


func nodeBytesMoved*(bytes: BytesMoved): JsonNode =
  ## Build bytes moved as object with one field per cause.
  %*{
    "bytes_read": bytes.bytes_read,
    "bytes_written": bytes.bytes_written,
    "bytes_zeroed": bytes.bytes_zeroed,
    "bytes_copied": bytes.bytes_copied,
    "bytes_intermediates": bytes.bytes_intermediates,
    "bytes_moved": bytes.bytes_moved,
  }


func tailModule*(module: string): string =
  ## Read last two segments of mangled module path, i.e. `pga/operators`.
  ##   Source is e.g. `OOZdependenciesZ...ZpgaZoperators`; whole path spells checkout and
  ##     outruns line width.
  ##   Compiler spells `/` as `Z` and `_` as `95`; only those two are undone.
  let
    parts = module.split('Z')
    tail = if parts.len >= 2: parts[^2 .. ^1] else: parts
  tail.join("/").replace("95", "_")


func isModuleLibrary*(module: string): bool =
  ## Decide whether module tail names library's module, rather than reference's or dense forms'.
  ##   Dense module's tail is `dense` in bench build, and path ends so elsewhere.
  not module.startsWith("reference/") and module != "dense" and not module.endsWith("/dense")


func nodeFunction*(function: FunctionC; own, total: Counts; size_multivector: int): JsonNode =
  ## Build object of one inspected function.
  ##   Object holds key parts, module tail, inline flag, and own and total counts. It holds
  ##     bytes moved, modelled on total counts, too.
  ##   Key `movement` keeps name that committed baselines hold. Cost: it is not word of glossary.
  ##   Mangled name is left out. It spells checkout path and compiler hash, neither of which
  ##     is measurement.
  %*{
    "symbol": function.symbol,
    "module": tailModule(function.module),
    "params": function.parameters,
    "returns": function.stem_result,
    "inline": function.is_inline,
    "own": nodeCounts(own),
    "total": nodeCounts(total),
    "movement": nodeBytesMoved(modelBytesMoved(function, total, size_multivector)),
  }


func median*(values: openArray[float]): float =
  ## Read median of values, mean of middle two for even count; zero for none.
  if values.len == 0: return 0.0
  let
    sorted = values.sorted
    middle = sorted.len div 2
  if sorted.len mod 2 == 1: sorted[middle] else: (sorted[middle-1] + sorted[middle]) / 2.0


func combineRuns*(runs: openArray[JsonNode]): JsonNode =
  ## Combine runtime documents of alternating runs of one binary into one.
  ##   Per implementation, it keeps median of run medians and least minimum. It keeps each
  ##   run's median in run order as `ns_runs` too, and its clock as `clock_runs`.
  ##   Run medians pair by index across implementations, since one run times both.
  ##   Header, NaN share and allocations are first run's; every run computes same pools.
  ##     Clock read is median of runs, since clock is what moves between them.
  if runs.len == 0: return newJNull()
  result = runs[0].copy
  result["taken"]["runs"] = %runs.len
  if result["taken"].hasKey("clock_read"):
    result["taken"]["clock_read"] = %runs.mapIt(it{"taken", "clock_read"}.getFloat).median.round(2)
  for id, measurand in result{"measurands"}.pairs:
    for implementation in IMPLEMENTATIONS:
      let measurement = measurand{implementation}
      if measurement.isNil or measurement.kind != JObject: continue
      var medians, minimums, clocks: seq[float]
      for run in runs:
        let other = run{"measurands", id, implementation}
        if other.isNil or other.kind != JObject: continue
        medians.add other{"ns_median"}.getFloat
        minimums.add other{"ns_min"}.getFloat
        if other.hasKey("clock"): clocks.add other["clock"].getFloat
      measurement["ns_median"] = %medians.median.round(2)
      measurement["ns_min"] = %minimums.min.round(2)
      measurement["ns_runs"] = %medians.mapIt(it.round(2))
      if clocks.len > 0:
        measurement["clock_runs"] = %clocks
        measurement.delete "clock"  # Clock of each run stands beside its time instead.


const METRICS_GATED* = [
  "multiplies",
  "adds",
  "subtractions",
  "divides",
  "fills_zero",
  "intermediates",
  "copies",
  "checks",
  "calls",
  "allocations",
  "lines",
]
  ## Count names gate compares: any growth is finding, every one deterministic.
