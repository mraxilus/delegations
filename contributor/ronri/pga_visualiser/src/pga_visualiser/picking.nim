## Test scene objects against cursor, so mouse action knows which object it touched.
##
## Every world-space derivation goes through algebra.
##   Rays as joins, hits as meets, depths as `depthAgainst`.
##   Nearest points and clips by library's operators.
##   Only *pixel* half of test is screen math.
##     Point or line is judged by pixel distance to its projection, rasterisation question.
##   Line's endpoints are assembled as `tessellate.addLine` draws them, so hit agrees with
##   what is drawn.
## Plane is tested through algebra rather than around it.
##   Cursor's sight ray is RGA line (eye ∧ heading) met with plane directly, `ray ∨ plane`,
##   giving exact point struck.
##   Screen-space quad projection is trap.
##     Corner near eye sends its projection to infinity.
##     Point-in-polygon on blown-up quad then accepts cursor nowhere near plane.
##   Meet in 3D fails cleanly (ray parallel, hit behind eye) instead of wrongly.
##
##   |------------|-------------------------------------------------------------------|
##   | Kind      | Tested against                                                    |
##   |------------|-------------------------------------------------------------------|
##   | Point      | Projected marker, by pixel distance.                              |
##   | Line       | Projected drawn segment, by distance to its nearest point.        |
##   | Plane      | Sight ray met with plane, by whether that point falls inside      |
##   |            |   drawn disc, and by distance from eye if it does.                |
##   |------------|-------------------------------------------------------------------|
##
## Point wins tie over line, and line over plane.
##   Smaller pivot should not be swallowed by larger one drawn behind or through it.
## Every place reckoned here is about view origin, as frame's eye and transform are.
##   Placement and geometry are world's.
##     So each world place is read about view origin once (`euclid.toView`).
##     Plane is met as plane through its anchor so read.
##   Cost: one subtraction for each object walked, as record writing pays.
##
## Shared by desktop (`main.nim`) and browser (`bridge.nim`) render paths.

{.experimental: "strictFuncs".}
# `handle` names loop variable std's `typedthreads.handle` would win over.
#   Template body reads it.
#   Generic `some` instantiates with symbol captured at its own declaration.
#   Cost of naming object address `handle`; see `GLOSSARY.md`.
{.experimental: "openSym".}

import std/[math, options]

import pga
import ./[boundary, camera, euclid, scene, tessellate]



#[ Picking Configuration ]#

const  #  Bound reach, depth and crowd of pick, and fill of backdrop.
  FACTOR_ANCHOR_DEPTH* = 2.0
    ## Take object as zoom anchor with selection only within this factor of orbit distance.
    ##   Depth either way; otherwise nothing answers, and zoom keeps middle of frame.
    ##   Anchor at depth of what reader looks at is what map zoom means.
    ##   Star field put some star under every pixel.
    ##     Anchoring on one thousand units off carried eye across field in few notches.
    ##     That also clipped scene away behind eye.
    ##   Free flight takes object at any depth.
    ##     Wheel there refers to object under pointer.
    ##     Band about distance to pivot left it nothing to refer to once flight had moved on.
    ##       Distance to pivot stood meanwhile (repository issue 535).
    ##   Of objects crowding pointer it takes one nearest eye; see `Rank.Eye`.
    ##   Finger of pinch reaching past fingertip takes object only within it too; see
    ##   `interaction.reachPinch`.
  FACTOR_DEPTH_PLACE* = 2.0
    ## Count object within this factor of nearest one's depth as standing at one place with it.
    ##   Zoom with nothing selected ranks by kind there, as click does; see `Rank.Eye`.
    ##   Line through planet passes nearest finger's ray short of it, by 4% of depth beside Earth.
    ##     Depth alone took line, and pinch about Earth stopped (repository issue 745).
    ##   Objects factors apart part as zoom comes in, and nearest of them is reached first.
  FRACTION_FILLED_BACKDROP* = 0.9
    ## Take plane as backdrop where its disc covers this share of frame or more.
    ##   Plane nearly filling frame leaves bare glass only in slivers.
    ##     No reader aims press at those.
    ##     So press on plane must move view, as press on sky does.
    ##   Share measured where disc stands, not its reach about middle.
    ##     Disc reaching every corner was asked before.
    ##     Under that, ground covering 98.2% of frame read as handle (repository issue 758).
  COUNT_SAMPLES_FILLED* = 32
    ## Sample frame on this many columns, and on rows in proportion, to read share disc covers.
    ##   One sample is 1/32 of width, 33 px on frame 1058 px wide.
  SLACK_COVERED* = 1.0e-9
    ## Allow disc this fraction short of frame's corners, and still count as covering it.
    ##   Eye held on fill (`framing.holdFilled`) stands exactly at `depthFilling`.
    ##     Bare `>=` fails there by one ulp: point held at cap read as handle again.
    ##   Relative, as `framing.SLACK_FRAMED` is, since radii span many decades.
  RADIUS_PICK_POINT* = 34.0
    ## Bound how far, in pixels, cursor may sit from point's marker and still hit it.
    ##   Fingertip's contact patch is roughly this wide at phone density.
    ##   Where targets overlap, kind priority keeps generous radius from misfiring.
    ##     Point beats line beats plane.
  RADIUS_PICK_LINE* = 24.0
    ## Bound how far, in pixels, cursor may sit from line's drawn segment and still hit it.
    ##   Widened with `RADIUS_PICK_POINT`, for same reason.
  RADIUS_CROWD_TOUCH* = 72.0
    ## Bound how far, in pixels, second object may stand from finger and still make crowd.
    ##   Wider than either pick reach.
    ##     What is asked is not what finger hit but whether it could have meant something else.
    ##     Finger lands whole fingertip wide of where reader aimed.
    ##   At pick reach alone, star field still turned orbits into drags.
    ##   Rivals are counted here; what is picked stays at pick reach. See `PickReport`.
  HIDERS_MAX = 8
    ## Bound how many discs under cursor one pick keeps, of those wide enough to hide point.
    ##   Discs that wide under one pixel are planet and its moons at most.
    ##   Where more are, nearest are kept: disc hides only what stands behind it.
    ##     Point behind farther ones alone then counts as rival; see `PickReport`.



#[ In-View Configuration ]#

const  #  Inset box that asks whether point or rim is in view.
  INSET_POINT_SHOWN* = 0.5 * float(DIAMETER_POINT_LEAST)
    ## Shrink centred box by this many pixels when asking whether *point* is in view.
    ##   Smallest drawn dot then fits inside rather than only its middle.
    ##   Least radius rather than point's own.
    ##     Disc filling half of frame is shown once its centre is.
    ##     Framing against its disc would push camera out to hold rim.
    ##   Deliberately not selection marker's radius.
    ##     That ring swells while touch hold fills (see `marker.clearanceTouch`).
    ##       Box breathing with gesture would re-frame view mid-hold.
    ##   Nothing equivalent for line, which has only to cross; `INSET_RIM_SHOWN` is plane's.

  INSET_RIM_SHOWN* = 0.5 * float(WIDTH_LINE_OBJECT)
    ## Shrink *frame* by this many pixels when asking whether *plane* is in view.
    ##   Rim resting on edge then has whole stroke drawn rather than half clipped.
    ##   Half of what `mesh.addRing` strokes rim at.
    ##     Same relationship `INSET_POINT_SHOWN` has to dot.
    ##     It is entire price of letting disc reach edge.



#[ Type Definitions ]#

