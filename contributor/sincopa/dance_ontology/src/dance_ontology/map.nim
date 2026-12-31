## Draw whole ontology as one picture: frames as places, moves as
##     ways between them.
##
##   Graph is laid out in rows by how many connections frame carries.
##     That makes direction of move readable from drawing alone:
##       Every step up page adds connection and is `collect`.
##       Every step down releases one and is `drop`.
##     So edge needs to say only which arm acts, and row it moves between says rest.
##     Cost of rows by count: where frame sits is fixed by what it holds.
##       So only order within row (`ORDER_NODE`) is free to keep lines from crossing.
##       Accepted -- rows say collect or drop for every edge at once.
##   `free` is at bottom and two-handed frames are at top.
##     That is because collect builds frame up and drop lets it fall.
##     Rows are Hasse diagram rather than list, and whole page keeps that sense.
##       Close drawing points its ways out same way, and matrix orders its axes down it.
##   Each edge stands for pair of moves that cross it, because every move reverses.
##     Twenty moves are ten lines.
##     Cost of one line for two moves: line cannot name both.
##       So which move it is named for has to be settled per reader (see `edge`).
##       Accepted -- twenty moves are ten lines.
##   Compound moves are drawn too, dashed and curved.
##     They join frames that no single move joins.
##     So they are shape of graph rather than edge of it.
##     Cost of drawing compound moves: curves hang below their rows.
##       Drawing carries height they need (`DIP_ARC`, `HEIGHT_MAP`).
##       Accepted -- map missing them would be missing graph's shape.

{.experimental: "strictFuncs".}

import std/[algorithm, math, options, strutils]

import ./[diagram, frame, motion, transition]
import ./draw/[style, terms]
from ./measure import isNought



#[ Layout ]#

const  #  Lay out map: its size, rows, nodes, and plates that names sit on.
  WIDTH_MAP* = 780
    ## Set width map's `viewBox` asks for.
    ##   `--wide` in Explorer's style sheet (`pages/app/index.html`) is not derived from it:
    ##       it is least width style sheet keeps for `.map`, 620px, plus page's margins.
  HEIGHT_MAP* = 570
    ## Set height to hold tallest drawing map makes in any state it can be read in.
    ##   Unmeasured: no run, method or date is recorded for it.
    ##   Compound moves hang below their own row, and row that has none of them is bottom one.
  MARGIN = 44
  LUT_Y_BY_ROW = [510, 265, 70]
    ## Place row for each number of connections frame can carry.
    ##   Descending, because Hasse diagram is built upwards.
    ##     Hold nothing and you are at bottom; hold both hands and you are at top.
  WIDTH_NODE* = 74  ## Set width frame's picture is drawn at on map.
  RISE_NAME = 12  ## Set distance from top of picture up to its name.
  WIDTH_CHARACTER* = 6  ## Set width one character of name takes, at size names are set in.
  PADDING_PLATE = 14  ## Leave room plate of stacked label gives its widest line, both sides.
  PADDING_NAME* = 10  ## Leave room plate of one name gives it, both sides.
  MARGIN_PLATE = (across: 8, down: 6)  ## Leave room node's plate gives its picture, each side.
  RADIUS_PLATE = 8  ## Round corners of node's plate, and of ring that marks frame held.
  DIP_ARC = 100  ## Set how far curve of compound move hangs below row it joins.

const ORDER_NODE* = ["--.", "-r.", "l-.", "-l.", "r-.", "lrL", "lrR", "rl."]
  ## Order frames along their rows, left to right.
  ##   Drawing decision rather than fact about dancing: order is
  ##       one that leaves fewest lines crossing.
  ##   `tests/suites/test_map.nim` holds it to naming every frame exactly once.
  ##     So frame cannot be added to ontology and quietly left out of picture.

type  #  Define room one drawn thing takes, for names to keep clear of.
  Bounds* = tuple[x, y, width, height: int]  ## Define room something takes up in drawing.


