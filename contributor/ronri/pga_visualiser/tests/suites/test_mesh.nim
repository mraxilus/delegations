## Run `Mesh` suite: one module of shared suite, which `../suites.nim` imports in order.

{.experimental: "strictFuncs".}

import ./fixtures


type  #  Define deficiency that model simulates, and reading of difference that floors name.
  Deficiency {.pure.} = enum  ## Define full colour-vision deficiency, at severity 1.0.
    Protanopia, Deuteranopia, Tritanopia
  Reading {.pure.} = enum  ## Define reading of difference that palette floors name.
    Typical,  ## Read difference as typical vision sees it.
    RedGreen,  ## Read lesser of protanopia and deuteranopia, as record takes red-green.
    Tritanopia,  ## Read difference under tritanopia, which record measures on its own.


const LUT_MATRIX_BY_DEFICIENCY: array[Deficiency, array[3, array[3, float]]] = [
  Deficiency.Protanopia: [
    [0.152286, 1.052583, -0.204868],
    [0.114503, 0.786281, 0.099216],
    [-0.003882, -0.048116, 1.051998],
  ],
  Deficiency.Deuteranopia: [
    [0.367322, 0.860646, -0.227968],
    [0.280085, 0.672501, 0.047413],
    [-0.011820, 0.042940, 0.968881],
  ],
  Deficiency.Tritanopia: [
    [1.255528, -0.076749, -0.178779],
    [-0.078411, 0.930809, 0.147602],
    [0.004733, 0.691367, 0.303900],
  ],
]
  ## Map deficiency to its matrix on linear RGB, at severity 1.0.
  ##   Machado, Oliveira and Fernandes (2009): model record names for every floor.


const  #  Convert linear RGB into OKLab of Ottosson (2020), through its cone responses.
  MATRIX_CONES = [
    [0.4122214708, 0.5363325363, 0.0514459929],
    [0.2119034982, 0.6806995451, 0.1073969566],
    [0.0883024619, 0.2817188376, 0.6299787005],
  ]
  MATRIX_PERCEPTUAL = [
    [0.2104542553, 0.7936177850, -0.0040720468],
    [1.9779984951, -2.4285922050, 0.4505937099],
    [0.0259040371, 0.7827717662, -0.8086757660],
  ]
  SCALE_PERCEPTUAL = 100.0  ## Scale OKLab by 100, so one unit is one step of record's figures.


const  #  Name each floor of palette, as record states it (`PROVENANCE.md`, Colour palette).
  DIFFERENCE_HUES_LEAST = 15.0  ## Keep five hues apart to typical vision, floor 1.
  DIFFERENCE_HUES_DEFICIENT_LEAST = 6.0
    ## Keep five hues apart under each deficiency, floor 1.
    ##   Band of 6 to 8 is legal with secondary encoding: shape and screen position are that.
  DIFFERENCE_EXCEPTION_LEAST = 3.7
    ## Hold declared exception, `Jade` against `Cobalt` under tritanopia, where record took it.
  GAP_HUE_LEAST = 20.0  ## Keep hues apart in hue, among five and against each axis, floors 1 and 2.
  DIFFERENCE_AXES_LEAST = 4.0  ## Keep each hue off each axis under every reading, floor 2.
  DIFFERENCE_INVALID_LEAST = 13.0  ## Keep each hue off reserved magenta under red-green, floor 3.
  DIFFERENCE_BACKDROP_LEAST = 8.0  ## Keep furniture off backdrop to typical vision, floor 4.
  ROUNDING_FIGURE = 0.05  ## Allow half step of one decimal, to which record gives each figure.
  ROUNDING_CHANNEL = 0.0005
    ## Allow half step of three places, to which `LUT_RGBA_BY_INK` gives each channel.
    ##   Record does not say which rounding of each colour prototype read.
    ##     `Cobalt` as `#5b90c7` puts its pair with `Invalid` at 14.44, at three places 14.46.


const  #  Copy `mesh.LUT_RGBA_BY_INK` as record read it, so later move of palette keeps figures.
  ROSE_RECORDED = Rgba(red: 0.690, green: 0.090, blue: 0.373, alpha: 1.0)
  COPPER_RECORDED = Rgba(red: 0.812, green: 0.451, blue: 0.275, alpha: 1.0)
  JADE_RECORDED = Rgba(red: 0.133, green: 0.655, blue: 0.478, alpha: 1.0)
  COBALT_RECORDED = Rgba(red: 0.357, green: 0.565, blue: 0.780, alpha: 1.0)
  INVALID_RECORDED = Rgba(red: 0.612, green: 0.000, blue: 0.722, alpha: 1.0)
  FIGURES_RECORDED = [
    (a: COBALT_RECORDED, b: INVALID_RECORDED, reading: Reading.RedGreen, figure: 14.4),
    (a: ROSE_RECORDED, b: INVALID_RECORDED, reading: Reading.RedGreen, figure: 15.2),
    (a: JADE_RECORDED, b: COPPER_RECORDED, reading: Reading.RedGreen, figure: 7.6),
    (a: JADE_RECORDED, b: COBALT_RECORDED, reading: Reading.Tritanopia, figure: 3.7),
    (a: JADE_RECORDED, b: COBALT_RECORDED, reading: Reading.RedGreen, figure: 12.7),
    (a: JADE_RECORDED, b: COBALT_RECORDED, reading: Reading.Typical, figure: 15.8),
  ]


func product(matrix: array[3, array[3, float]], vector: array[3, float]): array[3, float] =
  ## Multiply vector by matrix, row by row.
  for row in 0..2:
    result[row] = matrix[row][0] * vector[0] + matrix[row][1] * vector[1] +
        matrix[row][2] * vector[2]


func toLinear(colour: Rgba): array[3, float] =
  ## Decode encoded sRGB channels of colour into linear light.

  func decoded(channel: float32): float =
    ## Decode one channel through sRGB transfer curve.
    let encoded = float(channel)
    if encoded <= 0.04045: encoded / 12.92 else: pow((encoded + 0.055) / 1.055, 2.4)

  [decoded(colour.red), decoded(colour.green), decoded(colour.blue)]


func toPerceptual(linear: array[3, float]): array[3, float] =
  ## Convert linear RGB into OKLab, scaled by `SCALE_PERCEPTUAL`.
  let
    cones = product(MATRIX_CONES, linear)
    lab = product(MATRIX_PERCEPTUAL, [cbrt(cones[0]), cbrt(cones[1]), cbrt(cones[2])])
  [SCALE_PERCEPTUAL * lab[0], SCALE_PERCEPTUAL * lab[1], SCALE_PERCEPTUAL * lab[2]]


func seen(colour: Rgba, deficiency: Deficiency): array[3, float] =
  ## Read colour as reader of `deficiency` sees it, in OKLab.
  ##   Simulates on linear light, then clamps into gamut, as display would.
  let simulated = product(LUT_MATRIX_BY_DEFICIENCY[deficiency], colour.toLinear)
  toPerceptual([
    clamp(simulated[0], 0.0, 1.0),
    clamp(simulated[1], 0.0, 1.0),
    clamp(simulated[2], 0.0, 1.0),
  ])


func difference(a, b: Rgba, reading: Reading): float =
  ## Measure distance between two colours in OKLab, as reader of `reading` sees them.

  func apart(p, q: array[3, float]): float =
    ## Measure Euclidean distance between two places in OKLab.
    sqrt((p[0] - q[0])^2 + (p[1] - q[1])^2 + (p[2] - q[2])^2)

  case reading
  of Reading.Typical: apart(a.toLinear.toPerceptual, b.toLinear.toPerceptual)
  of Reading.RedGreen:
    min(
      apart(a.seen(Deficiency.Protanopia), b.seen(Deficiency.Protanopia)),
      apart(a.seen(Deficiency.Deuteranopia), b.seen(Deficiency.Deuteranopia))
    )
  of Reading.Tritanopia: apart(a.seen(Deficiency.Tritanopia), b.seen(Deficiency.Tritanopia))


func cornered(colour: Rgba, corner: int): Rgba =
  ## Move each channel of colour half step of rounding, up or down as bits of `corner` say.

  func moved(channel: float32, is_up: bool): float32 =
    ## Move one channel down or up by `ROUNDING_CHANNEL`, inside gamut that rounding keeps.
    clamp(channel + float32(if is_up: ROUNDING_CHANNEL else: -ROUNDING_CHANNEL), 0.0, 1.0)

  Rgba(
    red: moved(colour.red, (corner and 1) != 0),
    green: moved(colour.green, (corner and 2) != 0),
    blue: moved(colour.blue, (corner and 4) != 0),
    alpha: colour.alpha,
  )


func spreadRounding(a, b: Rgba, reading: Reading): float =
  ## Measure most that rounding of both colours moves their difference.
  ##   Walks eight corners of cube of each colour, one bit to channel, so 64 pairs.
  ##     Expected to hold extreme: difference is near linear across one step of rounding.
  let nominal = difference(a, b, reading)
  for corner_a in 0..7:
    for corner_b in 0..7:
      let moved = difference(a.cornered(corner_a), b.cornered(corner_b), reading)
      result = max(result, abs(moved - nominal))


func hue(colour: Rgba): float =
  ## Read hue of colour to typical vision, as angle in degrees of OKLab.
  let lab = colour.toLinear.toPerceptual
  radToDeg(arctan2(lab[2], lab[1]))


func gapHue(a, b: Rgba): float =
  ## Measure least angle between hues of two colours, in degrees.
  let turn = abs(a.hue - b.hue)
  min(turn, 360.0 - turn)


func channels(colour: Rgba): array[3, float] =
  ## Read colour's red, green and blue, widened so blend arithmetic adds no `float32` noise.
  [float(colour.red), float(colour.green), float(colour.blue)]


func veiled(behind: array[3, float], veil: Rgba, alpha: float): array[3, float] =
  ## Blend veil over what lies behind, in straight alpha, i.e. α·c + (1 − α)·d.
  ##   Both renderers blend so: `SRC_ALPHA, ONE_MINUS_SRC_ALPHA` (`renderer.nim`, `gl.ts`).
  let colour = veil.channels
  for channel in 0..2:
    result[channel] = alpha * colour[channel] + (1.0 - alpha) * behind[channel]



