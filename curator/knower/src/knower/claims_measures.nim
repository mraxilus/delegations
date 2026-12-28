## Measure how well delegates forecast, as research on superforecasters measures it (#2012).
##   Each measure reads logs of claims alone, and page of knower shows it.
##
##   |----------------|--------------------------------------------------------------------------|
##   | Measure        | Question it answers                                                      |
##   |----------------|--------------------------------------------------------------------------|
##   | `gapHeld`      | Do claims hold as often as their figures say?                            |
##   | `orderPairs`   | Does claim that held carry higher figure than claim that missed?         |
##   | `gainPast`     | Does figure say more than share that such claims held before?            |
##   | `lossRounded`  | Do fine figures say more than rough ones?                                |
##   | `coverage`     | Do ranges hold result as often as they say?                              |
##   | `ratioWidth`   | Are ranges as wide as results ask?                                       |
##   | `curveHeld`    | How often do claims hold at each figure?                                 |
##   | `marksChecked` | How often does second reader mark claim as delegate marked it?           |
##   |----------------|--------------------------------------------------------------------------|
##
##   Judgement stands on its side of 50%, so claim at 20% that missed reads as hit at 80%.
##     Pick of Architect stays out, as it holds chance of each option and no judgement.
##   Band of each measure is 90% percentile band of `RESAMPLES` resamples of whole calls.
##     Claims of one call share its report, so they hold or miss together.
##     Rejected: resample of single claims, whose band is narrower than data allow.
##     Cost: calls of one task, or of one day, count as independent, so band can be too narrow.
##     Cost: band of about 30 claims holds true measure in 82% to 84% of simulated logs, not in 90%.
##       At 100 claims or more it does so in 85% to 93% (`PROVENANCE.md`, Measures of forecasts).
##   Order compares claims of one kind and form alone.
##     Rejected: pairs across kinds, as easy kind then lifts order that no figure earned.
##     Order never compares with that of superforecasters: their figures run from 0% to 100%.
##   Past share reads claims of other projects on earlier days, so it never holds its own claim.
##     It is mean of shares held, drawn to share of all kinds by `WEIGHT_CLASS` claims.
##   Seed of resamples is fixed, so same logs give same band.
##
##   Cost: each measure walks its claims `RESAMPLES` times.

{.experimental: "strictFuncs".}

import std/[algorithm, math, options, random, sequtils, sets, tables, times]
from ./blocks import FormClaim
import ./[claims_log, claims_map, claims_scores]


type  #  Define claims as measures read them, and measures with their bands.
  JudgementMeasured* = object  ## Define judgement on its side of 50%, and share held before it.
    judgement*: JudgementScored  ## Hold judgement, turned where its figure lay under 50%.
    project*: string
      ## Name role string of branch that wrote row, as `curator/overseer`.
      ##   It stands here and not in `JudgementScored`, which each start of delegate copies.
    share_past*: float  ## Hold share that claims of its kind and form held before, elsewhere.

  NumberMeasured* = object  ## Define range of 90%, and its result, each on logarithm of its unit.
    date*: string  ## Name day of reflection, as `2026-11-20`.
    project*: string  ## Name role string of branch that wrote row.
    kind*: string  ## Name kind of call that number takes.
    call*: string  ## Name call by delegate and id (`keyCall`), so its numbers resample together.
    low*: float  ## Bound range below, at 5th percentile.
    median*: float  ## Hold 50th percentile.
    high*: float  ## Bound range above, at 95th percentile.
    outcome*: float  ## Hold value that result gives.

  Measure* = object  ## Define measure over claims, with its 90% band.
    count*: int  ## Count claims that measure reads.
    value*: float  ## Hold measure over each claim once.
    low*: float  ## Hold 5th percentile of resamples.
    high*: float  ## Hold 95th percentile of resamples.

  PointCurve* = object  ## Define point of curve of shares held, at one figure stated.
    figure*: float  ## Hold figure stated, from 0.5 to 1.
    count*: int  ## Count judgements that state it.
    share*: float  ## Hold share held there, as curve that never falls fits it.
    low*: float  ## Hold 5th percentile of share, were each figure true.
    high*: float  ## Hold 95th percentile of share, were each figure true.

  MarksChecked* = object  ## Define count of judgements that delegate and resolver both marked.
    count*: int  ## Count judgements marked by both.
    agreed*: int  ## Count judgements that both marked alike.
    hits*: int  ## Count judgements that delegate marked as hit.
    hits_refused*: int  ## Count judgements of `hits` that resolver marked as miss.

  Weighted = proc (weights: seq[float]): Option[float] {.closure, noSideEffect.}
    ## Define measure as function of weight of each claim; none where weights leave no claim.

  Classes = seq[seq[seq[int]]]
    ## Define places of judgements by class of kind and form, then by figure, from lowest.

  Past = tuple[kind: string, form: FormClaim, project: string]
    ## Define claims that share of past counts; empty kind and project stand for each one.


