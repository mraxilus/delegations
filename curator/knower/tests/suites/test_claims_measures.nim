## Hold laws of measures of forecasts that page of knower shows (#2012).
##   Suite holds each measure against second method over seeded random claims:
##     Pairs in order, against walk over each pair of two claims.
##     Share of past, against filter of each earlier claim of other projects.
##     Curve that never falls, against its min-max formula, over every small case.
##   Suite also holds these laws:
##     Side of claim, bands over whole calls, loss of rounding, width of ranges, and marks.
##   Not covered: share of bands that hold true measure, as only simulation of many logs shows it.
##     Record gives that simulation (`PROVENANCE.md`, Measures of forecasts).

{.experimental: "strictFuncs".}

import std/[algorithm, math, options, random, sequtils, unittest]
import ../../src/knower/[blocks, claims_log, claims_map, claims_measures]
import ./fixtures_claims


const  #  Fix samples and bounds of laws.
  TOLERANCE = 1e-9
    ## Bound difference of measure from that of second method.
    ##   Both sum `SAMPLES` floats near 1, so rounding stays under `1e-12` (from formula).
  SAMPLES = 400  ## Count random claims that each law reads: about 66 of each kind and form.
  SEED_MEASURES = 2012  ## Fix seed of random claims.
  KINDS = ["reviewer", "builder"]  ## List kinds that random claims take.
  FORMS = [FormClaim.Some, FormClaim.None, FormClaim.Other]  ## List forms that they take.
  PROJECTS = ["curator", "contributor/ronri/pga", "contributor/bangu/ricysoho"]
    ## List projects that log them.
  DAYS = ["2026-12-01", "2026-12-02", "2026-12-04", "2026-12-07"]  ## List days of claims.
  SAMPLES_RANGE = 20_000
    ## Count random ranges that law of width reads.
    ##   Mean miss of so many has error of about 0.5% (from formula), under `TOLERANCE_WIDTH`.
  TOLERANCE_WIDTH = 0.02
    ## Bound distance of ratio of width of true ranges from 1, at four errors of `SAMPLES_RANGE`.
  TOLERANCE_BAND = 0.15
    ## Bound distance of end of band from that of normal, in half widths.
    ##   Seed moves end by 4%, and one claim of `SAMPLES` moves share by 7% (from formula).
  STEPS_CURVE = 5  ## Count figures of each case of curve, so every case of two claims each runs.


func isNear(value, expected: float): bool = abs(value - expected) <= TOLERANCE
  ## Decide whether value lies within `TOLERANCE` of expected one.


func judgement(
  confidence: float;
  is_hit: bool;
  call = "c";
  date = DAYS[0];
  kind = KINDS[0];
  form = FormClaim.Some;
  project = PROJECTS[0]
): Claim =
  ## Write judgement of figure and state, in call of day, kind, form and project.
  Claim(date: date, delegate: "d".idNamed, call: call, project: project, kind: kind, form: form,
    confidence: confidence, state: (if is_hit: State.Hit else: State.Miss))


func measured(claims: openArray[Claim]): seq[JudgementMeasured] =
  ## Measure claims, each at place of its own, so none reads as second mark of other.
  var placed = @claims
  for i, claim in placed.mpairs: claim.position = i + 1
  placed.judgementsMeasured


proc judgementsDrawn(): seq[Claim] =
  ## Draw judgements of each kind, form, project and day, three to call, some under 50%.
  ##   Figures are whole percents, so many tie.
  var random = initRand(SEED_MEASURES)
  for i in 0..<SAMPLES:
    let confidence = float(random.rand(20..97)) / 100
    result.add judgement(confidence, random.rand(1.0) < confidence, call = $(i div 3),
      date = random.sample(DAYS), kind = random.sample(KINDS), form = random.sample(FORMS),
      project = random.sample(PROJECTS))


func number(low, median, high, outcome: float; call = "c"; confidence = 0.9): Claim =
  ## Write claim of tokens of percentiles and result.
  Claim(date: DAYS[0], delegate: "d".idNamed, kind: KINDS[0], call: call, state: State.Hit,
    confidence: confidence, number: some(Number(low: low, median: median, high: high,
      outcome: some(outcome), unit: UnitNumber.Tokens)))



