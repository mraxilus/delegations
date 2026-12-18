## Lay out undecided proposals in layers, then draw overview of all and neighbourhood of one.
##   Layer of proposal is length of its longest path of undecided bases, so first layer is 0.
##     Architect ruled so on #1481. Layer can merge once each layer before it has, and layers stand
##     as columns, left to right. Row orders proposals of one layer by number.
##   Link joins base to proposal that builds on it. Link that longer chain implies is left out,
##     as P03 on P04, so figure draws each order once.
##   Overview, on Proposals page, draws no link at rest. Selected proposal draws its chain: each
##     link on path through it, up and down. Its own links, which touch it, are solid, and rest
##     dashed. Architect ruled so on #1481. Proposal is selected where its `pick-` box is checked
##     (`listing.nim`). It marks what it needs and what it blocks, and fades every other card.
##     One rule set per proposal does it, so interaction stays CSS, as page's picks are.
##   Each piece of link names its link in `data-link`, base first. So `drive` tells two links that
##     run along one line apart (`render.nim`).
##   Proposal page draws neighbourhood: bases and dependents one link away, each in column of its
##     layer. Proposals farther fold into chip beside one they pass through. So figure keeps about
##     one size on each page.
##   Figure holds two layouts, as Architect ruled on #1452. Above 860 px, layers are columns whose
##     width follows page. At 860 px and below, layers are bands, top to bottom, as Progress page
##     runs. Links there run down lanes beside cards. Shell's `@media` shows one layout.
##   Each position is `calc()` over card and gap of `shell.html`, in both layouts. So shell alone
##     sizes cards, and makes them taller where their chips wrap.
##
##   Cost: page carries each figure twice, one layout hidden.
##   Cost: card has fixed height and hides what passes it. `drive` reads each card at narrowest
##     width of each band of shell, and fails where one clips (`render.nim`).
##   Cost: chip past `COUNT_NAMED` proposals lists codes alone; past about ten, codes pass card.
##   Link leaves card 9 px over its middle, and enters 7 px under it. Links into one card stand
##     12 px apart, ordered so none cross (intended; suite holds one case). So no two links of one
##     row read as one line (#1481).
##     Cost: past three links into one card, top entry nears height where card left of it leaves.
##   Cost: link that skips layer runs in gap under row it ends at, so it crosses no card. It runs
##     6 px from cards on either side. Two that skip into cards of one row share that height, and
##     `drive` fails where they meet.
##   Cost: buses in one gap stand 6 px apart, so past five, at 1127 px and below, outer ones reach
##     cards.
##   Bands draw own links of selection at left. Each other link of its chain stands on side by
##     its hops from selection: odd at left, even at right. So links of neighbouring hops part,
##     as Architect ruled on #1481. Hops count links kept, shortest path first.
##     Cost: bands draw each link twice, once on each side its selections need.
##   Bands give each base its own lane on each side, apart from each base one selection shows
##     beside it. Lanes stand 8 px apart, nearest 20 px from cards, so arrowhead has room to turn
##     in. Gutter of 40 px on each side holds three lanes.
##     Cost: past three, bases share outer lane, and `drive` fails where their links meet.
##     Cost: gutters take 80 px of width from cards, at 860 px and below.
##   Cost: card names proposal by directory, as `Basis set forms`; whole title reads on hover.

{.experimental: "strictFuncs".}

import std/[algorithm, sequtils, sets, strutils, tables]

import ../[markdown, proposals]
import ./shell


type  # Define layers of undecided proposals, and parts of figure drawn from them.
  Layers* = object  ## Define undecided proposals laid out in layers, with links between them.
    proposals*: seq[Proposal]  ## Hold undecided proposals, in number order.
    layers*: seq[int]  ## Hold layer of each proposal, from zero.
    rows*: seq[int]  ## Hold row of each proposal within its layer, from zero.
    links*: seq[(int, int)]  ## Hold each link as index of base, then of proposal building on it.
    is_under*: seq[seq[bool]]  ## Tell, at `[a][b]`, whether `b` builds on `a` through any chain.
  Place = object  ## Define where one box of figure stands.
    column: int  ## Hold column of box, i.e. its layer less first layer figure shows.
    row: int  ## Hold row of box within its column.
  Level = object  ## Define height in columns: middle of row or gap under it, then px off it.
    key: int  ## Order height: `2 * row + 1` for middle of row, `2 * row + 2` for gap under it.
    offset: int  ## Hold px off it, under half card, so `(key, offset)` orders heights.
  Arrow {.pure.} = enum  ## Define which end of horizontal piece of link carries arrowhead.
    None, Right, Left
  Side {.pure.} = enum  ## Define side of bands link runs down.
    Left, Right
  Box = object  ## Define one box of neighbourhood: proposal, or chip of proposals farther.
    members: seq[int]  ## Hold proposal of box, or each one chip folds, as index into layers.
    is_chip: bool  ## Tell whether box folds proposals farther than one link.
    layer: int  ## Hold layer box stands in.
    neighbour: int  ## Hold box chip stands beside, as index into boxes; -1 for proposal.
  Stack = object  ## Define height in bands: px of heads and gaps above, plus cards above.
    px: int  ## Hold px of heads and gaps between bands above.
    cards: int  ## Hold count of cards above, each one `--step-y` of `shell.html`.


