## Keep whatever is being worked on in frame: point camera so every selected object is in view.
##
## One rule, applied once per frame by both front-ends rather than at each event.
##   So no path changing scene has to know camera exists.
## What it watches, in order:
##
##   |----------------------|-----------------------------------------------------------|
##   | Staged preview       | Thing being made, whatever is selected: open edit         |
##   |                      |   session's geometry alone, or apply picker's answer      |
##   |                      |   together with operands it names.                        |
##   | Selection            | Every picked object, together.                            |
##   | Neither              | Nothing; standing offer is withdrawn (`release`).         |
##   |----------------------|-----------------------------------------------------------|
##
## *In view* is `picking.isShownCentrally`.
##   Point's dot and finite plane's whole disc are inside centred box; line merely crosses it.
## *Framed* means camera's pivot moves to middle of everything finite picked.
##   Orbit distance grows until every one satisfies that test.
##   Grows only if it must, never shrinks.
## Lives above `picking` because folding selection needs `Selection`.
##   `picking` cannot import it: `selection` imports `marker`, which imports `picking`.
## Aim is world's, as geometry is, so it compares equal frame to frame while view origin moves.
##   Every place it names is read about camera's view origin where frame uses it.
##   Destination stance is held about that origin too, as camera is (`CameraStance.origin`).
##
## Shared by desktop (`main.nim`) and browser (`bridge.nim`) render paths.
##   Rule was once written out in each, duplication that drifted.

{.experimental: "strictFuncs".}

import std/[math, options]

import pga
import ./[boundary, camera, objects, picking, scene, selection, tessellate]



#[ Framing Configuration ]#

const  #  Fix slack of framing, and size and least angle that pointer pick comes in to.
  SLACK_FRAMED* = 1.0e-9
    ## Allow eye this fraction of fitting reach inside it, and still count as framed.
    ##   Frame rule is floor, and `camera.stepOutTo` solves for eye standing exactly on that floor.
    ##     Bare `>=` against figure solver lands on fails by one ulp.
    ##     Framing then reported its own answer as unframed.
    ##   Relative, not absolute: reach spans thousandths of unit to millions of them.
    ##   Round trip is eye to motor to dolly and back, handful of operations on doubles.
    ##     So relative error is about 1e-14.
    ##   This is million times that, and still sixty nanometres at one astronomical unit.
    ##   Three searches over projections stood here, and `camera.stepOutTo` replaced all of them.
    ##     Their halving counts went with them.
  FRACTION_HEIGHT_APPROACH_POINT* = 0.01
    ## Fix how much of frame's height picked dot's disc spans once pointer pick has come in.
    ##   Chosen by eye: sixth of frame was too close, object filling view with nothing about it.
    ##     Twentieth was still too close.
    ##     Hundredth is disc rather than dot, with its neighbourhood in frame.
    ##   Also floor every other pick of dot eases out to; see `stanceFitted`.
  FRACTION_HEIGHT_APPROACH_PLANE* = 0.40
    ## Fix how much of frame's height picked plane's disc spans once pick has come in.
    ##   Disc's major axis, whatever its tilt.
    ##   Chosen by eye beside point's.
    ##     Plane that only ever pulled back to keep its rim on screen never came to be looked at.
  ANGLE_PLANE_LEAST* = degToRad(10.0)
    ## Fix least angle sight stands off plane picked alone, in radians: ruling of #454.
    ##   Plane nearer level with sight than this draws as sliver.
    ##     Pick of it lifts view by least turn that reaches this; see `stanceLifted`.


type PointerPick* = object  ## Define pick made by pointer, awaiting camera's aim.
  ##   Front-end records it beside selection change; `offerAim` consumes it next frame.
  ##   What pointer picked is centred as camera comes in; see `stanceApproaching`.
  ##     Where pointer stood is not held: aim reads object's own anchor, not clicked pixel.
  handle*: int  ## Name object clicked or tapped.



#[ What Is Being Watched ]#

iterator handlesWatched*(scene: Scene, picked: Selection, staged: Option[Preview]): int =
  ## Walk handles camera is asked to show, in order module doc states.
  ##   Something staged takes whole offer: it is thing being made.
  ##     Selection beside it is not what reader looks at.
  ##     Staged geometry is no handle; see `watched`.
  ##   What goes with it depends on where it came from, which `Preview.operands` says.
  ##     Preview named operands, so they are framed *with* it.
  ##       Result judged without objects it was applied to is half picture.
  ##     Open edit session names none, and must not.
  ##       Its staged geometry *replaces* object selected beside it.
  ##   Skips handles gone dead since selection was made.
  ##     Selection outlives removal of what it names.
  ##     Operand can go same way with picker left open across delete.
  if staged.isSome:
    if staged.get.operands.isSome:
      let (first, second) = staged.get.operands.get
      # Yield unary operation's operand once.
      #   Bound cannot be widened by ball it holds, but middle folded twice is pulled toward.
      #   Camera turns about that middle.
      for handle in (if first == second: @[first] else: @[first, second]):
        if scene.isAlive(handle): yield handle
  else:
    for position in 0..<picked.len:
      let handle = picked.at(position)
      if scene.isAlive(handle): yield handle


iterator watched*(
  scene: Scene, picked: Selection, staged: Option[Preview]
): (Multivector, Option[Position]) =
  ## Walk whatever camera is asked to show, in order module doc states, staged geometry first.
  ##   Each comes beside anchor its disc is drawn about where it has one: plane's creation
  ##   anchor, see `scene.creationAnchor`.
  ##   Handles are `handlesWatched`'s; frame holding their placements reads those instead.
  if staged.isSome: yield (staged.get.geometry, staged.get.anchor)
  for handle in handlesWatched(scene, picked, staged):
    yield (scene.geometryAt(handle), scene.anchorOverrideAt(handle))


