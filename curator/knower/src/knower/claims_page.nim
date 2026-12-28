## Gather figures that page of knower shows, from logs of claims of tree (#2012).
##   Page draws these and computes none, so suite holds each figure without browser.
##   Delegate is role of branch that wrote claim, as `curator/overseer` or `curator`.
##   Delegate of under `CLAIMS_SHOWN_MIN` judgements takes no row, and page counts such delegates.
##     So does week, whose last one is often young.
##     Cost: new delegate waits for its row, about as long as 10 calls take.
##   Rows stand by count of judgements, from most.
##     Rejected: rows by score, which rank delegates by luck (`PROVENANCE.md`, Measures of
##         forecasts).
##
##   Cost: bands of each group take `RESAMPLES` resamples, so whole takes about 0.5 s in release.

{.experimental: "strictFuncs".}

import std/[algorithm, math, options, sequtils]
import ./[claims_log, claims_map, claims_measures]


type  #  Define figures of page.
  Dot* = object  ## Define dot of curve: judgements whose figures lie close, taken together.
    figure*: float  ## Hold their mean figure.
    share*: float  ## Hold share of them that held.
    count*: int  ## Count them.

  FiguresGroup* = object  ## Define measures of claims of one delegate, or of all.
    name*: string  ## Name role of delegate; empty for all.
    count*: int  ## Count judgements.
    count_ranges*: int  ## Count ranges of 90%.
    held*: float  ## Hold share of judgements held.
    stated*: float  ## Hold mean figure stated.
    gap*: Option[Measure]  ## Hold gap of share held over figure (`gapHeld`).
    order*: Option[Measure]  ## Hold share of pairs in order (`orderPairs`).
    order_true*: Option[float]  ## Hold share that same figures give where each is true.
    gain*: Option[Measure]  ## Hold score over share held before (`gainPast`).
    coverage*: Option[Measure]  ## Hold share of ranges that hold result (`coverage`).
    width*: Option[Measure]  ## Hold width of ranges over width that results ask (`ratioWidth`).
    curve*: seq[PointCurve]  ## Hold curve of shares held (`curveHeld`).
    dots*: seq[Dot]  ## List dots of that curve, from lowest figure.

  FiguresWeek* = object  ## Define measures of claims of all delegates in one week.
    monday*: string  ## Name its Monday, as `2026-12-21`.
    count*: int  ## Count judgements.
    gap*: Option[Measure]  ## Hold gap of share held over figure.
    order*: Option[Measure]  ## Hold share of pairs in order.
    coverage*: Option[Measure]  ## Hold share of ranges that hold result.

  FiguresPage* = object  ## Define every figure that page shows.
    first*: string  ## Name day of first claim.
    last*: string  ## Name day of last claim.
    all*: FiguresGroup  ## Hold measures of all delegates together.
    delegates*: seq[FiguresGroup]  ## List delegates that take row, from most judgements.
    count_small*: int  ## Count delegates of too few judgements for row.
    count_claims_small*: int  ## Count judgements of those delegates.
    weeks*: seq[FiguresWeek]  ## List weeks that take point, from first.
    marks*: MarksChecked  ## Hold check of marks by second reader.


const  #  Fix which groups page shows.
  CLAIMS_SHOWN_MIN* = JUDGEMENTS_FIT_MIN
    ## Count judgements from which delegate or week shows.
    ##   Map of form asks as many, as fewer say little (`claims_map.nim`).
    ##   Band of 30 claims is slightly too narrow already (`PROVENANCE.md`, Measures of forecasts).
  WIDTH_DOT = 0.05
    ## Hold width of figures that one dot of curve joins.
    ##   Choice: ten dots over 50% to 100% stay apart on card of delegate, and twenty overlap.
  EPSILON_STEP = 1e-9  ## Hold figure on edge in its lower step, past rounding of floats.


func dots*(curve: openArray[PointCurve]): seq[Dot] =
  ## Join points of curve whose figures lie in one step of `WIDTH_DOT`, upper end inside.
  ##   Dot shows raw share, which curve smooths, so eye sees how far each group strays.
  var step = -1
  for point in curve:
    let own = max(0, int(ceil((point.figure - 0.5) / WIDTH_DOT - EPSILON_STEP)) - 1)
    if own != step:
      result.add Dot()
      step = own
    let
      before = float(result[^1].count)
      after = before + float(point.count)
    result[^1].figure = (result[^1].figure * before + point.figure * float(point.count)) / after
    result[^1].share = (result[^1].share * before + float(point.hits)) / after
    result[^1].count += point.count


proc figuresGroup(
  name: string, judgements: openArray[JudgementMeasured], numbers: openArray[NumberMeasured]
): FiguresGroup =
  ## Measure judgements and ranges of group; judgements hold one at least.
  let curve = judgements.curveHeld
  FiguresGroup(
    name: name,
    count: judgements.len,
    count_ranges: numbers.len,
    held: judgements.countIt(it.judgement.is_hit) / judgements.len,
    stated: judgements.foldl(a + b.judgement.confidence, 0.0) / float(judgements.len),
    gap: judgements.gapHeld,
    order: judgements.orderPairs,
    order_true: judgements.orderTrue,
    gain: judgements.gainPast,
    coverage: numbers.coverage,
    width: numbers.ratioWidth,
    curve: curve,
    dots: curve.dots,
  )


proc figuresPage*(claims: openArray[Claim]): Option[FiguresPage] =
  ## Gather each figure that page shows; none where claims hold no judgement.
  let
    judgements = claims.judgementsMeasured
    numbers = claims.numbersMeasured
  if judgements.len == 0: return
  var page = FiguresPage(
    first: judgements[0].judgement.date,
    last: judgements[^1].judgement.date,
    all: figuresGroup("", judgements, numbers),
    marks: claims.marksChecked,
  )

  # Measure each delegate of enough claims, and count others.
  for project in judgements.mapIt(it.project).deduplicate:
    let own = judgements.filterIt(it.project == project)
    if own.len < CLAIMS_SHOWN_MIN:
      inc page.count_small
      page.count_claims_small += own.len
    else: page.delegates.add figuresGroup(project, own, numbers.filterIt(it.project == project))
  page.delegates.sort do (a, b: FiguresGroup) -> int:
    result = cmp(b.count, a.count)
    if result == 0: result = cmp(a.name, b.name)

  # Measure each week of enough claims.
  for monday in judgements.mapIt(it.judgement.date.dayMonday).deduplicate(is_sorted = true):
    let own = judgements.filterIt(it.judgement.date.dayMonday == monday)
    if own.len < CLAIMS_SHOWN_MIN: continue
    page.weeks.add FiguresWeek(monday: monday, count: own.len, gap: own.gapHeld,
      order: own.orderPairs, coverage: numbers.filterIt(it.date.dayMonday == monday).coverage)
  some(page)
