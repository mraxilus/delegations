## Measure how far plan carries each rig sweep from rest, at band of its hold.
##   Figures are floors that law of planned sweep holds rig's recording to.
##     Floors stand in `tests/suites/test_asks.TURNS_PLANNED`.
##
##   Instrument run by hand (`tools/build.nim floors`), never by suite.
##     Each way plans every style on every core.
##     Both chains alone planned 64 paths in 377 s on four cores, measured 2026-10-12.
##     Law reads floors as figures, so this is how they are read again.
##   Asks `walk.plannedWay` of each sweep rig viewer plays (`rig.SHOWN`), as rig's recording does.
##     It asks at band of sweep's hold, and way sweep plays.
##     That way is positive (`seen.shown`), through swan its card draws (`rig.sweptSwan`).
##   Prints one row of `TURNS_PLANNED` for each sweep, keyed by card and level as table keys it.
##     Row then names style and start of its path, so floor and its source are read off one run.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, strformat]

import ../simulation/[body, rig, walk]
from ../simulation/plan import Style
from ../simulation/words import LUT_WORD_BY_BAND
from ../src/dance_ontology/measure import Metres, Radians
from ./rig {.all.} import SHOWN, sweptSwan, toLinks


func indexStyle(style: Style): Option[int] =
  ## Find which of `STYLES` planner went about turn by, where one is.
  ##   Exact, angle and length too: planner copies its style from that table, to last bit.
  ##   Every field is compared, so field added to `Style` is compared too.
  for k, candidate in STYLES:
    var is_same = true
    for a, b in fields(candidate, style):
      when a is Radians | Metres: is_same = is_same and float(a) == float(b)
      else: is_same = is_same and a == b
    if is_same: return some(int(k))


proc main() =
  ## Plan each rig sweep toward `walk.MOST` at band of its hold, follow turning, and print its
  ##     row.
  keepAnswers()
  for cut in SHOWN:
    let
      links = cut.toLinks
      way = plannedWay(HUMAN, cut.band, links, Body.Two, MOST, STEP, cut.is_away, Body.Two,
                       sweptSwan(links))
      style = indexStyle(way.path.problem.style)
      style_shown = (if style.isSome: $style.get else: "none")
      floor =
        if way.found_rest and not way.is_stopped: "MOST"
        else: &"{float(turnsHeld(way)):.4f}'turnsSimulation"
    echo &"(card: \"{cut.name} · {LUT_WORD_BY_BAND[cut.band]}\", positive: {floor}),  # style " &
        &"{style_shown} from {float(way.apart):.3f} m, {way.moments.len} moments"


when isMainModule:
  main()
