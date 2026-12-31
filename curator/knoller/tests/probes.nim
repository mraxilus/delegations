## Do once what person waits on knoller for, so `koch check-costs` can count it.
##   Each source here is fixed text, so probe does same work in each run.
##   Rule that asks compiler is left out, since its cost is that of compiler.

{.experimental: "strictFuncs".}

import ../../../contributor/common/tallier/src/tallier/probes
import ../src/knoller


const  #  Fix sources that probes read.
  MODULE = """
## Count things of one kind.

{.experimental: "strictFuncs".}


func sum*(counts: openArray[int]): int =
  ## Add counts of all things.

  # Walk list once, since each thing counts once.
  for count in counts: result += count
"""
    ## Hold module that passes each rule, as most files of run do.
  MODULE_LOOSE = """
## Count things of one kind
import strutils
import sequtils
func sum*( counts:openArray[int] ):int =
  ## Add the counts
  for count in counts :
    result+=count
"""
    ## Hold module that breaks rules which fixers repair, so each round of fix finds work.


var FOUND = 0  ## Hold sum of what probes found, so compiler drops none; they write it.


proc checkClean() {.apart.} =
  ## Check module that passes, as `koch check` and `edit` hook do for each file.
  FOUND += int(checkSource("things.nim", MODULE, Dialect.Module).len == 0)


proc checkLoose() {.apart.} =
  ## Check module that breaks rules, whose findings take their own work.
  FOUND += checkSource("things.nim", MODULE_LOOSE, Dialect.Module).len


proc fixClean() {.apart.} =
  ## Fix module that needs nothing, as `koch fix` does for most files.
  FOUND += formatted("things.nim", MODULE, Dialect.Module).source.len


proc fixLoose() {.apart.} =
  ## Fix module that breaks rules, until it settles.
  FOUND += formatted("things.nim", MODULE_LOOSE, Dialect.Module).source.len


proc main() =
  ## Run each probe once, and leave by failure where answer of one is not that of its source.
  for probe in [checkClean, checkLoose, fixClean, fixLoose]:
    let before = FOUND
    probe()
    if FOUND == before: quit "Each probe must answer its source as text of it asks."


main()
