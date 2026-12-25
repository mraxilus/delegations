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
##   Table of base rates gives doubted claim of each call column of own, and no level counts it.
##     `D1 d` of #1191 rules so (comment 7517679076).
##     Doubted claim is one lowest of two judgements or more of call that held or missed.
##       It is lowest by whole percent on side of band, from marks of delegate.
##     Level 51% to 60% of reviewer mixed 89 doubted claims with 71 others, at `1554d7e4d`.
##       Doubted ones held 72% at 56% stated, and others held 56% at 58%.
##   Doubted claim is marked within its log, as roll marks it there.
##     Prior keeps mark of each tally (`claims_prior.nim`).
##   Table of base rates reads last `JUDGEMENTS_WINDOW` judgements of each kind (#1533).
##     `#1051D1 a` rules window in place of decay of prior.
##     Gap fell from +0.66 to +0.19 log odds after 2026-11-29 (#1191), so old claims mislead.
##     Window of 150 starts after that day for builder and reviewer, at `59b1974a4`.
##       Window of 300 still reaches builder claims of 2026-11-21.
##     Cost: each level holds fewer claims, so its band is wider and its arrow rarer.
##     Prior of kind counts only where it and rows hold no more judgements than window.
##       So table never reads past window, and kind of no more in all reads same after roll.
##       Cost: kind of more can change at roll, as rows that roll keeps or drops move its cut.
##     Verb `figures` reads each claim and prior still.
##   Cost: rank by figure stands in for doubt that delegate names.
##     Tie at lowest figure, call of one judgement and claim of no call give none.
##     Verb `figures` keeps doubted claim in level.
##   Cost: claim that waits takes no rank until it settles, so mark of its call can move then.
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
##   Table of forms gives share held of each kind and form, over last judgements of both (#1515).
##     Table of gaps then gives gap of each form over all kinds, of figures stated and mapped.
##       So start scores map beside figures of delegates, as `D3 a` of #1515 rules.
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
  HEAD_DOUBTED = "doubted"
    ## Name column of doubted claim of each call, between levels and `HEADS_BASE` (#1191).
  LINE_LEGEND = "Share of claims held at each level stated, of how many, over last " &
    $JUDGEMENTS_WINDOW & " judgements of each kind (#1533). ↑: state higher " &
    "there, as its 90% band lies above it. ↓: state lower. " & HEAD_DOUBTED & ": in each call " &
    "of two or more claims that held or missed, its one lowest claim, which no level counts."
    ## Open table of base rates with line that reads its marks (#1119).
  HEADS_BASE = ["held", "claim score", "numbers", "number score"]
    ## Name columns of table of base rates after its levels.
    ##   Columns are claims held, their mean baseline score, numbers, and their mean score.
  DELEGATE_PRIOR* = "prior"  ## Name delegate of each tally of prior, which keeps no session.
  LINE_NO_ROW = "No log of claims in tree holds row."
    ## Print line of verb `figures` where no log holds row, or tally of prior.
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
  LINE_FORMS = "Share held at mean figure stated, of how many, over last " & $JUDGEMENTS_WINDOW &
    " judgements of each kind and form (#1515): `some` for at least one X, `none` for no X or " &
    "each X. Write your own figure; hook logs figure of map of its form beside it."
    ## Open table of each kind and form with line that reads its cells (`D1 a` of #1515).
  HEADS_FORMS = ["kind", "some", "none", "other"]  ## Name columns of table of each kind and form.
  LINE_GAPS = "Gap of each form, over last " & $JUDGEMENTS_WINDOW & " judgements of each form " &
    "of all delegates (#1515): log odds of share held, with one hit and one miss added, less log " &
    "odds of mean figure, with 90% band; above 0, claims held more often than stated. Map: " &
    "figure hook logs beside one stated."
    ## Open table of gap of each form with line that reads its cells (`D3 a`, `D6 a` of #1515).
  HEADS_GAPS = ["form", "judgements", "held", "stated", "gap", "mapped", "gap of map"]
    ## Name columns of table of gap of each form.
    ##   Map gives figure to rows written after it alone, so `mapped` counts those apart.
  KIND_ALL_FORMS = "all"  ## Name row of table of forms that reads each kind.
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
    ## Name each field, as verb `figures` reads it.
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


