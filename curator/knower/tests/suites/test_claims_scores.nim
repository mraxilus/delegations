## Replicate scores of claims (#964).
##   Suite holds:
##     Baseline score of each state.
##     Mass and percentile of Beta.
##     Bands of confidence with credible band of share.
##     Figures of claims, and groups by field.
##   Each expected mass and percentile comes from second method, which equals `I_x(a, b)` for
##       whole `a` and `b`.
##     Method is binomial sum `P(Binomial(a + b − 1, x) ≥ a)`, in exact rationals.
##     Bisection to `2^-80` gives percentile.
##   Each expected score is `100 × (ln p − ln 0.5) / ln 2`, computed apart in floats.
##   Each expected score of number comes from copy by hand in Python of method of Metaculus.
##     Copy follows its source at `8e413fb`, and runs apart.
##     Outcome beyond range checks against mass 0.001 by hand.
##     Second copy, made apart in review of #1012, gives each score of number to last digit.

{.experimental: "strictFuncs".}

import std/[algorithm, math, options, os, osproc, sequtils, strutils, tables, tempfiles, unittest]
import ../../../overseer/src/[findings_log, transcripts]
import ../../../overseer/tests/suites/fixtures
import ../../src/knower/[blocks, claims_log, claims_map, claims_scores, sums_exact]
import ./fixtures_claims


const  #  Bound error of scores, and quote texts of claims and legends.
  TOLERANCE = 1e-12  ## Bound difference of value from that of second method.
  TOLERANCE_NUMBER = 1e-6  ## Bound difference of score of number from that of copy in Python.
  TEXT_TOKENS = "tokens summed over its requests: 1,000,000, 3,000,000 and 7,000,000"
    ## Quote text of number of tokens, as claim of run i01 of effort study gives it.
  TEXT_COST = "cost at list price: $0.15, $0.45 and $1.20"
    ## Quote text of number of cost, as claim of run r14 of effort study gives it.
  TEXT_COUNT = "Count: findings that the report ranks: 3, 6 and 11"
    ## Quote text of number of count, as row of #1022 gives it, with its label.
  TEXT_TIME = "Time: time to its report, in minutes: 5, 12 and 30"
    ## Quote text of number of time, as sample of `GUIDE.md` gives it.
  COUNT_STEPS = 200  ## Count steps of curve, one for each inner bucket of Metaculus.
  LEGEND_BASE = "Share of claims held at each level stated, of how many, over last 150 " &
    "judgements of each kind (#1533). Kind of 150 judgements of each form or more takes row for " &
    "each form, over last 300 of form (#1962): `some` for at least one X, `none` for no X or " &
    "each X. Start each claim from its cell, claim that you doubt too, then adjust it. Where " &
    "cell holds fewer than 20, start from your own figure. ↑: state higher there, as its 90% " &
    "band lies above it. ↓: state lower."
    ## Quote first line of table of base rates, as start prints it (#1119, #1962).
  LEGEND_SPREAD = "Spread of what last 20 calls of each kind took, and of findings they gave, " &
    "from rows of logs of claims: 5th, 50th and 95th percentiles. Start each range from it, " &
    "then adjust it for your case. -: fewer than 3 calls give it."
    ## Quote first line of table of spread, as start prints it (#1179).


func isNear(value, expected: float): bool =
  ## Decide whether value lies within `TOLERANCE` of expected one.
  abs(value - expected) <= TOLERANCE


func initClaim(confidence: float, state: State, kind = "reviewer", effort = "high"): Claim =
  ## Build claim of kind and effort at confidence, marked in state.
  Claim(kind: kind, effort: effort, confidence: confidence, state: state)


func initChoice(chances: seq[float]; chosen: int; state = State.Unspecified): Claim =
  ## Build claim of decision of chances, whose ruling names option `chosen`.
  ##   State is hit where ruling names top option, else miss, as `claimsPicks` marks it.
  ##     Other state stands where one is given.
  let marked = (if state != State.Unspecified: state elif chosen == 0: State.Hit else: State.Miss)
  Claim(kind: KIND_PICK, confidence: chances[0], state: marked,
    choice: some(Choice(options: chances.mapIt(OptionChoice(chance: it)), chosen: chosen)))


func initClaimCall(call: string; confidence: float; state: State; delegate = "d"): Claim =
  ## Build claim of reviewer at confidence, marked in state, in call of delegate.
  result = initClaim(confidence, state)
  (result.delegate, result.call) = (delegate.idNamed, call)


func numbered(claims: seq[Claim]): seq[Claim] =
  ## Give each row of call position from 1, as block of call numbers its claims.
  ##   Key derives from position (#1442), so rows at one position of call would mark one claim.
  var counts: Table[string, int]
  for claim in claims:
    var each = claim
    if each.call.len > 0:
      counts[each.keyCall] = counts.getOrDefault(each.keyCall) + 1
      each.position = counts[each.keyCall]
    result.add each


func judgementsForm(
  kind: string; form: FormClaim; hits, misses: int; confidence = 0.75; day = 10
): seq[JudgementScored] =
  ## Build judgements of kind and form at confidence, hits first, each in call of its own, one day.
  for n in 1 .. hits + misses:
    result.add JudgementScored(date: "2026-12-" & align($day, 2, '0'),
      order: $form & align($n, 4, '0'), position: 1, kind: kind, form: form,
      confidence: confidence, is_hit: n <= hits)


func toClaim(judgement: JudgementScored): Claim =
  ## Convert judgement to row that delegate marked, in call that its order names.
  let state = (if judgement.is_hit: State.Hit else: State.Miss)
  result = initClaim(judgement.confidence, state, judgement.kind)
  (result.delegate, result.call) = ("d".idNamed, judgement.order)
  (result.date, result.position) = (judgement.date, judgement.position)
  result.form = judgement.form


func linesBase(claims: openArray[Claim]): seq[string] =
  ## Format table of base rates of claims, each as tally of one row.
  claims.mapIt(it.toTally).linesBase


func initNumber(
  text: string; low, median, high, outcome: float; state = State.Hit; confidence = 0.8
): Claim =
  ## Build number of text, with its percentiles and outcome, marked in state.
  ##   It stands at confidence that its outer two percentiles hold between them.
  Claim(text: text, confidence: confidence, state: state,
    number: some(Number(low: low, median: median, high: high, outcome: some(outcome))))


func initCall(kind, call: string; tokens = 0; cost = 0.0): Claim =
  ## Build row of call of kind, by one delegate, that holds, with tokens and cost its reflection
  ##   gives.
  Claim(delegate: "d".idNamed, call: call, kind: kind, confidence: 0.8, state: State.Hit,
    tokens: tokens, cost: cost)


func initTime(kind, call: string; outcome: float): Claim =
  ## Build row of call of kind, by same delegate, whose number of time gives outcome in minutes.
  result = initNumber(TEXT_TIME, 5, 12, 30, outcome)
  result.delegate = "d".idNamed
  result.call = call
  result.kind = kind


func initFindings(
  call, text: string; position: int; outcome: Option[float]; unit = UnitNumber.Count
): Claim =
  ## Build row of reviewer of call, by same delegate, whose estimate of text gives outcome.
  result = initNumber(text, 3, 7, 12, 0)
  (result.delegate, result.call, result.kind) = ("d".idNamed, call, "reviewer")
  result.position = position
  result.number = some(Number(low: 3, median: 7, high: 12, outcome: outcome, unit: unit))


func uncounted(lines: openArray[string]): seq[string] =
  ## Close lines of table of spread with its last two columns, where no call gives findings.
  for line in lines:
    result.add line & (
      if line.startsWith("| kind"): " counted | findings |"
      elif line.startsWith("| ---"): " ------- | -------- |"
      elif line.startsWith("| "): " 0       | -        |"
      else: ""
    )


func isNearNumber(score: Option[float], expected: float): bool =
  ## Decide whether score of number is some, within `TOLERANCE_NUMBER` of expected one.
  score.isSome and abs(score.get - expected) <= TOLERANCE_NUMBER


func curveStep(at: int, step: float): seq[float] =
  ## Build curve of `COUNT_STEPS + 1` places from 0 to 1, whose step after place `at` is `step`, and
  ##   each other step even.
  let other = (1 - step) / float(COUNT_STEPS - 1)
  result.add 0
  for i in 0 ..< COUNT_STEPS: result.add result[^1] + (if i == at: step else: other)



