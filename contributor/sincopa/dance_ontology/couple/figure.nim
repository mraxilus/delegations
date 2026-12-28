## Lay couple out as points in space, and links of fixed length between them.
##
##   Pose is where points are, and never angle of any joint.
##     Elbows, wrists and grips are points; shoulder follows from its elbow.
##     So every length and every gap is distance between points, and its slope is direction.
##     Rejected: joint angles, as `simulation/` holds them.
##       Hands of couple then close loop only by search, and each slope is chain of rotations.
##     Cost: lengths of links are asked of solver, and held to `settle.GIVE`, not built in.
##   Two joined hands are one point, so no pose of any kind takes them apart.
##   Shoulder rides with its arm by fixed share (`SHARE_GIRDLE`), as collarbone and blade do.
##     It rises 7 cm for arm straight up, and reaches 3 cm for arm straight ahead.
##     So one joint of tape and two of `simulation/` are one number here.
##     Cost: dancer cannot shrug or roll shoulder apart from arm.
##   Trunk bends in one place, between hip joints (`HEIGHT_BEND`), and knees let hips down.
##     How far is asked, as turn is, and never found: bow is danced, and not way out of tight pose.
##     Cost: back stays straight in bow.
##   Neck bends in one place, at its root (`HEIGHT_NECK`), and carries head, which turns on it.
##     Cost: neck does not curve, so chin comes nearer chest than it would.
##   Lead stands at origin and faces along y, before any turn; z is up, and x is lead's right.
##   Arm thins from shoulder to fingertip, since crossed wrists are where couple are closest.
##     Radius runs straight between ends, and gap is least of all along both.
##   Every place below is in metres, and every turn in radians, anticlockwise from above.

{.experimental: "strictFuncs".}

import std/[math, options]

import ../simulation/[rig, vector]
import ./limits


const
  SIZE* = 34  ## Count freedoms of pose: four of couple, then three for each of ten points.
  PAIRS_MOST = 370  ## Bound pairs kept apart, and all of them stand.
  SPOTS = 60  ## Count ends of all capsules, each joint once, then place each hand is to land on.

type  #  Define dancers, arms, hold and contacts, and couple as spots, capsules and pairs.
  Dancer* {.pure.} = enum  ## Define two dancers.
    Lead, Follow

  Side* {.pure.} = enum  ## Define sides of one dancer's own body.
    Left, Right

  Arm* {.pure.} = enum  ## Define four arms of couple.
    LeadLeft, LeadRight, FollowLeft, FollowRight

  Hold* = array[Side, Option[Side]]
    ## Define which hand of follow each hand of lead holds.

  Bone* {.pure.} = enum  ## Define links of leg, from hip down.
    Thigh, Shin, Foot

  Stoop* = object  ## Define how far dancer bends.
    ahead*, aside*: float  ## Hold lean of trunk ahead and to own right, in radians.
    down*: float  ## Hold how far bent knees let hips down, in metres.
    nod*, tilt*: float  ## Hold bend of neck ahead and to own right, as chest sees it, in radians.
    look*: float  ## Hold how far head is turned left on chest, in radians.
    palms*: array[Side, Vector]
      ## Hold way each free hand points from its wrist, as chest sees it: out, ahead and up.
      ##   Nought lets hand go straight on from its forearm.
    legs*: array[Side, array[Bone, Vector]]
      ## Hold way each link of each leg points, as hips see it: out, ahead and up.
      ##   Nought sends both knees ahead alike, as far as hips come down, with feet under hips.

  Stoops* = array[Dancer, Stoop]  ## Define how far each dancer bends.

  Frame* = object  ## Define axes of chest, and place in room that it bends and twists about.
    root*, right*, fore*, up*: Vector

  Leg* = object  ## Define joints of one leg in room, and ball of its foot.
    hip*, knee*, ankle*, ball*: Vector

  Limb* = tuple[side: Side, along: float]
    ## Define place along one arm: 0 at shoulder, 1 at elbow and 2 at wrist.

  Site* = object  ## Define place on skin of dancer, where hand rests: on trunk, or on arm.
    at: Vector  ## Hold it in own body's terms: right, fore and up; nought on arm.
    away: Vector  ## Hold which way skin faces there, in same terms, on arm as chest sees it.
    limb: Option[Limb]
    is_own: bool  ## Say whether hand rests on its own dancer, and not on partner.

  Contact* = object  ## Define what every hand of couple does at one time.
    hold*: Hold
    rests*: array[Arm, Option[Site]]  ## Hold where hand rests on partner: block, frame or guide.
    lands*: array[Arm, Option[Site]]  ## Hold where hand is about to rest, or just rested.
    meets*, parted*: Hold  ## Name hands about to meet, and hands just parted, so they may touch.

  Pose* = array[SIZE, float]
    ## Define where couple are: how far apart, how far aside, both waists, then points.
    ##   Points are elbow and wrist of each arm, then grip of each hand of lead.

  Part* {.pure.} = enum  ## Define parts of dancer that nothing passes through.
    Upper, Fore, Hand, Torso, Neck, Head, Face, Girdle, Hips, Thigh

  Lower* {.pure.} = enum  ## Define parts of lower arm that can lie along partner.
    Fore, Heel

  Spot* = object  ## Define place on couple, and how it moves with pose.
    at*: Vector
    turning*: Vector  ## Hold its slope by waist of its own dancer.
    first*, second*: int  ## Name freedoms where points it moves with start.
    share_first*, share_second*: float  ## Hold how far it moves with each.
    share_place*: float  ## Hold how far it moves with place of follow; nought for lead.
    dancer*: Dancer
    own: Vector  ## Hold place on own trunk: right, fore and up.
    away: Vector  ## Hold way that hand which rests there stands off, in same terms.
    off: float  ## Hold how far it stands off what it touches: its thickness, and hair of air.
    anchor: Anchor
    limb: int  ## Name spot that link of arm it rides on starts at; next one ends it.
    along: float  ## Hold how far along that link it rides, or along neck.

  Anchor {.pure.} = enum  ## Define what spot rides on.
    Chest, Neck, Head, Hips, Knee, Upper, Fore

  Capsule* = object  ## Define one part between two spots, with radius at each.
    a*, z*: int
    radius_a*, radius_z*: float
    dancer*: Dancer
    arm*: Option[Arm]
    part*: Part
    middle*: Vector  ## Hold middle of its line, as `place` leaves it.
    reach*: float  ## Hold radius of ball round it all.

  Pair* = object  ## Define two capsules that may not meet, and least gap between them.
    a*, z*: int
    gap*: float  ## Hold gap asked for: `GAP_TOUCH` where hand rests, and no air shows.
    is_let*: bool  ## Say whether these two may touch now: hands that hold, or are about to.

  Places* = array[SPOTS, Vector]  ## Define where every spot stands, with nothing else kept.

  Figure* = object  ## Define couple in one contact: spots, capsules and pairs that keep clear.
    contact*: Contact
    stature*: array[Dancer, float]  ## Hold size of each dancer, as share of `HUMAN`.
    chests*: array[Dancer, Frame]  ## Hold axes of each chest, as `place` leaves them.
    spots*: array[SPOTS, Spot]
    capsules*: array[32, Capsule]
    pairs*: array[PAIRS_MOST, Pair]  ## Hold same pairs in same order, whatever contact is.
    bound*: int  ## Mark live extent of pairs, where every walk stops.

  Bulk = tuple  ## Define one part of trunk in own body's terms: right, fore and up.
    part: Part
    a, z: Vector
    radius: float
    on_a, on_z: Anchor

