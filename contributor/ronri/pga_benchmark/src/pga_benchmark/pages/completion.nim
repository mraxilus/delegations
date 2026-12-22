## Render Progress page: library map of every table, each box in state library holds at pin.
##   Map is committed SVG, `pages/derivation-map.svg`, laid out by hand after P01, which lays out
##     every table of library. Box of operation names catalogue ids it stands for in `data-ids`.
##     Box of table alone names its constant in `data-table`, as `CAYLEYS_WEDGES_TRANS.base`.
##   State of box is read, never drawn. Table: library builds box from table of its own.
##     Composite: library builds it from other operators. Missing: library lacks it.
##   Route library takes is wrong at pin where its suite skips test of authority route names.
##     Route names that test in `data-wrong`, as `Equation 4.45`.
##     Map draws wrong route red, and its box keeps state.
##   Cost: map marks route wrong by hand, so wrong route left unmarked passes. Mark that
##     outlives skip of library is finding until hand takes mark out, and red stays until then.
##     Mark that stands on no route draws nothing, so it is finding too.
##   Operation has table where `defineOperator` call in `pga/operators.nim` names its symbol.
##     Table alone has one where `pga/cayleys.nim` declares its constant. Library offers
##     operation that catalogue holds at any algebra, as `baseline/static_*.json` records it.
##   SVG fades each box library lacks, so file reads alone on any page. `checkMap` holds fade to
##     state read, and holds each table library builds to some box. So map that lags library is
##     finding. Page writes state on each box, and missing box takes dashed edge.
##   Lines, formulas and builders under them follow P01; states follow pin.
##   Each route groups its lines in `<g class="route">`, with its kind as second class:
##     - none where library takes route (solid);
##     - `tested` where suite of P01 alone builds it and checks it against route library takes
##         (dashed);
##     - `intended` where library intends route into box it lacks (solid, faded);
##     - `faded` where nothing builds it (dashed, faded).
##     Tested route names its test in `data-test`. Page counts routes of each kind.
##   `checkRoutes` holds goal Architect set: every route and box opaque in end, and one solid
##     route into each box. Each line stands in one route, and each route ends on one box. Each
##     box that route reaches takes one solid route. That route is taken where library holds box,
##     and intended where it lacks it. No test reaches box library lacks, and change of P01 holds
##     each test named. Box library lacks takes one intended route where no line reaches it too.
##     That route carries formula of book where library gives none. Cost: operator with no known
##     formula cannot stand on map. Box whose route library takes is wrong at pin also takes one
##     intended route. Cell of dashed box is faded where every route leaving it is faded or
##     intended, and feeds some line.
##   Cost: route is read by geometry, as first and last point of each line on rectangle of cell
##     or box. So line drawn short of its box is finding, and so is box moved without its lines.
##   Cost: suite is read from change of P01 while P01 is proposal. Once library adopts P01, its
##     own suite holds routes, and check reads that suite instead.
##   `checkCrossings` holds lines legible where they cross. Each crossing takes hop along line
##     over. It keeps room from each elbow and end, and from each other crossing. Each line runs
##     along axes, and no two lines run along one another on one axis line. Page counts crossings.
##   Cost: room is fixed by eye, in units of map, so map drawn at other scale needs other room.
##   `checkEquations` holds each route to its equation. Some formula in its group holds `=`, and
##     each label stands in some route. Cost: check reads `=` alone, so reading holds that formula
##     names each operator route takes line from.
##   `checkHeads` holds head of each line to routes that take it, as Architect ruled:
##     - filled where main path holds line alone, as route library takes or intends;
##     - hollow where route of test or route nothing builds holds it alone;
##     - half where two routes share it;
##     - red where route library takes is wrong at pin.
##     Route shares line of other route into its box by id in `data-shares`, so two routes never
##     draw one line twice. Share of route's own line, of line into other box, or of one line
##     twice is finding.
##   Cost: line is one route's alone unless some route shares it. So two routes drawing line from
##     one cell into one box is finding. Reading holds that line ends on same point.
##   `checkNotation` holds each box to notation. Box with name is finding, alone or beside
##     symbols, since library joins symbols of formula in order. Name is run of four or more Latin
##     letters, one above Lengyel's abbreviations, as `att` and `cos`. Name also stands outside
##     closed list of functions of book, as `sinh`.
##   Cost: name of three letters or fewer passes, and so do symbols out of order of formula.
##     Reading holds both, and placeholder test reports order as unheld. Function of book of four
##     letters or more passes only once list holds it.
##
##   Cost: table of operation is read by its symbol, so unary and binary `∙` share one answer.
##     Library builds both from tables.
##   Cost: missing operation names id catalogue does not hold, as `distance`. Library that adds
##     it under other id leaves box missing until box names that id.

{.experimental: "strictFuncs".}

import std/[json, math, options, sequtils, strutils, tables]
from std/unicode import Rune, add, runeLen, runes

import ../[guard, markdown]
import ./shell


type  # Define boxes of map, and operations and library state they stand for.
  StateBox* {.pure.} = enum  ## Define how library at pin builds what box stands for.
    Tabled = "table"  ## Mark box built from table of its own.
    Composed = "composite"  ## Mark box built from other operators, with no table of its own.
    Missing = "missing"  ## Mark box not built at all.
  Box* = object  ## Define one box of map that stands for table or operation.
    ids*: seq[string]
      ## List catalogue ids of operations box stands for; empty on box of table alone.
    table*: string  ## Name constant box stands for, as `CAYLEY_METRIC`; empty on box of operation.
    title*: string  ## Hold text box shows, tags dropped, its lines parted by comma.
    section*: string  ## Name block box stands in, as `Interior products`.
    is_faded*: bool  ## Map draws box faded.
    is_input*: bool  ## Box is input of derivation, which holds no state.
  KindRoute* {.pure.} = enum  ## Define what builds route into box.
    Taken = "route"  ## Mark route library takes.
    Tested = "tested"  ## Mark route suite of P01 alone builds, checked against route library takes.
    Intended = "intended"  ## Mark route library intends into box it lacks; nothing builds it yet.
    Faded = "faded"  ## Mark route nothing builds.
  Head* {.pure.} = enum  ## Define arrow head of line, by routes that take it.
    Filled = "map-arrow"  ## Mark line main path holds alone: route library takes or intends.
    Open = "map-arrow-open"  ## Mark line route of test, or route nothing builds, holds alone.
    Half = "map-arrow-half"  ## Mark line two routes share.
  KindFrame* {.pure.} = enum  ## Define which rectangles of map frames read.
    Box = "box"  ## Mark box, which line may reach.
    Cell = "cell"  ## Mark cell of dashed box, which line may leave.
  Frame* = object  ## Define rectangle of one box or cell of map, where line may end or start.
    title*: string  ## Hold text box shows, as `Box.title` reads it.
    left*, top*, right*, bottom*: float  ## Bound rectangle, in units of map.
    is_faded*: bool  ## Tell whether map draws box faded.
    row*: int  ## Locate line of file where rectangle stands, counted from one.
    id*: string  ## Name box by its id, as `map-box-wedge`; empty on cell.
    box*: string  ## Name id of box cell stands for, as `map-box-wedge`; empty on box.
    name*: string
      ## Name box as walker shows it: first text it holds, or title after its group, `=` dropped.
      ##   Empty on cell.
    section*: string  ## Name block rectangle stands in, as `Interior products`.
    place*: int  ## Locate offset in file where rectangle opens.
  Link* = object  ## Define main line of map: box it leaves, through its cell, and box it reaches.
    box_from*: string  ## Name id of box line leaves, as cell it leaves names it.
    box_into*: string  ## Name id of box line reaches.
    cell*: Option[int]
      ## Locate cell line leaves, by order of cells in file; none where line leaves box.
    place*: int  ## Locate offset in file where line opens.
  Route* = object  ## Define one route into box: what builds it, and end of each of its lines.
    kind*: KindRoute
    test*: string  ## Name test that builds route; empty unless tested.
    wrong*: string
      ## Name test of authority route library takes fails at pin, as `Equation 4.45`; empty
      ##   where none.
    starts*: seq[(float, float)]
      ## Locate first point of each line, where it leaves box or cell.
      ##   Own lines stand first, then each line route shares.
    ends*: seq[(float, float)]  ## Locate last point of each line, where its arrow meets box.
    shares*: seq[string]  ## Name id of each line route shares from other route, as map holds it.
    formulas*: seq[string]  ## Hold text of each formula on line, tags dropped; builder is none.
    row*: int  ## Locate line of file where route opens, counted from one.
  Crossing* = object  ## Define point where two lines of map cross, and room around it.
    point*: (float, float)  ## Locate where lines cross, in units of map.
    has_hop*: bool  ## Tell whether hop runs along line over on point, between both lines in file.
    distance_elbow*: float  ## Measure distance to nearest elbow or end of either line.
    distance_crossing*: Option[float]  ## Measure distance to nearest other crossing; none alone.
    row*: int  ## Locate line of file of line over, which file draws later.
  Path = object  ## Define one path of map outside its legend: line, or hop on crossing.
    place: int  ## Locate offset in file where path opens.
    points: seq[(float, float)]  ## List each point of path, in units of map.
  Segment = ((float, float), (float, float))  ## Define straight piece of line, end to end.
  Operation* = object  ## Define one operation catalogue holds.
    symbol*, alias*: string  ## Name library symbol and named alias; either may be empty.
  Library* = object  ## Define what library at pin builds, as map reads it.
    tables*: seq[string]  ## List table constants `pga/cayleys.nim` declares.
    symbols*: seq[string]  ## List symbols `defineOperator` builds from table.
    served*: seq[string]  ## List table constants some `defineOperator` reads.
    skipped*: seq[string]  ## List tests suite of library skips whole, by name.
    operations*: Table[string, Operation]  ## Map catalogue id to operation, over every algebra.