suite "baseline score":
  test "hit and miss score by log of confidence they gave outcome, against coin":
    check initClaim(0.75, State.Hit).scoreBaseline.get.isNear(58.496250072115615)
    check initClaim(0.75, State.Miss).scoreBaseline.get.isNear(-100.0)
    check initClaim(0.55, State.Hit).scoreBaseline.get.isNear(13.750352374993493)
    check initClaim(0.55, State.Miss).scoreBaseline.get.isNear(-15.200309344505005)


  test "claim annulled, waiting or unmarked, or at confidence of 0, 1 or outside, takes none":
    check initClaim(0.75, State.Annulled).scoreBaseline.isNone
    check initClaim(0.75, State.Waiting).scoreBaseline.isNone
    check initClaim(0.75, State.Unspecified).scoreBaseline.isNone
    check initClaim(0.0, State.Hit).scoreBaseline.isNone
    check initClaim(1.0, State.Miss).scoreBaseline.isNone


  test "decision scores as Metaculus scores question of several outcomes, 100 × ln(N p) / ln N":
    check initChoice(@[0.7, 0.2, 0.1], 0).scoreBaseline.get.isNear(67.53404748720374)
    check initChoice(@[0.7, 0.2, 0.1], 2).scoreBaseline.get.isNear(-109.59032742893844)
    check initChoice(@[0.55, 0.45], 1).scoreBaseline.get.isNear(-15.200309344504996)
    check initChoice(@[1 / 3, 1 / 3, 1 / 3], 1).scoreBaseline.get.isNear(0.0)  # even chances

    # Score option at 0% as at `FLOOR_CHANCE`.
    check initChoice(@[0.97, 0.03, 0.0, 0.0], 3).scoreBaseline.get.isNear(-232.19280948873623)

    # Score decision whose top option holds 100%, as reader of picks takes it (#1441).
    check initChoice(@[1.0, 0.0], 0).scoreBaseline.get.isNear(100.0)
    check initChoice(@[1.0, 0.0], 1).scoreBaseline.get.isNear(-564.3856189774725)
    check initChoice(@[1.0, 0.0, 0.0], 2).scoreBaseline.get.isNear(-319.1806548578769)


  test "decision of two options scores as claim of yes or no, at each chance in whole percent":
    for percent in 1..99:
      let chance = percent / 100
      for chosen in 0..1:
        let
          choice = initChoice(@[chance, 1 - chance], chosen)
          plain = initClaim(chance, choice.state)
        check choice.scoreBaseline.get.isNear(plain.scoreBaseline.get)


  test "decision annulled or waiting, of one option, or of option it lacks, takes none":
    for state in [State.Annulled, State.Waiting]:
      check initChoice(@[0.7, 0.3], 0, state).scoreBaseline.isNone
    check initChoice(@[0.7], 0).scoreBaseline.isNone
    check initChoice(@[0.7, 0.3], 2).scoreBaseline.isNone  # option it lacks; type holds no -1
    for chance in [1.3, -0.3, NaN]:  # chance of option ruled outside 0 to 1
      check initChoice(@[0.7, chance], 1).scoreBaseline.isNone


  test "number takes no baseline score, since it scores as continuous question (D2 a)":
    check initNumber(TEXT_TOKENS, 1e6, 3e6, 7e6, 1101421).scoreBaseline.isNone
    check initNumber(TEXT_TOKENS, 1e6, 3e6, 7e6, 1101421, State.Miss).scoreBaseline.isNone



