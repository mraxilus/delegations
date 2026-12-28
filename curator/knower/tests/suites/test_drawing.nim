## Hold parts of page of forecasts as text, before browser draws them (#2012).
##   Suite holds verdicts at each side of each goal, ends of axes, and pages of few claims.
##   Drive holds that marks stand where their values say (`tests/browser/suite_page.nim`).

{.experimental: "strictFuncs".}

import std/[options, sequtils, strutils, unittest]
import ../../app/[drawing {.all.}, shown]
import ../../src/knower/[blocks, claims_log, claims_measures, claims_page]
import ./fixtures_claims


const PLAIN = Voice(language: Language.English)  ## Hold voice of page.


func measure(low, value, high: float): Measure =
  ## Write measure of band.
  Measure(count: 40, value: value, low: low, high: high)


func claims(project, date: string, count: int): seq[Claim] =
  ## Write judgements of project on day, one to call, each fourth missed, all at 80%.
  let delegate = project[max(0, project.len - 6) .. ^1].idNamed  # Fixture takes 6 characters.
  for i in 0..<count:
    result.add Claim(date: date, delegate: delegate, call: date & $i, position: 1,
      project: project, kind: "reviewer", form: FormClaim.Some, confidence: 0.8,
      state: (if i mod 4 == 3: State.Miss else: State.Hit))



suite "Internal: Verdicts":
  test "trait that stands at goal is good within narrow band, and short on either side":
    for (trait, goal) in [(Trait.Gap, 0.0), (Trait.Range, 0.9)]:
      check measure(goal - 0.04, goal, goal + 0.05).verdict(trait) == Verdict.Good
      check measure(goal - 0.06, goal, goal + 0.06).verdict(trait) == Verdict.Unclear
      check measure(goal + 0.01, goal + 0.02, goal + 0.03).verdict(trait) == Verdict.Short
      check measure(goal - 0.03, goal - 0.02, goal - 0.01).verdict(trait) == Verdict.Short


  test "trait that passes mark is good above it, short below it, and unclear across it":
    for (trait, mark) in [(Trait.Order, 0.5), (Trait.Gain, 0.0)]:
      check measure(mark + 0.01, mark + 0.02, mark + 0.03).verdict(trait) == Verdict.Good
      check measure(mark - 0.03, mark - 0.02, mark - 0.01).verdict(trait) == Verdict.Short
      check measure(mark - 0.01, mark, mark + 0.01).verdict(trait) == Verdict.Unclear


  test "dot is short outside its bar, and good inside one of 10 points at most":
    func dot(share, low, high: float): Dot = Dot(count: 20, share: share, low: low, high: high)
      ## Write dot of bar.
    check dot(0.8, 0.75, 0.85).verdict == Verdict.Good
    check dot(0.8, 0.7, 0.85).verdict == Verdict.Unclear
    check dot(0.86, 0.75, 0.85).verdict == Verdict.Short
    check dot(0.74, 0.75, 0.85).verdict == Verdict.Short
    # Dot at end of its bar is inside.
    check dot(0.85, 0.75, 0.85).verdict == Verdict.Good
    check dot(0.75, 0.75, 0.85).verdict == Verdict.Good



suite "Internal: Axes":
  test "axis holds each band and goal, and ends at whole steps":
    let scale = [measure(-0.13, 0, 0.21), measure(0.02, 0.1, 0.15)].scale(Trait.Gap)
    check abs(scale.low + 0.2) < 1e-9 and abs(scale.high - 0.3) < 1e-9
    let past = [measure(0.71, 0.75, 0.79)].scale(Trait.Order)
    check abs(past.low - 0.5) < 1e-9 and abs(past.high - 0.8) < 1e-9  # Coin stands on it.
    # End at step stays there, past rounding of floats.
    let whole = [measure(0.7, 0.75, 0.8)].scale(Trait.Range)
    check abs(whole.low - 0.7) < 1e-9 and abs(whole.high - 0.9) < 1e-9


  test "axis has width where no band leaves goal, so each place on it is number":
    for trait in Trait:
      let
        goal = LUT_GOAL_BY_TRAIT[trait]
        scale = [measure(goal, goal, goal)].scale(trait)
      check scale.low <= goal and goal <= scale.high and scale.low < scale.high
    let page = claims("curator", "2026-12-01", 60).figuresPage.get
    for part in Part: check "nan" notin part.draw(page, PLAIN, "abc")



suite "Internal: Parts of page":
  test "each part of page draws words, and names each delegate in table and in curves":
    let
      page = (claims("curator", "2026-12-01", 60) & claims("contributor/ronri/pga", "2026-12-02",
        40) & claims("curator/tiny", "2026-12-02", 4)).figuresPage.get
      drawn = toSeq(Part.items).mapIt(it.draw(page, PLAIN, "abc"))
    for part in Part: check drawn[ord(part)].len > 0
    for part in [Part.Delegates, Part.Curves]:
      check ">root curator<" in drawn[ord(part)] and ">pga<" in drawn[ord(part)]
      check "tiny" notin drawn[ord(part)]
    check drawn[ord(Part.Few)].startsWith("1 more delegate has under 30 claims, 4 in all.")


  test "delegate with no range leaves its cell empty, and page with none leaves out its figure":
    let page = claims("curator", "2026-12-01", 60).figuresPage.get
    check Part.Delegates.draw(page, PLAIN, "abc").count("class=\"strip") == 3
    check Part.FiguresAll.draw(page, PLAIN, "abc").count("class=\"figure") == 3
    check Part.Few.draw(page, PLAIN, "abc").len == 0


  test "name of delegate never writes markup":
    let page = claims("contributor/ronri/<b>&", "2026-12-01", 40).figuresPage.get
    for part in Part: check "<b>&" notin part.draw(page, PLAIN, "abc")
    check "&lt;b&gt;&amp;" in Part.Delegates.draw(page, PLAIN, "abc")


  test "points that marks leave unsure are share held times share that second reader refused":
    var page = claims("curator", "2026-12-01", 40).figuresPage.get
    check page.pointsDoubted == 0
    page.marks = MarksChecked(count: 60, agreed: 57, hits: 50, hits_refused: 2)
    check abs(page.pointsDoubted - 100 * 0.75 * 0.04) < 1e-9
