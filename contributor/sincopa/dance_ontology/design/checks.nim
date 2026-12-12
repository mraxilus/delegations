## Assert claims eye cannot check, instead of trusting them.
##
##   Everything Reference argues is here as test.
##     Hands land where rules put them, and orbit lands on state of matching axis turn.
##     Every cycle closes, no reach enters body, and bare border carries no arm ink.
##   Each checker is ledger made executable: one block per rule.
##     Each block opens with rule in words it was given, and prints one line on every build.
##     Rule that is only implemented and not asserted is rule that quietly stops being true.
##       That has happened here more than once.
##     Cost of spoken ledger: one line of build noise per rule.
##       Accepted -- noise is receipt.

{.experimental: "strictFuncs".}

import std/[algorithm, math, options, sequtils, sets, strformat, strutils,
            tables]

import ./[parts, rules]
import ../src/dance_ontology/draw/[body, figure, geometry, pose, route, style]
from ../src/dance_ontology/draw/body {.all.} import RADIUS_DOT
# Qualified, and only here: rule 11 claims turn figures add no frame that Explorer does not have.
#   Only way to check *that* is to ask ontology's own model, not list this file could let drift.
from ../src/dance_ontology/frame import nil


type Stage* {.pure.} = enum  ## Define what clock between two frames of move is spent on.
  Turning,  ## Mark frame where pair's own configuration changes.
  Framing,  ## Mark frame where whole picture moves rigidly.
  Beat  ## Mark frame where nothing moves.

const  #  Set margin round break, and spell radius of high dot as markup writes it.
  BREAK* = 11.0
    ## Set margin round break that checks and `tests/suites/test_route.nim` allow.
    ##   Here and not in drawing, since no drawing code reads it.
    ##     `route.hidesAt` sizes each gap as shadow of crossing line.
    ##       Gap is about 9.5 square on, and up to 19.7 at `GRAZING`.
    ##       `route.gapFor` narrows it near hand.
  MARKUP_RADIUS_DOT = &"r=\"{numeral(RADIUS_DOT)}\""
    ## Spell radius of high dot as `body.hand` writes it, so checks read drawing's own radius.


func decimal(value: float, places: int): string =
  ## Write float as report lines expect it.
  formatFloat(value, ffDecimal, places).strip(leading = false, chars = {'.'})


func toEnds(
  pose: Pose; hands: array[Dancer, array[Arm, Point]]; arm_lead, arm_follow: Arm
): route.Ends =
  ## View joined pair of hands as routing takes it: lead's `arm_lead` to follow's `arm_follow`.
  ##   Each body stands at its place and facing in `pose`.
  (hands[Dancer.Lead][arm_lead], hands[Dancer.Follow][arm_follow],
   (pose.place[Dancer.Lead], pose.facing[Dancer.Lead]),
   (pose.place[Dancer.Follow], pose.facing[Dancer.Follow]))


func countHatchedStill(figure, key: string): int =
  ## Count hatched marks of `figure`, each held still inside its own outline (rules 21 and 33).
  ##   Hatch is pattern anchored to user space.
  ##     So mark animating its own coordinates slides across hatch standing still.
  ##     Hatched element with no children has none to animate.
  for part in figure.split('<'):
    if "url(#h" notin part:
      continue
    doAssert "/>" in part,
      &"A hatched mark animates its own place, so its hatch will swim; got `{key}`."
    inc result


func bow(run: seq[Point]): float =
  ## Measure how far `run` leaves straight line between its own two ends.
  let chord = @[run[0], run[^1]]
  for point in run: result = max(result, nearestOn(chord, point))


func stage*(before, after: Pose): Stage =
  ## Say what clock between two frames of move is spent on, as rule 26 reads it.
  ##   Picture is read off its place key (`placeComparable`), where 360 meets nought.
  ##   Places and facings compare at tolerance: place at radius of one body.
  if placeComparable(before) != placeComparable(after): Stage.Turning
  elif Dancer.toSeq.allIt(
      isNought(distance(before.place[it], after.place[it]), RADIUS_BODY) and
      before.facing[it] =~ after.facing[it]):
    Stage.Beat
  else: Stage.Framing



#[ Frame Picture ]#

