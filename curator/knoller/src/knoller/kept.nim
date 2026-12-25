## Keep last text that each thread read, with what reading gave, so text read again scans once.
##   Each check and fixer takes text alone, and most fixers leave it as it was.
##     So without it, each of them scans same text again (`PROVENANCE.md`, Kept readings).
##   Key is text itself, compared whole, so no two texts share reading.
##     Texts of one file differ by few bytes, so length or hash would alias.
##   Each thread keeps its own, so none waits, and none reads what other thread writes.
##   Public reader answers with copy, as `tokens` does, since expression can hold two readings.
##     Lent, both sides of `a.tokens == b.tokens` would name one place, so text compares as equal.
##   Public reader asks its scanner while Nim compiles, as no variable of thread stands there.
##
##   Rejected: reading as argument of each check and fixer, in place of its text.
##     No state would stand at module level then.
##     But each public routine of each rule would change, and so would each call in suites and
##         in `curator/overseer`.
##   Rejected: table of many texts, since rule after rule reads same text.
##     One text answers all but few calls (`PROVENANCE.md`, Kept readings).
##   Cost: state at module level, one variable for each kind of reading.
##   Cost: thread that ends frees no reading, so run holds one of each kind for each thread that
##       it started (`PROVENANCE.md`, Kept readings).

{.experimental: "strictFuncs".}


type Kept*[T] = object  ## Define last text that thread read, beside what reading gave.
  source: string  ## Hold text whole, as key.
  reading: T  ## Hold what reader made of it.
  count: int
    ## Count readings made, `0` before first, whose key would read as empty text.
    ##   Suite reads it, so rule that scans text again fails there (`test_kept.nim`).


func read*[T](
  kept: var Kept[T]; source: string; reader: proc (source: string): T {.nimcall, noSideEffect.}
): lent T =
  ## Read source through reader, unless it is text that stands kept.
  if kept.count == 0 or kept.source != source:
    kept.reading = reader(source)
    kept.source = source
    inc kept.count
  kept.reading
