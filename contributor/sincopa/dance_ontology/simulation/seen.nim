## Record one sweep in full, as engine holds it, for page to draw.
##
##   Page cannot run engine, since engine is C and page is script in browser.  So what
##       page draws is recorded here, natively, at build time.  Nothing on page guesses
##       at physics.
##   Every figure comes off engine.  Capsules are ones `rigid` handed it, asked
##       for their world ends rather than worked out again from stance.  Joints are
##       read where laws read them.  Drawing that works anything out for itself can
##       disagree with what was simulated.  This is meant to be way to see what
##       was simulated.
##   Kept apart from `walk` on purpose.  `walk` searches, and search runs whole
##       sweep at every distance couple may stand at.  Carrying this much at each of
##       them would cost tens of times what answering costs.  So sweep is answered
##       first, and only one that won is recorded.
##   Each sweep is recorded as planned way, at band of its hold, however far walk would carry it.
##     Its moments are stood again from plan, as `walk.plannedWay` stood them.

{.experimental: "strictFuncs".}

import std/[math, options]

import ./[body, hold, limb, rig, rigid, vector, walk]
from ../src/dance_ontology/measure import Metres, Radians, TurnsSimulation


type  #  Define what page draws: capsules, joints, faces, each moment and whole sweep.
  Bar* = object  ## Define one capsule, where it lies now.
    who*: Body
    arm*: Arm  ## Name which arm, where `mark` is not `Trunk`.
    mark*: Mark
    a*, z*: Vector  ## Locate segment's two ends, in world.
    radius*: Metres  ## Measure radius round it.

  Ache* = object  ## Define one arm's joints, each beside range it has to stay inside.
    who*: Body
    arm*: Arm
    read*: array[Dof, Radians]  ## Hold what joint reads.
    lower*, upper*: array[Dof, Radians]  ## Hold ends it is held between.

  Faces* = object  ## Define where one dancer stands and which way they look.
    at*: Vector  ## Locate axis at floor.
    fore*: Vector  ## Hold unit direction, horizontal, out of their chest.

  Still* = object  ## Define one moment, everything page draws of it.
    at*: TurnsSimulation  ## Hold turns from rest, signed.
    faces*: array[Body, Faces]
    bars*: seq[Bar]
    arms*: seq[Ache]
    joins*: seq[Vector]  ## Locate where each pair of joined hands has got to.
    apart*: seq[Metres]  ## Measure how far engine has pulled each pair apart.

  Shown* = object  ## Define whole sweep, and what came of it.
    hold*: string  ## Name which hold, in words.
    band*: Band
    apart*: Metres  ## Locate where couple stood for it.
    turns*: TurnsSimulation  ## Measure how far it got.
    is_stopped*: bool
    why*: Stop
    whose*: Option[Hand]  ## Name whose hand it gave at, or none where nothing gave.
    stills*: seq[Still]
    is_planned*: bool
      ## Tell whether planner stood it: still no distance of carried walk held, or sweep.
      ##   Sweep's way is planned wherever it holds rest (`walk.wayPlanned`).
    strain*: float  ## Measure worst joint of still, nought at ease and one at end.
    tried*: seq[Option[float]]  ## List strain of each pose its search tried, in order: none gave.


proc toAche(couple: Couple, who: Body, arm: Arm): Ache =
  ## Read one arm's five degrees of freedom (`Dof`), each against its own two ends.
  ##   Twist's range is mirrored for left arm, as `twistRange` has it.  So range
  ##       quoted here is arm's own rather than rig's unmirrored one.
  let
    (swings, twist_angle, bend_angle, wrist_angle) = couple.jointsNow(who, arm)
    twist_range = twistRange(couple.rig, arm)
  result = Ache(who: who, arm: arm)
  result.read = [swings.extend, swings.across, twist_angle, bend_angle, wrist_angle]
  for dof in Dof:
    result.lower[dof] = couple.rig.range[dof].lower
    result.upper[dof] = couple.rig.range[dof].upper
  result.lower[Dof.Twist] = twist_range.lower
  result.upper[Dof.Twist] = twist_range.upper


proc toStill(couple: Couple, at: TurnsSimulation): Still =
  ## Read everything page draws of couple as they stand this moment.
  result.at = at
  for who in Body:
    let axes = couple.chestStance(who).toAxes
    result.faces[who] = Faces(at: axes.origin, fore: axes.fore)
  for shape in couple.shapes:
    let (a, z) = couple.ends(shape)
    result.bars.add Bar(
      who: shape.who,
      arm: shape.arm,
      mark: shape.mark,
      a: a,
      z: z,
      radius: shape.radius,
    )
  for who in Body:
    for arm in Arm:
      result.arms.add couple.toAche(who, arm)
  for i in 0..<couple.links.len:
    let pose = couple.poseLink(i)
    result.joins.add (pose.arms[0].join + pose.arms[1].join) * 0.5
    result.apart.add pose.apart


