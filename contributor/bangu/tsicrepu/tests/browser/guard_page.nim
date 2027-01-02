## Hold acts of page of speech to what they cost before: `guard_page <browser> <page>`.
##   `tools/page.nim drive` runs it over page that it built (Article IX.6).
##   Each count is exact, so one word of script more in one act fails it (VII.10).
##     Counts are those of one engine, so guard refuses baseline of other Chromium or other Nim.
##   Act that got cheaper fails too, since counts that stand too high would hide later loss.
##   Where change is meant, `nim r tools/build.nim recount` writes them again.
##     Commit then holds each count that moved, and says what it buys (VII.14).
##   Sibling: `rictadni/tests/browser/guard_page.nim`, whose logic this file takes (II.9).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, unittest]

import tallier/guards_page

import ../costs_page


const PATH_PROBES = currentSourcePath().parentDir.parentDir / "probes_page.nim"
  ## Locate program of probes.

let HOST = Host(chromium: paramStr(1), page: paramStr(2))
  ## Hold browser and page that command line names.

disableParamFiltering()  # Else path of browser names no test, and none runs.



suite "Internal: Costs of page of speech":
  test "each act costs what its baseline says":
    let verdict = guardPage(PATH_PROBES, HOST, COSTS)
    var found = verdict.findings
    for change in verdict.cheaper:
      found.add "`" & change.name & "` got cheaper in " & $change.count & "; got `" &
          $change.after & "` for `" & $change.before & "`."
    for finding in found: checkpoint finding
    if found.len > 0: checkpoint "Where change is meant, run `nim r tools/build.nim recount`."
    check found.len == 0
