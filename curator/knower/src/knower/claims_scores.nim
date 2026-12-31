## Judge each claim of logs of claims as Metaculus scores it, and give figures of each group (#964).
##   Baseline score of claim is `100 × (ln p − ln 0.5) / ln 2`, as #964 gives it.
##     `p` is confidence of hit, and one minus it of miss.
##     Claim annulled, waiting or unmarked takes none.
##     So does confidence at 0 or 1, or outside them.
##   Decision that ruling resolves scores as Metaculus scores question of several outcomes
##       (#1435).
##     Score is `100 × ln(N p) / ln N`, for `N` options and chance `p` of option ruled.
##       Source is `score_math.py` of Metaculus at `a88d843`, as its function of baseline score
##           gives it.
##     So two options score as claim of yes or no, and even chances score 0.
##     Chance under 1% scores as 1%, least whole percent above 0 (`FLOOR_CHANCE`, choice).
##       Source sets no floor, and chance of 0% would score minus infinity.
##     Chance of option ruled outside 0 to 1 takes none.
##     Band reads its top option as claim of yes or no, at its chance.
##   Number scores as Metaculus scores continuous question, from its source at `8e413fb`.
##     `D2 a` of #964 rules so (comment 7189788889).
##     So it takes no baseline score, and no band.
##     Each step copies step of source, and their join is choice (comment 7189682360).
##       Curve of form of percentiles takes floor that Metaculus puts on slider alone.
##   Unit of number is one its row names, as cells of estimate give it.
##     Else it is one its text names, for row written before row held unit.
##       Text names it as `tokens` that opens it, or `Count:` that labels it (`unitText`).
##   Unit fixes range on logarithm above zero point, with each bound open or closed:
##     Curve runs straight between percentiles at 201 places (`generateQuantileContinuousCdf`).
##     Curve takes these (`standardizeCdf`):
##       Floor of 1% of even spread.
##       Least mass beyond each open bound.
##       Cap of 0.2 for each of 200 buckets.
##     Curve scores `100 × ln(m / b) / 2` for mass `m` of bucket of outcome (`score_math.py`).
##     Outcome beyond closed bound takes none.
##     So does curve whose step lies under 0.01 / 200 or above 0.59, as form of percentiles
##         refuses it (`validateUserQuantileData`).
##   Confidence of number is mass between its outer two percentiles, so it places them:
##     5th and 95th at 0.9, as Architect asks on #964 (comment 7191274618).
##     10th and 90th at 0.8 of earlier row.
##   Track record counts claims of each band of confidence, by percentage rounded.
##     Bands run from 51% to 60% and on in steps of 10 to 98%.
##     Claim under 50% first turns to its other side, as `D3 c` of #964 rules (comment 7191274618).
##       So hit at 20% counts as miss at 80%.
##     Confidence of 50% or above 98% falls in nearest band.
##   Each band gives count, share of hits, and 90% credible band of share.
##     Credible band is 5th and 95th percentiles of Beta posterior from uniform prior.
##     Posterior is `Beta(hits + 1, misses + 1)`.
##   Each level of table of base rates counts each judgement of its row, lowest of call too.
##     Delegate starts each claim from its cell there, as `#1962D2 a` rules; legend says so.
##   Kind of `JUDGEMENTS_SPLIT_MIN` judgements of each form takes row for each form.
##     One row of `reviewer` mixed forms: at 71% to 80%, `none` held 118 of 177, `some` 195 of 210.
##     Row of form reads its last `JUDGEMENTS_SPLIT_WINDOW` judgements.
##     Number takes no form, so numbers of such kind take row of their own.
##       That row reads same numbers as one row of kind does (`talliesRecent`).
##     First mark of each claim counts there (`judgementsScored`), as row of kind counts each mark.
##     Start from this table lost 0.415 over 1,924 claims, and start before it 0.456, at `596b045e1`
##         (comment 8133978770 of #1962).
##     Rejected: one row for each form over all kinds, which lost 0.422.
##       `reviewer` gives 80% of claims, so its rates would start claims on every kind.
##     Cost: tally of prior keeps no form, so roll that leaves form too few rows joins them again.
##   Cell of under `JUDGEMENTS_CELL_MIN` judgements starts no claim: delegate keeps own figure.
##   One row of kind reads its last `JUDGEMENTS_WINDOW` judgements (#1533).
##     `#1051D1 a` rules window in place of decay of prior.
##     Gap fell from +0.66 to +0.19 log odds after 2026-11-29 (#1191), so old claims mislead.
##     Window of 150 starts after that day for builder and reviewer, at `59b1974a4`.
##       Window of 300 still reaches builder claims of 2026-11-21.
##     Cost: each level holds fewer claims, so its band is wider and its arrow rarer.
##     Prior of kind counts only where it and rows hold no more judgements than window.
##       So one row of kind never reads past window, and kind of no more reads same after roll.
##       Cost: kind of more can change at roll, as rows that roll keeps or drops move its cut.
##     Subcommand `figures` reads each claim and prior still.
##   Group holds claims whose named fields agree, sorted by key; each figure names its count.
##   Mass of Beta comes from continued fraction of incomplete Beta
##       (Numerical Recipes, 3rd edition, 6.4).
##     Fraction is evaluated by modified Lentz method.
##     Percentile comes from bisection on that mass.
##   Figures sum tallies: each claim is tally of one row (`toTally`).
##     Prior of log holds tallies of rows rolled out of it (#1049).
##     Each sum of floats is exact, and rounds once (`sums_exact.nim`).
##       So sum takes no order, and roll leaves each figure of each group to last bit.
##     Prior keeps no session, so group by delegate reads its tallies as one delegate, `prior`.
##   Spread of each kind gives 5th, 50th and 95th percentiles of tokens, cost, time and findings
##       of its last `CALLS_WINDOW` calls, as `D4 a` of #1515 and `D1 a` of #1720 rule.
##   Table of gaps gives gap of each form over all kinds, of figures stated and mapped (#1515).
##     So start scores map beside figures of delegates, as `D3 a` of #1515 rules.
##     It reads rows alone, since tally keeps no figure of call (#1179).
##
##   Cost: each percentile takes `ITERATIONS_BISECTION` masses of up to `ITERATIONS_FRACTION`
##     terms each.

{.experimental: "strictFuncs".}

import std/[algorithm, math, options, sequtils, strformat, strutils, tables]
from std/unicode import runeLen
import ./[claims_log, claims_map, sums_exact]
from ../../../overseer/src/findings_log import writeNotice
from ../../../overseer/src/transcripts import Subagents
from ./blocks import CELLS_FORM, FormClaim, UnitNumber, unitText


