## Draw each part of page of forecasts as text of HTML, from figures and words alone (#2012).
##   Shell of page names each part by token `@PART:<Part>@`, and build fills it from here.
##   Page runs no script, so build decides each place, and suite reads it with no browser.
##
##   Marks stand at percents of their box, and text and dots keep their size.
##     So one drawing serves phone and wide window.
##     Rejected: SVG scaled whole, whose text on phone falls under size that eye reads.
##   Mark says its verdict by shape and by hue, so reader who sees no hue reads it too.
##     Text beside mark that eye skips says verdict and band again, for who hears page (`heard`).
##   Hover on mark gives its values as `title`.
##     Cost: touch gives none, so table gives each value as text, and curve names its axes.
##     Weeks give first and last value as text alone, and label of each plot says every one, with
##         its verdict and without its band.

{.experimental: "strictFuncs".}

from std/xmltree import escape
import std/[math, options, sequtils, strformat]
import std/strutils except escape

import ../src/knower/[claims_measures, claims_page]
import ./shown


type  #  Define parts of page, traits that it measures, and verdicts on them.
  Part* {.pure.} = enum  ## Define parts that build fills, in order of page.
    Headline, Counts, CurveAll, FiguresAll, Roles, Few, Outside, Curves, WeeksRead, Weeks, Limits,
    Built

  Trait {.pure.} = enum  ## Define traits of forecaster, in order of figures and columns.
    Gap, Order, Range, Gain

  Verdict {.pure.} = enum  ## Define what band says of measure, each by class of its mark.
    Good = "good", Short = "short", Unclear = "unclear"

  Scale = tuple[low, high: float]
    ## Define values that ends of one axis stand for: left or lower one, then other.

const  #  Fix goals, words and steps of traits, bounds of verdicts, and sources.
  LUT_GOAL_BY_TRAIT: array[Trait, float] = [0.0, 0.5, 0.9, 0.0]
    ## Hold value that each trait reads against: goal to stand at, or value of coin to pass.
  LUT_STEP_BY_TRAIT: array[Trait, float] = [0.1, 0.1, 0.1, 10.0]
    ## Hold step that ends of axis of each trait round out to: 10 points, or 10 of 100.
  TRAITS_AT = {Trait.Gap, Trait.Range}
    ## List traits that should stand at their goal; other ones should pass it.
  TRAITS_WEEK = [Trait.Gap, Trait.Order, Trait.Range]
    ## List traits that weeks show; gain over past share moves within its band each week.
  LUT_HEAD_BY_TRAIT: array[Trait, Message] = [
    Message.ColumnGap, Message.ColumnOrder, Message.ColumnRange, Message.ColumnGain
  ]  ## Hold name of column of each trait.
  LUT_NOTE_BY_TRAIT: array[Trait, Message] = [
    Message.NoteGap, Message.NoteOrder, Message.NoteRange, Message.NoteGain
  ]  ## Hold line under name of column of each trait.
  LUT_MARK_BY_TRAIT: array[Trait, Message] = [
    Message.MarkGap, Message.MarkOrder, Message.MarkRange, Message.MarkGain
  ]  ## Hold line that says what figure of each trait reads against.
  LUT_WORDS_BY_VERDICT: array[Verdict, Message] = [
    Message.KeyGood, Message.KeyShort, Message.KeyUnclear
  ]  ## Hold words of each verdict, which key of table shows beside its mark.
  MISS_GOOD = 0.05
    ## Bound how far from goal band of good measure may reach.
    ##   Choice: other forecasters are off by 4 points, and superforecasters by 1 (`gapHeld`).
    ##     So good measure is off by 1 point more than other forecasters at most, wherever in its
    ##         band true value lies.
    ##     Range and dot of curve take same bound, since no paper gives one for them.
  SCALE_SAID: Scale = (low: 0.5, high: 1.0)
    ## Hold axis of figures: page turns each claim to this side.
  HEIGHT_AXIS = 0.2  ## Hold step between lines of curve.
  WEEKS_MARKED = 12
    ## Bound weeks that plot marks: last ones, one quarter of year.
    ##   Narrowest plot is 218 px wide, on window of 901 px, so marks of 12 px stand 18 px apart.
    ##   Cost: earlier weeks show in no plot, and text says so.
  DAYS_NAMED = 4
    ## Bound weeks whose day stands under plot: each takes 43 px of those 218 px.
  STEPS_AXIS = 6
    ## Bound steps of axis of weeks: each value is 16 px high, and plot 105 px on narrow phone.
  WIDENINGS = [1.0, 2.0, 5.0]
    ## List how many steps of trait one step of that axis can join, so that its values stay round.
  EPSILON_STEP = 1e-9  ## Hold value at step on it, past rounding of floats.
  NAME_ROOT = "curator"  ## Hold role string of root curator, which names no project.
  SOURCES = [
    ("Mellers and others, 2015: Identifying and Cultivating Superforecasters",
      "https://faculty.wharton.upenn.edu/wp-content/uploads/2015/07/2015---superforecasters.pdf"),
    ("Atanasov and Himmelstein, 2023: Talent Spotting in Crowd Prediction",
      "https://gwern.net/doc/statistics/prediction/2023-atanasov.pdf"),
  ]  ## List papers whose measures and figures page takes, by authors, year and title.