const  # Name library files map reads, and marks of box in map.
  PATH_CAYLEYS* = "pga/cayleys.nim"  ## Locate library file declaring tables.
  PATH_OPERATORS* = "pga/operators.nim"  ## Locate library file building operators.
  PATH_SUITES* = "tests/suites.nim"  ## Locate suite of library, whose skips mark route wrong.
  MARK_FADED = "<g class=\"faded\">"  ## Group map wraps faded box in.
  MARK_ROUTE = "<g class=\"route"
    ## Find group map wraps lines of one route in; kind follows in class.
  MARK_LEGEND = "<g class=\"legend\">"  ## Find group map wraps samples of its legend in.
  MARK_LINE = "<path class=\"edge"  ## Find line of map, from box it uses to box it reaches.
  MARK_HOP = "<path class=\"hop\""  ## Find hop, which masks line under where line over crosses it.
  MARK_TEXT = "<text"  ## Find text of map, as formula on line or title of box.
  CLASS_LABEL = "lab"  ## Mark text that stands on line: formula, or builder under it.
  CLASS_CODE = "code"  ## Mark text of label that names builder, which is no formula.
  CLASS_TITLE = "title"  ## Mark text that names box, inside its group or after it.
  CLASSES_FRAME = ["input", "base", "fixed", "anti"]
    ## Name first class of rectangle of each kind of box.
  CLASS_CELL = "cell"  ## Name first class of rectangle of cell of dashed box.
  TOLERANCE_POINT = 3.0
    ## Bound distance, in units of map, within which point of line meets rectangle.
    ##   Cell sits 2.5 inside edge of its dashed box, where its lines leave.
    ##   Also bound distance within which hop stands on crossing.
    ##   Also bound length past which two lines on one axis line run along one another.
  ATTRIBUTES = ["data-ids", "data-table"]  ## List attributes naming what box stands for.
  ATTRIBUTE_WRONG = "data-wrong"  ## Name attribute naming test route library takes fails at pin.
  ATTRIBUTE_SHARES = "data-shares"  ## Name attribute listing ids of lines route shares.
  ATTRIBUTE_BOX = "data-box"  ## Name attribute of cell naming id of box it stands for.
  PREFIX_BOX = "map-box-"  ## Open id of each box, so it stands apart from ids of lines.
  ATTRIBUTE_HEAD = "marker-end"  ## Name attribute of line naming its head.
  SUFFIX_FAIL = "-fail"  ## Mark head of line of route wrong at pin, drawn red.
  DISTANCE_ELBOW_MIN = 40.0
    ## Keep crossing this far, in units of map, from each elbow and end of both its lines.
    ##   So hop never reads as part of turn or arrow.
    ##   Distance stands above height of most boxes, 34. Set by eye (intended).
  DISTANCE_CROSSING_MIN = 60.0
    ## Keep crossing this far, in units of map, from each other crossing, so hops stand apart.
    ##   Set by eye (intended).
  LETTERS_NAME_MIN = 4
    ## Count Latin letters in row that make name in box.
    ##   Count stands one above Lengyel's abbreviations, as `att(𝐦)` and `cos φ`.
  NAMES_BOOK = ["cosh", "sinh", "tanh"]
    ## List functions of book that check passes, though name reaches `LETTERS_NAME_MIN`.
  STYLE_WALKER = """
.map rect[data-hops], .map rect[data-box] { cursor: pointer; }
/* Selection dims rest of map; hop stays whole, since it masks line under in colour of page. */
.map.lineage-shown rect:not(.lineage-lit), .map.lineage-shown text:not(.lineage-lit),
.map.lineage-shown :not(marker) > path:not(.lineage-lit):not(.hop) { opacity: .14; }
.map rect.lineage-selected { stroke: var(--status); stroke-width: 4; }
.map rect.lineage-hop { stroke: var(--status) !important; stroke-width: 4 !important; }
.map rect.lineage-target { stroke-width: 6 !important; stroke-dasharray: none !important; }
.map g.lineage-tag { pointer-events: none; }
.map g.lineage-tag rect { fill: var(--surface); stroke-width: 1.5; }
.map g.lineage-tag.lineage-up rect { stroke: var(--reference); }
.map g.lineage-tag.lineage-down rect { stroke: var(--library); }
.map g.lineage-tag text { font: 700 12px var(--mono); fill: var(--ink); }
#walker { position: fixed; z-index: 5; left: 50%; bottom: 8px; transform: translateX(-50%);
  width: 860px; max-width: calc(100% - 16px); box-sizing: border-box; font: 14px var(--sans);
  color: var(--ink); background: var(--surface); border: 1px solid var(--rule-strong);
  border-radius: 12px; box-shadow: 0 2px 12px rgb(0 0 0 / .14); }
#walker[hidden] { display: none; }
#walker button { font: inherit; color: inherit; background: none; border: 0; cursor: pointer; }
#walker .walker-bar { display: grid; grid-template-columns: 48px minmax(0, 1fr) 48px;
  align-items: center; }
#walker .walker-arrow { align-self: stretch; min-height: 56px; font: 700 22px var(--mono);
  color: var(--name); }
#walker .walker-arrow:disabled { color: var(--rule-strong); cursor: default; }
#walker .walker-middle { padding: 8px 4px; min-width: 0; }
#walker .walker-label { display: flex; align-items: center; gap: 6px; min-height: 24px;
  cursor: pointer; }
#walker .walker-hop { font: 700 13px var(--mono); white-space: nowrap; }
#walker .walker-hop.up { color: var(--reference); }
#walker .walker-hop.down { color: var(--library); }
#walker .walker-hop.selected { color: var(--status); }
#walker .walker-grip { margin-left: auto; padding: 0 6px; font-size: 16px; color: var(--name); }
#walker .walker-names { display: flex; overflow-x: auto; }
#walker .walker-names .walker-name { flex: none; }
#walker .walker-name { display: inline-block; margin: 3px 6px 3px 0; padding: 2px 8px;
  color: var(--name); border: 1px solid var(--rule-strong); border-radius: 12px;
  background: var(--surface); }
#walker .walker-block { display: block; margin-top: 4px; font-size: 12px; color: var(--muted); }
#walker .walker-grid { max-height: 50vh; overflow: auto; }
"""
    ## Set look of selection on map and walker, which Progress page alone draws.
    ##   Rules ride with script (`htmlWalker`), so change to their look moves digest of that page
    ##     alone, as `STYLE` of `docket.nim` does.