type  #  Define figures of claims, and groups that they are counted over.
  Field* {.pure.} = enum  ## Define field of claim that groups claims (#964).
    Delegate  ## Group claims by `sessionId` of delegate whose reflection gives claim.
    Model  ## Group claims by model of call claim takes.
    Effort  ## Group claims by effort of call claim takes.
    Project  ## Group claims by role of branch that wrote row of claim.
    Kind  ## Group claims by kind of subagent of call claim takes.
    Marker  ## Group claims by who marked state of claim, delegate or resolver.

  Band* = object  ## Define band of confidence of track record, and claims that fall in it.
    low*: int  ## Bound band below by its lowest percentage.
    high*: int  ## Bound band above by its highest percentage.
    count*: int  ## Count claims of band that take score.
    hits*: int  ## Count claims of band that hold.
    confidence*: float  ## Average confidence of claims of band.
    share*: float  ## Give share of claims of band that hold.
    share_low*: float  ## Hold 5th percentile of share, of its Beta posterior.
    share_high*: float  ## Hold 95th percentile of share, of its Beta posterior.

  Figures* = object  ## Define figures of claims: their scores and their track record.
    count*: int  ## Count claims that take score: hits and misses.
    hits*: int  ## Count claims that hold.
    score*: float  ## Average baseline score; NaN where no claim takes score.
    count_number*: int  ## Count numbers that take score as continuous question.
    score_number*: float  ## Average score of numbers; NaN where none takes score.
    bands*: seq[Band]  ## List bands of confidence that hold claims, from lowest.

  Unit* = object  ## Define unit of number, and range code fixes for it, as writer of question does.
    name*: string  ## Name unit, as `tokens`.
    low*: float  ## Bound range below.
    high*: float  ## Bound range above.
    zero*: float  ## Locate zero point of logarithm, below lower bound, as Metaculus fixes it.
    is_open_low*: bool  ## Tell whether value may fall below lower bound.
    is_open_high*: bool  ## Tell whether value may rise above upper bound.

  Point = object  ## Define point that curve of forecast passes through.
    percent: float  ## Hold percent of mass at or below place.
    place: float  ## Locate point in range, from 0 at lower bound to 1 at upper.

  Group* = object  ## Define claims, and tallies of prior, whose named fields agree.
    key*: string  ## Name group by values of named fields, in order of `Field`, by `SEPARATOR_KEY`.
    claims*: seq[Claim]  ## List claims of group, in order of log.
    tallies*: seq[Tally]  ## List tallies of group, of prior or of rows tallied first, in order.

  Spread* = object  ## Define spread of figure over past calls: count and percentiles (#1179).
    count*: int  ## Count calls that give figure.
    low*: float  ## Bound spread below by 5th percentile.
    median*: float  ## Hold 50th percentile.
    high*: float  ## Bound spread above by 95th percentile.

  Call = object  ## Define call of subagent, as its rows give it.
    kind: string  ## Name kind of call.
    date: string  ## Name day of its first row, as `2026-11-20`.
    key: string  ## Name call by delegate and id (`keyCall`), so calls of one day sort alike.
    tokens: float  ## Count tokens of call; 0 where no row gives them.
    cost: float  ## Hold dollars of call; 0 where no row gives them.
    time: Option[float]
      ## Hold minutes that result of its last number of time gives; none where none does.
    findings: Option[float]
      ## Count findings that result of its estimate of findings gives; none where none does.

const  #  Set constants of scores, bands and units, and list columns of each table.
  CONFIDENCE_EVEN = 0.5  ## Hold confidence of coin, against which baseline score counts.
  FLOOR_CHANCE = 0.01
    ## Bound chance of option ruled from below, so option at 0% scores as at 1%.
    ##   Decision writes whole percent, so 1% is least chance above 0 that it can state.
  SCALE_SCORE = 100.0  ## Scale baseline score by points for each bit above coin (#964).
  BANDS_PERCENT = [(51, 60), (61, 70), (71, 80), (81, 90), (91, 98)]
    ## List bands of confidence of track record, in percent, each bound inside (#964).
  PERCENT = 100.0  ## Scale confidence of one to percentage, and hold whole mass of curve.
  PERCENT_MEDIAN = 50.0  ## Locate median of number by percent of mass at or below it.
  MASS_CREDIBLE = 0.9  ## Hold mass of credible band of share (#964).
  PRIOR_HITS = 1.0  ## Count hits of uniform prior of share, `Beta(1, 1)`.
  PRIOR_MISSES = 1.0  ## Count misses of uniform prior of share.
  ITERATIONS_FRACTION = 300  ## Bound terms of continued fraction (Numerical Recipes, 6.4).
  ITERATIONS_BISECTION = 100  ## Count halvings of percentile of Beta: interval below `2^-100`.
  EPSILON_FRACTION = 1e-15  ## Bound change of continued fraction below which it ends.
  FLOOR_FRACTION = 1e-300  ## Bound divisor of Lentz method below, so that none is zero.
  SEPARATOR_KEY* = " / "  ## Separate values of key of group.
  KEY_ALL = "all"  ## Name group of all claims in line of figures.
  KIND_NONE = "(no kind)"  ## Name kind of call that names none, in table of base rates.
  MARK_HIGHER = "↑"  ## Mark level whose credible band lies above it, so state higher (#1119).
  MARK_LOWER = "↓"  ## Mark level whose credible band lies below it, so state lower (#1119).
  CELL_NONE = "-"  ## Fill cell of table of base rates that no claim fills.
  JUDGEMENTS_SPLIT_MIN = JUDGEMENTS_WINDOW
    ## Count judgements of each form from which kind takes row for each form (`#1962D2 a`).
    ##   Choice: window of row of kind, so each of its forms could fill that row alone.
  JUDGEMENTS_SPLIT_WINDOW = 2 * JUDGEMENTS_WINDOW
    ## Count last judgements of kind and form that row of form reads (#1962).
    ##   Three rows share five levels each, so window of one row leaves their cells thin.
    ##   Start from 150 lost 0.419 over 1,924 claims, one from 300 0.415, and one from 600 0.414.
    ##     `starts.py` of comment 8133978770 gives each, with that count in place of 300.
  JUDGEMENTS_CELL_MIN = 20
    ## Count judgements of cell from which claim starts there (#1962).
    ##   Cell of any count lost 0.488 over 391 claims on other kinds than `reviewer`.
    ##     Cells from 20 on, and own figure under it, lost 0.434, as `50% of 2` says little.
  LINE_LEGEND = "Share of claims held at each level stated, of how many, over last " &
    $JUDGEMENTS_WINDOW & " judgements of each kind (#1533). Kind of " & $JUDGEMENTS_SPLIT_MIN &
    " judgements of each form or more takes row for each form, over last " &
    $JUDGEMENTS_SPLIT_WINDOW & " of form (#1962): `some` for at least one X, `none` for no X or " &
    "each X. Start each claim from its cell, claim that you doubt too, then adjust it. Where " &
    "cell holds fewer than " & $JUDGEMENTS_CELL_MIN & ", start from your own figure. ↑: state " &
    "higher there, as its 90% band lies above it. ↓: state lower."
    ## Open table of base rates with line that reads its rows and marks (#1119, #1962).
  HEADS_BASE = ["held", "claim score", "numbers", "number score"]
    ## Name columns of table of base rates after its levels.
    ##   Columns are claims held, their mean baseline score, numbers, and their mean score.
  DELEGATE_PRIOR* = "prior"  ## Name delegate of each tally of prior, which keeps no session.
  LINE_NO_ROW = "No log of claims in tree holds row."
    ## Print line of subcommand `figures` where no log holds row, or tally of prior.
  LINE_NO_RATE = "Logs of claims give no base rate; "  ## Open line of fault of rates.
  FRACTIONS_SPREAD = (low: 0.05, median: 0.5, high: 0.95)
    ## Pick 5th, 50th and 95th percentiles of spread by fraction, as estimates name them (#1179).
  COUNT_SPREAD = 3  ## Count fewest calls giving spread of figure; fewer give `CELL_NONE` (#1179).
  CALLS_WINDOW = 20
    ## Count last calls of each kind that its spread reads (`D4 a` of #1515).
    ##   Cost: count of 20 is choice that no test measured.
  LINE_SPREAD = "Spread of what last " & $CALLS_WINDOW & " calls of each kind took, and of " &
    "findings they gave, from rows of logs of claims: 5th, 50th and 95th percentiles. Start each " &
    "range from it, then adjust it for your case. " &
    CELL_NONE & ": fewer than " & $COUNT_SPREAD & " calls give it."
    ## Open table of spread with line that reads its cells (#1179, #1720).
  WORD_FINDINGS = "findings"  ## Name word that closes text of estimate of findings, in any case.
  NAME_NUMBERS = "numbers"  ## Name row of numbers of kind that takes row for each form.
  LINE_GAPS = "Gap of each form, over last " & $JUDGEMENTS_WINDOW & " judgements of each form " &
    "of all delegates (#1515): log odds of share held, with one hit and one miss added, less log " &
    "odds of mean figure, with 90% band; above 0, claims held more often than stated. Map: " &
    "figure hook logs beside one stated."
    ## Open table of gap of each form with line that reads its cells (`D3 a`, `D6 a` of #1515).
  HEADS_GAPS = ["form", "judgements", "held", "stated", "gap", "mapped", "gap of map"]
    ## Name columns of table of gap of each form.
    ##   Map gives figure to rows written after it alone, so `mapped` counts those apart.
  DIGITS_GAP = 2  ## Count places of gap in log odds.
  HEADS_SPREAD = ["kind", "calls", "tokens", "cost", "timed", "time", "counted", "findings"]
    ## Name columns of table of spread.
    ##   Columns are kind, calls that give figure, and spread of tokens and of cost.
    ##   Then come calls whose number of time gives result, and spread of time.
    ##   Calls whose estimate of findings gives result close it, with spread of findings.
  MILLION = 1e6  ## Count tokens of `M`.
  THOUSAND = 1e3
    ## Count tokens of `k`, and whole thousands from which cell of spread writes `M`.
    ##   So it writes no `1000k`.
  DIGITS_WHOLE = 10.0  ## Bound amount from which cell of spread writes whole number, not one place.
  NAMES_FIELD: array[Field, string] = ["delegate", "model", "effort", "project", "kind", "marker"]
    ## Name each field, as subcommand `figures` reads it.
  UNITS: array[UnitNumber.Tokens..UnitNumber.Count, Unit] = [
    Unit(name: "tokens", low: 1e4, high: 1e9, is_open_low: true, is_open_high: true),
    Unit(name: "cost", low: 0.01, high: 1000, is_open_low: true, is_open_high: true),
    Unit(name: "time", low: 0.1, high: 1e4, is_open_low: true, is_open_high: true),
    Unit(name: "count", low: 0, high: 1e5, zero: -1, is_open_high: true),
  ]
    ## Bound range of each unit, on logarithm.
    ##   Tokens and cost take both bounds open (`D2 a` of #964).
    ##   Time in minutes takes them likewise (`D5 a`).
    ##   Count runs from closed bound at 0, on logarithm of count plus one
    ##       (`D1 a`, comment 7193361977).
  COUNT_BUCKETS = 200
    ## Count inner buckets of curve, as `DEFAULT_INBOUND_OUTCOME_COUNT` of Metaculus.
  STEP_LEAST = 0.01 / float(COUNT_BUCKETS)
    ## Bound step of curve below: 1% of mass spread even over buckets (`validateUserQuantileData`).
  STEP_MOST = 0.59
    ## Bound step of curve of continuous question above (`validateUserQuantileData`).
  SHARE_EVEN = 0.01  ## Hold share of even spread that floor mixes into curve (`standardizeCdf`).
  MASS_OPEN = 0.001  ## Hold least mass beyond each open bound (`standardizeCdf`).
  CAP_BUCKET = 0.2  ## Bound mass of inner bucket (`standardizeCdf`).
  STEP_SEARCH = 1.2  ## Grow upper end of search of scale under cap (`standardizeCdf`).
  ITERATIONS_SEARCH = 100  ## Bound halvings of search of scale under cap.
  EPSILON_SEARCH = 2e-5  ## Bound width of search of scale below which it ends.
  DIGITS_ROUND = 1e10  ## Round curve to places kept, as `standardizeCdf` rounds to 10.
  EPSILON_BUCKET = 1e-10  ## Nudge place below edge of bucket (`unscaled_location_to_bucket_index`).
  BASELINE_OUTSIDE = 0.05  ## Hold baseline mass of bucket beyond range (`score_math.py`).
  DIVISOR_NUMBER = 2.0  ## Divide score of continuous question (`score_math.py`, line 103).


