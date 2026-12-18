## Lay out undecided proposals in waves, then draw overview of all and neighbourhood of one.
##   Wave of proposal is longest chain of undecided bases under it. So wave can merge once each
##     wave before it has, and waves stand as columns, left to right. Row orders proposals of one
##     wave by number.
##   Link joins base to proposal that builds on it. Link that longer chain implies is left out,
##     as P03 on P04, so figure draws each order once.
##   Overview, on Proposals page, draws no link at rest. Selected proposal draws its links solid,
##     and links among proposals it reaches dashed. Proposal is selected where its `pick-` box is
##     checked (`listing.nim`). It marks what it needs and what it blocks, and fades every other
##     card. One rule set per proposal does it, so interaction stays CSS, as page's picks are.
##   Proposal page draws neighbourhood: bases and dependents one link away, each in column of its
##     wave. Proposals farther fold into chip beside one they pass through. So figure keeps about
##     one size on each page.
##   Figure holds two layouts, as Architect ruled on #1452. Above 860 px, waves are columns whose
##     width follows page. At 860 px and below, waves are bands, top to bottom, as Progress page
##     runs. Links there run down lanes beside cards. Shell's `@media` shows one layout.
##   Each position is `calc()` over card and gap of `shell.html`, in both layouts. So shell alone
##     sizes cards, and makes them taller where their chips wrap.
##
##   Cost: page carries each figure twice, one layout hidden.
##   Cost: card has fixed height and hides what passes it. `drive` reads each card at narrowest
##     width of each band of shell, and fails where one clips (`render.nim`).
##   Cost: chip past `COUNT_NAMED` proposals lists codes alone; past about ten, codes pass card.
##   Cost: link that skips wave runs in gap under row it ends at, so it crosses no card. It runs
##     6 px from cards on either side.
##   Cost: buses in one gap stand 6 px apart, so past five, at 1127 px and below, outer ones reach
##     cards.
##   Cost: bands give dashed links three lanes at right; past three, links share lanes.
##   Cost: card names proposal by directory, as `Basis set forms`; whole title reads on hover.

{.experimental: "strictFuncs".}

import std/[algorithm, sequtils, strutils, tables]

import ../[markdown, proposals]
import ./shell


type  # Define waves of undecided proposals, and parts of figure drawn from them.
  Waves* = object  ## Define undecided proposals laid out in waves, with links between them.
    proposals*: seq[Proposal]  ## Hold undecided proposals, in number order.
    waves*: seq[int]  ## Hold wave of each proposal, from zero.
    rows*: seq[int]  ## Hold row of each proposal within its wave, from zero.
    links*: seq[(int, int)]  ## Hold each link as index of base, then of proposal building on it.
    is_under*: seq[seq[bool]]  ## Tell, at `[a][b]`, whether `b` builds on `a` through any chain.
  Place = object  ## Define where one box of figure stands.
    column: int  ## Hold column of box, i.e. its wave less first wave figure shows.
    row: int  ## Hold row of box within its column.
  Arrow {.pure.} = enum  ## Define which end of horizontal piece of link carries arrowhead.
    None, Right, Left
  Box = object  ## Define one box of neighbourhood: proposal, or chip of proposals farther.
    members: seq[int]  ## Hold proposal of box, or each one chip folds, as index into waves.
    is_chip: bool  ## Tell whether box folds proposals farther than one link.
    wave: int  ## Hold wave box stands in.
    neighbour: int  ## Hold box chip stands beside, as index into boxes; -1 for proposal.
  Stack = object  ## Define height in bands: px of heads and gaps above, plus cards above.
    px: int  ## Hold px of heads and gaps between bands above.
    cards: int  ## Hold count of cards above, each one `--step-y` of `shell.html`.