#[ Reading ]#

func attribute(tag, name: string): string =
  ## Read value of attribute in tag; empty where absent.
  let at = tag.find(" " & name & "=\"")
  if at < 0: return ""
  let
    first = at + name.len + 3
    last = tag.find('"', first)
  if last < 0: "" else: tag[first..<last]


func stripTags(html: string): string =
  ## Drop tags of fragment and collapse its whitespace.
  var
    text = ""
    is_tag = false
  for character in html:
    if character == '<': is_tag = true
    elif character == '>': is_tag = false
    elif not is_tag: text.add character
  text.splitWhitespace.join(" ")


func sections(svg: string): seq[(float, float, string)] =
  ## Read top, bottom and name of each block of map, in order of file.
  var at = svg.find("<rect class=\"block\"")
  while at >= 0:
    let
      close = svg.find('>', at)
      tag = svg[at..close]
      top = parseFloat(attribute(tag, "y"))
      bottom = top + parseFloat(attribute(tag, "height"))
      name_at = svg.find("class=\"blockname\"", close)
      name_first = svg.find('>', name_at) + 1
    result.add (top, bottom, svg[name_first..<svg.find('<', name_first)])
    at = svg.find("<rect class=\"block\"", close)


func section(sections: openArray[(float, float, string)], top: float): string =
  ## Name block whose frame spans top of rectangle; empty where none does.
  for (first, last, name) in sections:
    if top >= first and top <= last: result = name


func boxes*(svg: string): seq[Box] =
  ## Read every box of map that names what it stands for, in order of file.
  ##   Block of box is one whose frame spans top of its rectangle.
  let sections = sections(svg)
  var at = svg.find("<g data-")
  while at >= 0:
    let
      close = svg.find('>', at)
      tag = svg[at..close]
      ending = svg.find("</g>", close)
      inner = svg[close+1..<ending]
      rect_at = inner.find("<rect ")
      rect = inner[rect_at..inner.find('>', rect_at)]
      top = parseFloat(attribute(rect, "y"))
    var box = Box(
      ids: attribute(tag, ATTRIBUTES[0]).splitWhitespace,
      table: attribute(tag, ATTRIBUTES[1]),
      title: inner.split("</text>").mapIt(stripTags(it)).filterIt(it.len > 0).join(", "),
      is_faded: svg[0..<at].strip(leading = false).endsWith(MARK_FADED),
      is_input: attribute(rect, "class") == "input",
    )
    box.section = sections.section(top)
    result.add box
    at = svg.find("<g data-", ending)


func spans(svg: string): seq[(int, int, string)] =
  ## Read each group of map as its opening, its closing and its opening tag, in order of opening.
  var
    groups_open: seq[int]
    at = 0
  while true:
    var first = svg.find("<g", at)
    while first >= 0 and first + 2 < svg.len and svg[first+2] notin {' ', '>'}:
      first = svg.find("<g", first + 2)
    let last = svg.find("</g>", at)
    if last < 0: break
    if first >= 0 and first < last:
      result.add (first, svg.len, svg[first..svg.find('>', first)])
      groups_open.add result.high
      at = first + 2
      continue
    if groups_open.len > 0: result[groups_open.pop()][1] = last
    at = last + 4


func around(spans: openArray[(int, int, string)], at: int): seq[string] =
  ## Read opening tag of each group that holds position, outermost first.
  for (first, last, tag) in spans:
    if first < at and at < last: result.add tag


func points(data: string): seq[(float, float)] =
  ## Read each point of path of straight segments, as `M0 0L0 9`.
  let numbers = data.multiReplace(("M", " "), ("L", " "), (",", " ")).splitWhitespace
  for index in countup(0, numbers.len - 2, 2):
    result.add (parseFloat(numbers[index]), parseFloat(numbers[index+1]))


func row(svg: string, at: int): int =
  ## Read line of file that holds position, counted from one.
  svg[0..<at].count('\n') + 1


func frames*(svg: string, kind: KindFrame = KindFrame.Box): seq[Frame] =
  ## Read rectangle of every box of map outside its legend, or of every cell, in order of file.
  ##   Title of cell is text after its rectangle, since no group of its own holds it.
  ##   Box of table alone, as metric, holds no text; its title follows its group, as `𝖌 =`.
  let (spans, sections) = (spans(svg), sections(svg))
  var at = svg.find("<rect ")
  while at >= 0:
    let
      tag_at = at
      close = svg.find('>', at)
      tag = svg[at..close]
      classes = attribute(tag, "class").splitWhitespace
      groups = spans.around(at)
    at = svg.find("<rect ", close)
    if classes.len == 0: continue
    if kind == KindFrame.Box and classes[0] notin CLASSES_FRAME: continue
    if kind == KindFrame.Cell and classes[0] != CLASS_CELL: continue
    if groups.anyIt(it.startsWith(MARK_LEGEND)): continue
    var frame = Frame(
      left: parseFloat(attribute(tag, "x")),
      top: parseFloat(attribute(tag, "y")),
      is_faded: groups.anyIt("faded" in attribute(it, "class").splitWhitespace),
      row: svg.row(tag_at),
      id: attribute(tag, "id"),
      box: attribute(tag, ATTRIBUTE_BOX),
      place: tag_at,
    )
    frame.section = sections.section(frame.top)
    frame.right = frame.left + parseFloat(attribute(tag, "width"))
    frame.bottom = frame.top + parseFloat(attribute(tag, "height"))
    let holding = spans.filterIt(it[0] < close and close < it[1])
    if kind == KindFrame.Cell:
      let first = svg.find("<text", close)
      frame.title = stripTags(svg[first..<svg.find("</text>", first)])
    elif holding.len > 0:
      let
        group = holding[^1]
        texts = svg[svg.find('>', group[0]) + 1 ..< group[1]].split("</text>").mapIt(
          stripTags(it)).filterIt(it.len > 0)
      frame.title = texts.join(", ")
      if texts.len > 0: frame.name = texts[0]
      else:
        let after = svg.find(MARK_TEXT, group[1])
        if after >= 0 and CLASS_TITLE in attribute(svg[after..svg.find('>', after)], "class"):
          frame.name = stripTags(svg[after..<svg.find("</text>", after)]).strip(
            leading = false, chars = Whitespace + {'='})
    result.add frame


func labels(svg: string): seq[(int, int, seq[string])] =
  ## Read each label of map as its opening, end of its closing tag, and its classes.
  ##   Label left open, with next text or end of map before its closing tag, ends at `-1`.
  var at = svg.find(MARK_TEXT)
  while at >= 0:
    let
      classes = attribute(svg[at..svg.find('>', at)], "class").splitWhitespace
      next = svg.find(MARK_TEXT, at + MARK_TEXT.len)
      closing_tag = svg.find("</text>", at)
      is_open = closing_tag < 0 or (next >= 0 and next < closing_tag)
    if CLASS_LABEL in classes:
      result.add (at, if is_open: -1 else: closing_tag + "</text>".len - 1, classes)
    at = next


