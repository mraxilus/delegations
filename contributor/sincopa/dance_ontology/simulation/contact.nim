## Test arms against bodies.
##
##   Every link of arm is capsule: segment with limb's radius round
##     it.  Body is its rig's cylinders.  Test between them is exact on
##     cylinder's side and on its caps -- segment is clipped to
##     part's height band widened by limb's radius, and nearest
##     clipped piece comes to axis is compared with part's radius --
##     and over-cautious by at most one centimetre right at cap's rim.
##   Against its own body arm is allowed to press: clearance asked is
##     part's radius alone, so link's axis may touch skin.
##     Shoulder joint itself sits only 8 mm outside torso,
##     which is less than limb's radius, so nothing else lets arm hang.
##     Cost: arm can sink half its thickness into its own chest.  Accepted
##       -- flesh gives about that much, and alternative refuses standing.
##   Body's shape -- its axes and each part's section and height band --
##     is worked out once and handed in.  Reader works it out once for each
##     arm that lies on its body, and tests that arm's forearm and hand
##     against torso and neck (`isPressingBody`).

{.experimental: "strictFuncs".}

import std/math

import ./[body, rig, vector]
from ../src/dance_ontology/measure import `*`, `+`, `-`, `<`, isNought, Metres


type
  Touch* = object  ## Define nearest link comes to body, and to which part.
    part*: Part
    gap*: Metres  ## Hold clearance; negative is through skin.

  PartShape* = object  ## Define one part's section and band, ready for test.
    half_breadth*: Metres  ## Hold half its breadth.
    flat*: float  ## Hold depth over breadth.
    bottom*, top*: Metres  ## Hold band, widened by limb's radius each way.

  BodyShape* = object  ## Define one body as contact test sees it.
    axes*: Axes
    parts*: array[Part, PartShape]


func toBodyShape*(rig: Rig, stance: Stance): BodyShape =
  ## Build body's shape at stance.
  result.axes = stance.toAxes
  for part in Part:
    result.parts[part] = PartShape(
      half_breadth: halfBreadth(rig, part),
      flat: rig.flat[part],
      bottom: bottom(rig, part) - rig.limb,
      top: rig.top[part] + rig.limb,
    )


func partGap*(axes: Axes; part_shape: PartShape; a, b: Vector): Metres =
  ## Measure clearance of link `a`-`b` from one part of body whose axes these
  ##   are, before any pad; infinite where link is not at its height.
  ##   Section is ellipse, so link is taken into body's own
  ##     terms and its depth scaled up until section is circle;
  ##     nearest approach is found there, and clearance read back along
  ##     radial line -- exact at front and at flank, and shade
  ##     approximate between.
  ##   Spelt out in scalars, and link wholly above or below band is answered
  ##     before it is taken into body's terms at all.  Reader runs it at most
  ##     four times for each arm that lies on its body (`isPressingBody`).
  if Metres(max(a.z, b.z)) < part_shape.bottom or Metres(min(a.z, b.z)) > part_shape.top:
    return Metres(Inf)
  let
    delta_a_x = a.x - axes.origin.x
    delta_a_y = a.y - axes.origin.y
    delta_b_x = b.x - axes.origin.x
    delta_b_y = b.y - axes.origin.y
    local_a: Vector = (delta_a_x * axes.right.x + delta_a_y * axes.right.y,
               (delta_a_x * axes.fore.x + delta_a_y * axes.fore.y) / part_shape.flat, a.z)
    local_b: Vector = (delta_b_x * axes.right.x + delta_b_y * axes.right.y,
               (delta_b_x * axes.fore.x + delta_b_y * axes.fore.y) / part_shape.flat, b.z)
    near = axisNear(local_a, local_b, float(part_shape.bottom), float(part_shape.top))
  if near.distance == Inf:
    return Metres(Inf)
  let k = if isNought(near.distance, SCALE_BODY): 1.0
          else: sqrt(
            near.near_x * near.near_x +
            part_shape.flat * part_shape.flat * near.near_y * near.near_y,
          ) / near.distance
  k * (Metres(near.distance) - part_shape.half_breadth)

func partGap*(rig: Rig; axes: Axes; part: Part; a, b: Vector): Metres =
  ## Measure same clearance, with part's shape worked out here.
  let shape = PartShape(
    half_breadth: halfBreadth(rig, part),
    flat: rig.flat[part],
    bottom: bottom(rig, part) - rig.limb,
    top: rig.top[part] + rig.limb,
  )
  partGap(axes, shape, a, b)


func bodyGap*(rig: Rig; shape: BodyShape; a, b: Vector; is_own: bool): Touch =
  ## Find least clearance of link `a`-`b` from one body's three parts.
  result = Touch(part: Part.Torso, gap: Metres(Inf))
  let pad = if is_own: Metres(0.0) else: rig.limb
  for part in Part:
    let clearance = partGap(shape.axes, shape.parts[part], a, b)
    if clearance < Metres(Inf):
      let gap = clearance - pad
      if gap < result.gap:
        result = Touch(part: part, gap: gap)

func bodyGap*(rig: Rig; stance: Stance; a, b: Vector; is_own: bool): Touch =
  ## Find same least clearance, from stance.
  bodyGap(rig, toBodyShape(rig, stance), a, b, is_own)


func isPressingBody*(rig: Rig, stance: Stance, pose: tuple[elbow, wrist, join: Vector]): bool =
  ## Decide whether forearm or hand lies on its own torso or neck.
  ##   Upper arm always hangs against flank, so it is not asked;
  ##     what says arm is wound rather than merely led there is part
  ##     of it past elbow.
  const near = Metres(0.01)
  let shape = toBodyShape(rig, stance)
  for (a, b) in [(pose.elbow, pose.wrist), (pose.wrist, pose.join)]:
    for part in [Part.Torso, Part.Neck]:
      if partGap(shape.axes, shape.parts[part], a, b) < near:
        return true
  false
