## Count nothing, on system where no way to count from import is known, i.e. Windows and macOS.
##   So project that imports tallier builds there too, and reads its times.
##   `ld` of Windows holds `--wrap`, as `counters_program.nim` needs, and nobody tried it.

{.experimental: "strictFuncs".}

import ./measures


type Storage* = object
  ## Define memory that one tally keeps, of which nothing is known here.


func unseen*(): set[Unseen] = {Unseen.Painting}
  ## List work that no figure shows here.


proc readCounts*(into: var Amounts) = discard
  ## Leave each count as it stands, since none is taken here.


template quietly*(body: untyped) = body
  ## Run work of tallier itself, where nothing is counted anyway.


template storing*(storage: var Storage, blocks: int, body: untyped) = body
  ## Run work of tallier itself that keeps memory, where nothing is counted anyway.


template quiet*(work: untyped): untyped = work
  ## Get value of work of tallier itself, where nothing is counted anyway.


proc startCounters*(): tuple[coverage: Coverages, gaps: array[Measure, set[Gap]]] =
  ## Say that time alone can be taken on this system.
  result.coverage[Measure.Time] = Coverage.Whole
  for measure in Measure.Copies..Measure.high: result.gaps[measure] = {Gap.Target}


proc stopCounters*() = discard
  ## Stop nothing, since nothing counts.