func kindRoute(tag: string): KindRoute =
  ## Read kind of route from classes of its opening tag.
  let classes = attribute(tag, "class").splitWhitespace
  if "tested" in classes: KindRoute.Tested
  elif "intended" in classes: KindRoute.Intended
  elif "faded" in classes: KindRoute.Faded
  else: KindRoute.Taken


func place(svg, id: string): Option[int] =
  ## Locate offset where line of map that holds id opens; none where no line holds it.
  let needle = "id=\"" & id & "\""
  var at = svg.find(needle)
  while at >= 0:
    let opening = svg.rfind('<', last = at)
    if svg.continuesWith(MARK_LINE, opening): return some(opening)
    at = svg.find(needle, at + 1)
  none(int)


func routes*(svg: string): seq[Route] =
  ## Read every route of map outside its legend, in order of file.
  let (spans, labels) = (spans(svg), labels(svg))
  for (first, last, tag) in spans:
    if not tag.startsWith(MARK_ROUTE): continue
    if spans.around(first).anyIt(it.startsWith(MARK_LEGEND)): continue
    var route = Route(
      kind: kindRoute(tag),
      test: attribute(tag, "data-test"),
      wrong: attribute(tag, ATTRIBUTE_WRONG),
      row: svg.row(first),
    )
    var at = svg.find(MARK_LINE, first)
    while at >= 0 and at < last:
      let points = points(attribute(svg[at..svg.find('>', at)], "d"))
      route.starts.add points[0]
      route.ends.add points[^1]
      at = svg.find(MARK_LINE, at + 1)
    for id in attribute(tag, ATTRIBUTE_SHARES).splitWhitespace:
      let opening = svg.place(id)
      if opening.isNone: continue
      let points = points(attribute(svg[opening.get..svg.find('>', opening.get)], "d"))
      route.starts.add points[0]
      route.ends.add points[^1]
      route.shares.add id
    for (opening, closing, classes) in labels:
      if closing >= 0 and opening > first and closing < last and CLASS_CODE notin classes:
        route.formulas.add stripTags(svg[opening..closing])
    result.add route


func linesStray*(svg: string): seq[int] =
  ## Read line of file of each line of map that stands in no route and outside legend.
  let spans = spans(svg)
  var at = svg.find(MARK_LINE)
  while at >= 0:
    if not spans.around(at).anyIt(it.startsWith(MARK_ROUTE) or it.startsWith(MARK_LEGEND)):
      result.add svg.row(at)
    at = svg.find(MARK_LINE, at + 1)


func paths(svg, mark: string): seq[Path] =
  ## Read each path of map that opens with mark, outside its legend, in order of file.
  let spans = spans(svg)
  var at = svg.find(mark)
  while at >= 0:
    if not spans.around(at).anyIt(it.startsWith(MARK_LEGEND)):
      result.add Path(place: at, points: points(attribute(svg[at..svg.find('>', at)], "d")))
    at = svg.find(mark, at + 1)


func isOn(point: (float, float), frame: Frame): bool =
  ## Tell whether point lies on rectangle, within tolerance.
  point[0] >= frame.left - TOLERANCE_POINT and point[0] <= frame.right + TOLERANCE_POINT and
      point[1] >= frame.top - TOLERANCE_POINT and point[1] <= frame.bottom + TOLERANCE_POINT


func links*(svg: string): seq[Link] =
  ## Read each main line of map in order of file, as box it leaves and box it reaches.
  ##   Line is main where route library takes or intends draws it or shares it (#1514D2).
  ##   Line whose end stands on no box or cell is skipped; `checkRoutes` names it.
  let (boxes, cells) = (frames(svg), frames(svg, kind = KindFrame.Cell))
  var ends_main: seq[((float, float), (float, float))]
  for route in routes(svg):
    if route.kind notin {KindRoute.Taken, KindRoute.Intended}: continue
    for index, start in route.starts: ends_main.add (start, route.ends[index])
  for path in paths(svg, MARK_LINE):
    let (start, ending) = (path.points[0], path.points[^1])
    if (start, ending) notin ends_main: continue
    let
      into = boxes.filterIt(ending.isOn(it))
      cell = cells.mapIt(start.isOn(it)).find(true)
      leaving = boxes.filterIt(start.isOn(it))
    if into.len != 1 or (cell < 0 and leaving.len != 1): continue
    result.add Link(
      box_from: if cell >= 0: cells[cell].box else: leaving[0].id,
      box_into: into[0].id,
      cell: if cell >= 0: some(cell) else: none(int),
      place: path.place,
    )


func segments(points: openArray[(float, float)]): seq[Segment] =
  ## Read each straight piece of line, in order of its points.
  for index in 1..<points.len: result.add (points[index-1], points[index])


func distance(p, q: (float, float)): float =
  ## Measure distance between points, in units of map.
  hypot(p[0] - q[0], p[1] - q[1])


func centre(hop: Path): (float, float) =
  ## Read middle of hop, where it stands on crossing.
  ((hop.points[0][0] + hop.points[^1][0]) / 2, (hop.points[0][1] + hop.points[^1][1]) / 2)


func meeting(s, t: Segment): Option[(float, float)] =
  ## Find point where vertical segment meets horizontal one inside both, in either order.
  let (vertical, horizontal) = if s[0][0] == s[1][0]: (s, t) else: (t, s)
  if vertical[0][0] != vertical[1][0] or horizontal[0][1] != horizontal[1][1]: return
  let (x, y) = (vertical[0][0], horizontal[0][1])
  if y > min(vertical[0][1], vertical[1][1]) and y < max(vertical[0][1], vertical[1][1]) and
      x > min(horizontal[0][0], horizontal[1][0]) and x < max(horizontal[0][0], horizontal[1][0]):
    result = some((x, y))


func overlap(s, t: Segment): Option[(float, float)] =
  ## Find point where two segments on one axis start to run along one another, past tolerance.

  func stretch(a, b, c, d: float): (float, float) =
    ## Read stretch that ranges `a..b` and `c..d` share, as its low and high end.
    (max(min(a, b), min(c, d)), min(max(a, b), max(c, d)))

  # Find stretch both segments share on axis they both lie on, where one such axis exists.
  if s[0][0] == s[1][0] and t[0][0] == t[1][0] and s[0][0] == t[0][0]:
    let (low, high) = stretch(s[0][1], s[1][1], t[0][1], t[1][1])
    if high - low > TOLERANCE_POINT: result = some((s[0][0], low))
  elif s[0][1] == s[1][1] and t[0][1] == t[1][1] and s[0][1] == t[0][1]:
    let (low, high) = stretch(s[0][0], s[1][0], t[0][0], t[1][0])
    if high - low > TOLERANCE_POINT: result = some((low, s[0][1]))


func crossings*(svg: string): seq[Crossing] =
  ## Read every point where two lines of map cross outside its legend, with its hop and room.
  ##   Line runs along axes. So lines cross where vertical segment of one meets horizontal
  ##     segment of other inside both. Line later in file passes over.
  ##   Hop counts where it runs along segment over, centred on point, between both lines in
  ##     file. There it masks line under, and line over draws whole on it.

  # Find each point where segment of later line crosses segment of earlier one.
  let
    lines = paths(svg, MARK_LINE)
    hops = paths(svg, MARK_HOP)
  for over in 0..<lines.len:
    for under in 0..<over:
      for s in segments(lines[over].points):
        for t in segments(lines[under].points):
          let point = meeting(s, t)
          if point.isNone: continue
          var crossing = Crossing(
            point: point.get,
            distance_elbow: (lines[over].points & lines[under].points).mapIt(
              distance(it, point.get)).min,
            row: svg.row(lines[over].place),
          )
          for hop in hops:
            if hop.points.len < 2: continue
            if hop.place < lines[under].place or hop.place > lines[over].place: continue
            if (hop.points[0][1] == hop.points[^1][1]) != (s[0][1] == s[1][1]): continue
            if distance(hop.centre, crossing.point) <= TOLERANCE_POINT: crossing.has_hop = true
          result.add crossing

  # Measure room from each crossing to nearest other, where another stands.
  for index in 0..<result.len:
    for other in 0..<result.len:
      if other == index: continue
      let room = distance(result[index].point, result[other].point)
      if result[index].distance_crossing.isNone or room < result[index].distance_crossing.get:
        result[index].distance_crossing = some(room)


