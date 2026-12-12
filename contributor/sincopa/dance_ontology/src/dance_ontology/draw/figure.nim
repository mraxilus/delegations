## Draw whole picture: two dancers, their connections, and how it moves.
##
##   Static figure is drawn from canonical pose.
##   Animated one samples cycle of poses on one clock, so everything stays in one piece.
##     Bodies are carried rigidly by transforms.
##     Reach is re-routed each frame, with one way round settled for whole move.
##     Cost of sampling: animation is as smooth as its samples, and every
##         sample is full routing.  Accepted -- routes are built once,
##         into markup, not per frame in browser.
##   State that rules say does not exist is refused, not drawn.
##     Routine `renderParts` asserts `isDanceable`.
##     So build fails rather than publishing wrap that does not wrap (rule 7).
##     Cost of refusing at build time: page asking for impossible state dies with assertion.
##       It does not show gap instead.
##       Accepted -- gap is author's decision to make, not drawing's.

{.experimental: "strictFuncs".}

import std/[algorithm, math, options, sequtils, strformat, strutils]

import ./[body, geometry, pose, route, style, terms]


const  #  Set bounds of figure, and room its captions and ring take.
  WIDE = 160.0  ## Set bounds picture with captions needs.
  SIZE = 116.0  ## Set bounds picture needs without captions.
  ROOM_CAPTION = 20.0  ## Leave room caption's words take past point they are set at.
  ROOM_RING = 4.0  ## Leave room past orbit ring for its dashed stroke.

type Twists* = array[Arm, Turns]
  ## Define how far each connection has wound, in turns: what reach swings
  ##     through (rules 27, 28).
  ##   Zero draws straight, half draws cross, whole draws diamond, one and one-half draws swan.
  ##   No pigtail at lone reach's middle: rule 16 leaves no block for it to mark.
  ##   No braid across pair: rule 28's measured winding draws it as geometry.

const TWIST_NONE*: Twists = [0'turns, 0'turns]
  ## Leave nothing wound: every figure but turn figures.



#[ Still Figure ]#

func tonesTwo*(runs: seq[Run]; midpoint: Point; lead_side, follow_side: Arm):
    seq[string] =
  ## Draw one reach in its two hands' own colours, meeting at its middle
  ##     point (rule 9).
  ##   Each half is exactly mark it ends on.
  ##     Lead's is in their arm's ink and deep shade, and follow's in theirs and plain one.
  ##   So line draws pair of colours that names which hands are joined.
  ##     It does not leave that to two marks that go too small to read.
  ##     Shade still says which end is whose when both hands share one hue.
  let (near, far) = splitAt(runs, midpoint)
  @[markupReach(near, DEEP[lead_side]), markupReach(far, INK[follow_side])]


func ghosts*(holds: Holds, levels: Levels, modifiers: Modifiers):
    seq[tuple[who: Dancer, arm: Arm]] =
  ## List every hand that is not where its arm hangs.
  for arm in Arm:
    if holds[arm].isNone:
      continue
    let held = [(Dancer.Lead, arm), (Dancer.Follow, holds[arm].get)]
    for (who, own) in held:
      if slotHand(own, levels[arm], modifiers[arm]) != (own, Slot.Default):
        result.add (who, own)


func settled*(pose: Pose, holds: Holds, levels: Levels, modifiers: Modifiers): Pose =
  ## Get same pose with every hand put in slot its hold settles it
  ##     in.
  ##   There is nothing to solve: settled hand is in one of six places.
  ##     Its own side decides which one, with level and modifier of hold it is part of.
  ##     Rules 2 to 5, and Architect's high lock, say so.
  ##   Hand that is free, or held by hold that has not said both, stays
  ##       where arm hangs.  Hands still move smoothly between slots when
  ##       picture moves; it is settled state that is discrete.
  var wind: Winds
  for arm in Arm:
    if holds[arm].isNone:
      continue
    wind[Dancer.Lead][arm] = windSettled(arm, levels[arm], modifiers[arm])
    let own = holds[arm].get
    wind[Dancer.Follow][own] = windSettled(own, levels[arm], modifiers[arm])
  result = pose
  result.wind = wind


func toBodies(pose: Pose): tuple[lead, follow: route.Body] =
  ## View couple as routing does.
  ((pose.place[Dancer.Lead], pose.facing[Dancer.Lead]),
   (pose.place[Dancer.Follow], pose.facing[Dancer.Follow]))