suite "Internal: Claims measured":
  test "claim under 50% turns to its other side, and claim at 50% or above stays":
    let turned = [judgement(0.2, false), judgement(0.2, true), judgement(0.5, false),
      judgement(0.8, true)].measured
    check turned.mapIt(it.judgement.confidence) == @[0.8, 0.8, 0.5, 0.8]
    check turned.mapIt(it.judgement.is_hit) == @[true, false, false, true]


  test "share of past is share of earlier claims of other projects, drawn to share of all":
    # Second method filters whole log for each claim, and reads weights 20 and 10 at 0.8.
    let judgements = judgementsDrawn().measured
    check judgements.len == SAMPLES
    for one in judgements:
      let
        own = one.judgement
        past = judgements.filterIt(it.judgement.date < own.date and it.project != one.project)
          .mapIt(it.judgement)
        class = past.filterIt(it.kind == own.kind and it.form == own.form)
        every = (float(past.countIt(it.is_hit)) + 8) / (float(past.len) + 10)
      check isNear(one.share_past,
        (float(class.countIt(it.is_hit)) + 20 * every) / (float(class.len) + 20))


  test "first day has no past, so each of its claims takes share 0.8":
    for one in judgementsDrawn().filterIt(it.date == DAYS[0]).measured:
      check isNear(one.share_past, 0.8)


  test "judgement counts once, by first mark of delegate, and carries its project":
    var marked = judgement(0.8, false, project = PROJECTS[1])
    marked.marker = Marker.Resolver
    let judgements = [marked, judgement(0.8, true, project = PROJECTS[1]),
      judgement(0.8, false, project = PROJECTS[1])].judgementsMeasured
    check judgements.len == 1
    check judgements[0].judgement.is_hit and judgements[0].project == PROJECTS[1]


  test "range reads on logarithm above zero point of its unit, and only at 90%":
    let
      kept = number(1e5, 2e5, 4e5, 3e5, call = "a")
      count = Claim(delegate: "d".idNamed, call: "b", state: State.Miss, confidence: 0.9,
        number: some(Number(low: 0, median: 1, high: 3, outcome: some(7.0),
          unit: UnitNumber.Count)))
      numbers = [kept, count, number(1e5, 2e5, 4e5, 3e5, call = "e", confidence = 0.8)]
        .numbersMeasured
    check numbers.len == 2
    check isNear(numbers[0].low, ln(1e5)) and isNear(numbers[0].outcome, ln(3e5))
    check isNear(numbers[1].low, 0) and isNear(numbers[1].outcome, ln(8.0))  # Count plus one.


  test "range counts once, by first mark of delegate, and none where annulled or with no result":
    var
      marked = number(1e5, 2e5, 4e5, 8e5)
      open = number(1e5, 2e5, 4e5, 3e5, call = "open")
      annulled = number(1e5, 2e5, 4e5, 3e5, call = "annulled")
    marked.marker = Marker.Resolver
    open.number.get.outcome = none(float)
    annulled.state = State.Annulled
    let numbers = [marked, open, annulled, number(1e5, 2e5, 4e5, 3e5), number(1e5, 2e5, 4e5, 9e5)]
      .numbersMeasured
    check numbers.len == 1
    check isNear(numbers[0].outcome, ln(3e5))
    check numbersMeasured([number(0, 2e5, 4e5, 3e5)]).len == 0  # No logarithm of zero.


  test "week of each day opens on its Monday, over end of month and year":
    # 2026-12-28 is Monday, as calendar of ISO 8601 gives week 53 of 2026.
    check ["2026-12-27", "2026-12-28", "2026-12-31", "2027-01-01", "2027-01-03", "2027-01-04"]
      .mapIt(it.dayMonday) == @["2026-12-21", "2026-12-28", "2026-12-28", "2026-12-28",
        "2026-12-28", "2027-01-04"]