const  #  Lay out freedoms of pose, and measure links and parts.
  APART* = 0  ## Locate how far ahead of lead follow stands.
  ASIDE* = 1  ## Locate how far to right of lead follow stands.
  WAIST = 2  ## Locate waist of lead; follow's is next.
  POINTS* = 4  ## Locate first point.
  GRIPS = 28  ## Locate grip of left hand of lead; right hand's is next.
  NONE* = -1  ## Name no freedom, for spot that moves with fewer than two points.

  UPPER* = float(HUMAN.upper)  ## Measure shoulder to elbow.
  FORE* = float(HUMAN.fore)  ## Measure elbow to wrist.
  DEPTH_LEAST* = 0.075  ## Bound how little past wrist hands meet: across palm.
  DEPTH_MOST* = float(gripAtTips(HUMAN))  ## Bound how far past wrist hands meet: hooked fingertips.
  DEPTH* = 0.14  ## Measure how far past wrist hands meet at ease: fingers laid in fingers.
  RELAXED = float(HUMAN.relaxed)  ## Measure how far past wrist free hand reaches.
  SHARE_GIRDLE* = 0.11  ## Set share of elbow's travel that shoulder rides with.
  OUT_SHOULDER* = float(HUMAN.shoulder_out)
  UP_SHOULDER* = float(HUMAN.shoulder_up)

  HEIGHT_BEND* = 0.95  ## Measure height trunk bends at, just over hip joints.
  HEIGHT_NECK* = 1.44
    ## Measure height neck bends at: root of neck, 0.85 of stature.
    ##   Top of shoulder lies just under it, so hand laid there stays where chest is.
  HEIGHT_HIP = 0.92  ## Measure floor to hip joint: two links, which knee parts about evenly.
  TOP_THIGH = 0.85  ## Locate middle of round that thigh ends in above, inside hips.
  KNEE = 0.50  ## Locate middle of round that thigh ends in below.
  ANKLE* = 0.09  ## Measure floor to ankle of foot that stands.
  FOOT* = 0.16  ## Measure ankle to ball of foot.
  OUT_HIP = 0.09  ## Measure how far each hip joint stands from middle.

  COS_PALM = cos(WRIST_UPPER - MARGIN)  ## Bend free hand on its forearm this far at most.
  SIN_PALM = sin(WRIST_UPPER - MARGIN)

  RADIUS_SHOULDER = float(HUMAN.limb)
  RADIUS_ELBOW = 0.042
  RADIUS_WRIST = 0.030
  RADIUS_HAND = 0.026  ## Measure half of hand's thickness and some of its breadth, as one round.
  RADIUS_CHEST = float(halfDepth(HUMAN, rig.Part.Torso))
  WIDE_CHEST = float(halfBreadth(HUMAN, rig.Part.Torso)) - RADIUS_CHEST
    ## Measure how far each of two rounds of chest stands from middle.
  RADIUS_NECK = float(radius(HUMAN, rig.Part.Neck))
  RADIUS_HEAD* = float(radius(HUMAN, rig.Part.Head))
  RADIUS_FACE = 0.06
  RADIUS_GIRDLE = 0.05
  MIDDLE_GIRDLE = 1.3875  ## Measure height of girdle's line where hand is laid on shoulder.
  TOP_CHEST = float(HUMAN.top[rig.Part.Torso])
  TOP_HEAD* = float(HUMAN.top[rig.Part.Head])
  MIDDLE_HEAD = TOP_HEAD - RADIUS_HEAD
  BOTTOM_NECK = 1.30  ## Locate middle of round that neck ends in below, inside chest.
  BOTTOM_HEAD = 1.55  ## Locate middle of round that head ends in below, inside neck.
  TRUNK: array[10, Bulk] = [
    (Part.Torso, (-WIDE_CHEST, 0.0, 0.95), (-WIDE_CHEST, 0.0, TOP_CHEST - RADIUS_CHEST),
     RADIUS_CHEST, Anchor.Chest, Anchor.Chest),
    (Part.Torso, (WIDE_CHEST, 0.0, 0.95), (WIDE_CHEST, 0.0, TOP_CHEST - RADIUS_CHEST),
     RADIUS_CHEST, Anchor.Chest, Anchor.Chest),
    (Part.Neck, (0.0, 0.0, BOTTOM_NECK), (0.0, 0.0, BOTTOM_HEAD), RADIUS_NECK,
     Anchor.Chest, Anchor.Head),
    (Part.Head, (0.0, 0.0, BOTTOM_HEAD), (0.0, 0.0, MIDDLE_HEAD), RADIUS_HEAD,
     Anchor.Head, Anchor.Head),
    (Part.Face, (0.0, 0.06, 1.555), (0.0, 0.06, 1.556), RADIUS_FACE, Anchor.Head, Anchor.Head),
    (Part.Girdle, (-0.05, 0.0, 1.39), (-0.15, 0.0, 1.385), RADIUS_GIRDLE,
     Anchor.Chest, Anchor.Chest),
    (Part.Girdle, (0.05, 0.0, 1.39), (0.15, 0.0, 1.385), RADIUS_GIRDLE,
     Anchor.Chest, Anchor.Chest),
    (Part.Hips, (-0.055, 0.0, 0.90), (0.055, 0.0, 0.90), 0.12, Anchor.Hips, Anchor.Hips),
    (Part.Thigh, (-OUT_HIP, 0.0, KNEE), (-OUT_HIP, 0.0, TOP_THIGH),
     0.075, Anchor.Knee, Anchor.Hips),
    (Part.Thigh, (OUT_HIP, 0.0, KNEE), (OUT_HIP, 0.0, TOP_THIGH),
     0.075, Anchor.Knee, Anchor.Hips),
  ]
    ## List parts of trunk that arms and other trunk keep clear of.
    ##   Neck runs up into head, so no pinch is left where they meet (issue 613).
  OUT_LAID = 0.10  ## Lay hand on shoulder this far out from spine.
  TRUNKS* = {Part.Torso, Part.Girdle, Part.Hips}  ## Name parts that hand or forearm lies on.
  GAP_SKIN* = 0.010  ## Ask this much between every two parts; `settle` may give most of it.
  GAP_TOUCH* = 0.003
    ## Lay hand this far off skin it rests on, and let its arm's hand come so near there.
    ##   Nobody sees that much, and proof that nothing passes through still has room.
    ##   Rejected: 15 mm off, as every other part keeps. Partner led by shoulder was led by air.
  ALONG_WRIST = 1.75  ## Take hand laid on forearm from here on as closed round wrist; 2 is wrist.
  GAP_ELBOW = 0.02
    ## Keep upper arm this far from own other arm.
    ##   Dancer's own arms cross below elbow alone, as Architect ruled on issue 375.
  GAP_TRUNK = 0.05  ## Keep two trunks this far apart.
  SPOTS_ARM* = 3  ## Count spots of one arm but its hand's end: shoulder, elbow and wrist.
  ENDS = 12  ## Locate first end of hand among spots.
  SPOTS_TRUNK = 16  ## Locate first spot of trunk of lead.
  LANDINGS = 56  ## Locate first place hand is to land on.
  STEPS_LAID = 40  ## Bring hand in to skin in this many steps: left with under 0.01 mm of air.
  LINKS* = 12  ## Count capsules of four arms, which come before those of trunks.


