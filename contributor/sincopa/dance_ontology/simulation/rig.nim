## List every measurement simulation is built from, each with where it came from.
##
##   Rig is tape's numbers: rounds of torso, neck and head,
##     lengths of arm's three links, and how far each joint will go before
##     it hurts.  Radii and reaches are derived from them, never entered.
##   Figures are mixed-sex midpoints of ANSUR II (2012) medians, with
##     NASA-STD-3000 and AAOS tables for joints.  Male / female:
##       chest round 1.00 / 0.92 and waist 0.94 / 0.86, so one-cylinder
##         torso takes 0.95;  neck round 0.39 / 0.34 -> 0.37;  head 0.57 / 0.55
##         -> 0.56;  stature 1.76 / 1.62 -> crown at 1.69;  acromion height
##         1.44 / 1.33 -> shoulders at 1.40;  biacromial breadth 0.40 / 0.36
##         with joint's centre two centimetres or so inside bone
##         -> shoulders 0.18 out from axis;  acromion to radiale 0.34 /
##         0.31 less that offset -> upper arm of 0.31;  radiale to stylion
##         0.27 / 0.24 -> forearm of 0.25;  grip's centre about 0.08 past wrist
##         crease;  hand length 0.193 / 0.180 -> hand of 0.19;  palm length 0.116 /
##         0.108 -> 0.11;  hand breadth 0.088 / 0.078 -> 0.083;  hand round 0.212 /
##         0.187 -> 0.20;  forearm round 0.27 -> limb radius 0.045.
##       Relaxed hand: middle finger at rest with arm hanging, 32, 27 and 10 degrees at
##         its three joints (Lee and Jung 2010, forty adults), curled further so hanging
##         hand shortens to 0.77 of straight, as measured (Garrett 1971) -> fingertip 0.15
##         from wrist crease, about 30 degrees toward palm.  Derived: no study measures
##         that distance.
##       Shoulder extension 50-60 degrees and horizontal abduction 40-45 are
##         held to 45 behind frontal plane; adduction across body to 130
##         past sagittal plane, cap that never binds, since trunk stops arm
##         first (`ACROSS_UPPER`); humeral rotation 90 in and 105 out, with
##         ease of 25 at either end, so that rotation costs nothing to 65 in
##         and 80 out (AAOS: 70 and 90) and is refused past 90 and 105 (AMA
##         Guides: 90 in; Boone and Azen 1979: 104 out) -- tables disagree by
##         about ease's width, and ease is where they disagree;
##         elbow flexion 140-150 held to 140; wrist flexion 75 and extension
##         70 taken as one 60 degree cone, since forearm's own rotation
##         can turn plane it bends in.
##       Upper arm's direction is held to shoulder's edge as well, which two studies
##         measured (`shoulder`): extension and adduction above stand beside it, and
##         whichever binds first holds.  Edge has no ease; these ranges keep theirs.
##   Ranges are what dancer will do without pain, not what joint can
##     be forced to.  Past range is refused, and joint is named;
##     last stretch before it is reported as strain, so pose near its edge
##     is seen coming.
##   Torso's section is ellipse of tape's round: chest and waist
##     are about three quarters as deep as they are broad (ANSUR chest depth
##     0.25 to breadth 0.31, waist 0.22 to 0.30), and round section of
##     same girth stands 3 cm too far out at front and 3 cm too far in at
##     flank -- enough to refuse forearm laid across one's own belly,
##     which is first thing crossed hold does.  Neck and head stay
##     round.
##     Cost: one more number in rig, and contact test that scales
##       section to circle first.  Accepted -- alternative is model
##       that reports handshake as strain.

{.experimental: "strictFuncs".}

import std/math

from ../src/dance_ontology/measure import `'deg`, `*`, `+`, `-`, `/`, `<`, `<=`, max, Metres, min,
  Radians, toRadians


