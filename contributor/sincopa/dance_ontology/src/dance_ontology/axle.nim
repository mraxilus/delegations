## Draw rotation axis as what it is: one line, with couple on it.
##
##   Hand-to-hand half is graph, so it is drawn as graph.  Rotation
##     is not -- it is single quantity, twist, and every frame state of one
##     frame held at one height is somewhere along it.  So it is drawn as
##     axle: frame states laid out in order they are turned into,
##     couple standing on one, and every turn out of it as arc from where
##     they are to where it would put them.
##   Turns that cannot be taken are drawn too, dashed and dimmed, for
##     same reason map draws frames you cannot reach.
##     Cost of drawing refused: ink and room spent on turns couple
##       cannot take.  Accepted -- drawing that showed only what is
##       allowed would be menu, and what makes this more than menu is that
##       it can show turn and refuse it in same breath.
##   Nothing places this drawing yet.  Explorer's Dance view is graph-first
##     and rotation exploration moved to design workbench, so
##     axle waits for page that stands frame states in links.  `test_axle`
##     holds its laws green in meantime, so wait cannot rot.

{.experimental: "strictFuncs".}

import std/options

import ./[diagram, map, motion, rotation]



#[ Layout ]#

const
  AXLE_HEIGHT* = 360  ## Set height axle drawing asks its viewBox for.
  NODE_WIDTH = 84  ## Set width frame state is drawn at along axle.
  STEP = 132  ## Set distance along axle between one half turn and next.
  AXLE_Y = 250  ## Set row frame states are drawn in, under their arcs.
  NAME_RISE = 14  ## Set distance from top of picture up to its name.
  ARC_RISE = 100  ## Set how far above axle shortest turn's arc reaches.
  LABEL_FONT = "font: 11px 'Noto Sans', ui-sans-serif, system-ui, sans-serif"


func axleWidth*: int =
  ## Get how wide axle has to be for frame states that stand on it.
  ##   Constant expression today -- every frame state stands on same axle
  ##     -- and callable so width can start depending on frame state
  ##     without callers changing.  It used to take frame state and
  ##     read nothing from it, which promised dependence untruthfully.
  2 * int(MOST_TURN) * STEP + NODE_WIDTH + 60


func centre*(stood: FrameState, twist: HalfTurns): (int, int) =
  ## Get where twist sits along axle.
  ##   Placed by twist itself rather than by index, so distance
  ##     between two frame states on drawing is size of turn between
  ##     them.  Half turn is one step wherever it is taken.
  (axleWidth() div 2 + int(twist) * STEP, AXLE_Y)


func placed*(stood: FrameState, twist: HalfTurns): HalfTurns =
  ## Get where twist from this frame stands along axle.
  ##   Twist itself, but for hold that keeps orientation alone (`isKeepingTwist`), which
  ##     stands at orientation it keeps: couple who turn for ever stand at two places.
  if stood.isKeepingTwist:
    return twist
  var at = stood
  at.twist = twist
  at.canonical.twist


func standing*(stood: FrameState): seq[HalfTurns] =
  ## Get every twist this frame, held at these heights, can stand at, once each.
  ##   Same-name pair above stands six: its far swan is two turns from its cross, past every
  ##     turn workbook offers.
  for twist in -MOST_TURN..MOST_TURN:
    if stood.isHolding(twist) and placed(stood, twist) == twist:
      result.add twist



#[ Drawing ]#

func arc(stood: FrameState, twist: HalfTurns, is_refused: bool): string =
  ## Draw one landing as arc from where couple are to where it puts
  ##   them.
  ##   One arc per place turn lands, not one per turn.  Twelve turns land
  ##     in six places, because turn is stored as one number for
  ##     couple and that number does not care which of them moved -- so
  ##     twelve arcs would be six drawn twice, on top of each other, saying
  ##     same thing.  Which dancer takes it is in list beside
  ##     drawing, where there is room to say it.
  ##   Named by way twist turns, seen from above (`turnName`), as frame states on axle are.
  ##     Arc stands for follow's turn one way and lead's turn other, so dancer's right or
  ##     left would be wrong for one of them.
  ##     Hold that keeps orientation alone names size alone (`turnNameKept`): its arc stands
  ##       for half turn and turn and half, either way.
  let
    (start_x, start_y) = centre(stood, stood.twist)
    (end_x, end_y) = centre(stood, twist)
    reach = int(abs(twist - stood.twist))
    # Stacked by how far turn goes, so long arc clears short one rather
    # than crossing it twice.
    lift = ARC_RISE + reach * 30
    (control_x, control_y) = ((start_x + end_x) div 2, start_y - lift)
    told = stood.turnNameKept(twist - stood.twist)
  result = "<g class=\"turn" & (if is_refused: " refused" else: "") & "\">" &
      "<path class=\"turn-line\" d=\"M" & $start_x & " " & $(start_y - 58) & "Q" & $control_x &
      " " & $control_y & " " & $end_x & " " & $(end_y - 58) & "\"/>"
  # TODO: Half-turn plates either side of couple overlap by 16 px, measured 2026-10-22 over
  #   every frame state's axle: way named from above is longer than `STEP` leaves room for.
  #   Candidates: stagger plates of one reach by way, or widen `STEP`, which widens axle.
  #   Evidence needed: page that places axle, and style it gives plate.
  let (label_x, label_y) = (control_x, start_y - lift * 3 div 4)
  result.add "<rect class=\"turn-plate\" x=\"" & $(label_x - told.len * 3 - 5) &
      "\" y=\"" & $(label_y - 9) & "\" width=\"" & $(told.len * 6 + 10) &
      "\" height=\"15\" rx=\"3\"/>"
  result.add "<text class=\"turn-name\" x=\"" & $label_x & "\" y=\"" & $(label_y + 3) &
      "\" text-anchor=\"middle\" style=\"" & LABEL_FONT & "\">" & told & "</text>"
  result.add "</g>"