func reachPlate*(width: int): tuple[across, down: int] =
  ## Measure how far node's plate reaches from its centre, across and down, at this width.
  (width div 2 + MARGIN_PLATE.across, heightFrame(width) div 2 + MARGIN_PLATE.down)


func plateNode*(centre_x, centre_y, width: int): Bounds =
  ## Get plate round node's picture, which ring that marks frame held is drawn to too.
  let reach = reachPlate(width)
  (centre_x - reach.across, centre_y - reach.down, width + 2 * MARGIN_PLATE.across,
   heightFrame(width) + 2 * MARGIN_PLATE.down)

func rowFrame(target: Frame): int = target.countHolds
  ## Get row that frame is drawn in.


func constructOrderHasse(): seq[Frame] {.compileTime.} =
  ## Construct every frame in order Hasse diagram stacks them, top row first.
  for row in countdown(LUT_Y_BY_ROW.high, 0):
    for key in ORDER_NODE:
      let candidate = fromKey(key)
      if candidate.isSome and rowFrame(candidate.get) == row:
        result.add candidate.get


func place(target: Frame): int {.compileTime.} =
  ## Get position of frame along its row, counting from left.
  for key in ORDER_NODE:
    let candidate = fromKey(key)
    if candidate.isNone or candidate.get == target:
      break
    if rowFrame(candidate.get) == rowFrame(target):
      inc result


func sizeRow(row: int): int {.compileTime.} =
  ## Count frames drawn in one row.
  for key in ORDER_NODE:
    let candidate = fromKey(key)
    if candidate.isSome and rowFrame(candidate.get) == row:
      inc result


func constructCentres(): array[FRAMES.len, (int, int)] {.compileTime.} =
  ## Construct middle of place each frame of `FRAMES` is drawn in.
  for index, target in FRAMES:
    let
      span = WIDTH_MAP - 2 * MARGIN
      size = sizeRow(rowFrame(target))
      step = span div size
    result[index] = (MARGIN + step * place(target) + step div 2, LUT_Y_BY_ROW[rowFrame(target)])


const  #  Lay map out once, at compile time, since `ORDER_NODE` is known there.
  ORDER_HASSE = constructOrderHasse()
  LUT_CENTRE_BY_FRAME = constructCentres()

func orderHasse*(): seq[Frame] = ORDER_HASSE
  ## Get every frame in order Hasse diagram stacks them, top row first.
  ##   Here rather than where it is read.
  ##     This module already decides where frame goes, for `ORDER_NODE` and `rowFrame` alike.
  ##   Anything else that puts frames in order takes order from here, and cannot drift from drawing.
  ##     Matrix orders both its axes down Hasse diagram, so it and map are read same way.


func centreFrame*(target: Frame): (int, int) =
  ## Get middle of place frame is drawn in.
  ##   Frame outside `FRAMES` has no place, and its unwrap fails as assertion.
  LUT_CENTRE_BY_FRAME[indexFrame(target).get]



#[ Ink ]#

const HEIGHT_LINE* = 12  ## Set height of one line of stacked name.


func colourArm*(side: Side): string =
  ## Get ink one arm of lead is drawn in.
  ##   **Deep** shade, because line on this map is lead acting.
  ##     They are one who collects and drops.
  ##     Deep shade is theirs wherever two dancers are told apart (`draw/style`).
  ##     Plain shade is follow's, so line in it would say right arm in wrong voice.
  ##   Asked of shared palette rather than kept here.
  ##     So map, `spokes` and frame pictures cannot drift apart by hue.
  DEEP[if side==Side.Left: Arm.Left else: Arm.Right]


func colourFollow*(site: Site): string =
  ## Get ink one hand of follow is drawn in.
  ##   Plain shade, which is theirs wherever two dancers are told apart.
  ##     It is same ink that hand's own mark carries in every frame picture on page.
  INK[if site==Site.LeftHand: Arm.Left else: Arm.Right]