type  #  Define body's parts and bands, arm's freedoms and their ranges, and rig of tape.
  Part* {.pure.} = enum  ## Define three cylinders body is made of, floor upward.
    Torso, Neck, Head

  Band* {.pure.} = enum  ## Define where pair of joined hands is carried.
    ##   Named for body part, not for word of dance: which of
    ##     these is "low" is put on outside simulation.
    Torso,  ## Mark band about chest, below shoulder line.
    Neck,  ## Mark band about neck, between shoulders and chin.
    Crown  ## Mark band over head, clear of it.

  Dof* {.pure.} = enum  ## Define freedoms of arm that have ends.
    Extend,  ## Mark upper arm behind frontal plane, in degrees of angle.
    Across,  ## Mark upper arm across body, past sagittal plane.
    Twist,  ## Mark upper arm turned about its own length: in is negative.
    Bend,  ## Mark elbow, nought when straight.
    Wrist  ## Mark hand off line of forearm, whichever way.

  Collar* {.pure.} = enum  ## Define freedoms of shoulder girdle on its collarbone, at breastbone.
    Fore,  ## Mark girdle swung about trunk's up: protraction positive, retraction negative.
    Up  ## Mark girdle swung about trunk's fore: elevation positive, depression negative.

  Range* = object  ## Define how far one freedom goes, and where it starts to strain.
    lower*, upper*: Radians  ## Hold ends.  Past either is refused.
    ease_lower*, ease_upper*: Radians
      ## Measure how far short of each end strain begins.
      ##   Nought where end is stop that can be leant on.
    neutral*: Radians
      ## Locate where joint rests; elbow's is where `rigid` springs held arm's elbow.

  Rig* = object  ## Define tape's numbers, and joints' ranges.
    round*: array[Part, Metres]  ## Hold circumferences.
    flat*: array[Part, float]  ## Hold depth over breadth of section: one is
                               ##   round; chest is about three quarters.
    top*: array[Part, Metres]  ## Hold height each part stops at.
                               ##   Torso stops under shoulder joints by slope of shoulders, so
                               ##     raised arm clears it.
    hip*: Metres  ## Locate where torso starts.
    shoulder_out*: Metres  ## Measure each shoulder joint from axis, sideways.
    shoulder_up*: Metres  ## Measure its height.
    upper*, fore*, hand*: Metres  ## Measure shoulder to elbow, elbow to wrist, wrist to fingertip.
    palm*: Metres  ## Measure wrist to knuckles.
    carry*: Metres  ## Measure wrist to where hand is carried, which band is asked of.
    relaxed*: Metres
      ## Measure wrist to fingertip of free hand, hanging relaxed with fingers half curled.
    curled*: Radians  ## Measure how far that fingertip lies off hand's own line toward palm.
    hand_round*: Metres  ## Measure hand's girth round knuckles, thumb left out.
    hand_broad*: Metres  ## Measure hand's breadth across knuckles.
    limb*: Metres  ## Measure half of arm's thickness.
    range*: array[Dof, Range]
    waist*: Range  ## Bound thoracic rotation: shoulders yawing on hips.
    collar*: array[Collar, Range]  ## Bound girdle's two swings about where collarbone
                               ##   meets breastbone, each with its ease.
    band*: array[Band, tuple[lower, upper: Metres]]  ## Bound hand heights offered per band.