func isRanked(claim: Claim): bool =
  ## Decide whether claim ranks for doubted claim of its call.
  ##   It ranks where it is judgement of call that takes baseline score, marked by delegate (#1191).
  claim.call.len > 0 and claim.marker != Marker.Resolver and claim.scoreBaseline.isSome


func marksDoubted*(claims: openArray[Claim]): seq[bool] =
  ## Mark doubted claim of each call: one lowest figure, by whole percent on side of band.
  ##   Only call of two ranked claims or more takes one (`isRanked`, #1191).
  ##   Tie at lowest figure marks none.
  ##   Rows that mark one claim (`claimMarked`) rank as that claim, and each takes its mark; row of
  ##     no key ranks alone.
  ##   Whole percent compares as integer, so no tie hangs on last bits of float.
  result = newSeq[bool](claims.len)
  var
    by_claim: Table[(string, string, Option[int]), seq[int]]  # Rows by call, claim and lone row.
    by_call: Table[string, seq[seq[int]]]  # Rows of each claim of each call.
  for i, claim in claims:
    if not claim.isRanked: continue
    let alone = (if claim.key.len > 0: none(int) else: some(i))
    by_claim.mgetOrPut((claim.keyCall, claim.key.claimMarked, alone), @[]).add i
  for (key, rows) in by_claim.pairs: by_call.mgetOrPut(key[0], @[]).add rows

  # Find one lowest claim of each call of two claims or more, and mark each of its rows.
  for claims_call in by_call.values:
    if claims_call.len < 2: continue
    var
      lowest = int.high
      rows_lowest: seq[int]
      is_tie = false
    for rows in claims_call:
      let percent = rows.mapIt(int(round(claims[it].confidenceSide * PERCENT))).min
      if percent < lowest: (lowest, rows_lowest, is_tie) = (percent, rows, false)
      elif percent == lowest: is_tie = true
    if is_tie: continue
    for k in rows_lowest: result[k] = true


func talliesMarked*(claims: openArray[Claim]): seq[Tally] =
  ## Tally each claim as one row (`toTally`), with doubted claim of each call marked (#1191).
  ##   Claims are rows of one log, as roll marks them there.
  let marks = claims.marksDoubted
  for i, claim in claims:
    var tally = claim.toTally
    tally.is_doubted = marks[i]
    result.add tally


func judgementsPrior(tallies: openArray[Tally]): int =
  ## Count judgements of delegate that tallies of prior hold.
  for tally in tallies:
    if tally.marker != Marker.Resolver: result += tally.count


func isWindowed(claim: Claim): bool =
  ## Decide whether claim fills window of table of levels: judgement of delegate taking score.
  claim.marker != Marker.Resolver and claim.scoreBaseline.isSome


func talliesRecent*(
  claims: openArray[Claim],
  marks: openArray[bool],
  tallies_prior: openArray[Tally],
  limit: int = JUDGEMENTS_WINDOW,
): seq[Tally] =
  ## Tally rows of each kind back to its `limit`-th latest judgement, as `#1051D1 a` rules (#1533).
  ##   Judgement is row of delegate taking baseline score (`isWindowed`), as levels count it.
  ##   Order is day, then delegate, call, and position as integer.
  ##   Number and mark of resolver after cut stay; those before it go.
  ##     Kind of no more than `limit` judgements in rows keeps each row, number before first too.
  ##   Mark of doubted claim comes from its whole log, as `marks` gives it, so window moves no mark.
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
    for k in rows[first .. ^1]:
      var tally = claims[k].toTally
      tally.is_doubted = marks[k]
      result.add tally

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


func bandWhole(tallies: openArray[Tally]): Option[Band] =
  ## Compute one band of tallies that take score, across each level.
  ##   Cell of doubted claims reads it so (#1191).
  ##   Band is none where none takes score.
  var sum: Tally
  for tally in tallies: sum.add tally
  if sum.count == 0: return none(Band)
  some(sum.toBand(BANDS_PERCENT[0][0], BANDS_PERCENT[^1][1]))


func bands*(claims: openArray[Claim]): seq[Band] =
  ## List bands of confidence of claims that take score, as their tallies give them.
  claims.mapIt(it.toTally).bands


