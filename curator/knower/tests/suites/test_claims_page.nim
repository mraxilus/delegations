## Hold what page of knower shows of logs of claims (#2012).
##   Suite holds which delegates and weeks take row, their order, and that each figure is measure
##       of claims of its own group.
##   Measures themselves stand in `test_claims_measures.nim`.

{.experimental: "strictFuncs".}

import std/[options, sequtils, unittest]
import ../../src/knower/[blocks, claims_log, claims_measures, claims_page]
import ./fixtures_claims


func claims(project, date: string, count: int): seq[Claim] =
  ## Write judgements of project on day, two to call, each fourth missed, figures 60% to 90%.
  for i in 0..<count:
    result.add Claim(date: date, delegate: project.idNamed, call: date & $(i div 2),
      position: i mod 2 + 1, project: project, kind: "reviewer", form: FormClaim.Some,
      confidence: float(6 + i mod 4) / 10, state: (if i mod 4 == 3: State.Miss else: State.Hit))


func ranges(project, date: string, count: int): seq[Claim] =
  ## Write ranges of tokens of project on day, one to call, each fifth past its end.
  for i in 0..<count:
    result.add Claim(date: date, delegate: project.idNamed, call: date & "n" & $i, position: 1,
      project: project, kind: "reviewer", confidence: 0.9, state: State.Hit,
      number: some(Number(low: 1e5, median: 2e5, high: 4e5,
        outcome: some(if i mod 5 == 4: 9e5 else: 3e5), unit: UnitNumber.Tokens)))


suite "Internal: Figures of page":
  test "delegate of 30 judgements takes row, one of 29 counts, and rows stand from most":
    let page = (claims("b", "2026-12-01", 30) & claims("a", "2026-12-01", 30) &
      claims("small", "2026-12-02", 29) & claims("most", "2026-12-03", 40)).figuresPage.get
    check page.delegates.mapIt(it.name) == @["most", "a", "b"]
    check page.delegates.mapIt(it.count) == @[40, 30, 30]
    check (page.count_small, page.count_claims_small) == (1, 29)
    check page.all.count == 129 and page.all.name.len == 0
    check (page.first, page.last) == ("2026-12-01", "2026-12-03")


  test "each figure of delegate is measure of its own claims, past share of others beside it":
    let
      all = claims("first", "2026-12-01", 60) & claims("second", "2026-12-02", 48) &
        ranges("first", "2026-12-01", 10) & ranges("second", "2026-12-02", 5)
      second = all.figuresPage.get.delegates[1]
      own = all.judgementsMeasured.filterIt(it.project == "second")
      numbers = all.numbersMeasured.filterIt(it.project == "second")
    check second.name == "second" and second.count == 48 and second.count_ranges == 5
    check second.held == 0.75 and abs(second.stated - 0.75) < 1e-9
    check second.gap == own.gapHeld and second.order == own.orderPairs
    check second.gain == own.gainPast and second.order_true == own.orderTrue
    check second.coverage == numbers.coverage and second.width == numbers.ratioWidth
    check second.curve == own.curveHeld
    # Share of past reads `first`, so gain of `second` alone would differ.
    check second.gain != all.filterIt(it.project == "second").judgementsMeasured.gainPast


  test "week of 30 judgements takes point, named by its Monday, and younger one takes none":
    let page = (claims("a", "2026-12-06", 32) & claims("a", "2026-12-07", 16) &
      claims("b", "2026-12-13", 16) & claims("a", "2026-12-14", 29) &
      ranges("a", "2026-12-07", 5)).figuresPage.get
    check page.weeks.mapIt(it.monday) == @["2026-11-30", "2026-12-07"]
    check page.weeks.mapIt(it.count) == @[32, 32]
    check page.weeks[0].coverage.isNone and page.weeks[1].coverage.get.value == 0.8


  test "page names each count of levels, and check of marks, over all claims":
    var second = claims("a", "2026-12-01", 32)[3]  # Missed by its delegate.
    (second.marker, second.state) = (Marker.Resolver, State.Hit)
    let page = (claims("a", "2026-12-01", 32) & second).figuresPage.get
    check page.losses.mapIt(it.levels) == @[1, 2, 3, 5, 10]
    for (levels, loss) in page.losses:
      check some(loss) == claims("a", "2026-12-01", 32).judgementsMeasured.lossRounded(levels)
    check page.marks == MarksChecked(count: 1, agreed: 0, hits: 0, hits_refused: 0)


  test "logs of no judgement give no page":
    check newSeq[Claim]().figuresPage.isNone
    check ranges("a", "2026-12-01", 3).figuresPage.isNone