func scoreBaseline*(claim: Claim): Option[float] =
  ## Compute baseline score of claim of yes or no, `100 × (ln p − ln 0.5) / ln 2` (#964).
  ##   `p` is its confidence for hit, and one minus it for miss.
  ##   Decision of `N` options scores `100 × ln(N p) / ln N` instead (#1435).
  ##     `p` is its chance of option ruled.
  ##     `score_math.py` of Metaculus at `a88d843` scores question of several outcomes so.
  ##     So two options score as claim of yes or no, and even chances score 0.
  ##     `p` takes floor `FLOOR_CHANCE`, so option at 0% scores no infinity.
  ##     So decision whose top option holds 100% scores too, as reader of picks takes it (#1441).
  ##   Score is none for number, and for claim annulled, waiting or unmarked.
  ##     So is score of claim of yes or no at confidence of 0 or 1, or outside them.
  ##     So is score of choice of fewer than two options, or whose option ruled it lacks.
  ##     So is score of choice whose chance of option ruled lies outside 0 to 1.
  if claim.number.isSome: return none(float)
  if claim.choice.isSome and claim.state in {State.Hit, State.Miss}:
    let choice = claim.choice.get
    if choice.options.len < 2 or choice.chosen notin 0..<choice.options.len: return none(float)
    let (n, p) = (float(choice.options.len), choice.options[choice.chosen].chance)
    if p notin 0.0..1.0: return none(float)  # NaN too
    return some(SCALE_SCORE * ln(n * max(p, FLOOR_CHANCE)) / ln(n))
  let confidence = claim.confidence
  if confidence <= 0 or confidence >= 1: return none(float)
  case claim.state
  of State.Hit: some(SCALE_SCORE * (ln(confidence) - ln(CONFIDENCE_EVEN)) / ln(2.0))
  of State.Miss: some(SCALE_SCORE * (ln(1 - confidence) - ln(CONFIDENCE_EVEN)) / ln(2.0))
  of State.Annulled, State.Waiting, State.Unspecified: none(float)


func flooredFraction(value: float): float =
  ## Return value, else `FLOOR_FRACTION` where it lies nearer zero, as Lentz method asks.
  if abs(value) < FLOOR_FRACTION: FLOOR_FRACTION else: value


func fractionBeta(x, a, b: float): float =
  ## Evaluate continued fraction of incomplete Beta at `x` (Numerical Recipes, 3rd edition, 6.4).
  ##   Fraction is evaluated by modified Lentz method.
  ##   Fraction converges fast for `x` below `(a + 1) / (a + b + 2)`.
  let
    sum = a + b
    above = a + 1
    below = a - 1
  var
    c = 1.0
    d = 1 / flooredFraction(1 - sum * x / above)
  result = d
  for m in 1..ITERATIONS_FRACTION:
    let
      step = float(m)
      even = step * (b - step) * x / ((below + 2 * step) * (a + 2 * step))
    d = 1 / flooredFraction(1 + even * d)
    c = flooredFraction(1 + even / c)
    result *= d * c
    let odd = -(a + step) * (sum + step) * x / ((a + 2 * step) * (above + 2 * step))
    d = 1 / flooredFraction(1 + odd * d)
    c = flooredFraction(1 + odd / c)
    let change = d * c
    result *= change
    if abs(change - 1) < EPSILON_FRACTION: break


func massBeta*(x, a, b: float): float =
  ## Compute mass of `Beta(a, b)` at or below `x`: regularized incomplete Beta `I_x(a, b)`.
  ##   It comes from continued fraction (Numerical Recipes, 3rd edition, 6.4).
  ##     Fraction is taken on side where it converges fast.
  if x <= 0: return 0
  if x >= 1: return 1
  let front = exp(lgamma(a + b) - lgamma(a) - lgamma(b) + a * ln(x) + b * ln(1 - x))
  if x < (a + 1) / (a + b + 2): front * fractionBeta(x, a, b) / a
  else: 1 - front * fractionBeta(1 - x, b, a) / b


