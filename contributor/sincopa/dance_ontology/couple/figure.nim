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
##   Lead stands at origin and faces along y, before any turn; z is up, and x is lead's right.
##   Arm thins from shoulder to fingertip, since crossed wrists are where couple are closest.
##     Radius runs straight between ends, and gap is read at closest points of two axes.
##     Cost: that reads gap wide by at most 0.4 mm, computed for steepest taper here.
##   Every place below is in metres, and every turn in radians, anticlockwise from above.

{.experimental: "strictFuncs".}

import std/[math, options]

import ../simulation/[rig, vector]


const
  SIZE* = 34  ## Count freedoms of pose: four of couple, then three for each of ten points.
  PAIRS_MOST = 300  ## Bound pairs kept apart.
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

  Site* = object  ## Define place on skin of dancer's trunk, where partner's hand rests.
    at: Vector  ## Hold it in own body's terms: right, fore and up.
    away: Vector  ## Hold which way skin faces there.

  Contact* = object  ## Define what every hand of couple does at one time.
    hold*: Hold
    rests*: array[Arm, Option[Site]]  ## Hold where hand rests on partner: block, frame or guide.
    lands*: array[Arm, Option[Site]]  ## Hold where hand is about to rest.
    meets*, parted*: Hold  ## Name hands about to meet, and hands just parted, so they may touch.

  Pose* = array[SIZE, float]
    ## Define where couple are: how far apart, how far aside, both waists, then points.
    ##   Points are elbow and wrist of each arm, then grip of each hand of lead.

  Part* {.pure.} = enum  ## Define parts of dancer that nothing passes through.
    Upper, Fore, Hand, Torso, Neck, Head, Face, Girdle, Hips, Thigh

  Spot* = object  ## Define place on couple, and how it moves with pose.
    at*: Vector
    turning*: Vector  ## Hold its slope by waist of its own dancer.
    first*, second*: int  ## Name freedoms where points it moves with start.
    share_first*, share_second*: float  ## Hold how far it moves with each.
    share_place*: float  ## Hold how far it moves with place of follow; nought for lead.
    dancer*: Dancer
    own: Vector  ## Hold place on own trunk: right, fore and up.
    is_chest: bool  ## Say whether that place turns with waist.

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
    gap*: float
    is_let*: bool  ## Say whether these two may touch now: hands that hold, or are about to.

  Places* = array[SPOTS, Vector]  ## Define where every spot stands, with nothing else kept.

  Figure* = object  ## Define couple in one contact: spots, capsules and pairs that keep clear.
    contact*: Contact
    stature*: array[Dancer, float]  ## Hold size of each dancer, as share of `HUMAN`.
    turned: array[Dancer, float]
      ## Hold how far each dancer has turned from Face-to-face, as `place` was last told.
    spots*: array[SPOTS, Spot]
    capsules*: array[32, Capsule]
    pairs*: array[PAIRS_MOST, Pair]  ## Hold same pairs in same order, whatever contact is.
    bound*: int  ## Mark live extent of pairs, where every walk stops.

  Bulk = tuple  ## Define one part of trunk in own body's terms: right, fore and up.
    part: Part
    a, z: Vector
    radius: float
    is_chest: bool  ## Say whether part turns with waist.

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

  RADIUS_SHOULDER = float(HUMAN.limb)
  RADIUS_ELBOW = 0.042
  RADIUS_WRIST = 0.030
  RADIUS_HAND = 0.026  ## Measure half of hand's thickness and some of its breadth, as one round.
  RADIUS_CHEST = float(halfDepth(HUMAN, rig.Part.Torso))
  WIDE_CHEST = float(halfBreadth(HUMAN, rig.Part.Torso)) - RADIUS_CHEST
    ## Measure how far each of two rounds of chest stands from middle.
  RADIUS_NECK = float(radius(HUMAN, rig.Part.Neck))
  RADIUS_HEAD = float(radius(HUMAN, rig.Part.Head))
  RADIUS_FACE = 0.06
  TOP_CHEST = float(HUMAN.top[rig.Part.Torso])
  TOP_HEAD* = float(HUMAN.top[rig.Part.Head])
  MIDDLE_HEAD = TOP_HEAD - RADIUS_HEAD
  TRUNK: array[10, Bulk] = [
    (Part.Torso, (-WIDE_CHEST, 0.0, 0.95), (-WIDE_CHEST, 0.0, TOP_CHEST - RADIUS_CHEST),
     RADIUS_CHEST, true),
    (Part.Torso, (WIDE_CHEST, 0.0, 0.95), (WIDE_CHEST, 0.0, TOP_CHEST - RADIUS_CHEST),
     RADIUS_CHEST, true),
    (Part.Neck, (0.0, 0.0, 1.30), (0.0, 0.0, 1.55), RADIUS_NECK, true),
    (Part.Head, (0.0, 0.0, 1.55), (0.0, 0.0, MIDDLE_HEAD), RADIUS_HEAD, true),
    (Part.Face, (0.0, 0.06, 1.555), (0.0, 0.06, 1.556), RADIUS_FACE, true),
    (Part.Girdle, (-0.05, 0.0, 1.39), (-0.15, 0.0, 1.385), 0.05, true),
    (Part.Girdle, (0.05, 0.0, 1.39), (0.15, 0.0, 1.385), 0.05, true),
    (Part.Hips, (-0.055, 0.0, 0.90), (0.055, 0.0, 0.90), 0.12, false),
    (Part.Thigh, (-0.09, 0.0, 0.50), (-0.09, 0.0, 0.85), 0.075, false),
    (Part.Thigh, (0.09, 0.0, 0.50), (0.09, 0.0, 0.85), 0.075, false),
  ]
    ## List parts of trunk that arms and other trunk keep clear of.
    ##   Neck runs up into head, so no pinch is left where they meet (issue 613).
  OUT_LAID = 0.10  ## Lay hand on shoulder this far out from spine.
  TOP_GIRDLE = 1.437  ## Measure height of skin there, over girdle listed above.
  GAP_SKIN* = 0.010  ## Ask this much between every two parts; `settle` may give most of it.
  GAP_ELBOW = 0.02
    ## Keep upper arm this far from own other arm.
    ##   Dancer's own arms cross below elbow alone, as Architect ruled on issue 375.
  GAP_TRUNK = 0.05  ## Keep two trunks this far apart.
  SPOTS_ARM = 3  ## Count spots of one arm but its hand's end: shoulder, elbow and wrist.
  ENDS = 12  ## Locate first end of hand among spots.
  SPOTS_TRUNK = 16  ## Locate first spot of trunk of lead.
  LANDINGS = 56  ## Locate first place hand is to land on.
  LINKS* = 12  ## Count capsules of four arms, which come before those of trunks.


