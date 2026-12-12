## Put two dancers in rigid body engine, and find what turning one of them does to their arms.
##
##   Arms are bodies with mass, on joints with ends, and turn is motion.  So arms slide along
##       one another as couple's do (`simulation/engine` says why engine).
##   Engine stands Y up and project stands Z up.  `simulation/engine` holds no translation on
##       purpose, so this module is that one place.  `asEngine` and `asWorld` are only
##       two doors between them, and both are rotations, never swaps of two axes.  Swap
##       mirrors world, and mirrored swan is other-handed swan.
##     Angle crosses same two doors, so no plain float of engine reaches slot of angle.
##       Engine's side holds radians of single precision, and project's side holds `Radians`.
##     Length crosses at `asEngine` and `asWorldLength`, so none reaches slot of length either.
##       Engine's side holds metres of single precision, and project's side holds `Metres`.
##       Point in link's own frame crosses as plain coordinates, as each `Vector` stays plain.
##   Joint axes are engine's own convention, read off its source rather than guessed.
##     Spherical joint twists about frame B's local z and cones about frame A's local
##         z.  Revolute joint hinges about frame A's local z.  So every link is built with
##         its own length along its local z.  That puts humeral rotation onto shoulder's
##         twist by construction.
##   What each joint may do comes from `simulation/rig`, which is tape and clinical tables.
##     It comes also from `simulation/shoulder`, which is two studies.  Engine holds elbow's
##         hinge and wrist's cone exactly.  Shoulder's swing it cannot.  Rig gives extension and
##         adduction as two ranges of their own.  Shoulder's edge bounds upper arm's direction on
##         each meridian round its pole.  On most it lies past ninety degrees.  Engine offers one
##         cone about rest, of ninety at most.  Cone is left off rather than invented.  Swing is
##         read back off pose, and held by torque (`holdSwing`).  It is judged against rig and
##         edge, held arm and free (`stoppedBy`, `stoppedFree`).
##   Over crown, where arms are clear of both bodies, twist and edge are left to run out.
##     Edge refuses arm straight up by 5.2 degrees, so arm over crown leans fore or out.
##   Twist's ends are stated for right arm, in negative and out positive.  Left arm is
##       same joint seen in mirror.  Its frame is not mirrored, since that would turn its
##       elbow backwards.  Its two ends are swapped instead.
##   Torso's section is stadium rather than ellipse.  Engine collides capsules.  Two
##       of them side by side give stadium of same tape round at same flatness.  Neck and
##       head fall out of same formula, flatness of one leaving one capsule.

{.experimental: "strictFuncs".}

import std/[locks, math, options, typetraits]

import ./[body, hold, limb, rig, vector]
from ../src/dance_ontology/measure import `'deg`, `'turnsSimulation`, `*`, `+`, `-`, `/`, `<`, `<=`,
  `mod`, abs, cos, isNought, max, Metres, min, Radians, sin, toRadians, toTurnsSimulation,
  TurnsSimulation
from ./engine import nil
from ./shoulder import AXES_MEAN, edge, edgeMen, GIVE_EDGE, outside, SPAN_ADULTS, toPolar

# Mutable: lock is state by nature.  Global, because every couple on every thread shares
#     engine's one table of worlds.
var LOCK_WORLDS: Lock
  ## Guard world table: engine keeps its worlds in one table.
  ##   It makes and destroys them without locking.
  ##   So two threads building couples at once took one slot for two worlds.
  ##   They died of illegal instruction inside engine.
  ##   Stepping is each world's own and needs no lock.
initLock(LOCK_WORLDS)


const  #  Set engine's step, mass and contact, and bounds judge reads ends and bodies by.
  HERTZ* = 240.0  ## Set steps per second.
                      ##   Arm is short and stiff; slower step lets tie stretch before solver
                      ##       catches it.
  SUBSTEPS* = cint(8)  ## Count engine's own inner steps, where joint limits are met.
  DENSITY = 1000.0  ## Set density: flesh is about water, so links weigh what arms weigh.
  DAMPING = 4.0  ## Set linear and angular damping: arms settle, never ring.
                      ##   Expected not to bound leaps between moments.
                      ##     Largest leap at seven times this is unmeasured on current rig.
  PARTED* = Metres(0.02)  ## Mark hands this far apart as no longer joined.
  AT_END* = Radians(0.02)  ## Mark joint within this of its end as at its end.
  GIVE* = 0.1  ## Set how far past its end joint may sit and still hold, in that
                      ##     end's ease.  It is under three degrees at joint, which is less than
                      ##     flesh gives.
                      ##   Without it arm cannot rest against its limit and slide along it, which is
                      ##       what arm does.  Hold reads blocked at very moment limit is first
                      ##       touched.  Torque that should push arm back never gets one step to
                      ##       act in.
  CONTACT = 0.125 * HERTZ * float(SUBSTEPS)  ## Set hertz overlap is pushed apart at:
                      ##     engine's own cap, eighth of its substep rate.
                      ##   Its default of thirty is softer than simulation's own forces.  So arms
                      ##       are expected to be crushed through bodies with hands still joined.
                      ##   Architect: arms "get crushed and phase through".
                      ##   At this, arm sinks past `THROUGH` in no moment of two walks that law
                      ##       reads (`test_rigid.nim`).
                      ##     Depth at thirty, 120 and 480 is unmeasured on current rig.
  FRICTION = 0.2  ## Set Coulomb friction where arm meets body.
                      ##   Engine's default of 0.6 is rubber on road; cloth on cloth is nearer
                      ##       this.
                      ##   At 0.6, arm lying over head is expected to be dragged round with
                      ##       dancer turning under.  It is expected to wind follow's shoulder
                      ##       to its end.
                      ##     Where cross-name crown hold stops, at 0.6, nought and this, is
                      ##         unmeasured on current rig.
  THROUGH* = Metres(0.01)
    ## Mark overlap this deep as arm through body: twice engine's slop.
    ##   Holding contact is never seen that deep.
  TIE = 30.0  ## Set hertz joined hands hold at: half engine's default.  It is
                      ##     softest thing in couple after shoulder girdle.  So
                      ##     hold forced past what arms can do gives at hands, in
                      ##     life as here.  Parting is what says which joint was
                      ##     at its end.
                      ##   Held as stiffly as joints, joints are expected to tear before hands
                      ##       part.
                      ##     How far past its end forced whole turn carries each joint is
                      ##         unmeasured on current rig.  That is so at sixty and at this.
  HOLD = 0.25 * HERTZ * float(SUBSTEPS)  ## Set hertz every joint but tie holds at: engine's
                      ##     own cap, quarter of its substep rate.  It is above contact's,
                      ##     so what gives first is contact and not joint.
                      ##   Softer, arm pressing own chest is expected to carry chest off hips'
                      ##       axis.  Softer, joints are expected to tear instead under stiff
                      ##       contact.  They would carry elbow past straight, wrist past its
                      ##       cone, twist past its end.
                      ##     How far, at its default of sixty and at this, is unmeasured on
                      ##         current rig.
  SETTLE* = 3000  ## Count steps given to first pose before anything is read off it.
                      ##   Expected to leave twist still at rest.
                      ##     Whether twist still moves at 1000 is unmeasured on current rig.
  CLEAR* = Metres(0.10)  ## Hold least clear air between two torsos.
  SPREAD_STANDING* = Metres(1.0)
    ## Set how far out from clear air couple may stand: what walk searches, and plan bounds.
  EASE* = 1.0  ## Set hertz of spring holding each joint toward its rest.
  EASE_DAMPING* = 1.0  ## Set its damping.  Soft: it biases pose, never drives it.
  HANG_HERTZ* = 5.0  ## Set hertz of shoulder's spring on arm hanging free.  It stands
                      ##     in for weight that holds hanging arm plumb.  Five kilograms
                      ##     of arm at third of metre is seventeen newton metres per
                      ##     radian.
                      ##   Softer, flank's friction is expected to drag follow's arms behind
                      ##       follow's slow half turn.  It would drag them further than settle
                      ##       brings them back.
                      ##     Lag at one, two, three and five hertz is unmeasured on current rig.
                      ##   Assumed.
  WRIST_EASE* = 5.0  ## Set hertz of wrist's spring.
                      ##   Hand weighs four hundred grams.  So at one hertz its spring is three
                      ##       hundredths of newton metre per radian.  Wrist joined at rest meets
                      ##       nothing before its cone.
                      ##   Passive wrist stiffness is about one newton metre per radian, which on
                      ##       that hand is five hertz.
                      ##   At rest of hold that law reads, every joint has room either way
                      ##       (`test_rigid.nim`).
                      ##     Wrists' rest at one hertz and at this is unmeasured on current rig.

type  #  Define couple as engine builds it: links, capsules, freedoms and dancers.
  Limb* {.pure.} = enum  ## Define three links of one arm, shoulder outward.
    Upper, Fore, Palm

  ArmRig = object  ## Define one arm's bodies and its three joints, and what it hangs from.
    ##   Reached by `test_rigid.partedAt` through `privateAccess`, to read how far joints part.
    collar: engine.BodyId  ## Hold collarbone: hinged to chest at breastbone about trunk's up.
    girdle: engine.BodyId  ## Hold shoulder girdle: hinged to collarbone about trunk's fore.
                       ##   So shoulder joint rolls fore and aft and shrugs up, as
                       ##       scapula on its collarbone does.
    link: array[Limb, engine.BodyId]
    swing: array[Collar, engine.JointId]  ## Hold collarbone's two hinges, `Collar`'s order.
    shoulder, elbow, wrist: engine.JointId

  Figure = object  ## Define one dancer: trunk that is turned, and two arms that follow.
    ##   Reached by `test_rigid.partedAt` through `privateAccess`, on way to arm's joints.
    trunk: engine.BodyId  ## Hold hips: kinematic, turned by simulation, never pushed.
    chest: engine.BodyId  ## Hold what shoulders hang from: dynamic, yaws on hips.
    waist: engine.JointId  ## Hold hinge between them, about trunk's up.
    arm: array[Arm, ArmRig]

  Mark* {.pure.} = enum  ## Define what part of whom one capsule is.
    Trunk, Upper, Fore, Palm,
    Girdle,  ## Mark shoulder: from neck's side out to shoulder joint, on body that gives.
    Face  ## Mark sphere ahead of head (`faceCapsule`), which every arm keeps off.

  PartArm* {.pure.} = enum
    ## Define each capsule of one arm, shoulder outward: what planner keeps clear (`plan`).
    ##   Hand is three capsules side by side across its knuckles (`handCapsules`), thumb's first.
    ##     Thumb's lies at link's negative y on either arm, in every pose (`plan.placeArm`).
    Girdle,  ## Mark shoulder: from neck's side out to shoulder joint.
    Upper, Fore,
    HandThumb,  ## Mark hand's capsule on thumb's side.
    HandMiddle,  ## Mark hand's middle capsule: its own line, wrist to fingertip.
    HandLittle  ## Mark hand's capsule on little finger's side.

  PartHand* = range[PartArm.HandThumb..PartArm.HandLittle]  ## Define hand's three capsules.

  FreedomArm* {.pure.} = enum
    ## Define each freedom plan turns one arm by, shoulder outward, in plan's order (`indexArm`).
    ##   Shoulder and wrist are each one turn vector: axis scaled by angle (`turnAbout`).
    CollarFore,  ## Mark collarbone's swing forward (`Collar.Fore`).
    CollarUp,  ## Mark collarbone's swing up (`Collar.Up`).
    ShoulderX, ShoulderY, ShoulderZ,
    Elbow,  ## Mark elbow's bend.
    WristX, WristY, WristZ

  Shape* = object  ## Define one capsule engine collides, as engine was given it.
    id*: engine.ShapeId
    body*: engine.BodyId
    who*: Body  ## Name whose it is.
    arm*: Arm  ## Name which arm, where `mark` is not `Trunk`.
    mark*: Mark
    part*: Option[PartHand]  ## Name which capsule of hand, where `mark` is `Palm`; none elsewhere.
    a*, z*: engine.Vector  ## Locate its segment's two ends, in that body's own terms.
    radius*: Metres  ## Measure radius round segment.

  Couple* = object  ## Define both dancers, their world, and connections between their hands.
    ##   Private fields are reached by `test_rigid.nim` through `privateAccess`.  `partedAt`
    ##       reaches them for joints, and one law for flag only `build` sets.
    world: engine.WorldId
    rig*: Rig
    stance*: array[Body, Stance]
    band*: Band
    links*: seq[Link]
    turning*: Body  ## Name whose head hands are carried over, at crown.
    is_away: bool
      ## Tell whether couple rest Face-to-back, as `build` was asked.
      ##   So how far they have wound is read from that rest (`twistRest`).
    rest_tip: seq[array[2, Metres]]
      ## Locate where each joined hand settled at rest, per connection and end, from which it rises.
    who: array[Body, Figure]
    ties: seq[engine.JointId]
    depth*: array[Body, array[Arm, Metres]]  ## Measure how far past each wrist its join sits.
    is_steered*: bool  ## Tell whether joints are sprung to plan; carry's lift and draw left off.
    shapes*: seq[Shape]  ## List every capsule above, kept as it was handed to engine.
      ##   Recorded rather than worked out again.  So anything drawing couple draws
      ##       what is being simulated, and cannot quietly disagree with it.

  Overlap* = tuple[depth: Metres, met: Stop, whose: Option[Hand]]
    ## Define deepest any link of any arm sits in anything, what it met, and whose arm it is:
    ##     nought, `Stop.None` and none where no link touches anything (`deepest`).

  Pose* = object  ## Define where one connection's two arms lie, and what their joints read.
    arms*: array[2, ArmPose]
    twist*, bend*, wrist*: array[2, Radians]  ## Hold each arm's three joints.
    apart*: Metres  ## Measure how far engine has pulled two hands apart.

  Strain* = object  ## Define where couple's pose is nearest some end.
                        ##   It reads every arm, both waists and every shoulder girdle.
    most*: float  ## Hold most strain: nought outside every ease, one at some end, more past it.
    at*: Option[tuple[who: Body, joint: Joint]]
      ## Name joint it sits at, and whose; none where every joint sits in its ease.

  KindJoint* {.pure.} = enum
    ## Define which of body's three sets of ranges joint is in.
    ##   Before `Joint`, since Nim needs whole type of variant's discriminator.
    Freedom,  ## Mark freedom of arm with ends (`rig.Dof`).
    Girdle,  ## Mark swing of shoulder girdle on its collarbone (`rig.Collar`).
    Waist  ## Mark waist, which turns shoulders on hips, and is no arm's.

  Joint* = object
    ## Define one joint strain is read at, by its freedom that has ends.
    ##   Each kind that is arm's holds its arm, so waist holds none and no arm's joint lacks one.
    case kind*: KindJoint
    of KindJoint.Freedom: freedom*: tuple[arm: Arm, dof: Dof]
    of KindJoint.Girdle: girdle*: tuple[arm: Arm, collar: Collar]
    of KindJoint.Waist: discard



#[ Engine Doors ]#

func asEngine(vector: Vector): engine.Vector = engine.initVector(vector.x, vector.z, -vector.y)
  ## Turn project's Z up into engine's Y up.  Rotation, so handedness survives.

func asWorld(vector: engine.Vector): Vector = (float(vector.x), -float(vector.z), float(vector.y))
  ## Turn engine's Y up back into project's Z up.


func asWorld(position: engine.Position): Vector =
  ## Read engine's place in project's terms.
  let (x, y, z) = engine.at(position)
  (x, -z, y)

func asPlace(point: Vector): engine.Position = engine.Position(x: point.x, y: point.z, z: -point.y)
  ## Write project's point as engine's place.

