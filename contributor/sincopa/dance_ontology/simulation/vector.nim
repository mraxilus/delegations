## Define points and directions in space, and few things done with them.
##
##   Three numbers and no more.  Simulation's whole geometry is capsules against
##       cylinders and against each other.  That needs distances, projections
##       and one rotation.  Nothing here knows what body is.
##   Three helpers are spelt out in scalars: `distance`, `closest` and
##       `axisNear`.  Operators serve every other path.  Planner measures each
##       near pair of capsules by `closest` each time it weighs pose (`plan`).
##     Reader's contact test runs `axisNear` (`contact`).  What scalars
##         save there over operators is unmeasured.
##     Cost: two spellings of same arithmetic.  Accepted -- scalar ones
##         are three, and each is few lines.
##   Zero test of length takes one metre as its scale, and of square its square.
##     Both pass through tolerance of `measure.nim` (Article IV.5).
##     One metre is order of one body, and floor of tolerance.
##     Cost: hand is tested at scale some five times its length.  Half thickness of arm is
##         tested at 22 times its own.
##   Two directions whose sine falls under `SINE_PARALLEL` count as one line, so axis across them
##       is taken another way.  Bound is chosen, and not tolerance: it keeps axis to ten digits.
##   Three guards keep their first bounds, under tolerance (`LENGTH_LEAST`, `DENOMINATOR_PARALLEL`,
##       `FACE_LEAST`).  Planner meets values between bound and tolerance thousands of times each
##       record.  Its path follows which side each falls (`PROVENANCE.md`, Rules deferred).
##   Vector under `LENGTH_LEAST` has no direction, so `unit` gives none.  It never gives nought
##       vector as direction (Article IV.4).
##     Cost: each caller unwraps it.  Caller that guards length first unwraps behind its guard.
##       Link of arm unwraps on length rig gives it, so link of no length fails at once.

{.experimental: "strictFuncs".}

import std/[math, options]

from ../src/dance_ontology/measure import cos, isNought, isNoughtSquare, Metres, Radians, sin


type  #  Define point and segment that every module of simulation measures with.
  Vector* = tuple[x, y, z: float]  ## Define point or direction, in metres.
  Capsule* = tuple[a, z: Vector, radius: Metres]  ## Define segment's two ends, and radius round it.

const  #  Set scale of zero test, and bounds under which direction, pair or face degenerates.
  SCALE_BODY* = 1.0
    ## Set metres zero test of length takes as its scale: order of one body.
    ##   Arm reaches 0.75 and crown stands 1.69 (`rig.HUMAN`).
  SINE_PARALLEL* = 1e-6
    ## Bound sine under which two directions count as one line.
    ##   Cross of unit directions rounds to some 1e-16, so axis across them keeps ten digits.
  LENGTH_LEAST = 1e-12  ## Bound metres under which vector has no direction, so `unit` gives none.
  DENOMINATOR_PARALLEL = 1e-12
    ## Bound `|a|²|b|² - (a·b)²` of two segments, metres to fourth, under which they run parallel.
  FACE_LEAST = 1e-12
    ## Bound square metres of face under which `linkedBy` reads four ends as one plane.

static:  # Validate guards that unwrap `unit`: face or sine they keep has direction.
  doAssert FACE_LEAST >= LENGTH_LEAST,
    "Face kept should have direction; got `" & $FACE_LEAST & "` under `" & $LENGTH_LEAST & "`."
  doAssert SINE_PARALLEL >= LENGTH_LEAST,
    "Sine kept should have direction; got `" & $SINE_PARALLEL & "` under `" & $LENGTH_LEAST & "`."


# Arithmetic of vectors, one operation to line.
func `+`*(a, b: Vector): Vector = (a.x + b.x, a.y + b.y, a.z + b.z)
func `-`*(a, b: Vector): Vector = (a.x - b.x, a.y - b.y, a.z - b.z)
func `-`*(a: Vector): Vector = (-a.x, -a.y, -a.z)
func `*`*(a: Vector, k: float): Vector = (a.x * k, a.y * k, a.z * k)
func `*`*(a: Vector, length: Metres): Vector = a * float(length)
func dot*(a, b: Vector): float = a.x * b.x + a.y * b.y + a.z * b.z


func cross*(a, b: Vector): Vector =
  ## Multiply vectors across, i.e. `a × b`.
  (a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x)

func norm*(a: Vector): float = sqrt(a.x * a.x + a.y * a.y + a.z * a.z)
  ## Measure length of vector, i.e. `‖a‖`.


func distance*(a, b: Vector): float =
  ## Measure straight distance between two points.
  let
    delta_x = a.x - b.x
    delta_y = a.y - b.y
    delta_z = a.z - b.z
  sqrt(delta_x * delta_x + delta_y * delta_y + delta_z * delta_z)