const  #  Fix resamples, weights of past share, and constants of ranges.
  RESAMPLES* = 1000
    ## Count resamples of each band.
    ##   Choice: each end of band then moves by about 4% of half its width between seeds.
    ##     Formula gives it, for normal measure: `sqrt(0.05 × 0.95 / 1000) / φ(z) / z` at `SCORE_Z`.
  SEED_RESAMPLES = 2012  ## Fix seed of resamples, so same logs give same page.
  FRACTIONS_BAND = (low: 0.05, high: 0.95)  ## Pick ends of 90% band.
  SHARE_PRIOR = 0.8
    ## Hold share that claims held before any other project logged one.
    ##   Choice: near share of all claims, 82% at `237ad22e1`; it weighs on first days alone.
    ##     At 0.7 gain of all delegates reads 0.6 points, and at 0.9 it reads −0.2.
  WEIGHT_PRIOR = 10.0
    ## Weigh `SHARE_PRIOR` as so many claims.
    ##   Choice: first day of any project outweighs it.
    ##     Weight from 1 to 50 moves gain of all delegates by 0.1 points at most.
  WEIGHT_CLASS = 20.0
    ## Weigh share of all kinds as so many claims of one class.
    ##   Choice: table of start calls cell of 20 claims enough to start from (#1962).
    ##     Weight from 5 to 80 moves gain of all delegates by 0.24 points at most.
  CONFIDENCE_RANGE = 0.9
    ## Hold confidence of ranges that measures read.
    ##   Rows before 2026-11-26 state 80%, and share of both in one figure answers no question.
  FIGURES_WHOLE = 1000.0  ## Count steps of figure from 0 to 1, so equal figures share step.
  SCORE_Z = 1.6448536269514722  ## Hold 95th percentile of normal of mean 0 and spread 1.
  FORMAT_DATE = "yyyy-MM-dd"  ## Read day of row.



#[ Claims Measured ]#

func side(judgement: JudgementScored): JudgementScored =
  ## Turn judgement under 50% to its other side, as `D3 c` of #964 turns claim of band.
  result = judgement
  if judgement.confidence < 0.5:
    result.confidence = 1 - judgement.confidence
    result.is_hit = not judgement.is_hit


func judgementsMeasured*(claims: openArray[Claim]): seq[JudgementMeasured] =
  ## Read each judgement once (`judged`), on its side, with share held before, in order of day.
  ##   Share is `(h + w·g) / (n + w)`, for `h` of `n` claims of its kind and form, `w`
  ##       `WEIGHT_CLASS`, and `g` share of every kind.
  ##     `g` starts from `SHARE_PRIOR`, as first day has no past.
  ##   Both read other projects on earlier days alone.

  func pasts(measured: JudgementMeasured): array[4, Past] =
    ## Name claims of class and of every class, of every project and of own.
    let (kind, form) = (measured.judgement.kind, measured.judgement.form)
    [(kind, form, ""), (kind, form, measured.project), ("", FormClaim.Unspecified, ""),
      ("", FormClaim.Unspecified, measured.project)]

  var hits, counts: CountTable[Past]

  func others(measured: JudgementMeasured, first: int): tuple[hits, count: float] =
    ## Count claims of other projects, as those of every project less own.
    let (every, own) = (measured.pasts[first], measured.pasts[first + 1])
    (float(hits[every] - hits[own]), float(counts[every] - counts[own]))

  # Read each judgement on its side, in order of day.
  for claim in claims.judged:
    result.add JudgementMeasured(judgement: claim.toJudgementScored.side, project: claim.project)
  result.sort(proc (a, b: JudgementMeasured): int = cmp(a.judgement.date, b.judgement.date))

  # Read each day against days before it, then add it to them.
  var first = 0
  while first < result.len:
    var after = first
    while after < result.len and result[after].judgement.date == result[first].judgement.date:
      inc after
    for i in first..<after:
      let
        measured = result[i]
        (hits_class, count_class) = measured.others(0)
        (hits_every, count_every) = measured.others(2)
        every = (hits_every + WEIGHT_PRIOR * SHARE_PRIOR) / (count_every + WEIGHT_PRIOR)
      result[i].share_past = (hits_class + WEIGHT_CLASS * every) / (count_class + WEIGHT_CLASS)
    for measured in result[first..<after]:
      for past in measured.pasts:
        counts.inc past
        hits.inc(past, ord(measured.judgement.is_hit))
    first = after