suite "Mesh":
  const
    vertices_ribbon = 6  #  Count vertices one ribbon is wound from.
      #    Two triangles over four corners.
      #    Stated here rather than imported, so that change to how `addSegment` winds quad has
      #      to be noticed here too.
    height_scale_test = 900  #  Set framebuffer height `SCALE_TEST` measures its widths in.

  #  Hold eye off-origin deliberately, since horizon geometry is anchored to eye.
  #    Anchoring to origin by mistake, instead of to `eye`, would fail every horizon check below.
  #    `extent_furniture` held distinct from `EXTENT_PLANE_F`, plane's own fixed radius.
  #      `EXTENT_PLANE_F` is no longer part of `DrawExtent` at all.
  #      So line test checking against wrong one of two would fail rather than pass by coincidence.
  #    Radius held modest rather than close to real far clip distance (hundreds of units).
  #      Vertices round-trip through `Vertex`'s own `float32` storage.
  #      `isNear`'s tolerance is calibrated for coordinates near same scale.
  #        Every other geometry test in this suite uses that scale.
  #        It is not calibrated for additional rounding much larger radius would carry through.
  #        Such rounding is unrelated to anything this suite tests here.
  let scale_test = block:
    let eye = Position(x: 5, y: -3, z: 7)
    # Looking back at origin, which is where every fixture below is built around.
    #   Screen axes about that sight axis as camera's frame lays them, right level and up over it.
    let
      forward = direction(eye.toMultivector ∧ ORIGIN.toMultivector).get
      level = cross(forward, Direction(x: 0, y: 0, z: 1))
      right = (1.0 / norm(level)) * level
    # `algebraFilled`, as every hand-built extent must be.
    #   Else multivector twins tessellation reads are zero and it silently draws nothing.
    algebraFilled(DrawExtent(scale: DrawScale(
      extent_furniture: 30.0,
      eye: eye,
      radius_horizon: 50.0,
      forward: forward,
      axis_right: right,
      axis_up: cross(right, forward),
      tangent_half_view: tan(0.5 * degToRad(45.0)),
      height_pixels: height_scale_test,
      depth_near: 0.1,
    )))


  test "an object's drawn centre is its own anchor, and only a plane's disc moves":
    # One reader everything that has to meet object on screen goes through:
    #   Rubber-band leaving it, comet aimed from it, menu hanging off it.
    #   Plane's disc is centred on its creation anchor and every other shape ignores one.
    #     That is exactly what `mesh.addObject` does with same argument.
    let elsewhere = Position(x: -4.0, y: 6.0, z: 2.0)
    let
      point = GENERAL_POINTS[0]
      line = GENERAL_POINTS[1] ∧ GENERAL_POINTS[2]
      plane = GENERAL_POINTS[3] ∧ GENERAL_POINTS[4] ∧ GENERAL_POINTS[5]
    check anchorFor(plane, some(elsewhere), scale_test).get =~ elsewhere
    for m in [point, line]:
      check anchorFor(m, some(elsewhere), scale_test).get =~ anchorFor(m, scale_test).get
    # And with nothing stored, every shape falls back to where it always stood.
    for m in [point, line, plane]:
      check anchorFor(m, none(Position), scale_test).get =~ anchorFor(m, scale_test).get


  test "placing an object tests its horizon once at most, and lands where its reads land":
    # As found (repository issue 556):
    #   `placeInto` ran horizon test, weight norm and bulk norm through library, once for each read.
    #     That was up to three times for line and twice for plane, for each object in each frame.
    #   `positionAnchor`, `direction`, `directionNormalHorizon` and `directionHorizon` each asked
    #       `isHorizon` again.
    #   Domain is every exit of placing, as timings suite builds them.
    #   Domain also takes line and plane through origin, whose support is none.
    #     So anchor asks horizon too.
    #   Each lands where reads standing alone land: one test, same answer.
    let
      origin = ORIGIN.toMultivector
      exits = [
        ("point at a place", POINTS[0], Case.PointAt),
        ("point on the horizon", ⊖LINES[0], Case.PointToward),
        ("line through a place", LINES[0], Case.LineThrough),
        ("line through the origin", origin ∧ POINTS[0], Case.LineThrough),
        ("line across the sky", ⊖PLANES[0], Case.LineAcross),
        ("plane on a place", PLANES[0], Case.PlaneOn),
        ("plane through the origin", origin ∧ POINTS[0] ∧ POINTS[1], Case.PlaneOn),
        ("plane everywhere", ⊖(POINTS[10] ∧ PLANES[0]), Case.PlaneEverywhere),
        ("no geometry", 1.0 + POINTS[0], Case.Nothing),
      ]
    for (exit, geometry, expected) in exits:
      checkpoint exit
      var placed = Placement()
      let tests = countHorizonTests(geometry):
        placed.placeInto(geometry, none(Position))
      check tests <= 1
      check placed.kind == expected
      case placed.kind
      of Case.PointAt: check placed.at =~ position(geometry).get
      of Case.PointToward: check placed.toward =~ directionHorizon(geometry).get
      of Case.LineThrough:
        check placed.at =~ positionAnchor(geometry).get
        check placed.toward =~ direction(geometry).get
      of Case.LineAcross:
        let normal = directionNormalHorizon(geometry).get
        check placed.axes.normal =~ normal
        check placed.axes.axis_first =~ spanPerpendicular(ORIGIN, normal).get[0]
        check placed.axes.axis_second =~ spanPerpendicular(ORIGIN, normal).get[1]
      of Case.PlaneOn:
        let axes = frame(geometry).get
        check placed.at =~ positionAnchor(geometry).get
        check placed.axes.axis_first =~ axes.axis_first
        check placed.axes.axis_second =~ axes.axis_second
        check placed.axes.normal =~ axes.normal
      of Case.PlaneEverywhere, Case.Nothing: discard


  proc isRibbonDrawn(corners: array[6, Vertex]): bool =
    ## Say whether expansion is drawable quad or shader's refusal.
    ##   Refusal is six coincident vertices, for segment wholly behind eye or one eye
    ##   stands on.
    corners[0].x != corners[1].x or corners[0].y != corners[1].y or
        corners[0].z != corners[1].z

  proc isInsideGuard(place: Position, scale: DrawExtent = scale_test): bool =
    ## Say whether `place` stands inside guard pyramid ribbons are cut to.
    ##   See `mesh.FACTOR_GUARD`; four planes through eye, kept side positive.
    let
      slope = FACTOR_GUARD * scale.tangentHalfView
      offset = place - scale.eye
    for normal in [
      slope * scale.forward + -scale.axisRight, slope * scale.forward + scale.axisRight,
      slope * scale.forward + -scale.axisUp, slope * scale.forward + scale.axisUp,
    ]:
      if dot(offset, normal) < 0.0: return false
    true

  proc ringEnds(meshes: Meshes; index, segment: int): (Position, Position) =
    ## Recover segment `segment`-th piece of `index`-th ring was built around.
    ##   By `ribbonEnds`'s own midpoint argument, through `expandRingVertex`.
    ##     That is reference of shader that widens it, so what is read back is what is drawn.

    proc midpoint(a, b: Vertex): Position =
      ## Read midpoint of two vertices, as position.
      Position(
        x: 0.5 * (float(a.x) + float(b.x)),
        y: 0.5 * (float(a.y) + float(b.y)),
        z: 0.5 * (float(a.z) + float(b.z)),
      )

    let corners = expandRingVertex(meshes.rings.records[index], segment, scale_test.toScale)
    (
      midpoint(corners[0], corners[5]),
      midpoint(corners[1], corners[2]),
    )


  proc ribbonEnds(
    meshes: Meshes, index: int, scale: DrawExtent = scale_test
  ): (Position, Position) =
    ## Recover segment `index`-th ribbon was built around.
    ##   Each end's own two corners sit equal step either side of it, so their midpoint
    ##   is endpoint again.
    ##   Also property being asserted whenever this is used to check where line was drawn.
    ##     Ribbon not centred on its own line would fail every one of those checks.

    proc midpoint(a, b: Vertex): Position =
      ## Read midpoint of two vertices, as position.
      Position(
        x: 0.5 * (float(a.x) + float(b.x)),
        y: 0.5 * (float(a.y) + float(b.y)),
        z: 0.5 * (float(a.z) + float(b.z)),
      )

    # Read through `expandRibbon`, reference of shader that does widening.
    #   What is read back is then clipped ends, as expanded storage holds them.
    let corners = expandRibbon(meshes.ribbons.records[index], scale.toScale)
    (
      midpoint(corners[0], corners[5]),
      midpoint(corners[1], corners[2]),
    )


  proc unitDrawn(generator: var Rand): Direction =
    ## Draw direction uniformly over sphere, by rejection from cube.
    while true:
      let candidate = Direction(
        x: generator.rand(-1.0..1.0),
        y: generator.rand(-1.0..1.0),
        z: generator.rand(-1.0..1.0),
      )
      let length = norm(candidate)
      if length > 0.1 and length <= 1.0: return (1.0 / length) * candidate


  func toTurned(box: DiscBox, spot: (float, float)): (float, float) =
    ## Read view fraction `spot` in turned fractions `box` is stated in, undoing its steps.
    let determinant = box.step_across[0] * box.step_up[1] - box.step_up[0] * box.step_across[1]
    (
      (spot[0] * box.step_up[1] - spot[1] * box.step_up[0]) / determinant,
      (box.step_across[0] * spot[1] - box.step_across[1] * spot[0]) / determinant,
    )

  setup:
    MESHES_SCENE.clearMeshes


  test "a ring of no segments has no angles, so its type refuses it":
    # Fault: ring stepped zero ways round circle divided by zero, and gave NaN for each entry.
    #   Negative count stepped it round backwards (repository issue 970).
    # Domain: each count from -4 to 0 is refused. Each count from 1 to 4 closes its ring at its
    #   own entry, and each entry stands on unit circle.
    for segments in -4..0:
      checkpoint $segments
      expect RangeDefect:
        discard unitRing[5](segments)
    for segments in 1..4:
      checkpoint $segments
      let ring = unitRing[5](segments)
      check ring[segments].cos_angle =~ 1.0 and ring[segments].sin_angle =~ 0.0
      for entry in ring:
        check entry.cos_angle * entry.cos_angle + entry.sin_angle * entry.sin_angle =~ 1.0


  test "a size typed into either editor is held inside what an object takes":
    # Fault: window saved size of zero that reader typed, and scene's own assertion ended program.
    # Domain: zero, below it, no number at all, both bounds, and past greater one.
    for radius in [0.0, -5.0, NaN, 0.5 * RADIUS_OBJECT_LEAST, RADIUS_OBJECT_LEAST]:
      checkpoint $radius
      check radiusHeld(radius) == RADIUS_OBJECT_LEAST
    for radius in [RADIUS_OBJECT_MOST, 2.0 * RADIUS_OBJECT_MOST, Inf]:
      checkpoint $radius
      check radiusHeld(radius) == RADIUS_OBJECT_MOST
    for radius in [1.0e-6, RADIUS_OBJECT_DEFAULT, 1.0, 5_000.0]:
      checkpoint $radius
      check radiusHeld(radius) == radius


  test "corners counted are those that each static buffer gives each record":
    # Fault: count left rings out, took point for one corner, and disc for whole fan of its rim.
    # Domain: each kind of record in turn, then all of them, each in number of its own.
    let
      tint = Ink.Olive.colour
      (across, up) = (Direction(x: 1.0, y: 0.0, z: 0.0), Direction(x: 0.0, y: 1.0, z: 0.0))
    var expected = 0
    check MESHES_SCENE.countCorners == 0
    for _ in 1..2: MESHES_SCENE.addMarker(ORIGIN, RADIUS_OBJECT_DEFAULT, tint, 1.0)
    expected += 2 * (pointCorners().len div 2)
    check MESHES_SCENE.countCorners == expected
    for _ in 1..3: MESHES_SCENE.addSegment(ORIGIN, PLACES[0], tint, WIDTH_LINE_OBJECT)
    expected += 3 * vertices_ribbon
    check MESHES_SCENE.countCorners == expected
    for _ in 1..4: MESHES_SCENE.addDisc(ORIGIN, across, up, 1.0, tint)
    expected += 4 * (discCorners().len div 2)
    check MESHES_SCENE.countCorners == expected
    for _ in 1..5: MESHES_SCENE.addRing(ORIGIN, across, up, 1.0, tint, WIDTH_LINE_OBJECT)
    expected += 5 * (ringCorners().len div 6)
    check MESHES_SCENE.countCorners == expected
    MESHES_SCENE.addDome(ORIGIN, 1.0, tint)
    expected += domeCorners().len div 3
    check MESHES_SCENE.countCorners == expected


  test "clearing drops every vertex and every record":
    MESHES_SCENE.addMarker(ORIGIN, RADIUS_OBJECT_DEFAULT, Ink.Rose.colour, 1.0)
    MESHES_SCENE.addSegment(ORIGIN, PLACES[0], Ink.Jade.colour, WIDTH_LINE_OBJECT)
    MESHES_SCENE.addDisc(
      ORIGIN,
      Direction(x: 1.0, y: 0.0, z: 0.0),
      Direction(x: 0.0, y: 1.0, z: 0.0),
      1.0,
      Ink.Olive.colour,
    )
    MESHES_SCENE.addDome(ORIGIN, 5.0, Ink.Cobalt.colour)
    MESHES_SCENE.clearMeshes
    check MESHES_SCENE.points.count_vertices == 0
    check MESHES_SCENE.ribbons.count == 0
    check MESHES_SCENE.discs.count == 0
    check MESHES_SCENE.domes.count == 0
    check MESHES_SCENE.veils.count == 0


  test "every record is stored about the view origin its frame's extent names":
    # Emission reads each world place about view origin once.
    #   Five writers store what they are handed.
    #   So what camera looks at million units from world origin is stored exact.
    #   Point, line, plane and sky, each through `tessellateObject` as frame draws them.
    let origin = Position(x: 1.0e6, y: -2.0e6, z: 3.0e5)
    var scale_far = scale_test
    scale_far.scale.origin = origin
    let
      offset = Direction(x: 0.25, y: 0.5, z: -0.125)
      at = origin + offset
      point = at.toMultivector
      line = at.toMultivector ∧ Direction(x: 1.0, y: 0.0, z: 0.0).toMultivector
      plane = at.toMultivector ∧ Direction(x: 1.0, y: 0.0, z: 0.0).toMultivector ∧
          Direction(x: 0.0, y: 1.0, z: 0.0).toMultivector
    var placed = placeObject(point)
    discard MESHES_SCENE.tessellateObject(placed, Ink.Rose.colour, scale_far)
    let vertex = MESHES_SCENE.points.vertices[0]
    check float(vertex.x) == 0.25 and float(vertex.y) == 0.5 and float(vertex.z) == -0.125
    # Line's halves meet at its point nearest eye, which extent holds about view origin.
    #   On line through `at` along x, that is `at` with eye's own offset along x.
    placed = placeObject(line)
    discard MESHES_SCENE.tessellateObject(placed, Ink.Rose.colour, scale_far)
    let ribbon = MESHES_SCENE.ribbons.records[0]
    check float(ribbon.tail_y) == 0.5 and float(ribbon.tail_z) == -0.125
    check float(ribbon.tail_x) == float32(scale_far.eye.x)
    placed = placeObject(plane, some(at))
    discard MESHES_SCENE.tessellateObject(placed, Ink.Rose.colour, scale_far)
    check float(MESHES_SCENE.discs.records[0].centre_y) == 0.5
    check float(MESHES_SCENE.rings.records[0].centre_z) == -0.125
    # Sky stands about eye, which extent already holds about view origin.
    placed = Placement(kind: Case.PlaneEverywhere)
    discard MESHES_SCENE.tessellateObject(placed, Ink.Rose.colour, scale_far)
    check float(MESHES_SCENE.domes.records[0].centre_x) == float32(scale_far.eye.x)
    # Writer stores what it is handed, and subtracts nothing of its own.
    MESHES_SCENE.clearMeshes
    MESHES_SCENE.addMarker(at, RADIUS_OBJECT_DEFAULT, Ink.Rose.colour, 1.0)
    check float(MESHES_SCENE.points.vertices[0].x) == float32(at.x)


  test "a view read in place cannot be written through":
    # Read must refuse write on both backends, as `test_scene` holds for geometry.
    #   Origin: `lent` func on C, template ending in `block` on JS.
    #   Eye and three axes: func returning value on C, template ending in `block` on JS.
    #   Colour needs none: its table refuses write, and `var` table breaks purity of its readers.
    # Inner parentheses turn each write into statement.
    #   In `compiles`, bare `a = b` is named argument: check reads false, so cannot fail.
    #   Writable copy holds that form: same write through it compiles.
    var
      scale = scale_test
      origin_copy = scale.origin
    check compiles((origin_copy.x = 1.0))
    check not compiles((scale.origin = origin_copy))
    check not compiles((scale.origin.x = 1.0))
    check not compiles((scale.eye.x = 1.0))
    check not compiles((scale.forward.x = 1.0))
    check not compiles((scale.axisRight.x = 1.0))
    check not compiles((scale.axisUp.x = 1.0))


  test "point becomes one marker where it stands":
    for i in 0..<SAMPLES:
      MESHES_SCENE.clearMeshes
      check MESHES_SCENE.addObject(SCRATCH, POINTS[i], Ink.Rose.colour, scale_test) ==
          Outcome.Finite
      check MESHES_SCENE.points.count_vertices == 1
      check 6 * MESHES_SCENE.ribbons.count == 0
      check isNear(MESHES_SCENE.points.vertices[0].toPosition, PLACES[i])


  test "line becomes two segments, from its point nearest the eye to each vanishing point":
    const lines_met_in_view_least = 48
      #  Bound lines of `LINES` that meet ahead of near plane and inside guard pyramid, from below.
      #    Both their halves survive clip whole at tail, so gap between them is checked there.
    var lines_met_in_view = 0
    for line in LINES:
      MESHES_SCENE.clearMeshes
      check MESHES_SCENE.addObject(SCRATCH, line, Ink.Jade.colour, scale_test) == Outcome.Finite
      check 6 * MESHES_SCENE.ribbons.count == 2 * vertices_ribbon
      # No point marker: line's own segment already passes through its support.
      #   So marking that point again would only add stray dot segment does not need.
      check MESHES_SCENE.points.count_vertices == 0
      let (anchor, axis) = (positionAnchor(line), direction(line))
      check anchor.isSome and axis.isSome
      # Both records start on line, at its point nearest eye, so halves meet with no gap.
      #   Each runs toward one of line's own two vanishing points, both fixed to eye.
      let meeting = positionOnLineNearest(anchor.get, axis.get, scale_test.eye)
      for index in 0..1:
        let record = MESHES_SCENE.ribbons.records[index]
        check isNear(
          Position(x: float(record.tail_x), y: float(record.tail_y), z: float(record.tail_z)),
          meeting,
        )
      # Ribbon is clipped to near plane and guard pyramid first.
      #   That is since width proportional to depth is meaningless behind eye (see `addSegment`).
      #   Meeting ahead of near plane and inside cone that pyramid holds keeps both tails there.
      #   Elsewhere clip only shortens half.
      #     It starts on segment from meeting toward its vanishing point.
      #     Half wholly outside is dropped whole.
      let
        depth = dot(meeting - scale_test.eye, scale_test.forward)
        lateral = norm(meeting - (scale_test.eye + depth * scale_test.forward))
        is_met_in_view = depth > scale_test.depthNear and
            lateral < FACTOR_GUARD * scale_test.tangentHalfView * depth
      var drawn = 0
      for (index, sign) in [(0, 1.0), (1, -1.0)]:
        if expandRibbon(MESHES_SCENE.ribbons.records[index], scale_test.toScale)[0].alpha == 0.0:
          continue
        inc drawn
        let
          (tail, head) = ribbonEnds(MESHES_SCENE, index)
          vanishing = scale_test.eye + (sign * scale_test.radiusHorizon) * axis.get
          (run, step) = (vanishing - meeting, tail - meeting)
          tolerance = TOLERANCE_SINGLE * max(1.0, norm(step)) * norm(run)
        if is_met_in_view: check isNear(tail, meeting)
        check norm(cross(step, run)) <= tolerance
        check dot(step, run) >= -tolerance
        let
          toward = normalize(head - tail)
          reach = normalize(vanishing - meeting)
        check toward.isSome and reach.isSome
        # Compared with tolerance rather than through `=~`: these are read back out of.
        #   `Vertex`'s own `float32` storage, which `=~`'s exact-math tolerance is tighter
        #   than.
        check abs(toward.get.x - reach.get.x) < 1.0e-4
        check abs(toward.get.y - reach.get.y) < 1.0e-4
        check abs(toward.get.z - reach.get.z) < 1.0e-4
        check dot(head - scale_test.eye, scale_test.forward) >= scale_test.depthNear - 1e-6
        # And it is either vanishing point itself or short of it, never past.
        check norm(head - meeting) <= norm(vanishing - meeting) * (1.0 + 1e-5)
      if is_met_in_view:
        check drawn == 2
        inc lines_met_in_view
      else:
        check drawn >= 1
    check lines_met_in_view >= lines_met_in_view_least


  test "a drawn line projects onto the true line, however far its ends leave it":
    # Each half has one end on line and one at `eye +- radius*axis`, so both lie in
    #     plane through eye containing line.
    #   That plane projects to single screen line.
    #     That lets far ends sit well off line in world space without drawing showing it.
    #     Ends are displaced along view ray.
    let camera = cameraAround(Position(x: 0, y: 0, z: 1), 19.0, Direction(x: 8, y: 14, z: 7))
    let
      eye = camera.eye
      frame_camera = camera.frame
      radius = radiusHorizonFor(camera.distanceFar(0.0))
    proc screen(p: Position): (float, float) =
      ## Read where `p` stands on screen, as tangents of its angles across and up off sight.
      let v = p - eye
      (dot(v, frame_camera.axis_right) / dot(v, frame_camera.forward),
       dot(v, frame_camera.axis_up) / dot(v, frame_camera.forward))
    for line in LINES:
      let (anchor, axis) = (positionAnchor(line).get, direction(line).get)
      let
        (ax, ay) = screen(anchor)
        (bx, by) = screen(anchor + 5.0 * axis)  # Second point on TRUE line.
        length = hypot(bx - ax, by - ay)
        (ux, uy) = ((bx - ax) / length, (by - ay) / length)
      for reach in [radius, -radius]:
        let far_end = eye + reach * axis
        # Reject any end that falls behind eye, where projection is meaningless.
        if dot(far_end - eye, frame_camera.forward) <= camera.distanceNear: continue
        let (fx, fy) = screen(far_end)
        # Perpendicular screen distance of drawn end from true line's own ray.
        check abs((fx - ax) * uy - (fy - ay) * ux) < 1e-9


  const
    (wide_beside, tall_beside) = (1440, 900)  #  Set frame line beside eye is drawn in.
    distances_pivot = [19.0, 1.0e3, 1.0e5, 1.0e6, 4.7e6]
      #  List distances to pivot, out to that of HD 222237 b of demo.
      #    Each runs with every offset and angle below.
    offsets_eye = [0.01, 1.0]  #  Set how far line passes beside eye.
    degrees_sight = [2.4, 30.0]  #  Set angle line makes with sight.

  proc offSegment(at, tail, head: ScreenPosition): float =
    ## Measure pixels from `at` to nearest point of screen segment `tail` to `head`.
    let
      (run_x, run_y) = (head.x - tail.x, head.y - tail.y)
      length_squared = run_x * run_x + run_y * run_y
      dot_run = (at.x - tail.x) * run_x + (at.y - tail.y) * run_y
      along = if length_squared == 0.0: 0.0 else: clamp(dot_run / length_squared, 0.0, 1.0)
    hypot(at.x - (tail.x + along * run_x), at.y - (tail.y + along * run_y))

  proc halvesOnScreen(
    placed: var Placement; scale: DrawExtent; view_projection: Matrix4
  ): seq[(ScreenPosition, ScreenPosition)] =
    ## Draw line as frame draws it, and give each half that survives clip as screen segment.
    ##   Ends are mid-points of ribbon's two edges, read through `float32` record and
    ##   `expandRibbon`, shader's reference.
    MESHES_SCENE.clearMeshes
    discard MESHES_SCENE.tessellateObject(placed, Ink.Rose.colour, scale)
    for index in 0..<MESHES_SCENE.ribbons.count:
      let corners = expandRibbon(MESHES_SCENE.ribbons.records[index], scale.toScale)
      if corners[0].alpha == 0.0: continue
      var ends: array[2, ScreenPosition]
      for side, (first, second) in [(0, 5), (1, 2)]:
        ends[side] = projectToScreen(view_projection, wide_beside, tall_beside, Position(
          x: 0.5 * (float(corners[first].x) + float(corners[second].x)),
          y: 0.5 * (float(corners[first].y) + float(corners[second].y)),
          z: 0.5 * (float(corners[first].z) + float(corners[second].z)),
        ))
      result.add (ends[0], ends[1])

  proc worstOffImage(distance, beside, degrees: float; is_near_point: bool): float =
    ## Measure pixels true line beside eye stands off its drawn halves, at worst, in frame.
    ##   Pivot `distance` off; line `beside` eye, at `degrees` to sight. Frame is read as
    ##   front-ends read it: placements, nearest reach ahead, extent, transform.
    ##   With near point, point unit ahead sets near clip close, as scene about eye does.
    ##     Samples stand past twice that clip.
    ##   Alone, line sets near clip itself, and every sample ahead in frame counts.
    ##     So part that clip cuts away counts too.
    var camera = cameraAround(
      Position(x: 1000.0, y: -2000.0, z: 300.0), distance, Direction(x: 0.3, y: -1.0, z: 0.2)
    )
    let
      axes = camera.frame
      along = cos(degToRad(degrees)) * axes.forward + sin(degToRad(degrees)) * axes.axis_right
      base = camera.eyeWorld + beside * axes.axis_up
    # Joined through `applyOperation`, as every build joins: about its own point.
    #   Bare join about world origin stands line 4.7e6 out 8.6e-5 off where meant.
    #   That is no fault of drawing.
    var scene = initScene()
    discard scene.addObject(
      applyOperation(Operation.Wedge, base.toMultivector, (base + along).toMultivector),
      "line",
      Ink.Rose,
    )
    if is_near_point:
      discard scene.addObject(
        (camera.eyeWorld + axes.forward - 0.2 * axes.axis_up).toMultivector, "near", Ink.Jade
      )
    for handle in 0..<scene.bound:
      PLACEMENTS[handle] = placeObject(scene.geometryAt(handle), scene.anchorOverrideAt(handle))
    template placed: untyped = PLACEMENTS
      ## Read frame's placements in place.
    let (eye, frame) = camera.moveOriginView
    camera.reach_near = reachNear(
      placed, scene, camera.viewSidesFor(eye, frame, wide_beside / tall_beside, tall_beside)
    )
    let
      scale = camera.drawExtentFor(eye, frame, tall_beside, reachFar(placed, scene))
      view_projection = camera.initMatrixViewProjection(eye, frame, wide_beside / tall_beside)
      depth_least = if is_near_point: 2.0 * scale.depthNear else: 0.0
    let halves = halvesOnScreen(placed[0], scale, view_projection)
    # No half drawn reads as no image at all, which every bound refuses.
    if halves.len == 0: return Inf
    # Sample true line in frame, from just beside eye out to far field.
    let base_view = base.toView(camera.originView)
    for step in 0..400:
      let reach = pow(10.0, -3.0 + 12.0 * float(step) / 400.0)
      for sign in [1.0, -1.0]:
        let
          place = base_view + (sign * reach) * along
          seen = projectToScreen(view_projection, wide_beside, tall_beside, place)
          depth = dot(place - eye, frame.forward)
        if not seen.isInFront or depth <= 0.0 or depth < depth_least: continue
        if seen.x < 0.0 or seen.x > float(wide_beside): continue
        if seen.y < 0.0 or seen.y > float(tall_beside): continue
        var nearest = Inf
        for (tail, head) in halves: nearest = min(nearest, offSegment(seen, tail, head))
        result = max(result, nearest)


  test "a line beside the eye stays on its image while the pivot stands far off":
    # Fault: halves met at line's point nearest pivot, which `float32` record holds about view
    #     origin.
    #   Pivot 100,000 units out put that point as far.
    #   Line 0.01 beside eye ran 75 px off its image (repository issue 922).
    #   Image is same from any point of line.
    for distance in distances_pivot:
      for beside in offsets_eye:
        for degrees in degrees_sight:
          check worstOffImage(distance, beside, degrees, is_near_point = true) < 0.5


  test "a line alone beside the eye keeps its near part, whatever the distance to the pivot":
    # Fault: `reachNear` read line where it passes nearest pivot.
    #   Line alone beside eye then set near clip far ahead.
    #   Clip cut away up to 449 px of its image, from edge of frame in (repository issue 929).
    #   Even at home, 19 units, line 0.01 beside eye lost 140 to 219 px.
    for distance in distances_pivot:
      for beside in offsets_eye:
        for degrees in degrees_sight:
          check worstOffImage(distance, beside, degrees, is_near_point = false) < 0.5


  test "a line reaches its distance from the eye, so the near clip cuts no point of it in frame":
    # Law behind issue 929: no point of line stands nearer eye than line's own distance. So
    #   point under near clip, four-hundredth of that, stands over 89.8 degrees off sight.
    const
      samples_lines = 200  #  Count seeded lines, each alone in scene of its own.
      seed_lines = 929  #  Set seed of their draw.
      lines_seen_least = 60  #  Count lines with sample in frame, at least: 71 of seed 929 have one.
    var
      generator = initRand(seed_lines)
      lines_seen = 0
    for _ in 0..<samples_lines:
      let pivot = Position(
        x: generator.rand(-50.0..50.0), y: generator.rand(-50.0..50.0),
        z: generator.rand(-50.0..50.0),
      )
      var camera = cameraAround(pivot, generator.rand(0.01..100.0), unitDrawn(generator))
      let
        base = camera.eyeWorld + generator.rand(0.001..10.0) * unitDrawn(generator)
        way = unitDrawn(generator)
      var scene = initScene()
      discard scene.addObject(
        applyOperation(Operation.Wedge, base.toMultivector, (base + way).toMultivector),
        "line",
        Ink.Rose,
      )
      PLACEMENTS[0] = placeObject(scene.geometryAt(0), scene.anchorOverrideAt(0))
      let
        (eye, frame) = camera.moveOriginView
        sides = camera.viewSidesFor(eye, frame, wide_beside / tall_beside, tall_beside)
        reach = reachNear(PLACEMENTS, scene, sides)
        base_view = base.toView(camera.originView)
        distance_eye = norm(cross(base_view - eye, way))
      check abs(reach - distance_eye) <= 1.0e-9 * max(1.0, distance_eye)
      # Every sample of line in frame stands past near clip, either side of nearest point.
      let
        view_projection = camera.initMatrixViewProjection(eye, frame, wide_beside / tall_beside)
        nearest = base_view + dot(eye - base_view, way) * way
      var is_seen = false
      for step in 0..200:
        let reach_sample = distance_eye * pow(10.0, -3.0 + 9.0 * float(step) / 200.0)
        for sign in [1.0, -1.0]:
          let
            place = nearest + (sign * reach_sample) * way
            seen = projectToScreen(view_projection, wide_beside, tall_beside, place)
          if not seen.isInFront: continue
          if seen.x < 0.0 or seen.x > float(wide_beside): continue
          if seen.y < 0.0 or seen.y > float(tall_beside): continue
          is_seen = true
          check dot(place - eye, frame.forward) >= FACTOR_CLIP_NEAR * reach
      if is_seen: inc lines_seen
    check lines_seen >= lines_seen_least


  test "a line through a body stays on it, with the camera inside and the horizon far out":
    # Record held as limitation, measured 2026-09-21 (repository issue 930):
    #   Line drawn with camera inside body it frames stood 0.4 px off body at orbit distance 0.0001.
    #   It stood 3.2 px off at 0.00001.
    #   Horizon stood half million units out.
    #   Here it must stand 0.1 px.
    #   Holds reference alone: no kept check reads shaders' own `float32` arithmetic here.
    const
      distances_orbit = [1.0e-3, 1.0e-4, 1.0e-5, 1.0e-6]  #  List orbit distances inside body.
      outs_orbit = [
        Direction(x: 0.3, y: -1.0, z: 0.2), Direction(x: -1.0, y: 0.4, z: 0.5),
        Direction(x: 0.1, y: 0.2, z: 1.0), Direction(x: 0.7, y: 0.7, z: -0.2),
      ]
        ## List ways out from body that camera stands along, each with every distance.
    let (sun, body) = (Position(x: 0.0, y: 0.0, z: 0.0), Position(x: 1.0, y: 0.0, z: 0.0))
    var scene = initScene()
    discard scene.addObject(
      applyOperation(Operation.Wedge, sun.toMultivector, body.toMultivector), "line", Ink.Rose
    )
    # Point 600,000 units out stands horizon about 567,000 out, as field of orrery does.
    discard scene.addObject(Position(x: 0.0, y: 6.0e5, z: 0.0).toMultivector, "far", Ink.Cobalt)
    for handle in 0..1:
      PLACEMENTS[handle] = placeObject(scene.geometryAt(handle), scene.anchorOverrideAt(handle))
    template placed: untyped = PLACEMENTS
      ## Read frame's placements in place.
    for distance in distances_orbit:
      for out_to in outs_orbit:
        var camera = cameraAround(body, distance, out_to)
        let (eye, frame) = camera.moveOriginView
        camera.reach_near = reachNear(
          placed, scene, camera.viewSidesFor(eye, frame, wide_beside / tall_beside, tall_beside)
        )
        let
          scale = camera.drawExtentFor(eye, frame, tall_beside, reachFar(placed, scene))
          view_projection = camera.initMatrixViewProjection(eye, frame, wide_beside / tall_beside)
          middle = projectToScreen(
            view_projection, wide_beside, tall_beside, body.toView(camera.originView)
          )
        check scale.radiusHorizon > 5.0e5
        var nearest = Inf
        for (tail, head) in halvesOnScreen(placed[0], scale, view_projection):
          nearest = min(nearest, offSegment(middle, tail, head))
        check nearest < 0.1


  test "a line's near crossing holds its place with the camera close on the line":
    # Crossing was stepped from end being cut away: `head + fraction*(tail - head)`.
    #   Fraction is hair under one where head is far end.
    #   So difference of two places decades apart carried whole rounding of far one.
    #   Line is drawn out to its vanishing point, `radius_horizon` away.
    #     Orrery puts that half million units off.
    #   Near plane is four-hundredth of orbit distance.
    #   So camera close on moon leaves that difference carrying hundreds of pixels.
    #     That holds at plane it lands on.
    #   Stepping from end crossing stands nearer keeps rounding proportional to short step.
    #   Holds reference alone; shaders carry same arithmetic and are read by driven check
    #   `driveLineCrossing`.
    const
      reach_vanishing = 530_000.0  #  Set reach orrery draws line to: its farthest star's distance.
      distance_close = 1.0e-7
        #  Set orbit distance of close-up on moon, well over `camera.DISTANCE_LIMIT_NEAR`.
    let
      eye_close = ORIGIN
      forward_close = Direction(x: 1.0, y: 0.0, z: 0.0)
      # Unit by construction, and slanted across sight axis so eye stands off line.
      along = Direction(x: 0.6, y: 0.8, z: 0.0)
      # Line runs through what camera looks at, and its anchor is unit out along it.
      #   That is where support point lands in orrery.
      through = eye_close + distance_close * forward_close
      scale_close = algebraFilled(DrawExtent(scale: DrawScale(
        extent_furniture: 30.0,
        eye: eye_close,
        radius_horizon: reach_vanishing,
        forward: forward_close,
        tangent_half_view: tan(0.5 * degToRad(45.0)),
        height_pixels: height_scale_test,
        depth_near: distance_close * FACTOR_CLIP_NEAR,
      )))
    MESHES_SCENE.clearMeshes
    MESHES_SCENE.addSegment(
      through + 1.0 * along,
      eye_close - reach_vanishing * along,
      Ink.Jade.colour,
      WIDTH_LINE_OBJECT,
    )
    let corners = expandRibbon(MESHES_SCENE.ribbons.records[0], scale_close.toScale)
    check isRibbonDrawn(corners)
    # Crossing as record itself stores its ends, stepped from end it stands nearer:
    #   what is under test is which end is stepped from, not what `float32` storage kept.
    let
      record = MESHES_SCENE.ribbons.records[0]
      stored_tail = Position(
        x: float(record.tail_x), y: float(record.tail_y), z: float(record.tail_z))
      stored_head = Position(
        x: float(record.head_x), y: float(record.head_y), z: float(record.head_z))
      depth_tail = dot(stored_tail - eye_close, forward_close)
      depth_head = dot(stored_head - eye_close, forward_close)
      toward_head = (scale_close.depthNear - depth_tail) / (depth_head - depth_tail)
      crossing = stored_tail + toward_head * (stored_head - stored_tail)
      (_, far_drawn) = ribbonEnds(MESHES_SCENE, 0, scale_close)
    # Within one pixel of where it stands, measured at plane it lands on.
    check norm(far_drawn - crossing) <= worldPerPixelAt(far_drawn, scale_close.toScale)


  test "a ribbon is cut to the guard pyramid just where the algebra's planes cut it":
    # Ribbon crossing near plane close by eye projected its cut end million pixels off screen.
    #   GPU's interpolation over so stretched quad ran colour off ink, depth 55% too near.
    #   Reference cuts to pyramid through eye, `FACTOR_GUARD` half-views wide.
    #   Each drawn end is held here to meet of segment with plane.
    #     `clipToEyeSide` is chained over near plane and four guard planes.
    #   400 segments, long enough to leave pyramid on every side.
    let
      scale = scale_test.toScale
      slope = FACTOR_GUARD * scale.tangentHalfView
      eye = scale.eye.toMultivector
      planes = [
        planeThrough(
          add(eye, wedge(scale.depthNear, scale.forward.toMultivector)),
          scale.forward.toMultivector,
        ),
        planeThrough(eye, toMultivector(slope * scale.forward + -scale.axis_right)),
        planeThrough(eye, toMultivector(slope * scale.forward + scale.axis_right)),
        planeThrough(eye, toMultivector(slope * scale.forward + -scale.axis_up)),
        planeThrough(eye, toMultivector(slope * scale.forward + scale.axis_up)),
      ]
    var seed = 29.0
    proc pseudo(): float =
      ## Step seeded scatter, and report its next value, between -1 and 1.
      seed = (seed * 97.31 + 33.77) mod 41.0
      (seed - 20.5) / 20.5
    const (count_trials, count_each_least) = (400, 20)
      #  Count segments drawn, and least of them that must reach each case: cut and gone.
      #    400 seeded segments within 40 units of eye reach both cases dozens of times.
    var (count_cut, count_gone) = (0, 0)
    for trial in 0..<count_trials:
      MESHES_SCENE.clearMeshes
      MESHES_SCENE.addSegment(
        scale.eye + Direction(x: 40.0 * pseudo(), y: 40.0 * pseudo(), z: 40.0 * pseudo()),
        scale.eye + Direction(x: 40.0 * pseudo(), y: 40.0 * pseudo(), z: 40.0 * pseudo()),
        Ink.Jade.colour,
        WIDTH_LINE_OBJECT,
      )
      # Ends as record stores them, so both sides start from same `float32` places.
      let record = MESHES_SCENE.ribbons.records[0]
      var kept = some(
        (
          Position(x: float(record.tail_x), y: float(record.tail_y), z: float(record.tail_z)),
          Position(x: float(record.head_x), y: float(record.head_y), z: float(record.head_z)),
        ),
      )
      let whole = kept.get
      for plane in planes:
        if kept.isNone: break
        kept = clipToEyeSide(kept.get[0], kept.get[1], plane)
      let corners = expandRibbon(record, scale)
      if kept.isNone:
        inc count_gone
        check not isRibbonDrawn(corners)
        continue
      check isRibbonDrawn(corners)
      let (tail_drawn, head_drawn) = ribbonEnds(MESHES_SCENE, 0)
      if norm(kept.get[0] - whole[0]) + norm(kept.get[1] - whole[1]) > 0.0: inc count_cut
      for (drawn, wanted) in [(tail_drawn, kept.get[0]), (head_drawn, kept.get[1])]:
        check norm(drawn - wanted) <= TOLERANCE_SINGLE * max(1.0, norm(wanted - scale.eye))
    # Sample reaches each case it claims to.
    check count_cut > count_each_least
    check count_gone > count_each_least


  test "line's own far end coincides exactly with where its attitude is drawn":
    # Property "lines look cut off" feedback chased:
    #   Line and its own attitude are two different objects (finite segment and horizon point).
    #   They are drawn through two different branches of `mesh`.
    #   So nothing forces them to agree geometrically, unless segment's own far end does.
    #     It does only where deliberately built to land on same point horizon marker would.
    for line in LINES:
      let attitude = ⊖line
      MESHES_SCENE.clearMeshes
      discard MESHES_SCENE.addObject(SCRATCH, attitude, Ink.Cobalt.colour, scale_test)
      let star = MESHES_SCENE.points.vertices[0].toPosition

      MESHES_SCENE.clearMeshes
      discard MESHES_SCENE.addObject(SCRATCH, line, Ink.Jade.colour, scale_test)
      let
        (_, far_first) = ribbonEnds(MESHES_SCENE, 0)
        (_, far_second) = ribbonEnds(MESHES_SCENE, 1)
      proc headRibbon(index: int): Position =
        ## Read head of ribbon record `index`, as position.
        let record = MESHES_SCENE.ribbons.records[index]
        Position(x: float(record.head_x), y: float(record.head_y), z: float(record.head_z))
      # Whichever half runs toward star has to land on it.
      #   But only where star itself stands in front of near plane.
      #   Ribbon is clipped there (see `mesh.addSegment`).
      #     So star behind camera is met by half that stops at near plane instead.
      #   Nothing is visible there either way.
      #     What would be real defect is gap between two *on screen*, which this still catches.
      #   Record's own far end is held to star wherever star stands in front.
      #   Drawn end is held so wherever star stands inside guard pyramid too.
      #     That is since past it drawing is cut (`mesh.FACTOR_GUARD`) eight half-views off screen.
      if dot(star - scale_test.eye, scale_test.forward) >= scale_test.depthNear:
        check isNear(headRibbon(0), star) or isNear(headRibbon(1), star)
        if isInsideGuard(star):
          check isNear(far_first, star) or isNear(far_second, star)


  test "disc is hit under a grazing eye nearer than the near plane, and boxed by its sphere":
    # Record as `addDisc` writes ecliptic's: radius eight about origin, in ground plane.
    let record = DiscRecord(arm_first_x: 8.0, arm_second_y: 8.0, fill_alpha: 1.0)
    let
      (right, up, forward) =
        (Direction(x: 0, y: -1, z: 0), Direction(x: 0, y: 0, z: 1), Direction(x: 1, y: 0, z: 0))
      height = 2.6e-6
      eye = Position(x: -0.13, y: 0.0, z: height)
      tangent = 0.443
    # Ray half way down view meets plane 1.2e-5 ahead, under near plane at 1/400 of 0.13:
    #   band fan's near cut lost, and ray finds.
    let
      down = rayThroughView(0.0, -0.5, right, up, forward, tangent, 1.0)
      hit = hitDiscAlong(record, eye, down)
    check hit.isSome
    check isNear(hit.get, height / (0.5 * tangent))
    check hit.get < 0.13 * FACTOR_CLIP_NEAR
    # Ray half way up meets plane behind eye; ray along sight axis runs along plane.
    check hitDiscAlong(
      record, eye, rayThroughView(0.0, 0.5, right, up, forward, tangent, 1.0)
    ).isNone
    check hitDiscAlong(record, eye, forward).isNone
    # Sphere holds eye, so box is whole view up to plane's vanishing line.
    #   Level sight puts that line across view's middle.
    #   So quad is lower half, and not one row of sky over it.
    let
      box = viewBoxOfDisc(record, eye, right, up, forward, tangent, 1.0)
      corner_one = expandDiscCorner(box, -1.0, -1.0)
      corner_two = expandDiscCorner(box, 1.0, 1.0)
    check isNear(min(corner_one[0], corner_two[0]), -1.0) and
        isNear(max(corner_one[0], corner_two[0]), 1.0)
    check isNear(min(corner_one[1], corner_two[1]), -1.0) and
        isNear(max(corner_one[1], corner_two[1]), 0.0)
    # From ten units above, disc of radius one subtends 5.74 degrees each way.
    #   Box is its tangent over view's, aspect widening across.
    #   Rim is hit just inside and missed just outside, at depth ten.
    let
      small = DiscRecord(arm_first_x: 1.0, arm_second_y: 1.0, fill_alpha: 1.0)
      above = Position(x: 0.0, y: 0.0, z: 10.0)
      (right_down, up_down, forward_down) =
        (Direction(x: 1, y: 0, z: 0), Direction(x: 0, y: 1, z: 0), Direction(x: 0, y: 0, z: -1))
      box_small = viewBoxOfDisc(small, above, right_down, up_down, forward_down, 0.5, 2.0)
      limb = tan(arcsin(0.1))
    check isNear(box_small.corner_max[0], limb / (0.5 * 2.0)) and
        isNear(box_small.corner_min[0], -limb / (0.5 * 2.0))
    check isNear(box_small.corner_max[1], limb / 0.5) and isNear(
      box_small.corner_min[1],
      -limb / 0.5,
    )
    let inside = hitDiscAlong(small, above, Direction(x: 0.099, y: 0.0, z: -1.0))
    check inside.isSome and isNear(inside.get, 10.0)
    check hitDiscAlong(small, above, Direction(x: 0.101, y: 0.0, z: -1.0)).isNone
    # Quad's corners land on box's own corners, and nothing of it past them.
    let
      corner_least = expandDiscCorner(box_small, -1.0, -1.0)
      corner_most = expandDiscCorner(box_small, 1.0, 1.0)
    check isNear(corner_least[0], box_small.corner_min[0]) and
        isNear(corner_least[1], box_small.corner_min[1])
    check isNear(corner_most[0], box_small.corner_max[0]) and
        isNear(corner_most[1], box_small.corner_max[1])
    # Disc behind eye: box is empty.
    let box_behind = viewBoxOfDisc(
      small, Position(x: 0.0, y: 0.0, z: -10.0), right_down, up_down, forward_down, 0.5, 2.0
    )
    check box_behind.corner_min == box_behind.corner_max


  test "a disc's box stops at its plane's vanishing line, and holds every spot of it shown":
    # **No ray past vanishing line meets plane in front of eye**, so clip there is exact.
    #   Quad reaching past line spans fragments that all discard.
    #   One stopping short of it cuts disc.
    #   Both held over seeded views of planes in every attitude, sight aimed near disc.
    #     Eye stands mostly within one radius of plane on either side.
    #     Roll is drawn at random.
    #   Every corner `expandDiscCorner` places stands on plane's side of its vanishing line.
    #   Every spot of grid whose ray `hitDiscAlong` lands on disc lies inside that quad.
    const
      seed_views = 474  #  Set seed of generator views are drawn from, local to this test.
      samples_views = 256  #  Count views drawn, each with plane, eye and sight of its own.
      spots_side = 25  #  Count spots along each side of view, at centres of equal cells.
      views_crossed_least = 64  #  Bound views whose vanishing line crosses view itself, from below.
      spots_on_disc_least = 20_000  #  Bound below how many spots land on disc, over every view.
      tolerance_side = 1.0e-9  #  Allow slack on either test, against `float` rounding alone.

    func turn(a, b, c: (float, float)): float =
      ## Measure twice signed area of triangle `a b c`, positive counter-clockwise.
      (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])

    func lean(
      spot: (float, float); right, up, forward, normal: Direction; tangent, aspect, side: float
    ): float =
      ## Measure how far ray through `spot` leans to plane's side of its vanishing line.
      ##   Per unit ray and unit normal, so one tolerance serves every view.
      let ray = rayThroughView(spot[0], spot[1], right, up, forward, tangent, aspect)
      side * dot(ray, normal) / (norm(ray) * norm(normal))

    var
      generator = initRand(seed_views)
      views_crossed = 0
      spots_on_disc = 0
    let
      tangent = tan(0.5 * degToRad(45.0))
      aspect = float(WIDTH_OPENED) / float(HEIGHT_OPENED)
    for _ in 0..<samples_views:
      # Plane through centre near origin, arms square to its normal at radius one to eight.
      let
        normal_unit = unitDrawn(generator)
        along = normalize(cross(normal_unit, unitDrawn(generator))).get
        radius = generator.rand(1.0..8.0)
        arm_first = radius * along
        arm_second = radius * cross(normal_unit, along)
        centre = Position(
          x: generator.rand(-5.0..5.0),
          y: generator.rand(-5.0..5.0),
          z: generator.rand(-5.0..5.0),
        )
        record = DiscRecord(
          centre_x: float32(centre.x),
          centre_y: float32(centre.y),
          centre_z: float32(centre.z),
          arm_first_x: float32(arm_first.x),
          arm_first_y: float32(arm_first.y),
          arm_first_z: float32(arm_first.z),
          arm_second_x: float32(arm_second.x),
          arm_second_y: float32(arm_second.y),
          arm_second_z: float32(arm_second.z),
          fill_alpha: 1.0,
        )
      # Eye over or under plane, low in half of views, so vanishing line runs through view.
      let
        height = (if generator.rand(1.0) < 0.5: generator.rand(0.001..0.5)
          else: generator.rand(0.5..3.0)) * radius * (if generator.rand(1.0) < 0.5: -1.0 else: 1.0)
        offset_across = generator.rand(-1.5..1.5) * radius
        offset_along = generator.rand(-1.5..1.5) * radius
        eye = centre + offset_across * along + offset_along * cross(normal_unit, along) +
            height * normal_unit
        aim = centre + generator.rand(-1.2..1.2) * arm_first +
            generator.rand(-1.2..1.2) * arm_second + (0.3 * radius) * unitDrawn(generator)
        forward = normalize(aim - eye).get
        right = normalize(cross(forward, unitDrawn(generator))).get
        up = cross(right, forward)
      # Plane's side of its vanishing line: rays meeting plane in front of eye.
      let
        normal = Direction(
          x: float(record.arm_first_y) * float(record.arm_second_z) -
              float(record.arm_first_z) * float(record.arm_second_y),
          y: float(record.arm_first_z) * float(record.arm_second_x) -
              float(record.arm_first_x) * float(record.arm_second_z),
          z: float(record.arm_first_x) * float(record.arm_second_y) -
              float(record.arm_first_y) * float(record.arm_second_x),
        )
        to_centre = Direction(
          x: float(record.centre_x) - eye.x,
          y: float(record.centre_y) - eye.y,
          z: float(record.centre_z) - eye.z,
        )
        side = (if dot(to_centre, normal) < 0.0: -1.0 else: 1.0)
      var signs: set[bool]
      for corner in [(-1.0, -1.0), (1.0, -1.0), (1.0, 1.0), (-1.0, 1.0)]:
        signs.incl lean(corner, right, up, forward, normal, tangent, aspect, side) > 0.0
      if signs == {false, true}: inc views_crossed
      let
        box = viewBoxOfDisc(record, eye, right, up, forward, tangent, aspect)
        quad = [
          expandDiscCorner(box, -1.0, -1.0), expandDiscCorner(box, 1.0, -1.0),
          expandDiscCorner(box, 1.0, 1.0), expandDiscCorner(box, -1.0, 1.0),
        ]
        area = 0.5 * (turn(quad[0], quad[1], quad[2]) + turn(quad[0], quad[2], quad[3]))
      if area > 0.0:
        for corner in quad:
          check lean(corner, right, up, forward, normal, tangent, aspect, side) >=
              -tolerance_side
      for i in 0..<spots_side:
        for j in 0..<spots_side:
          let
            spot = (-1.0 + (2.0 * float(i) + 1.0) / float(spots_side),
              -1.0 + (2.0 * float(j) + 1.0) / float(spots_side))
            ray = rayThroughView(spot[0], spot[1], right, up, forward, tangent, aspect)
          if hitDiscAlong(record, eye, ray).isNone: continue
          inc spots_on_disc
          check area > 0.0
          for k in 0..<4:
            check turn(quad[k], quad[(k+1) mod 4], spot) >= -tolerance_side
    check views_crossed >= views_crossed_least
    check spots_on_disc >= spots_on_disc_least


  test "a disc's box reaches its rim's picture and no further, where the whole rim is ahead":
    # **Where whole rim stands in front of eye, rim's picture bounds disc's**.
    #   Disc then stands ahead too, and view keeps convex set ahead of eye convex.
    #   So rim's extremes along each turned axis are disc's.
    #   Box past them spans fragments that all discard:
    #     From opening stance, ground's sphere spans 50 degrees of view's height, its disc 21.
    #   Held over seeded views of planes in every attitude and roll, sight aimed inside rim.
    #     Eye stands from grazing plane to six radii off it.
    #   Extremes come from walk round rim and golden-section search about walk's best step.
    #     They never come from closed form.
    const
      seed_views = 501  #  Set seed of generator views are drawn from, local to this test.
      samples_views = 256  #  Count views drawn, each with plane, eye and sight of its own.
      views_ahead_least = 128  #  Bound views with whole rim ahead by `lead_least`, from below.
      lead_least = 1.0e-3
        #  Bound below lead of rim's nearest point ahead of eye, as share of rim's depth swing.
        #    Swing runs either side of its centre's depth.
        #    Nearer, rim's picture runs toward infinity and `float32` closed form loses precision.
        #      So box may keep sphere's.
      steps_rim = 360  #  Count steps of walk round rim, before search about best of them.
      steps_search = 64  #  Count golden-section steps about walk's best step.
        #    Bracket ends under 1e-13.
      reach_most = 2.0e-3  #  Bound what box may reach past rim's picture, in turned half extents.
        #    Room for margin box may keep against its shaders' `float32` rounding: 0.9 px of
        #      900 px tall view, where emulated rounding reached 1e-4.
      tolerance_side = 1.0e-9  #  Allow slack on either side, against `float` rounding alone.

    proc searchMost(at: proc (angle: float): float; angle, step: float): float =
      ## Search `at` for its most within `step` of `angle`, by golden section.
      ##   Walk's best step lies within one step of extreme, and `at` rises to it and falls.
      let ratio = 0.5 * (sqrt(5.0) - 1.0)
      var (low, high) = (angle - step, angle + step)
      for _ in 0..<steps_search:
        let (inner_low, inner_high) = (high - ratio * (high - low), low + ratio * (high - low))
        if at(inner_low) < at(inner_high): low = inner_low
        else: high = inner_high
      at(0.5 * (low + high))

    var
      generator = initRand(seed_views)
      views_ahead = 0
    let
      tangent = tan(0.5 * degToRad(45.0))
      aspect = float(WIDTH_OPENED) / float(HEIGHT_OPENED)
      step = TAU / float(steps_rim)
    for _ in 0..<samples_views:
      # Plane through centre near origin, arms square to its normal at radius one to eight.
      let
        normal_unit = unitDrawn(generator)
        along = normalize(cross(normal_unit, unitDrawn(generator))).get
        radius = generator.rand(1.0..8.0)
        arm_first = radius * along
        arm_second = radius * cross(normal_unit, along)
        centre = Position(
          x: generator.rand(-5.0..5.0),
          y: generator.rand(-5.0..5.0),
          z: generator.rand(-5.0..5.0),
        )
        record = DiscRecord(
          centre_x: float32(centre.x),
          centre_y: float32(centre.y),
          centre_z: float32(centre.z),
          arm_first_x: float32(arm_first.x),
          arm_first_y: float32(arm_first.y),
          arm_first_z: float32(arm_first.z),
          arm_second_x: float32(arm_second.x),
          arm_second_y: float32(arm_second.y),
          arm_second_z: float32(arm_second.z),
          fill_alpha: 1.0,
        )
      # Eye over or under disc or past rim, hundredth of radius to six radii off plane.
      #   Spread evenly in scale so lead runs from grazing to wide.
      #   Sight inside rim, roll at random.
      let
        height = pow(10.0, generator.rand(-2.0..0.8)) * radius *
            (if generator.rand(1.0) < 0.5: -1.0 else: 1.0)
        eye = centre + generator.rand(-1.5..1.5) * arm_first +
            generator.rand(-1.5..1.5) * arm_second + height * normal_unit
        aim = centre + generator.rand(-0.7..0.7) * arm_first +
            generator.rand(-0.7..0.7) * arm_second
        forward = normalize(aim - eye).get
        right = normalize(cross(forward, unitDrawn(generator))).get
        up = cross(right, forward)
      # Rim as record holds it, about eye; count view where its nearest point leads.
      let
        to_centre = Direction(
          x: float(record.centre_x) - eye.x,
          y: float(record.centre_y) - eye.y,
          z: float(record.centre_z) - eye.z,
        )
        arms = [
          Direction(
            x: float(record.arm_first_x),
            y: float(record.arm_first_y),
            z: float(record.arm_first_z),
          ),
          Direction(
            x: float(record.arm_second_x),
            y: float(record.arm_second_y),
            z: float(record.arm_second_z),
          ),
        ]
        swing = hypot(dot(arms[0], forward), dot(arms[1], forward))
      if dot(to_centre, forward) - swing <= lead_least * swing: continue
      inc views_ahead
      let box = viewBoxOfDisc(record, eye, right, up, forward, tangent, aspect)

      proc turnedAt(angle: float): array[2, float] =
        ## Read rim's spot at `angle` in turned fractions `box` is stated in.
        let
          on_rim = to_centre + cos(angle) * arms[0] + sin(angle) * arms[1]
          depth = dot(on_rim, forward)
          turned = toTurned(
            box,
            (dot(on_rim, right) / (depth * tangent * aspect), dot(on_rim, up) / (depth * tangent)),
          )
        [turned[0], turned[1]]

      # Walk round rim, keeping angle of each axis's least and most.
      var
        (least, most) = ([Inf, Inf], [-Inf, -Inf])
        (angle_least, angle_most) = ([0.0, 0.0], [0.0, 0.0])
      for i in 0..<steps_rim:
        let
          angle = float(i) * step
          turned = turnedAt(angle)
        for axis in 0..1:
          if turned[axis] < least[axis]: (least[axis], angle_least[axis]) = (turned[axis], angle)
          if turned[axis] > most[axis]: (most[axis], angle_most[axis]) = (turned[axis], angle)

      # Refine each extreme, clamp it to turned view as box is, and hold box to it.
      let (corners_least, corners_most) = (
        [box.corner_min[0], box.corner_min[1]], [box.corner_max[0], box.corner_max[1]],
      )
      for axis in 0..1:
        let
          along_axis = proc (angle: float): float = turnedAt(angle)[axis]
          against_axis = proc (angle: float): float = -turnedAt(angle)[axis]
          shown_least = clamp(-searchMost(against_axis, angle_least[axis], step), -1.0, 1.0)
          shown_most = clamp(searchMost(along_axis, angle_most[axis], step), -1.0, 1.0)
        check corners_least[axis] <= shown_least + tolerance_side
        check corners_most[axis] >= shown_most - tolerance_side
        check corners_least[axis] >= shown_least - reach_most - tolerance_side
        check corners_most[axis] <= shown_most + reach_most + tolerance_side
    check views_ahead >= views_ahead_least


  test "plane becomes a flat filled disc and a rim, every vertex on it":
    for plane in PLANES:
      MESHES_SCENE.clearMeshes
      check MESHES_SCENE.addObject(SCRATCH, plane, Ink.Olive.colour, scale_test) == Outcome.Finite
      const segments_ring = SEGMENTS_CIRCLE_HORIZON
      # One disc record in one veil run: fan itself is shader's now, and.
      #   `expandDiscVertex` -- its reference -- is what its corners are read through.
      check MESHES_SCENE.discs.count == 1
      check MESHES_SCENE.veils.count == 1
      # Rim and nothing else, and rim is **one record**.
      #   It is ring, not `SEGMENTS_CIRCLE_HORIZON` ribbons.
      #   Plane used to add one ribbon more for normal shaft out of its anchor.
      #   Orientation now rides on selection marker's own pulse.
      #     So unselected plane draws no such thing -- and no ribbon at all.
      check MESHES_SCENE.rings.count == 1
      check MESHES_SCENE.ribbons.count == 0
      # No point marker at all: neither anchor marker nor normal arrowhead.
      #   So plane never adds scattered dot beyond what fill and rim already draw.
      check MESHES_SCENE.points.count_vertices == 0
      # Vertex lies on plane exactly when its offset from support is normal to normal.
      let (anchor, normal) = (positionAnchor(plane), directionNormal(plane))
      check anchor.isSome and normal.isSome
      # Disc is spanned over box of its sphere, or of its rim where whole rim stands ahead.
      #   It is filled by fragment's own ray.
      #   `viewBoxOfDisc` and `hitDiscAlong` -- its references -- are what is read here.
      #   Every rim point in front of eye projects inside box.
      #     It is read in box's turned fractions and clamped to turned view as box is.
      #   Ray through centre lands at centre's depth.
      #   Alpha is veil's, flat.
      let
        record = MESHES_SCENE.discs.records[0]
        (eye, right, up, forward) =
          (scale_test.eye, scale_test.axisRight, scale_test.axisUp, scale_test.forward)
        tangent = scale_test.tangentHalfView
        box = viewBoxOfDisc(record, eye, right, up, forward, tangent, 1.0)
      check isNear(float(record.fill_alpha), ALPHA_VEIL)
      for i in 0..SEGMENTS_CIRCLE_HORIZON:
        let
          (cos_angle, sin_angle) = (UNIT_CIRCLE_RIM[i].cos_angle, UNIT_CIRCLE_RIM[i].sin_angle)
          on_rim = Direction(
            x: float(record.centre_x) + cos_angle * float(record.arm_first_x) +
                sin_angle * float(record.arm_second_x) - eye.x,
            y: float(record.centre_y) + cos_angle * float(record.arm_first_y) +
                sin_angle * float(record.arm_second_y) - eye.y,
            z: float(record.centre_z) + cos_angle * float(record.arm_first_z) +
                sin_angle * float(record.arm_second_z) - eye.z,
          )
          depth = dot(on_rim, forward)
        if depth <= scale_test.depthNear: continue
        let
          turned = toTurned(
            box,
            (dot(on_rim, right) / (depth * tangent), dot(on_rim, up) / (depth * tangent)),
          )
          across = clamp(turned[0], -1.0, 1.0)
          rise = clamp(turned[1], -1.0, 1.0)
        check across >= box.corner_min[0] - 1.0e-9 and across <= box.corner_max[0] + 1.0e-9
        check rise >= box.corner_min[1] - 1.0e-9 and rise <= box.corner_max[1] + 1.0e-9
      let
        to_centre = anchor.get - eye
        depth_centre = dot(to_centre, forward)
      let ray = rayThroughView(
        dot(to_centre, right) / (depth_centre * tangent),
        dot(to_centre, up) / (depth_centre * tangent),
        right,
        up,
        forward,
        tangent,
        1.0,
      )
      # Record's floats are narrowed, and ray grazing plane multiplies that into depth.
      #   So plane met under six degrees is left to its box check alone.
      if depth_centre > scale_test.depthNear and
          abs(dot(ray, normal.get)) > 0.1 * norm(ray) * norm(normal.get):
        let hit = hitDiscAlong(record, eye, ray)
        check hit.isSome and isNear(hit.get, depth_centre)
      # Rim is drawn as line is, so its own *corners* stand half line width off plane.
      #   Step sideways is perpendicular to segment and to sight ray.
      #     That is only in plane when eye happens to lie in it.
      #   What is still exactly on plane, and at exactly plane's own radius, is segment.
      #     Each piece was built around it, and `ringEnds` recovers it.
      #   Every segment of one record is walked.
      #     That makes record's fourteen floats provably same circle ninety-six ribbons drew.
      #   Segment is read off record itself (`ribbonOfRing`), which guard never touches.
      #   Drawn piece of it, where guard keeps any, is read through `ringEnds`.
      for i in 0..<segments_ring:
        let
          piece = ribbonOfRing(MESHES_SCENE.rings.records[0], i)
          tail = Position(x: float(piece.tail_x), y: float(piece.tail_y), z: float(piece.tail_z))
          head = Position(x: float(piece.head_x), y: float(piece.head_y), z: float(piece.head_z))
        for place in [tail, head]:
          check isNear(dot(place - anchor.get, normal.get), 0)
          check isNear(norm(place - anchor.get), EXTENT_PLANE_F)
        let corners = expandRingVertex(MESHES_SCENE.rings.records[0], i, scale_test.toScale)
        # Segment drawn as nothing stands wholly behind near plane or outside guard.
        if not isRibbonDrawn(corners):
          check max(dot(tail - scale_test.eye, scale_test.forward),
            dot(head - scale_test.eye, scale_test.forward)) < scale_test.depthNear or
            not (isInsideGuard(tail) or isInsideGuard(head))
          continue
        # Drawn piece lies on that segment's own line, on plane.
        let (tail_drawn, head_drawn) = ringEnds(MESHES_SCENE, 0, i)
        for place in [tail_drawn, head_drawn]:
          check isNear(dot(place - anchor.get, normal.get), 0)
        # And every corner stays within that half width of plane.
        #   So bulge is fraction of pixel on screen rather than anything reader could see.
        let bound = 0.5 * float(WIDTH_LINE_OBJECT) *
            max(worldPerPixelAt(tail, scale_test), worldPerPixelAt(head, scale_test))
        for j in 0..<vertices_ribbon:
          check isNear(float(corners[j].alpha), Ink.Olive.colour.alpha)
          check abs(dot(corners[j].toPosition - anchor.get, normal.get)) <= bound + 1e-5


  test "the ring's static corners are the circle's own angles, in the ribbon's winding":
    # **One table ring's shader reads, and only part of rim it is not handed**.
    #   Shader is `shaders.SOURCE_VERTEX_RING`, which both front-ends compile.
    #   Shader reads segment's two angles from here and record supplies everything else.
    #   So table that drifted would move drawn circle with nothing else changing.
    #     That is exactly failure `mesh.ringCorners` exists in Nim to prevent.
    #   What it must be is stated twice over:
    #     Angles are `UNIT_CIRCLE_RIM`'s own consecutive pairs.
    #     `(end, side)` half is `expandRibbon`'s own winding.
    #       That is what makes rim widen like every other line.
    const winding = [(0.0, -1.0), (1.0, -1.0), (1.0, 1.0), (0.0, -1.0), (1.0, 1.0),
      (0.0, 1.0)]
    let corners = ringCorners()
    check len(corners) == 6 * 6 * SEGMENTS_CIRCLE_HORIZON
    for segment in 0..<SEGMENTS_CIRCLE_HORIZON:
      for corner in 0..<6:
        let at = 6 * (6 * segment + corner)
        check isNear(float(corners[at+0]), UNIT_CIRCLE_RIM[segment].cos_angle)
        check isNear(float(corners[at+1]), UNIT_CIRCLE_RIM[segment].sin_angle)
        check isNear(float(corners[at+2]), UNIT_CIRCLE_RIM[segment+1].cos_angle)
        check isNear(float(corners[at+3]), UNIT_CIRCLE_RIM[segment+1].sin_angle)
        check float(corners[at+4]) == winding[corner][0]
        check float(corners[at+5]) == winding[corner][1]
    # And ends those angles name are very ends `ribbonOfRing` derives.
    #   That is join between this table and reference shaders expand.
    #   Place ring whose arms are world's own axes and check every segment against it.
    MESHES_SCENE.clearMeshes
    MESHES_SCENE.addRing(
      ORIGIN,
      Direction(x: 1.0, y: 0.0, z: 0.0),
      Direction(x: 0.0, y: 1.0, z: 0.0),
      2.0,
      Ink.Olive.colour,
      float(WIDTH_LINE_OBJECT),
    )
    for segment in 0..<SEGMENTS_CIRCLE_HORIZON:
      let
        at = 6 * 6 * segment
        record = ribbonOfRing(MESHES_SCENE.rings.records[0], segment)
      check isNear(float(record.tail_x), 2.0 * float(corners[at+0]))
      check isNear(float(record.tail_y), 2.0 * float(corners[at+1]))
      check isNear(float(record.head_x), 2.0 * float(corners[at+2]))
      check isNear(float(record.head_y), 2.0 * float(corners[at+3]))
      # Ring's tint and width reach both ends of every segment, flat.
      #   That is what lets shaders drop ribbon's two-end blend and read one `fill`.
      check isNear(float(record.width), float(WIDTH_LINE_OBJECT))
      check isNear(float(record.tail_alpha), Ink.Olive.colour.alpha)
      check isNear(float(record.head_alpha), Ink.Olive.colour.alpha)
      check record.tail_red == record.head_red and record.tail_blue == record.head_blue


  test "the disc's static corners are two triangles that tile its box, wound alike":
    # Quad is box itself once `expandDiscCorner` places it.
    #   Table leaving gap drops part of disc, and one overlapping draws veil twice over.
    #   Every corner is corner of box.
    #   Two triangles, each turning counter-clockwise, hold area of whole box between them.
    #     They hold all four of its corners too.
    let corners = discCorners()
    check len(corners) == 2 * COUNT_CORNERS_DISC
    var
      area = 0.0
      seen: HashSet[(float, float)]
    for triangle in 0 ..< COUNT_CORNERS_DISC div 3:
      let at = 6 * triangle
      var places: array[3, (float, float)]
      for corner in 0..<3:
        places[corner] = (float(corners[at+2*corner]), float(corners[at+2*corner+1]))
        check abs(places[corner][0]) == 1.0 and abs(places[corner][1]) == 1.0
        seen.incl places[corner]
      let turn = 0.5 * (
        (places[1][0] - places[0][0]) * (places[2][1] - places[0][1]) -
        (places[1][1] - places[0][1]) * (places[2][0] - places[0][0])
      )
      check turn > 0.0
      area += turn
    check isNear(area, 4.0)
    check len(seen) == 4


  test "the disc is stepped in arithmetic, and lands where the algebra says":
    # **Algebra is reference, not implementation**.
    #   Disc is stand-in drawn for plane, not plane.
    #   So its rim and its fan are stepped with `euclid.onCircle`.
    #   What that is held against is multivector sum it replaced.
    #     That sum is centre plus two scaled arms, read back out as place.
    #   Swept over real plane frames rather than one contrived pair.
    #     Arms come from `boundary.frame`, and claim about them should hold wherever it puts them.
    for plane in PLANES:
      let
        anchor = positionAnchor(plane)
        axes = frame(plane)
      check anchor.isSome and axes.isSome
      let
        centre_point = anchor.get.toMultivector
        radius = EXTENT_PLANE_F
        arm_first = radius * axes.get.axis_first
        arm_second = radius * axes.get.axis_second
        arm_first_point = wedge(radius, axes.get.axis_first.toMultivector)
        arm_second_point = wedge(radius, axes.get.axis_second.toMultivector)
      # Record's own rim beside plain stepping.
      #   Arms `hitDiscAlong` reads are what both disc fragment shaders bound by.
      #   So record's narrowed floats too must land on multivector sums, corner for corner.
      #   Ray from ten radii above, cast at point just inside each corner, lands on disc.
      #     One cast just outside misses.
      MESHES_SCENE.clearMeshes
      MESHES_SCENE.addDisc(
        anchor.get, axes.get.axis_first, axes.get.axis_second, radius, Ink.Olive.colour
      )
      let
        record = MESHES_SCENE.discs.records[0]
        normal = directionNormal(plane)
      check normal.isSome
      let above = anchor.get + 10.0 * radius * normal.get
      for i in 0..<SEGMENTS_CIRCLE_HORIZON:
        let
          angle = (2.0 * PI * float(i)) / float(SEGMENTS_CIRCLE_HORIZON)
          stepped = onCircle(anchor.get, arm_first, arm_second, angle)
          assembled = pointFrom(add(
            centre_point,
            add(
              wedge(cos(angle), arm_first_point),
              wedge(sin(angle), arm_second_point),
            ),
          ))
          on_record = Position(
            x: float(record.centre_x) + cos(angle) * float(record.arm_first_x) +
                sin(angle) * float(record.arm_second_x),
            y: float(record.centre_y) + cos(angle) * float(record.arm_first_y) +
                sin(angle) * float(record.arm_second_y),
            z: float(record.centre_z) + cos(angle) * float(record.arm_first_z) +
                sin(angle) * float(record.arm_second_z),
          )
          spoke = assembled - anchor.get
          inside = hitDiscAlong(record, above, (anchor.get + 0.999 * spoke) - above)
        check stepped =~ assembled
        check isNear(on_record, assembled)
        check inside.isSome and isNear(inside.get, 1.0)
        check hitDiscAlong(record, above, (anchor.get + 1.001 * spoke) - above).isNone


  test "horizon point becomes a star fixed at eye plus its own direction":
    for line in LINES:
      MESHES_SCENE.clearMeshes
      let attitude = ⊖line
      check MESHES_SCENE.addObject(SCRATCH, attitude, Ink.Cobalt.colour, scale_test) ==
          Outcome.Horizon
      check MESHES_SCENE.points.count_vertices == 1
      let
        heading = directionHorizon(attitude)
        star = MESHES_SCENE.points.vertices[0].toPosition
      check heading.isSome
      check isNear(star, scale_test.eye + scale_test.radiusHorizon * heading.get)


  test "a horizon past a billion units still holds each kind where the algebra puts it":
    # Fault: horizon stands at 0.9 of far bound.
    #   Past `1 / TOLERANCE_ABS` its unit weight read as direction against its bulk.
    #   `pointFrom` asserted in frame loop, so page stopped drawing, and star's anchor read none.
    #   Largest demo reached it 5.6e7 out.
    let scale_far = block:
      var far = scale_test
      far.scale.radius_horizon = 4.0e9
      algebraFilled(far)
    for line in LINES:
      MESHES_SCENE.clearMeshes
      check MESHES_SCENE.addObject(SCRATCH, line, Ink.Jade.colour, scale_far) == Outcome.Finite
      check 6 * MESHES_SCENE.ribbons.count == 2 * vertices_ribbon
      let
        attitude = ⊖line
        heading = directionHorizon(attitude)
      check heading.isSome
      let star_true = scale_far.eye + scale_far.radiusHorizon * heading.get
      MESHES_SCENE.clearMeshes
      check MESHES_SCENE.addObject(SCRATCH, attitude, Ink.Cobalt.colour, scale_far) ==
          Outcome.Horizon
      check MESHES_SCENE.points.count_vertices == 1
      check isNear(MESHES_SCENE.points.vertices[0].toPosition, star_true)
      let anchor = anchorFor(attitude, scale_far)
      check anchor.isSome and isNear(anchor.get, star_true)


  test "horizon line becomes a great circle around eye, perpendicular to its normal":
    var count_showable = 0
    for plane in PLANES:
      MESHES_SCENE.clearMeshes
      let attitude = ⊖plane
      check MESHES_SCENE.addObject(SCRATCH, attitude, Ink.Jade.colour, scale_test) ==
          Outcome.Horizon
      # One record for whole circle now, drawn or not.
      #   Segment wholly behind camera is *shader's* to reject.
      #   `expandRingVertex` -- its reference -- reports it as six coincident vertices.
      #   About half circle stands behind eye, so drawn count must fall well short of full ring.
      #   Both halves of that are held below rather than assumed.
      check MESHES_SCENE.rings.count == 1
      check MESHES_SCENE.ribbons.count == 0
      const segments_ring = SEGMENTS_CIRCLE_HORIZON
      var count_drawn = 0
      # `directionNormalHorizon` reads straight off horizon line's own raw coefficients.
      #   Confirm it agrees with finite plane's own normal.
      #     That normal is read through wholly different pair of library operators.
      #   Do so before trusting either to check where circle itself landed.
      let
        normal_from_plane = directionNormal(plane)
        normal_from_horizon = directionNormalHorizon(attitude)
      check normal_from_plane.isSome and normal_from_horizon.isSome
      check normal_from_plane.get =~ normal_from_horizon.get
      # Checked on segment each piece was built around rather than on its corners:
      #   Corner stands half line width off that segment.
      #   So it is neither exactly on circle's own radius nor exactly in its plane.
      #   See plane rim above.
      var count_at_radius = 0
      # Whether any end stands in front and inside guard pyramid, which is where ring must show.
      #   Past guard, drawing is cut (`mesh.FACTOR_GUARD`) off screen.
      var is_showable = false
      for i in 0..<segments_ring:
        let piece = ribbonOfRing(MESHES_SCENE.rings.records[0], i)
        for place in [
          Position(x: float(piece.tail_x), y: float(piece.tail_y), z: float(piece.tail_z)),
          Position(x: float(piece.head_x), y: float(piece.head_y), z: float(piece.head_z)),
        ]:
          let offset = place - scale_test.eye
          # Record's own segment is on circle exactly, drawn or not.
          check isNear(dot(offset, normal_from_plane.get), 0)
          check isNear(norm(offset), scale_test.radiusHorizon)
          if dot(offset, scale_test.forward) > scale_test.depthNear and isInsideGuard(place):
            is_showable = true
        # Skip what shader will not draw; coincident corners are its refusal.
        let corners = expandRingVertex(MESHES_SCENE.rings.records[0], i, scale_test.toScale)
        if not isRibbonDrawn(corners): continue
        count_drawn += 1
        let (tail, head) = ringEnds(MESHES_SCENE, 0, i)
        for place in [tail, head]:
          let offset = place - scale_test.eye
          # In circle's own plane exactly, clipped or not.
          #   Clip slides point along chord, which lies in that plane too.
          check isNear(dot(offset, normal_from_plane.get), 0)
          # And out at circle's own radius, unless clip pulled it in along that
          #   chord -- never past it.
          check norm(offset) <= scale_test.radiusHorizon * (1.0 + 1e-5)
          if isNear(norm(offset), scale_test.radiusHorizon): inc count_at_radius
      # Half-behind claim, held rather than assumed:
      #   Some of ring is drawn wherever some stands in view, and well under all of it.
      check count_drawn < segments_ring
      if is_showable:
        inc count_showable
        check count_drawn >= 1
        check count_at_radius > 0
    # Sample reaches circles in view, so claims above are exercised, not skipped.
    check count_showable * 2 >= PLANES.len


  test "horizon plane becomes a dome over the whole sky around eye":
    # Every horizon plane is same universal object regardless of source.
    #   See `objects.directionNormalHorizon`'s own doc comment.
    #   So two unrelated planes' own attitudes should both land dome at exactly same distance from
    #       eye.
    #     Nothing about either plane's own coefficients is read to decide it.
    #   Attitude of plane (grade 3) gives horizon line, not plane.
    #     Reaching horizon plane needs grade-4 volume first.
    #     It is built here from point wedged with unrelated plane it does not lie on.
    let
      volume_first = POINTS[10] ∧ PLANES[0]
      volume_second = POINTS[20] ∧ PLANES[7]
      attitude_first = ⊖volume_first
      attitude_second = ⊖volume_second
    check classify(attitude_first) == some(Kind.Plane) and isHorizon(attitude_first)
    check classify(attitude_second) == some(Kind.Plane) and isHorizon(attitude_second)

    check MESHES_SCENE.addObject(SCRATCH, attitude_first, Ink.Cobalt.colour, scale_test) ==
        Outcome.Horizon
    # One dome record in one veil run: sphere itself is static geometry shader widens.
    #   `expandDomeVertex` -- its reference -- is what its corners are read through.
    check MESHES_SCENE.domes.count == 1
    check MESHES_SCENE.veils.count == 1
    let
      record_first = MESHES_SCENE.domes.records[0]
      corners_dome = domeCorners()
    for i in 0 ..< 6 * LATITUDES_HORIZON * LONGITUDES_HORIZON:
      let unit = Direction(
        x: float(corners_dome[3*i]),
        y: float(corners_dome[3*i+1]),
        z: float(corners_dome[3*i+2]),
      )
      let offset = expandDomeVertex(record_first, unit).toPosition - scale_test.eye
      check isNear(norm(offset), scale_test.radiusHorizon)

    MESHES_SCENE.clearMeshes
    check MESHES_SCENE.addObject(SCRATCH, attitude_second, Ink.Cobalt.colour, scale_test) ==
        Outcome.Horizon
    check MESHES_SCENE.domes.count == 1
    # Same dome, field for field, regardless of which unrelated volume produced it.
    let record_second = MESHES_SCENE.domes.records[0]
    check isNear(float(record_second.centre_x), float(record_first.centre_x))
    check isNear(float(record_second.centre_y), float(record_first.centre_y))
    check isNear(float(record_second.centre_z), float(record_first.centre_z))
    check isNear(float(record_second.radius), float(record_first.radius))


  test "multivector of no geometry becomes nothing at all":
    for empty in [1.0 ∧ initElement(Basis.scalar), 1.0 + POINTS[0]]:
      MESHES_SCENE.clearMeshes
      check MESHES_SCENE.addObject(SCRATCH, empty, Ink.Rose.colour, scale_test) == Outcome.Empty
      check MESHES_SCENE.points.count_vertices == 0
      check MESHES_SCENE.ribbons.count == 0
      check MESHES_SCENE.discs.count == 0
      check MESHES_SCENE.domes.count == 0


  test "a scene filled with planes fits the bounds the record meshes reserve":
    # Binding case for `RIBBONS_MAX` and `DISCS_MAX`:
    #   Plane draws most ribbons of any object and one disc besides.
    #   Every record append asserts rather than overflowing.
    #   Built rather than calculated, so bounds are checked against what is actually emitted.
    #     They are not checked against arithmetic that could drift from it.
    MESHES_SCENE.clearMeshes
    var built = 0
    for i in 0..<OBJECTS_MAX:
      let
        angle = 0.7 * float(i)
        plane =
            Position(x: 6.0 * cos(angle), y: 6.0 * sin(angle), z: 0.15 * float(i)).toMultivector ∧
            Position(x: 6.0 * cos(angle + 0.4), y: 1.0, z: 2.0 + 0.1 * float(i)).toMultivector ∧
            Position(x: 1.0, y: 6.0 * sin(angle + 0.9), z: -1.0).toMultivector
      if MESHES_SCENE.addObject(SCRATCH, plane, Ink.Olive.colour, scale_test) == Outcome.Finite:
        inc built
    check built == OBJECTS_MAX
    check MESHES_SCENE.ribbons.count <= RIBBONS_MAX
    check MESHES_SCENE.discs.count <= DISCS_MAX
    check MESHES_SCENE.veils.count <= len(MESHES_SCENE.veils.runs)


  func scaleFurnitureAt(eye: Position, extent: float): DrawExtent =
    ## Place eye somewhere, with stated furniture reach, for fog cases below.
    ##   `scale_test` cannot serve them: its fog reach is shorter than its eye's height.
    ##     So its fog never reaches ground and no grid is drawn at all.
    ##   Fog case needs eye standing inside its own fog.
    ##   Several need it far from origin, which is whole point of rule being checked.
    algebraFilled(DrawExtent(scale: DrawScale(
      extent_furniture: extent,
      eye: eye, radius_horizon: extent,
      # Looking little ahead and down, which every ground fixture below lies under.
      forward: direction(
        eye.toMultivector ∧ Position(x: eye.x + 1.0, y: eye.y, z: 0.0).toMultivector,
      ).get,
      tangent_half_view: tan(0.5 * degToRad(45.0)),
      height_pixels: height_scale_test,
      depth_near: 0.1,
    )))

  let scale_fog = scaleFurnitureAt(Position(x: 103, y: -97, z: 5), 300.0)
    #  Place eye inside its own fog.
    #    Reach of 300 fades out well past five units eye stands above ground.
    #    Stood few units off lattice crossing rather than anywhere convenient.
    #      That way hundred-unit cell actually lays line through fog's solid core.
    #      Nearest lines are three units away.
    #      Eye parked between crossings would leave core empty.
    #        Fade case would then have nothing to measure.


  test "world furniture stays inside the fog it is drawn in":
    MESHES_SCENE.clearMeshes
    MESHES_SCENE.addAxes(SCRATCH, scale_fog.extentFurniture, scale_fog)
    MESHES_SCENE.addLattice(SCRATCH, scale_fog.extentFurniture, scale_fog, groundPlane())
    check 6 * MESHES_SCENE.ribbons.count > 0
    let fog = fogFurnitureFor(scale_fog.extentFurniture)
    for i in 0..<MESHES_SCENE.ribbons.count:
      # Expanded through reference of shader that now does widening.
      #   Slack of one unit allows for half-width it steps each corner off by.
      let corners = expandRibbon(MESHES_SCENE.ribbons.records[i], scale_fog.toScale)
      if not isRibbonDrawn(corners): continue
      for vertex in corners:
        check norm(vertex.toPosition - scale_fog.eye) <= fog.radius_gone + 1.0


  test "world furniture is fog about the camera, not a halo about the origin":
    # Rule this project had before: furniture was laid about world origin.
    #   Reader who panned away from it lost ground entirely.
    #   Both halves are checked, since either alone passes under old behaviour.
    let scale_afar = scaleFurnitureAt(Position(x: 1000, y: -700, z: 6), 300.0)
    MESHES_SCENE.clearMeshes
    MESHES_SCENE.addLattice(SCRATCH, scale_afar.extentFurniture, scale_afar, groundPlane())
    check 6 * MESHES_SCENE.ribbons.count > 0
    let fog = fogFurnitureFor(scale_afar.extentFurniture)
    for i in 0..<MESHES_SCENE.ribbons.count:
      let corners = expandRibbon(MESHES_SCENE.ribbons.records[i], scale_afar.toScale)
      if not isRibbonDrawn(corners): continue
      for vertex in corners:
        check norm(vertex.toPosition - scale_afar.eye) <= fog.radius_gone + 1.0
        check norm(vertex.toPosition - ORIGIN) > fog.radius_gone


  test "a lattice holds full alpha near the camera and fades to nothing at its reach":
    # Fade runs per fragment in shaders now.
    #   So what records carry is grid's own full tint with fog *flag* set.
    #   Drawn alpha is that tint times `alphaGridFade`.
    #     That is reference ribbon's fragment shader, `shaders.SOURCE_FRAGMENT_RIBBON`, is held to.
    #   It is evaluated here at each corner's own distance from eye, exactly as they do.
    MESHES_SCENE.clearMeshes
    MESHES_SCENE.addLattice(SCRATCH, scale_fog.extentFurniture, scale_fog, groundPlane())
    let fog = fogFurnitureFor(scale_fog.extentFurniture)
    var
      alpha_near_min = 1.0
      alpha_far_max = 0.0
      count_near = 0
    for i in 0..<MESHES_SCENE.ribbons.count:
      let record = MESHES_SCENE.ribbons.records[i]
      check record.fog > 0.5
      check isNear(float(record.tail_alpha), Ink.Grid.colour.alpha * ALPHA_GRID)
      check isNear(float(record.head_alpha), Ink.Grid.colour.alpha * ALPHA_GRID)
      # Sampled *along* each record rather than at its corners alone.
      #   Line is one record spanning its whole chord now.
      #   Fade is fragment's, evaluated at every point of it.
      #   So claim is checked where fragments are.
      let
        tail = Position(
          x: float(record.tail_x),
          y: float(record.tail_y),
          z: float(record.tail_z),
        )
        head = Position(
          x: float(record.head_x),
          y: float(record.head_y),
          z: float(record.head_z),
        )
        count_samples = 32
      for step in 0..count_samples:
        let
          t = float(step) / float(count_samples)
          at = tail + t * (head - tail)
          radius = norm(at - scale_fog.eye)
          alpha_drawn = float(record.tail_alpha) * alphaGridFade(
            radius,
            fog.radius_full,
            fog.radius_gone,
          )
        if radius <= fog.radius_full:
          alpha_near_min = min(alpha_near_min, alpha_drawn)
          inc count_near
        if radius >= fog.radius_gone - TOLERANCE_TEST:
          alpha_far_max = max(alpha_far_max, alpha_drawn)
    check count_near > 0
    check isNear(alpha_near_min, Ink.Grid.colour.alpha * ALPHA_GRID)
    check alpha_far_max <= TOLERANCE_SINGLE


  test "the grid reads as reference: dimmer than the ink an object of that colour takes":
    # `Ink.Grid` is also `INK_POOL_FREE`.
    #   So dimming has to live in grid rather than in palette entry.
    #   Object taking that ink must stay opaque.
    check ALPHA_GRID < 1.0
    check isNear(Ink.Grid.colour.alpha, 1.0)


  test "the join's normal is the classical cross product, sign included":
    # `mesh.directionAcross` IS join -- `directionNormal(tail ∧ head ∧ eye)`.
    #   This holds algebra against classical cross product computed HERE, in test.
    #     That is project's purpose.
    #   **Sign included**.
    #     Agreement up to sign would let ribbon's two edges swap sides without word from suite.
    var seed = 1.0
    proc pseudo(): float =
      ## Step seeded scatter, and report its next value, between -20.5 and 20.5.
      # Deterministic scatter, so failure names same triple on every run.
      seed = (seed * 97.31 + 33.77) mod 41.0
      seed - 20.5
    for trial in 0..<200:
      let
        tail = Position(x: pseudo(), y: pseudo(), z: pseudo())
        head = Position(x: pseudo(), y: pseudo(), z: pseudo())
        eye = Position(x: pseudo(), y: pseudo(), z: pseudo())
        computed = directionAcross(tail, head, eye)
        # **Algebra is reference now, not implementation**.
        #   Shipped form is cross product, because ribbon's width is picture's business.
        #     It is not geometry's.
        #   What it is held against is join it replaced.
        #     That join is one plane through segment and eye, read for its normal.
        #   Sign included: two agree exactly.
        #     Else picture has quietly started flanking lines wrong way.
        algebraic = directionNormal(tail.toMultivector ∧ head.toMultivector ∧ eye.toMultivector)
      check algebraic.isSome == computed.isSome
      if algebraic.isSome:
        check computed.get =~ algebraic.get
    # Check two refusals: segment of no length, and eye on segment's own line.
    #   Neither has side to step off toward.
    let (a, b) = (Position(x: 1, y: 2, z: 3), Position(x: 2, y: 4, z: 6))
    check directionAcross(a, a, b).isNone
    check directionAcross(a, b, Position(x: 3, y: 6, z: 9)).isNone


  test "a segment steps off as the join does at every scale, and refuses at tolerance of one unit":
    # Untested below unit scale (repository issue 970).
    #   Cross is judged at scale one, as tests of `expandRibbon` are.
    #   Segment whose cross is no more than tolerance refuses.
    #     Scale-free join still names direction there.
    func scaled(at: Position, factor: float): Position =
      ## Move place `factor` times as far from origin.
      Position(x: factor * at.x, y: factor * at.y, z: factor * at.z)
    var (stepped, refused) = (0, 0)
    for factor in [1.0e-6, 1.0e-4, 1.0e-2, 1.0, 1.0e3, 1.0e6]:
      for i in 0..<SAMPLES:
        let
          tail = PLACES[i].scaled(factor)
          head = PLACES[(i + 7) mod SAMPLES].scaled(factor)
          eye = PLACES[(i + 13) mod SAMPLES].scaled(factor)
          computed = directionAcross(tail, head, eye)
          algebraic = directionNormal(tail.toMultivector ∧ head.toMultivector ∧ eye.toMultivector)
        if norm(cross(head - tail, eye - tail)) > TOLERANCE_ABS:
          inc stepped
          check computed.isSome and algebraic.isSome
          if computed.isSome and algebraic.isSome: check computed.get =~ algebraic.get
        else:
          inc refused
          check computed.isNone
    check stepped > 0 and refused > 0


  test "the anchor of a placement is the anchor of its multivector, override included":
    # Untested against its twin (repository issue 970):
    #   Frame's form of `anchorFor` reads placement.
    #   Form that reads multivector is its reference, for every kind.
    # View origin moved to eye, as each frame moves it, so both forms read about it.
    var camera = cameraAround(Position(x: 0.5, y: -0.3, z: 0.2), 14.0, Direction(x: 3, y: 2, z: 1))
    let
      (eye, frame) = camera.moveOriginView
      scale = camera.drawExtentFor(eye, frame, 600, 0.0)
    check norm(camera.originView - ORIGIN) > 1.0
    var (answered, refused) = (0, 0)
    for i in 0..<SAMPLES:
      for m in [POINTS[i], LINES[i], PLANES[i], ⊖LINES[i], ⊖PLANES[i], Multivector(),
          1.0 + POINTS[i]]:
        for override in [none(Position), some(PLACES[(i + 3) mod SAMPLES])]:
          let
            reference = anchorFor(m, override, scale)
            placed = anchorFor(toPlacement(m, override), scale)
          check placed.isSome == reference.isSome
          if reference.isSome and placed.isSome:
            inc answered
            check placed.get =~ reference.get
          else: inc refused
    check answered > 0 and refused > 0


  test "grid cells are one fixed size, at every reach the camera asks for":
    # Size this replaced doubled with reach.
    #   So reader who dollied out found ground silently re-scaled under them.
    #   No distance read off it was comparable with last.
    #   Checked by counting what is actually laid, at two reaches four doublings apart.
    #     Count is held against what fixed cell says should be there.
    check SIZE_CELL_GRID =~ 10.0
    for (extent, height) in [(1000.0, 60.0), (4000.0, 60.0)]:
      # Both reaches are inside what fixed cell covers, which is claim being made:
      #   nothing here is stepped cell `sizeCellGridFor` falls back on far out.
      # Straight down from high above lattice crossing, so every line fog reaches is drawn whole.
      #   Nothing falls behind near plane to be clipped.
      #   Count below is then exact arithmetic rather than reading of what happened to survive.
      let
        scale_above = scaleFurnitureAt(Position(x: 0, y: 0, z: height), extent)
        fog = fogFurnitureFor(extent)
        radius = sqrt(fog.radius_gone * fog.radius_gone - height * height)
        # Lines each way from eye, in each of two families.
        #   One through origin that coincides with world axis is skipped.
        lines = 4 * int(floor(radius / SIZE_CELL_GRID))
      MESHES_SCENE.clearMeshes
      MESHES_SCENE.addLattice(SCRATCH, extent, scale_above, groundPlane())
      # One record per lattice line, since fog fade moved to fragment shader.
      check MESHES_SCENE.ribbons.count == lines
      for i in 0..<MESHES_SCENE.ribbons.count:
        let corners = expandRibbon(MESHES_SCENE.ribbons.records[i], scale_above.toScale)
        if not isRibbonDrawn(corners): continue
        for vertex in corners:
          let
            at = vertex.toPosition
            off_x = abs(at.x - SIZE_CELL_GRID * round(at.x / SIZE_CELL_GRID))
            off_y = abs(at.y - SIZE_CELL_GRID * round(at.y / SIZE_CELL_GRID))
          check min(off_x, off_y) <= 1.0


  test "the fog fade is the shader's, held here to the reference it is a copy of":
    # **Successor to fade-piece budget's regression case**.
    #   Each grid line used to be cut into fade pieces under segment budget.
    #   That budget's cost sawtoothed with camera distance.
    #     Measured at 154 segments/7.3 ms at orbit distance 19.
    #     That was against 2,084/126.5 ms at 300 before budget.
    #     And ~920 per-boundary sums per moving frame under it.
    #   Line is one record now and `alphaGridFade` runs per fragment.
    #   So what is held is reference's own shape -- very curve ribbon's fragment shader copies:
    #     Full inside fade start, gone at reach, monotone between.
    let fog = fogFurnitureFor(scale_fog.extentFurniture)
    check isNear(alphaGridFade(0.0, fog.radius_full, fog.radius_gone), 1.0)
    check isNear(alphaGridFade(fog.radius_full, fog.radius_full, fog.radius_gone), 1.0)
    check isNear(alphaGridFade(fog.radius_gone, fog.radius_full, fog.radius_gone), 0.0)
    check isNear(alphaGridFade(2.0 * fog.radius_gone, fog.radius_full, fog.radius_gone), 0.0)
    var previous = 1.0
    for step in 0..100:
      let at = fog.radius_full +
          (fog.radius_gone - fog.radius_full) * float(step) / 100.0
      let fade = alphaGridFade(at, fog.radius_full, fog.radius_gone)
      check fade <= previous + TOLERANCE_SINGLE
      previous = fade


  test "the grid stays inside its line bound however far the camera pulls back":
    # Hold on what is actually laid rather than on rule alone.
    #   Line is one record, so grid's whole spend is its line count.
    #     `CELLS_GRID_HALF_MAX` bounds that count per family through stepped cell.
    for (extent, height) in [
      (1.0e3, 6.0e1), (4.0e3, 6.0e1), (1.0e4, 5.0e2), (1.0e6, 5.0e4), (1.0e9, 5.0e7),
    ]:
      let scale_afar = scaleFurnitureAt(Position(x: 0, y: 0, z: height), extent)
      MESHES_SCENE.clearMeshes
      MESHES_SCENE.addLattice(SCRATCH, extent, scale_afar, groundPlane())
      check MESHES_SCENE.ribbons.count <= 2 * LINES_GRID_MAX
      check MESHES_SCENE.ribbons.count > 0


  test "a camera dollied far out still has lattice under it, at a coarser cell":
    # Fault: fog's reach was capped at `CELLS_GRID_HALF_MAX` cells.
    #   So past 1,200 units ground stopped reaching what camera was looking at.
    #   Past twice that there was nothing drawn at all -- black void, axes included.
    #   Bound now steps *cell*, which lays same count of lines across reach camera actually has.
    check fogFurnitureFor(1.0e9).radius_gone =~ FRACTION_GRID_FADE_END * 1.0e9
    check fogFurnitureFor(1.0e9).radius_full < fogFurnitureFor(1.0e9).radius_gone

    # Cell holds at its fixed size right up to reach it can cover, and steps only past it.
    #   Reader working at any ordinary distance never meets step.
    let radius_fixed = float(CELLS_GRID_HALF_MAX) * SIZE_CELL_GRID
    check sizeCellGridFor(0.0) =~ SIZE_CELL_GRID
    check sizeCellGridFor(radius_fixed) =~ SIZE_CELL_GRID
    check sizeCellGridFor(1.5 * radius_fixed) =~ 10.0 * SIZE_CELL_GRID
    check sizeCellGridFor(15.0 * radius_fixed) =~ 100.0 * SIZE_CELL_GRID
    # By decades, so every line of coarser lattice is line of finer one.
    #   Step thus coarsens what is drawn without moving anything reader was measuring against.
    for radius in [2.0e3, 5.0e4, 3.0e6, 1.0e9]:
      let decades = log10(sizeCellGridFor(radius) / SIZE_CELL_GRID)
      check decades =~ round(decades)
      # And never more lines than bound, however far out camera has gone.
      check radius / sizeCellGridFor(radius) <= float(CELLS_GRID_HALF_MAX)

    # Ground is still drawn where it used to be gone entirely, and still within budget.
    for (extent, height) in [(1.0e4, 5.0e2), (1.0e6, 5.0e4), (1.0e9, 5.0e7)]:
      let scale_afar = scaleFurnitureAt(Position(x: 0, y: 0, z: height), extent)
      MESHES_SCENE.clearMeshes
      MESHES_SCENE.addLattice(SCRATCH, extent, scale_afar, groundPlane())
      check MESHES_SCENE.ribbons.count > 0
      check MESHES_SCENE.ribbons.count <= RIBBONS_MAX
      # Laid on world multiples of cell this reach asked for.
      #   So lattice is still world's rather than one dragged along under camera.
      let
        fog = fogFurnitureFor(extent)
        size_cell = sizeCellGridFor(sqrt(fog.radius_gone * fog.radius_gone - height * height))
      for i in 0..<MESHES_SCENE.ribbons.count:
        let corners = expandRibbon(MESHES_SCENE.ribbons.records[i], scale_afar.toScale)
        if not isRibbonDrawn(corners): continue
        for vertex in corners:
          let
            at = vertex.toPosition
            off_x = abs(at.x - size_cell * round(at.x / size_cell))
            off_y = abs(at.y - size_cell * round(at.y / size_cell))
          # Within fiftieth of cell rather than exactly on it: line is drawn as ribbon.
          #   So its vertices stand half its own screen width either side of lattice line.
          #   That width in world units grows with distance it is drawn at.
          #   Measured at 0.005 of cell across all three reaches.
          check min(off_x, off_y) <= 0.02 * size_cell


  test "a picked plane is ruled on itself, in its own frame, and nothing else is":
    # World rules no ground: lattice lies on plane picked.
    #   So tilted plane's lines lie in it, stepped by cell from its anchor along its own two axes.
    let
      normal = normalize(Direction(x: 1.0, y: 2.0, z: 2.0)).get
      through = Position(x: 2.0, y: -1.0, z: 3.0)
      plane = planeThrough(through.toMultivector, normal.toMultivector)
      scale_near = scaleFurnitureAt(through + 3.0 * normal, 300.0)
    MESHES_SCENE.clearMeshes
    MESHES_SCENE.addLattice(SCRATCH, scale_near.extentFurniture, scale_near, plane)
    check MESHES_SCENE.ribbons.count > 0
    let
      anchor = positionAnchor(plane).get
      axes = frame(plane).get
      fog = fogFurnitureFor(scale_near.extentFurniture)
      height = abs(depthAgainst(plane, scale_near.eye.toMultivector))
      size_cell = sizeCellGridFor(sqrt(fog.radius_gone * fog.radius_gone - height * height))
    for i in 0..<MESHES_SCENE.ribbons.count:
      let record = MESHES_SCENE.ribbons.records[i]
      for at in [
        Position(x: record.tail_x, y: record.tail_y, z: record.tail_z),
        Position(x: record.head_x, y: record.head_y, z: record.head_z),
      ]:
        check abs(depthAgainst(plane, at.toMultivector)) < 1.0e-3
        # One of two plane coordinates sits on multiple of cell: line's own step.
        let
          first = dot(at - anchor, axes.axis_first) / size_cell
          second = dot(at - anchor, axes.axis_second) / size_cell
        check min(abs(first - round(first)), abs(second - round(second))) < 1.0e-3
    # Plane in horizon has no finite point to rule about.
    MESHES_SCENE.clearMeshes
    MESHES_SCENE.addLattice(SCRATCH, scale_near.extentFurniture, scale_near, 1.0.e321)
    check MESHES_SCENE.ribbons.count == 0
    # Picked visible plane alone is ruled: point, and plane hidden, draw no lattice.
    var
      scene = initScene()
      picked: Selection
    picked.toggle scene.addObject(through.toMultivector, "p", Ink.Rose)
    picked.toggle scene.addObject(plane, "shown", Ink.Rose)
    let hidden = scene.addObject(groundPlane(), "hidden", Ink.Rose)
    scene.setVisible(hidden, false)
    picked.toggle(hidden)
    MESHES_SCENE.clearMeshes
    MESHES_SCENE.addLatticesPicked(SCRATCH, scale_near, scene, picked)
    let count_picked = MESHES_SCENE.ribbons.count
    MESHES_SCENE.clearMeshes
    MESHES_SCENE.addLattice(SCRATCH, scale_near.extentFurniture, scale_near, plane)
    check count_picked == MESHES_SCENE.ribbons.count


  test "however many planes are picked, their lattices and the axes fit one frame":
    # Fault: 102 planes picked, seen from 150 units, laid more lines than frame holds, and ended
    #   program (repository issue 2042). `select all` over search picks as many.
    # Reference lays each lattice alone, and sums last `LATTICES_MAX` of them.
    # Reduced-capacity build holds too few planes to overflow, and skips whole.
    if OBJECTS_MAX <= LATTICES_MAX:
      skip()
    else:
      var
        scene = initScene()
        picked: Selection
        planes: seq[Multivector]
      for i in 0..<3 * LATTICES_MAX:
        let angle = 0.7 * float(i)
        planes.add(
          Position(x: 6.0 * cos(angle), y: 6.0 * sin(angle), z: 0.01 * float(i)).toMultivector ∧
            Position(x: 6.0 * cos(angle + 0.4), y: 1.0, z: 2.0).toMultivector ∧
            Position(x: 1.0, y: 6.0 * sin(angle + 0.9), z: -1.0).toMultivector
        )
        picked.toggle scene.addObject(planes[^1], "p", Ink.Rose)
      for distance in [19.0, 120.0, 149.0, 151.0, 300.0, 315.0, 1.0e5]:
        checkpoint &"distance {distance}"
        let
          side = distance / sqrt(3.0)
          scale_at = scaleFurnitureAt(
            Position(x: side, y: side, z: side), FACTOR_CLIP_FAR * distance
          )
        MESHES_SCENE.clearMeshes
        MESHES_SCENE.addLatticesPicked(SCRATCH, scale_at, scene, picked)
        let count_lines = MESHES_SCENE.ribbons.count
        MESHES_SCENE.addAxes(SCRATCH, scale_at.extentFurniture, scale_at)
        check MESHES_SCENE.ribbons.count <= RIBBONS_MAX
        var count_alone = 0
        for plane in planes[^LATTICES_MAX..^1]:
          MESHES_SCENE.clearMeshes
          MESHES_SCENE.addLattice(SCRATCH, scale_at.extentFurniture, scale_at, plane)
          count_alone += MESHES_SCENE.ribbons.count
        check count_lines == count_alone
        check count_lines > 0


  test "a plane is ruled alike however far along it the eye stands":
    # Fault: page numbers lines in 32 bits, so eye 3e10 units along picked plane stopped it.
    # View origin moves whole number of cells and eye stays by it, so same lines are in reach.
    #   Two of them lie on world's axes at first, and are left to those.
    let scale_near = scaleFurnitureAt(Position(x: 3, y: 4, z: 6), FACTOR_CLIP_FAR * 19.0)
    check sizeCellGridFor(radiusFogGoneFor(scale_near.extentFurniture)) == SIZE_CELL_GRID
    MESHES_SCENE.clearMeshes
    MESHES_SCENE.addLattice(SCRATCH, scale_near.extentFurniture, scale_near, groundPlane())
    let count_near = MESHES_SCENE.ribbons.count
    check count_near > 0
    for cells in [1.0e3, 1.0e6, 1.0e9, 1.0e12]:
      checkpoint &"cells {cells}"
      var scale_far = scale_near
      scale_far.scale.origin = Position(x: cells * SIZE_CELL_GRID, y: -cells * SIZE_CELL_GRID)
      MESHES_SCENE.clearMeshes
      MESHES_SCENE.addLattice(SCRATCH, scale_far.extentFurniture, scale_far, groundPlane())
      check MESHES_SCENE.ribbons.count == count_near + 2


  test "the axes fog too: the one the camera stands by is drawn, the far ones are not":
    # Fog applies to axes as well.
    #   So all furniture ends at one horizon rather than grid stopping while axes run on.
    #   Eye thousand units out along x stands beside that axis and has flown clear of other two.
    #   Both halves matter, since axis rule that draws nothing at all passes second alone.
    let
      scale_afar = scaleFurnitureAt(Position(x: 1000, y: 0, z: 6), 300.0)
      fog = fogFurnitureFor(scale_afar.extentFurniture)
    check norm(scale_afar.eye - ORIGIN) > fog.radius_gone
    MESHES_SCENE.clearMeshes
    MESHES_SCENE.addAxes(SCRATCH, scale_afar.extentFurniture, scale_afar)
    check 6 * MESHES_SCENE.ribbons.count > 0
    for i in 0..<MESHES_SCENE.ribbons.count:
      let corners = expandRibbon(MESHES_SCENE.ribbons.records[i], scale_afar.toScale)
      if not isRibbonDrawn(corners): continue
      for vertex in corners:
        let at = vertex.toPosition
        # Everything drawn lies on x axis: y and z axes are outside fog.
        #   Stretch of x axis that is drawn is stretch inside it.
        check abs(at.y) <= 1.0 and abs(at.z) <= 1.0
        check norm(at - scale_afar.eye) <= fog.radius_gone + 1.0


  test "radiusHorizonFor scales with the camera's own far clip distance":
    check radiusHorizonFor(400.0) =~ 400.0 * FRACTION_HORIZON


  test "extentFurnitureFor scales with the camera's own far clip distance":
    check extentFurnitureFor(400.0) =~ 400.0 * FRACTION_FURNITURE


  test "muted colour blends toward its own luminance and cuts opacity by its fixed fraction":
    for ink in Ink:
      let
        base = ink.colour
        luminance = 0.299'f32 * base.red + 0.587'f32 * base.green + 0.114'f32 * base.blue
        dimmed = muted(base)
      check isNear(dimmed.red, base.red + (luminance - base.red) * MUTE_DESATURATION)
      check isNear(dimmed.green, base.green + (luminance - base.green) * MUTE_DESATURATION)
      check isNear(dimmed.blue, base.blue + (luminance - base.blue) * MUTE_DESATURATION)
      check isNear(dimmed.alpha, base.alpha * FRACTION_DIMMED_ALPHA)


  test "two crossing plane veils swapped differ by the record's bound, whatever lies behind":
    const most_swapped = 5.1  # Bound channel change, in codes of 255, as record states it.

    # Gather every colour plane fill wears: categorical ink, muted or not, and muted preview ink.
    #   `fade` replaces alpha, so muted fill keeps `ALPHA_VEIL`; only its colour dulls.
    var fills = @[(ink: Ink.Guide, colour: muted(Ink.Guide.colour))]  # `INK_PREVIEW`, muted.
    for index in 0..<COUNT_INK_CATEGORICAL:
      let ink = inkCategorical(index)
      fills.add (ink: ink, colour: ink.colour)
      fills.add (ink: ink, colour: muted(ink.colour))
    var behinds = @[Ink.Backdrop.colour.channels, [0.0, 0.0, 0.0], [1.0, 1.0, 1.0]]
    for fill in fills: behinds.add fill.colour.channels

    # Hold law: `a` then `b`, less `b` then `a`, is α_a·α_b·(c_b − c_a), so backdrop cancels.
    #   Partial alphas are appear animation's, which scales `ALPHA_VEIL` by progress.
    var (move_most, inks_most, channel_most) = (0.0, {Ink.Backdrop}, -1)
    for index_a in 0..<fills.len:
      for index_b in index_a + 1 ..< fills.len:
        let (a, b) = (fills[index_a], fills[index_b])
        for progress_a in [0.5, 1.0]:
          for progress_b in [0.5, 1.0]:
            let
              alpha_a = float(ALPHA_VEIL) * progress_a
              alpha_b = float(ALPHA_VEIL) * progress_b
            for behind in behinds:
              let
                first_a = behind.veiled(a.colour, alpha_a).veiled(b.colour, alpha_b)
                first_b = behind.veiled(b.colour, alpha_b).veiled(a.colour, alpha_a)
              for channel in 0..2:
                let move = alpha_a * alpha_b *
                    (b.colour.channels[channel] - a.colour.channels[channel])
                check first_a[channel] - first_b[channel] =~ move
                if abs(move) <= move_most: continue
                (move_most, inks_most, channel_most) = (abs(move), {a.ink, b.ink}, channel)

    # Hold record's figure as largest move, and where it sits: blue of `Olive` and `Cobalt`.
    check abs(move_most * 255.0 - most_swapped) <= ROUNDING_FIGURE
    check inks_most == {Ink.Olive, Ink.Cobalt}
    check channel_most == 2


  test "the categorical run is contiguous, so a picker can walk it as one block":
    # Colour picker offers `COUNT_INK_CATEGORICAL` entries from `INK_CATEGORICAL_FIRST` on.
    #   That is only correct while every categorical ink follows every structural one, with no gaps.
    check COUNT_INK_CATEGORICAL == 5
    check inkCategorical(0) == INK_CATEGORICAL_FIRST
    check inkCategorical(COUNT_INK_CATEGORICAL - 1) == Ink.high
    for index in 0..<COUNT_INK_CATEGORICAL:
      check categoricalIndex(inkCategorical(index)) == index


  test "a colour picker offers every categorical ink and no structural one":
    var offered: seq[string]
    for index in 0..<COUNT_INK_CATEGORICAL: offered.add($inkCategorical(index))
    check offered == @["Rose", "Copper", "Olive", "Jade", "Cobalt"]
    # `Invalid` is structural precisely so it can never be offered.
    #   Status colour caller could also pick for ordinary object would say nothing.
    for structural in [Ink.Backdrop, Ink.AxisX, Ink.AxisY, Ink.AxisZ, Ink.Grid,
                       Ink.Guide, Ink.Outline, Ink.Invalid]:
      check categoricalIndex(structural) < 0
    check $Ink.Invalid notin offered


  test "inkCycled stays inside the run a picker offers, and wraps within it":
    # Nothing may cycle to colour user could not have chosen themselves.
    for index in 0 ..< 3 * COUNT_INK_CATEGORICAL:
      check categoricalIndex(inkCycled(index)) >= 0
      check categoricalIndex(inkCycled(index)) < COUNT_INK_CATEGORICAL
    check inkCycled(0) == INK_CATEGORICAL_FIRST
    check inkCycled(COUNT_INK_CATEGORICAL) == inkCycled(0)


  test "the measure of difference gives each figure the record took from the prototype":
    # Prove floors below read model record read; other model reads other figures.
    for (a, b, reading, figure) in FIGURES_RECORDED:
      let bound = ROUNDING_FIGURE + spreadRounding(a, b, reading)
      check abs(difference(a, b, reading) - figure) <= bound  # Colour palette.


  test "the five hues stay apart to typical vision, in difference and in hue":
    for index_a in 0..<COUNT_INK_CATEGORICAL:
      for index_b in index_a + 1 ..< COUNT_INK_CATEGORICAL:
        let (a, b) = (inkCategorical(index_a).colour, inkCategorical(index_b).colour)
        check difference(a, b, Reading.Typical) >= DIFFERENCE_HUES_LEAST  # Floor 1.
        check gapHue(a, b) >= GAP_HUE_LEAST  # Floor 1.


  test "the five hues stay apart under each deficiency, past one declared exception":
    for index_a in 0..<COUNT_INK_CATEGORICAL:
      for index_b in index_a + 1 ..< COUNT_INK_CATEGORICAL:
        let
          (ink_a, ink_b) = (inkCategorical(index_a), inkCategorical(index_b))
          (a, b) = (ink_a.colour, ink_b.colour)
        check difference(a, b, Reading.RedGreen) >= DIFFERENCE_HUES_DEFICIENT_LEAST  # Floor 1.
        # Carry `Jade` against `Cobalt` under tritanopia, as record declares, and no lower.
        if {ink_a, ink_b} == {Ink.Jade, Ink.Cobalt}:
          check difference(a, b, Reading.Tritanopia) >= DIFFERENCE_EXCEPTION_LEAST  # Exception.
          continue
        check difference(a, b, Reading.Tritanopia) >= DIFFERENCE_HUES_DEFICIENT_LEAST  # Floor 1.


  test "each hue clears each axis in hue, and in difference under every reading":
    # Hold case found on `main` at `80298839`: `Cobalt` stood 17.0 degrees of hue from `AxisZ`.
    check gapHue(Ink.Cobalt.colour, Ink.AxisZ.colour) >= GAP_HUE_LEAST  # Floor 2.
    for index in 0..<COUNT_INK_CATEGORICAL:
      for axis in [Ink.AxisX, Ink.AxisY, Ink.AxisZ]:
        let (hue_object, hue_axis) = (inkCategorical(index).colour, axis.colour)
        check gapHue(hue_object, hue_axis) >= GAP_HUE_LEAST  # Floor 2.
        for reading in Reading:
          check difference(hue_object, hue_axis, reading) >= DIFFERENCE_AXES_LEAST  # Floor 2.


  test "each hue clears the reserved magenta under red-green deficiency":
    for index in 0..<COUNT_INK_CATEGORICAL:
      let hue_object = inkCategorical(index).colour
      check difference(hue_object, Ink.Invalid.colour, Reading.RedGreen) >=
          DIFFERENCE_INVALID_LEAST  # Floor 3.


  test "every ink of furniture clears the backdrop to typical vision":
    for furniture in Ink.AxisX..Ink.Outline:
      check difference(furniture.colour, Ink.Backdrop.colour, Reading.Typical) >=
          DIFFERENCE_BACKDROP_LEAST  # Floor 4.