func initSite*(bearing, height: float): Site =
  ## Find place on trunk at some height, by its bearing: anticlockwise from straight ahead.
  ##   Trunk there is two rounds side by side, so skin is flat between them and round past them.
  let (ahead, left) = (cos(bearing), sin(bearing))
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


func initSite*(side: Side): Site =
  ## Find place on top of shoulder, between neck and arm, where hand is laid over it.
  let hand = if side == Side.Left: -1.0 else: 1.0
  Site(at: (OUT_LAID * hand, 0.0, TOP_GIRDLE), away: (0.0, 0.0, 1.0))


func toFrame*(site: Site; out_by, heading, size: float): Vector =
  ## Read place this far off skin, from floor under dancer who faces so.
  let
    own = (site.at + site.away * out_by) * size
    (c, s) = (cos(heading), sin(heading))
  (own.x * c - own.y * s, own.x * s + own.y * c, own.z)

func dancer*(arm: Arm): Dancer = Dancer(ord(arm) div 2)
  ## Name dancer whose arm it is.

func side*(arm: Arm): Side = Side(ord(arm) mod 2)
  ## Name side arm is on.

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

func heading*(figure: Figure, who: Dancer): float = figure.turned.heading(who)
  ## Read which way hips of dancer face, as couple were last placed.