func numbersMeasured*(claims: openArray[Claim]): seq[NumberMeasured] =
  ## Read each range of 90% that has result, once, on logarithm above zero point of its unit.
  ##   First mark of each claim counts, as `judgementsScored` reads it.
  ##   Number of no unit or no result gives none, and nor does value at or under zero point.
  ##     Nor does number annulled, as it takes no score either (`scoreNumber`).
  ##   Range holds result by its numbers, so mark of delegate decides nothing here.
  var seen: HashSet[string]
  for claim in claims:
    if claim.number.isNone or claim.marker == Marker.Resolver or
        claim.state notin {State.Hit, State.Miss}: continue
    let (number, unit) = (claim.number.get, claim.unitClaim)
    if unit.isNone or number.outcome.isNone: continue
    if abs(claim.confidence - CONFIDENCE_RANGE) > 0.5 / FIGURES_WHOLE: continue
    let values = [number.low, number.median, number.high, number.outcome.get]
    if values.anyIt(it <= unit.get.zero) or seen.containsOrIncl(claim.identity): continue
    let logs = values.mapIt(ln(it - unit.get.zero))
    result.add NumberMeasured(date: claim.date, project: claim.project, kind: claim.kind,
      call: claim.keyCall, low: logs[0], median: logs[1], high: logs[2], outcome: logs[3])


proc dayMonday*(date: string): string =
  ## Find Monday of week of day, so measures of one week group by it.
  let day = date.parse(FORMAT_DATE, utc())
  (day - initDuration(days = ord(day.weekday))).format(FORMAT_DATE)



#[ Bands ]#

proc measured(value: Weighted, calls: openArray[string]): Option[Measure] =
  ## Give measure over claims of calls, and its band over resamples of whole calls.
  ##   Resample draws as many calls as there are, each time from all of them.
  ##     So claim weighs as often as its call is drawn.
  ##   Resample that leaves measure none counts none.
  let once = value(newSeqWith(calls.len, 1.0))
  if once.isNone: return

  # Number calls, so draw of call reaches each of its claims.
  var by_call: Table[string, int]
  let at = calls.mapIt(by_call.mgetOrPut(it, by_call.len))
  var
    random = initRand(SEED_RESAMPLES)
    values: seq[float]
  for _ in 1..RESAMPLES:
    var draws = newSeq[float](by_call.len)
    for _ in 1..by_call.len: draws[random.rand(by_call.len - 1)] += 1
    let drawn = value(at.mapIt(draws[it]))
    if drawn.isSome: values.add drawn.get
  values.sort
  some(Measure(count: calls.len, value: once.get, low: values.percentile(FRACTIONS_BAND.low),
    high: values.percentile(FRACTIONS_BAND.high)))


func ratioWeighted(tops, bottoms: seq[float]): Weighted =
  ## Make measure that divides weighted sum of tops by that of bottoms.
  result = func (weights: seq[float]): Option[float] =
    var (top, bottom) = (0.0, 0.0)
    for i, weight in weights:
      top += weight * tops[i]
      bottom += weight * bottoms[i]
    if bottom > 0: some(top / bottom) else: none(float)


proc meanMeasured(values: seq[float], calls: openArray[string]): Option[Measure] =
  ## Give mean of values of claims of calls, with its band.
  ratioWeighted(values, newSeqWith(values.len, 1.0)).measured(calls)


func calls(judgements: openArray[JudgementMeasured]): seq[string] =
  ## List call of each judgement, by delegate and id.
  judgements.mapIt(it.judgement.order)



#[ Measures of Judgements ]#

func score(judgement: JudgementMeasured, figure: float): float =
  ## Compute baseline score of figure for judgement, as log of claims scores it (`scoreBaseline`).
  let state = (if judgement.judgement.is_hit: State.Hit else: State.Miss)
  Claim(confidence: figure, state: state).scoreBaseline.get


proc gapHeld*(judgements: openArray[JudgementMeasured]): Option[Measure] =
  ## Measure share held less mean figure; above 0, figures are too careful.
  ##   Superforecasters are off by 0.01, and other forecasters by 0.04.
  ##     Source is Mellers and others (2015), Table 1.
  judgements.mapIt(float(ord(it.judgement.is_hit)) - it.judgement.confidence)
    .meanMeasured(judgements.calls)


