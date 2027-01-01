## Lay out undecided proposals in layers, then draw overview of all and neighbourhood of one.
##   Layer of proposal is length of its longest path of undecided bases, so first layer is 0.
##     Architect ruled so on #1481. Layer can merge once each layer before it has, and layers stand
##     as columns, left to right.
##   Each layout orders cards of each layer so selections show fewest crossings, as Architect
##     ruled (#1481D10). Tie keeps number order (`rowsFewestCrossings`).
##     Cost: column and band may stand cards of one layer in two orders.
##   Link joins base to proposal that builds on it. Link that longer path implies is left out,
##     as P03 on P04, so figure draws each order once.
##   Overview, on Proposals page, draws no link at rest. Selected proposal draws its lineage: each
##     link on path through it, up and down. Its own links, which touch it, are solid, and rest
##     dashed. Architect ruled so on #1481. Proposal is selected where its `pick-` radio is checked
##     (`listing.nim`). It marks what it needs and what it blocks, and fades every other card.
##     One rule set per proposal does it, so interaction stays CSS, as page's picks are.
##     Selection holds one proposal alone, as Architect ruled (#1544D1). Twin label, clear, stands
##       over selected card and checks `pick-none`, so second click clears selection.
##   Each stretch drawn names each link along it in `data-link`, base first, comma apart. So
##     `drive` tells links that run along one line apart (`render.nim`).
##     Cost: element names each link along any part of its stretch, so `drive` reads them so.
##   Proposal page draws neighbourhood: bases and dependents one link away, each in column of its
##     layer. Proposals farther fold into chip beside one they pass through. So figure keeps about
##     one size on each page.
##   Figure holds two layouts, as Architect ruled on #1452. Above 860 px, layers are columns whose
##     width follows page. At 860 px and below, layers are bands, top to bottom, as Progress page
##     runs. Links there run down lanes beside cards. Shell's `@media` shows one layout.
##   Each position is `calc()` over card and gap of `shell.html`, in both layouts.
##   Heads and cards stand at fixed heights, since lines run between them.
##     Build finds height of tallest card from letters of its words (`heightCard`). It does so at
##       narrowest width of each band of shell, and shell picks one for its width.
##     So longer words take taller cards, in any language (XIII.9).
##     Cost: width of letter is estimate, held over largest mean measured. So card can stand one
##       line taller than its words need. Name of letters wider still stands short, and `drive`
##       reports it.
##
##   Cost: page carries each figure twice, one layout hidden.
##   Cost: card hides what passes it. `drive` reads each card at narrowest width of each band of
##     shell, and fails where one clips (`render.nim`).
##   Cost: chip past `COUNT_NAMED` proposals lists codes alone; past about ten, codes pass card.
##   Links into one card from one layer meet on one line, under one arrowhead (#1481D4, #1481D6).
##     Two or more take trunk, which joins them at first exit they share. Link that skips layer
##     takes trunk too, so it joins no line of layer before card (#1481D7). Link alone of its
##     layer into card rides bus of its base, which serves each such card of that base.
##     Link of trunk takes it only for selection that shows other link of it. Each other one
##       draws it on bus of its base. So lines out of one base leave as one, as Architect found
##       on #1481. Link of trunk alone of its base needs no bus for that, so it keeps trunk always.
##       So bases that serve one card alone share one line, and search tries fewer orders.
##       Cost: that link has no line of its own to place, so dense graph can show one crossing more.
##     So line two links share means base, or card and layer of bases (intended).
##   Each selection draws each stretch of line once, as Architect found on #1481. Pieces along one
##     line that overlap or meet join. Solid stretch covers dashed one, so dashes keep one phase.
##     Selections that draw one stretch alike, along same links, share its element.
##   Headed line stops `--arrow-w` short of its card, and head stands past its end (`shell.html`).
##     So line hides none of its point, and point meets card, as Architect found on #1481.
##   Each joint of two lines draws its square once, as Architect found on #1481. Each side of
##     square is `--line-w` of `shell.html`, and it centres where axes meet.
##     Line that runs on through joint takes square. Line that ends there stops half line short.
##     Else joint is corner, and vertical takes square. Vertical runs half line past it, and
##       horizontal stops half line short. So corner stands square, and no stretch draws twice.
##   Link leaves card 9 px over its middle. Card takes one entry for each layer its links leave,
##     12 px apart, under its own arrowhead (#1481D7). Lowest stands 7 px under middle.
##     Link from base in same row enters 9 px over middle, so it runs straight (#1481D5).
##     Default order stands each layer farther higher, so link that skips rises past jog (#1481D5).
##   Lines of one gap stand 6 px apart, centred 4 px left of its middle, so arrowhead keeps room.
##     Gap tries each order of its lines with each order of entries after it (#1481D9 rejected).
##       It keeps first of least cost. Entry stays within 24 px over middle, so head stays on card.
##       Score counts lines shared by links that may not share one, then crossings shown.
##         Tie goes to fewest cards whose entries leave default order.
##       So line from above enters over line rising from below, and neither crosses other.
##       That least cost shares no such line is intended; suite holds one case.
##     Cost: past seven lines, gap keeps base order; past 5040 tries, entries keep default order.
##       Past four lines, at 1127 px and below, outer ones reach cards.
##   Each crossing left takes gap in its horizontal line, as on Progress page (#1481D5).
##     Links that share base or card cross as any two do, so crossing counts (#1481D9 rejected).
##     Gap shows where both lines show, and no piece shown turns or ends at it.
##     Gap is patch of page's colour, under vertical line.
##     Cost: patch hides 8 px of line under, and assumes figure stands on page's colour.
##   Cost: link that skips layer runs in gap under row it ends at, so it crosses no card. It runs
##     6 px from cards on either side. Two that skip into cards of one row share that height, and
##     `drive` fails where they meet.
##   Bands draw own links of selection at left. Each other link of its lineage stands on side by
##     its hops from selection: odd at left, even at right. So links of neighbouring hops part,
##     as Architect ruled on #1481. Hops count links kept, shortest path first.
##     Cost: bands draw each link twice, once on each side its selections need.
##   Bands give each line its own lane on each side, apart from each line one selection shows
##     beside it. Line is bus of base, or trunk that joins links into one card from one layer.
##     Trunk joins two or more at first exit (#1481D6). It takes link as columns do.
##     Lanes stand 8 px apart, nearest 20 px from cards, so arrowhead has room to turn in.
##     Gutter of 40 px on each side holds three.
##     Lines take lanes in turn, latest start first. Group of lines that meet then tries each
##       choice of lanes (#1481D9 rejected). It keeps first of fewest lines shared, then
##       crossings shown.
##       Cost: group past eight lines keeps lanes it took in turn.
##     Links into one card from one layer enter at one height, under one arrowhead (#1481D4).
##     Each layer farther enters 12 px lower, under its own (#1481D7), since lanes come down.
##     Cost: past three, lines share outer lane, and `drive` fails where their links meet.
##     Cost: gutters take 80 px of width from cards, at 860 px and below.
##   Cost: card names proposal by directory, as `Basis set forms`; whole title reads on hover.

{.experimental: "strictFuncs".}

import std/[algorithm, math, sequtils, sets, strutils, tables]
from std/unicode import runeLen

import ../[markdown, proposals]
import ./[shell, words]


type  # Define layers of undecided proposals, and parts of figure drawn from them.
  Layers* = object  ## Define undecided proposals laid out in layers, with links between them.
    proposals*: seq[Proposal]  ## Hold undecided proposals, in number order.
    layers*: seq[int]  ## Hold layer of each proposal, from zero.
    rows*: seq[int]  ## Hold row of each proposal within its layer, from zero.
    links*: seq[(int, int)]  ## Hold each link as index of base, then of proposal building on it.
    is_under*: seq[seq[bool]]  ## Tell, at `[a][b]`, whether `b` builds on `a` through any path.
  Place = object  ## Define where one box of figure stands.
    column: int  ## Hold column of box, i.e. its layer less first layer figure shows.
    row: int  ## Hold row of box within its column.
  Level = object  ## Define height in columns: middle of row or gap under it, then px off it.
    key: int  ## Order height: `2 * row + 1` for middle of row, `2 * row + 2` for gap under it.
    offset: int  ## Hold px off it, under half card, so `(key, offset)` orders heights.
  Arrow {.pure.} = enum  ## Define which end of horizontal piece of link carries arrowhead.
    None, Right, Left
  Reach {.pure.} = enum  ## Define where drawn line stops at end of piece: on it, or half line off.
    Flush, Short, Past
  Side {.pure.} = enum  ## Define side of bands link runs down.
    Left, Right
  Layout {.pure.} = enum  ## Define layout of figure, which renders keys of its points.
    Columns, Bands
  Key = (int, int, int)
    ## Define one coordinate by ordered keys, so figure compares points before layout renders them.
    ##   Across columns: column, then 0 for left edge, 1 for right, 2 for gap after it, then px.
    ##   Down columns: key of `Level`, then its px.
    ##   Across bands: 0 for left side, 1 for right, then px from left, or less px from right.
    ##   Down bands: cards above, then 0 for entry or 1 for exit, then px above but cards.
    ##     Px above entry holds heads, and spacing that layer of its links takes (`ranksEntry`).
  Point = tuple[x, y: Key]  ## Define point of figure: across, then down.
  Piece = object  ## Define straight piece of one link drawn, between two points.
    drawn: int  ## Hold link drawn, as index into links of its layout.
    a, b: Point  ## Hold ends, left or top first; horizontal where heights match.
    arrow: Arrow  ## Hold end that carries arrowhead, if any.
    reach_a, reach_b: Reach  ## Hold where drawn line stops at each end, so joint draws once.
  Run = object  ## Define stretch along one line, from where it starts to where it finishes.
    start, finish: Key  ## Hold ends along line: across for horizontal, down for vertical.
    is_headed_start, is_headed_finish: bool  ## Tell which end carries arrowhead, if any.
    links: seq[int]  ## Hold each link whose piece runs along it, as index into links of figure.
  Drawing = object  ## Define stretch of line drawn once, with each selection that shows it.
    piece: Piece  ## Hold stretch as piece, arrowhead included; its `drawn` goes unread.
    links: seq[int]  ## Hold each link that runs along it, as index into links of figure.
    solid, dashed: seq[int]  ## Hold selections that draw it solid, and those that draw it dashed.
  Route = object  ## Define way link runs for some selections: along trunk of its card, or bus.
    link: int  ## Hold link routed, as index into links of figure.
    is_trunk: bool  ## Tell whether link joins trunk of its card, not bus of its base.
    showing: seq[int]  ## Hold selections that draw link this way.
  Vertical = object  ## Define vertical line in gap of columns: bus out of base, or trunk into card.
    is_trunk: bool  ## Tell whether line gathers links into one card, not out of one base.
    box: int  ## Hold base bus leaves, or card trunk enters.
    rank: int  ## Hold rank of layer trunk gathers from, as `ranksEntry` gives; 0 for bus.
  Box = object  ## Define one box of neighbourhood: proposal, or chip of proposals farther.
    members: seq[int]  ## Hold proposal of box, or each one chip folds, as index into layers.
    is_chip: bool  ## Tell whether box folds proposals farther than one link.
    layer: int  ## Hold layer box stands in.
    neighbour: int  ## Hold box chip stands beside, as index into boxes; -1 for proposal.
  Stack = object  ## Define height in bands: px of heads and gaps above, plus cards above.
    px: int  ## Hold px of heads and gaps between bands above.
    cards: int  ## Hold count of cards above, each one `--step-y` of `shell.html`.
  Held = object  ## Define words that one card or chip of figure holds.
    texts: seq[string]  ## Hold each text that starts line of its own, as name of proposal.
    chips: seq[string]  ## Hold words of each chip under them.
  LaidColumns = object  ## Define overview laid out in columns, before it renders.
    places: seq[Place]  ## Hold place of each card.
    routes: seq[Route]  ## Hold route of each link, with selections that show it.
    pieces: seq[Piece]  ## Hold pieces of routes, in order of their links.
  LaidBands = object  ## Define overview laid out in bands, before it renders.
    tops: seq[Stack]  ## Hold top of each card.
    heads: seq[(int, Stack)]  ## Hold top of head of each band, with its layer.
    bottom: Stack  ## Hold bottom of bands, gap under last card included.
    routes_left, routes_right: seq[Route]  ## Hold routes of each side, with selections showing it.
    pieces_left, pieces_right: seq[Piece]  ## Hold pieces of routes of each side.