func toLibrary*(files: Table[string, string], catalogues: openArray[JsonNode]): Library =
  ## Read what library at pin builds, from its source, its suite and catalogue of each algebra.
  ##   Test skips whole where `skip()` opens its body and suite holds test itself. Skip under one
  ##     metric alone is no skip, and nor is test under `when`.

  func literalAt(text: string, at: int): string =
    ## Read string literal opening at `at`, raw where `r` leads it; empty where none opens.
    if at >= text.len: return ""
    if text[at] == 'r' and at + 1 < text.len and text[at+1] == '"':
      let last = text.find('"', at + 2)
      return if last < 0: "" else: text[at+2..<last]
    if text[at] != '"': return ""
    var index = at + 1
    while index < text.len and text[index] != '"':
      if text[index] == '\\' and index + 1 < text.len: inc index
      result.add text[index]
      inc index

  for line in files.getOrDefault(PATH_CAYLEYS).splitLines:
    var name = line.strip
    if name.startsWith("const "): name = name["const ".len .. ^1]
    if not name.startsWith("CAYLEY"): continue
    var last = 0
    while last < name.len and name[last] in {'A'..'Z', '_'}: inc last
    if last < name.len and name[last] == '*': result.tables.add name[0..<last]
  let operators = files.getOrDefault(PATH_OPERATORS)
  var at = operators.find("defineOperator(")
  while at >= 0:
    let next = operators.find("defineOperator(", at + 1)
    if not operators[0..<at].strip(leading = false).endsWith("macro"):
      let
        call = operators[at..<(if next < 0: operators.len else: next)]
        at_symbols = call.find("symbols = ")
        at_cayley = call.find("cayley = ")
      if at_symbols >= 0 and at_cayley >= 0:
        let symbol = literalAt(call, at_symbols + "symbols = ".len)
        if symbol.len > 0 and symbol notin result.symbols: result.symbols.add symbol
        var last = at_cayley + "cayley = ".len
        let first = last
        while last < call.len and call[last] in {'A'..'Z', '_'}: inc last
        if call[first..<last] notin result.served: result.served.add call[first..<last]
    at = next
  for catalogue in catalogues:
    for id, measurand in catalogue{"measurands"}.pairs:
      result.operations[id] = Operation(
        symbol: measurand{"symbol"}.getStr,
        alias: measurand{"alias"}.getStr,
      )
  let suite = files.getOrDefault(PATH_SUITES).splitLines
  for index, line in suite:
    let opening = line.strip
    if not (opening.startsWith("test \"") and opening.endsWith("\":")): continue
    var (next, parent) = (index + 1, index - 1)
    while next < suite.len and suite[next].strip.len == 0: inc next
    if next == suite.len: continue
    let body = suite[next].strip
    if not (body == "skip()" or body.startsWith("skip()  #")): continue
    while parent >= 0 and (suite[parent].strip.len == 0 or suite[parent].strip.startsWith("#") or
        suite[parent].indentation >= line.indentation):
      dec parent
    if parent < 0 or not suite[parent].strip.startsWith("suite"): continue  # `when` holds test
    result.skipped.add opening["test \"".len ..< opening.len - "\":".len]


func spelling*(operation: Operation): string =
  ## Spell operation as library does: symbol where it has one, else alias.
  if operation.symbol.len > 0: operation.symbol else: operation.alias


func state*(box: Box, library: Library): StateBox =
  ## Read state of box: weakest over operations it stands for, or of its table alone.
  ##   Operation catalogue holds by neither symbol nor alias is no operation of library.
  if box.table.len > 0:
    result = if box.table.split('.')[0] in library.tables: StateBox.Tabled else: StateBox.Missing
  else:
    result = StateBox.Tabled
    for id in box.ids:
      let
        operation = library.operations.getOrDefault(id)
        state =
          if operation.spelling.len == 0: StateBox.Missing
          elif operation.symbol in library.symbols: StateBox.Tabled
          else: StateBox.Composed
      result = max(result, state)



#[ Checking ]#

func checkMap*(boxes: openArray[Box], library: Library, path: string): seq[Finding] =
  ## Hold map to library at pin: fade of each box to whether library lacks it, each table to box.
  ##   Table is on map where box names its constant, or where box stands for operation built
  ##     from it. Operation built from table is on map where box stands for its symbol.
  var
    symbols: seq[string]
    tables: seq[string]
  for box in boxes:
    if box.table.len > 0: tables.add box.table.split('.')[0]
    for id in box.ids:
      let symbol = library.operations.getOrDefault(id).symbol
      if symbol.len > 0: symbols.add symbol
    if box.is_input: continue
    let state = box.state(library)
    if box.is_faded != (state == StateBox.Missing):
      result.add Finding(
        path: path,
        message: "Box `" & box.title & "` is drawn " & (if box.is_faded: "faded" else: "solid") &
            ", where library at pin holds it as " & $state & "; redraw it; got `" &
            (if box.table.len > 0: box.table else: box.ids.join(" ")) & "`.",
      )
  for symbol in library.symbols:
    if symbol notin symbols:
      result.add Finding(
        path: path,
        message: "Library builds operation from table, and no box stands for it; got `" &
            symbol & "`.",
      )
  for table in library.tables:
    if table notin tables and table notin library.served:
      result.add Finding(
        path: path,
        message: "Library declares table, and no box or operator names it; got `" & table & "`.",
      )



func isNaming(cell, box: Frame): bool =
  ## Tell whether title of cell names box: same title, left side of its formula, or part of it.
  ##   Spaces drop, since cell sets title tighter. Decoration drops with tags, so two boxes of
  ##     one title fit alike, as origin and horizon do; reading holds which one cell names.
  let
    title_cell = cell.title.replace(" ", "")
    title_box = box.title.replace(" ", "")
  title_cell == title_box or title_box.startsWith(title_cell & "=") or
      title_cell.split(',').allIt(it in title_box.split(','))


func checkIds*(svg, path: string): seq[Finding] =
  ## Hold id of each box, and box each cell names, so selection walks map by id alone.
  ##   Each box holds id of its own under `PREFIX_BOX`, and each cell names box whose title fits.
  let
    boxes = frames(svg)
    cells = frames(svg, kind = KindFrame.Cell)
  var seen: Table[string, Frame]
  for box in boxes:
    if not box.id.startsWith(PREFIX_BOX):
      result.add Finding(
        path: path,
        line: box.row,
        message: "Box holds no id under `" & PREFIX_BOX & "`, so cell cannot name it; add one; " &
            "got `" & box.id & "` for `" & box.title & "`.",
      )
    elif box.id in seen:
      result.add Finding(
        path: path,
        line: box.row,
        message: "Two boxes hold one id, so cell that names it names either; rename one; got `" &
            box.id & "` for `" & box.title & "` and `" & seen[box.id].title & "`.",
      )
    else: seen[box.id] = box
  for cell in cells:
    if cell.box notin seen:
      result.add Finding(
        path: path,
        line: cell.row,
        message: "Cell names no box of map, so its lines reach no lineage; name box by id in `" &
            ATTRIBUTE_BOX & "`; got `" & cell.box & "` for `" & cell.title & "`.",
      )
    elif not cell.isNaming(seen[cell.box]):
      result.add Finding(
        path: path,
        line: cell.row,
        message: "Cell names box whose title it does not hold; name its own box; got `" &
            cell.box & "` for `" & cell.title & "`.",
      )