func figuresSummed(tallies: openArray[Tally]): Figures =
  ## Compute figures of tallies but their bands.
  ##   Figures are count and hits of claims that take score, and their mean baseline score.
  ##   Figures are count and mean score of numbers too.
  ##   Each comes from exact sum.
  ##   Table of base rates reads bands of levels apart.
  ##     So it computes no band it leaves unread (VII.3).
  var total: Tally
  for tally in tallies: total.add tally
  result.count = total.count
  result.hits = total.hits
  result.score = (if total.count > 0: total.score.toFloat / float(total.count) else: NaN)
  result.count_number = total.count_number
  result.score_number = (if total.count_number > 0:
    total.score_number.toFloat / float(total.count_number) else: NaN)


func figures*(tallies: openArray[Tally]): Figures =
  ## Compute figures of tallies: their sums (`figuresSummed`), and their bands of confidence.
  result = tallies.figuresSummed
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
  ## Format lines of figures of each group, as verb `figures` prints them.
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


func rowBase(
  name: string, figures: Figures, levels: openArray[Band], doubted: Option[Band]
): seq[string] =
  ## Format row of kind in table of base rates.
  ##   Row holds name, cell of each band of `BANDS_PERCENT` from levels, and cell of doubted claims.
  ##   Then come claims held, their mean baseline score, numbers and their mean score from figures.
  ##   `-` stands where no claim fills cell.
  ##   Levels leave doubted claims out, and figures count each (#1191).
  result.add name
  for (low, _) in BANDS_PERCENT:
    let found = levels.filterIt(it.low == low)
    result.add (if found.len > 0: found[0].cellBand else: CELL_NONE)
  result.add (if doubted.isSome: doubted.get.cellBand else: CELL_NONE)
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


func linesBase*(tallies: openArray[Tally]): seq[string] =
  ## Format lines of table of base rates, as start hook prints it (GUIDE.md).
  ##   Lines are legend, heads, then one row for each kind whose claims or numbers take score.
  ##   Rows come from marks of delegate:
  ##     Tally of each row `stop` writes, one for each claim.
  ##     Tallies of prior of such rows.
  ##   Call whose input names no `subagent_type` gives kind of none.
  ##   Each kind keeps row of own (#1119).
  ##     It does so as calibration feeds back by kind and transfers little to other tasks.
  ##       Sources of both facts are Lichtenstein and Fischhoff 1980, and Kelly and Mandel 2024.
  ##   Doubted claim of each call takes column of own, which no level counts (`D1 d` of #1191).
  ##   Table is Markdown (`linesMarkdown`).
  let delegate = tallies.filterIt(it.marker != Marker.Resolver)
  var rows: seq[seq[string]]
  for group in groups([], {Field.Kind}, delegate):  # Tallies alone: each row is tally of one.
    let figures = group.tallies.figuresSummed
    if figures.count + figures.count_number == 0: continue
    let levels = group.tallies.filterIt(not it.is_doubted).bands
    rows.add rowBase((if group.key.len > 0: group.key else: KIND_NONE), figures, levels,
      group.tallies.filterIt(it.is_doubted).bandWhole)
  if rows.len == 0: return
  var heads = @["kind"]
  for (low, high) in BANDS_PERCENT: heads.add $low & "-" & $high & "%"
  heads.add HEAD_DOUBTED
  heads.add HEADS_BASE
  @[LINE_LEGEND] & linesMarkdown(heads, rows)


func percentile(sorted: openArray[float], fraction: float): float =
  ## Find value at fraction of sorted values, straight between two nearest ranks.
  ##   Definition 7 of Hyndman and Fan (1996) gives it: rank `fraction × (count − 1)` from 0.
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
  ## Format lines of table of spread, as start hook and verb `figures` print it (GUIDE.md).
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


func cellForm(judgements: openArray[JudgementScored]): string =
  ## Format cell of kind and form: share held at mean figure stated, of how many.
  if judgements.len == 0: return CELL_NONE
  let
    held = judgements.countIt(it.is_hit) / judgements.len
    stated = judgements.mapIt(it.confidence).sum / float(judgements.len)
  held.cellPercent & " at " & stated.cellPercent & " of " & $judgements.len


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