suite "numbers as Metaculus":
  test "unit of number is unit whose name opens its text, past its label":
    check initNumber(TEXT_TOKENS, 1, 2, 3, 2).unitClaim.get.name == "tokens"
    check initNumber("Work: " & TEXT_COST, 1, 2, 3, 2).unitClaim.get.name == "cost"
    check initNumber("false findings: 0, 1 and 3", 0, 1, 3, 1).unitClaim.isNone
    check initNumber(TEXT_COUNT, 3, 6, 11, 9).unitClaim.get.name == "count"
    check initNumber(TEXT_TIME, 5, 12, 30, 15).unitClaim.get.name == "time"
    check initNumber("count of findings: 3, 6 and 11", 3, 6, 11, 9).unitClaim.isNone  # no label
    check initNumber("tool calls: 12, 30 and 60", 12, 30, 60, 20).unitClaim.isNone
    check initNumber("Cost: $0.80, $1 and $2", 0.8, 1, 2, 1).unitClaim.isNone  # label, not `Count:`


  test "unit of number that its row names comes first, as cells of estimate give it (#1028)":
    # Text of estimate names no unit at its start, so row holds unit its cells give.
    #   Row written before unit joined `Number` reads unit its text names, as test above holds.
    for (unit, name) in [(UnitNumber.Tokens, "tokens"), (UnitNumber.Cost, "cost"),
        (UnitNumber.Time, "time"), (UnitNumber.Count, "count")]:
      for text in ["The builder takes ~50m.", TEXT_TOKENS, "Cost: $0.80, $1 and $2"]:
        var claim = initNumber(text, 1, 2, 3, 2)
        claim.number.get.unit = unit
        check claim.unitClaim.get.name == name
    check initNumber("The builder takes ~50m.", 20, 50, 120, 47).unitClaim.isNone
    var time = initNumber("The builder takes ~50m.", 20, 50, 120, 47, confidence = 0.9)
    time.number.get.unit = UnitNumber.Time
    check time.scoreNumber == initNumber("Time: time to its report, in minutes: 20, 50 and 120",
      20, 50, 120, 47, confidence = 0.9).scoreNumber
    check time.scoreNumber.isSome


  test "number inside its range scores as copy in Python of method of Metaculus gives it":
    check initNumber(TEXT_TOKENS, 1e6, 3e6, 7e6, 1101421).scoreNumber
      .isNearNumber(77.69379682749334)  # i01: bucket 82
    check initNumber(TEXT_TOKENS, 4e6, 1e7, 2.4e7, 31211191).scoreNumber
      .isNearNumber(-57.54352347307533)  # b03: above 90th, bucket 140
    check initNumber(TEXT_COST, 0.15, 0.45, 1.20, 0.10).scoreNumber
      .isNearNumber(-37.12769173601439)  # r14: below 10th, bucket 40
    check initNumber(TEXT_COST, 0.06, 0.13, 0.30, 0.354).scoreNumber
      .isNearNumber(-95.63925783007546)  # m01: above 90th, bucket 62
    check initNumber(TEXT_COST, 0.15, 0.45, 1.20, 0.45).scoreNumber
      .isNearNumber(79.35020165475868)  # at median, bucket 67


  test "number at 90% places its percentiles at 5th and 95th, as copy in Python gives it":
    # Architect asks on #964 (comment 7191274618): number takes 90% coverage.
    #   Row at 80% keeps 10th and 90th, so its confidence places its percentiles.
    check initNumber(TEXT_TOKENS, 1e6, 3e6, 7e6, 1101421, confidence = 0.9).scoreNumber
      .isNearNumber(83.61466005318374)  # i01 at 90%: bucket 82
    check initNumber(TEXT_TOKENS, 4e6, 1e7, 2.4e7, 31211191, confidence = 0.9).scoreNumber
      .isNearNumber(-97.80192675463397)  # b03: above 95th, bucket 140
    check initNumber(TEXT_COST, 0.15, 0.45, 1.20, 0.10, confidence = 0.9).scoreNumber
      .isNearNumber(-70.90607341215642)  # r14: below 5th, bucket 40
    check initNumber(TEXT_COST, 0.15, 0.45, 1.20, 0.45, confidence = 0.9).scoreNumber
      .isNearNumber(85.22672609795858)  # at median, bucket 67


  test "count and time score as copy in Python gives them, count from its closed bound at 0":
    # `D1 a` and `D5 a` of #964 (comment 7193361977):
    #   Count labelled `Count:` runs from 0, closed, to 100,000 on logarithm of count plus one.
    #   Time runs from 0.1 to 10,000 minutes, open.
    check initNumber(TEXT_COUNT, 3, 6, 11, 9).scoreNumber
      .isNearNumber(109.80688015840268)  # row of #1022 at 80%: bucket 40
    check initNumber(TEXT_COUNT, 3, 6, 11, 9, confidence = 0.9).scoreNumber
      .isNearNumber(115.69333770066828)
    check initNumber("Count: templates of knoller: 70, 105 and 150", 70, 105, 150, 106).scoreNumber
      .isNearNumber(127.34129186071168)  # row of #1022 at 80%: bucket 82
    check initNumber("Count: false findings: 1, 2 and 4", 1, 2, 4, 0, confidence = 0.9).scoreNumber
      .isNearNumber(-7.905426669289086)  # outcome on closed bound: bucket 1
    check initNumber("Count: false findings: 1, 2 and 4", 1, 2, 4, 2e5, confidence = 0.9)
      .scoreNumber.isNearNumber(100 * ln(0.001 / 0.05) / 2)  # above open bound
    check initNumber("Count: false findings: 1, 2 and 4", 1, 2, 4, -0.5, confidence = 0.9)
      .scoreNumber.isNone  # below closed bound
    check initNumber(TEXT_TIME, 5, 12, 30, 15, confidence = 0.9).scoreNumber
      .isNearNumber(91.44706784063854)  # sample of `GUIDE.md`: bucket 88
    check initNumber(TEXT_TIME, 5, 12, 30, 45, confidence = 0.9).scoreNumber
      .isNearNumber(-119.30398759005796)  # above 95th: bucket 107


  test "outcome beyond either open bound keeps mass 0.001, and scores 100 × ln(0.001 / 0.05) / 2":
    let expected = 100 * ln(0.001 / 0.05) / 2
    check initNumber(TEXT_TOKENS, 1e6, 3e6, 7e6, 2e9).scoreNumber.isNearNumber(expected)
    check initNumber(TEXT_TOKENS, 1e6, 3e6, 7e6, 5000).scoreNumber.isNearNumber(expected)


  test "value at or below zero point of unit lies below its range":
    # `place` gives -1 where logarithm of Metaculus takes no value.
    #   0 tokens lies at zero point, so below open bound.
    #   Count of -2 lies below zero point of count, so below closed bound.
    check initNumber(TEXT_TOKENS, 1e6, 3e6, 7e6, 0).scoreNumber
      .isNearNumber(100 * ln(0.001 / 0.05) / 2)
    check initNumber("Count: false findings: 1, 2 and 4", 1, 2, 4, -2, confidence = 0.9)
      .scoreNumber.isNone


  test "floor holds each inner bucket to cap of 0.2, as copy in Python gives it":
    # Step of curve may pass 0.2 and still lie under 0.59 (`validateUserQuantileData`). Copy in
    #   Python finds 4 buckets at cap, whose mass 0.2 scores near `100 × ln(0.2 / 0.0045) / 2`.
    check initNumber(TEXT_COST, 0.40, 0.45, 0.50, 0.45, confidence = 0.9).scoreNumber
      .isNearNumber(189.71200628858753)  # bucket 67, at cap
    check initNumber(TEXT_COST, 0.40, 0.45, 0.50, 0.42, confidence = 0.9).scoreNumber
      .isNearNumber(189.7120062885875)  # bucket 65, at cap
    check initNumber(TEXT_COST, 0.40, 0.45, 0.50, 0.30, confidence = 0.9).scoreNumber
      .isNearNumber(-57.448749931990804)  # bucket 60, below 5th


  test "percentile on closed bound or beyond range drops out of curve, as copy in Python gives it":
    # `generateQuantileContinuousCdf` keeps each percentile inside range.
    #   5th at 0 lies on closed bound of count, and 95th at 2,000,000,000 above range of tokens.
    check initNumber("Count: false findings: 0, 1 and 3", 0, 1, 3, 1, confidence = 0.9)
      .scoreNumber.isNearNumber(105.35283940348799)  # bucket 13
    check initNumber("Count: false findings: 0, 1 and 3", 0, 1, 3, 0, confidence = 0.9)
      .scoreNumber.isNearNumber(107.92287413663888)  # outcome on closed bound: bucket 1
    check initNumber(TEXT_TOKENS, 1e8, 4e8, 2e9, 5e8, confidence = 0.9).scoreNumber
      .isNearNumber(97.24691480033533)  # bucket 188


  test "number of no outcome, unit, mark or confidence, or whose percentiles fall, takes none":
    var claim = initNumber(TEXT_TOKENS, 1e6, 3e6, 7e6, 1101421)
    claim.number.get.outcome = none(float)
    check claim.scoreNumber.isNone
    check initNumber("false findings: 0, 1 and 3", 0, 1, 3, 1).scoreNumber.isNone
    check initNumber(TEXT_TOKENS, 1e6, 3e6, 7e6, 1101421, State.Annulled).scoreNumber.isNone
    check initNumber(TEXT_TOKENS, 3e6, 3e6, 7e6, 1101421).scoreNumber.isNone
    # 5th above range drops out of curve, so check of rising percentiles alone refuses it.
    check initNumber(TEXT_TOKENS, 2e9, 3e6, 7e6, 4e6, confidence = 0.9).scoreNumber.isNone
    check initNumber(TEXT_TOKENS, 1e6, 3e6, 7e6, 1101421, confidence = 1.0).scoreNumber.isNone
    check initNumber(TEXT_TOKENS, 1e6, 3e6, 7e6, 1101421, confidence = 0.0).scoreNumber.isNone
    check initClaim(0.7, State.Hit).scoreNumber.isNone


  test "number whose curve Metaculus refuses takes none, and its score ends":
    # Case as found: review of #1012 found that time of 10, 11 and 12 minutes at 90% never ended.
    #   Each point of curve takes mean slope of its two sides (`hydrateQuantiles`).
    #   So narrow percentiles make curve that rises above 1 and falls.
    #   Floor then holds masses under 0, and search of scale under cap never reaches 1.
    #   Metaculus refuses such curve first (`validateUserQuantileData`); copy in Python finds each
    #       step that falls.
    check initNumber(TEXT_TIME, 10, 11, 12, 11, confidence = 0.9).scoreNumber.isNone  # 195 fall
    check initNumber(TEXT_COUNT, 10, 11, 12, 11, confidence = 0.9).scoreNumber.isNone  # 196 fall
    check initNumber(TEXT_TOKENS, 3e6, 3.3e6, 3.6e6, 3.3e6, confidence = 0.9).scoreNumber.isNone
    check initNumber(TEXT_TIME, 10, 12, 15, 12, confidence = 0.9).scoreNumber.isNone  # 191 fall


  test "number whose curve is NaN at some place takes none, as server of Metaculus refuses it":
    # Case as found: second review of #1012 found score of NaN, which spoils each mean of its group.
    #   Percentile whose place lies under 1 / 200 takes two points at places 0 and 1 / 200
    #       (`hydrateQuantiles`).
    #   So place 0 holds two points, and curve there is 0 / 0.
    #   Server of Metaculus refuses such curve, since `inbound_pmf >= min_diff` fails for NaN.
    check initNumber(TEXT_TIME, 0.103, 5, 30, 4, confidence = 0.9).scoreNumber.isNone
    check initNumber(TEXT_COST, 0.0102, 0.40, 2, 0.5, confidence = 0.9).scoreNumber.isNone
    check not curveStep(100, NaN).isCurveTaken


  test "curve that Metaculus takes holds 201 places, each step rounded from 0.01 / 200 to 0.59":
    # `validateUserQuantileData` of Metaculus: step rounds to 10 places.
    #   Then 1% of mass spread even over buckets is least step, and 0.59 most step of continuous
    #       question.
    check curveStep(100, 1 / COUNT_STEPS).isCurveTaken  # even
    check curveStep(100, 0.59).isCurveTaken
    check not curveStep(100, 0.5901).isCurveTaken
    check curveStep(100, 0.01 / COUNT_STEPS).isCurveTaken
    check not curveStep(100, 0.00004).isCurveTaken
    check not curveStep(100, 0.0000499).isCurveTaken  # just under least step
    check not curveStep(100, -0.001).isCurveTaken  # falls
    check not curveStep(100, 1 / COUNT_STEPS)[0 ..< COUNT_STEPS].isCurveTaken  # place short


  test "figures count numbers that take score, with their mean score, apart from bands":
    let found = @[
      initNumber(TEXT_TOKENS, 1e6, 3e6, 7e6, 1101421),
      initNumber(TEXT_COST, 0.15, 0.45, 1.20, 0.10),
      initClaim(0.7, State.Hit),
    ].figures
    check found.count == 1
    check found.count_number == 2
    check abs(found.score_number - (77.69379682749334 - 37.12769173601439) / 2) <= TOLERANCE_NUMBER
    check found.bands.mapIt(it.count) == @[1]



suite "tallies":
  test "claim is tally of one row, with band, hits and sums where it takes baseline score":
    # Domain: each state, confidence of each side of 50% and outside 0 to 1, each marker, number.
    for state in State:
      for confidence in [0.0, 0.2, 0.45, 0.5, 0.55, 0.75, 0.99, 1.0]:
        for marker in Marker:
          var claim = initClaim(confidence, state)
          claim.marker = marker
          let
            tally = claim.toTally
            score = claim.scoreBaseline
            is_turned = confidence < 0.5
          check tally.rows == 1
          check tally.marker ==
            (if marker == Marker.Resolver: Marker.Resolver else: Marker.Delegate)
          check (tally.kind, tally.effort) == (claim.kind, claim.effort)
          check tally.count == ord(score.isSome)
          check tally.count_number == 0
          if score.isNone:
            check (tally.band, tally.hits, tally.hits_band) == (0, 0, 0)
            check tally.score.partials.len == 0
            continue
          let turned = (if is_turned: 1 - confidence else: confidence)
          check tally.band == {0.2: 71, 0.45: 51, 0.5: 51, 0.55: 51, 0.75: 71, 0.99: 91}
            .toSeq.filterIt(it[0] == confidence)[0][1]
          check tally.hits == ord(state == State.Hit)
          check tally.hits_band == ord((state == State.Hit) != is_turned)  # `D3 c`
          check tally.confidence.toFloat.bits == turned.bits
          check tally.score.toFloat.bits == score.get.bits
    let number = initNumber(TEXT_TOKENS, 1e6, 3e6, 7e6, 1101421).toTally
    check (number.count, number.band, number.count_number) == (0, 0, 1)
    check some(number.score_number.toFloat).isNearNumber(77.69379682749334)


  test "figures of tallies summed by fields equal figures of their claims, to last bit":
    let claims = @[
      initClaim(0.55, State.Hit), initClaim(0.2, State.Hit), initClaim(0.58, State.Miss),
      initClaim(0.75, State.Hit), initClaim(0.9, State.Annulled), initClaim(0.95, State.Waiting),
      initNumber(TEXT_TOKENS, 1e6, 3e6, 7e6, 1101421), initNumber(TEXT_COST, 0.15, 0.45, 1.2, 0.1),
    ]
    var by_band: seq[Tally]
    for claim in claims:
      let
        tally = claim.toTally
        at = by_band.mapIt(it.band).find(tally.band)
      if at < 0: by_band.add tally
      else: by_band[at].add tally
    check by_band.len < claims.len
    check $by_band.figures == $claims.figures  # `$` of float gives each bit back