# Sizes that shell sets stand here too, since build finds heights before any browser runs.
#   Suite holds widths and sizes to shell, and `drive` holds each card to what it draws.
const  # Size cards and heads by their words, in px, at narrowest width of each band of shell.
  WIDTHS_COLUMNS* = [1128, 1056, 861]
    ## List narrowest viewport of each band that draws columns, widest first.
    ##   Suites hold both lists to breakpoints of `shell.html`.
  WIDTHS_BANDS* = [380, 320]  ## List narrowest viewport of each band that draws bands.
  GAPS_COLUMNS = [56, 32, 32]  ## List gap between columns at each width, as `--gap-x` of shell.
  NAMES_COLUMNS = ["--card-wide", "--card-middle", "--card-narrow"]
    ## Name property that takes height of card at each width of columns, which shell reads.
  NAMES_BANDS = ["--card-band", "--card-band-narrow"]
    ## Name property that takes height of card at each width of bands, which shell reads.
  INSET_PAGE = 32  ## Set px that `body` of shell keeps beside page, both sides together.
  INSET_GLANCE = 40  ## Set px that summary card of proposal takes around figure, borders included.
  INSET_CARD = 26
    ## Set px that `.node` of shell takes across: 12 of padding and 1 of border, twice.
  INSET_DOWN_CARD = 18
    ## Set px that `.node` of shell takes down: 8 of padding and 1 of border, twice.
  HEIGHT_LINE = 18  ## Set height of line of text in figure, as `.layers` of shell.
  WIDTH_LETTER_HEAD = 7.2
    ## Bound mean width of letter of head.
    ##   Largest mean measured was 7.09, on 2026-12-24 in Chromium, over names and heads of pages.
  WIDTH_LETTER_NAME = 7.8
    ## Bound mean width of letter of name, which author of proposal chooses.
    ##   Name of wide letters, as `P23 Common matrix maximum`, measured 7.64 on same day.
  WIDTH_LETTER_CHIP = 6.92  ## Set width of letter of chip, whose font face has one width.
  INSET_CHIP = 14  ## Set px that padding of chip takes across, 7 twice, as `.chip` of shell.
  INSET_DOWN_CHIP = 6
    ## Set px that padding and margins of chip take down, 1 and 2 twice, by shell.
  MARGIN_CHIP = 4  ## Set px that chip keeps after it, by shell.
  MARGIN_FOOT = 2  ## Set px under last chip, by shell, which may stand in padding of card.
  GAP_CARD = 6  ## Set px between names and chips of card, and between chips across, by shell.
  GAP_CHIPS = 4  ## Set px between rows of chips, by shell.
  HEIGHT_CARD =
    INSET_DOWN_CARD + HEIGHT_LINE + GAP_CARD + HEIGHT_LINE + INSET_DOWN_CHIP - MARGIN_FOOT
    ## Set height of card of one line and one row of chips, i.e. 64; no card stands lower.

# Sizes under here that name no source are set by eye, on page in Chromium (intended).
#   `drive` fails where one of them breaks figure: head over card, short jog, or links that meet
#     (`render.nim`). `PROVENANCE.md` says what most of them buy (Layers of proposals).
const  # Size heads of bands, in px; gaps between cards take theirs from `shell.html`.
  HEIGHT_HEAD = 36
    ## Set height of head of band that holds one line, rule included.
    ##   Line of 19, since name in it is larger, 6 of padding and rule of 1, then 10 px of room.
  HEIGHT_HEAD_COLUMN = 40
    ## Set height of head of column that holds one line, rule included.
    ##   Leaves 14 px of room over first card. Set by eye (intended).
  GAP_BAND = 12
    ## Set gap after last card of band, on top of `--gap-y`, which is 12 px too.
    ##   So bands stand twice as far apart as cards of one band.
  GUTTER = 40
    ## Set px between each side of bands and cards, as `.layers-bands > .node` does.
    ##   Holds nearest lane, two lanes past it, and 4 px to edge.
  LANE_INNER = 20  ## Set px from cards to nearest lane of bands, so arrowhead has room to turn in.
  SPACING_LANE = 8  ## Set px between lanes on one side of bands, so three fit in gutter.
  COUNT_LANES = 3
    ## Set count of lanes each gutter holds, inside figure.
    ##   Page held two on each side at most, on 2026-12-18.
  SPACING_BUS = 6
    ## Set px between lines that share one gap between columns.
    ##   Leaves 4 px clear between two lines of `--line-w`, and four lines fit gap of 32 px.
  SHIFT_BUS = 4  ## Set px left of middle of gap where its lines centre, so arrowhead keeps room.
  COUNT_SEARCHED = 7
    ## Set most lines of one gap whose every order is tried; past it, base order.
    ##   One line more takes eight times tries. Page held three lines at most, on 2026-12-18.
  COUNT_ORDERS_MOST = fac(COUNT_SEARCHED)
    ## Set most orders of one gap and entries of cards after it tried together, i.e. 5040.
  COUNT_GROUPED = 8
    ## Set most lines of one group in bands whose every choice of lanes is tried.
    ##   Keeps tries of bands near those of one gap of columns, `COUNT_ORDERS_MOST`.
  COUNT_LANINGS_MOST = COUNT_LANES^COUNT_GROUPED
    ## Set most choices of lanes tried for one group of lines that meet in bands, i.e. 6561.
  EXIT_ABOVE = 9
    ## Set px over middle of card where links out leave, in columns.
    ##   Stands 16 px over `ENTRY_BELOW`, so arrowhead of link in, 8 px high, clears line out.
  ENTRY_BELOW = 7  ## Set px under middle of card where links in arrive, in columns.
  ENTRY_ABOVE_MOST = 24
    ## Set most px over middle of card where link enters, so head stays on it.
    ##   Half of lowest card is 32 px, so point stands 8 px under top, where round corner ends.
  ENTRY_HIGH = 16
    ## Set px below top of card where links in arrive, in bands.
    ##   With `EXIT_LOW`, it leaves 32 px of lowest card, so three entries stand over exit.
  SPACING_ENTRY = 12
    ## Set px between entries of one card, one for each layer its links leave.
    ##   Arrowhead is 8 px high, so two of them keep 4 px apart.
  EXIT_LOW = 16  ## Set px above bottom of card where link out leaves, in bands, as `ENTRY_HIGH`.
  COUNT_NAMED = 2
    ## Set most proposals chip names in words; past it, chip lists codes alone.
    ##   Lowest card holds two lines of names beside its padding, and not three.

const  # Name radio that clears selection, and style twin of selected card that checks it.
  ID_PICK_NONE* = "pick-none"  ## Name radio of `pick-` group whose check selects none.
  STYLE_UNPICK* = ".layers .node.unpick{display:none;background:transparent;" &
      "border-color:transparent;box-shadow:none}.layers .node a{position:relative;z-index:1}"
    ## Hide twin until its card is selected, then stand it clear over card, its link above it.
    ##   Twin takes hover border of shell's `label.node`, so selected card reads as before.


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
  ## Name radio that selects proposal for reading, as `pick-cayley-derivation`.
  "pick-" & proposal.name


func selectorPicked*(proposal: Proposal): string =
  ## Select what each section of form holds while `proposal` is selected, for name after it.
  ##   Radios open form, so sibling rule reads them. `body:has()` would walk whole page for each
  ##     proposal at each click (PROVENANCE.md, Costs of pages).
  "#" & idPick(proposal) & ":checked~section "