func renderAxle*(stood: FrameState, motion = Motion.Still, taken = none(HalfTurns)): string =
  ## Draw twist axis, frame states on it, and every turn out of one held.
  let
    width = axleWidth()
    is_leaving = motion == Motion.Leaving and taken.isSome
    here = if is_leaving: taken.get else: stood.twist
  result = "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 " & $width &
      " " & $AXLE_HEIGHT & "\" class=\"axle" & (if is_leaving: " leaving" else: "") &
      "\" style=\"" & passStyle(WIDE_TEMPO) & "\" role=\"img\">" &
      "<title>" & stood.describe & ", and every turn out of it</title>"

  # Axle itself, drawn width of what stands on it and no wider.
  let ends = standing(stood)
  if ends.len > 0:
    result.add "<line class=\"axle-line\" x1=\"" &
        $centre(stood, ends[0])[0] & "\" y1=\"" & $AXLE_Y & "\" x2=\"" &
        $centre(stood, ends[^1])[0] & "\" y2=\"" & $AXLE_Y & "\"/>"

  # Arcs: one per place turn can land, refused ones included.
  var drawn: seq[HalfTurns] = @[]
  for offer in turnsOffered(stood):
    let place = placed(stood, stood.stored(rotates(offer.who, offer.amount)))
    if place == stood.twist or place in drawn:
      continue
    drawn.add place
    result.add arc(stood, place, offer.refused.isSome)

  # Frame states standing on axle, each named for its turn and its arms.
  for twist in ends:
    var landing = stood
    landing.twist = twist
    landing = landing.canonical  # Same-name pair above: other cross is its own frame.
    let
      (centre_x, centre_y) = centre(stood, twist)
      is_reachable = twist != stood.twist
      classes = "node" & (if twist == here: " here" else: "") &
          (if is_reachable: " reachable" else: "")
    result.add "<g class=\"" & classes & "\" data-frame-state=\"" & landing.key &
        "\">"
    result.add "<rect class=\"node-plate\" x=\"" & $(centre_x - NODE_WIDTH div 2 - 5) &
        "\" y=\"" & $(centre_y - frameHeight(NODE_WIDTH) div 2 - 5) & "\" width=\"" &
        $(NODE_WIDTH + 10) & "\" height=\"" & $(frameHeight(NODE_WIDTH) + 10) &
        "\" rx=\"6\"/>"
    result.add renderFramePlaced(
      landing.frame,
      centre_x - NODE_WIDTH div 2,
      centre_y - frameHeight(NODE_WIDTH) div 2,
      NODE_WIDTH,
      landing.twist,
    )
    let name = stood.turnNameKept(twist)
    result.add "<text class=\"node-name\" x=\"" & $centre_x & "\" y=\"" &
        $(centre_y - frameHeight(NODE_WIDTH) div 2 - NAME_RISE) &
        "\" text-anchor=\"middle\" style=\"" & LABEL_FONT & "\">" & name & "</text>"
    let arms = landing.armName
    if arms.len > 0:
      result.add "<text class=\"node-arms\" x=\"" & $centre_x & "\" y=\"" &
          $(centre_y + frameHeight(NODE_WIDTH) div 2 + 18) &
          "\" text-anchor=\"middle\" style=\"" & LABEL_FONT & "\">" & arms &
          "</text>"
    result.add "</g>"

  # Mark carries distance to where it is going, so taking turn is
  # mark travelling along axle, which is what move is.
  let
    (stood_x, stood_y) = centre(stood, stood.twist)
    (here_x, _) = centre(stood, here)
  result.add markAt(
    stood_x,
    stood_y,
    NODE_WIDTH,
    " style=\"--mx: " & $(here_x - stood_x) & "px; --my: 0px\"",
  )
  result.add "</svg>"