func labelled*(line: string): string =
  ## Say one line of name as markup, each hand in its own dancer's ink.
  ##   Name says which hands it joins, each in its own voice.
  ##     In `collect right`, `right` is *follow's* hand.
  ##       It is drawn in their plain shade, as everywhere else on page.
  ##     Inked apart, words draw connection they name: deep running into plain, hand to hand.
  ##       Picture beside them draws it same way (rule 9).
  ##   Every name drawing writes, and not only move's.
  ##     Frame is called `Left to left` because those are two hands it joins.
  ##     So it is drawn in them, for same reason line beside it is.
  ##     Reader who has learnt two shades anywhere has learnt them everywhere.
  ##   Only stretch that names hand is wrapped.
  ##     So line with no hand in it stays one plain text node.
  ##       Such lines are `over`, `cut`, `two moves` and `free`.
  ##     Space before hand stays outside wrapping, so words are still words.
  ##   Line's own width is measured before this, on plain text.
  ##     What plate has to cover is letters and not markup.
  for run in named(line):
    if run.lead.isNone and run.follow.isNone:
      result.add run.text
      continue
    let ink = if run.lead.isSome: colourArm(run.lead.get)
              else: colourFollow(run.follow.get)
    result.add "<tspan style=\"fill: " & ink & "\">" & run.text & "</tspan>"



#[ Elements ]#

func text(x, y: int; body, style: string; classes = "map-label"): string =
  ## Draw one label, centred on point, in hands words name.
  ##   Every word drawing writes goes through here: line's name, curve's, frame's.
  ##     So hands are inked one way in all of them, and no caller has to remember to ask.
  "<text class=\"" & classes & "\" x=\"" & $x & "\" y=\"" & $y &
      "\" text-anchor=\"middle\" style=\"" & style & "\">" & labelled(body) &
      "</text>"

func spanText*(text: string): int = text.len * WIDTH_CHARACTER
  ## Measure how wide line of text is set, at size names are set in.


func widest*(lines: seq[string]): int =
  ## Get length of longest line, in characters.
  for line in lines:
    result = max(result, line.len)


func spanPlate*(lines: seq[string]): (int, int) =
  ## Get width and height of plate stacked label sits on.
  ##   One encoding of plate rule, which this module and `spokes` both read.
  ##     They read one shared palette for inks same way.
  (widest(lines) * WIDTH_CHARACTER + PADDING_PLATE, lines.len * HEIGHT_LINE + 4)


func stack*(x, y: int; lines: seq[string]; style, plate_class: string): string =
  ## Draw label of several short lines, centred on point, over plate.
  ##   Stacking is what lets label sit beside line without reaching across drawing.
  ##     Three short words are third of width of one long phrase.
  let
    (width, height) = spanPlate(lines)
    top = y - height div 2
  result = "<rect class=\"" & plate_class & "\" x=\"" & $(x - width div 2) &
      "\" y=\"" & $top & "\" width=\"" & $width & "\" height=\"" & $height &
      "\" rx=\"3\"/>"
  for index, line in lines:
    result.add text(x, top + HEIGHT_LINE * (index + 1) - 1, line, style)


func waking(is_standing, is_standing_prev, is_moving: bool): string =
  ## Say how something's standing is changing while mark is on its way.
  ##   Map is drawn as frame being reached will have it.
  ##     Whatever that changes is faded from how frame being left had it.
  ##   What is left when mark lands is then already drawing for where it landed.
  ##     So page can replace one with other, and nothing moves.
  if not is_moving or is_standing == is_standing_prev: ""
  elif is_standing: " waking"
  else: " dozing"


func isOverlapping*(a, b: Bounds): bool =
  ## Test whether two things in drawing would be drawn over each other.
  a.x < b.x + b.width and b.x < a.x + a.width and a.y < b.y + b.height and b.y < a.y + a.height


func boundsLabel(x, y: int; lines: seq[string]): Bounds =
  ## Get room name takes up, centred on point.
  let (width, height) = spanPlate(lines)
  (x - width div 2, y - height div 2, width, height)


