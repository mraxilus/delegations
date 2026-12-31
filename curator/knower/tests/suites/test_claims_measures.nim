## Hold laws of measures of forecasts that page of knower shows (#2012).
##   Suite holds each measure against second method over seeded random claims:
##     Pairs in order, against walk over each pair of two claims.
##     Share of past, against filter of each earlier claim of other projects.
##     Band of dot, against chance of every outcome of its claims, for up to ten of them.
##   Suite also holds these laws:
##     Side of claim, bands over whole calls, steps of dots, and marks.
##   Not covered: share of bands that hold true measure, as only simulation of many logs shows it.
##     Record gives that simulation (`PROVENANCE.md`, Measures of forecasts).

{.experimental: "strictFuncs".}

import std/[algorithm, bitops, math, options, random, sequtils, unittest]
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
  TOLERANCE_BAND = 0.15
    ## Bound distance of end of band from that of normal, in half widths.
    ##   Seed moves end by 4%, and one claim of `SAMPLES` moves share by 7% (from formula).
  CLAIMS_BAND = 10  ## Count claims at most of dot whose every outcome suite walks, 1,024 of them.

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


  test "range counts at 90% alone, of any unit or none, and its result can be 0":
    func ranged(call: string, outcome: Option[float], unit = UnitNumber.Unspecified): Claim =
      ## Write range from 0 to 3, whose result can wait.
      Claim(delegate: "d".idNamed, call: call, state: State.Miss, confidence: 0.9,
        number: some(Number(low: 0, median: 1, high: 3, outcome: outcome, unit: unit)))
    let numbers = [number(1e5, 2e5, 4e5, 3e5, call = "a"), ranged("b", some(0.0)),
      ranged("c", some(7.0), UnitNumber.Count), ranged("e", none(float)),
      number(1e5, 2e5, 4e5, 3e5, call = "f", confidence = 0.8)].numbersMeasured
    check numbers.mapIt((it.low, it.high, it.outcome)) ==
      @[(1e5, 4e5, 3e5), (0.0, 3.0, 0.0), (0.0, 3.0, 7.0)]
    check isNear(numbers.coverage.get.value, 2 / 3)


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
    check numbers.mapIt(it.outcome) == @[3e5]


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
    check empty.gapHeld.isNone and empty.orderPairs.isNone
    check empty.dotsHeld.len == 0
    let hits = [judgement(0.6, true), judgement(0.9, true)].measured
    check hits.orderPairs.isNone
    # Hit and miss of two kinds make no pair.
    check [judgement(0.6, true), judgement(0.9, false, kind = KINDS[1])]
      .measured.orderPairs.isNone


  test "order is share of pairs of one class whose hit stands higher, tie as half":
    let
      drawn = judgementsDrawn().measured
      judgements = drawn.mapIt(it.judgement)
    var ordered, all = 0.0
    for i, a in judgements:
      for k, b in judgements:
        if i == k or a.kind != b.kind or a.form != b.form: continue
        let
          steps = int(round(a.confidence * 100)) - int(round(b.confidence * 100))
          rank = (if steps > 0: 1.0 elif steps == 0: 0.5 else: 0.0)
        if a.is_hit and not b.is_hit:
          ordered += rank
          all += 1
    check isNear(drawn.orderPairs.get.value, ordered / all)


  test "gain is mean score of figure less that of share of past, in points":
    # Score of hit is `100 × log2(2p)`, so figure 0.9 over share 0.8 gains `100 × log2(0.9 / 0.8)`.
    let judgements = [judgement(0.9, true), judgement(0.6, false)].measured
    check isNear(judgements.gainPast.get.value, 50 * (log2(0.9 / 0.8) + log2(0.4 / 0.2)))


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


  test "measure is thin under 30 claims, 10 calls, or for order 10 hits and 10 misses":

    func drawn(count, per_call, misses: int): seq[JudgementMeasured] =
      ## Write judgements, so many to call, so many of them missed.
      toSeq(0..<count).mapIt(judgement(0.8, it >= misses, call = $(it div per_call))).measured

    for (count, per_call, misses, is_thin, is_thin_order) in [
      (30, 3, 10, false, false), (29, 2, 10, true, true), (30, 4, 10, true, true),
      (40, 2, 9, false, true), (40, 2, 31, false, true), (40, 2, 30, false, false)
    ]:
      let judgements = drawn(count, per_call, misses)
      check judgements.gapHeld.get.is_thin == is_thin
      check judgements.gainPast.get.is_thin == is_thin
      check judgements.orderPairs.get.is_thin == is_thin_order


  test "resample draws each call, and weighs hit and miss of call alike":
    # Pair of call `a` stands in order and that of `b` does not, so either call alone gives end.
    let order = [judgement(0.9, true, call = "a"), judgement(0.5, false, call = "a"),
      judgement(0.5, true, call = "b"), judgement(0.9, false, call = "b")]
      .measured.orderPairs.get
    check isNear(order.value, 0.5)
    check isNear(order.low, 0) and isNear(order.high, 1)



