## Run `Objects` suite: one module of shared suite, which `../suites.nim` imports in order.

{.experimental: "strictFuncs".}

import ./fixtures


const  #  Fix two places, and tolerance and directions of metre-scale joins.
  PLACE_EARTH = Position(x: 0.2512598425822558, y: 0.9679196720314863, z: 0.0)
    ## Hold place one unit out from world origin, as demo's earth stands.
  PLACE_NEAR_ORIGIN = Position(x: 2.0e-6, y: -1.0e-6, z: 3.0e-6)
    ## Hold place few hundred kilometres from world origin, where coordinates keep metre.
  TOLERANCE_HOLD_METRE = 1.0e-3
    ## Bound, in metres, how far metre-scale construction stands off what built it.
    ##   Joined about its own point, then slid back, rounding is `ε` of distance slid:
    ##   tens of micrometres one unit out.
  ALONGS_METRE = [
    Direction(x: 1.0 / 3.0, y: 2.0 / 3.0, z: 2.0 / 3.0),
    Direction(x: 0.6, y: 0.0, z: 0.8),
    Direction(x: 0.0, y: 0.0, z: 1.0),
    Direction(x: -0.48, y: 0.6, z: 0.64),
  ]
    ## Hold unit directions metre-scale joins run along, none along axis but one.