const  # Size heads of bands, in px; cards and gaps between them take theirs from `shell.html`.
  HEIGHT_HEAD = 36  ## Set height of head of band, rule included.
  GAP_BAND = 12  ## Set gap after last card of band, on top of `--gap-y`.
  GUTTER = 40  ## Set px between each side of bands and cards, as `.layers-bands > .node` does.
  LANE_INNER = 20  ## Set px from cards to nearest lane of bands, so arrowhead has room to turn in.
  SPACING_LANE = 8  ## Set px between lanes on one side of bands.
  COUNT_LANES = 3  ## Set count of lanes each gutter holds, inside figure.
  SPACING_BUS = 6  ## Set px between buses that share one gap between columns.
  EXIT_ABOVE = 9  ## Set px over middle of card where links out leave, in columns.
  ENTRY_BELOW = 7  ## Set px under middle of card around which links in arrive, in columns.
  SPACING_ENTRY = 12  ## Set px between links into one card, in columns; even, so halves stay whole.
  ENTRY_HIGH = 16  ## Set px below top of card where first link in arrives, in bands.
  SPACING_ENTRY_BAND = 9  ## Set px between links into one card, in bands.
  EXIT_LOW = 16  ## Set px above bottom of card where link out leaves, in bands.
  COUNT_NAMED = 2  ## Set most proposals chip names in words; past it, chip lists codes alone.


# Validate lanes of bands stand inside their gutter.
static:
  doAssert LANE_INNER + SPACING_LANE * (COUNT_LANES - 1) < GUTTER,
    "Outer lane should stand inside gutter; got `" & $(LANE_INNER + SPACING_LANE *
        (COUNT_LANES - 1)) & " px` for gutter of `" & $GUTTER & " px`."


func citeLinked*(proposal: Proposal, urls: Table[string, string]): string =
  ## Cite proposal, linked to its page where published.
  let url = urls.getOrDefault(proposal.name)
  if url.len == 0: escapeHtml(proposal.citation)
  else: "<a href=\"" & escapeHtml(url) & "\">" & escapeHtml(proposal.citation) & "</a>"


func idPick*(proposal: Proposal): string =
  ## Name checkbox that selects proposal for reading, as `pick-cayley-derivation`.
  "pick-" & proposal.name


func nameShort*(proposal: Proposal): string =
  ## Name proposal in words of its directory, as `Basis set forms`.
  result = proposal.name.replace('-', ' ')
  if result.len > 0: result[0] = result[0].toUpperAscii


func initLayers*(proposals: openArray[Proposal]): Layers =
  ## Lay out undecided proposals in layers, and keep each link no longer chain implies.

  # Read undecided proposals and links between them, in number order.
  result.proposals = proposals.filterIt(not it.isFrozen)
  result.proposals.sort(proc (a, b: Proposal): int = cmp(a.number, b.number))
  let count = result.proposals.len
  var bases = newSeq[seq[int]](count)
  for index, proposal in result.proposals:
    for at, other in result.proposals:
      if other.name in proposal.builds_on: bases[index].add at

  # Close links over chains, so `is_under` answers reach in one read.
  result.is_under = newSeqWith(count, newSeq[bool](count))
  for index in 0..<count:
    for base in bases[index]: result.is_under[base][index] = true
  for middle in 0..<count:
    for a in 0..<count:
      if not result.is_under[a][middle]: continue
      for b in 0..<count:
        if result.is_under[middle][b]: result.is_under[a][b] = true

  # Place each proposal one layer past deepest base; n passes settle any graph without cycles.
  result.layers = newSeq[int](count)
  for _ in 0..<count:
    for index in 0..<count:
      for base in bases[index]:
        result.layers[index] = max(result.layers[index], result.layers[base] + 1)
  result.rows = newSeq[int](count)
  var filled: CountTable[int]
  for index in 0..<count:
    result.rows[index] = filled.getOrDefault(result.layers[index])
    filled.inc result.layers[index]

  # Keep link unless another base of same proposal stands over its base.
  for index in 0..<count:
    for base in bases[index]:
      if bases[index].anyIt(it != base and result.is_under[base][it]): continue
      result.links.add (base, index)