#[ Traits ]#

func measure(group: FiguresGroup, trait: Trait): Option[Measure] =
  ## Give measure of trait of group; none where group has no claim for it.
  case trait
  of Trait.Gap: group.gap
  of Trait.Order: group.order
  of Trait.Range: group.coverage
  of Trait.Gain: group.gain


func measure(week: FiguresWeek, trait: Trait): Option[Measure] =
  ## Give measure of trait of week; none where week has no claim for it, and for past share.
  case trait
  of Trait.Gap: week.gap
  of Trait.Order: week.order
  of Trait.Range: week.coverage
  of Trait.Gain: none(Measure)


func shown(voice: Voice, trait: Trait, value: float, decimals: range[0..1] = 0): string =
  ## Write value of trait as its column reads.
  case trait
  of Trait.Gap: voice.pointsShown(100 * value, decimals)
  of Trait.Order: voice.pairsShown(value)
  of Trait.Range: voice.percentShown(value)
  of Trait.Gain: voice.pointsShown(value, decimals)


func unit(trait: Trait, value: float): Message =
  ## Give words beside figure of trait, for its value.
  case trait
  of Trait.Gap: (if value < 0: Message.UnitSure else: Message.UnitCareful)
  of Trait.Order: Message.UnitOrder
  of Trait.Range: Message.UnitRange
  of Trait.Gain: Message.UnitGain


func isNear(goal, low, high: float): bool =
  ## Decide whether band holds goal and reaches `MISS_GOOD` from it at most.
  low <= goal and goal <= high and goal - low <= MISS_GOOD + EPSILON_STEP and
    high - goal <= MISS_GOOD + EPSILON_STEP


func verdict(measure: Measure, trait: Trait): Verdict =
  ## Judge measure by its band against goal of trait; thin measure gives no clear answer.
  ##   Trait that should stand at goal is good where whole band stands near it.
  ##   Trait that should pass goal is good where whole band does.
  let goal = LUT_GOAL_BY_TRAIT[trait]
  if measure.is_thin: Verdict.Unclear
  elif trait in TRAITS_AT:
    if measure.high < goal or goal < measure.low: Verdict.Short
    elif goal.isNear(measure.low, measure.high): Verdict.Good
    else: Verdict.Unclear
  elif goal < measure.low: Verdict.Good
  elif measure.high < goal: Verdict.Short
  else: Verdict.Unclear


func isOutside(dot: Dot): bool = dot.share < dot.low or dot.high < dot.share
  ## Decide whether luck alone leaves dot unexplained.


func verdict(dot: Dot): Verdict =
  ## Judge dot by its bar of luck, as measure by its band.
  if dot.isOutside: Verdict.Short
  elif dot.figure.isNear(dot.low, dot.high): Verdict.Good
  else: Verdict.Unclear



#[ Places ]#