type  #  Define pick's position, rank, report and walk, frame's placements, and zoom's anchor.
  ScreenPosition* = object  ## Define projected position, in window pixels, y downward.
    x*, y*: float  ## Give pixel coordinates.
    depth*: float  ## Measure view-space depth; positive and smaller is nearer eye.

  Rank* {.pure.} = enum  ## Define which object within reach of cursor pick takes.
    ##   Disc cursor lies inside beats every object it does not, in each; among such discs,
    ##     nearest eye wins.
    Pointer,  ## Mark nearest cursor in pixels, points over lines over planes: what click means.
    Eye,  ## Mark nearest eye, of any kind within reach of cursor: what zoom means.
      ##   Reach is `RADIUS_CROWD_TOUCH` for wheel.
      ##     It is further for finger of pinch, which lands beside object reader means.
      ##     Past fingertip, only about depth view is about.
      ##     See `interaction.reachPinch`.
      ##   Zoom comes in toward what it takes, and objects crowding one spot part as it does.
      ##     So nearest of them is what reader reaches first (repository issue 745).
      ##   Objects within `FACTOR_DEPTH_PLACE` of nearest depth stand at one place.
      ##     There point beats line beats plane, as in `Pointer`.
      ##       Line through planet never parts from it.
      ##   Horizon shapes stand nowhere to come in to, so none is taken.

  PickReport* = object  ## Define what one pick found under cursor.
    handle*: Option[int]  ## Name nearest object of winning rank; none where nothing is in reach.
    count_rivals_most*: int
      ## Bound how many objects of winner's rank or better stood within reach.
      ##   Exact while at most `HIDERS_MAX` discs under cursor are as wide as fingertip.
      ##     Above that, point that only farther discs hide counts too, so drag may refuse.
      ##   Winner included; zero where nothing was picked.
      ##   Reach is `RADIUS_CROWD_TOUCH`, or wider for point whose pick radius is wider.
      ##     Finite plane counts where ray meets its disc, and sky counts always.
      ##   One where pick is unambiguous.
      ##     Touch has no hover ring to say which of several finger is over.
      ##       So its drag refuses to start above one; see `interaction.beginDrag`.
      ##   Winner's rank or better.
      ##     Point beside picked line is rival, since finger may have meant it.
      ##     Plane under picked point is not, since rank already decides.
      ##   Point hidden behind drawn disc is not either; see `pickAt`.

  Hider = object  ## Define one drawn disc cursor lies inside, wide enough to hide point.
    depth: float  ## Measure depth along sight axis, from eye.
    x, y, radius: float  ## Give centre and radius in pixels.

  Hiders = object  ## Define drawn discs under cursor that hide points, in fixed storage.
    ##   Fixed array rather than sequence: pick runs per pointer event.
    ##     Sequence per event was allocation per event.
    discs: array[HIDERS_MAX, Hider]
    count: int

  PickWalk = object  ## Define what one walk of scene under cursor found.
    report: PickReport  ## Report winner and its rivals, less whatever `hiders` given hid.
    depth_best: float  ## Measure winner's depth along sight axis; `Inf` where nothing won.
    hiders: Hiders  ## List drawn discs cursor lay inside, gathered as walk went.

  PlacementsWhole* = array[OBJECTS_MAX, Placement]  ## Define frame's placements, by handle.
    ##   Whole by its type: each handle below scene's bound has its entry.
    ##     So walk to bound never reads past end.
    ##   Each front-end holds two, for this frame and frame before; see `main.turnFrame` and
    ##     `bridge.PLACEMENTS_FRAME`.

  PlacementsNone* = object  ## Define no frame's placements: reader places what it reads.
    ##   For caller holding no frame, as storyboard's capture and suite case do.

  PlacementsHeld* = PlacementsWhole | PlacementsNone
    ## Define what caller holds of frame's placements, so that type selects reader's form.
    ##   Type selects reader's form at compile time, by `when` or by overload of `placementAt`:
    ##     no test of value at runtime selects it.

  AnchorZoom* = object  ## Define what zoom holds still, and whether it stands somewhere.
    at*: Position  ## Place point, about view origin, that keeps its pixel through zoom.
    floor_reach*: float  ## Bound how near wheel may come to `at`.
      ##   Point's is reach at which its depth fills frame (`depthFilling`): nearer shows
      ##     nothing more of it.
      ##   Line's and plane's is none.
      ##     Line is drawn at fixed width and plane at fixed extent, never at radius.
      ##     So neither has surface to stop at.
    is_standing*: bool  ## Tell whether `at` is where point or line stands, not crossing of ray.
      ##   What stands somewhere has surface to stop at, so selection's wheel floors at it.
      ##     See `interaction.dollyAbout`.
      ##   Plane is crossing, met where ray happens to fall.
      ##     So wheel stopped there would stop at nothing reader picked.


func setTo*(screen: var ScreenPosition; x, y, depth: float) =
  ## Write coordinates into `screen`, one by one, never as constructor assigned whole.
  ##   On JS backend that is copy (read in emitted JS).
  ##     Marker writes every point of its outline in every frame it is drawn.
  screen.x = x
  screen.y = y
  screen.depth = depth


func setTo*(screen: var ScreenPosition, source: ScreenPosition) =
  ## Write `source`'s coordinates into `screen`, one by one; see `setTo` above.
  screen.setTo(source.x, source.y, source.depth)


func towardsInto*(start, finish: ScreenPosition; fraction: float; at: var ScreenPosition) =
  ## Write point `fraction` of way from `start` to `finish` into `at`, along screen.
  ##   Writes `finish` itself at fraction 1 rather than `start + 1.0*(finish - start)`.
  ##     Same point in arithmetic and not always same bits.
  ##       Overlay shortening segment for animation has to land exactly on earlier segment.
  ##         Earlier segment is one it drew before animation existed.
  ##   `at` may be `start` or `finish`: each coordinate is read before any is written.
  if fraction >= 1.0:
    at.setTo(finish)
    return
  at.setTo(
    start.x + fraction * (finish.x - start.x),
    start.y + fraction * (finish.y - start.y),
    start.depth + fraction * (finish.depth - start.depth),
  )


func towards*(start, finish: ScreenPosition; fraction: float): ScreenPosition {.noinit.} =
  ## Step `fraction` of way from `start` to `finish`, along screen; see `towardsInto`.
  start.towardsInto(finish, fraction, result)



#[ Screen Projection ]#

template weightClip(view_projection: Matrix4; x, y, z: float): float =
  ## Apply projection's fourth row to position: homogeneous weight perspective divides by.
  ##   One spelling for `projectToScreenInto` and `depthAlongSight`, so both read same bits.
  ##     Plane's marker tests depth alone, then projects what it kept; see `marker.markerLoop`.
  ##   Template, not `inline` func: JS backend emits each `inline` func as call, as `pga.add`
  ##       (read in emitted JS).
  ##     Call would add one to each projection, which `counted.ts` counts.
  float(view_projection.at(3, 0)) * x + float(view_projection.at(3, 1)) * y +
      float(view_projection.at(3, 2)) * z + float(view_projection.at(3, 3))


func projectToScreenInto*(
  view_projection: Matrix4; width, height: int; position: Position; screen: var ScreenPosition
) =
  ## Project position, about view origin, through clip space onto window pixels, into `screen`.
  ##   Written out rather than looped; hot proc.
  ##     Nested loops allocated two four-element arrays per call on JS backend.
  ##       That was once per live handle per pick, and copies dominated pick's profile.
  ##   Only three rows read are computed: depth is taken from w, which `isInFront` tests.
  ##   Writes `screen` field by field: marker projects every point of its outline each frame.
  let
    x = position.x
    y = position.y
    z = position.z
    clip_x = float(view_projection.at(0, 0)) * x + float(view_projection.at(0, 1)) * y +
        float(view_projection.at(0, 2)) * z + float(view_projection.at(0, 3))
    clip_y = float(view_projection.at(1, 0)) * x + float(view_projection.at(1, 1)) * y +
        float(view_projection.at(1, 2)) * z + float(view_projection.at(1, 3))
    clip_w = weightClip(view_projection, x, y, z)
  screen.setTo(
    ((clip_x / clip_w) * 0.5 + 0.5) * float(width),
    (1.0 - ((clip_y / clip_w) * 0.5 + 0.5)) * float(height),
    clip_w,
  )


func projectToScreen*(
  view_projection: Matrix4; width, height: int; position: Position
): ScreenPosition {.noinit.} =
  ## Project position, about view origin, onto window pixels; see `projectToScreenInto`.
  projectToScreenInto(view_projection, width, height, position, result)


func depthAlongSight*(view_projection: Matrix4, position: Position): float =
  ## Report how far `position` stands along sight axis, from eye; negative behind it.
  ##   Projection's own homogeneous weight, what perspective divides by.
  ##     So same reading `worldPerPixelAt` takes off eye and forward, without building offset
  ##         per point.
  ##   Held equal to that dot product by suite case.
  ##   Same bits as depth `projectToScreenInto` writes, through one `weightClip`.
  weightClip(view_projection, position.x, position.y, position.z)


func pixelsFromCursor*(
  view_projection: Matrix4; width, height: int; position: Position; cursor: ScreenPosition
): float =
  ## Report how many pixels `position` projects from `cursor`, or `Inf` behind eye.
  ##   Same projection as `projectToScreen`, answering only question point's hit test asks
  ##   and building nothing.
  ##     `ScreenPosition` per handle was allocation per handle per hover on full scene.
  ##     Distance is float, and float is free.
  ##   `Inf` rather than `Option[float]` for same reason.
  ##     Option is object too.
  ##     No real pixel distance is infinite, so sentinel cannot collide with answer.
  let clip_w = float(view_projection.at(3, 0)) * position.x +
      float(view_projection.at(3, 1)) * position.y +
      float(view_projection.at(3, 2)) * position.z + float(view_projection.at(3, 3))
  if clip_w <= DISTANCE_LIMIT_NEAR: return Inf  # Behind eye; `isInFront`'s test.
  let
    clip_x = float(view_projection.at(0, 0)) * position.x +
        float(view_projection.at(0, 1)) * position.y +
        float(view_projection.at(0, 2)) * position.z + float(view_projection.at(0, 3))
    clip_y = float(view_projection.at(1, 0)) * position.x +
        float(view_projection.at(1, 1)) * position.y +
        float(view_projection.at(1, 2)) * position.z + float(view_projection.at(1, 3))
    x = ((clip_x / clip_w) * 0.5 + 0.5) * float(width)
    y = (1.0 - ((clip_y / clip_w) * 0.5 + 0.5)) * float(height)
  hypot(cursor.x - x, cursor.y - y)