func initSite*(bearing, height: float): Site =
  ## Find place on trunk at some height, by its bearing: anticlockwise from straight ahead.
  ##   Trunk there is two rounds side by side, so skin is flat between them and round past them.
  ##   Over chest it is neck, which is one round, and it is head from where head is wider.
  let (ahead, left) = (cos(bearing), sin(bearing))
  if height > TOP_CHEST:
    let
      drop = clamp(height, BOTTOM_HEAD - RADIUS_HEAD, BOTTOM_HEAD) - BOTTOM_HEAD
      out_head = sqrt(max(0.0, RADIUS_HEAD * RADIUS_HEAD - drop * drop))
      (share_out, share_up) =
        if out_head > RADIUS_NECK: (out_head / RADIUS_HEAD, drop / RADIUS_HEAD) else: (1.0, 0.0)
      reach = max(out_head, RADIUS_NECK)
    return Site(
      at: (-left * reach, ahead * reach, height),
      away: (-left * share_out, ahead * share_out, share_up))
  if abs(left) * RADIUS_CHEST <= abs(ahead) * WIDE_CHEST:
    let way = if ahead > 0.0: 1.0 else: -1.0
    return Site(
      at: (-left / abs(ahead) * RADIUS_CHEST, way * RADIUS_CHEST, height), away: (0.0, way, 0.0))

  # Step out from middle until round on that side is left behind.
  let
    middle = -WIDE_CHEST * (if left > 0.0: 1.0 else: -1.0)
    along = -left * middle
    reach = along + sqrt(along * along - middle * middle + RADIUS_CHEST * RADIUS_CHEST)
    at: Vector = (-left * reach, ahead * reach, height)
  Site(at: at, away: (at.x - middle, at.y, 0.0).unit.get)


func initSite*(side: Side, way: Vector = (0.0, 0.0, 1.0)): Site =
  ## Find place on shoulder, between neck and arm, on side of it that faces `way`.
  ##   Hand that comes over shoulder from behind lies on back of its top, and not on crest.
  let
    hand = if side == Side.Left: -1.0 else: 1.0
    away = (way.x * hand, way.y, way.z).unit.get((0.0, 0.0, 1.0))
  Site(at: (OUT_LAID * hand, 0.0, MIDDLE_GIRDLE) + away * RADIUS_GIRDLE, away: away)


func initSite*(limb: Limb, way: Vector): Site =
  ## Find place on arm, on side of it that faces `way`: out, ahead and up, as chest sees it.
  let hand = if limb.side == Side.Left: -1.0 else: 1.0
  Site(away: (way.x * hand, way.y, way.z).unit.get, limb: some(limb))


func ownSite*(site: Site): Site =
  ## Turn place on partner into same place on dancer whose hand it is.
  result = site
  result.is_own = true


func isOnHead*(site: Site): bool = site.at.z > HEIGHT_NECK
  ## Say whether place goes with head, as neck bends, and not with chest.


func skin*(site: Site, out_by: float): Vector = site.at + site.away * out_by
  ## Read place this far off skin, in own body's terms.


func lean(frame: var Frame; fore, right, up: Vector; ahead, aside: float) =
  ## Turn axes over from `up`, this far to `fore` and to `right` at once, in radians.
  let lean = hypot(ahead, aside)
  if lean == 0.0: return
  let
    way = fore * (ahead / lean) + right * (aside / lean)
    (c, s) = (cos(lean), sin(lean))
  func leaned(axis: Vector): Vector =
    ## Turn axis that is square to `up`.
    let share = dot(axis, way)
    axis + way * (share * (c - 1.0)) - up * (share * s)
  frame.right = frame.right.leaned
  frame.fore = frame.fore.leaned
  frame.up = way * s + up * c


func between*(a, z: Stoop, share: float): Stoop =
  ## Go part way from one stoop to other.
  ##   Way that hand or link of leg points in goes straight, and stays one unit long.
  ##     Where one stoop asks for no way, that of other holds all along.
  template mix(first, last: float): float = first * (1.0 - share) + last * share
    ## Go part way from one number to other.
  result = Stoop(
    ahead: mix(a.ahead, z.ahead), aside: mix(a.aside, z.aside), down: mix(a.down, z.down),
    nod: mix(a.nod, z.nod), tilt: mix(a.tilt, z.tilt), look: mix(a.look, z.look))
  for side in Side:
    let palm = a.palms[side] * (1.0 - share) + z.palms[side] * share
    result.palms[side] = palm.unit.get((0.0, 0.0, 0.0))
    for bone in Bone:
      let way = a.legs[side][bone] * (1.0 - share) + z.legs[side][bone] * share
      result.legs[side][bone] = way.unit.get((0.0, 0.0, 0.0))


