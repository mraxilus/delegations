## Build every figure Reference places, keyed by name it uses.
##
##   Split by hold: single-hand turns, then hand-to-hand chain and same-name pair.
##   Inline assertions are part of build.
##     Page whose quarters or positions draw alike is refused, not published.
##     Cost of asserting in builder: broken figure stops whole
##         build rather than one plate.  Accepted -- published page with one
##         wrong plate is worse than no page.

{.experimental: "strictFuncs".}

import std/[math, options, sequtils, strformat, strutils, tables]

import ./rules
import ../src/dance_ontology/draw/[body, figure, geometry, pose, route, style]
from ../src/dance_ontology/diagram import renderFrame
from ../src/dance_ontology/frame import Frame, Side, Site
from ../src/dance_ontology/rotation import Facing, facing, name, Seen
  # Rotation's `Dancer` would meet drawing's, so only facing's words come in.
export Facing, name


type  #  Define figures, manners and rounds of turn, and places on chain and picture.
  Parts* = OrderedTable[string, string]  ## Define every placed figure, in order it was built.

  Round* {.pure.} = enum  ## Define which round of positions one manner of turn walks.
    FollowFacing,  ## Mark follow coming round where they stand.
    PairSwung  ## Turn axis, and follow's facing with it.
  Manner* {.pure.} = enum  ## Define four manners of turn couple can take.
    FollowAxis, LeadAxis, FollowOrbit, LeadOrbit

  Position* = tuple[wind: Turns, name, note: string]
    ## Define one place on chain: how far it is wound, and how page says so.

  Place* = tuple[axis, facing: int]
    ## Define place of picture as key.
    ##   Key holds bearing of follow from lead, and follow's facing against lead's.
    ##   Each is in units of `SCALE_KEY` to degree, so two places compare exactly.

const SCALE_KEY = 10^TOLERANCE_PLACES
  ## Count units of place key in one degree: last decimal place tolerance keeps (Article IV.5).
  ##   Key of place is coarser of this and six places `pose.relative` rounds to.

# Validate that key of place holds whole round in `int`.
#   360 units of 10^16 is 3.6e18, under 2^63; 17 places overflow.
static:
  doAssert TOLERANCE_PLACES <= 16,
    &"Key of place holds whole round up to 16 places; got `{TOLERANCE_PLACES}`."


func toDegrees*(units: int): Degrees = Degrees(float(units) / float(SCALE_KEY))
  ## Read units of place key as degrees.


func placeComparable*(pose: Pose): Place =
  ## Get place of picture as key, at tolerance, so two places compare exactly.
  ##   `relative` can hand back 360 where another hands back 0, so each is brought into round.
  let relation = relative(pose)
  (floorMod(int(round(relation.axis * float(SCALE_KEY))), 360 * SCALE_KEY),
   floorMod(int(round(relation.facing * float(SCALE_KEY))), 360 * SCALE_KEY))


func onQuarter(units: int): Option[int] =
  ## Get bearing of place key as whole quarters clockwise, none where it falls between.
  ##   Exact, since key is rounded to tolerance (`placeComparable`).
  let quarter = 90 * SCALE_KEY
  if floorMod(units, quarter) == 0: some(floorMod(units, 4 * quarter) div quarter)
  else: none(int)


func facingDrawn(pose: Pose): Option[Facing] =
  ## Name facing drawn pose stands in, read off where each dancer sees other.
  ##   Place holds follow's bearing and facing against lead.  Follow sees lead back across that
  ##       axis: half turn round, less follow's own facing.
  ##   None between quarters, where dancer sees other at no one side.
  let
    place = placeComparable(pose)
    lead = onQuarter(place.axis)
    follow = onQuarter(place.axis + 180 * SCALE_KEY - place.facing)
  if lead.isNone or follow.isNone: none(Facing)
  else: some(facing([Seen(lead.get), Seen(follow.get)]))