func linesForms*(judgements: openArray[JudgementScored]): seq[string] =
  ## Format table of share held of each kind and form, then table of gap of each form (#1515).
  ##   Cell of kind and form reads last `JUDGEMENTS_WINDOW` judgements of both, as `D4 a` rules.
  ##   Row `all` reads last judgements of each form of all kinds, as map reads them.
  ##   No judgement gives no line.
  if judgements.len == 0: return
  var kinds = judgements.mapIt(it.kind).deduplicate
  kinds.sort
  var rows: seq[seq[string]]
  for kind in kinds & KIND_ALL_FORMS:
    let window = (if kind == KIND_ALL_FORMS: judgements.toSeq
      else: judgements.filterIt(it.kind == kind)).windowForms
    var row = @[(if kind.len > 0: kind else: KIND_NONE)]
    for form in FormClaim.Some..FormClaim.Other: row.add window.filterIt(it.form == form).cellForm
    rows.add row
  @[LINE_FORMS] & linesMarkdown(HEADS_FORMS, rows) & judgements.linesGaps


proc readLogs(root: string): tuple[claims: seq[Claim], tallies: seq[Tally]] =
  ## Read claim of each row that counts (`claimsCounted`), and each tally of each prior.
  ##   Read them from each log of tree at root (#1049).
  for log in root.logsTree:
    result.claims.add log.claimsCounted
    if log.prior.isSome: result.tallies.add log.prior.get.tallies


proc linesTree*(root, names: string): seq[string] =
  ## Format lines of verb `figures` over each log of tree at root, prior of each included.
  ##   Marks of delegate and of resolver stand apart.
  ##   Then come groups of fields that names give, as `kind,effort`, with marks apart too.
  ##   One line stands where no log holds row or tally.
  ##   `ValueError` for row or name that reads no way, and `IOError` where root holds no repository.
  let
    (claims, tallies) = root.readLogs
    fields = names.fieldsNamed
  if claims.len + tallies.len == 0: return @[LINE_NO_ROW]
  # Marks of delegate and of resolver stay apart, so that figures compare them (#964).
  result = claims.groups({Field.Marker}, tallies).linesFigures
  if fields.card > 0: result.add claims.groups(fields + {Field.Marker}, tallies).linesFigures


proc ratesTree*(root: string): seq[string] =
  ## Compute base rate of each kind over logs of tree at root, prior of each included.
  ##   Rate is as `start` prints it (`linesBase`).
  ##   Result is one line that names fault where tree or its log reads no way.
  ##   Doubted claim of each call is marked within its log, as roll marks it (#1191).
  ##   Table reads last `JUDGEMENTS_WINDOW` judgements of each kind (`talliesRecent`, #1533).
  try:
    var
      claims: seq[Claim]
      marks: seq[bool]
      tallies_prior: seq[Tally]
    for log in root.logsTree:
      let counted = log.claimsCounted
      claims.add counted
      marks.add counted.marksDoubted
      if log.prior.isSome: tallies_prior.add log.prior.get.tallies
    claims.talliesRecent(marks, tallies_prior).linesBase
  except CatchableError as error: @[LINE_NO_RATE & error.msg]


proc formsTree*(root: string): seq[string] =
  ## Compute tables of each kind and form over rows of logs of tree at root (`linesForms`).
  ##   Result is none where tree or its log reads no way, as `ratesTree` names that fault.
  ##   Prior keeps no form, so its tallies count none; each form reads its last rows alone.
  try: root.claimsTree.judgementsScored.linesForms
  except CatchableError: @[]


proc gapsTree*(root: string): seq[string] =
  ## Compute table of gap of each form over rows of logs of tree at root (`linesGaps`).
  ##   Result is none where tree or its log reads no way, or holds no judgement.
  try:
    let judgements = root.claimsTree.judgementsScored
    if judgements.len == 0: @[] else: judgements.linesGaps
  except CatchableError: @[]


proc noticeStop*(
  root, session: string; subagents: Subagents; logged: Option[int]; is_reply = false
) =
  ## Write gap of each form as notice of conversation, where reflection of stop logged rows.
  ##   Next prompt gives it once (`takeNotice`), as `D6 a` of #1515 rules.
  ##   Rows of ruling alone write none, as notice follows reflection.
  ##   Log that could not be written gives none too, as `logStop` then counts none.
  ##   Table reads all delegates (`gapsTree`), and never gap of one delegate.
  if logged.get(0) > 0 and subagents.isReflected(is_reply = is_reply):
    writeNotice(session, root.gapsTree)


proc spreadTree*(root: string): seq[string] =
  ## Compute spread of each kind over rows of logs of tree at root.
  ##   Spread is as `start` and verb `figures` print it (`linesSpread`).
  ##   Result is none where tree or its log reads no way, as `ratesTree` names that fault.
  try: root.readLogs.claims.linesSpread
  except CatchableError: @[]