func unit*(a: Vector): Option[Vector] =
  ## Scale to length one, or give none under `LENGTH_LEAST`, where vector has no direction.
  let n = norm(a)
  if n < LENGTH_LEAST: none(Vector) else: some((a.x / n, a.y / n, a.z / n))


func spunBy*(v, axis: Vector; c, s: float): Vector =
  ## Turn `v` about unit `axis` by angle whose cosine and sine are `c` and `s` (Rodrigues).
  ##   Turn is anticlockwise looking down axis.
  ##   Form `carried` wants, for arm's forward kinematics and joint readings
  ##       that reader and laws take (`limb`).  Swing is known by dot and
  ##       cross of two directions, which are that cosine and sine already.  So
  ##       no angle need be taken and its cosine and sine found again.
  let
    k = cross(axis, v)
    d = dot(axis, v)
  (v.x * c + k.x * s + axis.x * d * (1.0 - c),
   v.y * c + k.y * s + axis.y * d * (1.0 - c),
   v.z * c + k.z * s + axis.z * d * (1.0 - c))


func spun*(v, axis: Vector; by: Radians): Vector =
  ## Turn `v` about unit `axis` by `by`.
  spunBy(v, axis, cos(by), sin(by))


func carried*(v, from_direction, to_direction: Vector): Vector =
  ## Move `v` by least rotation that takes unit `from_direction` to unit `to_direction`.
  ##   It is swing of joint, with no twist in it.
  ##   Singular only where two are opposite, where "least" is not one
  ##       rotation.  Any axis across them is taken, and law keeps model
  ##       off that line.
  let
    axis = cross(from_direction, to_direction)
    s = norm(axis)
    c = dot(from_direction, to_direction)
  if isNought(s, 1.0):  # Sine of unit directions, whose scale is one.
    if c > 0.0:
      return v
    var across = cross(from_direction, (1.0, 0.0, 0.0))
    if norm(across) < SINE_PARALLEL:
      across = cross(from_direction, (0.0, 1.0, 0.0))
    return spun(v, unit(across).get, Radians(PI))  # Guarded: one of two crosses is long.
  # Angle is atan2(s, c); its cosine and sine are c and s over their
  #     hypotenuse, which is one for unit directions and is divided out anyway.
  let hypotenuse = sqrt(s * s + c * c)
  spunBy(v, (axis.x / s, axis.y / s, axis.z / s), c / hypotenuse, s / hypotenuse)


func perpendicular*(a: Vector): Vector =
  ## Pick some unit direction at right angles to unit `a`, chosen same way each time.
  ##   Vector of no length has none, and fails at once.
  var b = cross(a, (0.0, 0.0, 1.0))
  if norm(b) < SINE_PARALLEL:
    b = cross(a, (1.0, 0.0, 0.0))
  unit(b).get


func angleBetween*(a, b: Vector): Radians =
  ## Measure unsigned angle between two unit vectors, safe at ends.
  Radians(arccos(clamp(dot(a, b), -1.0, 1.0)))


func signedAngle*(a, b, about: Vector): Radians =
  ## Measure angle from `a` to `b` turning anticlockwise about unit `about`,
  ##     both at right angles to it.
  Radians(arctan2(dot(cross(a, b), about), dot(a, b)))


func closest*(a, b, c, d: Vector): tuple[t, u, gap: float] =
  ## Find where two segments come nearest: fraction along each, and how far
  ##     apart they are there.
  ##   Written out in scalars: this is arm-against-arm test.
  let
    first_x = b.x - a.x
    first_y = b.y - a.y
    first_z = b.z - a.z
    second_x = d.x - c.x
    second_y = d.y - c.y
    second_z = d.z - c.z
    offset_x = a.x - c.x
    offset_y = a.y - c.y
    offset_z = a.z - c.z
    first_squared = first_x * first_x + first_y * first_y + first_z * first_z
    first_dot_second = first_x * second_x + first_y * second_y + first_z * second_z
    second_squared = second_x * second_x + second_y * second_y + second_z * second_z
    first_dot_offset = first_x * offset_x + first_y * offset_y + first_z * offset_z
    second_dot_offset = second_x * offset_x + second_y * offset_y + second_z * offset_z
    denominator = first_squared * second_squared - first_dot_second * first_dot_second
    is_first_point = isNoughtSquare(first_squared, SCALE_BODY * SCALE_BODY)
  var s, t: float
  if denominator < DENOMINATOR_PARALLEL:
    s = 0.0
  else:
    s = clamp(
      (first_dot_second * second_dot_offset - second_squared * first_dot_offset) / denominator,
      0.0,
      1.0,
    )
  if isNoughtSquare(second_squared, SCALE_BODY * SCALE_BODY):
    # Second is point, as face is: nearest point of first is its foot, not its start.
    t = 0.0
    s = if is_first_point: 0.0 else: clamp(-first_dot_offset / first_squared, 0.0, 1.0)
  else:
    t = (first_dot_second * s + second_dot_offset) / second_squared
  if t < 0.0:
    t = 0.0
    s = if is_first_point: 0.0 else: clamp(-first_dot_offset / first_squared, 0.0, 1.0)
  elif t > 1.0:
    t = 1.0
    s = if is_first_point: 0.0
        else: clamp((first_dot_second - first_dot_offset) / first_squared, 0.0, 1.0)
  let
    gap_x = a.x + first_x * s - (c.x + second_x * t)
    gap_y = a.y + first_y * s - (c.y + second_y * t)
    gap_z = a.z + first_z * s - (c.z + second_z * t)
  (s, t, sqrt(gap_x * gap_x + gap_y * gap_y + gap_z * gap_z))