func kindFinite(placed: Placement): Option[Kind] =
  ## Name finite shape placement stands for: none in horizon, and for no geometry.
  case placed.kind
  of Case.PointAt: some(Kind.Point)
  of Case.LineThrough: some(Kind.Line)
  of Case.PlaneOn: some(Kind.Plane)
  of Case.Nothing, Case.PointToward, Case.LineAcross, Case.PlaneEverywhere: none(Kind)


func reachOfPlacement(placed: Placement, radius: float): float =
  ## Measure how far one placed object stands from world origin, disc's reach included.
  ##   Zero for horizon kinds and nothing: neither has place to clip.
  ##   `radius` is point's drawn radius, added so far clip holds whole disc.
  case placed.kind
  of Case.PointAt:
    norm(placed.at - Position(x: 0, y: 0, z: 0)) + radius
  of Case.LineThrough:
    norm(placed.at - Position(x: 0, y: 0, z: 0))
  of Case.PlaneOn:
    norm(placed.at - Position(x: 0, y: 0, z: 0)) + EXTENT_PLANE_F
  else: 0.0


proc placeEvery*(placed: var PlacementsWhole, scene: Scene) =
  ## Place every live handle through algebra, into `placed` by handle.
  ##   Each frame's first step, on both front-ends.
  ##     Placing side runs for whole scene, still or moving.
  ##     Every walk of that frame reads answer (reach, cull, emission, pick).
  ##   Dead handles keep whatever last occupant left; every walk skips them.
  for handle in 0..<scene.bound:
    if scene.isAlive(handle):
      placed[handle].placeInto(scene.geometryAt(handle), scene.anchorOverrideAt(handle))


proc placeStamped*(placed: var PlacementsWhole, scene: Scene, revision: int) =
  ## Place handles whose placing inputs changed after `revision`, into `placed` by handle.
  ##   For reader landing between two frames, after edit frame has not placed.
  ##     One handle per edit, every handle after restore; see `scene.revisionPlacingAt`.
  ##   Next frame places every handle again, so nothing placed here outlives it.
  for handle in 0..<scene.bound:
    if scene.isAlive(handle) and scene.revisionPlacingAt(handle) > revision:
      placed[handle].placeInto(scene.geometryAt(handle), scene.anchorOverrideAt(handle))


func reachFar*(placed: PlacementsWhole, scene: Scene): float =
  ## Measure how far scene's farthest visible finite object stands from origin.
  ##   For `camera.distanceFar`, from frame's own placements; both front-ends, every frame.
  ##   Sibling of `reachFar(scene)`, which places for itself.
  result = 0.0
  for handle in 0..<scene.bound:
    if not scene.isAlive(handle) or not scene.isVisible(handle): continue
    result = max(result, reachOfPlacement(placed[handle], scene.radiusAt(handle)))


func reachNear*(placed: PlacementsWhole, scene: Scene, sides: ViewSides): float =
  ## Measure how near nearest object that view holds stands to eye.
  ##   For `Camera.reach_near`, from frame's own placements.
  ##   `sides` hold eye, about view origin, and each world place is read about it in components.
  ##     So walk builds nothing for each object (Art. VII.1).
  ##   Only what view holds sets scale: rest is not drawn, and grid would follow it unseen.
  ##     Depth of point beside eye runs to nothing as view turns past it.
  ##   Point: depth along sight, never distance, where its disc lies within sides.
  ##     Object's own middle, with no drawn radius taken off.
  ##     Camera at planet's surface then reads that planet's radius rather than zero.
  ##     Near clip of one four-hundredth of it still holds whole planet.
  ##   Plane: distance to its middle, while ball about its disc lies within sides.
  ##     Middle can stand beside view or behind eye, and disc still cross it.
  ##     Distance is one through whole turn, where depth of that middle runs to nothing.
  ##     Near clip at four-hundredth of it cuts none of disc that eye stands over.
  ##   Line: its distance from eye, where any point of it stands ahead.
  ##     No point of line stands nearer eye, so near clip at four-hundredth of that cuts
  ##         none of its image.
  ##     Read where it passed nearest pivot, line alone 0.01 beside eye set near clip far ahead.
  ##       It lost up to 449 px of its image (#929).
  ##     Never at its support, its point nearest world origin.
  ##       Support stood 4.7e6 units behind eye of line picked far out.
  ##       Next object ahead put near clip at 21.3 units, so line 2.4e-7 off was cut away (#767).
  ##     Nothing either for line square to sight behind eye, within rounding.
  ##       No point of it is drawn.
  ##   Nothing for line or plane nearer eye than `DISTANCE_LIMIT_NEAR`, which eye stands in.
  ##   Horizon kinds answer nothing, as they do for `reachOfPlacement`: neither stands
  ##   anywhere.
  ##   Zero where view holds nothing, which hands scale back to distance to pivot.
  result = 0.0
  # Widen sides by ball about disc: ball reaches further across side that slants more.
  let
    bound_most = max(sides.bound_width, sides.bound_height)
    reach_disc = EXTENT_PLANE_F * sqrt(1.0 + bound_most * bound_most)
  for handle in 0..<scene.bound:
    if not scene.isAlive(handle) or not scene.isVisible(handle): continue
    template place: untyped = placed[handle]  # Alias, which copies on no backend.
      ## Read placement of `handle` in place.
    if place.kind notin {Case.PointAt, Case.LineThrough, Case.PlaneOn}: continue
    var
      off_x = place.at.x - sides.origin.x - sides.eye.x
      off_y = place.at.y - sides.origin.y - sides.eye.y
      off_z = place.at.z - sides.origin.z - sides.eye.z
    if place.kind == Case.LineThrough:
      # Slide support along line to its point nearest eye, in components.
      let
        length_squared = place.toward.x * place.toward.x +
          place.toward.y * place.toward.y + place.toward.z * place.toward.z
        slope = place.toward.x * sides.forward.x + place.toward.y * sides.forward.y +
          place.toward.z * sides.forward.z
      if length_squared > 0.0:
        let along = -(off_x * place.toward.x + off_y * place.toward.y +
            off_z * place.toward.z) / length_squared
        off_x += along * place.toward.x
        off_y += along * place.toward.y
        off_z += along * place.toward.z
      let
        reach = sqrt(off_x * off_x + off_y * off_y + off_z * off_z)
        depth = off_x * sides.forward.x + off_y * sides.forward.y + off_z * sides.forward.z
      if reach < DISTANCE_LIMIT_NEAR: continue
      if abs(slope) <= TOLERANCE_ROUNDING * sqrt(length_squared) and depth <= 0.0: continue
      if result <= 0.0 or reach < result: result = reach
      continue
    let depth = off_x * sides.forward.x + off_y * sides.forward.y + off_z * sides.forward.z
    if place.kind == Case.PlaneOn:
      let reach = sqrt(off_x * off_x + off_y * off_y + off_z * off_z)
      if reach < DISTANCE_LIMIT_NEAR or (result > 0.0 and reach >= result): continue
      if depth <= -EXTENT_PLANE_F: continue
      if sides.isWithinSides(off_x, off_y, off_z, depth, reach_disc): result = reach
      continue
    # Ask sides last, of point that would set reach alone.
    if depth <= 0.0 or (result > 0.0 and depth >= result): continue
    if sides.isWithinSides(off_x, off_y, off_z, depth, scene.radiusAt(handle)): result = depth