func percentileBeta*(mass, a, b: float): float =
  ## Find value at or below which `Beta(a, b)` holds `mass`, by bisection on `massBeta`.
  var
    low = 0.0
    high = 1.0
  for _ in 1..ITERATIONS_BISECTION:
    let middle = (low + high) / 2
    if massBeta(middle, a, b) < mass: low = middle else: high = middle
  (low + high) / 2


func unitNumber(claim: Claim): UnitNumber =
  ## Read unit that number of claim names, as cells of its estimate give it.
  ##   Else read unit its text names, past its label (`unitText`).
  ##   Result is `UnitNumber.Unspecified` where neither does.
  if claim.number.isSome and claim.number.get.unit != UnitNumber.Unspecified:
    claim.number.get.unit
  else: claim.text.unitText


func unitClaim*(claim: Claim): Option[Unit] =
  ## Find unit of `UNITS` that number of claim names (`unitNumber`); none where it names none.
  let unit = claim.unitNumber
  if unit == UnitNumber.Unspecified: none(Unit) else: some(UNITS[unit])


func countOpen(unit: Unit): int =
  ## Count open bounds of range of unit, from 0 to 2.
  ord(unit.is_open_low) + ord(unit.is_open_high)


func place(value: float, unit: Unit): float =
  ## Find place of value in range of unit, on logarithm above its zero point.
  ##   Formula of Metaculus finds it (`nominalLocationToCdfLocation`).
  ##     Its rounding decides where place meets one of curve.
  ##   Place is below 0 or above 1 beyond range, and -1 for value at or below zero point.
  if value <= unit.zero: return -1
  let ratio = (unit.high - unit.zero) / (unit.low - unit.zero)
  (ln((value - unit.low) * (ratio - 1) + (unit.high - unit.low)) - ln(unit.high - unit.low)) /
      ln(ratio)


func hydrated(points: openArray[Point], places: openArray[float]): seq[Point] =
  ## Replace each point that falls between places by two on places around it.
  ##   They stand on mean slope of its two sides (`hydrateQuantiles`).
  ##     So curve passes through it.
  for i, point in points:
    if point.place in places:
      result.add point
      continue
    if i == 0 or i == points.high: continue
    let
      before = points[i-1]
      after = points[i+1]
      slope = ((point.percent - before.percent) / (point.place - before.place) +
        (after.percent - point.percent) / (after.place - point.place)) / 2
      intercept = point.percent - slope * point.place
    var
      low = 0.0
      high = 0.0
    for at in countdown(places.high, 0):
      if places[at] < point.place:
        low = places[at]
        break
    for at in places:
      if at > point.place:
        high = at
        break
    result.add Point(percent: slope * low + intercept, place: low)
    result.add Point(percent: slope * high + intercept, place: high)


func curveNumber(number: Number, unit: Unit, confidence: float): seq[float] =
  ## Compute mass at or below each of `COUNT_BUCKETS + 1` places of range.
  ##   Mass runs straight between percentiles, with no mass beyond range before floor
  ##       (`generateQuantileContinuousCdf`).
  ##   Confidence is mass between outer two percentiles, so 0.9 places them at 5th and 95th.
  let tail = (PERCENT - confidence * PERCENT) / 2  # Percent of mass below lowest percentile.
  var points: seq[Point]
  for (percent, value) in [(tail, number.low), (PERCENT_MEDIAN, number.median),
      (PERCENT - tail, number.high)]:
    let at = value.place(unit)
    if 0 < at and at < 1: points.add Point(percent: percent, place: at)
  points.add Point(percent: 0, place: 0)
  points.add Point(percent: PERCENT, place: 1)
  points.sort(proc (a, b: Point): int = cmp(a.place, b.place))
  let
    places = toSeq(0..COUNT_BUCKETS).mapIt(float(it) / float(COUNT_BUCKETS))
    through = points.hydrated(places)
  for at in places:
    for k in 1..through.high:
      let (before, after) = (through[k-1], through[k])
      if before.place <= at and at <= after.place:
        result.add (before.percent + (after.percent - before.percent) * (at - before.place) /
          (after.place - before.place)) / PERCENT
        break


func isCurveTaken*(curve: openArray[float]): bool =
  ## Decide whether Metaculus takes curve as forecast (`validateUserQuantileData`).
  ##   Curve it takes holds `COUNT_BUCKETS + 1` places.
  ##   Each step of such curve, rounded to 10 places, lies from `STEP_LEAST` to `STEP_MOST`.
  ##   Step of NaN fails too, as server refuses it (`questions/serializers/common.py`).
  ##   Each mass of floor of such curve lies above 0, so search of scale under cap ends.
  if curve.len != COUNT_BUCKETS + 1: return false
  for i in 1..curve.high:
    let step = floor((curve[i] - curve[i-1]) * DIGITS_ROUND + 0.5) / DIGITS_ROUND
    if not (STEP_LEAST <= step and step <= STEP_MOST): return false  # NaN fails each comparison
  true


func massesCapped(masses: openArray[float], scale: float): seq[float] =
  ## Scale each inner mass and hold it at most `CAP_BUCKET`, and keep two beyond range as they are.
  for i, mass in masses:
    result.add (if i == 0 or i == masses.high: mass else: min(CAP_BUCKET, scale * mass))


func massesCurve(curve: openArray[float]): seq[float] =
  ## Compute mass below range, of each inner bucket, and above range, of curve (`get_pmf`).
  result.add curve[0]
  for i in 1..curve.high: result.add curve[i] - curve[i-1]
  result.add 1 - curve[^1]


func flooredCurve(curve: openArray[float], unit: Unit): seq[float] =
  ## Apply floor of Metaculus to curve for bounds of unit (`standardizeCdf`).
  ##   1% of even spread is mixed in.
  ##   Least mass stands beyond each open bound, and none beyond closed one.
  ##   Inner buckets are held under cap by search of scale.
  ##   Curve is one that `isCurveTaken` takes, else search never ends.
  let
    share = 1 - SHARE_EVEN - MASS_OPEN * float(unit.countOpen)  # Share of forecast in curve.
    below = (if unit.is_open_low: MASS_OPEN else: 0)  # Least mass below lower bound.
  var mixed: seq[float]
  for i, mass in curve:
    mixed.add share * mass + SHARE_EVEN * float(i) / float(curve.high) + below
  let masses = mixed.massesCurve
  var
    low = 1.0
    high = 1.0
    scale = 1.0
  while masses.massesCapped(high).sum < 1: high *= STEP_SEARCH
  for _ in 1..ITERATIONS_SEARCH:
    scale = (low + high) / 2
    let total = masses.massesCapped(scale).sum
    if total < 1: low = scale else: high = scale
    if total == 1 or high - low < EPSILON_SEARCH: break
  var capped = masses.massesCapped(scale)
  let factor = (mixed[^1] - mixed[0]) / capped[1..<capped.high].sum
  for i in 1..<capped.high: capped[i] *= factor
  var total = 0.0
  for i in 0..<capped.high:
    total += capped[i]
    result.add floor(total * DIGITS_ROUND + 0.5) / DIGITS_ROUND


func bucketPlace(at: float): int =
  ## Find bucket of place: 0 below range, `COUNT_BUCKETS + 1` above, else its inner bucket from 1
  ##   (`unscaled_location_to_bucket_index`).
  if at < 0: return 0
  if at > 1: return COUNT_BUCKETS + 1
  if at == 1: return COUNT_BUCKETS
  max(int(at * float(COUNT_BUCKETS) + 1 - EPSILON_BUCKET), 1)