func initFrame*(hips, waist, size: float; stoop: Stoop; foot: Vector): Frame =
  ## Find axes of chest, for dancer whose hips face so and whose waist turns chest on them.
  ##   Chest turns about its own spine first, and spine then leans, as hips see it.
  ##     So slope by waist is same quarter turn in chest's own terms, however trunk leans.
  ##   `foot` is floor under hips.
  let (c, s) = (cos(hips + waist), sin(hips + waist))
  result = Frame(
    root: foot + (0.0, 0.0, HEIGHT_BEND * size - stoop.down),
    right: (c, s, 0.0),
    fore: (-s, c, 0.0),
    up: (0.0, 0.0, 1.0),
  )
  let (c_hips, s_hips) = (cos(hips), sin(hips))
  result.lean(
    (-s_hips, c_hips, 0.0), (c_hips, s_hips, 0.0), (0.0, 0.0, 1.0), stoop.ahead, stoop.aside)


func toRoom*(frame: Frame, own: Vector, size = 1.0): Vector =
  ## Read place on chest in room, from own body's terms for `HUMAN` size.
  frame.root + (frame.right * own.x + frame.fore * own.y + frame.up * (own.z - HEIGHT_BEND)) * size


func head*(chest: Frame, stoop: Stoop, size = 1.0): Frame =
  ## Find axes of head on chest, so that `toRoom` puts place on head where neck carries it.
  ##   Head turns about its own neck first, and neck then leans, as chest sees it.
  let (c, s) = (cos(stoop.look), sin(stoop.look))
  result = Frame(
    right: chest.right * c + chest.fore * s,
    fore: chest.fore * c - chest.right * s,
    up: chest.up,
  )
  result.lean(chest.fore, chest.right, chest.up, stoop.nod, stoop.tilt)
  result.root = chest.root + (chest.up - result.up) * ((HEIGHT_NECK - HEIGHT_BEND) * size)


func toOwn*(frame: Frame, at: Vector, size = 1.0): Vector =
  ## Read place in room in own body's terms for `HUMAN` size: inverse of `toRoom`.
  let v = (at - frame.root) * (1.0 / size)
  (dot(v, frame.right), dot(v, frame.fore), dot(v, frame.up) + HEIGHT_BEND)

func dancer*(arm: Arm): Dancer = Dancer(ord(arm) div 2)
  ## Name dancer whose arm it is.

func side*(arm: Arm): Side = Side(ord(arm) mod 2)
  ## Name side arm is on.

func other*(who: Dancer): Dancer = Dancer(1 - ord(who))
  ## Name partner.


func other*(side: Side): Side = Side(1 - ord(side))
  ## Name side across.


func arm*(who: Dancer, side: Side): Arm = Arm(2 * ord(who) + ord(side))
  ## Name arm on this side of this dancer.

func hand*(arm: Arm): float = (if arm.side == Side.Left: -1.0 else: 1.0)
  ## Say which way out to side is for arm, along own right.

func elbow*(arm: Arm): int = POINTS + 6 * ord(arm)
  ## Locate elbow of arm in pose.

func wrist*(arm: Arm): int = POINTS + 6 * ord(arm) + 3
  ## Locate wrist of arm in pose.

func grip*(link: Side): int = GRIPS + 3 * ord(link)
  ## Locate grip of this hand of lead in pose.

func waist*(who: Dancer): int = WAIST + ord(who)
  ## Locate waist of dancer in pose.


func point*(pose: Pose, at: int): Vector = (pose[at], pose[at+1], pose[at+2])
  ## Read point that starts at this freedom.


func setPoint*(pose: var Pose, at: int, to: Vector) =
  ## Put point that starts at this freedom somewhere.
  pose[at] = to.x
  pose[at+1] = to.y
  pose[at+2] = to.z


func link*(hold: Hold, arm: Arm): Option[Side] =
  ## Name hand of lead whose connection this arm is part of, or none where it is free.
  if arm.dancer == Dancer.Lead:
    return if hold[arm.side].isSome: some(arm.side) else: none(Side)
  for side in Side:
    if hold[side] == some(arm.side): return some(side)


func heading*(turned: array[Dancer, float], who: Dancer): float =
  ## Read which way hips of dancer face, anticlockwise from y.
  if who == Dancer.Lead: turned[who] else: PI + turned[who]

func foot*(pose: Pose, who: Dancer): Vector =
  ## Read floor under hips of dancer: lead stands at origin.
  let share = float(ord(who))
  (pose[ASIDE] * share, pose[APART] * share, 0.0)


func chest*(
  pose: Pose; who: Dancer; turned: array[Dancer, float]; stoops: Stoops; size: float
): Frame =
  ## Find axes of chest of dancer in pose.
  initFrame(turned.heading(who), pose[who.waist], size, stoops[who], pose.foot(who))


func hold*(figure: Figure): Hold = figure.contact.hold
  ## Read which hands are joined.


func tip*(figure: Figure, arm: Arm): lent Spot = figure.spots[ENDS+ord(arm)]
  ## Read end of hand.


func landing*(figure: Figure, arm: Arm): lent Spot = figure.spots[LANDINGS+ord(arm)]
  ## Read place hand is about to rest on, or rests on as it is held.


func isDrawn*(figure: Figure, arm: Arm): bool = figure.landing(arm).off > 0.0
  ## Say whether hand is drawn to place on skin.

func elbow*(figure: Figure, arm: Arm): Vector = figure.spots[SPOTS_ARM*ord(arm)+1].at
  ## Read where elbow is, as couple were last placed.

func wrist*(figure: Figure, arm: Arm): Vector = figure.spots[SPOTS_ARM*ord(arm)+2].at
  ## Read where wrist is, as couple were last placed.


func isKept(a, z: Capsule): Option[float] =
  ## Say how far apart two capsules stay, or none where they may meet or cannot.
  ##   Parts next to each other on one body overlap at their joint, so they are left out.
  ##   Every part of one dancer stays clear of every part of other, legs as well.
  if a.arm.isNone and z.arm.isNone:
    if a.dancer == z.dancer: return none(float)
    return some(if a.part == z.part and a.part in {Part.Torso, Part.Hips}: GAP_TRUNK else: GAP_SKIN)
  if a.arm.isSome and z.arm.isSome:
    if a.arm == z.arm:
      let is_far = {a.part, z.part} == {Part.Upper, Part.Hand}
      return if is_far: some(GAP_SKIN) else: none(float)
    if a.dancer == z.dancer:
      return some(if Part.Upper in {a.part, z.part}: GAP_ELBOW else: GAP_SKIN)
    return some(GAP_SKIN)
  let (limb, trunk) = if a.arm.isSome: (a, z) else: (z, a)
  if limb.dancer == trunk.dancer and limb.part == Part.Upper and
      trunk.part notin {Part.Neck, Part.Head, Part.Face}:
    return none(float)
  some(GAP_SKIN)