proc reachFar*(scene: Scene): float =
  ## Measure how far scene's farthest visible finite object stands from origin.
  ##   For `camera.distanceFar`, for caller holding no frame's placements.
  ##   Sibling of `reachFar(placed, scene)`.
  result = 0.0
  for handle, one in scene.pairs:
    if not one.isVisible: continue
    result = max(
      result, reachOfPlacement(placeObject(one.geometry, one.anchorOverride), one.radius)
    )


func aimFor*(
  scene: Scene,
  picked: Selection,
  staged: Option[Preview],
  placed: PlacementsHeld = PlacementsNone(),
): Option[CameraAim] =
  ## Resolve what camera is asked to bring into view, or none where nothing is.
  ##   Pure function of geometry: see `CameraAim`.
  ##     Its worth: caller re-offering same selection every frame offers something comparing equal.
  ##   `placed` is frame's placements, where caller has them.
  ##     Each handle watched is read from there in place, classified and anchored once in frame.
  ##     Pass nothing and each is placed here instead, as for staged geometry, no handle.
  result = none(CameraAim)
  when placed is PlacementsNone:
    for (m, anchor) in watched(scene, picked, staged):
      result = result.aimIncluding(m, anchor)
  else:
    if staged.isSome: result = result.aimIncluding(staged.get.geometry, staged.get.anchor)
    for handle in handlesWatched(scene, picked, staged):
      result = result.aimIncluding(placed[handle])


func isShownAll*(
  scene: Scene; picked: Selection; staged: Option[Preview]; placement: Camera; width, height: int
): bool =
  ## Report whether every watched object is in view at once, each by own criterion.
  ##   True of nothing at all: camera asked to show no objects shows all of them.
  for (m, anchor) in watched(scene, picked, staged):
    if not isShownCentrally(m, placement, width, height, anchor): return false
  true



#[ Resolving Placement ]#

func isFramed*(aim: CameraAim; camera: Camera; width, height: int): bool =
  ## Report whether camera already holds every finite object `aim` names.
  ##   One comparison against one bounding sphere, and no projection of anything.
  ##   True where `aim` names nothing finite: horizon objects are bound by their own rule.
  ##     Camera asked to hold no finite object holds them all.
  if aim.sphere.isNone: return true
  let
    reach = distanceFitting(aim.sphere.get.radius, camera, width, height, INSET_POINT_SHOWN)
    centre = aim.sphere.get.centre.toView(camera.originView)
  distanceBetween(camera.eye.toMultivector, centre.toMultivector) >= reach * (1.0 - SLACK_FRAMED)


func headingFacing*(aim: CameraAim): Option[Direction] =
  ## Read direction camera should face to show horizon objects `aim` names, or none.
  ##   Horizon point is faced along its own direction.
  ##   Where only lines were asked for, their circle's normal decides what is faced.
  ##     First axis spanning perpendicular to that normal is faced.
  ##     That puts some of that circle in view.
  ##   Point wins where both were asked for, because point is stricter.
  if aim.heading.isSome: return aim.heading
  if aim.normal_crossing.isNone: return none(Direction)
  let axes = spanPerpendicular(ORIGIN_WORLD, aim.normal_crossing.get)
  if axes.isNone: return none(Direction)
  some(axes.get[0])