func scale(measures: openArray[Measure]; trait: Trait; widening = 1.0): Scale =
  ## Give axis that holds goal of trait and each band, with ends at whole steps, each widened.
  ##   Ends stand one step apart at least, so place on axis exists where every band is at goal.
  let
    (goal, step) = (LUT_GOAL_BY_TRAIT[trait], widening * LUT_STEP_BY_TRAIT[trait])
    low = floor(measures.mapIt(it.low).foldl(min(a, b), goal) / step + EPSILON_STEP)
    high = ceil(measures.mapIt(it.high).foldl(max(a, b), goal) / step - EPSILON_STEP)
  (low: low * step, high: max(high, low + 1) * step)


func widening(measures: openArray[Measure], trait: Trait): float =
  ## Give least widening of step that leaves axis `STEPS_AXIS` steps at most.
  ##   Widest one always does, since no trait of weeks spans over 200 points.
  for factor in WIDENINGS:
    let scale = measures.scale(trait, factor)
    result = factor
    if (scale.high - scale.low) / (factor * LUT_STEP_BY_TRAIT[trait]) < STEPS_AXIS + 0.5: return


func percent(scale: Scale, value: float): string =
  ## Give place of value on axis, in percent of its box.
  formatFloat(100 * (value - scale.low) / (scale.high - scale.low), ffDecimal, 2) & "%"


func percent(scale: Scale; low, high: float): string =
  ## Give length from low to high on axis, in percent of its box.
  formatFloat(100 * (high - low) / (scale.high - scale.low), ffDecimal, 2) & "%"


func name(voice: Voice, role: string): string =
  ## Name role by last part of its string, which its project takes.
  if role == NAME_ROOT: voice.words(Message.NameRoot) else: role.rsplit('/', 1)[^1]


func between(voice: Voice; trait: Trait; measure: Measure): string =
  ## Say band of measure, for person who points at it.
  voice.bandShown(voice.shown(trait, measure.low, 1), voice.shown(trait, measure.high, 1))



#[ Table of Roles ]#

func strip(voice: Voice; measure: Measure; trait: Trait; scale: Scale): string =
  ## Draw measure on its axis: line at goal, band, and mark; then say verdict and band as text.
  let
    verdict = measure.verdict(trait)
    between = voice.between(trait, measure).escape
  &"""<span class="strip" title="{between}">""" &
    &"""<i class="goal" style="left:{scale.percent(LUT_GOAL_BY_TRAIT[trait])}"></i>""" &
    &"""<i class="band {verdict}" style="left:{scale.percent(measure.low)};""" &
    &"""width:{scale.percent(measure.low, measure.high)}"></i>""" &
    &"""<i class="dot {verdict}" style="left:{scale.percent(measure.value)}"></i></span>""" &
    &"""<span class="heard">{voice.words(LUT_WORDS_BY_VERDICT[verdict]).escape}</span> """ &
    &"""<span class="heard">{between}</span>"""


func label(voice: Voice; head: Message, note = none(Message)): string =
  ## Name column inside cell, where phone stacks cells and hides head of table.
  result = &"""<span class="label">{voice.words(head).escape}"""
  if note.isSome: result.add &"""<small>{voice.words(note.get).escape}</small>"""
  result.add "</span>"


func tableRoles(voice: Voice, page: FiguresPage): string =
  ## Draw table: row for each role, and column for each trait on axis that all rows share.
  let scales = block:
    var by_trait: array[Trait, Scale]
    for trait in Trait:
      by_trait[trait] = page.roles.filterIt(it.measure(trait).isSome)
        .mapIt(it.measure(trait).get).scale(trait)
    by_trait

  # Name each column, with line that says how to read it.
  result = &"""<table><thead><tr><th scope="col">{voice.words(Message.ColumnRole).escape}""" &
    &"""</th><th scope="col">{voice.words(Message.ColumnClaims).escape}</th>"""
  for trait in Trait:
    result.add &"""<th scope="col">{voice.words(LUT_HEAD_BY_TRAIT[trait]).escape}""" &
      &"""<small>{voice.words(LUT_NOTE_BY_TRAIT[trait]).escape}</small></th>"""
  result.add "</tr></thead>\n<tbody>\n"

  # Draw row of each role.
  for group in page.roles:
    result.add &"""<tr><th scope="row" title="{group.name.escape}">""" &
      &"""{voice.name(group.name).escape}</th>""" &
      &"""<td class="count">{voice.label(Message.ColumnClaims)}""" &
      &"""<b>{voice.countShown(group.count)}</b></td>"""
    for trait in Trait:
      result.add "<td>" & voice.label(LUT_HEAD_BY_TRAIT[trait], some(LUT_NOTE_BY_TRAIT[trait]))
      let measure = group.measure(trait)
      if measure.isSome:
        result.add &"""<b>{voice.shown(trait, measure.get.value)}</b>""" &
          voice.strip(measure.get, trait, scales[trait])
      result.add "</td>"
    result.add "</tr>\n"
  result.add "</tbody></table>"