func isFree*(contact: Contact, arm: Arm): bool =
  ## Say whether hand neither holds nor rests.
  contact.hold.link(arm).isNone and contact.rests[arm].isNone


func bearer(site: Site, arm: Arm): Dancer =
  ## Name dancer whose body hand of this arm rests on.
  if site.is_own == (arm.dancer == Dancer.Lead): Dancer.Lead else: Dancer.Follow


func isUnder*(contact: Contact; arm: Arm, part: Capsule): bool =
  ## Say whether hand that rests lies on this part, or runs on over it.
  ##   Fingers run over whole body, or along arm: up onto its shoulder, or down over its hand.
  let rest = contact.rests[arm]
  if rest.isNone or rest.get.bearer(arm) != part.dancer: return false
  if rest.get.limb.isNone:
    return part.arm.isNone or (part.part == Part.Upper and part.arm.get != arm)
  let (side, along) = rest.get.limb.get
  if part.arm.isNone: return along < 1.0 and part.part in {Part.Torso, Part.Girdle}
  part.arm.get == arm(part.dancer, side) and (part.part != Part.Hand or along >= 1.0)


func partner(hold: Hold, arm: Arm): Option[Arm] =
  ## Name arm whose hand this one is joined to, or none where it is free.
  let link = hold.link(arm)
  if link.isNone: return none(Arm)
  some(if arm.dancer == Dancer.Lead: arm(Dancer.Follow, hold[link.get].get)
    else: arm(Dancer.Lead, link.get))


func isTouching(contact: Contact, a, z: Capsule): bool =
  ## Say whether one of two parts is hand that rests on body of other, or is about to.
  ##   Two joined hands end at one point, so where one rests, other comes as near.
  for (hand, on) in [(a, z), (z, a)]:
    if hand.part != Part.Hand: continue
    for arm in [hand.arm, contact.hold.partner(hand.arm.get)]:
      if arm.isNone: continue
      for site in [contact.rests[arm.get], contact.lands[arm.get]]:
        if site.isSome and site.get.bearer(arm.get) == on.dancer: return true


func isGripping(contact: Contact, a, z: Capsule): bool =
  ## Say whether one of two hands closes round wrist of other, or is about to.
  ##   It then lies on heel of that hand too, so both may touch as two joined hands do.
  for (hand, on) in [(a, z), (z, a)]:
    let arm = hand.arm.get
    for site in [contact.rests[arm], contact.lands[arm]]:
      if site.isNone or site.get.limb.isNone: continue
      let (side, along) = site.get.limb.get
      if along >= ALONG_WRIST and arm(site.get.bearer(arm), side) == on.arm.get: return true


func isLet(contact: Contact, a, z: Capsule): bool =
  ## Say whether two parts may touch: hands that hold, are about to or just did.
  ##   Hands that take same hand from each other may touch too, as all three then meet.
  if a.part != Part.Hand or z.part != Part.Hand: return false
  if contact.isGripping(a, z): return true
  func hands(arm: Arm): set[Arm] =
    ## Name hands that this one touches about now.
    for hold in [contact.hold, contact.meets, contact.parted]:
      for link in Side:
        if hold[link].isNone: continue
        let (lead, follow) = (arm(Dancer.Lead, link), arm(Dancer.Follow, hold[link].get))
        if arm == lead: result.incl follow
        if arm == follow: result.incl lead
  let (first, second) = (a.arm.get, z.arm.get)
  second in first.hands or (first.hands * second.hands).card > 0


func initSpot(site: Site; arm: Arm; stature: array[Dancer, float]): Spot =
  ## Build place where end of this arm's hand rests, half its own thickness off skin.
  let
    bearer = site.bearer(arm)
    size = stature[bearer]
    radius = RADIUS_HAND * stature[arm.dancer]
  if site.limb.isNone:
    let
      is_low = site.at.z < HEIGHT_BEND
      is_neck = site.at.z > TOP_CHEST and site.at.z < BOTTOM_HEAD
    return Spot(
      first: NONE,
      second: NONE,
      share_place: float(ord(bearer)),
      dancer: bearer,
      own: site.at * size,
      away: site.away,
      off: radius + GAP_TOUCH,
      anchor: (
        if site.at.z >= BOTTOM_HEAD: Anchor.Head
        elif is_neck: Anchor.Neck
        elif is_low: Anchor.Hips
        else: Anchor.Chest
      ),
      along: clamp((site.at.z - BOTTOM_NECK) / (BOTTOM_HEAD - BOTTOM_NECK), 0.0, 1.0),
    )

  # Ride on arm: between shoulder, which goes with its elbow by fixed share, and elbow or wrist.
  let
    (side, along) = site.limb.get
    on = arm(bearer, side)
    is_upper = along < 1.0
    share = if is_upper: along else: along - 1.0
    (radius_a, radius_z) =
      if is_upper: (RADIUS_SHOULDER, RADIUS_ELBOW) else: (RADIUS_ELBOW, RADIUS_WRIST)
    thick = (radius_a * (1.0 - share) + radius_z * share) * size
  Spot(
    first: on.elbow,
    second: (if is_upper: NONE else: on.wrist),
    share_first: (if is_upper: share + (1.0 - share) * SHARE_GIRDLE else: 1.0 - share),
    share_second: (if is_upper: 0.0 else: share),
    share_place: (if is_upper: (1.0 - share) * (1.0 - SHARE_GIRDLE) * float(ord(bearer)) else: 0.0),
    dancer: bearer,
    away: site.away,
    off: thick + radius + GAP_TOUCH,
    anchor: (if is_upper: Anchor.Upper else: Anchor.Fore),
    limb: SPOTS_ARM * ord(on) + (if is_upper: 0 else: 1),
    along: share,
  )