func asEngine(angle: Radians): cfloat = cfloat(float(angle))
  ## Write angle as engine takes it: radians, in single precision.

func asWorld(angle: cfloat): Radians = Radians(float(angle))
  ## Read angle engine gives, in radians, as project's.

func asEngine(length: Metres): cfloat = cfloat(float(length))
  ## Write length as engine takes it: metres, in single precision.

func asWorldLength(length: cfloat): Metres = Metres(float(length))
  ## Read length engine gives, in metres, as project's.
  ##   Named apart from `asWorld` of angle, since Nim tells overloads by argument, not by result.



#[ Engine Turns ]#

func toQuaternion[V: engine.Vector | Vector](x_axis, y_axis, z_axis: V): engine.Quaternion =
  ## Build turn whose frame these three units are, given in parent's terms.
  ##   Reckoned in precision of units: engine's single, or double of planner's matrix.  Engine
  ##       is aimed at that matrix's turns (`toQuaternion` of `Matrix`).
  let
    (xx, xy, xz) = (x_axis.x, x_axis.y, x_axis.z)
    (yx, yy, yz) = (y_axis.x, y_axis.y, y_axis.z)
    (zx, zy, zz) = (z_axis.x, z_axis.y, z_axis.z)
    trace = xx + yy + zz
  if trace > 0.0:
    let s = sqrt(trace + 1.0) * 2.0
    engine.Quaternion(
      vector: engine.initVector((yz - zy) / s, (zx - xz) / s, (xy - yx) / s),
      scalar: cfloat(0.25 * s),
    )
  elif xx > yy and xx > zz:
    let s = sqrt(1.0 + xx - yy - zz) * 2.0
    engine.Quaternion(
      vector: engine.initVector(0.25 * s, (yx + xy) / s, (zx + xz) / s),
      scalar: cfloat((yz - zy) / s),
    )
  elif yy > zz:
    let s = sqrt(1.0 + yy - xx - zz) * 2.0
    engine.Quaternion(
      vector: engine.initVector((yx + xy) / s, 0.25 * s, (zy + yz) / s),
      scalar: cfloat((zx - xz) / s),
    )
  else:
    let s = sqrt(1.0 + zz - xx - yy) * 2.0
    engine.Quaternion(
      vector: engine.initVector((zx + xz) / s, (zy + yz) / s, 0.25 * s),
      scalar: cfloat((xy - yx) / s),
    )


func quaternionProduct(a, b: engine.Quaternion): engine.Quaternion =
  ## Compose one turn after another: `a` carrying `b`.
  engine.Quaternion(
    vector: engine.initVector(
      a.scalar * b.vector.x + a.vector.x * b.scalar +
      a.vector.y * b.vector.z - a.vector.z * b.vector.y,
      a.scalar * b.vector.y - a.vector.x * b.vector.z +
      a.vector.y * b.scalar + a.vector.z * b.vector.x,
      a.scalar * b.vector.z + a.vector.x * b.vector.y -
      a.vector.y * b.vector.x + a.vector.z * b.scalar,
    ),
    scalar: cfloat(
      a.scalar * b.scalar - a.vector.x * b.vector.x -
      a.vector.y * b.vector.y - a.vector.z * b.vector.z,
    ),
  )



#[ Couple Construction ]#

func stadium(rig: Rig, part: Part): tuple[radius, spread: Metres] =
  ## Measure radius of section's round ends, and how far apart their two centres sit.
  ##   Tape gives round and flatness; stadium of that round at that flatness is
  ##       two capsules side by side.  Flatness of one gives spread of nought, so
  ##       neck and head come out of same line as one capsule each.
  let
    flatness = rig.flat[part]
    wide = rig.round[part] / (2.0 * PI * flatness + 4.0 * (1.0 - flatness))
  (flatness * wide, 2.0 * (wide - flatness * wide))


func trunkCapsules*(rig: Rig): seq[Capsule] =
  ## List every capsule of one trunk in body's own terms: x right, y fore, z up.
  ##   One list, handed to engine and to anything reading engine's world.  So
  ##       what is collided and what is measured are one shape.  Reader's own
  ##       `contact` draws parts as cylinders with flat ends.  Over torso's
  ##       dome of 125 mm, that reads arm inside body where engine has it clear.
  for part in Part:
    let
      (capsule_radius, spread) = stadium(rig, part)
      lower = bottom(rig, part) + capsule_radius
      upper = rig.top[part] - capsule_radius
      middle = (lower + upper) / 2.0
    for side in [-0.5, 0.5]:
      result.add ((float(side * spread), 0.0, float(if upper > lower: lower else: middle)),
                  (float(side * spread), 0.0, float(if upper > lower: upper else: middle)),
                  capsule_radius)
      if float(spread) == 0.0:  # Exact: flatness of one gives spread of nought, and one capsule.
        break


func handCapsules*(rig: Rig, long: Metres): array[PartHand, Capsule] =
  ## Lay hand's three capsules in its link's own terms, reaching `long` past wrist (`handLong`):
  ##     z from wrist along fingers, y across knuckles, palm facing along x.
  ##   Hand's section is stadium as thick as hand (`rig.handThick`).  Three capsules side by
  ##       side across its breadth hold that within 8.2 mm.  One capsule as thick as hand is
  ##       third as broad.  Ball as broad as hand is near three times as thick.
  let
    radius = handThick(rig) / 2.0
    spread = rig.hand_broad / 2.0 - radius
    offsets: array[PartHand, Metres] = [-spread, Metres(0.0), spread]
  for part, offset in offsets:
    result[part] = ((0.0, float(offset), float(radius)), (0.0, float(offset), float(long - radius)),
                    radius)


func relaxedCapsules*(rig: Rig, side: float): array[PartHand, Capsule] =
  ## Lay free hand's three capsules in its link's own terms, as `handCapsules` lays them, curled.
  ##   Each runs from wrist to fingertip, `rig.relaxed` away, and `rig.curled` off hand's line
  ##       toward palm.
  ##   Palm faces link's negative x for right arm (`side` one), and its x for left (`tieFrame`).
  ##   Free hand hangs relaxed, half curled, as hand at rest does (Architect, 2026-10-04).
  let
    radius = handThick(rig) / 2.0
    spread = rig.hand_broad / 2.0 - radius
    toward: Vector = (-side * sin(rig.curled), 0.0, cos(rig.curled))
    offsets: array[PartHand, Metres] = [-spread, Metres(0.0), spread]
  for part, offset in offsets:
    let across: Vector = (0.0, float(offset), 0.0)
    result[part] = (across + toward * radius, across + toward * (rig.relaxed - radius), radius)


const  #  Set size of face's sphere, and place it on head.
  FACE_RADIUS* = Metres(0.06)  ## Hold radius of face's sphere: half face's length, brow to chin.
  FACE_FORE* = Metres(0.06)  ## Hold distance face's sphere sits ahead of head's axis.
  FACE_DOWN* = Metres(0.04)
    ## Hold distance face's sphere sits under head's centre, midway brow to chin.
    ##   Sphere covers face alone (Architect, 2026-10-04).  Its front reaches 12 cm ahead of head's
    ##       axis.  Nose sits there by ANSUR II head length 0.20 / 0.19 m.  It is 12 cm across.
    ##   Head itself is its own capsule, so arm clear of both is clear of face.
    ##   Estimate and not tape.


func faceCapsule*(trunk: openArray[Capsule]): Capsule =
  ## Build face as one sphere ahead of head, last of `trunk`, in body's own terms: x right, y fore,
  ##     z up.
  let
    head = trunk[^1]
    centre = (head.a + head.z) * 0.5 + (0.0, float(FACE_FORE), -float(FACE_DOWN))
  (centre, centre, FACE_RADIUS)

func faceCapsule*(rig: Rig): Capsule = faceCapsule(trunkCapsules(rig))
  ## Build face as one sphere ahead of head of rig's trunk (`trunkCapsules`).