func scoreNumber*(claim: Claim): Option[float] =
  ## Compute score of number as Metaculus scores continuous question, `100 × ln(m / b) / 2`.
  ##   `m` is mass of bucket of outcome.
  ##   `b` is even share of inner mass, or 0.05 beyond range.
  ##   Score is none for claim of any of these:
  ##     No number, outcome, unit or mark.
  ##     Confidence at 0 or 1, or outside them.
  ##     Percentiles that do not rise.
  ##     Curve Metaculus refuses.
  ##     Outcome beyond closed bound.
  if claim.number.isNone or claim.state notin {State.Hit, State.Miss}: return none(float)
  if claim.confidence <= 0 or claim.confidence >= 1: return none(float)
  let
    number = claim.number.get
    unit = claim.unitClaim
  if number.outcome.isNone or unit.isNone: return none(float)
  if not (number.low < number.median and number.median < number.high): return none(float)
  let curve = number.curveNumber(unit.get, claim.confidence)
  if not curve.isCurveTaken: return none(float)
  let
    masses = curve.flooredCurve(unit.get).massesCurve
    bucket = number.outcome.get.place(unit.get).bucketPlace
  if (bucket == 0 and not unit.get.is_open_low) or
      (bucket == COUNT_BUCKETS + 1 and not unit.get.is_open_high):
    return none(float)
  let baseline = (if bucket == 0 or bucket == COUNT_BUCKETS + 1: BASELINE_OUTSIDE
    else: (1 - BASELINE_OUTSIDE * float(unit.get.countOpen)) / float(COUNT_BUCKETS))
  some(SCALE_SCORE * ln(masses[bucket] / baseline) / DIVISOR_NUMBER)


func indexBand(confidence: float): int =
  ## Locate band of confidence in `BANDS_PERCENT`, by percentage rounded; nearest band where it
  ##   falls outside each.
  let percent = int(round(confidence * PERCENT))
  for i, (low, high) in BANDS_PERCENT:
    if percent <= high: return i
  BANDS_PERCENT.high


func confidenceSide(claim: Claim): float =
  ## Read confidence of claim on side of band: one minus it under 50%, as `D3 c` of #964 turns it.
  if claim.confidence < CONFIDENCE_EVEN: 1 - claim.confidence else: claim.confidence


func toTally*(claim: Claim): Tally =
  ## Tally claim as one row: its fields, and its band, count, hits and sums.
  ##   Band, count, hits and sums stand where it takes baseline score (#964).
  ##   Claim under 50% turns to its other side for its band, at one minus its confidence.
  ##     Hit and miss swap (`D3 c`), which keeps its baseline score.
  result = Tally(
    model: claim.model,
    effort: claim.effort,
    project: claim.project,
    kind: claim.kind,
    marker: (if claim.marker == Marker.Resolver: Marker.Resolver else: Marker.Delegate),
    rows: 1,
  )
  let score = claim.scoreBaseline
  if score.isSome:
    let
      is_turned = claim.confidence < CONFIDENCE_EVEN
      confidence = claim.confidenceSide
    result.band = BANDS_PERCENT[confidence.indexBand][0]
    result.count = 1
    result.hits = ord(claim.state == State.Hit)
    result.hits_band = ord((claim.state == State.Hit) != is_turned)
    result.confidence.add confidence
    result.score.add score.get
  let number = claim.scoreNumber
  if number.isSome:
    result.count_number = 1
    result.score_number.add number.get


func toTally(judgement: JudgementScored): Tally =
  ## Tally judgement as claim of its figure and state, as row of its form sums it (#1962).
  let state = (if judgement.is_hit: State.Hit else: State.Miss)
  Claim(confidence: judgement.confidence, state: state).toTally


func add*(tally: var Tally, other: Tally) =
  ## Add counts and exact sums of other tally; fields and band stay those of tally.
  tally.rows += other.rows
  tally.count += other.count
  tally.hits += other.hits
  tally.hits_band += other.hits_band
  tally.confidence.add other.confidence
  tally.score.add other.score
  tally.count_number += other.count_number
  tally.score_number.add other.score_number


func keyCall*(claim: Claim): string =
  ## Read key of call of claim: its delegate and id of call.
  ##   So rows of delegate and of resolver give one call.
  ##   `claims_prior.nim` reaches it, as its roll keeps each call whole.
  $claim.delegate & SEPARATOR_KEY & claim.call


func judgementsPrior(tallies: openArray[Tally]): int =
  ## Count judgements of delegate that tallies of prior hold.
  for tally in tallies:
    if tally.marker != Marker.Resolver: result += tally.count


func isWindowed(claim: Claim): bool =
  ## Decide whether claim fills window of table of levels: judgement of delegate taking score.
  claim.marker != Marker.Resolver and claim.scoreBaseline.isSome


func talliesRecent*(
  claims: openArray[Claim], tallies_prior: openArray[Tally], limit: int = JUDGEMENTS_WINDOW
): seq[Tally] =
  ## Tally rows of each kind back to its `limit`-th latest judgement, as `#1051D1 a` rules (#1533).
  ##   Judgement is row of delegate taking baseline score (`isWindowed`), as levels count it.
  ##   Order is day, then delegate, call, and position as integer.
  ##   Number and mark of resolver after cut stay; those before it go.
  ##     Kind of no more than `limit` judgements in rows keeps each row, number before first too.
  ##   Prior of kind counts only where its judgements and those of rows hold no more than `limit`.
  ##     Prior keeps no day, so window cannot cut it, and table never reads past window.
  ##     So kind of no more than `limit` judgements in all reads same after roll.
  ##     Cost: kind of more can change at roll, as rows that roll keeps or drops move its cut.
  var by_kind: Table[string, seq[tuple[date, delegate, call: string, position, row: int]]]
  for i, claim in claims:
    by_kind.mgetOrPut(claim.kind, @[]).add (claim.date, $claim.delegate.uuid, claim.call,
      claim.position, i)
  for kind, keyed in by_kind.mpairs:
    keyed.sort
    let rows = keyed.mapIt(it.row)

    # Walk back from latest row until window holds `limit` judgements of delegate.
    var
      first = rows.len
      judgements = 0
    while first > 0 and judgements < limit:
      dec first
      if claims[rows[first]].isWindowed: inc judgements
    if not rows[0..<first].anyIt(claims[it].isWindowed): first = 0
    for k in rows[first .. ^1]: result.add claims[k].toTally

    # Read prior of kind where it and rows fit window together.
    let prior = tallies_prior.filterIt(it.kind == kind)
    if first == 0 and judgements + prior.judgementsPrior <= limit: result.add prior

  # Read prior of each kind that no row names, where it fits window alone.
  var kinds_prior: seq[string]
  for tally in tallies_prior:
    if tally.kind notin by_kind and tally.kind notin kinds_prior: kinds_prior.add tally.kind
  for kind in kinds_prior:
    let prior = tallies_prior.filterIt(it.kind == kind)
    if prior.judgementsPrior <= limit: result.add prior


func toBand(sum: Tally, low, high: int): Band =
  ## Compute band between percentages from summed tally.
  ##   Band holds share of hits on side of band, and its credible band (#964).
  let
    tail = (1 - MASS_CREDIBLE) / 2
    a = float(sum.hits_band) + PRIOR_HITS
    b = float(sum.count - sum.hits_band) + PRIOR_MISSES
  Band(
    low: low,
    high: high,
    count: sum.count,
    hits: sum.hits_band,
    confidence: sum.confidence.toFloat / float(sum.count),
    share: float(sum.hits_band) / float(sum.count),
    share_low: percentileBeta(tail, a, b),
    share_high: percentileBeta(1 - tail, a, b),
  )


func bands*(tallies: openArray[Tally]): seq[Band] =
  ## List bands of confidence of tallies that take score, each that holds claim, from lowest.
  ##   Each comes with share of hits on side of band, and its credible band (#964).
  ##   Band of no lowest percentage of `BANDS_PERCENT` falls in nearest, as confidence does.
  var sums: array[BANDS_PERCENT.len, Tally]
  for tally in tallies:
    if tally.count > 0: sums[indexBand(float(tally.band) / PERCENT)].add tally
  for i, (low, high) in BANDS_PERCENT:
    if sums[i].count > 0: result.add sums[i].toBand(low, high)