func isBounded*(aim: CameraAim; camera: Camera; width, height: int): bool =
  ## Report whether camera already satisfies every horizon bound `aim` names.
  ##   True where anything finite was asked for: finite framing wins outright.
  ##     Horizon object then stays selected with its own demand unmet.
  ##     Two can disagree.
  ##     Star behind reader beside point in front has no placement showing both.
  ##   True where no horizon object was asked for.
  ##   True for horizon plane too, which is in view at every orientation.
  if aim.sphere.isSome: return true
  let
    sight = camera.frame.forward.toMultivector
    half = halfAngleCentred(camera, width, height, INSET_POINT_SHOWN)
  # Star has to be on screen: sight within box's half-angle of it. Two freedoms bound.
  #   Unit directions both, so inner product reads cosine of angle between them.
  if aim.heading.isSome:
    return inner(sight, aim.heading.get.toMultivector) >= cos(half) - SLACK_FRAMED
  if aim.normal_crossing.isNone: return true
  # Circle has to cross screen: sight within that half-angle of circle's own plane. One.
  abs(inner(sight, aim.normal_crossing.get.toMultivector)) <= sin(half) + SLACK_FRAMED


func holdHorizon*(camera: var Camera; aim: CameraAim; width, height: int) =
  ## Turn camera least it takes to satisfy every horizon bound `aim` names.
  ##   Turn about line through eye, because horizon object is direction and eye stands.
  ##   Least turn is along great circle from sight toward what is demanded.
  ##     So whatever reader turned across bound survives, and only part through it is given up.
  ##     Camera slides along bound rather than stopping dead.
  ##   Refuses outright where finite framing is also asked for; see `isBounded`.
  if aim.sphere.isSome: return
  if aim.isBounded(camera, width, height): return
  let
    forward = camera.frame.forward
    half = halfAngleCentred(camera, width, height, INSET_POINT_SHOWN)
  let toward =
    if aim.heading.isSome: aim.heading.get
    elif aim.normal_crossing.isSome: aim.normal_crossing.get
    else: return
  # Axis is normal to pencil sight and what is demanded span, which turns one into other:
  #   their join is horizon line, and `directionNormalHorizon` reads its normal.
  #   Parallel pair names no axis.
  #     Every axis square to sight turns it same way off, so camera's own across stands in.
  #     Sight straight down onto ecliptic, its circle's normal, has whole bound to turn through.
  #     Nothing clamps it off pole.
  let
    (sight, demanded) = (forward.toMultivector, toward.toMultivector)
    pencil = sight ∧ demanded
    axis = directionNormalHorizon(pencil, scale = 1.0).get(camera.frame.axis_right)
    cosine = inner(sight, demanded)
  # Angle off inner product and pencil's bulk norm, which is its sine.
  #   `arccos` alone reads 2e-8 radians off parallel pair, twenty times `SLACK_FRAMED`.
  let
    angle_now = arctan2((|∙pencil)[Basis.scalar], cosine)
    angle_held =
      if aim.heading.isSome: half
      # Circle's plane is what sight must come near, so target is quarter turn off normal.
      #   Target stands on whichever side sight already stands.
      else: (
        if cosine >= 0.0: 0.5 * PI - half else: 0.5 * PI + half
      )
  # Positive turn about sight crossed with what is demanded carries sight toward it.
  #   So overshoot is what is given back.
  camera.turnAboutEye(axis, angle_now - angle_held)


func holdFramed*(camera: var Camera; aim: CameraAim; width, height: int) =
  ## Carry eye back out until it holds every finite object `aim` names.
  ##   Floor, not fit: reader standing further out is left alone.
  ##     Only nearer than fitting reach is refused.
  ##   Eye goes back along its own sight, by closed form `stanceFor` pulls back with.
  ##     So nothing turns and nothing slides across.
  ##     Whichever way round reader had got to is kept.
  ##     Camera slides along bound rather than stopping dead against it.
  ##     Straight out from sphere's centre was least move.
  ##     But sphere's centre is not middle of what is picked once three objects part them.
  ##       So that slid view sideways and carried pivot off middle that orbit turns about.
  ##   Pivot is re-stamped at middle's depth, so distance to pivot follows eye rather than
  ##   going stale. Middle stands on sight line after any pick, so there pivot is middle itself.
  ##   Nothing finite named means no bound; horizon objects are bound by their own rule.
  if aim.sphere.isNone: return
  let
    reach = distanceFitting(aim.sphere.get.radius, camera, width, height, INSET_POINT_SHOWN)
    origin = camera.originView
    centre = aim.sphere.get.centre.toView(origin)
  if distanceBetween(camera.eye.toMultivector, centre.toMultivector) >=
      reach*(1.0 - SLACK_FRAMED):
    return
  let back = stepOutTo(camera.eye, centre, -camera.frame.forward, reach)
  camera.slideBy wedge(back, toMultivector(-camera.frame.forward))
  let
    middle = if aim.centroid.isSome: aim.centroid.get.toView(origin) else: centre
    (eye, frame) = camera.sight
    depth = depthAlong(eye, frame.forward, middle)
  if depth > 0.0: camera.repivotToDepth(depth)