func boundsName*(target: Frame; centre_x, centre_y, width: int): Bounds =
  ## Get room frame's name takes up, above frame it names.
  ##   One answer serves two uses, so two cannot drift apart.
  ##     It draws plate that keeps lines off words.
  ##     It keeps other names away from them.
  let
    height = heightFrame(width)
    named = spanText(target.describe) + PADDING_NAME
  (centre_x - named div 2, centre_y - height div 2 - RISE_NAME - 11, named, 15)


func boundsFrame*(): seq[Bounds] =
  ## Get room every frame on map takes up: its picture, and its name.
  ##   Two bounds rather than one around both.
  ##     Frame's name is often much wider than frame, and sits only above it.
  ##     Bounds around pair would claim space either side of picture that nothing is in.
  ##       There is little enough room on this drawing as it is.
  for target in FRAMES:
    let (centre_x, centre_y) = centreFrame(target)
    result.add plateNode(centre_x, centre_y, WIDTH_NODE)
    result.add boundsName(target, centre_x, centre_y, WIDTH_NODE)


const  #  List places name may try along and beside its line, and air it keeps.
  ALONGS_LABEL = [62, 44, 76, 34, 86, 26, 53, 69, 39, 81, 30, 90]
    ## List places along line where name will sit, in hundredths, in order of preference.
  ASIDES_LABEL = [0, -26, 26, -48, 48, -72, 72, -96, 96]
    ## List distances name may be nudged off its line, if nowhere on it is clear.
    ##   Naming every line rather than only ones underfoot means ten names in drawing.
    ##     At one fixed place along, they land on top of each other where lines converge.
    ##   Name takes first place that is clear of everything already drawn.
    ##     So drawing spreads them out itself.
    ##     Hand-placed names would go stale next time frame or word changes.
  AIR_LABEL = 5  ## Leave daylight between line's cut end and bounds of name that cut it.


func gapAt(start_x, start_y, end_x, end_y: int; bounds: Bounds): Option[(int, int)] =
  ## Get where name's bounds cross its own line: how far line runs before
  ##     break, and how long break is.
  ##   Nothing, where name sits clear of line.
  ##     Routine `placeLabel` arranges that whenever it can find room.
  ##     Absence is typed, rather than zero reader must know to test for.
  ##   Bounds are clipped against line rather than measured from their middle.
  ##     So break is as wide as name really is, at angle line really crosses it.
  ##     Name met corner-on cuts less than one met square, which is what eye expects.
  let
    run = float(end_x - start_x)
    rise = float(end_y - start_y)
    length = sqrt(run * run + rise * rise)
  if length < 1:
    return none((int, int))
  var
    lower = 0.0
    upper = 1.0
  for (start, delta, near, far) in [
      (float(start_x), run, float(bounds.x), float(bounds.x + bounds.width)),
      (float(start_y), rise, float(bounds.y), float(bounds.y + bounds.height))]:
    if isNought(delta, length):
      if start < near or start > far:
        return none((int, int))  # runs parallel to bounds and outside it
    else:
      var
        entry = (near - start) / delta
        exit = (far - start) / delta
      if entry > exit:
        swap entry, exit
      lower = max(lower, entry)
      upper = min(upper, exit)
  if upper <= lower:
    return none((int, int))  # name is not on this line at all
  let
    opens = max(lower * length - float(AIR_LABEL), 1.0)
    shuts = min(upper * length + float(AIR_LABEL), length)
  if shuts <= opens or int(shuts - opens) <= 0:
    return none((int, int))
  some((int(opens), int(shuts - opens)))


func isClear(bounds: Bounds, used: seq[Bounds]): bool =
  ## Test whether something can be drawn here without landing on anything else.
  for other in used:
    if isOverlapping(bounds, other):
      return false
  true


func placeBelow(x, y: int; lines: seq[string]; used: var seq[Bounds]): (int, int) =
  ## Get where curve's name can sit, sinking it until it is clear.
  for drop in [0, 22, -22, 44, -44, 66, 88]:
    let bounds = boundsLabel(x, y + drop, lines)
    if bounds.isClear(used):
      used.add bounds
      return (x, y + drop)
  used.add boundsLabel(x, y, lines)
  (x, y)


