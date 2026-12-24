discard """
action: run
cmd: "nim c --hints:off -d:testing -d:tallier.is_clock_simulated=true $options $file"
matrix: "-d:release; -d:release -d:nimAllocStats; -d:release -d:useMalloc; --stackTrace:on; --mm:refc --threads:off -d:nimAllocStats"
"""
## Run every suite that compiled program can run, as one program, under each allocator.
##   So standard library and `std/unittest` compile once rather than once per suite (STYLE.md §6).
##   Counts depend on build, so each row of matrix is configuration of same suites (IX.7).
##     Fourth one is build with checks and no optimiser, as `koch test` of importer makes it.
##     Last one has collector that counts no block, and no thread, so memory held is whole there.
##   Suite stays own module, imported rather than included, so private helpers of two suites
##       never clash.
##   Import list is read from directory at compile time, never written: suite added is run.
##     Suites of page run in `test_page.nim`, since they need JavaScript.
##   Clock is simulated, for figures of time to be exact; `test_clock.nim` reads real one (IX.12).

{.warning[UnusedImport]: off.}  # suite runs for effect and exports nothing

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, macros, os, strutils]


const SUITES_PAGE = ["test_counters_page.nim", "test_pages.nim"]
  ## List suites that `test_page.nim` runs in place of this stub.


macro importSuites(): untyped =
  ## Import each `suites/test_*.nim` but those of page, sorted, by absolute path.
  ##   Relative path resolves against `macros.nim` rather than this file.
  let directory = currentSourcePath().parentDir / "suites"
  var names: seq[string]
  for kind, name in walkDir(directory, relative = true):
    if kind != pcFile or not name.startsWith("test_") or not name.endsWith(".nim"): continue
    if name notin SUITES_PAGE: names.add name
  names.sort
  result = newStmtList()
  for name in names: result.add nnkImportStmt.newTree(newLit(directory / name))


importSuites()