func stanceFor*(aim: CameraAim; camera: Camera; width, height: int): CameraStance =
  ## Resolve `aim` against camera as it stands into placement ease should end at.
  ##   Pivot to middle of everything finite picked.
  ##   Distance to pivot pulled back only as far as frame rule demands.
  ##   Never in: rule is floor, so reader standing further out keeps their own framing.
  ##   Turn faces horizon objects only where nothing finite was.
  ##     Finite framing wins outright over facing star, since two can disagree.
  ##     Star behind reader and point in front have no placement showing both.
  ##     Selection with something finite is one reader works on.
  ##   Pivot comes to middle of what was picked even where nothing is pulled back.
  ##     Reader who picks object and turns means to turn about *it*.
  ##     Bound still decides distance to pivot.
  ##   Two searches stood here, and both are gone.
  ##     One bisected distance to pivot between where camera stood and distance whole sphere fits.
  ##       It ran `isShownAll` at each halving.
  ##       `camera.stepOutTo` answers in closed form.
  ##     Other bisected fraction of whole move already showing everything.
  ##       Move is least by construction now: pivot goes to centroid.
  ##       Distance to it gives up exactly what rule demands.
  ##   Price is named in `CameraAim`: one bounding sphere frames line further out than
  ##   crossing frame would need.
  ##   Stance is held about centroid of what was picked, and aim's places are read about it;
  ##   see `camera.stanceRepivotedAt`. Horizon object alone keeps camera's view origin.
  let
    origin = camera.originView
    pivot = if aim.centroid.isSome: aim.centroid.get.toView(origin) else: camera.pivot
  # Framing something finite turns nothing, so whole motion crosses and roll with it.
  let settled =
    if aim.centroid.isSome: camera.stanceRepivotedAt(aim.centroid.get)
    else: camera.stanceRepivoted(pivot)
  if aim.sphere.isNone:
    # Horizon object alone, and it turns only where its own bound is broken.
    #   One already in view keeps reader's own framing, as finite selection already fitting does.
    let facing = aim.headingFacing
    if facing.isNone or aim.isBounded(camera, width, height): return settled
    # Level stance facing that way names that turn, about pivot and at reader's distance to it:
    #   direction alone names no roll, and least turn off steep sight leaves view rolled.
    #   Eye and pivot name it, so no pole collapses.
    let length = sqrt(inner(facing.get.toMultivector, facing.get.toMultivector))
    return stanceFacing(pointAlong(pivot, facing.get, -camera.distance / length), pivot, origin)
  # Pull eye back along its own sight, by least step carrying it out to fitting reach.
  #   Sphere's centre is not pivot, so distance to pivot is not that reach.
  #   Quadratic is what accounts for offset between them.
  let
    placed = camera.placed(settled)
    axes = placed.frame
    reach = distanceFitting(aim.sphere.get.radius, placed, width, height, INSET_POINT_SHOWN)
    centre = aim.sphere.get.centre.toView(placed.originView)
    back = stepOutTo(placed.eye, centre, -axes.forward, reach)
  if back <= 0.0: return settled
  camera.stanceDollied(settled, settled.distance + back)


func stanceApproaching*(
  shaped: Kind, radius: float, place: Position, camera: Camera, scale: DrawExtent
): Option[CameraStance] =
  ## Resolve where camera ends after pick of object alone: object centred, and come in to.
  ##   Pivot goes onto `place` on object itself, so it sits at middle of frame.
  ##     Orbit turns about it rather than about empty point beside it.
  ##     Held under pointer before, on whichever pixel reader clicked.
  ##     Pivot then stood on sight line at that object's depth, units away from object itself.
  ##     Every orbit swung object round screen rather than turning it where it stood.
  ##   Camera slides rather than turns, so angles and roll both survive; see
  ##   `camera.stanceRepivotedAt`.
  ##   How far in depends on shape and on what reader could see.
  ##     Point drawn at floor dot (`DIAMETER_POINT_LEAST`) is only place.
  ##       Camera comes in until its disc spans `FRACTION_HEIGHT_APPROACH_POINT` of frame's height.
  ##       Moon picked from 168 units out becomes moon.
  ##     Point seen at its size, and line, come in no further than orbit distance.
  ##       Reader at working scale picking operands keeps that scale, as ever.
  ##     Neither moves eye further off than object already stands.
  ##       Pick of one already close leaves reader's own scale alone.
  ##     Plane comes in until its whole disc spans `FRACTION_HEIGHT_APPROACH_PLANE`.
  ##       That is reach its own centre asks for rather than one any crossing does.
  ##   `place` is world's, as scene stores it.
  ##     Reach and depth read it about view origin, and stance is held about it.
  ##     So pivot lands on it from any distance.
  ##   None where object is not ahead of eye, leaving caller `stanceFor`.
  ##     Centring one behind reader would slide camera back past it rather than turn.
  ##     That is jump nobody asked for.
  ##     Frame rule turns nothing and handles it by its own bound.
  ##     Line is exempt: its place is its point nearest eye (ruling of #767).
  ##       That point stands beside eye as often as ahead, and slide there is what that ruling asks.
  ##     Ahead is judged against object's own reach from eye.
  ##       Depth no more than `TOLERANCE_ABS` of it stands in eye's plane.
  ##     Never against fixed millionth.
  ##       Object picked from hundredth of millionth off stands well under it.
  let
    (eye, frame) = camera.sight
    centre = place.toView(camera.originView)
    reach_now = distanceBetween(centre.toMultivector, eye.toMultivector)
  if shaped != Kind.Line and depthAlong(eye, frame.forward, centre) <= TOLERANCE_ABS * reach_now:
    return
  var depth_end = min(reach_now, camera.distance)
  case shaped
  of Kind.Point:
    let is_dot =
      radius < 0.5 * float(DIAMETER_POINT_LEAST) * worldPerPixelAt(centre, scale.scale)
    if is_dot:
      depth_end = min(
        reach_now, depthSpanning(2.0 * radius, FRACTION_HEIGHT_APPROACH_POINT, camera)
      )
  of Kind.Plane:
    depth_end = depthSpanning(2.0 * EXTENT_PLANE_F, FRACTION_HEIGHT_APPROACH_PLANE, camera)
    if depth_end <= 1.0e-6: return
  of Kind.Line: discard
  some(camera.stanceDollied(camera.stanceRepivotedAt(place), distanceHeld(depth_end)))


