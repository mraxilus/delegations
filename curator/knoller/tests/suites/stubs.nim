## Stand in for parser of code's compiler in suites, so they run with no compiler.
##   Each candidate group is proven but one `REJECTED` names, as commit `27763495` answered
##       each (2026-10-05).
##   `test_proofs.nim` and `test_regressions.nim` hold verdicts to parser of pin itself.
##   Group is named by text alone, so suite writing one text twice gets one verdict for both.

{.experimental: "strictFuncs".}

import std/[sequtils, tables]
import ../../src/knoller/[chain, parentheses, proofs, reports]


const  #  Hold groups that parser rejects, and bound rounds of asking.
  REJECTED* = [
    "(1)",  # `-1` lexes one literal
    "(■m)",  # `■m.x` reads `■(m.x)`
    "(|∙ x)",  # after command head, `|∙` reads binary
    "(PAIRS[task.pair][0])",  # sigil `@` binds name before index (#539)
    "(x.items)",
    "(f(a))",
    "(x[0])",
    "(x[i])",
  ]
    ## List text of each group parser of commit `27763495` reads otherwise without it.
  ASKS_MAX* = 8  ## Bound rounds of asking, as `command.nim` takes.


func stubbed*(source: string): seq[int] =
  ## Answer source as stub parser: offset of `(` of each candidate group `REJECTED` does not name.
  source.groupsCandidate.filterIt(it.got notin REJECTED).mapIt(it.opening[0])


func proverStub*(sources: seq[string]): Proving =
  ## Answer each source as stub parser, as compiler would in one run.
  Proving(answers: sources.mapIt(it.stubbed))


func proverFailing*(sources: seq[string]): Proving =
  ## Answer as compiler that does not run: none proven, with failure.
  Proving(answers: newSeq[seq[int]](sources.len), failure: "Compiler ran no probe; got `x`.")


func proofsStub*(path, source: string; dialect: Dialect): Proofs =
  ## Answer source as given, and each source chain asks while it fixes source, by stub parser.
  ##   Repeat until chain asks nothing more.
  result.answers[source] = source.stubbed
  for ask in 1 .. ASKS_MAX:
    let asked = formatted(path, source, dialect, result).asked
    if asked.len == 0: break
    for each in asked: result.answers[each] = each.stubbed
