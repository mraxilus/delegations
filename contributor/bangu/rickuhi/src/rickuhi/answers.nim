## Read number that model wrote in its answer, so that each backend takes same one.
##   JavaScript has one kind of number, so `JSON.parse` reads `1.0` as `1`.
##     So number is whole where its value is, however model wrote it.
##   `getInt` of `std/json` raises error there past 32 bits, which no caller expects.
##     So bounds come first, in 64 bits, and number past them is none.
##   Cost: text that is no JSON still parts backends.
##     Native code forgives comma before brace, comment and tab in string, and JavaScript refuses.

{.experimental: "strictFuncs".}

import std/[json, math, options]


func whole*(node: JsonNode, bounds: Slice[int]): Option[int] =
  ## Read whole number within bounds; none where node is absent, or holds anything else.
  if node.isNil: return
  case node.kind
  of JInt:
    let number = node.getBiggestInt
    if number in BiggestInt(bounds.a)..BiggestInt(bounds.b): return some(int(number))
  of JFloat:
    let number = node.getFloat
    if number == trunc(number) and number in float(bounds.a)..float(bounds.b):
      return some(int(number))
  else: discard
