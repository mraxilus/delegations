## Measure how well delegates forecast, as research on superforecasters measures it (#2012).
##   Each measure reads logs of claims alone, and page of knower shows it.
##
##   |----------------|--------------------------------------------------------------------------|
##   | Measure        | Question it answers                                                      |
##   |----------------|--------------------------------------------------------------------------|
##   | `gapHeld`      | Do claims hold as often as their figures say?                            |
##   | `orderPairs`   | Does claim that held carry higher figure than claim that missed?         |
##   | `gainPast`     | Does figure say more than share that such claims held before?            |
##   | `coverage`     | Do ranges hold result as often as they say?                              |
##   | `dotsHeld`     | How often do claims hold at each figure, and how far can luck move that? |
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
    high*: float  ## Bound range above, at 95th percentile.
    outcome*: float  ## Hold value that result gives.

  Measure* = object  ## Define measure over claims, with its 90% band.
    count*: int  ## Count claims that measure reads.
    value*: float  ## Hold measure over each claim once.
    low*: float  ## Hold 5th percentile of resamples.
    high*: float  ## Hold 95th percentile of resamples.
    is_thin*: bool
      ## Tell whether too few claims stand behind measure for its band to say anything.
      ##   Claims that all agree give band of no width, however few they are.

  Dot* = object  ## Define dot of curve: judgements whose figures lie close, taken together.
    count*: int  ## Count judgements of dot.
    figure*: float  ## Hold their mean figure, from 0.5 to 1.
    share*: float  ## Hold share of them that held.
    low*: float  ## Hold 5th percentile of that share, were each figure true.
    high*: float  ## Hold 95th percentile of that share, were each figure true.
    beyond*: float
      ## Hold chance that luck alone puts share outside band.
      ##   Share moves by whole claims, so it is under 10%.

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
    ##     Formula gives it, for normal measure: `sqrt(0.05 × 0.95 / 1000) / φ(z) / z`, `z` 1.645.
  SEED_RESAMPLES = 2012  ## Fix seed of resamples, so same logs give same page.
  FRACTIONS_BAND = (low: 0.05, high: 0.95)  ## Pick ends of 90% band.
  CLAIMS_MEASURE_MIN* = JUDGEMENTS_FIT_MIN
    ## Count claims under which measure is thin.
    ##   Map of form asks as many, as fewer say little (`claims_map.nim`).
    ##   Band of 30 claims is slightly too narrow already (`PROVENANCE.md`, Measures of forecasts).
  PARTS_MEASURE_MIN = 10
    ## Count calls, hits and misses under which measure that weighs them is thin.
    ##   Choice: with fewer, one of them carries over tenth of measure.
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
  WIDTH_DOT = 0.05
    ## Hold width of figures that one dot of curve joins at least.
    ##   Choice: ten dots over 50% to 100% stay apart on small curve, and twenty overlap.
  CLAIMS_DOT_MIN* = 20
    ## Count judgements that one dot holds at least, so it joins further steps until it does.
    ##   Choice: table of start calls cell of 20 claims enough to start from (#1962).
    ##     At 1, dots of one or two claims fill curve of small delegate, and luck explains each.
    ##     At 30, delegate of 100 claims keeps two dots, and shape of its curve goes.
  EPSILON_STEP = 1e-9  ## Hold figure on edge in its lower step, past rounding of floats.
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
    let values = [number.low, number.high, number.outcome.get]
    if values.anyIt(it <= unit.get.zero) or seen.containsOrIncl(claim.identity): continue
    let logs = values.mapIt(ln(it - unit.get.zero))
    result.add NumberMeasured(date: claim.date, project: claim.project, kind: claim.kind,
      call: claim.keyCall, low: logs[0], high: logs[1], outcome: logs[2])


proc dayMonday*(date: string): string =
  ## Find Monday of week of day, so measures of one week group by it.
  let day = date.parse(FORMAT_DATE, utc())
  (day - initDuration(days = ord(day.weekday))).format(FORMAT_DATE)



#[ Bands ]#