func placeLabel(
  start_x, start_y, end_x, end_y: int; lines: seq[string]; used: var seq[Bounds]
): (int, int) =
  ## Get where name can sit near its line without landing on anything else.
  let
    run = end_x - start_x
    rise = end_y - start_y
    length = max(1, int(sqrt(float(run * run + rise * rise))))
  for aside in ASIDES_LABEL:
    for along in ALONGS_LABEL:
      let
        x = start_x + run * along div 100 - rise * aside div length
        y = start_y + rise * along div 100 + run * aside div length
        bounds = boundsLabel(x, y, lines)
      if bounds.isClear(used):
        used.add bounds
        return (x, y)
  # Nowhere is clear, so take place it would have had and let it crowd:
  #     name in wrong place still says more than no name at all.
  let
    x = start_x + run * ALONGS_LABEL[0] div 100
    y = start_y + rise * ALONGS_LABEL[0] div 100
  used.add boundsLabel(x, y, lines)
  (x, y)


func edge(
  a, b: Frame; side: Side; standing, was, taken: Option[Frame]; used: var seq[Bounds]
): (string, string) =
  ## Draw pair of moves that join two frames, and name them.
  ##   Ink and name come back apart.
  ##     So drawing can put every line down before it writes single word.
  ##     Together, line drawn later would cross plate of name written earlier and strike it through.
  ##       Plate can only hide what is already under it.
  ##   Line is two moves, one each way, and it is named for one reader could make.
  ##     That is move *away* from where they stand, when they stand on end of it.
  ##     Line might be named for collect either way.
  ##       Then line leaving frame held upwards would be labelled with move that comes back down it.
  ##       That is one thing reader cannot do from there.
  ##   Line nobody stands on has no away, so it keeps reading that needs no reader.
  ##     That is move that adds connection, which is one that runs up page.
  ##     Naming those too is what lets map be read as map.
  ##       Otherwise map reads only from where you happen to be.
  let
    (start_x, start_y) = centreFrame(a)
    (end_x, end_y) = centreFrame(b)
    is_lit = standing == some(a) or standing == some(b)
    is_lit_prev = was == some(a) or was == some(b)
    # Line mark is travelling along, while it is travelling along it.
    is_taken = (was == some(a) and taken == some(b)) or
        (was == some(b) and taken == some(a))
    marks = (if is_lit: " lit" else: "") & (if is_taken: " taking" else: "") &
        waking(is_lit, is_lit_prev, was.isSome)
  # Two ends, asked for two different reasons.
  #   With Hasse diagram built upwards, they are not same end.
  #   What line is *called* is read from frame holding less.
  #   Where name is *written* is measured from whichever end is higher up drawing.
  let
    fewer = if rowFrame(a) < rowFrame(b): a else: b
    more = if rowFrame(a) < rowFrame(b): b else: a
    # Read from where couple stand if they stand here, and from frame holding less otherwise.
    #   So line nobody stands on is named for move that builds rather than one that lets go.
    source = if is_lit and standing == some(more): more else: fewer
    destination = if source == fewer: more else: fewer
    helper = classify(source, destination).get
    naming = label(source, Move(helper: helper, side: side, to: destination))
    # Measured from top either way.
    #   So line's name does not jump from one end to other as couple move.
    #   What move is called can change under reader; where it is written should not.
    top = if centreFrame(a)[1] <= centreFrame(b)[1]: a else: b
    bottom = if top == a: b else: a
    (top_x, top_y) = centreFrame(top)
    (bottom_x, bottom_y) = centreFrame(bottom)
  # Name sits along line, wherever along it there is room.
  let (label_x, label_y) = placeLabel(top_x, top_y, bottom_x, bottom_y, naming, used)
  # And where it lands on line, line is *cut* for it rather than painted over.
  #   Plate hides what is under it, and leaves hole with square ends.
  #   In frame pictures that is mark that means something else.
  #     There gap says this one passes underneath.
  #   So line wears its own break, same way moving reach does.
  #     Break is dash pattern, because element cut into pieces is different number of pieces.
  #     Round cap on each side says ending was meant.
  let
    cut = gapAt(start_x, start_y, end_x, end_y, boundsLabel(label_x, label_y, naming))
    broken = if cut.isNone: ""
             else: "; stroke-dasharray: " & $cut.get[0] & " " & $cut.get[1] &
                 " " & $LONG_ENOUGH
  # Line and name of line are one thing, and dim or come forward as one.
  #   Name without its line to belong to says nothing.
  #   So two are put in two groups wearing same marks rather than in one group.
  let ink = "<g class=\"way" & marks & "\">" &
      "<line class=\"edge\" x1=\"" & $start_x & "\" y1=\"" & $start_y &
      "\" x2=\"" & $end_x & "\" y2=\"" & $end_y & "\" style=\"stroke: " &
      colourArm(side) & "; stroke-linecap: round" & broken & "\"/></g>"
  (ink, "<g class=\"way naming" & marks & "\">" &
    stack(label_x, label_y, naming, FONT_LABEL & "; fill: " & colourArm(side),
      "edge-plate") & "</g>")