suite "Beta":
  test "mass equals binomial sum of second method, on each side where fraction converges":
    check massBeta(0.3, 1, 1).isNear(0.3)
    check massBeta(0.5, 2, 1).isNear(0.25)
    check massBeta(0.5, 1, 2).isNear(0.75)
    check massBeta(0.3, 2, 2).isNear(0.216)
    check massBeta(0.62, 5, 3).isNear(0.4641128926912)
    check massBeta(0.9, 30, 4).isNear(0.5769436641256925)
    check massBeta(0.1, 3, 30).isNear(0.6333164809193799)


  test "mass is 0 at and below 0, and 1 at and above 1":
    check massBeta(0, 2, 3) == 0
    check massBeta(-1, 2, 3) == 0
    check massBeta(1, 2, 3) == 1
    check massBeta(2, 2, 3) == 1


  test "percentile inverts mass, as second method gives it":
    check percentileBeta(0.05, 4, 2).isNear(0.3425916819988613)
    check percentileBeta(0.95, 4, 2).isNear(0.9235596085876712)
    check percentileBeta(0.05, 1, 2).isNear(0.02532056551910361)
    check percentileBeta(0.95, 1, 2).isNear(0.7763932022500211)



suite "track record":
  let claims = @[
    initClaim(0.55, State.Hit),
    initClaim(0.55, State.Hit),
    initClaim(0.58, State.Hit),
    initClaim(0.6, State.Miss),
    initClaim(0.75, State.Hit),
    initClaim(0.8, State.Miss),
    initClaim(0.9, State.Annulled),
    initClaim(0.95, State.Waiting),
  ]


  test "band holds claims of its percentages that take score, with share and credible band":
    let found = claims.bands
    check found.mapIt((it.low, it.high, it.count, it.hits)) == @[(51, 60, 4, 3), (71, 80, 2, 1)]
    check found[0].share.isNear(0.75)
    check found[0].confidence.isNear((0.55 + 0.55 + 0.58 + 0.6) / 4)
    check found[0].share_low.isNear(0.3425916819988613)  # Beta(4, 2): 3 hits, 1 miss, and prior.
    check found[0].share_high.isNear(0.9235596085876712)
    check found[1].share_low.isNear(0.13535036217158378)  # Beta(2, 2): 1 hit, 1 miss, and prior.
    check found[1].share_high.isNear(0.8646496378284162)


  test "claim under 50% counts as its other side, with hit and miss swapped, and 50% stays":
    # `D3 c` of #964 (comment 7191274618): claim at 20% that held is claim at 80% that missed.
    #   Both take same baseline score, so claim at 20% falls in band of 71% to 80% as miss.
    let found = @[initClaim(0.2, State.Hit), initClaim(0.45, State.Miss),
      initClaim(0.5, State.Hit)].bands
    check found.mapIt((it.low, it.count, it.hits)) == @[(51, 2, 2), (71, 1, 0)]
    check found[0].confidence.isNear((0.55 + 0.5) / 2)
    check found[1].confidence.isNear(0.8)
    check initClaim(0.2, State.Hit).scoreBaseline.get.isNear(
      initClaim(0.8, State.Miss).scoreBaseline.get)


  test "confidence of 50%, or above 98%, falls in nearest band":
    let found = @[initClaim(0.5, State.Hit), initClaim(0.99, State.Miss)].bands
    check found.mapIt((it.low, it.count)) == @[(51, 1), (91, 1)]


  test "figures count claims that take score, with their hits and mean baseline score":
    let found = claims.figures
    check found.count == 6
    check found.hits == 4
    check found.score.isNear(-9.496030603347522)
    check found.bands.len == 2


  test "figures of claims that take no score hold no score":
    check @[initClaim(0.7, State.Annulled)].figures.score.isNaN



suite "groups":
  let claims = @[
    initClaim(0.7, State.Hit, "reviewer", "high"),
    initClaim(0.6, State.Miss, "critic", "max"),
    initClaim(0.8, State.Hit, "reviewer", "medium"),
    initClaim(0.9, State.Hit, "critic", "max"),
  ]


  test "claims whose named fields agree form group, sorted by key, in order of log":
    let found = claims.groups({Field.Kind})
    check found.mapIt((it.key, it.claims.len)) == @[("critic", 2), ("reviewer", 2)]
    check found[0].claims.mapIt(it.confidence) == @[0.6, 0.9]


  test "key joins value of each named field, in order of field":
    check claims.groups({Field.Kind, Field.Effort}).mapIt(it.key) ==
      @["high" & SEPARATOR_KEY & "reviewer", "max" & SEPARATOR_KEY & "critic",
        "medium" & SEPARATOR_KEY & "reviewer"]


  test "no field named forms one group of all claims":
    let found = claims.groups({})
    check found.len == 1
    check found[0].key == ""
    check found[0].claims.len == claims.len


  test "value of each field is that field of claim, and claim that names no marker is delegate's":
    let claim = Claim(delegate: "s1".idNamed, model: "m1", effort: "e1", project: "p1", kind: "k1")
    check Field.items.toSeq.mapIt(claim.value(it)) ==
        @[$"s1".idNamed, "m1", "e1", "p1", "k1", "delegate"]
    check Claim().value(Field.Delegate) == ""  # row of no delegate names none, not nil TypeID
    check Claim(marker: Marker.Resolver).value(Field.Marker) == "resolver"
    check Claim(marker: Marker.Delegate).value(Field.Marker) == "delegate"



