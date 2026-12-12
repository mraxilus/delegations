## Draw one dancer: circle, with small chevron at its centre for
##     facing.
##
##   Boundary is circle of `RADIUS_BODY`, one constant read by drawing, hands and routing.
##     So "on border" is true by construction rather than by two pieces of code agreeing.
##     Cost of circle: dancer of any other shape changes every reader of
##         that constant.  Accepted -- dancer seen from above is round, and
##         nothing on bench has wanted otherwise.
##   Rim is drawn quiet and whole, broken only where hand mark sits on it.
##     How far arm has been carried round is said by connection wrapping body.
##     It is not said by second arc filling up around it.
##     Cost of quiet rim: arm carried past full turn looks like one
##         carried less.  Accepted while nothing on bench stores more than
##         one turn; `PROVENANCE.md` keeps question open.
##   Hands sit on rim, each in its own side's colour, lead's one shade
##       deeper than follow's.
##     Cost of hands on rim: hand cannot be drawn reaching across body.
##       So what arm does is said entirely by its connection.
##       Accepted -- rule 3 places hands at rim's slots and nowhere else.
##   Six spots of rule 3 are bearings off dancer's own facing, never off page.
##     Turn dancer and their spots turn too.
##     Cost of dancer-relative bearings: reader comparing two dancers'
##         spots must turn one in their head.  Accepted -- rule is worded
##         from dancer's own front, and drawing follows rule.

{.experimental: "strictFuncs".}

import std/[math, options, strformat]

import ./[geometry, pose, style, terms]


const  #  Set size of body seen from above, and of its boundary.
  RADIUS_BODY* = 20.0  ## Set radius of dancer, seen from above; their hands sit on its rim.
  WIDTH_RIM* = 2.2  ## Set one width for whole boundary.

const  #  Set size of chevron that points where dancer faces.
  EXTENT_CHEVRON_OUT* = 7.0  ## Set how far centred chevron reaches forward.
  EXTENT_CHEVRON_BACK = 1.0  ## Set how little chevron reaches back.
  EXTENT_CHEVRON_ACROSS = 5.0  ## Set half chevron's width, well inside rim.
  WIDTH_CHEVRON = 1.6  ## Set width chevron's two legs are drawn at.

const  #  Place hands on rim, and measure how far their marks and captions reach.
  STEP_RIM* = 3'deg  ## Set angle between samples when route walks rim.
  BEARING_HOME* = 90'deg  ## Place hand at home one quarter of rim from front.
  RADIUS_HAND* = 6.0  ## Set hand mark's radius, or half its side.
  EXTENT_HAND* = RADIUS_BODY + RADIUS_HAND + 2
    ## Measure how far hand mark reaches from centre of its body, with two of room past it.
  RADIUS_CAPTION* = EXTENT_HAND  ## Place caption just past hand that it names.
  FADE_FREE = 0.5  ## Set how far hand nobody holds fades, keeping its hue.

const  #  Set room between marks on rim: slots off side, and rim's gap round hand.
  OFFSET_SLOT = 44'deg
    ## Set how far round rim `front` and `back` sit from side.
    ##   Wide enough that no two marks ever touch: two need 34.9 degrees on this rim.
    ##   Narrow enough that spot still belongs to its own side.
    ##   Drawn convention, not something dance says; `PROVENANCE.md` keeps it on open list.
  GAP_HAND* = fromRadians(arcsin((RADIUS_HAND + CAP) / RADIUS_BODY))
    ## Set rim's clearance around hand mark: same reach connection keeps, turned into arc.
    ##   So boundary and reach stop at one border.

const  #  Set size of hand marks, and daylight reach leaves past what it clears.
  WIDTH_MARK* = 1.5  ## Set width hand mark is outlined at.
  RADIUS_DOT = 2.7  ## Set radius of dot that says hand is held high.
    ##   Reached by `design/checks` through `{.all.}`, which finds high dot by it.
  RADIUS_CORNER = 1.5  ## Round corners of lead's square hand mark.
  GAP_SEEN* = 1.2  ## Leave plain daylight between reach and what it clears.
  STEPS_CHEVRON* = 6  ## Count discs along one leg of chevron, so V is kept clear as shape it is.