func isRelated(layers: Layers; a, b: int): bool =
  ## Tell whether one of `a` and `b` builds on other, through any chain, or they are one.
  a == b or layers.is_under[a][b] or layers.is_under[b][a]



#[ Link Pieces ]#

func xLeft(column: int): string =
  ## Place left edge of column, as `calc()` term over `--step-x`.
  $column & " * var(--step-x)"


func xRight(column: int): string =
  ## Place right edge of column.
  xLeft(column) & " + var(--card-w)"


func xGap(column, offset: int): string =
  ## Place bus in gap after column, `offset` px off its middle.
  xRight(column) & " + var(--gap-x) / 2 + " & $offset & "px"


func levelCentre(row, offset: int): Level = Level(key: 2 * row + 1, offset: offset)
  ## Place height `offset` px under middle of row.
func levelUnder(row: int): Level = Level(key: 2 * row + 2)
  ## Place middle of gap under row, where link that skips layer runs.


func yLevel(level: Level): string =
  ## Place height in columns, as `calc()` term over `--step-y`.
  result = "var(--head-h) + " & $((level.key - 1) div 2) & " * var(--step-y) + var(--card-h)" &
      (if level.key mod 2 == 1: " / 2" else: " + var(--gap-y) / 2")
  if level.offset != 0:
    result.add (if level.offset < 0: " - " else: " + ") & $abs(level.offset) & "px"


func yBand(stack: Stack): string =
  ## Place height in bands, as `calc()` term over `--step-y`.
  $stack.px & "px + " & $stack.cards & " * var(--step-y)"


func htmlHorizontal(x_from, x_to, y: string; arrow: Arrow; attributes: string): string =
  ## Draw horizontal piece of link from `x_from` to `x_to`, left to right, at height `y`.
  let ending = case arrow
    of Arrow.None: ""
    of Arrow.Right: " arrow-right"
    of Arrow.Left: " arrow-left"
  "<i class=\"segment h" & ending & "\"" & attributes & " style=\"left: calc(" & x_from &
      "); width: calc((" & x_to & ") - (" & x_from & ")); top: calc(" & y & ")\"></i>"


func htmlVertical(x, y_from, y_to: string; attributes: string): string =
  ## Draw vertical piece of link at `x`, from `y_from` down to `y_to`.
  "<i class=\"segment v\"" & attributes & " style=\"left: calc(" & x & "); top: calc(" & y_from &
      "); height: calc((" & y_to & ") - (" & y_from & "))\"></i>"


func htmlVerticalBetween(x: string; a, b: Level; attributes: string): string =
  ## Draw vertical piece of link at `x` between two heights of columns, higher one first.
  let (high, low) = if (a.key, a.offset) <= (b.key, b.offset): (a, b) else: (b, a)
  htmlVertical(x, yLevel(high), yLevel(low), attributes)


func htmlLinkColumns(
  base, built: Place; offset_from, offset_into, offset_entry: int; attributes: string
): string =
  ## Draw link from right of `base` to left of `built`, through buses in gaps between columns.
  ##   Link leaves `EXIT_ABOVE` px over middle of `base`.
  ##   Link enters `offset_entry` px under middle of `built`, with its own arrowhead.
  ##   Link that skips column turns into gap under row of `built`, so it crosses no card.
  let
    bus = xGap(base.column, offset_from)
    (exit, entry) = (levelCentre(base.row, -EXIT_ABOVE), levelCentre(built.row, offset_entry))
  result = htmlHorizontal(xRight(base.column), bus, yLevel(exit), Arrow.None, attributes)
  if built.column == base.column + 1:
    return result & htmlVerticalBetween(bus, exit, entry, attributes) &
        htmlHorizontal(bus, xLeft(built.column), yLevel(entry), Arrow.Right, attributes)
  let (under, into) = (levelUnder(built.row), xGap(built.column - 1, offset_into))
  result.add htmlVerticalBetween(bus, exit, under, attributes)
  result.add htmlHorizontal(bus, into, yLevel(under), Arrow.None, attributes)
  result.add htmlVerticalBetween(into, under, entry, attributes)
  result.add htmlHorizontal(into, xLeft(built.column), yLevel(entry), Arrow.Right, attributes)