suite "Objects":
  test "position inverts toMultivector":
    for place in PLACES:
      let recovered = position(place.toMultivector)
      check recovered.isSome
      check recovered.get =~ place


  test "every lift writes the coefficients its sum of blades names":
    # Lifts write one result rather than sum one blade for each term (see `boundary`).
    #   Sum is reference they are held to: point, horizon point, motor and slide.
    for i in 0..<SAMPLES:
      let (p, q) = (PLACES[i], PLACES[(i+1) mod SAMPLES])
      check p.toMultivector =~ p.x.e1 + p.y.e2 + p.z.e3 + 1.0.e4
      let d = Direction(x: q.x, y: q.y, z: q.z)
      check d.toMultivector =~ d.x.e1 + d.y.e2 + d.z.e3
      let motor = Motor(
        turn_x: p.x,
        turn_y: p.y,
        turn_z: p.z,
        slide_x: q.x,
        slide_y: q.y,
        slide_z: q.z,
        scalar: 0.1 * float(i),
        antiscalar: 1.0 + 0.01 * float(i),
      )
      check motor.toMultivector =~ motor.turn_x.e41 + motor.turn_y.e42 + motor.turn_z.e43 +
          motor.slide_x.e23 + motor.slide_y.e31 + motor.slide_z.e12 +
          motor.antiscalar.e1234 + initElement(Basis.scalar, motor.scalar)
      let offset = d.toMultivector
      check motorSliding(offset) =~ (0.5 * offset[Basis.E1]).e23 +
          (0.5 * offset[Basis.E2]).e31 + (0.5 * offset[Basis.E3]).e12 + 1.0.e1234


  test "a slide reads a weightless offset alone, and a motor reads back with no odd part":
    # Fault: `motorSliding` dropped weight and every other grade of its offset, in silence.
    #   `toMotor` dropped every odd grade of its motor, in silence too (repository issue 970).
    for i in 0..<SAMPLES:
      let
        p = PLACES[i]
        offset = Direction(x: p.x, y: p.y, z: p.z).toMultivector
        motor = motorSliding(offset)
      check motor.toMotor.toMultivector =~ motor
      expect AssertionDefect:
        discard motorSliding(offset + 1.0.e4)
      expect AssertionDefect:
        discard motorSliding(offset + 1.0.e23)
      expect AssertionDefect:
        discard toMotor(motor + 1.0.e1)
      expect AssertionDefect:
        discard toMotor(motor + 1.0.e423)


  test "the inner product of two directions is their classical dot product":
    # `inner` is how camera reads sides and cosines; classical form is reference.
    for i in 0..<SAMPLES:
      let
        (p, q) = (PLACES[i], PLACES[(i+1) mod SAMPLES])
        (d, e) = (Direction(x: p.x, y: p.y, z: p.z), Direction(x: q.x, y: q.y, z: q.z))
      check inner(d.toMultivector, e.toMultivector) =~ d.x * e.x + d.y * e.y + d.z * e.z


  test "position ignores scale of homogeneous point":
    for point in POINTS:
      for scale in [-7.5, -1.0, 0.25, 3.0]:
        let (plain, scaled) = (position(point), position(scale * point))
        check plain.isSome and scaled.isSome
        check plain.get =~ scaled.get


  test "shape follows grade":
    for i in 0..<SAMPLES:
      check classify(POINTS[i]) == some(Kind.Point)
      check classify(LINES[i]) == some(Kind.Line)
      check classify(PLANES[i]) == some(Kind.Plane)
    check classify(1.0 + POINTS[0]).isNone


  test "a point reads its grade against its largest coefficient, whatever its weight":
    # Guards against break on purpose that no case caught (repository issue 970):
    #   Library reads off point itself at weight under one, against its absolute tolerance.
    #   That reading takes point of half weight beside stray term under billionth for point.
    # Stray term stays under absolute tolerance, and above billionth of each weight below.
    let
      point = Position(x: 0.25, y: -0.5, z: 0.75).toMultivector
      stray = initElement(Basis.E12, 0.999e-9)
    for weight in [0.998, 0.9, 0.5, 1.0e-3]:
      check classify(weight * point + stray).isNone
      check classify(weight * point + (1.0e-12 * weight) * stray) == some(Kind.Point)


  test "support lies on its object":
    for i in 0..<SAMPLES:
      for geometry in [LINES[i], PLANES[i]]:
        let anchor = positionAnchor(geometry)
        check anchor.isSome
        check anchor.get.toMultivector ∧ geometry =~ 0


  test "support of line is perpendicular to its direction":
    for line in LINES:
      let (anchor, axis) = (positionAnchor(line), direction(line))
      check anchor.isSome and axis.isSome
      check dot(anchor.get - ORIGIN, axis.get) =~ 0


  test "direction of line is unit and lies at its horizon":
    for line in LINES:
      let axis = direction(line)
      check axis.isSome
      check norm(axis.get) =~ 1.0
      check axis.get.toMultivector ∧ line =~ 0


  test "a read takes no horizon answer from its caller":
    # Fault: five reads took `is_horizon` from caller (repository issue 970).
    #   Answer that disagreed with value gave wrong place or direction in silence.
    let line_horizon = ⊖PLANES[0]
    check positionAnchor(line_horizon).isNone
    check not compiles(positionAnchor(line_horizon, is_horizon = false))
    check not compiles(direction(line_horizon, is_horizon = false))
    check not compiles(directionHorizon(POINTS[0], is_horizon = true))
    check not compiles(directionNormalHorizon(LINES[0], is_horizon = true))
    check not compiles(directionNormal(line_horizon, is_horizon = false))
    var
      at = ORIGIN
      toward = Direction(x: 1.0, y: 0.0, z: 0.0)
    check not compiles(positionAnchorInto(line_horizon, false, at))
    check not compiles(directionHorizonInto(POINTS[0], true, toward))
    check not compiles(directionNormalInto(line_horizon, false, toward))


  test "frame of plane is orthonormal, inside plane, and normal to its normal":
    for plane in PLANES:
      let axes = frame(plane)
      check axes.isSome
      let (axis_first, axis_second, normal) =
        (axes.get.axis_first, axes.get.axis_second, axes.get.normal)
      check norm(axis_first) =~ 1.0
      check norm(axis_second) =~ 1.0
      check norm(normal) =~ 1.0
      check dot(axis_first, axis_second) =~ 0
      check dot(axis_first, normal) =~ 0
      check dot(axis_second, normal) =~ 0
      check axis_first.toMultivector ∧ plane =~ 0
      check axis_second.toMultivector ∧ plane =~ 0
      # Frame's own normal is same one `directionNormal` derives independently.
      check normal =~ directionNormal(plane).get


  test "a read into a target leaves it as it held where the read gives none":
    # Read that writes field by field builds no `Option`, which is copy on JS backend.
    #   So its target is what caller holds, and where read gives none caller still holds it.
    # Domain: each sample's horizon line, which has no anchor.
    #   Each sample's point, which names no horizon direction.
    #   One horizon plane, which has no normal, and zero direction.
    let
      place_held = Position(x: 7.0, y: -3.0, z: 5.0)
      heading_held = Direction(x: 0.6, y: 0.0, z: 0.8)
      plane_horizon = ⊖(POINTS[10] ∧ PLANES[0])
    for i in 0..<SAMPLES:
      var
        at = place_held
        toward = heading_held
      check not positionAnchorInto(⊖PLANES[i], at)
      check at =~ place_held
      check not directionHorizonInto(POINTS[i], toward)
      check toward =~ heading_held
    var
      normal = heading_held
      unit = heading_held
    check plane_horizon.isHorizon
    check not directionNormalInto(plane_horizon, normal)
    check normal =~ heading_held
    check not normalizeInto(Direction(x: 0.0, y: 0.0, z: 0.0), unit)
    check unit =~ heading_held


  test "object in horizon yields no anchor":
    for line in LINES:
      let attitude = ⊖line
      check attitude.isHorizon
      check positionAnchor(attitude).isNone
      check directionHorizon(attitude).isSome


  test "a value reads in the horizon or out of it alike at each scale":
    # Fault: norms of point at scale 1e-300 squared each coefficient to zero.
    #   So it read as horizon point (repository issue 970).
    #   Scale past `2^512` squared them to infinity.
    # Domain: point, line and plane of each sample, and their attitudes in horizon.
    #   Each at each power of two from `2^-1000` to `2^1000` by 100.
    #   That range keeps every coefficient normal.
    check not isHorizon(1.0e-300 * POINTS[0])
    for i in 0..<SAMPLES:
      for m in [POINTS[i], LINES[i], PLANES[i], ⊖LINES[i], ⊖PLANES[i]]:
        let expected = isHorizon(m)
        for exponent in countup(-1000, 1000, 100):
          checkpoint &"sample {i}, scale 2^{exponent}"
          check isHorizon(pow(2.0, float(exponent)) * m) == expected


  test "an object on either side of the ratio of the horizon reads alike at each scale":
    # Fault: case above held no object near ratio `TOLERANCE_ABS`.
    #   So each of these passed suite (review of repository issue 970):
    #     Scale by inexact factor.
    #     Bound of exact norms at 2^-540.
    #     Test of infinite weight alone.
    # Domain: point, line and plane of each sample.
    #   Weight scaled to last value that reads as horizon and to next.
    #   Each at each seventh power of two that keeps each coefficient normal.
    func weighted(m: Multivector, scale: float): Multivector =
      ## Scale each coefficient that weight norm reads, and keep each that it does not.
      for b in Basis:
        let is_weight = (|∘initElement(b, 1.0))[Basis.scalarAnti] != 0.0
        result[b] = if is_weight: scale * m[b] else: m[b]
    func isNormalAt(m: Multivector, exponent: int): bool =
      ## Report whether each nonzero coefficient of `m`, scaled by `2^exponent`, stays normal.
      for b in Basis:
        if m[b] != 0.0 and (pow(2.0, float(exponent)) * m[b]).classify != fcNormal: return false
      true
    for i in 0..<SAMPLES:
      for m in [POINTS[i], LINES[i], PLANES[i]]:
        # Halve interval of weight scale until its ends are adjacent doubles.
        var (low, high) = (0.0, 1.0)
        check m.weighted(low).isHorizon and not m.weighted(high).isHorizon
        while true:
          let middle = 0.5 * (low + high)
          if middle == low or middle == high: break
          if m.weighted(middle).isHorizon: low = middle else: high = middle
        for scale in [low, high]:
          let near = m.weighted(scale)
          check near.isHorizon == (scale == low)
          for exponent in countup(-1100, 1100, 7):
            if not near.isNormalAt(exponent): continue
            checkpoint &"sample {i}, weight scale {scale}, scale 2^{exponent}"
            check isHorizon(pow(2.0, float(exponent)) * near) == (scale == low)


  test "the incidence vocabulary answers what the classical forms answer, sign included":
    # Classical forms live HERE, in test, and algebra lives in `objects.nim`.
    #   -- holding two equal is project's purpose.
    #   It is also what pins every sign and argument order before anything downstream leans on them.
    #   Deterministic scatter, so failure names same case on every run.
    var seed = 3.0
    proc pseudo(): float =
      ## Step seeded scatter, and report its next value, between -20.5 and 20.5.
      seed = (seed * 97.31 + 33.77) mod 41.0
      seed - 20.5
    proc somewhere(): Position =
      ## Draw seeded place.
      Position(x: pseudo(), y: pseudo(), z: pseudo())
    proc someway(): Direction =
      ## Draw seeded direction of unit length, drawing again while it nears zero.
      var d = Direction(x: 0, y: 0, z: 0)
      while norm(d) < 0.1: d = Direction(x: pseudo(), y: pseudo(), z: pseudo())
      normalize(d).get

    # One fixed pin first:
    #   Point one unit along plane's own construction direction reads exactly +1.
    #   That is `plane ∨ point`, in that order.
    #     Other order negates and must not be what ships.
    let plane_pin = planeThrough(
      Position(x: 0, y: 0, z: 2).toMultivector,
      Direction(x: 0, y: 0, z: 1).toMultivector,
    )
    check depthAgainst(plane_pin, Position(x: 0, y: 0, z: 3).toMultivector) =~ 1.0
    check depthAgainst(plane_pin, Position(x: 0, y: 0, z: 2).toMultivector) =~ 0.0
    check depthAgainst(plane_pin, Position(x: 5, y: -4, z: 1).toMultivector) =~ -1.0
    # Doubled construction direction must change nothing: `planeThrough` unitizes.
    #   So depth read is metric whatever length caller's direction happened to have.
    let plane_doubled = planeThrough(
      Position(x: 0, y: 0, z: 2).toMultivector,
      Direction(x: 0, y: 0, z: 2).toMultivector,
    )
    check depthAgainst(plane_doubled, Position(x: 0, y: 0, z: 3).toMultivector) =~ 1.0

    for trial in 0..<100:
      let
        at = somewhere()
        along = someway()
        probe = somewhere()
        other = somewhere()
      # `depthAgainst` `planeThrough` is classical signed distance along normal.
      check depthAgainst(
        planeThrough(at.toMultivector, along.toMultivector), probe.toMultivector
      ) =~ dot(probe - at, along)
      # `distanceBetween` is classical Euclidean distance.
      check distanceBetween(probe.toMultivector, other.toMultivector) =~
          norm(probe - other)

    # Two ground spellings agree with each other and with what "ground" means.
    check depthAgainst(groundPlane(), Position(x: 3, y: -8, z: 5.5).toMultivector) =~ 5.5
    let level = levelPlaneThrough(Position(x: 1, y: 2, z: 4).toMultivector)
    check depthAgainst(level, Position(x: -9, y: 6, z: 7).toMultivector) =~ 3.0

    # Centroid, folded one place at time, against mean written out here.
    #   Sum of unit-weight points carries weight n and total of coordinates.
    #   So division `position` already does *is* averaging, which is claim.
    let places = [
      Position(x: 3.0, y: -1.0, z: 2.0), Position(x: -5.0, y: 4.0, z: 0.5),
      Position(x: 1.0, y: 9.0, z: -3.5), Position(x: 8.0, y: -2.0, z: 6.0),
    ]
    # Fold starts from first point itself: one place is its own middle.
    #   It carries running sum as multivector, so nothing has to be told count.
    var middle = places[0].toMultivector
    check position(middle).get =~ places[0]
    for counted in 1..places.high:
      middle = centroidFolded(middle, places[counted].toMultivector)
      var (sum_x, sum_y, sum_z) = (0.0, 0.0, 0.0)
      for i in 0..counted:
        sum_x += places[i].x
        sum_y += places[i].y
        sum_z += places[i].z
      # Every prefix, not only whole.
      #   Incremental fold that is right at end and wrong halfway is right by luck.
      #   Camera reads it at every length.
      check position(middle).get =~ Position(
        x: sum_x / float(counted + 1),
        y: sum_y / float(counted + 1),
        z: sum_z / float(counted + 1),
      )
      # And sum's own weight *is* how many places it is middle of.
      #   That lets running total stand in for count nobody carries.
      check middle[Basis.E4] =~ float(counted + 1)


  test "a join of two points a metre apart is a line, one unit out as near the origin":
    # Join's coefficients stand near 1e-12 one unit out, under library's absolute tolerance.
    #   Classification reads object against its own scale, so line it is reads as line.
    #   First base stands one unit out, as demo's earth does; second near world origin.
    let
      metre = 1.0 / (1000.0 * KILOMETRES_PER_ASTRONOMICAL_UNIT)
      along = Direction(x: 1.0 / 3.0, y: 2.0 / 3.0, z: 2.0 / 3.0)
    for base in [PLACE_EARTH, PLACE_NEAR_ORIGIN]:
      let line = base.toMultivector ∧ (base + metre * along).toMultivector
      check classify(line) == some(Kind.Line)
      check not isHorizon(line)
      check direction(line).isSome
      check placeObject(line).kind == Case.LineThrough


  test "a line a metre long holds both its points, one unit out as near the origin, as placed":
    # Join is catalogue's own, as reader builds it.
    #   About world origin its moment would cancel to about 1e-5 of itself one unit out.
    #   Points would then stand hundreds of kilometres off.
    let metre = 1.0 / (1000.0 * KILOMETRES_PER_ASTRONOMICAL_UNIT)
    for base in [PLACE_EARTH, PLACE_NEAR_ORIGIN]:
      for along in ALONGS_METRE:
        let
          (p, q) = (base, base + metre * along)
          line = applyOperation(Operation.Wedge, p.toMultivector, q.toMultivector)
          placed = placeObject(line)
        # Unitized line wedged with unit point leaves that point's distance from it as weight.
        for point in [p, q]:
          check normWeight(unitize(line) ∧ point.toMultivector)[Basis.scalarAnti] <=
              TOLERANCE_HOLD_METRE * metre
        check placed.kind == Case.LineThrough
        check norm(cross(q - placed.at, placed.toward)) <= TOLERANCE_HOLD_METRE * metre
        check dot(placed.toward, along) =~ 1.0
        # Line about metre long is still axis to turn about; turn keeps its own points.
        let turn = turnAbout(line, 0.5 * PI)
        check turn.isSome
        let motor = turn.get
        check norm(position(q.toMultivector.carried(motor)).get - q) <= TOLERANCE_HOLD_METRE * metre


  test "a plane a metre across holds its three points, and a line meets it where it crosses":
    # Plane joined in catalogue from points metre apart carries weight near 1e-23.
    #   That weight is area of their triangle.
    #   One unit out as near origin it holds all three, as does meet.
    let
      metre = 1.0 / (1000.0 * KILOMETRES_PER_ASTRONOMICAL_UNIT)
      (first, second) = (ALONGS_METRE[0], Direction(x: 2.0 / 3.0, y: 1.0 / 3.0, z: -2.0 / 3.0))
      across = normalize(cross(first, second) + 0.3 * first).get
    for base in [PLACE_EARTH, PLACE_NEAR_ORIGIN]:
      let
        corners = [base, base + metre * first, base + metre * second]
        plane = applyOperation(
          Operation.Wedge,
          applyOperation(Operation.Wedge, corners[0].toMultivector, corners[1].toMultivector),
          corners[2].toMultivector,
        )
      check classify(plane) == some(Kind.Plane)
      check not isHorizon(plane)
      check placeObject(plane).kind == Case.PlaneOn
      for corner in corners:
        check abs(depthAgainst(unitize(plane), corner.toMultivector)) <=
            TOLERANCE_HOLD_METRE * metre
      let
        through = base + (0.25 * metre) * first + (0.25 * metre) * second
        line = applyOperation(
          Operation.Wedge,
          (through + (0.5 * metre) * across).toMultivector,
          (through + (-0.5 * metre) * across).toMultivector,
        )
        crossing = applyOperation(Operation.WedgeAnti, line, plane)
      check classify(crossing) == some(Kind.Point)
      check position(crossing).isSome
      check norm(position(crossing).get - through) <= TOLERANCE_HOLD_METRE * metre


  test "an object held in range is the same object, whose place reads at any scale":
    # Fault: plane whose coefficients stood past 1e77 was placed at origin, and past 1e154 no
    #   camera could face it.
    # Domain: each sampled object at each tenth power of ten that keeps its largest normal.
    for i in 0..<SAMPLES:
      for m in [POINTS[i], LINES[i], PLANES[i]]:
        check coefficientsHeld(m) =~ m
        let anchor = positionAnchor(m).get
        for exponent in countup(-300, 300, 10):
          checkpoint &"sample {i}, scale 1e{exponent}"
          let held = coefficientsHeld(pow(10.0, float(exponent)) * m)
          check held.coefficientLargest in COEFFICIENT_LEAST..COEFFICIENT_MOST
          check classify(held) == classify(m) and isHorizon(held) == isHorizon(m)
          check norm(positionAnchor(held).get - anchor) <= TOLERANCE_TEST * (1.0 + norm(
            anchor - Position()
          ))
    # Value that names no object keeps its size, which is what it says.
    for value in [1.0e300, 1.0e-300, 0.0]:
      check coefficientsHeld(initElement(Basis.scalar, value))[Basis.scalar] == value
    # Value that is not finite stands nowhere, and says so in place of kind that `classify` reads.
    for value in [NaN, Inf, NegInf]:
      for m in [POINTS[0], LINES[0], PLANES[0]]:
        for b in Basis:
          checkpoint &"{value} at {b}"
          var broken = m
          broken[b] = value
          let held = coefficientsHeld(broken)
          check classify(held).isNone and not held.isFinite