func positionOnLineNearest(placed: Placement, place: Position): Position =
  ## Find point of line `placed` places that stands nearest `place`, both in world.
  ##   Orthogonal projection onto line: `offerAim` brings pivot there for line picked alone.
  ##     Not support (#767).
  ##       Line's point nearest world origin can stand millions of units off reader, inside object.
  ##   Held in world, as scene stores line.
  ##     From star 4.7e6 units out, point lands 4e-11 off line.
  ##     That is fifth of pixel at orbit distance of 2.4e-7, frame 900 high.
  ##   Support itself where projection has no weight.
  let line = wedge(placed.at.toMultivector, placed.toward.toMultivector)
  position(projectOrthogonal(place.toMultivector, line)).get(placed.at)


func stanceLifted*(stance: CameraStance, camera: Camera, normal: Direction): CameraStance =
  ## Turn `stance` about its pivot, by least turn, until sight stands `ANGLE_PLANE_LEAST` off
  ##     plane of unit `normal`.
  ##   Return it unchanged where sight already stands that far off.
  ##   Plane picked alone from level view draws as sliver, and centring sliver shows nothing.
  ##     Ruling of #454 turns view for plane alone, as its own bound turns it for star.
  ##   Sight keeps its level direction in plane and gains just enough of normal.
  ##     It gains it on side eye already stands, so view lifts rather than flips.
  ##     Sight lying in plane takes side world up leans to.
  ##     Level direction is meet of plane with plane holding sight and normal, both through
  ##       origin.
  ##     Turned sight is sum of two weightless points, read back unit.
  ##   Result is level stance facing pivot along turned sight, at stance's own distance to it.
  ##     It faces as `stanceFor` faces star: least turn off steep sight leaves view rolled.
  ##   Held about stance's own origin, which its pivot is read about.
  let
    placed = camera.placed(stance)
    (point_sight, normal_point) = (placed.frame.forward.toMultivector, normal.toMultivector)
    cosine = inner(point_sight, normal_point)
  if abs(cosine) >= sin(ANGLE_PLANE_LEAST) - SLACK_FRAMED: return stance
  let level = direction(
    (1.0.e4 ∧☆ (1.0.e4 ∧ normal_point)) ∨ (1.0.e4 ∧ point_sight ∧ normal_point), scale = 1.0
  )
  if level.isNone: return stance
  let
    along =
      if inner(level.get.toMultivector, point_sight) < 0.0: -level.get else: level.get
    is_above =
      if abs(cosine) > SLACK_FRAMED: cosine < 0.0
      else: inner(normal_point, UP_WORLD.toMultivector) >= 0.0
    lean = if is_above: -sin(ANGLE_PLANE_LEAST) else: sin(ANGLE_PLANE_LEAST)
    lifted = directionHorizon(
      add(wedge(cos(ANGLE_PLANE_LEAST), along.toMultivector), wedge(lean, normal_point)),
      scale = 1.0,
    )
  if lifted.isNone: return stance
  stanceFacing(
    pointAlong(placed.pivot, lifted.get, -stance.distance),
    placed.pivot,
    stance.origin,
  )


func stanceFitted*(
  stance: CameraStance,
  camera: Camera,
  scene: Scene,
  picked: Selection,
  scale: DrawExtent,
  placed: PlacementsHeld = PlacementsNone(),
): CameraStance =
  ## Carry `stance` back out to fit of point picked alone where it lands nearer: ruling of #535.
  ##   Selection never starts nearer than its fit.
  ##     Far star picked from list then draws as disc.
  ##       Disc spans `FRACTION_HEIGHT_APPROACH_POINT` of frame.
  ##       It does not draw as sphere at whatever distance to pivot wheel over empty sky left.
  ##   Fit is depth pointer pick of dot comes in to (`stanceApproaching`).
  ##     Fit is own reach where that is nearer.
  ##       Neither moves eye further off than object already stands.
  ##   Only point read as floor dot has fit. Point seen at its size is reader's working
  ##   scale, kept as pointer pick keeps it.
  ##     Read by reach from eye, not depth along sight as pointer pick reads it.
  ##       Pick from list may stand behind eye or off screen, where depth names nothing.
  ##   Floor, not fit: stance standing further out keeps reader's own scale, as frame rule does.
  ##   Pivot stands on point after `stanceFor`, so distance to pivot is reach to it.
  ##     Dolly holding pivot carries eye back along sight.
  ##   `placed` is frame's placements, where caller has them; see `aimFor`.
  if picked.len != 1: return stance
  let handle = picked.at(0)
  if not scene.isAlive(handle): return stance
  # Fit finite point alone, at its place about view origin.
  let placement = placementAt(placed, scene, handle)
  if placement.kind != Case.PointAt: return stance
  let
    centre = placement.at.toView(scale.origin)
    radius = scene.radiusAt(handle)
    reach = distanceBetween(centre.toMultivector, camera.eye.toMultivector)
  if radius >= 0.5 * float(DIAMETER_POINT_LEAST) * reach * radiansPerPixel(scale.scale):
    return stance
  let fit = min(reach, depthSpanning(2.0 * radius, FRACTION_HEIGHT_APPROACH_POINT, camera))
  if stance.distance >= fit: return stance
  camera.stanceDollied(stance, fit)



