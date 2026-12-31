## Hold parts of page of forecasts as text, before browser draws them (#2012).
##   Suite holds verdicts at each side of each goal, ends of axes, and pages of few claims.
##   Drive holds that marks stand where their values say (`tests/browser/suite_page.nim`).

{.experimental: "strictFuncs".}

import std/[math, options, sequtils, strutils, unittest]
import ../../app/[drawing {.all.}, shown]
import ../../src/knower/[blocks, claims_log, claims_measures, claims_page]
import ../browser/figures_extreme
import ./fixtures_claims


const PLAIN = Voice(language: Language.English)  ## Hold voice of page.


func measure(low, value, high: float): Measure =
  ## Write measure of band.
  Measure(count: 40, value: value, low: low, high: high)


func claims(project, date: string; count: int; missed = 4; confidence = 0.8): seq[Claim] =
  ## Write judgements of project on day, one to call, one of so many missed, all at one figure.
  let delegate = project[max(0, project.len - 6) .. ^1].idNamed  # Fixture takes 6 characters.
  for i in 0..<count:
    result.add Claim(date: date, delegate: delegate, call: date & $i, position: 1,
      project: project, kind: "reviewer", form: FormClaim.Some, confidence: confidence,
      state: (if i mod missed == missed - 1: State.Miss else: State.Hit))


func ranges(project, date: string; count, missed: int): seq[Claim] =
  ## Write ranges of tokens of project on day, one to call, one of so many past its end.
  let delegate = project[max(0, project.len - 6) .. ^1].idNamed
  for i in 0..<count:
    result.add Claim(date: date, delegate: delegate, call: date & "n" & $i, position: 1,
      project: project, kind: "reviewer", confidence: 0.9, state: State.Hit,
      number: some(Number(low: 1e5, median: 2e5, high: 4e5, unit: UnitNumber.Tokens,
        outcome: some(if i mod missed == missed - 1: 9e5 else: 3e5))))


func between(text, opening, closing: string): seq[string] =
  ## Read each piece of text that stands from one mark to other, in order.
  var at = 0
  while true:
    let
      start = text.find(opening, at)
      stop = (if start < 0: -1 else: text.find(closing, start + opening.len))
    if stop < 0: return
    result.add text[start+opening.len..<stop]
    at = stop + closing.len