func nameShort*(proposal: Proposal): string =
  ## Name proposal in words of its directory, as `Basis set forms`.
  result = proposal.name.replace('-', ' ')
  if result.len > 0: result[0] = result[0].toUpperAscii


func initLayers*(proposals: openArray[Proposal]): Layers =
  ## Lay out undecided proposals in layers, and keep each link no longer path implies.

  # Read undecided proposals and links between them, in number order.
  result.proposals = proposals.filterIt(not it.isFrozen)
  result.proposals.sort(proc (a, b: Proposal): int = cmp(a.number, b.number))
  let count = result.proposals.len
  var bases = newSeq[seq[int]](count)
  for index, proposal in result.proposals:
    for at, other in result.proposals:
      if other.name in proposal.builds_on: bases[index].add at

  # Close links over paths, so `is_under` answers in one read.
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
  ## Tell whether one of `a` and `b` builds on other, through any path, or they are one.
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
  ##   Line stops `--arrow-w` short of headed end, where arrowhead of `shell.html` starts.
  ##     So line hides no point of head, and its tip meets card.
  let (ending, start, shortening) = case arrow
    of Arrow.None: ("", x_from, "")
    of Arrow.Right: (" arrow-right", x_from, " - var(--arrow-w)")
    of Arrow.Left: (" arrow-left", x_from & " + var(--arrow-w)", " - var(--arrow-w)")
  "<i class=\"segment h" & ending & "\"" & attributes & " style=\"left: calc(" & start &
      "); width: calc((" & x_to & ") - (" & x_from & ")" & shortening & "); top: calc(" & y &
      ")\"></i>"


func htmlVertical(x, y_from, y_to: string; attributes: string): string =
  ## Draw vertical piece of link at `x`, from `y_from` down to `y_to`.
  "<i class=\"segment v\"" & attributes & " style=\"left: calc(" & x & "); top: calc(" & y_from &
      "); height: calc((" & y_to & ") - (" & y_from & "))\"></i>"


func cssAcross(layout: Layout; key: Key): string =
  ## Render key across figure as `calc()` term of its layout.
  case layout
  of Layout.Columns:
    case key[1]
    of 0: xLeft(key[0])
    of 1: xRight(key[0])
    else: xGap(key[0], key[2])
  of Layout.Bands: (if key[0] == 0: $key[1] & "px" else: "100% - " & $(-key[1]) & "px")


func cssDown(layout: Layout; key: Key): string =
  ## Render key down figure as `calc()` term of its layout.
  case layout
  of Layout.Columns: yLevel(Level(key: key[0], offset: key[1]))
  of Layout.Bands:
    yBand(Stack(px: key[2], cards: key[0])) &
        (if key[1] == 0: " + " & $ENTRY_HIGH & "px" else: " + var(--card-h) - " & $EXIT_LOW & "px")


func termReach(reach: Reach; is_finish: bool): string =
  ## Render where drawn line stops past end, as `calc()` term on its point.
  ##   Term moves end half of `--line-w` of `shell.html`: into piece where short, out where past.
  case reach
  of Reach.Flush: ""
  of Reach.Short: (if is_finish: " - " else: " + ") & "var(--line-w) / 2"
  of Reach.Past: (if is_finish: " + " else: " - ") & "var(--line-w) / 2"


func htmlPiece(layout: Layout; piece: Piece; attributes: string): string =
  ## Draw piece in its layout: horizontal where its ends share height, else vertical.
  ##   Each end stops where its reach gives, so joint of two lines draws its square once.
  if piece.a.y == piece.b.y:
    htmlHorizontal(
      cssAcross(layout, piece.a.x) & termReach(piece.reach_a, is_finish = false),
      cssAcross(layout, piece.b.x) & termReach(piece.reach_b, is_finish = true),
      cssDown(layout, piece.a.y),
      piece.arrow,
      attributes,
    )
  else:
    htmlVertical(
      cssAcross(layout, piece.a.x),
      cssDown(layout, piece.a.y) & termReach(piece.reach_a, is_finish = false),
      cssDown(layout, piece.b.y) & termReach(piece.reach_b, is_finish = true),
      attributes,
    )


func htmlHop(layout: Layout; point: Point; attributes: string): string =
  ## Draw gap in horizontal line at crossing: patch of page's colour, centred on point.
  "<i class=\"hop\"" & attributes & " style=\"left: calc(" & cssAcross(layout, point.x) &
      "); top: calc(" & cssDown(layout, point.y) & ")\"></i>"


func addPiece(pieces: var seq[Piece]; drawn: int; a, b: Point; is_headed = false) =
  ## Add piece of link drawn from `a` to `b`, left or top end first; none where they meet.
  ##   Headed piece carries arrowhead at `b`.
  if a == b: return
  let arrow =
    if not is_headed: Arrow.None
    elif a < b: Arrow.Right
    else: Arrow.Left
  pieces.add Piece(drawn: drawn, a: min(a, b), b: max(a, b), arrow: arrow)


func isAcross(piece: Piece): bool = piece.a.y == piece.b.y
  ## Tell whether piece runs across figure, not down it.


func along(piece: Piece): (Key, Key) =
  ## Give ends of piece along its line: across for horizontal, down for vertical.
  if piece.isAcross: (piece.a.x, piece.b.x) else: (piece.a.y, piece.b.y)


func runsJoined(pieces: openArray[Piece]; routes: openArray[int]): seq[Run] =
  ## Join pieces of one line that overlap or meet into runs, each with its links and arrowheads.
  ##   `routes` gives link of each route piece draws.
  for piece in pieces.sortedByIt(along(it)):
    let (start, finish) = along(piece)
    if result.len == 0 or start > result[^1].finish: result.add Run(start: start, finish: finish)
    result[^1].finish = max(result[^1].finish, finish)
    if routes[piece.drawn] notin result[^1].links: result[^1].links.add routes[piece.drawn]
  for run in result.mitems:
    run.links.sort
    for piece in pieces:
      let (start, finish) = along(piece)
      if piece.arrow == Arrow.Left and start == run.start: run.is_headed_start = true
      if piece.arrow == Arrow.Right and finish == run.finish: run.is_headed_finish = true


func runsUncovered(
  run: Run; covers: openArray[Run]; pieces: openArray[Piece]; routes: openArray[int]
): seq[Run] =
  ## Cut from run each stretch `covers` holds, so dashed line stops where solid one runs.
  ##   Part keeps arrowhead at end it keeps, and links of `pieces` that run along it.
  result = @[run]
  for cover in covers:
    var kept: seq[Run]
    for part in result:
      if cover.finish <= part.start or part.finish <= cover.start:
        kept.add part
        continue
      if part.start < cover.start:
        kept.add Run(start: part.start, finish: cover.start, is_headed_start: part.is_headed_start)
      if cover.finish < part.finish:
        kept.add Run(start: cover.finish, finish: part.finish,
            is_headed_finish: part.is_headed_finish)
    result = kept
  for part in result.mitems:
    for piece in pieces:
      let (start, finish) = along(piece)
      if start < part.finish and part.start < finish and routes[piece.drawn] notin part.links:
        part.links.add routes[piece.drawn]
    part.links.sort


func sidesCovered(runs: openArray[(Run, bool)]; along: Key): (bool, bool) =
  ## Tell whether runs of one line cover it before `along`, and after it.
  for (run, _) in runs:
    if run.start < along and along <= run.finish: result[0] = true
    if run.start <= along and along < run.finish: result[1] = true


func reachJoint(
  runs: Table[(bool, Key), seq[(Run, bool)]]; line: (bool, Key); along: Key
): Reach =
  ## Stop end of run at `along` where joint there gives its square, so square draws once.
  ##   Line through joint takes square; else vertical does, as corner.
  ##   End where own line runs on, or no line meets, stays on its point.
  let
    (is_across, at) = line
    (before, after) = sidesCovered(runs[line], along)
    (meeting_before, meeting_after) =
      sidesCovered(runs.getOrDefault((not is_across, along)), at)
  if (before and after) or not (meeting_before or meeting_after): Reach.Flush
  elif is_across or (meeting_before and meeting_after): Reach.Short
  else: Reach.Past


func drawingsMerged(
  pieces: openArray[Piece];
  routes: openArray[int];
  showing, solid: openArray[seq[int]];
): seq[Drawing] =
  ## Draw each stretch of line once for each selection, so links along one line share one drawing.
  ##   `routes` gives link of each route pieces draw; `showing` and `solid` give its selections.
  ##   Selection draws solid where solid piece runs, and dashed on rest, so dash keeps one phase.
  ##   Selections that draw one stretch alike, along same links, share its drawing.
  ##     So drawing names links each selection draws along it, as `drive` reads them.
  ##   Each end stops where joint gives its square (`reachJoint`), so joint draws once.
  var
    selections: seq[int]
    found: Table[(Piece, seq[int]), int]  # Stretch with its ends and links, to its drawing.
  for list in showing:
    for selection in list:
      if selection notin selections: selections.add selection
  for selection in selections.sorted:
    # Gather pieces selection shows on each line, dashed apart from solid.
    var lines: Table[(bool, Key), array[bool, seq[Piece]]]  # Line, to dashed and solid pieces.
    for piece in pieces:
      if selection notin showing[piece.drawn]: continue
      let line = if piece.isAcross: (true, piece.a.y) else: (false, piece.a.x)
      lines.mgetOrPut(line, [newSeq[Piece](), newSeq[Piece]()])[
        selection in solid[piece.drawn]
      ].add piece

    # Join pieces of each kind into runs, and cut dashed runs where solid ones run.
    var runs: Table[(bool, Key), seq[(Run, bool)]]  # Line, to each run on it and its solidity.
    for line, kinds in lines:
      let solids = runsJoined(kinds[true], routes)
      runs[line] = solids.mapIt((it, true))
      for run in runsJoined(kinds[false], routes):
        for part in runsUncovered(run, solids, kinds[false], routes): runs[line].add (part, false)

    # Draw each run, its ends stopped where joints give their squares.
    for line in toSeq(runs.keys).sorted:
      let (is_across, at) = line
      for (run, is_solid) in runs[line]:
        let
          (a, b) =
            if is_across: ((x: run.start, y: at), (x: run.finish, y: at))
            else: ((x: at, y: run.start), (x: at, y: run.finish))
          arrow =
            if run.is_headed_finish: Arrow.Right
            elif run.is_headed_start: Arrow.Left
            else: Arrow.None
          piece = Piece(drawn: -1, a: a, b: b, arrow: arrow,
              reach_a: reachJoint(runs, line, run.start),
              reach_b: reachJoint(runs, line, run.finish))
        if (piece, run.links) notin found:
          found[(piece, run.links)] = result.len
          result.add Drawing(piece: piece, links: run.links)
        let index = found[(piece, run.links)]
        if is_solid: result[index].solid.add selection else: result[index].dashed.add selection