proc gainPast*(judgements: openArray[JudgementMeasured]): Option[Measure] =
  ## Measure baseline score of figures less that of share held before, in points.
  ##   At 0, figure says no more than share of its kind and form.
  judgements.mapIt(it.score(it.judgement.confidence) - it.score(it.share_past))
    .meanMeasured(judgements.calls)


proc lossRounded*(judgements: openArray[JudgementMeasured], levels: Positive): Option[Measure] =
  ## Measure baseline score that figures lose where each reads as mean of its level, in points.
  ##   Levels split 50% to 100% evenly, and figure on edge falls in lower one.
  ##   Method is that of Friedman and others (draft of 2017), who round to middle of level.
  ##     Mean of level is kinder to rounding, and leaves mean figure as it was.
  ##       So loss shows what order of figures inside level says, and no shift of figures.
  let places = judgements.mapIt((block:
    let steps = int(round((it.judgement.confidence - 0.5) * FIGURES_WHOLE))
    max(0, ceilDiv(steps * 2 * levels, int(FIGURES_WHOLE)) - 1)))
  var
    sums = newSeq[float](levels)
    counts = newSeq[float](levels)
  for i, place in places:
    sums[place] += judgements[i].judgement.confidence
    counts[place] += 1
  var losses: seq[float]
  for i, place in places:
    let judgement = judgements[i]
    losses.add judgement.score(judgement.judgement.confidence) -
      judgement.score(sums[place] / counts[place])
  losses.meanMeasured(judgements.calls)


func classes(judgements: openArray[JudgementMeasured]): Classes =
  ## Place judgements by class of kind and form, then by figure, from lowest.
  ##   Figures of one step of `FIGURES_WHOLE` tie, so turn of side by one minus splits none.
  var by_class: OrderedTable[(string, FormClaim), OrderedTable[int, seq[int]]]
  for i, measured in judgements:
    let judgement = measured.judgement
    by_class.mgetOrPut((judgement.kind, judgement.form))
      .mgetOrPut(int(round(judgement.confidence * FIGURES_WHOLE))).add i
  for steps in by_class.mvalues:
    steps.sort(proc (a, b: (int, seq[int])): int = cmp(a[0], b[0]))
    result.add steps.values.toSeq


func pairsOrdered(classes: Classes; hits, misses: openArray[float]): tuple[ordered, all: float] =
  ## Weigh pairs of hit and miss of one class, and those whose hit carries higher figure.
  ##   Pair of equal figures counts as half ordered.
  for steps in classes:
    var hits_class, misses_class = 0.0
    for places in steps:
      let (hit, miss) = (places.mapIt(hits[it]).sum, places.mapIt(misses[it]).sum)
      result.ordered += hit * (misses_class + miss / 2)
      hits_class += hit
      misses_class += miss
    result.all += hits_class * misses_class


proc orderPairs*(judgements: openArray[JudgementMeasured]): Option[Measure] =
  ## Measure share of pairs, one held and one missed, whose hit carries higher figure.
  ##   Pairs stand within one kind and form, and coin gives 0.5.
  ##   It is area under curve of operating characteristic, pooled over classes by their pairs.
  let
    classes = judgements.classes
    hits = judgements.mapIt(float(ord(it.judgement.is_hit)))
  let ordered: Weighted = func (weights: seq[float]): Option[float] =
    var held, missed: seq[float]
    for i, weight in weights:
      held.add weight * hits[i]
      missed.add weight * (1 - hits[i])
    let pairs = classes.pairsOrdered(held, missed)
    if pairs.all > 0: some(pairs.ordered / pairs.all) else: none(float)
  ordered.measured(judgements.calls)


func orderTrue*(judgements: openArray[JudgementMeasured]): Option[float] =
  ## Compute share of pairs in order that same figures would give, were each figure true.
  ##   So delegate whose figures hardly differ reads low here, however true they are.
  ##   It is ratio of expected counts, as each claim holds by chance of its own figure.
  let
    held = judgements.mapIt(it.judgement.confidence)
    missed = held.mapIt(1 - it)
    pairs = judgements.classes.pairsOrdered(held, missed)
    own = toSeq(0..held.high).mapIt(held[it] * missed[it]).sum  # Claim makes no pair with itself.
  if pairs.all - own > 0: some((pairs.ordered - own / 2) / (pairs.all - own)) else: none(float)



#[ Curve of Shares Held ]#