func hold*(figure: Figure): Hold = figure.contact.hold
  ## Read which hands are joined.


func tip*(figure: Figure, arm: Arm): lent Spot = figure.spots[ENDS+ord(arm)]
  ## Read end of hand.


func landing*(figure: Figure, arm: Arm): lent Spot = figure.spots[LANDINGS+ord(arm)]
  ## Read place hand is about to rest on.

func elbow*(figure: Figure, arm: Arm): Vector = figure.spots[SPOTS_ARM*ord(arm)+1].at
  ## Read where elbow is, as couple were last placed.

func wrist*(figure: Figure, arm: Arm): Vector = figure.spots[SPOTS_ARM*ord(arm)+2].at
  ## Read where wrist is, as couple were last placed.


func isKept(a, z: Capsule): Option[float] =
  ## Say how far apart two capsules stay, or none where they may meet or cannot.
  ##   Parts next to each other on one body overlap at their joint, so they are left out.
  if a.arm.isNone and z.arm.isNone:
    let is_wide = a.part == z.part and a.part in {Part.Torso, Part.Hips}
    return if a.dancer != z.dancer and is_wide: some(GAP_TRUNK) else: none(float)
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


func isLet(contact: Contact, a, z: Capsule): bool =
  ## Say whether two parts may touch: hands that hold, are about to or just did.
  ##   Hands that take same hand from each other may touch too, as all three then meet.
  if a.part != Part.Hand or z.part != Part.Hand: return false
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
  ## Build place on partner where end of this arm's hand rests: half its own thickness off skin.
  let partner = if arm.dancer == Dancer.Lead: Dancer.Follow else: Dancer.Lead
  Spot(
    first: NONE,
    second: NONE,
    share_place: float(ord(partner)),
    dancer: partner,
    own: site.at * stature[partner] +
      site.away * (RADIUS_HAND * stature[arm.dancer] + 1.5 * GAP_SKIN),
    is_chest: true,
  )