func isInFront*(screen: ScreenPosition): bool = screen.depth > DISTANCE_LIMIT_NEAR
  ## Report whether projected position stands in front of eye.
  ##   Where perspective divide and every pixel distance from it are meaningful.
  ##   Floor is camera's own, `DISTANCE_LIMIT_NEAR`: no distance to pivot camera holds
  ##   reads behind.
  ##     Not fixed millionth, which reads star of least radius, picked 2.4e-7 off, as behind.


func isInFront*(view_projection: Matrix4, position: Position): bool =
  ## Report whether `position` would project in front of eye, reading its depth alone.
  ##   Same test as `isInFront` of its projection, through `depthAlongSight`'s same bits.
  ##   For caller that tests many points and projects few, as plane's marker does.
  depthAlongSight(view_projection, position) > DISTANCE_LIMIT_NEAR



#[ Segment Test ]#

func clipToEyeSide*(tail, head: Position; plane_near: Multivector): Option[(Position, Position)] =
  ## Clip segment `tail`-`head` to near side of `plane_near`.
  ##   Camera's near plane, `DrawExtent.plane_near`: same clip GPU performs when drawing.
  ##   Needed since screen-space hit test divides by each endpoint's depth.
  ##     `tessellate.addLine`'s far reach can put that depth at or behind eye while near half
  ##         fills screen.
  ##   Crossing is meet of segment's line with plane, and each end's side is its
  ##   `depthAgainst` sign.
  ##     Held equal to componentwise interpolation `tessellate.addSegment` still performs
  ##     by suite case.
  ##   Exported for `marker.markerRails`, which flanks exactly this run.
  ##     Marker drawn past eye plane wraps to opposite side of screen.
  ##   None where whole segment lies behind plane.
  let
    depth_tail = depthAgainst(plane_near, tail.toMultivector)
    depth_head = depthAgainst(plane_near, head.toMultivector)
  if depth_tail <= 0.0 and depth_head <= 0.0: return
  if depth_tail > 0.0 and depth_head > 0.0: return some((tail, head))
  let crossing = position(wedgeAnti(wedge(tail.toMultivector, head.toMultivector), plane_near))
  if crossing.isNone: return  # Unreachable with straddling signs; stated for reader.
  if depth_tail > 0.0: some((tail, crossing.get)) else: some((crossing.get, head))


func distanceToSegment(point, tail, head: ScreenPosition): float =
  ## Measure pixel distance from `point` to nearest point of segment `tail`-`head`.
  let
    (offset_x, offset_y) = (head.x - tail.x, head.y - tail.y)
    length_squared = offset_x * offset_x + offset_y * offset_y
  if length_squared <= 1.0e-9: return hypot(point.x - tail.x, point.y - tail.y)
  let t =
    clamp(
      ((point.x - tail.x) * offset_x + (point.y - tail.y) * offset_y) / length_squared,
      0.0,
      1.0,
    )
  hypot(point.x - (tail.x + t * offset_x), point.y - (tail.y + t * offset_y))



#[ Sight Ray ]#

func headingThrough*(
  camera: Camera; frame: FrameCamera; width, height: int; cursor: ScreenPosition
): Direction =
  ## Solve direction running from eye through cursor's pixel, into scene.
  ##   Undoes `initMatrixProjection`'s construction.
  ##     Cursor becomes NDC again, scaled by same field-of-view tangent.
  ##     Direction is composed from camera's right/up/forward.
  ##   Not unit: one depth along sight, plus what pixel is off middle. `castRay` joins it
  ##   as it stands, and caller travelling this ray by distance normalises it first.
  let
    half_height = tan(0.5 * degToRad(camera.degrees_field_of_view))
    half_width = half_height * (float(width) / float(height))
    ndc_x = (cursor.x / float(width)) * 2.0 - 1.0
    ndc_y = 1.0 - (cursor.y / float(height)) * 2.0
  (ndc_x * half_width) * frame.axis_right + (ndc_y * half_height) * frame.axis_up + frame.forward


func pixelThrough*(
  camera: Camera; frame: FrameCamera; width, height: int; heading: Direction
): Option[ScreenPosition] =
  ## Solve pixel that `heading` from eye passes through; inverse of `headingThrough`.
  ##   Any length: direction of sky and offset of place from eye read alike.
  ##     So two fingers' grip projects both through one statement.
  ##   None where heading runs behind eye, or along plane through it square to sight.
  let depth = dot(heading, frame.forward)
  if depth <= 0.0: return
  let
    half_height = tan(0.5 * degToRad(camera.degrees_field_of_view))
    half_width = half_height * (float(width) / float(height))
    ndc_x = dot(heading, frame.axis_right) / (depth * half_width)
    ndc_y = dot(heading, frame.axis_up) / (depth * half_height)
  some(ScreenPosition(
    x: (ndc_x + 1.0) * 0.5 * float(width), y: (1.0 - ndc_y) * 0.5 * float(height), depth: depth
  ))


func castRay*(
  camera: Camera; eye: Position; frame: FrameCamera; width, height: int; cursor: ScreenPosition
): Multivector =
  ## Build RGA line running from eye through cursor's pixel, into scene.
  ##   Takes eye and frame precomputed.
  ##     One cursor tests against every object with same ray.
  ##       Recomputing per object repeats two joins and antiduals up to `OBJECTS_MAX` times.
  eye.toMultivector ∧ headingThrough(camera, frame, width, height, cursor).toMultivector


func positionOnLineNearest*(
  anchor: Position, axis: Direction, ray_from: Position, ray_along: Direction
): Option[Position] =
  ## Find point of line through `anchor` along `axis` nearest ray from `ray_from`.
  ##   What line-under-cursor means: cursor is ray, line is line.
  ##     In three dimensions two miss each other.
  ##     Point of line nearest ray is only answer on line and under cursor at once.
  ##   None where two run parallel, which has no one nearest point.
  ##   Algebra's answer, in three moves.
  ##     Join of two lines' attitudes is horizon line through both directions.
  ##       Its normal is their common perpendicular: `directionNormalHorizon`'s reading.
  ##       It vanishes where lines run parallel, judged against lengths of both directions.
  ##     Plane `ray ∧ commonPerpendicular` contains ray and segment realising nearest approach.
  ##       So its meet with line is that approach's foot.
  ##     Held equal to classical two-dot closed form in suite over scatter of line/ray
  ##     pairs.
  let
    line = wedge(anchor.toMultivector, axis.toMultivector)
    ray = wedge(ray_from.toMultivector, ray_along.toMultivector)
    normal_common = directionNormalHorizon(
      wedge(attitude(line), attitude(ray)), scale = norm(axis) * norm(ray_along)
    )
  if normal_common.isNone: return
  position(wedgeAnti(line, wedge(ray, normal_common.get.toMultivector)))


func scaleCrossing(ray, plane: Multivector): float =
  ## Read scale ray's meet with plane is judged against: their weights' norms multiplied.
  ##   Meet's weight is that scale times cosine between ray and plane's normal.
  ##     So ray grazing plane, or lying in it, reads none rather than rounding's place.
  normWeight(ray)[Basis.scalarAnti] * normWeight(plane)[Basis.scalarAnti]