func checkWrong*(svg: string, library: Library, path: string): seq[Finding] =
  ## Hold mark of each route wrong at pin to test library skips, and each such mark to route.
  for route in routes(svg):
    if route.wrong.len == 0 or route.wrong in library.skipped: continue
    result.add Finding(
      path: path,
      line: route.row,
      message: "Route is marked wrong at pin by test that library holds; drop mark, and draw " &
          "routes as library builds them; got `" & route.wrong & "`.",
    )

  # Name mark that no route carries, since it draws and counts nothing.
  let (spans, mark) = (spans(svg), ATTRIBUTE_WRONG & "=\"")
  var at = svg.find(mark)
  while at >= 0:
    let tag = svg[svg.rfind('<', last = at)..svg.find('>', at)]
    if not tag.startsWith(MARK_ROUTE) and not spans.around(at).anyIt(it.startsWith(MARK_LEGEND)):
      result.add Finding(
        path: path,
        line: svg.row(at),
        message: "Mark wrong at pin stands on no route, so nothing reads it; move it onto route " &
            "library takes, or drop it; got `" & attribute(tag, ATTRIBUTE_WRONG) & "`.",
      )
    at = svg.find(mark, at + mark.len)


func checkRoutes*(svg, suite, path: string): seq[Finding] =
  ## Hold routes of map to goal.
  ##   Each line stands in route, and each route runs into one box.
  ##   Each box that route reaches takes one solid route, taken or intended as library holds box.
  ##   Each test stands in suite, and no test runs into box library lacks.
  ##   Box library lacks takes one intended route where no line reaches it.
  ##   Box whose route is wrong at pin also takes one intended route.
  ##   Only route library takes carries mark.

  # Read boxes and routes once, and hold each line to route.
  let
    frames = frames(svg)
    routes = routes(svg)
  for row in linesStray(svg):
    result.add Finding(
      path: path,
      line: row,
      message: "Line stands in no route; wrap it in `<g class=\"route\">` with its kind; got " &
          "line `" & $row & "`.",
    )

  # Hold each route to one box, and count solid routes of each kind into each box.
  var
    taken = newSeq[int](frames.len)
    wrong = newSeq[int](frames.len)
    intended = newSeq[int](frames.len)
    reached = newSeq[bool](frames.len)
  for route in routes:
    if route.wrong.len > 0 and route.kind != KindRoute.Taken:
      result.add Finding(
        path: path,
        line: route.row,
        message: "Route marked wrong at pin is no route library takes; mark route library " &
            "takes, or drop mark; got `" & route.wrong & "`.",
      )
    var targets: seq[int]
    for point in route.ends:
      let hits = toSeq(0..<frames.len).filterIt(point.isOn(frames[it]))
      if hits.len == 0:
        result.add Finding(
          path: path,
          line: route.row,
          message: "Line of route ends on no box; got `" & $point[0] & " " & $point[1] & "`.",
        )
      for index in hits:
        if index notin targets: targets.add index
    if targets.len > 1:
      result.add Finding(
        path: path,
        line: route.row,
        message: "Route ends on more than one box; part it; got `" &
            targets.mapIt(frames[it].title).join("`, `") & "`.",
      )
    for index in targets:
      reached[index] = true
      if route.kind == KindRoute.Taken: taken[index] += 1
      if route.kind == KindRoute.Taken and route.wrong.len > 0: wrong[index] += 1
      if route.kind == KindRoute.Intended: intended[index] += 1
      if route.kind == KindRoute.Tested and frames[index].is_faded:
        result.add Finding(
          path: path,
          line: route.row,
          message: "Route that test builds ends on box library lacks, whose table no test can " &
              "check; draw route faded; got `" & frames[index].title & "`.",
        )
    if route.kind == KindRoute.Tested and "test \"" & route.test & "\":" notin suite:
      result.add Finding(
        path: path,
        line: route.row,
        message: "Route drawn as one that test builds names no test of suite; add test, or " &
            "draw route faded; got `" & route.test & "`.",
      )

  # Hold each box to one solid route: taken where library holds box, intended where it lacks it.
  #   Box whose route is wrong at pin also takes route it should take, as intended.
  for index, frame in frames:
    let is_wrong = wrong[index] > 0
    if frame.is_faded and taken[index] > 0:
      result.add Finding(
        path: path,
        line: frame.row,
        message: "Box library lacks takes route library takes; draw box opaque, or route " &
            "intended; got `" & frame.title & "`.",
      )
    elif frame.is_faded and intended[index] != 1:
      result.add Finding(
        path: path,
        line: frame.row,
        message: "Box library lacks takes " & $intended[index] & " routes library intends, " &
            "where it takes one; got `" & frame.title & "`.",
      )
    elif is_wrong and intended[index] != 1:
      result.add Finding(
        path: path,
        line: frame.row,
        message: "Box whose route is wrong at pin takes " & $intended[index] & " routes " &
            "library intends, where it takes one; draw route it should take as intended; " &
            "got `" & frame.title & "`.",
      )
    elif not frame.is_faded and not is_wrong and intended[index] > 0:
      result.add Finding(
        path: path,
        line: frame.row,
        message: "Box library holds takes route library intends; route it builds is no longer " &
            "intended, so draw it solid or dashed; got `" & frame.title & "`.",
      )
    elif not frame.is_faded and reached[index] and taken[index] != 1:
      result.add Finding(
        path: path,
        line: frame.row,
        message: "Box takes " & $taken[index] & " routes library takes, where it takes one; " &
            "got `" & frame.title & "`.",
      )

  # Hold each cell to routes leaving it: faded where nothing builds any, and feeding some line.
  for cell in frames(svg, kind = KindFrame.Cell):
    let leaving = routes.filterIt(it.starts.anyIt(it.isOn(cell)))
    if leaving.len == 0:
      result.add Finding(
        path: path,
        line: cell.row,
        message: "Cell feeds no line; drop it, or draw line from it; got `" & cell.title & "`.",
      )
    elif cell.is_faded != leaving.allIt(it.kind in {KindRoute.Intended, KindRoute.Faded}):
      result.add Finding(
        path: path,
        line: cell.row,
        message: "Cell is drawn " & (if cell.is_faded: "faded" else: "opaque") & ", where " &
            "routes leaving it are " & (if cell.is_faded: "not all faded" else: "all faded") &
            "; got `" & cell.title & "`.",
      )