const  # Size heads of bands, in px; cards and gaps between them take theirs from `shell.html`.
  HEIGHT_HEAD = 36  ## Set height of head of band, rule included.
  GAP_BAND = 12  ## Set gap after last card of band, on top of `--gap-y`.
  LANE_LEFT = "20px"  ## Place lane of solid links, between left edge and cards.
  EDGE_LEFT = "40px"  ## Place left edge of cards.
  EDGE_RIGHT = "100% - 24px"  ## Place right edge of cards; dashed lanes stand right of it.
  COUNT_LANES = 3  ## Set count of dashed lanes at right of bands.
  SPACING_BUS = 6  ## Set px between buses that share one gap between columns.
  ENTRY_HIGH = 20  ## Set px below top of card where link in arrives, in bands.
  EXIT_LOW = 20  ## Set px above bottom of card where link out leaves, in bands.
  COUNT_NAMED = 2  ## Set most proposals chip names in words; past it, chip lists codes alone.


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


func initWaves*(proposals: openArray[Proposal]): Waves =
  ## Lay out undecided proposals in waves, and keep each link no longer chain implies.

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

  # Place each proposal one wave past deepest base; n passes settle any graph without cycles.
  result.waves = newSeq[int](count)
  for _ in 0..<count:
    for index in 0..<count:
      for base in bases[index]:
        result.waves[index] = max(result.waves[index], result.waves[base] + 1)
  result.rows = newSeq[int](count)
  var filled: CountTable[int]
  for index in 0..<count:
    result.rows[index] = filled.getOrDefault(result.waves[index])
    filled.inc result.waves[index]

  # Keep link unless another base of same proposal stands over its base.
  for index in 0..<count:
    for base in bases[index]:
      if bases[index].anyIt(it != base and result.is_under[base][it]): continue
      result.links.add (base, index)


func isRelated(waves: Waves; a, b: int): bool =
  ## Tell whether one of `a` and `b` builds on other, through any chain, or they are one.
  a == b or waves.is_under[a][b] or waves.is_under[b][a]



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


func yCentre(row: int): string =
  ## Place middle of row.
  "var(--head-h) + " & $row & " * var(--step-y) + var(--card-h) / 2"


func yUnder(row: int): string =
  ## Place middle of gap under row, where link that skips wave runs.
  "var(--head-h) + " & $row & " * var(--step-y) + var(--card-h) + var(--gap-y) / 2"


func keyCentre(row: int): int = 2 * row + 1  ## Order middle of row among heights of figure.
func keyUnder(row: int): int = 2 * row + 2  ## Order gap under row among heights of figure.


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


func htmlLinkColumns(
  base, built: Place; offset_from, offset_into: int; attributes: string
): string =
  ## Draw link from right of `base` to left of `built`, through buses in gaps between columns.
  ##   Link that skips column turns into gap under row of `built`, so it crosses no card.
  let bus = xGap(base.column, offset_from)
  if built.column == base.column + 1 and built.row == base.row:
    return htmlHorizontal(
      xRight(base.column), xLeft(built.column), yCentre(base.row), Arrow.Right, attributes
    )
  result = htmlHorizontal(xRight(base.column), bus, yCentre(base.row), Arrow.None, attributes)
  if built.column == base.column + 1:
    let (high, low) = (min(base.row, built.row), max(base.row, built.row))
    result.add htmlVertical(bus, yCentre(high), yCentre(low), attributes)
    result.add htmlHorizontal(
      bus, xLeft(built.column), yCentre(built.row), Arrow.Right, attributes
    )
    return
  let into = xGap(built.column - 1, offset_into)
  if keyCentre(base.row) < keyUnder(built.row):
    result.add htmlVertical(bus, yCentre(base.row), yUnder(built.row), attributes)
  else:
    result.add htmlVertical(bus, yUnder(built.row), yCentre(base.row), attributes)
  result.add htmlHorizontal(bus, into, yUnder(built.row), Arrow.None, attributes)
  result.add htmlVertical(into, yCentre(built.row), yUnder(built.row), attributes)
  result.add htmlHorizontal(into, xLeft(built.column), yCentre(built.row), Arrow.Right, attributes)


func htmlLinkLeft(top_base, top_built: Stack; attributes: string): string =
  ## Draw solid link down lane at left of bands: out low from base, in high to one built.
  let
    y_out = yBand(top_base) & " + var(--card-h) - " & $EXIT_LOW & "px"
    y_in = yBand(top_built) & " + " & $ENTRY_HIGH & "px"
  htmlHorizontal(LANE_LEFT, EDGE_LEFT, y_out, Arrow.None, attributes) &
      htmlVertical(LANE_LEFT, y_out, y_in, attributes) &
      htmlHorizontal(LANE_LEFT, EDGE_LEFT, y_in, Arrow.Right, attributes)