func initFigure*(contact: Contact, stature: array[Dancer, float] = [1.0, 1.0]): Figure =
  ## Build couple in one contact: what each spot moves with, each capsule and each pair kept clear.
  ##   Nothing here changes with pose, so it is built once for each contact.
  ##   Kept whole past sixty lines: order of its stages is order of spots, as `place` reads them.
  result.contact = contact
  result.stature = stature

  # Lay spots and capsules of arms: shoulder, elbow, wrist, then end of hand.
  for arm in Arm:
    let
      base = SPOTS_ARM * ord(arm)
      held = contact.hold.link(arm)
      rest = contact.rests[arm]
      size = stature[arm.dancer]
      share_follow = if arm.dancer == Dancer.Follow: 1.0 else: 0.0
    result.spots[base] = Spot(
      first: arm.elbow,
      second: NONE,
      share_first: SHARE_GIRDLE,
      share_place: (1.0 - SHARE_GIRDLE) * share_follow,
      dancer: arm.dancer,
    )
    result.spots[base+1] =
      Spot(first: arm.elbow, second: NONE, share_first: 1.0, dancer: arm.dancer)
    result.spots[base+2] =
      Spot(first: arm.wrist, second: NONE, share_first: 1.0, dancer: arm.dancer)
    result.spots[ENDS+ord(arm)] =
      if held.isSome: Spot(first: held.get.grip, second: NONE, share_first: 1.0, dancer: arm.dancer)
      elif rest.isSome: initSpot(rest.get, arm, stature)
      else:
        Spot(
          first: arm.wrist,
          second: arm.elbow,
          share_first: 1.0 + RELAXED / FORE,
          share_second: -RELAXED / FORE,
          dancer: arm.dancer,
        )
    let place = if held.isSome and rest.isSome: rest else: contact.lands[arm]
    if place.isSome: result.spots[LANDINGS+ord(arm)] = initSpot(place.get, arm, stature)
    const radii = [RADIUS_SHOULDER, RADIUS_ELBOW, RADIUS_WRIST, RADIUS_HAND]
    for k, part in [Part.Upper, Part.Fore, Part.Hand]:
      result.capsules[SPOTS_ARM*ord(arm)+k] = Capsule(
        a: base + k,
        z: (if part == Part.Hand: ENDS + ord(arm) else: base + k + 1),
        radius_a: radii[k] * size,
        radius_z: radii[k+1] * size,
        dancer: arm.dancer,
        arm: some(arm),
        part: part,
      )

  # Lay spots and capsules of trunks.
  for who in Dancer:
    for i, trunk in TRUNK:
      let base = SPOTS_TRUNK + 2 * (TRUNK.len * ord(who) + i)
      for k, (own, anchor) in [(trunk.a, trunk.on_a), (trunk.z, trunk.on_z)]:
        result.spots[base+k] = Spot(
          first: NONE,
          second: NONE,
          share_place: float(ord(who)),
          dancer: who,
          own: own * stature[who],
          anchor: anchor,
        )
      result.capsules[LINKS+TRUNK.len*ord(who)+i] = Capsule(
        a: base,
        z: base + 1,
        radius_a: trunk.radius * stature[who],
        radius_z: trunk.radius * stature[who],
        dancer: who,
        arm: none(Arm),
        part: trunk.part,
      )

  # List each two capsules that keep clear, once.
  for a in 0..<result.capsules.len:
    for z in a + 1 ..< result.capsules.len:
      let gap = isKept(result.capsules[a], result.capsules[z])
      if gap.isNone: continue
      let is_touching = contact.isTouching(result.capsules[a], result.capsules[z])
      result.pairs[result.bound] = Pair(
        a: a,
        z: z,
        gap: (if is_touching: GAP_TOUCH else: gap.get),
        is_let: contact.isLet(result.capsules[a], result.capsules[z]),
      )
      inc result.bound


func bare*(figure: Figure): Figure =
  ## Take free arms out of way of everything, so that trunks and joined arms are settled first.
  result = figure
  for pair in result.pairs.mitems:
    for capsule in [pair.a, pair.z]:
      let arm = result.capsules[capsule].arm
      if arm.isSome and result.contact.isFree(arm.get): pair.is_let = true


func initFigure*(hold: Hold): Figure = initFigure(Contact(hold: hold))
  ## Build couple of `HUMAN` size in one hold, with every other hand free.


func pointed(forearm, way: Vector): Vector =
  ## Give way hand goes when `way` is asked of it: that one, or as near to it as wrist bends.
  ##   So no way that is asked bends wrist past its end.
  let along = dot(forearm, way)
  if along >= COS_PALM: return way
  let aside = (way - forearm * along).unit
  if aside.isNone: return forearm  # Way straight back along forearm names no side to bend to.
  forearm * COS_PALM + aside.get * SIN_PALM


func offBy(figure: Figure, spot: Spot, away: Vector): float =
  ## Find how far off its place on trunk hand stands, along `away`, as trunk is bent now.
  ##   It comes in from outside until first part of trunk is `spot.off` away.
  ##     So hand lies on what is drawn there: chest, hips, girdle, neck, or head that nods onto it.
  ##   No step passes any part, since gap falls by no more than hand moves.
  result = 0.15
  for _ in 1..STEPS_LAID:
    let at = spot.at + away * result
    var gap = Inf
    for i, part in TRUNK:
      if part.part == Part.Thigh: continue
      let
        base = SPOTS_TRUNK + 2 * (TRUNK.len * ord(spot.dancer) + i)
        (a, z) = (figure.spots[base].at, figure.spots[base+1].at)
        along = z - a
        share = clamp(dot(at - a, along) / dot(along, along), 0.0, 1.0)
        radius = part.radius * figure.stature[spot.dancer]
      gap = min(gap, distance(at, a + along * share) - radius)
    result -= gap - spot.off
    if gap - spot.off < 1e-5: return


