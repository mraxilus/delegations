## Hold fixer of nested calls to law of `nests.nim` header: one run settles nest of any depth.
##   Each fixer that rewrites calls so is held to nest of its own shape of call.
##   Domain: every depth up to `DEPTH_HELD`, and several nests on one line, of unlike depths.

{.experimental: "strictFuncs".}

import std/[sequtils, strutils, unittest]
import ../../src/knoller/[generations, nests, prefixes, reports, rules, targets]


const DEPTH_HELD = 20
  ## Bound depth of nest held, past 16 that bound of 8 passes, in two rounds of chain, once reached.

type Nest = object  ## Define fixer of nested calls, beside one nest as given and as fixed.
  fix: proc (path, source: string): Fix {.nimcall, noSideEffect.}
  given: proc (depth: int): string {.nimcall, noSideEffect.}  ## Write nest of depth, unfixed.
  wanted: proc (depth: int): string {.nimcall, noSideEffect.}  ## Write same nest, fixed.


func nestPrefix(depth: int): string =
  ## Write `to<Target>` calls by dot, each around compound argument that holds last.
  result = "(a + b).toX"
  for _ in 2..depth: result = "(" & result & " + c).toX"


func nestPrefixFixed(depth: int): string =
  ## Write same calls as prefix calls.
  result = "toX(a + b)"
  for _ in 2..depth: result = "toX(" & result & " + c)"


const NESTS = [
  Nest(fix: fixPrefixes, given: nestPrefix, wanted: nestPrefixFixed),
  Nest(
    fix: fixTargets,
    given: func (depth: int): string = "toX(".repeat(depth) & "a" & ")".repeat(depth),
    wanted: func (depth: int): string = "a" & ".toX".repeat(depth),
  ),
  Nest(
    fix: fixGenerations,
    given: func (depth: int): string = "a" & ".emitX(c)".repeat(depth),
    wanted: func (depth: int): string = "emitX(".repeat(depth) & "a" & ", c)".repeat(depth),
  ),
]
  ## List each fixer that `fixNested` runs, with nest of its own shape of call.



suite "Internal: Nested Calls":
  test "one run of fixer settles nest of any depth, one report for each call":
    # Case as found (#1980): fixer took 8 passes, so its run left outer call of nest of 9.
    #   Chain left file of nest of 17 as written, and named it unsettled.
    for nest in NESTS:
      for depth in 1..DEPTH_HELD:
        let fix = nest.fix("a.nim", "let m = " & nest.given(depth) & "\n")
        check fix.source == "let m = " & nest.wanted(depth) & "\n"
        check fix.fixed.len == depth and fix.fixed.allIt(it.line == 1)
        check nest.fix("a.nim", fix.source).fixed.len == 0


  test "nests of unlike depths on one line each settle, and text around them stays":
    for nest in NESTS:
      for (a, b) in [(1, 2), (3, 1), (2, DEPTH_HELD)]:
        let fix = nest.fix(
          "a.nim", "let z = 1\ncheck f(" & nest.given(a) & ", " & nest.given(b) & ")\n"
        )
        check fix.source == "let z = 1\ncheck f(" & nest.wanted(a) & ", " & nest.wanted(b) & ")\n"
        check fix.fixed.len == a + b and fix.fixed.allIt(it.line == 2)


  test "call that no fixer reaches stays, and ends passes":
    func find(source: string): seq[Call] = @[Call(first: 0, after: 1, got: source)]
      ## Find one call with no rewrite, in any source.
    let fix = fixNested("a.nim", "x\n", Rule.CallGeneration, find)
    check fix.source == "x\n" and fix.fixed.len == 0