suite "Internal: Measures of judgements":
  test "gap is share held less mean figure":
    let gap = [judgement(0.6, true), judgement(0.7, true), judgement(0.8, false),
      judgement(0.9, true)].measured.gapHeld.get
    check isNear(gap.value, 0.75 - 0.75)
    check gap.count == 4
    check isNear([judgement(0.6, true)].measured.gapHeld.get.value, 0.4)


  test "measure of no claim is none, and so is order with no pair":
    let empty: seq[JudgementMeasured] = @[]
    check empty.gapHeld.isNone and empty.orderPairs.isNone and empty.orderTrue.isNone
    check empty.curveHeld.len == 0
    let hits = [judgement(0.6, true), judgement(0.9, true)].measured
    check hits.orderPairs.isNone
    # Hit and miss of two kinds make no pair.
    check [judgement(0.6, true), judgement(0.9, false, kind = KINDS[1])]
      .measured.orderPairs.isNone


  test "order is share of pairs of one class whose hit stands higher, tie as half":
    let
      drawn = judgementsDrawn().measured
      judgements = drawn.mapIt(it.judgement)
    var ordered, all, ordered_true, all_true = 0.0
    for i, a in judgements:
      for k, b in judgements:
        if i == k or a.kind != b.kind or a.form != b.form: continue
        let
          steps = int(round(a.confidence * 100)) - int(round(b.confidence * 100))
          rank = (if steps > 0: 1.0 elif steps == 0: 0.5 else: 0.0)
          chance = a.confidence * (1 - b.confidence)
        ordered_true += chance * rank
        all_true += chance
        if a.is_hit and not b.is_hit:
          ordered += rank
          all += 1
    check isNear(drawn.orderPairs.get.value, ordered / all)
    check isNear(drawn.orderTrue.get, ordered_true / all_true)


  test "gain is mean score of figure less that of share of past, in points":
    # Score of hit is `100 × log2(2p)`, so figure 0.9 over share 0.8 gains `100 × log2(0.9 / 0.8)`.
    let judgements = [judgement(0.9, true), judgement(0.6, false)].measured
    check isNear(judgements.gainPast.get.value, 50 * (log2(0.9 / 0.8) + log2(0.4 / 0.2)))


  test "rounding to one level loses score of each figure over that of their mean":
    let
      judgements = [judgement(0.6, false), judgement(0.9, true)].measured
      loss = judgements.lossRounded(1).get.value
    check isNear(loss, 50 * (log2(0.4 / 0.25) + log2(0.9 / 0.75)))


  test "rounding loses nothing where each level holds one figure, and edge falls in lower one":
    let judgements = [0.5, 0.6, 0.7, 0.8, 0.9].mapIt(judgement(it, it > 0.6)).measured
    # Figures 0.5 and 0.6 share first of five levels, which ends on 0.6.
    check isNear(judgements[1..4].lossRounded(5).get.value, 0)
    check not isNear(judgements.lossRounded(5).get.value, 0)


  test "band is same at each run, and holds measure over each claim once":
    let drawn = judgementsDrawn().measured
    for measure in [drawn.gapHeld.get, drawn.orderPairs.get, drawn.gainPast.get]:
      check measure.low < measure.value and measure.value < measure.high
    check drawn.gapHeld == drawn.gapHeld


  test "band resamples whole calls, so claims repeated in their call leave it unchanged":
    let once = judgementsDrawn().measured
    var thrice: seq[JudgementMeasured]
    for one in once: thrice.add [one, one, one]
    for (one, three) in [(once.gapHeld.get, thrice.gapHeld.get),
        (once.orderPairs.get, thrice.orderPairs.get)]:
      check isNear(one.low, three.low) and isNear(one.high, three.high)
      check three.count == 3 * SAMPLES

    # One call has no other to draw, so its band has no width.
    let single = once.mapIt((block:
      var one = it
      one.judgement.order = "c"
      one)).gapHeld.get
    check isNear(single.low, single.value) and isNear(single.high, single.value)


  test "band of share of single claims is that of normal, 1.645 errors to each side":
    # Error of share is `sqrt(p (1 − p) / n)`, for `n` calls of one claim each.
    let
      gap = toSeq(0..<SAMPLES).mapIt(judgement(0.8, it mod 4 > 0, call = $it))
        .measured.gapHeld.get
      half = 1.645 * sqrt(0.75 * 0.25 / SAMPLES)
    check abs(gap.low - (gap.value - half)) < TOLERANCE_BAND * half
    check abs(gap.high - (gap.value + half)) < TOLERANCE_BAND * half


  test "resample draws each call, and weighs hit and miss of call alike":
    # Pair of call `a` stands in order and that of `b` does not, so either call alone gives end.
    let order = [judgement(0.9, true, call = "a"), judgement(0.5, false, call = "a"),
      judgement(0.5, true, call = "b"), judgement(0.9, false, call = "b")]
      .measured.orderPairs.get
    check isNear(order.value, 0.5)
    check isNear(order.low, 0) and isNear(order.high, 1)