const  #  Set how arm hangs, and how girdle, collarbone and waist are sprung.
  HANG_BEND = toRadians(10'deg)
    ## Set bend of elbow hanging free at side: relaxed arm hangs near straight.
    ##   Assumed.
  GIRDLE_RADIUS* = Metres(0.06)
    ## Set radius of shoulder's capsule, neck's side to shoulder joint: deltoid and trapezius.
    ##   Estimate and not tape.
    ##   Architect's to measure.
  COLLAR_HERTZ = 4.5  ## Set hertz of spring holding each collarbone hinge where tape
                   ##     puts shoulder.
                   ##   Engine sizes hinge's spring from inertias of two bodies it joins.  So this
                   ##       is about seven newton metres per radian fore and aft, and four up and
                   ##       down.
                   ##   `MUSCLE`, what one arm pulls with, put on shoulder
                   ##       twelve centimetres out, is about 4.8 newton metres.  It
                   ##       carries shoulder into its ease, where `COLLAR_LEAN` holds
                   ##       it near 19 degrees fore and 33 up.
                   ##   Those figures are computed from capsules, and not measured.
                   ##   Hinges, since roll of shoulder turns glenoid too, which arm raised overhead
                   ##       twists by.  `PROVENANCE.md`, Joints that give, rejects spring and rope.
                   ##   Assumed.
  COLLAR_LEAN = 40.0  ## Set newton metres per radian collarbone is turned back once
                   ##     into its ease: seven at ease's end.
                   ##   Assumed.
  COLLAR_RADIUS = Metres(0.06)
    ## Set radius of collarbone's own capsule, which meets nothing: girdle's own.
    ##   So collarbone weighs what girdle does, 2.35 kg.
    ##   At one centimetre, fiftieth of that, both girdles are expected to stay on their hinges.
    ##     But each shoulder of free couple at rest is expected to rise further than at this.
    ##     How far, at one centimetre and at this, is unmeasured on current rig.
    ##   Architect: bodies are too rigid, arms get dislocated because of it.  Girdle on collarbone
    ##       is what lets shoulder joint give (`PROVENANCE.md`, Joints that give).
  WAIST_LEAN = 60.0  ## Set newton metres per radian chest is turned back toward
    ##     square once yawed into waist's ease.  It is fifteen at ease's end.  That is about what
    ##     trunk's passive stiffness gives near end of thoracic rotation.
    ##   Assumed.
    ##   Waist's range is rig's (`Rig.waist`).
    ##   Shoulders lag or lead hips by it, sprung to neutral.
    ##   Without waist, stop leaves several joints at their ends at once.  That is arm reaching
    ##       where rigid trunk cannot help it.
    ##   Dancer winding chain turns shoulders ahead of or behind hips, and this is that.
    ##   Where each hold stops with waist is report's (`simulation/verdicts.md`).
    ##     Where each stops without it is unmeasured on current rig.

const  #  Mark each group of capsules engine's filters tell apart.
  TRUNK_BIT = 1'u64  ## Mark torso, neck and head.
  ARM_BIT: array[Body, uint64] = [2'u64, 4'u64]  ## Mark lead's arms, follow's arms.
  FACE_BIT = 8'u64
    ## Mark faces, which meet arms and partner's girdles alone, since own girdles share their group.
    ##   Trunks keep heads apart: chest to chest, two faces of couple stand 9.5 mm apart.
    ##     That is computed from tape (`stadium`, `faceCapsule`), so no face meets another.
  EVERY = high(uint64)  ## Meet everything.


func ownGroup(who: Body): cint =
  ## Give group one dancer's trunk and shoulder girdles share, so they never meet:
  ##     girdle lies through neck and torso by construction.  Hung on its
  ##     collarbone rather than welded to chest, it is no longer one joint from it.
  ##   Engine skips pairs in one negative group.  Arms keep groups of their own.
  ##     So arm still meets its own trunk, and other dancer's girdle meets both.
  -cint(100 + ord(who))


func isHeld(couple: Couple, who: Body, arm: Arm): bool =
  ## Decide whether this arm's hand is joined to any other.
  for link in couple.links:
    for hand in link.ends:
      if hand == (who, arm): return true
  false


proc capsule(
  couple: var Couple;
  body: engine.BodyId;
  who: Body;
  arm: Arm;
  mark: Mark;
  a, z: engine.Vector;
  capsule_radius: Metres;
  density: float;
  group: cint;
  part = none(PartHand);
) =
  ## Hang one capsule on body, with its own group so arm's own links pass.
  ##   Kept on couple as well as handed to engine.  Page draws this list, so shape
  ##       drawn and shape collided are one thing said once.
  var
    capsule = engine.Capsule(center1: a, center2: z, radius: asEngine(capsule_radius))
    shape_definition = engine.defaultShape()
  shape_definition.density = cfloat(density)
  shape_definition.material.friction = cfloat(FRICTION)
  shape_definition.filter.group_index = group
  shape_definition.filter.category_bits =
    case mark
    of Mark.Trunk: TRUNK_BIT
    of Mark.Face: FACE_BIT
    else: ARM_BIT[who]
  # Everything meets everything, arms of two dancers included.  Arms that pass through each
  #     other hold one place, which no couple does (`PROVENANCE.md`, Rigid body engine).
  # TODO: Lead gets lead's own arm out of way.  Model lead who moves that arm, not one whose arm
  #     is absent.
  shape_definition.filter.mask_bits =
    if mark == Mark.Face: ARM_BIT[Body.One] or ARM_BIT[Body.Two] else: EVERY
  couple.shapes.add Shape(
    id: engine.createCapsule(body, addr shape_definition, addr capsule),
    body: body,
    who: who,
    arm: arm,
    mark: mark,
    part: part,
    a: a,
    z: z,
    radius: capsule_radius,
  )


func standing(axes: Axes): engine.Quaternion =
  ## Build turn carrying dancer's own axes onto world's, in engine's terms.
  ##   Engine's basis is not project's: body's forward is engine's negative z, and
  ##       its up is engine's y.  Frame is built from that correspondence, never from
  ##       project's three axes in project's order.  That order lays dancer down.
  toQuaternion(asEngine(axes.right), asEngine((0.0, 0.0, 1.0)), asEngine(-axes.fore))


func upFrame(): engine.Quaternion =
  ## Build frame whose z is trunk's own up, for hinge that yaws.
  ##   Trunk's local frame has up on its y (`standing`), and revolute hinges
  ##       about frame A's local z.  So hinge frame turns local z onto local y.
  toQuaternion(engine.initVector(1, 0, 0), engine.initVector(0, 0, -1), engine.initVector(0, 1, 0))


proc buildTrunk(couple: var Couple, who: Body): tuple[hips, chest: engine.BodyId,
                                             waist: engine.JointId] =
  ## Build hips as kinematic body, turned and never pushed, carrying nothing.
  ##   Every capsule goes on dynamic chest, hinged to hips about trunk's up.
  ##   Hinge is sprung to neutral, and stopped at thoracic rotation.
  ##   Shoulders hang from chest.
  let
    stance = couple.stance[who]
    axes = stance.toAxes
  var body_definition = engine.defaultBody()
  body_definition.kind = engine.KindBody.Kinematic
  body_definition.position = asPlace(axes.origin)
  body_definition.rotation = standing(axes)
  body_definition.should_sleep = false
  result.hips = engine.createBody(couple.world, addr body_definition)
  var chest_definition = engine.defaultBody()
  chest_definition.kind = engine.KindBody.Dynamic
  chest_definition.position = asPlace(axes.origin)
  chest_definition.rotation = standing(axes)
  chest_definition.linear_damping = cfloat(DAMPING)
  chest_definition.angular_damping = cfloat(DAMPING)
  chest_definition.gravity_scale = 0.0
  chest_definition.should_sleep = false
  result.chest = engine.createBody(couple.world, addr chest_definition)
  var hinge = engine.defaultHinge()
  hinge.base.body_id_a = result.hips
  hinge.base.body_id_b = result.chest
  hinge.base.local_frame_a = engine.Frame(origin: engine.initVector(0, 0, 0), rotation: upFrame())
  hinge.base.local_frame_b = engine.Frame(origin: engine.initVector(0, 0, 0), rotation: upFrame())
  hinge.base.constraint_hertz = cfloat(HOLD)
  hinge.should_spring = true
  hinge.hertz = cfloat(EASE)
  hinge.damping_ratio = cfloat(EASE_DAMPING)
  hinge.target_angle = asEngine(Radians(0.0))
  hinge.should_limit = true
  hinge.lower_angle = asEngine(couple.rig.waist.lower)
  hinge.upper_angle = asEngine(couple.rig.waist.upper)
  result.waist = engine.createHinge(couple.world, addr hinge)
  let body = result.chest
  for (a, z, capsule_radius) in trunkCapsules(couple.rig):
    capsule(
      couple,
      body,
      who,
      Arm.Left,
      Mark.Trunk,
      asEngine(a),
      asEngine(z),
      capsule_radius,
      DENSITY,
      ownGroup(who),
    )
  # Face weighs nothing: it is room arms keep off, and head already carries its weight.  In
  #     trunk's group, so own girdles, which run from neck, pass it.
  let face = faceCapsule(couple.rig)
  capsule(
    couple,
    body,
    who,
    Arm.Left,
    Mark.Face,
    asEngine(face.a),
    asEngine(face.z),
    face.radius,
    0.0,
    ownGroup(who),
  )

const LUT_MARK_BY_LIMB: array[Limb, Mark] = [Mark.Upper, Mark.Fore, Mark.Palm]
  ## Give mark each of arm's three links carries.


func restFrame(): engine.Quaternion =
  ## Build shoulder's frame at rest, in trunk's own terms: arm hanging, elbow forward.
  ##   Its z is arm's length, which is what engine twists about.  Its x is elbow's
  ##       hinge, which points along body's right for both arms.  Mirroring it would
  ##       bend left elbow backwards.  Twist's two ends are swapped instead.
  toQuaternion(asEngine((1.0, 0.0, 0.0)), asEngine((0.0, -1.0, 0.0)), asEngine((0.0, 0.0, -1.0)))


func hingeFrame(): engine.Quaternion =
  ## Build elbow's frame within upper arm: its z is hinge, upper arm's own x.
  toQuaternion(engine.initVector(0, 0, 1), engine.initVector(0, -1, 0), engine.initVector(1, 0, 0))


func foreFrame(): engine.Quaternion =
  ## Build frame whose z is trunk's own fore, for hinge that shrugs.
  ##   Trunk's fore is engine's negative z (`standing`), so frame turns local z
  ##       onto it: x stays, y is turned about.
  toQuaternion(engine.initVector(1, 0, 0), engine.initVector(0, -1, 0), engine.initVector(0, 0, -1))


func collarSign(arm: Arm, hinge: Collar): float =
  ## Tell which way hinge's own angle runs against rig's stated sense for this arm.
  ##   Rig states protraction and elevation positive.  Right shoulder swung
  ##       about trunk's up by positive angle goes fore; left goes aft.  Shoulder
  ##       swung about trunk's fore by positive angle goes down at right and up at
  ##       left.
  case hinge
  of Collar.Fore: side(arm)
  of Collar.Up: -side(arm)


func collarRange(rig: Rig, arm: Arm, hinge: Collar): Range =
  ## Get one collarbone hinge's range in hinge's own sense, eases carried with ends.
  if collarSign(arm, hinge) > 0.0: rig.collar[hinge] else: mirrored(rig.collar[hinge])


func twistRange*(rig: Rig, arm: Arm): Range =
  ## Get humeral rotation's range for one arm, eases carried with ends.
  ##   Rig states it for right arm, in negative and out positive.  Left arm is same joint
  ##       mirrored, so ends swap and each ease goes with its end.
  if arm == Arm.Right: rig.range[Dof.Twist] else: mirrored(rig.range[Dof.Twist])


proc buildLimb(
  couple: var Couple,
  who: Body,
  arm: Arm,
  mark: Mark,
  at: Vector,
  turn: engine.Quaternion,
  long: Metres,
  group: cint,
): engine.BodyId =
  ## Build one link: its own length along its local z, hung from `at`.
  var body_definition = engine.defaultBody()
  body_definition.kind = engine.KindBody.Dynamic
  body_definition.position = asPlace(at)
  body_definition.rotation = turn
  body_definition.linear_damping = cfloat(DAMPING)
  body_definition.angular_damping = cfloat(DAMPING)
  body_definition.gravity_scale = 1.0
  body_definition.should_sleep = false
  result = engine.createBody(couple.world, addr body_definition)
  if mark == Mark.Palm:
    for part, (a, z, radius) in handCapsules(couple.rig, couple.rig.hand):
      capsule(
        couple,
        result,
        who,
        arm,
        mark,
        engine.initVector(a.x, a.y, a.z),
        engine.initVector(z.x, z.y, z.z),
        radius,
        DENSITY,
        group,
        part = some(part),
      )
    return
  let limb_radius = couple.rig.limb
  if long > 2.0 * limb_radius:
    capsule(
      couple,
      result,
      who,
      arm,
      mark,
      engine.initVector(0, 0, asEngine(limb_radius)),
      engine.initVector(0, 0, asEngine(long - limb_radius)),
      limb_radius,
      DENSITY,
      group,
    )
  else:
    let middle = engine.initVector(0, 0, asEngine(long / 2.0))
    capsule(couple, result, who, arm, mark, middle, middle, long / 2.0, DENSITY, group)


proc buildGirdle(couple: var Couple, who: Body, arm: Arm, arm_rig: var ArmRig) =
  ## Build shoulder girdle: its own body at shoulder joint, on collarbone.
  ##   Girdle carries capsule from neck's side out to joint.
  ##   Collarbone is hinged to chest at breastbone.
  ##   Collarbone is body of its own at neck's side.  It is hinged to chest about trunk's up
  ##       (protraction, retraction).  Girdle hinges on it about trunk's fore (elevation,
  ##       depression).
  ##     Two hinges in series are one universal joint, which engine has no one joint for.
  ##     Each is sprung to tape and stopped at collarbone's own range.
  ##   Collarbone's capsule meets nothing and is not drawn: it is there to give body mass.
  let
    stance = couple.stance[who]
    axes = stance.toAxes
    trunk_turn = standing(axes)
    top = shoulder(couple.rig, stance, arm)
    # Collarbone's inner end in body's own terms, and shoulder joint from it.
    root = rootCollar(couple.rig, arm)
    inner: Vector = (
      float(side(arm) * (halfBreadth(couple.rig, Part.Neck) - couple.rig.shoulder_out)),
      0.0,
      float(couple.rig.top[Part.Torso] - couple.rig.shoulder_up),
    )
  var link_definition = engine.defaultBody()
  link_definition.kind = engine.KindBody.Dynamic
  link_definition.position = asPlace(toWorld(axes, root))
  link_definition.rotation = trunk_turn
  link_definition.linear_damping = cfloat(DAMPING)
  link_definition.angular_damping = cfloat(DAMPING)
  link_definition.gravity_scale = 0.0
  link_definition.should_sleep = false
  arm_rig.collar = engine.createBody(couple.world, addr link_definition)
  var
    bone = engine.Capsule(
      center1: engine.initVector(0, 0, 0),
      center2: asEngine(-inner),
      radius: asEngine(COLLAR_RADIUS),
    )
    shape_definition = engine.defaultShape()
  shape_definition.density = cfloat(DENSITY)
  shape_definition.filter.group_index = 0
  shape_definition.filter.category_bits = 0'u64
  shape_definition.filter.mask_bits = 0'u64
  discard engine.createCapsule(arm_rig.collar, addr shape_definition, addr bone)
  var girdle_definition = engine.defaultBody()
  girdle_definition.kind = engine.KindBody.Dynamic
  girdle_definition.position = asPlace(top)
  girdle_definition.rotation = trunk_turn
  girdle_definition.linear_damping = cfloat(DAMPING)
  girdle_definition.angular_damping = cfloat(DAMPING)
  girdle_definition.gravity_scale = 0.0
  girdle_definition.should_sleep = false
  arm_rig.girdle = engine.createBody(couple.world, addr girdle_definition)
  capsule(
    couple,
    arm_rig.girdle,
    who,
    arm,
    Mark.Girdle,
    asEngine(inner),
    asEngine((0.0, 0.0, 0.0)),
    GIRDLE_RADIUS,
    DENSITY,
    ownGroup(who),
  )
  # Hinge's angle is turn about its frame's local z, right handed.  Right
  #     shoulder at trunk's right turned about trunk's up goes fore for positive
  #     angle.  Turned about trunk's fore, it goes down.  Left shoulder goes other way
  #     each time.  Ranges are stated for right arm's fore and up, so left's are turned
  #     about.  Rise's sign is turned for both (`collarRange`).
  for k in Collar:
    var hinge = engine.defaultHinge()
    if k == Collar.Fore:
      hinge.base.body_id_a = couple.who[who].chest
      hinge.base.body_id_b = arm_rig.collar
      hinge.base.local_frame_a = engine.Frame(origin: asEngine(root), rotation: upFrame())
      hinge.base.local_frame_b = engine.Frame(
        origin: engine.initVector(0, 0, 0),
        rotation: upFrame(),
      )
    else:
      hinge.base.body_id_a = arm_rig.collar
      hinge.base.body_id_b = arm_rig.girdle
      hinge.base.local_frame_a = engine.Frame(
        origin: engine.initVector(0, 0, 0),
        rotation: foreFrame(),
      )
      hinge.base.local_frame_b = engine.Frame(origin: asEngine(inner), rotation: foreFrame())
    let collar_range = collarRange(couple.rig, arm, k)
    hinge.should_spring = true
    hinge.hertz = cfloat(COLLAR_HERTZ)
    hinge.damping_ratio = 1.0
    hinge.target_angle = asEngine(Radians(0.0))
    hinge.should_limit = true
    hinge.lower_angle = asEngine(collar_range.lower)
    hinge.upper_angle = asEngine(collar_range.upper)
    hinge.base.constraint_hertz = cfloat(HOLD)
    arm_rig.swing[k] = engine.createHinge(couple.world, addr hinge)


proc buildShoulder(
  couple: Couple, who: Body, arm: Arm, girdle, upper: engine.BodyId
): engine.JointId =
  ## Build shoulder joint: ball from girdle to upper arm, twist held to arm's own range.
  let frame = restFrame()
  var ball = engine.defaultBall()
  ball.base.body_id_a = girdle
  ball.base.body_id_b = upper
  ball.base.local_frame_a = engine.Frame(origin: engine.initVector(0, 0, 0), rotation: frame)
  ball.base.local_frame_b = engine.Frame(
    origin: engine.initVector(0, 0, 0),
    rotation: engine.IDENTITY,
  )
  # Upper arm and girdle overlap at joint by construction and never collide.
  # Upper arm hangs three joints from chest, through girdle and collarbone.
  # Engine skips only bodies that one joint joins, so arm meets own torso, neck
  #     and head.
  # Held arm is placed by its hold and biased alone; free arm hangs by weight.
  ball.should_spring = true
  ball.hertz = cfloat(if couple.isHeld(who, arm): EASE else: HANG_HERTZ)
  ball.damping_ratio = cfloat(EASE_DAMPING)
  ball.target_rotation = engine.IDENTITY
  ball.should_limit_twist = true
  let twist_range = twistRange(couple.rig, arm)
  ball.lower_twist_angle = asEngine(twist_range.lower)
  ball.upper_twist_angle = asEngine(twist_range.upper)
  ball.base.constraint_hertz = cfloat(HOLD)
  engine.createBall(couple.world, addr ball)


proc buildElbow(couple: Couple, who: Body, arm: Arm, upper, fore: engine.BodyId): engine.JointId =
  ## Build elbow: hinge from upper arm to forearm, bend held to rig's range.
  var hinge = engine.defaultHinge()
  hinge.base.body_id_a = upper
  hinge.base.body_id_b = fore
  hinge.base.local_frame_a = engine.Frame(
    origin: engine.initVector(0, 0, asEngine(couple.rig.upper)),
    rotation: hingeFrame(),
  )
  hinge.base.local_frame_b = engine.Frame(
    origin: engine.initVector(0, 0, 0),
    rotation: hingeFrame(),
  )
  hinge.should_spring = true
  hinge.hertz = cfloat(EASE)
  hinge.damping_ratio = cfloat(EASE_DAMPING)
  # Held arm rests at soft elbow, rig's neutral.  Free arm hangs, elbow near
  #     straight, as relaxed arm at side does.  Hanging at thirty, forearm pointed
  #     at partner.  Free couple at rest then stood with arms crossed between them.
  hinge.target_angle = asEngine(if couple.isHeld(who, arm): couple.rig.range[Dof.Bend].neutral
                               else: HANG_BEND)
  hinge.should_limit = true
  hinge.lower_angle = asEngine(couple.rig.range[Dof.Bend].lower)
  hinge.upper_angle = asEngine(couple.rig.range[Dof.Bend].upper)
  hinge.base.constraint_hertz = cfloat(HOLD)
  engine.createHinge(couple.world, addr hinge)


proc buildWrist(couple: Couple, fore, palm: engine.BodyId): engine.JointId =
  ## Build wrist: ball from forearm to hand, held inside its cone.
  var cuff = engine.defaultBall()
  cuff.base.body_id_a = fore
  cuff.base.body_id_b = palm
  cuff.base.local_frame_a = engine.Frame(
    origin: engine.initVector(0, 0, asEngine(couple.rig.fore)),
    rotation: engine.IDENTITY,
  )
  cuff.base.local_frame_b = engine.Frame(
    origin: engine.initVector(0, 0, 0),
    rotation: engine.IDENTITY,
  )
  cuff.should_spring = true
  cuff.hertz = cfloat(WRIST_EASE)
  cuff.damping_ratio = cfloat(EASE_DAMPING)
  cuff.target_rotation = engine.IDENTITY
  cuff.should_limit_cone = true
  cuff.cone_angle = asEngine(couple.rig.range[Dof.Wrist].upper)
  cuff.base.constraint_hertz = cfloat(HOLD)
  engine.createBall(couple.world, addr cuff)


proc buildArm(couple: var Couple, who: Body, arm: Arm, group: cint): ArmRig =
  ## Build three links on shoulder, elbow and wrist, laid out hanging, and girdle they hang from.
  ##   Engine numbers bodies and joints as they are made.  So stages run in one order: links,
  ##       girdle, shoulder, elbow, wrist.
  ##     Another order is expected to move last bits of every recording, and is unmeasured.
  ##     Record holds this one to last bit.
  let
    stance = couple.stance[who]
    axes = stance.toAxes
    turn = quaternionProduct(standing(axes), restFrame())
    top = shoulder(couple.rig, stance, arm)
    long: array[Limb, Metres] = [couple.rig.upper, couple.rig.fore, couple.rig.hand]
  var at = top
  for limb in Limb:
    result.link[limb] =
      buildLimb(couple, who, arm, LUT_MARK_BY_LIMB[limb], at, turn, long[limb], group)
    at = at + (0.0, 0.0, -float(long[limb]))
  couple.buildGirdle(who, arm, result)
  result.shoulder = couple.buildShoulder(who, arm, result.girdle, result.link[Limb.Upper])
  result.elbow = couple.buildElbow(who, arm, result.link[Limb.Upper], result.link[Limb.Fore])
  result.wrist = couple.buildWrist(result.link[Limb.Fore], result.link[Limb.Palm])


func tieFrame(arm: Arm, depth: Metres, is_first: bool): engine.Frame =
  ## Build tie's frame on one hand, `depth` past wrist: z out of palm, x along fingers.
  ##   Palm faces in toward body at rest, which is link's negative x for right arm and its x
  ##       for left.  Second hand's frame is turned so two frames are one held palm to palm,
  ##       fingers opposed.  Grip's cone and twist count from there (`gripFreedom`).
  let
    s = side(arm)
    toward = (if is_first: 1.0 else: -1.0)
  engine.Frame(
    origin: engine.initVector(0, 0, asEngine(depth)),
    rotation: toQuaternion(
      engine.initVector(0, 0, toward),
      engine.initVector(0, s, 0),
      engine.initVector(-s * toward, 0, 0),
    ),
  )


proc curl(couple: var Couple, who: Body, arm: Arm) =
  ## Reshape one held hand to reach as far as its grip lets it (`handLong`).
  ##   Fingers past join curl round partner's hand.
  ##   Left alone within two millimetres, since engine rebuilds every shape it reshapes.
  let long = handLong(couple.rig, couple.depth[who][arm])
  for shape in couple.shapes.mitems:
    if shape.mark != Mark.Palm or shape.who != who or shape.arm != arm: continue
    if abs(asWorldLength(shape.z.z) + shape.radius - long) < Metres(0.002): continue
    shape.z = engine.initVector(shape.z.x, shape.z.y, asEngine(long - shape.radius))
    var capsule = engine.Capsule(center1: shape.a, center2: shape.z, radius: asEngine(shape.radius))
    engine.reshape(shape.id, addr capsule)


proc relax(couple: var Couple, who: Body, arm: Arm) =
  ## Reshape one free hand to hang relaxed, its fingers curled toward its palm
  ##     (`relaxedCapsules`).
  let curled = relaxedCapsules(couple.rig, side(arm))
  for shape in couple.shapes.mitems:
    if shape.part.isNone or shape.who != who or shape.arm != arm: continue
    let part = shape.part.get
    shape.a = engine.initVector(curled[part].a.x, curled[part].a.y, curled[part].a.z)
    shape.z = engine.initVector(curled[part].z.x, curled[part].z.y, curled[part].z.z)
    var capsule = engine.Capsule(center1: shape.a, center2: shape.z, radius: asEngine(shape.radius))
    engine.reshape(shape.id, addr capsule)


proc setTie(couple: var Couple, i: int) =
  ## Set connection `i`'s tie at its hands' depths, with freedom their grip gives.
  ##   Carried, connection nobody planned holds at fingertips, always (Architect,
  ##       2026-10-04).  Hooked fingers turn as they will: no limit is set.  Steered, plan
  ##       has kept freedom, and engine holds cone of it.  Its swing is plan's tilt of palms
  ##       to last bit.  Engine's cone stops at quarter turn, so wider cone is held by plan
  ##       alone, and so is twist.
  ##   Twist is left to plan, since two measure it apart.  Engine measures about second palm
  ##       after swing, plan as angle between finger lines.  With palms tilted far apart they part
  ##       by up to 35 degrees.  Limited by engine's own measure, twist fought plan.  It parted
  ##       joined hands up to 0.8 mm, measured 2026-10-09.
  let
    link = couple.links[i]
    depth_a = couple.depth[link.ends[0].body][link.ends[0].arm]
    depth_b = couple.depth[link.ends[1].body][link.ends[1].arm]
    cone = gripFreedom(couple.rig, max(depth_a, depth_b)).cone
    tie = couple.ties[i]
  for hand in link.ends: couple.curl(hand.body, hand.arm)
  engine.setFrameA(tie, tieFrame(link.ends[0].arm, depth_a, is_first = true))
  engine.setFrameB(tie, tieFrame(link.ends[1].arm, depth_b, is_first = false))
  let is_cone = couple.is_steered and cone <= Radians(PI / 2.0)
  engine.limitCone(tie, is_cone)
  if is_cone: engine.coneBall(tie, asEngine(cone))


proc build*(
  rig: Rig,
  stances: array[Body, Stance],
  band: Band,
  links: seq[Link],
  turning = Body.Two,
  is_away = false,
): Couple =
  ## Stand two dancers, hang four arms, and join hands each link names.
  ##   No gravity.  Question Reference asks is where arms can be, not what they
  ##       weigh.  Weightless arms stay where turn leaves them.  So pose at one
  ##       moment is pose before it carried forward, rather than found afresh.
  var world_definition = engine.defaultWorld()
  world_definition.gravity = engine.initVector(0, 0, 0)
  world_definition.contact_hertz = cfloat(CONTACT)
  world_definition.should_sleep = false
  world_definition.should_collide_continuously = true
  withLock LOCK_WORLDS:
    result.world = engine.createWorld(addr world_definition)
  result.rig = rig
  result.stance = stances
  # Rest is Face-to-face, or Face-to-back for hold built so, whatever stance couple
  #     are built at.  Still card built already wound is wound from that rest, and
  #     asks what turning does.  Built as its own rest, it would ask no lift and no draw.
  result.is_away = is_away
  result.band = band
  result.links = links
  result.turning = turning
  for who in Body:
    let (hips, chest, waist) = buildTrunk(result, who)
    result.who[who].trunk = hips
    result.who[who].chest = chest
    result.who[who].waist = waist
  var group = cint(1)
  for who in Body:
    for arm in Arm:
      let built = buildArm(result, who, arm, -group)
      result.who[who].arm[arm] = built
      group += 1
  for who in Body:
    for arm in Arm:
      result.depth[who][arm] = (if result.isHeld(who, arm): gripAtTips(rig) else: rig.hand)
      if not result.isHeld(who, arm): result.relax(who, arm)
  for link in links:
    var tie = engine.defaultBall()
    tie.base.body_id_a = result.who[link.ends[0].body].arm[link.ends[0].arm].link[Limb.Palm]
    tie.base.body_id_b = result.who[link.ends[1].body].arm[link.ends[1].arm].link[Limb.Palm]
    tie.base.local_frame_a = tieFrame(link.ends[0].arm, gripAtPalm(rig), is_first = true)
    tie.base.local_frame_b = tieFrame(link.ends[1].arm, gripAtPalm(rig), is_first = false)
    tie.base.constraint_hertz = cfloat(TIE)
    result.ties.add engine.createBall(result.world, addr tie)
  for i in 0..<links.len: setTie(result, i)


proc chestStance*(couple: Couple, who: Body): Stance =
  ## Find where shoulders stand: hips' stance, turned by waist.
  ##   Every reading of arm in body's own terms goes through this.  Arm
  ##       hangs from chest, and not from hips.
  result = couple.stance[who]
  result.facing = result.facing + asWorld(engine.angleOf(couple.who[who].waist))


proc chestStances*(couple: Couple): array[Body, Stance] =
  ## Give stance of each dancer's chest, which waist turns off hips.
  for who in Body: result[who] = couple.chestStance(who)


proc free*(couple: Couple) =
  ## Give engine its world back.
  withLock LOCK_WORLDS:
    engine.destroyWorld(couple.world)



#[ Turn Readings ]#

const  #  Set forces that carry hands to their band, and torques that hold swing in range.
  LIFT = 400.0  ## Set newtons per metre couple carry joined hands toward their band by.
  RAISE = 0.25'turnsSimulation
    ## Set turns over which hands rise from where they rest to their band.
    ##   Reached by `plan.nim`, through `{.all.}`.
    ##   Hands go up before head passes under, which is at quarter turn.  They
    ##       go up as arm moves, and not as switch is thrown.  Asked for band's edge
    ##       outright, hand crossed 359 mm in first fiftieth of turn.  Page draws that
    ##       as leap.
    ##   Architect: watch for sharp movements.
    ##   Rise starts from where each hand settled, and pull is not eased in on top of it.
    ##     Eased in, hand lagged ramp and caught up in one burst of 200 mm.
  FALL = 40.0  ## Set damping on it, so hands arrive rather than swing.
  MUSCLE = 40.0  ## Set newtons one arm carries its wrist with, at most: arm's own
    ##     weight.  That is what dancer lifts arm against, and plainly can.
    ##   Lift and draw are springs toward where hands are meant to be.  Spring wanting more than
    ##       this is force dancer does not have.  Uncapped, hand twenty centimetres under its rise
    ##       pulled with eighty newtons.  It pulled through joined hands, on partner's shoulder.
    ##   Assumed.
  DRAW: array[Band, float] = [40.0, 40.0, 10.0]
    ## Set, per band, newtons per metre hands are drawn toward where couple mean to carry them:
    ##     forty held low or high, and ten held above, ratio assumed.
    ##   Weak on purpose: this is preference couple have, not constraint.
    ##   Strong, it drags hands to one spot, and arms trail into swings no shoulder makes.  Hold
    ##       then reads blocked when only hands are held wrongly.
    ##     At two hundred newtons per metre, where crown blocks is unmeasured on current rig.
  SHOULDER_BACK = 200.0  ## Set newton metres per radian arm is past its swing.
    ##   Stiff, so arm pressed against its end stays within `GIVE` of it rather than
    ##       sinking through.
    ##   Upper arm's inertia about shoulder is 0.0555 (`inertiaUpper`).  So this rings at about
    ##       nine and half hertz, well inside step of two hundred and forty.
    ##   Swing is only range engine was never given.
    ##   Judging it after each step and never resisting it let engine walk arm into places no
    ##       shoulder goes.  It made hold read blocked where dancer would simply have put arm
    ##       elsewhere.
    ##   Torque is what other three joints already get from engine; this gives swing same.
  SWING_LEAN = 200.0  ## Set newton metres per radian arm is into its swing's ease: as
    ##     stiff as wall past its end.
    ##   End alone is wall, and arm led over crown goes round back of head at that wall.  That is
    ##       behind frontal plane at head's height, where going over top costs nothing.
    ##   Architect: no one would let their arm wrap behind their head like this.
    ##   Comfort is slope inside range, and this is that slope for swing.
    ##   Gentler, at ten, it gives three and half newton metres at ease's end.  Hold is then
    ##       expected to carry follow's arm to wall in cross-name crown turn, and stop there.
    ##     Where it stops at ten, and where extension peaks at this, is unmeasured on current rig.


func awayFrom*(couple: Couple): TurnsSimulation =
  ## Measure how far couple are from face to face, in turns, nought to half.
  ##   Whole turns are not counted, since face to face is facing and not winding.
  ##   Twist is angle, read as turns once here.
  var angle = twist(couple.stance) mod Radians(2.0 * PI)
  if angle > Radians(PI): angle = angle - Radians(2.0 * PI)
  elif angle <= Radians(-PI): angle = angle + Radians(2.0 * PI)
  toTurnsSimulation(abs(angle))

func twistRest(couple: Couple): Radians = Radians(if couple.is_away: PI else: 0.0)
  ## Read twist of couple's rest, so how far they have wound is known.


func wound*(couple: Couple): TurnsSimulation =
  ## Measure how far couple have wound from their rest, in turns, whole turns and all.
  ##   Twist is angle, read as turns once here.
  toTurnsSimulation(abs(twist(couple.stance) - couple.twistRest))


func risen*(couple: Couple): float =
  ## Measure how far joined hands have risen from where they rest toward their band,
  ##     nought to one.
  ##   Whole from rest for hold that rests Face-to-back, which is not Face-to-face.
  ##     Otherwise hands rise over first `RAISE` of wind and stay up.  Head that
  ##         passes under them is under them at every wind past that, whole turns
  ##         and all.
  ##     Rejected: keyed to distance from face to face, which folds whole turns away.
  ##       Hands would come down onto follow's head through second half of every
  ##           whole turn.  Every diamond and swan would be wound with hands at shoulder.
  if couple.is_away: 1.0 else: min(1.0, couple.wound / RAISE)


func up*(couple: Couple): float =
  ## Measure how far joined hands are from resting at mid torso toward being over crown.
  ##   Nought to one, by how far couple are from face to face.
  ##   Whole by `RAISE` of turn away, whole turns folding away.
  ##   Architect: relaxed position facing is hands at mid torso.
  ##   Architect: pillion or back to back they have to be above; facing, arms come down.
  ##   Couple wound whole turn face each other again, and their hands are down again.
  ##     `risen` keyed to wind from rest never let them be so: A09 stood
  ##         facing with hands over heads.
  if couple.band != Band.Crown: return couple.risen
  min(1.0, couple.awayFrom / RAISE)


func isLeavingCrown*(couple: Couple): bool =
  ## Decide whether couple are winding away from face to face rather than back toward it.
  ##   Hands go up and over follow's head one way, and come down in front of follow's other way.
  ##   Let down straight from over follow's crown, hands passed through follow's head.  That
  ##       was as follow came back to face to face.  Coming back, they first come forward
  ##       off follow's crown to between two bodies, at crown height.  Then they come down.
  let
    fraction = floorMod(float(toTurnsSimulation(twist(couple.stance))), 1.0)
    direction = twist(couple.stance) - couple.twistRest
  if float(direction) == 0.0: return true  # Exact: tie of sign, and near nought either way holds.
  (fraction < 0.5) == (direction > Radians(0.0))


func over*(couple: Couple): float =
  ## Measure how far joined hands are carried from between two bodies toward over crown.
  ##   Crown is that of dancer who turns, and measure runs nought to one.
  ##   It is all way while going up, and coming back, first half of way down.
  if couple.band != Band.Crown or couple.isLeavingCrown: 1.0
  else: clamp((couple.up - 0.5) / 0.5, 0.0, 1.0)


func height*(couple: Couple): float =
  ## Measure how far joined hands are from torso band toward crown band, nought to one:
  ##     with `up` going up, and coming back, over second half of way down.
  if couple.band != Band.Crown: couple.risen
  elif couple.isLeavingCrown: couple.up
  else: clamp(couple.up / 0.5, 0.0, 1.0)


func bandNow*(couple: Couple): tuple[lower, upper: Metres] =
  ## Get band joined hands are held to here.
  ##   Asked over crown, it is torso band facing, crown band away, and between by `height`.
  if couple.band != Band.Crown: return couple.rig.band[couple.band]
  let
    low = couple.rig.band[Band.Torso]
    high = couple.rig.band[Band.Crown]
    height_fraction = couple.height
  (lower: low.lower + height_fraction * (high.lower - low.lower),
   upper: low.upper + height_fraction * (high.upper - low.upper))


func pointOrigin(link: engine.BodyId): Vector =
  ## Locate origin of link in world: joint it hangs from.
  asWorld(engine.pointOf(link, engine.initVector(0, 0, 0)))


func pointAlong(link: engine.BodyId, along: Metres): Vector =
  ## Locate point `along` link's length from its origin, in world.
  asWorld(engine.pointOf(link, engine.initVector(0, 0, asEngine(along))))


func pointCarried(couple: Couple, who: Body, arm: Arm): Vector =
  ## Locate where hand is carried, which band is asked of (`limb.pointCarried`).
  ##   Hand alone, forearm's lower end not too.  Asked of elbow as well over
  ##       crown, so forearm would clear head outright, every rise went in bursts.
  ##     Elbow alone was asked to climb, swinging upper arm.  Hand at end of forearm
  ##         went three times as far, 289 mm in one moment.  Forearm meeting head
  ##         is contact's to answer, and contact is stiff enough to now.
  pointAlong(couple.who[who].arm[arm].link[Limb.Palm], couple.rig.carry)


func join(couple: Couple, who: Body, arm: Arm): Vector =
  ## Locate join: where hand holds, as deep as it holds.
  pointAlong(couple.who[who].arm[arm].link[Limb.Palm], couple.depth[who][arm])


proc muscle(couple: Couple, arm_rig: ArmRig, force: Vector) =
  ## Carry this arm's wrist by `force`, put on as torque at shoulder and elbow.
  ##   Equal and opposite torque goes on link inside: what muscle does.
  ##   Force on links alone pulls whole chain up through shoulder.  In life, nothing pulls
  ##       on any socket.  Muscle spans joint, and pushes against link on its
  ##       other side.  Torque at joint is lever from joint to wrist crossed with
  ##       force.  So what arm feels is force at wrist, and what socket feels is
  ##       nothing.  Shoulder's reaction goes to girdle, which swings on sprung
  ##       hinges of its collarbone.  It goes on to chest, which yaws on sprung waist.
  ##   Wrist is carried, never levered: hand is what band is asked of.  Force
  ##       put on fingertip as torque at wrist too bent every wrist to its cone in
  ##       first moments of rise.  Hand is lightest link, and torque was sized for
  ##       whole arm.  Dancer raising joined hands raises arm; hand comes along.
  ##   `asEngine` is rotation and not mirror, so torque survives it whole.
  let
    shoulder_point = pointOrigin(arm_rig.link[Limb.Upper])
    elbow_point = pointOrigin(arm_rig.link[Limb.Fore])
    wrist_point = pointOrigin(arm_rig.link[Limb.Palm])
    shoulder_torque = cross(wrist_point - shoulder_point, force)
    elbow_torque = cross(wrist_point - elbow_point, force)
  engine.twistBy(arm_rig.girdle, asEngine(-shoulder_torque), should_wake = true)
  engine.twistBy(
    arm_rig.link[Limb.Upper],
    asEngine(shoulder_torque - elbow_torque),
    should_wake = true,
  )
  engine.twistBy(arm_rig.link[Limb.Fore], asEngine(elbow_torque), should_wake = true)


proc carry(couple: Couple) =
  ## Enforce couple's own intent: keep each pair of joined hands somewhere in their band.
  ##   Band's two edges are held; everything between them is free.  Architect:
  ##       hand height is for turn, and nothing is fixed but keeping bodies apart.
  ##     Held at middle instead, couple spend on height reach turn wanted.  So
  ##         card is answered about pose couple would never have chosen.
  ##   Lift is put on as muscle torque at every joint of arm, never as force on
  ##       hand alone.  Hand alone levers wrist, which then sits at its cone while
  ##       shoulder and elbow do nothing.  Dancer raising joined hands raises arm.
  ##   Hands are drawn toward point between two bodies as well as to their band.
  ##     Without it joined hands float off sideways, and arms trail away behind.  That
  ##         reads as shoulder giving out when it is only hands left unheld.
  let
    band = couple.bandNow
    # Asked over crown, hands rest at mid torso facing and are over crown away
    #     (`up`).  Going up, lower edge rises by `RAISE` as couple wind from rest.  It
    #     rises from where hand settled to where crown band puts it.  Hands are drawn
    #     over follow's head as they rise.  Coming back, they come forward off follow's
    #     crown first and then down.  Both edges of band are let down with them (`over`,
    #     `height`).  Asked lower, lower edge rises from where hand settled by
    #     `RAISE` of wind (`risen`) and stays up.  Nothing is asked until rest has
    #     settled and been read.
    is_crown = (couple.band == Band.Crown)
    is_leaving = couple.isLeavingCrown
    risen = couple.height
    one = couple.stance[Body.One].toAxes.origin
    two = couple.stance[Body.Two].toAxes.origin
    between = (one + two) * 0.5
    middle = (if is_crown: between +
                        (couple.stance[couple.turning].toAxes.origin - between) * couple.over
              else: between)
      ## Locate middle: over crown, hands go over head of dancer who turns, not between two:
      ##     couple setting hold up put them there.  Pulling them to midpoint
      ##     instead makes both reach across their own body.  That spends adduction
      ##     they need for turn.
  for i, link in couple.links:
    for k in 0..1:
      let
        arm_rig = couple.who[link.ends[k].body].arm[link.ends[k].arm]
        tip = pointCarried(couple, link.ends[k].body, link.ends[k].arm)
        height = Metres(tip.z)
        drift = asWorld(engine.driftOf(arm_rig.link[Limb.Palm]))
      # While hand rises it is carried along its rise, held to it from both
      #     sides.  Nothing is asked of rise until rest has settled and been
      #     read.  Risen, band is what holds, from first step.  Nought is asked anywhere
      #     inside it.  Hands are pressed back toward whichever edge they left, and
      #     left alone between them.
      var offset = Metres(0.0)
      if risen >= 1.0 or risen <= 0.0 or (is_crown and not is_leaving):
        if height < band.lower: offset = band.lower - height
        elif height > band.upper: offset = band.upper - height
      elif couple.rest_tip.len > 0:
        # Going up, ramp is to crown band's edge, as it always was.
        let
          top = (if is_crown: couple.rig.band[Band.Crown].lower else: band.lower)
          lower = couple.rest_tip[i][k] + risen * (top - couple.rest_tip[i][k])
        offset = lower - height
      let
        lift = LIFT * float(offset) - FALL * drift.z
        # Drawn toward mid only as they rise, as lift is: face to face nothing
        #     is asked.  Drawn at rest, over crown follow's hand was pulled to follow's own
        #     axis before any turn.  Follow's wrist then sat at its cone from first moment.
        pull = (if is_crown and not is_leaving: 1.0 else: risen) * DRAW[couple.band]
        wanted: Vector = ((middle.x - tip.x) * pull - drift.x * FALL,
                       (middle.y - tip.y) * pull - drift.y * FALL, lift)
        want = norm(wanted)
        toward = (if want > MUSCLE: wanted * (MUSCLE / want) else: wanted)
      muscle(couple, arm_rig, toward)


func inertiaUpper(rig: Rig): float =
  ## Measure upper arm's inertia about shoulder, across its length, kilogram square metres.
  ##   It is its capsule (`buildLimb`) at `DENSITY`, as engine weighs it.
  ##   Cylinder and two half balls, each about capsule's middle, then carried to shoulder.
  ##   Lengths read as plain floats, since inertia multiplies them.
  let
    (r, h) = (float(rig.limb), float(rig.upper - 2.0 * rig.limb))
    (cylinder, ball) = (DENSITY * PI * r * r * h, DENSITY * 4.0 / 3.0 * PI * r^3)
    middle = cylinder * (3.0 * r * r + h * h) / 12.0 + 83.0 / 320.0 * ball * r * r +
        ball * (h / 2.0 + 3.0 * r / 8.0)^2
  middle + (cylinder + ball) * (float(rig.upper) / 2.0)^2


const  #  Place seam at 270, where shoulder's edge steps down, and slope wall's edge climbs from it.
  SLOPE_SEAM = 1.0
    ## Set radians wall's edge climbs per radian of meridian, back into adults' span from seam.
    ##   Seam is at 270, and edge climbs one degree for each degree.
    ##   Arm carried across seam then meets wall's whole hold over `GIVE_EDGE` of its travel.  So
    ##       does arm meeting edge head on.  Step stands 104 to 113 degrees from pole.  There degree
    ##       of meridian is 0.92 to 0.97 of degree of arc.
  SEAM = toRadians(SPAN_ADULTS.upper)  ## Place seam where adults' span ends.
  EDGE_MEN_SEAM = edgeMen(SEAM)
    ## Read men's edge at seam once, at build time, not for each arm at each engine step.
    ##   Compiler's `cos` and `sin` give same bits as run time's here, and law holds it
    ##       (`tests/test_rigid.nim`).  So recordings hold bit for bit.


func edgeWall(φ: Radians): Radians =
  ## Read edge wall holds arm to on meridian `φ`: shoulder's (`shoulder.edge`).
  ##   But it is no further from pole than men's edge at seam at 270.
  ##   It climbs `SLOPE_SEAM` back from that seam.
  ##   Shoulder's edge steps down there, 8.6 degrees, from adults' to men's.  Wall held to step
  ##       meets arm carried across it only once it has crossed, past give at once.  Judge then
  ##       stops walk at next moment.  Judge reads shoulder's edge as ruled (`isPastEdge`).  This
  ##       edge is wall's alone, and law reaches it (`tests/test_rigid.nim`).
  result = edge(φ).θ
  if φ <= SEAM: result = min(result, EDGE_MEN_SEAM + SLOPE_SEAM * (SEAM - φ))


proc holdSwing(couple: Couple) =
  ## Resist upper arm that has gone past extension or adduction, or past shoulder's edge.
  ##   Torque turns arm back toward range it left.  Axis is one that carries its
  ##       own direction toward one it should not have passed.  Body's own terms
  ##       throughout, then back to world, then to engine.
  ##   Past wall's edge (`edgeWall`), torque turns arm toward pole along its own meridian, by
  ##       polar margin.  It does so for every arm, held or free, steered or not.  It grows to what
  ##       swing's end holds at its give, `GIVE_EDGE` past, about 84 newton metres.  It holds that
  ##       past it.
  ##     Damper, critical on upper arm's own inertia (`inertiaUpper`), takes off what arm
  ##         already moves back by.
  ##     Cost: 2400 newton metres per radian, twelve times `SHOULDER_BACK`, since edge has no
  ##         ease to lean through first.  At `SHOULDER_BACK` alone, carry and tie pushed arm past
  ##         give.  Follow's arm, left to right above from 0.36 m, lay 6.3 degrees past at 0.42 of
  ##         turn.  At this it lies 1.5 past there, inside give.  Both measured 2026-10-11.
  ##     Cost: wall holds no more than that, so carry and tie can still press arm past give.
  ##       Judge then stops walk there.  Left to left low from 0.36 m, follow's held arm lay 4.8
  ##           degrees past at -0.46 of turn.  Free one lay 5.1 past at +0.40.  Both measured
  ##           2026-10-11.
  ##     Cost: forearm and hand hang on upper arm, so whole arm is damped under critical.  It is
  ##         0.34 of critical held straight, and 0.43 with elbow at right angle.  That is from
  ##         engine's weighing of each link, 2026-10-11.  How arm rings so is unmeasured.  Ratio of
  ##         two, as engine damps its own limits, is unstable on upper arm alone, computed.  Torque
  ##         put on once each step needs `(w h)^2 + 2 z w h` under four, and two gives 4.2.
  ##   Shoulder's edge steps at seams of `shoulder.SPAN_ADULTS`, 42.1 degrees at 180
  ##       and 8.6 at 270.  Meridian runs along seam, so wall pushes along seam and never across it.
  ##     Step at 270 is arm across chest at shoulder's height.  Wall's edge climbs back from it
  ##         (`edgeWall`).  So arm carried across seam is held to men's edge before it crosses.  In
  ##         50 walks of left to left above, 4 of 96 crossings landed past give with step.  None
  ##         of 109 did with slope, measured 2026-10-12.
  ##       Cost: wall leans on arm inside shoulder's edge, on wedge beside seam.  Wedge is 9.5
  ##           degrees of meridian wide and 8.6 deep at seam, measured 2026-10-12.  Law holds
  ##           wedge's width, and its climb across it (`tests/test_rigid.nim`).
  ##     Step at 180 is left as shoulder's edge has it.  It runs from plumb into trunk.  Free arm
  ##         hangs about thirteen degrees out of plumb, against flank.  It hangs five inside men's
  ##         edge, where wall never acts.  Of 300 walks of three holds at torso and 200 of two
  ##         above, none stops at arm just past seam at 180.  Walks ran from every distance, and
  ##         all were measured 2026-10-12.
  ##       Wall's edge climbing back from it at `SLOPE_SEAM` would lean on arms in front of plumb.
  ##       It would do so over up to 42 degrees of meridian, and would move holds at torso.  So
  ##           laid, left to right low leapt 180 mm where it leaps 137, measured 2026-10-11.
  for who in Body:
    let axes = couple.chestStance(who).toAxes
    for arm in Arm:
      let
        arm_rig = couple.who[who].arm[arm]
        shoulder_point = pointOrigin(arm_rig.link[Limb.Upper])
        elbow_point = pointAlong(arm_rig.link[Limb.Upper], couple.rig.upper)
        upper_arm = ownTerms(axes, arm, elbow_point) - ownTerms(axes, arm, shoulder_point)
        direction = unit(upper_arm).get  # Link of length rig gives it; C read: one test, 24 bytes.
      var back: Vector = (0.0, 0.0, 0.0)
      let
        extend = Radians(arcsin(clamp(-direction.y, -1.0, 1.0)))
        across = Radians(arcsin(clamp(-direction.x, -1.0, 1.0)))
        extend_range = couple.rig.range[Dof.Extend]
        across_range = couple.rig.range[Dof.Across]
        lean_extend = extend - (extend_range.upper - extend_range.ease_upper)
        lean_across = across - (across_range.upper - across_range.ease_upper)
        out_extend = extend - extend_range.upper
        out_across = across - across_range.upper
        polar = toPolar(direction)
        out_edge = polar.θ - edgeWall(polar.φ)
      # Lean through ease is comfort, which plan already holds when couple are steered.
      # Wall past end is range, and holds always.
      #   Across is arcsin, ninety degrees at most, so human cap of 130 and its ease from 110
      #       never bind (`rig.ACROSS_UPPER`).  Branches of across stay for rig whose cap is lower:
      #       routine is correct for each rig it takes (Article IV.8).
      if lean_extend > Radians(0.0) and not couple.is_steered:
        back = back + cross(direction, (0.0, 1.0, 0.0)) * (SWING_LEAN * float(lean_extend))
      if lean_across > Radians(0.0) and not couple.is_steered:
        back = back + cross(direction, (1.0, 0.0, 0.0)) * (SWING_LEAN * float(lean_across))
      if out_extend > Radians(0.0):
        back = back + cross(direction, (0.0, 1.0, 0.0)) * (SHOULDER_BACK * float(out_extend))
      if out_across > Radians(0.0):
        back = back + cross(direction, (1.0, 0.0, 0.0)) * (SHOULDER_BACK * float(out_across))
      # Edge has no ease, since no source gives width of one.  Its wall holds at its give
      #     what swing's end holds at its own, ease and wall together.  It holds no more past it,
      #     where judge has stopped walk.  Pole's far end lies on every meridian, and no way back
      #     from it is nearer.  Arm there is left to judge.
      let
        give_extend = GIVE * extend_range.ease_upper
        held = SWING_LEAN * float(extend_range.ease_upper + give_extend) +
            SHOULDER_BACK * float(give_extend)
        toward_pole = cross(direction, AXES_MEAN[2])
      if out_edge > Radians(0.0) and dot(toward_pole, toward_pole) > SINE_PARALLEL * SINE_PARALLEL:
        # Damp critically on upper arm's own inertia, so arm meeting wall rests on it.
        #   Arm is not thrown back.
        #   Angular velocity is pseudovector, so left arm's is mirrored, as torque is below.
        let
          axis = unit(toward_pole).get  # Guarded: reaches `SINE_PARALLEL`.
          spin_world = asWorld(engine.spinOf(arm_rig.link[Limb.Upper])) -
              asWorld(engine.spinOf(couple.who[who].chest))
          spin_body: Vector = (dot(spin_world, axes.right), dot(spin_world, axes.fore),
                               spin_world.z)
          spin: Vector = (if arm == Arm.Left: (x: spin_body.x, y: -spin_body.y, z: -spin_body.z)
                          else: spin_body)
          damping = 2.0 * sqrt(held / float(GIVE_EDGE) * inertiaUpper(couple.rig))
          push = held * min(1.0, out_edge / GIVE_EDGE) - damping * dot(spin, axis)
        if push > 0.0: back = back + axis * push
      # Exact: nought where no term above added torque.
      if back.x != 0.0 or back.y != 0.0 or back.z != 0.0:
        # Torque is pseudovector.  Mirrored frame is left handed, so cross product
        #     worked out in it comes back negated.  Un-mirroring it as plain vector
        #     gives exactly minus what is wanted.  That turns correction into shove.
        let own: Vector = (if arm == Arm.Left: (x: back.x, y: -back.y, z: -back.z)
                        else: back)
        engine.twistBy(
          arm_rig.link[Limb.Upper],
          asEngine(axes.right * own.x + axes.fore * own.y + (0.0, 0.0, own.z)),
          should_wake = true,
        )


const  #  Set torque that turns elbow down, and bounds under which arm gives it no turn.
  ELBOW_DOWN = 1.0  ## Set newton metres elbow is turned down by: upper arm's
    ##     weight about that line.  It acts at half its lever, two kilograms at five centimetres.
    ##   At nought, elbow is expected to wander between moments.  At nought, arms are also
    ##       expected to rest twisted to keep wrists straight.
    ##     Elbow's leap and arms' twist at nought, two and this are unmeasured on current rig.
  LINE_SHORTEST = Metres(0.01)
    ## Bound distance of wrist from shoulder under which arm gives elbow no line to turn about.
    ##   Chosen, and unmeasured.
  OFFSET_SHORTEST = Metres(0.01)
    ## Bound distance of elbow from that line under which elbow has no way off it to turn.
    ##   Chosen, and unmeasured.
  SINE_UPRIGHT = 0.01
    ## Bound sine of that line off vertical under which down gives elbow no way to turn.
    ##   Chosen, and unmeasured.


proc elbowDown(couple: Couple) =
  ## Turn each elbow toward hanging below line from shoulder to wrist.
  ##   Arm has no weight here, so nothing else chooses where elbow swivels about that line.
  ##     Left alone, it wanders (`ELBOW_DOWN`).
  ##   This is what weight does to elbow about that line, and nothing else weight does.  It neither
  ##       loads raise nor pulls hand down.
  for who in Body:
    for arm in Arm:
      # Held arm alone: free arm hangs.  Fixed newton metre about its near
      #     vertical line twists it 29 degrees and swings it forward 2.  That is past twist of
      #     15 free couple at rest allows (`test_rigid`).  Measured 2026-11-03.
      if not couple.isHeld(who, arm): continue
      let
        arm_rig = couple.who[who].arm[arm]
        shoulder_point = pointOrigin(arm_rig.link[Limb.Upper])
        elbow_point = pointAlong(arm_rig.link[Limb.Upper], couple.rig.upper)
        wrist_point = pointAlong(arm_rig.link[Limb.Fore], couple.rig.fore)
        line = wrist_point - shoulder_point
      if dot(line, line) < float(LINE_SHORTEST) * float(LINE_SHORTEST): continue
      let
        axis = unit(line).get  # Guarded: reaches `LINE_SHORTEST`.
        offset = (elbow_point - shoulder_point) - axis * dot(elbow_point - shoulder_point, axis)
        down: Vector = (0.0, 0.0, -1.0)
        under = down - axis * dot(down, axis)
      if dot(offset, offset) < float(OFFSET_SHORTEST) * float(OFFSET_SHORTEST): continue
      if dot(under, under) < SINE_UPRIGHT * SINE_UPRIGHT: continue
      let turn = cross(unit(offset).get, unit(under).get)  # Guarded: both reach their bounds.
      engine.twistBy(arm_rig.link[Limb.Upper], asEngine(turn * ELBOW_DOWN), should_wake = true)


const  #  Set torques that turn twist, elbow and wrist back out of their eases.
  TWIST_LEAN = 25.0  ## Set newton metres per radian twist is into its ease: eleven
                     ##     at ease's end.
                     ##   Gentler, at seven, three at end, is under what forty newtons of lift at
                     ##       reach puts on shoulder.
                     ##     How many stills it leaves at their ends is unmeasured on current rig.
                     ##   Passive stiffness of shoulder near end of rotation is about this.
                     ##   Assumed.
  ELBOW_LEAN = 15.0  ## Set same for elbow, whose ease is thirty five degrees: nine
                     ##     at end.
                     ##   Assumed.
  WRIST_LEAN = 6.0  ## Set same for wrist, two at cone.  Hand about it is four and half
                     ##     thousandths, so this rings at six hertz there, well
                     ##     inside step.
                     ##   Assumed.
  SINE_PLANE = 1e-3
    ## Bound sine between two links under which they span no plane for torque to turn in.
    ##   Chosen, and unmeasured.


proc easeOff(couple: Couple) =
  ## Turn each joint engine holds back out of its ease, as `holdSwing` turns
  ##     swing back.
  ##   Engine's limits are walls, and its springs, at one hertz, are nothing.  So
  ##       every joint ran to its end and stayed: twist at ninety through rise and
  ##       at minus seventy after.  Wrist sat at its cone from 0.40 on, and elbow straight.
  ##     Architect: arms are not following comfort.  Comfort is slope inside
  ##         range, free in middle and rising through ease to end.  This is that
  ##         slope, as torque between two links each joint joins.
  for who in Body:
    # Waist, about trunk's up: chest turned back toward square once into ease.
    let
      yaw = asWorld(engine.angleOf(couple.who[who].waist))
      waist = couple.rig.waist
    var square = 0.0
    let (easing_upper, easing_lower) =
      (waist.upper - waist.ease_upper, waist.lower + waist.ease_lower)
    if yaw > easing_upper: square = -WAIST_LEAN * float(yaw - easing_upper)
    elif yaw < easing_lower: square = WAIST_LEAN * float(easing_lower - yaw)
    if square != 0.0:  # Exact: nought where yaw is outside both eases.
      engine.twistBy(couple.who[who].chest, asEngine((0.0, 0.0, square)), should_wake = true)
    let axes = couple.chestStance(who).toAxes
    for arm in Arm:
      let arm_rig = couple.who[who].arm[arm]
      # Collarbone, each hinge about its own axis in world.  Girdle is turned back
      #     toward tape once into ease, chest taking reaction.
      for k in Collar:
        let
          collar_range = collarRange(couple.rig, arm, k)
          angle = asWorld(engine.angleOf(arm_rig.swing[k]))
          axis = (if k == Collar.Fore: (0.0, 0.0, 1.0) else: axes.fore)
        var back = 0.0
        if angle > collar_range.upper - collar_range.ease_upper:
          back = -COLLAR_LEAN * float(angle - (collar_range.upper - collar_range.ease_upper))
        elif angle < collar_range.lower + collar_range.ease_lower:
          back = COLLAR_LEAN * float((collar_range.lower + collar_range.ease_lower) - angle)
        if back != 0.0:  # Exact: nought where hinge is outside both eases.
          engine.twistBy(arm_rig.girdle, asEngine(axis * back), should_wake = true)
          engine.twistBy(couple.who[who].chest, asEngine(axis * -back), should_wake = true)
    for arm in Arm:
      let
        arm_rig = couple.who[who].arm[arm]
        shoulder_point = pointOrigin(arm_rig.link[Limb.Upper])
        elbow_point = pointAlong(arm_rig.link[Limb.Upper], couple.rig.upper)
        wrist_point = pointAlong(arm_rig.link[Limb.Fore], couple.rig.fore)
        tip_point = pointAlong(arm_rig.link[Limb.Palm], couple.rig.hand)
        # Links, each of length rig gives it.
        upper_direction = unit(elbow_point - shoulder_point).get
        fore_direction = unit(wrist_point - elbow_point).get
        hand_direction = unit(tip_point - wrist_point).get
      # Twist, about arm's own line, as engine reads it.  Left is same joint, not mirrored
      #     here, so its range is mirrored (`twistRange`).
      let
        twist_range = twistRange(couple.rig, arm)
        twist_angle = asWorld(engine.twistAngleOf(arm_rig.shoulder))
      var back = 0.0
      if twist_angle > twist_range.upper - twist_range.ease_upper:
        back = -TWIST_LEAN * float(twist_angle - (twist_range.upper - twist_range.ease_upper))
      elif twist_angle < twist_range.lower + twist_range.ease_lower:
        back = TWIST_LEAN * float((twist_range.lower + twist_range.ease_lower) - twist_angle)
      if back != 0.0:  # Exact: nought where twist is outside both eases.
        engine.twistBy(
          arm_rig.link[Limb.Upper],
          asEngine(upper_direction * back),
          should_wake = true,
        )
      # Elbow, about its hinge.  Rotating forearm toward upper arm closes nothing
      #     that is already straight.  Only far end has ease.
      let
        bend = asWorld(engine.angleOf(arm_rig.elbow))
        over_bend = bend -
            (couple.rig.range[Dof.Bend].upper - couple.rig.range[Dof.Bend].ease_upper)
      if over_bend > Radians(0.0):
        let normal = cross(upper_direction, fore_direction)
        if dot(normal, normal) > SINE_PLANE * SINE_PLANE:
          let torque = unit(normal).get * (ELBOW_LEAN * float(over_bend))  # Guarded: `SINE_PLANE`.
          engine.twistBy(arm_rig.link[Limb.Fore], asEngine(torque * -1.0), should_wake = true)
          engine.twistBy(arm_rig.link[Limb.Upper], asEngine(torque), should_wake = true)
      # Wrist, its cone: hand turned back toward forearm's line.
      let
        cone = asWorld(engine.coneAngleOf(arm_rig.wrist))
        over_cone = cone - (couple.rig.range[Dof.Wrist].upper -
                           couple.rig.range[Dof.Wrist].ease_upper)
      if over_cone > Radians(0.0):
        let normal = cross(fore_direction, hand_direction)
        if dot(normal, normal) > SINE_PLANE * SINE_PLANE:
          let torque = unit(normal).get * (WRIST_LEAN * float(over_cone))  # Guarded: `SINE_PLANE`.
          engine.twistBy(arm_rig.link[Limb.Palm], asEngine(torque * -1.0), should_wake = true)
          engine.twistBy(arm_rig.link[Limb.Fore], asEngine(torque), should_wake = true)

type Matrix* = array[3, array[3, float]]  ## Define turn as three columns: its frame's axes.


func times(a, b: Matrix): Matrix =
  ## Multiply matrices of turn, i.e. turn by `b`, then by `a`.
  ##   Reached by `plan.nim`, through `{.all.}`.
  for i in 0..2:
    for j in 0..2:
      for k in 0..2:
        result[i][j] += a[i][k] * b[k][j]


func transposed(a: Matrix): Matrix =
  ## Transpose matrix of turn, i.e. its inverse.
  ##   Reached by `plan.nim`, through `{.all.}`.
  for i in 0..2:
    for j in 0..2:
      result[i][j] = a[j][i]

const ANGLE_LEAST = 1e-12
  ## Bound radians under which `turnAbout` turns by none, and gives identity.
  ##   Under tolerance, and kept so: planner meets angles between two thousands of times each
  ##       record.  Its path follows which side each falls (`PROVENANCE.md`, Rules deferred).


func turnAbout(v: array[3, float]): Matrix =
  ## Build Rodrigues matrix: turn about `v` by its length.
  ##   Reached by `plan.nim`, through `{.all.}`.
  let angle = sqrt(v[0] * v[0] + v[1] * v[1] + v[2] * v[2])
  result = [[1.0, 0, 0], [0.0, 1, 0], [0.0, 0, 1]]
  if angle < ANGLE_LEAST: return
  let
    k = [v[0] / angle, v[1] / angle, v[2] / angle]
    skew: Matrix = [[0.0, -k[2], k[1]], [k[2], 0.0, -k[0]], [-k[1], k[0], 0.0]]
    square = times(skew, skew)
  for i in 0..2:
    for j in 0..2:
      result[i][j] += sin(angle) * skew[i][j] + (1.0 - cos(angle)) * square[i][j]


func toQuaternion(r: Matrix): engine.Quaternion =
  ## Read matrix of turn as engine's quaternion: its columns are its frame, in its own terms.
  toQuaternion(
    Vector((r[0][0], r[1][0], r[2][0])),
    Vector((r[0][1], r[1][1], r[2][1])),
    Vector((r[0][2], r[1][2], r[2][2])),
  )

const MATRIX_REST: Matrix = [[1.0, 0.0, 0.0], [0.0, -1.0, 0.0], [0.0, 0.0, -1.0]]
  ## Hold upper arm's frame at rest in body's terms, columns right, back, down (`restFrame`).
  ##   Reached by `plan.nim`, through `{.all.}`.

const  #  Lay out plan's numbers: where each freedom sits, and how hard wrist is steered.
  INDEX_APART* = 0  ## Locate where plan holds how far apart dancers' axes stand, along lead's fore.
  INDEX_SIDEWAYS* = INDEX_APART + 1
    ## Locate where plan holds follow's place across lead's fore: held nought.
  WAIST_FIRST = INDEX_SIDEWAYS + 1
    ## Locate where plan holds lead's waist, then follow's (`indexWaist`).
  ARM_FIRST = WAIST_FIRST + enumLen(Body)
    ## Locate where plan holds freedoms of lead's left arm, other arms after it (`indexArm`).
    ##   Reached by `plan.nim` and `test_plan.nim`, through `{.all.}`.
  DEPTH_FIRST = ARM_FIRST + enumLen(Body) * enumLen(Arm) * enumLen(FreedomArm)
    ## Locate where plan holds depth of grip of lead's left hand, after every arm's freedoms.
    ##   Reached by `plan.nim`, through `{.all.}`.
  SIZE* = DEPTH_FIRST + enumLen(Body) * enumLen(Arm)
    ## Count plan's freedoms: apart, sideways, two waists, four arms, and how deep each hand holds.
  FREEDOMS_SHOULDER* = [FreedomArm.ShoulderX, FreedomArm.ShoulderY, FreedomArm.ShoulderZ]
    ## List shoulder's turn vector, x first.
  FREEDOMS_WRIST* = [FreedomArm.WristX, FreedomArm.WristY, FreedomArm.WristZ]
    ## List wrist's turn vector, x first.
  WRIST_STEER* = 3.0
    ## Scale wrist spring over every other joint's.
    ##   Palm is lightest link, and spring in hertz holds it by that.
    ##   So hand at others' rate trails plan.


func order(who: Body, arm: Arm): int {.inline.} =  # Used in `plan.nim`.
  ## Give arm's place in plan's order: lead's left, lead's right, follow's left, follow's right.
  ##   Only number of arm, since plan lays out each run of its own in this order.
  ##     Freedoms and depths of plan follow it (`indexArm`, `indexDepth`).
  ##     So do capsules of plan (`plan.toCapsules`).
  enumLen(Arm) * ord(who) + ord(arm)

func indexWaist*(who: Body): int {.inline.} = WAIST_FIRST + ord(who)
  ## Locate where plan holds dancer's waist.


func indexArm*(who: Body, arm: Arm, freedom: FreedomArm): int {.inline.} =
  ## Locate where plan holds one freedom of one arm.
  ARM_FIRST + enumLen(FreedomArm) * order(who, arm) + ord(freedom)

func indexDepth*(who: Body, arm: Arm): int {.inline.} = DEPTH_FIRST + order(who, arm)
  ## Locate where plan holds how deep arm's hand holds.


func turnVector(
  plan: openArray[float], who: Body, arm: Arm, freedoms: array[3, FreedomArm]
): array[3, float] {.inline, noinit.} =  # Every element written. Used in `plan.nim`.
  ## Read turn vector plan holds for one ball of arm, at `FREEDOMS_SHOULDER` or `FREEDOMS_WRIST`.
  ##   Emitted C read: static inline in each caller, each element written once, plan not copied.
  for k, freedom in freedoms: result[k] = plan[indexArm(who, arm, freedom)]


proc steer*(couple: var Couple, plan: openArray[float], hertz: float) =
  ## Aim every joint's spring at planned pose: waists, collarbones, shoulders,
  ##     elbows, wrists.
  ##   Plan is laid out as `indexWaist` and `indexArm` locate it.
  ##   Plan's depths, after arms, set how deep each hand holds.  Each tie moves there, and
  ##       each held hand reshapes to its grip (`setTie`).
  couple.is_steered = true
  for who in Body:
    engine.aimHinge(couple.who[who].waist, asEngine(Radians(plan[indexWaist(who)])))
    engine.stiffenHinge(couple.who[who].waist, cfloat(hertz))
    for arm in Arm:
      let
        protract = plan[indexArm(who, arm, FreedomArm.CollarFore)]
        elevate = plan[indexArm(who, arm, FreedomArm.CollarUp)]
        arm_rig = couple.who[who].arm[arm]
      engine.aimHinge(arm_rig.swing[Collar.Fore], asEngine(Radians(side(arm) * protract)))
      engine.aimHinge(arm_rig.swing[Collar.Up], asEngine(Radians(-side(arm) * elevate)))
      for k in Collar: engine.stiffenHinge(arm_rig.swing[k], cfloat(hertz))
      let shoulder_turn = times(
        transposed(MATRIX_REST),
        times(turnAbout(turnVector(plan, who, arm, FREEDOMS_SHOULDER)), MATRIX_REST),
      )
      engine.aimBall(arm_rig.shoulder, toQuaternion(shoulder_turn))
      engine.stiffenBall(arm_rig.shoulder, cfloat(hertz))
      engine.aimHinge(arm_rig.elbow, asEngine(Radians(plan[indexArm(who, arm, FreedomArm.Elbow)])))
      engine.stiffenHinge(arm_rig.elbow, cfloat(hertz))
      let wrist_turn = toQuaternion(turnAbout(turnVector(plan, who, arm, FREEDOMS_WRIST)))
      engine.aimBall(arm_rig.wrist, wrist_turn)
      engine.stiffenBall(arm_rig.wrist, cfloat(hertz * WRIST_STEER))
  if plan.len >= SIZE:
    for who in Body:
      for arm in Arm: couple.depth[who][arm] = Metres(plan[indexDepth(who, arm)])
  for i in 0..<couple.links.len: setTie(couple, i)


func turnVector(r: Matrix): array[3, float] =
  ## Get turn's axis scaled by its angle: inverse of `turnAbout`.
  let
    cosine = clamp((r[0][0] + r[1][1] + r[2][2] - 1.0) / 2.0, -1.0, 1.0)
    angle = arccos(cosine)
  if isNought(angle, TAU): return [0.0, 0.0, 0.0]
  if angle > PI - SINE_PARALLEL:  # Sine of angle there is under bound of one line.
    # Half turn: axis from diagonal.
    let axis = [sqrt(max(0.0, (r[0][0] + 1.0) / 2.0)),
                sqrt(max(0.0, (r[1][1] + 1.0) / 2.0)),
                sqrt(max(0.0, (r[2][2] + 1.0) / 2.0))]
    var signed = axis
    if r[0][1] < 0.0: signed[1] = -signed[1]
    if r[0][2] < 0.0: signed[2] = -signed[2]
    return [signed[0] * angle, signed[1] * angle, signed[2] * angle]
  let scale = angle / (2.0 * sin(angle))
  [(r[2][1] - r[1][2]) * scale, (r[0][2] - r[2][0]) * scale, (r[1][0] - r[0][1]) * scale]


proc axesInBody(couple: Couple, who: Body, link: engine.BodyId): Matrix =
  ## Read link's own three axes as columns, in its dancer's chest terms.
  let
    axes = couple.chestStance(who).toAxes
    origin = pointOrigin(link)
  for j in 0..2:
    # Link's local axes are engine's; project's are turned from them (`asEngine`).
    let
      local = [engine.initVector(1, 0, 0), engine.initVector(0, 1, 0),
               engine.initVector(0, 0, 1)][j]
      world = asWorld(engine.pointOf(link, local)) - origin
      own: Vector = (dot(world, axes.right), dot(world, axes.fore), world.z)
    result[0][j] = own.x
    result[1][j] = own.y
    result[2][j] = own.z


proc poseVector*(couple: Couple): array[SIZE, float] =
  ## Read couple's pose off engine in planner's own terms (`plan.Plan`).
  ##   Order is apart, sideways, two waists, then each arm's collarbone, shoulder, elbow and wrist.
  ##   Depth each hand holds follows, as last set, and not read off engine.
  let
    one = couple.stance[Body.One].toAxes.origin
    two = couple.stance[Body.Two].toAxes.origin
  # Lead stands at origin facing along y in every planned turn.  So plan's apart and
  #     sideways are follow's place in those terms.
  result[INDEX_APART] = two.y - one.y
  result[INDEX_SIDEWAYS] = two.x - one.x
  for who in Body:
    result[indexWaist(who)] = float(asWorld(engine.angleOf(couple.who[who].waist)))
    for arm in Arm:
      let
        arm_rig = couple.who[who].arm[arm]
        protract = side(arm) * float(asWorld(engine.angleOf(arm_rig.swing[Collar.Fore])))
        elevate = -side(arm) * float(asWorld(engine.angleOf(arm_rig.swing[Collar.Up])))
        girdle_turn = (block:
          let
            (cu, su) = (cos(side(arm) * protract), sin(side(arm) * protract))
            (cf, sf) = (cos(-side(arm) * elevate), sin(-side(arm) * elevate))
            about_up: Matrix = [[cu, -su, 0.0], [su, cu, 0.0], [0.0, 0.0, 1.0]]
            about_fore: Matrix = [[cf, 0.0, sf], [0.0, 1.0, 0.0], [-sf, 0.0, cf]]
          times(about_up, about_fore))
        upper = axesInBody(couple, who, arm_rig.link[Limb.Upper])
        forearm = axesInBody(couple, who, arm_rig.link[Limb.Fore])
        hand = axesInBody(couple, who, arm_rig.link[Limb.Palm])
        shoulder_turn = times(transposed(girdle_turn), times(upper, transposed(MATRIX_REST)))
        wrist_turn = times(transposed(forearm), hand)
        shoulder_vector = turnVector(shoulder_turn)
        wrist_vector = turnVector(wrist_turn)
      result[indexArm(who, arm, FreedomArm.CollarFore)] = protract
      result[indexArm(who, arm, FreedomArm.CollarUp)] = elevate
      for k, freedom in FREEDOMS_SHOULDER: result[indexArm(who, arm, freedom)] = shoulder_vector[k]
      result[indexArm(who, arm, FreedomArm.Elbow)] = float(asWorld(engine.angleOf(arm_rig.elbow)))
      for k, freedom in FREEDOMS_WRIST: result[indexArm(who, arm, freedom)] = wrist_vector[k]
  for who in Body:
    for arm in Arm: result[indexDepth(who, arm)] = float(couple.depth[who][arm])


type ArmPlacing* = object  ## Define where one arm's five bodies stand, in world.
  root*, shoulder*, elbow*, wrist*: Vector
  collar*, girdle*, upper*, fore*, palm*: Matrix
    ## Hold each body's own three axes as columns, in world.
    ##   They are what engine's turn of it carries its local x, y and z onto.
  depth*: Metres  ## Measure how far past wrist hand holds.


proc placeBodies*(
  couple: var Couple, chests: array[Body, Stance], arms: array[Body, array[Arm, ArmPlacing]]
) =
  ## Stand couple where plan has them, every body at once, before anything is stepped:
  ##     couple start where plan starts, rather than walking there from arms hanging.

  func toQuaternionEngine(m: Matrix): engine.Quaternion =
    ## Read matrix of turn as engine's quaternion, its columns being frame's axes.
    ##   Columns rounded to engine's single precision first, where aim reckons in double
    ##       (`toQuaternion` of `Matrix`).
    ##   TODO: Reckon both in double?  Moves last bits of every placing, so every recording.
    ##     Evidence needed: whether any answer moves past its bits.
    toQuaternion(
      asEngine((m[0][0], m[1][0], m[2][0])),
      asEngine((m[0][1], m[1][1], m[2][1])),
      asEngine((m[0][2], m[1][2], m[2][2])),
    )

  for who in Body:
    let axes = chests[who].toAxes
    engine.place(couple.who[who].chest, asPlace(axes.origin), standing(axes))
    for arm in Arm:
      let
        placing = arms[who][arm]
        arm_rig = couple.who[who].arm[arm]
      engine.place(arm_rig.collar, asPlace(placing.root), placing.collar.toQuaternionEngine)
      engine.place(arm_rig.girdle, asPlace(placing.shoulder), placing.girdle.toQuaternionEngine)
      engine.place(
        arm_rig.link[Limb.Upper],
        asPlace(placing.shoulder),
        placing.upper.toQuaternionEngine,
      )
      engine.place(
        arm_rig.link[Limb.Fore],
        asPlace(placing.elbow),
        placing.fore.toQuaternionEngine,
      )
      engine.place(
        arm_rig.link[Limb.Palm],
        asPlace(placing.wrist),
        placing.palm.toQuaternionEngine,
      )
      couple.depth[who][arm] = placing.depth
  for i in 0..<couple.links.len: setTie(couple, i)


proc standAt*(
  couple: var Couple,
  stances: array[Body, Stance],
  chests: array[Body, Stance],
  arms: array[Body, array[Arm, ArmPlacing]],
) =
  ## Stand couple at one planned moment, nothing moving: hips at `stances`.
  ##   Chests and arms stand where plan places them (`walk.replay`).
  couple.stance = stances
  for who in Body:
    let axes = stances[who].toAxes
    engine.place(couple.who[who].trunk, asPlace(axes.origin), standing(axes))
  couple.placeBodies(chests, arms)
  let still = asEngine((0.0, 0.0, 0.0))
  for who in Body:
    for body in [couple.who[who].trunk, couple.who[who].chest]:
      engine.setSpin(body, still)
      engine.setDrift(body, still)
    for arm in Arm:
      let arm_rig = couple.who[who].arm[arm]
      for body in [arm_rig.collar, arm_rig.girdle, arm_rig.link[Limb.Upper],
                   arm_rig.link[Limb.Fore], arm_rig.link[Limb.Palm]]:
        engine.setSpin(body, still)
        engine.setDrift(body, still)


proc stepOnce(couple: var Couple) =
  ## Run engine one step, carrying hands toward their band unless plan steers joints (`steer`).
  if not couple.is_steered:
    carry(couple)
  holdSwing(couple)
  if not couple.is_steered:
    elbowDown(couple)
    easeOff(couple)
  engine.step(couple.world, cfloat(1.0 / HERTZ), SUBSTEPS)


proc advance*(couple: var Couple, steps: int) =
  ## Run engine on, carrying hands toward their band all through.
  for _ in 1..steps: stepOnce(couple)


proc settle*(couple: var Couple) =
  ## Let first pose come to rest before anything is read off it.
  ##   Read where each joined hand settled, which is where its rise starts.
  advance(couple, SETTLE)
  couple.rest_tip = @[]
  for link in couple.links:
    var tip: array[2, Metres]
    for k in 0..1:
      tip[k] = Metres(pointCarried(couple, link.ends[k].body, link.ends[k].arm).z)
    couple.rest_tip.add tip


proc turn*(couple: var Couple, who: Body, by: TurnsSimulation, steps: int) =
  ## Turn one dancer on their own spot, anticlockwise seen from above.
  ##   Stance is carried along step by step rather than set at end.  Swing is read
  ##       in dancer's own terms.  So leaving stance behind for whole move judges
  ##       every arm against frame dancer has already left.
  let rate = float(toRadians(by)) * HERTZ / float(steps)  # Radians per second, as engine spins.
  engine.setSpin(couple.who[who].trunk, asEngine((0.0, 0.0, rate)))
  for _ in 1..steps:
    stepOnce(couple)
    couple.stance = turned(couple.stance, who, by / float(steps))
  engine.setSpin(couple.who[who].trunk, asEngine((0.0, 0.0, 0.0)))


proc armPoseNow*(couple: Couple, who: Body, arm: Arm): ArmPose =
  ## Read four points of one arm, joined or not.
  ##   Every arm, not only ones holding: arm hanging free is still arm.
  ##     Anything drawing couple has to draw it.
  let arm_rig = couple.who[who].arm[arm]
  ArmPose(
    shoulder: pointOrigin(arm_rig.link[Limb.Upper]),
    elbow: pointOrigin(arm_rig.link[Limb.Fore]),
    wrist: pointOrigin(arm_rig.link[Limb.Palm]),
    join: join(couple, who, arm),
  )


proc jointsNow*(
  couple: Couple, who: Body, arm: Arm
): tuple[swings: Joints, twist_angle, bend_angle, wrist_angle: Radians] =
  ## Get what one arm's joints read: three swings worked off its pose.
  ##   Three more are those engine states its own joints in.
  let arm_rig = couple.who[who].arm[arm]
  (joints(couple.chestStance(who), arm, couple.armPoseNow(who, arm)),
   asWorld(engine.twistAngleOf(arm_rig.shoulder)), asWorld(engine.angleOf(arm_rig.elbow)),
   asWorld(engine.coneAngleOf(arm_rig.wrist)))


proc ends*(couple: Couple, shape: Shape): tuple[a, z: Vector] =
  ## Find where one capsule's segment lies in world now.
  ##   Asked of engine rather than worked out from stance.  So drawing cannot
  ##       drift from what is being simulated.
  (asWorld(engine.pointOf(shape.body, shape.a)), asWorld(engine.pointOf(shape.body, shape.z)))


proc poseLink*(couple: Couple, i: int): Pose =
  ## Read where one connection's two arms lie, and what engine says their joints read.
  for k in 0..1:
    let
      hand = couple.links[i].ends[k]
      arm_rig = couple.who[hand.body].arm[hand.arm]
    result.arms[k] = couple.armPoseNow(hand.body, hand.arm)
    result.twist[k] = asWorld(engine.twistAngleOf(arm_rig.shoulder))
    result.bend[k] = asWorld(engine.angleOf(arm_rig.elbow))
    result.wrist[k] = asWorld(engine.coneAngleOf(arm_rig.wrist))
  result.apart = asWorldLength(engine.partedBy(couple.ties[i]))

const OVERLAP_NONE* = (depth: Metres(0.0), met: Stop.None, whose: none(Hand))
  ## Hold overlap of couple where no link touches anything.


proc deepest*(couple: Couple): Overlap =
  ## Find deepest any link of any arm sits in anything, by engine's own manifolds.
  ##   Say whether that is body or arm, and whose arm it is.
  ##   None where no link touches anything.
  ##   Asked whatever hands are doing: hold that stands with arm through body
  ##       is not hold couple have.  Before this, only hands parting said so.
  ##   Every arm, held or free.  Free arm crushed between two torsos is arm
  ##       through body as much as held one.  Asking only held arms let couple
  ##       stand with free arm inside partner and call it holding.
  result = OVERLAP_NONE
  # Every arm's three links, and every shoulder girdle.  Girdle squeezed between
  #     two torsos is shoulder through body.  Every slot is written, in this order.
  var
    mine: array[enumLen(Body) * enumLen(Arm) * (enumLen(Limb) + 1),
                tuple[body: engine.BodyId, hand: Hand]]
    k = 0
  for who in Body:
    for arm in Arm:
      for limb in Limb:
        mine[k] = (couple.who[who].arm[arm].link[limb], (body: who, arm: arm))
        inc k
      mine[k] = (couple.who[who].arm[arm].girdle, (body: who, arm: arm))
      inc k
  # One loop for each axis of data: own link, contact, dancer, arm.
  # Split would hide its shape.
  var seen: seq[engine.Touch]  # One buffer for every body, grown to largest room asked.
  for (me, hand) in mine:
    # Room for every contact body has.  Asked with room for eight, forearm
    #     touching nine things had its deepest dropped unseen.  Two forearms then
    #     stood 22 mm through each other with nothing said.
    let room = max(1, int(engine.touchRoom(me)))
    if seen.len < room: seen.setLen(room)
    let touch_count = engine.touches(me, addr seen[0], cint(room))
    for touch_index in 0..<touch_count:
      let other = (if engine.bodyOf(seen[touch_index].shape_id_a) == me:
                     engine.bodyOf(seen[touch_index].shape_id_b)
                   else: engine.bodyOf(seen[touch_index].shape_id_a))
      var is_trunk = false
      for who in Body:
        if other == couple.who[who].chest:
          is_trunk = true
        for arm in Arm:
          if other == couple.who[who].arm[arm].girdle:
            is_trunk = true
      let folds = cast[ptr UncheckedArray[engine.Manifold]](seen[touch_index].manifolds)
      for manifold_index in 0..<seen[touch_index].manifold_count:
        for point_index in 0..<folds[manifold_index].point_count:
          let depth = -asWorldLength(folds[manifold_index].points[point_index].separation)
          if depth > result.depth:
            result = (depth, (if is_trunk: Stop.Through else: Stop.Arms), some(hand))


func freedom(joint_range: Range, value: Radians, as_both_ends: bool): float =
  ## Measure how far value sits from nearer end of range, in that end's ease.
  ##   Not `margin`: margin counts stop with no ease as costing nothing to lean
  ##       on.  So straight elbow reads infinitely comfortable.  Choosing where to
  ##       stand asks what arm is free to do.  Straight elbow cannot straighten
  ##       further however painless it is, so both ends count here.
  let
    ease_lower = if joint_range.ease_lower > Radians(0.0): joint_range.ease_lower
                 else: joint_range.ease_upper
    ease_upper = if joint_range.ease_upper > Radians(0.0): joint_range.ease_upper
                 else: joint_range.ease_lower
  result = (joint_range.upper - value) / ease_upper
  if as_both_ends:
    result = min(result, (value - joint_range.lower) / ease_lower)


func roomAt*(couple: Couple, pose: Pose, i: int): float =
  ## Measure how free this connection's tightest joint still is to move either way.
  ##   Read off engine's own joints rather than off pose again.  Swing is left out,
  ##       since engine was never given it.  Wrist's range is cone, so its
  ##       nought is middle of it and only its edge counts.
  result = Inf
  for k in 0..1:
    let turning = twistRange(couple.rig, couple.links[i].ends[k].arm)
    result = min(result, freedom(turning, pose.twist[k], as_both_ends = true))
    result = min(result, freedom(couple.rig.range[Dof.Bend], pose.bend[k], as_both_ends = true))
    result = min(result, freedom(couple.rig.range[Dof.Wrist], pose.wrist[k], as_both_ends = false))


func restStance*(apart: Metres, is_away = false): array[Body, Stance] =
  ## Find where couple start.
  ##   Same-name pair is built Face-to-back, where its two connections run parallel and cross
  ##       nothing.  Face to face they cross, one over other (rule 31).
  result = standFaceToFace(apart)
  if is_away: result = turned(result, Body.Two, 0.5'turnsSimulation)


func isPastEdge(stance: Stance, arm: Arm, pose: ArmPose): bool =
  ## Decide whether upper arm lies past shoulder's edge by more than its give, `GIVE_EDGE`.
  outside(stance.toAxes, arm, pose).angle > GIVE_EDGE


proc stoppedBy*(
  couple: Couple, i: int, pose: Pose, deep: Overlap
): tuple[why: Stop, whose: Option[Hand]] =
  ## Find what stops this connection here, if anything does, and at whose arm; none where nothing
  ##     does.
  ##   Reads connection's `pose` (`poseLink`) and couple's deepest contact (`deepest`) as caller
  ##       read them.  That holds, since engine stands still while one moment or still is judged.
  ##   Swing is asked first and whatever hands are doing, because engine was never
  ##       given it.  Nothing else in model holds extension or adduction.  So asking
  ##       only once hands had parted left them unheld through every hold that stood.
  ##     Swing is also upper arm past shoulder's edge by more than its give (`shoulder`).
  ##   Everything else engine itself enforces, so it can only be reached by hands
  ##       coming apart.  Then engine's own joints say which gave.
  ##   Arm through body or arm is named by its own hand, held or free (`deepest`).  Span
  ##       names connection's first hand: two arms together fall short, and neither alone.
  for k in 0..1:
    let
      hand = couple.links[i].ends[k]
      stance = couple.chestStance(hand.body)
      arm_joints = joints(stance, hand.arm, pose.arms[k])
    # Across never passes human cap (`holdSwing` says why), and is read for each rig all same.
    if margin(couple.rig.range[Dof.Extend], arm_joints.extend) < -GIVE or
        margin(couple.rig.range[Dof.Across], arm_joints.across) < -GIVE or
        isPastEdge(stance, hand.arm, pose.arms[k]):
      return (Stop.Swing, some(hand))
  if deep.depth > THROUGH:
    return (deep.met, deep.whose)
  if pose.apart <= PARTED:
    return (Stop.None, none(Hand))
  for k in 0..1:
    let
      hand = couple.links[i].ends[k]
      twist_range = twistRange(couple.rig, hand.arm)
    if pose.twist[k] <= twist_range.lower + AT_END or pose.twist[k] >= twist_range.upper - AT_END:
      return (Stop.Twist, some(hand))
    if pose.bend[k] >= couple.rig.range[Dof.Bend].upper - AT_END:
      return (Stop.Elbow, some(hand))
    if pose.wrist[k] >= couple.rig.range[Dof.Wrist].upper - AT_END:
      return (Stop.Wrist, some(hand))
  # What arm is against once hands have parted, if anything, else span.
  if deep.depth > Metres(0.0): (deep.met, deep.whose)
  else: (Stop.Span, some(couple.links[i].ends[0]))


proc stoppedBy*(couple: Couple, i: int): tuple[why: Stop, whose: Option[Hand]] =
  ## Find what stops this connection here, if anything does, and at whose arm.
  ##   Read its pose and deepest contact here (`stoppedBy`).
  stoppedBy(couple, i, poseLink(couple, i), deepest(couple))

proc stopLink*(couple: Couple, i: int): Stop = stoppedBy(couple, i).why
  ## Find what stops this connection here, if anything does.


proc stoppedFree*(couple: Couple): Option[Hand] =
  ## Find whose arm that holds nothing stops couple by swing, if any does.
  ##   Such arm has its upper arm past shoulder's edge by more than its give.
  ##   `stoppedBy` asks same of held arm.
  ##   Free arm is arm as much as held one: wall holds it (`holdSwing`).  Arm hanging
  ##       where no shoulder takes it is pose no couple stand in.
  for who in Body:
    for arm in Arm:
      if couple.isHeld(who, arm): continue
      if isPastEdge(couple.chestStance(who), arm, couple.armPoseNow(who, arm)):
        return some((body: who, arm: arm))
  none(Hand)


const  #  Bound how near couple face, and how far joined hand may sit off its band.
  FACING* = 0.05  ## Bound fraction of way up (`up`), within which couple count as facing.
                 ##   There hands are asked into torso band.  Wound whole turn, couple
                 ##       come back within float of face to face, not to it.
  OVER* = Metres(0.05)
    ## Hold distance joined hand may sit over torso band's top facing, assumed.
    ##   Plans held low carry joined hand to 1.361 m, 11 mm over 1.35.  Same-name chain come round
    ##       to face to face carries its first hand at 1.04 m.  Both figures are report's kept
    ##       readings 2026-11-03.
  SAG* = Metres(0.03)
    ## Hold distance joined hand may sit under its band's edge, once risen.
    ##   Lift is spring against comfort, and not wall.

const  #  Bound where arms cross: elbows apart, and arm on upper arm short of elbow.
  ELBOWS_APART* = Metres(-0.02)
    ## Hold distance each dancer's right elbow keeps to right of left one, along body's right:
    ##     elbows side by side touch, and do not cross over.
  ON_UPPER* = Metres(0.005)
    ## Hold distance within which dancer's arm meets upper arm of their other arm.
  ELBOW_END* = Metres(0.045)
    ## Hold distance before elbow within which other arm may lie on upper arm: one arm's radius.
    ##   There arms cross just before elbow.
    ##   Each dancer's own two arms cross at hands or forearms (Architect, 2026-10-04).  They
    ##       cross up to just before elbow, and their elbows rarely if ever cross over, by same
    ##       ruling.
    ##   Partners' arms are free of rule: crossed half turn lays lead's forearm on follow's upper
    ##       arm.
    ##   Measured 2026-10-04: D02 without rule passes follow's elbows 37 mm.  It lays follow's upper
    ##       arms on each other 9 cm before elbow.
    ##     Crossed half turn stands follow's elbows side by side, 9 to 17 mm past.  It stands
    ##         other forearm 2 to 3 cm before elbow.  A17 and C03 stand it 1 cm before elbow.


proc elbow(couple: Couple, who: Body, arm: Arm): Vector =
  ## Locate elbow in world: where forearm hangs from.
  pointOrigin(couple.who[who].arm[arm].link[Limb.Fore])


proc lineUpper(couple: Couple, who: Body, arm: Arm): tuple[a, z: Vector] =
  ## Get upper arm's line, shoulder to elbow.
  (pointOrigin(couple.who[who].arm[arm].link[Limb.Upper]), couple.elbow(who, arm))


proc lineFore(couple: Couple, who: Body, arm: Arm): tuple[a, z: Vector] =
  ## Get forearm's line, elbow to wrist.
  (couple.elbow(who, arm), pointOrigin(couple.who[who].arm[arm].link[Limb.Palm]))


proc crossing*(couple: Couple): Option[Hand] =
  ## Find whose arm crosses above elbow where one dancer's own arms do.
  ##   That is elbows out of order, or other arm against upper arm short of its elbow's end.
  ##   None where no arms cross.
  for who in Body:
    let axes = couple.chestStance(who).toAxes
    if Metres(dot(couple.elbow(who, Arm.Right) - couple.elbow(who, Arm.Left), axes.right)) <
        ELBOWS_APART:
      return some((body: who, arm: Arm.Right))
  for who in Body:
    for arm in Arm:
      let (upper, other_arm) = (couple.lineUpper(who, arm), armOther(arm))
      for line in [couple.lineUpper(who, other_arm), couple.lineFore(who, other_arm)]:
        let met = closest(upper.a, upper.z, line.a, line.z)
        if Metres(met.gap) - 2.0 * couple.rig.limb < ON_UPPER and
            Metres((1.0 - met.t) * distance(upper.a, upper.z)) > ELBOW_END:
          return some((body: who, arm: arm))
  none(Hand)

proc crossed*(couple: Couple): bool = couple.crossing.isSome
  ## Decide whether arms cross above elbow anywhere.


proc handUnder*(couple: Couple, lower: Metres): Option[tuple[which: int, whose: Hand]] =
  ## Find joined hand carried furthest under `lower` past `SAG`, and connection that holds it.
  ##   None where every joined hand is within.
  ##   One rule for still (`gives`) and walk (`walk.toMoment`).  It reads carried point, as band
  ##       is asked of it (`pointCarried`), and lift's own slack.
  var lowest = lower - SAG
  for i, link in couple.links:
    for hand in link.ends:
      let z = Metres(pointCarried(couple, hand.body, hand.arm).z)
      if z < lowest: (lowest, result) = (z, some((i, hand)))


proc gives*(couple: Couple): Stop =
  ## Find what stops couple's pose here, if anything does.
  ##   It is first connection that gives, or free arm past shoulder's edge.
  ##   It is any arm through body or arm.
  ##   It is joined hands that never reached their band once couple are no longer face to face.
  ##   Couple with nothing held is judged by contact too.  Else two free frames stood Face-to-back
  ##       chest to back would read as holding.  They would read so with follow's arm crushed
  ##       between torsos, since no connection could give.
  ##   Hands under their band are hold at some other height, not this one.  Else still whose
  ##       hands never rose would read as holding.  Card asked over crown would then be
  ##       answered by hold at hip.
  ##     `SAG` is lift's own slack.
  ##     Stop is `Stop.Band`, and not span: hands that sank have not pulled apart.
  ##   Deepest contact is read once, for every connection and for couple.
  let deep = deepest(couple)
  for i in 0..<couple.links.len:
    let why = couple.stoppedBy(i, couple.poseLink(i), deep).why
    if why != Stop.None: return why
  if couple.stoppedFree.isSome: return Stop.Swing
  if deep.depth > THROUGH: return deep.met
  if couple.crossed: return Stop.Crossed
  let is_facing = couple.band == Band.Crown and couple.up <= FACING
  if couple.height >= 1.0 or is_facing:
    let band = couple.bandNow
    if couple.handUnder(band.lower).isSome: return Stop.Band
    # Facing, hands over crown are hold at some other height too.  A09 stood
    #     facing with every hand at 1.90 m, and read as holding.
    if is_facing:
      for link in couple.links:
        for hand in link.ends:
          if Metres(pointCarried(couple, hand.body, hand.arm).z) > band.upper + OVER:
            return Stop.Band
  Stop.None



#[ Pose Strain ]#

proc strainWorst*(couple: Couple): Strain =
  ## Find how near couple's pose is to any end, and where.
  ##   Take worst of every joint of every arm held or free, each waist, and each collarbone's
  ##       two swings.
  ##   Read where laws read: swing off pose in body's own terms.  Twist, bend and
  ##       wrist are read off engine's own joints, twist's ends mirrored for left arm.
  ##   Every arm, not held ones alone.  Free arm shoved to its twist's end by
  ##       partner's trunk is strain couple feel.  Asking held arms alone let
  ##       couple stand with free arm at its end and read as at ease.
  result = Strain(most: 0.0)
  for who in Body:
    let waist = strainRange(couple.rig.waist, asWorld(engine.angleOf(couple.who[who].waist)))
    if waist > result.most:
      result = Strain(most: waist, at: some((who: who, joint: Joint(kind: KindJoint.Waist))))
    for arm in Arm:
      let
        (swings, twist_angle, bend_angle, wrist_angle) = couple.jointsNow(who, arm)
        turning = twistRange(couple.rig, arm)
      for (dof, joint_range, value) in [(Dof.Extend, couple.rig.range[Dof.Extend], swings.extend),
                          (Dof.Across, couple.rig.range[Dof.Across], swings.across),
                          (Dof.Twist, turning, twist_angle),
                          (Dof.Bend, couple.rig.range[Dof.Bend], bend_angle),
                          (Dof.Wrist, couple.rig.range[Dof.Wrist], wrist_angle)]:
        let got = strainRange(joint_range, value)
        if got > result.most:
          let joint = Joint(kind: KindJoint.Freedom, freedom: (arm, dof))
          result = Strain(most: got, at: some((who: who, joint: joint)))
      for k in Collar:
        let got = strainRange(
          collarRange(couple.rig, arm, k),
          asWorld(engine.angleOf(couple.who[who].arm[arm].swing[k])),
        )
        if got > result.most:
          let joint = Joint(kind: KindJoint.Girdle, girdle: (arm, k))
          result = Strain(most: got, at: some((who: who, joint: joint)))