suite "lines of figures":
  let claims = @[
    initClaim(0.55, State.Hit),
    initClaim(0.55, State.Hit),
    initClaim(0.58, State.Hit),
    initClaim(0.6, State.Miss),
    initClaim(0.75, State.Hit),
    initClaim(0.8, State.Miss),
    initNumber(TEXT_TOKENS, 1e6, 3e6, 7e6, 1101421),
    initNumber(TEXT_COST, 0.15, 0.45, 1.20, 0.10),
  ]


  test "fields named by comma read in any case, and name of no field raises":
    check "kind,effort".fieldsNamed == {Field.Effort, Field.Kind}
    check " Kind , MARKER ,".fieldsNamed == {Field.Kind, Field.Marker}
    check "".fieldsNamed.card == 0
    expect ValueError: discard "colour".fieldsNamed
    expect ValueError: discard "kind,colour".fieldsNamed


  test "line of group gives its hits, mean scores and each band, to one and two places":
    check claims.groups({}).linesFigures == @[
      "all: 4 of 6 claims held, mean baseline score -9.5; 2 numbers, mean score 20.3",
      "  51% to 60%: 3 of 4, 90% band 0.34 to 0.92",  # Beta(4, 2), as suite of track record
      "  71% to 80%: 1 of 2, 90% band 0.14 to 0.86",  # Beta(2, 2)
    ]
    check @[initClaim(0.7, State.Annulled, "critic")].groups({Field.Kind}).linesFigures ==
        @["critic: 0 of 0 claims held"]  # no score, so no mean and no band


  test "base rate of each kind reads marks of delegate alone, and kind of no score gives none":
    var
      resolver = initClaim(0.75, State.Miss)
      number = initNumber(TEXT_TOKENS, 1e6, 3e6, 7e6, 1101421)
    resolver.marker = Marker.Resolver
    number.kind = "reviewer"
    let found = @[initClaim(0.75, State.Hit), resolver, initClaim(0.7, State.Annulled, "critic"),
      number]
    check found.linesBase == @[
      LEGEND_BASE,
      "| kind     | 51-60% | 61-70% | 71-80%    | 81-90% | 91-98% | held   | " &
        "claim score | numbers | number score |",
      "| -------- | ------ | ------ | --------- | ------ | ------ | ------ | " &
        "----------- | ------- | ------------ |",
      # Band 0.22 to 0.97 holds 0.75, so no mark; critic annulled takes no score, so no row.
      "| reviewer | -      | -      | 100% of 1 | -      | -      | 1 of 1 | " &
        "58.5        | 1       | 77.7         |",
    ]
    check @[resolver].linesBase.len == 0
    check @[initNumber(TEXT_TOKENS, 1e6, 3e6, 7e6, 1101421)].linesBase == @[
      LEGEND_BASE,
      "| kind      | 51-60% | 61-70% | 71-80% | 81-90% | 91-98% | held | " &
        "claim score | numbers | number score |",
      "| --------- | ------ | ------ | ------ | ------ | ------ | ---- | " &
        "----------- | ------- | ------------ |",
      "| (no kind) | -      | -      | -      | -      | -      | -    | " &
        "-           | 1       | 77.7         |",
    ]


  test "table of base rates gives share held by level, and marks level its band leaves (#1119)":
    # Case as found: on 2026-11-28 reviewers stated 87% and held 53 of 53.
    #   Start printed one share of each kind, so no delegate saw at which level it erred.
    #   Architect then found line of levels hard to read.
    #     So each kind is row of one table, aligned by runes.
    #   Model reads columns that spaces alone part by count, so pipes bound each cell, as Markdown
    #       does.
    #   Beta(13, 1) puts 5th percentile at 0.79, above 0.6; Beta(1, 13) puts 95th at 0.21.
    var found: seq[Claim]
    for _ in 1 .. 12: found.add initClaim(0.6, State.Hit)
    for _ in 1 .. 12: found.add initClaim(0.9, State.Miss)
    found.add initClaim(0.75, State.Hit)
    check found.linesBase == @[
      LEGEND_BASE,
      "| kind     | 51-60%       | 61-70% | 71-80%    | 81-90%     | 91-98% | " &
        "held     | claim score | numbers | number score |",
      "| -------- | ------------ | ------ | --------- | ---------- | ------ | " &
        "-------- | ----------- | ------- | ------------ |",
      "| reviewer | 100% of 12 ↑ | -      | 100% of 1 | 0% of 12 ↓ | -      | " &
        "13 of 25 | -96.5       | -       | -            |",
    ]
    # Under half, so its other side: 60%, held; column held counts claims held as written.
    check @[initClaim(0.4, State.Miss)].linesBase[3] ==
      "| reviewer | 100% of 1 | -      | -      | -      | -      | 0 of 1 | " &
        "26.3        | -       | -            |"


  test "each level of table of base rates counts lowest judgement of its call too (#1191)":
    # Each judgement counts in its level, as `D3 a` of #1191 rules.
    # Domain: call of several judgements, of one, tie at lowest figure, claim under 50%, and none.
    var
      number = initNumber(TEXT_TOKENS, 1e6, 3e6, 7e6, 1101421)
      resolver = initClaimCall("e", 0.45, State.Hit)
    (number.delegate, number.call, number.kind) = ("d".idNamed, "a", "reviewer")
    resolver.marker = Marker.Resolver
    let found = @[
      initClaimCall("a", 0.55, State.Hit),  # one lowest of call `a`
      initClaimCall("a", 0.75, State.Hit),
      initClaimCall("a", 0.8, State.Miss),
      number,  # number falls in no level
      initClaimCall("b", 0.6, State.Hit),  # tie at lowest figure of call `b`
      initClaimCall("b", 0.6, State.Miss),
      initClaimCall("b", 0.9, State.Hit),
      initClaimCall("b", 0.51, State.Annulled),  # takes no score, so falls in no level
      initClaimCall("c", 0.55, State.Hit),  # call of one judgement
      initClaimCall("e", 0.4, State.Miss),  # 60% on its side
      resolver,  # table reads marks of delegate alone
      initClaim(0.52, State.Hit),  # claim of no call
    ].numbered
    check found.linesBase[1 .. 3] == @[
      "| kind     | 51-60%   | 61-70% | 71-80%   | 81-90%    | 91-98% | held   | claim score | " &
        "numbers | number score |",
      "| -------- | -------- | ------ | -------- | --------- | ------ | ------ | ----------- | " &
        "------- | ------------ |",
      # Level 51% to 60%: 5 of 6, band 0.48 to 0.95 holds 0.57 stated, so no arrow.
      #   Miss at 40% counts there as hit at 60%, and `held` counts it as miss.
      "| reviewer | 83% of 6 | -      | 50% of 2 | 100% of 1 | -      | 6 of 9 | 7.2         | " &
        "1       | 77.7         |",
    ]


  test "table of base rates reads last judgements of each kind, and prior where both fit window":
    # Case as found: at `59b1974a4`, table of levels read each claim since 2026-11-20.
    #   Gap fell from +0.66 to +0.19 log odds after 2026-11-29 (#1191), so old claims misled arrows.
    #   `#1051D1 a` rules window of recent claims in place of decay of prior (#1533).
    #   Review of #1537 found number before first judgement cut, and prior read past window.
    func dated(claim: Claim; date: string): Claim =
      ## Give claim day of its reflection.
      result = claim
      result.date = date

    func table(claims: seq[Claim]; prior: seq[Tally] = @[]): seq[string] =
      ## Format table of base rates of window of claims, as `tablesTree` reads one log.
      claims.talliesRecent(prior).linesBase

    func expected(claims: seq[Claim]; prior: seq[Tally] = @[]): seq[string] =
      ## Format table of claims that reference keeps by hand.
      (claims.mapIt(it.toTally) & prior).linesBase

    # Window cuts position 1 of call `c000`, and keeps its position 2.
    check JUDGEMENTS_WINDOW == 150
    var
      before = initClaimCall("c000", 0.9, State.Hit)
      first = initClaimCall("c000", 0.52, State.Hit)
      inside = toSeq(1 .. 149).mapIt(initClaimCall("c" & align($it, 3, '0'), 0.55, State.Hit))
      resolver = initClaimCall("c050", 0.95, State.Miss)
      resolver_before = initClaimCall("a000", 0.95, State.Miss)
      number = initNumber(TEXT_TOKENS, 1e6, 3e6, 7e6, 1101421)
      waiting = initClaimCall("a001", 0.8, State.Waiting)
      builder = initClaimCall("b1", 0.65, State.Hit)
    (before.position, first.position) = (1, 2)
    (resolver.marker, resolver_before.marker) = (Marker.Resolver, Marker.Resolver)
    (number.delegate, number.call, number.kind, builder.kind) =
      ("d".idNamed, "c999", "reviewer", "builder")
    let
      number_before = number.dated("2026-11-21")
      rows = (@[before, first] & inside & resolver & number).mapIt(it.dated("2026-12-10")) &
        @[resolver_before, waiting, number_before].mapIt(it.dated("2026-11-21"))
      kept = (@[first] & inside & resolver & number).mapIt(it.dated("2026-12-10"))

    # Each row before 150th judgement counts in no cell.
    check rows.table == kept.expected
    check rows.reversed.table == kept.expected  # order of rows in log changes none
    check rows.table[3].contains("| 150 of 150 |")
    check rows.table != rows.linesBase  # subcommand keeps each claim

    # Kind of no more judgements than window keeps each row, number before first included.
    var few_builder = @[number_before, builder.dated("2026-12-10")]
    few_builder[0].kind = "builder"
    check few_builder.table == few_builder.expected
    #   Exactly 150 judgements stop walk at first judgement, so number before it stays too.
    let exact = @[number_before] & (@[first] & inside).mapIt(it.dated("2026-12-10"))
    check exact.table == exact.expected

    # Prior counts only where it and rows fit window together, and kind of prior alone likewise.
    let
      prior_builder = initClaim(0.95, State.Miss, "builder").toTally
      prior_critic = initClaim(0.75, State.Hit, "critic").toTally
    var (prior_full, prior_critic_full) = (prior_builder, prior_critic)
    for _ in 2 .. JUDGEMENTS_WINDOW: prior_full.add prior_builder
    for _ in 1 .. JUDGEMENTS_WINDOW: prior_critic_full.add prior_critic
    check few_builder.table(@[prior_builder]) == few_builder.expected(@[prior_builder])
    check few_builder.table(@[prior_full]) == few_builder.table  # 1 + 150 pass window
    check rows.table(@[initClaim(0.95, State.Miss).toTally]) == rows.table  # rows fill window
    check few_builder.table(@[prior_critic]) == few_builder.expected(@[prior_critic])
    check few_builder.table(@[prior_critic_full]) == few_builder.table  # 151 pass window


  test "window of levels keeps later position of one call past position 9, as integer":
    # Case as found by review of 2026-12-24: no window test of levels held position of two digits.
    #   So sort of position as text, which window of forms had, passed each test of levels.
    # Domain: positions 9 and 10 of one call, in each order of rows.
    var late, early = initClaimCall("c1", 0.95, State.Hit)
    early.confidence = 0.55
    (early.position, late.position) = (9, 10)
    for claims in [@[early, late], @[late, early]]:
      let kept = claims.talliesRecent([], limit = 1)
      check kept.mapIt(it.band) == @[91]  # claim 10, at 95%, and not claim 9