func htmlLinkBand(
  top_base, top_built: Stack; side: Side; lane, rank: int; attributes: string
): string =
  ## Draw link down lane `lane` on `side` of bands: out low from base, in high to one built.
  ##   Link of rank `rank` among links into one card on its side enters `SPACING_ENTRY_BAND` px
  ##     under one before it. Each enters with its own arrowhead.
  ##   Lane nearest card ranks first, so no two links into one card cross.
  let
    reach = $(GUTTER - LANE_INNER - SPACING_LANE * lane) & "px"  # Lane, from edge of figure.
    (low, high, arrow) = case side
      of Side.Left: (reach, $GUTTER & "px", Arrow.Right)
      of Side.Right: ("100% - " & $GUTTER & "px", "100% - " & reach, Arrow.Left)
    x = if side == Side.Left: low else: high
    y_out = yBand(top_base) & " + var(--card-h) - " & $EXIT_LOW & "px"
    y_in = yBand(top_built) & " + " & $(ENTRY_HIGH + SPACING_ENTRY_BAND * rank) & "px"
  htmlHorizontal(low, high, y_out, Arrow.None, attributes) &
      htmlVertical(x, y_out, y_in, attributes) &
      htmlHorizontal(low, high, y_in, arrow, attributes)


func offsetsBus(places: openArray[Place], links: openArray[(int, int)]): seq[(int, int)] =
  ## Place buses apart in each gap: bus out of each base, and bus in for each link that skips.
  ##   Owner of bus is box link leaves, or link that skips column, so no two links share bus in.
  var owners: Table[int, seq[(int, int)]]  # Gap after column, to owners as (row, box or link).
  for at, (base, built) in links:
    owners.mgetOrPut(places[base].column, @[]).add (places[base].row, base)
    if places[built].column > places[base].column + 1:
      owners.mgetOrPut(places[built].column - 1, @[]).add (places[built].row, -1 - at)
  for gap, list in owners.mpairs: list = list.deduplicate.sorted

  func offset(owners: Table[int, seq[(int, int)]]; gap: int; owner: (int, int)): int =
    ## Place owner's bus by its order in gap, so buses centre on middle of gap.
    let list = owners[gap]
    SPACING_BUS * (2 * list.find(owner) - (list.len - 1)) div 2

  for at, (base, built) in links:
    let
      from_offset = offset(owners, places[base].column, (places[base].row, base))
      into_offset =
        if places[built].column > places[base].column + 1:
          offset(owners, places[built].column - 1, (places[built].row, -1 - at))
        else: 0
    result.add (from_offset, into_offset)


func ranksEntry(keys: openArray[(int, int)]; links: openArray[(int, int)]): seq[(int, int)] =
  ## Rank each link among links into its box, top first, by its key; give (rank, count).
  result = newSeq[(int, int)](links.len)
  var into: Table[int, seq[int]]  # Box built, to links into it.
  for at, (_, built) in links: into.mgetOrPut(built, @[]).add at
  for list in into.values:
    for rank, at in list.mapIt((keys[it], it)).sorted.mapIt(it[1]):
      result[at] = (rank, list.len)


func offsetsEntry(
  places: openArray[Place]; links: openArray[(int, int)]; offsets: openArray[(int, int)]
): seq[int] =
  ## Place each link's entry into its box, `SPACING_ENTRY` px apart around `ENTRY_BELOW`.
  ##   Links from above enter first, bus nearest card highest.
  ##   Links from below enter after them, bus nearest card lowest.
  ##   So no two links into card cross (intended; suite holds one case).
  ##   Link that skips column arrives from gap under row of card, so from below.
  var keys: seq[(int, int)]  # Link, to side it arrives from, then order of its bus in gap.
  for at, (base, built) in links:
    let is_skipping = places[built].column > places[base].column + 1
    if is_skipping: keys.add (1, offsets[at][1])
    elif places[base].row <= places[built].row: keys.add (0, -offsets[at][0])
    else: keys.add (1, offsets[at][0])
  ranksEntry(keys, links).mapIt(ENTRY_BELOW + SPACING_ENTRY * (2 * it[0] - (it[1] - 1)) div 2)