func bands*(claims: openArray[Claim]): seq[Band] =
  ## List bands of confidence of claims that take score, as their tallies give them.
  claims.mapIt(it.toTally).bands


func figures*(tallies: openArray[Tally]): Figures =
  ## Compute figures of tallies.
  ##   Figures are count and hits of claims that take score, and their mean baseline score.
  ##   Figures are count and mean score of numbers, and bands of confidence, too.
  ##   Each comes from exact sum.
  var total: Tally
  for tally in tallies: total.add tally
  result.count = total.count
  result.hits = total.hits
  result.score = (if total.count > 0: total.score.toFloat / float(total.count) else: NaN)
  result.count_number = total.count_number
  result.score_number = (if total.count_number > 0:
    total.score_number.toFloat / float(total.count_number) else: NaN)
  result.bands = tallies.bands


func figures*(claims: openArray[Claim]): Figures =
  ## Compute figures of claims, as their tallies give them.
  claims.mapIt(it.toTally).figures


func figures*(group: Group): Figures =
  ## Compute figures of group: tally of each of its claims, and each tally of prior it holds.
  (group.claims.mapIt(it.toTally) & group.tallies).figures


func value*(claim: Claim, field: Field): string =
  ## Read value of field of claim.
  case field
  of Field.Delegate: (if claim.delegate.uuid == Uuid(): "" else: $claim.delegate)
  of Field.Model: claim.model
  of Field.Effort: claim.effort
  of Field.Project: claim.project
  of Field.Kind: claim.kind
  of Field.Marker: (if claim.marker == Marker.Resolver: "resolver" else: "delegate")


func value*(tally: Tally, field: Field): string =
  ## Read value of field of tally, of prior or of row; delegate is `DELEGATE_PRIOR`, as tally keeps
  ##   no session.
  case field
  of Field.Delegate: DELEGATE_PRIOR
  of Field.Model: tally.model
  of Field.Effort: tally.effort
  of Field.Project: tally.project
  of Field.Kind: tally.kind
  of Field.Marker: (if tally.marker == Marker.Resolver: "resolver" else: "delegate")


func groups*(
  claims: openArray[Claim], fields: set[Field], tallies: openArray[Tally] = []
): seq[Group] =
  ## Group claims and tallies, of prior or of rows, whose named fields agree, sorted by key.
  ##   One group holds all where no field is named.
  var by_key: Table[string, Group]
  for claim in claims:
    let key = fields.toSeq.mapIt(claim.value(it)).join(SEPARATOR_KEY)
    by_key.mgetOrPut(key, Group(key: key)).claims.add claim
  for tally in tallies:
    let key = fields.toSeq.mapIt(tally.value(it)).join(SEPARATOR_KEY)
    by_key.mgetOrPut(key, Group(key: key)).tallies.add tally
  var keys = by_key.keys.toSeq
  keys.sort
  for key in keys: result.add by_key[key]


func fieldsNamed*(text: string): set[Field] =
  ## Read fields that text names by comma, in any case, as `kind,effort`; `ValueError` for name of
  ##   no field.
  for name in text.split(','):
    let word = name.strip.toLowerAscii
    if word.len == 0: continue
    var is_found = false
    for field, known in NAMES_FIELD:
      if known == word:
        result.incl field
        is_found = true
    if not is_found:
      raise newException(ValueError, &"Figures group by no such field; got `{word}`.")


func lineFigures(name: string, figures: Figures): string =
  ## Format line of figures under name.
  ##   Line holds claims of yes or no that held, with their mean baseline score.
  ##   Line holds numbers, with their mean score.
  result = name & ": " & $figures.hits & " of " & $figures.count & " claims held"
  if figures.count > 0:
    result.add ", mean baseline score " & figures.score.formatFloat(ffDecimal, 1)
  if figures.count_number > 0:
    result.add "; " & $figures.count_number & " numbers, mean score " &
        figures.score_number.formatFloat(ffDecimal, 1)


func linesFigures*(groups: openArray[Group]): seq[string] =
  ## Format lines of figures of each group, as subcommand `figures` prints them.
  ##   Line of group comes first, then each band of confidence with its hits and credible band.
  for group in groups:
    let figures = group.figures
    result.add lineFigures((if group.key.len > 0: group.key else: KEY_ALL), figures)
    for band in figures.bands:
      result.add "  " & $band.low & "% to " & $band.high & "%: " & $band.hits & " of " &
          $band.count & ", 90% band " & band.share_low.formatFloat(ffDecimal, 2) & " to " &
          band.share_high.formatFloat(ffDecimal, 2)


func cellBand(band: Band): string =
  ## Format cell of band in table of base rates: share held, of how many claims.
  ##   That is tally by probability stated that Tversky and Kahneman (1974) name.
  ##   `↑` or `↓` stands where credible band leaves mean stated.
  ##     So band of few claims takes no mark (#1119).
  result = $int(round(band.share * PERCENT)) & "% of " & $band.count
  if band.share_low > band.confidence: result.add " " & MARK_HIGHER
  elif band.share_high < band.confidence: result.add " " & MARK_LOWER


func rowBase(name: string, figures: Figures): seq[string] =
  ## Format row of kind in table of base rates.
  ##   Row holds name, then cell of each band of `BANDS_PERCENT`.
  ##   Then come claims held, their mean baseline score, numbers and their mean score.
  ##   `-` stands where no claim fills cell.
  result.add name
  for (low, _) in BANDS_PERCENT:
    let found = figures.bands.filterIt(it.low == low)
    result.add (if found.len > 0: found[0].cellBand else: CELL_NONE)
  let (has_claim, has_number) = (figures.count > 0, figures.count_number > 0)
  result.add (if has_claim: $figures.hits & " of " & $figures.count else: CELL_NONE)
  result.add (if has_claim: figures.score.formatFloat(ffDecimal, 1) else: CELL_NONE)
  result.add (if has_number: $figures.count_number else: CELL_NONE)
  result.add (if has_number: figures.score_number.formatFloat(ffDecimal, 1) else: CELL_NONE)


func linesMarkdown(heads: openArray[string], rows: openArray[seq[string]]): seq[string] =
  ## Format lines of Markdown table of heads and rows.
  ##   Pipes bound each cell, so model reads cell without count of spaces.
  ##   Rule of dashes under heads marks table.
  ##   Columns pad by runes, so marks align as terminal shows them (#1119).
  let table = @[@heads, heads.mapIt("-")] & @rows
  var widths = newSeq[int](heads.len)
  for row in table:
    for i, cell in row: widths[i] = max(widths[i], cell.runeLen)
  for r, row in table:
    var line = "|"
    for i, cell in row:
      # Rule under heads fills its column with dashes; each other cell pads with spaces.
      let filled = (if r == 1: '-'.repeat(widths[i])
        else: cell & ' '.repeat(widths[i] - cell.runeLen))
      line.add " " & filled & " |"
    result.add line


func isSplit(judgements: openArray[JudgementScored]): bool =
  ## Decide whether judgements of one kind give row for each form: `JUDGEMENTS_SPLIT_MIN` of each.
  for form in FormClaim.Some..FormClaim.Other:
    if judgements.countIt(it.form == form) < JUDGEMENTS_SPLIT_MIN: return false
  true


func rowsForms(
  name: string; judgements: openArray[JudgementScored]; figures: Figures
): seq[seq[string]] =
  ## Format rows of kind that `isSplit` names: one for each form, then one for its numbers (#1962).
  ##   Row of form reads its last `JUDGEMENTS_SPLIT_WINDOW` judgements, first mark of each claim.
  ##   Row of numbers reads figures of kind, as number takes no form.
  ##     Kind of no number gives no such row.
  let window = judgements.windowForms(JUDGEMENTS_SPLIT_WINDOW)
  for form in FormClaim.Some..FormClaim.Other:
    let of_form = window.filterIt(it.form == form).mapIt(it.toTally)
    result.add rowBase(name & " " & CELLS_FORM[form], of_form.figures)
  if figures.count_number > 0:
    result.add rowBase(name & " " & NAME_NUMBERS,
      Figures(count_number: figures.count_number, score_number: figures.score_number))