func routesShown(
  links: openArray[(int, int)];
  columns: openArray[int];
  is_trunk, is_joinable: openArray[bool];
  showing: openArray[seq[int]];
): seq[Route] =
  ## Route each link drawn along trunk of its card where selection draws other link of that trunk.
  ##   Else link rides bus of its base, so lines out of one base leave as one line.
  ##   `is_joinable` tells whether link of trunk may ride bus; else it keeps route `is_trunk` gives.
  ##     Link alone of its base keeps that route too, since it leaves as one line on trunk.
  ##   Link no selection draws takes no route.
  for at, (base, built) in links:
    if showing[at].len == 0: continue
    if not is_joinable[at] or links.countIt(it[0] == base) == 1:
      result.add Route(link: at, is_trunk: is_trunk[at], showing: showing[at])
      continue
    let
      partners = toSeq(0..<links.len).filterIt(it != at and links[it][1] == built and
          columns[links[it][0]] == columns[base])
      joined = showing[at].filterIt((let selection = it; partners.anyIt(selection in showing[it])))
      alone = showing[at].filterIt(it notin joined)
    if joined.len > 0: result.add Route(link: at, is_trunk: true, showing: joined)
    if alone.len > 0: result.add Route(link: at, showing: alone)


func isSharing(ends: openArray[(int, int)]; columns: openArray[int]; a, b: int): bool =
  ## Tell whether links drawn `a` and `b` may share line: one base, or one card and layer of bases.
  ##   `columns` holds layer of each box, so links of one layer into card join, as #1481D7 rules.
  let (p, q) = (ends[a], ends[b])
  p[0] == q[0] or (p[1] == q[1] and columns[p[0]] == columns[q[0]])


func crossings(pieces: openArray[Piece]): seq[(Point, int, int)] =
  ## List each crossing of two links, inside both pieces: point, link across, link down.
  ##   Links of one base, or of one card, cross as any two do, so pair counts (#1481D9 rejected).
  for h in pieces:
    if h.a.y != h.b.y: continue
    for v in pieces:
      if v.a.x != v.b.x or v.drawn == h.drawn: continue
      if h.a.x < v.a.x and v.a.x < h.b.x and v.a.y < h.a.y and h.a.y < v.b.y:
        result.add ((x: v.a.x, y: h.a.y), h.drawn, v.drawn)


func overlaps(
  pieces: openArray[Piece];
  ends: openArray[(int, int)];
  columns: openArray[int];
  showing: openArray[seq[int]];
): int =
  ## Count pairs of pieces of links that may not share line, and share stretch of one line.
  ##   Pair counts only where one selection shows both links, as lanes of bands share by it.
  for i in 0..<pieces.len:
    let p = pieces[i]
    for j in i + 1 ..< pieces.len:
      let
        q = pieces[j]
        is_along =
          if p.isAcross: q.isAcross and p.a.y == q.a.y and max(p.a.x, q.a.x) < min(p.b.x, q.b.x)
          else: not q.isAcross and p.a.x == q.a.x and max(p.a.y, q.a.y) < min(p.b.y, q.b.y)
      if not is_along: continue
      if isSharing(ends, columns, p.drawn, q.drawn): continue
      if showing[p.drawn].anyIt(it in showing[q.drawn]): inc result


func hopsDrawn(pieces: openArray[Piece]; showing: openArray[seq[int]]): seq[(Point, seq[int])] =
  ## Give gap to each crossing: its point, and each selection that shows both links, but no turn.
  ##   `showing` lists, for each link drawn, selections that show it.
  ##   Piece shown that ends at point turns there, so line reads as junction and needs no gap.
  var ending: Table[Point, seq[int]]  # Point, to links drawn with piece that ends there.
  for piece in pieces:
    ending.mgetOrPut(piece.a, @[]).add piece.drawn
    ending.mgetOrPut(piece.b, @[]).add piece.drawn
  var gaps: Table[Point, seq[int]]  # Point, to selections that show its gap.
  for (point, across, down) in crossings(pieces):
    let turning = ending.getOrDefault(point).mapIt(showing[it]).concat
    for selection in showing[across]:
      if selection in showing[down] and selection notin turning:
        gaps.mgetOrPut(point, @[]).add selection
  for point in toSeq(gaps.keys).sorted: result.add (point, gaps[point].deduplicate.sorted)


func crossingsShown(pieces: openArray[Piece]; showing: openArray[seq[int]]): int =
  ## Count crossings selections show, once for each selection that shows one, as cost of layout.
  for (_, chosen) in hopsDrawn(pieces, showing): result += chosen.len


func trunks(columns: openArray[int]; links: openArray[(int, int)]): seq[bool] =
  ## Tell, for each link, whether trunk joins it with others into its card from layer of its base.
  for (base, built) in links:
    result.add links.countIt(it[1] == built and columns[it[0]] == columns[base]) >= 2


func ranksEntry(columns: openArray[int]; links: openArray[(int, int)]): seq[int] =
  ## Rank link among layers its card takes links from, nearest 0, so each layer enters apart.
  for (base, built) in links:
    let nearer = links.filterIt(it[1] == built and columns[it[0]] > columns[base])
    result.add nearer.mapIt(columns[it[0]]).deduplicate.len


func trunksColumns(places: openArray[Place], links: openArray[(int, int)]): seq[bool] =
  ## Tell, for each link, whether it runs into trunk: one of two or more from one layer, or skip.
  ##   Link that skips takes trunk alone, so it joins no line of layer before card (#1481D7).
  result = trunks(places.mapIt(it.column), links)
  for at, (base, built) in links:
    if places[built].column > places[base].column + 1: result[at] = true


func straights(places: openArray[Place]; links: openArray[(int, int)]): seq[bool] =
  ## Tell, for each box, whether link from base in its row of layer before runs straight into it.
  result = newSeq[bool](places.len)
  for (base, built) in links:
    if places[built].column == places[base].column + 1 and places[built].row == places[base].row:
      result[built] = true


func stackDefault(links: openArray[(int, int)]; ranks: openArray[int]; card: int): seq[int] =
  ## Give ranks of layers card takes links from, farthest first, as order of entries, top first.
  toSeq(0..<links.len).filterIt(links[it][1] == card).mapIt(ranks[it]).deduplicate.sorted(
    SortOrder.Descending
  )


func heightsEntry(stack: openArray[int]; is_straight: bool): seq[int] =
  ## Give px under middle of card of each entry of stack, top first, `SPACING_ENTRY` px apart.
  ##   Straight one, of rank 0, keeps height of exit of its base, so it runs straight (#1481D5).
  ##   Else lowest stands `ENTRY_BELOW` px under middle, so line rising to it takes no short jog.
  let at = stack.find(0)
  for position in 0..<stack.len:
    result.add(
      if is_straight: -EXIT_ABOVE + SPACING_ENTRY * (position - at)
      else: ENTRY_BELOW - SPACING_ENTRY * (stack.len - 1 - position)
    )


func stacksFitting(stack: seq[int]; is_straight: bool): seq[seq[int]] =
  ## List orders of entries of card whose heights stay on card and over its lowest entry.
  ##   Default order comes first, where it fits; where none fits, it stands alone.
  var order = stack.sorted
  while true:
    if heightsEntry(order, is_straight).allIt(it in -ENTRY_ABOVE_MOST..ENTRY_BELOW):
      if order == stack: result.insert(order, 0) else: result.add order
    if not order.nextPermutation: break
  if result.len == 0: result = @[stack]


func entriesColumns(
  places: openArray[Place];
  links: openArray[(int, int)];
  ranks: openArray[int];
  stacks: Table[int, seq[int]];
): seq[Level] =
  ## Place where each link enters its card, by order of its entries that `stacks` gives, top first.
  ##   Card `stacks` lacks takes `stackDefault`: each layer farther `SPACING_ENTRY` px higher.
  let is_straight = straights(places, links)
  for at, (base, built) in links:
    let
      stack = stacks.getOrDefault(built, stackDefault(links, ranks, built))
      heights = heightsEntry(stack, is_straight[built])
    result.add levelCentre(places[built].row, heights[stack.find(ranks[at])])


func verticalsColumns(
  places: openArray[Place];
  links: openArray[(int, int)];
  is_trunk: openArray[bool];
  ranks: openArray[int];
): Table[int, seq[Vertical]] =
  ## Gather lines of each gap, keyed by column before it: buses by row, then trunks by row.
  ##   Base takes bus where it links to card with no trunk, or skips column.
  for at, (base, built) in links:
    let is_skipping = places[built].column > places[base].column + 1
    if is_skipping or not is_trunk[at]:
      result.mgetOrPut(places[base].column, @[]).add Vertical(box: base)
    if is_trunk[at]:
      let trunk = Vertical(is_trunk: true, box: built, rank: ranks[at])
      result.mgetOrPut(places[built].column - 1, @[]).add trunk
  for list in result.mvalues:
    list = list.deduplicate.mapIt((it.is_trunk, places[it.box].row, it.box, it.rank)).sorted.mapIt(
      Vertical(is_trunk: it[0], box: it[2], rank: it[3])
    )