func lanesBands(
  tops: openArray[Stack]; links: openArray[(int, int)]; shown: openArray[seq[int]]
): seq[int] =
  ## Give each link lane of its base on one side of bands, apart from each base shown beside it.
  ##   `shown` lists, for each selection, links it draws on this side, as index into `links`.
  ##   Two bases meet where one selection draws links of both, and their runs down side overlap.
  ##     Run of base spans from its exit to lowest entry among links drawn.
  ##   Base takes lowest lane no base it meets holds, bottom to top, up to `COUNT_LANES`.
  ##     So run that starts later stands nearer cards.
  ##     Run nested in another crosses none (intended; no read checks crossings).
  var meeting: HashSet[(int, int)]  # Pairs of bases, lower index first, that meet.
  for drawn in shown:
    var runs: Table[int, (int, int)]  # Base, to keys of its exit and its lowest entry.
    for at in drawn:
      let
        (base, built) = links[at]
        run = runs.getOrDefault(base, (3 * tops[base].cards + 2, 0))
      runs[base] = (run[0], max(run[1], 3 * tops[built].cards + 1))
    for a, run_a in runs:
      for b, run_b in runs:
        if a < b and run_a[0] < run_b[1] and run_b[0] < run_a[1]: meeting.incl (a, b)
  var lane_of: Table[int, int]
  for base in links.mapIt((tops[it[0]].cards, it[0])).deduplicate.sorted(
    SortOrder.Descending
  ).mapIt(it[1]):
    var lane = 0
    while lane < COUNT_LANES - 1 and toSeq(lane_of.pairs).anyIt(it[1] == lane and
        (min(base, it[0]), max(base, it[0])) in meeting): inc lane
    lane_of[base] = lane
  links.mapIt(lane_of[it[0]])


func hopsLinks(count: int; links: openArray[(int, int)]): seq[seq[int]] =
  ## Count least links from each proposal down to each other, at `[a][b]`; `count` where none.
  ##   `count` passes any path, since path visits each proposal once.
  result = newSeqWith(count, newSeqWith(count, count))
  for index in 0..<count: result[index][index] = 0
  for (base, built) in links: result[base][built] = 1
  for middle in 0..<count:
    for a in 0..<count:
      for b in 0..<count:
        result[a][b] = min(result[a][b], result[a][middle] + result[middle][b])



#[ Cards And Heads ]#

func htmlChips(proposals: openArray[Proposal], proposal: Proposal): string =
  ## Render what proposal needs and how many it blocks if rejected, as chips.
  let
    needs = proposals.filterIt(it.name in proposal.builds_on and not it.isImplemented)
    count_blocks = dependents(proposals, proposal).len
  if needs.len > 0: result.add chip("needs " & needs.mapIt(it.citation).join(", "), "")
  if count_blocks > 0: result.add chip("blocks " & $count_blocks, "status")
  elif needs.len == 0: result.add chip("blocks none", "")


func htmlName(proposal: Proposal; cited: string): string =
  ## Render citation and short name of proposal, as first line of card.
  "<span class=\"name\"><b>" & cited & "</b> " & escapeHtml(nameShort(proposal)) & "</span>"


func title(proposal: Proposal): string =
  ## Give citation and whole title of proposal, as hover over card reads it.
  escapeHtml(proposal.citation & ": " & proposal.title.replace("`", ""))


func wordsLayer(is_this, has_base, has_built, has_chip: bool): string =
  ## Name what column of neighbourhood holds, after its layer.
  if is_this: "this proposal"
  elif has_base: "builds on"
  elif has_built: "built on by"
  elif has_chip: "farther"
  else: ""


func htmlHead(layer: int; words, position: string): string =
  ## Render head of column or band: its layer, from zero as Architect ruled, and what it holds.
  "<div class=\"layer-head\" style=\"" & position & "\"><b>Layer " & $layer & "</b>" &
      (if words.len > 0: " · " & words else: "") & "</div>"



#[ Figures ]#

func topsBands(
  layers_of: openArray[int], rows: openArray[int]
): (seq[Stack], seq[(int, Stack)], Stack) =
  ## Stack boxes in bands of their layer, top to bottom; return top of each, of each head, bottom.
  ##   Head lists as (layer, top); empty layer takes no band. Bottom keeps gap under last card.
  let order = toSeq(0..<layers_of.len).mapIt((layers_of[it], rows[it], it)).sorted.mapIt(it[2])
  var
    tops = newSeq[Stack](layers_of.len)
    heads: seq[(int, Stack)]
    y: Stack
  for at, index in order:
    if at == 0 or layers_of[order[at - 1]] != layers_of[index]:
      if at > 0: y.px += GAP_BAND
      heads.add (layers_of[index], y)
      y.px += HEIGHT_HEAD
    tops[index] = y
    y.cards += 1
  (tops, heads, y)