func htmlLinkRight(top_base, top_built: Stack; lane: int; attributes: string): string =
  ## Draw dashed link down lane `lane` at right of bands, into middle of each card.
  let
    x = EDGE_RIGHT & " + " & $(SPACING_BUS * (lane + 1)) & "px"
    y_out = yBand(top_base) & " + var(--card-h) / 2"
    y_in = yBand(top_built) & " + var(--card-h) / 2"
  htmlHorizontal(EDGE_RIGHT, x, y_out, Arrow.None, attributes) &
      htmlVertical(x, y_out, y_in, attributes) &
      htmlHorizontal(EDGE_RIGHT, x, y_in, Arrow.Left, attributes)


func offsetsBus(places: openArray[Place], links: openArray[(int, int)]): seq[(int, int)] =
  ## Place buses apart in each gap: bus out of each base, and bus into each box link skips to.
  ##   Owner of bus is box link leaves, or box that link skipping column enters.
  var owners: Table[int, seq[(int, int)]]  # Gap after column, to owners as (row, box).
  for (base, built) in links:
    let owner = (places[base].row, base)
    owners.mgetOrPut(places[base].column, @[]).add owner
    if places[built].column > places[base].column + 1:
      owners.mgetOrPut(places[built].column - 1, @[]).add (places[built].row, -1 - built)
  for gap, list in owners.mpairs: list = list.deduplicate.sorted

  func offset(owners: Table[int, seq[(int, int)]]; gap: int; owner: (int, int)): int =
    ## Place owner's bus by its order in gap, so buses centre on middle of gap.
    let list = owners[gap]
    SPACING_BUS * (2 * list.find(owner) - (list.len - 1)) div 2

  for (base, built) in links:
    let
      from_offset = offset(owners, places[base].column, (places[base].row, base))
      into_offset =
        if places[built].column > places[base].column + 1:
          offset(owners, places[built].column - 1, (places[built].row, -1 - built))
        else: 0
    result.add (from_offset, into_offset)


func lanesRight(tops: openArray[Stack], links: openArray[(int, int)]): seq[int] =
  ## Give each link lane at right of bands, so links of bases whose spans meet take others.
  ##   Spans of one base share its lane; past `COUNT_LANES` overlapping spans, lanes repeat.
  ##   Cards above order boxes, since each box is one card.
  var spans: Table[int, (int, int)]  # Base, to cards above it and above lowest box it reaches.
  for (base, built) in links:
    let span = spans.getOrDefault(base, (tops[base].cards, tops[base].cards))
    spans[base] = (span[0], max(span[1], tops[built].cards))
  var
    lane_of: Table[int, int]
    ends = newSeq[int](COUNT_LANES)
  for base in toSeq(spans.keys).mapIt((spans[it][0], it)).sorted.mapIt(it[1]):
    var lane = 0
    for at in 0..<COUNT_LANES:
      if ends[at] < ends[lane]: lane = at
      if ends[at] < spans[base][0]: (lane = at; break)
    lane_of[base] = lane
    ends[lane] = spans[base][1]
  links.mapIt(lane_of[it[0]])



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


func wordsWave(is_this, has_base, has_built, has_chip: bool): string =
  ## Name what column of neighbourhood holds, after its wave.
  if is_this: "this proposal"
  elif has_base: "builds on"
  elif has_built: "built on by"
  elif has_chip: "farther"
  else: ""


func htmlHead(wave: int; words, position: string): string =
  ## Render head of column or band: its wave, from one, and what it holds.
  "<div class=\"wave-head\" style=\"" & position & "\"><b>Wave " & $(wave + 1) & "</b>" &
      (if words.len > 0: " · " & words else: "") & "</div>"



#[ Figures ]#