#[ Standing Offer ]#

func holdFilled*(
  camera: var Camera;
  scene: Scene;
  picked: Selection;
  scale: DrawExtent;
  width, height: int;
  placed: PlacementsHeld = PlacementsNone();
) =
  ## Carry eye back out until point picked alone fills frame, and no further in.
  ##   Nearer shows nothing more of it.
  ##     Its sphere already reaches every corner, as `picking.isCoveringView` reads.
  ##     Eye would go on into it.
  ##   Floor, as frame rule is, so it holds whatever moved camera: drag, keys, wheel and
  ##   pinch alike. Eye goes back along its own sight, so nothing turns.
  ##   There point is backdrop, so every press on it moves view.
  ##   `placed` is frame's placements, where caller has them; see `aimFor`.
  if picked.len != 1: return
  let handle = picked.at(0)
  if not scene.isAlive(handle): return
  let placement = placementAt(placed, scene, handle)
  if placement.kind notin {Case.PointAt, Case.PointToward}: return
  let centre = anchorFor(placement, scale)
  if centre.isNone: return
  let
    (eye, frame) = camera.sight
    depth = depthAlong(eye, frame.forward, centre.get)
    least = depthFilling(scene.radiusAt(handle), scale, width, height)
  if depth <= 0.0 or depth >= least: return
  camera.dolly((camera.distance + least - depth) / camera.distance)


func offerAim*(
  tween: var CameraTween;
  camera: var Camera;
  scene: Scene;
  picked: Selection;
  staged: Option[Preview];
  scale: DrawExtent;
  width, height: int;
  now, duration: float;
  pointer: var Option[PointerPick];
  is_moving_camera = false;
  placed: PlacementsHeld = PlacementsNone();
) =
  ## Offer camera whatever is being worked on to look at.
  ##   One call both front-ends and storyboard make, once per frame.
  ##   Standing offer, re-made every frame: `aimAt` ignores goal it already holds.
  ##     So unchanged scene costs nothing.
  ##     Moving one (coefficient being dragged) reads as one continuous chase.
  ##   Anything drawing nothing, empty selection included, aims at nothing and releases.
  ##     That lets picking same object again aim at it afresh.
  ##   `isGoalHeld` guard skips re-offering aim already held.
  ##     It is passed over while frame rule is broken: that is how resize corrects itself.
  ##   `pointer` is pick made since last offer, consumed here whatever comes of it.
  ##     Guard is skipped for it: object already held, picked again, is taken to again.
  ##     Where selection is exactly that object and nothing is staged, destination centres it.
  ##       It also comes in to it (`stanceApproaching`).
  ##     Group and horizon shape frame as ever.
  ##       Group has to fit, which one object's reach cannot promise.
  ##   Every other pick of dot alone lands no nearer than its fit (`stanceFitted`).
  ##   Line alone comes to its point nearest eye, picked by list as by pointer.
  ##     It never comes to its support (ruling of #767); see `positionOnLineNearest`.
  ##   `placed` is frame's placements, where caller has them.
  ##     So every object watched is read as frame placed it.
  ##     Pass nothing and each is placed here; see `aimFor`.
  # Take caller's extent, not second derivation.
  #   Building another here ran `algebraFilled` and `camera.frame`'s joins twice per frame.
  let
    aim = aimFor(scene, picked, staged, placed)
    pick = pointer
    # Selection changed since last offer is pick, by list as by pointer.
    is_picked_anew = pick.isSome or picked.revision != tween.revision_offered
  pointer = none(PointerPick)
  tween.revision_offered = picked.revision
  if aim.isNone:
    tween.release()
    return
  # Aim met after history step is taken as delivered, so frame rule alone can move camera.
  if tween.is_adopting:
    tween.is_adopting = false
    tween.goal = aim
    tween.destination = camera.stance
    tween.is_arrived = true
    tween.is_yielded = false
  # Hold point picked alone off its fill whenever no ease carries camera.
  #   Ease landing is its own to place, and hold fighting it each frame would shake view.
  if staged.isNone and (is_moving_camera or tween.is_arrived):
    camera.holdFilled(scene, picked, scale, width, height, placed)
  # Hold frame rule, in whichever way suits what reader is doing.
  #   Reader moving camera is cut back at once: ease would fight their own drag.
  #     They are one in control.
  #   Still camera eases back in instead.
  #     Window resized and selection grown both get that, through same standing offer.
  let is_framed = aim.get.isFramed(camera, width, height) and
      aim.get.isBounded(camera, width, height)
  if not is_framed and is_moving_camera:
    camera.holdFramed(aim.get, width, height)
    camera.holdHorizon(aim.get, width, height)
    return
  if pick.isNone and is_framed and tween.isGoalHeld(aim.get): return
  let is_new_goal = pick.isSome or not tween.isGoalHeld(aim.get)
  var destination = none(CameraStance)
  if pick.isSome and staged.isNone and picked.len == 1 and picked.at(0) == pick.get.handle and
      scene.isAlive(pick.get.handle):
    # Size plane by disc it is drawn as, about its stored anchor, which placement holds.
    let
      placement = placementAt(placed, scene, pick.get.handle)
      shaped = placement.kindFinite
    if shaped.isSome:
      # Line comes to its point nearest eye (ruling of #767), all else to its own anchor.
      let place =
        if shaped.get == Kind.Line: placement.positionOnLineNearest(camera.eyeWorld)
        else: placement.at
      destination = stanceApproaching(
        shaped.get,
        scene.radiusAt(pick.get.handle),
        place,
        camera,
        scale,
      )
  # Bring line alone to its point nearest reader, never to its support (ruling of #767).
  #   Pick reads eye, once.
  #     Slide keeps sight, so eye's own nearest point then stands further along line.
  #     Eye read at each offer would carry camera along it forever.
  #   Same line offered again, rewritten or shown again, reads pivot and keeps distance:
  #   pivot on line projects to itself, and nothing moves.
  if destination.isNone and is_new_goal and staged.isNone and picked.len == 1 and
      scene.isAlive(picked.at(0)):
    let placement = placementAt(placed, scene, picked.at(0))
    if placement.kind == Case.LineThrough:
      if is_picked_anew:
        destination = stanceApproaching(
          Kind.Line, 0.0, placement.positionOnLineNearest(camera.eyeWorld), camera, scale
        )
      else:
        destination =
          some(camera.stanceRepivotedAt(placement.positionOnLineNearest(camera.pivotWorld)))
  # Frame what pointer pick did not place, and hold dot picked alone off its fit as it lands.
  #   Ruling of #535. Pointer pick's own approach already ends there. Goal already held is
  #   reader's own framing since, kept as lift below keeps it.
  if destination.isNone:
    destination = some(stanceFor(aim.get, camera, width, height))
    if is_new_goal and staged.isNone:
      destination = some(destination.get.stanceFitted(camera, scene, picked, scale, placed))
  # Lift view off plane picked alone from level view, once, as pick lands (#454).
  #   Plane is only finite pick that turns: sliver centred shows nothing of it. Goal already
  #   held is reader's own framing since, kept as every other pick keeps it.
  if is_new_goal and staged.isNone and picked.len == 1 and scene.isAlive(picked.at(0)):
    let placement = placementAt(placed, scene, picked.at(0))
    if placement.kind == Case.PlaneOn:
      destination = some(destination.get.stanceLifted(camera, placement.axes.normal))
  # Frame broken under arrived ease re-arms it: goal held is no answer while rule fails.
  #   Ease still running is left to land, or re-arming each frame restarts it forever.
  tween.aimAt(
    camera,
    aim.get,
    destination.get,
    now,
    duration,
    is_renewed = pick.isSome or (not is_framed and tween.is_arrived),
  )