func place*(figure: var Figure; turned: array[Dancer, float]; stoops: Stoops; pose: Pose) =
  ## Put every spot where pose has it, with its slope by waist, and ball round each capsule.
  ##   Turn and stoop of each dancer are asked each time, so no spot stands by other moment's.
  ##   Hot path: runs once for each weighing of pose.
  ##     Its work is constant, 60 spots and 32 capsules, and it allocates nothing.
  ##   Kept whole past sixty lines: its stages follow order of spots that `initFigure` lays.
  var
    heads: array[Dancer, Frame]
    hips: array[Dancer, tuple[root, right, fore: Vector]]
  for who in Dancer:
    let
      (size, stoop) = (figure.stature[who], stoops[who])
      heading = turned.heading(who)
      (c, s) = (cos(heading), sin(heading))
    figure.chests[who] = pose.chest(who, turned, stoops, size)
    heads[who] = figure.chests[who].head(stoop, size)
    hips[who] = (pose.foot(who) - (0.0, 0.0, stoop.down), (c, s, 0.0), (-s, c, 0.0))

  template put(spot: var Spot) =
    ## Put spot that is part of trunk.
    let
      own = spot.own
      above = own.z - HEIGHT_BEND * figure.stature[spot.dancer]
    if spot.anchor == Anchor.Chest:
      let chest = figure.chests[spot.dancer]
      spot.at = chest.root + chest.right * own.x + chest.fore * own.y + chest.up * above
      spot.turning = chest.fore * own.x - chest.right * own.y
    elif spot.anchor == Anchor.Head:
      let
        chest = figure.chests[spot.dancer]
        head = heads[spot.dancer]
      spot.at = head.root + head.right * own.x + head.fore * own.y + head.up * above
      spot.turning = cross(chest.up, spot.at - chest.root)
    elif spot.anchor == Anchor.Neck:
      # Ride on line of neck, which runs straight from chest into head.
      let
        chest = figure.chests[spot.dancer]
        head = heads[spot.dancer]
        size = figure.stature[spot.dancer]
        rest = 1.0 - spot.along
      spot.at =
        (chest.root + chest.up * ((BOTTOM_NECK - HEIGHT_BEND) * size) +
          chest.right * own.x + chest.fore * own.y) * rest +
        (head.root + head.up * ((BOTTOM_HEAD - HEIGHT_BEND) * size) +
          head.right * own.x + head.fore * own.y) * spot.along
      spot.turning = cross(chest.up, spot.at - chest.root)
    else:
      let on = hips[spot.dancer]
      spot.at = on.root + on.right * own.x + on.fore * own.y + (0.0, 0.0, own.z)

  for who in Dancer:
    let
      size = figure.stature[who]
      chest = figure.chests[who]
      down = stoops[who].down
    for i in 0..<2 * TRUNK.len:
      template spot: untyped = figure.spots[SPOTS_TRUNK+2*TRUNK.len*ord(who)+i]
        ## Alias spot of trunk.
      spot.put
      if spot.anchor != Anchor.Knee: continue

      # Point thigh where it is asked to, from joint of hip that rides with trunk.
      let
        hand = if spot.own.x < 0.0: -1.0 else: 1.0
        way = stoops[who].legs[if hand < 0.0: Side.Left else: Side.Right][Bone.Thigh]
      if way != (0.0, 0.0, 0.0):
        let on = hips[who]
        spot.at = on.root + on.right * spot.own.x + (0.0, 0.0, HEIGHT_HIP * size) +
          (on.right * (way.x * hand) + on.fore * way.y + (0.0, 0.0, way.z)) *
            ((HEIGHT_HIP - KNEE) * size)
        continue
      if down <= 0.0: continue

      # Send knee ahead as hips come down: both links of leg lean alike.
      let
        upright = clamp(1.0 - down / (HEIGHT_HIP * size), 0.0, 1.0)
        ahead = sqrt(1.0 - upright * upright) * 0.5 * HEIGHT_HIP * size
      spot.at = spot.at + hips[who].fore * ahead + (0.0, 0.0, down - spot.own.z * (1.0 - upright))

    # Put arms: shoulder rides with its elbow by fixed share.
    for side in Side:
      let
        arm = arm(who, side)
        base = SPOTS_ARM * ord(arm)
        out_side = OUT_SHOULDER * size * arm.hand
        rest = 1.0 - SHARE_GIRDLE
        (elbow, wrist) = (pose.point(arm.elbow), pose.point(arm.wrist))
      figure.spots[base].at =
        chest.toRoom((OUT_SHOULDER * arm.hand, 0.0, UP_SHOULDER), size) * rest +
          (elbow + chest.up * (UPPER * size)) * SHARE_GIRDLE
      figure.spots[base].turning = chest.fore * (out_side * rest)
      figure.spots[base+1].at = elbow
      figure.spots[base+2].at = wrist
      template tip: untyped = figure.spots[ENDS+ord(arm)]
        ## Alias end of hand, since `let` of object copies it.
      template landing: untyped = figure.spots[LANDINGS+ord(arm)]
        ## Alias place it is about to rest on.
      if figure.isDrawn(arm) and landing.anchor notin {Anchor.Upper, Anchor.Fore}:
        landing.put
      if tip.anchor in {Anchor.Upper, Anchor.Fore}: continue
      if tip.first == NONE:
        tip.put
        continue
      if tip.second == NONE:
        tip.at = pose.point(tip.first) * tip.share_first
        continue

      # Let free hand go on from forearm, or point it where it is asked to.
      let
        palm = stoops[who].palms[side]
        forearm = (wrist - elbow).unit
        reach = RELAXED * size
      if palm == (0.0, 0.0, 0.0) or forearm.isNone:
        (tip.share_first, tip.share_second) = (1.0 + RELAXED / FORE, -RELAXED / FORE)
        tip.turning = (0.0, 0.0, 0.0)
        tip.at = wrist * tip.share_first + elbow * tip.share_second
        continue
      let way = chest.right * (palm.x * arm.hand) + chest.fore * palm.y + chest.up * palm.z
      (tip.share_first, tip.share_second) = (1.0, 0.0)
      tip.turning = (chest.fore * (palm.x * arm.hand) - chest.right * palm.y) * reach
      tip.at = wrist + pointed(forearm.get, way) * reach

  # Lay hands that rest last, since every part they may touch stands by now.
  for arm in Arm:
    for at in [ENDS + ord(arm), LANDINGS + ord(arm)]:
      template spot: untyped = figure.spots[at]
        ## Alias spot that may rest on body.
      if spot.off == 0.0: continue
      let chest = figure.chests[spot.dancer]
      template facing(right, fore, up: Vector): Vector =
        ## Read way that skin faces in room, off axes of what spot rides on.
        right * spot.away.x + fore * spot.away.y + up * spot.away.z
      var away = facing(chest.right, chest.fore, chest.up)
      if spot.anchor notin {Anchor.Upper, Anchor.Fore}:
        # Turn that way with neck, head or hips, where spot rides on one of them.
        if spot.anchor == Anchor.Hips:
          away = facing(hips[spot.dancer].right, hips[spot.dancer].fore, (0.0, 0.0, 1.0))
        elif spot.anchor != Anchor.Chest:
          let
            head = heads[spot.dancer]
            share = if spot.anchor == Anchor.Head: 1.0 else: spot.along
          away = (away * (1.0 - share) + facing(head.right, head.fore, head.up) * share).unit.get
        spot.at = spot.at + away * figure.offBy(spot, away)
        continue
      let
        (a, z) = (figure.spots[spot.limb].at, figure.spots[spot.limb+1].at)
        along = (z - a).unit.get((0.0, 0.0, -1.0))
      away = (away - along * dot(away, along)).unit.get(chest.fore)
      spot.at = a * (1.0 - spot.along) + z * spot.along + away * spot.off
      spot.turning = figure.spots[spot.limb].turning * (1.0 - spot.along)

  # Put ball round each capsule, so far pairs are passed over by one test.
  for capsule in figure.capsules.mitems:
    let (a, z) = (figure.spots[capsule.a].at, figure.spots[capsule.z].at)
    capsule.middle = (a + z) * 0.5
    capsule.reach = 0.5 * distance(a, z) + max(capsule.radius_a, capsule.radius_z)