func htmlLayers*(proposals: openArray[Proposal], urls: Table[string, string]): string =
  ## Draw every undecided proposal in layers, with rules that draw links of selected ones.
  ##   Card is label of proposal's `pick-` box; its citation links to its page.
  ##   Empty where none is undecided.
  let layers = initLayers(proposals)
  if layers.proposals.len == 0: return ""
  let
    count = layers.proposals.len
    places = toSeq(0..<count).mapIt(Place(column: layers.layers[it], row: layers.rows[it]))
    count_columns = max(layers.layers) + 1
    count_rows = max(layers.rows) + 1
    (tops, heads, bottom) = topsBands(layers.layers, layers.rows)
    offsets = offsetsBus(places, layers.links)
    entries = offsetsEntry(places, layers.links, offsets)
    names = layers.proposals.mapIt(it.name)

  func listed(names: openArray[string], chosen: openArray[bool]): string =
    ## Join names chosen, space apart, for one attribute `~=` reads.
    toSeq(0..<names.len).filterIt(chosen[it]).mapIt(names[it]).join(" ")

  # Mark each card with proposals whose selection keeps it, needs it, or it blocks under.
  var cards: seq[string]
  for index, proposal in layers.proposals:
    let
      near = listed(names, toSeq(0..<count).mapIt(layers.isRelated(index, it)))
      needed_by = listed(names, layers.is_under[index])
      blocked_by = listed(names, toSeq(0..<count).mapIt(layers.is_under[it][index]))
    cards.add "<label class=\"node\" for=\"" & idPick(proposal) & "\" title=\"" &
        title(proposal) & "\" data-near=\"" & near & "\" data-needed-by=\"" & needed_by &
        "\" data-blocked-by=\"" & blocked_by & "\" style=\"@POSITION@\">" &
        htmlName(proposal, citeLinked(proposal, urls)) &
        "<span class=\"chips\">" & htmlChips(proposals, proposal) & "</span></label>"

  func dashed(names: openArray[string]; chosen: openArray[int]): string =
    ## Name proposals that draw link dashed, as attribute; empty where none does.
    if chosen.len > 0: " data-dashed=\"" & chosen.mapIt(names[it]).join(" ") & "\"" else: ""

  # Name each link, base first, and give it proposals that draw it.
  #   Its ends draw it solid, and each other one whose chain holds it draws it dashed.
  #   In bands, side holds each one that draws it there: ends and odd hops left, even right.
  let hops = hopsLinks(count, layers.links)
  var
    attributes, lefts, rights: seq[string]
    shown_left, shown_right = newSeq[seq[int]](count)  # Selection, to links it draws there.
  for at, (base, built) in layers.links:
    let
      chained = toSeq(0..<count).filterIt(it != base and it != built and
          (layers.is_under[built][it] or layers.is_under[it][base]))
      odd = chained.filterIt(min(hops[built][it], hops[it][base]) mod 2 == 0)
      even = chained.filterIt(min(hops[built][it], hops[it][base]) mod 2 == 1)
      named = " data-link=\"" & names[base] & " " & names[built] & "\" data-solid=\"" &
          names[base] & " " & names[built] & "\""
    attributes.add named & dashed(names, chained)
    lefts.add named & dashed(names, odd)
    rights.add (if even.len == 0: "" else: " data-link=\"" & names[base] & " " & names[built] &
        "\"" & dashed(names, even))
    for selection in @[base, built] & odd: shown_left[selection].add at
    for selection in even: shown_right[selection].add at
  let
    lanes_left = lanesBands(tops, layers.links, shown_left)
    lanes_right = lanesBands(tops, layers.links, shown_right)
    ranks_left = ranksEntry(
      toSeq(0..<layers.links.len).mapIt((lanes_left[it], tops[layers.links[it][0]].cards)),
      layers.links,
    )
    right = toSeq(0..<layers.links.len).filterIt(rights[it].len > 0)
    ranks_right = ranksEntry(right.mapIt((lanes_right[it], tops[layers.links[it][0]].cards)),
        right.mapIt(layers.links[it]))

  # Draw columns: heads, links under cards, then cards.
  result = "<div class=\"layers overview\"><div class=\"layers-columns\" style=\"--columns: " &
      $count_columns & "; --rows: " & $count_rows & "\">"
  for layer in 0..<count_columns:
    let words = if layer == 0: "needs nothing" else: "after layer " & $(layer - 1)
    result.add htmlHead(layer, words, "--column: " & $layer)
  for at, (base, built) in layers.links:
    result.add htmlLinkColumns(
      places[base], places[built], offsets[at][0], offsets[at][1], entries[at], attributes[at]
    )
  for index, card in cards:
    result.add card.replace("@POSITION@", "--column: " & $places[index].column & "; --row: " &
        $places[index].row)

  # Draw bands: each link down lane of its base at left, and at right where selection needs it.
  result.add "</div><div class=\"layers-bands\" style=\"height: calc(" & yBand(bottom) &
      " - var(--gap-y))\">"
  for (layer, top) in heads:
    let words = if layer == 0: "needs nothing" else: "after layer " & $(layer - 1)
    result.add htmlHead(layer, words, "top: calc(" & yBand(top) & ")")
  for at, (base, built) in layers.links:
    result.add htmlLinkBand(
      tops[base], tops[built], Side.Left, lanes_left[at], ranks_left[at][0], lefts[at]
    )
  for at, link in right:
    let (base, built) = layers.links[link]
    result.add htmlLinkBand(
      tops[base], tops[built], Side.Right, lanes_right[link], ranks_right[at][0], rights[link]
    )
  for index, card in cards:
    result.add card.replace("@POSITION@", "top: calc(" & yBand(tops[index]) & ")")
  result.add "</div></div>"

  # Mark what each selected proposal reaches, then draw its chain: rest dashed, own links solid.
  var rules: seq[string]
  for proposal in layers.proposals:
    let (picked, name) = ("body:has(#" & idPick(proposal) & ":checked) .layers ", proposal.name)
    rules.add picked & "[data-near~=\"" & name & "\"]{opacity:1}"
    rules.add picked & "[data-needed-by~=\"" & name & "\"]{border-style:dashed;" &
        "border-color:var(--bound)}"
    rules.add picked & "[data-blocked-by~=\"" & name & "\"]{background:var(--bound-wash)}"
    rules.add picked & "[data-dashed~=\"" & name & "\"]{display:block;border-style:dashed}"
    rules.add picked & "[data-solid~=\"" & name & "\"]{display:block}"
  result.add "<style>" & rules.join("") & "</style>"