func checkHeads*(svg, path: string): seq[Finding] =
  ## Hold head of each line to routes that take it.
  ##   Hold line two routes take from one cell into one box to one drawing that both share.
  ##   Route shares line of other route into its own box, once.
  let spans = spans(svg)

  # Hold each id route shares to line of other route, once, and gather ids that some route shares.
  var shared: seq[string]
  for (first, last, tag) in spans:
    if not tag.startsWith(MARK_ROUTE) or spans.around(first).anyIt(it.startsWith(MARK_LEGEND)):
      continue
    var seen: seq[string]
    for id in attribute(tag, ATTRIBUTE_SHARES).splitWhitespace:
      if id in seen:
        result.add Finding(
          path: path,
          line: svg.row(first),
          message: "Route shares one line twice; drop second id; got `" & id & "`.",
        )
        continue
      seen.add id
      let opening = svg.place(id)
      if opening.isNone:
        result.add Finding(
          path: path,
          line: svg.row(first),
          message: "Route shares line that map lacks; give line that id, or drop id; got `" & id &
              "`.",
        )
        continue
      if opening.get > first and opening.get < last:
        result.add Finding(
          path: path,
          line: svg.row(first),
          message: "Route shares its own line; drop id; got `" & id & "`.",
        )
        continue
      let owners = spans.around(opening.get).filterIt(it.startsWith(MARK_ROUTE))
      if kindRoute(tag) == KindRoute.Taken and owners.len > 0 and
          kindRoute(owners[^1]) != KindRoute.Taken:
        result.add Finding(
          path: path,
          line: svg.row(first),
          message: "Route library takes shares line that other route draws; draw line in route " &
              "library takes, and share it from other; got `" & id & "`.",
        )
      shared.add id

  # Hold head of each line: filled, hollow or half by routes that hold it, red where wrong.
  for (first, last, tag) in spans:
    if not tag.startsWith(MARK_ROUTE) or spans.around(first).anyIt(it.startsWith(MARK_LEGEND)):
      continue
    let suffix =  # Mark off route library takes is for `checkRoutes` to name.
      if attribute(tag, ATTRIBUTE_WRONG).len > 0 and kindRoute(tag) == KindRoute.Taken:
        SUFFIX_FAIL
      else:
        ""
    var at = svg.find(MARK_LINE, first)
    while at >= 0 and at < last:
      let
        line = svg[at..svg.find('>', at)]
        head =
          if kindRoute(tag) notin {KindRoute.Taken, KindRoute.Intended}: Head.Open
          elif attribute(line, "id") in shared: Head.Half
          else: Head.Filled
        expected = "url(#" & $head & suffix & ")"
      if attribute(line, ATTRIBUTE_HEAD) != expected:
        result.add Finding(
          path: path,
          line: svg.row(at),
          message: "Line takes head that its routes do not give; draw `" & expected & "`; got `" &
              attribute(line, ATTRIBUTE_HEAD) & "`.",
        )
      at = svg.find(MARK_LINE, at + 1)

  # Hold each line route shares to its own box.
  #   Hold each line two routes draw from one cell into one box to one drawing that both share.
  let
    boxes = frames(svg)
    sources = boxes & frames(svg, kind = KindFrame.Cell)
  var drawn: seq[(int, int, int)]  # Hold box, source and route of each line route draws.
  for index, route in routes(svg):
    if route.ends.len == 0: continue
    let targets = toSeq(0..<boxes.len).filterIt(route.ends[0].isOn(boxes[it]))
    if targets.len == 0: continue
    let own = route.starts.len - route.shares.len
    for order, id in route.shares:
      if route.ends[own + order].isOn(boxes[targets[0]]): continue
      result.add Finding(
        path: path,
        line: route.row,
        message: "Route shares line that ends on other box; share line into its own box alone, " &
            "or drop id; got `" & id & "`.",
      )
    for point in route.starts[0..<own]:
      for source in toSeq(0..<sources.len).filterIt(point.isOn(sources[it])):
        if drawn.anyIt(it[0] == targets[0] and it[1] == source and it[2] != index):
          result.add Finding(
            path: path,
            line: route.row,
            message: "Two routes draw line from one cell into one box; draw it once, and share " &
                "it by its id; got `" & sources[source].title & "` into `" &
                boxes[targets[0]].title & "`.",
          )
        drawn.add (targets[0], source, index)


func checkCrossings*(svg, path: string): seq[Finding] =
  ## Hold lines of map legible where they cross.
  ##   Each crossing stands on its hop, with room from each elbow and end.
  ##   Each crossing keeps room from each other crossing too.
  ##   Each hop has two points on crossing.
  ##   No two lines run along one another on one axis line, and each line runs along axes.

  func spell(point: (float, float)): string =
    ## Spell point as finding quotes it.
    "got `" & $point[0] & " " & $point[1] & "`."

  # Hold each crossing to its hop, and to its room.
  let crossings = crossings(svg)
  for crossing in crossings:
    if not crossing.has_hop:
      result.add Finding(
        path: path,
        line: crossing.row,
        message: "Lines cross with no hop; draw hop along line over, after line under and " &
            "before line over in file; " & spell(crossing.point),
      )
    if crossing.distance_elbow < DISTANCE_ELBOW_MIN:
      result.add Finding(
        path: path,
        line: crossing.row,
        message: "Lines cross " & formatFloat(crossing.distance_elbow, ffDecimal, 1) &
            " from elbow or end, under " & formatFloat(DISTANCE_ELBOW_MIN, ffDecimal, 1) &
            "; move crossing along its lines; " & spell(crossing.point),
      )
    if crossing.distance_crossing.isSome and crossing.distance_crossing.get < DISTANCE_CROSSING_MIN:
      result.add Finding(
        path: path,
        line: crossing.row,
        message: "Lines cross " & formatFloat(crossing.distance_crossing.get, ffDecimal, 1) &
            " from other crossing, under " & formatFloat(DISTANCE_CROSSING_MIN, ffDecimal, 1) &
            "; space crossings apart; " & spell(crossing.point),
      )

  # Hold each hop to crossing it masks, along line of two points at least.
  for hop in paths(svg, MARK_HOP):
    if hop.points.len < 2:
      result.add Finding(
        path: path,
        line: svg.row(hop.place),
        message: "Hop holds fewer than two points; draw it along line over; got `" &
            $hop.points.len & "`.",
      )
      continue
    if crossings.anyIt(distance(it.point, hop.centre) <= TOLERANCE_POINT): continue
    result.add Finding(
      path: path,
      line: svg.row(hop.place),
      message: "Hop stands on no crossing; drop it; " & spell(hop.centre),
    )

  # Hold lines apart, as no two lines join.
  let lines = paths(svg, MARK_LINE)
  for later in 0..<lines.len:
    for earlier in 0..<later:
      for s in segments(lines[later].points):
        for t in segments(lines[earlier].points):
          let start = overlap(s, t)
          if start.isNone: continue
          result.add Finding(
            path: path,
            line: svg.row(lines[later].place),
            message: "Two lines run along one another, where no two lines join; part them; " &
                spell(start.get),
          )

  # Hold each line to axes, as every line turns at right angles.
  for line in lines:
    for s in segments(line.points):
      if s[0][0] == s[1][0] or s[0][1] == s[1][1]: continue
      result.add Finding(
        path: path,
        line: svg.row(line.place),
        message: "Line runs off axis; turn it at right angles; " & spell(s[0]),
      )


func checkEquations*(svg, path: string): seq[Finding] =
  ## Hold each route of map to its equation.
  ##   Some formula in its group holds `=`, and no label stands outside every route.

  # Hold each route to formula with `=`; builder under line counts for none.
  for route in routes(svg):
    if route.formulas.anyIt('=' in it): continue
    result.add Finding(
      path: path,
      line: route.row,
      message: "Route carries no equation; write its formula on its line, inside its group; " &
          "got `" & route.formulas.join(" ") & "`.",
    )

  # Hold each label to its closing tag, before next text opens.
  let labels = labels(svg)
  for (opening, closing, classes) in labels:
    if closing >= 0: continue
    let ending = svg.find(MARK_TEXT, opening + MARK_TEXT.len)
    result.add Finding(
      path: path,
      line: svg.row(opening),
      message: "Label never closes; close it with `</text>` before next text; got `" &
          stripTags(svg[opening..<(if ending < 0: svg.len else: ending)]).strip & "`.",
    )

  # Hold each label to some route, so check of route reads it.
  let spans = spans(svg)
  for (opening, closing, classes) in labels:
    if closing < 0: continue  # Named above.
    let tags = spans.around(opening)
    if tags.anyIt(it.startsWith(MARK_ROUTE) or it.startsWith(MARK_LEGEND)): continue
    result.add Finding(
      path: path,
      line: svg.row(opening),
      message: "Formula stands in no route; move it into group of route it labels; got `" &
          stripTags(svg[opening..closing]) & "`.",
    )


func isLetterLatin(r: Rune): bool =
  ## Tell Latin letter, accented one included, from symbol, digit and letter of mathematics.
  let code = int(r)
  code in 0x41..0x5A or code in 0x61..0x7A or (code in 0xC0..0x24F and code notin [0xD7, 0xF7])