func leg*(figure: Figure; stoops: Stoops; who: Dancer; side: Side): Leg =
  ## Find joints of one leg, off knee and hips as `place` left them.
  ##   No limit of pose reads them, so nothing on hot path asks for them.
  const none_asked: Vector = (0.0, 0.0, 0.0)
  let
    size = figure.stature[who]
    base = SPOTS_TRUNK + 2 * TRUNK.len * ord(who)
    (left, right) = (figure.spots[base+14].at, figure.spots[base+15].at)
    across = (right - left).unit.get((1.0, 0.0, 0.0))
    fore: Vector = (-across.y, across.x, 0.0)
    hand = if side == Side.Left: -1.0 else: 1.0
    asked = stoops[who].legs[side]
  template toRoomHips(way: Vector): Vector =
    ## Read way that hips see in room.
    across * (way.x * hand) + fore * way.y + (0.0, 0.0, way.z)

  # Hang hip joint off round of hips, and read knee that thigh ends in.
  result.hip = (left + right) * 0.5 + across * (OUT_HIP * hand * size) +
    (0.0, 0.0, (HEIGHT_HIP - TRUNK[7].a.z) * size)
  result.knee = figure.spots[base+16+2*ord(side)].at

  # Go on down shin and foot as asked, or stand foot under its hip.
  if asked[Bone.Shin] == none_asked:
    result.ankle = (result.hip.x, result.hip.y, ANKLE * size)
  else:
    result.ankle = result.knee + toRoomHips(asked[Bone.Shin]) * ((KNEE - ANKLE) * size)
  let foot = if asked[Bone.Foot] == none_asked: fore else: toRoomHips(asked[Bone.Foot])
  result.ball = result.ankle + foot * (FOOT * size)


func place*(figure: var Figure, turned: array[Dancer, float], pose: Pose) =
  ## Put couple who stand upright.
  figure.place(turned, default(Stoops), pose)


func nearest(at, z_from, along_z: Vector, taper: float): float {.inline.} =
  ## Find share along tapered part whose skin is nearest to point.
  ##   Thick end draws it off foot of perpendicular, by slope of taper.
  let
    square = dot(along_z, along_z)
    foot = dot(at - z_from, along_z)
    aside = norm(at - z_from - along_z * (foot / square))
    rest = square - taper * taper
  if rest <= 0.0: return (if taper > 0.0: 1.0 else: 0.0)  # Thick end holds all of thin one.
  clamp((foot + aside * taper * sqrt(square / rest)) / square, 0.0, 1.0)


func between*(
  a_from, a_to, z_from, z_to: Vector; radii_a, radii_z: tuple[first, last: float]
): tuple[gap, share_a, share_z: float, away: Vector] {.inline.} =
  ## Measure gap between two tapered parts, where on each it is, and which way first leaves second.
  ##   Gap by two shares is convex, so it is least where both slopes vanish, or on edge of both.
  ##     Rejected: closest points of two axes, less radius at each.
  ##       It read forearm 8 mm inside chest as 3 mm clear, where thick end lay further from axis.
  ##   No spot moves gap by more than it moves itself, which is what `clear` proves with.
  let
    along_a = a_to - a_from
    along_z = z_to - z_from
    offset = a_from - z_from
    taper_a = radii_a.last - radii_a.first
    taper_z = radii_z.last - radii_z.first
    square_a = dot(along_a, along_a)
    square_z = dot(along_z, along_z)
    both = dot(along_a, along_z)
    flat = square_a * square_z - both * both

  template at(on_a, on_z: float): untyped =
    ## Read gap at two shares.
    ##   Not func, since nested routine that captures takes heap at each call.
    block:
      let
        (here_a, here_z) = (on_a, on_z)
        apart = offset + along_a * here_a - along_z * here_z
        length = norm(apart)
      (
        gap: length - radii_a.first - taper_a * here_a - radii_z.first - taper_z * here_z,
        share_a: here_a,
        share_z: here_z,
        away: apart * (1.0 / max(length, 1e-9)),
      )

  # Find way that both slopes ask for: it leans to each part by its taper, and crosses both.
  if flat > 1e-3 * square_a * square_z:
    let
      lean_a = (taper_a * square_z + taper_z * both) / flat
      lean_z = -(taper_z * square_a + taper_a * both) / flat
      rest = 1.0 - lean_a * taper_a + lean_z * taper_z
    if rest > 0.0:
      let
        square = cross(along_a, along_z)
        height = dot(offset, square) / sqrt(flat)
        length = abs(height) / sqrt(rest)
        to_a = length * taper_a - dot(offset, along_a)
        to_z = -length * taper_z - dot(offset, along_z)
        share_a = (to_a * square_z - to_z * both) / flat
        share_z = (to_a * both - to_z * square_a) / flat
      if share_a >= 0.0 and share_a <= 1.0 and share_z >= 0.0 and share_z <= 1.0:
        return at(share_a, share_z)

  # Else walk four edges: end of either part against whole of other.
  result.gap = Inf
  for share in [0.0, 1.0]:
    let on_z = at(share, nearest(a_from + along_a * share, z_from, along_z, taper_z))
    if on_z.gap < result.gap: result = on_z
    let on_a = at(nearest(z_from + along_z * share, a_from, along_a, taper_a), share)
    if on_a.gap < result.gap: result = on_a


func between*(
  figure: Figure, pair: Pair
): tuple[gap, share_a, share_z: float, away: Vector] =
  ## Measure gap between two capsules of couple as placed.
  template a: untyped = figure.capsules[pair.a]
    ## Alias first capsule, since `let` of object copies it.
  template z: untyped = figure.capsules[pair.z]
    ## Alias second capsule.
  between(
    figure.spots[a.a].at, figure.spots[a.z].at, figure.spots[z.a].at, figure.spots[z.z].at,
    (a.radius_a, a.radius_z), (z.radius_a, z.radius_z),
  )


func places*(figure: Figure): Places =
  ## Read where every spot stands.
  for i in 0..<SPOTS: result[i] = figure.spots[i].at


func isNear*(figure: Figure, pair: Pair, room: float): bool {.inline.} =
  ## Decide whether balls round two capsules come within `room` of each other.
  let
    apart = figure.capsules[pair.a].middle - figure.capsules[pair.z].middle
    reach = figure.capsules[pair.a].reach + figure.capsules[pair.z].reach + room
  dot(apart, apart) < reach * reach
