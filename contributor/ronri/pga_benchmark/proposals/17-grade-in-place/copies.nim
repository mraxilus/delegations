## Hold that reads of grade copy nothing on JS backend (`grade-in-place`).
##   Evaluation builds this for Node against changed library at each algebra its claim names.
##   Exit code is verdict: `grade`, `gradeAnti` and `isMixed` call `nimCopy` nowhere.
##   Counts each `nimCopy` call, nested ones too, so count is that of whole read.
##   Each read binds its result by `let`, which copies nothing where value comes from call.
##   At pin, each read of k-vector copies option twice, and option holds two fields.
##     So `grade` and `isMixed` count 6 calls there, and `gradeAnti` counts 12.
##   Counter mirrors that of `copies.nim` in P14, and of `laws.nim` in P18; fix to one reaches
##     each.

{.experimental: "strictFuncs".}

import std/[options, strformat]

import pga


var COPIES {.exportc: "copiesCounted".}: int
  ## Count `nimCopy` calls since last reset.
  ##   Mutable, since wrapper below adds to it at each call.

{.emit: """
if (typeof nimCopy === "function") {
  var nimCopyCounted = nimCopy;
  nimCopy = function(dest, src, ti) { copiesCounted += 1; return nimCopyCounted(dest, src, ti); };
}
""".}


var  # Collect each read that copies, and count reads held; `main` prints both.
  FAILURES: seq[string]  ## Collect label of each read that copies.
  HELD = 0  ## Count reads held.


template hold(label: string, read: untyped) =
  ## Hold one read to no copy at all.
  block:
    COPIES = 0
    let
      value {.used.} = read  # `read` alone runs; no code consumes value.
      copies = COPIES
    HELD.inc
    if copies != 0: FAILURES.add label & ": " & $copies & " copies"


proc main() =
  ## Hold each read on zero, on each basis alone, on mixed element, and on whole grades.
  var elements = @[(name: "zero", m: default(Multivector))]
  for b in Basis:
    var m: Multivector
    m[b] = 1
    elements.add (name: "basis " & $ord(b), m: m)
  var mixed: Multivector
  for b in Basis: mixed[b] = 1
  elements.add (name: "mixed", m: mixed)
  for i in 0..DIMENSIONS:  # Read k-vector of several coefficients too, so walk goes past first.
    var vector: Multivector
    for b in Basis:
      if b.grade == Grade(i): vector[b] = 1
    elements.add (name: "grade " & $i, m: vector)

  # Hold counter first: assignment between slots must count, or counts below read nothing.
  var slots = [some(Grade.low), none(Grade)]
  COPIES = 0
  slots[1] = slots[0]
  doAssert COPIES > 0, &"Assignment between slots counts copies; got `{COPIES}` for `slots`."

  for i in 0..<elements.len:
    template m: untyped = elements[i].m
      ## Alias element `i`, since binding would copy it.
    hold(elements[i].name & " grade"): m.grade
    hold(elements[i].name & " gradeAnti"): m.gradeAnti
    hold(elements[i].name & " isMixed"): m.isMixed

  for failure in FAILURES: echo failure
  if FAILURES.len > 0: quit 1
  echo DIMENSIONS, "D, conformal ", IS_CONFORMAL, ": ", HELD, " reads of grade copy nothing."


main()
