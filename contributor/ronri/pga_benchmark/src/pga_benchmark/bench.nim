## Run every measurand of this algebra and write measurements as JSON: `bench <output.json>`.
##   Entry point driver compiles once per configuration, with `-d:release` for timings. It
##   compiles again with `-d:nimAllocStats` for allocation counts. Every library operation is
##   reached from here, and Nim emits only reached procedures. So same build's nimcache is
##   what inspector reads.
##   Prints one line per measurand and sink's checksum, so run is legible without JSON.
##
##   Cost: pools fill once (seeded), then `measureCatalogue` walks catalogue. JSON writing is
##     tool side and allocates after every measurement is taken.

{.experimental: "strictFuncs".}

when compileOption("profiler"): import std/nimprof

import std/[json, math, os, strutils]

import pga

import ./[catalogue, clock, kinds, measurements, pools, report]


const NAME_ALGEBRA = (if IS_CONFORMAL: "cga" else: "rga") & $DIMENSIONS & "d"
  ## Name algebra this build measures; umbrella spells same, kept here to stay entry.


func nodeMeasurement(f: Measurement): JsonNode =
  ## Build one implementation's measurement; absent implementation is `null`.
  if not f.is_measured: return newJNull()
  %*{
    "ns_median": f.ns_median,
    "ns_min": f.ns_min,
    "clock": f.clock.round(2),
    "allocations": f.allocations,
    "share_nan": f.share_nan,
  }


proc clockRead(): float =
  ## Read median clock that measurands of library ran at, in cycles per nanosecond.
  var clocks: seq[float]
  for measurement in MEASUREMENTS[Implementation.Library]: clocks.add measurement.clock
  clocks.median.round(2)


proc documentBench(): JsonNode =
  ## Gather every measurand's measurements into `bench` document.
  result = document(
    "runtime",
    nodeAlgebra(NAME_ALGEBRA, DIMENSIONS, IS_CONFORMAL, SIZE_MULTIVECTOR),
    takenNow(),
  )
  result["taken"]["rounds"] = %ROUNDS
  result["taken"]["objects"] = %OBJECTS
  result["taken"]["is_allocation_measured"] = %isAllocationMeasured()
  result["taken"]["clock"] = %CLOCK_TIMES
  result["taken"]["clock_read"] = %clockRead()
  var measurands = newJObject()
  for index, measurand in CATALOGUE:
    measurands[measurand.id] = %*{
      "symbol": measurand.symbol,
      "arity": int(measurand.arity),
      "library": nodeMeasurement(MEASUREMENTS[Implementation.Library][index]),
      "reference": nodeMeasurement(MEASUREMENTS[Implementation.Reference][index]),
      "dense": nodeMeasurement(MEASUREMENTS[Implementation.Dense][index]),
    }
  result["measurands"] = measurands


proc isAllocationCounted(): bool =
  ## Prove allocation counter moves, so zero counts below mean zero and not inert gauge.
  let before = getAllocStats()
  var control = newSeq[float](8)
  control[0] = 1.0
  let after = getAllocStats()
  SINK += control[0]
  countAllocations(after - before) > 0


proc main(): int =
  ## Fill pools, run measurands, print measurements, write JSON to path given.
  if paramCount() != 1:
    stderr.write "Usage: bench <output.json>\n"
    return 2
  fillPools(0)
  if isAllocationMeasured() and not isAllocationCounted():
    stderr.write "Allocation counter inert under -d:nimAllocStats; refusing to report.\n"
    return 1
  measureCatalogue()
  echo "algebra ", NAME_ALGEBRA, " objects ", OBJECTS, " rounds ", ROUNDS, " allocation gauge ",
    (if isAllocationMeasured(): "live" else: "off")
  for index, measurand in CATALOGUE:
    let
      l = MEASUREMENTS[Implementation.Library][index]
      r = MEASUREMENTS[Implementation.Reference][index]
      d = MEASUREMENTS[Implementation.Dense][index]
    var line = measurand.id.alignLeft(34) & formatFloat(l.ns_median, ffDecimal, 2).align(9) & " ns"
    if r.is_measured:
      line.add "  reference " & formatFloat(r.ns_median, ffDecimal, 2).align(8) & " ns"
    if d.is_measured:
      line.add "  dense " & formatFloat(d.ns_median, ffDecimal, 2).align(8) & " ns"
    if l.allocations > 0: line.add "  allocations " & $l.allocations
    if l.share_nan > 0.0: line.add "  nan " & formatFloat(l.share_nan, ffDecimal, 2)
    echo line
  echo "checksum ", SINK
  writeFile(paramStr(1), pretty(documentBench()) & "\n")
  0


when isMainModule:
  quit main()