func positionOnObjectUnder(
  placed: Placement; geometry, ray, plane_eye, point_eye: Multivector; origin: Position
): Option[Position] =
  ## Solve point of one object cursor's sight `ray` is over, about view origin `origin`.
  ##   Point stands where it stands, plane is met where ray crosses it.
  ##   Line is read at nearest point to ray; see `positionOnLineNearest`.
  ##   `placed` is object's placement, which says what it is, which way line runs and plane faces.
  ##     Nothing is classified again.
  ##   Anchor tests horizon only where object passes through origin.
  ##   Anchor is support of `geometry`, read once, as hit has always been reckoned.
  ##     Support of point differs from its place by rounding.
  ##     Plane's disc centre is not support.
  ##   `geometry` is world's, so its anchor is read about `origin`.
  ##   Plane is met as plane through that anchor along its own normal.
  ##     Ray met with world plane far out lands on world's step.
  ##   Finite shapes only.
  ##     Object in horizon is drawn at `radius_horizon` about eye and is not *at* any
  ##     place, so nothing there to fly toward.
  ##   None also for hit behind eye (depth against `plane_eye`) and for ray with no
  ##   direction.
  ##     Behind is judged against hit's own reach from `point_eye`.
  ##       Depth no more than `TOLERANCE_ABS` of it stands in eye's plane.
  ##     Never against fixed millionth.
  ##       Camera standing hundredth of millionth off object stands well under it.
  case placed.kind
  of Case.PointAt, Case.LineThrough, Case.PlaneOn: discard
  of Case.Nothing, Case.PointToward, Case.LineAcross, Case.PlaneEverywhere: return
  let heading = direction(ray)
  if heading.isNone: return
  let anchor_world = positionAnchor(geometry)
  if anchor_world.isNone: return
  let anchor = anchor_world.get.toView(origin)
  var found = none(Position)
  case placed.kind
  of Case.PointAt: found = some(anchor)
  of Case.LineThrough:
    # Read ray's two defining elements off ray multivector.
    #   Nearest-point question is then asked of exactly ray that was cast.
    let ray_from = positionSupport(ray)
    if ray_from.isSome:
      found = positionOnLineNearest(anchor, placed.toward, ray_from.get, heading.get)
  of Case.PlaneOn:
    let plane = planeThrough(anchor.toMultivector, placed.axes.normal.toMultivector)
    found = position(ray ∨ plane, scale = scaleCrossing(ray, plane))
  of Case.Nothing, Case.PointToward, Case.LineAcross, Case.PlaneEverywhere: discard
  if found.isNone: return
  let hit = found.get.toMultivector
  if depthAgainst(plane_eye, hit) <= TOLERANCE_ABS * distanceBetween(hit, point_eye): return
  found


func isBeyondDisc(
  view_projection: Matrix4;
  width, height: int;
  tangent_half_view: float;
  centre: Position;
  radius: float;
  cursor: ScreenPosition;
): bool =
  ## Report whether cursor lies outside every pixel disc of `radius` about `centre` could cover.
  ##   Broad phase only, so plane's meet may be skipped: what it lets through, algebra
  ##   decides.
  ##   Bound is sphere about centre.
  ##     Point `c + r*u` projects within `f*r*(1 + |c_xy|/d)/(d - r)` pixels of centre's projection.
  ##       `d` is centre's depth and `f` focal length in pixels.
  ##     Never true with eye inside that sphere. Loose off-axis, which broad phase may be.
  ##     Checked numerically off screen as well as on; see `PROVENANCE.md`.
  ##   Without it every plane's meet runs per hover, for cursor nowhere near most discs.
  let depth = float(view_projection.at(3, 0)) * centre.x +
      float(view_projection.at(3, 1)) * centre.y +
      float(view_projection.at(3, 2)) * centre.z + float(view_projection.at(3, 3))
  if depth <= radius: return false
  let
    clip_x = float(view_projection.at(0, 0)) * centre.x +
        float(view_projection.at(0, 1)) * centre.y +
        float(view_projection.at(0, 2)) * centre.z + float(view_projection.at(0, 3))
    clip_y = float(view_projection.at(1, 0)) * centre.x +
        float(view_projection.at(1, 1)) * centre.y +
        float(view_projection.at(1, 2)) * centre.z + float(view_projection.at(1, 3))
    x = ((clip_x / depth) * 0.5 + 0.5) * float(width)
    y = (1.0 - ((clip_y / depth) * 0.5 + 0.5)) * float(height)
    lateral = tangent_half_view * hypot(
      clip_x / depth * float(width) / float(height),
      clip_y / depth,
    )
    focal = float(height) / (2.0 * tangent_half_view)
    bound = focal * radius * (1.0 + lateral) / (depth - radius)
  hypot(cursor.x - x, cursor.y - y) > bound


func rayPlaneHit(
  ray, plane_eye, point_eye, plane: Multivector; anchor: Position; extent: float
): Option[float] =
  ## Meet cursor's sight ray with `plane`; report view depth where it lands inside disc.
  ##   Plane and `anchor` are about view origin, as ray is.
  ##   Nearer plane can then be preferred over farther one behind it.
  ##   None where ray misses plane, hit falls behind eye (depth against `plane_eye`), or
  ##   lands outside drawn disc.
  ##     Behind is judged against hit's own reach from `point_eye`, as
  ##     `positionOnObjectUnder` judges it.
  ##   Meet is read back as point it names before anything signed is asked of it.
  ##     Meet's weight carries orientation of crossing, and `unitize` divides by weight's
  ##     *norm*, so sign survives it.
  ##     `depthAgainst` is linear in its point.
  ##       So meet left as it came reports distance negated on every plane met from behind
  ##           its normal.
  ##       That refuses each such plane at every pixel of its disc.
  ##     `position` divides by signed weight and `toMultivector` restates answer at
  ##     weight one.
  let
    met = wedgeAnti(ray, plane)
    where = position(met, scale = scaleCrossing(ray, plane))
  if where.isNone: return
  let hit = where.get.toMultivector

  let distance = depthAgainst(plane_eye, hit)
  if distance <= TOLERANCE_ABS * distanceBetween(hit, point_eye): return

  # Bound circularly, matching `mesh.addRing`: hit test agrees with what is drawn.
  if distanceBetween(hit, anchor.toMultivector) > extent: return
  some(distance)



#[ Object Hit Testing ]#

func isHidden(hiders: Hiders, depth: float, at: ScreenPosition): bool =
  ## Report whether disc hides point at `depth` projecting to `at`.
  ##   Disc hides point where it is nearer eye and its drawn disc covers point's centre.
  ##     Disc merely under cursor beside point hides nothing of it.
  ##   For rival counting: point behind fingertip-wide cover is not what finger could
  ##   have meant; see `pickAt`.
  for i in 0..<hiders.count:
    let disc = hiders.discs[i]
    if disc.depth < depth and hypot(at.x - disc.x, at.y - disc.y) <= disc.radius: return true
  false


func add(hiders: var Hiders, hider: Hider) =
  ## Keep one more disc under cursor where fingertip is no wider, nearest ones where storage is full.
  if hider.radius < RADIUS_PICK_POINT: return
  if hiders.count < HIDERS_MAX:
    hiders.discs[hiders.count] = hider
    inc hiders.count
    return
  var farthest = 0
  for i in 1..<HIDERS_MAX:
    if hiders.discs[i].depth > hiders.discs[farthest].depth: farthest = i
  if hider.depth < hiders.discs[farthest].depth: hiders.discs[farthest] = hider


func isNearDistance(depth: float; camera: Camera): bool =
  ## Report whether depth along sight lies within `FACTOR_ANCHOR_DEPTH` of distance to pivot.
  depth >= camera.distance / FACTOR_ANCHOR_DEPTH and depth <= camera.distance * FACTOR_ANCHOR_DEPTH