proc measured(value: Weighted; calls: openArray[string]; is_thin = false): Option[Measure] =
  ## Give measure over claims of calls, and its band over resamples of whole calls.
  ##   Few claims or few calls leave it thin, and so does its caller for reason of its own.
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
  some(Measure(
    count: calls.len,
    value: once.get,
    low: values.percentile(FRACTIONS_BAND.low),
    high: values.percentile(FRACTIONS_BAND.high),
    is_thin: is_thin or calls.len < CLAIMS_MEASURE_MIN or by_call.len < PARTS_MEASURE_MIN,
  ))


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
  ##   At 0, figure scores as well as share of its kind and form does.
  ##     It can still say more than that share, as delegate who is too careful loses score.
  judgements.mapIt(it.score(it.judgement.confidence) - it.score(it.share_past))
    .meanMeasured(judgements.calls)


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
  ##   Few hits or few misses leave it thin, since each one stands in many pairs.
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
  let count_hits = judgements.countIt(it.judgement.is_hit)
  ordered.measured(judgements.calls,
    is_thin = min(count_hits, judgements.len - count_hits) < PARTS_MEASURE_MIN)



#[ Curve of Shares Held ]#

func bandTrue(figures: openArray[float]): tuple[low, high, beyond: float] =
  ## Compute 5th and 95th percentiles of share that holds, were each figure chance of its claim,
  ##     and chance that share falls outside them.
  ##   It walks chance of each count of hits, one claim after another, so it needs no resample.
  ##     Percentile is least count whose chance, with that of each lower one, reaches it.
  ##   Cost: it takes claims of one call as independent.
  ##     Ties inside calls widen band of gap of all delegates by 6% alone (`PROVENANCE.md`,
  ##         Measures of forecasts).

  # Walk chance of each count of hits, from no claim to all.
  var chances = @[1.0]
  for figure in figures:
    chances.add 0
    for hits in countdown(chances.high, 1):
      chances[hits] = chances[hits] * (1 - figure) + chances[hits-1] * figure
    chances[0] *= 1 - figure

  # Read each end as count of hits; sum that rounding leaves under fraction counts as reaching it.
  let
    below = chances.cumsummed
    low = below.countIt(it < FRACTIONS_BAND.low - EPSILON_STEP)
    high = below.countIt(it < FRACTIONS_BAND.high - EPSILON_STEP)
  (
    low: low / figures.len,
    high: high / figures.len,
    beyond: 1 - chances[low..high].sum,
  )


func dotsHeld*(judgements: openArray[JudgementMeasured]): seq[Dot] =
  ## Join judgements whose figures lie close into dots, from lowest figure, each with its band.
  ##   Dot takes whole steps of `WIDTH_DOT`, upper end inside, until it holds `CLAIMS_DOT_MIN`.
  ##     Steps that stay under it at end join last dot, so each claim stands in one dot.
  ##   Dot outside its band shows figures that luck does not explain.
  ##     Luck puts few dots there too, and `beyond` says how often.
  ##   Rejected: curve that never falls, as Dimitriadis, Gneiting and Jordan (2021) draw it.
  ##     It takes no steps, whose choice moves each dot, but its band judges line and no dot.
  ##     So reader takes dot of two claims outside it as proven.
  let sorted = judgements.sortedByIt(it.judgement.confidence)

  func step(judgement: JudgementMeasured): int =
    ## Count steps below figure; 50% stands in first one.
    max(0, int(ceil((judgement.judgement.confidence - 0.5) / WIDTH_DOT - EPSILON_STEP)) - 1)

  # Cut sorted judgements where step ends and dot holds enough.
  var starts = @[0]
  for i in 1..sorted.high:
    if sorted[i].step != sorted[i-1].step and i - starts[^1] >= CLAIMS_DOT_MIN: starts.add i
  if starts.len > 1 and sorted.len - starts[^1] < CLAIMS_DOT_MIN: starts.setLen starts.len - 1

  # Measure each dot over its own judgements.
  if sorted.len == 0: return
  for k, start in starts:
    let
      own = sorted[start ..< (if k < starts.high: starts[k+1] else: sorted.len)]
      figures = own.mapIt(it.judgement.confidence)
      band = figures.bandTrue
    result.add Dot(
      count: own.len,
      figure: figures.sum / float(own.len),
      share: own.countIt(it.judgement.is_hit) / own.len,
      low: band.low,
      high: band.high,
      beyond: band.beyond,
    )



#[ Measures of Ranges ]#

func calls(numbers: openArray[NumberMeasured]): seq[string] = numbers.mapIt(it.call)
  ## List call of each number, by delegate and id.


proc coverage*(numbers: openArray[NumberMeasured]): Option[Measure] =
  ## Measure share of ranges of 90% that hold their result, each end inside.
  numbers.mapIt(float(ord(it.low <= it.outcome and it.outcome <= it.high)))
    .meanMeasured(numbers.calls)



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
