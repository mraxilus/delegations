## Lay arm for laws: from shoulder, join and three numbers, or forward from its joints.
##
##   Given shoulder and join, pose has three freedoms: which way hand points off wrist (two), and
##     where elbow sits on circle its two-link chain leaves it (one).  So `posed` lays arm from
##     three numbers, and every pose it lays has its lengths right by construction.
##   Forward kinematics (`placed`): what `limb.joints` reads must be what was set here.
##   Laws of reader (`test_read`), of arm (`suites/test_limb`) and of shoulder's edge
##     (`suites/test_shoulder`) lay arms through it, and library lays none, so it sits beside
##     those laws (Article IX.11), in module of its own that neither runs suite nor is one.
##   Rest of arm is reader's own (`limb.REST_DOWN`, `limb.REST_PLANE`), reached through
##     `{.all.}`: twist set here is twist read there only on one convention, so it is written once.

{.experimental: "strictFuncs".}

import std/[math, options]

import ../simulation/[body, limb, rig, vector]
from ../simulation/limb {.all.} import REST_DOWN, REST_PLANE
from ../src/dance_ontology/measure import `*`, `+`, `-`, `/`, cos, isNought, Metres, Radians, sin


type  #  Define what laying arm out to join finds.
  Chain* = object  ## Define what laying out arm to join found.
    pose*: ArmPose
    stretch*: Metres  ## Measure shoulder to wrist: over `upper + fore` is out of reach.

  Circle* = object  ## Define circle elbow can sit on for one join and hand.
    ##   Everything `posed` works out that does not depend on swivel; `posed`
    ##     alone builds it, once for each arm it lays.
    shoulder*, wrist*: Vector  ## Locate shoulder and wrist.
    stretch*: Metres  ## Measure shoulder to wrist.
    axis*: Option[Vector]  ## Hold unit direction, shoulder towards wrist; none where two meet.
    along*, radius*: Metres  ## Hold circle's centre along `axis`, and its radius.
    down*, side*: Vector  ## Hold its basis: lowest point's direction, and across.


func shoulderLocal(rig: Rig): Vector = (float(rig.shoulder_out), 0.0, float(rig.shoulder_up))
  ## Locate shoulder in body's mirrored terms: always right arm here.


func initCircle*(
  rig: Rig; shoulder_point, join_point, hand_direction: Vector; depth: Metres
): Circle =
  ## Find elbow's circle for arm from shoulder `shoulder_point` to join `join_point` with
  ##   hand pointing along unit `hand_direction`, holding `depth` past wrist.
  result.shoulder = shoulder_point
  result.wrist = join_point - hand_direction * depth
  let d = distance(result.wrist, shoulder_point)
  result.stretch = Metres(d)
  if isNought(d, SCALE_BODY):
    return
  let axis = (result.wrist - shoulder_point) * (1.0 / d)
  result.axis = some(axis)
  let (upper, fore) = (float(rig.upper), float(rig.fore))  # Plain: law of cosines squares each.
  result.along = Metres(clamp((upper * upper - fore * fore + d * d) / (2.0 * d), -upper, upper))
  result.radius = Metres(sqrt(max(0.0, upper * upper - float(result.along) * float(result.along))))
  var down = REST_DOWN - axis * dot(REST_DOWN, axis)
  if norm(down) < SINE_PARALLEL:
    down = perpendicular(axis)
  else:
    down = unit(down).get  # Guarded: reaches `SINE_PARALLEL`.
  result.down = down
  result.side = cross(axis, down)

func posedOn(
  rig: Rig; circle: Circle; join_point: Vector; cosine_swivel, sine_swivel: float
): Chain =
  ## Lay arm with its elbow on circle at swivel whose cosine and
  ##   sine these are.
  result.stretch = circle.stretch
  if circle.axis.isNone:
    result.pose = ArmPose(
      shoulder: circle.shoulder,
      elbow: circle.shoulder + (0.0, 0.0, -float(rig.upper)),
      wrist: circle.wrist,
      join: join_point,
    )
    return
  let elbow_point = circle.shoulder + circle.axis.get * circle.along +
      circle.down * (cosine_swivel * circle.radius) + circle.side * (sine_swivel * circle.radius)
  result.pose = ArmPose(
    shoulder: circle.shoulder,
    elbow: elbow_point,
    wrist: circle.wrist,
    join: join_point,
  )

func posed*(
  rig: Rig; shoulder_point, join_point, hand_direction: Vector; depth: Metres; swivel: Radians
): Chain =
  ## Lay arm from shoulder `shoulder_point` to join `join_point` with hand pointing along
  ##   unit `hand_direction`, holding `depth` past wrist, and elbow at `swivel` round its
  ##   circle, nought being lowest elbow can hang.
  ##   Out of reach is not refused here: elbow goes as far as it can and
  ##     forearm is left too long, which `stretch` shows.  Laws hold lengths only within reach.
  posedOn(
    rig,
    initCircle(rig, shoulder_point, join_point, hand_direction, depth),
    join_point,
    cos(swivel),
    sin(swivel),
  )


func placed*(
  rig: Rig; stance: Stance; arm: Arm; upper_direction: Vector; twist, bend, wrist, roll: Radians
): ArmPose =
  ## Build arm from its joints: upper arm along unit `upper_direction` in
  ##   body's mirrored terms, twisted, bent at elbow, hand off
  ##   forearm by `wrist` in direction `roll` turns it to.
  ##   Hand holds palm to palm (`gripAtPalm`).
  let
    plane = spun(carried(REST_PLANE, REST_DOWN, upper_direction), upper_direction, twist)
    fore_direction = upper_direction * cos(bend) + cross(plane, upper_direction) * sin(bend)
    tip_direction = spun(plane, fore_direction, roll)
    hand_direction = fore_direction * cos(wrist) + tip_direction * sin(wrist)
    shoulder_point = shoulderLocal(rig)
    elbow_point = shoulder_point + upper_direction * rig.upper
    wrist_point = elbow_point + fore_direction * rig.fore
    join_point = wrist_point + hand_direction * gripAtPalm(rig)
    axes = stance.toAxes
  if arm == Arm.Left:
    ArmPose(
      shoulder: toWorld(axes, mirrored(shoulder_point)),
      elbow: toWorld(axes, mirrored(elbow_point)),
      wrist: toWorld(axes, mirrored(wrist_point)),
      join: toWorld(axes, mirrored(join_point)),
    )
  else:
    ArmPose(
      shoulder: toWorld(axes, shoulder_point),
      elbow: toWorld(axes, elbow_point),
      wrist: toWorld(axes, wrist_point),
      join: toWorld(axes, join_point),
    )