suite "Internal: Curve of shares held":
  test "curve is isotonic fit, over every case of two claims at each figure":
    # Min-max formula gives fit: least mean of steps `a..b` over `b ≥ i`, highest over `a ≤ i`.
    var count = 0
    for code in 0..<3^STEPS_CURVE:
      let hits = toSeq(0..<STEPS_CURVE).mapIt(code div 3^it mod 3)  # Hits of two claims.
      var judgements: seq[Claim]
      for i, hit in hits:
        for k in 0..1: judgements.add judgement(0.55 + float(i) / 10, k < hit)
      # Order of claims decides nothing, so every other case runs from highest figure.
      if code mod 2 == 1: judgements.reverse
      let curve = judgements.measured.curveHeld
      check curve.len == STEPS_CURVE
      for i, point in curve:
        var share = 0.0
        for a in 0..i:
          var least = 1.0
          for b in i..<STEPS_CURVE: least = min(least, hits[a..b].sum / (2 * (b - a + 1)))
          share = max(share, least)
        check isNear(point.share, share)
        check point.count == 2 and isNear(point.figure, 0.55 + float(i) / 10)
      inc count
    check count == 243


  test "band of curve holds figure of each point, where claims are many":
    let judgements = toSeq(0..<SAMPLES).mapIt(judgement(0.6 + float(it mod 3) / 10, it mod 5 > 0))
    for point in judgements.measured.curveHeld:
      check point.low < point.figure and point.figure < point.high


  test "band of curve never falls, though one figure holds one claim":
    # Share of one claim alone is 0 or 1, so band of shares with no fit would fall after it.
    let
      many = toSeq(0..<SAMPLES).mapIt(judgement((if it mod 2 == 0: 0.6 else: 0.8), it mod 4 > 0))
      curve = (many & judgement(0.7, true)).measured.curveHeld
    check curve.mapIt(it.count) == @[SAMPLES div 2, 1, SAMPLES div 2]
    for i in 1..curve.high:
      check curve[i-1].low <= curve[i].low and curve[i-1].high <= curve[i].high



suite "Internal: Measures of ranges":
  test "coverage counts result on either end as inside":
    let numbers = [number(1e5, 2e5, 4e5, 1e5, call = "a"), number(1e5, 2e5, 4e5, 4e5, call = "b"),
      number(1e5, 2e5, 4e5, 5e5, call = "c"), number(1e5, 2e5, 4e5, 9e4, call = "e")]
      .numbersMeasured
    check isNear(numbers.coverage.get.value, 0.5)


  test "width reads 1 where ranges name true percentiles, and twice that where twice as wide":
    var random = initRand(SEED_MEASURES)
    let numbers = toSeq(1..SAMPLES_RANGE).mapIt(NumberMeasured(call: $(it div 100),
      low: -1.6448536269514722, high: 1.6448536269514722, outcome: random.gauss()))
    let once = numbers.ratioWidth.get
    check abs(once.value - 1) < TOLERANCE_WIDTH
    let twice = numbers.mapIt((block:
      var wide = it
      (wide.low, wide.high) = (2 * it.low, 2 * it.high)
      wide)).ratioWidth.get
    check isNear(twice.value, 2 * once.value)



suite "Internal: Marks checked":
  test "judgement counts once where delegate and resolver both marked it":

    func marked(position: int; state: State; marker = Marker.Delegate): Claim =
      ## Write judgement of place in one call, marked in state.
      Claim(delegate: "d".idNamed, call: "c", position: position, state: state, marker: marker,
        confidence: 0.8)

    var number_checked = number(1e5, 2e5, 4e5, 3e5)
    number_checked.marker = Marker.Resolver
    let checked = [marked(1, State.Hit), marked(1, State.Miss), marked(2, State.Hit),
      marked(3, State.Miss), marked(4, State.Hit), marked(1, State.Hit, Marker.Resolver),
      marked(2, State.Miss, Marker.Resolver), marked(3, State.Hit, Marker.Resolver),
      marked(5, State.Hit, Marker.Resolver), number(1e5, 2e5, 4e5, 3e5), number_checked]
      .marksChecked
    check checked == MarksChecked(count: 3, agreed: 1, hits: 2, hits_refused: 1)
