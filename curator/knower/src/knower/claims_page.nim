## Gather figures that page of knower shows, from logs of claims of tree (#2012).
##   Page draws these and computes none, so suite holds each figure without browser.
##   Row joins every delegate of one role, as `curator/overseer` or `curator`.
##     Role is that of branch that wrote claim.
##   Role of under `CLAIMS_MEASURE_MIN` judgements takes no row, and page counts such roles.
##     So does week, whose last one is often young.
##     Cost: new role waits for its row, about as long as 10 calls take.
##   Rows stand by count of judgements, from most.
##     Rejected: rows by score, which rank roles by luck (`PROVENANCE.md`, Measures of forecasts).
##   Page reads rows of logs alone, and counts claims that roll moved into prior.
##     Prior keeps no day, call or figure of claim, so no band and no curve can read it.
##
##   Cost: bands of each group take `RESAMPLES` resamples, so whole takes about 0.5 s in release.

{.experimental: "strictFuncs".}

import std/[algorithm, math, options, sequtils]
import ./[claims_log, claims_map, claims_measures]


type  #  Define figures of page.
  FiguresGroup* = object  ## Define measures of claims of one role, or of all.
    name*: string  ## Name role; empty for all.
    count*: int  ## Count judgements.
    count_ranges*: int  ## Count ranges of 90%.
    held*: float  ## Hold share of judgements held.
    stated*: float  ## Hold mean figure stated.
    gap*: Option[Measure]  ## Hold gap of share held over figure (`gapHeld`).
    order*: Option[Measure]  ## Hold share of pairs in order (`orderPairs`).
    gain*: Option[Measure]  ## Hold score over share held before (`gainPast`).
    coverage*: Option[Measure]  ## Hold share of ranges that hold result (`coverage`).
    dots*: seq[Dot]  ## List dots of its curve of shares held, from lowest figure (`dotsHeld`).

  FiguresWeek* = object  ## Define measures of claims of all delegates in one week.
    monday*: string  ## Name its Monday, as `2026-12-21`.
    count*: int  ## Count judgements.
    gap*: Option[Measure]  ## Hold gap of share held over figure.
    order*: Option[Measure]  ## Hold share of pairs in order.
    coverage*: Option[Measure]  ## Hold share of ranges that hold result.

  FiguresPage* = object  ## Define every figure that page shows.
    first*: string  ## Name day of first claim.
    last*: string  ## Name day of last claim.
    count_rolled*: int  ## Count judgements that roll moved into prior, which no figure reads.
    last_rolled*: string  ## Name last day of those judgements; empty where no log rolled.
    all*: FiguresGroup  ## Hold measures of all delegates together.
    roles*: seq[FiguresGroup]  ## List roles that take row, from most judgements.
    count_small*: int  ## Count roles of too few judgements for row.
    count_claims_small*: int  ## Count judgements of those roles.
    weeks*: seq[FiguresWeek]  ## List weeks that take point, from first.
    marks*: MarksChecked  ## Hold check of marks by second reader.


proc figuresGroup(
  name: string, judgements: openArray[JudgementMeasured], numbers: openArray[NumberMeasured]
): FiguresGroup =
  ## Measure judgements and ranges of group; judgements hold one at least.
  FiguresGroup(
    name: name,
    count: judgements.len,
    count_ranges: numbers.len,
    held: judgements.countIt(it.judgement.is_hit) / judgements.len,
    stated: judgements.foldl(a + b.judgement.confidence, 0.0) / float(judgements.len),
    gap: judgements.gapHeld,
    order: judgements.orderPairs,
    gain: judgements.gainPast,
    coverage: numbers.coverage,
    dots: judgements.dotsHeld,
  )


proc figuresPage*(
  claims: openArray[Claim], count_rolled = 0, last_rolled = ""
): Option[FiguresPage] =
  ## Gather each figure that page shows; none where claims hold no judgement.
  let
    judgements = claims.judgementsMeasured
    numbers = claims.numbersMeasured
  if judgements.len == 0: return
  var page = FiguresPage(
    first: judgements[0].judgement.date,
    last: judgements[^1].judgement.date,
    count_rolled: count_rolled,
    last_rolled: last_rolled,
    all: figuresGroup("", judgements, numbers),
    marks: claims.marksChecked,
  )

  # Measure each role of enough claims, and count others.
  for project in judgements.mapIt(it.project).deduplicate:
    let own = judgements.filterIt(it.project == project)
    if own.len < CLAIMS_MEASURE_MIN:
      inc page.count_small
      page.count_claims_small += own.len
    else: page.roles.add figuresGroup(project, own, numbers.filterIt(it.project == project))
  page.roles.sort do (a, b: FiguresGroup) -> int:
    result = cmp(b.count, a.count)
    if result == 0: result = cmp(a.name, b.name)

  # Measure each week of enough claims.
  for monday in judgements.mapIt(it.judgement.date.dayMonday).deduplicate(is_sorted = true):
    let own = judgements.filterIt(it.judgement.date.dayMonday == monday)
    if own.len < CLAIMS_MEASURE_MIN: continue
    page.weeks.add FiguresWeek(monday: monday, count: own.len, gap: own.gapHeld,
      order: own.orderPairs, coverage: numbers.filterIt(it.date.dayMonday == monday).coverage)
  some(page)


proc figuresTree*(root: string): Option[FiguresPage] =
  ## Gather each figure of logs of tree, and count judgements of delegates that their priors hold.
  var
    claims: seq[Claim]
    count_rolled = 0
    last_rolled = ""
  for log in root.logsTree:
    claims.add log.claimsCounted
    if log.prior.isNone: continue
    last_rolled = max(last_rolled, log.prior.get.date_last)
    for tally in log.prior.get.tallies:
      if tally.marker == Marker.Delegate and tally.kind != KIND_PICK: count_rolled += tally.count
  claims.figuresPage(count_rolled, last_rolled)