func isDanceableSettled(
  put: Pose,
  hands: array[Dancer, array[Arm, Point]],
  holds: Holds,
  levels: Levels,
  modifiers: Modifiers
): bool =
  ## Test settled pose as `isDanceable` does, for caller that has settled it and its hands.
  let (lead_body, follow_body) = put.toBodies
  for arm in Arm:
    if holds[arm].isNone:
      continue
    if not isMadeRoundBody(levels[arm], modifiers[arm]):
      continue  # nothing claimed, or high lock, which rule 41 frees
    let ends: route.Ends = (hands[Dancer.Lead][arm],
                            hands[Dancer.Follow][holds[arm].get],
                            lead_body, follow_body)
    if not isWrappingEnough(ends, levels[arm], modifiers[arm]):
      return false
  true


func isDanceable*(
  pose: Pose, holds: Holds, levels = default(Levels), modifiers = default(Modifiers)
): bool =
  ## Test whether every lock and wrap in this hold really is one (rules 7 and 41).
  ##   Lock or wrap position may only be used when line goes round body far enough.
  ##     That is no less than just under half circumference.
  ##     It does not mean anything to have wrap without line actually going round body.
  ##   So whether state exists at all depends on orientation, and this is what says so.
  ##   High lock is one exception (rule 41): no arc is asked of it.
  let put = settled(pose, holds, levels, modifiers)
  isDanceableSettled(put, pointsHand(put), holds, levels, modifiers)


func marksClearing*(put: Pose; a, b: Point): seq[Mark] =
  ## List what settled reach between these two hands has to keep out of
  ##     (rule 22).
  ##   Every hand mark but two it joins, and both chevrons.
  ##     Line through hand mark says that hand is held.
  ##     Line through chevron hides it.
  ##   Each clearance is what that mark actually reaches, so daylight is seen and not guessed.
  ##   This is sole list, read by drawing and by check that measures it.
  ##   Hand is one disc, because hand's mark is compact.
  ##   Chevron is thin V, so it is string of small discs walked along its own two legs.
  ##     Single disc over whole of it would cover middle of body, and push every reach outside it.
  let hands = pointsHand(put)
  for who in Dancer:
    let drawn = pointsChevron(put.place[who], put.facing[who])
    for leg in 0..1:
      for step in 0..STEPS_CHEVRON:
        let part = float(step) / float(STEPS_CHEVRON)
        result.add ((drawn[leg].x + (drawn[leg+1].x - drawn[leg].x) * part,
                     drawn[leg].y + (drawn[leg+1].y - drawn[leg].y) * part),
                    CLEAR_CHEVRON)
    for side in Arm:
      let hand_centre = hands[who][side]
      if not isNought(min(distance(hand_centre, a), distance(hand_centre, b)), RADIUS_BODY):
        result.add (hand_centre, (if who == Dancer.Lead: CLEAR_LEAD else: CLEAR_FOLLOW))


func axisPair*(put: Pose): tuple[along, across: Point, bearing: Degrees] =
  ## Get pair's own axis: way from lead to follow, way
  ##     square to it, and bearing of first.
  let
    lead = put.place[Dancer.Lead]
    follow = put.place[Dancer.Follow]
    span = max(distance(lead, follow), TOLERANCE_ABS * RADIUS_BODY)
    along: Point = ((follow.x - lead.x) / span, (follow.y - lead.y) / span)
  (along, (-along.y, along.x), bearing(follow.x - lead.x, follow.y - lead.y))


func windMeasured*(put: Pose, holds: Holds, arm: Arm): tuple[phi, spread: Degrees] =
  ## Measure how far one connection has wound, in degrees (rules 27, 28).
  ##   Each held hand sits on its own body's rim, and both bodies stand on pair's axis.
  ##     So angle hand makes with that axis is what going round means here.
  ##     Where two ends make same angle, pair is unwound; difference between them is wind.
  ##   Measured, never handed in: drawing told how far it has wound can be told wrong.
  ##     Orbit that keeps its bearing turns nobody and so winds nothing (rule 28).
  ##     Orbit that keeps its side to centre winds as far as it carries (rule 32).
  ##     Measuring reads both answers from pose alone, so neither rule needs code here.
  let
    axis = axisPair(put)
    hands = pointsHand(put)
    a = hands[Dancer.Lead][arm]
    b = hands[Dancer.Follow][holds[arm].get]
    phi_a = bearing(a.x - put.place[Dancer.Lead].x, a.y - put.place[Dancer.Lead].y) - axis.bearing
    phi_b = bearing(b.x - put.place[Dancer.Follow].x,
                    b.y - put.place[Dancer.Follow].y) - axis.bearing
  (phi_a, wrap180(phi_b - phi_a))