func nameArc(a, b: Frame; standing: Option[Frame]): string =
  ## Name compound move that curve stands for, and hand it moves where it
  ##     can.
  ##   Stood on one end, curve has direction like any other line.
  ##     So it can be named for move away from reader, hand and all.
  ##   Stood on neither, it is one drawing of move that can be led either way.
  ##     Compound move `place` carries same hand of follow whichever way it is led.
  ##       So it can still be named for that hand.
  ##     Compound move `cut` carries whichever hand ends up on top.
  ##       That is other one going other way.
  ##       So curve that named one of them would be wrong on half of times it was read.
  ##       There it says only what it is.
  let helper = compound(a, b)
  if helper.isNone:
    return ""
  if standing == some(a):
    return nameCompound(a, b)
  if standing == some(b):
    return nameCompound(b, a)
  let there = nameCompound(a, b)
  if there == nameCompound(b, a): there else: helper.get.name


func arc(
  a, b: Frame; name: string; standing, was: Option[Frame]; used: var seq[Bounds]
): (string, string) =
  ## Draw compound move as curve, since no single move joins two frames.
  ##   Ink and name apart, for reason `edge` parts them.
  let
    (start_x, start_y) = centreFrame(a)
    (end_x, end_y) = centreFrame(b)
    middle_x = (start_x + end_x) div 2
    dip = DIP_ARC + (abs(start_x - end_x) div 5)
    is_lit = standing == some(a) or standing == some(b)
    is_lit_prev = was == some(a) or was == some(b)
    lit = (if is_lit: " lit" else: "") & waking(is_lit, is_lit_prev, was.isSome)
  # Drawn as two halves, each in ink of arm that acts as you travel into it.
  #   Ordinary line has one ink, because same arm acts whichever way it is read.
  #   Compound move has two, because arm that acts depends on which way you are going.
  #     For `place` it is arm that ends up holding, and for `cut` arm that ends up on top.
  #     Routine `sideCompound` gives that arm.
  #   Splitting curve is what lets it say both without lying about either.
  #   It stays dashed, because it is still two moves.
  let
    (control_x, control_y) = (middle_x, max(start_y, end_y) + dip)
    (first_control_x, first_control_y) = ((start_x + control_x) div 2, (start_y + control_y) div 2)
    (second_control_x, second_control_y) = ((control_x + end_x) div 2, (control_y + end_y) div 2)
    halfway_x = (first_control_x + second_control_x) div 2
    halfway_y = (first_control_y + second_control_y) div 2

  func ink(side: Option[Side]): string =
    ## Pick half's own arm's ink, or quiet ink where no arm acts.
    if side.isSome: colourArm(side.get) else: DIM

  var curve = "<g class=\"join" & lit & "\">" &
      "<path class=\"arc\" d=\"M" & $start_x & " " & $start_y &
      "Q" & $first_control_x & " " & $first_control_y &
      " " & $halfway_x & " " & $halfway_y & "\" style=\"stroke: " & ink(sideCompound(b, a)) &
      "\"/>" &
      "<path class=\"arc\" d=\"M" & $halfway_x & " " & $halfway_y &
      "Q" & $second_control_x & " " & $second_control_y &
      " " & $end_x & " " & $end_y & "\" style=\"stroke: " & ink(sideCompound(a, b)) &
      "\"/>"
  curve.add "</g>"
  # Curve is at its lowest halfway along, which is half dip below row.
  let (label_x, label_y) = placeBelow(middle_x, max(start_y, end_y) + dip div 2 + 4, @[name], used)
  (curve, "<g class=\"join naming" & lit & "\">" &
    stack(label_x, label_y, @[name], FONT_LABEL & "; fill: " & DIM, "arc-plate") &
    "</g>")


