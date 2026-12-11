## Place couple in world coordinates, and give them every way to rotate.
##
##   Pose is where two dancers actually are; `canonicalise` turns
##     world until lead faces up page, which is what makes two poses
##     that are same configuration seen from different angles same
##     picture.
##     Cost of canonicalising: pose's world coordinates are never shown, so
##       reader cannot tell from one picture which way room was.
##       Accepted -- room was never subject.
##   Cycle is move, come home, move back, come home, so animation
##     returns exactly to its start and loops without snap.
##     Cost of palindrome: half of every cycle is other half played
##       backwards, so move is only ever seen at pace it can be
##       unseen at.  Accepted -- loop that snapped would say move has
##       end, and no frame's hold does.
##   Dancers and arms index fixed arrays: domain is closed and two wide,
##     so storage is enum-indexed rather than keyed by name.
##     Cost of fixed storage: third dancer is type change, not datum.
##       Accepted -- partner dance is couple by definition.

{.experimental: "strictFuncs".}

import std/[math, options]

import ./[geometry, terms]


const SEPARATION* = 56.0  ## Set distance between two dancers' centres.

type  #  Define couple as drawn: windings, ring, pose, and what moves it.
  Wind* = array[Arm, Degrees]  ## Define angle each arm has been carried past rest.
  Winds* = array[Dancer, Wind]  ## Define both dancers' windings at once.
  Ring* = tuple  ## Define orbit ring, drawn only while orbit is happening.
    centre: Point
    radius: float
  Pose* = object  ## Define where couple are, and how far their arms wound.
    place*: array[Dancer, Point]  ## Hold world position of each dancer.
    facing*: array[Dancer, Degrees]  ## Hold bearing each dancer faces.
    wind*: Winds  ## Hold how far each arm is carried round.
    ring*: Option[Ring]  ## Name orbit ring, where one is happening.

  Anchor* {.pure.} = enum  ## Define what picture is framed on.
    Pair,  ## Pin picture on couple's midpoint: they sit in middle.
    Lead  ## Pin picture on lead's own place: they are still point.

  MoveApply* = proc (pose: Pose, scalar: float): Pose {.nimcall, noSideEffect.}
    ## Define one animated move, as pose it reaches at `scalar` of its full turn.

  Walk* = tuple  ## Define move sampled for animation, and its own timing.
    poses: seq[Pose]
    times: seq[float]  ## Hold how far through move each pose is due, 0 to 1.
      ##   Frames are not evenly spread: what move spends its time on is part
      ##     of what it says (rule 26).

  About* {.pure.} = enum  ## Define what dancer's turn goes round.
    Axis,  ## Turn round their own centre: they turn on spot.
    Orbit  ## Turn round their partner: they walk ring round them.



#[ Standing And Turning ]#

func rest*(wind = default(Winds)): Pose =
  ## Get pose every picture is measured from: lead facing up page.
  Pose(
    place: [(0.0, SEPARATION / 2), (0.0, -SEPARATION / 2)],
    facing: [0'deg, 180'deg],
    wind: wind,
    ring: none(Ring),
  )


func midpoint(pose: Pose): Point =
  ## Get point halfway between two dancers, which pair turns about.
  ((pose.place[Dancer.Lead].x + pose.place[Dancer.Follow].x) / 2,
   (pose.place[Dancer.Lead].y + pose.place[Dancer.Follow].y) / 2)


func movedPose*(pose: Pose; middle: Point; spin: Degrees; amount: float): Pose =
  ## Turn whole pose about `middle`, then pull it `amount` of way home.

  func moved(point: Point): Point =
    ## Turn point about `middle` by `spin`, then pull it `amount` of way home.
    let rotated = turn(point, middle, spin)
    (rotated.x - amount * middle.x, rotated.y - amount * middle.y)

  result = pose
  for who in Dancer:
    result.place[who] = moved(pose.place[who])
    result.facing[who] = pose.facing[who] + spin
  if pose.ring.isSome:
    result.ring = some (moved(pose.ring.get.centre), pose.ring.get.radius)