func topsBands(
  waves_of: openArray[int], rows: openArray[int]
): (seq[Stack], seq[(int, Stack)], Stack) =
  ## Stack boxes in bands of their wave, top to bottom; return top of each, of each head, bottom.
  ##   Head lists as (wave, top); empty wave takes no band. Bottom keeps gap under last card.
  let order = toSeq(0..<waves_of.len).mapIt((waves_of[it], rows[it], it)).sorted.mapIt(it[2])
  var
    tops = newSeq[Stack](waves_of.len)
    heads: seq[(int, Stack)]
    y: Stack
  for at, index in order:
    if at == 0 or waves_of[order[at - 1]] != waves_of[index]:
      if at > 0: y.px += GAP_BAND
      heads.add (waves_of[index], y)
      y.px += HEIGHT_HEAD
    tops[index] = y
    y.cards += 1
  (tops, heads, y)


func htmlWaves*(proposals: openArray[Proposal], urls: Table[string, string]): string =
  ## Draw every undecided proposal in waves, with rules that draw links of selected ones.
  ##   Card is label of proposal's `pick-` box; its citation links to its page.
  ##   Empty where none is undecided.
  let waves = initWaves(proposals)
  if waves.proposals.len == 0: return ""
  let
    count = waves.proposals.len
    places = toSeq(0..<count).mapIt(Place(column: waves.waves[it], row: waves.rows[it]))
    count_columns = max(waves.waves) + 1
    count_rows = max(waves.rows) + 1
    (tops, heads, bottom) = topsBands(waves.waves, waves.rows)
    offsets = offsetsBus(places, waves.links)
    lanes = lanesRight(tops, waves.links)
    names = waves.proposals.mapIt(it.name)

  func listed(names: openArray[string], chosen: openArray[bool]): string =
    ## Join names chosen, space apart, for one attribute `~=` reads.
    toSeq(0..<names.len).filterIt(chosen[it]).mapIt(names[it]).join(" ")

  # Mark each card with proposals whose selection keeps it, needs it, or it blocks under.
  var cards: seq[string]
  for index, proposal in waves.proposals:
    let
      near = listed(names, toSeq(0..<count).mapIt(waves.isRelated(index, it)))
      needed_by = listed(names, waves.is_under[index])
      blocked_by = listed(names, toSeq(0..<count).mapIt(waves.is_under[it][index]))
    cards.add "<label class=\"node\" for=\"" & idPick(proposal) & "\" title=\"" &
        title(proposal) & "\" data-near=\"" & near & "\" data-needed-by=\"" & needed_by &
        "\" data-blocked-by=\"" & blocked_by & "\" style=\"@POSITION@\">" &
        htmlName(proposal, citeLinked(proposal, urls)) &
        "<span class=\"chips\">" & htmlChips(proposals, proposal) & "</span></label>"

  # Give each link proposals that draw it solid, its ends, and those that draw it dashed.
  var solid, dashed: seq[string]
  for (base, built) in waves.links:
    solid.add " data-solid=\"" & names[base] & " " & names[built] & "\""
    let farther = toSeq(0..<count).filterIt(it != base and it != built and
        ((waves.is_under[it][base] and waves.is_under[it][built]) or
          (waves.is_under[base][it] and waves.is_under[built][it])))
    dashed.add " data-dashed=\"" & farther.mapIt(names[it]).join(" ") & "\""

  # Draw columns: heads, links under cards, then cards.
  result = "<div class=\"waves overview\"><div class=\"waves-columns\" style=\"--columns: " &
      $count_columns & "; --rows: " & $count_rows & "\">"
  for wave in 0..<count_columns:
    let words = if wave == 0: "needs nothing" else: "after wave " & $wave
    result.add htmlHead(wave, words, "--column: " & $wave)
  for at, (base, built) in waves.links:
    result.add htmlLinkColumns(
      places[base], places[built], offsets[at][0], offsets[at][1], solid[at] & dashed[at]
    )
  for index, card in cards:
    result.add card.replace("@POSITION@", "--column: " & $places[index].column & "; --row: " &
        $places[index].row)

  # Draw bands: each link twice, solid down lane at left and dashed down one at right.
  result.add "</div><div class=\"waves-bands\" style=\"height: calc(" & yBand(bottom) &
      " - var(--gap-y))\">"
  for (wave, top) in heads:
    let words = if wave == 0: "needs nothing" else: "after wave " & $wave
    result.add htmlHead(wave, words, "top: calc(" & yBand(top) & ")")
  for at, (base, built) in waves.links:
    result.add htmlLinkLeft(tops[base], tops[built], solid[at])
    result.add htmlLinkRight(tops[base], tops[built], lanes[at], dashed[at])
  for index, card in cards:
    result.add card.replace("@POSITION@", "top: calc(" & yBand(tops[index]) & ")")
  result.add "</div></div>"

  # Draw links of each selected proposal: dashed first, so solid wins where both draw one.
  var rules: seq[string]
  for proposal in waves.proposals:
    let (picked, name) = ("body:has(#" & idPick(proposal) & ":checked) .waves ", proposal.name)
    rules.add picked & "[data-near~=\"" & name & "\"]{opacity:1}"
    rules.add picked & "[data-needed-by~=\"" & name & "\"]{border-style:dashed;" &
        "border-color:var(--bound)}"
    rules.add picked & "[data-blocked-by~=\"" & name & "\"]{background:var(--bound-wash)}"
    rules.add picked & "[data-dashed~=\"" & name & "\"]{display:block;border-style:dashed;" &
        "color:var(--muted)}"
  for proposal in waves.proposals:
    rules.add "body:has(#" & idPick(proposal) & ":checked) .waves [data-solid~=\"" &
        proposal.name & "\"]{display:block;border-style:solid;color:var(--ink-2)}"
  result.add "<style>" & rules.join("") & "</style>"