func nodeAt*(target: Frame; centre_x, centre_y, width: int; classes: string; extra = ""): string =
  ## Draw one frame at place, with its name above it.
  ##   Both drawings put frames somewhere; only they know where.
  ##   Keeping drawing of node here means two agree on what frame looks like.
  ##     They agree there even though they disagree about everything else.
  let
    height = heightFrame(width)
    plate = plateNode(centre_x, centre_y, width)
  result = "<g class=\"node " & classes & "\" data-frame=\"" & target.key &
      "\"" & extra & ">"
  result.add "<rect class=\"node-plate\" x=\"" & $plate.x & "\" y=\"" & $plate.y &
      "\" width=\"" & $plate.width & "\" height=\"" & $plate.height & "\" rx=\"" &
      $RADIUS_PLATE & "\"/>"
  result.add renderFramePlaced(target, centre_x - width div 2, centre_y - height div 2, width)
  # Name goes above picture, leaving space below for curves.
  # It gets plate of its own, as every other name in drawing has.
  #   Lines leave frame from its middle, so they run out through words above it.
  #   Word with line drawn through it is not word.
  let (name_x, name_y, name_width, name_height) = boundsName(target, centre_x, centre_y, width)
  result.add "<rect class=\"name-plate\" x=\"" & $name_x & "\" y=\"" & $name_y &
      "\" width=\"" & $name_width & "\" height=\"" & $name_height & "\" rx=\"3\"/>"
  result.add text(
    centre_x,
    centre_y - height div 2 - RISE_NAME,
    target.describe,
    FONT_LABEL & "; fill: " & INK_TEXT,
    "node-name",
  )
  result.add "</g>"


func frameStanding(target: Frame, where: Option[Frame]): (bool, bool, bool) =
  ## Get how frame stands to wherever couple are: held, reachable, or two.
  if where.isNone:
    return (false, false, false)
  (where == some(target), classify(where.get, target).isSome,
    compound(where.get, target).isSome)


func markAt*(centre_x, centre_y, width: int; extra = ""): string =
  ## Draw mark that says which frame is being held.
  ##   Its own element rather than heavier line on frame's own plate.
  ##     It has to be able to leave one frame and arrive at another.
  ##     Taking move is mark passing along way taken.
  ##     Mark that were part of frame could only blink from one to other.
  ##   Drawn to shape of frame's plate, from one plate (`plateNode`).
  ##     So both drawings say *here* with same ring in same place.
  ##     Drawing that also thickened plate underneath would be saying it
  ##         twice.
  let plate = plateNode(centre_x, centre_y, width)
  "<rect class=\"mark\" x=\"" & $plate.x & "\" y=\"" & $plate.y & "\" width=\"" &
      $plate.width & "\" height=\"" & $plate.height & "\" rx=\"" & $RADIUS_PLATE & "\"" &
      extra & "/>"


func node(target: Frame; standing, was: Option[Frame]): string =
  ## Draw one frame in its row, on map of everything.
  let
    (centre_x, centre_y) = centreFrame(target)
    (is_here, is_reachable, is_compound) = frameStanding(target, standing)
    (is_here_prev, is_reachable_prev, is_compound_prev) = frameStanding(target, was)
    is_within = is_here or is_reachable or is_compound
  nodeAt(target, centre_x, centre_y, WIDTH_NODE,
    (if is_here: "here " else: "") & (if is_reachable: "reachable " else: "") &
    (if is_compound: "two" else: "") &
    waking(is_within, is_here_prev or is_reachable_prev or is_compound_prev, was.isSome))



