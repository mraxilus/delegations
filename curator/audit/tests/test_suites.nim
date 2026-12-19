discard """
action: run
cmd: "nim c --hints:off -d:testing -d:nimUnittestOutputLevel:PRINT_FAILURES $options $file"
"""
## Run every suite under `suites/` as one program.
##   So standard library and `std/unittest` compile once rather than once per suite (STYLE.md §6).
##   Copied as `curator/knoller/tests/test_suites.nim` and `curator/assayer/tests/test_suites.nim`.
##   Copied as `curator/crier/tests/test_suites.nim` and `curator/bouncer/tests/test_suites.nim`.
##   Copied as `curator/knower/tests/test_suites.nim`.
##     Fix to one is finished only when each other is checked (Article II.9).
##   Suite stays own module, imported rather than included, so private helpers of two suites
##       never clash.
##     Each still runs alone: `nim r tests/suites/test_<module>.nim`.
##   Import list is read from directory at compile time, never written: suite added is run.
##   Abort define is left out, so every failing test reports in one run, not first alone.
##
##   Rejected:
##     One testament target per suite.
##       I.e. one compile of standard library per suite, about three times joined time warm
##           (PROVENANCE.md, Figures).
##     Same targets run four at once, about one fifth faster warm on four cores, but they share
##         `testresults/` and interleave output (PROVENANCE.md, Tests).
##     Testament's `joinable` megatest, which `pattern` never reads.
##   Cost: compile error in one suite, or exception raised outside `test`, stops every suite.

{.warning[UnusedImport]: off.}  # suite runs for effect and exports nothing

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, macros, os, strutils]


macro importSuites(): untyped =
  ## Import each `suites/test_*.nim`, sorted, by absolute path.
  ##   Relative path resolves against `macros.nim` rather than this file.
  let directory = currentSourcePath().parentDir / "suites"
  var names: seq[string]
  for kind, name in walkDir(directory, relative = true):
    if kind == pcFile and name.startsWith("test_") and name.endsWith(".nim"): names.add name
  names.sort
  result = newStmtList()
  for name in names: result.add nnkImportStmt.newTree(newLit(directory / name))


importSuites()