func htmlWavesAround*(
  proposals: openArray[Proposal]; proposal: Proposal; urls: Table[string, string]
): string =
  ## Draw neighbourhood of proposal in waves: bases and dependents one link away, rest in chips.
  ##   Empty where proposal is decided, or where no undecided proposal links to it.
  let
    waves = initWaves(proposals)
    this = waves.proposals.mapIt(it.name).find(proposal.name)
  if this < 0: return ""
  let
    bases = waves.links.filterIt(it[1] == this).mapIt(it[0])
    builts = waves.links.filterIt(it[0] == this).mapIt(it[1])
  if bases.len == 0 and builts.len == 0: return ""

  # Gather boxes: this one, each neighbour, then chips of proposals farther beside them.
  var boxes = @[Box(members: @[this], wave: waves.waves[this], neighbour: -1)]
  for neighbour in bases.sorted & builts.sorted:
    boxes.add Box(members: @[neighbour], wave: waves.waves[neighbour], neighbour: -1)
  var folded = @[this] & bases & builts
  for at in 1..<boxes.len:
    let
      neighbour = boxes[at].members[0]
      is_base = neighbour in bases
      farther = toSeq(0..<waves.proposals.len).filterIt(it notin folded and
          (if is_base: waves.is_under[it][neighbour] else: waves.is_under[neighbour][it]))
    if farther.len == 0: continue
    folded.add farther
    boxes.add Box(
      members: farther,
      is_chip: true,
      wave: boxes[at].wave + (if is_base: -1 else: 1),
      neighbour: at,
    )

  # Give each box row in its wave: proposals first, then chip beside its neighbour where free.
  let first = min(boxes.mapIt(it.wave))
  var
    rows = newSeq[int](boxes.len)
    taken: Table[int, seq[int]]
  for at, box in boxes:
    var row = if box.is_chip: rows[box.neighbour] else: 0
    while row in taken.getOrDefault(box.wave): inc row
    rows[at] = row
    taken.mgetOrPut(box.wave, @[]).add row
  let
    places = toSeq(0..<boxes.len).mapIt(Place(column: boxes[it].wave - first, row: rows[it]))
    count_columns = max(boxes.mapIt(it.wave)) - first + 1
    count_rows = max(rows) + 1

  # Link this one to each neighbour solid, and each neighbour to its chip dashed.
  var links, farther: seq[(int, int)]
  for at, box in boxes:
    if at == 0: continue
    if box.is_chip:
      let neighbour = box.neighbour
      farther.add (if box.wave < boxes[neighbour].wave: (at, neighbour) else: (neighbour, at))
    elif box.members[0] in bases: links.add (at, 0)
    else: links.add (0, at)
  let
    (tops, heads, bottom) = topsBands(boxes.mapIt(it.wave), rows)
    every = links & farther
    offsets = offsetsBus(places, every)
    lanes = lanesRight(tops, farther)

  func htmlBox(
    proposals: openArray[Proposal]; waves: Waves; box: Box; is_this: bool;
    urls: Table[string, string];
  ): string =
    ## Render box: this proposal plain, neighbour as link to its page, chip as one line each.
    ##   Chip past `COUNT_NAMED` proposals lists codes alone, so it fits card.
    if box.is_chip:
      let is_named = box.members.len <= COUNT_NAMED
      result = "<div class=\"node farther\" style=\"@POSITION@\"><span class=\"names" &
          (if is_named: "" else: " codes") & "\">"
      for member in box.members:
        let proposal = waves.proposals[member]
        result.add "<span title=\"" & title(proposal) & "\"><b>" & citeLinked(proposal, urls) &
            "</b>" & (if is_named: " " & escapeHtml(nameShort(proposal)) else: "") & "</span>"
      return result & "</span></div>"
    let
      proposal = waves.proposals[box.members[0]]
      url = urls.getOrDefault(proposal.name)
      (open, close) =
        if is_this: ("<div class=\"node this\"", "</div>")
        elif url.len > 0: ("<a class=\"node\" href=\"" & escapeHtml(url) & "\"", "</a>")
        else: ("<div class=\"node\"", "</div>")
    open & " title=\"" & title(proposal) & "\" style=\"@POSITION@\">" &
        htmlName(proposal, escapeHtml(proposal.citation)) & "<span class=\"chips\">" &
        htmlChips(proposals, proposal) & "</span>" & close

  func wordsColumn(boxes: openArray[Box]; wave: int; bases: openArray[int]): string =
    ## Name what wave holds in neighbourhood.
    let held = boxes.filterIt(it.wave == wave)
    wordsWave(
      is_this = held.anyIt(it.members == boxes[0].members and not it.is_chip),
      has_base = held.anyIt(not it.is_chip and it.members[0] in bases),
      has_built = held.anyIt(not it.is_chip and it.members[0] notin bases and
          it.members != boxes[0].members),
      has_chip = held.anyIt(it.is_chip),
    )

  # Draw columns, every wave between first and last, empty ones by head alone.
  var shown: seq[string]
  for at, box in boxes: shown.add htmlBox(proposals, waves, box, is_this = at == 0, urls)
  result = "<div class=\"waves static\"><div class=\"waves-columns\" style=\"--columns: " &
      $count_columns & "; --rows: " & $count_rows & "\">"
  for column in 0..<count_columns:
    result.add htmlHead(first + column, wordsColumn(boxes, first + column, bases),
        "--column: " & $column)
  for at, (base, built) in every:
    let attributes = if at >= links.len: " data-farther" else: ""
    result.add htmlLinkColumns(
      places[base], places[built], offsets[at][0], offsets[at][1], attributes
    )
  for at, box in shown:
    result.add box.replace("@POSITION@", "--column: " & $places[at].column & "; --row: " &
        $places[at].row)

  # Draw bands: solid links down lane at left, dashed ones down lanes at right.
  result.add "</div><div class=\"waves-bands\" style=\"height: calc(" & yBand(bottom) &
      " - var(--gap-y))\">"
  for (wave, top) in heads:
    result.add htmlHead(wave, wordsColumn(boxes, wave, bases), "top: calc(" & yBand(top) & ")")
  for (base, built) in links:
    result.add htmlLinkLeft(tops[base], tops[built], "")
  for at, (base, built) in farther:
    result.add htmlLinkRight(tops[base], tops[built], lanes[at], " data-farther")
  for at, box in shown:
    result.add box.replace("@POSITION@", "top: calc(" & yBand(tops[at]) & ")")
  result.add "</div></div>"