func turnedFacing*(lead_turn, follow_turn: Degrees): Option[Facing] =
  ## Name facing each dancer's turn on spot from Face-to-face draws.
  facingDrawn(
    canonicalise(spinAbout(spinAbout(rest(), Dancer.Lead, lead_turn), Dancer.Follow, follow_turn)),
  )

const HOLD*: Holds = [some Arm.Left, none Arm]
  ## Name workhorse hold: lead's Left to follow's left.


func toLevels*(level: Option[Level], arm = Arm.Left): Levels =
  ## Say one arm's level, or nothing at all where nothing was said.
  result[arm] = level


func toModifiers*(modifier: Option[Modifier], arm = Arm.Left): Modifiers =
  ## Say one arm's modifier, or nothing at all where nothing was said.
  result[arm] = modifier


func replaceFirst(text, pattern, by: string): string =
  ## Replace only first occurrence, as figure post-passes need.
  let at = text.find(pattern)
  if at < 0: text
  else: text[0..<at] & by & text[at+pattern.len .. ^1]



#[ Single-Hand Turns ]#

const  #  Set scale of turn's cells, and clock of one edge.
  PIXELS = 1.0  ## Set pixels one unit takes in turn's moving cell.
  PIXELS_STILL = 0.72  ## Set pixels one unit takes in still cell, where figures are smaller.
  WALK_SECONDS = 5.4  ## Set clock one edge of state graph takes, out and back.
    ##   Walk of several edges takes multiple of it, so every animation runs at one pace.
    ##     Length of loop then says how far it goes rather than how fast.


