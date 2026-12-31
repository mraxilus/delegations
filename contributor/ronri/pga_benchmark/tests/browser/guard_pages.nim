## Hold acts of one page to what they cost before: `guard_pages <browser> <page>`.
##   `tools/verbs.nim` compiles it once, then runs it over each page that it built (Article IX.6).
##   File of page names its probes and its counts, so `docket.html` takes those of `docket`.
##   Each count is exact, so one more forced layout in one act fails it (VII.10).
##     Counts are those of one engine, so guard refuses baseline of other Chromium or other Nim.
##   Act that got cheaper fails too, since counts that stand too high would hide later loss.
##   Where change is meant, `nim r tools/build.nim recount` writes counts again.
##     Commit then holds each count that moved, and says what it buys (VII.14).
##     Edit of proposal is such change, since page that ships holds one card more to style.
##   Sibling: `curator/teacher/tests/browser/guard_page.nim`, which does so for one page (II.9).

{.experimental: "strictFuncs".}

when compileOption("profiler"): import std/nimprof

import std/[os, strformat, unittest]

import tallier/guards_page

import ../[costs_docket, costs_progress, costs_proposals]


const PATH_TESTS = currentSourcePath().parentDir.parentDir  ## Locate programs of probes.

let  #  Hold browser and page that command line names.
  HOST = Host(chromium: paramStr(1), page: paramStr(2))
  NAME = HOST.page.splitFile.name  ## Name page, as its probes and its counts are named.

disableParamFiltering()  # Else path of browser names no test, and none runs.


proc baseline(name: string): BaselinePage =
  ## Give counts of page by its name.
  case name
  of "docket": costs_docket.COSTS
  of "progress": costs_progress.COSTS
  of "proposals": costs_proposals.COSTS
  else: raise newException(ValueError, &"Page should have counts of its own; got `{name}`.")


suite "Costs of pages":
  test &"each act of {NAME} costs what its baseline says":
    let verdict = guardPage(PATH_TESTS / &"probes_{NAME}.nim", HOST, NAME.baseline)
    var found = verdict.findings
    for change in verdict.cheaper:
      found.add &"`{change.name}` got cheaper in {change.count}; got `{change.after}` for " &
          &"`{change.before}`."
    for finding in found: checkpoint finding
    if found.len > 0: checkpoint "Where change is meant, run `nim r tools/build.nim recount`."
    check found.len == 0
