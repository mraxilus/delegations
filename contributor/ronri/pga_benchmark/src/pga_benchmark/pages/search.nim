## Decide which docket rows search box shows; shared by page script and suites.
##   Row shows while its words hold every word typed, so more words narrow, never widen.
##   Case folds in ASCII alone, as row words do (`docket.nim`), so both sides fold alike.
##   Typed text is split once for each key, and then read by every row.

{.experimental: "strictFuncs".}

import std/strutils


func toWords*(typed: string): seq[string] = typed.toLowerAscii.splitWhitespace
  ## Split typed text into words that rows are held to, case folded in ASCII.


func isFound*(words_row: string; words: openArray[string]): bool =
  ## Decide whether row shows: its words hold every word typed.
  for word in words:
    if word notin words_row: return false
  true