func piecesColumns(
  places: openArray[Place];
  links: openArray[(int, int)];
  is_trunk: openArray[bool];
  ranks: openArray[int];
  entries: openArray[Level];
  orders: Table[int, seq[Vertical]];
): seq[Piece] =
  ## Route each link through lines of gaps: along bus of its base, or into trunk of its card.
  ##   Link leaves `EXIT_ABOVE` px over middle of base, and enters card at its own entry.
  ##   Link that skips column runs in gap under row of card, so it crosses no card, into trunk.

  func across(orders: Table[int, seq[Vertical]]; gap: int; line: Vertical): Key =
    ## Place line by its order in gap, `SPACING_BUS` px apart, `SHIFT_BUS` px left of middle.
    let list = orders[gap]
    (gap, 2, SPACING_BUS * (2 * list.find(line) - (list.len - 1)) div 2 - SHIFT_BUS)

  func down(level: Level): Key = (level.key, level.offset, 0)
    ## Place height of level of columns.

  for at, (base, built) in links:
    let
      (base_place, built_place) = (places[base], places[built])
      is_skipping = built_place.column > base_place.column + 1
      trunk = Vertical(is_trunk: true, box: built, rank: ranks[at])
      line = if is_trunk[at] and not is_skipping: trunk else: Vertical(box: base)
      first = across(orders, base_place.column, line)
      (exit, entry) = (down(levelCentre(base_place.row, -EXIT_ABOVE)), down(entries[at]))
      into = (x: (built_place.column, 0, 0), y: entry)
    result.addPiece(at, (x: (base_place.column, 1, 0), y: exit), (x: first, y: exit))
    if not is_skipping:
      result.addPiece(at, (x: first, y: exit), (x: first, y: entry))
      result.addPiece(at, (x: first, y: entry), into, is_headed = true)
      continue
    let
      under = down(levelUnder(built_place.row))
      last = across(orders, built_place.column - 1, trunk)
    result.addPiece(at, (x: first, y: exit), (x: first, y: under))
    result.addPiece(at, (x: first, y: under), (x: last, y: under))
    result.addPiece(at, (x: last, y: under), (x: last, y: entry))
    result.addPiece(at, (x: last, y: entry), into, is_headed = true)


iterator picks(counts: seq[int]): seq[int] =
  ## Yield each choice of one option from each list of `counts` options, first option first.
  var pick = newSeq[int](counts.len)
  while true:
    yield pick
    var at = 0
    while at < counts.len:
      inc pick[at]
      if pick[at] < counts[at]: break
      pick[at] = 0
      inc at
    if at == counts.len: break


func ordersColumns(
  places: openArray[Place];
  links: openArray[(int, int)];
  is_trunk: openArray[bool];
  ranks: openArray[int];
  showing: openArray[seq[int]];
): (Table[int, seq[Vertical]], Table[int, seq[int]]) =
  ## Order lines of each gap, and entries of cards after it, for fewest overlaps, then crossings.
  ##   Return order of lines of each gap, and order of entries, top first, of each card it set.
  ##   Order of gap and of entries after it change pieces in that gap alone, so gaps order apart.
  ##     Each try costs those pieces alone, since cost of every other one stands still.
  ##   Card picks order of its entries with gap, as rejection of #1481D9 asks.
  ##     So line from above can enter over line rising from below, and neither crosses other.
  ##   Past `COUNT_ORDERS_MOST` tries, entries keep `stackDefault`; past `COUNT_SEARCHED` lines,
  ##     gap keeps base order too.
  ##   Tie goes to fewest cards whose entries leave `stackDefault`, then to first order tried.
  var
    orders = verticalsColumns(places, links, is_trunk, ranks)
    stacks: Table[int, seq[int]]
  let (columns, is_straight) = (places.mapIt(it.column), straights(places, links))
  for gap in toSeq(orders.keys).sorted:
    let base = orders[gap]
    if base.len > COUNT_SEARCHED: continue

    # Gather each card after gap that takes two layers or more, and orders of its entries that fit.
    var
      cards: seq[int]
      choices: seq[seq[seq[int]]]  # Card, to orders of its entries it may take.
    for card in 0..<places.len:
      let stack = stackDefault(links, ranks, card)
      if places[card].column != gap + 1 or stack.len < 2: continue
      cards.add card
      choices.add stacksFitting(stack, is_straight[card])
    if toSeq(1..base.len).foldl(a * b, 1) * choices.foldl(a * b.len, 1) > COUNT_ORDERS_MOST:
      choices = choices.mapIt(@[it[0]])

    # Try every order of lines with every order of entries, and keep first of least cost.
    var
      order = toSeq(0..<base.len)
      best = (int.high, int.high, int.high)
      tried = orders
      stacks_tried = stacks
      chosen = (base, cards.mapIt(stacks_tried.getOrDefault(it)))
    while true:
      tried[gap] = order.mapIt(base[it])
      for pick in picks(choices.mapIt(it.len)):
        for at, card in cards: stacks_tried[card] = choices[at][pick[at]]
        let
          entries = entriesColumns(places, links, ranks, stacks_tried)
          pieces = piecesColumns(places, links, is_trunk, ranks, entries, tried).filterIt(
            it.b.x > (gap, 1, 0) and it.a.x < (gap + 1, 0, 0))
          overlapping = overlaps(pieces, links, columns, showing)
        if overlapping > best[0]: continue
        let
          moved = toSeq(0..<cards.len).countIt(pick[it] != 0)
          cost = (overlapping, crossingsShown(pieces, showing), moved)
        if cost < best: (best, chosen) = (cost, (tried[gap], cards.mapIt(stacks_tried[it])))
      if not order.nextPermutation: break
    orders[gap] = chosen[0]
    for at, card in cards: stacks[card] = chosen[1][at]
  (orders, stacks)


func piecesBands(
  tops: openArray[Stack];
  links: openArray[(int, int)];
  side: Side;
  lanes: openArray[int];
  ranks: openArray[int];
): seq[Piece] =
  ## Route each link down its lane on `side` of bands: out low from base, in high to card.
  ##   Links into one card from one layer enter at one height, so they meet under one arrowhead.
  ##     Each layer farther enters `SPACING_ENTRY` px lower, under its own (#1481D7).
  for at, (base, built) in links:
    let
      reach = GUTTER - LANE_INNER - SPACING_LANE * lanes[at]  # Lane, from edge of figure.
      (lane, edge) =
        if side == Side.Left: ((0, reach, 0), (0, GUTTER, 0))
        else: ((1, -reach, 0), (1, -GUTTER, 0))
      exit = (tops[base].cards, 1, tops[base].px)
      entry = (tops[built].cards, 0, tops[built].px + SPACING_ENTRY * ranks[at])
    result.addPiece(at, (x: edge, y: exit), (x: lane, y: exit))
    result.addPiece(at, (x: lane, y: exit), (x: lane, y: entry))
    result.addPiece(at, (x: lane, y: entry), (x: edge, y: entry), is_headed = true)


func groupsMeeting(
  lines: openArray[(int, int, int)]; meeting: HashSet[((int, int, int), (int, int, int))]
): seq[seq[(int, int, int)]] =
  ## Gather lines into groups, each line with every line it meets through others, in order given.
  var grouped: HashSet[(int, int, int)]
  for first in lines:
    if first in grouped: continue
    var group = @[first]
    grouped.incl first
    var at = 0
    while at < group.len:
      for line in lines:
        if line notin grouped and (min(line, group[at]), max(line, group[at])) in meeting:
          group.add line
          grouped.incl line
      inc at
    result.add group


func isLaningFit(
  group: openArray[(int, int, int)];
  lane_of: Table[(int, int, int), int];
  meeting: HashSet[((int, int, int), (int, int, int))];
): bool =
  ## Tell whether no two lines of group that meet share lane, but outer lane, which overflow takes.
  for a in group:
    for b in group:
      if a < b and (a, b) in meeting and lane_of[a] == lane_of[b] and lane_of[a] < COUNT_LANES - 1:
        return false
  true


