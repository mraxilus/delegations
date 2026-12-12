## Read one arm: four points it lies at, and what each joint reads off them.
##
##   Arm is three rigid links: upper arm, forearm and hand.  Its joints are
##       shoulder that swings and twists, elbow that bends, and wrist that bends any
##       way.  Forearm's own rotation is left free: it turns palm.  And
##       join, where hand meets partner's, is one point.
##   Given shoulder and join, pose has three freedoms.  Two are which way
##       hand points off wrist.  One is where elbow sits on
##       circle its two-link chain leaves it.  Everything else follows.
##   Arm is laid only for laws, so laying lives beside them (`tests/kinematics.nim`, Article IX.11).
##     Laying works from those three numbers and from its joints.
##   Joints are read back off pose, in body's own terms.  Left arm
##       is read in mirror, so that one set of ranges serves both.
##     Shoulder's twist is read swing-and-twist.  Arm at rest hangs
##         down with elbow bending forward.  At any other direction,
##         resting plane is carried there by least rotation.  Twist is
##         how far actual elbow plane is turned from it.  That reading is
##         continuous everywhere but vertical arm, which no hold reaches.
##     Cost: reading is convention, and anatomists have three.  Accepted.
##       This one has its one singularity where no dancer's arm goes.
##       Ranges cited for it are ordinary clinical ones.

{.experimental: "strictFuncs".}

import std/[math, options]

import ./[body, rig, vector]
from ../src/dance_ontology/measure import `'deg`, `<`, Radians, toRadians


type  #  Define arm as four points, and as its joints read.
  ArmPose* = object  ## Define four points of one arm, in world.
    shoulder*, elbow*, wrist*, join*: Vector
      ## Locate shoulder, elbow, wrist, and join: where hand meets partner's.

  Joints* = object  ## Define what each joint reads, in body's own terms.
    extend*, across*, elevation*: Radians  ## Hold upper arm's reading: behind, across, up.
    twist*, bend*, wrist*: Radians

  Swing* = object  ## Define joints read before twist, and what twist needs.
    joints*: Joints  ## Hold everything but `twist`, which is nought here.
    upper*, fore*: Vector  ## Hold unit directions: upper arm and forearm, in body's mirrored terms.

const  #  Hold arm's rest, and bend under which elbow reads straight.
  REST_DOWN = (0.0, 0.0, -1.0)  ## Hold direction of upper arm hanging: swing's rest.
                               ##   Reached by `tests/kinematics.nim`, through `{.all.}`, so arm
                               ##       laid from its joints rests as read here.
  REST_PLANE = (1.0, 0.0, 0.0)  ## Hold its elbow plane's normal at rest: bending
                               ##     forward, with arm read as right arm.
                               ##   Reached by `tests/kinematics.nim`, as `REST_DOWN` is.
  STRAIGHT = toRadians(5'deg)
    ## Bound bend below which elbow has no plane, so no twist is read off it.


func pointCarried*(rig: Rig, pose: ArmPose): Vector =
  ## Locate where hand is carried, which band is asked of.
  ##   It is `rig.carry` past wrist, on hand's own line from wrist through join.
  ##   Between join of palm grip and that of finger grip, since neither serves.  Asked of
  ##       fingertips, wrist and elbow passed under crown band at head's height.  Left to right
  ##       over crown stopped by swing at 0.40 to 0.42 of turn from 0.36 to 0.46 m.  From
  ##       0.48 m it turned free with follow's arm behind head, at end of its swing.  Left to
  ##       right at torso leapt 244 mm in one moment.  Asked at middle of palm, same-name
  ##       chain wound half turn held from no distance.  Measured 2026-10-08.
  pose.wrist + unit(pose.join - pose.wrist).get * rig.carry  # Link: hand holds past wrist.


func ownTerms*(axes: Axes, arm: Arm, point: Vector): Vector =
  ## Put world point in body's mirrored terms: right arm's, always.
  let body_point = toBody(axes, point)
  if arm == Arm.Left: mirrored(body_point) else: body_point


func swing*(axes: Axes, arm: Arm, pose: ArmPose): Swing =
  ## Read every joint but twist off pose, in body's own terms.
  ##   Twist is read apart, off elbow's plane that upper arm and forearm here give
  ##       (`twistShoulder`).
  let
    shoulder_point = ownTerms(axes, arm, pose.shoulder)
    elbow_point = ownTerms(axes, arm, pose.elbow)
    wrist_point = ownTerms(axes, arm, pose.wrist)
    join_point = ownTerms(axes, arm, pose.join)
    # Links, each of length rig gives it.
    upper_direction = unit(elbow_point - shoulder_point).get
    fore_direction = unit(wrist_point - elbow_point).get
    hand_direction = unit(join_point - wrist_point).get
  result.upper = upper_direction
  result.fore = fore_direction
  result.joints.extend = Radians(arcsin(clamp(-upper_direction.y, -1.0, 1.0)))
  result.joints.across = Radians(arcsin(clamp(-upper_direction.x, -1.0, 1.0)))
  result.joints.elevation = Radians(arcsin(clamp(upper_direction.z, -1.0, 1.0)))
  result.joints.bend = angleBetween(upper_direction, fore_direction)
  result.joints.wrist = angleBetween(fore_direction, hand_direction)


func twistShoulder*(arm_swing: Swing): Radians =
  ## Get shoulder's twist, read off elbow's plane.
  ##   Nought where elbow gives no plane: bent less than `STRAIGHT`, or folded back to one line.
  ##     Folded back is read where links' cross falls under `LENGTH_LEAST` (`vector.unit`).
  if arm_swing.joints.bend > STRAIGHT:
    let
      rest = carried(REST_PLANE, REST_DOWN, arm_swing.upper)
      plane = unit(cross(arm_swing.upper, arm_swing.fore))  # None where arm folds back.
    if plane.isSome: return signedAngle(rest, plane.get, arm_swing.upper)
  Radians(0.0)


func joints*(axes: Axes, arm: Arm, pose: ArmPose): Joints =
  ## Read every joint off pose, in body's own terms, body's
  ##     axes already worked out.
  let arm_swing = swing(axes, arm, pose)
  result = arm_swing.joints
  result.twist = twistShoulder(arm_swing)


func joints*(stance: Stance, arm: Arm, pose: ArmPose): Joints =
  ## Read every joint off pose, in body's own terms.
  joints(stance.toAxes, arm, pose)


func reading*(arm_joints: Joints, dof: Dof): Radians =
  ## Get one value of joints that range applies to.
  case dof
  of Dof.Extend: arm_joints.extend
  of Dof.Across: arm_joints.across
  of Dof.Twist: arm_joints.twist
  of Dof.Bend: arm_joints.bend
  of Dof.Wrist: arm_joints.wrist


func margins*(rig: Rig, arm_joints: Joints): array[Dof, float] =
  ## Measure each freedom's distance inside its range, in its ease.
  for dof in Dof:
    result[dof] = margin(rig.range[dof], reading(arm_joints, dof))