proc checkFrame*() =
  ## Check frame picture's claims, and say what was measured.

  func stretchesDrawn(rim: string, centre: Point): seq[tuple[start, span: Degrees]] =
    ## Read back each stretch rim draws: bearing it starts at, and how far clockwise it runs.
    ##   Read off markup, as page draws it.
    ##     Each stretch is one arc, from its start round to its stop.
    ##     Arc runs clockwise where its sweep flag is set (`body.rim`).
    for part in rim.split("<path ")[1 .. ^1]:
      const opens = "d=\"M"
      let
        at = part.find(opens) + opens.len
        says = part[at..<part.find('"', at)].replace("A", "").splitWhitespace
        start = bearing(parseFloat(says[0]) - centre.x, parseFloat(says[1]) - centre.y)
        stop = bearing(parseFloat(says[7]) - centre.x, parseFloat(says[8]) - centre.y)
      result.add (if says[6] == "1": (start, wrap360(stop - start))
                  else: (stop, wrap360(start - stop)))

  # Hold each hand at rest to column its dancer and arm stand in.
  const want = [
    (Dancer.Lead, Arm.Left, (-20.0, 28.0)), (Dancer.Lead, Arm.Right, (20.0, 28.0)),
    (Dancer.Follow, Arm.Left, (20.0, -28.0)),
    (Dancer.Follow, Arm.Right, (-20.0, -28.0)),
  ]
  let hands = pointsHand(rest())
  for (who, arm, at) in want:
    let got = hands[who][arm]
    doAssert got.x =~ at[0] and got.y =~ at[1],
      &"A hand at rest sits off its column; got `{got}` for `{who}` `{arm}`."

  # Check collapse: orbit lands where axis turn lands.
  #   Follow walks quarter round lead, keeping their face to them.
  #   They arrive at state lead reaches by turning quarter on spot.
  let
    walked = placeComparable(canonicalise(orbit(rest(), Dancer.Follow, 90'deg, is_locked = true)))
    turned = placeComparable(spinAbout(rest(), Dancer.Lead, -90'deg))
  doAssert walked == turned,
    &"The orbit misses the axis turn; got `{walked}` against `{turned}`."

  # Check both going round each other changes nothing about picture.
  doAssert placeComparable(canonicalise(couple(rest(), 73'deg))) == placeComparable(rest()),
    "A couple rotation moved the picture."

  # Check whole cycle comes back to exactly where it started.
  for named_move in MOVES:
    let poses = cycle(named_move.apply).poses
    doAssert placeComparable(poses[^1]) == placeComparable(rest()),
      &"A cycle does not close; got `{placeComparable(poses[^1])}` for `{named_move.name}`."

  # Check boundary is plain circle.
  #   Where no stretch is squeezed between two close hands, its two stretches tile it once.
  #     What is drawn plus hand gap either side of each hand covers rim exactly.
  #     Every stretch ends one hand-gap short of hand it meets.
  #   Not every winding: settled wrap puts its two hands 44 degrees apart.
  #     That squeezes stretch between them away, so tiling is asked only of windings below.
  for (swing_left, swing_right) in [(0'deg, 0'deg), (45'deg, 0'deg), (0'deg, 90'deg)]:
    let
      right = BEARING_HOME + swing_right
      left = BEARING_HOME + swing_left
      edges = [right + GAP_HAND, 360'deg - left - GAP_HAND,
               360'deg - left + GAP_HAND, 360'deg + right - GAP_HAND]
    for i in 0..<edges.high:
      doAssert edges[i+1] >= edges[i],
        &"The rim's stretches overlap; got `{edges}` at winding `{swing_left}`, `{swing_right}`."
    let drawn = (edges[1] - edges[0]) + (edges[3] - edges[2])
    doAssert drawn + 4 * GAP_HAND =~ 360'deg,
      &"The rim does not tile; got `{drawn}` drawn at winding `{swing_left}`, `{swing_right}`."
  # Extreme winding squeezes back stretch away entirely.
  #   Border skips reversed stretch rather than drawing it backwards.
  var squeezed_wind: Winds
  squeezed_wind[Dancer.Lead] = [135'deg, 0'deg]
  let squeezed = border(rest(squeezed_wind), Dancer.Lead)
  doAssert squeezed.count("<path") == 1,
    &"Extreme winding should squeeze one stretch away; got `{squeezed.count(\"<path\")}`."

  # Check rim breaks round hand wherever settle table puts it.
  #   Every settle of table is asked, on each single hold at each quarter turn of follow.
  #   Every stretch drawn for either dancer stays hand-gap off both of their hands.
  #   Read off rim as drawn.
  #     Winding that carries hand to its spot wrong way round still puts it in right place.
  #     But it leaves stretch running through it.
  #     Tiling above cannot see that, since it asks nothing of where hands are.
  const written = fromRadians(arcsin(0.05 * sqrt(2.0) / RADIUS_BODY))
    #  Compute furthest one decimal of markup moves end of stretch round rim, in degrees.
  var
    rims_settled = 0
    clear_least = Degrees(Inf)
  # One loop for each axis of data: level, modifier, hold, turn of follow, dancer, stretch, hand.
  # Split would hide its shape.
  for level in Level:
    for modifier in Modifier:
      if settleHold(some level, some modifier).isNone:
        continue
      for single in SINGLES:
        let arm = single.holds.armHeld
        for turn in [0'deg, 90'deg, 180'deg, 270'deg]:
          let
            put = settled(
              canonicalise(spinAbout(rest(), Dancer.Follow, turn)),
              single.holds,
              toLevels(some level, arm),
              toModifiers(some modifier, arm),
            )
            hands = pointsHand(put)
          for who in Dancer:
            let centre = put.place[who]
            for stretch in stretchesDrawn(border(put, who), centre):
              for side in Arm:
                let
                  hand = bearing(hands[who][side].x - centre.x, hands[who][side].y - centre.y)
                  past = wrap360(hand - stretch.start)
                  # How far hand stands off stretch, and how far inside it, as negative.
                  clear = if past <= stretch.span: -min(past, stretch.span - past)
                          else: min(past - stretch.span, 360'deg - past)
                clear_least = min(clear_least, clear)
                doAssert clear >= GAP_HAND - written,
                  &"A rim runs through a hand; got `{decimal(float(clear), 1)}` degrees clear of " &
                  &"`{who}` `{side}` on `{single.name}` held {level.word} {modifier.word}, " &
                  &"follow turned `{turn}`."
            inc rims_settled

  # Check centred chevron stays well inside its own rim.
  doAssert EXTENT_CHEVRON_OUT + WIDTH_RIM < RADIUS_BODY,
    &"The chevron reaches its rim; got `{EXTENT_CHEVRON_OUT + WIDTH_RIM}`."

  # Check rim is quiet, always: no arm colour fills up around body.
  #   How far hand has been carried is said by connection wrapping it.
  for wind in [default(Winds), squeezed_wind]:
    let rimmed = border(rest(wind), Dancer.Lead)
    doAssert "var(--left" notin rimmed and "var(--right" notin rimmed,
      "The rim took an arm's colour."

  # Check reach is two shades of one hue meeting at its middle.
  #   Lead's end is deep, follow's plain, and both halves same length.
  let
    turned_pose = canonicalise(spinAbout(rest(), Dancer.Follow, 90'deg))
    turned_hands = pointsHand(turned_pose)
    ends = toEnds(turned_pose, turned_hands, Arm.Left, Arm.Left)
    points = routed(ends).get.points
    (near, far) = splitAt(@[points], points[points.len div 2])
    lengths = (lengthPolyline(near[0]), lengthPolyline(far[0]))
  doAssert abs(lengths[0] - lengths[1]) < 0.05,
    &"The two shades are uneven; got `{lengths}`."
  doAssert near[0][0] == points[0] and far[0][^1] == points[^1],
    "The halves are out of order."
  doAssert near[0][^1] == far[0][0], "The halves do not meet."

  # Check body turns way it turned: facings handed to animation never step half turn.
  #   So nothing interpolating them can go long way.
  doAssert zip(continuous(@[170'deg, 175'deg, -175'deg]), @[170'deg, 175'deg, 185'deg]).allIt(
      it[0] =~ it[1]),
    "Continuity breaks at the wrap."
  var biggest = 0'deg
  for named_move in MOVES:
    let poses = cycle(named_move.apply).poses
    for who in Dancer:
      let steps = facings(poses, who)
      for i in 0..<steps.high:
        biggest = max(biggest, abs(steps[i+1] - steps[i]))
  doAssert biggest < 90'deg, &"A facing steps too far; got `{biggest}`."

  # Check no reach ever crosses into body: every hold, every quarter-turn orientation.
  #   Each is sampled along route it would actually be drawn with.
  var
    worst = Inf
    ends_off = 0.0
  const held_sets: array[3, Holds] = [
    [some Arm.Left, none Arm], [some Arm.Right, none Arm], [some Arm.Left, some Arm.Right]]
  # One loop for each axis of data: hold set, turn of lead, turn of follow, arm, point, dancer.
  # Split would hide its shape.
  for holds in held_sets:
    for lead_turn in [0'deg, 90'deg, 180'deg]:
      for follow_turn in [0'deg, 90'deg, 180'deg]:
        let
          pose = canonicalise(
            spinAbout(spinAbout(rest(), Dancer.Lead, lead_turn), Dancer.Follow, follow_turn),
          )
          points_all = pointsHand(pose)
        for arm in Arm:
          if holds[arm].isNone:
            continue
          let
            span = toEnds(pose, points_all, arm, holds[arm].get)
            run = routed(span).get.points
          doAssert run.len == COUNT_ROUTE,
            &"A route has the wrong shape; got `{run.len}` points."
          if distance(span.a, span.b) > 2 * (RADIUS_HAND + CAP) + 3:
            ends_off = max(
              ends_off,
              max(
                abs(distance(run[0], span.a) - (RADIUS_HAND + CAP)),
                abs(distance(run[^1], span.b) - (RADIUS_HAND + CAP)),
              ),
            )
          for point in run:
            for who in Dancer:
              let
                centre = pose.place[who]
                depth = distance(point, centre) - RADIUS_BODY
              worst = min(worst, depth)
  doAssert worst > -0.4, &"A reach enters a body; got `{worst}`."
  doAssert ends_off < 0.3, &"A reach misses its hand; got `{ends_off}`."
  echo &"  frame: hands at rest exact; orbit collapses onto axis at " &
      &"({float(toDegrees(walked.axis))}, {float(toDegrees(walked.facing))}); " &
      &"every cycle closes; every rim is " &
      &"quiet and breaks at its hands, the {rims_settled} drawn at each settle no nearer " &
      &"a hand than {decimal(float(clear_least), 1)} degrees; a facing never steps more than " &
      &"{decimal(float(biggest), 1)} degrees a frame; every reach stays on or outside " &
      &"the bodies (margin {decimal(worst, 2)}) and starts {RADIUS_HAND + CAP} from its " &
      &"hand (off by {decimal(ends_off, 2)})"



#[ Measured Rules ]#

proc checkRules*() =
  ## Verify every rule as it was given, and say so, one line per rule.
  ##   Numbering matches ledger in README and `rules.RULES`;
  ##       wording of each heading is wording rule arrived in.
  ##   Stays whole, one block per rule: split would pass `told` to each, and hide order printed.
  var told: seq[string]

  # Check rule 1.  `"the hands should only pass through the circle when the hand`
  #     `positions are above"`.
  #   Moving picture is not frames it is sampled at.
  #   It is blend between them, point by point.
  #   Two neighbouring frames can disagree about which side of body line goes round.
  #     They are drawn, in between, as line sweeping straight through that body.
  #   So this checks what is *drawn*: every consecutive pair, part way between.
  #     Bodies are interpolated too, because they move as well.
  # Rejected: checking sampled frames alone, which passes line through middle of dancer.
  var swept = Inf
  # One loop for each axis of data: move, run, point along run, dancer, drawn segment, sample.
  # Split would hide its shape.
  for named_move in MOVES:
    let
      poses = cycle(named_move.apply).poses.mapIt(
        settled(it, HOLD, default(Levels), default(Modifiers)),
      )
      hands = poses.mapIt(pointsHand(it))
    var frames: seq[route.Ends]
    for i, pose_hands in hands:
      frames.add toEnds(poses[i], pose_hands, Arm.Left, Arm.Left)
    let
      way = wayRoundMove(frames)
      runs = frames.mapIt(routed(it, some way).get.points)
    for k in 0..<runs.high:
      let
        pose_from = poses[k]
        pose_to = poses[k+1]
      for part in [0.25, 0.5, 0.75]:
        var drawn: seq[Point]
        for i, a in runs[k]:
          let b = runs[k+1][i]
          drawn.add (a.x + (b.x - a.x) * part, a.y + (b.y - a.y) * part)
        for who in Dancer:
          let
            centre: Point = (
              pose_from.place[who].x + (pose_to.place[who].x - pose_from.place[who].x) * part,
              pose_from.place[who].y + (pose_to.place[who].y - pose_from.place[who].y) * part)
          for i in 0..<drawn.high:
            for j in 0..8:
              let
                t = j / 8
                point: Point = (
                  drawn[i].x + (drawn[i+1].x - drawn[i].x) * t,
                  drawn[i].y + (drawn[i+1].y - drawn[i].y) * t)
                deep = distance(point, centre) - RADIUS_BODY
              swept = min(swept, deep)
  doAssert swept > -0.3,
    &"A blended frame sweeps a line through a body; got `{decimal(swept, 2)}`."
  told.add &"only `above` crosses a body, at every instant drawn " &
      &"(worst {decimal(swept, 2)})"

  # Check rule 2.  `"the hands can only move from their positions at the side of`
  #     `the body only if a level is specified"`, and level alone is not enough:
  #     modifier has to be said too, or there is no knowing which side it went to.
  for (level, modifier, is_moving) in [
      (none Level, none Modifier, false), (some Level.Low, none Modifier, false),
      (none Level, some Modifier.Wrap, false),
      (some Level.Low, some Modifier.Lock, true)]:
    let
      hands = pointsHand(settled(rest(), HOLD, level.toLevels, modifier.toModifiers))
      put = hands[Dancer.Lead][Arm.Left]
    doAssert (put != pointsHand(rest())[Dancer.Lead][Arm.Left]) == is_moving,
      &"A hand moved on half a say; got level `{level}`, modifier `{modifier}`."
  told.add "a hand moves only when a level *and* a modifier are named"

  # Check rule 3.  `"the slots are relative to the front facing side of the`
  #     `lead/follow, not from the diagram itself."`.
  #   Six spots: default, and one slightly towards front and one slightly towards back.
  #   Each is measured off dancer's own facing and never off page.
  var places: seq[Degrees]
  for arm in Arm:
    for slot in Slot:
      places.add bearingSlot(arm, slot)
  var apart = 360'deg
  for i, a in places:
    for b in places[i+1 .. ^1]:
      apart = min(apart, abs(wrap180(a - b)))
  doAssert places.len == 6, &"Six spots expected; got `{places.len}`."
  doAssert apart > 2 * fromRadians(arcsin(RADIUS_HAND / RADIUS_BODY)),
    &"Two spots touch; got `{apart}` degrees apart."
  # And they turn with dancer: settle hold, turn follow.
  #   Every hand is still exactly where its spot says, relative to its own facing.
  for turn in [0'deg, 90'deg, 180'deg, 270'deg]:
    let pose = settled(
      canonicalise(spinAbout(rest(), Dancer.Follow, turn)),
      HOLD,
      toLevels(some Level.Low),
      toModifiers(some Modifier.Lock),
    )
    for who in Dancer:
      let
        got = bearingHand(0'deg, Arm.Left, pose.wind[who][Arm.Left])
        landed = slotHand(Arm.Left, some Level.Low, some Modifier.Lock)
      doAssert wrap180(got - bearingSlot(landed.arm, landed.slot)) =~ 0'deg,
        &"A spot is page-relative; got `{got}` at turn `{turn}` for `{who}`."
  told.add &"six spots, {decimal(float(apart), 0)} degrees apart at the closest, " &
      "off each dancer's own facing"

  # Check rules 4 and 5.  `"high and low wraps go around to the front of the`
  #     `other hand, low lock goes around the back to the back of the other hand"`.
  # Rule 6 sent high lock round back, and Architect retired it on 2026-10-22.
  #   High-locked hand settles in front slot of its own side.
  #   No rule sends its line, so it takes short way.
  # Table here is rules and that ruling transcribed.
  #   It is held against settle table that drawing derives from.
  const landings = [
    (level: Level.High, modifier: Modifier.Wrap, whose: Whose.Other, spot: Slot.Front,
     sends: some(Sends.FrontWay)),
    (level: Level.Low, modifier: Modifier.Wrap, whose: Whose.Other, spot: Slot.Front,
     sends: some(Sends.FrontWay)),
    (level: Level.Low, modifier: Modifier.Lock, whose: Whose.Other, spot: Slot.Back,
     sends: some(Sends.BackWay)),
    (level: Level.High, modifier: Modifier.Lock, whose: Whose.Own, spot: Slot.Front,
     sends: none(Sends)),
  ]
  for landing in landings:
    for arm in Arm:
      let lands = if landing.whose == Whose.Own: arm else: other(arm)
      doAssert slotHand(arm, some landing.level, some landing.modifier) == (lands, landing.spot),
        &"A settle lands wrong; got `{slotHand(arm, some landing.level, some landing.modifier)}`."
    doAssert sendsHold(some landing.level, some landing.modifier) == landing.sends,
      &"A hold sends its line the wrong way; got " &
      &"`{sendsHold(some landing.level, some landing.modifier)}` for " &
      &"`{landing.level}` `{landing.modifier}`."
    # And drawn route really does set off that way, at both ends.  Where no rule
    #     sends line, no way is asked, and route takes short way.
    let
      turn = if landing.modifier == Modifier.Wrap: 180'deg else: 0'deg
      pose = settled(
        canonicalise(spinAbout(rest(), Dancer.Follow, turn)),
        HOLD,
        toLevels(some landing.level),
        toModifiers(some landing.modifier),
      )
      hands = pointsHand(pose)
      ends = toEnds(pose, hands, Arm.Left, Arm.Left)
      asked = wayFor(ends, some landing.level, some landing.modifier)
    if landing.sends.isNone:
      doAssert asked.isNone,
        &"A way was asked that no rule sends; got `{asked}` for {landing.level} " &
        &"{landing.modifier}."
      doAssert routed(ends, asked).isSome,
        &"The short way found no route for {landing.level} {landing.modifier}."
      continue
    let towards = if landing.sends.get == Sends.FrontWay: 1.0 else: -1.0
    doAssert asked == some (towards * front(ends.a, ends.body_a).get,
                            towards * front(ends.b, ends.body_b).get),
      &"The asked way is not the rule's way for {landing.level} {landing.modifier}."
    doAssert routed(ends, asked).get.way == asked.get,
      &"The drawn route disobeys its way for {landing.level} {landing.modifier}."
  told.add "both wraps land in front and go round the front; a low lock lands behind " &
      "and goes round the back; a high lock lands in front on its own side and takes " &
      "the short way"

  # Check rule 7.  `"lock/wrap positions can only be used when the connecting line`
  #     `goes around no less than just under 1/2 of the circumference.`.
  #   `it doesn't make sense to have a wrap or a lock without the line actually`
  #       `going around the body."`.
  #     Rule 41 frees high lock from this sentence, and block for rule 41 holds it.
  const freed = (level: Level.High, modifier: Modifier.Lock)
  var arc_seen: HashSet[int]  # Whole degrees, since each arc is count of rim steps.
  for landing in landings:
    if landing.level == freed.level and landing.modifier == freed.modifier:
      continue
    for single in SINGLES:
      let
        arm = single.holds.armHeld
        levels = toLevels(some landing.level, arm)
        modifiers = toModifiers(some landing.modifier, arm)
      for turn in [0'deg, 90'deg, 180'deg, 270'deg]:
        let
          pose = canonicalise(spinAbout(rest(), Dancer.Follow, turn))
          hands = pointsHand(settled(pose, single.holds, levels, modifiers))
          ends = toEnds(pose, hands, arm, single.holds[arm].get)
          asked = wayFor(ends, levels[arm], modifiers[arm])
          arcs = if asked.isSome: arcWrap(ends, asked.get)
                 else: none(tuple[a, b: Degrees])
          is_legal = isDanceable(pose, single.holds, levels, modifiers)
        doAssert is_legal == (arcs.isSome and max(arcs.get.a, arcs.get.b) >= WRAP_MIN),
          &"Danceable and the measured arc disagree for {landing.level} {landing.modifier} " &
          &"on `{single.name}` at turn `{turn}`."
        if arcs.isSome:
          arc_seen.incl int(round(float(max(arcs.get.a, arcs.get.b))))
  # Arcs are quantised, and threshold sits in gap below one half.
  for arc in arc_seen:
    doAssert arc <= 141 or arc >= 180,
      &"An arc falls between the quanta; got `{arc}`."
  doAssert 141'deg < WRAP_MIN and WRAP_MIN < 180'deg,
    &"The threshold left the gap; got `{decimal(float(WRAP_MIN), 0)}`."
  let quanta = arc_seen.toSeq.sorted
  told.add &"a lock or wrap but a high lock needs {decimal(float(WRAP_MIN), 0)} degrees of wrap; " &
      &"the arcs single holds make at quarter turns are [{quanta.mapIt($it).join(\", \")}]"

  # Check rule 8.  `"above has no locks/wraps and can only transition to upper wrap`
  #     `or back to default (physical restrictions)."`.
  #   `upper wrap` is read as high wrap; that reading is implementer's and not rule's.
  for modifier in [some Modifier.Lock, some Modifier.Wrap, none(Modifier)]:
    doAssert slotHand(Arm.Left, some Level.Above, modifier) == (Arm.Left, Slot.Default),
      &"Above settled away from home; got modifier `{modifier}`."
    doAssert sendsHold(some Level.Above, modifier).isNone,
      &"Above sent its line round; got modifier `{modifier}`."
  # "Can only transition to" half: no figure moves out of above, so drawing holds nothing of it.
  told.add "`above` takes no lock or wrap; where it may lead next is not checked"

  # Check rule 9.  Connecting line's two halves are its two hands' own colours.
  #   Shades are asked of palette rather than spelled out here.
  #   So this measures drawing and not how colour is written.
  let crossed = renderFigure("f", [some Arm.Right, none Arm], toLevels(some Level.Low))
  doAssert DEEP[Arm.Left] in crossed and INK[Arm.Right] in crossed,
    "A crossed connection lost one of its two hands' colours."
  told.add "a connection is drawn in its two hands' own colours"

  # Check rule 41.  `"that applies to everything but high lock"` -- answer to second sentence
  #     of rule 7.
  #   High lock folds arm at elbow (Architect, 2026-10-22).
  #     Same ruling puts elbow in front of shoulder, and hand on top of same shoulder.
  #     So no line round body makes it.
  #   Every single hold is drawn high locked at every quarter turn of follow.
  #     Some must hug less than rule 7 asks, or this would hold nothing rule 7 does not.
  var
    drawn_freed = 0
    short_freed = 0
    short_seen: HashSet[int]
  for single in SINGLES:
    let arm = single.holds.armHeld
    for turn in [0'deg, 90'deg, 180'deg, 270'deg]:
      let
        pose = canonicalise(spinAbout(rest(), Dancer.Follow, turn))
        levels = toLevels(some freed.level, arm)
        modifiers = toModifiers(some freed.modifier, arm)
        hands = pointsHand(settled(pose, single.holds, levels, modifiers))
        ends = toEnds(pose, hands, arm, single.holds[arm].get)
        drawn = routed(ends, wayFor(ends, levels[arm], modifiers[arm]))
      doAssert isDanceable(pose, single.holds, levels, modifiers),
        &"A high lock was refused; got `{single.name}` at turn `{turn}`."
      doAssert drawn.isSome,
        &"A high lock found no route; got `{single.name}` at turn `{turn}`."
      # Arc is measured round way route was drawn, since no rule sends it.
      let arcs = arcWrap(ends, drawn.get.way)
      # Drawing refuses by raising, so drawing it whole is check that it stands.
      discard renderParts(pose, single.holds, levels = levels, modifiers = modifiers)
      inc drawn_freed
      if arcs.isNone or max(arcs.get.a, arcs.get.b) < WRAP_MIN:
        inc short_freed
        if arcs.isSome:
          short_seen.incl int(float(max(arcs.get.a, arcs.get.b)))
  doAssert short_freed > 0,
    "No high lock hugs less than rule 7 asks, so nothing here tests rule 41."
  let shorts = short_seen.toSeq.sorted
  told.add &"a high lock stands whatever its line hugs: {drawn_freed} drawn, every single " &
      &"hold at every quarter turn, {short_freed} of them short of " &
      &"{decimal(float(WRAP_MIN), 0)} degrees, at [{shorts.mapIt($it).join(\", \")}]"

  # Check rules 7 and 41 between quarter turns.
  #   Each lock or wrap that drawing allows is one it draws.
  #     Route is found at every whole degree of follow's turn, on each single hold.
  # Rule 7 binds every landing here but high lock, whose line takes short way (rule 41).
  # Rule 7's measure and drawing stop at same `PASSES_MAX` of `route.nim`, which this holds.
  var allowed, tried = 0
  for landing in landings:
    for single in SINGLES:
      let
        arm = single.holds.armHeld
        levels = toLevels(some landing.level, arm)
        modifiers = toModifiers(some landing.modifier, arm)
      for degree in 0..359:
        let pose = canonicalise(spinAbout(rest(), Dancer.Follow, Degrees(float(degree))))
        inc tried
        if not isDanceable(pose, single.holds, levels, modifiers):
          continue
        let
          hands = pointsHand(settled(pose, single.holds, levels, modifiers))
          ends = toEnds(pose, hands, arm, single.holds[arm].get)
        doAssert routed(ends, wayFor(ends, levels[arm], modifiers[arm])).isSome,
          &"A lock or wrap that the drawing allows found no route; got `{landing.level} " &
          &"{landing.modifier}` on `{single.name}` at `{degree}` degrees."
        inc allowed
  told.add &"each lock and wrap that the drawing allows finds a route at each whole degree " &
      &"of turn: {allowed} of {tried} allowed, on {SINGLES.len} single holds"

  for line in told:
    echo &"  rule: {line}"



#[ Single-Hand Turns ]#

proc checkSingleTurns*(built: Parts) =
  ## Verify rules of single-hand turns as given, one line each.
  ##   Reads each reach off figures `singleTurnParts` built for Reference.
  ##     So check holds what was drawn, and builds no figure of its own.
  ##     Figures of its own would cost every build second set.
  ##   Turning of settled reach is one thing markup cannot carry, since it writes one decimal.
  ##     So rules 23 and 24 route each settled place once more.
  ##     They hold every drawn still to that route, and count turning on it.
  ##   Stays whole, one block per rule, as `checkRules` is: every block reads one table, `built`.

  func reachesDrawn(figure: string, holds: Holds, arm: Arm): seq[seq[Point]] =
    ## Read back reach of held `arm` as figure draws it, frame by frame.
    ##   Still figure gives one frame.
    ##   Moving figure gives one for each value it animates its line through.
    ##   Lead's half is drawn in deep shade and follow's in plain.
    ##     Two share point where they meet (`figure.tonesTwo`), so each frame joins them there.
    ##   Path is read as `inkLength` reads it.
    ##     `M`, each `Q`'s control and closing `L` give back points routing produced.
    ##     Points are written to one decimal.
    const
      moving = "attributeName=\"d\" values=\""
      still = "d=\""
    var halves: array[2, seq[seq[Point]]]
    for k, ink in [DEEP[arm], INK[holds[arm].get]]:
      for part in figure.split("<path "):
        if &"stroke=\"{ink}\"" notin part:
          continue
        let
          at = part.find(moving)
          opens = if at >= 0: at + moving.len else: part.find(still) + still.len
        for frame in part[opens..<part.find('"', opens)].split(';'):
          var run: seq[Point]
          for step in frame.split({'M', 'Q', 'L'}):
            let says = step.splitWhitespace
            if says.len >= 2:
              run.add (parseFloat(says[0]), parseFloat(says[1]))
          halves[k].add run
    doAssert halves[0].len > 0 and halves[0].len == halves[1].len,
      &"A reach is not drawn as two halves in its two shades; got `{halves[0].len}` and " &
      &"`{halves[1].len}` frames for `{arm}`."
    for i, near in halves[0]:
      result.add near & halves[1][i][1 .. ^1]

  var told: seq[string]

  # Check rule 17.  `"all turns should be in the \"above\" position, not the high.`
  #     `high/low causes wraps/locks, so we're currently making the assumption`
  #     `to avoid those."`.
  #   Every held hand carries above hatch.
  #   Above is level that cannot lock or wrap however couple is turned.
  var hatched = 0
  for key, figure in built:
    if not (key.startsWith("st_") or key.startsWith("tr_")):
      continue
    doAssert MARKUP_RADIUS_DOT notin figure,
      &"A high dot appears where above was asked for; got `{key}`."
    if "url(#h" in figure:
      inc hatched
  doAssert hatched > 0, "No above hatch drawn anywhere; the level is unsaid."
  for modifier in [none(Modifier), some Modifier.Lock, some Modifier.Wrap]:
    doAssert sendsHold(some Level.Above, modifier).isNone,
      &"Above sent its line round; got modifier `{modifier}`."
    doAssert slotHand(Arm.Left, some Level.Above, modifier) == (Arm.Left, Slot.Default),
      &"Above settled off its own side; got modifier `{modifier}`."
  told.add &"every turn is held above, hatched on {hatched} figures: the " &
      "one level that cannot lock or wrap whichever way the couple turns"

  # Check rule 11.  `"no additional frame positions, just the addition of`
  #     `rotations that let us travel between them."`.
  #   Measured against ontology's own model: single-hold frames are read out of `frame.FRAMES`.
  #     They are not read from list kept here.
  #     Such list would assert copy against itself and miss model changing.
  var explorer_singles: seq[Holds]
  for laid in frame.FRAMES:
    if frame.countHolds(laid) != 1:
      continue
    explorer_singles.add laid.toHolds
  doAssert explorer_singles.len == SINGLES.len,
    &"The Explorer's single-hold frames moved; got `{explorer_singles.len}`."
  for single in SINGLES:
    doAssert single.holds in explorer_singles,
      &"A hold outside the Explorer's four appears; got `{single.name}`."
  told.add &"every position is one of the Explorer's {SINGLES.len} single-hand " &
      "frames, turned; nothing new is drawn"

  # Check rule 19.  `"you should also include orbit turns not just the axis`
  #     `turns."`.
  #   Four manners: each dancer's own axis turn and each dancer's orbit of other.
  #     Orbits are ringed, since ring says who is standing still.
  #   Which manners share round of positions is measured where parts are built.
  #     That holds table to measurement (`parts.singleTurnParts`).
  #     So rounds are counted off table here.
  var axis_manners, orbit_manners = 0
  for manner in Manner:
    let description = MANNERS[manner]
    if description.about == About.Axis: inc axis_manners else: inc orbit_manners
    let is_ringed = built[&"tr_{description.tag}_0_0_1"].contains("stroke-dasharray")
    doAssert is_ringed == (description.about == About.Orbit),
      &"An orbit's ring is missing or an axis turn has one; got `{manner}`."
  doAssert axis_manners == 2 and orbit_manners == 2,
    &"Four manners expected; got `{axis_manners}` axis and `{orbit_manners}` orbit."
  var rounds: set[Round]
  for manner in Manner: rounds.incl LUT_ROUND_BY_MANNER[manner]
  doAssert rounds.card == 2,
    &"Two rounds expected of four manners; got `{rounds.card}`."
  told.add &"{axis_manners} axis turns and {orbit_manners} orbits, the orbits " &
      &"ringed; the four manners walk {rounds.card} rounds, each reached by one " &
      "axis turn and by the other dancer's orbit -- which is rule 32's own " &
      "consequence, and what lets the manners be equated"

  # Check rule 18.  `"the leads' transitions should still be in the 2 stage form,`
  #     `stage 1 is the lead turns with the original perspective stage 2 is`
  #     `reorienting the perspective."`.
  #   Measured on walk: stage one leaves picture off canonical, and stage two brings it back.
  #     Off canonical is leaning, or off centre, or both.
  #   Turn that leaves framing exactly as it found it has no second stage to draw.
  #     Framed on lead (rule 25), that is every turn but lead's own.
  for manner in Manner:
    let
      description = MANNERS[manner]
      walk = turnWalk(
        quarterPose(manner, 0),
        description.who,
        description.about,
        QUARTER,
        on = Anchor.Lead,
      )
    var
      leaned = 0'deg
      strayed = 0.0
    for put in walk.poses:
      leaned = max(leaned, abs(wrap180(put.facing[Dancer.Lead])))
      for dancer in Dancer:
        let settled_place = canonicalise(put, on = Anchor.Lead).place[dancer]
        strayed = max(strayed, distance(put.place[dancer], settled_place))
    let is_re_framed = description.who == Dancer.Lead
    if is_re_framed:
      doAssert leaned > 45'deg or strayed > 1,
        &"A turn never left the canonical framing; got `{manner}`."
      doAssert wrap180(walk.poses[^1].facing[Dancer.Lead]) =~ 0'deg,
        &"A turn ended off upright; got `{manner}`."
      let centred = canonicalise(walk.poses[^1], on = Anchor.Lead).place[Dancer.Lead]
      doAssert isNought(distance(walk.poses[^1].place[Dancer.Lead], centred), RADIUS_BODY),
        &"A turn ended off centre; got `{manner}`."
    else:
      doAssert leaned =~ 0'deg and isNought(strayed, RADIUS_BODY),
        &"A turn moved the framing with nothing to re-frame; got `{manner}`."
  told.add "a turn that moves the framing is danced in two stages -- the " &
      "room holds still while it happens, then the picture is brought back " &
      "to the lead facing up and back on their own spot; framed on the lead, " &
      "only a lead's own move has anything to bring back"

  # Check rules 16 and 15.
  #   Four orientations per connection, round closing rather than refusing.
  #   Every one of them is drawn, and every edge between them animated.
  var statics, moving, walked_whole = 0
  for key in built.keys:
    if key.startsWith("st_"): inc statics
    if key.startsWith("tr_") and not key.endsWith("_still"): inc moving
    if key.startsWith("rd_") and not key.endsWith("_still"): inc walked_whole
  let
    want = (int(Manner.high) + 1) * SINGLES.len * QUARTERS_ROUND
    whole = (int(Manner.high) + 1) * SINGLES.len
  doAssert statics == want,
    &"A position went undrawn; got `{statics}` of `{want}`."
  doAssert moving == want,
    &"An edge went unanimated; got `{moving}` of `{want}`."
  # Round is walked whole as well as edge by edge, and it closes, so its last pose is its first.
  #   Walk that ended anywhere else would be round of four quarters that is not round.
  doAssert walked_whole == whole,
    &"A round went unwalked whole; got `{walked_whole}` of `{whole}`."
  for manner in Manner:
    let
      description = MANNERS[manner]
      walk = turnWalk(
        quarterPose(manner, 0),
        description.who,
        description.about,
        QUARTER,
        on = Anchor.Lead,
        steps = QUARTERS_ROUND,
        has_return = false,
      )
    doAssert placeComparable(walk.poses[^1]) == placeComparable(walk.poses[0]),
      &"A whole round did not close where it set off; got `{manner}`."
  for manner in Manner:
    doAssert placeComparable(quarterPose(manner, QUARTERS_ROUND)) ==
        placeComparable(quarterPose(manner, 0)),
      &"Four quarters do not close the round; got `{manner}`."
  told.add &"a single hand above turns for ever: {QUARTERS_ROUND} " &
      &"orientations a manner, the round closing rather than refusing, all " &
      &"{statics} positions drawn, all {moving} transitions animated, and " &
      &"each of the {walked_whole} rounds walked whole as well, closing " &
      "where it set off"

  # Check rule 32.  `"orbit should not maintain bearing, but instead keep whatever`
  #     `side faces the center, facing the center."`.
  #   Measured through every orbit walk: walker turns as far as they travel.
  #     So angle their facing makes with line to centre never moves.
  #     Which is what makes half turn of orbit half turn of anything at all.
  var
    swung = 0'deg
    held = 0'deg
  for manner in Manner:
    let
      description = MANNERS[manner]
      start = quarterPose(manner, 0)
      walk = turnWalk(start, description.who, description.about, QUARTER, on = Anchor.Lead)
      other_one = if description.who == Dancer.Lead: Dancer.Follow else: Dancer.Lead
    var carried = 0'deg
    for put in walk.poses:
      carried = max(
        carried,
        abs(wrap180(put.facing[description.who] - walk.poses[0].facing[description.who])),
      )
    if description.about == About.Orbit:
      # Side of them that faces centre: angle between way
      #     they face and way their partner lies from them.
      var facing_in = 0'deg
      for put in walk.poses:
        let toward = bearing(
          put.place[other_one].x - put.place[description.who].x,
          put.place[other_one].y - put.place[description.who].y,
        )
        facing_in = max(facing_in, abs(wrap180(
          (toward - put.facing[description.who]) -
          (bearing(start.place[other_one].x - start.place[description.who].x,
                   start.place[other_one].y - start.place[description.who].y) -
           start.facing[description.who]))))
      doAssert facing_in =~ 0'deg,
        &"An orbit turned the walker off the centre; got " &
        &"`{decimal(float(facing_in), 1)}` for `{manner}`."
      held = max(held, carried)
      swung = max(
        swung,
        abs(
          wrap180(
            toDegrees(placeComparable(quarterPose(manner, 1)).axis -
                placeComparable(quarterPose(manner, 0)).axis)
          ),
        ),
      )
    doAssert carried > 45'deg,
      &"A manner of turn never turned its dancer; got `{manner}`."
  doAssert swung =~ QUARTER,
    &"An orbit swung the axis by the wrong amount; got `{decimal(float(swung), 1)}`."
  doAssert held =~ QUARTER,
    &"An orbit turned its walker by the wrong amount; got `{decimal(float(held), 1)}`."
  told.add &"an orbit faces the centre: the walker turns the same " &
      &"{decimal(float(held), 0)} degrees they travel, so whatever side of them faced " &
      &"their partner still does, and the pair's axis swings the whole " &
      &"{decimal(float(swung), 0)} -- which is what makes half a turn mean one thing " &
      "however it is danced"

  # Check rule 21.  `"also, the animations should also have the above level as`
  #     `that's the only valid one for the current scope."`.
  #   Moving hand says its level as still one does.
  #   Every held hand of every transition carries above hatch.
  # Check rule 33 with it:
  #   `"the above level hatching appears to be a background that moves around a lot as the`
  #       `squares/circles move, it should stay visually consistent during animation."`.
  #   Hatch is pattern anchored to user space.
  #     So mark that animates its own coordinates slides across hatch standing still.
  #   Carried by transform instead, hatch travels with it.
  #     That is measured here as mark animating nothing of its own.
  #     Hatched element with no children has no coordinates to animate.
  var
    moving_hatched = 0
    held_still = 0
  for key, figure in built:
    if not (key.startsWith("tr_") or key.startsWith("rd_")) or
        key.endsWith("_still"):
      continue
    doAssert "url(#h" in figure,
      &"A moving hand lost its level; got no hatch in `{key}`."
    held_still += countHatchedStill(figure, key)
    inc moving_hatched
  doAssert moving_hatched == want + whole,
    &"A transition went unhatched; got `{moving_hatched}` of " &
    &"`{want + whole}`."
  told.add &"all {moving_hatched} animations carry the above hatch on " &
      &"their held hands, as the still figures beside them do -- and all " &
      &"{held_still} of those marks are carried by a transform rather than " &
      "animating their own place, so the hatch travels with the mark instead " &
      "of the mark sliding across it"

  # Check rule 14.  Nothing wraps body.
  #   Measure: how far reach bows off chord between its own two hands.
  #   It is measured on every frame of every moving figure, standing and turning alike.
  #   It is measured too at every instant browser draws between two frames.
  #     Browser blends each written number there.
  #   Read off figures as drawn.
  #     Line built here instead would be straight by construction, and could not fail.
  var
    bowed = 0.0
    bowed_on = ""
    moving_read = 0
  # One loop for each axis of data: manner, hold, figure, arm, frame, instant between frames.
  # Split would hide its shape.
  for manner in Manner:
    let tag = MANNERS[manner].tag
    for single_index, single in SINGLES:
      var moving = @[&"rd_{tag}_{single_index}"]
      for quarter in 0..<QUARTERS_ROUND:
        moving.add &"tr_{tag}_{single_index}_{quarter}_{(quarter + 1) mod QUARTERS_ROUND}"
      for key in moving:
        for arm in Arm:
          if single.holds[arm].isNone:
            continue
          let frames = reachesDrawn(built[key], single.holds, arm)
          inc moving_read
          for k, run in frames:
            var instants = @[run]
            if k < frames.high:
              for part in [0.25, 0.5, 0.75]:
                var drawn: seq[Point]
                for i, a in run:
                  let b = frames[k+1][i]
                  drawn.add (a.x + (b.x - a.x) * part, a.y + (b.y - a.y) * part)
                instants.add drawn
            for drawn in instants:
              let crest = crestReach(drawn)
              if crest.isSome and crest.get.offset > bowed:
                (bowed, bowed_on) = (crest.get.offset, key)
  doAssert bowed < 0.5,
    &"A reach bows off its chord, which is a wrap; got `{decimal(bowed, 2)}` in `{bowed_on}`."
  told.add &"nothing wraps a body: every frame of all {moving_read} moving reaches as " &
      &"drawn, and every instant drawn between two frames, is straight to within " &
      &"{decimal(bowed, 2)} of its own chord, as one decimal of markup leaves it"

  # Check rule 22:
  #   `"an arm shouldn't settle in a hand cell it's not connected to ... it should bend around`
  #       `all hand cells and chevrons as to not imply connection and not obscure direction.`.
  #   `it is however fine to animate smoothly past it."`.
  #   Both halves are measured on line as drawn.
  #     Settled reach of every still keeps daylight from every mark it does not join.
  #     First frame of move that sets off from same place still runs straight through.
  # Check rule 23.  `"prefer paths that have fewers bends (ideally 1) as well as`
  #     `length."`.
  #   Counted on stored line: how many turns each settled reach asks reader to follow.
  #   Where one asks for more than single turn, it holds no other way past same marks asks less.
  #     Length and turns are weighed together.
  # Check rule 24.  `"prefer smooth long curves instead of sharp breaks."`.
  #   Curve drawn as straight bits turns some degrees at each of them; break turns many at one.
  #   So sharpest single corner on page is what is measured, over every settled reach.
  #   Corner alone missed it, so crest is measured too.
  #     That is where each drawn reach that leaves its chord crests off it.
  #   Reach can turn gently at every corner and still read as kink.
  #     It does so by putting whole of its offset against one hand and running straight to it.
  #     Long curve is one that crests away from both.
  #   Turning is read on stored line and not off markup, which writes each point to one decimal.
  #     That alone turns corner of shortest reach by up to 20 degrees.
  #       Routed corners turn under 3.
  #     It also makes straight reach count as bend.
  #     So each settled place is routed here once more, as figure routes it.
  #     Every still drawn there is held to that route within `written`.
  #     Daylight and crest are places, which one decimal moves no further than that.
  #       So they are read off drawn line itself.
  const
    crest_seen = 0.1  #  Set least offset counted as shape rather than as noise.
    crest_in_floor = 0.25  #  Set how far in from either hand crest has to stand.
    written = 0.05 * sqrt(2.0)  #  Compute furthest one decimal of markup moves drawn point.
  var
    turns: array[4, int]
    bought = 0.0
    sharpest = 0'deg
    daylight = Inf
    fouled = 0.0
    kept = 0
    curved = 0
    crest_in = Inf
    drift = 0.0
    stills_read = 0
  # One loop for each axis of data: manner, hold, arm, quarter, still drawn there.
  #   Guards on which reach bends follow them.
  # Split would hide its shape.
  for manner in Manner:
    let tag = MANNERS[manner].tag
    for single_index, single in SINGLES:
      for arm in Arm:
        if single.holds[arm].isNone:
          continue
        for quarter in 0..<QUARTERS_ROUND:
          let
            put = settled(
              quarterPose(manner, quarter),
              single.holds,
              levelsFor(single.holds),
              default(Modifiers),
            )
            hands = pointsHand(put)
            (a, b) = (hands[Dancer.Lead][arm], hands[Dancer.Follow][single.holds[arm].get])
            marks = marksClearing(put, a, b)
            stored = reachCleared(a, b, marks)
            edge = &"tr_{tag}_{single_index}_{quarter}_{(quarter + 1) mod QUARTERS_ROUND}"
          turns[min(bendsIn(stored), turns.high)] += 1
          sharpest = max(sharpest, sharpestIn(stored))
          if bendsIn(stored) > 1:
            # It kept second turn.
            #   So every plainer way past these marks must have cost more line than turn is worth.
            for release in Release:
              let other = letGo(a, b, marks, release)
              doAssert costReading(stored) <= costReading(other) or
                  costReading(stored) =~ costReading(other),
                &"A plainer reach went untaken; got `{manner}` on `{single.name}`."
              if bendsIn(other) < bendsIn(stored):
                bought = max(bought, lengthPolyline(other) - lengthPolyline(stored))
          # Every still that stands in this place, as drawn.
          #   They are position, edge's own still, and whole round's.
          #   Whole round sets off from first quarter.
          var stills = @[&"st_{tag}_{single_index}_{quarter}", edge & "_still"]
          if quarter == 0:
            stills.add &"rd_{tag}_{single_index}_still"
          for key in stills:
            let drawn = reachesDrawn(built[key], single.holds, arm)[0]
            inc stills_read
            # Measured as plain daylight, which is what reader actually sees.
            #   Daylight is what is left between drawn stroke and drawn mark.
            #   Both their widths are taken off first.
            var least = Inf
            for mark in marks:
              least = min(least, nearestOn(drawn, mark.centre) - mark.clear + GAP_SEEN)
              inc kept
            doAssert least > 0,
              &"A settled reach ran through a mark; got `{decimal(least, 2)}` in `{key}`."
            daylight = min(daylight, least)
            let crest = crestReach(drawn)
            if crest.isSome and crest.get.offset > crest_seen:
              let stands = min(crest.get.at, 1 - crest.get.at)
              doAssert stands > crest_in_floor,
                &"A reach crests beside a hand rather than across its span; " &
                &"got `{decimal(crest.get.at, 2)}` in `{key}`."
              inc curved
              crest_in = min(crest_in, stands)
            # Stored line is what drawn still is, to precision markup carries.
            #   So turning counted on it is counted on drawing.
            doAssert drawn.len == stored.len,
              &"A drawn reach has lost its shape; got `{drawn.len}` points in `{key}`."
            for i, point in drawn:
              drift = max(drift, distance(point, stored[i]))
            doAssert drift <= written or isNought(drift - written, RADIUS_BODY),
              &"A drawn reach is not line routed for its place; got `{decimal(drift, 2)}` " &
              &"apart in `{key}`."
          # And move that sets off from here, at its first frame: rule's own exemption.
          let moving = reachesDrawn(built[edge], single.holds, arm)[0]
          for mark in marks:
            fouled = max(fouled, mark.clear - GAP_SEEN - nearestOn(moving, mark.centre))
  # And exemption is worth having: straight line these bends replace really does foul something.
  #   So this is not bend drawn for nothing.
  doAssert fouled > GAP_SEEN,
    &"Nothing was ever in a reach's way; got `{decimal(fouled, 2)}`."
  told.add &"a settled reach bends round every mark it does not join: " &
      &"{kept} clearances measured on the {stills_read} stills as drawn, the tightest " &
      &"leaving {decimal(daylight, 2)} of daylight, where the straight line drawn first " &
      &"in the move from the same place buries itself {decimal(fouled, 1)} into a mark; " &
      "a turning reach stays straight and passes smoothly across, as the rule allows"

  # Hold each settled reach to two turns at most, and say how plain each one runs.
  doAssert turns[3] == 0,
    &"A reach turned three times or more; got `{turns[3]}` of them."
  told.add &"a settled reach is the plainest way past those marks, not " &
      &"merely the shortest: {turns[0]} run straight, {turns[1]} turn once " &
      &"and {turns[2]} twice, counted on the routed line that every drawn still keeps " &
      &"within {decimal(drift, 2)}, and no plainer way past the same marks was " &
      &"passed over -- a second turn is kept only where going round in one " &
      &"would have cost more than {decimal(COST_BEND, 0)} of line" &
      (if bought > 0: &", which here reaches {decimal(bought, 1)}" else: "")

  # Hold each turn of reach to run of line, and never to one point.
  doAssert sharpest < SHARP_MAX,
    &"A reach turns at a point rather than over a run; got " &
    &"`{decimal(float(sharpest), 1)}` degrees at one corner."
  told.add &"and it bends rather than breaks: the sharpest corner anywhere " &
      &"on the page turns {decimal(float(sharpest), 1)} degrees, so what turns, turns " &
      "over a run of the line and not at a point in it"
  told.add &"and what turns, turns across its span rather than beside a " &
      &"hand: of the {curved} drawn reaches that leave their chord at all, the one " &
      &"that crests nearest an end still crests " &
      &"{decimal(100 * crest_in, 0)} per cent of the way along it"

  # Check rule 25.  `"lead position should remain fixed as much as possible ...`
  #     `obviously this can't really be the case when the lead orbits."`.
  #   Measured through every walk: how far lead's own place travels from first frame to last.
  #     It is also measured across four positions of every round.
  var re_entered: seq[string]
  for manner in Manner:
    let description = MANNERS[manner]
    var moved = 0.0
    for quarter in 0..<QUARTERS_ROUND:
      let
        start = quarterPose(manner, quarter)
        home = quarterPose(manner, 0).place[Dancer.Lead]
      doAssert isNought(distance(start.place[Dancer.Lead], home), RADIUS_BODY),
        &"The lead stands somewhere else in this position; got `{manner}`."
      for put in turnWalk(start, description.who, description.about, QUARTER,
                          on = Anchor.Lead).poses:
        moved = max(moved, distance(put.place[Dancer.Lead], start.place[Dancer.Lead]))
    # Only lead's own orbit may move them, and it must.
    #   Walking round somebody and staying put are not same act.
    let is_walking_off = description.who == Dancer.Lead and description.about == About.Orbit
    doAssert (moved > 1) == is_walking_off,
      &"The lead moved where they should not, or held where they " &
      &"cannot; got `{decimal(moved, 1)}` for `{manner}`."
    if is_walking_off:
      re_entered.add description.title.toLowerAscii
  # Check rule 26.  `"make the second animation stage quicker ... so it has less`
  #     `emphasis."`  Measured on clock that markup actually carries:
  #   Interval where pair's own configuration changes is turn.
  #   One where whole picture moves rigidly is re-framing.
  #   One where nothing moves at all is held beat.
  var slowest = 0.0
  for manner in Manner:
    let
      description = MANNERS[manner]
      walk = turnWalk(
        quarterPose(manner, 0),
        description.who,
        description.about,
        QUARTER,
        on = Anchor.Lead,
      )
    var turning, framing, beats = 0.0
    for i in 0..<walk.poses.high:
      let gap = walk.times[i+1] - walk.times[i]
      case stage(walk.poses[i], walk.poses[i+1])
      of Stage.Turning: turning += gap
      of Stage.Framing: framing += gap
      of Stage.Beat: beats += gap
    doAssert turning + framing + beats =~ 1.0,
      &"A move's clock does not add up; got `{turning + framing + beats}`."
    doAssert (framing > 0) == (description.who == Dancer.Lead),
      &"A move re-framed when it had nothing to re-frame; got `{manner}`."
    if framing > 0:
      doAssert framing < turning / 2,
        &"The re-framing takes as long as the turn; got " &
        &"`{decimal(framing, 2)}` against `{decimal(turning, 2)}` for `{manner}`."
      slowest = max(slowest, framing / turning)
  told.add &"and the turn is what a transition is of: where the picture " &
      &"has to be brought back afterwards it takes {decimal(100 * slowest, 0)} " &
      "per cent of the time the turn itself takes, after a held beat on the " &
      "landing, so it reads as the frame catching up rather than as a second " &
      "move"

  # Check rule 26 over whole move.
  #   Going out is what figure is of, and coming back only undoes it.
  #   So reset takes less clock than turn it undoes.
  #     At same pace two legs read as two moves, and neither is subject.
  #   Legs are built alike, so join sits at half of poses.
  #     That is asserted rather than assumed.
  #   Margin, not bare `<`: two legs paced alike come out equal to within rounding.
  #     One float hair either way is not difference anybody sees.
  #     `reset_reads` is how much quicker return has to be
  #         before eye takes it for reset rather than for repeat.
  const reset_reads = 0.9
  var laziest = 0.0
  for manner in Manner:
    let
      description = MANNERS[manner]
      walk = turnWalk(
        quarterPose(manner, 0),
        description.who,
        description.about,
        QUARTER,
        on = Anchor.Lead,
      )
    doAssert walk.poses.len mod 2 == 0,
      &"A move's two legs are not the same length; got `{walk.poses.len}` " &
      &"for `{manner}`."
    let
      half = walk.poses.len div 2
      going = walk.times[half-1]
      coming = 1.0 - walk.times[half]
    doAssert coming < going * reset_reads,
      &"A move's reset does not read as quicker than its turn; got " &
      &"`{decimal(coming, 3)}` against `{decimal(going, 3)}` for `{manner}`."
    laziest = max(laziest, coming / going)
  # Same law over other builder, which draws its own animations.
  #   Without clock of its own, its move, its settle and its reset would run at one speed.
  #   That holds however rule 26 is worded.
  for named_move in MOVES:
    let walk = cycle(named_move.apply)
    doAssert walk.poses.len == walk.times.len and walk.poses.len mod 2 == 0,
      &"A cycle's clock does not match its poses; got `{walk.poses.len}` " &
      &"poses against `{walk.times.len}` times for `{named_move.name}`."
    let
      half = walk.poses.len div 2
      going = walk.times[half-1]
      coming = 1.0 - walk.times[half]
    doAssert coming < going * reset_reads,
      &"A cycle's reset does not read as quicker than its move; got " &
      &"`{decimal(coming, 3)}` against `{decimal(going, 3)}` for `{named_move.name}`."
    laziest = max(laziest, coming / going)
  told.add &"and coming back is a reset rather than a second move: it takes " &
      &"at most {decimal(100 * laziest, 0)} per cent of the clock going out " &
      "takes, in every animation either builder draws"

  # Say how few manners take lead off their spot.
  let manners = Manner.toSeq.len
  told.add &"the lead is the still point: they stand on the same spot in " &
      &"every position of every round, and never move through " &
      &"{manners - re_entered.len} of the {manners} manners of turn -- only " &
      &"""{re_entered.join(" and ")} takes them off it, and there the """ &
      "picture has to bring them back"

  for line in told:
    echo &"  rule: {line}"


func inkLength(figure, ink: string): float =
  ## Measure how much line of one shade figure actually draws.
  ##   Counting pieces one reach is drawn in cannot see break that falls where two shades meet.
  ##     Such break makes one piece of each rather than two of one.
  ##     Length can see it wherever it falls.
  ##     Broken reach draws less than whole one by gap `hidesAt` sizes.
  ##   Reach is drawn as quadratics through midpoints between its sampled points (rule 35).
  ##     Every one of those points is control point of curve.
  ##     So reading `M`, each `Q`'s control and closing `L` gives back very polyline
  ##         that routing produced.
  ##     Measure is what it always was.
  for part in figure.split("<path "):
    if &"stroke=\"{ink}\"" notin part:
      continue
    const opens = "d=\""
    let at = part.find(opens)
    if at < 0:
      continue
    let drawn = part[at+opens.len..<part.find('"', at+opens.len)]
    for subpath in drawn.split('M'):
      if subpath.len == 0:
        continue
      var
        last = none(Point)
        anchors: seq[Point]
      for step in subpath.split({'Q', 'L'}):
        let says: seq[string] = step.strip.split(' ')
        if says.len < 2:
          continue
        # `Q` carries its control point first, and place that curve passes through second.
        #   Control is routed point.
        anchors.add (parseFloat(says[0]), parseFloat(says[1]))
      for here in anchors:
        if last.isSome:
          result += distance(last.get, here)
        last = some here



#[ Hand-to-Hand Turns ]#

proc checkHandTurns*(built: Parts) =
  ## Verify rules of hand-to-hand turns as given, one line each.
  ##   Reads figures `handTurnParts` built for Reference, as single-hand check does.
  ##   Stays whole, one block per rule, as `checkRules` is: every block reads one table, `built`.
  var told: seq[string]

  func pairHand(wind: Turns): array[Arm, seq[Point]] =
    ## Pair as this position draws it, both reaches at once.
    pairAt(HAND_TO_HAND, wind, PHASE_HAND)

  # Check rules 28 and 31.  `"add the half turns which should actually form an`
  #     `X overhead ... as states in-between the outside 2"`.
  #   And `"hand to hand actually has an extra half turn on both ends"`.
  #   Seven positions, half turn apart.
  #   Wind is measured off drawing rather than taken on trust.
  doAssert CHAIN.len == 7, &"Seven positions expected; got `{CHAIN.len}`."
  var drawn: seq[string]
  for i, position in CHAIN:
    doAssert built[&"hh_{i}"] notin drawn,
      &"Two positions draw alike; got `{position.name}`."
    drawn.add built[&"hh_{i}"]
    # Pose each position stands in really is wound that far.
    #   Measured as angle each held hand makes with pair's own axis.
    let put = settled(handPose(position.wind), HAND_TO_HAND, ABOVE_BOTH, default(Modifiers))
    for arm in Arm:
      let turned_by = turns(windMeasured(put, HAND_TO_HAND, arm).spread)
      doAssert wrap180(degrees(turned_by - position.wind)) =~ 0'deg,
        &"A position is not wound what it says; got " &
        &"`{decimal(float(turned_by), 2)}` for `{position.name}`."
    # And facing alternates down chain.
    #   Partners face one another where wind is whole number of turns.
    #   They face same way where it is half of one.
    #   That is what makes cross what it is.
    #   It is also half turn of offset at which other pattern is read (rule 31).
    let
      facing_apart = abs(wrap180(put.facing[Dancer.Follow] - put.facing[Dancer.Lead]))
      is_half = int(abs(position.wind) / 0.5'turns) mod 2 == 1
    doAssert facing_apart =~ (if is_half: 0'deg else: 180'deg),
      &"A position faces the wrong way about; got `{position.name}`."
  told.add &"{CHAIN.len} positions, a half turn apart, each wound exactly " &
      "what it claims -- measured as the angle each held hand makes with the " &
      "pair's own axis, not taken on trust"

  # Check rules 27 and 28.  Crossings are what wind makes.
  #   None at frame, and one at half turn: cross.
  #   Two at whole one, one by each dancer, with diamond between.
  var
    smallest = Inf
    apart = Inf
  for position in CHAIN:
    let
      pair = pairHand(position.wind)
      meetings = crossings(pair[Arm.Left], pair[Arm.Right])
      want = int(abs(position.wind) / 0.5'turns)
    doAssert meetings.len == want,
      &"A position crosses the wrong number of times; got " &
      &"`{meetings.len}` of `{want}` in `{position.name}`."
    if meetings.len != 2:
      continue
    let
      put = settled(handPose(position.wind), HAND_TO_HAND, ABOVE_BOTH, default(Modifiers))
      is_by_lead = distance(meetings[0], put.place[Dancer.Lead]) <
          distance(meetings[1], put.place[Dancer.Lead])
      is_by_follow = distance(meetings[0], put.place[Dancer.Follow]) <
          distance(meetings[1], put.place[Dancer.Follow])
    doAssert is_by_lead != is_by_follow,
      &"Both crossovers fell on one dancer; got `{position.name}`."
    apart = min(apart, distance(meetings[0], meetings[1]))
    # What both reaches enclose between crossings: diamond.
    var ring: seq[Point]
    for run in [pair[Arm.Left], reversed(pair[Arm.Right])]:
      for point in run:
        if distance(point, meetings[0]) + distance(point, meetings[1]) <
            distance(meetings[0], meetings[1]) + ROOM_DIAMOND:
          ring.add point
    var twice = 0.0
    for k in 0..<ring.high:
      twice += ring[k].x * ring[k+1].y - ring[k+1].x * ring[k].y
    twice += ring[^1].x * ring[0].y - ring[0].x * ring[^1].y
    smallest = min(smallest, abs(twice) / 2)
  doAssert smallest > 2 * ROOM_DIAMOND,
    &"The diamond pinched shut; got `{decimal(smallest, 0)}` of room in it."

  # Check rule 31.  `"don't draw it as a double box, draw it as one connection`
  #     `being straight and the other snaking around it."`.
  #   At turn and half, pair stops sharing its swing.
  #     One reach is plain chord between its hands, and other carries all of it.
  #     That is three crossings held round straight line rather than two diamonds stacked.
  # And it gives that swing up **late**.
  #   Chain is walked, not jumped, so what lies between diamond and swan is seen.
  #   Connection that ends up straight must keep its bend most of way there.
  #     Otherwise diamond falls apart into short stub.
  #     Swan is then built again rather than one opening into other.
  #   Architect danced it and called that out, 2026-09-08.
  const
    holds_its_bend = 1.2'turns  #  Set wind by which straight one must keep most of its swing.
    most_of_it = 0.5  #  Set what most of it is, as share.
  # This chain's swans stand Face-to-back, where arm over at first crossing runs straight.
  #   Architect ruled so on 2026-10-06, in issue #375.
  doAssert shareWind(holds_its_bend, armOver(holds_its_bend), true) > most_of_it,
    &"The straight connection gives up its bend too early; at " &
    &"{decimal(float(holds_its_bend), 2)} turns it carries only " &
    &"`{decimal(shareWind(holds_its_bend, armOver(holds_its_bend), true), 2)}`."
  # And what that bend is for: diamond keeps its two crossings all way to swan.
  #   Third crossing joins them there.
  #   Architect's ruling, 2026-09-08, gives two claims.
  #     Pair that crosses once is one arm laid over other rather than going round it.
  #     No such state lies between two positions of chain.
  # And it gains that third crossing **once**.
  #   Pair reads two crossings, then three, and never goes back.
  #   Count that rises and falls again is picture of pair unwinding half way through winding.
  #     No dancer does that.
  #   Architect stops animation on any frame it likes.
  #     So every frame answers for itself, not merely seven positions.
  var
    fewest = high(int)
    gained = 0
    before = 0
    turned_at = 0'turns
  for step in countup(100, 150, 1):
    let
      wind = -float(step) / 100.0 * 1'turns
      pair = pairHand(wind)
      met = crossings(pair[Arm.Left], pair[Arm.Right])
    fewest = min(fewest, met.len)
    doAssert met.len >= 2,
      &"Two connections cross fewer than twice between diamond and swan; " &
      &"got `{met.len}` at {decimal(float(wind), 2)} turns."
    if step > 100:
      doAssert met.len >= before,
        &"Pair loses a crossing between diamond and swan; got " &
        &"`{before}` falling to `{met.len}` at `{decimal(float(wind), 2)}` turns."
      if met.len > before:
        inc gained
        turned_at = wind
    before = met.len
  doAssert gained == 1,
    &"Third crossing arrives other than once; got `{gained}` gains over " &
    &"stretch."
  told.add &"and the diamond opens into the swan rather than coming apart " &
      &"on the way: the straight connection still carries " &
      &"{decimal(shareWind(holds_its_bend, armOver(holds_its_bend), true), 2)} " &
      &"of its swing at {decimal(float(holds_its_bend), 2)} turns, nowhere over " &
      &"that stretch do the two cross fewer than {fewest} times, and the " &
      &"third crossing arrives once and stays -- at " &
      &"{decimal(float(abs(turned_at)), 2)} of a turn"
  # And snake does two things in that order, which is what keeps third crossing clear.
  #   It pulls in against its partner while pair tightens.
  #   Then it opens out into loops that go round it.
  #   Order is load-bearing, so it is asserted rather than left to comment.
  #     Snake that opens early drives that crossing under hand mark, where no break can be drawn.
  #   Snake of this chain is arm under at first crossing, since its swans stand Face-to-back.
  #     Architect ruled so on 2026-10-06, in issue #375.
  var
    tightest_snake = (share: Inf, at: 0'turns)
  for step in countup(100, 150, 1):
    let
      wind = -float(step) / 100.0 * 1'turns
      carried = shareWind(wind, other(armOver(wind)), true)
    if carried < tightest_snake.share: tightest_snake = (carried, wind)
  doAssert tightest_snake.share < 1.0,
    &"Snake never pulls in before it opens; got `" &
    &"{decimal(tightest_snake.share, 2)}` at its tightest."
  doAssert shareWind(-1.5'turns, other(armOver(-1.5'turns)), true) > 1.0,
    &"Snake never opens out into its loops; got " &
    &"`{decimal(shareWind(-1.5'turns, other(armOver(-1.5'turns)), true), 2)}` at swan."
  told.add &"the snake draws in to " &
      &"{decimal(tightest_snake.share, 2)} of one connection's swing by " &
      &"{decimal(float(abs(tightest_snake.at)), 2)} of a turn and opens out to " &
      &"{decimal(shareWind(-1.5'turns, other(armOver(-1.5'turns)), true), 2)} at the swan, " &
      &"which is the order that keeps the third crossing clear of the hands"

  # Hold each pair short of swan to even share, and straight arm of swan to loop's rule.
  var
    swans = 0
    flattest = Inf
    snakiest = Inf
  for position in CHAIN:
    let pair = pairHand(position.wind)
    var bowed: array[Arm, float]
    for arm in Arm: bowed[arm] = bow(pair[arm])
    if int(abs(position.wind) / 0.5'turns) != 3:
      # Everything short of swan shares evenly, so neither reach is
      #     straight one and pair stays symmetric.
      doAssert isNought(bowed[Arm.Left] - bowed[Arm.Right], RADIUS_BODY),
        &"A pair short of a swan drew lopsided; got `{position.name}`."
      continue
    # Which connection runs straight is set by loop, and loop by facing at swan.
    #   Architect ruled so on 2026-10-06, in issue #375.
    #   This chain's swans stand Face-to-back.
    #     There pair under at first crossing loops up round arm over: arm over runs straight.
    #   Named from `armOver` rather than from `straightArm`.
    #     So this states rule instead of echoing whichever answer drawing happens to hold.
    let
      straight = armOver(position.wind)
      snake = other(straight)
    doAssert bowed[straight] < WIDTH_MARK,
      &"A swan's straight connection is not straight; got " &
      &"`{decimal(bowed[straight], 1)}` of bow in `{position.name}`."
    # Wide enough to be going round straight one, and not so wide that
    #     it has left figure altogether.
    #   How wide within that is matter of looks, and was settled by looking (rules 33 to 35).
    #   So bounds are only backstops.
    #     What was actually wrong with swan was that it was drawn with straight bits.
    #     That is checked below.
    let
      put = settled(
        posedAt(position.wind, PHASE_HAND),
        HAND_TO_HAND,
        ABOVE_BOTH,
        default(Modifiers),
      )
      apart = distance(put.place[Dancer.Lead], put.place[Dancer.Follow])
    doAssert bowed[snake] > ROOM_DIAMOND / 2,
      &"A swan's snake does not go round anything; got " &
      &"`{decimal(bowed[snake], 1)}` of bow in `{position.name}`."
    doAssert bowed[snake] < apart,
      &"A swan's snake bows clean out of the figure; got " &
      &"`{decimal(bowed[snake], 1)}` against `{decimal(apart, 1)}` in " &
      &"`{position.name}`."
    # Snake is under where position names other arm over -- at lead's own crossover.
    #   Alternation then leaves it under at both outer crossings and over at middle.
    #     Over at middle is its loop passing up over straight one.
    #   So it is drawn in three pieces, and straight one, diving at middle, in two.
    var pieces: array[Arm, int]
    let dives = divesPair(pair[Arm.Left], pair[Arm.Right], position.wind)
    for arm in Arm:
      pieces[arm] = cutGapsAt(pair[arm], pair[other(arm)], dives[arm]).len
    doAssert pieces[snake] == 3,
      &"A swan's snake is not drawn in three pieces; got " &
      &"`{pieces[snake]}` in `{position.name}`."
    doAssert pieces[straight] == 2,
      &"A swan's straight connection is not drawn in two pieces; got " &
      &"`{pieces[straight]}` in `{position.name}`."
    flattest = min(flattest, bowed[straight])
    snakiest = min(snakiest, bowed[snake])
    inc swans
  doAssert swans == 2, &"Two swans expected; got `{swans}`."

  # Check same-name chain's swans stand Face-to-face.
  #   There pair over at first crossing loops down round arm under: arm under runs straight.
  #   Architect ruled so on 2026-10-05 and 2026-10-06, in issue #375.
  #   Stated here beside cross-name chain's, so one rule reads for both.
  let phase_paired = phaseChain(PAIRED)
  for wind in [-1.5'turns, 1.5'turns]:
    let pair = pairAt(PAIRED, wind, phase_paired)
    var bowed: array[Arm, float]
    for arm in Arm: bowed[arm] = bow(pair[arm])
    let
      snake = armOver(wind)
      straight = other(snake)
    doAssert bowed[straight] < WIDTH_MARK,
      &"A same-name swan's straight connection is not straight; got " &
      &"`{decimal(bowed[straight], 1)}` of bow at `{decimal(float(wind), 1)}` turns."
    doAssert bowed[snake] > ROOM_DIAMOND / 2,
      &"A same-name swan's snake does not go round anything; got " &
      &"`{decimal(bowed[snake], 1)}` of bow at `{decimal(float(wind), 1)}` turns."

  # Check rule 35.  `"make it smoother (a simpler curved, right now it looks`
  #     `jagged/sharp)."`.
  #   Reach is held as points so it can morph.
  #   It is drawn as curves through them so it does not read as polygon it is stored as.
  #     That holds everywhere, still and moving alike, since corner is corner wherever it falls.
  var curved = 0
  for key, figure in built:
    for part in figure.split("<path "):
      if &"stroke-width=\"{WIDTH_LINK}\"" notin part:
        continue
      const opens = "d=\""
      let at = part.find(opens)
      if at < 0:
        continue
      let drawn = part[at+opens.len..<part.find('"', at+opens.len)]
      # One straight tail closes each run, and nothing else may be one.
      doAssert drawn.count(" Q") > drawn.count(" L"),
        &"A reach is drawn as straight bits rather than curves; got " &
        &"`{key}`."
      inc curved
  told.add &"and every one of the {curved} reaches on the page is drawn as " &
      "curves through its own sampled points rather than as the polygon it " &
      "is stored as, so what turns hard reads as turning rather than as a " &
      "run of corners"

  # Check crossing is drawn as crossing.
  #   Reach that dives loses one gap of its own length, as `hidesAt` sizes it.
  #   Reach that dives twice loses two: that is alternation, measured rather than assumed.
  for i, position in CHAIN:
    let
      figure = built[&"hh_{i}"]
      pair = pairHand(position.wind)
      # Alternation drawing uses, asked of drawing rather than repeated here.
      #   With three crossings it is two dives on one arm, and one on other.
      #   Which arm takes which is `divesPair`'s to say.
      cuts = divesPair(pair[Arm.Left], pair[Arm.Right], position.wind)
    for arm in Arm:
      var ink = 0.0
      for shade in [DEEP[arm], INK[HAND_TO_HAND[arm].get]]:
        ink += inkLength(figure, shade)
      let
        whole = lengthPolyline(pair[arm])
        lost = whole - ink
        # What breaking this reach where it dives takes out of it.
        #   Cut drops whole sampled points, and one against end of reach drops fewer.
        #   So length is worked out rather than counted.
        want_lost = whole - cutGapsAt(pair[arm], pair[other(arm)], cuts[arm])
          .mapIt(lengthPolyline(it)).foldl(a + b, 0.0)
      doAssert abs(lost - want_lost) < 0.5,
        &"A reach is not drawn broken where it dives; got `{decimal(lost, 1)}` " &
        &"missing from `{arm}` for `{decimal(want_lost, 1)}` of breaking at " &
        &"`{cuts[arm].len}` dives in `{position.name}`."
  told.add &"the wind makes the crossings: none at the frame, one at a " &
      &"half turn -- the cross the partners make facing the same way -- and " &
      &"two at a whole one, one by each dancer, holding a diamond of " &
      &"{decimal(smallest, 0)} square units with its points {decimal(apart, 0)} apart"

  # Check rule 28 again.  `"the animations are very jankey and tied to the final`
  #     `visual representations."`.
  #   Nothing is told how far it has wound now, so test is that drawing moves smoothly.
  #     No frame of any walk shifts reach further than one step of turn itself would.
  var jump = 0'deg
  for manner in Manner:
    let description = MANNERS[manner]
    for i in 0 ..< CHAIN.len - 1:
      let walk = turnWalk(
        handPose(CHAIN[i].wind),
        description.who,
        description.about,
        HALF,
        on = Anchor.Lead,
      )
      for arm in Arm:
        let spun = continuous(
          walk.poses.mapIt(
            windMeasured(
              settled(it, HAND_TO_HAND, ABOVE_BOTH, default(Modifiers)),
              HAND_TO_HAND,
              arm,
            ).spread,
          ),
        )
        for k in 0..<spun.high:
          jump = max(jump, abs(spun[k+1] - spun[k]))
  doAssert jump < 0.25 * HALF,
    &"A walk's wind jumps between frames; got `{decimal(float(jump), 0)}` degrees."
  told.add &"and the wind is read off the drawing rather than handed to " &
      &"it: through every frame of every walk it never moves more than " &
      &"{decimal(float(jump), 0)} degrees at a step, so nothing snaps"

  # Check rules 19, 28 and 32.  Which manners of turn walk chain:
  #     all of them, now that orbit faces centre and so turns walker
  #     relative to their partner.  Half turn is half turn however danced,
  #     which is whole of rule 32's reason.
  var winders: seq[string]
  for manner in Manner:
    let
      description = MANNERS[manner]
      landed = canonicalise(
        turned(handPose(), description.who, description.about, HALF),
        on = Anchor.Lead,
      )
      put = settled(landed, HAND_TO_HAND, ABOVE_BOTH, default(Modifiers))
      spun = windMeasured(put, HAND_TO_HAND, Arm.Left).spread
    # Half turn of wind, whichever way round it went.
    doAssert abs(wrap180(spun)) =~ HALF,
      &"A manner of turn did not wind a half turn; got " &
      &"`{decimal(float(spun), 1)}` for `{manner}`."
    winders.add description.title.toLowerAscii
  # No count assert: `winders` gains one entry per manner unconditionally.
  #   So counting it against `Manner` could never fail.
  #   `doAssert` in loop is check -- manner that does not wind stops build there.
  told.add &"all {winders.len} manners wind the pair a half turn and so walk " &
      "the chain, orbits as much as axis turns -- because an orbit that keeps " &
      "its side to the centre turns the walker relative to their partner, " &
      "which is what lets the manners be equated at all"

  # Walk each edge of chain once for each manner, settled and measured.
  #   Rules 29 and 30 both read it so: wind each arm makes, continuous over whole move.
  var edges: array[Manner, seq[tuple[walk: Walk, put: seq[Pose], seen: array[Arm, seq[Degrees]]]]]
  for manner in Manner:
    let
      description = MANNERS[manner]
      sense = windSense(manner)
    for edge in 0 ..< CHAIN.len - 1:
      let
        walk = turnWalk(
          handPose(CHAIN[edge].wind),
          description.who,
          description.about,
          sense * HALF,
          on = Anchor.Lead,
        )
        put = walk.poses.mapIt(settled(it, HAND_TO_HAND, ABOVE_BOTH, default(Modifiers)))
      var seen: array[Arm, seq[Degrees]]
      for arm in Arm:
        seen[arm] = continuous(put.mapIt(windMeasured(it, HAND_TO_HAND, arm).spread))
      edges[manner].add (walk: walk, put: put, seen: seen)

  # Check rule 29.  `"the animations don't have the proper breaks that the static`
  #     `images do ... they end up on the wrong z order."`.
  #   Moving reach cannot be cut into runs, so it wears its break as dash.
  #   What is measured here is that dash is really there.
  #     It stands on right arm, at right place, on every frame.
  func gapsIn(figure, shade: string): seq[seq[tuple[opens, shuts: float]]] =
    ## Find where breaks fall along one shade of one connection, frame by frame.
    ##   Read back off dash pattern that drawing wrote.
    ##   Read as places rather than counted.
    ##     Break that lands on join between two shades is drawn as piece of each.
    ##     It is one break, not two.
    for part in figure.split("<path "):
      if &"stroke=\"{shade}\"" notin part:
        continue
      const opens = "attributeName=\"stroke-dasharray\" values=\""
      let at = part.find(opens)
      if at < 0:
        continue
      let
        listed = part[at+opens.len..<part.find('"', at+opens.len)]
        frames: seq[string] = listed.split(';')
      for frame in frames:
        # Run, gap, run, gap, rest.
        #   First run is written one gap longer, and whole pattern started one gap in.
        #   So first run is difference of those two.
        let says: seq[string] = frame.split(' ')
        var
          lengths = @[parseFloat(says[0]) - parseFloat(says[1])]
          here: seq[tuple[opens, shuts: float]]
          along = 0.0
        for k in 1..<says.high:
          lengths.add parseFloat(says[k])
        for k, run in lengths:
          if k mod 2 == 1 and run > 0:
            here.add (along, along + run)
          along += run
        result.add here

  # Hold each crossing of each walked edge broken once, on arm alternation names.
  const written = 0.15  #  Allow slack markup's own one decimal leaves in sum.
  var gaps = 0
  # One loop for each axis of data: manner, edge of chain, frame, arm, end, mark, piece.
  # Split would hide its shape.
  for manner in Manner:
    let description = MANNERS[manner]
    for edge in 0 ..< CHAIN.len - 1:
      let figure = built[&"hw_{description.tag}_{edge}"]
      template walk: untyped = edges[manner][edge].walk
        ## Alias walk of edge, since `let` would copy its poses.
      template put: untyped = edges[manner][edge].put
        ## Alias settled poses of edge, since `let` would copy them.
      template seen: untyped = edges[manner][edge].seen
        ## Alias wind each arm makes over edge, since `let` would copy it.
      var shades: array[Arm, array[2, seq[seq[tuple[opens, shuts: float]]]]]
      for arm in Arm:
        for k, shade in [DEEP[arm], INK[HAND_TO_HAND[arm].get]]:
          shades[arm][k] = gapsIn(figure, shade)
          doAssert shades[arm][k].len == walk.poses.len,
            &"A break does not run the whole move; got " &
            &"`{shades[arm][k].len}` of `{walk.poses.len}` in `{manner}`."
      # Every crossing broken exactly once, frame by frame.
      #   Each is broken on arm that alternation names.
      #   Crossing with none or with two is picture that does not say which connection is on top.
      var first_cuts: array[Arm, seq[Point]]
      for i in 0..<put.len:
        var
          routes: array[Arm, seq[Point]]
          spun: array[Arm, Degrees]
        for arm in Arm:
          let hands = pointsHand(put[i])
          spun[arm] = seen[arm][i] + degrees(CHAIN[edge].wind) - seen[arm][0]
          routes[arm] = wound(
            hands[Dancer.Lead][arm],
            hands[Dancer.Follow][HAND_TO_HAND[arm].get],
            axisPair(put[i]).across,
            windMeasured(put[i], HAND_TO_HAND, arm).phi,
            spun[arm],
            share = shareWind(turns(spun[arm]), arm, true),
          )
        # Drawing reads wind off Left connection to say which arm is on top.
        #   So check reads it off same one.
        #   It asks `divesPair` for answer rather than working it out again.
        let meetings = crossings(routes[Arm.Left], routes[Arm.Right])
        for arm in Arm:
          let
            middle = routes[arm].len div 2
            deep = lengthPolyline(routes[arm][0..middle])
          # Every break that drawing wrote, put into one measure along whole reach.
          #   Light shade's own distances run on from where deep one leaves off.
          var marks: seq[tuple[opens, shuts: float]]
          for k in 0..1:
            for mark in shades[arm][k][i]:
              let along = if k == 1: deep else: 0.0
              marks.add (mark.opens + along, mark.shuts + along)
          # And where this reach dives, in same measure: crossings
          #     in order, diving arm alternating from first.
          var dips: seq[float]
          for meeting in divesPair(routes[Arm.Left], routes[Arm.Right], turns(spun[Arm.Left]))[arm]:
            # Where break for that crossing sits, asked of drawing rather than worked out again.
            #   Crossing lying nearer to hand than half its own shadow carries none.
            #     Gap would hang off end (`gapFor`).
            #     There is then nothing to look for.
            let gap = gapDive(routes[arm], routes[other(arm)], meeting)
            if gap.shuts > gap.opens:
              dips.add (gap.opens + gap.shuts) / 2
          # Each dive wears one break, and no break is worn anywhere else.
          #   Together those are what crossing being drawn as crossing means (rules 29, 31).
          #   That holds however break happened to fall across two shades.
          for at in dips:
            doAssert marks.anyIt(at >= it.opens - 1 and at <= it.shuts + 1),
              &"A crossing is drawn without a break; got a dive at " &
              &"`{decimal(at, 1)}` on `{arm}` outside every break in `{manner}` " &
              &"edge `{edge}` frame `{i}`."
          for mark in marks:
            doAssert dips.anyIt(it >= mark.opens - BREAK and it <= mark.shuts + BREAK),
              &"A break is drawn without a crossing; got one at " &
              &"`{decimal(mark.opens, 1)}` on `{arm}` in `{manner}` edge `{edge}` " &
              &"frame `{i}`."
          # And every piece break leaves is long enough to read as line.
          #   Round cap draws piece of no length as disc as wide as line.
          #   So sliver at either end of half comes out as dot.
          #     That end is at seam between two shades, or at hand.
          #   Dot inside break reads as connection coming through it.
          for k in 0..1:
            let
              stretch = if k == 0: deep else: lengthPolyline(routes[arm]) - deep
              here = shades[arm][k][i]
            for m, mark in here:
              let after = if m + 1 < here.len: here[m+1].opens - mark.shuts
                          else: stretch - mark.shuts
              for piece in [mark.opens, after]:
                # Nothing at all is written as nothing to within precision markup carries.
                #   That precision is one decimal on each of several numbers.
                #   Drawing emits no piece between that and `RUN_SEEN`.
                #     So gap between them is where fault shows.
                doAssert piece <= written or piece >= RUN_SEEN - written,
                  &"A break leaves a piece too short to read as line; got " &
                  &"`{decimal(piece, 2)}` on `{arm}` shade `{k}` in `{manner}` " &
                  &"edge `{edge}` frame `{i}`."
          gaps += dips.len
          if i == 0:
            first_cuts[arm] = divesPair(routes[Arm.Left], routes[Arm.Right],
                                        turns(spun[Arm.Left]))[arm]
      # And arm it breaks is arm its still breaks, and as many times.
      #   That is disagreement this rule was given for.
      #   Measured as length lost, so break that lands where two shades meet is still seen.
      let
        still = built[&"hw_{description.tag}_{edge}_still"]
        pair = pairHand(CHAIN[edge].wind)
      for arm in Arm:
        var ink = 0.0
        for shade in [DEEP[arm], INK[HAND_TO_HAND[arm].get]]:
          ink += inkLength(still, shade)
        let
          whole = lengthPolyline(pair[arm])
          # What its still would lose if it were cut where move's own first frame dives.
          #   Same arm, same places, same length gone.
          want_lost = whole - cutGapsAt(
            pair[arm],
            pair[other(arm)],
            first_cuts[arm],
          )
            .mapIt(lengthPolyline(it)).foldl(a + b, 0.0)
        doAssert abs(whole - ink - want_lost) < 0.5,
          &"The moving figure breaks a different arm from its still, or in " &
          &"different places; got `{decimal(whole - ink, 1)}` missing from " &
          &"the still for `{decimal(want_lost, 1)}` of the move's " &
          &"`{first_cuts[arm].len}` dives on `{arm}` in `{manner}` edge `{edge}`."
  told.add &"a moving reach carries the break a still one does: {gaps} of " &
      "them drawn across the page, one at every crossing on every frame, on " &
      "the same arm the still breaks -- worn as a dash, since a reach cut " &
      "into pieces could not be morphed at all"

  # Check rules 30 and 31.  `"the boxes/diamonds are the ends of the turn chain`
  #     `... that double box is not allowed"`.
  #   And then `"hand to hand actually has an extra half turn on both ends"`.
  #   Rule was that chain has ends and they hold, never that ends sit at whole turn.
  #     They are swans now, so no frame of any animation may be found past turn and half.
  #     And every edge has to walk chain rather than off side of it.
  #   What rule 30 refused, double box, is refused by swan being drawn as swan.
  #     That is asserted above.
  var
    winding = 0
    reach = 0'deg
  for manner in Manner:
    let description = MANNERS[manner]
    var is_winding_at_all = false
    for edge in 0 ..< CHAIN.len - 1:
      template walk: untyped = edges[manner][edge].walk
        ## Alias walk of edge, since `let` would copy its poses.
      for arm in Arm:
        template seen: untyped = edges[manner][edge].seen[arm]
          ## Alias wind arm makes over edge, since `let` would copy it.
        let spun = seen.mapIt(it + degrees(CHAIN[edge].wind) - seen[0])
        # Rule itself: nowhere past end of chain, on any frame.
        for i, turned_by in spun:
          let last = degrees(abs(STEPS[^1]))
          doAssert abs(turned_by) <= last or abs(turned_by) =~ last,
            &"An animation winds past the end of the chain; got " &
            &"`{decimal(float(turns(turned_by)), 2)}` turns at frame `{i}` of " &
            &"`{manner}` edge `{edge}`."
        # And it starts and turns where chain says, so edges are chain.
        #   Edge goes out to next position along, and back as it came.
        doAssert spun[0] =~ degrees(CHAIN[edge].wind) and
            spun[^1] =~ degrees(CHAIN[edge].wind),
          &"An edge does not start and end on its own position; got " &
          &"`{decimal(float(turns(spun[0])), 2)}` to `{decimal(float(turns(spun[^1])), 2)}` in " &
          &"`{manner}` edge `{edge}`."
        let far = spun[spun.mapIt(abs(it)).maxIndex]
        if not (abs(far) =~ abs(degrees(CHAIN[edge].wind))):
          is_winding_at_all = true
          doAssert far =~ degrees(CHAIN[edge+1].wind),
            &"An edge turns away from the next position instead of " &
            &"towards it; got `{decimal(float(turns(far)), 2)}` for " &
            &"`{CHAIN[edge + 1].name}` in `{manner}` edge `{edge}`."
        reach = max(reach, abs(far))
      # And it really travels, or sense that was measured for it has
      #     quietly frozen it in place.
      doAssert walk.poses.anyIt(
        it.place[Dancer.Follow] != walk.poses[0].place[Dancer.Follow] or
        not (it.facing[Dancer.Follow] =~ walk.poses[0].facing[Dancer.Follow]),
      ),
        &"A transition does not move at all; got `{manner}` edge `{edge}`."
    if is_winding_at_all:
      inc winding
  told.add &"the chain has ends and they hold: {winding} of " &
      &"{Manner.toSeq.len} manners wind, every edge rocks out to the next " &
      &"position along and back, and nothing anywhere is drawn past " &
      &"{decimal(float(turns(reach)), 2)} of a turn -- the swans, which are the ends"
  told.add &"and the two patterns are one chain read half a turn apart: " &
      &"hand to hand runs parallel with the partners facing one another, " &
      &"measured at a phase of {decimal(float(PHASE_HAND), 2)} of a turn, and its " &
      &"{CHAIN.len} positions step by halves from there to a turn and a half " &
      &"each way, where one connection runs straight to within " &
      &"{decimal(flattest, 2)} and the other snakes {decimal(snakiest, 0)} round it"

  # Check rules 17, 21 and 33.  Above on every hand, still and moving alike.
  #   Moving hand's hatch stays where it is in mark.
  #   It does so by mark being carried rather than animating its own place.
  var
    hatched = 0
    hatch_still = 0
  for key, figure in built:
    if not (key.startsWith("hh_") or key.startsWith("hw_") or
            key.startsWith("hc_")):
      continue
    doAssert MARKUP_RADIUS_DOT notin figure,
      &"A high dot appears where above was asked for; got `{key}`."
    doAssert "url(#h" in figure,
      &"A hand lost its level; got no hatch in `{key}`."
    hatch_still += countHatchedStill(figure, key)
    inc hatched
  told.add &"every hand on all {hatched} figures carries the above hatch, " &
      &"moving and still alike, and every one of the {hatch_still} marks " &
      "holds its hatch still inside its own outline while it travels"

  for line in told:
    echo &"  rule: {line}"