proc pickWalk(
  scene: Scene;
  camera: Camera;
  scale: DrawExtent;
  view_projection: Matrix4;
  width, height: int;
  cursor: ScreenPosition;
  placed: PlacementsHeld;
  hiders_known: Hiders;
  is_points_only: bool;
  rank: Rank;
  reach_eye: float;
): PickWalk =
  ## Walk every visible object once, ranking what stands within reach of cursor.
  ##   `pickAt`'s one pass; see it for rule.
  ##   Points `hiders_known` hide are passed over, as winner and as rival.
  ##   Discs under cursor met on way are gathered for caller.
  ##   `is_points_only` skips every other kind, for second pass whose winner is already
  ##   known to be point.
  ##   `rank` says which object within reach wins; see `Rank`. `reach_eye` is how far, in
  ##   pixels, `Rank.Eye` reaches from cursor; rivals count as `PickReport` says.
  ##     Past `RADIUS_CROWD_TOUCH` it takes only object within `FACTOR_ANCHOR_DEPTH` of
  ##         distance to pivot.
  ##       Star there is none of what reader means, and held it carried pinch in out about it.
  ##   Exceeds 60-line default: three shape branches are irreducibly different geometry.
  ##     Each is minimal, sharing `eye`/`frame_camera`/`ray`/`scale` setup computed once.

  # Build eye, camera frame and sight ray once: they depend on camera and cursor alone.
  #   `scale` is this camera's own extent, built by `drawExtentFor` this frame.
  #     Deriving fresh one here ran `algebraFilled` third time per frame.
  let
    eye = scale.eye
    frame_camera = camera.frame
    ray = castRay(camera, eye, frame_camera, width, height, cursor)

  var
    handle_best = none(int)
    priority_best = high(int)
    distance_best = Inf
    depth_best = Inf
    hiders: Hiders
    counts_crowd: array[5, int]  # Per rank, rivals of pick; see `crowd`.

  template crowd(priority: int) = inc counts_crowd[priority]
    ## Count one more rival of pick at `priority`.

  # Rank within kind by what is literally under pointer.
  #   Disc cursor lies inside beats every point it does not.
  #     Among those, nearest eye wins.
  #     Among rest, nearest cursor in pixels.
  #   Reach in pixels is for imprecision where nothing is under pointer.
  #   `Rank.Eye` ranks discs under cursor by depth alone.
  #     It holds rest apart by rank, nearest eye of each, to settle once walk is over.
  #     See `FACTOR_DEPTH_PLACE`.
  var
    is_under_best = false
    handles_nearest: array[5, Option[int]]  # Per rank, nearest eye; `Rank.Eye` alone.
    depths_nearest = [Inf, Inf, Inf, Inf, Inf]

  template consider(priority: int; distance, depth: float; is_under: bool) =
    ## Weigh `handle` as candidate at `priority`, by rule of `rank`, against best pick so far.
    ##   Under `Rank.Eye` off every disc, keep nearest of each priority instead, settled after walk.
    if rank == Rank.Eye and not is_under:
      if depth < depths_nearest[priority]:
        depths_nearest[priority] = depth
        handles_nearest[priority] = some(handle)
    else:
      let is_better =
        if rank == Rank.Eye: depth < depth_best
        elif priority != priority_best: priority < priority_best
        elif is_under != is_under_best: is_under
        elif is_under: depth < depth_best
        else: distance < distance_best
      if is_better:
        priority_best = priority
        distance_best = distance
        depth_best = depth
        is_under_best = is_under
        handle_best = some(handle)

  # Type of `placed` says whether caller brought frame's placements; see `PlacementsHeld`.
  when placed is PlacementsNone:
    var placement_here: Placement  # Filled per handle, since caller brought none.

  # Walk by handle to `bound`, not to capacity.
  #   Runs per pointer move, and pool walked to capacity tests every empty handle to rank
  #   few live ones.
  #   `placed` stays indexed by handle and sized to capacity: handle is address.
  #   By-handle readers, never `pairs`, which copies whole scene per live handle on JS backend.
  for handle in 0..<scene.bound:
    if not scene.isAlive(handle) or not scene.isVisible(handle): continue
    # Read in place, never bound.
    #   Template copies on no backend, where `let` of `geometryAt` copies on JS (`scene`).
    #   Both aliases expand to read at each use; confirmed in generated JavaScript that
    #   neither copies.
    when placed is PlacementsWhole:
      template place: untyped = placed[handle]
        ## Read placement of `handle` in place.
    else:
      placement_here = placeObject(scene.geometryAt(handle), scene.anchorOverrideAt(handle))
      template place: untyped = placement_here
        ## Read placement placed here for `handle`.
    template geometry: untyped = scene.geometryAt(handle)
      ## Read geometry of `handle` in place.

    case place.kind
    of Case.Nothing: continue

    of Case.PointAt:
      # Measure through `pixelsFromCursor`, not `projectToScreen`.
      #   Branch almost every handle takes wants distance, not projected position to
      #   measure one from.
      # Widen to disc drawn where that is larger than generous default.
      #   Disc hundred pixels across is picked anywhere on it, not only near middle.
      # Read depth off projection, and drawn radius off depth.
      #   Neither builds anything per point; see `depthAlongSight`.
      # Read place about view origin once, as transform reads it.
      let
        at_view = place.at.toView(scale.origin)
        depth = depthAlongSight(view_projection, at_view)
      if depth <= DISTANCE_LIMIT_NEAR: continue  # Behind eye; `isInFront`'s test.
      let
        distance = pixelsFromCursor(view_projection, width, height, at_view, cursor)
        radius_drawn = radiusPixelsAtDepth(scene.radiusAt(handle), depth, scale.scale)
        radius_pick = max(RADIUS_PICK_POINT, radius_drawn)
        reach_here = (if depth.isNearDistance(camera): reach_eye else: RADIUS_CROWD_TOUCH)
        reach = (if rank == Rank.Eye: max(reach_here, radius_pick) else: radius_pick)
      if distance > max(RADIUS_CROWD_TOUCH, reach): continue
      # Project only what is within reach, which is few; see `pixelsFromCursor`.
      let
        at = projectToScreen(view_projection, width, height, at_view)
        is_under = distance <= radius_drawn
      if is_under: hiders.add(Hider(depth: depth, x: at.x, y: at.y, radius: radius_drawn))
      # Behind body wider than fingertip: neither winner nor rival.
      if hiders_known.isHidden(depth, at): continue
      if distance <= reach: consider(0, distance, depth, is_under)
      if distance <= max(RADIUS_CROWD_TOUCH, radius_pick): crowd(0)

    of Case.PointToward:
      if rank == Rank.Eye: continue  # Stands nowhere to come in to; see `Rank.Eye`.
      # Pick direction point where its star is drawn.
      #   One part of point's anchor depending on eye, so not in placement. Matches
      #   `tessellate.anchorFor`.
      let
        star = pointFrom(add(
          scale.eye_point,
          wedge(scale.radiusHorizon, place.toward.toMultivector),
        ))
        distance = pixelsFromCursor(view_projection, width, height, star, cursor)
      if distance > RADIUS_CROWD_TOUCH: continue
      # Star lies in horizon, deeper than any disc, and is dot cursor is never inside.
      if hiders_known.isHidden(
        scale.radiusHorizon, projectToScreen(view_projection, width, height, star)
      ): continue
      if distance <= RADIUS_PICK_POINT: consider(0, distance, scale.radiusHorizon, false)
      crowd(0)

    of Case.LineAcross:
      if is_points_only or rank == Rank.Eye: continue
      # Test against great circle it is drawn as, sampled as `tessellate.addGreatCircle` does.
      #   Hit then agrees with what is drawn.
      #   Stepped off same fixed table.
      #     Which plane arms span is placement's answer; ring itself is arithmetic.
      #   Sums per candidate per pointer move were price of drift.
      let
        arm_first = scale.radiusHorizon * place.axes.axis_first
        arm_second = scale.radiusHorizon * place.axes.axis_second
      var
        distance_nearest = Inf
        previous = none(ScreenPosition)
      for i in 0..SEGMENTS_CIRCLE_HORIZON:
        let
          entry = UNIT_CIRCLE_RIM[i mod SEGMENTS_CIRCLE_HORIZON]
          here = projectToScreen(
            view_projection,
            width,
            height,
            onCircleAt(scale.eye, arm_first, arm_second, entry.cos_angle, entry.sin_angle),
          )
        if here.isInFront and previous.isSome:
          distance_nearest = min(distance_nearest, distanceToSegment(cursor, previous.get, here))
        previous = if here.isInFront: some(here) else: none(ScreenPosition)
      if distance_nearest <= RADIUS_PICK_LINE: consider(2, distance_nearest, Inf, false)
      if distance_nearest <= RADIUS_CROWD_TOUCH: crowd(2)

    of Case.LineThrough:
      if is_points_only: continue
      # Test both halves `tessellate` draws, from line's point nearest eye out to each
      #   vanishing point.
      #   Which half is on screen changes as camera orbits.
      var distance_nearest = Inf
      let meeting =
        positionOnLineNearest(place.at.toView(scale.origin), place.toward, scale.eye)
      for reach in [scale.radiusHorizon, -scale.radiusHorizon]:
        let clipped = clipToEyeSide(
          meeting,
          pointFrom(add(scale.eye_point, wedge(reach, place.toward.toMultivector))),
          scale.plane_near,
        )
        if clipped.isNone: continue
        let (position_tail, position_head) = clipped.get
        let
          tail = projectToScreen(view_projection, width, height, position_tail)
          head = projectToScreen(view_projection, width, height, position_head)
        if not (tail.isInFront and head.isInFront): continue
        distance_nearest = min(distance_nearest, distanceToSegment(cursor, tail, head))
      if rank == Rank.Eye:
        # Depth where sight ray passes nearest line, which is point zoom comes in to.
        if distance_nearest <= reach_eye:
          let found = positionOnObjectUnder(
            place, geometry, ray, scale.plane_eye, scale.eye_point, scale.origin
          )
          if found.isSome:
            let depth = depthAlongSight(view_projection, found.get)
            if distance_nearest <= RADIUS_CROWD_TOUCH or depth.isNearDistance(camera):
              consider(1, distance_nearest, depth, false)
      elif distance_nearest <= RADIUS_PICK_LINE: consider(1, distance_nearest, Inf, false)
      if distance_nearest <= RADIUS_CROWD_TOUCH: crowd(1)

    of Case.PlaneOn:
      if is_points_only: continue
      # Meet only where disc could reach cursor at all; see `isBeyondDisc`.
      #   Frame guard is kind's to say.
      #     `placeObject` reaches `PlaneOn` only with anchor and frame in hand.
      #     Anchor carries override where disc is actually centred.
      let centre = place.at.toView(scale.origin)
      if isBeyondDisc(
        view_projection,
        width,
        height,
        scale.tangentHalfView,
        centre,
        EXTENT_PLANE_F,
        cursor,
      ): continue
      # Meet plane through disc's centre along its normal, both about view origin.
      #   Placement's own answer, so plane past broad phase costs one join, never slide.
      let hit = rayPlaneHit(
        ray,
        scale.plane_eye,
        scale.eye_point,
        planeThrough(centre.toMultivector, place.axes.normal.toMultivector),
        centre,
        EXTENT_PLANE_F,
      )
      if hit.isSome:
        if rank == Rank.Eye:
          # Depth where sight ray crosses plane, which is point zoom comes in to.
          let found = positionOnObjectUnder(
            place, geometry, ray, scale.plane_eye, scale.eye_point, scale.origin
          )
          if found.isSome: consider(3, hit.get, depthAlongSight(view_projection, found.get), false)
        else:
          consider(3, hit.get, Inf, false)
        crowd(3)

    of Case.PlaneEverywhere:
      if is_points_only or rank == Rank.Eye: continue
      # Match whole sky last of all, with no distance to measure, so anything else wins.
      #   Asked of geometry, not kind.
      #     Finite plane whose frame algebra cannot give lands on this kind, and it was never drawn.
      if geometry.isHorizon:
        consider(4, 0.0, Inf, false)
        crowd(4)

  # Settle eye's rank where cursor lies inside no disc.
  #   Nearest depth names place, and rank decides among what stands there.
  if rank == Rank.Eye and handle_best.isNone:
    let nearest = min(depths_nearest)
    for priority, depth in depths_nearest:
      if depth < Inf and depth <= FACTOR_DEPTH_PLACE * nearest:
        (priority_best, depth_best, handle_best) = (priority, depth, handles_nearest[priority])
        break

  # Sum crowd of winner's rank and every better one; nothing picked, nothing counted.
  var count_rivals = 0
  if handle_best.isSome:
    for priority in 0..priority_best: count_rivals += counts_crowd[priority]
  PickWalk(
    report: PickReport(handle: handle_best, count_rivals_most: count_rivals),
    depth_best: depth_best,
    hiders: hiders,
  )