proc stillAsked(
  rig: Rig,
  band: Band,
  links: seq[Link],
  name: string,
  turns: TurnsSimulation,
  is_away: bool,
  head: Body,
  is_either_way: bool,
  who: Body,
  over, straight: Option[Arm],
): Shown =
  ## Stand one still, `who` turning, from distance couple stand for it, or none if no distance
  ##     holds.
  ##   Still is wound to its facing and left standing, as `walk.stood` has it.
  ##     Distance is `walk.standing`'s choice, as is way about where still
  ##         fixes none.  So what page draws of it is what `modelled` answered about
  ##         it, where model has couple stand.
  ##   Still no carried walk holds is stood by plan (`walk.plannedStill`).
  ##     Of every plan that holds, it takes way that stands it nearest to ease, as distance is
  ##         chosen.
  result = Shown(hold: name, band: band, turns: turns, is_stopped: true, why: Stop.None)
  let where = standing(rig, band, links, turns, is_away, head, is_either_way, who, over,
                       straight)
  if not where.is_holding:
    let planned = plannedStill(
      rig,
      band,
      links,
      turns,
      is_away,
      head,
      is_either_way,
      who,
      should_seek_ease = true,
      over = over,
      straight = straight,
    )
    result.is_planned = true
    result.tried = planned.tried
    if planned.is_holding:
      result.apart = planned.apart
      result.turns = planned.turns
      result.strain = planned.strain
      result.is_stopped = false
      result.stills.add toStill(planned.couple, planned.turns)
      planned.couple.free()
    return
  let (is_holding, couple) = stood(rig, band, links, where.turns, is_away, head, where.apart, who)
  result.tried = where.tried
  if is_holding:
    result.apart = where.apart
    result.turns = where.turns
    result.strain = where.strain.most
    result.is_stopped = false
    result.stills.add toStill(couple, where.turns)
  couple.free()


proc shownAsked(
  rig: Rig,
  band: Band,
  links: seq[Link],
  name: string,
  who: Body,
  step: TurnsSimulation,
  is_away: bool,
  head: Body,
  swan: Option[Swan],
): Shown =
  ## Plan one way, keeping every moment whole.
  ##   Way is planned way that `walk.wayPlanned` gives.  So page shows couple standing exactly
  ##       where model has them stand, not somewhere chosen for drawing.
  ##   Each moment it keeps is stood again from plan (`walk.standMoment`), as `walk.replayedWay`
  ##       stood it.  It stands none past them.
  let best = wayPlanned(rig, band, links, who, MOST, step, is_away, head, swan)
  result = Shown(
    hold: name,
    band: band,
    apart: best.apart,
    turns: best.at,
    is_stopped: best.is_stopped,
    why: best.why,
    whose: best.whose,
    is_planned: best.isPlanned,
  )
  if not best.found_rest:
    return
  doAssert best.isPlanned, "Rig sweep holds rest with no plan; got `" & name & "`."
  var planned = builtFor(rig, band, links, is_away, head, best.path)
  for i in 0..<best.path.plans.len:
    planned.standMoment(best.path, i, is_away)
    result.stills.add toStill(planned, best.path.winds[i])
  planned.free()



#[ Kept ]#

# Mutable and global: one run keeps every still it stood, for every thread (`walk.keepAnswers`).
var STILLS: Store[Shown]  ## Keep every still asked, by every argument but its name.
initStore(STILLS)

proc still*(
  rig: Rig,
  band: Band,
  links: seq[Link],
  name: string,
  turns: TurnsSimulation,
  is_away = false,
  head = Body.Two,
  is_either_way = false,
  who = Body.Two,
  over = none(Arm),
  straight = none(Arm),
): Shown =
  ## Stand one still, `who` turning, from distance couple stand for it, or none if no distance
  ##     holds (`stillAsked`).
  ##   Card that asks what another card asks reads still that one stood, under its own name.
  ##   Reflected twin is not asked here: page mirrors still its twin keeps (`design/twins`).
  ##   Card that draws crossing names lead's arm laid over (`over`), or none.  Swan names
  ##       lead's arm it draws straight through other's hoop (`straight`), or none.
  result = kept(
    STILLS,
    key(rig, links, $band, bits(turns), $is_away, $head, $is_either_way, $who, $over,
        $straight),
    stillAsked(rig, band, links, name, turns, is_away, head, is_either_way, who, over, straight),
  )
  result.hold = name


proc shown*(
  rig: Rig,
  band: Band,
  links: seq[Link],
  name: string,
  who = Body.Two,
  step = STEP,
  is_away = false,
  head = Body.Two,
  swan = none(Swan),
): Shown =
  ## Plan one way, keeping every moment whole (`shownAsked`).
  ##   Chain names swan its way that turns positive winds (`walk.wayPlanned`).
  shownAsked(rig, band, links, name, who, step, is_away, head, swan)