func lanesBands(
  tops: openArray[Stack];
  links: openArray[(int, int)];
  columns: openArray[int];
  shown: openArray[seq[int]];
  ranks: openArray[int];
  is_trunk: openArray[bool];
  side: Side;
): seq[int] =
  ## Give each link lane on one side of bands: bus of its base, or trunk of its card and layer.
  ##   `shown` lists, for each selection, links it draws on this side, as index into `links`.
  ##   `is_trunk` tells which links take trunk (`routesShown`); one link may stand twice in `links`.
  ##   Trunk gathers two or more links into one card from one layer, so they join at first exit.
  ##   Two lines meet where one selection draws links of both, and their runs down side overlap.
  ##     Run of line spans from its highest exit to its lowest entry among links drawn.
  ##   Line first takes lowest lane no line it meets holds, latest start first, to `COUNT_LANES`.
  ##     So run that starts later stands nearer cards.
  ##   Each group of lines that meet then takes lanes of fewest overlaps, then crossings shown.
  ##     So lanes cross fewest lines selections show (#1481D9 rejected).
  ##     Group past `COUNT_LANINGS_MOST` choices keeps first lanes; tie keeps them too.

  # Name line each link runs down: trunk as (1, card, layer), bus as (0, base, 0).
  let
    lines = toSeq(0..<links.len).mapIt(
      if is_trunk[it]: (1, links[it][1], columns[links[it][0]]) else: (0, links[it][0], 0)
    )

  # Find lines one selection draws with runs that overlap, and where each line starts.
  var
    meeting: HashSet[((int, int, int), (int, int, int))]  # Pairs of lines, lesser first, that meet.
    starts: Table[(int, int, int), int]  # Line, to cards above its highest exit.
  for at, (base, built) in links:
    starts[lines[at]] = min(starts.getOrDefault(lines[at], int.high), tops[base].cards)
  for drawn in shown:
    var runs: Table[(int, int, int), (int, int)]  # Line, to keys of highest exit and lowest entry.
    for at in drawn:
      let
        (base, built) = links[at]
        run = runs.getOrDefault(lines[at], (int.high, 0))
      runs[lines[at]] =
        (min(run[0], 3 * tops[base].cards + 2), max(run[1], 3 * tops[built].cards + 1))
    for a, run_a in runs:
      for b, run_b in runs:
        if a < b and run_a[0] < run_b[1] and run_b[0] < run_a[1]: meeting.incl (a, b)

  # Give lanes, latest start first, each lowest lane no line it meets holds.
  let order = toSeq(starts.pairs).mapIt((it[1], it[0])).sorted(SortOrder.Descending).mapIt(it[1])
  var lane_of: Table[(int, int, int), int]
  for line in order:
    var lane = 0
    while lane < COUNT_LANES - 1 and toSeq(lane_of.pairs).anyIt(it[1] == lane and
        (min(line, it[0]), max(line, it[0])) in meeting): inc lane
    lane_of[line] = lane

  # Try each choice of lanes of each group that meets, and keep first of least cost.
  #   Lines of two groups never show runs that overlap together, so lanes of one cross no other.
  #     So each try lays links of its own group alone.
  var showing = newSeq[seq[int]](links.len)  # Link, to selections that draw it on this side.
  for selection, drawn in shown:
    for at in drawn: showing[at].add selection
  for group in groupsMeeting(order, meeting):
    if group.len < 2 or toSeq(1..group.len).foldl(a * COUNT_LANES, 1) > COUNT_LANINGS_MOST:
      continue
    let
      own = toSeq(0..<links.len).filterIt(lines[it] in group)
      (links_own, ranks_own) = (own.mapIt(links[it]), own.mapIt(ranks[it]))
      showing_own = own.mapIt(showing[it])
    var
      chosen = lane_of
      best = (int.high, int.high)
      tried = lane_of
    for pick in picks(group.mapIt(COUNT_LANES)):
      for at, line in group: tried[line] = pick[at]
      if tried != lane_of and not isLaningFit(group, tried, meeting): continue
      let
        pieces = piecesBands(tops, links_own, side, own.mapIt(tried[lines[it]]), ranks_own)
        overlapping = overlaps(pieces, links_own, columns, showing_own)
      if overlapping > best[0]: continue
      let cost = (overlapping, crossingsShown(pieces, showing_own))
      if cost < best or (cost == best and tried == lane_of): (best, chosen) = (cost, tried)
    lane_of = chosen
  lines.mapIt(lane_of[it])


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



#[ Heights ]#

func linesWrapped(text: string; width_letter, width: float): int =
  ## Count lines that text takes in width, broken at its spaces; longer word breaks anywhere.
  result = 1
  var filled = 0.0
  for word in text.splitWhitespace:
    let
      length = width_letter * float(word.runeLen)
      spaced = if filled > 0: filled + width_letter + length else: length
    if spaced <= width:
      filled = spaced
      continue
    if filled > 0: inc result
    let whole = int(ceil(length / width)) - 1  # Lines that word fills before its last one.
    result += whole
    filled = length - float(whole) * width


func heightCard(held: Held, width: float): int =
  ## Give height of card of width that shows all its words: each text, then rows of its chips.
  ##   Card of one line and one row of chips takes `HEIGHT_CARD`, and none takes less.
  let inner = width - INSET_CARD
  var lines = 0
  for text in held.texts: lines += linesWrapped(text, WIDTH_LETTER_NAME, inner)

  # Fill rows with chips, each as wide as its words, or as card where they wrap inside it.
  var
    heights: seq[int]
    filled = 0.0
  for chip in held.chips:
    let
      whole = WIDTH_LETTER_CHIP * float(chip.runeLen) + INSET_CHIP
      taken = min(whole, inner - MARGIN_CHIP) + MARGIN_CHIP
      lines_chip = linesWrapped(chip, WIDTH_LETTER_CHIP, inner - MARGIN_CHIP - INSET_CHIP)
      height = HEIGHT_LINE * lines_chip + INSET_DOWN_CHIP
    if heights.len == 0 or filled + GAP_CARD + taken > inner:
      heights.add height
      filled = taken
    else:
      heights[^1] = max(heights[^1], height)
      filled += GAP_CARD + taken
  max(HEIGHT_CARD, INSET_DOWN_CARD + HEIGHT_LINE * lines +
      (if heights.len > 0: GAP_CARD + heights.sum + GAP_CHIPS * heights.high - MARGIN_FOOT else: 0))


func heightsColumns(held: openArray[Held]; count_columns, inset: int): string =
  ## Write height of tallest card at each width of columns, as properties that shell reads.
  for index, name in NAMES_COLUMNS:
    let width = float(WIDTHS_COLUMNS[index] - INSET_PAGE - inset - (count_columns - 1) *
        GAPS_COLUMNS[index]) / float(count_columns)
    result.add "; " & name & ": " & $held.mapIt(heightCard(it, width)).max & "px"


func heightsBands(held: openArray[Held]; inset: int): string =
  ## Write height of tallest card at each width of bands, as properties that shell reads.
  for index, name in NAMES_BANDS:
    let width = float(WIDTHS_BANDS[index] - INSET_PAGE - inset - 2 * GUTTER)
    result.add name & ": " & $held.mapIt(heightCard(it, width)).max & "px; "


func linesHead(heads: openArray[string], width: int): int =
  ## Count lines of longest head of figure, at narrowest width of its layout.
  for head in heads: result = max(result, linesWrapped(head, WIDTH_LETTER_HEAD, float(width)))


func heightHeadBand(heads: openArray[string], inset: int): int =
  ## Give height of each head of bands, which grows by its lines.
  let lines = linesHead(heads, WIDTHS_BANDS[^1] - INSET_PAGE - inset - 2 * GUTTER)
  HEIGHT_HEAD + HEIGHT_LINE * (lines - 1)


func heightHeadColumn(heads: openArray[string]; count_columns, inset: int): int =
  ## Give height of each head of columns, which grows by its lines.
  let lines = linesHead(heads, (WIDTHS_COLUMNS[^1] - INSET_PAGE - inset - (count_columns - 1) *
      GAPS_COLUMNS[^1]) div count_columns)
  HEIGHT_HEAD_COLUMN + HEIGHT_LINE * (lines - 1)



#[ Cards And Heads ]#

func chipsNeeds(proposals: openArray[Proposal], proposal: Proposal): seq[(string, string)] =
  ## Say what proposal needs and how many it blocks if rejected, each with kind of its chip.
  let
    needs = proposals.filterIt(it.name in proposal.builds_on and not it.isImplemented)
    count_blocks = dependents(proposals, proposal).len
  if needs.len > 0: result.add (textNeeds(needs.mapIt(it.citation).join(", ")), "")
  if count_blocks > 0: result.add (textBlocks(count_blocks), "status")
  elif needs.len == 0: result.add (words(Message.BlocksNone), "")


func htmlChips(proposals: openArray[Proposal], proposal: Proposal): string =
  ## Render what proposal needs and how many it blocks if rejected, as chips.
  for (text, kind) in chipsNeeds(proposals, proposal): result.add chip(text, kind)


func held(proposals: openArray[Proposal], proposal: Proposal): Held =
  ## List words that card of proposal holds.
  Held(
    texts: @[proposal.citation & " " & nameShort(proposal)],
    chips: chipsNeeds(proposals, proposal).mapIt(it[0]),
  )


func htmlName(proposal: Proposal; cited: string): string =
  ## Render citation and short name of proposal, as first line of card.
  "<span class=\"name\"><b>" & cited & "</b> " & toData(escapeHtml(nameShort(proposal))) &
      "</span>"


func title(proposal: Proposal): string =
  ## Give citation and whole title of proposal, as hover over card reads it.
  toData(escapeHtml(proposal.citation & ": " & proposal.title.replace("`", "")))


func wordsLayer(is_this, has_base, has_built, has_chip: bool): string =
  ## Name what column of neighbourhood holds, after its layer.
  if is_this: words(Message.LayerThis)
  elif has_base: words(Message.LayerBases)
  elif has_built: words(Message.LayerDependents)
  elif has_chip: words(Message.LayerFarther)
  else: ""


func wordsBefore(layer: int): string =
  ## Say what layer of overview waits on: nothing for first, else layer before it.
  if layer == 0: words(Message.LayerFirst) else: textAfterLayer(layer - 1)


func textHead(layer: int; words_layer: string): string =
  ## Give text of head of column or band, by which its height is found.
  textLayer(layer) & (if words_layer.len > 0: " · " & words_layer else: "")


func textsHead(layers: Layers): seq[string] =
  ## Give text of head of each layer of overview.
  toSeq(0..max(layers.layers)).mapIt(textHead(it, wordsBefore(it)))


func htmlHead(layer: int; words_layer, position: string): string =
  ## Render head of column or band: its layer, from zero as Architect ruled, and what it holds.
  let name = textLayer(layer)
  "<div class=\"layer-head\" style=\"" & position & "\"><b>" & name & "</b>" &
      textHead(layer, words_layer)[name.len .. ^1] & "</div>"



#[ Figures ]#