suite "row of each form of kind (#1962)":
  test "kind of 150 judgements of each form takes row for each form, and one for its numbers":
    # Case as found: on 2026-12-28 one row of `reviewer` started each claim at 71% to 80% from 84%.
    #   Such claims of `none` held 118 of 177 since 2026-12-08, and those of `some` 195 of 210.
    # Domain: three forms at one level, second level of one form, number, and kind of too few.
    #   Claim at 40% that missed counts in level 51% to 60% as hit, and in `held` as miss.
    var
      judgements = judgementsForm("reviewer", FormClaim.Some, 140, 10) &
        judgementsForm("reviewer", FormClaim.None, 60, 60) &
        judgementsForm("reviewer", FormClaim.None, 0, 30, confidence = 0.55, day = 11) &
        judgementsForm("reviewer", FormClaim.Other, 120, 30) &
        judgementsForm("reviewer", FormClaim.Other, 0, 1, confidence = 0.4, day = 11) &
        judgementsForm("builder", FormClaim.Some, 149, 1) &
        judgementsForm("builder", FormClaim.None, 150, 0) &
        judgementsForm("builder", FormClaim.Other, 100, 49)  # one short of 150
      number = initNumber(TEXT_TOKENS, 1e6, 3e6, 7e6, 1101421)
      waiting = initClaim(0.75, State.Waiting)
    number.kind = "reviewer"
    let tallies = (judgements.mapIt(it.toClaim) & number & waiting).mapIt(it.toTally)
    check tallies.linesBase(judgements) == @[
      LEGEND_BASE,
      "| kind             | 51-60%     | 61-70% | 71-80%       | 81-90% | 91-98% | held       | " &
        "claim score | numbers | number score |",
      "| ---------------- | ---------- | ------ | ------------ | ------ | ------ | ---------- | " &
        "----------- | ------- | ------------ |",
      # 399 of 449 is 89%, and its band lies above 75% stated.
      "| builder          | -          | -      | 89% of 449 ↑ | -      | -      | 399 of 449 | " &
        "40.8        | -       | -            |",
      "| reviewer some    | -          | -      | 93% of 150 ↑ | -      | -      | 140 of 150 | " &
        "47.9        | -       | -            |",
      "| reviewer none    | 0% of 30 ↓ | -      | 50% of 120 ↓ | -      | -      | 60 of 150  | " &
        "-19.6       | -       | -            |",
      "| reviewer other   | 100% of 1  | -      | 80% of 150   | -      | -      | 120 of 151 | " &
        "26.8        | -       | -            |",
      "| reviewer numbers | -          | -      | -            | -      | -      | -          | " &
        "-           | 1       | 77.7         |",
    ]
    # Each score by hand: hit and miss at 75% give 100 × (1 + log₂ p), and miss at 55% likewise.
    #   Miss at 40% gives what hit at 60% gives.
    let (hit, miss, miss_low, miss_turned) = (100 * (1 + log2(0.75)), 100 * (1 + log2(0.25)),
      100 * (1 + log2(0.45)), 100 * (1 + log2(0.6)))
    for (score, expected) in {
      40.8: (399 * hit + 50 * miss) / 449,
      47.9: (140 * hit + 10 * miss) / 150,
      -19.6: (60 * hit + 60 * miss + 30 * miss_low) / 150,
      26.8: (120 * hit + 30 * miss + miss_turned) / 151,
    }: check abs(score - expected) < 0.05


  test "kind one judgement short of 150 in any one form keeps its one row":
    # Domain: each form short in turn, of kind of name and of kind of none.
    for (kind, name) in {"reviewer": "reviewer", "": "(no kind)"}:
      for short in FormClaim.Some..FormClaim.Other:
        var judgements: seq[JudgementScored]
        for form in FormClaim.Some..FormClaim.Other:
          judgements.add judgementsForm(kind, form, 100, (if form == short: 49 else: 50))
        let tallies = judgements.mapIt(it.toClaim.toTally)
        check tallies.linesBase(judgements) == tallies.linesBase
        check tallies.linesBase(judgements).len == 4  # legend, heads, rule and one row
        # One more judgement of short form splits it, and kind of no number takes no row of numbers.
        judgements.add judgementsForm(kind, short, 0, 1, day = 11)
        let names = judgements.mapIt(it.toClaim.toTally).linesBase(judgements)[3 .. ^1]
          .mapIt(it.split('|')[1].strip)
        check names == @["some", "none", "other"].mapIt(name & " " & it)


  test "row of form reads last 300 judgements of its kind and form alone":
    # Domain: more than 300 of one form, fewer of others, and later claims of other kind.
    #   Each judgement outside window misses at 95%, so it would fill level that no other fills.
    let
      kept = judgementsForm("reviewer", FormClaim.None, 200, 100) &
        judgementsForm("reviewer", FormClaim.Some, 150, 0) &
        judgementsForm("reviewer", FormClaim.Other, 150, 0)
      older = judgementsForm("reviewer", FormClaim.None, 0, 40, confidence = 0.95, day = 9)
      others = judgementsForm("critic", FormClaim.None, 0, 40, confidence = 0.95, day = 12)
      tallies = kept.mapIt(it.toClaim.toTally)
    for judgements in [older & kept & others, others & kept.reversed & older]:
      check tallies.linesBase(judgements) == tallies.linesBase(kept)
    check tallies.linesBase(older & kept)[4].split('|')[1 .. 5].mapIt(it.strip) ==
      @["reviewer none", "-", "-", "67% of 300 ↓", "-"]



