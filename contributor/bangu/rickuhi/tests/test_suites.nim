discard """
action: run
cmd: "nim c --hints:off -d:testing -d:nimUnittestOutputLevel:PRINT_FAILURES $options $file"
matrix: "-d:release"
"""
## Run every suite under `suites/` as one program, so parser and standard library compile once.
##   Shape of `curator/overseer/tests/test_suites.nim`, which STYLE.md §6 names as worked example.
##   Written again here, since project imports nothing of curator's.
##   So fix to one is finished only when other is checked (Article II.9).
##   Suite stays own module, imported rather than included, so helpers of two suites never clash.
##   Each still runs alone: `nim r tests/suites/test_<module>.nim`.
##   Import list is read from directory at compile time, never written: suite added is run.
##   Abort define is left out, so every failing test reports in one run, not first alone.
##   Cost: compile error in one suite stops every suite.
##   Stub builds with `-d:release`, which keeps checks of bounds and drops trace of stack.
##     Parser reads thousands of texts here, so debug build runs far longer.
##       `suites/test_laws.nim` runs 83 s in debug and 19 s in release, on 2026-12-22 on four cores.

{.warning[UnusedImport]: off.}  # Suite runs for effect and exports nothing.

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