func initFigure*(contact: Contact, stature: array[Dancer, float] = [1.0, 1.0]): Figure =
  ## Build couple in one contact: what each spot moves with, each capsule and each pair kept clear.
  ##   Nothing here changes with pose, so it is built once for each contact.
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
    if contact.lands[arm].isSome:
      result.spots[LANDINGS+ord(arm)] = initSpot(contact.lands[arm].get, arm, stature)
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
      for k, own in [trunk.a, trunk.z]:
        result.spots[base+k] = Spot(
          first: NONE,
          second: NONE,
          share_place: float(ord(who)),
          dancer: who,
          own: own * stature[who],
          is_chest: trunk.is_chest,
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
      result.pairs[result.bound] = Pair(
        a: a, z: z, gap: gap.get, is_let: contact.isLet(result.capsules[a], result.capsules[z])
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


func place*(figure: var Figure, turned: array[Dancer, float], pose: Pose) =
  ## Put every spot where pose has it, with its slope by waist, and ball round each capsule.
  ##   Turn of each dancer is asked each time, so no spot can stand by turn of another moment.
  ##   Hot path: runs once for each weighing of pose.
  ##     Its work is constant, 56 spots and 32 capsules, and it allocates nothing.
  figure.turned = turned
  var axes: array[Dancer, tuple[hips, chest: tuple[c, s: float]]]
  for who in Dancer:
    let
      hips = figure.heading(who)
      chest = hips + pose[who.waist]
    axes[who] = ((cos(hips), sin(hips)), (cos(chest), sin(chest)))

  template put(spot: var Spot; aside, ahead: float) =
    ## Put spot that is part of trunk, whose middle stands there.
    let
      (c, s) = if spot.is_chest: axes[spot.dancer].chest else: axes[spot.dancer].hips
      (right, fore) = (spot.own.x, spot.own.y)
    spot.at = (aside + right * c - fore * s, ahead + right * s + fore * c, spot.own.z)
    if spot.is_chest: spot.turning = (-right * s - fore * c, right * c - fore * s, 0.0)

  for who in Dancer:
    let
      share = float(ord(who))
      size = figure.stature[who]
      (x, y) = (pose[ASIDE] * share, pose[APART] * share)
      (cos_chest, sin_chest) = axes[who].chest
    for i in 0..<2 * TRUNK.len: figure.spots[SPOTS_TRUNK+2*TRUNK.len*ord(who)+i].put(x, y)

    # Put arms: shoulder rides with its elbow by fixed share.
    for side in Side:
      let
        arm = arm(who, side)
        base = SPOTS_ARM * ord(arm)
        out_side = OUT_SHOULDER * size * arm.hand
        rest = 1.0 - SHARE_GIRDLE
        (elbow, wrist) = (pose.point(arm.elbow), pose.point(arm.wrist))
      figure.spots[base].at = (
        (x + out_side * cos_chest) * rest + elbow.x * SHARE_GIRDLE,
        (y + out_side * sin_chest) * rest + elbow.y * SHARE_GIRDLE,
        UP_SHOULDER * size * rest + (elbow.z + UPPER * size) * SHARE_GIRDLE,
      )
      figure.spots[base].turning = (-out_side * sin_chest * rest, out_side * cos_chest * rest, 0.0)
      figure.spots[base+1].at = elbow
      figure.spots[base+2].at = wrist
      template tip: untyped = figure.spots[ENDS+ord(arm)]
        ## Alias end of hand, since `let` of object copies it.
      template landing: untyped = figure.spots[LANDINGS+ord(arm)]
        ## Alias place hand is to land on.
      if figure.contact.lands[arm].isSome:
        let share = float(ord(landing.dancer))
        landing.put(pose[ASIDE] * share, pose[APART] * share)
      if tip.first == NONE:
        let share = float(ord(tip.dancer))
        tip.put(pose[ASIDE] * share, pose[APART] * share)
        continue
      tip.at = pose.point(tip.first) * tip.share_first
      if tip.second != NONE: tip.at = tip.at + pose.point(tip.second) * tip.share_second

  # Put ball round each capsule, so far pairs are passed over by one test.
  for capsule in figure.capsules.mitems:
    let (a, z) = (figure.spots[capsule.a].at, figure.spots[capsule.z].at)
    capsule.middle = (a + z) * 0.5
    capsule.reach = 0.5 * distance(a, z) + max(capsule.radius_a, capsule.radius_z)


func between*(
  a_from, a_to, z_from, z_to: Vector; radii_a, radii_z: tuple[first, last: float]
): tuple[gap, share_a, share_z: float, away: Vector] {.inline.} =
  ## Measure gap between two capsules, where on each it is, and which way first leaves second.
  let
    along_a = a_to - a_from
    along_z = z_to - z_from
    offset = a_from - z_from
    square_a = dot(along_a, along_a)
    square_z = dot(along_z, along_z)
    both = dot(along_a, along_z)
    offset_a = dot(along_a, offset)
    offset_z = dot(along_z, offset)
    flat = square_a * square_z - both * both

  # Find closest points of two axes, each held on its own line.
  var share_a =
    if flat > 1e-12: clamp((both * offset_z - offset_a * square_z) / flat, 0.0, 1.0) else: 0.5
  var share_z = (both * share_a + offset_z) / square_z
  if share_z < 0.0 or share_z > 1.0:
    share_z = clamp(share_z, 0.0, 1.0)
    share_a = clamp((both * share_z - offset_a) / square_a, 0.0, 1.0)

  # Read gap less both radii there.
  let
    apart = offset + along_a * share_a - along_z * share_z
    length = norm(apart)
    radius_a = radii_a.first * (1.0 - share_a) + radii_a.last * share_a
    radius_z = radii_z.first * (1.0 - share_z) + radii_z.last * share_z
  (length - radius_a - radius_z, share_a, share_z, apart * (1.0 / max(length, 1e-9)))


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