func isName(word: string): bool =
  ## Tell run of Latin letters that makes name in box from abbreviation and function of book.
  word.runeLen >= LETTERS_NAME_MIN and word notin NAMES_BOOK


func checkNotation*(svg, path: string): seq[Finding] =
  ## Name box of map that holds name, alone or beside symbols.
  ##   Name is run of `LETTERS_NAME_MIN` Latin letters outside `NAMES_BOOK`.
  ##   Order of symbols is held by reading.

  # Name box whose title holds name, in step with reading of boxes.
  var at = svg.find("<g data-")
  for box in boxes(svg):
    let row = svg.row(at)
    at = svg.find("<g data-", at + 1)
    var word = ""
    for r in box.title.runes:
      if r.isLetterLatin:
        word.add r
        continue
      if word.isName: break
      word = ""
    if not word.isName: continue
    result.add Finding(
      path: path,
      line: row,
      message: "Box holds name; write symbols of its formula in order, as library joins " &
          "them; got `" & box.title & "`.",
    )


func countRoutes*(svg: string): array[KindRoute, int] =
  ## Count routes of map by what builds them.
  for route in routes(svg): result[route.kind] += 1



#[ Rendering ]#

func svgStated*(svg: string, library: Library): string =
  ## Copy map with state of each box written on its group, as `data-state="missing"`.
  var at = 0
  while true:
    let next = svg.find("<g data-", at)
    if next < 0:
      result.add svg[at .. ^1]
      break
    let
      close = svg.find('>', next)
      boxes = boxes(svg[next .. svg.find("</g>", close) + "</g>".len - 1])
      state = if boxes.len > 0: $boxes[0].state(library) else: ""
    result.add svg[at..<close] & " data-state=\"" & state & "\">"
    at = close + 1


func chipState(state: StateBox): string =
  ## Render state of box as chip.
  case state
  of StateBox.Tabled: chip("table", "pass")
  of StateBox.Composed: chip("from other operators", "status")
  of StateBox.Missing: chip("not in library", "")


func htmlWalker*(script: string): string =
  ## Render selection on map: its style, then its script, compiled from `walker.nim`.
  "<style>" & STYLE_WALKER & "</style><script>" & script & "</script>"


func bodyCompletion*(
  svg: string, library: Library, pin, url_derivation: string, script = ""
): string =
  ## Render Progress page body: header, counts by state, map, then every box with its state.
  ##   `url_derivation` is where P01 is published; P01 stands unlinked where empty.
  ##   `script` selects on map, compiled from `walker.nim`; empty leaves page without.
  let
    derivation =
      if url_derivation.len > 0: "<a href=\"" & escapeHtml(url_derivation) & "\">P01</a>"
      else: "P01"
    boxes = boxes(svg).filterIt(not it.is_input)
    states = boxes.mapIt(it.state(library))
    count_tabled = states.countIt(it == StateBox.Tabled)
    count_composed = states.countIt(it == StateBox.Composed)
    count_missing = states.countIt(it == StateBox.Missing)
    count_wrong = routes(svg).countIt(it.wrong.len > 0 and it.wrong in library.skipped)
    counts_route = countRoutes(svg)
  result = "<div class=\"page\"><header><h1>Progress</h1><p class=\"meta\">pga " &
      code(pin[0..<min(7, pin.len)]) & " · state of each box read from library at pin" &
      "</p><p>The map derives every Cayley table of the library from two inputs, the metric " &
      "and the orientation of 𝟙, as " & derivation & " lays them out. Each box takes the " &
      "state that the library holds at the pin, so the map fills in as the library grows. " &
      "Proposals count only the tables that the library builds.</p></header>"
  result.add "<section class=\"block\"><h2>Completion at pin</h2><dl class=\"facts\"><div><dt>" &
      $count_tabled & "/" & $boxes.len & "</dt><dd>boxes the library builds from a table of " &
      "their own</dd></div><div><dt>" & $count_composed & "</dt><dd>boxes it builds from other " &
      "operators</dd></div><div><dt>" & $count_missing & "</dt><dd>boxes not in the " &
      "library</dd></div><div><dt>" & $counts_route[KindRoute.Taken] & "</dt><dd>routes the " &
      "library takes</dd></div><div><dt>" & $count_wrong & "</dt><dd>routes wrong at pin" &
      "</dd></div><div><dt>" & $counts_route[KindRoute.Tested] & "</dt><dd>" &
      "routes a test builds</dd></div><div><dt>" & $counts_route[KindRoute.Intended] &
      "</dt><dd>routes the library intends</dd></div><div><dt>" &
      $counts_route[KindRoute.Faded] & "</dt><dd>routes nothing builds</dd></div><div><dt>" &
      $crossings(svg).len & "</dt><dd>places where lines cross</dd></div></dl></section>"
  result.add "<section class=\"block\"><h2>Library map</h2><figure class=\"figure\"><div " &
      "class=\"figure-art\">" & svgStated(svg, library) & "</div><figcaption>Thirteen blocks " &
      "follow the order of the code, and the conformal properties stand apart from the " &
      "properties. Each box holds the notation of its operator, as Lengyel writes it. Where the " &
      "book writes a formula alone, the box holds the symbols of the formula, joined in order, " &
      "as the library makes a symbol. A box of homogeneous scalars holds one function under " &
      "the geometric product and under the antiproduct, and its line carries the first form. " &
      "Green boxes are the two inputs, grey boxes are basis and " &
      "projective elements, and purple anti tables stand under their blue tables. A dashed box " &
      "brings in the boxes of one other block, one cell for each box, above the boxes that it " &
      "feeds, and each block builds downward. Each box takes its own line from each box that " &
      "its formula uses, so no two lines join or fork. Two routes that take one line draw it " &
      "once. Each line " &
      "carries its formula, with the function that builds its table under it where it builds " &
      "one, as " & derivation & " names it. A solid line is the route that the library " &
      "takes. A dashed line is a route that a test alone builds, and checks equal to the " &
      "table of the solid line. A faded box is not in the library, and its solid faded line " &
      "is the route that the library intends. Where the library gives no formula, the line " &
      "takes the formula of the book. A dashed faded line is a route that nothing builds. A " &
      "filled head ends a line that the main path takes alone, as the route that the library " &
      "takes or intends. A hollow head ends a line of a route that a test builds or that " &
      "nothing builds. A half head ends a line that two routes share. A red line is a " &
      "route that the library takes wrongly at the pin, because the suite of the library " &
      "skips its test. Its box takes the route that the library intends too. " &
      "The goal is a map with nothing faded or red, and one solid route into each box. " &
      "Brown text holds in RGA alone, and blue text in CGA alone. Tap a box to light each " &
      "box that it needs and each box that needs it, by the main routes, with the hops " &
      "between them.</figcaption></figure>" &
      "</section>"
  result.add "<section class=\"block\"><h2>Every box</h2><div class=\"table\"><table " &
      "class=\"boxes\"><tr><th>Block</th><th>Box</th><th>Library</th><th>State</th></tr>"
  for index, box in boxes:
    var spelled: seq[string]
    if box.table.len > 0: spelled.add code(box.table)
    for id in box.ids:
      let operation = library.operations.getOrDefault(id)
      if operation.spelling.len > 0: spelled.add code(operation.spelling)
    result.add "<tr><td>" & escapeHtml(box.section) & "</td><td>" & escapeHtml(box.title) &
        "</td><td>" & (if spelled.len > 0: spelled.join(" ")
        else: "<span class=\"none\">none</span>") & "</td><td>" & chipState(states[index]) &
        "</td></tr>"
  result.add "</table></div></section></div>"
  if script.len > 0: result.add htmlWalker(script)