func canonicalise*(pose: Pose, amount = 1.0, on = Anchor.Pair): Pose =
  ## Turn world until lead faces up page.
  ##   Not until pair stands upright -- until *lead* does.
  ##     Everything is read from them, so they are thing that holds
  ##     still, and where follow has got to is then part of what
  ##     picture says rather than something framing has thrown away.
  ##   `on` says what turning goes round and what is brought to
  ##     middle afterwards.  On pair, couple is centred and any move
  ##     that shifts their midpoint carries lead across picture's bounds with it.
  ##     On lead, lead never moves at all: follow's orbit leaves
  ##     framing exactly as it found it and needs no second stage, and
  ##     lead's axis turn swings only follow (rule 25).
  ##   At `amount` 0 it leaves pose alone and at 1 it finishes job,
  ##     so second stage of move is animated rather than snapped.
  let hub =
    case on
    of Anchor.Pair: pose.midpoint
    of Anchor.Lead:
      pose.place[Dancer.Lead]
  movedPose(pose, hub, -amount * wrap180(pose.facing[Dancer.Lead]), amount)


func spinAbout*(pose: Pose, who: Dancer, by: Degrees): Pose =
  ## Turn one dancer on their own axis: nothing travels.
  result = pose
  result.facing[who] = pose.facing[who] + by
  result.ring = none(Ring)