#[ Curves ]#

func scaleHeld(page: FiguresPage): Scale =
  ## Give axis of shares held that holds each dot and bar of every curve, so curves compare.
  let low = (page.roles & page.all).mapIt(it.dots.mapIt(min(it.low, it.share)).foldl(
    min(a, b), SCALE_SAID.low)).foldl(min(a, b), SCALE_SAID.low)
  (low: floor(low / HEIGHT_AXIS + EPSILON_STEP) * HEIGHT_AXIS, high: 1.0)


func curve(voice: Voice; group: FiguresGroup; name: string; held: Scale; step: float): string =
  ## Draw curve of group: line where figures are true, then bar of luck and dot of each figure.
  ##   Step sets lines of axis of figures.
  let label = voice.curveShown(name, group.dots.len, group.dots.countIt(it.isOutside))
  result = &"""<div class="plot" role="img" aria-label="{label.escape}">"""

  # Draw axes: line at each step, and its value outside box.
  for k in countup(int(round(held.low / HEIGHT_AXIS)), int(round(1 / HEIGHT_AXIS))):
    let share = float(k) * HEIGHT_AXIS
    result.add &"""<i class="line" style="bottom:{held.percent(share)}">""" &
      &"""<b>{voice.percentShown(share)}</b></i>"""
  for k in 0..int(round((1 - SCALE_SAID.low) / step)):
    let figure = SCALE_SAID.low + float(k) * step
    result.add &"""<b class="tick" style="left:{SCALE_SAID.percent(figure)}">""" &
      &"""{voice.percentShown(figure)}</b>"""
  let start = 100 - 100 * (SCALE_SAID.low - held.low) / (held.high - held.low)
  result.add """<svg viewBox="0 0 100 100" preserveAspectRatio="none" aria-hidden="true">""" &
    &"""<path d="M0 {start:.2f}L100 0"/></svg>"""

  # Draw bars before dots, so no bar covers dot of its neighbour.
  for dot in group.dots:
    result.add &"""<i class="luck" style="left:{SCALE_SAID.percent(dot.figure)};""" &
      &"""bottom:{held.percent(dot.low)};height:{held.percent(dot.low, dot.high)}"></i>"""
  for dot in group.dots:
    let said = voice.dotShown(dot.figure, dot.share, dot.low, dot.high, dot.count)
    result.add &"""<i class="dot {dot.verdict}" title="{said.escape}" """ &
      &"""style="left:{SCALE_SAID.percent(dot.figure)};bottom:{held.percent(dot.share)};""" &
      &"""--root:{sqrt(float(dot.count)):.1f}"></i>"""
  result.add "</div>"


func curveAll(voice: Voice, page: FiguresPage): string =
  ## Draw curve of all delegates, with names of its axes.
  &"""<div class="curve large"><span class="held">{voice.words(Message.AxisHeld).escape}</span>""" &
    voice.curve(page.all, voice.words(Message.NameAll), page.scaleHeld, 0.1) &
    &"""<span class="said">{voice.words(Message.AxisSaid).escape}</span></div>"""


func curves(voice: Voice, page: FiguresPage): string =
  ## Draw curve of each role, in order of table.
  let held = page.scaleHeld
  for group in page.roles:
    let name = voice.name(group.name)
    result.add &"""<div class="curve"><h3 title="{group.name.escape}">{name.escape}</h3>""" &
      voice.curve(group, name, held, 0.25) & "</div>\n"