func gapDive*(under, over: seq[Point]; meeting: Point): tuple[opens, shuts: float] =
  ## Say where moving reach's break for this crossing opens and shuts,
  ##     measured along whole reach.
  ##   Same gap still reach is cut by, through same two funcs.
  ##     So moving figure breaks where its still breaks, and at same width.
  gapFor(alongAt(under, meeting), lengthPolyline(under), hidesAt(under, over, meeting))


func diver(index: int, on_top: Arm): Arm =
  ## Get arm that dives under at crossing `index` along reach, from arm on top at first.
  ##   Arm on top at first crossing stays on top there, so it is other one that dives.
  ##     They swap at every crossing after.
  ##     That is what makes diamond into twist and not overlap (rule 27).
  ##   Still and moving figures both ask here.
  ##     So neither can hold its own idea of which arm goes under where.
  if (index mod 2 == 0) == (on_top == Arm.Left): Arm.Right else: Arm.Left


func divesPair*(one, other: seq[Point]; turns: Turns): array[Arm, seq[Point]] =
  ## Divide crossings of two wound reaches: say which of them dives at
  ##     each one (`diver`).
  ##   Drawing and checks both ask here, so neither can hold its own idea
  ##       of which arm goes under where.
  let on_top = armOver(turns)
  for i, meeting in crossings(one, other):
    result[diver(i, on_top)].add meeting