suite "spread of each kind":
  test "spread gives 5th, 50th and 95th percentiles straight between ranks, from 3 values (#1179)":
    # Ranks from 0 are 0.05, 0.5 and 0.95 of count less one.
    #   Definition 7 of Hyndman and Fan (1996) gives them.
    #   `numpy.percentile` takes that definition by default.
    var whole: seq[float]
    for i in 1 .. 21: whole.add float(i)
    check whole.spread.get == Spread(count: 21, low: 2, median: 11, high: 20)  # ranks 1, 10, 19
    let three = [30.0, 10, 20].spread.get  # ranks 0.1, 1 and 1.9, in any order of values
    check three.count == 3
    check three.low.isNear(11)  # 10 + 0.1 × 10
    check three.median.isNear(20)
    check three.high.isNear(29)  # 20 + 0.9 × 10
    check [1.0, 2].spread.isNone  # fewer than 3 values say little
    check newSeq[float]().spread.isNone


  test "table of spread gives each call of kind once, and each figure from 3 calls (#1179)":
    # Case as found: on 2026-12-05 tokens of 5 of 39 results fell above their 95th percentile.
    #   None fell below 5th.
    #   Cause: each delegate set its range from case in front of it alone.
    var
      resolver = initCall("reviewer", "a", 100_000, 0.5)
      tokens = initNumber(TEXT_TOKENS, 1e6, 3e6, 7e6, 2e6)
    resolver.marker = Marker.Resolver
    (tokens.delegate, tokens.call, tokens.kind) = ("d".idNamed, "a", "reviewer")
    let found = @[
      initCall("reviewer", "a", 100_000, 0.5),
      tokens,  # number of tokens of call gives no time, though its outcome stands first
      initTime("reviewer", "a", 6),
      resolver,  # same call, so no second call
      initCall("reviewer", "b", 2_000_000, 1),
      initTime("reviewer", "b", 12),
      initCall("reviewer", "c", 30_000_000, 2),
      initTime("reviewer", "c", 30),
      initCall("builder", "e", 1_000_000, 5),
      initCall("builder", "h", 2_000_000, 10),
      initCall("builder", "i", cost = 20),  # call that gives cost alone counts in cost alone
      initCall("critic", "f"),  # call that gives no figure gives no row
      initCall("", "g", 50_000),
    ]
    check found.linesSpread == uncounted([
      LEGEND_SPREAD,
      "| kind      | calls | tokens          | cost                  | timed | time            |",
      "| --------- | ----- | --------------- | --------------------- | ----- | --------------- |",
      "| (no kind) | 1     | -               | -                     | 0     | -               |",
      # 2 of 3 calls give tokens; $5 + 0.1 × $5, $10 + 0.9 × $10.
      "| builder   | 3     | -               | $5.50, $10.00, $19.00 | 0     | -               |",
      # 1e5 + 0.1 × 1.9e6; 2e6 + 0.9 × 2.8e7. $0.50 + 0.1 × $0.50; $1 + 0.9 × $1. 6 + 0.1 × 6.
      "| reviewer  | 3     | 290k, 2.0M, 27M | $0.55, $1.00, $1.90   | 3     | 6.6, 12, 28 min |",
    ])
    check @[initCall("critic", "f")].linesSpread.len == 0
    check newSeq[Claim]().linesSpread.len == 0


  test "spread takes time of last estimate of time of each call, as numbers close them (#1413)":
    # Domain: claim about performance in time above time of subagent, and rows of no position.
    #   Row of time of subagent stands last of its call by position, whatever place in log.
    #   So row of resolver of claim above it takes no place (`D6 a`).
    #   Row of no position keeps first time of its call, and row with position stands after it.
    func initTimeAt(call: string; position: int; outcome: float): Claim =
      ## Build row of time of reviewer of call, at position in its block, whose result is outcome.
      result = initTime("reviewer", call, outcome)
      result.position = position
    var resolver = initTimeAt("a", 4, 0.75)
    resolver.marker = Marker.Resolver
    let found = @[
      initTimeAt("a", 4, 0.75),  # time of suite, above numbers, first in log
      initTimeAt("a", 7, 20),  # time of subagent, last of three numbers
      resolver,  # later in log, but at position above time of subagent
      initTime("reviewer", "b", 12),  # row of no position
      initTime("reviewer", "b", 99),  # second row of no position keeps first
      initTime("reviewer", "c", 30),  # row of no position
      initTimeAt("c", 3, 31),  # row with position stands after it
    ]
    check found.linesSpread == uncounted([
      LEGEND_SPREAD,
      "| kind     | calls | tokens | cost | timed | time           |",
      "| -------- | ----- | ------ | ---- | ----- | -------------- |",
      # 12 + 0.1 × 8; 20; 20 + 0.9 × 11. First rows would give 1.9, 12 and 28 min.
      "| reviewer | 3     | -      | -    | 3     | 13, 20, 30 min |",
    ])


  test "spread leaves call untimed where its last number of time gives no result (#1413)":
    # Case found by review of #1419 (finding 2): annulled time of subagent gave way.
    #   Time of performance above it, which has result, took its place.
    #   Tie of position still takes row with result, as row of resolver beside row of delegate.
    func initTimeAt(call: string; position: int; outcome: Option[float]): Claim =
      ## Build row of time of reviewer of call, at position in its block, whose result is outcome.
      result = initTime("reviewer", call, 0)
      result.number = some(Number(low: 5, median: 12, high: 30, outcome: outcome))
      result.position = position
    var found = @[
      initTimeAt("a", 4, some(0.75)),  # time of suite, with result
      initTimeAt("a", 7, none(float)),  # time of subagent, annulled
      initTimeAt("b", 7, none(float)),  # row of delegate, with no result
      initTimeAt("b", 7, some(20.0)),  # row of resolver of same claim, with result
      initTimeAt("c", 7, some(30.0)),
      initTimeAt("d", 7, some(40.0)),
    ]
    for claim in found.mitems:
      if claim.call == "a": claim.tokens = 1_000_000  # call gives tokens, so it counts untimed
    check found.linesSpread == uncounted([
      LEGEND_SPREAD,
      "| kind     | calls | tokens | cost | timed | time           |",
      "| -------- | ----- | ------ | ---- | ----- | -------------- |",
      # 20 + 0.1 × 10; 30 + 0.9 × 10. Call `a` takes no time, where fallback would give 0.75 min.
      "| reviewer | 4     | -      | -    | 3     | 21, 30, 39 min |",
    ])


  test "spread takes each figure of call from its last block, as numbers close them (#1413)":
    # Case as found: on 2026-12-07 one call of builder of `pga_visualiser` gave two blocks.
    #   Second numbered its claims 7 to 12, and gave 19.7M tokens, $7.24 and 17.11 min.
    #   First gave 11.6M tokens, $4.88 and 12.73 min.
    #   Figures of first row beside time of last position would mix two blocks.
    func initBlockAt(call: string; position, tokens: int; cost, outcome: float): Claim =
      ## Build row of time of builder of call, at position, with figures that its block gives.
      result = initTime("builder", call, outcome)
      (result.tokens, result.cost) = (tokens, cost)
      result.position = position
    let found = @[
      initBlockAt("a", 6, 1_000_000, 1, 10),  # first block of call
      initBlockAt("a", 12, 2_000_000, 2, 20),  # second block, numbered after first
      initBlockAt("b", 6, 3_000_000, 3, 30),
      initBlockAt("c", 6, 4_000_000, 4, 40),
    ]
    check found.linesSpread == uncounted([
      LEGEND_SPREAD,
      "| kind    | calls | tokens           | cost                | timed | time           |",
      "| ------- | ----- | ---------------- | ------------------- | ----- | -------------- |",
      # 2 + 0.1 × 1; 3 + 0.9 × 1. First block would give 1.2M and $1.20, and time 12 min.
      "| builder | 3     | 2.1M, 3.0M, 3.9M | $2.10, $3.00, $3.90 | 3     | 21, 30, 39 min |",
    ])


  test "spread gives findings of each call, as its last estimate of all of them gives (#1720)":
    # Case as found: from 2026-12-06 to 2026-12-24, reviews gave median of 9 findings.
    #   Delegates estimated 5, since start gave past tokens, cost and time, and no findings.
    # Domain:
    #   Texts of estimate of all findings, one of bullet whose text alone names its unit.
    #   Result of zero, which is count too.
    #   Second block of call, in each order of log, and second block with no result.
    #   Mark of resolver beside delegate that gives no result.
    const text_all = "The report ranks 3 to 12 findings."
    var resolver = initFindings("e", text_all, 4, some(18.0))
    resolver.marker = Marker.Resolver
    let found = @[
      initFindings("a", "The second report lists 3 to 12 Findings.", 4, some(0.0)),
      initFindings("b", "3 to 12 findings", 9, some(9.0)),  # second block of call, first in log
      initFindings("b", text_all, 4, some(30.0)),
      initFindings("c", "Count: 3 to 12 findings", 4, some(9.0), unit = UnitNumber.Unspecified),
      initFindings("d", text_all, 4, some(30.0)),
      initFindings("d", text_all, 9, none(float)),  # second block gives no result
      initFindings("e", text_all, 4, none(float)),
      resolver,
      initTime("reviewer", "d", 6),
    ]
    check found.linesSpread == @[
      LEGEND_SPREAD,
      "| kind     | calls | tokens | cost | timed | time | counted | findings |",
      "| -------- | ----- | ------ | ---- | ----- | ---- | ------- | -------- |",
      # 0 + 0.15 × 9 rounds to 1; 9; 9 + 0.85 × 9 rounds to 17.
      "| reviewer | 5     | -      | -    | 1     | -    | 4       | 1, 9, 17 |",
    ]
    let few = [found[0], found[3]]  # two calls say little
    check few.linesSpread[3].endsWith("| 2       | -        |")


  test "spread takes no count but that of all findings of call (#1720)":
    # Case as found by review of 2026-12-24: call of surveyor counted text templates.
    #   Its text held word `findings`, so table took 248 as findings of call.
    # Domain:
    #   Findings of one sort, findings of other thing, count of other thing, and word elsewhere.
    #   Text of all findings beside each unit that is no count, and beside none.
    const
      text_all = "The report ranks 3 to 12 findings."
      texts = [
        "Count: distinct text templates of the findings of koch in `curator/audit/src`: 3 and 12",
        "The report marks 3 to 12 findings `behaviour`.",
        "The report ranks 3 to 12 major findings.",
        "The critic marks 3 to 12 findings held.",
        "The diff clears 3 to 12 findings of the last review.",
        "The branch holds 3 to 12 commits.",
        "findings",
        "",
      ]
    var rows: seq[(string, UnitNumber)]
    for text in texts: rows.add (text, UnitNumber.Count)
    for unit in UnitNumber:
      if unit != UnitNumber.Count: rows.add (text_all, unit)
    for (text, unit) in rows:
      # Give each call its cost, so that kind takes row whose count of findings test reads.
      var found: seq[Claim]
      for call in ["a", "b", "c"]:
        found.add initCall("reviewer", call, cost = 1)
        found.add initFindings(call, text, 4, some(9.0), unit = unit)
      check found.linesSpread[3].endsWith("| 0       | -        |")


  test "cell of spread keeps two digits, rounds to whole number from 10, and to `M` from 1000k":
    # 9.96 rounds to 10.0 at one place, so cell writes `10`, never `10.0`. 999.5k rounds to
    #   1000k, so cell writes `1.0M`, as review of #1183 found.
    let found = @[initCall("surveyor", "a", 9_960_000), initCall("surveyor", "b", 9_960_000),
      initCall("surveyor", "c", 9_960_000), initCall("measurer", "x", 999),
      initCall("measurer", "y", 999), initCall("measurer", "z", 999),
      initCall("driver", "p", 999_499), initCall("driver", "q", 999_500),
      initCall("driver", "r", 999_500)]
    check found.linesSpread[3 .. 5] == uncounted([
      "| driver   | 3     | 999k, 1.0M, 1.0M | -    | 0     | -    |",
      "| measurer | 3     | 1.0k, 1.0k, 1.0k | -    | 0     | -    |",
      "| surveyor | 3     | 10M, 10M, 10M    | -    | 0     | -    |",
    ])