#[ Map ]#

const TEMPO_WIDE* = Tempo(
  ## Hold how long this drawing takes to say move.
  ##   Every frame is already drawn and in its place.
  ##     So there is nothing to clear before mark can move, and nothing to build after it.
  ##     Mark goes, what is within reach of it changes as it goes, and drawing has finished.
  ##     Made to wait out close drawing's clauses, it would only look stuck.
  pass_at: 0'ms,
  pass: 260'ms,
  settle: MARGIN_SEAM,
  grown: 0'ms,
)


func renderMap*(here: Option[Frame], motion = Motion.Still, taken = none(Frame)): string =
  ## Draw graph, with couple standing on one frame if they are
  ##     dancing.
  ##   While move is being made, this is drawn as frame being *reached* will have it.
  ##     Whatever that changes fades from how frame being left had it.
  ##     Mark is exception: it starts where couple are.
  ##       It carries distance to where they are going, which is move itself.
  ##     So what drawing settles into is already drawing for where mark lands.
  let
    is_leaving = motion == Motion.Leaving and taken.isSome
    standing = if is_leaving: taken else: here
    was = if is_leaving: here else: none(Frame)
  result = "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 " &
      $WIDTH_MAP & " " & $HEIGHT_MAP & "\" class=\"map" &
      (if is_leaving: " leaving" else: "") &
      (if here.isNone: " unread" else: "") & "\" style=\"" &
      stylePass(TEMPO_WIDE) & "\" role=\"img\">" &
      "<title>Every frame, and every move between them</title>"

  # Every line goes down before any word does.
  #   Name carries plate to keep drawing out from under it.
  #   Plate can only hide what is already there.
  #   Written as each line is drawn, name would be struck through by next line to cross it.
  #   So ink and names are gathered apart and laid in turn.
  #
  # Names are *placed* in other order.
  #   Curves are placed first, because each has only one place it can be named.
  #   Every name after has to keep clear of ones already put down.
  var
    used = boundsFrame()
    ink, names = ""
    curve_ink, curve_names = ""
    drawn: seq[string] = @[]
  for source in FRAMES:
    for target in FRAMES:
      let helper = compound(source, target)
      if helper.isNone:
        continue
      let pair = sorted(@[source.key, target.key]).join("-")
      if pair in drawn:
        continue
      drawn.add pair
      let (drawing, naming) = arc(
        source,
        target,
        nameArc(source, target, standing),
        standing,
        was,
        used,
      )
      curve_ink.add drawing
      curve_names.add naming

  # Straight lines, their names taking whatever room curves' left.
  drawn = @[]
  for source in FRAMES:
    for move in moves(source):
      let pair = sorted(@[source.key, move.to.key]).join("-")
      if pair in drawn:
        continue
      drawn.add pair
      let (drawing, naming) = edge(source, move.to, move.side, standing, was, taken, used)
      ink.add drawing
      names.add naming
  result.add ink & curve_ink & names & curve_names

  # Frames go over lines, their plates hiding what runs beneath.
  for target in FRAMES:
    result.add node(target, standing, was)

  # Mark frame held, and how far move chosen carries it.
  if here.isSome:
    # Mark sits on frame held, and carries distance to frame chosen while move is being made.
    #   Taking move is mark passing along line between them.
    #   That is same thing close drawing says.
    let
      (here_x, here_y) = centreFrame(here.get)
      (taken_x, taken_y) = if is_leaving: centreFrame(taken.get) else: (here_x, here_y)
    # Placed by where it is rather than moved to it.
    #   So distance it carries is distance to travel, and not place to jump to.
    result.add markAt(
      here_x,
      here_y,
      WIDTH_NODE,
      " style=\"--mx: " & $(taken_x - here_x) & "px; --my: " & $(taken_y - here_y) & "px\"",
    )
  result.add "</svg>"