proc pickAt*(
  scene: Scene;
  camera: Camera;
  scale: DrawExtent;
  view_projection: Matrix4;
  width, height: int;
  cursor: ScreenPosition;
  placed: PlacementsHeld = PlacementsNone();
  rank = Rank.Pointer;
  reach_eye = RADIUS_CROWD_TOUCH;
): PickReport =
  ## Find visible object nearest cursor and count its rivals.
  ##   Prefers points over lines over planes; see `PickReport`.
  ##   `rank` of `Rank.Eye` takes object nearest eye within `reach_eye` instead, for zoom.
  ##   `placed` is frame's own placements, where caller has them.
  ##     `tessellate.placeObject` already answers what object is and where.
  ##     Front-end holding frame's answers hands them over instead of having walk ask again.
  ##       Those answers are held in `bridge.PLACEMENTS_FRAME` and `main.PLACEMENTS`.
  ##     Pick then ranks *what was drawn*, off frame's one derivation, and runs no placing
  ##     side of its own.
  ##   Pass nothing and every handle is placed here instead.
  ##     For caller holding no frame's placements, as suite case can.
  ##   Type of `placed` selects form; see `PlacementsHeld`.
  ##   None where nothing visible falls within its shape's pick radius.
  ##   Every drawn shape is pickable, horizon or not.
  ##     Rank runs point, finite line, horizon line, finite plane, horizon plane.
  ##     Thin things beat wide ones, and sky comes last.
  ##       Drawn as dome filling every direction, it matches every ray.
  ##       It would swallow scene from any other rank.
  ##   Horizon plane being pickable means cursor is over *something* almost everywhere.
  ##     `interaction.beginDrag` refuses to start drag on it for exactly that reason.
  ##       Otherwise orbit and pan stop working moment sky is in scene.
  ##   What is under pointer is what is meant.
  ##   Where cursor lies inside drawn disc of some point, nearest such disc to eye wins.
  ##     It wins over every point cursor is not inside, however near their centres.
  ##     Star beside planet's rim, and star behind its disc, both lost to planet.
  ##   Pixel reach `RADIUS_PICK_POINT` decides only where cursor is inside nothing.
  ##   Rival counting follows finger, not eye.
  ##     Point covered by nearer disc narrower than fingertip is still rival.
  ##       Two dots overlapping are one blob to finger.
  ##     Point covered by fingertip-wide body is not; see `isHidden`.
  ##       Star behind planet is no ambiguity for finger on planet.
  ##   Point covered by disc cursor is not inside is left alone.
  ##     It is reachable from beside its cover.
  ##     Knowing it covered would take every disc, not ones under cursor.
  ##     Discs under cursor are only known once walk is over, and covered rivals only then.
  ##       So second walk where fingertip-wide disc lies under cursor, points only.
  ##       Winner is already that disc, and no line or plane needs meeting again.
  ##     Common case is one walk.
  ##       Candidate list per walk was allocation per pointer event.
  ##       Star field puts dozens within reach.
  let first = pickWalk(
    scene,
    camera,
    scale,
    view_projection,
    width,
    height,
    cursor,
    placed,
    hiders_known = Hiders(),
    is_points_only = false,
    rank = rank,
    reach_eye = reach_eye,
  )
  if first.hiders.count == 0: return first.report
  pickWalk(
    scene,
    camera,
    scale,
    view_projection,
    width,
    height,
    cursor,
    placed,
    hiders_known = first.hiders,
    is_points_only = true,
    rank = rank,
    reach_eye = reach_eye,
  ).report


proc pickNearest*(
  scene: Scene;
  camera: Camera;
  scale: DrawExtent;
  view_projection: Matrix4;
  width, height: int;
  cursor: ScreenPosition;
  placed: PlacementsHeld = PlacementsNone();
  rank = Rank.Pointer;
  reach_eye = RADIUS_CROWD_TOUCH;
): Option[int] =
  ## Find visible object nearest cursor, preferring points over lines over planes.
  ##   `pickAt`'s handle alone, for caller with no use for rival count; `rank` and
  ##   `reach_eye` as there.
  pickAt(
    scene, camera, scale, view_projection, width, height, cursor, placed, rank, reach_eye
  ).handle


func isCoveringView*(centre: Position; radius: float; scale: DrawExtent; width, height: int): bool =
  ## Report whether disc of `radius` about `centre` reaches every corner of frame.
  ##   Cursor over such disc has no empty glass beside it to press instead.
  ##     So it is treated as backdrop; see `isBackdropUnder`.
  ##   Point's sphere; plane's disc is judged by share it covers, `fractionDiscFilled`.
  ##   Half of diagonal is reach from middle of frame to furthest corner.
  ##     That is what covering every pixel asks for.
  ##   Longer side was asked for before, which is 1.6 times that on 4:3 frame.
  ##     Plane covering whole window still read as drag handle.
  ##     View could not be moved off it.
  ##   Measured about middle.
  ##     Disc whose own centre stands well off screen is judged by reach it has.
  ##     It is not judged by where it sits.
  radius / worldPerPixelAt(centre, scale.scale) >=
      0.5 * hypot(float(width), float(height)) * (1.0 - SLACK_COVERED)


func fractionDiscFilled*(
  at: Position; normal: Direction; scale: DrawScale; width, height: int
): float =
  ## Read share of frame that plane's disc covers, where it stands; see `isBackdropPlaced`.
  ##   Disc is `EXTENT_PLANE_F` about `at`, square to `normal`, both about view origin.
  ##   Ray through middle of each cell of grid meets plane ahead of near clip, inside disc.
  ##   Euclidean, as `isCoveringView` is: it sizes picture, and asks algebra nothing.
  ##     Ray's forward part is one, so its parameter at meet is depth along sight.
  let
    columns = COUNT_SAMPLES_FILLED
    rows = max(1, int(round(float(columns) * float(height) / float(width))))
    aspect = float(width) / float(height)
    slant = dot(at - scale.eye, normal)
  var covered = 0
  for row in 0..<rows:
    for column in 0..<columns:
      let
        across = (2.0 * (float(column) + 0.5) / float(columns) - 1.0) * aspect
        up = 1.0 - 2.0 * (float(row) + 0.5) / float(rows)
        ray = scale.forward + (across * scale.tangent_half_view) * scale.axis_right +
          (up * scale.tangent_half_view) * scale.axis_up
        facing = dot(ray, normal)
      # Ray along plane meets it nowhere.
      if facing == 0.0: continue
      let depth = slant / facing
      if depth >= scale.depth_near and norm(scale.eye + depth * ray - at) <= EXTENT_PLANE_F:
        covered += 1
  float(covered) / float(rows * columns)