suite "figures of tree":
  test "subcommand and start read each log of tree, and name fault of tree, row or field":
    # `koch figures` prints `linesTree`, and `start` prints `tablesTree`, so suite runs both over
    #     tree of its own.
    #   Each band of one claim is `Beta(2, 1)` or `Beta(1, 2)`, solved by hand.
    let
      root = createTempDir("figures_", "_tree")
      log = root / DIRECTORY_CURATOR / FILE_LOG
      delegate = initClaim(0.75, State.Hit)
    var resolver = initClaim(0.75, State.Miss)
    resolver.marker = Marker.Resolver
    expect IOError: discard linesTree(root, "")  # no repository
    check root.tablesTree.spread.len == 0  # `tablesTree` names that fault
    check root.tablesTree.rates[0].startsWith("Logs of claims give no base rate; git failed")
    check execCmdEx("git init -q", workingDir = root).exitCode == 0
    check linesTree(root, "") == @["No log of claims in tree holds row."]
    check root.tablesTree.rates.len == 0
    check root.tablesTree.spread.len == 0
    createDir(log.parentDir)
    writeFile(log, HEADER_LOG & [delegate, resolver].mapIt(it.lineClaim & "\n").join)
    let marks = @[
      "delegate: 1 of 1 claims held, mean baseline score 58.5",
      "  71% to 80%: 1 of 1, 90% band 0.22 to 0.97",  # √0.05 and √0.95
      "resolver: 0 of 1 claims held, mean baseline score -100.0",
      "  71% to 80%: 0 of 1, 90% band 0.03 to 0.78",  # 1 − √0.95 and 1 − √0.05
    ]
    check linesTree(root, "") == marks
    check linesTree(root, "Kind") == marks & marks.mapIt(
      if it.startsWith(" "): it else: "reviewer / " & it)
    check root.tablesTree.rates == @[LEGEND_BASE,  # marks of delegate alone, one row of table
      "| kind     | 51-60% | 61-70% | 71-80%    | 81-90% | 91-98% | held   | " &
        "claim score | numbers | number score |",
      "| -------- | ------ | ------ | --------- | ------ | ------ | ------ | " &
        "----------- | ------- | ------------ |",
      "| reviewer | -      | -      | 100% of 1 | -      | -      | 1 of 1 | " &
        "58.5        | -       | -            |"]
    check root.tablesTree.spread.len == 0  # rows give no tokens, cost or time
    writeFile(log, HEADER_LOG & ["a", "b", "c"].mapIt(
      initCall("surveyor", it, 400_000, 0.25).lineClaim & "\n").join)
    check root.tablesTree.spread == uncounted([LEGEND_SPREAD,
      "| kind     | calls | tokens           | cost                | timed | time |",
      "| -------- | ----- | ---------------- | ------------------- | ----- | ---- |",
      "| surveyor | 3     | 400k, 400k, 400k | $0.25, $0.25, $0.25 | 0     | -    |"])
    check linesTree(root, "", has_tables = true) ==
      linesTree(root, "") & root.tablesTree.forms & root.tablesTree.spread
    writeFile(log, HEADER_LOG & [delegate, resolver].mapIt(it.lineClaim & "\n").join)
    expect ValueError: discard linesTree(root, "colour")
    writeFile(log, HEADER_LOG & "claims { text: \"open }\n")
    expect ValueError: discard linesTree(root, "")
    check root.tablesTree.rates[0].startsWith("Logs of claims give no base rate; Quoted text")
    check root.tablesTree.spread.len == 0  # row that reads no way, which `tablesTree` names
    check root.tablesTree.forms.len == 0
    removeDir(root)


  test "start reads rows of forms and their gaps from logs of tree (#1962)":
    # Logs hold rows in no order of day, and form from column of table of block.
    let
      root = createTempDir("figures_", "_tree")
      log = root / DIRECTORY_CURATOR / FILE_LOG
      judgements = judgementsForm("reviewer", FormClaim.Some, 140, 10) &
        judgementsForm("reviewer", FormClaim.None, 100, 50) &
        judgementsForm("reviewer", FormClaim.Other, 120, 30, day = 12)
    var numbers = [initNumber(TEXT_TOKENS, 1e6, 3e6, 7e6, 6e6),
      initNumber(TEXT_TOKENS, 1e6, 3e6, 7e6, 1101421)]
    for k, date in ["2026-12-09", "2026-12-12"]:
      numbers[k].kind = "reviewer"
      (numbers[k].delegate, numbers[k].call, numbers[k].date) = ("d".idNamed, "z" & $k, date)
    check root.tablesTree.forms.len == 0  # no repository
    check execCmdEx("git init -q", workingDir = root).exitCode == 0
    check root.tablesTree.forms.len == 0  # no judgement
    createDir(log.parentDir)
    let rows = @numbers & judgements.reversed.mapIt(it.toClaim)
    writeFile(log, HEADER_LOG & rows.mapIt(it.lineClaim & "\n").join)
    check root.tablesTree.forms == judgements.linesGaps
    let cells = root.tablesTree.rates[3 .. ^1].mapIt(it.split('|').mapIt(it.strip))
    check cells.mapIt(it[1]) ==
      @["some", "none", "other", "numbers"].mapIt("reviewer " & it)
    check cells.mapIt(it[4]) == @["93% of 150 ↑", "67% of 150 ↓", "80% of 150", "-"]
    # Last 150 judgements of kind are those of `other`, so number of day before them counts nowhere.
    check cells[3][9 .. 10] == @["1", "77.7"]
    removeDir(root)


  test "spread of each kind reads its last 20 calls, by day, then by delegate and id (#1515)":
    # Domain: kind of more calls than window, kind of fewer, and calls of one day ordered by id.
    #   Calls 1 to 5 stand on earlier day, so last 20 are calls 6 to 25, of $6 to $25.
    var found: seq[Claim]
    for n in 1..25:
      var row = initCall("reviewer", "c" & ($n).align(2, '0'), cost = float(n))
      row.date = (if n <= 5: "2026-12-01" else: "2026-12-02")
      found.add row
    found.add initCall("builder", "b", cost = 1)
    check found.linesSpread[3 .. 4] == uncounted([
      "| builder  | 1     | -      | -                     | 0     | -    |",
      # $6 + 0.95 × 1, $15 + 0.5 × 1, $24 + 0.05 × 1 over 20 calls of $6 to $25.
      "| reviewer | 20    | -      | $6.95, $15.50, $24.05 | 0     | -    |",
    ])


  test "table of gaps gives gap of each form, of figures stated and mapped (#1515)":
    # Domain: two kinds, two forms of judgements, form of none, and judgements with and without map.
    #   Gap of `some`: 9 of 10 held at 70%, so posterior mean 10 / 12, less log odds of 70%.
    #   Gap of map: 4 of 4 held at 90%, so posterior mean 5 / 6, less log odds of 90%.
    var judgements: seq[JudgementScored]
    for n in 1..10:
      judgements.add JudgementScored(date: "2026-12-18", order: $n, kind: "reviewer",
        form: FormClaim.None, confidence: 0.8, is_hit: n <= 6)
      judgements.add JudgementScored(date: "2026-12-18", order: $n, kind: "builder",
        form: FormClaim.Some, confidence: 0.7, is_hit: n <= 9,
        confidence_mapped: (if n <= 4: some(0.9) else: none(float)))
    check (ln((10 / 12) / (2 / 12)) - ln(0.7 / 0.3)).isNear(0.7621400520468966)  # cell: +0.76
    check (ln((5 / 6) / (1 / 6)) - ln(0.9 / 0.1)).isNear(-0.5877866649021193)  # cell: -0.59
    let lines = judgements.linesGaps
    check lines[0].startsWith("Gap of each form, over last 150 judgements of each form ")
    check lines[1 .. ^1] == @[
      "| form  | judgements | held | stated | gap                  | mapped   | " &
        "gap of map           |",
      "| ----- | ---------- | ---- | ------ | -------------------- | -------- | " &
        "-------------------- |",
      "| some  | 10         | 90%  | 70%    | +0.76 [-0.29, +2.52] | 90% of 4 | " &
        "-0.59 [-2.00, +2.38] |",
      "| none  | 10         | 60%  | 80%    | -1.05 [-2.01, +0.00] | -        | " &
        "-                    |",
      "| other | 0          | -    | -      | -                    | -        | " &
        "-                    |",
    ]


  test "judgement at 0% or 100% enters no row and no gap of form, as it takes no baseline score":
    # Case as found by review of 2026-12-24: three hits of `some` at 100% gave gap `-inf`.
    # Domain: each figure at and past each bound, and none at all, beside one figure inside them.
    for confidence in [0.0, 1.0, -0.1, 1.1, NaN]:
      var claims: seq[Claim]
      for k in 0..3:
        claims.add initClaimCall("toolu_a", (if k == 0: 0.7 else: confidence), State.Hit)
        claims[k].position = k + 1
        claims[k].form = (if k == 0: FormClaim.None else: FormClaim.Some)
      let judgements = claims.judgementsScored
      check judgements.mapIt(it.position) == @[1]  # `NaN` gives no judgement either
      check judgements.linesGaps[3].splitWhitespace == "| some | 0 | - | - | - | - | - |"
        .splitWhitespace  # case: row of gap of form holds none


  test "gap of each form reads last 150 judgements of that form alone (D4 a of #1515)":
    # Domain: 200 older misses, then 150 newer hits, of one form.
    #   Whole log would give 150 of 350, so window shows in count and share held.
    var judgements: seq[JudgementScored]
    for n in 1..350:
      judgements.add JudgementScored(date: (if n <= 200: "2026-12-01" else: "2026-12-10"),
        order: $n, kind: "reviewer", form: FormClaim.Some, confidence: 0.7, is_hit: n > 200)
    check judgements.linesGaps[3].startsWith("| some  | 150        | 100% ")


  test "stop writes gap of each form as notice where reflection logged rows (D6 a of #1515)":
    # Domain: rows logged or none, and reflection of current turn or of refused turn.
    let
      root = createTempDir("figures_", "_notice")
      session = "notice-session"
    check execCmdEx("git init -q", workingDir = root).exitCode == 0
    putEnv(KEY_FINDINGS, root / "findings")
    defer: delEnv(KEY_FINDINGS)
    var held = initClaimCall("toolu_1", 0.8, State.Hit)
    held.form = FormClaim.None
    root.writeInto(DIRECTORY_CURATOR / FILE_LOG, HEADER_LOG & held.lineClaim & "\n")
    let
      current = Subagents(turns: 3, reflections: @[Block(place: Place(turn: 2))])
      refused = Subagents(turns: 3, reflections: @[Block(place: Place(turn: 1))])
    noticeStop(root, session, current, logged = some(0))  # reflection that logged no row
    noticeStop(root, session, current, logged = none(int))  # log that no write reached
    noticeStop(root, session, refused, logged = some(2))  # reflection of earlier turn
    check takeNotice(session) == ""
    noticeStop(root, session, refused, logged = some(2), is_reply = true)  # reply reads refusal
    check takeNotice(session) == root.tablesTree.forms.join("\n")
    noticeStop(root, session, current, logged = some(2))
    check takeNotice(session).startsWith("Gap of each form, over last 150 judgements")
    check takeNotice(session) == ""  # given once
    removeDir(root)