suite "Internal: Verdicts":
  test "trait that stands at goal is good where its whole band is within 5 points of it":
    for (trait, goal) in [(Trait.Gap, 0.0), (Trait.Range, 0.9)]:
      check measure(goal - 0.05, goal, goal + 0.05).verdict(trait) == Verdict.Good
      check measure(goal - 0.06, goal, goal + 0.01).verdict(trait) == Verdict.Unclear
      check measure(goal - 0.01, goal, goal + 0.06).verdict(trait) == Verdict.Unclear
      check measure(goal + 0.01, goal + 0.02, goal + 0.03).verdict(trait) == Verdict.Short
      check measure(goal - 0.03, goal - 0.02, goal - 0.01).verdict(trait) == Verdict.Short


  test "trait that passes mark is good above it, short below it, and unclear across it":
    for (trait, mark) in [(Trait.Order, 0.5), (Trait.Gain, 0.0)]:
      check measure(mark + 0.01, mark + 0.02, mark + 0.03).verdict(trait) == Verdict.Good
      check measure(mark - 0.03, mark - 0.02, mark - 0.01).verdict(trait) == Verdict.Short
      check measure(mark - 0.01, mark, mark + 0.01).verdict(trait) == Verdict.Unclear


  test "thin measure gives no clear answer, on whichever side of goal its band lies":
    for trait in Trait:
      for shift in [-0.2, 0.0, 0.2]:
        let goal = LUT_GOAL_BY_TRAIT[trait] + shift
        var thin = measure(goal - 0.01, goal, goal + 0.01)
        check (thin.verdict(trait) == Verdict.Unclear) == (shift == 0 and trait notin TRAITS_AT)
        thin.is_thin = true
        check thin.verdict(trait) == Verdict.Unclear


  test "dot is short outside its bar, and good where whole bar is within 5 points of its figure":

    func dot(share, low, high: float): Dot =
      ## Write dot of figure 80% with its bar.
      Dot(count: 20, figure: 0.8, share: share, low: low, high: high)

    check dot(0.8, 0.75, 0.85).verdict == Verdict.Good
    check dot(0.8, 0.74, 0.8).verdict == Verdict.Unclear
    check dot(0.8, 0.8, 0.86).verdict == Verdict.Unclear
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
  test "each part of page draws words, and names each role in table and in curves":
    let
      page = (claims("curator", "2026-12-01", 60) & claims("contributor/ronri/pga", "2026-12-02",
        40) & claims("curator/tiny", "2026-12-02", 4)).figuresPage.get
      drawn = toSeq(Part.items).mapIt(it.draw(page, PLAIN, "abc"))
    for part in Part: check drawn[ord(part)].len > 0
    for part in [Part.Roles, Part.Curves]:
      check ">root curator<" in drawn[ord(part)] and ">pga<" in drawn[ord(part)]
      check "tiny" notin drawn[ord(part)]
    check drawn[ord(Part.Few)].startsWith("1 more role has under 30 claims, 4 in all.")
    check "commit abc." in drawn[ord(Part.Built)]


  test "headline and four figures are those of all delegates, each beside its own words":
    # Two roles differ in each trait, so figure of one role alone would show.
    let
      page = (claims("curator", "2026-12-01", 60, missed = 3) &
        claims("curator/two", "2026-12-02", 60, missed = 6, confidence = 0.9) &
        ranges("curator", "2026-12-01", 40, missed = 4) &
        ranges("curator/two", "2026-12-02", 40, missed = 10)).figuresPage.get
      drawn = Part.FiguresAll.draw(page, PLAIN, "abc")
    check Part.Headline.draw(page, PLAIN, "abc") ==
      "Delegates say 85% on average, and 75% comes true"  # Means of 80% and 90%, 67% and 83%.
    check drawn.between("<b>", "</b>") == @[MINUS & "10.0", PLAIN.pairsShown(
      page.all.order.get.value), "83%", PLAIN.pointsShown(page.all.gain.get.value, 1)]
    check page.all.order != page.roles[0].order and page.all.gain != page.roles[0].gain
    check drawn.between("<strong>", "</strong>") == [Message.UnitSure, Message.UnitOrder,
      Message.UnitRange, Message.UnitGain].mapIt(PLAIN.words(it))
    check drawn.between("<p>", "</p>") == [Message.MarkGap, Message.MarkOrder,
      Message.MarkRange, Message.MarkGain].mapIt(PLAIN.words(it))
    let careful = claims("curator", "2026-12-01", 60, missed = 10).figuresPage.get
    check PLAIN.words(Message.UnitCareful) in Part.FiguresAll.draw(careful, PLAIN, "abc")


  test "each column of table holds its own trait, under its own name and note":
    let
      page = (claims("curator", "2026-12-01", 60, missed = 3) & claims("curator/two",
        "2026-12-02", 40, missed = 10) & ranges("curator", "2026-12-01", 40, missed = 4))
        .figuresPage.get
      table = Part.Roles.draw(page, PLAIN, "abc")
      heads = [Message.ColumnGap, Message.ColumnOrder, Message.ColumnRange, Message.ColumnGain]
      notes = [Message.NoteGap, Message.NoteOrder, Message.NoteRange, Message.NoteGain]
      row = table.between("<tbody>", "</tr>")[0]
    check table.between("<thead>", "</thead>")[0].between("<th scope=\"col\">", "<small>")[^1] ==
      PLAIN.words(Message.ColumnGain)
    for part in [table.between("<thead>", "</thead>")[0], row]:
      check part.between("<small>", "</small>") == notes.mapIt(PLAIN.words(it))
      var at = 0
      for head in heads:
        at = part.find(PLAIN.words(head), at + 1)
        check at > 0
    check row.between("<b>", "</b>") == @["60", MINUS & "13", PLAIN.pairsShown(
      page.roles[0].order.get.value), "75%", PLAIN.pointsShown(page.roles[0].gain.get.value)]


  test "role with no range leaves its cell without mark, and page with none drops its figure":
    let page = claims("curator", "2026-12-01", 60).figuresPage.get
    check Part.Roles.draw(page, PLAIN, "abc").count("class=\"strip") == 3
    check Part.FiguresAll.draw(page, PLAIN, "abc").count("class=\"figure") == 3
    check Part.Few.draw(page, PLAIN, "abc").len == 0


  test "counts name claims, ranges and roles of whole page, and its first and last day":
    let page = (claims("curator", "2026-12-01", 60) & ranges("curator", "2026-12-01", 40, 4) &
      claims("curator/two", "2026-12-08", 40) & ranges("curator/two", "2026-12-08", 7, 4) &
      claims("curator/tiny", "2026-12-09", 4)).figuresPage.get
    check Part.Counts.draw(page, PLAIN, "abc") ==
      "104 claims and 47 ranges in 3 roles, 1 December 2026 to 9 December 2026."


  test "warning that delegates mark own claims always stands, with check of marks beside it":
    var page = claims("curator", "2026-12-01", 40).figuresPage.get
    let heads = [Message.LimitMarksHead, Message.LimitRolledHead].mapIt(PLAIN.words(it))
    block:
      let drawn = Part.Limits.draw(page, PLAIN, "abc")
      check heads[0] in drawn and "marks its own claims. No second reader checked" in drawn
      check heads[1] notin drawn
    page.marks = MarksChecked(count: 60, agreed: 57, hits: 50, hits_refused: 2)
    (page.count_rolled, page.last_rolled) = (601, "2026-11-30")
    let drawn = Part.Limits.draw(page, PLAIN, "abc")
    check heads.allIt(it in drawn)
    check "checked 50 that" in drawn and "refused 2." in drawn and "about 3 points" in drawn
    check "601 older claims" in drawn and "up to 30 November 2026" in drawn


  test "limits give least counts that measures take":
    let page = claims("curator", "2026-12-01", 40).figuresPage.get
    check PLAIN.bandsShown(CLAIMS_DOT_MIN, CLAIMS_MEASURE_MIN, PARTS_MEASURE_MIN) in
      Part.Limits.draw(page, PLAIN, "abc")


  test "link of each paper leads to paper of its year":
    for (name, address) in SOURCES:
      let year = name.between(", ", ":")[0]
      check year.len == 4 and year in address


  test "luck takes marks of curves of roles alone, and none of first curve":
    var page = claims("curator", "2026-12-01", 40).figuresPage.get
    page.roles[0].dots = @[Dot(count: 20, figure: 0.8, share: 0.8, low: 0.7, high: 0.9, beyond: 2)]
    page.all.dots = @[Dot(count: 20, figure: 0.8, share: 0.8, low: 0.7, high: 0.9, beyond: 5)]
    check "Of the 1 mark here, 0 have left" in Part.Outside.draw(page, PLAIN, "abc")
    check "luck would take about 2." in Part.Outside.draw(page, PLAIN, "abc")


  test "each mark takes class of its own verdict, in table, in curves and in weeks":
    let
      page = (claims("curator", "2026-12-01", 200, missed = 5) & claims("curator/two",
        "2026-12-08", 200, missed = 50, confidence = 0.7) & claims("curator/three",
        "2026-12-15", 30, missed = 3)).figuresPage.get
      classes = proc (part: Part): seq[string] =
        ## Read class of each mark of part, in order.
        part.draw(page, PLAIN, "abc").between("class=\"dot ", "\"")
    var table, weeks: seq[string]
    for role in page.roles:
      for trait in Trait:
        if role.measure(trait).isSome: table.add $role.measure(trait).get.verdict(trait)
    for trait in TRAITS_WEEK:
      for week in page.weeks:
        if week.measure(trait).isSome: weeks.add $week.measure(trait).get.verdict(trait)
    let curves = page.roles.mapIt(it.dots.mapIt($it.verdict)).concat
    check classes(Part.Roles) == table and classes(Part.Weeks) == weeks
    check classes(Part.Curves) == curves
    check classes(Part.CurveAll) == page.all.dots.mapIt($it.verdict)
    # Label of weeks says same verdicts, for who hears page.
    let labels = Part.Weeks.draw(page, PLAIN, "abc").between("aria-label=\"", "\"")
    check labels.len == 2  # No claim here is range, so plot of ranges is gone.
    for (trait, label) in zip(TRAITS_WEEK, labels):
      let measured = page.weeks.filterIt(it.measure(trait).isSome).mapIt(it.measure(trait).get)
      check label.split("; ").mapIt(it.rsplit(", ", 1)[1]) ==
        measured.mapIt(PLAIN.words(LUT_WORDS_BY_VERDICT[it.verdict(trait)]))
    # Each verdict stands among them, so mark that always takes one class fails.
    for verdict in Verdict: check $verdict in table & weeks & curves
    # Sentence over curves counts same marks, and sums chance that luck puts each one outside.
    let lucky = page.roles.mapIt(it.dots).concat.outsideLucky
    check abs([Dot(beyond: 0.02), Dot(beyond: 0.09)].outsideLucky - 0.11) < 1e-9
    check curves.count("short") > 0
    check Part.Outside.draw(page, PLAIN, "abc") ==
      PLAIN.outsideShown(curves.count("short"), curves.len, lucky)


  test "weeks say where ranges start, and page of no whole week draws none":
    let page = (claims("curator", "2026-12-01", 40) & claims("curator", "2026-12-08", 35) &
      ranges("curator", "2026-12-08", 40, missed = 10)).figuresPage.get
    check Part.WeeksRead.draw(page, PLAIN, "abc") == PLAIN.weeksShown("2026-12-07", "", 35, false)
    let drawn = Part.Weeks.draw(page, PLAIN, "abc")
    check drawn.between("<h3>", "</h3>") == @["Points off", "Right order", "Results in range"]
    check "30 Nov " & MINUS & "5, no clear answer yet; 7 Dec " & MINUS & "3, no clear answer yet" in
      drawn
    # Ranges start in second week, so their one mark stands there, at three quarters of plot.
    let ranged = drawn.split("<div class=\"week\">")[^1]
    check "Results in range, week by week: 7 Dec " in ranged and "30 Nov 9" notin ranged
    check ranged.between("<i class=\"dot", ";").mapIt(it.split("left:")[^1]) == @["75.00%"]
    check ranged.count("title=\"Week of 7 Dec: ") == 1
    # Week that runs and has too few claims takes no mark, so last mark is of whole week.
    let running = (claims("curator", "2026-12-01", 40) & claims("curator", "2026-12-08", 29))
      .figuresPage.get
    check Part.WeeksRead.draw(running, PLAIN, "abc") ==
      PLAIN.weeksShown("", "2026-12-07", 40, false)
    let young = (claims("curator", "2026-12-01", 20) & claims("curator", "2026-12-08", 20))
      .figuresPage.get
    check Part.WeeksRead.draw(young, PLAIN, "abc").len == 0
    check "class=\"dot" notin Part.Weeks.draw(young, PLAIN, "abc")


  test "weeks show last 12 alone, say where some came before, and name three days or four":
    let extreme = figuresExtreme()
    for count in 1..extreme.weeks.len:
      var page = extreme
      page.weeks.setLen count
      let own = page.weeks[max(0, count - 12) .. ^1]
      for plot in Part.Weeks.draw(page, PLAIN, "abc").split("<div class=\"week\">")[1..^1]:
        let days = plot.between("class=\"tick\"", "</b>").mapIt(it.split('>')[^1])
        check plot.count("<i class=\"dot") == own.len
        check days.len in min(own.len, 3)..4
        check days[0] == PLAIN.dayShown(own[0].monday, has_year = false)
        check days == days.filterIt(it in own.mapIt(PLAIN.dayShown(it.monday, has_year = false)))
      check Part.WeeksRead.draw(page, PLAIN, "abc") == PLAIN.weeksShown("",
        (if count == extreme.weeks.len: "" else: extreme.weeks[^1].monday), own[^1].count,
        count > 12)
    # Week that ranges start in is named only where its mark stands among these.
    for (start, said) in [(47, ""), (48, ""), (49, extreme.weeks[49].monday)]:
      var page = extreme
      for i in 0..<start: page.weeks[i].coverage = none(Measure)
      check Part.WeeksRead.draw(page, PLAIN, "abc") ==
        PLAIN.weeksShown(said, "", page.weeks[^1].count, true)


  test "axis of weeks has seven lines at most, and holds each band and goal between its ends":
    for trait in TRAITS_WEEK:
      for (low, high) in
          [(0.0, 1.0), (0.45, 0.55), (0.3, 0.9), (0.2, 0.9), (-0.99, 0.5), (-0.1, 0.2)]:
        var page = figuresExtreme()
        let own = some(measure(low, (low + high) / 2, high))
        for week in page.weeks.mitems: (week.gap, week.order, week.coverage) = (own, own, own)
        let
          plot = Part.Weeks.draw(page, PLAIN, "abc").split("<div class=\"week\">")[ord(trait)+1]
          lines = plot.between("<i class=\"line\"", "</b>").mapIt(it.split('>')[^1])
          ends = [lines[0], lines[^1]].mapIt(it.multiReplace((MINUS, "-"), ("%", "")).parseFloat)
        check lines.len in 2..7
        # Step stays that of trait where axis has room for it, and grows no more than it must.
        let
          (least, most) = (min(low, LUT_GOAL_BY_TRAIT[trait]), max(high, LUT_GOAL_BY_TRAIT[trait]))
          step = (ends[1] - ends[0]) / float(lines.len - 1)
        check int(step.round) == (if most - least > 1.25: 50 elif most - least > 0.65: 20 else: 10)
        check ends[0] <= 100 * least + 1e-9 and 100 * most - 1e-9 <= ends[1]


  test "name of role never writes markup":
    let page = claims("contributor/ronri/<b>&", "2026-12-01", 40).figuresPage.get
    for part in Part: check "<b>&" notin part.draw(page, PLAIN, "abc")
    check "&lt;b&gt;&amp;" in Part.Roles.draw(page, PLAIN, "abc")