func sharesRising(hits, counts: openArray[float]): seq[float] =
  ## Fit shares that never fall to hits of counts, by pooling neighbours that fall.
  ##   It is isotonic regression, as Dimitriadis, Gneiting and Jordan (2021) draw curve.
  ##     So curve takes no bins, whose choice moves each point.
  var pools: seq[tuple[hits, count: float, steps: int]]
  for i, hit in hits:
    pools.add (hit, counts[i], 1)
    while pools.len > 1 and
        pools[^2].hits * pools[^1].count >= pools[^1].hits * pools[^2].count:
      let last = pools.pop
      pools[^1] = (pools[^1].hits + last.hits, pools[^1].count + last.count,
        pools[^1].steps + last.steps)
  for pool in pools: result.add newSeqWith(pool.steps, pool.hits / pool.count)


proc curveHeld*(judgements: openArray[JudgementMeasured]): seq[PointCurve] =
  ## Fit share held at each figure stated, and band that share keeps to were each figure true.
  ##   Band draws each claim by chance of its own figure, `RESAMPLES` times, and fits again.
  ##     Curve outside it shows figures that mislead, and one inside it shows none.
  ##     Cost: it draws claims of one call apart, so it is narrower than their ties allow.
  var by_step: OrderedTable[int, seq[JudgementScored]]
  for measured in judgements:
    by_step.mgetOrPut(int(round(measured.judgement.confidence * FIGURES_WHOLE)))
      .add measured.judgement
  by_step.sort(proc (a, b: (int, seq[JudgementScored])): int = cmp(a[0], b[0]))
  let
    steps = by_step.values.toSeq
    counts = steps.mapIt(float(it.len))
    shares = steps.mapIt(float(it.countIt(it.is_hit))).sharesRising(counts)
  var
    random = initRand(SEED_RESAMPLES)
    drawn = newSeq[seq[float]](steps.len)
  for _ in 1..RESAMPLES:
    var hits = newSeq[float](steps.len)
    for i, step in steps:
      for judgement in step: hits[i] += float(ord(random.rand(1.0) < judgement.confidence))
    for i, share in hits.sharesRising(counts): drawn[i].add share
  for i, step in steps:
    drawn[i].sort
    result.add PointCurve(figure: step[0].confidence, count: step.len, share: shares[i],
      low: drawn[i].percentile(FRACTIONS_BAND.low), high: drawn[i].percentile(FRACTIONS_BAND.high))



#[ Measures of Ranges ]#

func calls(numbers: openArray[NumberMeasured]): seq[string] = numbers.mapIt(it.call)
  ## List call of each number, by delegate and id.


proc coverage*(numbers: openArray[NumberMeasured]): Option[Measure] =
  ## Measure share of ranges of 90% that hold their result, each end inside.
  numbers.mapIt(float(ord(it.low <= it.outcome and it.outcome <= it.high)))
    .meanMeasured(numbers.calls)


proc ratioWidth*(numbers: openArray[NumberMeasured]): Option[Measure] =
  ## Measure mean miss that ranges say over mean miss of their middle figures, on logarithm.
  ##   At 1, ranges are as wide as results ask; above it, they are too wide.
  ##   So ranges that hold each result by width alone read well above 1.
  ##   Range says miss of normal whose 5th and 95th percentiles it names.
  let
    misses = numbers.mapIt(abs(it.outcome - it.median))
    misses_said = numbers.mapIt((it.high - it.low) / (2 * SCORE_Z) * sqrt(2 / PI))
  ratioWeighted(misses_said, misses).measured(numbers.calls)



#[ Marks Checked ]#

func marksChecked*(claims: openArray[Claim]): MarksChecked =
  ## Count judgements that delegate and resolver both marked, and those that both marked alike.
  ##   Delegate marks its own claims, so this is one check of its marks that log holds.
  ##     Resolver marked claims of 2026-11-20 and 2026-11-21 alone (#964).
  ##   Number stays out, as its values decide it.
  let judgements = claims.filterIt(it.number.isNone and it.state in {State.Hit, State.Miss})
  var by_resolver: Table[string, State]
  for claim in judgements:
    if claim.marker == Marker.Resolver: discard by_resolver.hasKeyOrPut(claim.identity, claim.state)
  var seen: HashSet[string]
  for claim in judgements:
    if claim.marker == Marker.Resolver or claim.identity notin by_resolver or
        seen.containsOrIncl(claim.identity): continue
    let is_agreed = by_resolver[claim.identity] == claim.state
    inc result.count
    result.agreed += ord(is_agreed)
    result.hits += ord(claim.state == State.Hit)
    result.hits_refused += ord(claim.state == State.Hit and not is_agreed)