const  #  Set how far settled reach stays off each mark.
  CLEAR_LEAD* = RADIUS_HAND * sqrt(2.0) + WIDTH_MARK / 2 + CAP + GAP_SEEN
    ## Set how far settled reach stays off lead's hand.
    ##   Their mark is square, so its corner is far part of it (rule 22).
  CLEAR_FOLLOW* = RADIUS_HAND + WIDTH_MARK / 2 + CAP + GAP_SEEN
    ## Set how far settled reach stays off follow's hand, whose mark is circle.
  CLEAR_CHEVRON* = WIDTH_CHEVRON / 2 + CAP + GAP_SEEN
    ## Set how far settled reach stays off chevron's stroke.
    ##   Chevron is kept clear along its own two legs rather than as one disc over whole of it.
    ##     It is thin V pointing forward.
    ##     Disc that covered its apex would swallow middle of body.
    ##       It would send every reach right round outside, which is wrap rule 14 forbids.
    ##     So shape is cleared as it is drawn.


type Free* {.pure.} = enum  ## Define way hand nobody holds is drawn.
  Fade,  ## Draw at half strength, keeping its hue: free hand.
  Grey  ## Draw quiet outline: ghost of place hand left.



#[ Six Spots ]#

func bearingSlot*(arm: Arm, slot: Slot): Degrees =
  ## Get where one of six spots sits, as bearing off body's facing.
  ##   Two sides, and on each, place where arm hangs.
  ##     There one spot sits slightly towards dancer's front, and one slightly towards their back.
  ##     These are rule 3's six, named for what they are.
  let
    base = if arm == Arm.Left: -BEARING_HOME else: BEARING_HOME
    forward = if arm == Arm.Left: OFFSET_SLOT else: -OFFSET_SLOT
  base + (case slot
          of Slot.Front: forward
          of Slot.Back: -forward
          of Slot.Default: 0'deg)


func slotHand*(arm: Arm, level: Option[Level], modifier: Option[Modifier]):
    tuple[arm: Arm, slot: Slot] =
  ## Get one of six spots this hand settles in: whose side, how far round.
  ##   `above` never settles anywhere but its own side's default (rule 8).
  let settled = settleHold(level, modifier)
  if settled.isNone:
    return (arm, Slot.Default)
  ((if settled.get.whose == Whose.Own: arm else: other(arm)),
   settled.get.slot)


func sendsHold*(level: Option[Level], modifier: Option[Modifier]): Option[Sends] =
  ## Get which way round body this hold sends its line, where rules 4 and 5 say anything.
  ##   None where no rule sends it, and short way is taken.
  let settled = settleHold(level, modifier)
  if settled.isSome: settled.get.sends else: none(Sends)


func bearingHand*(facing: Degrees, arm: Arm, wind = 0'deg): Degrees =
  ## Get bearing hand sits at: round from front, past rest spot
  ##     by however far arm has been carried.
  facing + (if arm == Arm.Left: -1.0 else: 1.0) * (BEARING_HOME + wind)


func windSettled*(arm: Arm, level: Option[Level], modifier: Option[Modifier]): Degrees =
  ## Get winding that puts this hand in its slot.
  ##   Winding is measured off hand's own side, and runs towards back for either hand.
  ##     So this is only place two conventions are reconciled.
  ##   Hold that sends its line back way winds its hand back way too (rule 5).
  ##     That winding is positive, and under one turn.
  ##     Same spot either way round, but `border` breaks rim where winding says hand went.
  ##       So low lock wound round front would draw one stretch through both hands.
  ##       Check `checks.checkFrame` refuses that.
  let
    landed = slotHand(arm, level, modifier)
    aim = bearingSlot(landed.arm, landed.slot)
    front_way = if arm == Arm.Left: -BEARING_HOME - aim else: aim - BEARING_HOME
  if sendsHold(level, modifier) == some(Sends.BackWay): wrap360(front_way)
  else: front_way


func pointHand*(centre: Point, facing: Degrees, arm: Arm, wind = 0'deg): Point =
  ## Get where one hand is on rim.
  polar(centre.x, centre.y, RADIUS_BODY, bearingHand(facing, arm, wind))


func pointsHand*(pose: Pose): array[Dancer, array[Arm, Point]] =
  ## Get where all four hands are.
  for who in Dancer:
    for arm in Arm:
      result[who][arm] = pointHand(pose.place[who], pose.facing[who], arm, pose.wind[who][arm])



#[ Boundary ]#

func pointOutline*(centre: Point, theta: Degrees): Point =
  ## Get boundary point at world bearing.
  polar(centre.x, centre.y, RADIUS_BODY, theta)


func rim*(centre: Point; bearing_start, bearing_stop: Degrees; width = WIDTH_RIM): string =
  ## Draw one stretch of boundary, once and by one owner.
  let
    span = bearing_stop - bearing_start
    start = pointOutline(centre, bearing_start)
    stop = pointOutline(centre, bearing_stop)
    large = if abs(span) > 180'deg: 1 else: 0
    sweep = if span > 0'deg: 1 else: 0
    path_data = &"M{coordinates(start)} A{numeral(RADIUS_BODY)} {numeral(RADIUS_BODY)}" &
        &" 0 {large} {sweep} {coordinates(stop)}"
  &"""<path d="{path_data}" fill="none" stroke="{QUIET}" stroke-width="{width}"""" &
      " stroke-linecap=\"round\" stroke-linejoin=\"round\"/>"


func pointsChevron*(centre: Point, facing: Degrees): array[3, Point] =
  ## Get three points chevron is drawn through: wing, apex,
  ##     other wing.
  ##   One source for shape, so drawing and anything that has to
  ##       keep off it read same V (rule 22).
  let
    angle = radians(facing)
    forward = (x: sin(angle), y: -cos(angle))
    across = (x: cos(angle), y: sin(angle))
  [(centre.x - forward.x * EXTENT_CHEVRON_BACK - across.x * EXTENT_CHEVRON_ACROSS,
    centre.y - forward.y * EXTENT_CHEVRON_BACK - across.y * EXTENT_CHEVRON_ACROSS),
   (centre.x + forward.x * EXTENT_CHEVRON_OUT, centre.y + forward.y * EXTENT_CHEVRON_OUT),
   (centre.x - forward.x * EXTENT_CHEVRON_BACK + across.x * EXTENT_CHEVRON_ACROSS,
    centre.y - forward.y * EXTENT_CHEVRON_BACK + across.y * EXTENT_CHEVRON_ACROSS)]


func chevron*(centre: Point, facing: Degrees): string =
  ## Say facing, small and at centre of body.
  ##   In middle rather than on rim, because rim breaks for
  ##       hands and carries nothing else.  Centre is only part of
  ##       dancer nothing else uses.
  let
    drawn = pointsChevron(centre, facing)
    (wing_a, apex, wing_b) = (drawn[0], drawn[1], drawn[2])
  &"""<polyline points="{numeral(wing_a.x)},{numeral(wing_a.y)}""" &
      &""" {numeral(apex.x)},{numeral(apex.y)}""" &
      &""" {numeral(wing_b.x)},{numeral(wing_b.y)}" fill="none" stroke="{QUIET}"""" &
      &" stroke-width=\"{numeral(WIDTH_CHEVRON)}\" stroke-linecap=\"round\"" &
      " stroke-linejoin=\"round\"/>"


func border*(pose: Pose, who: Dancer): string =
  ## Draw dancer's whole boundary: one quiet outline, broken at hands.
  ##   It says nothing but *here is body*.
  ##   Rim takes no arm's colour as that arm winds round.
  ##     Ring would be second progress ring, saying what connection already says by wrapping.
  ##     So line keeps that job.
  let
    centre = pose.place[who]
    facing = pose.facing[who]
    wind = pose.wind[who]
    right = BEARING_HOME + wind[Arm.Right]
    left = BEARING_HOME + wind[Arm.Left]
    # Every stretch stops one hand-gap short of hand, so boundary never runs through mark.
    # Stretch that extreme winding has squeezed away is simply not drawn.
    stretches = [
      (right + GAP_HAND, 360'deg - left - GAP_HAND),  # behind
      (360'deg - left + GAP_HAND, 360'deg + right - GAP_HAND),  # across front
    ]
  for (start, stop) in stretches:
    if stop > start and not (stop =~ start):
      result.add rim(centre, facing + start, facing + stop)



#[ Hands And Furniture ]#

func fillLevel(level: Option[Level], arm: Arm, is_deep = false): string =
  ## Get fill that level draws as -- only place level becomes fill.
  if level == some(Level.Low):
    return if is_deep: DEEP[arm] else: INK[arm]
  if level == some(Level.Above):
    return &"url(#h{arm}{(if is_deep: \"d\" else: \"\")})"
  "none"


func hand*(
  centre_x, centre_y: float;
  is_leading: bool;
  arm: Arm;
  is_held = true;
  level = none(Level);
  free = Free.Fade;
): string =
  ## Draw one hand, in its own side's ink: lead's deep, follow's
  ##     plain.
  let
    ink = if is_leading: DEEP[arm] else: INK[arm]
    stroke = if is_held or free == Free.Fade: ink else: QUIET
    fill = if is_held: fillLevel(level, arm, is_leading) else: "none"
    faded = if is_held or free != Free.Fade: ""
            else: &" opacity=\"{FADE_FREE}\""
    dot = if level == some(Level.High):
            &"""<circle cx="{numeral(centre_x)}" cy="{numeral(centre_y)}"""" &
                &""" r="{numeral(RADIUS_DOT)}" fill="{stroke}"/>"""
          else: ""
    style = &"fill: {fill}; stroke: {stroke}; stroke-width: {numeral(WIDTH_MARK)}"
    shape =
      if is_leading:
        &"""<rect x="{numeral(centre_x - RADIUS_HAND)}" y="{numeral(centre_y - RADIUS_HAND)}"""" &
            &""" width="{numeral(2 * RADIUS_HAND)}"""" &
            &""" height="{numeral(2 * RADIUS_HAND)}" rx="{numeral(RADIUS_CORNER)}"""" &
            &""" style="{style}"{faded}/>"""
      else:
        &"""<circle cx="{numeral(centre_x)}" cy="{numeral(centre_y)}"""" &
            &""" r="{numeral(RADIUS_HAND)}" style="{style}"""" &
            &"{faded}/>"
  shape & dot


func renderRing*(pose: Pose): string =
  ## Draw orbit, only while one is happening.
  ##   Nothing else in picture is dashed.
  ##     So dashed circle says one thing: somebody is going round somebody.
  ##   It is centred on whoever is standing still -- partner, or midpoint when both travel.
  if pose.ring.isNone:
    return ""
  let (centre, radius) = pose.ring.get
  &"""<circle cx="{numeral(centre.x)}" cy="{numeral(centre.y)}" r="{numeral(radius)}"""" &
      &""" fill="none" stroke="{QUIET}" stroke-width="1"""" &
      """ stroke-dasharray="3 4"/>"""


func caption*(
  centre: Point, facing: Degrees, arm: Arm, text: string, wind = 0'deg, ink = FAINT
): string =
  ## Set hand's name just past it, growing outwards, in that hand's own ink.
  ##   Caption names one hand, and hand is drawn in colour that says whose it is.
  ##     So word that names it is written in same one.
  ##     Mark and its name are then one thing said twice, not two things reader has to pair up.
  ##   Lead's captions take deep shade and follow's plain,
  ##       as marks below them do.
  let
    point = polar(centre.x, centre.y, RADIUS_CAPTION, bearingHand(facing, arm, wind))
    delta_x = point.x - centre.x
    (anchor, shift_y) =
      if delta_x < -2: ("end", 3.0)
      elif delta_x > 2: ("start", 3.0)
      else: ("middle", if point.y < centre.y: -3.0 else: 8.0)
  &"""<text x="{numeral(point.x)}" y="{numeral(point.y + shift_y)}" text-anchor="{anchor}"""" &
      " style=\"" & fontLabel(8) & ";" &
      &""" fill: {ink}">{text}</text>"""
