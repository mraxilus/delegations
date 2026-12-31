## Hold acts of page to what they cost before: `guard_page <browser> <page>`.
##   `tools/build.nim drive` runs it over page that it built (Article IX.6).
##   Each count is exact, so one word of script more in one act fails it (VII.10).
##     Counts are those of one engine, so guard refuses baseline of other Chromium or other Nim.
##   Where change is meant, `nim r tools/build.nim baseline` writes them again.
##     Commit then holds each count that moved, and says what it buys (VII.14).
##   Fault planted here shows that guard names one: calls, which no engine tells page itself.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, sequtils, strutils, unittest]

import pkg/tallier/guards_page

import ../costs_page


const PATH_PROBES = currentSourcePath().parentDir.parentDir / "probes_page.nim"
  ## Locate program of probes.

let HOST = Host(chromium: paramStr(1), page: paramStr(2))
  ## Hold browser and page, which every test here shares.

disableParamFiltering()  # Else path of browser names no test, and none runs.


suite "Costs of page":
  test "each act costs no more than its baseline":
    let found = guardPage(PATH_PROBES, HOST, COSTS).findings
    for finding in found: checkpoint finding
    if found.len > 0: checkpoint "Where change is meant, run `nim r tools/build.nim baseline`."
    check found.len == 0


  test "guard names planted call in tight loop, in each count that calls raise":
    var baseline = COSTS
    baseline.flags.add " -d:probes.fault=Called"
    let dearer = guardPage(PATH_PROBES, HOST, baseline).dearer
    check dearer.anyIt(it.name.startsWith("drawLace") and it.count == CountPage.CallsInside)