func renderParts*(
  pose: Pose,
  holds: Holds,
  levels = default(Levels),
  over = none(Arm),
  free = Free.Fade,
  has_captions = true,
  modifiers = default(Modifiers),
  twist: Twists = TWIST_NONE,
  should_clear_marks = false,
): seq[string] =
  ## Draw every element of one pose, in order picture is read from.
  ##   `should_clear_marks` asks straight reach to bend round marks it does
  ##       not join (rule 22).  It is off by default so that only pages
  ##       that have been looked at under rule take it.
  # Every still drawing path comes through here, so this is where still figure's hands are put.
  #   Pose handed in ready-made is settled exactly like one built below.
  # Lock or wrap that does not go round body is not one.
  #   State that cannot be danced is edge that is not drawn.
  #   So this refuses rather than drawing something rules say does not exist.
  let
    put = settled(pose, holds, levels, modifiers)
    hands = pointsHand(put)
    (lead_body, follow_body) = put.toBodies
  doAssert isDanceableSettled(put, hands, holds, levels, modifiers),
    &"Undanceable state asked for; got `{holds}` at `{levels}`, `{modifiers}`."

  # Lay ring, borders and chevrons under hands.
  var bits = @[renderRing(put), border(put, Dancer.Lead),
               border(put, Dancer.Follow)]
  for who in Dancer:
    bits.add chevron(put.place[who], put.facing[who])
  # Where each displaced hand came from, as grey outline of its own mark.
  # Lock or wrap settles hand at slot (`settled`), and slot says nothing of how far hand was taken.
  #   Ghost of place it left says it instead.
  #   Hand still at home has no ghost to confuse it with.
  for (who, arm) in ghosts(holds, levels, modifiers):
    let home = pointHand(put.place[who], put.facing[who], arm)
    bits.add hand(home.x, home.y, who == Dancer.Lead, arm, is_held = false, free = Free.Grey)
  # Wound pair crosses: once by half turn, twice by whole one.
  #   That makes cross or diamond (rules 27, 28).
  let is_winding = holds[Arm.Left].isSome and holds[Arm.Right].isSome and
      not (twist[Arm.Left] =~ 0'turns)
  # And wound pair says which way it wound by which arm it keeps on top.
  #   So wind names over-arm, rather than caller saying it twice.
  let on_top = if not is_winding: over else: some(armOver(twist[Arm.Left]))
  var routes: array[Arm, seq[Point]]
  for arm in Arm:
    if holds[arm].isNone:
      continue
    let ends: route.Ends = (hands[Dancer.Lead][arm],
                            hands[Dancer.Follow][holds[arm].get],
                            lead_body, follow_body)
    if levels[arm] == some(Level.Above):
      # Over head: nothing is in way from above.
      #   Wind is said by crossing rather than by hugging (rules 1 and 14).
      routes[arm] =
        if is_winding:
          # Pose says where hands are and which way arm went round; wind says how far.
          # Half turn's sweep is pose's own, since hands really have swapped sides.
          # Whole turn's is full round on top of it.
          wound(
            ends.a,
            ends.b,
            axisPair(put).across,
            windMeasured(put, holds, arm).phi,
            degrees(twist[arm]),
            share = shareWind(twist[arm], arm, holds.isSwanFaceToBack),
          )
        elif should_clear_marks:
          reachCleared(ends.a, ends.b, marksClearing(put, ends.a, ends.b))
        else:
          reachStraight(ends.a, ends.b)
    else:
      # What hold says, if it says anything; short way if not.
      routes[arm] = routed(ends, wayFor(ends, levels[arm], modifiers[arm])).get.points
  # Wound pair meets more than once, and rope alternates.
  #   Each strand dives under at every second crossing.
  #   So crossings are found once, in order along line, and shared out between two arms.
  var dives: array[Arm, seq[Point]]
  if is_winding:
    dives = divesPair(routes[Arm.Left], routes[Arm.Right], twist[Arm.Left])

  # Draw arm under first, so arm on top covers it.
  let order = if on_top == some(Arm.Left): [Arm.Right, Arm.Left] else: [Arm.Left, Arm.Right]
  for arm in order:
    if holds[arm].isSome:
      let
        points = routes[arm]
        runs =
          if is_winding: cutGapsAt(points, routes[other(arm)], dives[arm])
          elif on_top == some(other(arm)): cutGap(points, routes[other(arm)])
          else: @[points]
      bits.add tonesTwo(runs, points[points.len div 2], arm, holds[arm].get)
  for arm in Arm:
    let hand_centre = hands[Dancer.Lead][arm]
    bits.add hand(
      hand_centre.x,
      hand_centre.y,
      is_leading = true,
      arm = arm,
      is_held = holds[arm].isSome,
      level = levels[arm],
      free = free,
    )
  for own in [Arm.Right, Arm.Left]:
    let
      hand_centre = hands[Dancer.Follow][own]
      by = Arm.toSeq.filterIt(holds[it] == some(own))
      level = if by.len > 0: levels[by[0]] else: none(Level)
    bits.add hand(
      hand_centre.x,
      hand_centre.y,
      is_leading = false,
      arm = own,
      is_held = by.len > 0,
      level = level,
      free = free,
    )
  if has_captions:
    for arm in Arm:
      bits.add caption(put.place[Dancer.Lead], put.facing[Dancer.Lead], arm,
                       (if arm == Arm.Left: "Left" else: "Right"),
                       put.wind[Dancer.Lead][arm], DEEP[arm])
    for own in [Arm.Right, Arm.Left]:
      bits.add caption(
        put.place[Dancer.Follow],
        put.facing[Dancer.Follow],
        own,
        nameHand(own),
        put.wind[Dancer.Follow][own],
        INK[own],
      )
  bits.filterIt(it.len > 0)


func extent*(pose: Pose, has_captions = true): float =
  ## Measure how far this pose reaches from origin, ring and captions
  ##     included.
  let edge = if has_captions: RADIUS_CAPTION + ROOM_CAPTION else: EXTENT_HAND
  for who in Dancer:
    result = max(result, hypot(pose.place[who].x, pose.place[who].y) + edge)
  if pose.ring.isSome:
    let (centre, radius) = pose.ring.get
    result = max(result, hypot(centre.x, centre.y) + radius + ROOM_RING)


func view*(half: float): string =
  ## Write square viewBox figure fills.
  &"""viewBox="{numeral(-half)} {numeral(-half)} {numeral(2 * half)} {numeral(2 * half)}""""


func renderFigure*(
  classes: string,
  holds: Holds,
  levels = default(Levels),
  over = none(Arm),
  lead_turn = 0'deg,
  follow_turn = 0'deg,
  free = Free.Fade,
  has_captions = true,
  pose = none(Pose),
  half = none(float),
  modifiers = default(Modifiers),
  twist: Twists = TWIST_NONE,
  should_clear_marks = false,
): string =
  ## Draw one picture, canonical unless pose is handed in already turned.
  let
    drawn = if pose.isSome: pose.get
            else: canonicalise(
              spinAbout(spinAbout(rest(), Dancer.Lead, lead_turn), Dancer.Follow, follow_turn),
            )
    bounds = if half.isSome: half.get
          else: (if has_captions: WIDE else: SIZE) / 2
    bits = renderParts(
      drawn,
      holds,
      levels = levels,
      over = over,
      free = free,
      has_captions = has_captions,
      modifiers = modifiers,
      twist = twist,
      should_clear_marks = should_clear_marks,
    )
  &"""<svg class="{classes}" {view(bounds)}>""" & "\n        " &
      bits.join("\n        ") & "\n      </svg>"



#[ Animated Figure ]#

func series*(steps: seq[float]): string =
  ## Say one animated value's frames on one clock.
  steps.mapIt(numeral(it)).join(";")


func series*(steps: seq[string]): string =
  ## Say one animated pair's frames on one clock, already written out.
  steps.join(";")


func beat*(t: float): string =
  ## Write one moment of animation's clock, finely enough to keep
  ##     frames in order.
  ##   Not `numeral`, which writes tenths: whole move is one unit long here.
  ##     So one tenth would collapse whole stages of it into same instant.
  let written = formatFloat(t, ffDecimal, 4)
  result = written.strip(leading = false, chars = {'0'})
                  .strip(leading = false, chars = {'.'})
  if result.len == 0:
    result = "0"


func keyed*(times: seq[float], count: int): string =
  ## Say when each frame of animation is due, where they are not evenly
  ##     spread (rule 26).
  ##   Evenly spread is what browser assumes, so nothing is written for it.
  ##     Move that spends its clock evenly says so by saying nothing.
  ##     Only move that ranks its stages carries extra attribute.
  if times.len != count or count < 2:
    return ""
  for i, t in times:
    if not (t =~ float(i) / float(count - 1)):
      return &""" keyTimes="{times.mapIt(beat(it)).join(";")}""""
  ""


func animate*(
  attribute: string, steps: seq[float], duration: float, times: seq[float] = @[]
): string =
  ## Animate one attribute over cycle.
  &"""<animate attributeName="{attribute}" values="{series(steps)}"""" &
      keyed(times, steps.len) &
      &""" dur="{duration}s" repeatCount="indefinite"/>"""


func paired*(markup, inner: string): string =
  ## Reopen self-closing element so it can carry its own animations.
  let tag = markup[1..<markup.find(' ')]
  markup[0 .. ^3] & ">" & inner & "</" & tag & ">"

const GAPS_DRAWN = 2
  ## Count breaks moving reach has room for, whether it uses them or not.
  ##   Two, because swan crosses three times and alternation puts two
  ##       of those on one connection (rule 31).  Every frame writes same
  ##       number of them, which is what lets pattern be animated at all.


func dashedAt*(points: seq[Point], dives: seq[tuple[opens, shuts: float]], starts = 0.0):
    tuple[pattern, offset: string] =
  ## Say moving reach's breaks as dash pattern: run, gap, run, gap, and rest
  ##     of it (rule 29).
  ##   Still reach is cut into runs where it dives under its partner.
  ##     But number of runs changes with number of crossings.
  ##     Path that changes shape cannot be morphed between frames.
  ##     Dash puts same break in same place, and leaves path one piece.
  ##   Where this half of reach has no crossing in it, break is zero long.
  ##     That draws as no break at all.
  ##     So every frame says `2 * GAPS_DRAWN + 1` numbers whether it is broken or not.
  ##     Nothing jumps.
  ##   Crossing that sits on join between two halves breaks both of them.
  ##     Each breaks by as much of gap as falls inside it.
  ##     So break slides across middle instead of hopping.
  ##   That is why dive is given as how far along *whole* reach it lies.
  ##     Parameter `starts` says where this half begins.
  ##     How near crossing is in plane says nothing about where on line it falls.
  ##       That holds once line snakes back past itself (rule 31).
  ##     Taking nearness for position would draw breaks where there is no crossing.
  ##   Pattern is written one gap longer than it needs, and started one gap in.
  ##     That comes to same line, and keeps first dash off zero.
  ##     Zero-length dash under round cap is drawn as dot.
  ##     Break that begins at half's own start would leave one.
  ##   Room for `GAPS_DRAWN` of them, always written and mostly zero long:
  ##     Swan crosses three times, and alternation puts two of those on one connection (rule 31).
  ##     Frame has none at all.
  ##     Markup has to say same number of things either way.
  let runs = alongPoints(points)
  # Where along this half each break falls, in order, so pattern reads from one end to other.
  #   Gap is centred on crossing, and clipped to this half's own ends.
  #     That is what lets it cross join without flickering.
  #   Crossing outside this half leaves nothing.
  var breaks: seq[tuple[opens, shuts: float]]
  for dive in dives:
    var
      opens = clamp(dive.opens - starts, 0.0, runs[^1])
      shuts = clamp(dive.shuts - starts, 0.0, runs[^1])
    # Sliver of paint at seam between two halves draws as dot under round cap.
    #   Dot sitting inside break reads as line coming through it.
    # So piece too short to read as line is given to break there, since other half carries line on.
    #   Only at seam.
    #     Other end of half is hand, where `gapFor` has already left piece long enough to read.
    #     Taking it would draw reach stopping short of its own hand.
    #   Half that starts at nothing is first, so its seam is its end.
    #   Half that starts further along is second, and its seam is its start.
    if shuts > opens:
      if starts > 0 and opens < RUN_SEEN:
        opens = 0.0
      if starts <= 0 and runs[^1] - shuts < RUN_SEEN:
        # Past end rather than to it.
        #   Pattern is measured along polyline, and spent along smoothed curve drawn through it.
        #   That curve is slightly longer.
        #   So gap stopping at polyline's end leaves curve's own tail painted, which is dot again.
        shuts = runs[^1] + WIDTH_LINK
      breaks.add (opens, shuts)
  breaks = breaks.sortedByIt(it.opens)
  # Two crossings close together leave hair of paint between their breaks.
  #   It draws as dot for same reason.
  #   One break covers both.
  var joined: seq[tuple[opens, shuts: float]]
  for gap in breaks:
    if joined.len > 0 and gap.opens - joined[^1].shuts < RUN_SEEN:
      joined[^1].shuts = max(joined[^1].shuts, gap.shuts)
    else:
      joined.add gap
  breaks = joined
  # Run, gap, run, gap: one pair per break pattern has room for.
  var
    lengths: seq[float]
    at = 0.0
  for k in 0..<GAPS_DRAWN:
    let
      gap = if k < breaks.len: max(breaks[k].shuts - breaks[k].opens, 0.0)
            else: 0.0
      # Break there is none of is parked one whole line past end.
      #   So run before it is long rather than nothing.
      #   Zero-length dash under round cap is drawn as dot.
      #   Unused gap must leave no mark at all.
      opens = if gap > 0: max(breaks[k].opens, at) else: at + float(LONG_ENOUGH)
    lengths.add opens - at
    lengths.add gap
    at = opens + gap
  # Pattern is written one gap longer at front, and started one gap in.
  #   That comes to same line, and keeps first dash off zero.
  var says = @[numeral(lengths[0] + lengths[1])]
  for k in 1..<lengths.len:
    says.add numeral(lengths[k])
  says.add numeral(LONG_ENOUGH)
  (says.join(" "), numeral(lengths[1]))


func facings*(poses: seq[Pose], who: Dancer): seq[Degrees] =
  ## Get dancer's facing through cycle, continuous so it turns way
  ##     it turned.
  ##   Wrapped angles step from 179 to -179 at half turn.
  ##     They are read as most of one turn other way.
  ##     Body then spins backwards while its own hands, placed absolutely, travel right way.
  continuous(poses.mapIt(it.facing[who]))


func posesAnimated*(
  classes: string,
  holds: Holds,
  walk: seq[Pose],
  half = none(float),
  levels = default(Levels),
  modifiers = default(Modifiers),
  duration = 9.6,
  times: seq[float] = @[],
  wound = 0'turns,
): string =
  ## Draw one picture moving through walk of poses handed in.
  ##   Every moving figure comes through here.
  ##     Its walk is whole move's cycle, or one edge of state graph rocked back and forth.
  ##   `times` says when each frame is due, for move that ranks its own stages (rule 26).
  ##     Without it, frames are evenly spread, which is what browser does anyway.
  ##   `wound` says how far pair was already wound at first frame.
  ##     What drawing can measure for itself is how far wind *changes*.
  ##       Whole turn puts every hand back where it was.
  ##     So whole turns already in hold are one thing walk has to be told (rule 28).
  ##   One routine in commented stages, and not one routine for each stage.
  ##     Ring, bodies, reaches and hands each read same settled poses.
  ##     Each adds to one markup in order it is painted (Article X.4).
  ##     Cost: one long routine, read in one place.
  let
    poses = walk.mapIt(settled(it, holds, levels, modifiers))
    bounds = if half.isSome: half.get
          else: poses.mapIt(extent(it, has_captions = false)).max
    hands = poses.mapIt(pointsHand(it))

  # Gather parts of moving figure, ring first.
  var bits: seq[string]
  # Ring is drawn only where one is happening.
  #   Move nobody orbits in has no ring at all, rather than ring of no radius.
  #   Mark says *somebody is going round somebody*.
  #     Mark that is always there, invisible, says it of every move.
  if poses.anyIt(it.ring.isSome):
    var ring_centre_x, ring_centre_y, ring_radius: seq[float]
    for pose in poses:
      let ring = pose.ring.get((centre: (0.0, 0.0), radius: 0.0))
      ring_centre_x.add ring.centre.x
      ring_centre_y.add ring.centre.y
      ring_radius.add ring.radius
    bits.add paired(
      &"""<circle cx="0" cy="0" r="0" fill="none" stroke="{QUIET}"""" &
      """ stroke-width="1" stroke-dasharray="3 4"/>""",
      animate("cx", ring_centre_x, duration, times) &
      animate("cy", ring_centre_y, duration, times) &
      animate("r", ring_radius, duration, times),
    )

  # Body is rigid: only where it is and which way it faces ever change.
  #   So it is drawn once, at origin facing up, and carried about by pair of transforms.
  #   That is exact, and spares markup one boundary per frame.
  for who in Dancer:
    var still = rest()
    still.place[who] = (0.0, 0.0)
    still.facing[who] = 0'deg
    still.wind[who] = poses[0].wind[who]
    let places = poses.mapIt(&"{numeral(it.place[who].x)} {numeral(it.place[who].y)}")
    bits.add "<g>" &
        """<animateTransform attributeName="transform" type="translate"""" &
        &""" values="{series(places)}"""" & keyed(times, poses.len) &
        &""" dur="{duration}s" repeatCount="indefinite"/>""" &
        """<animateTransform attributeName="transform" type="rotate"""" &
        &""" additive="sum" values="{series(facings(poses, who).mapIt(float(it)))}"""" &
        keyed(times, poses.len) &
        &""" dur="{duration}s" repeatCount="indefinite"/>""" &
        border(still, who) & chevron(still.place[who], still.facing[who]) &
        "</g>"

  # One reach per frame, and every frame same number of points.
  #   Whole of it is this: **one way round both bodies for entire move** (rule 1).
  #   What browser draws between two sample frames is two reaches blended point by point.
  #     Two neighbouring frames may disagree about which side of body line passes.
  #     In between, they are drawn as line sweeping straight through that body.
  #     Only `above` connection may ever do that.
  #   Settling way round once, before any frame is routed, makes disagreement impossible.
  #     It is not merely unlikely.
  #   Halves are split at fixed index, which even resampling makes middle of line.
  #     So both shades morph as one shape.
  #
  # Both arms are routed before either is drawn.
  #   Crossing is fact about two of them together.
  #   Each has to know where it dives under other (rule 29).
  var
    routes: array[Arm, seq[seq[Point]]]
    winds: array[Arm, seq[Degrees]]
  for arm in Arm:
    if holds[arm].isNone:
      continue
    let site = holds[arm].get
    var frames: seq[route.Ends]
    for i, frame_hands in hands:
      frames.add (frame_hands[Dancer.Lead][arm], frame_hands[Dancer.Follow][site],
                  (poses[i].place[Dancer.Lead],
                   poses[i].facing[Dancer.Lead]),
                  (poses[i].place[Dancer.Follow],
                   poses[i].facing[Dancer.Follow]))
    if levels[arm] == some(Level.Above):
      # Over head: from above nothing is in way, and nothing hugs
      #     (rules 1, 14).
      # Pair winds as it turns, and drawing follows rather than being told (rule 28).
      # How far it has wound is measured on every frame, and read as one continuous turning.
      #   So reach that has gone right round is not mistaken for one that has not moved.
      #   So too nothing jumps between two frames.
      if holds[other(arm)].isSome:
        let
          measured = poses.mapIt(windMeasured(it, holds, arm))
          seen = continuous(measured.mapIt(it.spread))
        # Measured from where it started, and started from where
        #     hold says: two together are whole of winding.
        winds[arm] = seen.mapIt(it + degrees(wound) - seen[0])
        for i, ends in frames:
          routes[arm].add wound(
            ends.a,
            ends.b,
            axisPair(poses[i]).across,
            measured[i].phi,
            winds[arm][i],
            share = shareWind(turns(winds[arm][i]), arm, holds.isSwanFaceToBack),
          )
      else:
        routes[arm] = frames.mapIt(reachStraight(it.a, it.b))
    else:
      # Hold that says which way round says it for every frame at once:
      #     slot is fixed relative to its facing, so direction is too.
      # Where it says nothing, one way is picked for whole move instead.
      let
        said = wayFor(frames[0], levels[arm], modifiers[arm])
        way = if said.isSome: said.get else: wayRoundMove(frames)
      routes[arm] = frames.mapIt(routed(it, some(way)).get.points)

  # Where pair crosses, one of them dives, and it is same one still figure breaks.
  #   Crossings stand in order along reach, and diving arm alternates from first.
  #   First is named by `armOver`, same answer still figure alternates from (rule 29).
  # Moving reach cannot be cut into runs, so it keeps its one piece and wears break as dash.
  #   Number of runs would change from frame to frame.
  #   Path that changes shape cannot morph.
  # Swan crosses three times, so arm can dive more than once.
  #   Every crossing is kept rather than only first (rule 31).
  # Kept as how far along its own reach each dive lies, not as where it is on page.
  #   Snake passes near its own line again further along.
  var dives: array[Arm, seq[seq[tuple[opens, shuts: float]]]]
  if holds[Arm.Left].isSome and holds[Arm.Right].isSome:
    for i in 0..<poses.len:
      var mine: array[Arm, seq[tuple[opens, shuts: float]]]
      let
        turned_by = if winds[Arm.Left].len == poses.len: winds[Arm.Left][i]
                    else: 0'deg
        # In turns, since every other reader of wind counts them; `winds`
        #     counts degrees.
        on_top = armOver(turns(turned_by))
      for k, meeting in crossings(routes[Arm.Left][i], routes[Arm.Right][i]):
        let under = diver(k, on_top)
        mine[under].add gapDive(routes[under][i], routes[other(under)][i], meeting)
      for arm in Arm:
        dives[arm].add mine[arm]

  # Draw each held arm in two inks, its own near body and its site's near hand.
  for arm in Arm:
    if holds[arm].isNone:
      continue
    let
      site = holds[arm].get
      middle = routes[arm][0].len div 2
    for (ink, lower, upper) in [(DEEP[arm], 0, middle), (INK[site], middle,
                          routes[arm][0].high)]:
      var
        paths: seq[string]
        dashes, offsets: seq[string]
      for i, points in routes[arm]:
        let part = points[lower..upper]
        paths.add smoothed(part)
        if dives[arm].len == poses.len:
          let dashed = dashedAt(part, dives[arm][i], starts = lengthPolyline(points[0..lower]))
          dashes.add dashed.pattern
          offsets.add dashed.offset
      bits.add paired(
        &"""<path d="{paths[0]}" fill="none" stroke="{ink}"""" &
          (if dashes.len == 0: ""
           else: &""" stroke-dasharray="{dashes[0]}"""" &
             &""" stroke-dashoffset="{offsets[0]}"""") &
          &""" stroke-width="{WIDTH_LINK}" stroke-linecap="round"""" &
          """ stroke-linejoin="round"/>""",
        &"""<animate attributeName="d" values="{series(paths)}"""" &
          keyed(times, poses.len) &
          &""" dur="{duration}s" repeatCount="indefinite"/>""" &
          (if dashes.len == 0: ""
           else: &"""<animate attributeName="stroke-dasharray"""" &
               &""" values="{dashes.join(";")}"""" & keyed(times, poses.len) &
               &""" dur="{duration}s" repeatCount="indefinite"/>""" &
               &"""<animate attributeName="stroke-dashoffset"""" &
               &""" values="{offsets.join(";")}"""" & keyed(times, poses.len) &
               &""" dur="{duration}s" repeatCount="indefinite"/>"""))

  # Moving hand says its level, as still one does (rule 21) -- and it
  #     has to say it same way throughout.
  #   So hand is drawn once at origin and *carried* by transform, exactly as body is.
  #     It does not animate its own coordinates.
  #     Hatch of `above` is pattern anchored to user space.
  #       So mark that slides through user space slides across hatch that stands still.
  #       Its fill then swims about inside its own outline.
  #     Carried by transform, hatch is carried with it and holds its place.
  #   It also lets mark keep its own dot rather than having one animated alongside it.
  #     Group can hold two elements where `paired` reopens one.
  func carried(mark: string, points: seq[Point]): string =
    ## Carry mark along points, looped over whole cycle.
    let places = points.mapIt(coordinates(it))
    "<g>" &
        """<animateTransform attributeName="transform" type="translate"""" &
        &""" values="{series(places)}"""" & keyed(times, points.len) &
        &""" dur="{duration}s" repeatCount="indefinite"/>""" & mark & "</g>"

  # Carry each hand of lead through places of move.
  for arm in Arm:
    bits.add carried(
      hand(0, 0, is_leading = true, arm = arm, is_held = holds[arm].isSome, level = levels[arm]),
      hands.mapIt(it[Dancer.Lead][arm]),
    )
  for own in [Arm.Right, Arm.Left]:
    let
      by = Arm.toSeq.filterIt(holds[it] == some(own))
      is_held = by.len > 0
    bits.add carried(
      hand(0, 0, is_leading = false, arm = own, is_held = is_held,
           level = (if is_held: levels[by[0]] else: none(Level))),
      hands.mapIt(it[Dancer.Follow][own]))
  &"""<svg class="{classes}" {view(bounds)}>""" & "\n        " &
      bits.join("\n        ") & "\n      </svg>"


func animated*(
  classes: string,
  holds: Holds,
  move: MoveApply,
  half = none(float),
  levels = default(Levels),
  modifiers = default(Modifiers),
  duration = 9.6,
  samples = 14,
): string =
  ## Draw same picture, moving: stage one travels, stage two comes home.
  let walk = cycle(move, samples)
  posesAnimated(classes, holds, walk.poses, half, levels, modifiers, duration, times = walk.times)