func sizeCell(svg, classes: string; half, pixels: float): string =
  ## Give cell room its row's bounds need at its row's own scale.
  ##   Shared by both chains' builders, so one cell is sized one way.
  svg.replaceFirst(&"class=\"{classes}\"",
    &"""class="{classes}" style="width: {numeral(2 * half * pixels)}px;""" &
    &""" height: {numeral(2 * half * pixels)}px"""")


const  #  Name single holds and their level, quarter turns, and each manner of turn and its round.
  SINGLES*: array[4, tuple[holds: Holds, name: string]] = [
    ([some Arm.Left, none Arm], "Left to left"),
    ([some Arm.Right, none Arm], "Left to right"),
    ([none Arm, some Arm.Left], "Right to left"),
    ([none Arm, some Arm.Right], "Right to right"),
  ]  ## List Explorer's four single-hand frames, named as workbook names them.
  ABOVE_ONE*: Levels = [some Level.Above, none Level]
    ## Make rule 17's assumption visible on left arm: held arm is carried over head.
    ##   Over head is sole level with no lock and no wrap in it (rule 8).
    ##   It is also one that draws its connection straight over everything.
  ABOVE_OTHER*: Levels = [none Level, some Level.Above]
    ## Make rule 17's assumption visible on right arm, as `ABOVE_ONE` does on left.
  QUARTERS_ROUND* = 4  ## Count quarter turns in round, and so positions.
  QUARTER* = 90'deg  ## Set angle of one of them.
  MANNERS*: array[Manner, tuple[tag, title: string, who: Dancer, about: About]] = [
    (tag: "fa", title: "The follow turns on the spot", who: Dancer.Follow, about: About.Axis),
    (tag: "la", title: "The lead turns on the spot", who: Dancer.Lead, about: About.Axis),
    (tag: "fo", title: "The follow orbits the lead", who: Dancer.Follow, about: About.Orbit),
    (tag: "lo", title: "The lead orbits the follow", who: Dancer.Lead, about: About.Orbit),
  ]  ## List what each manner of turn is called, who dances it, and about what.
    ##   Which round it walks is not restated here: `LUT_ROUND_BY_MANNER` carries it, measured.
  LUT_ROUND_BY_MANNER*: array[Manner, Round] = [
    Round.FollowFacing, Round.PairSwung, Round.PairSwung,
    Round.FollowFacing,
  ]  ## List which round each manner walks, measured and asserted below.
    ##   Orbit that faces centre turns walker as far as it carries them (rule 32).
    ##     So it comes to same thing as their partner's axis turn other way.
    ##     Two rounds stand between four manners, each reached by one axis turn and one orbit.
    ##   Which is point of correction.  Half turn is then half
    ##       turn however it is danced, and manners can be equated.


func armHeld*(holds: Holds): Arm =
  ## Name arm of lead single hold joins: left where left holds, right otherwise.
  if holds[Arm.Left].isSome: Arm.Left else: Arm.Right


func levelsFor*(holds: Holds): Levels =
  ## Say above on whichever single arm is holding.
  if holds.armHeld == Arm.Left: ABOVE_ONE else: ABOVE_OTHER


func quarterPose*(manner: Manner, quarter: int): Pose =
  ## Get pose this manner of turn reaches after so many quarters.
  ##   Drawn canonically, with lead facing up.
  ##     That is what position is, whatever stages turning took to arrive at it.
  ##   And without ring: dashed ring says *somebody is going round somebody*.
  ##     That is true of transition and not of place to stand.
  ##     It is why orbit rounds draw as their axis partners do.
  ##   Framed on lead (rule 25), so they stand in same spot in every cell of row.
  ##     It is follow who is seen to move.
  let description = MANNERS[manner]
  result = canonicalise(
    turned(rest(), description.who, description.about, float(quarter) * QUARTER),
    on = Anchor.Lead,
  )
  result.ring = none(Ring)


func singleTurnParts*(): Parts =
  ## Build every SVG of single-hand turns, which Reference places and checks read.
  ##   Rule 16: single hand held above turns for ever, so no position is ever refused.
  ##     How far it has wound is not part of its state.
  ##     What is left is four quarter-turn orientations per connection.
  ##   Rule 19: four manners of turn reach them.
  ##     They are each dancer's own axis turn and each dancer's orbit of other.
  ##   Rule 15: every position drawn, every edge animated.
  ##   Rule 25: framed on lead, who therefore falls on same spot in every cell.
  ##     That only reads if cells beside each other hold same bounds.
  ##     Row of positions takes one set of bounds for whole page.
  ##       Every position stands same distance apart.
  ##     Row of transitions takes one set of bounds per manner of turn.
  ##       Lead who walks ring needs room lead who stands still does not.
  ##       Spending that room on every cell of every row would shrink all of them.
  ##     Each cell is then given what its bounds need at scale its own row draws at.
  ##       So marks stay size they were, and it is cells that grow.
  var
    walks: array[Manner, array[QUARTERS_ROUND, Walk]]
    still_half = 0.0
    walk_half: array[Manner, float]
  for manner in Manner:
    let description = MANNERS[manner]
    for quarter in 0..<QUARTERS_ROUND:
      still_half = max(still_half, extent(quarterPose(manner, quarter), has_captions = false))
      walks[manner][quarter] = turnWalk(
        quarterPose(manner, quarter),
        description.who,
        description.about,
        QUARTER,
        on = Anchor.Lead,
      )
      for put in walks[manner][quarter].poses:
        walk_half[manner] = max(walk_half[manner], extent(put, has_captions = false))

  # Walk whole round in one figure.  Four quarters close it (rule 16), so
  #     it needs no return leg: it ends where it set off.
  #   Its poses are ones four edges already pass through, so it asks bounds for nothing new.
  #     That is measured here rather than assumed.
  var rounds: array[Manner, Walk]
  for manner in Manner:
    let description = MANNERS[manner]
    rounds[manner] = turnWalk(
      quarterPose(manner, 0),
      description.who,
      description.about,
      QUARTER,
      on = Anchor.Lead,
      steps = QUARTERS_ROUND,
      has_return = false,
    )
    for put in rounds[manner].poses:
      walk_half[manner] = max(walk_half[manner], extent(put, has_captions = false))

  # Draw every position of each manner, for each single hand.
  for manner in Manner:
    let description = MANNERS[manner]
    for single_index, single in SINGLES:
      let levels = levelsFor(single.holds)

      # Draw every derived position of this manner.
      for quarter in 0..<QUARTERS_ROUND:
        result[&"st_{description.tag}_{single_index}_{quarter}"] = sizeCell(
          renderFigure(
            "tiny",
            single.holds,
            levels,
            has_captions = false,
            pose = some quarterPose(manner, quarter),
            half = some still_half,
            should_clear_marks = true,
          ),
          "tiny",
          still_half,
          PIXELS_STILL,
        )

      # Walk every edge, in stages rule 18 asks for.
      for quarter in 0..<QUARTERS_ROUND:
        let to = (quarter + 1) mod QUARTERS_ROUND
        result[&"tr_{description.tag}_{single_index}_{quarter}_{to}"] = sizeCell(
          posesAnimated(
            "mv",
            single.holds,
            walks[manner][quarter].poses,
            some walk_half[manner],
            levels,
            duration = WALK_SECONDS,
            times = walks[manner][quarter].times,
          ),
          "mv",
          walk_half[manner],
          PIXELS,
        )
        # Still stands in where motion is turned off, so it is settled picture.
        #   It bends by rule 22.
        #   Moving figure it replaces is rule's own exemption and stays straight.
        result[&"tr_{description.tag}_{single_index}_{quarter}_{to}_still"] = sizeCell(
          renderFigure(
            "mv still",
            single.holds,
            levels,
            has_captions = false,
            pose = some quarterPose(manner, quarter),
            half = some walk_half[manner],
            should_clear_marks = true,
          ),
          "mv still",
          walk_half[manner],
          PIXELS,
        )

      # Walk whole round in one figure, at pace its own quarters run at:
      #     four legs where edge has two, so twice their clock.
      result[&"rd_{description.tag}_{single_index}"] = sizeCell(
        posesAnimated(
          "mv",
          single.holds,
          rounds[manner].poses,
          some walk_half[manner],
          levels,
          duration = 2 * WALK_SECONDS,
          times = rounds[manner].times,
        ),
        "mv",
        walk_half[manner],
        PIXELS,
      )
      result[&"rd_{description.tag}_{single_index}_still"] = sizeCell(
        renderFigure(
          "mv still",
          single.holds,
          levels,
          has_captions = false,
          pose = some quarterPose(manner, 0),
          half = some walk_half[manner],
          should_clear_marks = true,
        ),
        "mv still",
        walk_half[manner],
        PIXELS,
      )

  # Assert every position of round draws differently, or position it is not.
  for manner in Manner:
    for single_index in 0..<SINGLES.len:
      var seen: seq[string]
      for quarter in 0..<QUARTERS_ROUND:
        let figure = result[&"st_{MANNERS[manner].tag}_{single_index}_{quarter}"]
        doAssert figure notin seen,
          &"Two quarters draw alike; got `{quarter}` of `{manner}` on `{single_index}`."
        seen.add figure

  # Assert manners of one round walk it together.
  # Assert manners of different rounds never meet except where every round meets, at rest.
  # One loop for each axis of data: manner, mate, quarter, quarter of mate.
  for manner in Manner:
    for mate in Manner:
      var shared = 0
      for quarter in 0..<QUARTERS_ROUND:
        for other_quarter in 0..<QUARTERS_ROUND:
          if placeComparable(quarterPose(manner, quarter)) ==
              placeComparable(quarterPose(mate, other_quarter)):
            inc shared
      let is_same_round = LUT_ROUND_BY_MANNER[manner] == LUT_ROUND_BY_MANNER[mate]
      doAssert shared == (if is_same_round: QUARTERS_ROUND else: 1),
        &"A manner left its round; got `{shared}` shared of `{manner}` and `{mate}`."

  # Assert no single-hand figure wraps body.
  #   Reach is connection's own stroke width, and one drawn with arc has walked round body.
  for key, figure in result:
    if not (key.startsWith("st_") or key.startsWith("tr_")):
      continue
    for piece in figure.split("<path "):
      if &"stroke-width=\"{WIDTH_LINK}\"" in piece:
        doAssert " A" notin piece,
          &"A reach walks round a body; got an arc in `{key}`."



#[ Hand-to-Hand Turns ]#

const  #  Name two-hand frame and its level, step between positions, and steps of one chain.
  HAND_TO_HAND*: Holds = [some Arm.Right, some Arm.Left]
    ## Name Explorer's own two-hand frame, uncrossed.
    ##   Lead's Left is in follow's right, and lead's Right in follow's left.
  ABOVE_BOTH*: Levels = [some Level.Above, some Level.Above]
    ## Carry both arms over head, this scope's one level (rules 17, 21).
  HALF* = 180'deg  ## Set turn between one position and next (rule 28).
  STEPS* = [-1.5'turns, -1'turns, -0.5'turns, 0'turns, 0.5'turns, 1'turns, 1.5'turns]
    ## List one chain, in turns of wind from hold's own parallel state (rule 31).
    ##   Seven positions half turn apart: hold's own frame in middle.
    ##     Rule 28's cross stands either side of it, and rule 27's diamond beyond each of those.
    ##     Rule 13's extra arm twist, **swan**, stands at each end.
    ##   Steps are whole of chain.
    ##     What differs between one hold and another is only which facing sits at nothing wound.
    ##     That is half turn of offset rule 31 names.
    ##     It is measured rather than written down here.


func windTwist*(wind: Turns): Twists =
  ## Say how far pair has wound, as drawing channel takes it.
  [wind, wind]


func posedAt*(wind, phase: Turns): Pose =
  ## Get pose hold stands in when it is wound this far from its own parallel state.
  ##   That state is `phase` turns off Face-to-face.
  ##   Follow's own axis turn is what poses are built from.
  ##     So half turn faces them away where they stand, and whole turn brings everything back.
  ##     Which dancer did turning is not something position can say; page animates all of them.
  result = canonicalise(
    turned(rest(), Dancer.Follow, About.Axis, degrees(wind + phase)),
    on = Anchor.Lead,
  )
  result.ring = none(Ring)


func phaseChain*(holds: Holds): Turns =
  ## Say how far off Face-to-face this hold's two connections run parallel:
  ##     phase of chain it sits on (rule 31).
  ##   Measured, in rule 28's habit.
  ##     Hold is parallel where angle its two ends make with pair's axis agree.
  ##     `windMeasured` is already thing that measures that.
  ##   Two candidates and no more, because chain steps by half turns.
  ##     Hand to hand runs parallel with partners Face-to-face, and crossed pair Face-to-back.
  ##     Those are same chain read half turn apart.
  for phase in [0'turns, 0.5'turns]:
    let put = settled(posedAt(0'turns, phase), holds, ABOVE_BOTH, default(Modifiers))
    if windMeasured(put, holds, Arm.Left).spread =~ 0'deg:
      return phase
  raise newException(Defect, &"A hold runs parallel at neither phase; got `{holds}`.")


func facingAt*(holds: Holds, wind: Turns): Option[Facing] =
  ## Name facing hold's chain stands at `wind` turns from its rest, read off
  ##     pose through model.
  facingDrawn(posedAt(wind, phaseChain(holds)))


func facingRest*(holds: Holds): Facing =
  ## Name facing hold rests at (rule 31).
  ##   Hold rests where its two connections run parallel and cross nothing.
  ##     `phaseChain` measures that: Face-to-face for hand to hand, Face-to-back for crossed pair.
  ##     Hold with fewer than two connections has no such state, and rests Face-to-face.
  if holds.countIt(it.isSome) < 2: Facing.FaceToFace
  else: facingAt(holds, 0'turns).get


func toHolds*(target: Frame): Holds =
  ## Read which hands frame of model joins, as drawing holds them.
  ##   Index is lead's arm, and value is follow's arm it joins.
  for side in Side:
    if target.hold[side].isSome:
      result[if side==Side.Left: Arm.Left else: Arm.Right] =
        some(if target.hold[side].get == Site.LeftHand: Arm.Left else: Arm.Right)


func facingRest*(target: Frame): Facing = facingRest(target.toHolds)
  ## Name facing frame of model rests at, read through its hold.


func facingTwist*(twist: int): Option[Facing] = turnedFacing(0'deg, float(twist) * HALF)
  ## Name facing standard diagram draws at `twist`, follow alone turned that many half turns.


func isDrawnEitherWay*(target: Frame): bool =
  ## Decide whether frame draws same picture wound either way about.
  renderFrame(target, HalfTurns.half) == renderFrame(target, -HalfTurns.half)


func chainFor*(holds: Holds): seq[Position] =
  ## Lay out chain one hold walks: every step of it, named and noted.
  ##   Shape is glossary's word for that step of chain.
  ##     Words are **neutral**, **cross**, **diamond** and **swan**.
  ##     So neither `x` nor `box` appears here: glossary names both as words to avoid.
  ##   Middle is **neutral**, not `open` (Architect).
  ##     `open` is what one arm is, on neither face of its own body.
  ##     Sweeps show arm open at many twists.
  ##     Pair carrying no twist may hold two wrapped arms.
  ##   Which arm is over is preliminary and user's.
  ##     Position is called for whichever of lead's arms passes over other at lead's own crossover.
  ##     It is called too for shape pair makes there.
  # Asked for its refusal alone.
  #   Hold that runs parallel at neither phase cannot walk chain.
  #   It dies here rather than mid-table.
  discard phaseChain(holds)
  for wind in STEPS:
    let
      shape = case int(abs(wind) / 0.5'turns)
              of 0: &"Left-to-{nameHand(holds[Arm.Left].get)} and " &
                  &"Right-to-{nameHand(holds[Arm.Right].get)}"
              of 1: "cross"
              of 2: "diamond"
              else: "swan"
      far = case int(abs(wind) / 0.5'turns)
            of 0: "the Explorer's frame"
            of 1: "a half turn"
            of 2: "a whole turn"
            else: "a turn and a half"
    # Which way partners face is pose's business and follows from wind.
    #   So page says rule of it once in prose rather than every caption saying it over.
    #   Rule: Face-to-face at whole number of turns, Face-to-back at half.
    #   It is also whole of offset between this hold and its dual (rule 31).
    result.add (wind,
      # Middle of chain is glossary's **neutral**, and it alone says which hands are joined.
      #   Every other position inherits that.
      if wind =~ 0'turns: &"{shape} neutral"
      elif wind > 0'turns: &"Left over Right {shape}"
      else: &"Right over Left {shape}",
      far)


const  #  Measure phase of hand-to-hand chain, and lay out its seven positions.
  PHASE_HAND* = phaseChain(HAND_TO_HAND)
    ## Measure phase: hand to hand runs parallel with partners facing one another.
    ##   So its chain sits at nothing, measured on every build, not assumed.
  CHAIN* = chainFor(HAND_TO_HAND)  ## List seven positions of hand-to-hand chain, in chain order.


func handPose*(wind = 0'turns): Pose =
  ## Get pose one position of `CHAIN` stands in.
  posedAt(wind, PHASE_HAND)


func pairAt*(holds: Holds; wind, phase: Turns): array[Arm, seq[Point]] =
  ## Make two reaches position draws, as drawing makes them.
  let
    put = settled(posedAt(wind, phase), holds, ABOVE_BOTH, default(Modifiers))
    hands = pointsHand(put)
  for arm in Arm:
    result[arm] = wound(
      hands[Dancer.Lead][arm],
      hands[Dancer.Follow][holds[arm].get],
      axisPair(put).across,
      windMeasured(put, holds, arm).phi,
      degrees(wind),
      share = shareWind(wind, arm, holds.isSwanFaceToBack),
    )


func windSense*(manner: Manner): float =
  ## Say which way along chain positive turn by this manner winds.
  ##   Measured, not tabulated (rule 30, and rule 28's habit).
  ##     Turn quarter from frame and read wind off farthest pose it passes through.
  ##   Farthest, not last: walk rocks out to its turn and back again.
  ##     So it ends where it began, and end says nothing.
  ##   Quarter, because half turn's wind sits exactly on `wrap180`'s
  ##       seam and so carries no sign to read.
  ##   Manner that winds nothing at all has no sense, and fails assertion that names it.
  ##     Since rule 32 every one of four winds, so such manner is fault of model.
  ##     Default sense would hide it.
  let description = MANNERS[manner]
  var turned_by = 0'deg
  for put in turnWalk(handPose(), description.who, description.about, 0.5 * HALF,
                      on = Anchor.Lead).poses:
    let spread = windMeasured(
      settled(put, HAND_TO_HAND, ABOVE_BOTH, default(Modifiers)),
      HAND_TO_HAND,
      Arm.Left,
    ).spread
    if abs(spread) > abs(turned_by):
      turned_by = spread
  doAssert not (turned_by =~ 0'deg),
    &"Manner should wind, as each does since rule 32; got `{turned_by}` degrees for `{manner}`."
  if turned_by < 0'deg: -1.0 else: 1.0


const PAIRED*: Holds = [some Arm.Left, some Arm.Right]
  ## Name same-name chain: lead's left to follow's left, right to right.
  ##   Index is lead's arm and value is follow's it joins, as `HAND_TO_HAND` is read.
  ##   Rests Face-to-back rather than Face-to-face.
  ##     Face-to-back its two connections run parallel and cross nothing.
  ##     Face-to-face they cross, one over other (rule 31).


func chainTurnParts*(holds: Holds, key: string): Parts =
  ## Build every SVG of one chain's turns, which Reference places, keyed under `key`.
  ##   Two chains are drawn: hand to hand, and same-name pair.
  ##     They differ only in which hands are joined and where chain rests.
  ##     Written once and called twice rather than copied.
  ##       What is true of walking one is true of walking other.
  ##       Second copy is second thing to get wrong.
  ##   Rules 28 and 31: seven positions, half turn apart.
  ##     They are frame, cross either side of it, and diamond beyond each cross.
  ##     Swan stands beyond each diamond.
  ##   Rule 15: every position drawn, every edge animated, by every manner
  ##       of turn.
  ##   Rule 32: all four of them walk chain.
  ##     Orbit that keeps its side to centre winds pair as far as it carries walker.
  ##     That is measured rather than claimed.
  let
    chain = chainFor(holds)
    phase = phaseChain(holds)
  var
    walks: array[Manner, seq[Walk]]
    senses: array[Manner, float]
    still_half = 0.0
    walk_half: array[Manner, float]
  for position in chain:
    still_half = max(still_half, extent(posedAt(position.wind, phase), has_captions = false))
  for manner in Manner:
    let description = MANNERS[manner]
    senses[manner] = windSense(manner)
    walks[manner] = newSeq[Walk](chain.len - 1)
    for i in 0 ..< chain.len - 1:
      # Each edge starts where it starts and turns half.
      #   So manner that winds walks one step along chain.
      #   Manner that does not simply carries pair out and back.
      #   Which way it turns is manner that walks chain *inward*.
      #     Ends of chain are ends (rule 30).
      #     Positive turn by lead unwinds what positive turn by follow winds.
      #     So turning both same way sends lead's edges off end into second diamond.
      walks[manner][i] = turnWalk(
        posedAt(chain[i].wind, phase),
        description.who,
        description.about,
        senses[manner] * HALF,
        on = Anchor.Lead,
      )
      for put in walks[manner][i].poses:
        walk_half[manner] = max(walk_half[manner], extent(put, has_captions = false))

  # Walk whole chain in one figure: six halves out from one swan to
  #     other, and back.  Chain has ends (rule 30), so unlike round it cannot
  #     close and takes return leg.
  var chains: array[Manner, Walk]
  for manner in Manner:
    let description = MANNERS[manner]
    chains[manner] = turnWalk(
      posedAt(chain[0].wind, phase),
      description.who,
      description.about,
      senses[manner] * HALF,
      on = Anchor.Lead,
      steps = chain.len - 1,
    )
    for put in chains[manner].poses:
      walk_half[manner] = max(walk_half[manner], extent(put, has_captions = false))

  # Draw chain once: all four manners reach these same seven (rule 32).
  #   Drawing them per manner would be same picture over again.
  for i, position in chain:
    result[&"{key}h_{i}"] = sizeCell(
      renderFigure(
        "tiny",
        holds,
        ABOVE_BOTH,
        has_captions = false,
        pose = some posedAt(position.wind, phase),
        half = some still_half,
        twist = windTwist(position.wind),
        should_clear_marks = true,
      ),
      "tiny",
      still_half,
      PIXELS_STILL,
    )

  # Walk every edge of it, by every manner of turn.
  for manner in Manner:
    let description = MANNERS[manner]
    for i in 0 ..< chain.len - 1:
      result[&"{key}w_{description.tag}_{i}"] = sizeCell(
        posesAnimated(
          "mv",
          holds,
          walks[manner][i].poses,
          some walk_half[manner],
          ABOVE_BOTH,
          duration = WALK_SECONDS,
          times = walks[manner][i].times,
          wound = chain[i].wind,
        ),
        "mv",
        walk_half[manner],
        PIXELS,
      )
      # Still stands in where motion is turned off.
      #   So it is picture move sets off from (rule 22's exemption again).
      result[&"{key}w_{description.tag}_{i}_still"] = sizeCell(
        renderFigure(
          "mv still",
          holds,
          ABOVE_BOTH,
          has_captions = false,
          pose = some posedAt(chain[i].wind, phase),
          half = some walk_half[manner],
          twist = windTwist(chain[i].wind),
          should_clear_marks = true,
        ),
        "mv still",
        walk_half[manner],
        PIXELS,
      )

    # Walk whole chain in one figure, at pace its own edges run at.
    #   It takes six legs out and six back where edge has one of each.
    result[&"{key}c_{description.tag}"] = sizeCell(
      posesAnimated(
        "mv",
        holds,
        chains[manner].poses,
        some walk_half[manner],
        ABOVE_BOTH,
        duration = float(chain.len - 1) * WALK_SECONDS,
        times = chains[manner].times,
        wound = chain[0].wind,
      ),
      "mv",
      walk_half[manner],
      PIXELS,
    )
    result[&"{key}c_{description.tag}_still"] = sizeCell(
      renderFigure(
        "mv still",
        holds,
        ABOVE_BOTH,
        has_captions = false,
        pose = some posedAt(chain[0].wind, phase),
        half = some walk_half[manner],
        twist = windTwist(chain[0].wind),
        should_clear_marks = true,
      ),
      "mv still",
      walk_half[manner],
      PIXELS,
    )

  # Assert every position draws differently, or they are not seven positions.
  for i in 0..<chain.len:
    for j in 0..<i:
      doAssert result[&"{key}h_{i}"] != result[&"{key}h_{j}"],
        &"Two positions draw alike; got `{i}` and `{j}` under `{key}`."


func handTurnParts*(): Parts = chainTurnParts(HAND_TO_HAND, "h")
  ## Build hand-to-hand chain: sections C and F.

func pairTurnParts*(): Parts = chainTurnParts(PAIRED, "p")
  ## Build same-name pair's chain: sections D and G.