func linesBase*(
  tallies: openArray[Tally]; judgements: openArray[JudgementScored] = []
): seq[string] =
  ## Format lines of table of base rates, as start hook prints it (GUIDE.md).
  ##   Lines are legend, heads, then one row for each kind whose claims or numbers take score.
  ##   Kind of enough judgements of each form takes row for each form in place of its one (#1962).
  ##   Rows come from marks of delegate:
  ##     Tally of each row `stop` writes, one for each claim.
  ##     Tallies of prior of such rows.
  ##   Call whose input names no `subagent_type` gives kind of none.
  ##   Each kind keeps row of own (#1119).
  ##     It does so as calibration feeds back by kind and transfers little to other tasks.
  ##       Sources of both facts are Lichtenstein and Fischhoff 1980, and Kelly and Mandel 2024.
  ##   Table is Markdown (`linesMarkdown`).
  let delegate = tallies.filterIt(it.marker != Marker.Resolver)
  var rows: seq[seq[string]]
  for group in groups([], {Field.Kind}, delegate):  # Tallies alone: each row is tally of one.
    let
      figures = group.tallies.figures
      name = (if group.key.len > 0: group.key else: KIND_NONE)
      of_kind = judgements.filterIt(it.kind == group.key)
    if figures.count + figures.count_number == 0: continue
    if of_kind.isSplit: rows.add name.rowsForms(of_kind, figures)
    else: rows.add rowBase(name, figures)
  if rows.len == 0: return
  var heads = @["kind"]
  for (low, high) in BANDS_PERCENT: heads.add $low & "-" & $high & "%"
  heads.add HEADS_BASE
  @[LINE_LEGEND] & linesMarkdown(heads, rows)


func percentile*(sorted: openArray[float], fraction: float): float =
  ## Find value at fraction of sorted values, straight between two nearest ranks.
  ##   Definition 7 of Hyndman and Fan (1996) gives it: rank `fraction × (count − 1)` from 0.
  ##   `claims_measures.nim` reaches it for band of each measure.
  let
    rank = fraction * float(sorted.high)
    below = int(floor(rank))
    above = min(below + 1, sorted.high)
  sorted[below] + (rank - float(below)) * (sorted[above] - sorted[below])


func spread*(values: openArray[float]): Option[Spread] =
  ## Compute spread of values: their count, and their 5th, 50th and 95th percentiles.
  ##   Spread is none under `COUNT_SPREAD` values, whose percentiles say little (#1179).
  if values.len < COUNT_SPREAD: return none(Spread)
  let sorted = values.sorted
  some(Spread(
    count: values.len,
    low: sorted.percentile(FRACTIONS_SPREAD.low),
    median: sorted.percentile(FRACTIONS_SPREAD.median),
    high: sorted.percentile(FRACTIONS_SPREAD.high),
  ))


func isFindings(claim: Claim): bool =
  ## Decide whether claim estimates all findings of its call (#1720).
  ##   Its unit is count (`unitNumber`), and its text closes with number and `WORD_FINDINGS`.
  ##     E.g. `The report ranks 3 to 12 findings`.
  ##   So count of findings of one sort, or of findings of other thing, is none.
  ##   Cost: other wording, as `Findings reported: 3 to 12`, is none too.
  if claim.unitNumber != UnitNumber.Count: return false
  let words = claim.text.strip(leading = false, chars = Whitespace + {'.'}).toLowerAscii
    .splitWhitespace
  words.len >= 2 and words[^1] == WORD_FINDINGS and words[^2].allCharsInSet(Digits)


func calls(claims: openArray[Claim]): seq[Call] =
  ## List each call that rows of claims give, once, in order of its first row.
  ##   Key is delegate and id of call, so rows of delegate and of resolver give one call.
  ##   Row of last position that gives figure gives it to call (`D6 a` of #1413).
  ##     Three numbers close estimates, so claim about performance in time takes lower number.
  ##     Time of last position stands with no result too, so annulled time leaves call untimed.
  ##       Else time of claim about performance would stand in its place.
  ##     Later block that numbers its claims after earlier one gives each figure.
  ##       Each of its rows gives tokens and cost of its turn, which likely cover more of call.
  ##     Tie keeps first row, and of time first with result.
  ##       So call of rows of no position keeps its first, and row of resolver gives its result.
  ##   Findings follow position as time does (`isFindings`, #1720).

  func keepLast(value: var Option[float], at: var int, outcome: Option[float], position: int) =
    ## Keep result of row of last position, and of tie first with result.
    if position > at or (position == at and value.isNone): (value, at) = (outcome, position)

  var
    at: Table[string, int]
    positions: seq[tuple[tokens, cost, time, findings: int]]
      #  Hold position of row that gave each; 0 where none.
  for claim in claims:
    let key = claim.keyCall
    if key notin at:
      at[key] = result.len
      result.add Call(kind: claim.kind, date: claim.date, key: key)
      positions.add (0, 0, 0, 0)
    let
      i = at[key]
      position = claim.position  # Row of no position stands first, at 0.
    if claim.tokens > 0 and (result[i].tokens == 0 or position > positions[i].tokens):
      (result[i].tokens, positions[i].tokens) = (float(claim.tokens), position)
    if claim.cost > 0 and (result[i].cost == 0 or position > positions[i].cost):
      (result[i].cost, positions[i].cost) = (claim.cost, position)
    if claim.number.isNone: continue
    let outcome = claim.number.get.outcome
    if claim.unitNumber == UnitNumber.Time:
      result[i].time.keepLast(positions[i].time, outcome, position)
    elif claim.isFindings: result[i].findings.keepLast(positions[i].findings, outcome, position)


func digits(amount: float): string =
  ## Round amount to one place under `DIGITS_WHOLE`, else whole, so cell holds two digits at least.
  let tenths = round(amount, 1)
  if tenths < DIGITS_WHOLE: tenths.formatFloat(ffDecimal, 1) else: $int(round(amount))


func cellSpread(spread: Option[Spread], unit: UnitNumber): string =
  ## Format cell of spread in table of spread: its three percentiles by comma.
  ##   Cell writes them as estimate writes them.
  ##   Tokens take `k` or `M`, cost takes `$`, and time takes `min` once at end.
  ##   Findings take whole numbers, as no estimate names part of finding.
  ##   Cell is `CELL_NONE` where none.
  if spread.isNone: return CELL_NONE
  let s = spread.get
  var amounts: seq[string]
  for amount in [s.low, s.median, s.high]:
    amounts.add (case unit
      of UnitNumber.Tokens:
        if round(amount / THOUSAND) >= THOUSAND: (amount / MILLION).digits & "M"
        else: (amount / THOUSAND).digits & "k"
      of UnitNumber.Cost: "$" & amount.formatFloat(ffDecimal, 2)
      of UnitNumber.Count: $int(round(amount))
      else: amount.digits)
  result = amounts.join(", ")
  if unit == UnitNumber.Time: result.add " min"


