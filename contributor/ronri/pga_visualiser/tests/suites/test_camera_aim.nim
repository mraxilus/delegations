## Run `Camera Aim` suite: one module of shared suite, which `../suites.nim` imports in order.

{.experimental: "strictFuncs".}

import ./fixtures


func comeIn(camera: var Camera, step: float) =
  ## Carry eye `step` units along sight toward pivot, which stands; back out where negative.
  ##   Through `dolly`, for checks that place camera inside or outside fit.
  ##     Key flight now carries pivot along, and these want it held.
  camera.dolly((camera.distance - step) / camera.distance)



suite "Camera Aim":
  const
    (width_aim, height_aim) = (1440, 900)  #  Set frame centred box is measured in.
    out_to_aim = [
      Direction(x: 3, y: 0, z: -2),
      Direction(x: 5, y: 0, z: 1),
      Direction(x: 4, y: 0, z: 5),
      Direction(x: 17, y: 14, z: -15),
      Direction(x: 12, y: 10, z: 3),
      Direction(x: 6, y: 5, z: 10),
      Direction(x: -1, y: 25, z: -17),
      Direction(x: -1, y: 25, z: 5),
      Direction(x: -1, y: 22, z: 28),
      Direction(x: -10, y: 9, z: -9),
      Direction(x: -11, y: 10, z: 3),
      Direction(x: -9, y: 8, z: 15),
      Direction(x: -19, y: 1, z: -13),
      Direction(x: -19, y: 1, z: 4),
      Direction(x: -18, y: 1, z: 23),
    ]
      ## Sweep framing rule over eyes standing off origin along these directions.
      ##   Swept, not sampled at one camera.
      ##     Rule about screen geometry can pass single-orientation check.
      ##     It can yet be plainly wrong from camera nobody looked from.
      ##   Five bearings round world up, each from below, just above and steeply above.
    out_to_aim_low = [
      Direction(x: 5, y: 0, z: 1),
      Direction(x: 12, y: 10, z: 3),
      Direction(x: -1, y: 25, z: 5),
      Direction(x: -11, y: 10, z: 3),
      Direction(x: -19, y: 1, z: 4),
    ]
      ## Sweep same five bearings, from just above.
    out_to_aim_raised = [
      Direction(x: 10, y: 0, z: 3),
      Direction(x: 12, y: 10, z: 5),
      Direction(x: -1, y: 26, z: 8),
      Direction(x: -12, y: 11, z: 5),
      Direction(x: -19, y: 1, z: 6),
    ]
      ## Sweep same five bearings, from little higher.
    share_pivot_off_max = 1.0e-6
      #  Hold pivot of settled pick this share of distance to pivot off object picked, at most.
      #    Pick that missed by rounding far out stood it 2.7e-2 off, and star swung 15 px.

  proc marginsCentred(): (float, float) =
    ## Measure how far in centred box begins, across and down, in this suite's frame.
    ##   Read out of `camera.reachCentred` rather than written again here.
    ##     So case checking something *against* box cannot come to disagree with box.
    let (reach_across, reach_down) = reachCentred(width_aim, height_aim, 0.0)
    (0.5 * (float(width_aim) - reach_across), 0.5 * (float(height_aim) - reach_down))


  proc stanceAim(out_to: Direction): Camera =
    ## Build camera 12 units off origin along `out_to`, facing it, for sweeps below.
    cameraAround(ORIGIN, 12.0, out_to)

  proc initScenePicked(objects: varargs[Multivector]): (Scene, Selection) =
    ## Build scene holding exactly these objects, with every one of them picked.
    var (scene, picked) = (initScene(), Selection())
    for m in objects:
      picked.toggle scene.addObject(m, "m", Ink.Rose)
    (scene, picked)

  proc offerAim(
    tween: var CameraTween;
    camera: var Camera;
    scene: Scene;
    picked: Selection;
    staged: Option[Preview];
    scale: DrawExtent;
    width, height: int;
    now, duration: float;
  ) =
    ## Offer with no pointer pick, as list and keyboard picks do.
    ##   Overload for cases about framing rule alone; pointer rule's cases pass their own.
    var pointer = none(PointerPick)
    tween.offerAim(camera, scene, picked, staged, scale, width, height, now, duration, pointer)

  proc framedFor(scene: Scene, picked: Selection, camera: Camera): CameraStance =
    ## Resolve where framing rule puts camera for whole selection.
    let aim = aimFor(scene, picked, none(Preview))
    check aim.isSome
    stanceFor(aim.get, camera, width_aim, height_aim)


  test "on screen is not in view: the box is two thirds of the frame, not all of it":
    # What whole rule rests on. Object clinging to edge is visible without
    #   being what view is about, and this is case that says so.
    let
      point = Position(x: 9.0, y: -7.0, z: 4.0).toMultivector
      camera = stanceAim(Direction(x: -1, y: 25, z: 5))
      at = projectToScreen(
        camera.initMatrixViewProjection(width_aim / height_aim),
        width_aim,
        height_aim,
        anchorFor(point, camera.drawExtentFor(height_aim, 0.0)).get,
      )
    check at.isInFront
    check at.x >= 0.0 and at.x <= float(width_aim)  # On screen ...
    check at.y >= 0.0 and at.y <= float(height_aim)
    check at.y < 0.5 * (1.0 - FRACTION_VIEW_CENTRED) * float(height_aim)  # ... above box.
    check not isShownCentrally(point, camera, width_aim, height_aim)


  proc offsetFromPivot(camera: Camera; across, down: float): Multivector =
    ## Build point standing off camera's own pivot, sideways and downward.
    ##   By these fractions of its orbit distance, i.e. by those tangents from sight axis.
    ##     That holds since offsets are square to it and so leave depth alone.
    let axes = camera.frame
    toMultivector(
      camera.pivot + (across * camera.distance) * axes.axis_right -
      (down * camera.distance) * axes.axis_up,
    )


  test "a wider window does not widen what counts as in view":
    # Defect box's shape exists to prevent.
    #   Field of view is vertical, so fraction of frame's *width* is `aspect` times as much world.
    #   On shipped build box reached 23.9 degrees off sight axis across 1440x900 window.
    #     That was against 15.4 down, and 7.3 across 390x844 phone.
    #   Picking object on desktop therefore almost never moved camera, which is whole complaint.
    #   Every width from square to twice height now returns one verdict.
    for out_to in out_to_aim:
        let camera = stanceAim(out_to)
        for step in 1..12:
          let
            place = offsetFromPivot(camera, 0.06 * float(step), 0.0)
            verdict = isShownCentrally(place, camera, height_aim, height_aim)
          for width in [height_aim, 1200, width_aim, 2 * height_aim]:
            check isShownCentrally(place, camera, width, height_aim) == verdict


  test "the box never reaches further across than it reaches down":
    # Property that makes one above true of *every* frame rather than of wide ones only.
    #   Tall frame keeps its own narrower reach across.
    #     Phone held upright is deliberately left as it was.
    #   So rule is implication, not equality.
    for (width, height) in [(height_aim, height_aim), (width_aim, height_aim), (390, 844)]:
      for out_to in out_to_aim_low:
        let camera = stanceAim(out_to)
        for step in 1..14:
          let reach = 0.06 * float(step)
          if isShownCentrally(offsetFromPivot(camera, reach, 0.0), camera, width, height):
            check isShownCentrally(offsetFromPivot(camera, 0.0, reach), camera, width, height)


  test "on a wide frame the box is as far across as it is down, to the pixel":
    # Kind itself, measured rather than asserted.
    #   Walk point out sideways until it leaves box and check where it went.
    #   Edge stands at frame's *height*, not its width, less room drawn dot takes.
    #     That is 300 px from middle of 1440x900 frame rather than 480.
    let camera = stanceAim(Direction(x: 1, y: 0, z: 0))
    let
      edge_measured = 0.5 * FRACTION_VIEW_CENTRED * float(height_aim) - INSET_POINT_SHOWN
      edge_by_width = 0.5 * FRACTION_VIEW_CENTRED * float(width_aim) - INSET_POINT_SHOWN
    var reach_last = 0.0
    for step in 1..2000:
      let reach = 0.001 * float(step)
      if not isShownCentrally(
        offsetFromPivot(camera, reach, 0.0), camera, width_aim, height_aim
      ): break
      reach_last = reach
    # Back out of tangent sweep stopped at into pixels it stands for.
    let edge_found = reach_last * 0.5 * float(height_aim) /
        tan(0.5 * degToRad(camera.degrees_field_of_view))
    check abs(edge_found - edge_measured) < 2.0
    check abs(edge_found - edge_by_width) > 100.0


  test "a point and a plane have to fit inside the box; a line only to cross it":
    # Two criteria, stated apart, and split follows what each shape is *drawn* at.
    #   Line runs out to horizon, which moves with camera.
    #     So demanding it fit would demand camera pulled back until it was speck.
    #   Plane's disc is fixed `EXTENT_PLANE_F` across whatever camera does.
    #     So it is thing frame can hold.
    let camera = stanceAim(Direction(x: 5, y: 0, z: 1))
    let
      far_away = Position(x: 26.0, y: 0.0, z: 0.0)
      near_middle = Position(x: 0.0, y: 0.0, z: 0.4)
    let
      point = far_away.toMultivector
      line = far_away.toMultivector ∧ near_middle.toMultivector
      plane = far_away.toMultivector ∧ near_middle.toMultivector ∧
          Position(x: 0.0, y: 1.0, z: 0.4).toMultivector
    # All three reach that same far point; line alone is in view for merely doing so.
    check not isShownCentrally(point, camera, width_aim, height_aim)
    check isShownCentrally(line, camera, width_aim, height_aim)
    check not isShownCentrally(plane, camera, width_aim, height_aim)


  test "a previewed construction carries where it is drawn and what it came from":
    # One statement of construction not yet committed.
    #   Drag's own rubber-band answer and both apply pickers share it.
    #   Line joined with point is case that exercises every field at once:
    #     It makes plane.
    #     That plane's disc is centred on construction's own point.
    #     It is not centred on its closest approach to origin.
    var (scene, picked) = (initScene(), Selection())
    let
      line = GENERAL_FIRST[1]
      point = GENERAL_SECOND[0]
      handle_line = scene.addObject(line, "L", Ink.Rose)
      handle_point = scene.addObject(point, "p", Ink.Rose)
    let previewed = scene.previewApplying(Operation.Wedge, handle_line, handle_point)
    check previewed.get.geometry =~ applyOperation(Operation.Wedge, line, point)
    check previewed.get.operands == some((handle_line, handle_point))
    check previewed.get.anchor.get =~
        creationAnchor(Operation.Wedge, line, point, previewed.get.geometry).get
    check not (previewed.get.anchor.get =~ positionAnchor(previewed.get.geometry).get)

    # Nothing drawable, nothing previewed.
    #   One test covers pair of wrong grades and pair already lying on each other alike.
    check scene.previewApplying(Operation.WedgeAnti, handle_point, handle_point).isNone
    # And nothing at all where picker is left open across delete.
    scene.removeObject(handle_point)
    check scene.previewApplying(Operation.Wedge, handle_line, handle_point).isNone

    # Edit session's own staged geometry is same type with neither field.
    #   That is what keeps it out of framing rule below.
    check previewStaging(line, RADIUS_OBJECT_DEFAULT).anchor.isNone
    check previewStaging(line, RADIUS_OBJECT_DEFAULT).operands.isNone
    # Preview of point under edit is drawn at session's own radius, not default.
    check previewStaging(line, 0.03).radius == 0.03
    discard picked


  test "a staged preview is framed with the operands it names; an edit stands alone":
    # What reader is judging when picker previews operation is *result beside its inputs*.
    #   Plane that fits frame while two points that made it sit off edge answers nothing.
    #   Edit session is opposite case and must stay that way.
    #     Its staged geometry replaces very object it would be framed against.
    var scene = initScene()
    let
      handle_first = scene.addObject(
        Position(x: 16.0, y: -13.0, z: 4.0).toMultivector, "m", Ink.Rose
      )
      handle_second = scene.addObject(
        Position(x: -12.0, y: 14.0, z: -6.0).toMultivector, "n", Ink.Rose
      )
    let staged = scene.previewApplying(Operation.Wedge, handle_first, handle_second)
    check staged.isSome
    for out_to in out_to_aim:
        let
          camera = stanceAim(out_to)
          aim = aimFor(scene, Selection(), staged)
          framed = camera.placed(stanceFor(aim.get, camera, width_aim, height_aim))
        check isShownAll(scene, Selection(), staged, framed, width_aim, height_aim)
        # Each operand by name, not merely "everything watched" -- that is property.
        for handle in [handle_first, handle_second]:
          check isShownCentrally(
            scene.geometryAt(handle),
            framed,
            width_aim,
            height_aim,
            scene.anchorOverrideAt(handle),
          )
        # Two points that far apart cannot both be framed by panning alone.
        check framed.distance > camera.distance

    # Edit-session case, over same pair: staging one of those points names no operands.
    #   So other is left out and no pull-back is owed.
    let
      alone = some(previewStaging(scene.geometryAt(handle_first), RADIUS_OBJECT_DEFAULT))
      camera = stanceAim(Direction(x: 12, y: 10, z: 3))
      aim = aimFor(scene, Selection(), alone)
      framed = camera.placed(stanceFor(aim.get, camera, width_aim, height_aim))
    check isShownAll(scene, Selection(), alone, framed, width_aim, height_aim)
    check framed.distance == camera.distance
    check not isShownCentrally(scene.geometryAt(handle_second), framed, width_aim, height_aim)


  test "a plane is centred by its middle and bounded by its rim, against two bounds":
    # Two questions disc's own size forces apart.
    #   Its centre says whether plane is what view is about.
    #     So it answers to centred box like any other position.
    #   Its rim says only whether whole circle can be seen, so it answers to frame.
    #   Holding rim to box as well is what made picking demo's ground plane throw camera.
    #     It threw it from 19 out to 29.9 where 19 already showed whole circle.
    let ground = ORIGIN.toMultivector ∧ Position(x: 1.0, y: 0.0, z: 0.0).toMultivector ∧
        Position(x: 0.0, y: 1.0, z: 0.0).toMultivector
    let (margin_x, margin_y) = marginsCentred()

    proc rimAt(place: Camera, centre: Position): tuple[is_past_box, is_off_frame: bool] =
      ## Walk drawn rim, reporting whether it reaches past centred box or leaves frame.
      ##   Two bounds this rule tells apart.
      let
        axes = frame(ground).get
        view_projection = place.initMatrixViewProjection(width_aim / height_aim)
      for step in 0..<96:
        let
          turn = (2.0 * PI * float(step)) / 96.0
          at = projectToScreen(
            view_projection,
            width_aim,
            height_aim,
            centre + EXTENT_PLANE_F * (cos(turn) * axes.axis_first + sin(turn) * axes.axis_second),
          )
        if at.x < margin_x or at.x > float(width_aim) - margin_x or
            at.y < margin_y or at.y > float(height_aim) - margin_y:
          result.is_past_box = true
        if at.x < 0.0 or at.x > float(width_aim) or
            at.y < 0.0 or at.y > float(height_aim):
          result.is_off_frame = true

    # Standing where rim reaches past centred box and stays on screen: in view, and.
    #   *because* rim is only held to frame. Both halves asserted, neither assumed.
    var camera = stanceAim(Direction(x: 9, y: 0, z: 4))
    camera = camera.placedAtDistance(19.0)
    let spread = rimAt(camera, positionAnchor(ground).get)
    check spread.is_past_box
    check not spread.is_off_frame
    check isShownCentrally(ground, camera, width_aim, height_aim)

    # Now far enough back that whole disc fits well inside frame.
    #   Walk where it is drawn out sideways until its own centre leaves centred box.
    #   Rim is still wholly on screen there, so what refuses it is centre alone.
    #     That is half rim-only test would miss.
    var afar = camera
    afar = afar.placedAtDistance(40.0)
    let projection_afar = afar.initMatrixViewProjection(width_aim / height_aim)
    # Sideways along camera's own right, which at any elevation lies flat in plane disc is drawn in.
    #   So this walks where circle is centred without lifting it off its own plane.
    #   It moves it across screen rather than into distance.
    let across = afar.frame.axis_right
    var found_off_centre = false
    for step in 1..60:
      let
        drawn = ORIGIN + float(step) * across
        at = projectToScreen(projection_afar, width_aim, height_aim, drawn)
        is_centre_out = at.x < margin_x or at.x > float(width_aim) - margin_x or
            at.y < margin_y or at.y > float(height_aim) - margin_y
      if not (is_centre_out and not rimAt(afar, drawn).is_off_frame): continue
      found_off_centre = true
      check not isShownCentrally(ground, afar, width_aim, height_aim, some(drawn))
      break
    check found_off_centre  # Walk really did straddle it, so check above ran.

    # And close in, where rim leaves frame, it is out of view however centred it is.
    var near = camera
    near = near.placedAtDistance(6.0)
    check rimAt(near, positionAnchor(ground).get).is_off_frame
    check not isShownCentrally(ground, near, width_aim, height_aim)


  test "a plane filling the frame is not in view; framing pulls its whole disc in":
    # Complaint this rule was rewritten for: disc wide enough to cover box was read as in view.
    #   Sight axis struck it, so picking it moved camera not at all.
    #   Yet reader could see no edge of circle anywhere.
    # Sized by sphere holding its disc now.
    #   So it lands further out than its own pixel reading asked.
    #   That is what one bounding sphere costs.
    let ground = ORIGIN.toMultivector ∧ Position(x: 1.0, y: 0.0, z: 0.0).toMultivector ∧
        Position(x: 0.0, y: 1.0, z: 0.0).toMultivector
    let (scene, picked) = initScenePicked(ground)
    for out_to in out_to_aim:
        # Close in, where disc of radius `EXTENT_PLANE_F` cannot fit at all.
        var camera = stanceAim(out_to)
        camera = camera.placedAtDistance(6.0)
        check not isShownCentrally(ground, camera, width_aim, height_aim)
        let framed = camera.placed(framedFor(scene, picked, camera))
        check isShownCentrally(ground, framed, width_aim, height_aim)
        check framed.distance > camera.distance  # Only pull-back could have done it.
        # Every point of rim, not just two box's own axes happen to catch.
        let
          axes = frame(ground).get
          view_projection =
            framed.initMatrixViewProjection(width_aim / height_aim)
          (margin_x, margin_y) = marginsCentred()
        for step in 0..<96:
          let
            turn = (2.0 * PI * float(step)) / 96.0
            at = projectToScreen(
              view_projection,
              width_aim,
              height_aim,
              positionAnchor(ground).get + EXTENT_PLANE_F * (
                cos(turn) * axes.axis_first + sin(turn) * axes.axis_second
              ),
            )
          check at.isInFront
          check at.x >= 0.0 and at.x <= float(width_aim)
          check at.y >= 0.0 and at.y <= float(height_aim)
          # Whole rim is inside centred box as well, which is price of one bounding sphere.
          #   Plane's own looser reading, rim merely on screen, no longer sizes framing.
          #   Sphere holding disc from every side is what does.
          check at.x >= margin_x and at.x <= float(width_aim) - margin_x
          check at.y >= margin_y and at.y <= float(height_aim) - margin_y
        # It costs exactly what holding that sphere costs, and not step more.
        check norm(framed.eye - positionAnchor(ground).get) =~
            distanceFitting(EXTENT_PLANE_F, camera, width_aim, height_aim, INSET_POINT_SHOWN)


  test "a plane reaching every corner of the frame is backdrop, and a lesser one is not":
    # Backdrop is what press falls through to camera on, so view can be moved off plane
    #     filling it.
    #   Rule asked disc to span frame's longer side, 1200 px, where reach to furthest corner is 750.
    #     Plane covering every pixel still read as drag handle.
    const (wide, tall) = (1200, 900)
    let corner = 0.5 * hypot(float(wide), float(tall))
    check corner =~ 750.0
    var scene = initScene()
    let ground = scene.addObject(
      ORIGIN.toMultivector ∧ Position(x: 1.0, y: 0.0, z: 0.0).toMultivector ∧
      Position(x: 0.0, y: 1.0, z: 0.0).toMultivector,
      "ground",
      inkCycled(0),
    )
    proc scaleAt(distance: float): DrawExtent =
      ## Read draw extent of camera `distance` from origin, along fixed bearing.
      cameraAround(ORIGIN, distance, Direction(x: 4, y: 0, z: 5)).drawExtentFor(tall, 0.0)
    proc spanAt(distance: float): float =
      ## Read drawn disc's radius in pixels, as `isBackdropUnder` reads it.
      let
        scale = scaleAt(distance)
        anchor = anchorFor(scene.geometryAt(ground), scene.anchorOverrideAt(ground), scale)
      check anchor.isSome
      EXTENT_PLANE_F / worldPerPixelAt(anchor.get, scale.scale)

    # Nine units off, disc spans 965.7 px: every pixel covered, and short of longer side.
    #   That band is whole of what was refused before.
    check spanAt(9.0) >= corner
    check spanAt(9.0) < float(max(wide, tall))
    check scene.isBackdropUnder(ground, scaleAt(9.0), wide, tall)
    # Twelve units off, disc spans 724.3 px and leaves corners bare, so it stays handle.
    check spanAt(12.0) < corner
    check not scene.isBackdropUnder(ground, scaleAt(12.0), wide, tall)


  test "a plane whose disc covers nine tenths of the frame is backdrop, wherever it stands":
    # Architect's report of 2026-10-25 (repository issue 758), on page under mouse:
    #   Ground filling frame but for two corners read as drag handle.
    #   Rule asked disc's radius to reach every corner from middle.
    #     So ground covering 98.2% of frame read as handle.
    #   Share is read by pick, pixel by pixel on grid of its own, as reader's pointer finds
    #   disc. Stance whose share stands within `slack_share` of bound is left out, since
    #   two grids may part there.
    const
      share_backdrop = 0.9  #  Bound below backdrop's share of frame, as issue 758 sets it.
      count_stances = 96  #  Count stances sampled, at two frames.
      count_kept_least = 64  #  Bound below how many stances clear bound, so law holds over most.
      count_side_least = 16  #  Bound below how many stances stand on each side of bound.
      slack_share = 0.03  #  Set band about bound that two grids may disagree in.
      columns_pick = 48  #  Count columns pick reads share on; rows follow frame's shape.
      seed_stances = 2026_10_25
    proc sharePicked(scene: Scene; camera: Camera; width, height: int): float =
      ## Read share of grid's pixels that pick finds plane under.
      let
        scale = camera.drawExtentFor(height, 0.0)
        view_projection = camera.initMatrixViewProjection(float(width) / float(height))
        rows = max(1, int(round(float(columns_pick * height) / float(width))))
      var found = 0
      for row in 0..<rows:
        for column in 0..<columns_pick:
          let cursor = ScreenPosition(
            x: (float(column) + 0.5) * float(width) / float(columns_pick),
            y: (float(row) + 0.5) * float(height) / float(rows),
          )
          if pickNearest(
            scene, camera, scale, view_projection, width, height, cursor, PLACEMENTS
          ).isSome: found += 1
      float(found) / float(rows * columns_pick)

    var scene = initScene()
    let ground = scene.addObject(groundPlane(), "ground", inkCycled(0))
    # Place ground once, as frame does, and not for each of 330,000 picks: placement knows no view.
    PLACEMENTS[ground] = toPlacement(scene.geometryAt(ground), scene.anchorOverrideAt(ground))
    # Case as found: disc covering all of frame but slivers at its corners reads as handle.
    #   In report's screenshot, fill took 94.6% of pixels and bare background 3.3%.
    block:
      const (wide, tall) = (1058, 994)
      let
        camera = cameraAround(ORIGIN, 13.47, Direction(x: 0.6, y: -1.2, z: 13.4))
        share = sharePicked(scene, camera, wide, tall)
      checkpoint(&"share picked {share}")
      check share >= 0.95 and share < 1.0
      check scene.isBackdropUnder(ground, camera.drawExtentFor(tall, 0.0), wide, tall)
    # Law over sampled stances: backdrop exactly where share is nine tenths or more.
    var
      generator = initRand(seed_stances)
      (kept, backdrops, handles) = (0, 0, 0)
    for index in 0..<count_stances:
      let
        (wide, tall) = if index mod 2 == 0: (1200, 900) else: (412, 915)
        elevation = degToRad(generator.rand(35.0..90.0))
        azimuth = degToRad(generator.rand(0.0..360.0))
        pivot = Position(x: generator.rand(-3.0..3.0), y: generator.rand(-3.0..3.0), z: 0.0)
        out_to = Direction(
          x: cos(elevation) * cos(azimuth), y: cos(elevation) * sin(azimuth), z: sin(elevation)
        )
        camera = cameraAround(pivot, generator.rand(8.0..24.0), out_to)
        share = sharePicked(scene, camera, wide, tall)
      if abs(share - share_backdrop) <= slack_share: continue
      kept += 1
      let is_backdrop = scene.isBackdropUnder(ground, camera.drawExtentFor(tall, 0.0), wide, tall)
      check is_backdrop == (share >= share_backdrop)
      if share >= share_backdrop: backdrops += 1 else: handles += 1
    check kept >= count_kept_least
    check backdrops >= count_side_least and handles >= count_side_least


  test "a point whose drawn sphere reaches every corner of the frame is backdrop":
    # Fault: point was never backdrop.
    #   So one zoomed in until it filled frame left no glass to press.
    #   Every press beside its middle armed drag rather than moving view.
    const (wide, tall) = (1200, 900)
    let corner = 0.5 * hypot(float(wide), float(tall))
    var scene = initScene()
    let dot = scene.addObject(ORIGIN.toMultivector, "dot", inkCycled(0))
    proc scaleAt(distance: float): DrawExtent =
      ## Read draw extent of camera `distance` from origin, along fixed bearing.
      cameraAround(ORIGIN, distance, Direction(x: 4, y: 0, z: 5)).drawExtentFor(tall, 0.0)
    proc spanAt(distance: float): float =
      ## Read drawn sphere's radius in pixels, as `isBackdropUnder` reads it.
      let scale = scaleAt(distance)
      radiusDrawnAt(scene.radiusAt(dot), ORIGIN, scale.scale) /
          worldPerPixelAt(ORIGIN, scale.scale)
    # Distance where sphere just reaches corners, read off span at unit distance.
    let reach = spanAt(1.0) / corner
    check reach > scene.radiusAt(dot)
    check spanAt(0.8 * reach) >= corner
    check scene.isBackdropUnder(dot, scaleAt(0.8 * reach), wide, tall)
    check spanAt(1.25 * reach) < corner
    check not scene.isBackdropUnder(dot, scaleAt(1.25 * reach), wide, tall)
    # Far off, floor of few pixels draws it, and it stays handle.
    check not scene.isBackdropUnder(dot, scaleAt(1000.0), wide, tall)


  test "a point picked alone holds the eye where its sphere fills the frame":
    # Fault: zoom went on into point picked alone.
    #   It went past where its sphere reached every corner and showed nothing more of it.
    #   Hold is floor, as frame rule is, so it takes every move alike: drag, keys, wheel and pinch.
    const (wide, tall) = (1200, 900)
    var (scene, picked) = (initScene(), Selection())
    let dot = scene.addObject(ORIGIN.toMultivector, "dot", inkCycled(0))
    picked.toggle(dot)
    var
      camera = cameraAround(ORIGIN, 19.0, Direction(x: 4, y: 0, z: 5))
      tween: CameraTween
      pointer = none(PointerPick)
    let filling = scene.radiusAt(dot) * float(tall) / (
      tan(0.5 * degToRad(camera.degrees_field_of_view)) * hypot(float(wide), float(tall))
    )
    camera.dolly(0.5 * filling / camera.distance)
    tween.offerAim(
      camera,
      scene,
      picked,
      none(Preview),
      camera.drawExtentFor(tall, 0.0),
      wide,
      tall,
      0.0,
      0.35,
      pointer,
      is_moving_camera = true,
    )
    check depthAlong(camera.eye, camera.frame.forward, ORIGIN) =~ filling
    # Held there, it fills frame, so every press on it moves view.
    check scene.isBackdropUnder(dot, camera.drawExtentFor(tall, 0.0), wide, tall)
    # Further out than that, hold moves nothing.
    var far = cameraAround(ORIGIN, 19.0, Direction(x: 4, y: 0, z: 5))
    let stood = far.eye
    tween.offerAim(
      far,
      scene,
      picked,
      none(Preview),
      far.drawExtentFor(tall, 0.0),
      wide,
      tall,
      0.0,
      0.35,
      pointer,
      is_moving_camera = true,
    )
    check far.eye =~ stood


  test "a plane is judged by the disc drawn, not by the one its support would carry":
    # `mesh.addPlane` centres disc on object's own creation anchor where it has one.
    #   On demo scene's own planes two stand as far as 3.7 units apart against radius of 8.
    #   So test ringing support would frame circle nobody sees.
    let ground = ORIGIN.toMultivector ∧ Position(x: 1.0, y: 0.0, z: 0.0).toMultivector ∧
        Position(x: 0.0, y: 1.0, z: 0.0).toMultivector
    var camera = stanceAim(Direction(x: 4, y: 0, z: 5))
    camera = camera.placedAtDistance(32.0)
    # Fits about its own support at this distance.
    #   It does not fit once disc is drawn long way off along plane instead.
    check isShownCentrally(ground, camera, width_aim, height_aim)
    check not isShownCentrally(
      ground, camera, width_aim, height_aim, some(Position(x: 14.0, y: 0.0, z: 0.0))
    )
    # And framing rule follows same anchor, object by object.
    #   Same plane in same scene at same camera costs nothing without one and moves view with it.
    let (scene_support, picked_support) = initScenePicked(ground)
    check framedFor(scene_support, picked_support, camera) =~ camera.stance

    var (scene_drawn, picked_drawn) = (initScene(), Selection())
    picked_drawn.toggle scene_drawn.addObject(
      ground, "ground", Ink.Rose, 0.0, some(Position(x: 14.0, y: 0.0, z: 0.0))
    )
    let framed = framedFor(scene_drawn, picked_drawn, camera)
    check not (framed == camera.stance)
    # Panned toward circle actually drawn.
    check camera.placed(framed).pivotWorld.x > camera.pivotWorld.x
    check isShownAll(
      scene_drawn,
      picked_drawn,
      none(Preview),
      camera.placed(framed),
      width_aim,
      height_aim,
    )


  test "a bound grows to hold a whole disc, and a disc swallowing it takes over":
    # `widened` over balls rather than points.
    #   That is what lets distance search bracket plane at all.
    #   Bounding plane by its anchor alone leaves search starting from sphere of radius nothing.
    #     Search then never reaches far enough.
    let
      bound = SphereWorld(centre: ORIGIN, radius: 1.0)
      held = bound.widened(Position(x: 5.0, y: 0.0, z: 0.0), 2.0)
    check held.radius =~ 4.0  # From -1 to +7 across, so eight wide.
    check held.centre =~ Position(x: 3.0, y: 0.0, z: 0.0)
    # Point is reach-nothing case, unchanged.
    check bound.widened(Position(x: 5.0, y: 0.0, z: 0.0), 0.0).radius =~ 3.0
    # Contained outright, either way round, including concentric.
    #   Concentric has no direction to slide centre along at all.
    check bound.widened(Position(x: 0.5, y: 0.0, z: 0.0), 0.25) == bound
    let swallowed = bound.widened(ORIGIN, 9.0)
    check swallowed.radius =~ 9.0
    check swallowed.centre =~ ORIGIN


  test "a point fits with its drawn dot inside the box, not only its middle":
    # `INSET_POINT_SHOWN`, stated as property it exists for:
    #   Point whose centre lands pixel inside box is not in view, because half its dot is not.
    let
      camera = stanceAim(Direction(x: 1, y: 0, z: 0))
      margin_y = 0.5 * (1.0 - FRACTION_VIEW_CENTRED) * float(height_aim)
    var found_edge = false
    # Walk point down frame until it crosses inset edge.
    #   Then check that bare centre test would have admitted it little sooner.
    for step in 0..400:
      let
        place = Position(x: 0.0, y: 0.0, z: 0.02 * float(step)).toMultivector
        at = projectToScreen(
          camera.initMatrixViewProjection(width_aim / height_aim),
          width_aim,
          height_aim,
          anchorFor(place, camera.drawExtentFor(height_aim, 0.0)).get,
        )
      if at.y > margin_y and at.y < margin_y + INSET_POINT_SHOWN:
        check not isShownCentrally(place, camera, width_aim, height_aim)
        found_edge = true
    check found_edge  # Sweep really did straddle edge, so check above ran.


  test "every selected object is brought into view, not merely the first":
    # Rule, over orientations.
    #   Two points wide apart cannot both be framed by panning alone.
    #   So this is also where pull-back earns its keep.
    let (scene, picked) = initScenePicked(
      Position(x: 14.0, y: -11.0, z: 3.0).toMultivector,
      Position(x: -9.0, y: 12.0, z: -5.0).toMultivector,
    )
    for out_to in out_to_aim:
        let
          camera = stanceAim(out_to)
          framed = camera.placed(framedFor(scene, picked, camera))
        check isShownAll(scene, picked, none(Preview), framed, width_aim, height_aim)
        check framed.distance > camera.distance  # Panning alone could not have done it.


  test "a selection already in view keeps the reader's own framing, and re-centres":
    # Least-movement rule, judged where camera *is*.
    #   Judging it at centred placement instead was bug.
    #     It pulled view about on every pick of something already plainly visible.
    #   What survives of that is reader's own framing: **distance and orbit do not move at all**.
    #   Pivot comes to middle of what was picked.
    #     Turning about point is what orbit is.
    #     Reader who picks objects means to turn about those.
    let (scene, picked) = initScenePicked(
      Position(x: 2.0, y: 0.0, z: 0.0).toMultivector,
      Position(x: -2.0, y: 0.0, z: 0.0).toMultivector,
      Position(x: 0.0, y: 2.0, z: 0.0).toMultivector,
    )
    # Mean of three, computed here classical way.
    #   Algebra's answer is what is under test, so arithmetic it is held against lives in test.
    let middle = Position(x: (2.0 - 2.0 + 0.0) / 3.0, y: (0.0 + 0.0 + 2.0) / 3.0, z: 0.0)
    for out_to in out_to_aim:
        var camera = stanceAim(out_to)
        check isShownAll(scene, picked, none(Preview), camera, width_aim, height_aim)
        let framed = framedFor(scene, picked, camera)
        check camera.placed(framed).pivotWorld =~ middle
        check framed.distance == camera.distance
        # Angles are computed floats: they pass through motor and back.
        #   So they land within ulp or two of what camera stands at rather than on it.
        check camera.placed(framed).azimuth =~ camera.azimuth
        check camera.placed(framed).elevation =~ camera.elevation
        # End to end: ease carries pivot there and leaves everything else alone.
        var tween: CameraTween
        tween.offerAim(
          camera, scene, picked, none(Preview), camera.drawExtentFor(height_aim, 0.0),
      width_aim, height_aim, 0.0, 0.35
        )
        tween.settle(camera)
        check camera.pivotWorld =~ middle
        check camera.distance == stanceAim(out_to).distance
        # Angles are read off sight direction now.
        #   So they land within ulp or two of what was asked rather than on it.
        #   Claim is that framing turned nothing.
        check camera.azimuth =~ stanceAim(out_to).azimuth


  test "an object picked on its own is carried to the middle, and nothing else moves":
    # Single pick has one middle and it is object itself, so pivot lands on it exactly.
    #   Once it is centred there is nothing left for zoom or turn to fix.
    #   That is least-movement rule holding over everything reader set.
    let
      place = Position(x: 9.0, y: -7.0, z: 4.0)
      (scene, picked) = initScenePicked(place.toMultivector)
    for out_to in out_to_aim:
        let
          camera = stanceAim(out_to)
          framed = framedFor(scene, picked, camera)
        check isShownAll(scene, picked, none(Preview), camera.placed(framed), width_aim, height_aim)
        check camera.placed(framed).pivotWorld =~ place
        check framed.distance == camera.distance
        check camera.placed(framed).azimuth =~ camera.azimuth
        check camera.placed(framed).elevation =~ camera.elevation


  test "a finite selection never turns the orbit":
    # Preference for pan and zoom over orbit, stated as property it is:
    #   Finite selection's move carries no turn at all, so no fraction of it does either.
    let scenes = [
      initScenePicked(Position(x: 9.0, y: -7.0, z: 4.0).toMultivector),
      initScenePicked(
        Position(x: 14.0, y: -11.0, z: 3.0).toMultivector,
        Position(x: -9.0, y: 12.0, z: -5.0).toMultivector,
      ),
    ]
    for (scene, picked) in scenes:
      for out_to in out_to_aim:
          let
            camera = stanceAim(out_to)
            framed = framedFor(scene, picked, camera)
          check camera.placed(framed).azimuth =~ camera.azimuth
          check camera.placed(framed).elevation =~ camera.elevation


  test "the camera pulls back only as far as it must, and never pulls in":
    let (scene, picked) = initScenePicked(
      Position(x: 14.0, y: -11.0, z: 3.0).toMultivector,
      Position(x: -9.0, y: 12.0, z: -5.0).toMultivector,
    )
    for out_to in out_to_aim:
        let
          camera = stanceAim(out_to)
          framed = framedFor(scene, picked, camera)
        check framed.distance >= camera.distance  # Never pulls in ...
        # ... and not one step further than rule in force demands.
        #   Judged against that rule, and not against pixels.
        #     Sphere criterion is what framing solves.
        #     It is stricter than what each shape's own pixels would accept.
        let aim = aimFor(scene, picked, none(Preview))
        check aim.isSome
        check aim.get.isFramed(camera.placed(framed), width_aim, height_aim)
        let short = camera.stance.toward(framed, 0.999)
        check not aim.get.isFramed(camera.placed(short), width_aim, height_aim)
        # Everything picked is on screen all same, which is what reader asked.
        check isShownAll(scene, picked, none(Preview), camera.placed(framed), width_aim, height_aim)


  test "the step out is the least one that reaches its own distance":
    # Closed form frame rule solves, and what three searches over projections were doing
    #   before it. One quadratic, and its positive root is always answer.
    for reach in [0.002, 1.0, 19.0, 6.5e6]:
      for i in 0..5:
        let
          turn = TAU * float(i) / 6.0
          offset = Direction(x: 0.3 * reach * cos(turn), y: 0.3 * reach * sin(turn), z: 0.1 * reach)
          heading = Direction(x: cos(turn), y: -sin(turn), z: 0.0)
          centre = Position(x: 1.5, y: -2.0, z: 0.5)
          eye = centre + offset
        let stepped = stepOutTo(eye, centre, heading, reach)
        check stepped > 0.0
        # It lands exactly on that distance, whichever way heading points.
        check norm(offset + stepped * heading) =~ reach
        let back = stepOutTo(eye, centre, -heading, reach)
        check back > 0.0
        check norm(offset + back * -heading) =~ reach
    # Already out that far costs nothing, which is what makes rule floor.
    check stepOutTo(Position(x: 20.0, y: 0.0, z: 0.0), ORIGIN, UP_WORLD, 19.0) =~ 0.0
    check stepOutTo(Position(x: 19.0, y: 0.0, z: 0.0), ORIGIN, UP_WORLD, 19.0) =~ 0.0


  test "the frame rule is a floor, and the camera slides along it":
    const (wide, tall) = (width_aim, height_aim)
    let
      (scene, picked) = initScenePicked(
        Position(x: 6.0, y: -4.0, z: 1.0).toMultivector,
        Position(x: -3.0, y: 5.0, z: -2.0).toMultivector,
      )
      opening = stanceAim(Direction(x: 13, y: 11, z: 6))
      aim = aimFor(scene, picked, none(Preview)).get
      centre = aim.sphere.get.centre
      reach = distanceFitting(aim.sphere.get.radius, opening, wide, tall, INSET_POINT_SHOWN)
    # Framed, then flown well inside: rule is broken and floor answers.
    var camera = opening.placed(stanceFor(aim, opening, wide, tall))
    check aim.isFramed(camera, wide, tall)
    let axes_before = camera.frame
    camera.comeIn(0.8 * reach)
    check not aim.isFramed(camera, wide, tall)
    let bearing_inside = (1.0 / norm(camera.eyeWorld - centre)) * (camera.eyeWorld - centre)
    camera.holdFramed(aim, wide, tall)
    # Back out to exactly that floor, and no further.
    check norm(camera.eyeWorld - centre) =~ reach
    check aim.isFramed(camera, wide, tall)
    # On way out it keeps whichever way round it had got to.
    #   Eye goes back along its own sight, which passes through centre here.
    #   So its bearing there is untouched.
    check (1.0 / norm(camera.eyeWorld - centre)) * (camera.eyeWorld - centre) =~ bearing_inside
    # Nothing turns, and pivot is re-stamped at middle rather than left stale. Two points'
    #   middle is their sphere's centre; three that part them are case below.
    check camera.frame.forward =~ axes_before.forward
    check abs(dot(centre - camera.eyeWorld, camera.frame.forward) - camera.distance) <
        TOLERANCE_TEST
    # Standing further out is left alone: floor, not fit.
    var far = camera
    far.comeIn(-3.0 * reach)
    let eye_far = far.eye
    far.holdFramed(aim, wide, tall)
    check far.eye =~ eye_far
    # Narrower frame asks for more room, and same floor supplies it.
    let reach_narrow = distanceFitting(
      aim.sphere.get.radius, opening, tall div 2, tall, INSET_POINT_SHOWN
    )
    check reach_narrow > reach
    var resized = opening.placed(stanceFor(aim, opening, wide, tall))
    check not aim.isFramed(resized, tall div 2, tall)
    resized.holdFramed(aim, tall div 2, tall)
    check norm(resized.eyeWorld - centre) =~ reach_narrow


  test "the floor backs out along the sight, and keeps the pivot on the middle of three":
    # Orbit turns about middle of what is picked, so floor must not carry pivot off it.
    #   Two close together and one far off: sphere's centre lies well off their middle.
    #   Floor used to push eye straight out from sphere's centre.
    #     Once sphere's centre and middle parted, that slid view sideways and pivot with it.
    const (wide, tall) = (width_aim, height_aim)
    let (scene, picked) = initScenePicked(
      Position(x: 0.0, y: 0.0, z: 0.0).toMultivector,
      Position(x: 0.5, y: 0.2, z: 0.0).toMultivector,
      Position(x: 6.0, y: -1.0, z: 1.0).toMultivector,
    )
    # Near enough that group does not fit, so rule pulls back and stands eye on floor.
    var camera = stanceAim(Direction(x: 13, y: 11, z: 6))
    camera.dollyTo(3.0)
    let
      aim = aimFor(scene, picked, none(Preview)).get
      middle = aim.centroid.get
    check norm(aim.sphere.get.centre - middle) > 0.5  # What this case is about.
    camera = camera.placed(stanceFor(aim, camera, wide, tall))
    check camera.pivotWorld =~ middle
    check camera.distance > 3.0  # Rule pulled back.
    # Reader pinches in past floor, so rule is broken and floor has to answer.
    camera.dolly(0.6)
    check not aim.isFramed(camera, wide, tall)
    let forward = camera.frame.forward
    camera.holdFramed(aim, wide, tall)
    check aim.isFramed(camera, wide, tall)
    # Nothing turns, eye went back along its own sight, and pivot stayed on middle.
    check camera.frame.forward =~ forward
    check camera.pivotWorld =~ middle
    let at = projectToScreen(
      camera.initMatrixViewProjection(float(wide) / float(tall)),
      wide,
      tall,
      middle.toView(camera.originView),
    )
    check abs(at.x - float(wide) / 2.0) < 0.01
    check abs(at.y - float(tall) / 2.0) < 0.01
    # Same through orbit, whenever object leaves box as reader goes round.
    for step in 0..<60:
      camera.orbit(0.05, 0.03)
      if not aim.isFramed(camera, wide, tall): camera.holdFramed(aim, wide, tall)
      check aim.isFramed(camera, wide, tall)
      check camera.pivotWorld =~ middle


  test "a selection tight enough to fit already keeps the reader's own scale":
    # Half of "only when it must" that spread selection cannot show:
    #   Distance left exactly alone, not merely one that did not grow much.
    let (scene, picked) = initScenePicked(
      Position(x: 0.7, y: 0.4, z: 0.2).toMultivector,
      Position(x: -0.6, y: -0.3, z: 0.5).toMultivector,
    )
    for out_to in out_to_aim:
        let
          camera = stanceAim(out_to)
          framed = framedFor(scene, picked, camera)
        check framed.distance == camera.distance


  test "a line's own support never drags the view off the point beside it":
    # Line has only to cross box, so where it stands is not where camera should centre.
    #   Support forty units away would pull view off point picked with it.
    #   It would force pull-back to drag that support back into frame, for nothing.
    let
      place = Position(x: 0.5, y: 0.2, z: 0.1)
      support = Position(x: 0.0, y: 0.0, z: 40.0)
      (point, line) = (
        place.toMultivector,
        support.toMultivector ∧ Position(x: 1.0, y: 0.3, z: 40.0).toMultivector,
      )
      camera = stanceAim(Direction(x: 1, y: 0, z: 0))
    # Picked beside point, point alone decides where to look and what it costs:
    #   Aim's sphere collapses onto it, so move is pan toward point, cut short moment its dot fits.
    #   No dolly toward that distant support, ever.
    let
      (scene, picked) = initScenePicked(point, line)
      aim = aimFor(scene, picked, none(Preview))
    check aim.get.is_bound_by_fitted
    check aim.get.sphere.get.radius =~ 0.0
    let framed = framedFor(scene, picked, camera)
    check framed.distance == camera.distance
    check camera.placed(framed).azimuth =~ camera.azimuth
    check isShownAll(scene, picked, none(Preview), camera.placed(framed), width_aim, height_aim)


  test "a horizon point is bound to the screen, and a horizon line to crossing it":
    # Star binds two freedoms: it has to be somewhere on screen. Horizon line binds one:
    #   its whole great circle has only to cross frame. Plane binds none.
    const (wide, tall) = (width_aim, height_aim)
    let
      star = attitude(
        Position(x: 4.0, y: 4.0, z: 1.0).toMultivector ∧
        Position(x: 5.0, y: 4.5, z: 1.4).toMultivector,
      )
      (scene_star, picked_star) = initScenePicked(star)
      opening = stanceAim(Direction(x: 9, y: 5, z: 2))
      aim_star = aimFor(scene_star, picked_star, none(Preview)).get
    check aim_star.heading.isSome
    check aim_star.normal_crossing.isNone
    # Faced, then turned well off: bound breaks, and least turn brings it back on screen.
    var camera = opening.placed(stanceFor(aim_star, opening, wide, tall))
    check aim_star.isBounded(camera, wide, tall)
    camera.look(1.1, 0.0)
    check not aim_star.isBounded(camera, wide, tall)
    let axes_off = camera.frame
    camera.holdHorizon(aim_star, wide, tall)
    check aim_star.isBounded(camera, wide, tall)
    # It lands on that bound and no further in, which is what least turn means.
    let half = halfAngleCentred(camera, wide, tall, INSET_POINT_SHOWN)
    check arccos(clamp(dot(camera.frame.forward, aim_star.heading.get), -1.0, 1.0)) =~ half
    # Eye stands: horizon object is direction, so bound turns and never moves.
    check camera.eye =~ opening.placed(stanceFor(aim_star, opening, wide, tall)).eye
    # Turn is in plane of sight and star, so whatever crossed bound survives it.
    check abs(dot(camera.frame.forward, axes_off.axis_up)) < 1.0 + TOLERANCE_TEST
    # Already on screen costs nothing, which makes it bound rather than aim.
    let
      eye_held = camera.eye
      forward_held = camera.frame.forward
    camera.holdHorizon(aim_star, wide, tall)
    check camera.frame.forward =~ forward_held
    check camera.eye =~ eye_held

    # Horizon line keeps its circle's normal, and is bound to crossing frame alone.
    #   Attitude of plane is line at horizon; attitude of line is point at one.
    let along = attitude(
      ORIGIN.toMultivector ∧ Position(x: 1.0, y: 0.0, z: 0.0).toMultivector ∧
      Position(x: 0.0, y: 1.0, z: 0.0).toMultivector,
    )
    check isHorizon(along)
    check classify(along) == some(Kind.Line)
    let
      (scene_line, picked_line) = initScenePicked(along)
      aim_line = aimFor(scene_line, picked_line, none(Preview)).get
    check aim_line.heading.isNone
    check aim_line.normal_crossing.isSome
    # Sight turned onto that circle's own normal is as far off as it gets.
    var turned = opening.placed(stanceFacing(
      opening.pivot + -opening.distance * aim_line.normal_crossing.get, opening.pivot
    ))
    check not aim_line.isBounded(turned, wide, tall)
    turned.holdHorizon(aim_line, wide, tall)
    check aim_line.isBounded(turned, wide, tall)
    # It lands one box half-angle off that circle's plane, and not facing along it:
    #   crossing is all that is asked, so one freedom is bound and one is free.
    check abs(dot(turned.frame.forward, aim_line.normal_crossing.get)) =~ sin(half)

    # Anything finite wins outright: horizon demand goes unmet rather than fighting it.
    let (scene_both, picked_both) =
      initScenePicked(star, Position(x: 3.0, y: -2.0, z: 1.0).toMultivector)
    let aim_both = aimFor(scene_both, picked_both, none(Preview)).get
    check aim_both.sphere.isSome and aim_both.heading.isSome
    var pair = opening
    pair.look(2.6, 0.0)  # Star well behind reader now.
    check aim_both.isBounded(pair, wide, tall)
    let forward_pair = pair.frame.forward
    pair.holdHorizon(aim_both, wide, tall)
    check pair.frame.forward =~ forward_pair


  test "a horizon object is turned toward only as far as it takes":
    # Star is drawn fixed to eye, so pan and zoom cannot bring it into view and move is turn.
    #   That is one place orbit is allowed, cut short like every other move.
    let star = attitude(
      Position(x: 4.0, y: 4.0, z: 1.0).toMultivector ∧
      Position(x: 5.0, y: 4.5, z: 1.4).toMultivector,
    )
    check isHorizon(star)
    let (scene_star, picked_star) = initScenePicked(star)
    for out_to in out_to_aim_raised:
      let
        camera = stanceAim(out_to)
        framed = framedFor(scene_star, picked_star, camera)
      check isShownCentrally(star, camera.placed(framed), width_aim, height_aim)
      # Orbit turned; what it turns about did not.
      check camera.placed(framed).pivot =~ camera.pivot
      check framed.distance =~ camera.distance
      # Turn lands on star's own heading, rather than being searched toward it:
      #   least turn names that turn outright, so there is no fraction of it to find.
      let aim = aimFor(scene_star, picked_star, none(Preview))
      check aim.isSome and aim.get.heading.isSome
      check camera.placed(framed).frame.forward =~ aim.get.heading.get

    # Star already on screen keeps reader's own framing, as finite selection fitting does.
    #   Turn is floor like every other part of rule.
    #     It fires where bound is broken, and stands aside inside it.
    #   Re-centring one already in view pulled whole view about.
    let opening = stanceAim(out_to_aim_raised[0])
    var faced = opening.placed(framedFor(scene_star, picked_star, opening))
    let aim_faced = aimFor(scene_star, picked_star, none(Preview)).get
    check aim_faced.isBounded(faced, width_aim, height_aim)
    faced.look(0.03, 0.0)  # Star stays on screen, so bound still holds.
    check aim_faced.isBounded(faced, width_aim, height_aim)
    let forward_own = faced.frame.forward
    check faced.placed(
      stanceFor(aim_faced, faced, width_aim, height_aim),
    ).frame.forward =~ forward_own

    # Beside anything finite, finite framing wins outright and angles stand.
    #   Star behind reader and point in front have no one placement showing both.
    let
      (scene_both, picked_both) =
        initScenePicked(star, Position(x: 3.0, y: -2.0, z: 1.0).toMultivector)
      camera = stanceAim(Direction(x: 12, y: 10, z: 3))
      framed = framedFor(scene_both, picked_both, camera)
    check camera.placed(framed).azimuth =~ camera.azimuth
    check camera.placed(framed).elevation =~ camera.elevation


  test "an empty selection withdraws the offer, and so does geometry that draws nothing":
    var
      camera = stanceAim(Direction(x: 5, y: 0, z: 1))
      tween: CameraTween
    let (scene, picked) = initScenePicked(Position(x: 3.0, y: -2.0, z: 1.5).toMultivector)
    tween.offerAim(
      camera, scene, picked, none(Preview), camera.drawExtentFor(height_aim, 0.0),
      width_aim, height_aim, 0.0, 0.35
    )
    check tween.goal.isSome

    tween.offerAim(
      camera, scene, Selection(), none(Preview), camera.drawExtentFor(height_aim, 0.0),
      width_aim, height_aim, 0.1, 0.35
    )
    check tween.goal.isNone

    var empty: Multivector
    tween.offerAim(
      camera,
      scene,
      Selection(),
      some(previewStaging(empty, RADIUS_OBJECT_DEFAULT)),
      camera.drawExtentFor(height_aim, 0.0),
      width_aim,
      height_aim,
      0.2,
      0.35,
    )
    check tween.goal.isNone


  test "the whole selection is framed end to end, through the standing offer":
    # Driving rule way front-end does, rather than calling `stanceFor` directly:
    #   Offer, ease, and arrival, over whole animation.
    const duration = 0.35
    var
      camera = stanceAim(Direction(x: -1, y: 25, z: 5))
      tween: CameraTween
    let (scene, picked) = initScenePicked(
      Position(x: 14.0, y: -11.0, z: 3.0).toMultivector,
      Position(x: -9.0, y: 12.0, z: -5.0).toMultivector,
    )
    check not isShownAll(scene, picked, none(Preview), camera, width_aim, height_aim)

    tween.offerAim(
      camera, scene, picked, none(Preview), camera.drawExtentFor(height_aim, 0.0),
      width_aim, height_aim, 0.0, duration
    )
    for frame in 1..30:
      let now = duration * float(frame) / 20.0
      tween.offerAim(  # Re-offered every frame, exactly as front-end re-offers it.
        camera, scene, picked, none(Preview), camera.drawExtentFor(height_aim, 0.0),
      width_aim, height_aim, now, duration
      )
      tween.advance(camera, now, easeOutCubic)
    check tween.is_arrived
    check isShownAll(scene, picked, none(Preview), camera, width_aim, height_aim)


  test "a pointer pick centres the object and ends at its fit":
    # What right-click promises: object clicked comes to middle of frame and becomes pivot.
    #   So orbit turns it where it stands.
    #   Dot comes in until its disc spans `FRACTION_HEIGHT_APPROACH_POINT` of frame's height.
    #     Dot is two pixels of radius, forty units out.
    #   Held under pointer before, on whichever pixel was clicked.
    #     Pivot then stood on sight line at object's depth, units off object itself.
    #     Orbit swung object round screen.
    const
      duration = 0.35
      aspect = float(width_aim) / float(height_aim)
      radius = 0.08
    for out_to in out_to_aim:
        var camera = stanceAim(out_to)
        # Stand point forty units ahead and well off sight axis, so pixel is not middle.
        let
          eye = camera.eye
          axes = camera.frame
          place = eye + 40.0 * axes.forward + 4.0 * axes.axis_right - 2.0 * axes.axis_up
        var (scene, picked) = initScenePicked(place.toMultivector)
        scene.setRadius(picked.at(0), radius)
        let pixel = projectToScreen(
          camera.initMatrixViewProjection(aspect), width_aim, height_aim, place
        )
        var
          tween: CameraTween
          pointer = some(PointerPick(handle: picked.at(0)))
        tween.offerAim(
          camera,
          scene,
          picked,
          none(Preview),
          camera.drawExtentFor(height_aim, 0.0),
          width_aim,
          height_aim,
          0.0,
          duration,
          pointer,
        )
        check pointer.isNone  # Spent by offer.
        check pixel.x != float(width_aim) / 2.0  # Clicked well off middle.
        for step in 1..5:
          tween.advance(camera, duration * float(step) / 5.0, easeOutCubic)
        check tween.is_arrived
        # Object ends dead centre, whatever pixel was clicked.
        let settled_at = projectToScreen(
          camera.initMatrixViewProjection(aspect),
          width_aim,
          height_aim,
          place.toView(camera.originView),
        )
        check abs(settled_at.x - float(width_aim) / 2.0) < 0.01
        check abs(settled_at.y - float(height_aim) / 2.0) < 0.01
        # Pivot is object itself, so orbit turns it where it stands.
        check camera.pivotWorld =~ place
        var turned = camera
        turned.orbit(0.7, 0.3)
        let after_turn = projectToScreen(
          turned.initMatrixViewProjection(aspect),
          width_aim,
          height_aim,
          place.toView(turned.originView),
        )
        check abs(after_turn.x - float(width_aim) / 2.0) < 0.01
        check abs(after_turn.y - float(height_aim) / 2.0) < 0.01
        # Angles are read off sight direction now.
        #   So they land within ulp or two of what was asked rather than on it.
        #   Claim is that framing turned nothing.
        check camera.azimuth =~ stanceAim(out_to).azimuth
        check camera.elevation =~ stanceAim(out_to).elevation
        let fit = depthSpanning(2.0 * radius, FRACTION_HEIGHT_APPROACH_POINT, camera)
        check abs(camera.distance - fit) < 1.0e-9
        # Distance to pivot is reach to object, because object is what pivot stands on.
        check abs(norm(place.toView(camera.originView) - camera.eye) - fit) < 1.0e-6


  test "a pointer pick never moves the eye further off than the object stands":
    # Object already nearer than its fit leaves reader's own scale alone.
    #   Distance to pivot becomes its own reach and no more.
    #   Point seen at its size, and line, come in to orbit distance and no further.
    #   Only floor dot comes in to its fit.
    let camera = stanceAim(Direction(x: 12, y: 10, z: 3))
    let
      eye = camera.eye
      axes = camera.frame
      scale = camera.drawExtentFor(height_aim, 0.0)
      near = eye + 0.3 * axes.forward + 0.02 * axes.axis_right
      far = eye + 40.0 * axes.forward + 3.0 * axes.axis_up
    let placement_near = stanceApproaching(Kind.Point, 0.08, near, camera, scale)
    check placement_near.isSome
    check abs(placement_near.get.distance - norm(near - eye)) < 1.0e-9
    # Pivot is object, and it is centred: that is whole of what pick promises.
    #   Object read about stance's own origin, which pick may set beside object.
    let placed_near = camera.placed(placement_near.get)
    check placed_near.pivot =~ near.toView(placed_near.originView)
    # Radius half unit stands forty out at thirteen pixels, plainly seen: orbit distance.
    let placement_seen = stanceApproaching(Kind.Point, 0.5, far, camera, scale)
    check placement_seen.isSome
    check abs(placement_seen.get.distance - camera.distance) < 1.0e-9
    let placement_line = stanceApproaching(Kind.Line, 0.0, far, camera, scale)
    check placement_line.isSome
    check abs(placement_line.get.distance - camera.distance) < 1.0e-9
    # Object behind reader is left to frame rule.
    #   Centring it would slide camera back past it rather than turn.
    let
      behind = eye - 2.0 * axes.forward
      placement_behind = stanceApproaching(Kind.Point, 0.08, behind, camera, scale)
    check placement_behind.isNone


  test "a pointer pick of a small object up close comes in to it, and one behind does not":
    # Camera hundredth of millionth off its pivot, above its own floor, picks point.
    #   That point stands six thousandths of millionth ahead.
    #   Ahead is judged against object's own reach from eye.
    #     So depth that small still reads ahead, as camera can hold it.
    let
      camera = cameraAround(Position(x: 1.0, y: 0.0, z: 0.0), 1.0e-8, Direction(x: 12, y: 10, z: 3))
      eye = camera.eye
      axes = camera.frame
      scale = camera.drawExtentFor(height_aim, 0.0)
      near = eye + 6.0e-9 * axes.forward + 1.0e-10 * axes.axis_right
      placement = stanceApproaching(Kind.Point, RADIUS_OBJECT_LEAST, near, camera, scale)
    check placement.isSome
    let placed = camera.placed(placement.get)
    check norm(placed.pivot - near.toView(placed.originView)) <= 1.0e-3 * norm(near - eye)
    let behind = eye - 6.0e-9 * axes.forward
    check stanceApproaching(Kind.Point, RADIUS_OBJECT_LEAST, behind, camera, scale).isNone


  test "a pointer pick of a star at least radius lands on it in front, near and far out":
    # Catalogue's stars and planets are drawn at `RADIUS_OBJECT_LEAST`.
    #   So pick comes in until disc spans `FRACTION_HEIGHT_APPROACH_POINT` of height.
    #     That is 2.4e-7 units off it.
    #   Distance to pivot must land there and pivot on star, which must read in front.
    #     Ring, label, menu and every pick read that, and orbit turns about pivot.
    #   Swept beside origin and at HD 222237, 2.36 million units out.
    #     There double steps by about 5e-10 and view origin follows eye.
    const
      duration = 0.35
      aspect = float(width_aim) / float(height_aim)
    let
      centres = [
        Position(x: 1.0, y: 0.0, z: 0.0),
        Position(x: 698390.5004, y: -953804.3279, z: -2043454.915),
      ]
      middle = ScreenPosition(x: 0.5 * float(width_aim), y: 0.5 * float(height_aim), depth: 0.0)
    for centre in centres:
      for out_to in out_to_aim:
        var camera = cameraAround(centre, 12.0, out_to)
        let
          eye = camera.eye
          axes = camera.frame
          place = eye + 40.0 * axes.forward + 4.0 * axes.axis_right - 2.0 * axes.axis_up
        var (scene, picked) = initScenePicked(place.toMultivector)
        scene.setRadius(picked.at(0), RADIUS_OBJECT_LEAST)
        var
          tween: CameraTween
          pointer = some(PointerPick(handle: picked.at(0)))
        tween.offerAim(
          camera,
          scene,
          picked,
          none(Preview),
          camera.drawExtentFor(height_aim, 0.0),
          width_aim,
          height_aim,
          0.0,
          duration,
          pointer,
        )
        for step in 1..5:
          tween.advance(camera, duration * float(step) / 5.0, easeOutCubic)
        check tween.is_arrived
        # Distance to pivot lands on fit, read relatively: `=~` floors its tolerance at one unit.
        let fit = depthSpanning(2.0 * RADIUS_OBJECT_LEAST, FRACTION_HEIGHT_APPROACH_POINT, camera)
        check abs(camera.distance / fit - 1.0) < 1.0e-6
        # Star reads in front, and stands under middle pixel for hover and pick.
        let
          view_projection = camera.initMatrixViewProjection(aspect)
          place_view = place.toView(camera.originView)
        check projectToScreen(view_projection, width_aim, height_aim, place_view).isInFront
        check pickNearest(
          scene,
          camera,
          camera.drawExtentFor(height_aim, 0.0),
          view_projection,
          width_aim,
          height_aim,
          middle,
        ) == some(picked.at(0))
        # Pivot is star, and orbit turns about it, so it stays there.
        #   Star read about camera's own origin, which ease may leave beside star.
        var turned = camera
        turned.orbit(0.7, 0.3)
        check norm(camera.pivot - place.toView(camera.originView)) <= share_pivot_off_max * fit
        check norm(turned.pivot - place.toView(turned.originView)) <= share_pivot_off_max * fit


  test "a line picked far off brings the pivot to its point nearest the eye, by pointer or list":
    # As found on published page, 2026-10-25, from Ross 794 (#767).
    #   Star picked from 4.7 million units out holds eye 2.4e-7 off it.
    #   Line `sol ∧ earth` then came in at that distance to its support, centre of Sol.
    #   Eye ended inside Sol.
    #   Ruling on #767: line comes to its point nearest eye, eye's own projection.
    #   Line here runs through origin 2.4 degrees off sight, as that one stands from star.
    const
      duration = 0.35
      distance = 2.414213562373095e-7
    let
      star = Position(x: 1072071.0, y: 4533088.5, z: 171618.671875)
      sight = (1.0 / norm(star - ORIGIN)) * (star - ORIGIN)
      aside = normalize(cross(sight, Direction(x: 0.0, y: 0.0, z: 1.0))).get
      tilted = sight + tan(degToRad(2.4)) * aside
      along = (1.0 / norm(tilted)) * tilted
      line = ORIGIN.toMultivector ∧ (ORIGIN + along).toMultivector
    for is_pointer in [true, false]:
      var camera = cameraAround(star, distance, -sight)
      # Distance to pivot as built, which rounding of eye 4.7e6 units out sets 5e-4 off `distance`.
      let
        nearest = ORIGIN + dot(camera.eyeWorld - ORIGIN, along) * along
        distance_before = camera.distance
      var (scene, picked) = initScenePicked(line)
      var
        tween: CameraTween
        pointer =
          if is_pointer: some(PointerPick(handle: picked.at(0))) else: none(PointerPick)
      tween.offerAim(
        camera,
        scene,
        picked,
        none(Preview),
        camera.drawExtentFor(height_aim, 0.0),
        width_aim,
        height_aim,
        0.0,
        duration,
        pointer,
      )
      for step in 1..5:
        tween.advance(camera, duration * float(step) / 5.0, easeOutCubic)
      check tween.is_arrived
      # Pivot stands on line where it passes nearest eye, 2e5 units off, never at support.
      check norm(camera.pivot.toWorld(camera.originView) - nearest) <= 1.0e-6
      # Distance to pivot is reader's own from before pick, since line stands further off than it.
      check abs(camera.distance / distance_before - 1.0) < 1.0e-6
      check norm(camera.eyeWorld - ORIGIN) > 4.0e6

  test "a line picked alone and then moved takes the pivot straight across, never along it":
    const duration = 0.35
    proc rail(k: int): Multivector =
      ## Build line along x at height `3 + 0.01 k`, so each step of `k` moves it across.
      let support = Position(x: 0.0, y: 3.0 + 0.01 * float(k), z: 0.0)
      support.toMultivector ∧ (support + Direction(x: 1.0, y: 0.0, z: 0.0)).toMultivector
    for is_pointer in [true, false]:
      var camera = cameraAround(ORIGIN, 10.0, Direction(x: 1.0, y: 1.0, z: 1.0))
      let eye = camera.eyeWorld
      var (scene, picked) = initScenePicked(rail(0))
      var
        tween: CameraTween
        pointer =
          if is_pointer: some(PointerPick(handle: picked.at(0))) else: none(PointerPick)
      tween.offerAim(
        camera,
        scene,
        picked,
        none(Preview),
        camera.drawExtentFor(height_aim, 0.0),
        width_aim,
        height_aim,
        0.0,
        duration,
        pointer,
      )
      tween.advance(camera, duration, easeOutCubic)
      # Pick reads eye: pivot lands where line passes nearest it, never at support.
      check norm(camera.pivotWorld - Position(x: eye.x, y: 3.0, z: 0.0)) <= 1.0e-9
      let distance_picked = camera.distance
      # Line moves across itself each frame, and each frame offers it again.
      var now = duration
      for k in 1..20:
        scene.setGeometryAt(picked.at(0), rail(k))
        now += 1.0 / 60.0
        tween.offerAim(
          camera,
          scene,
          picked,
          none(Preview),
          camera.drawExtentFor(height_aim, 0.0),
          width_aim,
          height_aim,
          now,
          duration,
        )
        tween.advance(camera, now + 1.0 / 60.0, easeOutCubic)
      tween.advance(camera, now + 2.0 * duration, easeOutCubic)
      check tween.is_arrived
      # Pivot crossed with line and kept its place along it, at distance pick left.
      check norm(camera.pivotWorld - Position(x: eye.x, y: 3.2, z: 0.0)) <= 1.0e-9
      check abs(camera.distance / distance_picked - 1.0) < 1.0e-9

  test "a line picked far off is drawn and picked through the middle of the frame":
    # Pick from star 4.7e6 units out lands eye 2.4e-7 off line, which passes 1e-8 from eye.
    #   Line's support stands at origin, behind eye.
    #   Point ahead stands 8,000 units off, as star field does on page.
    const duration = 0.35
    let
      star = Position(x: 1072071.0, y: 4533088.5, z: 171618.671875)
      sight = (1.0 / norm(star - ORIGIN)) * (star - ORIGIN)
      aside = normalize(cross(sight, Direction(x: 0.0, y: 0.0, z: 1.0))).get
      tilted = sight + tan(degToRad(2.4)) * aside
      along = (1.0 / norm(tilted)) * tilted
      line = ORIGIN.toMultivector ∧ (ORIGIN + along).toMultivector
    var camera = cameraAround(star, 2.414213562373095e-7, -sight)
    let nearest = ORIGIN + dot(camera.eyeWorld - ORIGIN, along) * along
    var (scene, picked) = initScenePicked(line)
    discard scene.addObject((nearest + 8000.0 * sight).toMultivector, "ahead", Ink.Jade)
    var
      tween: CameraTween
      pointer = some(PointerPick(handle: picked.at(0)))
    tween.offerAim(
      camera,
      scene,
      picked,
      none(Preview),
      camera.drawExtentFor(height_aim, 0.0),
      width_aim,
      height_aim,
      0.0,
      duration,
      pointer,
    )
    tween.advance(camera, duration, easeOutCubic)
    # Read frame as front-ends do: placements, nearest reach ahead, extent, transform.
    for handle in 0..<scene.bound:
      PLACEMENTS[handle] = placeObject(scene.geometryAt(handle), scene.anchorOverrideAt(handle))
    template placed: untyped = PLACEMENTS
      ## Read frame's placements in place.
    let (eye, frame) = camera.moveOriginView
    camera.reach_near = reachNear(
      placed, scene, camera.viewSidesFor(eye, frame, width_aim / height_aim, height_aim)
    )
    let
      scale = camera.drawExtentFor(eye, frame, height_aim, reachFar(placed, scene))
      view_projection = camera.initMatrixViewProjection(eye, frame, width_aim / height_aim)
      middle = ScreenPosition(x: 0.5 * float(width_aim), y: 0.5 * float(height_aim))
      vanishing = projectToScreen(
        view_projection, width_aim, height_aim, eye + scale.radiusHorizon * along
      )
    # Near clip stands short of pivot, so line where it passes pivot is in frame.
    check scale.depthNear < camera.distance
    # Line is drawn through middle, where pivot stands on line:
    #   On to vanishing point one way, out past edge of frame on far side of middle other way.
    #   Halves meet at line's point nearest eye, beside it.
    #     So half running away behind eye is clipped whole.
    #     One half carries whole image (repository issue 922).
    proc offSegment(at, tail, head: ScreenPosition): float =
      ## Measure pixels from `at` to nearest point of screen segment `tail` to `head`.
      let
        (run_x, run_y) = (head.x - tail.x, head.y - tail.y)
        length_squared = run_x * run_x + run_y * run_y
        dot_run = (at.x - tail.x) * run_x + (at.y - tail.y) * run_y
        along = if length_squared == 0.0: 0.0 else: clamp(dot_run / length_squared, 0.0, 1.0)
      hypot(at.x - (tail.x + along * run_x), at.y - (tail.y + along * run_y))
    MESHES_SCENE.clearMeshes
    discard MESHES_SCENE.tessellateObject(placed[picked.at(0)], Ink.Rose.colour, scale)
    var (halves_drawn, is_vanishing_reached, is_edge_reached) = (0, false, false)
    for index in 0..<MESHES_SCENE.ribbons.count:
      let corners = expandRibbon(MESHES_SCENE.ribbons.records[index], scale.toScale)
      if corners[0].alpha == 0.0: continue
      inc halves_drawn
      var ends: array[2, ScreenPosition]
      for side, (first, second) in [(0, 5), (1, 2)]:
        ends[side] = projectToScreen(view_projection, width_aim, height_aim, Position(
          x: 0.5 * (float(corners[first].x) + float(corners[second].x)),
          y: 0.5 * (float(corners[first].y) + float(corners[second].y)),
          z: 0.5 * (float(corners[first].z) + float(corners[second].z)),
        ))
      check offSegment(middle, ends[0], ends[1]) < 1.0
      for drawn_end in ends:
        if hypot(drawn_end.x - vanishing.x, drawn_end.y - vanishing.y) < 1.0:
          is_vanishing_reached = true
        let beyond = ((drawn_end.x - middle.x) * (middle.x - vanishing.x) +
            (drawn_end.y - middle.y) * (middle.y - vanishing.y)) /
            hypot(middle.x - vanishing.x, middle.y - vanishing.y)
        if beyond > float(width_aim): is_edge_reached = true
    check halves_drawn == 1
    check is_vanishing_reached
    check is_edge_reached
    # Cursor on image, 200 px from middle toward eye's side of line, picks line.
    let
      reach = hypot(middle.x - vanishing.x, middle.y - vanishing.y)
      cursor = ScreenPosition(
        x: middle.x + 200.0 * (middle.x - vanishing.x) / reach,
        y: middle.y + 200.0 * (middle.y - vanishing.y) / reach,
      )
      report = pickAt(scene, camera, scale, view_projection, width_aim, height_aim, cursor, placed)
    check report.handle == some(picked.at(0))


  test "a point picked from the list never lands nearer than its fit, and one further out stays":
    # Ruling of #535: selection never starts nearer than its fit.
    #   Wheel over empty sky shrinks distance to pivot to 9.4e-8 while view barely moves.
    #   Pick from list carried pivot onto star at that distance.
    #     Star at least radius drew as sphere 20 px across.
    #   It eases out to fit pointer pick comes in to, 2.4e-7 units, where its disc spans
    #       `FRACTION_HEIGHT_APPROACH_POINT` of frame.
    #   Swept with star ahead of eye, behind it and beside it, beside origin and at HD 222237:
    #   pick from list need not stand in view. Distance to pivot past fit is reader's, and stands.

    proc pickedFromList(
      camera: var Camera; scene: Scene; picked: Selection; width, height: int
    ): bool =
      ## Tick selection as list does, ease it out, and report whether ease arrived.
      const duration = 0.35
      var tween: CameraTween
      tween.offerAim(
        camera,
        scene,
        picked,
        none(Preview),
        camera.drawExtentFor(height, 0.0),
        width,
        height,
        0.0,
        duration,
      )
      for step in 1..5:
        tween.advance(camera, duration * float(step) / 5.0, easeOutCubic)
      tween.is_arrived

    const distances = [9.4e-8, 1.0e-6, 12.0]  #  Dolly to each: under fit, just past it, opening's.
    let centres = [
      Position(x: 1.0, y: 0.0, z: 0.0),
      Position(x: 698390.5004, y: -953804.3279, z: -2043454.915),
    ]
    for centre in centres:
      for out_to in out_to_aim:
        let axes = cameraAround(centre, 12.0, out_to).frame
        for offset in [40.0 * axes.forward, -40.0 * axes.forward, 40.0 * axes.axis_right]:
          let place = centre + offset
          var (scene, picked) = initScenePicked(place.toMultivector)
          scene.setRadius(picked.at(0), RADIUS_OBJECT_LEAST)
          for distance in distances:
            var camera = cameraAround(centre, 12.0, out_to)
            camera.dollyTo(distance)
            let held = camera.distance
            check pickedFromList(camera, scene, picked, width_aim, height_aim)
            let fit =
              depthSpanning(2.0 * RADIUS_OBJECT_LEAST, FRACTION_HEIGHT_APPROACH_POINT, camera)
            if held >= fit:
              check camera.distance == held
              continue
            # Distance to pivot lands on fit, read relatively: `=~` floors tolerance at one unit.
            check abs(camera.distance / fit - 1.0) < 1.0e-6
            # Pivot is star, which reads in front at that share of frame's height.
            #   Star read about camera's own origin, as pointer pick's far case above reads it.
            let
              place_view = place.toView(camera.originView)
              is_in_front = projectToScreen(
                camera.initMatrixViewProjection(float(width_aim) / float(height_aim)),
                width_aim,
                height_aim,
                place_view,
              ).isInFront
              diameter = 2.0 * RADIUS_OBJECT_LEAST /
                  worldPerPixelAt(place_view, camera.drawExtentFor(height_aim, 0.0).scale)
            check is_in_front
            check norm(camera.pivot - place.toView(camera.originView)) <= share_pivot_off_max * fit
            check abs(diameter / (FRACTION_HEIGHT_APPROACH_POINT * float(height_aim)) - 1.0) < 0.01
    # Point seen at its size is reader's working scale, kept as pointer pick keeps it.
    #   Point of 0.08 three units off draws 58 px across, and its fit is 19.3 units out.
    var camera_seen = stanceAim(Direction(x: 12, y: 10, z: 3))
    camera_seen.dollyTo(1.0)
    let
      held_seen = camera_seen.distance
      (scene_seen, picked_seen) =
        initScenePicked(toMultivector(camera_seen.eye + 3.0 * camera_seen.frame.forward))
    check depthSpanning(2.0 * RADIUS_OBJECT_DEFAULT, FRACTION_HEIGHT_APPROACH_POINT, camera_seen) >
        held_seen
    check pickedFromList(camera_seen, scene_seen, picked_seen, width_aim, height_aim)
    check camera_seen.distance == held_seen
    # Dot never lands further off than it stood, as pointer pick never moves eye past it.
    #   Frame 390 tall draws 1% of its height under least dot.
    #     So 0.08 fifteen units off is dot short of its fit.
    const height_short = 390
    var camera_short = stanceAim(Direction(x: 12, y: 10, z: 3))
    camera_short.dollyTo(1.0)
    let (scene_short, picked_short) =
      initScenePicked(toMultivector(camera_short.eye + 15.0 * camera_short.frame.forward))
    check pickedFromList(camera_short, scene_short, picked_short, width_aim, height_short)
    check depthSpanning(2.0 * RADIUS_OBJECT_DEFAULT, FRACTION_HEIGHT_APPROACH_POINT, camera_short) >
        15.0
    check abs(camera_short.distance - 15.0) < 1.0e-9


  test "a pick from millions of units out lands its pivot on the star, and an orbit keeps it":
    # Case as found on published page, 2026-10-17:
    #   After Architect's first click on LSPM J0344+0741, mouse orbit moved star about screen.
    #     Star stood 3.19 million units out in demo of 5,038.
    #   Second click, from beside star, held it.
    #   Reproduced on `afd0a46d` from demo's opening stance:
    #     Pivot 6.6e-9 in front of star, 2.7% of distance to it, swung 15 px.
    #   Ease's last frame stood on `toward` at progress 1, not on destination.
    #   Destination was held about view origin of far eye.
    #   Both round on doubles millions of units out.
    # Swept: pointer pick and pick from list, eye starting 40 units to 3.19 million off star.
    #   Beside origin and at HD 222237, along each bearing.
    #   View origin follows eye each frame, as each front-end moves it (`moveOriginView`).
    const
      duration = 0.35
      reaches = [40.0, 1.0e3, 1.0e5, 3.19e6]  #  Sweep star's reach from eye as pick is made.
    let centres = [
      Position(x: 1.0, y: 0.0, z: 0.0),
      Position(x: 698390.5004, y: -953804.3279, z: -2043454.915),
    ]
    for centre in centres:
      for out_to in out_to_aim:
        for reach in reaches:
          for is_pointer in [true, false]:
            var camera = cameraAround(centre, 12.0, out_to)
            let
              axes = camera.frame
              place = camera.eye + reach * axes.forward + 0.1 * reach * axes.axis_right -
                  0.05 * reach * axes.axis_up
            var (scene, picked) = initScenePicked(place.toMultivector)
            scene.setRadius(picked.at(0), RADIUS_OBJECT_LEAST)
            # List pick starts wheeled in under fit, so it eases out to fit pointer pick
            #   comes in to.
            if not is_pointer: camera.dollyTo(9.4e-8)
            discard camera.moveOriginView
            var
              tween: CameraTween
              pointer =
                if is_pointer: some(PointerPick(handle: picked.at(0)))
                else: none(PointerPick)
            tween.offerAim(
              camera,
              scene,
              picked,
              none(Preview),
              camera.drawExtentFor(height_aim, 0.0),
              width_aim,
              height_aim,
              0.0,
              duration,
              pointer,
            )
            for step in 1..5:
              discard camera.moveOriginView
              tween.advance(camera, duration * float(step) / 5.0, easeOutCubic)
            discard camera.moveOriginView
            check tween.is_arrived
            # Pivot on star, read about camera's own origin, through orbit as before it.
            var turned = camera
            turned.orbit(0.7, 0.3)
            let
              off = norm(camera.pivot - place.toView(camera.originView))
              off_turned = norm(turned.pivot - place.toView(turned.originView))
            check off <= share_pivot_off_max * camera.distance
            check off_turned <= share_pivot_off_max * camera.distance


  test "a depth spanning a fraction of the frame is read off the lens":
    # Two units across at half of 45-degree frame: `2/(2*0.5*tan 22.5) = 4.83`.
    let camera = stanceAim(Direction(x: 1, y: 0, z: 0))
    check abs(depthSpanning(2.0, 0.5, camera) - 2.0 / (2.0 * 0.5 * tan(degToRad(22.5)))) < 1.0e-9
    check depthSpanning(0.0, 0.5, camera) == DISTANCE_LIMIT_NEAR


  test "a plane picked by pointer is brought to its size, centred both ways":
    # Disc's centre comes to middle of frame, at reach where its diameter spans.
    #   `FRACTION_HEIGHT_APPROACH_PLANE` of that frame, from too far and from too near
    #   alike, with angles standing.
    const
      duration = 0.35
      aspect = float(width_aim) / float(height_aim)
    let ground = planeThrough(ORIGIN.toMultivector, UP_WORLD.toMultivector)
    for distance in [12.0, 1.0]:
      var camera = cameraAround(ORIGIN, distance, Direction(x: 7, y: 6, z: 5))
      let (azimuth, elevation) = (camera.azimuth, camera.elevation)
      var (scene, picked) = initScenePicked(ground)
      let scale = camera.drawExtentFor(height_aim, 0.0)
      var
        tween: CameraTween
        pointer = some(PointerPick(handle: picked.at(0)))
      tween.offerAim(
        camera,
        scene,
        picked,
        none(Preview),
        scale,
        width_aim,
        height_aim,
        0.0,
        duration,
        pointer,
      )
      tween.settle(camera)
      let seat = anchorFor(ground, none(Position), scale)
      check seat.isSome
      let wanted = depthSpanning(2.0 * EXTENT_PLANE_F, FRACTION_HEIGHT_APPROACH_PLANE, camera)
      check abs(camera.distance - wanted) < 1.0e-6
      # Disc's own centre is pivot, and pivot is middle of frame.
      check camera.pivot =~ seat.get
      let pixel = projectToScreen(
        camera.initMatrixViewProjection(aspect), width_aim, height_aim, seat.get
      )
      check abs(pixel.x - float(width_aim) / 2.0) < 0.01
      check abs(pixel.y - float(height_aim) / 2.0) < 0.01
      # Read off sight direction, so within ulp of what was asked; see above.
      check camera.azimuth =~ azimuth
      check camera.elevation =~ elevation


  test "a group picked by pointer frames as ever":
    # Group has to fit, which one object's reach cannot promise: `stanceFor`.
    const duration = 0.35
    var camera = stanceAim(Direction(x: -1, y: 25, z: 5))
    let (scene_two, picked_two) = initScenePicked(
      Position(x: 14.0, y: -11.0, z: 3.0).toMultivector,
      Position(x: -9.0, y: 12.0, z: -5.0).toMultivector,
    )
    var
      tween_two: CameraTween
      pointer = some(PointerPick(handle: picked_two.at(1)))
    tween_two.offerAim(
      camera,
      scene_two,
      picked_two,
      none(Preview),
      camera.drawExtentFor(height_aim, 0.0),
      width_aim,
      height_aim,
      0.0,
      duration,
      pointer,
    )
    check tween_two.goal.isSome
    check tween_two.destination ==
        framedFor(scene_two, picked_two, camera)


  test "a drag inside the ease still lands the pivot on the group's middle":
    # Reader who adds object and turns at once turns about middle of what is picked.
    #   Drag used to mark ease arrived where it stood.
    #   Standing offer read held goal as answered.
    #   So pivot stopped partway and orbit swung about empty point.
    const duration = 0.35
    let
      one = Position(x: 2.0, y: 1.0, z: 0.5)
      two = Position(x: 0.0, y: 3.0, z: 1.5)
      middle = Position(x: 1.0, y: 2.0, z: 1.0)
    var camera = stanceAim(Direction(x: 12, y: 10, z: 5))
    camera = camera.placed(camera.stanceRepivoted(one))
    let (scene, picked) = initScenePicked(one.toMultivector, two.toMultivector)
    var tween: CameraTween
    tween.offerAim(
      camera,
      scene,
      picked,
      none(Preview),
      camera.drawExtentFor(height_aim, 0.0),
      width_aim,
      height_aim,
      0.0,
      duration,
    )
    check not (tween.destination.motor == camera.motor)  # Ease armed toward middle.
    tween.advance(camera, 0.2 * duration, easeOutCubic)
    check norm(camera.pivotWorld - middle) > 0.1  # Partway, not there yet.
    # Reader turns now, as drag does: every camera verb gives up ease first.
    tween.abandon()
    # Same turns on camera no ease carries, to read way round reader alone would face.
    var turned_alone = camera
    camera.orbit(0.4, 0.1)
    turned_alone.orbit(0.4, 0.1)
    for step in 3..5:
      # Frame loop's order: ease first, then same standing offer, which must not re-arm.
      let now = duration * float(step) / 5.0
      tween.advance(camera, now, easeOutCubic)
      tween.offerAim(
        camera,
        scene,
        picked,
        none(Preview),
        camera.drawExtentFor(height_aim, 0.0),
        width_aim,
        height_aim,
        now,
        duration,
      )
      camera.orbit(0.05, 0.0)  # Drag goes on through rest of ease.
      turned_alone.orbit(0.05, 0.0)
    check tween.is_arrived
    check camera.pivotWorld =~ middle
    # Turn stays reader's: ease carries pivot alone, never way round they faced.
    check camera.frame.forward =~ turned_alone.frame.forward
    check camera.frame.axis_up =~ turned_alone.frame.axis_up
    # Middle stands at middle of frame once pivot is there.
    let at = projectToScreen(
      camera.initMatrixViewProjection(float(width_aim) / float(height_aim)),
      width_aim,
      height_aim,
      middle.toView(camera.originView),
    )
    check abs(at.x - float(width_aim) / 2.0) < 0.01
    check abs(at.y - float(height_aim) / 2.0) < 0.01
    # Settling drag-held ease slides pivot home too, rather than undoing turn.
    var settled = stanceAim(Direction(x: 12, y: 10, z: 5))
    settled = settled.placed(settled.stanceRepivoted(one))
    var held: CameraTween
    held.offerAim(
      settled,
      scene,
      picked,
      none(Preview),
      settled.drawExtentFor(height_aim, 0.0),
      width_aim,
      height_aim,
      0.0,
      duration,
    )
    held.abandon()
    settled.orbit(0.4, 0.1)
    let forward_held = settled.frame.forward
    held.settle(settled)
    check settled.pivot =~ middle
    check settled.frame.forward =~ forward_held


  test "a pointer re-pick of an object the camera already holds aims afresh":
    # Standing offer ignores goal it holds.
    #   So same object picked again after wheel took reader off went nowhere.
    #   That is "sometimes it doesn't zoom in".
    const duration = 0.35
    var camera = stanceAim(Direction(x: 12, y: 10, z: 3))
    let
      eye = camera.eye
      axes = camera.frame
      place = eye + 20.0 * axes.forward + 2.0 * axes.axis_right
    let (scene, picked) = initScenePicked(place.toMultivector)
    var
      tween: CameraTween
      pointer = none(PointerPick)
    tween.offerAim(
      camera,
      scene,
      picked,
      none(Preview),
      camera.drawExtentFor(height_aim, 0.0),
      width_aim,
      height_aim,
      0.0,
      duration,
      pointer,
    )
    tween.settle(camera)
    check tween.is_arrived
    camera.dolly(8.0)  # Reader wheels out; offer stands answered.
    tween.abandon()
    tween.offerAim(
      camera,
      scene,
      picked,
      none(Preview),
      camera.drawExtentFor(height_aim, 0.0),
      width_aim,
      height_aim,
      1.0,
      duration,
      pointer,
    )
    check tween.is_arrived  # Same goal, no pointer: nothing re-armed.
    pointer = some(PointerPick(handle: picked.at(0)))
    tween.offerAim(
      camera,
      scene,
      picked,
      none(Preview),
      camera.drawExtentFor(height_aim, 0.0),
      width_aim,
      height_aim,
      2.0,
      duration,
      pointer,
    )
    check not tween.is_arrived
    check tween.destination.distance < camera.distance


  test "a still camera a resize leaves out of frame eases back, though its goal is held":
    # Standing offer skips goal it holds, and was skipping it while frame rule was broken:
    #   narrowed window left camera unframed, since nothing moving it meant nothing held it.
    const (wide, tall, duration) = (width_aim, height_aim, 0.35)
    var camera = stanceAim(Direction(x: 13, y: 11, z: 6))
    let (scene, picked) = initScenePicked(
      Position(x: 6.0, y: -4.0, z: 1.0).toMultivector,
      Position(x: -3.0, y: 5.0, z: -2.0).toMultivector,
    )
    var
      tween: CameraTween
      pointer = none(PointerPick)
    tween.offerAim(
      camera,
      scene,
      picked,
      none(Preview),
      camera.drawExtentFor(tall, 0.0),
      wide,
      tall,
      0.0,
      duration,
      pointer,
    )
    tween.settle(camera)
    let aim = tween.goal.get
    check aim.isFramed(camera, wide, tall)
    check not aim.isFramed(camera, tall div 2, tall)
    tween.offerAim(
      camera,
      scene,
      picked,
      none(Preview),
      camera.drawExtentFor(tall, 0.0),
      tall div 2,
      tall,
      1.0,
      duration,
      pointer,
    )
    check not tween.is_arrived
    tween.settle(camera)
    check aim.isFramed(camera, tall div 2, tall)
    # Once back in frame, same offer is answered again rather than re-armed.
    tween.offerAim(
      camera,
      scene,
      picked,
      none(Preview),
      camera.drawExtentFor(tall, 0.0),
      tall div 2,
      tall,
      2.0,
      duration,
      pointer,
    )
    check tween.is_arrived


  test "a stance history restores stays while framed, and eases back where it is not":
    # Aim restored scene reads can be new, and new aim eases camera wherever it stands.
    #   Step has tween adopt it as delivered, so frame rule alone moves camera then.
    const (wide, tall, duration) = (width_aim, height_aim, 0.35)
    let
      (scene, picked) = initScenePicked(
        Position(x: 6.0, y: -4.0, z: 1.0).toMultivector,
        Position(x: -3.0, y: 5.0, z: -2.0).toMultivector,
      )
      opening = stanceAim(Direction(x: 13, y: 11, z: 6))
      aim = aimFor(scene, picked, none(Preview)).get
    var
      tween: CameraTween
      pointer = none(PointerPick)
    # Framed from further out than fit asks: nothing moves it.
    var camera = opening.placed(stanceFor(aim, opening, wide, tall))
    camera.comeIn(-5.0)
    let stance_far = camera.stance
    check aim.isFramed(camera, wide, tall)
    tween.adoptNext()
    tween.offerAim(
      camera,
      scene,
      picked,
      none(Preview),
      camera.drawExtentFor(tall, 0.0),
      wide,
      tall,
      0.0,
      duration,
      pointer,
    )
    check tween.is_arrived
    check camera.stance == stance_far
    # Restored well inside fit: rule is broken, so ease backs camera out to it.
    camera.comeIn(12.0)
    check not aim.isFramed(camera, wide, tall)
    tween.adoptNext()
    tween.offerAim(
      camera,
      scene,
      picked,
      none(Preview),
      camera.drawExtentFor(tall, 0.0),
      wide,
      tall,
      1.0,
      duration,
      pointer,
    )
    check not tween.is_arrived
    tween.settle(camera)
    check aim.isFramed(camera, wide, tall)
    # Nothing picked: adoption lapses with goal, so later pick aims afresh.
    tween.adoptNext()
    tween.offerAim(
      camera,
      scene,
      Selection(),
      none(Preview),
      camera.drawExtentFor(tall, 0.0),
      wide,
      tall,
      2.0,
      duration,
      pointer,
    )
    check tween.goal.isNone and not tween.is_adopting


  test "an aim widens by exactly the objects folded into it":
    let
      (a, b) = (Position(x: 3.0, y: 0.0, z: 0.0), Position(x: -3.0, y: 0.0, z: 0.0))
      aim_one = none(CameraAim).aimIncluding(a.toMultivector)
    check aim_one.get.sphere.get.centre =~ a
    check aim_one.get.sphere.get.radius =~ 0.0

    let aim_two = aim_one.aimIncluding(b.toMultivector)
    check aim_two.get.sphere.get.centre =~ ORIGIN
    check aim_two.get.sphere.get.radius =~ 3.0
    # Bound cannot be widened by ball it already holds.
    #   So folding one in twice leaves it exactly as it was.
    #   As *bound*, aim is set and not tally.
    check aim_two.aimIncluding(a.toMultivector).get.sphere.get ==
        aim_two.get.sphere.get
    # Its **middle** is tally, because middle is: fold `a` again and mean of
    #     three leans back toward it.
    #   That is why `framing.watched` yields each object once.
    #     Unary preview naming its own operand twice must not weigh it twice.
    check aim_two.get.centroid.get =~ ORIGIN
    # Sum's weight is count -- which is what lets one field say both.
    check aim_two.get.centroid_sum.get[Basis.E4] =~ 2.0
    let aim_thrice = aim_two.aimIncluding(a.toMultivector)
    check aim_thrice.get.centroid.get =~ Position(x: 1.0, y: 0.0, z: 0.0)
    check aim_thrice.get.centroid_sum.get[Basis.E4] =~ 3.0

    let horizon = attitude(LINES[0])  # Line's attitude is horizon point.
    check isHorizon(horizon)
    let aim_star = none(CameraAim).aimIncluding(horizon)
    check aim_star.get.heading.isSome
    check aim_star.get.sphere.isNone  # Star is nowhere, so it widens nothing.


  test "an object that draws nothing aims at nothing":
    var empty: Multivector
    check aimFor(empty).isNone


  proc aimOn(centre: Position, radius = 0.0): CameraAim =
    ## Name bare requirement for tween cases below.
    ##   Cases are about ease rather than about what any particular geometry asks for.
    CameraAim(sphere: some(SphereWorld(centre: centre, radius: radius)))

  proc placeOn(camera: Camera, pivot: Position): CameraStance =
    ## Move camera's placement onto pivot, leaving its orbit exactly as it stands.
    camera.stanceRepivoted(pivot)


  test "a tween eases toward its destination and lands on it exactly at the duration":
    const duration = 0.35
    var
      camera = cameraAround(ORIGIN, 12.0, Direction(x: 7, y: 0, z: 3))
      tween: CameraTween
    let arrival = Position(x: 10.0, y: 0.0, z: 0.0)
    tween.aimAt(camera, aimOn(arrival), camera.placeOn(arrival), 0.0, duration)

    # Partway: strictly between start and destination, and monotonic toward it.
    var previous = 0.0
    for step in 1..4:
      let now = duration * float(step) / 5.0
      tween.advance(camera, now, easeOutCubic)
      check camera.pivot.x > previous
      check camera.pivot.x < arrival.x
      previous = camera.pivot.x

    tween.advance(camera, duration, easeOutCubic)
    check camera.pivot.x =~ arrival.x
    # Arrived, so nothing left to carry.
    #   But goal is kept, not dropped.
    #   So caller still offering it every frame is recognised rather than re-armed.
    check tween.is_arrived
    check tween.goal.isSome


  test "a tween eases its distance too, geometrically rather than linearly":
    # Distance is multiplicative quantity -- wheel and `FACTOR_DOLLY_PRESS` scale it.
    #   -- so midpoint of ease from 10 to 40 is 20, not 25.
    const duration = 0.35
    var
      camera = cameraAround(ORIGIN, 10.0, Direction(x: 7, y: 0, z: 3))
      tween: CameraTween
      arrival = camera.stance
    arrival.distance = 40.0
    tween.aimAt(camera, aimOn(ORIGIN, 3.0), arrival, 0.0, duration)
    tween.advance(camera, duration * 0.4, easeOutCubic)
    check camera.distance =~ 10.0 * pow(4.0, easeOutCubic(0.4))
    check not (camera.distance =~ 10.0 + 30.0 * easeOutCubic(0.4))  # Not linear reading.
    tween.advance(camera, duration, easeOutCubic)
    check camera.distance =~ 40.0


  test "a tween lands on its destination's distance to the pivot at every decade down to the floor":
    # Distance to pivot eases through its logarithm, so it is held off zero first.
    #   It is held at `DISTANCE_LIMIT_NEAR` as every distance to pivot is.
    #     Pointer pick of star at least radius asks 2.4e-7.
    #   Read relatively, since `=~` floors its tolerance at one unit.
    let from_stance = stanceAround(ORIGIN, 19.0, Direction(x: 10, y: 15, z: 6))
    for power in -9..2:
      var to_stance = from_stance
      to_stance.distance = pow(10.0, float(power))
      let
        landed = toward(from_stance, to_stance, 1.0)
        halfway = toward(from_stance, to_stance, 0.5)
      check abs(landed.distance / to_stance.distance - 1.0) < 1.0e-9
      check abs(halfway.distance / sqrt(19.0 * to_stance.distance) - 1.0) < 1.0e-9


  test "repivoting mid-flight continues from where the camera reached":
    const duration = 0.35
    var
      camera = cameraAround(ORIGIN, 12.0, Direction(x: 7, y: 0, z: 3))
      tween: CameraTween
    let first = Position(x: 10.0, y: 0, z: 0)
    tween.aimAt(camera, aimOn(first), camera.placeOn(first), 0.0, duration)
    tween.advance(camera, duration * 0.5, easeOutCubic)
    let reached = camera.pivot.x
    check reached > 0.0 and reached < 10.0

    # Goal that moves must not snap camera back to where last ease began.
    let second = Position(x: 20.0, y: 0, z: 0)
    tween.aimAt(camera, aimOn(second), camera.placeOn(second), duration * 0.5, duration)
    check camera.placed(tween.stance_from).pivot.x =~ reached
    tween.advance(camera, duration * 0.5 + 0.001, easeOutCubic)
    check camera.pivot.x >= reached  # Continues forward, never jumps backward.


  test "offering the goal it already holds does not restart the ease":
    const duration = 0.35
    var
      camera = cameraAround(ORIGIN, 12.0, Direction(x: 7, y: 0, z: 3))
      tween: CameraTween
    let arrival = Position(x: 10.0, y: 0, z: 0)
    tween.aimAt(camera, aimOn(arrival), camera.placeOn(arrival), 0.0, duration)
    tween.advance(camera, duration * 0.5, easeOutCubic)
    # Same goal, offered again.
    #   Its destination is read off camera as it now stands.
    #     That is exactly as standing offer would recompute it.
    tween.aimAt(camera, aimOn(arrival), camera.placeOn(arrival), duration * 0.5, duration)
    check tween.started == 0.0  # Clock untouched, so ease still ends on time.


  test "a tween turns the short way round the azimuth circle":
    # Angle just past -pi is next door to one just short of +pi, not most of turn.
    const duration = 0.35
    var
      camera = cameraAround(ORIGIN, 12.0, Direction(x: -7, y: 1, z: 0))
      tween: CameraTween
    let arrival = stanceAround(ORIGIN, 12.0, Direction(x: -7, y: -1, z: 0))
    tween.aimAt(camera, aimOn(Position(x: 1, y: 0, z: 0)), arrival, 0.0, duration)
    tween.advance(camera, duration * 0.5, easeOutCubic)
    # Azimuth wraps to (-pi, pi] now, because it is read off sight direction through
    #   `arctan2`. Stored one ran on past +pi. So step is read on circle, not raw.
    var onward = camera.azimuth - 3.0
    if onward > PI: onward -= TAU
    if onward < -PI: onward += TAU
    check onward > 0.0  # Onward past +pi, not back down through zero.


  test "settle puts the camera on its destination at once":
    var
      camera = cameraAround(ORIGIN, 12.0, Direction(x: 7, y: 0, z: 3))
      tween: CameraTween
    let arrival = stanceAround(ORIGIN, 30.0, Direction(x: 7, y: 11, z: 7))
    tween.aimAt(camera, aimOn(ORIGIN, 2.0), arrival, 0.0, 0.35)
    tween.settle(camera)
    check camera.azimuth =~ camera.placed(arrival).azimuth
    check camera.elevation =~ camera.placed(arrival).elevation
    check camera.distance =~ 30.0
    check tween.is_arrived


  test "an arrived tween stops writing, so the user's own camera move survives":
    # Bug this pins: aim rule offers selection's goal every frame.
    #   While tween cleared its goal on arrival, that standing offer re-armed ease each frame.
    #     It re-armed it from wherever user had just panned to, and dragged camera straight back.
    #   Panning was dead for as long as anything stayed selected.
    var
      camera = cameraAround(ORIGIN, 12.0, Direction(x: 7, y: 0, z: 3))
      tween: CameraTween
    let
      arrival = Position(x: 4, y: 1, z: 2)
      goal = aimOn(arrival)
    tween.aimAt(camera, goal, camera.placeOn(arrival), 0.0, 0.35)
    tween.advance(camera, 0.35, easeOutCubic)
    check tween.is_arrived
    check camera.pivot =~ arrival

    # User moves camera, and same goal keeps being offered every frame after.
    camera.travel(0.0, 3.0, 2.0)
    let pivot_panned = camera.pivot
    for frame in 1..10:
      let now = 0.35 + 0.016 * float(frame)
      tween.aimAt(camera, goal, camera.placeOn(arrival), now, 0.35)
      tween.advance(camera, now, easeOutCubic)
    check camera.pivot =~ pivot_panned


  test "halt hands the camera to the user without re-arming the standing offer":
    # Pan places pivot itself, so ease stops outright and pivot stays where reader put it.
    #   `release` here would be actively wrong, and was: it clears goal.
    #     So aim rule's own standing offer is seen as new on very next frame.
    #     It takes camera straight back.
    #   Keeping goal and marking it done is what makes that offer read as already answered.
    var
      camera = cameraAround(ORIGIN, 12.0, Direction(x: 7, y: 0, z: 3))
      tween: CameraTween
    let
      arrival = Position(x: 4, y: 1, z: 2)
      goal = aimOn(arrival)
    tween.aimAt(camera, goal, camera.placeOn(arrival), 0.0, 0.35)
    tween.advance(camera, 0.10, easeOutCubic)  # Mid-flight, nowhere near arrival.
    check not tween.is_arrived

    camera.travel(0.0, 3.0, 2.0)
    tween.halt()
    let pivot_panned = camera.pivot
    for frame in 1..40:
      let now = 0.10 + 0.016 * float(frame)
      tween.aimAt(camera, goal, camera.placeOn(arrival), now, 0.35)
      tween.advance(camera, now, easeOutCubic)
    check camera.pivot =~ pivot_panned


  test "a wheel or right drag inside the ease lands the pivot on what is picked, or stops it":
    # Selection's wheel and right drag turn and dolly about pivot it already has.
    #   So pivot finishes arriving.
    #   Halt there stood it where ease had carried it.
    #     Notch two frames into pick's ease left it 4.80 units off point picked.
    #     Every zoom after dollied about that.
    # Free flight's lands pivot on what pointer is over, so ease stops where camera stands.
    var
      camera = cameraAround(ORIGIN, 12.0, Direction(x: 7, y: 0, z: 3))
      tween: CameraTween
    let
      arrival = Position(x: 4, y: 1, z: 2)
      goal = aimOn(arrival)
    tween.aimAt(camera, goal, camera.placeOn(arrival), 0.0, 0.35)
    tween.advance(camera, 0.10, easeOutCubic)  # Mid-flight, nowhere near arrival.
    check norm(camera.pivot - arrival) > 0.1
    var
      free = camera
      tween_free = tween

    tween.yieldOrHalt(has_selection = true)
    camera.dolly(0.8)  # Selection's notch, about pivot.
    let distance_dollied = camera.distance
    for frame in 1..40:
      let now = 0.10 + 0.016 * float(frame)
      tween.aimAt(camera, goal, camera.placeOn(arrival), now, 0.35)
      tween.advance(camera, now, easeOutCubic)
    check tween.is_arrived
    check camera.pivot =~ arrival
    check camera.distance =~ distance_dollied  # Distance stays reader's.

    tween_free.yieldOrHalt(has_selection = false)
    free.travel(0.0, 3.0, 2.0)  # Free flight's pan, which places pivot itself.
    let pivot_panned = free.pivot
    for frame in 1..40:
      let now = 0.10 + 0.016 * float(frame)
      tween_free.aimAt(free, goal, free.placeOn(arrival), now, 0.35)
      tween_free.advance(free, now, easeOutCubic)
    check free.pivot =~ pivot_panned


  test "release lets the same goal aim the camera again":
    # Withdrawing offer is what makes picking same object twice work.
    #   Second pick must aim afresh, not be recognised as one already delivered.
    var
      camera = cameraAround(ORIGIN, 12.0, Direction(x: 7, y: 0, z: 3))
      tween: CameraTween
    let
      arrival = Position(x: 4, y: 1, z: 2)
      goal = aimOn(arrival)
    tween.aimAt(camera, goal, camera.placeOn(arrival), 0.0, 0.35)
    tween.advance(camera, 0.35, easeOutCubic)
    camera.travel(0.0, 3.0, 2.0)
    let pivot_panned = camera.pivot

    tween.release()
    check tween.goal.isNone
    tween.aimAt(camera, goal, camera.placeOn(arrival), 1.0, 0.35)
    check tween.goal.isSome
    check not tween.is_arrived
    tween.advance(camera, 1.0 + 0.35, easeOutCubic)
    check camera.pivot =~ arrival
    check not (camera.pivot =~ pivot_panned)


  test "a plane picked alone from a level view lifts the view to ten degrees off it":
    # Ruling of #454: sliver centred shows nothing, so pick of plane turns view, by least
    #   turn. Level direction of sight, pivot, distance to it and level horizon all survive.
    let
      normal = Direction(x: 0, y: 0, z: 1)
      sine = sin(ANGLE_PLANE_LEAST)
      camera = initCamera(Position(x: 30, y: 22.5, z: 0.9), ORIGIN)
      lifted = camera.placed(camera.stance.stanceLifted(camera, normal))
    check abs(lifted.frame.forward.z + sine) < 1.0e-9
    check lifted.eye.z > 0.0
    check lifted.pivot =~ camera.pivot
    check abs(lifted.distance - camera.distance) < 1.0e-9
    check lifted.azimuth =~ camera.azimuth
    check abs(lifted.rollHeld.get) < 1.0e-9
    # From below, view goes ten degrees under plane, rather than over it.
    let
      below = initCamera(Position(x: 30, y: 22.5, z: -0.9), ORIGIN)
      lowered = below.placed(below.stance.stanceLifted(below, normal))
    check abs(lowered.frame.forward.z - sine) < 1.0e-9
    check lowered.eye.z < 0.0
    # Sight lying in plane takes side world up leans to.
    let
      level = initCamera(Position(x: 30, y: 22.5, z: 0.0), ORIGIN)
      raised = level.placed(level.stance.stanceLifted(level, normal))
    check raised.eye.z > 0.0
    check abs(raised.frame.forward.z + sine) < 1.0e-9
    # Upright plane lifts eye off its own face, on side eye stood.
    let
      wall = Direction(x: 1, y: 0, z: 0)
      beside = initCamera(Position(x: 0.5, y: 20.0, z: 3.0), ORIGIN)
      turned = beside.placed(beside.stance.stanceLifted(beside, wall))
    check abs(abs(turned.frame.forward.x) - sine) < 1.0e-9
    check turned.eye.x > 0.0
    # Sight already ten degrees or more off plane turns nothing.
    let
      steep = initCamera(Position(x: 24, y: 18, z: 16), ORIGIN)
      kept = steep.placed(steep.stance.stanceLifted(steep, normal))
    check kept.eye =~ steep.eye
    check kept.frame.forward =~ steep.frame.forward


  test "a plane picked through the standing offer lifts the view, and a point turns nothing":
    # Wiring: lift is offer's, on pick of plane alone, and on no other pick.
    let ground = ORIGIN.toMultivector ∧ Position(x: 1.0, y: 0.0, z: 0.0).toMultivector ∧
        Position(x: 0.0, y: 1.0, z: 0.0).toMultivector
    var
      (scene, picked) = initScenePicked(ground)
      camera = initCamera(Position(x: 30, y: 22.5, z: 0.9), ORIGIN)
      tween: CameraTween
    tween.offerAim(
      camera,
      scene,
      picked,
      none(Preview),
      camera.drawExtentFor(height_aim, 0.0),
      width_aim,
      height_aim,
      0.0,
      0.35,
    )
    tween.advance(camera, 0.35, easeOutCubic)
    check abs(camera.frame.forward.z + sin(ANGLE_PLANE_LEAST)) < 1.0e-6
    check camera.eye.z > 0.0
    var
      (scene_point, picked_point) = initScenePicked(ORIGIN.toMultivector)
      camera_point = initCamera(Position(x: 30, y: 22.5, z: 0.9), ORIGIN)
      tween_point: CameraTween
    let elevation_start = camera_point.elevation
    tween_point.offerAim(
      camera_point,
      scene_point,
      picked_point,
      none(Preview),
      camera_point.drawExtentFor(height_aim, 0.0),
      width_aim,
      height_aim,
      0.0,
      0.35,
    )
    tween_point.advance(camera_point, 0.35, easeOutCubic)
    check camera_point.elevation =~ elevation_start


  test "an object of any coefficients is one the camera can be offered":
    # Fault: 1e155 typed into ground's `e 1` ended program while it was staged, before anybody
    #   saved it (repository issue 1999).
    # Domain: point, line, plane and zero, each with one coefficient at each 22nd decade of doubles.
    #   Then values whose every coefficient is drawn over whole range, from generator of its own.
    # Each is offered staged and picked, and camera eases to it.
    const drawn = 500  # Draw this many values of coefficients of any size.
    var
      generator = initRand(1999)
      (scene, picked) = initScenePicked(Multivector())  # One scene, since each costs its capacity.
    proc offerEach(m: Multivector) =
      ## Offer `m` staged, then picked, and check that camera still stands somewhere.
      checkpoint &"offered `{m}`"
      scene.setGeometryAt(picked.at(0), m)
      for is_staged in [true, false]:
        let staged =
          if is_staged: some(previewStaging(m, RADIUS_OBJECT_DEFAULT)) else: none(Preview)
        var
          camera = stanceAim(out_to_aim[2])
          tween: CameraTween
        for now in [0.0, 0.35]:  # Offered, then landed.
          tween.offerAim(
            camera,
            scene,
            (if is_staged: Selection() else: picked),
            staged,
            camera.drawExtentFor(height_aim, 0.0),
            width_aim,
            height_aim,
            now,
            0.35,
          )
          tween.advance(camera, now, easeOutCubic)
          discard camera.moveOriginView
        for x in [camera.eyeWorld.x, camera.eyeWorld.y, camera.eyeWorld.z, camera.distance]:
          check x.classify notin {fcNan, fcInf, fcNegInf}
    for base in [GENERAL_FIRST[0], GENERAL_FIRST[1], GENERAL_FIRST[2], Multivector()]:
      for b in Basis:
        for exponent in countup(-308, 308, 22):
          var m = base
          m[b] = pow(10.0, float(exponent))
          m.offerEach
      # File can hold value that is not finite.
      for value in [NaN, Inf, NegInf]:
        for b in Basis:
          var m = base
          m[b] = value
          m.offerEach
    for _ in 1..drawn:
      var m: Multivector
      let grade = generator.rand(1..3)
      for b in Basis:
        if int(b.grade) == grade or generator.rand(20) == 0:
          m[b] = float(2 * generator.rand(1) - 1) * pow(10.0, generator.rand(-308.0..308.0))
      m.offerEach
