## Run `Outline` suite: one module of shared suite, which `../suites.nim` imports in order.

{.experimental: "strictFuncs".}

import ./fixtures
# Opened with `{.all.}`, so suite checks private helper directly.
#   `directionAcross` is whole of why line's rails converge.
#     It is worth asserting on its own terms rather than only through outlines it ends up shaping.
import ../../src/pga_visualiser/outline {.all.}



suite "Outline":
  const
    (width_mark, height_mark) = (800, 600)
    step_glide = 0.005
      #  Step bearing between samples of glide law: 1257 in each orbit.
      #    Coarse enough to run in seconds on JS.
      #    Fine enough that line's push turns through third of what its law allows in one step.
      #    Fine enough too that plane's sampled top still hops.

  func outToward(bearing, rise: float): Direction =
    ## Name direction from origin out to eye: `bearing` round world up, `rise` over unit run.
    Direction(x: cos(bearing), y: sin(bearing), z: rise)

  proc setUpAt(out_to: Direction, distance: float): (Camera, Matrix4, DrawExtent) =
    ## Build camera looking at origin from one placement, with transform and extent frame carries.
    ##   Orientation is parameter because outline's own worst case can lie along it:
    ##     Line's rails flared threefold at one bearing while reading true at another.
    ##     Round that shipped that swept distance alone.
    let
      placement = cameraAround(ORIGIN, distance, out_to)
      scale = placement.drawExtentFor(height_mark, 0.0)
    (placement, placement.initMatrixViewProjection(width_mark / height_mark), scale)

  proc setUp(distance = 19.0): (Camera, Matrix4, DrawExtent) =
    ## Hold placement most of these cases read, at one orientation they were written against.
    setUpAt(outToward(0.9, 0.42), distance)

  proc shapedOutlineFor(
    geometry: Multivector;
    anchor: Option[Position];
    scale: DrawExtent;
    placement: Camera;
    view_projection: Matrix4;
    width, height: int;
    progress = 1.0;
    is_touch = false;
    travel = none(float);
    swell = 0.0;
  ): Option[Outline] =
    ## Wrap `outlineFor`'s fill-in-place shape as option, for suite's own reading.
    ##   Cases here read one answer many times over, and clarity outranks copy option
    ##   costs in test.
    var outline: Outline
    if outlineFor(
      geometry,
      anchor,
      RADIUS_OBJECT_DEFAULT,
      scale,
      placement,
      view_projection,
      width,
      height,
      outline,
      progress,
      is_touch,
      travel,
      swell,
    ): some(outline)
    else: none(Outline)

  proc shapeOutline(
    geometry: Multivector,
    anchor = none(Position),
    progress = 1.0,
    travel = none(float),
    distance = 19.0,
  ): Option[Outline] =
    ## Form outline of `geometry` from usual placement at `distance`, for mouse rather than touch.
    let (placement, view_projection, scale) = setUp(distance)
    shapedOutlineFor(
      geometry,
      anchor,
      scale,
      placement,
      view_projection,
      width_mark,
      height_mark,
      progress,
      is_touch = false,
      travel = travel,
    )

  func apartRails(outline: Outline): float =
    ## Measure widest two rails read apart anywhere along them, in screen pixels.
    ##   Perpendicular distance from one rail's own points to infinite line through other's.
    ##     Sampled along both.
    ##   Never distance between two rails' drawn endpoints.
    ##     `fractionLeavingView` cuts at its own fraction per rail.
    ##     So those endpoints are not at same place along line.
    ##     Distance between them then measures nothing.
    # Segments arrive side 0's two halves then side 1's.
    #   Each side's halves share support and run opposite ways.
    #   So either half's own line carries whole rail.
    if outline.count_segment < 4: return 0.0
    for (own, other) in [(0, 2), (1, 3), (2, 0), (3, 1)]:
      for step in 0..2:
        let along = outline.segments[own][0].towards(outline.segments[own][1], float(step) / 2.0)
        result = max(
          result,
          awayFromScreen(along, outline.segments[other][0], outline.segments[other][1]),
        )

  proc reachRails(outline: Outline): float =
    ## Add up screen length of every rail piece, which is what filling hold grows.
    for i in 0..<outline.count_segment:
      let piece = outline.segments[i]
      result += hypot(piece[1].x - piece[0].x, piece[1].y - piece[0].y)

  proc radiusLoop(outline: Outline): float =
    ## Measure greatest screen distance between two of loop's own points.
    ##   Stands in for its radius without needing centre it was built around.
    for i in 0..<outline.count_point:
      for j in i + 1 ..< outline.count_point:
        result = max(
          result,
          hypot(
            outline.points[j].x - outline.points[i].x, outline.points[j].y - outline.points[i].y
          ),
        )

  func isSameBits(p, q: ScreenPosition): bool =
    ## Compare two screen positions exactly.
    p.x == q.x and p.y == q.y and p.depth == q.depth

  func isSameReading(a, b: Outline): bool =
    ## Compare everything reader of outline reads, bit for bit, each array to its count.
    if a.kind != b.kind or a.lap != b.lap or a.lap_behind != b.lap_behind: return false
    if a.count_run_pulse != b.count_run_pulse or a.counts_pulse != b.counts_pulse: return false
    for run in 0..<RUNS_OUTLINE_PULSE:
      if not isSameBits(a.anchors_pulse[run], b.anchors_pulse[run]): return false
    for run in 0..<a.count_run_pulse:
      for i in 0..<a.counts_pulse[run]:
        if not isSameBits(a.pulses[run][i], b.pulses[run][i]): return false
    if a.has_label != b.has_label or not isSameBits(a.label_at, b.label_at): return false
    if a.is_label_beside != b.is_label_beside or a.label_away_x != b.label_away_x or
        a.label_away_y != b.label_away_y:
      return false
    case a.kind
    of OutlineKind.Ring:
      isSameBits(a.centre, b.centre) and a.radius == b.radius and a.fraction == b.fraction
    of OutlineKind.Rails:
      if a.count_segment != b.count_segment: return false
      for i in 0..<a.count_segment:
        for end_rail in 0..1:
          if not isSameBits(a.segments[i][end_rail], b.segments[i][end_rail]): return false
      true
    of OutlineKind.Loop:
      if a.count_point != b.count_point or a.is_closed != b.is_closed: return false
      for i in 0..<a.count_point:
        if not isSameBits(a.points[i], b.points[i]): return false
      true
    of OutlineKind.Bands:
      if a.counts_band != b.counts_band or a.are_closed_band != b.are_closed_band: return false
      for side in 0..1:
        for i in 0..<a.counts_band[side]:
          if not isSameBits(a.points_band[side][i], b.points_band[side][i]): return false
      true
    of OutlineKind.Frame:
      if a.count_frame != b.count_frame: return false
      for i in 0..<a.count_frame:
        if not isSameBits(a.points_frame[i], b.points_frame[i]): return false
      true

  proc positionsOutlineLoop(
    centre: Position, axes: FramePlane, radius: float
  ): array[SEGMENTS_OUTLINE_LOOP, Position] =
    ## Trace plane's outline circle in world space, in order around it, as `outlineLoop` steps it.
    ##   Every point is `centre` plus combination of two axes spanning plane.
    ##     So whole circle lies *on* plane by construction.
    ##   Reference whole ring: suite holds it to algebra's sums, and outline's points to it.
    let
      arm_first = radius * axes.axis_first
      arm_second = radius * axes.axis_second
    for i in 0..<SEGMENTS_OUTLINE_LOOP:
      onCircleAtInto(
        centre,
        arm_first,
        arm_second,
        UNIT_RING_LOOP[i].cos_angle,
        UNIT_RING_LOOP[i].sin_angle,
        result[i],
      )

  proc topmostOnCircle(
    centre: Position; arm_first, arm_second: Direction; view_projection: Matrix4; width, height: int
  ): Option[ScreenPosition] =
    ## Solve highest screen point of world circle; none where `topmostOnCircleInto` writes none.
    var top: ScreenPosition
    if not topmostOnCircleInto(centre, arm_first, arm_second, view_projection, width, height, top):
      return none(ScreenPosition)
    some(top)

  let
    point_a = Position(x: 1.0, y: 0.0, z: 2.0).toMultivector
    point_b = Position(x: 4.0, y: 1.0, z: 2.0).toMultivector
    point_c = Position(x: 2.0, y: 5.0, z: 3.5).toMultivector
    line = point_a ∧ point_b
    plane = point_a ∧ point_b ∧ point_c
    line_horizon = attitude(plane)
      #  Take plane's own attitude: pencil of directions it spans, lying in horizon.
    plane_horizon = attitude(
      Position(x: 0.0, y: 0.0, z: 0.0).toMultivector ∧ plane,
    )  #  Take whole sky, built way `storyboard`'s own step 11 builds it.
      #    Taken as attitude of grade-4 volume, which needs point genuinely *off* plane, or
      #      wedge vanishes and there is no volume to take attitude of.


  test "each shape asks for the path that echoes it":
    check shapeOutline(point_a).get.kind == OutlineKind.Ring
    check shapeOutline(line).get.kind == OutlineKind.Rails
    check shapeOutline(plane).get.kind == OutlineKind.Loop


  test "a point's ring clears the drawn point by the shared gap":
    # Ring hugs disc as drawn:
    #   Point's world radius in pixels at its depth, or least on-screen radius where that is larger.
    #   Then shared gap.
    let (placement, view_projection, scale) = setUp(19.0)
    discard placement
    discard view_projection
    let
      outline = shapeOutline(point_a).get
      anchor = anchorFor(point_a, scale).get
    check outline.radius =~
        radiusPixelsAt(RADIUS_OBJECT_DEFAULT, anchor, scale.scale) + GAP_OUTLINE
    check outline.radius > 0.5 * float(DIAMETER_POINT_LEAST) + GAP_OUTLINE
    # Far point falls to least radius; huge one grows with its own.
    let (stance_far, view_projection_far, scale_far) = setUp(1900.0)
    var ring_far: Outline
    check outlineFor(
      point_a,
      none(Position),
      RADIUS_OBJECT_DEFAULT,
      scale_far,
      stance_far,
      view_projection_far,
      width_mark,
      height_mark,
      ring_far,
    )
    check ring_far.radius =~ 0.5 * float(DIAMETER_POINT_LEAST) + GAP_OUTLINE
    var ring_huge: Outline
    check outlineFor(
      point_a,
      none(Position),
      100.0 * RADIUS_OBJECT_DEFAULT,
      scale,
      placement,
      view_projection,
      width_mark,
      height_mark,
      ring_huge,
    )
    check ring_huge.radius > 10.0 * outline.radius


  const tolerance_pixel_tilt = 0.25
    #  Measure what `directionAcross`'s own tilt out of projection plane is worth, in pixels.


  test "a line's rails hold their own gap, at every orientation":
    # Case previous two rounds needed and did not have.
    #   World offset hands *rate* of convergence to perspective.
    #   Along half of line whose far point lies behind eye, that is not convergence but flare.
    #     It was measured at 45.6 px against stated 14.5.
    #   Ceiling that was tried against it capped gap at support only.
    #   Table that justified it swept camera *distance* at one orientation.
    #     That is one axis flare does not lie along.
    #   So this sweeps orientation.
    #     It asserts bound everywhere along rails rather than at one point on them.
    #   `OFFSET_OUTLINE_RAIL` is now ceiling on what reader ever sees rather than gap at support.
    #     So this is assertion that constant is defined by rather than one it happens to satisfy.
    for bearing in [0.2, 0.6, 1.6, 2.4, 4.0]:
      for rise in [0.05, 0.42, 1.26]:
        for distance in [8.0, 19.0, 30.0]:
          let (placement, view_projection, scale) =
            setUpAt(outToward(bearing, rise), distance)
          let outline = shapedOutlineFor(
            line,
            none(Position),
            scale,
            placement,
            view_projection,
            width_mark,
            height_mark,
            progress = 1.0,
            is_touch = false,
            travel = none(float),
          )
          if outline.isNone: continue
          # Two-sided, which is whole property: pair reads its stated gap at its widest.
          #   Never more, whatever perspective would have made of fixed world offset.
          #   And never so much less that outline stops saying anything.
          #   Over this sweep widest reading spans 14.2 to 14.5 px against stated 14.5.
          #   Quarter pixel of slack above, not `TOLERANCE_SINGLE`.
          #     Stepping perpendicular to sight ray tilts hair out of plane perspective divides by.
          #     See `outline.directionAcross`.
          let apart = apartRails(outline.get)
          check apart <= 2.0 * OFFSET_OUTLINE_RAIL + tolerance_pixel_tilt
          check apart >= 0.95 * 2.0 * OFFSET_OUTLINE_RAIL


  test "a rail is one straight line, not two halves meeting at an angle":
    # Case that would have caught round that bought flat gap.
    #   That round offset rail's two halves differently.
    #   Measured on that build:
    #     One rail turned 2.66 degrees at its support.
    #     Far end of one half strayed 7.3 px -- whole gap -- from straight continuation of other.
    #   It was invisible at one camera shots were taken from and obvious at another.
    #     So this sweeps orientation too.
    #   Straight is structural rather than lucky:
    #     Rail's two halves run from one offset support to two vanishing points line shares with it.
    #     So they are two parts of one world line.
    for bearing in [0.2, 0.6, 1.6, 2.4, 4.0]:
      for rise in [0.05, 0.42, 1.26]:
        let
          (placement, view_projection, scale) = setUpAt(outToward(bearing, rise), 19.0)
          outline = shapedOutlineFor(
            line,
            none(Position),
            scale,
            placement,
            view_projection,
            width_mark,
            height_mark,
            progress = 1.0,
            is_touch = false,
            travel = none(float),
          )
        if outline.isNone or outline.get.count_segment < 4: continue
        # Segments 0 and 1 are one side's own two halves, sharing support at index 0.
        for side in [0, 2]:
          let (before, after) = (outline.get.segments[side], outline.get.segments[side+1])
          # Far end of one half, against infinite line through other.
          check awayFromScreen(after[1], before[0], before[1]) < TOLERANCE_SINGLE


  test "a line's rails spend their spread rather than their visibility":
    # What world offset costs is that perspective, not reader, chooses how far apart pair ends up.
    #   At one camera it read 45.6 px against stated 14.5.
    #   Offset is now settled until *widest* reading is stated gap.
    #     So what oblique view takes is gap at narrow end -- pair closing on its own line.
    #     It never takes outline itself.
    proc apartAtSupport(out_to: Direction, distance: float): float =
      ## Measure gap of line's rails at its support, seen from `out_to`; zero where cut.
      let
        (placement, view_projection, scale) = setUpAt(out_to, distance)
        outline = shapedOutlineFor(
          line,
          none(Position),
          scale,
          placement,
          view_projection,
          width_mark,
          height_mark,
          progress = 1.0,
          is_touch = false,
          travel = none(float),
        )
      if outline.isNone or outline.get.count_segment < 4: return 0.0
      hypot(
        outline.get.segments[2][0].x - outline.get.segments[0][0].x,
        outline.get.segments[2][0].y - outline.get.segments[0][0].y,
      )
    # Support is where world offset states its gap.
    #   It is exactly what oblique view now gives up.
    #     Gap there is 4.5 px at camera below against 13.1 at squarer one.
    check apartAtSupport(outToward(0.2, 0.05), 12.0) < apartAtSupport(outToward(1.6, 1.26), 19.0)
    check apartAtSupport(outToward(0.2, 0.05), 12.0) < 2.0 * OFFSET_OUTLINE_RAIL
    # And outline is still there to be seen, which sweep above holds everywhere.
    #   It is *widest* reading that is pinned, so pair is that far apart somewhere by construction.
    #   No floor under narrowing is needed.
    #     One tried at four tenths let 437 px splay through at camera this sweep does contain.
    check apartRails(shapeOutline(line, distance = 12.0).get) > OFFSET_OUTLINE_RAIL


  test "a line's rails are drawn in the halves the line itself is drawn in":
    let outline = shapeOutline(line).get
    check outline.count_segment == SEGMENTS_OUTLINE_RAILS


  test "an eye standing on the line has no side to flank it from":
    # Joining line with eye gives no plane to take normal of.
    #   And there is nothing pair of rails either side of it could mean to viewer inside it.
    let
      scale = setUp()[2]
      through_eye = scale.eye.toMultivector ∧
          toMultivector(scale.eye + Direction(x: 1.0, y: 0.0, z: 0.0))
    check shapeOutline(through_eye).isNone


  test "a line far behind the eye keeps its rails in view, apart, and along its own image":
    # As found on published page, 2026-10-25, from Ross 794 (#767).
    #   Star picked from 4.7 million units out holds eye 2.4e-7 off it, so near plane stands
    #       6e-10 ahead.
    #   Rails of `sol ∧ earth`, whose support stood behind eye, ran from their near-plane cut.
    #     That cut projected 1e17 px out.
    #   Browser drew both at 45 degrees against line's 59.
    #   Gap stated at near plane read as no pixels, so pair fell on one line.
    #   Line here runs through origin 2.4 degrees off sight, as that one stands from star.
    let
      star = Position(x: 1072071.0, y: 4533088.5, z: 171618.671875)
      sight = (1.0 / norm(star - ORIGIN)) * (star - ORIGIN)
      aside = normalize(cross(sight, Direction(x: 0.0, y: 0.0, z: 1.0))).get
      along = sight + tan(degToRad(2.4)) * aside
      placement = cameraAround(star, 2.414213562373095e-7, -sight)
      scale = placement.drawExtentFor(height_mark, 0.0)
      view_projection = placement.initMatrixViewProjection(width_mark / height_mark)
      line_far = ORIGIN.toMultivector ∧ (ORIGIN + along).toMultivector
      outline = shapedOutlineFor(
        line_far,
        none(Position),
        scale,
        placement,
        view_projection,
        width_mark,
        height_mark,
      )
    check outline.isSome
    let shown = outline.get
    check shown.count_segment >= 2
    # Every rail point stands in view, where any renderer draws it as computed.
    for i in 0..<shown.count_segment:
      for point in shown.segments[i]:
        check point.x >= -TOLERANCE_SINGLE and point.x <= float(width_mark) + TOLERANCE_SINGLE
        check point.y >= -TOLERANCE_SINGLE and point.y <= float(height_mark) + TOLERANCE_SINGLE
    # Pair reads its stated gap at its widest, as at every other stance.
    #   Measured over two pieces: half of each rail that runs toward eye lies behind it.
    var apart = 0.0
    for (own, other) in [(0, 1), (1, 0)]:
      for point in shown.segments[own]:
        apart = max(
          apart, awayFromScreen(point, shown.segments[other][0], shown.segments[other][1])
        )
    check apart >= 0.95 * 2.0 * OFFSET_OUTLINE_RAIL
    check apart <= 2.0 * OFFSET_OUTLINE_RAIL + tolerance_pixel_tilt
    # Each rail runs along line's own image, which two of its points far ahead give.
    let
      ahead = projectToScreen(
        view_projection, width_mark, height_mark, (ORIGIN + 1.0e8 * along).toView(scale.origin)
      )
      beyond = projectToScreen(
        view_projection, width_mark, height_mark, (ORIGIN + 1.0e11 * along).toView(scale.origin)
      )
      angle_image = arctan2(beyond.y - ahead.y, beyond.x - ahead.x)
    for i in 0..<shown.count_segment:
      let (tail, head) = (shown.segments[i][0], shown.segments[i][1])
      check abs(sin(arctan2(head.y - tail.y, head.x - tail.x) - angle_image)) <
        sin(degToRad(2.0))


  test "a plane's outline circle lies on that plane, at every one of its points":
    let (placement, _, scale) = setUp()
    let
      centre = positionAnchor(plane).get
      radius = radiusOutlineLoop(centre, scale, placement, height_mark)
      ring = positionsOutlineLoop(centre, frame(plane).get, radius)
    # Unitized point wedged with unitized plane leaves its own signed distance from that plane.
    #   That distance lands on antiscalar, so this reads as `how far off surface`.
    for point in ring:
      check abs((unitize(point.toMultivector) ∧ unitize(plane))[Basis.scalarAnti]) =~ 0.0


  test "an outline's ring is stepped in arithmetic, and lands where the algebra says":
    # **Algebra is reference, not implementation** -- rule disc rim and great circle already follow.
    #   Here it applies to outline rings that were overlay's last multivector cost.
    #   Held over real plane frames rather than one contrived pair.
    #     Arms come from `boundary.frame`, and claim should hold wherever it puts them.
    let (_, _, scale_ring) = setUp()
    for plane in PLANES:
      let
        axes = frame(plane)
        anchor = positionAnchor(plane)
      check axes.isSome and anchor.isSome
      let
        centre = anchor.get
        radius = radiusOutlineLoop(centre, scale_ring, setUp()[0], height_mark)
        ring = positionsOutlineLoop(centre, axes.get, radius)
        centre_point = centre.toMultivector
        arm_first_point = wedge(radius, axes.get.axis_first.toMultivector)
        arm_second_point = wedge(radius, axes.get.axis_second.toMultivector)
      check len(ring) == SEGMENTS_OUTLINE_LOOP
      for i in 0..<SEGMENTS_OUTLINE_LOOP:
        let
          angle = (2.0 * PI * float(i)) / float(SEGMENTS_OUTLINE_LOOP)
          assembled = pointFrom(add(
            centre_point,
            add(
              wedge(cos(angle), arm_first_point),
              wedge(sin(angle), arm_second_point),
            ),
          ))
        check ring[i] =~ assembled

    # And ring bands are stepped from is same table's, at their own count:
    #   both rings are `euclid.unitRing`'s, so neither can drift from angles
    #   sums above take.
    for i in 0..<SEGMENTS_OUTLINE_LOOP:
      let angle = (2.0 * PI * float(i)) / float(SEGMENTS_OUTLINE_LOOP)
      check UNIT_RING_LOOP[i].cos_angle =~ cos(angle)
      check UNIT_RING_LOOP[i].sin_angle =~ sin(angle)
    for i in 0..<SEGMENTS_OUTLINE_BANDS:
      let angle = (2.0 * PI * float(i)) / float(SEGMENTS_OUTLINE_BANDS)
      check UNIT_RING_BANDS[i].cos_angle =~ cos(angle)
      check UNIT_RING_BANDS[i].sin_angle =~ sin(angle)


  test "an outline reads a fixed few points out of the algebra, never one for each sample":
    # Fault: plane's circle read each of its 64 samples back out of algebra.
    #   It did so after two wedges and two sums apiece.
    #   Its time was 2.7 times repair's, which load can match (`PROVENANCE.md`, speed bounds).
    #   Count reads same on every machine.
    # Each kind's most is what its shape reads once, whatever its sample count.
    #   Rails read each rail's base and both far ends, in each of two layouts.
    #   Line's label reads two ends more.
    #   Bands read their two centres.
    #   Ring, loop and frame step off fixed tables.
    const lut_reads_most_by_kind: array[OutlineKind, int] = [
      OutlineKind.Ring: 0, OutlineKind.Rails: 14, OutlineKind.Loop: 0, OutlineKind.Bands: 2,
      OutlineKind.Frame: 0,
    ]
    let (placement, view_projection, scale) = setUp()
    var kinds_shaped: set[OutlineKind]
    # Pulse rides path already shaped, so outline reads same with one and without.
    for geometry in [point_a, line, plane, line_horizon, plane_horizon]:
      for travel in [none(float), some(0.3 * LENGTH_OUTLINE_COMET)]:
        var
          outline: Outline
          is_shaped = false
        let count = countPointsRead:
          is_shaped = outlineFor(
            geometry,
            none(Position),
            RADIUS_OBJECT_DEFAULT,
            scale,
            placement,
            view_projection,
            width_mark,
            height_mark,
            outline,
            travel = travel,
          )
        check is_shaped
        kinds_shaped.incl outline.kind
        check count <= lut_reads_most_by_kind[outline.kind]
    check kinds_shaped == {OutlineKind.low..OutlineKind.high}


  test "a plane's outline circle clears the drawn rim by the shared gap":
    let (placement, _, scale) = setUp()
    let
      centre = positionAnchor(plane).get
      radius = radiusOutlineLoop(centre, scale, placement, height_mark)
      per_pixel = worldPerPixelAt(centre, scale)
    check (radius - EXTENT_PLANE_F) / per_pixel =~ GAP_OUTLINE


  test "a plane's outline follows its stored creation anchor, as its disc does":
    let elsewhere = positionAnchor(plane).get + 3.0 * frame(plane).get.axis_first
    let
      centred = shapeOutline(plane).get
      shifted = shapeOutline(plane, some(elsewhere)).get
      moved = hypot(
        shifted.points[0].x - centred.points[0].x,
        shifted.points[0].y - centred.points[0].y,
      )
    check moved > 1.0


  test "a plane's outline emits its circle's points in front of eye, as walk holding each did":
    # Reference places whole ring, projects it, then emits run from first point past cut.
    #   That is walk `outlineLoop` made while it held each point; held equal bit for bit.
    #   Eye stands near enough, and low enough, on some views to cut circle; floor holds they ran.
    const
      seed_views = 1499  #  Set seed of generator eyes are drawn from, local to this test.
      cuts_least = 120  #  Bound below count of views whose circle eye cut: 127 of 192 here.

    proc pointsHeld(
      placed: Placement; scale: DrawExtent; placement: Camera; view_projection: Matrix4
    ): (seq[ScreenPosition], bool) =
      ## Emit plane's outline points as walk holding each did, and whether ring stayed closed.
      let
        anchor = placed.at.toView(scale.origin)
        radius = radiusOutlineLoop(anchor, scale, placement, height_mark)
        ring = positionsOutlineLoop(anchor, placed.axes, radius)
      var
        screens: array[SEGMENTS_OUTLINE_LOOP, ScreenPosition]
        count_in_front = 0
      for i in 0..<SEGMENTS_OUTLINE_LOOP:
        screens[i] = projectToScreen(view_projection, width_mark, height_mark, ring[i])
        if screens[i].isInFront: inc count_in_front
      result[1] = count_in_front == SEGMENTS_OUTLINE_LOOP
      var start = 0
      if not result[1]:
        for i in 0..<SEGMENTS_OUTLINE_LOOP:
          let before = (i + SEGMENTS_OUTLINE_LOOP - 1) mod SEGMENTS_OUTLINE_LOOP
          if screens[i].isInFront and not screens[before].isInFront:
            start = i
            break
      for step in 0..<SEGMENTS_OUTLINE_LOOP:
        let i = (start + step) mod SEGMENTS_OUTLINE_LOOP
        if not screens[i].isInFront: break
        result[0].add screens[i]

    var
      generator = initRand(seed_views)
      count_cut = 0
    for plane in PLANES:
      let placed = placeObject(plane)
      check placed.kind == Case.PlaneOn
      # Eye far, near, and nearly on plane inside its own rim.
      for (distance, lean) in [(19.0, 1.0), (3.0, 0.3), (0.5, 0.05)]:
        let
          out_to = generator.rand(-1.0..1.0) * placed.axes.axis_first +
              generator.rand(-1.0..1.0) * placed.axes.axis_second + lean * placed.axes.normal
          placement = cameraAround(placed.at, distance, out_to)
          view_projection = placement.initMatrixViewProjection(width_mark / height_mark)
          scale = placement.drawExtentFor(height_mark, 0.0)
          (held, is_closed) = pointsHeld(placed, scale, placement, view_projection)
        var outline: Outline
        let is_shaped = outlineFor(
          placed,
          RADIUS_OBJECT_DEFAULT,
          scale,
          placement,
          view_projection,
          width_mark,
          height_mark,
          outline,
        )
        check is_shaped == (held.len > 0)
        if not is_shaped: continue
        if not is_closed: inc count_cut
        check outline.is_closed == is_closed
        check outline.count_point == held.len
        for k in 0..<min(outline.count_point, held.len):
          check outline.points[k].x == held[k].x
          check outline.points[k].y == held[k].y
          check outline.points[k].depth == held[k].depth
    check count_cut >= cuts_least


  test "a horizon line is flanked by bands, wrapping the sky as its own circle does":
    # Plane's own attitude is horizon line -- pencil of directions lying in it.
    let outline = shapeOutline(line_horizon).get
    check outline.kind == OutlineKind.Bands
    # Both bands survive here: this line crosses view.
    #   So each of its two flanking circles has stretch of itself on screen.
    check outline.counts_band[0] > 0
    check outline.counts_band[1] > 0

    # Only what survives near plane *and* edge of window is reported.
    #   So every point handed to overlay is one it can actually stroke.
    #   It is also one reader can actually see.
    #   That is `Loop`'s own rule, twice over and one cut further.
    for side in 0..1:
      for i in 0..<outline.counts_band[side]:
        check outline.points_band[side][i].isInFront
        check outline.points_band[side][i].isWithinView(width_mark, height_mark)

    # And it stops *at* edge rather than sample short of it.
    #   Band's samples are even in angle around sky and hundreds of pixels apart once projected.
    #   So crossing point is placed rather than rounded to last one inside.
    for side in 0..1:
      let (first, last) = (
        outline.points_band[side][0],
        outline.points_band[side][outline.counts_band[side]-1],
      )
      for at in [first, last]:
        check min(min(at.x, float(width_mark) - at.x), min(at.y, float(height_mark) - at.y)) =~ 0.0


  test "a horizon line's bands lap in what the view can show, so its comet is seen":
    # Fault this guards: band is circle running out to line's own vanishing points.
    #   Uncut, it laps in hundreds of thousands of pixels of path no camera can see.
    #     Measured at 396,102 against 1,490 on screen.
    #   Comet travelling at fixed screen pace was then off screen.
    #     It was so for all but four frames in thousand.
    #   That is what `the pulse does not work on horizon lines` meant.
    let
      bands = shapeOutline(line_horizon, travel = some(0.3 * LENGTH_OUTLINE_COMET)).get
      rails = shapeOutline(line, travel = some(0.3 * LENGTH_OUTLINE_COMET)).get
    # Within same order of magnitude as finite line's rails, which are bounded by
    #   very same rule. Window's own diagonal is scale both are measuring.
    check bands.lap > 0.0
    check bands.lap < 4.0 * rails.lap
    check bands.lap < hypot(float(width_mark), float(height_mark)) * 2.0
    # Both bands pulse, and in step.
    #   One of pair lit and other not reads as outline having broken rather than as direction.
    check bands.count_run_pulse == 2

    # Comet advances along band at screen pace, rather than standing still.
    #   It would stand still because almost all of its lap is somewhere reader cannot look.
    var
      travel = 0.3 * LENGTH_OUTLINE_COMET
      heads: seq[ScreenPosition]
    for frame in 0..3:
      let outline = shapeOutline(line_horizon, travel = some(travel)).get
      check outline.count_run_pulse > 0
      heads.add(outline.pulses[0][0])
      travel = travelAdvanced(travel, outline.lap, outline.lap_behind, 1.0)
    for i in 1..<heads.len:
      let step = hypot(heads[i].x - heads[i-1].x, heads[i].y - heads[i-1].y)
      # Chord of gently curved band rather than arc along it.
      #   So within fraction of percent of pace rather than exactly it.
      check abs(step - SPEED_OUTLINE_PULSE) < 0.01 * SPEED_OUTLINE_PULSE
      check heads[i].isWithinView(width_mark, height_mark)


  test "a cut arc still measures its pulse from the ring's own angle zero":
    # Twelve samples, arc emitted from sample 9, five of them surviving.
    #   Angle zero is fourth of those, since 9, 10, 11, 0 walks to it.
    check originAfterCut(12, 9, 5) == 3
    # Points placed ahead of samples shift it by however many there are.
    #   Such point is crossing point at edge band enters through.
    #   Else comet would be anchored to cut rather than to object.
    check originAfterCut(12, 9, 5, count_before = 1) == 4
    # Angle zero cut away leaves nothing view-independent to measure from.
    #   Arc's own start is what is left -- crossing point itself, where there is one.
    check originAfterCut(12, 9, 2) == 0
    check originAfterCut(12, 9, 2, count_before = 1) == 0


  test "one band is drawn from the longest stretch of it the window holds":
    # Ring can cross window more than once.
    #   Band seen nearly end on is circle about vanishing point, entering and leaving twice.
    #   One path per band is what outline holds, so largest piece is one drawn.
    let ring = [
      ScreenPosition(x: 10.0, y: 10.0, depth: 1.0),
      ScreenPosition(x: 20.0, y: 10.0, depth: 1.0),
      ScreenPosition(x: -50.0, y: 10.0, depth: 1.0),
      ScreenPosition(x: 30.0, y: 20.0, depth: 1.0),
      ScreenPosition(x: 420.0, y: 20.0, depth: 1.0),
      ScreenPosition(x: -60.0, y: 20.0, depth: 1.0),
    ]
    # Two stretches of two samples each: samples `0..1` spanning 10 pixels and samples `3..4`
    #   spanning 390. Longer one wins, and it is not one found first.
    check runShownLongest(ring, [true, true, false, true, true, false]) == (3, 2)
    # Stretch straddling sample zero is one stretch, not two index walk sees.
    check runShownLongest(ring, [true, false, false, false, true, true]) == (4, 3)
    # Ring wholly shown is one closed stretch from its own first sample.
    check runShownLongest(ring, [true, true, true, true, true, true]) == (0, 6)
    # And nothing shown is no stretch at all, which draws no band.
    check runShownLongest(ring, [false, false, false, false, false, false]) == (0, 0)


  test "a horizon line's bands close inward as its hold fills, from outside any view":
    let (_, _, scale) = setUp()
    let
      opening = angleOutlineBands(scale, 0.0, 0.0)
      midway = angleOutlineBands(scale, 0.5, 0.0)
      settled = angleOutlineBands(scale, 1.0, 0.0)
    # Quarter turn off line at start -- pole of its own sky.
    #   So it stands outside any field of view this camera offers.
    #   That is what "arriving from outside" means for object that has no support to grow out from.
    check opening =~ ANGLE_OUTLINE_BANDS_OPEN
    check midway < opening
    check settled < midway
    # And settles at very gap finite line's rails keep, read as angle.
    check settled =~ OFFSET_OUTLINE_RAIL * radiansPerPixel(scale)


  test "a horizon plane is framed by the viewport, arriving as the screen's edge":
    # Attitude of grade-4 object is horizon plane -- whole sky.
    let outline = shapeOutline(plane_horizon).get
    check outline.kind == OutlineKind.Frame

    let
      (centre_x, centre_y) = (0.5 * float(width_mark), 0.5 * float(height_mark))
      (inside_x, inside_y) =
        (float(width_mark) - GAP_OUTLINE, float(height_mark) - GAP_OUTLINE)
    proc distancesFromCentre(outline: Outline): seq[float] =
      ## Measure how far each point of frame's boundary stands from centre of view.
      for i in 0..<outline.count_frame:
        let point = outline.points_frame[i]
        result.add hypot(point.x - centre_x, point.y - centre_y)

    # Check finished frame is viewport's rectangle, standing `GAP_OUTLINE` inside it.
    #   Same clear space every other outline in family keeps from what it surrounds.
    #   Every point lies on that rectangle, and its extremes reach whole way to it.
    check outline.count_frame >= SEGMENTS_OUTLINE_FRAME
    var (reached_x, reached_y) = (false, false)
    for i in 0..<outline.count_frame:
      let point = outline.points_frame[i]
      check point.x >= GAP_OUTLINE - TOLERANCE_SINGLE
      check point.x <= inside_x + TOLERANCE_SINGLE
      check point.y >= GAP_OUTLINE - TOLERANCE_SINGLE
      check point.y <= inside_y + TOLERANCE_SINGLE
      # On rectangle, not merely within it: one coordinate is pinned to edge.
      check point.x =~ GAP_OUTLINE or point.x =~ inside_x or
          point.y =~ GAP_OUTLINE or point.y =~ inside_y
      if point.x =~ GAP_OUTLINE or point.x =~ inside_x: reached_x = true
      if point.y =~ GAP_OUTLINE or point.y =~ inside_y: reached_y = true
    check reached_x and reached_y

    # Barely started, it is circle about centre of view.
    #   Every point stands same distance out, which scaled rectangle never does.
    #   That is mechanic user asked for.
    #     It expands outward from middle rather than shrinking inward from edge.
    #   It is opposite of bands above, which close in from outside any view at all.
    # Full reach is corners' own distance.
    #   So `progress` of it is circle's radius for as long as circle is thing bounding it.
    let half_diagonal = hypot(centre_x - GAP_OUTLINE, centre_y - GAP_OUTLINE)
    proc reachAt(progress: float): float = progress * half_diagonal
      ## Read reach of growing frame at `progress`: that share of its half diagonal.
    let opening = distancesFromCentre(shapeOutline(plane_horizon, progress = 0.1).get)
    for distance in opening: check distance =~ reachAt(0.1)
    check reachAt(0.1) < centre_y - GAP_OUTLINE  # Still clear of nearest edge.

    # Part way, circle has passed short edges but not corners.
    #   So boundary is edge in some directions and still circle in others.
    #   That is what "highlights each part of edge as it gets there" means.
    #     It is checked rather than assumed.
    let partial = shapeOutline(plane_horizon, progress = 0.75).get
    var (count_on_edge, count_off_edge) = (0, 0)
    for i in 0..<partial.count_frame:
      let point = partial.points_frame[i]
      if point.x =~ GAP_OUTLINE or point.x =~ inside_x or
          point.y =~ GAP_OUTLINE or point.y =~ inside_y:
        inc count_on_edge
      else:
        inc count_off_edge
    check count_on_edge > 0
    check count_off_edge > 0
    # And part still short of edge is circular at that same shared reach.
    #   So outline really is one expanding circle bitten into by screen, not two shapes.
    for i in 0..<partial.count_frame:
      let point = partial.points_frame[i]
      if point.x =~ GAP_OUTLINE or point.x =~ inside_x or
          point.y =~ GAP_OUTLINE or point.y =~ inside_y: continue
      check hypot(point.x - centre_x, point.y - centre_y) =~ reachAt(0.75)

    # Frame's four corners are sampled explicitly.
    #   So finished path has real corners.
    #   They are not corners cut across by wherever even steps happened to land.
    var count_corner = 0
    for i in 0..<outline.count_frame:
      let point = outline.points_frame[i]
      if (point.x =~ GAP_OUTLINE or point.x =~ inside_x) and
          (point.y =~ GAP_OUTLINE or point.y =~ inside_y):
        inc count_corner
    check count_corner == CORNERS_OUTLINE_FRAME


  test "a touch hold swells every outline clear of the finger, and a mouse never sees it":
    # Reason swell exists: fingertip covers what it presses.
    #   So outline filling underneath one says nothing to person filling it.
    #   How far out it stands is now plain scaling of swell.
    #     Its *shape* is `interaction.swellHold`'s to decide.
    const radius_finger = 22.0  # Half 44-pixel minimum touch pivot.
    check clearanceTouch(0.0, is_touch = true) =~ 0.0
    check 0.5 * float(DIAMETER_POINT_LEAST) + GAP_OUTLINE + clearanceTouch(1.0, is_touch = true) >
        radius_finger
    for swell in [0.0, 0.25, 0.5, 0.75, 1.0]:
      check clearanceTouch(swell, is_touch = false) =~ 0.0


  test "a horizon point keeps its ring, on the star it is drawn as":
    # Its own star stands one horizon radius along its direction.
    #   So it is markable only while camera is turned toward it.
    #   Behind eye it reports same "nothing to draw" every other unmarkable case does.
    proc ringAt(bearing: float): Option[Outline] =
      ## Form outline of horizon point `attitude(line)`, from camera at `bearing`.
      let
        placement = cameraAround(ORIGIN, 19.0, outToward(bearing, 0.42))
        scale = placement.drawExtentFor(height_mark, 0.0)
      shapedOutlineFor(
        attitude(line),
        none(Position),
        scale,
        placement,
        placement.initMatrixViewProjection(width_mark / height_mark),
        width_mark,
        height_mark,
      )
    check ringAt(1.9).get.kind == OutlineKind.Ring
    check ringAt(0.0).isNone


  test "a plane's label sits above the true top of its circle and glides as the camera turns":
    # Sampled top hopped vertex to vertex as camera orbited, label with it.
    #   Closed-form top moves continuously: no step more than twice one before it and pixel.
    #     That holds even where thin ellipse's top runs along its length.
    #   Label's top is never below any sampled vertex, and within segment's sag of lowest one.
    let lift = GAP_OUTLINE + 0.5 * HEIGHT_OUTLINE_LABEL
    var
      hops_sampled = 0
      hops_label = 0
      x_sampled_before = none(float)
      x_label_before = none(float)
      step_sampled_before = 0.0
      step_label_before = 0.0
    var bearing = 0.0
    while bearing < 2.0 * PI:
      let
        (placement, view_projection, scale) = setUpAt(outToward(bearing, 0.42), 19.0)
        loop = shapedOutlineFor(
          plane, none(Position), scale, placement, view_projection, width_mark, height_mark
        ).get
      check loop.kind == OutlineKind.Loop and loop.has_label and loop.is_closed
      var (x_sampled, y_lowest) = (0.0, Inf)
      for i in 0..<loop.count_point:
        if loop.points[i].y < y_lowest: (x_sampled, y_lowest) = (loop.points[i].x, loop.points[i].y)
      let top_y = loop.label_at.y + lift
      check top_y <= y_lowest + TOLERANCE_TEST
      check top_y >= y_lowest - 1.0
      if x_sampled_before.isSome:
        let
          step_sampled = abs(x_sampled - x_sampled_before.get)
          step_label = abs(loop.label_at.x - x_label_before.get)
        if step_sampled > 2.0 * step_sampled_before + 1.0: inc hops_sampled
        if step_label > 2.0 * step_label_before + 1.0: inc hops_label
        (step_sampled_before, step_label_before) = (step_sampled, step_label)
      (x_sampled_before, x_label_before) = (some(x_sampled), some(loop.label_at.x))
      bearing += step_glide
    check hops_label == 0
    check hops_sampled > 0  # Failure this replaces, pinned.


  test "a plane's label passes through the flip without a jump":
    # Seen from just above, top is far rim; from just below, near rim.
    #   Label stands on disc centre's column at top's height.
    #   Both go to plane's horizon as ellipse flattens.
    #     Milliradian either side, labels stand under pixel apart.
    #   Disc off sight axis too, where far top and near top themselves part in x.
    let ground = planeThrough(ORIGIN.toMultivector, UP_WORLD.toMultivector)
    for anchor in [none(Position), some(Position(x: 3.0, y: -4.0, z: 0.0))]:
      var labels: seq[ScreenPosition]
      for rise in [0.001, -0.001]:
        let
          (placement, view_projection, scale) = setUpAt(outToward(0.9, rise), 19.0)
          loop = shapedOutlineFor(
            ground, anchor, scale, placement, view_projection, width_mark, height_mark
          ).get
        check loop.has_label
        labels.add(loop.label_at)
      check abs(labels[0].x - labels[1].x) < 1.0
      check abs(labels[0].y - labels[1].y) < 1.0


  test "the top of a circle facing the camera is its centre less its radius":
    # Same answer ring rule gives point, from closed form; none for circle behind eye.
    let (placement, view_projection, scale) = setUp()
    let
      eye = placement.eye
      axes = placement.frame
      centre = Position(x: 0.0, y: 0.0, z: 0.0)
    let top = topmostOnCircle(
      centre, 2.0 * axes.axis_right, 2.0 * axes.axis_up, view_projection, width_mark, height_mark
    )
    check top.isSome
    let expected = projectToScreen(
      view_projection, width_mark, height_mark, centre + 2.0 * axes.axis_up
    )
    check abs(top.get.x - expected.x) < 1.0e-6
    check abs(top.get.y - expected.y) < 1.0e-6
    let behind = topmostOnCircle(
      eye - 2.0 * axes.forward,
      0.5 * axes.axis_right,
      0.5 * axes.axis_up,
      view_projection,
      width_mark,
      height_mark,
    )
    check behind.isNone


  test "a line's label keeps to the line's own left and glides through every turn":
    # Side of unoriented line flips at vertical, so old rule hopped rail to rail there.
    #   Side of line's own direction does not.
    #   Over full orbit at two heights, second carrying line through vertical twice:
    #     Anchor never takes isolated step, and push direction turns steadily.
    for rise in [0.42, 3.0]:
      var
        at_before = none(ScreenPosition)
        away_before = (0.0, 0.0)
        step_before = 0.0
      var bearing = 0.0
      while bearing < 2.0 * PI:
        let
          (placement, view_projection, scale) = setUpAt(outToward(bearing, rise), 19.0)
          rails = shapedOutlineFor(
            line, none(Position), scale, placement, view_projection, width_mark, height_mark
          ).get
        check rails.kind == OutlineKind.Rails and rails.has_label and rails.is_label_beside
        check rails.label_at.x >= 0.0 and rails.label_at.x <= float(width_mark)
        check rails.label_at.y >= 0.0 and rails.label_at.y <= float(height_mark)
        if at_before.isSome:
          let step = hypot(rails.label_at.x - at_before.get.x, rails.label_at.y - at_before.get.y)
          check step <= 2.0 * step_before + 1.0
          check hypot(
            rails.label_away_x - away_before[0], rails.label_away_y - away_before[1]
          ) < 0.05
          step_before = step
        at_before = some(rails.label_at)
        away_before = (rails.label_away_x, rails.label_away_y)
        bearing += step_glide


  test "a horizon line's label rides its band's left edge crossing through an orbit":
    # Highest point of either band hopped between view's two side edges.
    #   Their crossings stand within pixel in height on level horizon.
    #   So label swapped sides frame to frame.
    #   Leftmost point is crossing on left edge itself, which glides.
    for rise in [0.2, 0.42]:
      var
        at_before = none(ScreenPosition)
        count_labelled = 0
        bearing = 0.0
      while bearing < 2.0 * PI:
        let
          (placement, view_projection, scale) = setUpAt(outToward(bearing, rise), 19.0)
          bands = shapedOutlineFor(
            line_horizon,
            none(Position),
            scale,
            placement,
            view_projection,
            width_mark,
            height_mark,
          )
        bearing += 0.02
        if bands.isNone or not bands.get.has_label:
          at_before = none(ScreenPosition)
          continue
        inc count_labelled
        let at = bands.get.label_at
        # Margin right of leftmost point either band shows, and in view.
        #   Not left half of view.
        #     Tilted horizon here leaves through top or bottom edge on right at some bearings.
        #     Then whole visible stretch stands right of centre.
        check at.x >= MARGIN_LABEL_HORIZON - TOLERANCE_TEST and at.x <= float(width_mark)
        for side in 0..1:
          for i in 0..<bands.get.counts_band[side]:
            check bands.get.points_band[side][i].x >=
                at.x - MARGIN_LABEL_HORIZON - PIXELS_TIE_LEFTMOST - TOLERANCE_TEST
        if at_before.isSome:
          check hypot(at.x - at_before.get.x, at.y - at_before.get.y) < 40.0
        at_before = some(at)
      check count_labelled > 0


  test "a line's label stays in view when its support leaves it":
    # Camera looks twelve units along line from support.
    #   Support projects off screen, or behind eye, while line still crosses view.
    #   Anchor slides to visible stretch, margin in from edge, on line.
    let
      support = positionAnchor(line).get
      axis = direction(line).get
    for sign in [1.0, -1.0]:
      # Eye square to line, so support stands twelve units aside at eight of depth.
      let
        placement = cameraAround(
          support + (sign * 12.0) * axis,
          8.0,
          Direction(x: -axis.y, y: axis.x, z: 0.36 * hypot(axis.x, axis.y)),
        )
        scale = placement.drawExtentFor(height_mark, 0.0)
        view_projection = placement.initMatrixViewProjection(width_mark / height_mark)
        projected = projectToScreen(view_projection, width_mark, height_mark, support)
      check not projected.isWithinView(width_mark, height_mark)
      let rails = shapedOutlineFor(
        line, none(Position), scale, placement, view_projection, width_mark, height_mark
      ).get
      check rails.has_label and rails.is_label_beside
      let at = rails.label_at
      check at.isWithinView(width_mark, height_mark)
      # On line: square distance to line through support and point along it vanishes.
      let along = projectToScreen(view_projection, width_mark, height_mark, support + axis)
      check awayFromScreen(at, projected, along) < 0.5
      # Margin in from nearest edge, along line, is `MARGIN_LABEL_VIEW`.
      let room = min(min(at.x, float(width_mark) - at.x), min(at.y, float(height_mark) - at.y))
      check room > 0.5 * MARGIN_LABEL_VIEW - 1.0


  test "label is held wholly inside view, and centred where its box cannot fit":
    # Page 393 wide, 560 tall, label 80 wide: right edge, top edge, both corners, and free.
    const (width_page, height_page, half) = (393.0, 560.0, 40.0)
    let
      half_height = 0.5 * HEIGHT_OUTLINE_LABEL
      (min_x, max_x) = (MARGIN_LABEL_EDGE + half, width_page - MARGIN_LABEL_EDGE - half)
      (min_y, max_y) =
        (MARGIN_LABEL_EDGE + half_height, height_page - MARGIN_LABEL_EDGE - half_height)
    check labelInView(390.0, 505.0, half, width_page, height_page) == (max_x, 505.0)
    check labelInView(100.0, 3.0, half, width_page, height_page) == (100.0, min_y)
    check labelInView(-20.0, 700.0, half, width_page, height_page) == (min_x, max_y)
    check labelInView(100.0, 100.0, half, width_page, height_page) == (100.0, 100.0)
    # Held box's edges: halo's stroke and one pixel of air stay inside.
    check max_x + half == width_page - MARGIN_LABEL_EDGE
    check MARGIN_LABEL_EDGE > WIDTH_OUTLINE_LABEL_HALO
    # Wider than view, or taller: centred on that axis.
    check labelInView(100.0, 100.0, 300.0, width_page, height_page) == (0.5 * width_page, 100.0)
    check labelInView(100.0, 100.0, half, width_page, 10.0) == (100.0, 5.0)


  test "a label pushed beside a line clears it by its own box":
    # Clearance is rail, gap, and box's half-extent along push.
    #   Flat line uses half height, vertical one half width.
    check abs(clearanceBeside(0.0, -1.0, 30.0) - (OFFSET_OUTLINE_RAIL + GAP_OUTLINE + 8.0)) < 1.0e-9
    check abs(clearanceBeside(1.0, 0.0, 30.0) - (OFFSET_OUTLINE_RAIL + GAP_OUTLINE + 30.0)) < 1.0e-9
    let diagonal = clearanceBeside(sqrt(0.5), sqrt(0.5), 30.0)
    check diagonal > OFFSET_OUTLINE_RAIL + GAP_OUTLINE + 8.0 and
        diagonal < OFFSET_OUTLINE_RAIL + GAP_OUTLINE + 30.0


  test "every outline places its name label above its own top, clear of the path":
    # Where label sits is outline's decision, so both front-ends agree by construction.
    #   Ring: above its top. Rails: on line at support, pushed to line's left. Loop: above
    #   highest path point. Bands: above leftmost, pushed in from edge. Frame is whole
    #   view, so label stands inside its bottom-left corner, in from edge, pushed rightward.
    let
      lift = GAP_OUTLINE + 0.5 * HEIGHT_OUTLINE_LABEL
      ring = shapeOutline(point_a).get
    check ring.has_label
    check ring.label_at.x =~ ring.centre.x
    check ring.label_at.y =~ ring.centre.y - ring.radius - lift
    # Swollen ring lifts its label by same swell.
    let
      (placement, view_projection, scale) = setUp()
      swollen = shapedOutlineFor(
        point_a,
        none(Position),
        scale,
        placement,
        view_projection,
        width_mark,
        height_mark,
        1.0,
        is_touch = true,
        travel = none(float),
        swell = 1.0,
      ).get
    check swollen.radius > ring.radius
    check swollen.label_at.y =~ swollen.centre.y - swollen.radius - lift
    let loop = shapeOutline(plane).get
    check loop.kind == OutlineKind.Loop and loop.has_label
    for i in 0..<loop.count_point:
      check loop.points[i].y >= loop.label_at.y + lift - TOLERANCE_TEST
    let rails = shapeOutline(line).get
    check rails.kind == OutlineKind.Rails and rails.has_label and rails.is_label_beside
    let support = projectToScreen(
      view_projection, width_mark, height_mark, positionAnchor(line).get
    )
    # Anchor on line at support, push direction unit and square to line's screen direction.
    check abs(rails.label_at.x - support.x) < 1.0e-6
    check abs(rails.label_at.y - support.y) < 1.0e-6
    check abs(hypot(rails.label_away_x, rails.label_away_y) - 1.0) < 1.0e-9
    let along = projectToScreen(
      view_projection, width_mark, height_mark, positionAnchor(line).get + 0.1 * direction(line).get
    )
    check abs(
      (along.x - support.x) * rails.label_away_x + (along.y - support.y) * rails.label_away_y,
    ) <
      1.0e-6 * hypot(along.x - support.x, along.y - support.y)
    let bands = shapeOutline(line_horizon).get
    check bands.kind == OutlineKind.Bands and bands.has_label and bands.is_label_beside
    check bands.label_away_x =~ 1.0 and bands.label_away_y =~ 0.0
    for side in 0..1:
      for i in 0..<bands.counts_band[side]:
        check bands.points_band[side][i].x >=
            bands.label_at.x - MARGIN_LABEL_HORIZON - PIXELS_TIE_LEFTMOST - TOLERANCE_TEST
    let frame = shapeOutline(plane_horizon).get
    check frame.kind == OutlineKind.Frame and frame.has_label and frame.is_label_beside
    check frame.label_at.x =~ GAP_OUTLINE + MARGIN_LABEL_HORIZON
    check frame.label_at.y =~
        float(height_mark) - MARGIN_LABEL_FOOT - MARGIN_LABEL_HORIZON - 0.5 * HEIGHT_OUTLINE_LABEL
    check frame.label_away_x =~ 1.0 and frame.label_away_y =~ 0.0


  test "an outline at full progress is exactly the outline drawn with no progress asked for":
    # Property whole animation rests on: adding `progress` moved nothing for any
    #     caller that is not animating hold.
    #   Held here as well as by storyboard's own byte comparison.
    #     So regression names itself rather than showing up as pixel.
    check shapeOutline(point_a, progress = 1.0).get.fraction == 1.0
    check reachRails(shapeOutline(line, progress = 1.0).get) =~ reachRails(shapeOutline(line).get)
    check radiusLoop(shapeOutline(plane, progress = 1.0).get) =~ radiusLoop(shapeOutline(plane).get)


  test "an outline shaped into storage another outline filled reads as one shaped fresh":
    # Storage is emptied in place where kind holds, and arrays keep points past their counts.
    #   Held over every pair of shapes and views, pulsed and part-built, so counts shrink and grow.
    #   Fresh storage is ring, so fresh ring is emptied in place too, and every other kind rebuilt.
    const pairs_least = 170  #  Bound below count of pairs second shape was shaped in: 180 of 200.
    let
      shapes = [point_a, line, plane, line_horizon, plane_horizon]
      views = [setUp(), setUpAt(outToward(2.0, 0.3), 7.0)]
    var
      box: Outline
      count_compared = 0
    for first in shapes:
      for view_first in views:
        for second in shapes:
          for view_second in views:
            for (progress, travel) in [(1.0, some(30.0)), (0.4, none(float))]:
              let (placement, view_projection, scale) = view_first
              discard outlineFor(
                first,
                none(Position),
                RADIUS_OBJECT_DEFAULT,
                scale,
                placement,
                view_projection,
                width_mark,
                height_mark,
                box,
                travel = some(90.0),
              )
              let
                (placement_second, view_projection_second, scale_second) = view_second
                fresh = shapedOutlineFor(
                  second,
                  none(Position),
                  scale_second,
                  placement_second,
                  view_projection_second,
                  width_mark,
                  height_mark,
                  progress,
                  travel = travel,
                )
                is_shaped = outlineFor(
                  second,
                  none(Position),
                  RADIUS_OBJECT_DEFAULT,
                  scale_second,
                  placement_second,
                  view_projection_second,
                  width_mark,
                  height_mark,
                  box,
                  progress,
                  travel = travel,
                )
              check is_shaped == fresh.isSome
              if not is_shaped: continue
              check isSameReading(box, fresh.get)
              inc count_compared
    check count_compared >= pairs_least


  test "storage of any kind, every field astray, clears into a fresh outline of each kind":
    # Shaping reaches no field it leaves alone, so this holds each reset `initOutlineInto` makes.
    #   Flags read whatever counts say, as bridge reads both bands' closure: each reset counts.
    #   Every field of storage stands off its zero, so reset left out reads as stray value.

    proc astray(kind: OutlineKind): Outline =
      ## Build outline of `kind` whose every field stands off its zero.
      result = Outline(kind: kind)
      for run in 0..<RUNS_OUTLINE_PULSE:
        result.anchors_pulse[run] = ScreenPosition(x: 1.5, y: 2.5, depth: 3.5)
        result.counts_pulse[run] = 5 + run
      result.lap = 7.0
      result.lap_behind = 3.0
      result.count_run_pulse = RUNS_OUTLINE_PULSE
      result.has_label = true
      result.label_at = ScreenPosition(x: 4.5, y: 5.5, depth: 1.0)
      result.is_label_beside = true
      result.label_away_x = 0.6
      result.label_away_y = 0.8
      case kind
      of OutlineKind.Ring:
        result.centre = ScreenPosition(x: 6.5, y: 7.5, depth: 2.0)
        result.radius = 9.0
        result.fraction = 0.5
      of OutlineKind.Rails: result.count_segment = 3
      of OutlineKind.Loop:
        result.count_point = 10
        result.is_closed = true
      of OutlineKind.Bands:
        result.counts_band = [4, 5]
        result.are_closed_band = [true, true]
      of OutlineKind.Frame: result.count_frame = 9

    for kind_from in OutlineKind:
      for kind_to in OutlineKind:
        var storage = astray(kind_from)
        storage.initOutlineInto(kind_to)
        check isSameReading(storage, Outline(kind: kind_to))


  test "ring that fills is swept clockwise from twelve o'clock, on its circle":
    # Walk points at every share that hold can stand at, and past either end.
    #   Whole ring takes no points, since front-ends draw circle there; nor does empty one.
    const steps_share = 1000
    var outline = shapeOutline(point_a).get
    for step in 0..steps_share:
      outline.fraction = float(step) / float(steps_share)
      let count = outline.countArc
      if step in [0, steps_share]:
        check count == 0
        continue
      check count in 2..SEGMENTS_OUTLINE_ARC+1
      let first = outline.pointArc(0)
      check first.x =~ outline.centre.x
      check first.y =~ outline.centre.y - outline.radius
      var swept = 0.0
      for i in 1..<count:
        let
          (before, point) = (outline.pointArc(i - 1), outline.pointArc(i))
          turn = arctan2(point.x - outline.centre.x, outline.centre.y - point.y)
        check hypot(point.x - outline.centre.x, point.y - outline.centre.y) =~ outline.radius
        # Chord of least step would reach back over point before it, were sweep not one way.
        check hypot(point.x - before.x, point.y - before.y) > 0.0
        let turned = if turn < 0.0: turn + TAU else: turn
        check turned > swept
        swept = turned
      check swept =~ TAU * outline.fraction


  test "each shape fills the way its own path is read":
    # Check each kind's fill: point sweeps, line runs outward, plane's circle opens.
    #   Point is drawn at one fixed size and has nothing to grow into.
    #   Line runs toward its horizons.
    #   Plane's circle opens from its centre.
    check shapeOutline(point_a, progress = 0.25).get.fraction =~ 0.25
    check shapeOutline(point_a, progress = 0.25).get.radius =~
        shapeOutline(point_a).get.radius  # Swept, never shrunk.
    var
      reach_previous = 0.0
      radius_previous = 0.0
    for step in 1..8:
      let
        progress = float(step) / 8.0
        (reach, radius) = (
          reachRails(shapeOutline(line, progress = progress).get),
          radiusLoop(shapeOutline(plane, progress = progress).get),
        )
      check reach > reach_previous
      check radius > radius_previous
      (reach_previous, radius_previous) = (reach, radius)


  test "a rail that is only part grown still lies along the rail it will become":
    # Growing rail must not slide it off line it flanks.
    #   Every partial head sits on segment between finished rail's own two ends.
    #     That segment is line's own screen projection.
    #   That is reason shortening is done after projecting, along that segment.
    #     It is not done by scaling world reach anchored at eye.
    let whole = shapeOutline(line).get
    for step in 1..4:
      let part = shapeOutline(line, progress = float(step) / 4.0).get
      check part.count_segment == whole.count_segment
      for i in 0..<whole.count_segment:
        let
          (tail, head) = (whole.segments[i][0], whole.segments[i][1])
          grown = part.segments[i][1]
          along = hypot(head.x - tail.x, head.y - tail.y)
          # Distance from grown head to whole rail, as twice triangle's area over its base.
          #   Zero exactly when three points are collinear.
          area_twice = abs(
            (head.x - tail.x) * (grown.y - tail.y) - (head.y - tail.y) * (grown.x - tail.x),
          )
        check part.segments[i][0] == tail  # Still starts where finished rail starts.
        check area_twice / along < TOLERANCE_SINGLE


  test "a line's rails grow across the view, both halves at a comparable rate":
    # Defect this pins: rail was shortened by fraction of its *own* projected length.
    #   That length runs to vanishing point.
    #   Measured on demo's own line, one half came to 1,140,706 pixels and other to 3,634.
    #     So one finished 314 times sooner than other.
    #     Both were wholly off 900-pixel screen within first percent of hold.
    #   Growing toward vanishing point is growing into nothing.
    #   Reach is measured against edge of view instead.
    proc lengthsAt(progress: float): seq[float] =
      ## Measure length of each rail segment of line's outline at `progress`.
      let outline = shapeOutline(line, progress = progress).get
      for i in 0..<outline.count_segment:
        let (tail, head) = (outline.segments[i][0], outline.segments[i][1])
        result.add hypot(head.x - tail.x, head.y - tail.y)

    let whole = lengthsAt(1.0)
    check len(whole) >= 2
    # No rail runs further than view's own diagonal: growth is all on screen.
    let diagonal = hypot(float(width_mark), float(height_mark))
    for length in whole: check length <= diagonal

    # Halves stay within small factor of one another rather than wild one.
    #   Each is straight multiple of progress -- one speed, from support, both ways.
    check max(whole) / max(min(whole), 1.0) < 4.0
    for step in 1..3:
      let
        progress = float(step) / 4.0
        partial = lengthsAt(progress)
      check len(partial) == len(whole)
      for i in 0..<len(whole): check partial[i] =~ progress * whole[i]


  test "a rail bounded by the view stops at the edge it leaves through":
    const (wide, tall) = (200.0, 100.0)
    let inside = ScreenPosition(x: 100.0, y: 50.0)
    # Straight out to right: half width away, so half of segment twice as long.
    check fractionLeavingView(
      inside, ScreenPosition(x: 300.0, y: 50.0), int(wide), int(tall)
    ) =~ 0.5
    # Ending inside is not shortened at all.
    check fractionLeavingView(
      inside, ScreenPosition(x: 150.0, y: 60.0), int(wide), int(tall)
    ) =~ 1.0
    # Starting outside and heading further out draws nothing, which is what can be seen.
    check fractionLeavingView(
      ScreenPosition(x: 400.0, y: 50.0),
      ScreenPosition(x: 900.0, y: 50.0),
      int(wide),
      int(tall),
    ) =~ 0.0


  test "a pulse rides its own path, and only where there is an orientation to state":
    proc pulsed(geometry: Multivector, travel: float): Outline =
      ## Form outline of `geometry` with its pulse at `travel`.
      shapeOutline(geometry, travel = some(travel)).get

    # Plane's circle and line's rails both carry one.
    #   Point has no orientation and horizon plane carries no normal at all.
    #   So neither says anything.
    check pulsed(plane, 0.3).count_run_pulse > 0
    check pulsed(line, 0.3).count_run_pulse > 0
    # Horizon line's bands are cut to view at both ends.
    #   Their own angle zero stands off screen here.
    #   So travel is measured from edge arc enters through.
    #     Third of pixel past it is comet with no tail yet.
    #     That holds by same clamp that keeps arc's run from drawing chord across view.
    #   Read where comet is actually on its way round.
    check pulsed(line_horizon, 0.3 * LENGTH_OUTLINE_COMET).count_run_pulse > 0
    check pulsed(point_a, 0.3).count_run_pulse == 0
    check pulsed(plane_horizon, 0.3).count_run_pulse == 0
    # Nothing pulses unless caller says object is selected by passing time.
    check shapeOutline(plane).get.count_run_pulse == 0

    # Every point of it lies on very path it rides, to within its own half-width:
    #   Run is sampled from outline's own points rather than traced on curve of its own.
    #   Then it is wrapped in ribbon standing off that spine either side.
    let outline = pulsed(plane, 0.3)
    proc distanceToLoop(point: ScreenPosition, outline: Outline): float =
      ## Measure how far `point` stands from nearest segment of loop of `outline`.
      result = high(float)
      for i in 0..<outline.count_point:
        let
          (first, second) = (outline.points[i], outline.points[(i+1) mod outline.count_point])
          (offset_x, offset_y) = (second.x - first.x, second.y - first.y)
          span = offset_x * offset_x + offset_y * offset_y
          along =
            if span <= 0.0: 0.0
            else:
              clamp(
                ((point.x - first.x) * offset_x + (point.y - first.y) * offset_y) / span,
                0.0,
                1.0,
              )
          on = first.towards(second, along)
        result = min(result, hypot(point.x - on.x, point.y - on.y))
    for run in 0..<outline.count_run_pulse:
      # Both sides and head's cap, so every run is one closed loop of them.
      check outline.counts_pulse[run] mod 2 == SEGMENTS_OUTLINE_CAP mod 2
      for i in 0..<outline.counts_pulse[run]:
        check distanceToLoop(outline.pulses[run][i], outline) <
            0.5 * float(WIDTH_OUTLINE_COMET) + 1.0

    # Run tapers: its head stands off spine by half `WIDTH_OUTLINE_COMET`.
    #   Its tail meets path at path's own width, so only head is edge.
    let
      path = outline.pulses[0]
      count = outline.counts_pulse[0]
      spans = (count - SEGMENTS_OUTLINE_CAP) div 2
    proc widthAcross(i: int): float =
      ## Measure pulse's width across its path at step `i` of its spine.
      hypot(path[i].x - path[2*spans-1-i].x, path[i].y - path[2*spans-1-i].y)
    check widthAcross(0) =~ float(WIDTH_OUTLINE_COMET)
    check widthAcross(spans - 1) =~ float(WIDTH_OUTLINE)
    # And it thins whole way, never swelling again behind its own head.
    for i in 1..<spans:
      check widthAcross(i) <= widthAcross(i - 1) + TOLERANCE_SINGLE


  test "a pulse is the same length whatever shape it rides":
    # Point of measuring run in pixels.
    #   Under fraction of path it came out 96 px along line's rail.
    #     Against that, it came out 334 px round plane's circle.
    #   One constant, compact comet on one shape and long gradient on another.
    proc lengthOfRun(outline: Outline, run: int): float =
      ## Measure length of run `run` of pulse, down middle of its ribbon.
      # Down middle of ribbon, which recovers spine it was built around.
      #   Its own two edges splay wherever width changes, and are longer than run.
      let spans = (outline.counts_pulse[run] - SEGMENTS_OUTLINE_CAP) div 2

      proc middleAt(i: int): ScreenPosition =
        ## Read middle of ribbon at step `i`, halfway between its two edges.
        outline.pulses[run][i].towards(outline.pulses[run][2*spans-1-i], 0.5)

      for i in 1..<spans:
        let (a, b) = (middleAt(i - 1), middleAt(i))
        result += hypot(b.x - a.x, b.y - a.y)

    # Partway along, so no run is one shortened by end of open arc.
    for geometry in [plane, line, line_horizon]:
      let
        lap = shapeOutline(geometry, travel = some(0.0)).get.lap
        shaped = shapeOutline(geometry, travel = some(0.4 * lap)).get
      check shaped.count_run_pulse > 0
      for run in 0..<shaped.count_run_pulse:
        # Run laid along curve is chain of chords, so it falls hair short of
        #   arc it covers; nothing else may.
        check lengthOfRun(shaped, run) <= LENGTH_OUTLINE_COMET + TOLERANCE_SINGLE
        check lengthOfRun(shaped, run) > 0.98 * LENGTH_OUTLINE_COMET


  proc headOfRun(outline: Outline, run: int): ScreenPosition =
    ## Find where run's spine begins, recovered from middle of ribbon around it.
    ##   Its own edges ride wide of spine on outside of any bend.
    let spans = (outline.counts_pulse[run] - SEGMENTS_OUTLINE_CAP) div 2
    outline.pulses[run][0].towards(outline.pulses[run][2*spans-1], 0.5)


  test "one step of travel carries the head that many pixels, on every shape":
    # Outline's half of constant screen speed, and whole point of units:
    #   Step of travel buys same *pixels* on every shape.
    #   Step of phase bought share of whatever path currently measured.
    #     That is why same step moved head further on long rail than short one.
    #     It moved head further still once camera had stretched it.
    #   How many seconds step takes is `PulseClock`'s half.
    for geometry in [plane, line, line_horizon]:
      let lap = shapeOutline(geometry, travel = some(0.0)).get.lap
      proc headAt(travelled: float): ScreenPosition =
        ## Read head of first run of pulse once it has travelled `travelled`.
        headOfRun(shapeOutline(geometry, travel = some(travelled)).get, 0)
      const step = 4.0
      let
        start = 0.4 * lap
        crossed = hypot(
          headAt(start + step).x - headAt(start).x, headAt(start + step).y - headAt(start).y
        )
      # Chord, so hair under arc actually covered.
      #   And no `lap` on either side of comparison, which is assertion this case exists to make.
      check crossed <= step + TOLERANCE_SINGLE
      check crossed > 0.98 * step


  test "a camera move slides a line's comet with the line, never along it":
    # **Case whose absence let this ship twice**.
    #   Every other pulse case pins one camera.
    #   So head measured as fraction of viewport-clipped path looked perfect standing still.
    #     It slid moment view moved.
    #   That slide was measured at time as median 3.76 px frame while orbiting.
    #     It was recorded as motion outline was "entitled to".
    #     It was reported by reader who disagreed.
    #   Rail is straight on screen, so distance from its anchor to head *is* travel, exactly.
    #     There is no chord error to allow for.
    #   That makes line shape this states most sharply -- and line is what was reported.
    #   Curved path's chord is not its arc and its curvature moves with camera.
    #     So same assertion on plane would be measuring circle, not comet.
    const travel_case = 37.0
    var count_checked = 0
    for bearing in [0.2, 0.9, 1.7, 2.6, 3.4]:
      for rise in [-0.55, 0.42, 1.56]:
        for distance in [9.0, 19.0, 34.0]:
          let (placement, view_projection, scale) =
            setUpAt(outToward(bearing, rise), distance)
          let shaped = shapedOutlineFor(
            line,
            none(Position),
            scale,
            placement,
            view_projection,
            width_mark,
            height_mark,
            1.0,
            is_touch = false,
            travel = some(travel_case),
          )
          if shaped.isNone or shaped.get.count_run_pulse == 0: continue
          # Skip placement with too little rail left to hold travel, which laps it.
          if shaped.get.lap <= travel_case: continue
          for run in 0..<shaped.get.count_run_pulse:
            let
              head = headOfRun(shaped.get, run)
              anchor = shaped.get.anchors_pulse[run]
              reached = hypot(head.x - anchor.x, head.y - anchor.y)
            check abs(reached - travel_case) < 1.0
            inc count_checked
    # Sweep has to actually have exercised something, or checks above are vacuous.
    check count_checked >= 30


  test "a line's comet past its anchor keeps screen pace while the lap changes":
    # **Case as found**, 2026-12-10 at `80298839`: clock reduced travel into `[0, lap)`.
    #   So head past rail's wrap stood `travel - lap` from anchor.
    #   It moved at pace less change of lap.
    #   Page's probe orbited line at 0.25 radians per second: 435 px/s at frame 997, as lap
    #       shrank 6 px.
    # Domain: every frame of orbit either way, at six rates, case's own among them.
    #   At two rises, ahead of anchor and behind it, on every run.
    #   Rail is straight on screen, so offset from anchor along it is travel, exactly.
    #   Frame no wrap moves carries head one step along rail; each wrap is skipped.
    #     Clock's wrap brings head round by lap, so step after it is not compared.
    #     Shaping wraps travel again where clock reduced it against last lap and new lap leaves
    #         it outside.
    #     `PROVENANCE.md`, Outline pulse, says what head does in that frame.
    const
      frames_orbit = 1200  # Drive 19 s of each orbit, about two laps of rail.
      seconds_frame = 0.016  # Step 60 Hz frame rounded, as page's simulated clock steps.
      rates_orbit = [-0.2, -0.1, 0.1, 0.2, 0.25, 0.3]  # Radians per second, either way.
      rises = [0.42, -0.55]
      count_behind_floor = 5000  # Read half of some 10,000 steps behind anchor, or skips hide case.
    let step = SPEED_OUTLINE_PULSE * seconds_frame
    var count_behind, count_off = 0
    for rate_orbit in rates_orbit:
      for rise in rises:
        var
          clock: PulseClock
          offsets_prev: array[RUNS_OUTLINE_PULSE, Option[float]]
        for frame in 0..<frames_orbit:
          let
            travel = clock.travelAt(0)
            bearing = 0.9 + rate_orbit * seconds_frame * float(frame)
            (placement, view_projection, scale) = setUpAt(outToward(bearing, rise), 19.0)
            shaped = shapedOutlineFor(
              line,
              none(Position),
              scale,
              placement,
              view_projection,
              width_mark,
              height_mark,
              travel = some(travel),
            )
          var offsets: array[RUNS_OUTLINE_PULSE, Option[float]]
          if shaped.isNone:
            offsets_prev = offsets
            continue
          let outline = shaped.get
          var unmoved = clock
          unmoved.advance(0, outline, 0.0)
          clock.advance(0, outline, seconds_frame)

          # Skip shaping's wrap of this frame's travel, and step after clock's wrap.
          let
            is_wrapped_shaping = abs(unmoved.travelAt(0) - travel) > 0.5 * outline.lap
            is_wrapped_clock = abs(clock.travelAt(0) - travel - step) > 0.5 * outline.lap
          if is_wrapped_shaping:
            offsets_prev = offsets
            continue

          # Read signed offset of each run's head from its anchor, and step it took.
          for run in 0..<outline.count_run_pulse:
            let spans = (outline.counts_pulse[run] - SEGMENTS_OUTLINE_CAP) div 2
            if spans < 2: continue
            let
              head = headOfRun(outline, run)
              trailing = outline.pulses[run][1].towards(outline.pulses[run][2*spans-2], 0.5)
              anchor = outline.anchors_pulse[run]
              reach = hypot(head.x - anchor.x, head.y - anchor.y)
              is_ahead =
                (head.x - anchor.x) * (head.x - trailing.x) +
                  (head.y - anchor.y) * (head.y - trailing.y) >= 0.0
            offsets[run] = some(if is_ahead: reach else: -reach)
            if offsets_prev[run].isNone: continue
            if offsets[run].get < 0.0: inc count_behind
            if abs(offsets[run].get - offsets_prev[run].get - step) > 0.01: inc count_off
          if is_wrapped_clock: offsets = default(array[RUNS_OUTLINE_PULSE, Option[float]])
          offsets_prev = offsets
    check count_off == 0
    check count_behind >= count_behind_floor


  test "a line wears one comet, not one for every piece it is drawn in":
    # Rail is drawn as two halves either side of line's support.
    #   Each used to pulse on its own -- four comets at four unrelated places on one selected line.
    let
      lap = shapeOutline(line, travel = some(0.0)).get.lap
      shaped = shapeOutline(line, travel = some(0.4 * lap)).get
    check shaped.count_segment == 4
    check shaped.count_run_pulse == 2
    # And pair travels together rather than each rail keeping its own clock.
    #   So two read as one comet crossing line rather than as two chasing each other.
    let heads = [headOfRun(shaped, 0), headOfRun(shaped, 1)]
    check hypot(heads[1].x - heads[0].x, heads[1].y - heads[0].y) < LENGTH_OUTLINE_COMET


  test "a line's rails pulse from their very first frame, and report a lap to reduce on":
    # Property browser-side deadlock turned on, kept and inverted.
    #   Every handle starts at travel 0.
    #   While travel was *fraction*, that put line's head at very start of open path.
    #     Nothing stood behind it to light -- no run.
    #     Outline that also reported no length left clock unable to advance, so it never left 0.
    #   It cost selected line its comet outright on build whose suite was green.
    #   Measuring from support instead puts travel 0 in *middle* of rail.
    #     So run exists immediately and deadlock has no state to occupy at all.
    #   Lap must still be reported, because that is what clock reduces against.
    let stalled = shapeOutline(line, travel = some(0.0)).get
    check stalled.count_run_pulse == 2  # One per rail, from first frame.
    check stalled.lap > 0.0
    check travelAdvanced(0.0, stalled.lap, stalled.lap_behind, 1.0) > 0.0
    # Closed path never entered that state and still does not.
    check shapeOutline(plane, travel = some(0.0)).get.count_run_pulse == 1


  test "a pulse laps rather than stopping":
    let lap = shapeOutline(plane, travel = some(0.0)).get.lap
    proc headAt(travelled: float): ScreenPosition =
      ## Read head of first run of pulse once it has travelled `travelled`.
      headOfRun(shapeOutline(plane, travel = some(travelled)).get, 0)

    let start = headAt(0.0)
    var moved = 0
    for step in 1..5:
      if hypot(headAt(float(step) * lap / 6.0).x - start.x,
        headAt(float(step) * lap / 6.0).y - start.y) > 1.0: inc moved
    check moved == 5
    # Whole lap on is where it began, so motion is circulation rather than run
    #   that ends somewhere.
    let lapped = headAt(lap)
    check hypot(lapped.x - start.x, lapped.y - start.y) < 1.0
    # And advance itself reduces rather than growing without bound.
    #   Three laps' worth of seconds lands exactly where one moment of it did.
    #   Change in lap could be amplified by however many laps have gone by.
    #     Reducing every step, rather than at point of use, is what stops that.
    #     See `travelAdvanced`.
    const lap_fixed = 300.0
    check travelAdvanced(0.25 * lap_fixed, lap_fixed, 0.0, 3.0 * lap_fixed / SPEED_OUTLINE_PULSE) =~
        0.25 * lap_fixed


  test "the drag band swells into its head, whichever way it runs":
    const spans = SEGMENTS_OUTLINE_PULSE
    for (offset_x, offset_y) in [(120.0, 0.0), (-120.0, 0.0), (0.0, 90.0), (-70.0, -70.0)]:
      let
        tail = ScreenPosition(x: 200.0, y: 150.0)
        head = ScreenPosition(x: tail.x + offset_x, y: tail.y + offset_y)
        drawn = cometFor(tail, head).get
      # Widest across point aimed at, thinning to band's own width behind it.
      #   So swell itself is what says which end answer lands at.
      proc widthAcross(i: int): float =
        ## Measure pulse's width across its path at step `i` of its spine.
        hypot(drawn[i].x - drawn[2*spans-1-i].x, drawn[i].y - drawn[2*spans-1-i].y)
      check widthAcross(0) =~ float(WIDTH_OUTLINE_COMET)
      check widthAcross(spans - 1) =~ float(WIDTH_OUTLINE)
      # Centred on band rather than swung to one side of it.
      for i in [0, spans div 2, spans - 1]:
        let middle = ScreenPosition(
          x: 0.5 * (drawn[i].x + drawn[2*spans-1-i].x),
          y: 0.5 * (drawn[i].y + drawn[2*spans-1-i].y),
        )
        check abs((middle.x - head.x) * offset_y - (middle.y - head.y) * offset_x) <
            TOLERANCE_SINGLE
      # Lying behind point aimed at, never past it, apart from head's own cap.
      for i in 0 ..< 2 * spans:
        check (drawn[i].x - head.x) * offset_x + (drawn[i].y - head.y) * offset_y <=
            TOLERANCE_SINGLE


  test "a drag band shorter than the comet lights all of itself, and no more":
    # Otherwise head would reach back past very object drag started on.
    let
      tail = ScreenPosition(x: 100.0, y: 100.0)
      near = ScreenPosition(x: 100.0 + 0.5 * LENGTH_OUTLINE_COMET, y: 100.0)
      drawn = cometFor(tail, near).get
    for point in drawn: check point.x >= tail.x - TOLERANCE_SINGLE


  test "a band with nowhere to point draws no head":
    # Cursor resting on its own source: ordinary moment in drag, not error.
    let at = ScreenPosition(x: 40.0, y: 90.0)
    check cometFor(at, at).isNone


  test "geometry standing for no shape gets no outline":
    check shapeOutline(point_a + plane).isNone