const  #  Bound adduction and wrist's cone, where clinical figure and tape differ.
  ACROSS_UPPER = toRadians(130'deg)
    ## Bound adduction at clinical *horizontal* adduction, not hanging arm's.
    ##   Forty five is how far arm goes across with arm hanging, and what stops it there is belly;
    ##     raised, arm passes in front of chest to about hundred and thirty, and what stops it then
    ##     is chest.
    ##   Either way limit is trunk, which simulation collides already.
    ##   Reading is arcsin and cannot pass ninety, so at this figure cap never binds and body does
    ##     stopping -- as in life.
    ##   Measured: every chain jammed on old cap with arm raised.  Freed, chains
    ##     go from 18 to 47 of 56 questions and Reference from 193 to 223 of 231,
    ##     with nothing lost; every law holds, and mirror law was corrected on way.
  WRIST_UPPER = toRadians(60'deg)
    ## Bound cone under clinical flexion and extension, which are seventy to eighty.
    ##   Widened to seventy five and measured: chains carry 47 of 56 questions
    ##     either way, gaining one manner and losing another, so it is not what
    ##     binds and is left where tape had it until something shows it does.


const HUMAN* = Rig(
  round: [Metres(0.95), Metres(0.37), Metres(0.56)],
  flat: [0.75, 1.0, 1.0],
  top: [Metres(1.36), Metres(1.50), Metres(1.69)],
  hip: Metres(0.80),
  shoulder_out: Metres(0.18),
  shoulder_up: Metres(1.40),
  upper: Metres(0.31),
  fore: Metres(0.25),
  hand: Metres(0.19),
  palm: Metres(0.11),
  carry: Metres(0.08),
  relaxed: Metres(0.15),
  curled: toRadians(30'deg),
  hand_round: Metres(0.20),
  hand_broad: Metres(0.083),
  limb: Metres(0.045),
  range: [
    Range(
      lower: toRadians(-90'deg),
      upper: toRadians(45'deg),
      ease_lower: Radians(0.0),
      ease_upper: toRadians(20'deg),
      neutral: Radians(0.0),
    ),
    Range(
      lower: toRadians(-90'deg),
      upper: ACROSS_UPPER,
      ease_lower: Radians(0.0),
      ease_upper: toRadians(20'deg),
      neutral: Radians(0.0),
    ),
    Range(
      lower: toRadians(-90'deg),
      upper: toRadians(105'deg),
      ease_lower: toRadians(25'deg),
      ease_upper: toRadians(25'deg),
      neutral: Radians(0.0),
    ),
    Range(
      lower: Radians(0.0),
      upper: toRadians(140'deg),
      ease_lower: Radians(0.0),
      ease_upper: toRadians(35'deg),
      neutral: toRadians(30'deg),
    ),
    Range(
      lower: Radians(0.0),
      upper: WRIST_UPPER,
      ease_lower: Radians(0.0),
      ease_upper: toRadians(20'deg),
      neutral: Radians(0.0),
    ),
  ],
  waist: Range(
    lower: toRadians(-40'deg),
    upper: toRadians(40'deg),
    ease_lower: toRadians(15'deg),
    ease_upper: toRadians(15'deg),
    neutral: Radians(0.0),
  ),
  collar: [
    Range(
      lower: toRadians(-25'deg),
      upper: toRadians(25'deg),
      ease_lower: toRadians(10'deg),
      ease_upper: toRadians(10'deg),
      neutral: Radians(0.0),
    ),
    Range(
      lower: toRadians(-10'deg),
      upper: toRadians(40'deg),
      ease_lower: toRadians(5'deg),
      ease_upper: toRadians(10'deg),
      neutral: Radians(0.0),
    ),
  ],
  band: [
    (Metres(1.00), Metres(1.35)),
    (Metres(1.40), Metres(1.50)),
    (Metres(1.735), Metres(2.00)),
  ],
)
  ## Describe average adult.
  ##   Crown band starts limb's radius over head so hand carried there clears it by construction.
  ##   Waist is thoracic rotation, forty degrees each way, clinical; its ease is
  ##     assumed at fifteen, since tables give end and not where end starts to
  ##     cost.
  ##   Collar is shoulder girdle swinging on collarbone about its joint at
  ##     breastbone (Kapandji): protraction and retraction about twenty five
  ##     degrees each way, elevation forty and depression ten.  Twelve
  ##     centimetres out from that joint, twenty five degrees carries shoulder
  ##     five centimetres fore or aft and forty carries it eight up: shrug and
  ##     roll of shoulder that tape does not have and dancer does.  Eases
  ##     assumed, as waist's is.


func halfBreadth*(rig: Rig, part: Part): Metres =
  ## Measure side to side, from axis: what tape's round makes ellipse of
  ##   part's flatness (Ramanujan's perimeter, inverted).
  let flatness = rig.flat[part]
  rig.round[part] / (PI * (3.0 * (1.0 + flatness) -
                           sqrt((3.0 + flatness) * (1.0 + 3.0 * flatness))))

func halfDepth*(rig: Rig, part: Part): Metres =
  ## Measure front to back, from axis.
  rig.flat[part] * halfBreadth(rig, part)

func radius*(rig: Rig, part: Part): Metres = rig.round[part] / (2.0 * PI)
  ## Give round as one number: radius of circle of that round.

func bottom*(rig: Rig, part: Part): Metres =
  ## Find height part starts at: hip, or top of part below.
  case part
  of Part.Torso: rig.hip
  of Part.Neck: rig.top[Part.Torso]
  of Part.Head: rig.top[Part.Neck]

func handThick*(rig: Rig): Metres = (rig.hand_round - 2.0 * rig.hand_broad) / (PI - 2.0)
  ## Derive hand's thickness, from its round and breadth.
  ##   Hand's section is stadium: flat palm and back, round edges.  Its round is two flats
  ##     and one circle of thickness, so tape's 0.20 and 0.083 give 0.030.

func gripAtPalm*(rig: Rig): Metres = rig.palm / 2.0
  ## Measure how far past wrist hands meet held palm to palm: full handshake holds partner's hand
  ##   across middle of palm.

func gripAtTips*(rig: Rig): Metres = rig.hand - handThick(rig) / 2.0
  ## Measure how far past wrist hands meet held by fingertips: hooked fingers hold at hand's end.

func handLong*(rig: Rig, depth: Metres): Metres = min(rig.hand, depth + handThick(rig))
  ## Measure how far past wrist hand that holds `depth` deep reaches: fingers past join curl round
  ##   partner's hand, about one thickness deep.
  ##   Hand held at fingertips is whole hand.
  ##   Free hand holds nothing, and hangs relaxed instead (`rigid.relaxedCapsules`).

func span*(rig: Rig): Metres = rig.upper + rig.fore + gripAtTips(rig)
  ## Measure shoulder to join with everything straight and hands held by fingertips: as far as
  ##   hand goes.

const  #  Bound grip's cone and twist, two hands held palm to palm.
  GRIP_CONE_PALM* = toRadians(30'deg)
    ## Set how far two palms held palm to palm tilt off facing each other.  Derived, since no
    ##   study measures it: slip limit of dry palm skin pressed flat, arctan of its friction
    ##   of 0.5 to 0.62 (Derler and Gerhardt 2012; Zhang and Mak 1999), 27 to 32 degrees.
    ##   Each hand presses along its own palm's normal onto partner's palm, so angle between
    ##   palms is angle of that press.
  GRIP_TWIST_PALM* = toRadians(60'deg)
    ## Set how far two hands held palm to palm turn off fingers opposed, where they meet: stop,
    ##   and not comfort.  Derived, since no study measures it.  Arms turn hands by their own
    ##   joints, so this is skin alone: finger pad twisted on glass slips whole at 16 to 59
    ##   degrees, mean of each person (du Bois de Dunilac et al. 2023).  Comfort of forearm
    ##   and wrist ends near 30 degrees (Kee and Karwowski 2001; Khan et al. 2009).

func gripFreedom*(rig: Rig, depth: Metres): tuple[cone, twist: Radians] =
  ## Measure how far two joined hands turn against each other, when they meet this far past wrist.
  ##   Palm to palm, hands lock; by fingertips, hooked fingers turn freely.  So straight
  ##     connection holds anywhere from fingertips to full handshake, and connection that
  ##     curls holds at fingertips alone (Architect, issue 375).  Between, freedom grows in
  ##     step with depth.  Assumed: that step.
  let toward = clamp((depth - gripAtPalm(rig)) / (gripAtTips(rig) - gripAtPalm(rig)), 0.0, 1.0)
  (GRIP_CONE_PALM + toward * (Radians(PI) - GRIP_CONE_PALM),
   GRIP_TWIST_PALM + toward * (Radians(PI) - GRIP_TWIST_PALM))


func touching*(rig: Rig): Metres = 2.0 * halfDepth(rig, Part.Torso)
  ## Give closest two bodies stand: chest to chest.

const SLACK* = toRadians(0.5'deg)
  ## Set slack: past stop that has no ease by less than this is at that stop: engine solves
  ##   its limits rather than clamping them, so joint leant on its stop reads hair
  ##   past it.

func mirrored*(range: Range): Range =
  ## Mirror range of joint for arm on other side: ends swap and turn sign, each ease goes with
  ##   its end, and neutral turns sign.
  Range(
    lower: -range.upper,
    upper: -range.lower,
    ease_lower: range.ease_upper,
    ease_upper: range.ease_lower,
    neutral: -range.neutral,
  )

func strainRange*(range: Range, value: Radians): float =
  ## Measure how far into ease before either end `value` sits: nought outside every
  ##   ease, one at end, more past it.
  ##   Stop with no ease costs nothing to lean on, and counts only once value is past it by more
  ##     than `SLACK`, in units of whole range.
  let width = range.upper - range.lower
  var worst = 0.0
  if range.ease_upper > Radians(0.0):
    worst = max(worst, 1.0 - (range.upper - value) / range.ease_upper)
  elif value > range.upper + SLACK:
    worst = max(worst, 1.0 + (value - range.upper) / width)
  if range.ease_lower > Radians(0.0):
    worst = max(worst, 1.0 - (value - range.lower) / range.ease_lower)
  elif value < range.lower - SLACK:
    worst = max(worst, 1.0 + (range.lower - value) / width)
  max(0.0, worst)

func margin*(range: Range, value: Radians): float =
  ## Measure how far `value` is inside range, in units of ease at nearer
  ##   end: one and more is comfortable, nought is edge, negative is past it.
  ##   End with no ease is stop that costs nothing to lean on, so
  ##     margin there is counted in other end's ease and is only ever
  ##     negative when value is past stop.
  let
    from_lower = value - range.lower
    from_upper = range.upper - value
    unit_lower = if range.ease_lower > Radians(0.0): range.ease_lower else: range.ease_upper
    unit_upper = if range.ease_upper > Radians(0.0): range.ease_upper else: range.ease_lower
  var
    margin_lower = if range.ease_lower > Radians(0.0): from_lower / unit_lower
          elif from_lower < Radians(0.0): from_lower / unit_lower
          else: Inf
    margin_upper = if range.ease_upper > Radians(0.0): from_upper / unit_upper
          elif from_upper < Radians(0.0): from_upper / unit_upper
          else: Inf
  min(margin_lower, margin_upper)