suite "Internal: Curve of shares held":
  test "dot joins steps of 5% until it holds 20 claims, edge in lower step":

    func dots(counts: openArray[(int, int)]): seq[(int, int)] =
      ## Give count of each dot and its mean figure in thousandths, for claims at whole percents.
      var claims: seq[Claim]
      for (percent, count) in counts:
        for i in 0..<count: claims.add judgement(float(percent) / 100, i mod 4 > 0)
      claims.reverse  # Order of claims decides nothing.
      claims.measured.dotsHeld.mapIt((it.count, int(round(it.figure * 1000))))

    # Both ends of step stand in one dot, 50% among them, and next percent opens other.
    check dots([(50, 20), (51, 20)]) == @[(40, 505)]
    check dots([(51, 10), (55, 10), (56, 20)]) == @[(20, 530), (20, 560)]
    for k in 1..9: check dots([(5*k + 50, 20), (5*k + 51, 20)]).len == 2
    # Dot under 20 takes next step whole, and end under 20 joins dot before it.
    check dots([(52, 19), (60, 1), (70, 20)]) == @[(20, 524), (20, 700)]
    check dots([(52, 19), (60, 30), (70, 20)]) == @[(49, 569), (20, 700)]
    check dots([(60, 20), (70, 19)]) == @[(39, 649)]
    check dots([(60, 3)]) == @[(3, 600)]
    check dots([(50, 20), (99, 20)]) == @[(20, 500), (20, 990)]


  test "dots keep each claim, and share of each is share of its own claims":
    let
      drawn = judgementsDrawn().measured
      dots = drawn.dotsHeld
    check dots.len == 9
    check dots.mapIt(it.count).sum == SAMPLES
    check isNear(dots.mapIt(it.share * float(it.count)).sum,
      float(drawn.countIt(it.judgement.is_hit)))
    for k in 1..dots.high: check dots[k-1].figure < dots[k].figure


  test "band of dot is that of every outcome of its claims, by chance of each":
    for count in 1..CLAIMS_BAND:
      let
        figures = toSeq(0..<count).mapIt([0.55, 0.62, 0.93, 0.71, 0.99][it mod 5])
        dot = figures.mapIt(judgement(it, true)).measured.dotsHeld[0]
      var chances = newSeq[float](count + 1)
      for outcome in 0..<(1 shl count):
        var chance = 1.0
        for i, figure in figures:
          chance *= (if (outcome shr i) mod 2 == 1: figure else: 1 - figure)
        chances[countSetBits(outcome)] += chance
      # Percentile is least count that chance of it and of lower ones carries past fraction.
      var (low, high) = (0, 0)
      while chances[0..low].sum < 0.05: inc low
      while chances[0..high].sum < 0.95: inc high
      check isNear(dot.low, low / count) and isNear(dot.high, high / count)
      check isNear(dot.beyond, chances[0..<low].sum + chances[high+1..^1].sum)
      check dot.beyond < 0.1


  test "band of dot narrows with its claims, and holds their figure":
    for (few, many) in [(20, 80), (80, 320)]:
      let
        dot = toSeq(1..few).mapIt(judgement(0.8, true)).measured.dotsHeld[0]
        narrow = toSeq(1..many).mapIt(judgement(0.8, true)).measured.dotsHeld[0]
      check narrow.high - narrow.low < 0.6 * (dot.high - dot.low)
      check narrow.low < 0.8 and 0.8 < narrow.high



suite "Internal: Measures of ranges":
  test "coverage counts result on either end as inside":
    let numbers = [number(1e5, 2e5, 4e5, 1e5, call = "a"), number(1e5, 2e5, 4e5, 4e5, call = "b"),
      number(1e5, 2e5, 4e5, 5e5, call = "c"), number(1e5, 2e5, 4e5, 9e4, call = "e")]
      .numbersMeasured
    check isNear(numbers.coverage.get.value, 0.5)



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