func orbit*(pose: Pose, who: Dancer, by: Degrees, is_locked = true): Pose =
  ## Walk one dancer round other, who stands still.
  ##   `is_locked` is what orbit is (rule 32): **whatever side of walker
  ##     faced centre goes on facing it**, so their facing swings with
  ##     radius and they turn as far as they travel.  Where they set off
  ##     facing their partner they keep facing them; where they set off
  ##     facing away they stay facing away.
  ##   Without it they keep their own bearing and arrive facing way they
  ##     set off, which is orbit and counter-turn danced together --
  ##     compound turn, and different move landing in different place.
  let pivot = pose.place[if who==Dancer.Lead: Dancer.Follow else: Dancer.Lead]
  result = pose
  result.place[who] = turn(pose.place[who], pivot, by)
  result.facing[who] = pose.facing[who] + (if is_locked: by else: 0'deg)
  result.ring = some (pivot, distance(pose.place[who], pivot))


func couple*(pose: Pose, by: Degrees): Pose =
  ## Turn both round each other: pair rotates rigidly about midpoint.
  let middle = pose.midpoint
  result = movedPose(pose, middle, by, 0.0)
  result.ring = some (middle, distance(pose.place[Dancer.Lead], middle))


func relative*(pose: Pose): tuple[axis, facing: float] =
  ## Get what canonical picture holds: where follow is, and how they
  ##   face.
  ##   Both measured against lead, because lead is what picture
  ##     holds still.  Two poses with same pair are same picture.
  let axis = bearing(
    pose.place[Dancer.Follow].x - pose.place[Dancer.Lead].x,
    pose.place[Dancer.Follow].y - pose.place[Dancer.Lead].y,
  )
  (round(floorMod(float(axis - pose.facing[Dancer.Lead]), 360.0), 6),
   round(floorMod(float(pose.facing[Dancer.Follow] - pose.facing[Dancer.Lead]), 360.0), 6))



#[ Moves On One Clock ]#

func ease*(t: float): float =
  ## Ease both ends, so two stages read as stages rather than as blur.
  (1 - cos(PI * t)) / 2


const  #  Pace stages of move: re-framing, return, and beat on landing.
  RE_FRAME_PACE* = 0.4  ## Set clock second stage gets beside first.
    ##   Turn is subject and re-framing is picture catching
    ##     up with it, so re-framing runs at well under half pace --
    ##     quick enough to read as settle rather than as second move.
  RESET_PACE* = 0.7  ## Set clock coming back gets beside going out.
    ##   Going out is what figure is of and coming back only undoes it, so
    ##     return runs quicker -- enough to read as reset rather than as
    ##     second turn, and not so quick that eye cannot follow it.
    ##   Judged by eye, not measured: it is smallest step that reads at
    ##     glance, and is meant to be tuned that way.
  ARRIVAL_HOLD* = 0.25  ## Hold beat on turn's landing before it follows.
    ##   Without it two stages run together as one long motion; with it
    ##     turn is seen to finish, and what happens next is plainly
    ##     frame and not dance.


func timed(paces: seq[float]): seq[float] =
  ## Turn how long each step takes into when each frame is due.
  var total = 0.0
  for pace in paces:
    total += pace
  var run = 0.0
  for pace in paces:
    run += pace
    result.add (if total > 0: run / total else: 0.0)


func cycle*(move: MoveApply, samples = 14): Walk =
  ## Sample move, come home, move back, come home -- returning to start.
  ##   Stages are ranked exactly as `turnWalk` ranks them, and for same
  ##     reasons (rule 26): move is what figure is of, coming home is
  ##     picture catching up with it, and second leg only undoes first,
  ##     so whole of it runs at `RESET_PACE`.
  ##   Cycle drawn on one flat clock reads as four moves of equal weight,
  ##     which is what this had before times were carried.
  for sign in [1.0, -1.0]:
    let
      is_first = result.poses.len == 0
      base = if is_first: rest() else: result.poses[^1]
      pace = if is_first: 1.0 else: RESET_PACE
    for i in 0..samples:
      result.poses.add move(base, sign * ease(i / samples))
      # Clock starts at first pose of all; first pose of second leg stands
      # on first leg's landing, so beat is held there as it is at every
      # other landing.
      result.times.add (
        if i > 0: pace / float(samples)
        elif is_first: 0.0
        else: ARRIVAL_HOLD)
    let landed = result.poses[^1]
    for i in 0..samples:
      # Nothing travels in second stage, so ring goes out with it.
      var home = canonicalise(landed, ease(i / samples))
      home.ring = none(Ring)
      result.poses.add home
      result.times.add (
        if i == 0: ARRIVAL_HOLD * pace
        else: pace * RE_FRAME_PACE / float(samples))
  result.times = timed(result.times)



#[ Ways Of Turning ]#

func turned*(base: Pose, who: Dancer, about: About, by: Degrees): Pose =
  ## Turn one dancer, on their own axis or round their partner.
  ##   Orbit **faces centre** (rule 32): whatever side of walker
  ##     faced their partner goes on facing them, so walker turns as far
  ##     as they travel.
  ##     Which is what lets half turn mean one thing however it is danced.
  ##       Walker who kept their own bearing would never turn relative to
  ##         their partner and so would wind pair not at all, and half
  ##         turn of orbit would not be half turn of anything -- which is
  ##         correction rule 32 makes to rule 20.
  ##     Keeping bearing is still move; it is orbit and
  ##       counter-turn danced together, and is named as compound turn it is
  ##       wherever it is still wanted.
  case about
  of About.Axis: spinAbout(base, who, by)
  of About.Orbit: orbit(base, who, by, is_locked = true)


func turnWalk*(
  base: Pose,
  who: Dancer,
  about: About,
  angle: Degrees,
  samples = 12,
  on = Anchor.Pair,
  steps = 1,
  has_return = true,
): Walk =
  ## Sample turn and its return, in stages dance has.
  ##   Stage one is turn itself, **with world held still**:
  ##     dancer turns where they are and picture does not follow them.
  ##   Stage two reorients picture, turning it until lead faces up
  ##     again (rule 18).  It is only there when there is something to
  ##     bring back -- turn that leaves framing as it found it is
  ##     drawn in one stage, and what counts as framing is `on`.
  ##   `steps` says how many such turns run one after another, each
  ##     setting off from where last landed.  One is single turn; four
  ##     quarters walk whole round, and six halves walk whole chain.
  ##     Landing between two of them is held for beat, as landing
  ##       between stages is: without it walk reads as one long slide
  ##       and its steps cannot be counted by eye.
  ##   `has_return` says whether same again in reverse follows, so going and
  ##     coming read from one figure.  Walk that closes on itself needs
  ##     no return and takes none: round of four quarters ends where it
  ##     began.
  ##   Stages do not share clock evenly.  Turn is what
  ##     figure is of; re-framing is picture catching up with it,
  ##     and is paced to read that way (rule 26).
  ##   Turn that leaves picture as it found it is still drawn: pair
  ##     can come back to same places and facings with its arms wound,
  ##     and wind is what drawing measures for itself (rule 28).
  ##     Only turn of nothing at all is skipped.

  func legs(from_pose: Pose, by: Degrees): Walk =
    ## Walk pose turned `by`: turn as room sees it, then picture re-framed.
    let landed = turned(from_pose, who, about, by)
    if by =~ 0'deg:
      return (@[from_pose], @[0.0])
    # Stage one: turn, as room sees it, over whole beat of clock.
    for i in 0..samples:
      result.poses.add turned(from_pose, who, about, ease(i / samples) * by)
      result.times.add (if i == 0: 0.0 else: 1.0 / float(samples))
    # Stage two: picture is re-framed until lead faces up and
    # anchor is back in middle.  Nothing travels in it, so orbit's
    # ring goes out with it.  It is skipped where it would draw nothing --
    # framed on lead, that is every turn but lead's own (rule 25).
    # Place compares at scale of pose, i.e. distance between dancers (Article IV.5).
    var settled_home = canonicalise(landed, on = on)
    settled_home.ring = none(Ring)
    var is_framed = true
    for who in Dancer:
      is_framed = is_framed and
          isNought(distance(settled_home.place[who], landed.place[who]), SEPARATION) and
          settled_home.facing[who] =~ landed.facing[who]
    if is_framed:
      result.poses[^1] = settled_home
      return
    # Beat on landing first: same pose twice, which is one still.
    result.poses.add result.poses[^1]
    result.times.add ARRIVAL_HOLD
    for i in 1..samples:
      var home = canonicalise(landed, ease(i / samples), on)
      home.ring = none(Ring)
      result.poses.add home
      result.times.add RE_FRAME_PACE / float(samples)

  # Two legs meet on one pose, so every join is beat like landing between
  # stages.  Coming back runs at `RESET_PACE` throughout: emphasis rule 26
  # takes off re-framing comes off whole return for same reason, since
  # return is not what figure is of either.
  var standing = base
  for (by, pace, is_return) in [(angle, 1.0, false), (-angle, RESET_PACE, true)]:
    if is_return and not has_return:
      break
    for step in 1..steps:
      let one = legs(standing, by)
      for i, pose in one.poses:
        result.poses.add pose
        result.times.add (
          if result.poses.len == 1: 0.0
          elif i == 0: ARRIVAL_HOLD
          else: one.times[i] * pace)
      standing = result.poses[^1]
  result.times = timed(result.times)


func moveLeadAxis(pose: Pose, scalar: float): Pose =
  ## Turn lead on own axis by `scalar` quarter turns.
  spinAbout(pose, Dancer.Lead, scalar * 90'deg)

func moveFollowOrbits(pose: Pose, scalar: float): Pose =
  ## Orbit follow round lead by `scalar` quarter turns.
  orbit(pose, Dancer.Follow, scalar * 90'deg, is_locked = true)

func moveLeadOrbits(pose: Pose, scalar: float): Pose =
  ## Orbit lead round follow by `scalar` quarter turns.
  orbit(pose, Dancer.Lead, scalar * 90'deg, is_locked = true)

func moveCouple(pose: Pose, scalar: float): Pose =
  ## Turn couple together by `scalar` quarter turns.
  couple(pose, scalar * 90'deg)

const MOVES*: array[4, tuple[name: string, apply: MoveApply]] = [
  ("lead axis", MoveApply(moveLeadAxis)),
  ("follow orbits the lead", moveFollowOrbits),
  ("the lead orbits the follow", moveLeadOrbits),
  ("both, round each other", moveCouple),
]  ## List every animated move, in order page and checks walk them.