func depthFilling*(radius: float; scale: DrawExtent; width, height: int): float =
  ## Solve depth along sight at which disc of `radius` reaches every corner of frame.
  ##   Inverse of `isCoveringView`: nearer, disc covers frame; further, corners stand bare.
  ##   Where zoom toward point stops: nearer shows nothing more of it.
  ##     There it is backdrop, so every press moves view.
  ##   See `framing.holdFilled`.
  ##   One pixel spans `2*depth*tan(half field)/height`, and half diagonal reaches corner.
  radius * float(max(scale.heightPixels, 1)) /
      (scale.tangentHalfView * hypot(float(width), float(height)))


func placementAt*(placed: PlacementsWhole, scene: Scene, handle: int): Placement =
  ## Read handle's placement from frame's placements.
  ##   Copy of one, for reader of one handle; walk of many reads frame's in place.
  placed[handle]


func placementAt*(placed: PlacementsNone, scene: Scene, handle: int): Placement =
  ## Place handle here, for caller holding no frame's placements.
  toPlacement(scene.geometryAt(handle), scene.anchorOverrideAt(handle))


func isBackdropPlaced(
  placed: Placement; radius: float; scale: DrawExtent; width, height: int
): bool =
  ## Report whether placed object is backdrop; see `isBackdropUnder`.
  ##   `radius` is point's drawn radius; every other kind ignores it.
  case placed.kind
  of Case.PlaneEverywhere: true
  of Case.PlaneOn:
    fractionDiscFilled(
      placed.at.toView(scale.origin), placed.axes.normal, scale.scale, width, height
    ) >= FRACTION_FILLED_BACKDROP
  of Case.PointAt, Case.PointToward:
    let anchor = anchorFor(placed, scale)
    anchor.isSome and isCoveringView(
      anchor.get, radiusDrawnAt(radius, anchor.get, scale.scale), scale, width, height
    )
  of Case.Nothing, Case.LineThrough, Case.LineAcross: false


func isBackdropUnder*(
  scene: Scene;
  handle: int;
  scale: DrawExtent;
  width, height: int;
  placed: PlacementsHeld = PlacementsNone();
): bool =
  ## Report whether hovered object is backdrop.
  ##   Horizon plane, plane nearly filling view, or point filling it.
  ##   Backdrop is click and hold pivot, never drag handle.
  ##     Press on it falls through to camera.
  ##     Otherwise view cannot be moved while plane fills every pixel.
  ##   Point fills view as reader zooms into it, and then left no glass to press.
  ##     Drag armed on it, and view could come no nearer.
  ##     Judged by sphere drawn, as plane is by disc; see `mesh.radiusDrawnAt`.
  ##   `placed` is frame's placements, where caller has them, read in place.
  ##     Pass nothing and object is placed here.
  when placed is PlacementsWhole:
    isBackdropPlaced(placed[handle], scene.radiusAt(handle), scale, width, height)
  else:
    isBackdropPlaced(
      toPlacement(scene.geometryAt(handle), scene.anchorOverrideAt(handle)),
      scene.radiusAt(handle),
      scale,
      width,
      height,
    )


func isAnchorNear(anchor: Position, camera: Camera, scale: DrawExtent): bool =
  ## Report whether anchor's depth is within `FACTOR_ANCHOR_DEPTH` of orbit distance.
  depthAlong(scale.eye, scale.forward, anchor).isNearDistance(camera)


func positionUnderPointerOn*(
  scene: Scene;
  handle: int;
  camera: Camera;
  scale: DrawExtent;
  width, height: int;
  cursor: ScreenPosition;
  placed: PlacementsHeld = PlacementsNone();
): Option[Position] =
  ## Solve where one object stands under `cursor`, about view origin.
  ##   Point at its place, line at its point nearest sight ray, plane where ray crosses it.
  ##   For zoom's anchor and for pointer pick's aim, both holding that place on its pixel.
  ##   None for horizon shapes and hits behind eye; see `positionOnObjectUnder`.
  ##   No nearness filter: caller wanting one applies `isAnchorNear`.
  ##   `placed` is frame's placements, where caller has them, read in place.
  ##     Pass nothing and object is placed here.
  let
    frame_camera = camera.frame
    ray = castRay(camera, scale.eye, frame_camera, width, height, cursor)
  when placed is PlacementsWhole:
    positionOnObjectUnder(
      placed[handle], scene.geometryAt(handle), ray, scale.plane_eye, scale.eye_point, scale.origin
    )
  else:
    positionOnObjectUnder(
      toPlacement(scene.geometryAt(handle), scene.anchorOverrideAt(handle)),
      scene.geometryAt(handle),
      ray,
      scale.plane_eye,
      scale.eye_point,
      scale.origin,
    )


proc anchorZoomAt*(
  scene: Scene;
  camera: Camera;
  scale: DrawExtent;
  view_projection: Matrix4;
  width, height: int;
  cursor: ScreenPosition;
  placed: PlacementsHeld = PlacementsNone();
  is_banded = true;
  reach_eye = RADIUS_CROWD_TOUCH;
): Option[AnchorZoom] =
  ## Solve which object cursor is over, and where on that object cursor stands.
  ##   Object alone.
  ##   World has no ground, and level through pivot names no place reader points at.
  ##     Over empty sky wheel with selection keeps middle of frame, and free flight's does nothing.
  ##   Reader pointing at object means that object at depth it stands at.
  ##     Zoom anchored on plane through pivot crept past or short of it.
  ##   None where nothing is under cursor.
  ##     Where `is_banded`, also where what is stands outside depth band; see `FACTOR_ANCHOR_DEPTH`.
  ##       Selection's wheel bands, free flight's does not.
  ##   Free flight takes object nearest eye within `reach_eye` (`Rank.Eye`).
  ##     Far star beside near planet on screen loses to planet (repository issue 745).
  ##   Selection's takes object nearest cursor, as click does.
  ##   `pickNearest` ranks horizon plane last and matches it everywhere.
  ##     So sky is under cursor almost always.
  ##     `positionOnObjectUnder` refuses horizon shapes for exactly that reason.
  # Take caller's extent.
  #   Wheel handler holds overlay cache's extent for exactly this camera.
  #     Deriving fresh one ran `algebraFilled` and joins per wheel notch.
  let handle = pickNearest(
    scene,
    camera,
    scale,
    view_projection,
    width,
    height,
    cursor,
    placed,
    rank = (if is_banded: Rank.Pointer else: Rank.Eye),
    reach_eye = reach_eye,
  )
  if handle.isNone: return
  let found = positionUnderPointerOn(
    scene,
    handle.get,
    camera,
    scale,
    width,
    height,
    cursor,
    placed,
  )
  if found.isNone or (is_banded and not isAnchorNear(found.get, camera, scale)): return
  # Read kind off placement, frame's where caller brought them.
  #   Hit stands only on finite point, line or plane.
  let kind = placementAt(placed, scene, handle.get).kind
  # Point alone is drawn at its radius, so line and plane have no surface to stop at.
  #   Lines through Earth took pinch, and their radius, 0.08 unless chosen, held it 0.08 off.
  if kind != Case.PointAt:
    return some(AnchorZoom(at: found.get, floor_reach: 0.0, is_standing: kind != Case.PlaneOn))
  let
    radius = scene.radiusAt(handle.get)
    # Fill is depth along sight, and floor is reach.
    #   Eye moving on its line to anchor scales both alike.
    #   So fill read as reach is fill times their ratio.
    #   Off middle, reach runs longer than depth.
    filling =
      depthFilling(radius, scale, width, height) *
          distanceBetween(scale.eye.toMultivector, found.get.toMultivector) /
          depthAlong(scale.eye, scale.forward, found.get)
  some(AnchorZoom(at: found.get, floor_reach: max(radius, filling), is_standing: true))



#[ In View ]#

func marginCentred(width, height: int; inset: float): (float, float) =
  ## Measure how far in, across and down, centred box begins.
  ##   `inset` pulls both margins further in, for caller asking whether something of its
  ##   own size fits.
  ##   Box itself is `camera.reachCentred`'s to shape.
  ##     So pixel test here and cone `camera.distanceFitting` solves cannot disagree about in view.
  let (reach_across, reach_down) = reachCentred(width, height, inset)
  (0.5 * (float(width) - reach_across), 0.5 * (float(height) - reach_down))


func isWithinCentre(screen: ScreenPosition; width, height: int; inset: float): bool =
  ## Report whether projected point falls inside centred box, in front of eye.
  if not screen.isInFront: return false
  let (margin_x, margin_y) = marginCentred(width, height, inset)
  screen.x >= margin_x and screen.x <= float(width) - margin_x and
      screen.y >= margin_y and screen.y <= float(height) - margin_y


func isWithinFrame(screen: ScreenPosition; width, height: int; inset: float): bool =
  ## Report whether projected point falls on screen at all, in front of eye.
  ##   Looser of two bounds, one plane's rim answers to: disc reaching edge is still
  ##   wholly *visible*.
  ##   What makes plane thing being looked at is its centre, held to `isWithinCentre`.
  if not screen.isInFront: return false
  screen.x >= inset and screen.x <= float(width) - inset and
      screen.y >= inset and screen.y <= float(height) - inset