func outsideLucky(dots: openArray[Dot]): float = dots.mapIt(it.beyond).sum
  ## Give count of dots that luck alone would put outside their bars, on average.


func outside(voice: Voice, page: FiguresPage): string =
  ## Say how many dots of curves of roles left their bars, beside how many luck takes.
  let dots = page.roles.mapIt(it.dots).concat
  voice.outsideShown(dots.countIt(it.isOutside), dots.len, dots.outsideLucky)



#[ Figures and Weeks ]#

func figuresAll(voice: Voice, page: FiguresPage): string =
  ## Draw figure of each trait over all delegates, with its band and what it reads against.
  for trait in Trait:
    let measure = page.all.measure(trait)
    if measure.isNone: continue
    result.add """<div class="figure">""" &
      &"""<b>{voice.shown(trait, measure.get.value, 1)}</b>""" &
      &"""<div><strong>{voice.words(trait.unit(measure.get.value)).escape}</strong>""" &
      &"""<small>{voice.between(trait, measure.get).escape}</small>""" &
      &"""<p>{voice.words(LUT_MARK_BY_TRAIT[trait]).escape}</p></div></div>""" & "\n"


func weeksMarked(page: FiguresPage): seq[FiguresWeek] =
  ## List weeks that take mark, from first.
  page.weeks[max(0, page.weeks.len - WEEKS_MARKED) .. ^1]


proc weeksRead(voice: Voice, page: FiguresPage): string =
  ## Say how to read weeks, where ranges start after first week, and whether last mark can move.
  let
    weeks = page.weeksMarked
    ranged = weeks.filterIt(it.coverage.isSome).mapIt(it.monday)
    monday = page.last.dayMonday
  voice.weeksShown(
    ranges_first = (if ranged.len == 0 or ranged[0] == weeks[0].monday: "" else: ranged[0]),
    monday_young = (if monday == weeks[^1].monday: "" else: monday),
    claims_last = weeks[^1].count,
    has_earlier = page.weeks.len > weeks.len,
  )


proc week(voice: Voice; marked: openArray[FiguresWeek]; trait: Trait): string =
  ## Draw trait week by week: line at its goal, band and mark of each week, and line between.
  ##   Text gives first and last value, and label of plot gives each one.
  ##   Trait that no week holds draws nothing, as figure of none does.
  if marked.allIt(it.measure(trait).isNone): return
  let
    mondays = marked.mapIt(it.monday)
    points = toSeq(0..marked.high).filterIt(marked[it].measure(trait).isSome)
    measures = marked.filterIt(it.measure(trait).isSome).mapIt(it.measure(trait).get)
    widening = measures.widening(trait)
    step = widening * LUT_STEP_BY_TRAIT[trait]
    scale = measures.scale(trait, widening)
    weeks: Scale = (low: -0.5, high: float(marked.len) - 0.5)
    head = voice.words(LUT_HEAD_BY_TRAIT[trait])
    values = measures.mapIt(voice.shown(trait, it.value))
    series = voice.seriesShown(head, toSeq(0..points.high).mapIt((
      monday: mondays[points[it]], value: values[it],
      verdict: voice.words(LUT_WORDS_BY_VERDICT[measures[it].verdict(trait)]))))
  result = &"""<div class="week"><h3>{head.escape}</h3>""" &
    &"""<div class="plot" role="img" aria-label="{series.escape}">"""

  # Draw axes: line at each step, goal, and day of weeks as far apart as days need.
  for k in int(round(scale.low / step))..int(round(scale.high / step)):
    let value = float(k) * step
    result.add &"""<i class="line" style="bottom:{scale.percent(value)}">""" &
      &"""<b>{voice.shown(trait, value)}</b></i>"""
  result.add &"""<i class="goal" style="bottom:{scale.percent(LUT_GOAL_BY_TRAIT[trait])}"></i>"""
  for i in countup(0, marked.high, (marked.len + DAYS_NAMED - 1) div DAYS_NAMED):
    result.add &"""<b class="tick" style="left:{weeks.percent(float(i))}">""" &
      &"""{voice.dayShown(mondays[i], has_year = false)}</b>"""

  # Draw line between marks, first and last value over it, then band and mark of each week.
  var path = ""
  for i, measure in measures:
    let
      across = 100 * (float(points[i]) - weeks.low) / (weeks.high - weeks.low)
      down = 100 - 100 * (measure.value - scale.low) / (scale.high - scale.low)
    path.add (if i == 0: "M" else: "L") & &"{across:.2f} {down:.2f}"
  result.add """<svg viewBox="0 0 100 100" preserveAspectRatio="none" aria-hidden="true">""" &
    &"""<path d="{path}"/></svg>"""
  for i in [0, measures.high].deduplicate:
    let (left, bottom) = (weeks.percent(float(points[i])), scale.percent(measures[i].high))
    result.add &"""<b class="value" style="left:{left};bottom:{bottom}">{values[i]}</b>"""
  for i, measure in measures:
    let
      left = weeks.percent(float(points[i]))
      said = voice.weekShown(mondays[points[i]], values[i],
        voice.shown(trait, measure.low, 1), voice.shown(trait, measure.high, 1))
    result.add &"""<i class="band {measure.verdict(trait)}" style="left:{left};""" &
      &"""bottom:{scale.percent(measure.low)};""" &
      &"""height:{scale.percent(measure.low, measure.high)}"></i>""" &
      &"""<i class="dot {measure.verdict(trait)}" style="left:{left};""" &
      &"""bottom:{scale.percent(measure.value)}" title="{said.escape}"></i>"""
  result.add "</div></div>\n"