func linesSpread*(claims: openArray[Claim]): seq[string] =
  ## Format lines of table of spread, as start hook and subcommand `figures` print it (GUIDE.md).
  ##   Lines are legend, heads, then one row for each kind whose calls give tokens, cost, time
  ##       or findings (#1179, #1720).
  ##     Rows are sorted.
  ##   Each cell holds 5th, 50th and 95th percentiles of one figure over calls of kind.
  ##     That holds where at least `COUNT_SPREAD` calls give it.
  ##   Reads rows alone: tally of prior keeps no figure of call, so roll drops its calls.
  ##   Each kind reads its last `CALLS_WINDOW` calls, by day, then by delegate and id (#1515).
  ##   Call whose input names no `subagent_type` gives kind of none.
  var by_kind: Table[string, seq[Call]]
  for call in claims.calls:
    if call.tokens > 0 or call.cost > 0 or call.time.isSome or call.findings.isSome:
      by_kind.mgetOrPut(call.kind, @[]).add call
  if by_kind.len == 0: return
  var
    kinds = by_kind.keys.toSeq
    rows: seq[seq[string]]
  kinds.sort
  for kind in kinds:
    var latest = by_kind[kind]
    latest.sort do (a, b: Call) -> int:
      result = cmp(a.date, b.date)
      if result == 0: result = cmp(a.key, b.key)
    let
      found = latest[max(0, latest.len - CALLS_WINDOW) .. ^1]  # Last calls alone (`D4 a`, #1515).
      tokens = found.filterIt(it.tokens > 0).mapIt(it.tokens)
      cost = found.filterIt(it.cost > 0).mapIt(it.cost)
      time = found.filterIt(it.time.isSome).mapIt(it.time.get)
      findings = found.filterIt(it.findings.isSome).mapIt(it.findings.get)
    rows.add @[(if kind.len > 0: kind else: KIND_NONE), $found.len,
      tokens.spread.cellSpread(UnitNumber.Tokens), cost.spread.cellSpread(UnitNumber.Cost),
      $time.len, time.spread.cellSpread(UnitNumber.Time), $findings.len,
      findings.spread.cellSpread(UnitNumber.Count)]
  @[LINE_SPREAD] & linesMarkdown(HEADS_SPREAD, rows)


func logOdds(p: float): float = ln(p / (1 - p))
  ## Read log odds of share or figure strictly between 0 and 1.


func cellGap(hits, count: int; figure: float): string =
  ## Format gap of share held over figure, in log odds, with 90% band: `+1.25 [+0.80, +1.71]`.
  ##   Share is mean of Beta posterior from uniform prior, so share of all hits stays finite.
  ##   Band is 5th and 95th percentiles of that posterior, as band of each level reads them.
  let
    a = float(hits) + PRIOR_HITS
    b = float(count - hits) + PRIOR_MISSES
    tail = (1 - MASS_CREDIBLE) / 2
    gaps = [a / (a + b), percentileBeta(tail, a, b), percentileBeta(1 - tail, a, b)]
      .mapIt(it.logOdds - figure.logOdds)
      .mapIt((if it >= 0: "+" else: "") & it.formatFloat(ffDecimal, DIGITS_GAP))
  gaps[0] & " [" & gaps[1] & ", " & gaps[2] & "]"


func cellPercent(share: float): string = $int(round(share * PERCENT)) & "%"
  ## Format share as whole percent, as `89%`.


func linesGaps*(judgements: openArray[JudgementScored]): seq[string] =
  ## Format table of gap of each form over its last judgements of all delegates (#1515).
  ##   Gap reads figures stated, then figures map logged beside them, which `mapped` counts apart.
  ##     So start scores both figures, as `D3 a` of #1515 rules.
  ##   Stop writes same table as notice after reflection, which next prompt gives (`noticeStop`).
  ##   Form of no judgement reads `CELL_NONE` in each cell.
  let window = judgements.windowForms
  var rows: seq[seq[string]]
  for form in FormClaim.Some..FormClaim.Other:
    let
      found = window.filterIt(it.form == form)
      mapped = found.filterIt(it.confidence_mapped.isSome)
    var row = @[CELLS_FORM[form], $found.len]
    if found.len == 0: row.add newSeqWith(5, CELL_NONE)
    else:
      let stated = found.mapIt(it.confidence).sum / float(found.len)
      row.add [(found.countIt(it.is_hit) / found.len).cellPercent, stated.cellPercent,
        cellGap(found.countIt(it.is_hit), found.len, stated)]
      if mapped.len == 0: row.add newSeqWith(2, CELL_NONE)
      else:
        let figure = mapped.mapIt(it.confidence_mapped.get).sum / float(mapped.len)
        row.add [figure.cellPercent & " of " & $mapped.len,
          cellGap(mapped.countIt(it.is_hit), mapped.len, figure)]
    rows.add row
  @[LINE_GAPS] & linesMarkdown(HEADS_GAPS, rows)


proc readLogs(root: string): tuple[claims: seq[Claim], tallies: seq[Tally]] =
  ## Read claim of each row that counts (`claimsCounted`), and each tally of each prior.
  ##   Read them from each log of tree at root (#1049).
  for log in root.logsTree:
    result.claims.add log.claimsCounted
    if log.prior.isSome: result.tallies.add log.prior.get.tallies


func linesForms(judgements: openArray[JudgementScored]): seq[string] =
  ## Format table of gap of each form (`linesGaps`); no judgement gives no line.
  if judgements.len > 0: result = judgements.linesGaps


proc linesTree*(root, names: string; has_tables = false): seq[string] =
  ## Format lines of subcommand `figures` over each log of tree at root, prior of each included.
  ##   Marks of delegate and of resolver stand apart.
  ##   Then come groups of fields that names give, as `kind,effort`, with marks apart too.
  ##   `has_tables` adds gap of each form and spread of each kind, as `start` prints both.
  ##     Same read of logs serves them (#2030).
  ##   One line stands where no log holds row or tally.
  ##   `ValueError` for row or name that reads no way, and `IOError` where root holds no repository.
  let
    (claims, tallies) = root.readLogs
    fields = names.fieldsNamed
  if claims.len + tallies.len == 0: return @[LINE_NO_ROW]
  # Marks of delegate and of resolver stay apart, so that figures compare them (#964).
  result = claims.groups({Field.Marker}, tallies).linesFigures
  if fields.card > 0: result.add claims.groups(fields + {Field.Marker}, tallies).linesFigures
  if has_tables: result.add claims.judgementsScored.linesForms & claims.linesSpread


proc tablesTree*(root: string): tuple[rates, forms, spread: seq[string]] =
  ## Compute each table that `start` prints over logs of tree at root, by one read of them (#2030).
  ##   `rates` holds base rate of each kind, prior of each log included (`linesBase`).
  ##     It reads last `JUDGEMENTS_WINDOW` judgements of each kind (`talliesRecent`, #1533).
  ##       Kind of rows of forms reads judgements of claims instead, as prior keeps no form (#1962).
  ##   `forms` holds gap of each form over its last rows (`linesGaps`), and none with no judgement.
  ##     Prior keeps no form, so its tallies count none.
  ##   `spread` holds spread of each kind (`linesSpread`).
  ##   Tree or log that reads no way gives one line in `rates` that names fault, and no other table.
  try:
    let
      (claims, tallies_prior) = root.readLogs
      judgements = claims.judgementsScored
    (
      claims.talliesRecent(tallies_prior).linesBase(judgements),
      judgements.linesForms,
      claims.linesSpread,
    )
  except CatchableError as error: (@[LINE_NO_RATE & error.msg], @[], @[])


proc noticeStop*(
  root, session: string; subagents: Subagents; logged: Option[int]; is_reply = false
) =
  ## Write gap of each form as notice of conversation, where reflection of stop logged rows.
  ##   Next prompt gives it once (`takeNotice`), as `D6 a` of #1515 rules.
  ##   Rows of ruling alone write none, as notice follows reflection.
  ##   Log that could not be written gives none too, as `logStop` then counts none.
  ##   Tree or log that reads no way gives none, and next start names that fault (`tablesTree`).
  ##   Table reads all delegates, and never gap of one delegate.
  if logged.get(0) == 0 or not subagents.isReflected(is_reply = is_reply): return
  let judgements =
    try: root.readLogs.claims.judgementsScored
    except CatchableError: @[]
  writeNotice(session, judgements.linesForms)