func axisNear*(a, b: Vector; bottom, top: float): tuple[distance, near_x, near_y: float] =
  ## Measure least horizontal distance from segment `a`-`b` to vertical axis through origin.
  ##   Only part between heights `bottom` and `top` counts.
  ##   Give plan offset of nearest point too.
  ##   Infinite if none of segment is between them.
  ##   This is whole of cylinder test.  Caller has already widened
  ##       height band by limb's radius, so caps are covered too.
  let delta_z = b.z - a.z
  var lower, upper: float
  if isNought(delta_z, SCALE_BODY):
    if a.z < bottom or a.z > top:
      return (Inf, 0.0, 0.0)
    lower = 0.0
    upper = 1.0
  else:
    lower = (bottom - a.z) / delta_z
    upper = (top - a.z) / delta_z
    if lower > upper:
      swap lower, upper
    lower = max(lower, 0.0)
    upper = min(upper, 1.0)
    if lower > upper:
      return (Inf, 0.0, 0.0)
  let
    lower_x = a.x + (b.x - a.x) * lower
    lower_y = a.y + (b.y - a.y) * lower
    upper_x = a.x + (b.x - a.x) * upper
    upper_y = a.y + (b.y - a.y) * upper
    piece_x = upper_x - lower_x
    piece_y = upper_y - lower_y
    piece_squared = piece_x * piece_x + piece_y * piece_y
  var t = 0.0
  if not isNoughtSquare(piece_squared, SCALE_BODY * SCALE_BODY):
    t = clamp(-(lower_x * piece_x + lower_y * piece_y) / piece_squared, 0.0, 1.0)
  let
    near_x = lower_x + piece_x * t
    near_y = lower_y + piece_y * t
  (sqrt(near_x * near_x + near_y * near_y), near_x, near_y)


# Polylines: how far one winds on itself, and how far it runs in plan.
func linkedBy(a, b, c, d: Vector): float =
  ## Measure turns segment `a` to `b` and segment `c` to `d` wind round each other.
  ##   Turns are solid angle each sees other through, over four pi (Klenin and Langowski 2000).
  ##   Sign tells which way round, as same source signs it.
  ##   Nought where four ends lie in one plane, or two of them meet.
  let
    from_a = c - a
    from_a_far = d - a
    from_b = c - b
    from_b_far = d - b
  var faces = [cross(from_a, from_a_far), cross(from_a_far, from_b_far),
               cross(from_b_far, from_b), cross(from_b, from_a)]
  for face in faces:
    if norm(face) < FACE_LEAST: return 0.0
  # Guarded: each face reaches `FACE_LEAST`, which reaches `LENGTH_LEAST` (static check above).
  for face in faces.mitems: face = unit(face).get
  var solid = 0.0
  for k in 0..3: solid += arcsin(clamp(dot(faces[k], faces[(k + 1) mod 4]), -1.0, 1.0))
  let way = dot(cross(d - c, b - a), from_a)
  # Exact: tie of sign alone; near it four ends near one plane, and solid near nought either way.
  if way == 0.0: 0.0 else: copySign(solid, way) / (4.0 * PI)


func writhe*(points: openArray[Vector]): float =
  ## Measure turns polyline winds on itself: twice `linkedBy` of every two of its segments that
  ##     share no end.
  ##   Nought where it lies in one plane, and other way round in mirror.
  ##   Coil that hoop makes round straight line, as swan's (`read.writhe`, `plan`).
  for i in 0 ..< points.high:
    for j in i + 2 ..< points.high:
      result += 2.0 * linkedBy(points[i], points[i + 1], points[j], points[j + 1])


func runInPlan*(points: openArray[Vector]): Option[float] =
  ## Measure how far polyline runs in plan, in lengths of straight line in plan between its ends:
  ##     one where it runs straight there, and more as it bends.
  ##   None where ends stand within tolerance of one point in plan, since that line is its unit.
  let straight = hypot(points[^1].x - points[0].x, points[^1].y - points[0].y)
  if isNought(straight, SCALE_BODY):
    return none(float)
  var run = 0.0
  for i in 0 ..< points.high:
    run += hypot(points[i + 1].x - points[i].x, points[i + 1].y - points[i].y)
  some(run / straight)