func isCrossingCentre(tail, head: ScreenPosition; width, height: int): bool =
  ## Report whether any part of screen segment `tail`-`head` falls inside centred box.
  ##   Both ends are taken as already in front of eye; callers clip first.
  ##   Clipped rather than sampled: straight segment either crosses axis-aligned box or not.
  ##     It is asked exactly for less than sampling enough points to be sure of near-miss.
  # Use no inset: line and plane have only to cross box, never fit inside it.
  let
    (margin_x, margin_y) = marginCentred(width, height, 0.0)
    (offset_x, offset_y) = (head.x - tail.x, head.y - tail.y)
  var (enter, leave) = (0.0, 1.0)
  # Cut back run that could still be inside against each edge, Liang-Barsky.
  #   Entering where segment heads into edge, leaving where it heads out.
  #   Parallel edge admits or rejects outright.
  for (rate, room) in [
    (-offset_x, tail.x - margin_x), (offset_x, float(width) - margin_x - tail.x),
    (-offset_y, tail.y - margin_y), (offset_y, float(height) - margin_y - tail.y),
  ]:
    if rate == 0.0:
      if room < 0.0: return false
      continue
    let crossing = room / rate
    if rate < 0.0:
      if crossing > enter: enter = crossing
    elif crossing < leave:
      leave = crossing
    if enter > leave: return false
  true


func isRingCrossingCentre(
  centre: Position;
  axis_first, axis_second: Direction;
  radius: float;
  view_projection: Matrix4;
  width, height: int;
): bool =
  ## Report whether world circle, sampled as project draws one, crosses centred box.
  let
    centre_point = centre.toMultivector
    arm_first = wedge(radius, axis_first.toMultivector)
    arm_second = wedge(radius, axis_second.toMultivector)
  var previous = none(ScreenPosition)
  for i in 0..SEGMENTS_CIRCLE_HORIZON:
    let turn =
      (2.0 * PI * float(i mod SEGMENTS_CIRCLE_HORIZON)) / float(SEGMENTS_CIRCLE_HORIZON)
    let here = projectToScreen(
      view_projection,
      width,
      height,
      pointFrom(add(centre_point, add(wedge(cos(turn), arm_first), wedge(sin(turn), arm_second)))),
    )
    if here.isInFront and previous.isSome and
        isCrossingCentre(previous.get, here, width, height):
      return true
    previous = if here.isInFront: some(here) else: none(ScreenPosition)
  false


func isRingWithinFrame(
  centre: Position;
  axis_first, axis_second: Direction;
  radius: float;
  view_projection: Matrix4;
  width, height: int;
): bool =
  ## Report whether every point of world circle, sampled as project draws one, is on screen.
  ##   Rim alone answers for disc it bounds.
  ##     Disc is flat and frame convex, so rim wholly inside carries interior with it.
  ##   False moment any sample falls behind eye.
  ##     Disc reaching past eye has no screen extent to fit at any distance without first
  ##         turning to face it.
  let
    centre_point = centre.toMultivector
    arm_first = wedge(radius, axis_first.toMultivector)
    arm_second = wedge(radius, axis_second.toMultivector)
  for i in 0..<SEGMENTS_CIRCLE_HORIZON:
    let
      turn = (2.0 * PI * float(i)) / float(SEGMENTS_CIRCLE_HORIZON)
      here = projectToScreen(
        view_projection,
        width,
        height,
        pointFrom(
          add(centre_point, add(wedge(cos(turn), arm_first), wedge(sin(turn), arm_second))),
        ),
      )
    if not isWithinFrame(here, width, height, INSET_RIM_SHOWN): return false
  true


func isLineShownCentrally(
  m: Multivector; scale: DrawExtent; view_projection: Matrix4; width, height: int
): bool =
  ## Report whether grade-2 object reaches centred box, in horizon or finite.
  if m.isHorizon:
    let normal = directionNormalHorizon(m)
    if normal.isNone: return false
    let axes = spanPerpendicular(ORIGIN_WORLD, normal.get)
    if axes.isNone: return false
    return isRingCrossingCentre(
      scale.eye,
      axes.get[0],
      axes.get[1],
      scale.radiusHorizon,
      view_projection,
      width,
      height,
    )

  # Test both halves `tessellate` draws, clipped to eye side as `pickNearest` clips.
  #   Half can sit behind eye while other half fills frame.
  #   Support is world's, read about view origin as frame is.
  #   Halves meet at line's point nearest eye, as drawn.
  let (anchor, axis) = (positionAnchor(m), direction(m))
  if anchor.isNone or axis.isNone: return false
  let meeting = positionOnLineNearest(anchor.get.toView(scale.origin), axis.get, scale.eye)
  for reach in [scale.radiusHorizon, -scale.radiusHorizon]:
    let clipped = clipToEyeSide(
      meeting,
      pointFrom(add(scale.eye_point, wedge(reach, axis.get.toMultivector))),
      scale.plane_near,
    )
    if clipped.isNone: continue
    let
      tail = projectToScreen(view_projection, width, height, clipped.get[0])
      head = projectToScreen(view_projection, width, height, clipped.get[1])
    if tail.isInFront and head.isInFront and isCrossingCentre(tail, head, width, height):
      return true
  false


func isPlaneShownCentrally(
  m: Multivector;
  anchor_override: Option[Position];
  origin: Position;
  view_projection: Matrix4;
  width, height: int;
): bool =
  ## Report whether grade-3 object is in view: disc centred in centred box, rim on screen.
  ##   Two bounds, because disc has middle and extent answering different questions.
  ##     Centre says whether plane is what view is about, so it is held to same box as
  ##     every position.
  ##     Rim says only whether reader sees whole circle, so it is held to frame.
  ##       Disc made to fit *centred box* had to be pushed further away.
  ##         That was half again further than showing whole circle needed.
  ##   Horizon plane is whole sky, in view from every camera.
  ##   `anchor_override` centres disc there instead of support, as `tessellate.addPlane` reads it.
  ##     Two can stand units apart against disc's radius.
  ##   Either anchor is world's, read about view `origin` as transform is.
  if m.isHorizon: return true
  let
    anchor = if anchor_override.isSome: anchor_override else: positionAnchor(m)
    axes = frame(m)
  if anchor.isNone or axes.isNone: return false
  let centre = anchor.get.toView(origin)
  # Use no inset on centre: nothing is drawn there, rim alone marks disc.
  if not isWithinCentre(
    projectToScreen(view_projection, width, height, centre), width, height, 0.0
  ):
    return false
  isRingWithinFrame(
    centre,
    axes.get.axis_first,
    axes.get.axis_second,
    EXTENT_PLANE_F,
    view_projection,
    width,
    height,
  )


func isShownCentrally*(
  m: Multivector; camera: Camera; width, height: int; anchor_override = none(Position)
): bool =
  ## Report whether `m` is in view, in sense camera framing selection has to satisfy:
  ##
  ##   |--------|---------------------------------------------------------------------|
  ##   | Point  | Its dot fits inside centred box.                                     |
  ##   | Line   | It merely crosses centred box.                                       |
  ##   | Plane  | Its disc is centred in centred box, and its rim is on screen.        |
  ##   |--------|---------------------------------------------------------------------|
  ##
  ##   Three readings, following what each shape is drawn at rather than grade.
  ##     Point's dot and plane's disc are drawn at fixed size camera does not set.
  ##       So each is bounded thing frame can hold.
  ##     Line is drawn out to horizon, which moves with camera, so it has no size to fit.
  ##       Crossing middle of frame is what seeing it means.
  ##     Plane splits question in two; see `isPlaneShownCentrally`.
  ##   Each shape is tested against exactly what `tessellate.addObject` puts on screen.
  ##     `anchor_override` included.
  ##     It is rule `pickNearest` follows for same reason.
  ##   Only *ratio* of `width` to `height` matters.
  ##     So caller holding aspect and one dimension may pass any pair in that ratio.
  ##   False where `m` draws nothing at all.
  let shape_m = classify(m)
  if shape_m.isNone: return false
  # Outside any scene, so scene's reach is empty scene's: zero.
  let
    scale = camera.drawExtentFor(height, 0.0)
    view_projection = camera.initMatrixViewProjection(float(width) / float(height))
  case shape_m.get
  of Kind.Point:
    let anchor = anchorFor(m, scale)
    anchor.isSome and isWithinCentre(
      projectToScreen(view_projection, width, height, anchor.get),
      width,
      height,
      INSET_POINT_SHOWN,
    )
  of Kind.Line: isLineShownCentrally(m, scale, view_projection, width, height)
  of Kind.Plane:
    isPlaneShownCentrally(m, anchor_override, scale.origin, view_projection, width, height)
