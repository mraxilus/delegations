## Write calls that nest, inner one first, for each fixer that rewrites one shape of call.
##   Fixer gives routine that finds its calls, and each call holds text that stands in its place.
##   Pass writes each call whose span holds no other, so text of inner one carries outward.
##   Passes follow from count of calls, so no depth of nest is chosen.
##     Each pass writes one call at least, and no rewrite makes new one.
##     So nest of any depth settles in one run of fixer (`suites/test_nests.nim`).
##   Cost: each pass reads source again, so nest of `n` calls reads it `n` times.

{.experimental: "strictFuncs".}

import std/sequtils
import ./[edits, reports, rules]


type Call* = object  ## Define one call that fixer writes in other shape.
  line*: int  ## Locate finding by zero-based line.
  first*: int  ## Locate span that rewrite takes by byte offset.
  after*: int  ## Bound that span by byte offset after it.
  shaped*: string  ## Hold text that stands in place of span; empty where fixer reaches none.
  got*: string  ## Quote call as written.


func isOuter(call: Call, calls: openArray[Call]): bool =
  ## Decide whether span of call holds that of another call of calls.
  calls.anyIt(
    call.first <= it.first and it.after <= call.after and
    it.after - it.first < call.after - call.first
  )


func fixNested*(
  path, source: string;
  rule: Rule;
  find: proc (source: string): seq[Call] {.nimcall, noSideEffect.};
): Fix =
  ## Write each call that `find` gives with rewrite, inner one first, until none is left.
  ##   Report one rewrite of rule for each, in order of their spans within pass.
  result.source = source
  var found = source.find
  for pass in 1..found.len:
    if pass > 1: found = result.source.find
    let
      shaped = found.filterIt(it.shaped.len > 0)
      written = shaped.filterIt(not it.isOuter(shaped))
    if written.len == 0: break
    result = result.chain(Fix(
      source: result.source.applied(
        written.mapIt(Edit(first: it.first, after: it.after, text: it.shaped))
      ),
      fixed: written.mapIt(initReport(path, it.line + 1, rule)),
    ))