func topsBands(
  layers_of: openArray[int]; rows: openArray[int]; height_head: int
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
      y.px += height_head
    tops[index] = y
    y.cards += 1
  (tops, heads, y)


func showingLinks(layers: Layers): (seq[seq[int]], seq[seq[int]], seq[seq[int]]) =
  ## Give each link selections that draw it: in columns, then at left and at right of bands.
  ##   Selection draws link where link is its own, or stands in its lineage.
  ##   In bands, own links and odd hops stand at left, even hops at right (#1481D1).
  let (count, hops) = (layers.proposals.len, hopsLinks(layers.proposals.len, layers.links))
  var showing, showing_left, showing_right: seq[seq[int]]  # Link, to selections drawing it there.
  for (base, built) in layers.links:
    let
      others = toSeq(0..<count).filterIt(it != base and it != built and
          (layers.is_under[built][it] or layers.is_under[it][base]))
      odd = others.filterIt(min(hops[built][it], hops[it][base]) mod 2 == 0)
    showing.add @[base, built] & others
    showing_left.add @[base, built] & odd
    showing_right.add others.filterIt(it notin odd)
  (showing, showing_left, showing_right)


func laidColumns(layers: Layers): LaidColumns =
  ## Lay out overview in columns: place of each card, route of each link, and their pieces.
  ##   Route takes trunk where selection draws other link of it, or where link is alone of its
  ##     base, else bus (`routesShown`).
  ##   Link that skips layer keeps its own trunk into card (#1481D7).
  let
    places = toSeq(0..<layers.proposals.len).mapIt(Place(column: layers.layers[it],
        row: layers.rows[it]))
    is_trunk = trunksColumns(places, layers.links)
    is_trunk_bands = trunks(layers.layers, layers.links)
    ranks = ranksEntry(layers.layers, layers.links)
    routes = routesShown(
      layers.links,
      layers.layers,
      is_trunk,
      toSeq(0..<layers.links.len).mapIt(is_trunk_bands[it] and
          places[layers.links[it][1]].column == places[layers.links[it][0]].column + 1),
      showingLinks(layers)[0],
    )

  # Order lines of each gap and entries of cards after it, then cut pieces.
  let
    links_routed = routes.mapIt(layers.links[it.link])
    (trunks_routed, ranks_routed) = (routes.mapIt(it.is_trunk), routes.mapIt(ranks[it.link]))
    (orders, stacks) = ordersColumns(places, links_routed, trunks_routed, ranks_routed,
        routes.mapIt(it.showing))
    entries = entriesColumns(places, links_routed, ranks_routed, stacks)
  LaidColumns(
    places: places,
    routes: routes,
    pieces: piecesColumns(places, links_routed, trunks_routed, ranks_routed, entries, orders),
  )


func laidBands(layers: Layers): LaidBands =
  ## Lay out overview in bands: top of each card and head, route of each link on each side, pieces.

  func piecesSide(
    routes: openArray[Route];
    links: openArray[(int, int)];
    layers: openArray[int];
    tops: openArray[Stack];
    count: int;
    side: Side;
  ): seq[Piece] =
    ## Give lanes to routes of one side of bands, and route each down its lane.
    ##   Entry of each route ranks among links that side draws into its card (`ranksEntry`).
    let
      drawn = routes.mapIt(links[it.link]).deduplicate
      ranks = routes.mapIt(ranksEntry(layers, drawn)[drawn.find(links[it.link])])
    var shown = newSeq[seq[int]](count)  # Selection, to routes it draws on this side.
    for at, route in routes:
      for selection in route.showing: shown[selection].add at
    let lanes = lanesBands(
      tops, routes.mapIt(links[it.link]), layers, shown, ranks, routes.mapIt(it.is_trunk), side
    )
    piecesBands(tops, routes.mapIt(links[it.link]), side, lanes, ranks)

  # Stack cards and heads, then route links of each side down its lanes.
  let
    (tops, heads, bottom) = topsBands(
      layers.layers, layers.rows, heightHeadBand(textsHead(layers), 0)
    )
    (_, showing_left, showing_right) = showingLinks(layers)
    is_trunk = trunks(layers.layers, layers.links)
    (routes_left, routes_right) = (
      routesShown(layers.links, layers.layers, is_trunk, is_trunk, showing_left),
      routesShown(layers.links, layers.layers, is_trunk, is_trunk, showing_right),
    )
    count = layers.proposals.len
  LaidBands(
    tops: tops,
    heads: heads,
    bottom: bottom,
    routes_left: routes_left,
    routes_right: routes_right,
    pieces_left: piecesSide(routes_left, layers.links, layers.layers, tops, count, Side.Left),
    pieces_right: piecesSide(routes_right, layers.links, layers.layers, tops, count, Side.Right),
  )


func crossingsLaid(layers: Layers; layout: Layout): int =
  ## Count crossings selections show in layout, once for each selection that shows one.
  case layout
  of Layout.Columns:
    let laid = laidColumns(layers)
    crossingsShown(laid.pieces, laid.routes.mapIt(it.showing))
  of Layout.Bands:
    let laid = laidBands(layers)
    crossingsShown(laid.pieces_left, laid.routes_left.mapIt(it.showing)) +
        crossingsShown(laid.pieces_right, laid.routes_right.mapIt(it.showing))


func rowsFewestCrossings(layers: Layers; layout: Layout): seq[int] =
  ## Order cards of each layer so selections show fewest crossings, as Architect ruled (#1481D10).
  ##   Each layout takes its own order, since order that uncrosses one can cross other.
  ##     So column and band may stand cards of one layer in two orders.
  ##   Turns try every order of one layer, others fixed, from first layer, until none gains.
  ##     Then turns try two neighbouring layers at once, since one crossing can need both to move.
  ##     On Proposals page, layers alone left one crossing in columns, and pairs cleared it.
  ##   Turn keeps order of fewest crossings, then of fewest cards out of number order, as gaps do.
  ##     Tie past both keeps order it had, so number order stands where nothing crosses.
  ##   Cards of one layer with same bases and same dependents trade places and draw alike.
  ##     So they keep number order among themselves, and turn tries fewer orders.
  ##   Cost: crossing that only change of three layers at once clears stays (unmeasured).
  ##   Cost: each order tried lays out whole layout, as `ordersColumns` and `lanesBands` search.
  ##     Both searches took 4.7 s in debug build, over 20 undecided proposals (2027-01-01).
  ##     One layout took 1.3 s with bus for each link alone of its base, and 3 ms without.

  func arranged(
    layers: Layers;
    twins: openArray[seq[seq[int]]];
    orders: openArray[seq[seq[int]]];
    window, pick: openArray[int];
  ): Layers =
    ## Stand cards of each layer of window in order picked, each class filled in number order.
    result = layers
    for at, layer in window:
      var placed = newSeq[int](twins[layer].len)  # Class, to count of its members placed.
      for slot, class in orders[layer][pick[at]]:
        result.rows[twins[layer][class][placed[class]]] = slot
        inc placed[class]

  # Class cards of each layer by bases and dependents, and list each order of its classes.
  var
    twins: seq[seq[seq[int]]]  # Layer, to class, to its members in number order.
    orders: seq[seq[seq[int]]]  # Layer, to each order of its classes, as class of each slot.
  for layer in 0..max(layers.layers):
    var
      signatures: seq[(seq[int], seq[int])]
      classes: seq[int]  # Member, to its class, numbered by its first member.
      order: seq[int]
    twins.add @[]
    for member in toSeq(0..<layers.proposals.len).filterIt(layers.layers[it] == layer):
      let signature = (layers.links.filterIt(it[1] == member).mapIt(it[0]),
          layers.links.filterIt(it[0] == member).mapIt(it[1]))
      if signature notin signatures:
        signatures.add signature
        twins[layer].add @[]
      classes.add signatures.find(signature)
      twins[layer][classes[^1]].add member
    orders.add @[]
    order = classes.sorted
    while true:
      orders[layer].add order
      if not order.nextPermutation: break

  # Take turns over one layer, then two, while any crossing is left; keep order of least cost.
  var
    tried = layers
    fewest = (crossingsLaid(tried, layout), 0)  # Crossings, then cards out of number order.
  for span in 1..2:
    var is_improved = fewest[0] > 0
    while is_improved:
      is_improved = false
      for first in 0..orders.len - span:
        let window = toSeq(first..<first + span)
        var chosen = tried.rows
        for pick in picks(window.mapIt(orders[it].len)):
          let
            candidate = arranged(tried, twins, orders, window, pick)
            cost = (crossingsLaid(candidate, layout),
                toSeq(0..<layers.rows.len).countIt(candidate.rows[it] != layers.rows[it]))
          if cost < fewest: (fewest, chosen, is_improved) = (cost, candidate.rows, true)
        tried.rows = chosen
        if fewest[0] == 0: return tried.rows
  tried.rows


func htmlLayers*(proposals: openArray[Proposal], urls: Table[string, string]): string =
  ## Draw every undecided proposal in layers, with rules that draw links of selected ones.
  ##   Card is label of proposal's `pick-` radio; its citation links to its page.
  ##   Twin label stands over each card, shown once card is selected, and clears selection.
  ##   Empty where none is undecided.
  let layers = initLayers(proposals)
  if layers.proposals.len == 0: return ""

  # Order each layer for fewest crossings in each layout, then lay out each (#1481D10).
  var in_columns, in_bands = layers
  in_columns.rows = rowsFewestCrossings(layers, Layout.Columns)
  in_bands.rows = rowsFewestCrossings(layers, Layout.Bands)
  let
    (columns, bands) = (laidColumns(in_columns), laidBands(in_bands))
    count = layers.proposals.len
    count_columns = max(layers.layers) + 1
    count_rows = max(layers.rows) + 1
    names = layers.proposals.mapIt(it.name)

  func listed(names: openArray[string], chosen: openArray[bool]): string =
    ## Join names chosen, space apart, for one attribute `~=` reads.
    toSeq(0..<names.len).filterIt(chosen[it]).mapIt(names[it]).join(" ")

  # Mark each card with proposals whose selection keeps it, needs it, or it blocks under.
  #   Twin after it clears selection, so it stands at its place.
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
        "<span class=\"chips\">" & htmlChips(proposals, proposal) & "</span></label>" &
        "<label class=\"node unpick\" for=\"" & ID_PICK_NONE & "\" data-pick=\"" & proposal.name &
        "\" title=\"" & words(Message.SelectionClear) & "\" style=\"@POSITION@\"></label>"

  func attributesDrawn(
    names: openArray[string]; links: openArray[(int, int)]; drawing: Drawing
  ): string =
    ## Name links drawing runs along, base first and comma apart, and proposals that show it.
    result = " data-link=\"" & drawing.links.mapIt(names[links[it][0]] & " " &
        names[links[it][1]]).join(", ") & "\""
    if drawing.solid.len > 0:
      result.add " data-solid=\"" & drawing.solid.mapIt(names[it]).join(" ") & "\""
    if drawing.dashed.len > 0:
      result.add " data-dashed=\"" & drawing.dashed.mapIt(names[it]).join(" ") & "\""

  func hopped(names: openArray[string]; chosen: openArray[int]): string =
    ## Name proposals whose selection shows gap, as attribute.
    " data-hop=\"" & chosen.mapIt(names[it]).join(" ") & "\""

  func solids(routes: openArray[Route]; links: openArray[(int, int)]): seq[seq[int]] =
    ## Give, for each route, selections that draw it solid: ends of its link.
    routes.mapIt((let link = links[it.link]; it.showing.filterIt(it == link[0] or it == link[1])))

  # Draw columns: heads, each stretch of line once, gaps where lines cross, then cards.
  let
    words_held = layers.proposals.mapIt(held(proposals, it))
  result = "<div class=\"layers overview\"><div class=\"layers-columns\" style=\"--columns: " &
      $count_columns & "; --rows: " & $count_rows & "; --head-h: " &
      $heightHeadColumn(textsHead(layers), count_columns, 0) & "px" &
      heightsColumns(words_held, count_columns, 0) & "\">"
  for layer in 0..<count_columns:
    result.add htmlHead(layer, wordsBefore(layer), "--column: " & $layer)
  for drawing in drawingsMerged(columns.pieces, columns.routes.mapIt(it.link),
      columns.routes.mapIt(it.showing), solids(columns.routes, layers.links)):
    result.add htmlPiece(Layout.Columns, drawing.piece,
        attributesDrawn(names, layers.links, drawing))
  for (point, chosen) in hopsDrawn(columns.pieces, columns.routes.mapIt(it.showing)):
    result.add htmlHop(Layout.Columns, point, hopped(names, chosen))
  for index, card in cards:
    result.add card.replace("@POSITION@", "--column: " & $columns.places[index].column &
        "; --row: " & $columns.places[index].row)

  # Draw bands: own links and odd hops down lanes at left, even hops at right, each stretch once.
  result.add "</div><div class=\"layers-bands\" style=\"" & heightsBands(words_held, 0) &
      "height: calc(" & yBand(bands.bottom) &
      " - var(--gap-y))\">"
  for (layer, top) in bands.heads:
    result.add htmlHead(layer, wordsBefore(layer), "top: calc(" & yBand(top) & ")")
  for (routes_side, pieces_side) in [(bands.routes_left, bands.pieces_left),
      (bands.routes_right, bands.pieces_right)]:
    for drawing in drawingsMerged(pieces_side, routes_side.mapIt(it.link),
        routes_side.mapIt(it.showing), solids(routes_side, layers.links)):
      result.add htmlPiece(Layout.Bands, drawing.piece,
          attributesDrawn(names, layers.links, drawing))
  for (point, chosen) in hopsDrawn(bands.pieces_left, bands.routes_left.mapIt(it.showing)) &
      hopsDrawn(bands.pieces_right, bands.routes_right.mapIt(it.showing)):
    result.add htmlHop(Layout.Bands, point, hopped(names, chosen))
  for index, card in cards:
    result.add card.replace("@POSITION@", "top: calc(" & yBand(bands.tops[index]) & ")")
  result.add "</div></div>"

  # Mark what each selected proposal needs and blocks, then draw its lineage, own links solid.
  #   Gap shows where both links crossing show, and no link shown turns there.
  #   Twin of selected card shows over it, above fade of every other card.
  var rules: seq[string]
  for proposal in layers.proposals:
    let (picked, name) = (selectorPicked(proposal) & ".layers ", proposal.name)
    rules.add picked & "[data-near~=\"" & name & "\"]{opacity:1}"
    rules.add picked & "[data-needed-by~=\"" & name & "\"]{border-style:dashed;" &
        "border-color:var(--bound)}"
    rules.add picked & "[data-blocked-by~=\"" & name & "\"]{background:var(--bound-wash)}"
    rules.add picked & "[data-dashed~=\"" & name & "\"]{display:block;border-style:dashed}"
    rules.add picked & "[data-solid~=\"" & name & "\"]{display:block}"
    rules.add picked & "[data-hop~=\"" & name & "\"]{display:block}"
    rules.add picked & ".unpick[data-pick=\"" & name & "\"]{display:block;opacity:1}"
  result.add "<style>" & STYLE_UNPICK & rules.join("") & "</style>"


func htmlLayersAround*(
  proposals: openArray[Proposal]; proposal: Proposal; urls: Table[string, string]
): string =
  ## Draw neighbourhood of proposal in layers: bases and dependents one link away, rest in chips.
  ##   Empty where proposal is decided, or where no undecided proposal links to it.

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

  func held(proposals: openArray[Proposal]; layers: Layers; box: Box): Held =
    ## List words that box holds: those of its card, or name or code of each proposal folded.
    if not box.is_chip: return held(proposals, layers.proposals[box.members[0]])
    let folded = box.members.mapIt(layers.proposals[it])
    if box.members.len <= COUNT_NAMED:
      Held(texts: folded.mapIt(it.citation & " " & nameShort(it)))
    else: Held(texts: @[folded.mapIt(it.citation).join("  ")])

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
    texts_head = toSeq(first..<first+count_columns).mapIt(
      textHead(it, wordsColumn(boxes, it, bases))
    )
    words_held = boxes.mapIt(held(proposals, layers, it))
    (tops, heads, bottom) = topsBands(
      boxes.mapIt(it.layer), rows, heightHeadBand(texts_head, INSET_GLANCE)
    )
    columns = places.mapIt(it.column)
    every = links & farther
    is_trunk = trunksColumns(places, every)
    ranks = ranksEntry(columns, every)
    (orders, stacks) = ordersColumns(places, every, is_trunk, ranks, every.mapIt(@[0]))
    entries = entriesColumns(places, every, ranks, stacks)
    pieces = piecesColumns(places, every, is_trunk, ranks, entries, orders)
    (ranks_left, ranks_right) = (ranksEntry(columns, links), ranksEntry(columns, farther))
    lanes_left = lanesBands(
      tops, links, columns, [toSeq(0..<links.len)], ranks_left, trunks(columns, links), Side.Left
    )
    lanes_right = lanesBands(
      tops,
      farther,
      columns,
      [toSeq(0..<farther.len)],
      ranks_right,
      trunks(columns, farther),
      Side.Right,
    )
    pieces_left = piecesBands(tops, links, Side.Left, lanes_left, ranks_left)
    pieces_right = piecesBands(tops, farther, Side.Right, lanes_right, ranks_right)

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
            "</b>" & (if is_named: " " & toData(escapeHtml(nameShort(proposal))) else: "") &
            "</span>"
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

  # Draw columns, every layer between first and last, empty ones by head alone, gaps at crossings.
  #   Each stretch of line draws once; solid one covers dashed one along it.
  var shown: seq[string]
  for at, box in boxes: shown.add htmlBox(proposals, layers, box, is_this = at == 0, urls)
  result = "<div class=\"layers static\"><div class=\"layers-columns\" style=\"--columns: " &
      $count_columns & "; --rows: " & $count_rows & "; --head-h: " &
      $heightHeadColumn(texts_head, count_columns, INSET_GLANCE) & "px" &
      heightsColumns(words_held, count_columns, INSET_GLANCE) & "\">"
  for column in 0..<count_columns:
    result.add htmlHead(first + column, wordsColumn(boxes, first + column, bases),
        "--column: " & $column)
  for drawing in drawingsMerged(
    pieces, toSeq(0..<every.len), every.mapIt(@[0]), toSeq(0..<every.len).mapIt(
      if it < links.len: @[0] else: @[]
    )
  ):
    result.add htmlPiece(
      Layout.Columns, drawing.piece, if drawing.dashed.len > 0: " data-farther" else: ""
    )
  for (point, _) in hopsDrawn(pieces, every.mapIt(@[0])):
    result.add htmlHop(Layout.Columns, point, "")
  for at, box in shown:
    result.add box.replace("@POSITION@", "--column: " & $places[at].column & "; --row: " &
        $places[at].row)

  # Draw bands: solid links down lane at left, dashed ones down lanes at right, gaps at crossings.
  result.add "</div><div class=\"layers-bands\" style=\"" &
      heightsBands(words_held, INSET_GLANCE) & "height: calc(" & yBand(bottom) &
      " - var(--gap-y))\">"
  for (layer, top) in heads:
    result.add htmlHead(layer, wordsColumn(boxes, layer, bases), "top: calc(" & yBand(top) & ")")
  for drawing in drawingsMerged(
    pieces_left, toSeq(0..<links.len), links.mapIt(@[0]), links.mapIt(@[0])
  ):
    result.add htmlPiece(Layout.Bands, drawing.piece, "")
  for drawing in drawingsMerged(
    pieces_right, toSeq(0..<farther.len), farther.mapIt(@[0]), farther.mapIt(newSeq[int]())
  ):
    result.add htmlPiece(Layout.Bands, drawing.piece, " data-farther")
  for (point, _) in hopsDrawn(pieces_left, links.mapIt(@[0])) &
      hopsDrawn(pieces_right, farther.mapIt(@[0])):
    result.add htmlHop(Layout.Bands, point, "")
  for at, box in shown:
    result.add box.replace("@POSITION@", "top: calc(" & yBand(tops[at]) & ")")
  result.add "</div></div>"