func offerAimAt*(
  tween: var CameraTween; camera: Camera; m: Multivector; width, height: int; now, duration: float
) =
  ## Offer camera one object, outside any scene.
  ##   For storyboard, whose captures aim at step's derived multivector before selection
  ##   could name it.
  ##   Same rule, so captured frame and interactive one agree on where object is worth
  ##   looking from.
  ##   Empty scene and selection are never read: `previewStaging` names no operands.
  ##     So `watched` yields one object and stops.
  ##     Empty scene's reach is zero.
  ##     Cost is one zeroed `Scene` per capture, storyboard's rather than frame loop's.
  var
    alone: Scene
    pointer = none(PointerPick)
    held = camera
  offerAim(
    tween,
    held,
    alone,
    Selection(),
    some(previewStaging(m, RADIUS_OBJECT_DEFAULT)),
    camera.drawExtentFor(height, 0.0),
    width,
    height,
    now,
    duration,
    pointer,
  )



#[ Furniture Picked ]#

const LATTICES_MAX* = (RIBBONS_MAX - 3) div (2 * LINES_GRID_MAX)
  ## Bound how many picked planes are ruled, so that their lines fit what one frame holds.
  ##   Lattice lays two families of lines, and one line for each axis of world comes after them.
  ##     Without bound, about 50 planes picked together overflow it from just under 320 units, where
  ##         lattice has most lines (repository issue 2042).
  ##   By planes, never by lines laid: lines change with distance, so grids would come and go.
  ##   Cost: plane picked before these shows no grid.
static: doAssert LATTICES_MAX >= 1, "Frame must hold lines of one lattice, and axes."


proc addLatticesPicked*(
  meshes: var Meshes,
  scratch: var DrawScratch,
  scale: DrawExtent,
  scene: Scene,
  picked: Selection,
  placed: PlacementsHeld = PlacementsNone(),
) =
  ## Lay lattice on visible finite planes picked; see `tessellate.addLattice`.
  ##   One loop both front-ends' furniture runs, so which plane is ruled is decided once.
  ##   Here rather than in `tessellate`, which holds no scene: selection is what asks.
  ##   `placed` is frame's placements, where caller has them: plane is read as placed.
  ##     Its frame is read from there in place rather than spanned again.
  ##     Pass nothing and each plane's kind and frame are read from its multivector.
  ##   Last `LATTICES_MAX` picked are ruled, so newest pick always shows its grid.
  var count_ruled = 0
  for position in countdown(picked.len - 1, 0):
    if count_ruled == LATTICES_MAX: return
    let handle = picked.at(position)
    if not scene.isAlive(handle) or not scene.isVisible(handle): continue
    when placed is PlacementsWhole:
      if placed[handle].kind != Case.PlaneOn: continue
      meshes.addLattice(
        scratch, scale.extentFurniture, scale, scene.geometryAt(handle), placed[handle].axes
      )
    else:
      let m = scene.geometryAt(handle)
      if classify(m) != some(Kind.Plane) or isHorizon(m): continue
      meshes.addLattice(scratch, scale.extentFurniture, scale, m)
    inc count_ruled