#[ Parts ]#

func pointsDoubted(page: FiguresPage): float =
  ## Give points by which gap would fall, were marks of hits refused as often as second reader did.
  if page.marks.hits == 0: 0.0
  else: 100 * page.all.held * float(page.marks.hits_refused) / float(page.marks.hits)


proc limits(voice: Voice, page: FiguresPage): string =
  ## List what figures cannot show, and papers that measures come from.
  ##   Claims that roll took stand there once one did.
  var items = @[
    (Message.LimitBestHead, voice.words(Message.LimitBest)),
    (Message.LimitMarksHead, voice.marksShown(page.marks.hits_refused, page.marks.hits,
      page.pointsDoubted)),
    (Message.LimitBandHead, voice.bandsShown(CLAIMS_DOT_MIN, CLAIMS_MEASURE_MIN,
      PARTS_MEASURE_MIN)),
    (Message.LimitChangeHead, voice.words(Message.LimitChange)),
    (Message.LimitPeopleHead, voice.words(Message.LimitPeople)),
  ]
  if page.count_rolled > 0:
    items.insert((Message.LimitRolledHead, voice.rolledShown(page.count_rolled,
      page.last_rolled)), 1)
  for (head, text) in items:
    result.add &"""<li><b>{voice.words(head).escape}</b> <span>{text.escape}</span></li>""" & "\n"
  result.add &"""<li><b>{voice.words(Message.HeadSources).escape}</b>"""
  for (name, address) in SOURCES:
    result.add &"""<a href="{address}" lang="en">{name.escape}</a>"""
  result.add "</li>"


proc draw*(part: Part; page: FiguresPage; voice: Voice; commit: string): string =
  ## Draw part of page from its figures, in words of voice; commit names logs that figures read.
  case part
  of Part.Headline: voice.headline(page.all.stated, page.all.held).escape
  of Part.Counts:
    voice.countsShown(page.all.count, page.all.count_ranges, page.roles.len + page.count_small,
      page.first, page.last).escape
  of Part.CurveAll: voice.curveAll(page)
  of Part.FiguresAll: voice.figuresAll(page)
  of Part.Roles: voice.tableRoles(page)
  of Part.Few:
    if page.count_small == 0: ""
    else: voice.fewShown(page.count_small, page.count_claims_small, CLAIMS_MEASURE_MIN).escape
  of Part.Outside: voice.outside(page).escape
  of Part.Curves: voice.curves(page)
  of Part.WeeksRead: (if page.weeks.len == 0: "" else: voice.weeksRead(page).escape)
  of Part.Weeks: TRAITS_WEEK.mapIt(voice.week(page.weeksMarked, it)).join
  of Part.Limits: voice.limits(page)
  of Part.Built: voice.builtShown(commit).escape