func htmlLayersAround*(
  proposals: openArray[Proposal]; proposal: Proposal; urls: Table[string, string]
): string =
  ## Draw neighbourhood of proposal in layers: bases and dependents one link away, rest in chips.
  ##   Empty where proposal is decided, or where no undecided proposal links to it.
  let
    layers = initLayers(proposals)
    this = layers.proposals.mapIt(it.name).find(proposal.name)
  if this < 0: return ""
  let
    bases = layers.links.filterIt(it[1] == this).mapIt(it[0])
    builts = layers.links.filterIt(it[0] == this).mapIt(it[1])
  if bases.len == 0 and builts.len == 0: return ""

  # Gather boxes: this one, each neighbour, then chips of proposals farther beside them.
  var boxes = @[Box(members: @[this], layer: layers.layers[this], neighbour: -1)]
  for neighbour in bases.sorted & builts.sorted:
    boxes.add Box(members: @[neighbour], layer: layers.layers[neighbour], neighbour: -1)
  var folded = @[this] & bases & builts
  for at in 1..<boxes.len:
    let
      neighbour = boxes[at].members[0]
      is_base = neighbour in bases
      farther = toSeq(0..<layers.proposals.len).filterIt(it notin folded and
          (if is_base: layers.is_under[it][neighbour] else: layers.is_under[neighbour][it]))
    if farther.len == 0: continue
    folded.add farther
    boxes.add Box(
      members: farther,
      is_chip: true,
      layer: boxes[at].layer + (if is_base: -1 else: 1),
      neighbour: at,
    )

  # Give each box row in its layer: proposals first, then chip beside its neighbour where free.
  let first = min(boxes.mapIt(it.layer))
  var
    rows = newSeq[int](boxes.len)
    taken: Table[int, seq[int]]
  for at, box in boxes:
    var row = if box.is_chip: rows[box.neighbour] else: 0
    while row in taken.getOrDefault(box.layer): inc row
    rows[at] = row
    taken.mgetOrPut(box.layer, @[]).add row
  let
    places = toSeq(0..<boxes.len).mapIt(Place(column: boxes[it].layer - first, row: rows[it]))
    count_columns = max(boxes.mapIt(it.layer)) - first + 1
    count_rows = max(rows) + 1

  # Link this one to each neighbour solid, and each neighbour to its chip dashed.
  var links, farther: seq[(int, int)]
  for at, box in boxes:
    if at == 0: continue
    if box.is_chip:
      let neighbour = box.neighbour
      farther.add (if box.layer < boxes[neighbour].layer: (at, neighbour) else: (neighbour, at))
    elif box.members[0] in bases: links.add (at, 0)
    else: links.add (0, at)
  let
    (tops, heads, bottom) = topsBands(boxes.mapIt(it.layer), rows)
    every = links & farther
    offsets = offsetsBus(places, every)
    entries = offsetsEntry(places, every, offsets)
    lanes_left = lanesBands(tops, links, [toSeq(0..<links.len)])
    lanes_right = lanesBands(tops, farther, [toSeq(0..<farther.len)])
    ranks_left = ranksEntry(
      toSeq(0..<links.len).mapIt((lanes_left[it], tops[links[it][0]].cards)), links
    )
    ranks_right = ranksEntry(
      toSeq(0..<farther.len).mapIt((lanes_right[it], tops[farther[it][0]].cards)), farther
    )

  func htmlBox(
    proposals: openArray[Proposal]; layers: Layers; box: Box; is_this: bool;
    urls: Table[string, string];
  ): string =
    ## Render box: this proposal plain, neighbour as link to its page, chip as one line each.
    ##   Chip past `COUNT_NAMED` proposals lists codes alone, so it fits card.
    if box.is_chip:
      let is_named = box.members.len <= COUNT_NAMED
      result = "<div class=\"node farther\" style=\"@POSITION@\"><span class=\"names" &
          (if is_named: "" else: " codes") & "\">"
      for member in box.members:
        let proposal = layers.proposals[member]
        result.add "<span title=\"" & title(proposal) & "\"><b>" & citeLinked(proposal, urls) &
            "</b>" & (if is_named: " " & escapeHtml(nameShort(proposal)) else: "") & "</span>"
      return result & "</span></div>"
    let
      proposal = layers.proposals[box.members[0]]
      url = urls.getOrDefault(proposal.name)
      (open, close) =
        if is_this: ("<div class=\"node this\"", "</div>")
        elif url.len > 0: ("<a class=\"node\" href=\"" & escapeHtml(url) & "\"", "</a>")
        else: ("<div class=\"node\"", "</div>")
    open & " title=\"" & title(proposal) & "\" style=\"@POSITION@\">" &
        htmlName(proposal, escapeHtml(proposal.citation)) & "<span class=\"chips\">" &
        htmlChips(proposals, proposal) & "</span>" & close

  func wordsColumn(boxes: openArray[Box]; layer: int; bases: openArray[int]): string =
    ## Name what layer holds in neighbourhood.
    let held = boxes.filterIt(it.layer == layer)
    wordsLayer(
      is_this = held.anyIt(it.members == boxes[0].members and not it.is_chip),
      has_base = held.anyIt(not it.is_chip and it.members[0] in bases),
      has_built = held.anyIt(not it.is_chip and it.members[0] notin bases and
          it.members != boxes[0].members),
      has_chip = held.anyIt(it.is_chip),
    )

  # Draw columns, every layer between first and last, empty ones by head alone.
  var shown: seq[string]
  for at, box in boxes: shown.add htmlBox(proposals, layers, box, is_this = at == 0, urls)
  result = "<div class=\"layers static\"><div class=\"layers-columns\" style=\"--columns: " &
      $count_columns & "; --rows: " & $count_rows & "\">"
  for column in 0..<count_columns:
    result.add htmlHead(first + column, wordsColumn(boxes, first + column, bases),
        "--column: " & $column)
  for at, (base, built) in every:
    let attributes = if at >= links.len: " data-farther" else: ""
    result.add htmlLinkColumns(
      places[base], places[built], offsets[at][0], offsets[at][1], entries[at], attributes
    )
  for at, box in shown:
    result.add box.replace("@POSITION@", "--column: " & $places[at].column & "; --row: " &
        $places[at].row)

  # Draw bands: solid links down lane at left, dashed ones down lanes at right.
  result.add "</div><div class=\"layers-bands\" style=\"height: calc(" & yBand(bottom) &
      " - var(--gap-y))\">"
  for (layer, top) in heads:
    result.add htmlHead(layer, wordsColumn(boxes, layer, bases), "top: calc(" & yBand(top) & ")")
  for at, (base, built) in links:
    result.add htmlLinkBand(
      tops[base], tops[built], Side.Left, lanes_left[at], ranks_left[at][0], ""
    )
  for at, (base, built) in farther:
    result.add htmlLinkBand(
      tops[base], tops[built], Side.Right, lanes_right[at], ranks_right[at][0], " data-farther"
    )
  for at, box in shown:
    result.add box.replace("@POSITION@", "top: calc(" & yBand(tops[at]) & ")")
  result.add "</div></div>"
