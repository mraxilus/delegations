## Run `Picking` suite: one module of shared suite, which `../suites.nim` imports in order.

{.experimental: "strictFuncs".}

import std/[algorithm, sugar]

import ./fixtures
# Opened with `{.all.}`, so suite checks private helper directly.
#   `isBeyondDisc` is broad phase whose only property worth pinning is stated against it directly.
#     That property is never rejecting hit meet would accept.
import ../../src/pga_visualiser/picking {.all.}



suite "Picking":
  const (width_pick, height_pick) = (800, 600)
  let centre = ScreenPosition(x: float(width_pick) / 2.0, y: float(height_pick) / 2.0, depth: 0.0)

  proc cameraFacingOrigin(distance = 10.0): Camera =
    ## Build camera looking at world origin, so pivot is known to project to screen centre.
    cameraAround(Position(x: 0, y: 0, z: 0), distance, Direction(x: 1, y: 0, z: 0))


  test "each reader of a frame's placements answers as it does placing each object itself":
    # Guards against break on purpose that no case caught (repository issue 970):
    #   No case handed frame's placements whole, so wrong read of whole form passed every case.
    let
      camera = cameraAround(Position(x: 0.5, y: -0.3, z: 0.2), 14.0, Direction(x: 3, y: 2, z: 1))
      view_projection = camera.initMatrixViewProjection(width_pick / height_pick)
      scale = camera.drawExtentFor(height_pick, 0.0)
    var
      scene = initScene()
      picked: Selection
    # Five kinds per sample, as many samples as capacity holds, up to eight.
    for i in 0..<min(8, OBJECTS_MAX div 5):
      for m in [POINTS[i], LINES[i], PLANES[i], ⊖LINES[i], ⊖PLANES[i]]:
        picked.toggle scene.addObject(m, "o" & $scene.bound, inkCycled(scene.bound))
    for handle in 0..<scene.bound:
      PLACEMENTS[handle] = toPlacement(scene.geometryAt(handle), scene.anchorOverrideAt(handle))
    template whole: untyped = PLACEMENTS
      ## Read frame's placements in place.

    func isSame(a, b: Placement): bool =
      ## Compare two placements field by field, each position and direction to rounding.
      a.kind == b.kind and a.at =~ b.at and a.toward =~ b.toward and
        a.axes.axis_first =~ b.axes.axis_first and a.axes.axis_second =~ b.axes.axis_second and
        a.axes.normal =~ b.axes.normal

    func isSame(a, b: Option[Position]): bool =
      ## Compare two answers of place, none to none or each position to rounding.
      a.isSome == b.isSome and (a.isNone or a.get =~ b.get)

    # Whole form reads placement handed it, by handle.
    let second = whole[1]
    swap(whole[0], whole[1])
    check placementAt(whole, scene, 0).isSame(second)
    swap(whole[0], whole[1])
    for handle in 0..<scene.bound:
      check placementAt(whole, scene, handle).isSame(placementAt(PlacementsNone(), scene, handle))
      check isBackdropUnder(scene, handle, scale, width_pick, height_pick, whole) ==
          isBackdropUnder(scene, handle, scale, width_pick, height_pick)
    for x in countup(20, width_pick, 60):
      for y in countup(20, height_pick, 60):
        let cursor = ScreenPosition(x: float(x), y: float(y), depth: 0.0)
        check pickAt(
          scene, camera, scale, view_projection, width_pick, height_pick, cursor, whole
        ) == pickAt(scene, camera, scale, view_projection, width_pick, height_pick, cursor)
        for handle in 0..<scene.bound:
          check positionUnderPointerOn(
            scene, handle, camera, scale, width_pick, height_pick, cursor, whole
          ).isSame(
            positionUnderPointerOn(scene, handle, camera, scale, width_pick, height_pick, cursor)
          )
    check aimFor(scene, picked, none(Preview), whole) == aimFor(scene, picked, none(Preview))
    MESHES_SCENE.clearMeshes
    MESHES_SCENE.addLatticesPicked(SCRATCH, scale, scene, picked, whole)
    let count_whole = MESHES_SCENE.ribbons.count
    MESHES_SCENE.clearMeshes
    MESHES_SCENE.addLatticesPicked(SCRATCH, scale, scene, picked)
    check count_whole > 0 and count_whole == MESHES_SCENE.ribbons.count


  test "a reader takes a frame's placements whole by their type, and no other array":
    # Fault: readers took any array of placements.
    #   Walk indexed short one past its end and stopped.
    #   Its length chose whether reader read it or placed each object again (repository issue 970).
    # Domain: short sequence, short array, and sequence of whole length.
    #   Each read in place for its length alone.
    #   Frame's own block is control: every reader takes it.
    let
      camera = cameraFacingOrigin()
      view_projection = camera.initMatrixViewProjection(width_pick / height_pick)
      scale = camera.drawExtentFor(height_pick, 0.0)
      sides = camera.viewSidesFor(camera.eye, camera.frame, width_pick / height_pick, height_pick)
    var
      scene = initScene()
      picked: Selection
      (moved, tween, pointer) = (camera, CameraTween(), none(PointerPick))
      interaction: Interaction
      (short_sequence, whole_sequence) = (newSeq[Placement](1), newSeq[Placement](OBJECTS_MAX))
      short_array: array[1, Placement]
    for i in 0..1:
      picked.toggle scene.addObject(POINTS[i], "o" & $i, inkCycled(i))
    check picked.len == 2

    template checkTaken(held: untyped; is_taken: bool) =
      ## Check that each reader of frame's placements takes `held` exactly where `is_taken`.
      check compiles(held.placeEvery(scene)) == is_taken
      check compiles(held.placeStamped(scene, 0)) == is_taken
      check compiles(reachFar(held, scene)) == is_taken
      check compiles(reachNear(held, scene, sides)) == is_taken
      check compiles(placementAt(held, scene, 1)) == is_taken
      check compiles(isBackdropUnder(scene, 1, scale, width_pick, height_pick, held)) == is_taken
      check compiles(
        pickAt(scene, camera, scale, view_projection, width_pick, height_pick, centre, held)
      ) == is_taken
      check compiles(
        pickNearest(scene, camera, scale, view_projection, width_pick, height_pick, centre, held)
      ) == is_taken
      check compiles(
        positionUnderPointerOn(scene, 1, camera, scale, width_pick, height_pick, centre, held)
      ) == is_taken
      check compiles(
        anchorZoomAt(scene, camera, scale, view_projection, width_pick, height_pick, centre, held)
      ) == is_taken
      check compiles(aimFor(scene, picked, none(Preview), held)) == is_taken
      check compiles(camera.stance.stanceFitted(camera, scene, picked, scale, held)) == is_taken
      check compiles(
        moved.holdFilled(scene, picked, scale, width_pick, height_pick, held)
      ) == is_taken
      check compiles(tween.offerAim(
        moved, scene, picked, none(Preview), scale, width_pick, height_pick, 0.0, 0.35, pointer,
        placed = held,
      )) == is_taken
      check compiles(MESHES_SCENE.addLatticesPicked(SCRATCH, scale, scene, picked, held)) ==
          is_taken
      check compiles(interaction.updateHover(
        scene, camera, scale, view_projection, width_pick, height_pick, held
      )) == is_taken
      check compiles(
        moved.dollyAbout(scene, 0.5, scale, view_projection, width_pick, height_pick, held)
      ) == is_taken
      check compiles(moved.dollyAt(
        scene, 0.5, scale, view_projection, width_pick, height_pick, centre, true, held
      )) == is_taken
      check compiles(interaction.dollyAtCursor(
        moved, scene, 0.5, scale, view_projection, width_pick, height_pick, true, held
      )) == is_taken
      check compiles(gripFingers(
        camera, scene, scale, view_projection, width_pick, height_pick, [centre, centre], true,
        held,
      )) == is_taken

    checkTaken(PLACEMENTS, true)
    checkTaken(short_sequence, false)
    checkTaken(short_array, false)
    checkTaken(whole_sequence, false)


  test "a zoom with a selection anchors only near the depth looked at, and free flight at any":
    # Camera tilted down at origin from ten units.
    #   Point on sight line at one and half orbit distances is anchor.
    #   Point eight off is passed over, and nothing else answers.
    #     World has no ground to fall back on.
    let
      camera = cameraAround(Position(x: 0, y: 0, z: 0), 10.0, Direction(x: 10, y: 0, z: 3))
      view_projection = camera.initMatrixViewProjection(width_pick / height_pick)
      scale = camera.drawExtentFor(height_pick, 0.0)
      eye = camera.eye
    var near = initScene()
    near.addObject(Position(x: -0.5 * eye.x, y: 0, z: -0.5 * eye.z).toMultivector, "p", Ink.Rose)
    let anchor_near = anchorZoomAt(
      near,
      camera,
      scale,
      view_projection,
      width_pick,
      height_pick,
      centre,
    )
    check anchor_near.isSome and abs(anchor_near.get.at.z + 0.5 * eye.z) < 1.0e-6
    var far = initScene()
    far.addObject(Position(x: -7.0 * eye.x, y: 0, z: -7.0 * eye.z).toMultivector, "p", Ink.Rose)
    let anchor_far = anchorZoomAt(
      far,
      camera,
      scale,
      view_projection,
      width_pick,
      height_pick,
      centre,
    )
    check anchor_far.isNone
    # Free flight takes it where it stands: wheel there refers to object under pointer.
    #   Band about distance to pivot would leave it nothing once flight moved on.
    let anchor_free = anchorZoomAt(
      far,
      camera,
      scale,
      view_projection,
      width_pick,
      height_pick,
      centre,
      is_banded = false,
    )
    check anchor_free.isSome and abs(anchor_free.get.at.z + 7.0 * eye.z) < 1.0e-6


  test "a zoom with nothing selected takes the object nearest the eye within a fingertip's reach":
    # Ruling on repository issue 745: objects crowding one spot part as zoom comes in.
    #   So zoom takes nearest eye of them.
    #   Click still takes nearest pointer.
    #   Star 10 pixels off pointer and 1000 units deep; point 50 pixels off and 10 deep.
    let
      camera = cameraFacingOrigin()
      view_projection = camera.initMatrixViewProjection(width_pick / height_pick)
      scale = camera.drawExtentFor(height_pick, 0.0)
      (eye, frame) = camera.sight
    proc placeOff(pixels, depth: float): Position =
      ## Place point `pixels` right of centre on screen, `depth` along sight.
      eye + depth * camera.headingThrough(
        frame, width_pick, height_pick, ScreenPosition(x: centre.x + pixels, y: centre.y)
      )
    var crowd = initScene()
    let
      star = crowd.addObject(placeOff(10.0, 1000.0).toMultivector, "star", Ink.Rose, radius = 0.001)
      near = crowd.addObject(placeOff(50.0, 10.0).toMultivector, "near", Ink.Jade, radius = 0.001)
    check pickNearest(
      crowd, camera, scale, view_projection, width_pick, height_pick, centre
    ) == some(star)
    check pickNearest(
      crowd, camera, scale, view_projection, width_pick, height_pick, centre, rank = Rank.Eye
    ) == some(near)
    let anchor_free = anchorZoomAt(
      crowd, camera, scale, view_projection, width_pick, height_pick, centre, is_banded = false
    )
    check anchor_free.isSome
    check norm(anchor_free.get.at - placeOff(50.0, 10.0).toView(scale.origin)) < 1.0e-9
    # Disc pointer lies inside still beats nearer point beside it: that body is under pointer.
    var under = initScene()
    let planet =
      under.addObject(placeOff(0.0, 100.0).toMultivector, "planet", Ink.Cobalt, radius = 5.0)
    under.addObject(placeOff(50.0, 10.0).toMultivector, "near", Ink.Jade, radius = 0.001)
    check pickNearest(
      under, camera, scale, view_projection, width_pick, height_pick, centre, rank = Rank.Eye
    ) == some(planet)
    # Nothing within fingertip's reach: zoom has nothing to come in to.
    var apart = initScene()
    apart.addObject(placeOff(100.0, 10.0).toMultivector, "apart", Ink.Jade, radius = 0.001)
    check anchorZoomAt(
      apart, camera, scale, view_projection, width_pick, height_pick, centre, is_banded = false
    ).isNone


  test "a zoom from home in the largest demo takes Sol at the middle, and a lone far star aside":
    # Case as found (repository issue 745): pointer at middle of 1200 by 900 frame at home.
    #   Star 4.26 million units out stands 30 px off middle, Sol 53 px off and 19.3 deep.
    #   At (1020, 180) only star 2.04 million units out stands within reach, and zoom takes it.
    #     Solar system is not special.
    # Largest arrangement; reduced-capacity build cannot hold it and skips whole.
    if OBJECTS_MAX < countObjects(ScaleOrrery.high):
      skip()
    else:
      var catalogue = initScene()
      addOrrery(catalogue, ScaleOrrery.high)
      let
        home = initCameraDefault(1200, 900)
        view_home = home.initMatrixViewProjection(1200 / 900)
        scale_home = home.drawExtentFor(900, 0.0)
        middle = ScreenPosition(x: 600.0, y: 450.0, depth: 0.0)
        taken = pickNearest(
          catalogue, home, scale_home, view_home, 1200, 900, middle, rank = Rank.Eye
        )
        anchor_home = anchorZoomAt(
          catalogue, home, scale_home, view_home, 1200, 900, middle, is_banded = false
        )
      check taken.isSome and catalogue.labelAt(taken.get).toText == "sol"
      check anchor_home.isSome
      check depthAlongSight(view_home, anchor_home.get.at) < home.distance + 1.0
      let
        aside = ScreenPosition(x: 1020.0, y: 180.0, depth: 0.0)
        star = pickNearest(
          catalogue, home, scale_home, view_home, 1200, 900, aside, rank = Rank.Eye
        )
        anchor_aside = anchorZoomAt(
          catalogue, home, scale_home, view_home, 1200, 900, aside, is_banded = false
        )
      check star.isSome and catalogue.labelAt(star.get).toText == "L 763-63"
      check anchor_aside.isSome
      check depthAlongSight(view_home, anchor_aside.get.at) > 1.0e6


  test "a zoom takes a point over a line through it, and a near line over a far star":
    # Fault (repository issue 745, on its fix):
    #   Line through planet passed nearest finger's ray just short of planet.
    #   So depth alone took line, and pinch about Earth stopped at line's radius, 0.08 off it.
    #   Objects at about one depth stand at one place, and there point beats line, as click
    #   ranks them. Far star is not at that place, so near line still beats it.
    let
      camera = cameraFacingOrigin()
      view_projection = camera.initMatrixViewProjection(width_pick / height_pick)
      scale = camera.drawExtentFor(height_pick, 0.0)
      (eye, frame) = camera.sight
    proc placeOff(pixels, depth: float): Position =
      ## Place point `pixels` right of centre on screen, `depth` along sight.
      eye + depth * camera.headingThrough(
        frame, width_pick, height_pick, ScreenPosition(x: centre.x + pixels, y: centre.y)
      )
    # Line runs from planet out to 30 px right, 1 unit nearer eye.
    #   Under pointer there, it stands at depth 9, and planet beside it at 10.
    var through = initScene()
    let
      planet = through.addObject(
        placeOff(0.0, 10.0).toMultivector, "planet", Ink.Cobalt, radius = 0.001
      )
      beside = ScreenPosition(x: centre.x + 30.0, y: centre.y)
    through.addObject(
      placeOff(0.0, 10.0).toMultivector ∧ placeOff(30.0, 9.0).toMultivector, "line", Ink.Jade
    )
    check pickNearest(
      through, camera, scale, view_projection, width_pick, height_pick, beside, rank = Rank.Eye
    ) == some(planet)
    # Line across pointer at depth 10, star 10 px off pointer at depth 1000.
    var apart = initScene()
    let line = apart.addObject(
      placeOff(-200.0, 10.0).toMultivector ∧ placeOff(200.0, 10.0).toMultivector, "line", Ink.Jade
    )
    apart.addObject(placeOff(10.0, 1000.0).toMultivector, "star", Ink.Rose, radius = 0.001)
    check pickNearest(
      apart, camera, scale, view_projection, width_pick, height_pick, centre, rank = Rank.Eye
    ) == some(line)


  test "a star is picked where it is drawn, however far out the horizon stands":
    # Fault: horizon past `1 / TOLERANCE_ABS` read star's place as none, and pick passed it
    #   over. Camera 1e8 out stands horizon 1.8e9 off eye.
    let
      camera = cameraFacingOrigin(1.0e8)
      view_projection = camera.initMatrixViewProjection(width_pick / height_pick)
      scale = camera.drawExtentFor(height_pick, 0.0)
      star = Direction(x: -0.96, y: 0.12, z: 0.16).toMultivector
      heading = directionHorizon(star)
    check scale.radiusHorizon > 1.0 / TOLERANCE_ABS
    check heading.isSome
    let cursor = projectToScreen(
      view_projection, width_pick, height_pick, scale.eye + scale.radiusHorizon * heading.get
    )
    var scene = initScene()
    scene.addObject(star, "star", Ink.Rose)
    check pickNearest(
      scene, camera, scale, view_projection, width_pick, height_pick, cursor
    ) == some(0)


  test "a point drawn wide is picked anywhere on its disc, over the plane behind it":
    # Pick radius follows drawn disc.
    #   Sol seen from two of its own radii away spans about 360 pixels of radius on 600-pixel frame.
    #   Cursor anywhere inside picks Sol, not ecliptic disc it stands on.
    #   Two radii, since Sol is its real size, 0.00465.
    # Smallest arrangement; reduced-capacity build cannot hold it and skips whole.
    if OBJECTS_MAX < countObjects(ScaleOrrery.Nearest):
      skip()
    else:
      var scene = initScene()
      addOrrery(scene, ScaleOrrery.Nearest)
      var handle_sol = -1
      for handle in 0..<scene.bound:
        if scene.isAlive(handle) and scene.labelAt(handle).toText == "sol": handle_sol = handle
      check handle_sol >= 0
      let
        camera = cameraAround(
          ORIGIN, 2.0 * scene.radiusAt(handle_sol), Direction(x: 12, y: 15, z: 8)
        )
        view_projection = camera.initMatrixViewProjection(width_pick / height_pick)
        scale = camera.drawExtentFor(height_pick, 0.0)
        pixels_sol =
          radiusPixelsAt(scene.radiusAt(handle_sol), Position(x: 0, y: 0, z: 0), scale.scale)
      check pixels_sol > 300.0
      for offset in [0.0, 100.0, 250.0]:
        let cursor = ScreenPosition(x: centre.x + offset, y: centre.y, depth: 0.0)
        check pickNearest(
          scene, camera, scale, view_projection, width_pick, height_pick, cursor
        ) == some(handle_sol)
      # Well past disc, Sol is no longer answer.
      let outside = ScreenPosition(
        x: centre.x + pixels_sol + RADIUS_PICK_POINT + 1.0,
        y: centre.y,
        depth: 0.0,
      )
      check pickNearest(
        scene, camera, scale, view_projection, width_pick, height_pick, outside
      ) != some(handle_sol)


  test "a point behind a wider disc is not picked through it, and one in front is":
    # Disc hides what is behind it.
    #   Star whose centre is nearer cursor than planet's won on distance.
    #     It won although planet's disc covered it.
    #   Tap meant for planet selected star through it.
    #   Moon in front of same disc is still picked.
    let
      camera = cameraAround(Position(x: 0, y: 0, z: 0), 2.0, Direction(x: 9, y: 0, z: 5))
      view_projection = camera.initMatrixViewProjection(width_pick / height_pick)
      scale = camera.drawExtentFor(height_pick, 0.0)
      frame_camera = camera.frame
      planet = Position(x: 0, y: 0, z: 0)
    check radiusPixelsAt(0.3, planet, scale.scale) > 60.0
    # Depth read off projection is depth along sight axis, what hiding compares.
    #   Relative tolerance: matrix is single precision.
    #     Radius of hundreds of pixels carries its rounding.
    for probe in [planet, Position(x: 1.5, y: -0.7, z: 0.4), Position(x: -3, y: 2, z: 1)]:
      let depth = dot(probe - scale.eye, scale.forward)
      check abs(depthAlongSight(view_projection, probe) - depth) < TOLERANCE_SINGLE * depth
      let pixels = radiusPixelsAt(0.3, probe, scale.scale)
      check abs(
        radiusPixelsAtDepth(0.3, depthAlongSight(view_projection, probe), scale.scale) - pixels,
      ) < TOLERANCE_SINGLE * pixels
    # Star five units past planet, offset so it projects forty pixels off its centre inside disc.
    #   Moon half unit before it, offset same way.
    let
      behind = planet + 5.0 * frame_camera.forward
      star = behind + 40.0 * worldPerPixelAt(behind, scale.scale) * frame_camera.axis_right
      before = planet - 0.5 * frame_camera.forward
      moon = before + 40.0 * worldPerPixelAt(before, scale.scale) * frame_camera.axis_right
    var hidden = initScene()
    hidden.addObject(planet.toMultivector, "planet", Ink.Cobalt, radius = 0.3)
    hidden.addObject(star.toMultivector, "star", Ink.Rose, radius = 0.001)
    let on_star = projectToScreen(view_projection, width_pick, height_pick, star)
    check abs(on_star.x - centre.x - 40.0) < 1.0
    let report_hidden = pickAt(
      hidden, camera, scale, view_projection, width_pick, height_pick, on_star
    )
    check report_hidden.handle == some(0)
    check report_hidden.count_rivals_most == 1  # Hidden star is no rival either.
    var shown = initScene()
    shown.addObject(planet.toMultivector, "planet", Ink.Cobalt, radius = 0.3)
    shown.addObject(moon.toMultivector, "moon", Ink.Rose, radius = 0.02)
    let
      on_moon = projectToScreen(view_projection, width_pick, height_pick, moon)
      report_shown = pickAt(shown, camera, scale, view_projection, width_pick, height_pick, on_moon)
    check report_shown.handle == some(1)
    check report_shown.count_rivals_most == 2  # Planet under moon is still rival to it.
    # Star straight behind moon, on same ray from eye: moon hides it from pick.
    #   Being narrower than fingertip, moon does not hide it from crowd.
    let eye = camera.eye
    var lunar = initScene()
    lunar.addObject(moon.toMultivector, "moon", Ink.Rose, radius = 0.02)
    lunar.addObject(toMultivector(eye + 3.0 * (moon - eye)), "star", Ink.Jade, radius = 0.001)
    check radiusPixelsAt(0.02, moon, scale.scale) < RADIUS_PICK_POINT
    let report_lunar = pickAt(
      lunar, camera, scale, view_projection, width_pick, height_pick, on_moon
    )
    check report_lunar.handle == some(0)
    check report_lunar.count_rivals_most == 2
    # Cursor on disc near its rim, star's centre past rim within pixel reach: planet.
    #   Star used to win on distance to its own centre. Cursor off disc: star.
    let near_rim = behind + 130.0 * worldPerPixelAt(behind, scale.scale) * frame_camera.axis_right
    var rim = initScene()
    rim.addObject(planet.toMultivector, "planet", Ink.Cobalt, radius = 0.3)
    rim.addObject(near_rim.toMultivector, "star", Ink.Rose, radius = 0.001)
    let pixels_planet = radiusPixelsAt(0.3, planet, scale.scale)
    check pixels_planet > 100.0 and pixels_planet < 125.0
    let on_disc = ScreenPosition(x: centre.x + pixels_planet - 5.0, y: centre.y, depth: 0.0)
    check pickNearest(
      rim, camera, scale, view_projection, width_pick, height_pick, on_disc
    ) == some(0)
    let off_disc = ScreenPosition(x: centre.x + pixels_planet + 5.0, y: centre.y, depth: 0.0)
    check pickNearest(
      rim, camera, scale, view_projection, width_pick, height_pick, off_disc
    ) == some(1)
    # Star past disc's edge is picked as ever: nothing covers it there.
    let far = behind + 160.0 * worldPerPixelAt(behind, scale.scale) * frame_camera.axis_right
    var clear = initScene()
    clear.addObject(planet.toMultivector, "planet", Ink.Cobalt, radius = 0.3)
    clear.addObject(far.toMultivector, "star", Ink.Rose, radius = 0.001)
    let on_far = projectToScreen(view_projection, width_pick, height_pick, far)
    check on_far.x - centre.x > radiusPixelsAt(0.3, planet, scale.scale)
    check pickNearest(
      clear, camera, scale, view_projection, width_pick, height_pick, on_far
    ) == some(1)


  test "a pick counts its rivals: two points in reach are two, a point over a plane is one":
    # What touch refuses to drag from; see `interaction.isConstructibleByTouch`.
    #   Rank decides first, so plane under point is no rival to it.
    #   Tilted, so ground plane is seen face on rather than edge on.
    let
      camera = cameraAround(Position(x: 0, y: 0, z: 0), 10.0, Direction(x: 9, y: 0, z: 5))
      view_projection = camera.initMatrixViewProjection(width_pick / height_pick)
      scale = camera.drawExtentFor(height_pick, 0.0)
    var alone = initScene()
    alone.addObject(Position(x: 0, y: 0, z: 0).toMultivector, "p", Ink.Rose)
    alone.addObject(groundPlane(), "ground", Ink.Grid)
    let report_alone = pickAt(
      alone, camera, scale, view_projection, width_pick, height_pick, centre
    )
    check report_alone.handle == some(0)
    check report_alone.count_rivals_most == 1
    # Second point nearly behind first, their dots overlapping.
    #   Still two, and one in front is what is picked.
    #   Dot narrower than fingertip hides other from pick, not from crowd; see pick's hiding rule.
    #   Star field's crowds are exactly such dots.
    var crowd = initScene()
    crowd.addObject(Position(x: 0, y: 0, z: 0).toMultivector, "p", Ink.Rose)
    crowd.addObject(Position(x: 0.05, y: 0, z: 0.05).toMultivector, "q", Ink.Jade)
    crowd.addObject(groundPlane(), "ground", Ink.Grid)
    check radiusPixelsAt(RADIUS_OBJECT_DEFAULT, Position(x: 0, y: 0, z: 0), scale.scale) <
        RADIUS_PICK_POINT
    let report_crowd = pickAt(
      crowd, camera, scale, view_projection, width_pick, height_pick, centre
    )
    check report_crowd.handle == some(1)  # Nearer eye, cursor inside its dot.
    check report_crowd.count_rivals_most == 2
    # Far from both, plane alone answers, as its own single candidate.
    let
      corner = ScreenPosition(x: centre.x + 300.0, y: centre.y + 200.0, depth: 0.0)
      report_plane = pickAt(crowd, camera, scale, view_projection, width_pick, height_pick, corner)
    check report_plane.handle == some(2)
    check report_plane.count_rivals_most == 1
    # Crowd reaches past pick.
    #   Second point inside `RADIUS_CROWD_TOUCH` but outside pick reach is rival, one past
    #   it is not. Placement along camera's own right axis.
    let
      per_pixel = worldPerPixelAt(Position(x: 0, y: 0, z: 0), scale.scale)
      right = camera.frame.axis_right
    for (pixels, rivals) in [(50.0, 2), (100.0, 1)]:
      var apart = initScene()
      apart.addObject(Position(x: 0, y: 0, z: 0).toMultivector, "p", Ink.Rose)
      apart.addObject(toMultivector(Position(x: 0, y: 0, z: 0) + (pixels * per_pixel) * right),
        "q", Ink.Jade)
      let report = pickAt(apart, camera, scale, view_projection, width_pick, height_pick, centre)
      check report.handle == some(0)
      check report.count_rivals_most == rivals
    # Point beside picked line is rival too: finger may have meant it.
    var mixed = initScene()
    mixed.addObject(POINTS[0] ∧ POINTS[1], "l", Ink.Rose)
    mixed.addObject(toMultivector(Position(x: 0, y: 0, z: 0) + (50.0 * per_pixel) * right),
      "q", Ink.Jade)
    let report_mixed = pickAt(
      mixed, camera, scale, view_projection, width_pick, height_pick, centre
    )
    if report_mixed.handle == some(0): check report_mixed.count_rivals_most == 2
    # `pickNearest` is same walk's handle alone.
    check pickNearest(
      crowd, camera, scale, view_projection, width_pick, height_pick, centre
    ) == report_crowd.handle


  test "in a heap of discs, the winner is exact and the rivals are never too few":
    # Fault: pick kept first eight discs walked, narrow ones too, so wide disc after those hid
    #   nothing, and finger on lone planet counted star behind it as rival.
    # Reference hides point by every disc, then by nearest eight alone, which is what pick keeps.
    const count_heaps = 400
    let
      camera = cameraFacingOrigin()
      view_projection = camera.initMatrixViewProjection(width_pick / height_pick)
      scale = camera.drawExtentFor(height_pick, 0.0)
      stance = camera.frame
    var
      generator = initRand(1974)
      (count_exact, count_over) = (0, 0)
    for _ in 0..<count_heaps:
      # Lay points about cursor, deep and shallow, drawn narrow and wide.
      var
        scene = initScene()
        seen: seq[tuple[at: ScreenPosition, depth, distance, radius: float]]
      for _ in 0..<min(OBJECTS_MAX, 24):
        let
          axis = scale.eye + generator.rand(3.0..30.0) * stance.forward
          per_pixel = worldPerPixelAt(axis, scale.scale)
          place = axis + (generator.rand(-60.0..60.0) * per_pixel) * stance.axis_right +
            (generator.rand(-60.0..60.0) * per_pixel) * stance.axis_up
          radius = generator.sample([1.0, 12.0, 20.0, 40.0, 70.0, 100.0]) * per_pixel
          at = projectToScreen(view_projection, width_pick, height_pick, place)
          depth = depthAlongSight(view_projection, place)
        scene.addObject(place.toMultivector, "p", Ink.Rose, radius = radius)
        seen.add((
          at, depth, hypot(at.x - centre.x, at.y - centre.y),
          radiusPixelsAtDepth(radius, depth, scale.scale),
        ))
      # Take winner, and discs that can hide point, nearest first.
      var
        winner = none(int)
        discs: seq[tuple[depth: float; at: ScreenPosition; radius: float]]
      for i, one in seen:
        let is_under = one.distance <= one.radius
        if is_under and one.radius >= RADIUS_PICK_POINT:
          discs.add((one.depth, one.at, one.radius))
        if not is_under and one.distance > RADIUS_PICK_POINT: continue
        if winner.isSome:
          let
            best = seen[winner.get]
            is_under_best = best.distance <= best.radius
          if is_under_best and not is_under: continue
          if is_under == is_under_best and
              (if is_under: one.depth >= best.depth else: one.distance >= best.distance): continue
        winner = some(i)
      discs.sort((a, b) => cmp(a.depth, b.depth))
      # Count rivals that no disc hides, and those that nearest eight leave.
      var counts: array[2, int]
      for one in seen:
        if winner.isNone: break
        if one.distance > max(RADIUS_CROWD_TOUCH, max(RADIUS_PICK_POINT, one.radius)): continue
        for which, count_kept in [len(discs), min(len(discs), HIDERS_MAX)]:
          var is_hidden = false
          for disc in discs[0..<count_kept]:
            if disc.depth < one.depth and
                hypot(one.at.x - disc.at.x, one.at.y - disc.at.y) <= disc.radius:
              is_hidden = true
          if not is_hidden: inc counts[which]
      # Hold pick to both.
      let report = pickAt(scene, camera, scale, view_projection, width_pick, height_pick, centre)
      check report.handle == winner
      check report.count_rivals_most == counts[1]
      check counts[1] >= counts[0]
      if len(discs) <= HIDERS_MAX: inc count_exact else: inc count_over
    check count_exact >= count_heaps div 4
    if OBJECTS_MAX >= 24: check count_over >= count_heaps div 10


  test "point at pivot is picked at screen centre":
    var scene = initScene()
    scene.addObject(Position(x: 0, y: 0, z: 0).toMultivector, "p", Ink.Rose)
    let
      camera = cameraFacingOrigin()
      view_projection = camera.initMatrixViewProjection(width_pick / height_pick)
    check pickNearest(
      scene, camera, camera.drawExtentFor(height_pick, 0.0), view_projection,
      width_pick, height_pick, centre
    ) == some(0)


  test "a point ahead of the eye reads in front and is picked, at every distance to the pivot held":
    # Ring, label, menu and every pick read `isInFront`.
    #   So its floor is camera's own, `DISTANCE_LIMIT_NEAR`.
    #   Pointer pick of star at least radius stands 2.4e-7 off it.
    #   Point as far behind eye reads behind at every one of them.
    for power in -8..3:
      let depth = pow(10.0, float(power))
      var scene = initScene()
      scene.addObject(ORIGIN.toMultivector, "p", Ink.Rose)
      scene.setRadius(0, RADIUS_OBJECT_LEAST)
      let
        camera = cameraFacingOrigin(depth)
        view_projection = camera.initMatrixViewProjection(width_pick / height_pick)
        behind = Position(x: 2.0 * depth, y: 0.0, z: 0.0)
      check projectToScreen(view_projection, width_pick, height_pick, ORIGIN).isInFront
      check not projectToScreen(view_projection, width_pick, height_pick, behind).isInFront
      check pickNearest(
        scene, camera, camera.drawExtentFor(height_pick, 0.0), view_projection,
        width_pick, height_pick, centre
      ) == some(0)


  test "a position reads in front from its depth alone exactly where its projection does":
    # Plane's outline tests every point of its circle by depth, and projects only those it keeps.
    #   One spelling of depth serves both, so both read same bits.
    #   Camera looks along no axis, so each term of depth's sum is nonzero, and their order shows.
    #   Held at every distance above, over sample places and over places straddling near floor.
    const steps_floor = [-1.0e-12, -2.0e-13, -1.0e-13, -5.0e-14, 0.0, 5.0e-14, 1.0e-13, 1.0e-12]
    let
      out_to = Direction(x: 0.8, y: 0.5, z: 0.3)
      out_unit = (1.0 / norm(out_to)) * out_to
    for power in -8..3:
      let
        depth = pow(10.0, float(power))
        camera = cameraAround(ORIGIN, depth, out_to)
        view_projection = camera.initMatrixViewProjection(width_pick / height_pick)
      var
        places = @PLACES
        (count_front, count_behind) = (0, 0)
      for step in steps_floor:
        let place = ORIGIN + (depth - DISTANCE_LIMIT_NEAR + step) * out_unit
        if view_projection.isInFront(place): inc count_front else: inc count_behind
        places.add place
      check count_front > 0 and count_behind > 0
      for place in places:
        let screen = projectToScreen(view_projection, width_pick, height_pick, place)
        check view_projection.isInFront(place) == screen.isInFront
        check depthAlongSight(view_projection, place) == screen.depth

    # Hold place standing on floor itself, which reads behind: view along world's -z from origin.
    #   Depth there is `-z`, bit for bit, as each other term of its row is zero.
    let
      on_axes = initMatrixProjection(60.0, 1.5, 0.1) * initMatrixView(
        ORIGIN,
        FrameCamera(
          axis_right: Direction(x: 1, y: 0, z: 0),
          axis_up: Direction(x: 0, y: 1, z: 0),
          forward: Direction(x: 0, y: 0, z: -1),
        ),
      )
      on_floor = Position(x: 0.3, y: -0.2, z: -DISTANCE_LIMIT_NEAR)
    check depthAlongSight(on_axes, on_floor) == DISTANCE_LIMIT_NEAR
    check not on_axes.isInFront(on_floor)
    check not projectToScreen(on_axes, width_pick, height_pick, on_floor).isInFront


  test "cursor far from every object picks nothing":
    var scene = initScene()
    scene.addObject(Position(x: 0, y: 0, z: 0).toMultivector, "p", Ink.Rose)
    let
      camera = cameraFacingOrigin()
      view_projection = camera.initMatrixViewProjection(width_pick / height_pick)
      corner = ScreenPosition(x: 5.0, y: 5.0, depth: 0.0)
    check pickNearest(
      scene, camera, camera.drawExtentFor(height_pick, 0.0), view_projection,
      width_pick, height_pick, corner
    ).isNone


  test "hidden object is never picked":
    var scene = initScene()
    scene.addObject(Position(x: 0, y: 0, z: 0).toMultivector, "p", Ink.Rose)
    scene.setVisible(0, false)
    let
      camera = cameraFacingOrigin()
      view_projection = camera.initMatrixViewProjection(width_pick / height_pick)
    check pickNearest(
      scene, camera, camera.drawExtentFor(height_pick, 0.0), view_projection,
      width_pick, height_pick, centre
    ).isNone


  test "line through pivot is picked at screen centre":
    var scene = initScene()
    let axis_z =
      Position(x: 0, y: 0, z: -1).toMultivector ∧ Position(x: 0, y: 0, z: 1).toMultivector
    scene.addObject(axis_z, "axis_z", Ink.Jade)
    let
      camera = cameraFacingOrigin()
      view_projection = camera.initMatrixViewProjection(width_pick / height_pick)
    check pickNearest(
      scene, camera, camera.drawExtentFor(height_pick, 0.0), view_projection,
      width_pick, height_pick, centre
    ) == some(0)


  test "a line's attitude is picked over the line it came from":
    # Attitude of line is horizon point.
    #   `tessellate.addLine` runs line out to *exactly* where `addPoint` draws that attitude.
    #     It does so "with no gap".
    #   So two overlap on screen precisely and ranking is what has to separate them.
    #   Points outrank lines, so star must win.
    #   It did not: `pickNearest` built its `DrawExtent` fieldwise.
    #     That left `scale.eye_point` zero multivector.
    #     So `anchorFor` answered none for every horizon point.
    #     Whole branch was skipped before anything could be ranked.
    let
      camera = cameraFacingOrigin()
      view_projection = camera.initMatrixViewProjection(width_pick / height_pick)
      frame_camera = camera.frame
    # Running away from eye but tilted off sight line, so line is streak rather than dot.
    #   And its vanishing point stands clear of screen's middle.
    let heading = normalize(frame_camera.forward + 0.3 * Direction(x: 0, y: 0, z: 1))
    check heading.isSome
    let
      line = ORIGIN_WORLD.toMultivector ∧ toMultivector(ORIGIN_WORLD + heading.get)
      star = attitude(line)
    check isHorizon(star)

    # Where star is actually drawn, asked of same proc drawing asks.
    let place = anchorFor(star, camera.drawExtentFor(height_pick, 0.0))
    check place.isSome
    let screen = projectToScreen(view_projection, width_pick, height_pick, place.get)
    check screen.isInFront
    let at = ScreenPosition(x: screen.x, y: screen.y, depth: 0.0)

    # Line alone is picked there.
    #   Without this, case would pass on cursor that simply misses line.
    #   That would prove nothing about which of two wins.
    var scene_line = initScene()
    scene_line.addObject(line, "L", Ink.Jade)
    check pickNearest(
      scene_line, camera, camera.drawExtentFor(height_pick, 0.0), view_projection,
      width_pick, height_pick, at
    ) ==
      some(0)

    # With both in scene, star takes it.
    var scene = initScene()
    scene.addObject(line, "L", Ink.Jade)
    scene.addObject(star, "att", Ink.Cobalt)
    check pickNearest(
      scene, camera, camera.drawExtentFor(height_pick, 0.0), view_projection,
      width_pick, height_pick, at
    ) == some(1)


  test "point pick radius tolerates cursor imprecision, not unlimited slack":
    var scene = initScene()
    scene.addObject(Position(x: 0, y: 0, z: 0).toMultivector, "p", Ink.Rose)
    let
      camera = cameraFacingOrigin()
      view_projection = camera.initMatrixViewProjection(width_pick / height_pick)
    # Point itself projects exactly to centre.
    #   Offsetting cursor instead of point is what actually exercises radius bound.
    let
      near = ScreenPosition(x: centre.x + RADIUS_PICK_POINT - 1.0, y: centre.y, depth: 0.0)
      far = ScreenPosition(x: centre.x + RADIUS_PICK_POINT + 1.0, y: centre.y, depth: 0.0)
    check pickNearest(
      scene, camera, camera.drawExtentFor(height_pick, 0.0), view_projection,
      width_pick, height_pick, near
    ) == some(0)
    check pickNearest(
      scene, camera, camera.drawExtentFor(height_pick, 0.0), view_projection,
      width_pick, height_pick, far
    ).isNone


  test "line pick radius tolerates cursor imprecision, not unlimited slack":
    var scene = initScene()
    let axis_z =
      Position(x: 0, y: 0, z: -1).toMultivector ∧ Position(x: 0, y: 0, z: 1).toMultivector
    scene.addObject(axis_z, "axis_z", Ink.Jade)
    let
      camera = cameraFacingOrigin()
      view_projection = camera.initMatrixViewProjection(width_pick / height_pick)
      near = ScreenPosition(x: centre.x + RADIUS_PICK_LINE - 1.0, y: centre.y, depth: 0.0)
      far = ScreenPosition(x: centre.x + RADIUS_PICK_LINE + 1.0, y: centre.y, depth: 0.0)
    check pickNearest(
      scene, camera, camera.drawExtentFor(height_pick, 0.0), view_projection,
      width_pick, height_pick, near
    ) == some(0)
    check pickNearest(
      scene, camera, camera.drawExtentFor(height_pick, 0.0), view_projection,
      width_pick, height_pick, far
    ).isNone


  test "point wins a tie over a line through it":
    var scene = initScene()
    let axis_z =
      Position(x: 0, y: 0, z: -1).toMultivector ∧ Position(x: 0, y: 0, z: 1).toMultivector
    scene.addObject(axis_z, "axis_z", Ink.Jade)  # Index 0: line, passes straight through origin.
    scene.addObject(Position(x: 0, y: 0, z: 0).toMultivector, "p", Ink.Rose)  # Index 1: point.
    let
      camera = cameraFacingOrigin()
      view_projection = camera.initMatrixViewProjection(width_pick / height_pick)
    check pickNearest(
      scene, camera, camera.drawExtentFor(height_pick, 0.0), view_projection,
      width_pick, height_pick, centre
    ) == some(1)


  test "line wins a tie over a plane behind it":
    var scene = initScene()
    let facing = (
      Position(x: 0, y: -3, z: -3).toMultivector ∧
      Position(x: 0, y: 3, z: -3).toMultivector ∧
      Position(x: 0, y: 0, z: 3).toMultivector
    )
    let axis_z =
      Position(x: 0, y: 0, z: -1).toMultivector ∧ Position(x: 0, y: 0, z: 1).toMultivector
    scene.addObject(facing, "facing", Ink.Olive)  # Index 0: plane, spans view straight on.
    scene.addObject(axis_z, "axis_z", Ink.Jade)  # Index 1: line, passes straight through origin.
    let
      camera = cameraFacingOrigin()
      view_projection = camera.initMatrixViewProjection(width_pick / height_pick)
    check pickNearest(
      scene, camera, camera.drawExtentFor(height_pick, 0.0), view_projection,
      width_pick, height_pick, centre
    ) == some(1)


  test "point wins a tie over a plane behind it":
    var scene = initScene()
    let facing = (
      Position(x: 0, y: -3, z: -3).toMultivector ∧
      Position(x: 0, y: 3, z: -3).toMultivector ∧
      Position(x: 0, y: 0, z: 3).toMultivector
    )
    scene.addObject(facing, "facing", Ink.Olive)  # Index 0: plane, spans view straight on.
    scene.addObject(Position(x: 0, y: 0, z: 0).toMultivector, "p", Ink.Rose)  # Index 1: point.
    let
      camera = cameraFacingOrigin()
      view_projection = camera.initMatrixViewProjection(width_pick / height_pick)
    check pickNearest(
      scene, camera, camera.drawExtentFor(height_pick, 0.0), view_projection,
      width_pick, height_pick, centre
    ) == some(1)


  test "plane misses where its sight ray lands outside the drawn rim":
    # Window corner is widest angle any ray reaches, off sight axis.
    #   Camera stands far enough back (30 units, against `EXTENT_PLANE_F` of 8).
    #     So corner ray's own diagonal reach lands well outside drawn rim's fixed radius.
    #       That radius stays fixed regardless of how far back camera stands.
    #   Centre ray still lands on support point well within it.
    var scene = initScene()
    let facing = (
      Position(x: 0, y: -3, z: -3).toMultivector ∧
      Position(x: 0, y: 3, z: -3).toMultivector ∧
      Position(x: 0, y: 0, z: 3).toMultivector
    )
    scene.addObject(facing, "facing", Ink.Olive)
    let
      camera = cameraFacingOrigin(distance = 30.0)
      view_projection = camera.initMatrixViewProjection(width_pick / height_pick)
    check pickNearest(
      scene, camera, camera.drawExtentFor(height_pick, 0.0), view_projection,
      width_pick, height_pick, centre
    ) == some(0)
    for (label, corner_x, corner_y) in [
      ("top-left corner", 0.0, 0.0),
      ("bottom-right corner", float(width_pick), float(height_pick)),
    ]:
      let cursor = ScreenPosition(x: corner_x, y: corner_y, depth: 0.0)
      check pickNearest(
        scene, camera, camera.drawExtentFor(height_pick, 0.0), view_projection,
        width_pick, height_pick, cursor
      ).isNone


  test "the disc broad phase never rejects a cursor over its sphere, at every size and nearness":
    # Untested over whole domain (repository issue 970): one disc, from one distance.
    #   Here sphere spans three decades of radius.
    #   Eye stands from just outside it to ten thousand radii off, and centre falls off axis.
    #   So bound is held where it is loosest.
    for i in 0..<4:
      let centre = PLACES[i]
      for radius in [1.0e-3, 1.0, 30.0]:
        for ratio in [1.01, 3.0, 1.0e4]:
          for out_to in [
            Direction(x: 1, y: 0, z: 0), Direction(x: 6, y: 8, z: 4), Direction(x: -6, y: 5, z: -6),
          ]:
            let
              pivot = centre + Direction(x: 0.3 * radius * ratio, y: -0.2 * radius * ratio, z: 0)
              camera = cameraAround(pivot, radius * ratio, out_to)
              view_projection = camera.initMatrixViewProjection(width_pick / height_pick)
              tangent = camera.drawExtentFor(height_pick, 0.0).tangent_half_view
              (eye, forward) = (camera.eye, camera.frame.forward)
            for a in 0..<12:
              for b in 0..6:
                let
                  (theta, phi) = (float(a) * TAU / 12.0, float(b) * PI / 6.0)
                  on_sphere = Position(
                    x: centre.x + radius * sin(phi) * cos(theta),
                    y: centre.y + radius * sin(phi) * sin(theta),
                    z: centre.z + radius * cos(phi),
                  )
                if dot(on_sphere - eye, forward) <= 0.0: continue
                let cursor = projectToScreen(view_projection, width_pick, height_pick, on_sphere)
                check not isBeyondDisc(
                  view_projection, width_pick, height_pick, tangent, centre, radius, cursor
                )
      # Eye inside sphere: every pixel may hold disc, so phase lets every cursor through.
      let
        camera = cameraAround(centre, 0.5, Direction(x: 6, y: 8, z: 4))
        view_projection = camera.initMatrixViewProjection(width_pick / height_pick)
        tangent = camera.drawExtentFor(height_pick, 0.0).tangent_half_view
      check not isBeyondDisc(
        view_projection, width_pick, height_pick, tangent,
        camera.eye + Direction(x: 0.1, y: 0, z: 0), 1.0, ScreenPosition(x: 0.0, y: 0.0, depth: 0.0),
      )


  test "the disc broad phase never rejects a cursor over the disc's own sphere":
    # `isBeyondDisc` may only skip meet meet would refuse.
    #   Every point of sphere bounding disc projects onto cursor phase must let through.
    #   Sampled over fixed grid of directions, from cameras facing and oblique to disc.
    let centre = Position(x: 1.5, y: -2.0, z: 0.5)
    for out_to in [
      Direction(x: 1, y: 0, z: 0), Direction(x: 6, y: 8, z: 4), Direction(x: -6, y: 5, z: -6),
    ]:
      let
        camera = cameraAround(ORIGIN, 30.0, out_to)
        view_projection = camera.initMatrixViewProjection(width_pick / height_pick)
        tangent = camera.drawExtentFor(height_pick, 0.0).tangent_half_view
      for i in 0..<24:
        for j in 0..12:
          let
            (theta, phi) = (float(i) * TAU / 24.0, float(j) * PI / 12.0)
            on_sphere = Position(
              x: centre.x + EXTENT_PLANE_F * sin(phi) * cos(theta),
              y: centre.y + EXTENT_PLANE_F * sin(phi) * sin(theta),
              z: centre.z + EXTENT_PLANE_F * cos(phi),
            )
            cursor = projectToScreen(view_projection, width_pick, height_pick, on_sphere)
          check not isBeyondDisc(
            view_projection,
            width_pick,
            height_pick,
            tangent,
            centre,
            EXTENT_PLANE_F,
            cursor,
          )
      # And phase is not inert: window's corner is well clear of disc this far off.
      let corner = ScreenPosition(x: 0.0, y: 0.0, depth: 0.0)
      check isBeyondDisc(
        view_projection,
        width_pick,
        height_pick,
        tangent,
        centre,
        EXTENT_PLANE_F,
        corner,
      )


  test "a plane is picked from either side of it, whichever way its normal points":
    # **Regression case for shipped fault**.
    #   Plane's hit test read depth of raw `ray ∨ plane` meet.
    #     Its weight carries which side ray crossed from, not where crossing is.
    #   `unitize` divides by that weight's *norm* and so keeps its sign.
    #   `depthAgainst` is linear in its point.
    #   So every plane met from behind its own normal reported its distance ahead of eye negated.
    #     It was read as standing behind eye.
    #     It went unpickable at every pixel of disc it was plainly drawn at.
    #   Measured on built page:
    #     Plane joined from three of opening scene's own points could not be picked.
    #       That held anywhere on 900x800 canvas, so no drag could reach one.
    #     Ground plane, whose normal happens to face eye, picked fine and hid fault.
    #   Held from both sides of one plane rather than on one built to fail.
    #     Pair is what makes *sign* subject, and either alone passes on coin flip.
    for facing in [1.0, -1.0]:
      var scene = initScene()
      # Three points spanning `x = 0`. Ordered by `facing`, so two runs differ in
      #   nothing but orientation of very same plane.
      let corners = [
        Position(x: 0, y: -3 * facing, z: -3).toMultivector,
        Position(x: 0, y: 3 * facing, z: -3).toMultivector,
        Position(x: 0, y: 0, z: 3).toMultivector,
      ]
      scene.addObject(corners[0] ∧ corners[1] ∧ corners[2], "spanning", Ink.Olive)
      let
        camera = cameraFacingOrigin()
        view_projection = camera.initMatrixViewProjection(width_pick / height_pick)
      check pickNearest(
        scene,
        camera,
        camera.drawExtentFor(height_pick, 0.0),
        view_projection,
        width_pick,
        height_pick,
        centre,
      ) == some(0)


  test "a plane a camera stands millionths off is picked, and found under the pointer":
    # Hit stands at camera's own distance to pivot, under millionth yet over camera's floor.
    #   In front is judged against hit's own reach from eye, so it reads in front.
    #   Plane as far behind eye answers neither.
    let corners = [
      Position(x: 0, y: -3, z: -3).toMultivector,
      Position(x: 0, y: 3, z: -3).toMultivector,
      Position(x: 0, y: 0, z: 3).toMultivector,
    ]
    for power in -8 .. -7:
      let depth = pow(10.0, float(power))
      var (scene, behind) = (initScene(), initScene())
      scene.addObject(corners[0] ∧ corners[1] ∧ corners[2], "spanning", Ink.Olive)
      let shift = Direction(x: 2.0 * depth, y: 0.0, z: 0.0).toMultivector
      behind.addObject(
        (corners[0] + shift) ∧ (corners[1] + shift) ∧ (corners[2] + shift), "behind", Ink.Olive
      )
      let
        camera = cameraFacingOrigin(depth)
        view_projection = camera.initMatrixViewProjection(width_pick / height_pick)
        scale = camera.drawExtentFor(height_pick, 0.0)
      check pickNearest(
        scene, camera, scale, view_projection, width_pick, height_pick, centre
      ) == some(0)
      let under = positionUnderPointerOn(scene, 0, camera, scale, width_pick, height_pick, centre)
      check under.isSome
      check norm(under.get - ORIGIN) <= 1.0e-3 * depth
      check pickNearest(
        behind, camera, scale, view_projection, width_pick, height_pick, centre
      ).isNone
      check positionUnderPointerOn(behind, 0, camera, scale, width_pick, height_pick, centre).isNone


  test "nearer plane wins over a farther one behind it":
    # Eye sits at (10, 0, 0) looking toward origin along `-x`.
    #   So plane at `x = 6` stands nearer eye (distance 4) than one at `x = 3` (distance 7).
    var scene = initScene()
    let far_plane = (
      Position(x: 3, y: -3, z: -3).toMultivector ∧
      Position(x: 3, y: 3, z: -3).toMultivector ∧
      Position(x: 3, y: 0, z: 3).toMultivector
    )
    let near_plane = (
      Position(x: 6, y: -3, z: -3).toMultivector ∧
      Position(x: 6, y: 3, z: -3).toMultivector ∧
      Position(x: 6, y: 0, z: 3).toMultivector
    )
    scene.addObject(far_plane, "far", Ink.Olive)  # Index 0.
    scene.addObject(near_plane, "near", Ink.Cobalt)  # Index 1.
    let
      camera = cameraFacingOrigin()
      view_projection = camera.initMatrixViewProjection(width_pick / height_pick)
    check pickNearest(
      scene, camera, camera.drawExtentFor(height_pick, 0.0), view_projection,
      width_pick, height_pick, centre
    ) == some(1)
