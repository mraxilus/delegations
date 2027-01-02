## Orbit camera about pivot, and assemble transforms OpenGL draws through.
##
## Stance is one rigid motion. `Camera.motor` carries reference stance to where camera
## stands, and everything below is read off it:
##
##   |-------------|------------------------|--------------------------------------------|
##   | Identifier  | Construction           | Meaning                                    |
##   |-------------|------------------------|--------------------------------------------|
##   | eye         | 𝐐 ⟇ 𝐨 ⟇ ~∘𝐐            | Point eye stands at.                       |
##   | forward     | 𝐐 ⟇ 𝐟 ⟇ ~∘𝐐            | Unit direction eye looks along.            |
##   | axis_right  | 𝐐 ⟇ 𝐫 ⟇ ~∘𝐐            | Unit direction of view's +x.               |
##   | axis_up     | 𝐐 ⟇ 𝐮 ⟇ ~∘𝐐            | Unit direction of view's +y.               |
##   | pivot       | eye + depth * forward  | Point orbit turns about.                   |
##   | azimuth     | arctan2(-fʸ, -fˣ)      | Angle about world up.                      |
##   | elevation   | arcsin(-fᶻ)            | Angle above horizon.                       |
##   |-------------|------------------------|--------------------------------------------|
##
##   `𝐨`, `𝐟`, `𝐫` and `𝐮` are `EYE_REFERENCE`, `FORWARD_REFERENCE`, `RIGHT_REFERENCE` and
##   `UP_REFERENCE`. Motion itself is `motors.nim`, which stands in until library writes it.
##
## Pivot and both angles are read out rather than stored.
##   Stored beside stance, one could go stale against another: dolly left pivot where no
##   angle pointed.
##   Rotor has no pole, so `frame` needs no clamp.
##   No stance is named by angles: eye and pivot name it; see `stanceFacing`.
## Only projection is left to convention.
##   Perspective divide, depth range and clip volume belong to graphics pipeline, not geometry.
##   So they are written out directly.
## Every verb composes motion directly, `orbit` included, so roll reader sets survives.
## Readers of frame take eye and frame caller read once (`sight`), and never read them again.
##   Each read of `eye` or `frame` lifts motor and carries reference stance through it.
##   Cost: eye and frame handed in must be camera's as it stands. Front-end reads again only
##   where something moved camera since, as `framing.offerAim`'s holds can.
##   Forms taking camera alone stay for readers outside frame, and read stance once.
## Stance is held about view origin, double nearest eye, and never about world origin.
##   Every calculation of frame reads eye, frame and pivot about it.
##   So what stands near eye keeps every bit wherever eye has flown.
##     World's doubles step by 17 to 35 m two million units out.
##     Orbit 150 m wide about far object broke on that step.
##   `moveOriginView` moves it to eye once for each frame, carrying eye's remainder over.
##   Cost: what stores or shows stance reads it about world origin (`stanceWorld`).
##     So stance restored far out lands on world's step.
##
## Shared by desktop (`main.nim`) and browser (`bridge.nim`) render paths.

# Reorder so stance reads before frame derived from it, though `pan` calls `frame`.
#   Constants below stay in dependency order regardless, as reordering does not cover them.
{.experimental: "codeReordering".}
{.experimental: "strictFuncs".}

import std/[math, options]

import pga
import ./[boundary, motors, tessellate]



#[ Camera Configuration ]#

const  #  Fix reference stance, and bounds of distance, lens, clip and framing.
  TOLERANCE_CULL_CLIP = 0.001
    ## Keep cull's near and far one part in thousand inside GPU's own clip.
    ##   Rounding then never culls point GPU would draw; see `viewBoundsFor`.
  UP_WORLD* = Direction(x: 0.0, y: 0.0, z: 1.0)
    ## Fix world's up direction, which azimuth turns about and elevation rises from.
  EYE_REFERENCE* = Position(x: 0.0, y: 0.0, z: 0.0)
    ## Place reference stance's eye, which `Camera.motor` carries to where eye stands.
  RIGHT_REFERENCE* = Direction(x: 0.0, y: 1.0, z: 0.0)
    ## Fix reference stance's +x across, which motor carries to `FrameCamera.axis_right`.
  UP_REFERENCE* = Direction(x: 0.0, y: 0.0, z: 1.0)
    ## Fix reference stance's +y up, which motor carries to `FrameCamera.axis_up`.
  FORWARD_REFERENCE* = Direction(x: -1.0, y: 0.0, z: 0.0)
    ## Fix reference stance's sight direction, which motor carries to `FrameCamera.forward`.
    ##   Three above are turntable's own axes at azimuth 0 and elevation 0.
    ##   They are not OpenGL's reference triple.
    ##   Taking OpenGL's would put fixed 120 degree turn in every construction.
    ##     No reader benefits: `initMatrixView` reads axes, never motor.
  COSINE_POLE_ROLL* = 0.996
    ## Bound how near sight may come to `UP_WORLD` and still have roll read off it.
    ##   Five degrees.
    ##   Roll against world up is angle between camera's own up and that direction projected
    ##       across sight.
    ##   Sight running along it leaves nothing to project: reading is noise before it is undefined.
    ##   See `rollHeld`.
  DISTANCE_LIMIT_NEAR* = 1.0e-13
    ## Bound how close eye may orbit to pivot, through `distanceHeld`.
    ##   Bound of geometry: at orbit distance zero eye coincides with pivot.
    ##     Sight axis is then undefined, and every direction `frame` derives then collapses.
    ##   Tiny, not small: 1.5 cm at astronomical unit, so object metre wide fills frame.
    ##     Stance, records and transform are all held about view origin, near eye.
    ##     So doubles and `float32` hold this close-up wherever eye stands; see `moveOriginView`.
    ##     Near clip is four-hundredth of it.
    ##     Logarithmic depth spans it to far bound millions of units out; suite holds both ends.
  DISTANCE_LIMIT_FAR* = 5.0e8
    ## Bound how far eye may stand from pivot and from what it zooms about, through `distanceHeld`.
    ##   Bound of numbers, never of region: twice billion units out, lines and axes are gone.
    ##     Shader of line crosses its run with offset of eye, then squares that for length.
    ##     Run is at most `FACTOR_CLIP_FAR` of distance either way, and `float32` ends at 3.4e38.
    ##       So square is sure to stay in it up to 6.8e8, for line that passes near pivot.
    ##       Checked below. Line far from pivot can go out sooner.
    ##     Star field ends about 6.5 million units out, seventy-fifth of this.
    ##   Zoom key held out four times each second comes to it in twelve seconds.
    ##   Nothing nearer needs ceiling.
    ##     Clip planes are fractions of orbit distance (`FACTOR_CLIP_NEAR`, `FACTOR_CLIP_FAR`).
    ##     So frustum keeps shape.
    ##     Grid bounds own line count (`tessellate.CELLS_GRID_HALF_MAX`).
    ##     What degrades far out is `float32` in what stands far from eye.
    ##       Object million units from it carries under tenth of unit, invisible at that reach.
  DEGREES_FIELD_OF_VIEW_LEAST* = 10.0
    ## Bound how narrow vertical field of view may be set, through `fieldOfViewHeld`.
  DEGREES_FIELD_OF_VIEW_MOST* = 120.0
    ## Bound how wide vertical field of view may be set, through `fieldOfViewHeld`.
  MARGIN_REACH_FAR* = 1.05
    ## Widen far bound past scene's reach by this, so farthest object never sits on it.
  SLACK_CLIP_FAR* = 1.0 / 1024.0
    ## Hold projective depth this far under far plane at any depth.
    ##   `initMatrixProjection` sends depth toward `1 - SLACK_CLIP_FAR` rather than 1.
    ##   So nothing far clips.
    ##   Depth buffer takes fragment's logarithm (`depthClip`), so projective depth only
    ##   clips, and slack costs nothing.
    ##   Not `(far + near)/(far - near)` at stars' reach: GPU rounding clips stars within two ulps.
    ##   Suite reads flattened `float32` matrix for farthest star and dome at four orbit distances.
    ##   It holds margin over half of this.
  FACTOR_CLIP_FAR* = 20.0
    ## Set far bound this many orbit distances out, or at scene's reach where farther.
    ##   Scaled alone clipped field away as zoom carried orbit distance down to foreground star.
    ##     Twenty of thirty units is six hundred, and field is three thousand across.
    ##   See `distanceFar`, which takes scene's reach from whoever owns scene.
    ##   Scaled rather than fixed for everything meant to read in horizon.
    ##     That is `tessellate.radiusHorizonFor`, `tessellate.extentFurnitureFor` and far end of
    ##         every drawn line.
    ##     Scaling keeps each past what frame shows at any orbit distance.
    ##   Fixed plane cannot: view's extent grows with distance while plane does not.
    ##     So dollying out brings line's far end inside frame, and clips pivot away once eye
    ##         orbits past it.
  FRACTION_VIEW_CENTRED* = 2.0 / 3.0
    ## Fix fraction of frame that counts as being looked at.
    ##   This much of height, and this much of width *or height, whichever is less*;
    ##   `reachCentred` writes that shape down.
    ##   Box rather than whole frame: object clinging to edge is on screen without being what
    ##       view is about.
    ##   Outline ringing it is half off-frame.
    ##   Not exact middle: selection is *framed* inside box, spread across it.
    ##   Here rather than beside pixel test in `picking`, and `picking` imports this.
    ##     Camera needs it too, to solve how far back eye must stand (`distanceFitting`).
  RADIUS_OPENING* = 8.6
    ## Bound seed scene by sphere this wide about opening's pivot; see `initCameraDefault`.
    ##   Ground's rim reaches 8.53 of it.
    ##     Disc of `mesh.EXTENT_PLANE` is centred third of unit off origin along x and y.
    ##     Pivot stands one unit above origin.
    ##   Points stand within 5.6.
    ##   Suite holds every seed inside frame that opening solves, so drift here fails there.
  FRACTION_OPENING* = 0.92
    ## Fit that sphere across this fraction of frame's width at opening.
    ##   Margin keeps ground's rim off frame's edge.
  FRACTION_HELD_CANVAS* = 1.0 / 3.0
    ## Fix smallest sphere finger's orbit holds, as share of canvas's short side at pivot.
    ##   Centre of it then turns about as fast as half turn per short side did.
    ##   Architect found that almost right; see `radiusHeld`.
  FRACTION_HELD_INSIDE* = 0.9
    ## Bound sphere finger's orbit holds to this share of eye's distance to pivot.
    ##   Eye inside sphere would meet it from behind, and hold point it cannot see.
  FACTOR_CLIP_NEAR* = 1.0 / 400.0
    ## Set near clip plane this fraction of orbit distance out.
    ##   Scaled beside `FACTOR_CLIP_FAR` so frustum stays same shape at every distance.
    ##   Never raised: depth is logarithmic (`depthClip`).
    ##     So far plane reaching scene millions of units out costs near end nothing.
    ##     Linear depth had near raised to half orbit distance to hold ratio.
    ##     It still lost far field on device.

#  Fix rates held key moves camera at, per second of holding.
#    Shared by both front-ends, unlike drags.
#      Drags carry what pointer holds pixel for pixel, and so have no rate.
#      Held key has no pixels in it.
#    Per second, not per press.
#      Per-press steps leaned on operating system's auto-repeat.
#        Movement began after repeat delay and arrived in stutters.
#      `interaction.driveHeld` applies these once per frame, scaled by elapsed time.
#        So distance depends on hold length, not draw rate.
#    Sized so reader crosses useful range in second or two of holding.
#      Still controllable in short taps.
const
  TURN_SECOND* = 1.4  ## Set azimuth held arrow turns through per second, in radians.
  RISE_SECOND* = 1.1  ## Set elevation held arrow rises through per second, in radians.
  FACTOR_DOLLY_SECOND* = 4.0  ## Scale orbit distance by this per second of held key, dollying out.
    ##   Reciprocal dollies in, so second each way returns exactly.
    ##   Compounded as power of elapsed seconds, never multiplied per frame.
    ##     Per-frame scale would move 144 Hz reader more than twice as far as 60 Hz one.
  FACTOR_HASTE* = 4.0  ## Multiply every rate above by this while shift is held.
    ##   Shift means *faster* on every movement key rather than something different on each:
    ##     what Blender, Unity, Unreal and Godot all do.
    ##   Four brings whole turn to about second, and tap of 50 ms still turns only 16 degrees.
  ROLL_SECOND* = 1.4  ## Set angle held roll key turns sight axis through per second, in radians.
    ##   Same rate as `TURN_SECOND`: both are turns of whole view, and reader learns one feel.

#  Fix speed curve key flight accelerates along while movement key is held.
#    Held key climbs toward ship's own speed and never reaches it; see `speedTravelling`.
#    That speed is camera's alone, as ship's is: nothing pointer is over and no pivot sets it.
#    Only plus and minus change it (repository issue 535).
const
  SECONDS_SPEED_RISE* = 0.6
    ## Set time constant of climb toward ship's speed, in seconds of holding.
    ##   Speed reaches 63 percent of it at this, 95 percent at three of these.
    ##   Sized so tap of quarter second still moves camera about third of that rate.
    ##   Hold of two seconds is at full rate.
  SPEED_CEILING* = 300_000.0
    ## Bound ship's own speed at this many units per second, however long plus is held.
    ##   Crosses star field's reach of about 6.5 million units in about 22 seconds.
    ##   So farthest catalogued star is minute away and nothing is unreachable.
  SPEED_FLOOR* = DISTANCE_LIMIT_NEAR
    ## Bound ship's own speed from below at this many units per second, however long minus is held.
    ##   Near floor of every distance to pivot each second. Held off zero, so plus climbs back
    ##   from it by factor, as it climbs from anywhere.
  SPEED_LIGHT* = 1.0 / 499.0
    ## Fix speed of light in this world's own units, at one unit one astronomical unit.
    ##   Light crosses astronomical unit in 499 seconds; see `orrery.nim`.
    ##   Reporting unit alone.
    ##   Panel divides speed by this, so reader reads multiple of `c` rather than units per second.
    ##     That matches scale bar's own reading.
    ##   Never cap: `SPEED_CEILING` is about 1.5e8 of these.
    ##     Camera held to `c` would take two and half hours to cross opening view of 19 units.


static:
  doAssert 2.0 * FACTOR_CLIP_FAR * DISTANCE_LIMIT_FAR * DISTANCE_LIMIT_FAR < sqrt(3.4e38),
    "Longest line at far limit must keep square of its cross inside `float32`; got `" &
    $DISTANCE_LIMIT_FAR & "`."



#[ Type Definitions ]#

type  #  Define matrix, camera with its frame, and aim, stance and ease that move it.
  Matrix4* = object  ## Define 4x4 transform in column-major order, as OpenGL expects.
    ##   Double precision: picking and outlines read it on CPU, about view origin.
    ##   GPU takes `float32` copy through `flattened`.
    ##     Its translation is eye's remainder about view origin, so small.
    ##       See `initMatrixViewProjection`.
    elements: array[16, float]

  Camera* = object  ## Define stance of eye about pivot, and lens it looks through.
    ##   Stance is one rigid motion and one depth, both about view origin.
    ##     Where eye stands and which way it faces are `motor` alone.
    ##     Pivot is read off sight line at `depth_pivot`.
    ##     Orbit angles are read out rather than stored; see `azimuth` and `elevation`.
    ##     Rotor has no pole, so nothing clamps.
    origin_view: Position  ## Give view origin, as world position, that `motor` is held about.
      ##   Private: `moveOriginView` and `placed` alone write it, and `originView` reads it.
      ##   World origin until first frame moves it, so camera built from world points reads
      ##     as world reads.
    motor*: Motor  ## Carry reference stance to this one by rigid motion, about view origin.
      ##   Reference stance places eye at view origin, facing `FORWARD_REFERENCE`.
      ##     `RIGHT_REFERENCE` stands across and `UP_REFERENCE` up; see `motorFacing`.
    depth_pivot: float  ## Measure how far along sight line pivot stands from eye.
      ##   Private, and read through `distance`.
      ##     Pivot is derived here where it was stored before.
      ##     So assignment to it would move pivot while eye stood.
      ##       It once moved eye while pivot stood.
      ##     Opposite readings of one spelling, so spelling is withdrawn.
      ##       `dolly`, `dollyTo` and `repivotToDepth` say which is meant.
    degrees_field_of_view*: float  ## Set vertical field of view, in degrees.
    point_taken: Position  ## Place world point free flight's zoom out reads its reach from.
      ##   What last zoom took, or pivot where camera was last placed; see `pointTaken`.
      ##     Flight, turns and pans leave it, as they leave what reader zoomed toward.
      ##       Not pivot, which held key carries along.
      ##       After flight out, zoom out read reach home left, and crawled (repository issue 846).
    reach_near*: float  ## Measure how near nearest object that view holds stands to eye.
      ##   Scale frustum and furniture take, in place of distance to pivot; see `scaleLocal`.
      ##     Zero where view holds nothing, which hands scale back to distance to pivot.
      ##     Stamped by whoever owns scene, once for each frame, from that frame's placements.
      ##     Depth along sight for point, and distance for line and plane; see `framing.reachNear`.
      ##       What reader turned away from is not drawn, and scale read off it would follow that.

  FrameCamera* = object  ## Define orthonormal directions of camera's own axes.
    axis_right*: Direction  ## Give unit direction of view's +x.
    axis_up*: Direction  ## Give unit direction of view's +y.
    forward*: Direction  ## Give unit direction eye looks along.

  SphereWorld* = object  ## Define bound of world points by centre and radius.
    ##   What selection means to camera framing it.
    ##     Everything finite it was asked to show sits inside.
    ##     So distance fitting sphere fits every one.
    centre*: Position  ## Place point orbit should turn about.
    radius*: float  ## Measure how far furthest object stands from `centre`. Zero for one point.

  CameraAim* = object  ## Define what camera has been asked to bring into view.
    ##   Not stance: *requirement*, derived from geometry alone and nothing about where camera
    ##     stands.
    ##     Lets caller re-offer same selection every frame and have it recognised as same
    ##       request; see `CameraTween.goal`.
    ##   Two halves are reached differently.
    ##     Finite object is somewhere, so camera moves pivot onto it and pulls back until
    ##       several fit.
    ##     Horizon object is only direction, drawn fixed to eye.
    ##       So camera turns to face along it and leaves pivot and distance alone.
    sphere*: Option[SphereWorld]  ## Bound finite objects to frame, or none where there are none.
    is_bound_by_fitted*: bool  ## Tell whether `sphere` is over objects that have to *fit* alone.
      ##   Point and finite plane are drawn at size camera does not set, so each fits inside
      ##     centred box.
      ##   Line is drawn out to horizon and has only to cross it.
      ##   Whatever has to fit is what camera centres and sizes on.
      ##     Otherwise line whose support stands hundred units away drags view off point
      ##       beside it.
      ##   Where nothing has to fit (lines alone) sphere falls back to their support points.
    heading*: Option[Direction]  ## Give direction of horizon points to face, or none.
      ##   Merged where several were asked for.
      ##     Sum of unit directions is nearest thing to one facing two stars.
      ##   Binds two degrees of freedom: star has to be on screen.
      ##     So sight has to come within centred box's own half-angle of it.
    normal_crossing*: Option[Direction]  ## Give normal of horizon lines' great circle, or none.
      ##   Horizon line is drawn as whole great circle.
      ##     Seeing it means that circle crossing frame.
      ##     That binds one degree of freedom rather than two.
      ##     Circle crosses centred box exactly where sight is within box's half-angle of
      ##         circle's own plane.
      ##     See `framing.holdHorizon`.
      ##   Merged as headings are, and kept apart from them.
      ##     Point is stricter, so where both were asked for point is what binds.
    centroid_sum*: Option[Multivector]  ## Locate middle of same finite objects `sphere` is over.
      ##   Carried as sum algebra makes it out of, rather than as place.
      ##     Sum's weight is how many places it is middle of.
      ##     `centroid` reads mean straight out: division reading point out *is* averaging.
      ##     Rebuilt from nothing on every `aimFor`, so it never accumulates across frames.
      ##       Restart is what makes aim compare equal to itself.
      ##   What orbit turns about once selection stands.
      ##     Sphere's centre is wherever holding everything put it.
      ##     This is middle of what was picked, point reader means.
      ##   Over same objects as `sphere`, for reason `is_bound_by_fitted` gives.
      ##   None where no finite objects.

  CameraStance* = object  ## Define where camera stands: everything ease moves.
    ##   Lens is not here: field of view is reader's setting, and nothing aiming camera may
    ##     rewrite it.
    ##   Same pair `Camera` holds, and origin it is held about, so stance crossing ease loses
    ##     nothing it carried.
    ##     Four turntable numbers carry no roll: rolling and then framing snapped view upright.
    ##     `stanceFacing` builds one from eye and pivot.
    origin*: Position  ## Place origin `motor` is held about, as world position.
      ##   Camera's view origin where stance was read off camera, and world origin where it
      ##     was stored; see `stanceWorld`.
      ##   Zero by default, so stance built from world points reads as world reads.
    motor*: Motor  ## Carry reference stance to this one by rigid motion, about `origin`.
    distance*: float  ## Measure eye's distance to pivot.

  CameraTween* = object  ## Define ease carrying camera from where it was toward its goal.
    ##   Eased over `duration`, so camera jumping to freshly built object is followed rather
    ##     than teleported after.
    ##     Repivoting captures wherever tween had reached as new start (see `aimAt`).
    ##     So goal moving every frame, as staged geometry of open edit session, reads as one chase.
    ##   Empty until something aims it.
    goal*: Option[CameraAim]  ## Name what camera is watching, or has settled on.
      ##   None only while nothing is aimed at all.
      ##   *Requirement*, not stance: derived from selected geometry alone.
      ##     So re-offer compares equal every frame.
      ##     Ignore rule in `aimAt` and standing-offer rule in `abandon` both rest on it.
      ##       Where ease ends is kept separately below.
    destination*: CameraStance  ## Mark where ease ends.
      ##   Goal resolved against camera as it stood when goal was armed.
      ##     See `framing.stanceFor` and `framing.offerAim`.
      ##   Meaningless while `goal` is none; set beside it and never alone.
    is_arrived*: bool  ## Tell whether `destination` has been reached.
      ##   Set once ease runs out, stopping `advance` writing camera from then on.
      ##     Caller offering same goal every frame must not keep holding camera there.
      ##       Otherwise user's own orbit, pan and dolly are overridden.
      ##   `goal` is kept rather than cleared, so same offer is recognised as delivered instead
      ##     of re-arming ease.
    started*: float  ## Record clock reading `goal` was last set or repivoted at.
    duration*: float  ## Count seconds ease takes, end to end.
    stance_from*: CameraStance  ## Mark where current ease began.
    progress_last*: float  ## Record eased progress `advance` last carried camera to.
      ##   What next step is measured from once reader holds camera; see `is_yielded`.
    is_yielded*: bool  ## Tell whether reader has taken camera mid-ease; see `abandon`.
      ##   Ease then carries pivot alone, by each frame's own share of its path.
      ##   Way round and distance stay reader's.
    is_adopting*: bool  ## Tell whether next offer takes its aim as delivered; see `adoptNext`.
    revision_offered*: int  ## Record `Selection.revision` last offer was made for.
      ##   Revision changed since is pick, by list as by pointer.
      ##   `framing.offerAim` reads eye for line only then.
      ##   Same selection offered again reads pivot.



#[ Matrix Arithmetic ]#

func at*(matrix: Matrix4; row, column: int): float = matrix.elements[4*column+row]
  ## Read element of matrix, addressed as reader writes it rather than as GPU stores it.


func flattened*(matrix: Matrix4): array[16, float32] =
  ## Copy matrix into `float32` in GPU's own order, for uniform upload on either front-end.
  for index in 0..15: result[index] = float32(matrix.elements[index])


func `*`*(a, b: Matrix4): Matrix4 =
  ## Compose transforms, applying `b` before `a`.
  for row in 0..3:
    for column in 0..3:
      var sum = 0.0
      for i in 0..3:
        sum += a.at(row, i) * b.at(i, column)
      result.elements[4*column+row] = sum


func initMatrixProjection*(degrees_field_of_view, aspect, distance_near: float): Matrix4 =
  ## Construct perspective projection onto OpenGL's clip volume, with no far plane.
  ##   Camera looks along its own -z, as pipeline expects.
  ##   Depth `D` maps to `(1 - slack) - (2 - slack)*near/D`.
  ##     It is -1 at near plane, and goes toward `1 - SLACK_CLIP_FAR` as depth grows.
  ##     It never reaches 1, so far plane clips nothing at any depth; see `SLACK_CLIP_FAR`.
  ##   Depth buffer itself takes `depthClip` per fragment.
  let focal = 1.0 / tan(0.5 * degToRad(degrees_field_of_view))
  result.elements[0] = focal / aspect
  result.elements[5] = focal
  result.elements[10] = -(1.0 - SLACK_CLIP_FAR)
  result.elements[11] = -1.0
  result.elements[14] = -(2.0 - SLACK_CLIP_FAR) * distance_near


func initMatrixView*(eye: Position, frame: FrameCamera): Matrix4 =
  ## Construct transform carrying world into camera's own frame.
  ##   Rows hold camera axes, so transform is inverse of camera's stance.
  let
    (right, up, forward) = (frame.axis_right, frame.axis_up, frame.forward)
    offset = eye - Position(x: 0, y: 0, z: 0)
  result.elements = [
    right.x, up.x, -forward.x, 0.0,
    right.y, up.y, -forward.y, 0.0,
    right.z, up.z, -forward.z, 0.0,
    -dot(right, offset), -dot(up, offset), dot(forward, offset),
    1.0,
  ]



#[ Camera Stance ]#

func distanceHeld*(distance: float): float =
  ## Hold orbit distance inside `DISTANCE_LIMIT_NEAR` to `DISTANCE_LIMIT_FAR`.
  ##   Every path writing distance goes through here, so both bounds are stated once.
  ##     Construction, dolly, both front-ends' numeric fields, fitted distance framing solves.
  ##   Replaced `clamp` written at each site, shape limit takes when site is missed.
  ##   Value that is no number lands on near one, as it compares true with nothing.
  min(max(distance, DISTANCE_LIMIT_NEAR), DISTANCE_LIMIT_FAR)


func fieldOfViewHeld*(degrees: float): float =
  ## Hold vertical field of view inside `DEGREES_FIELD_OF_VIEW_LEAST` to `_MOST`.
  ##   Both front-ends' fields write it through here, typed value as well as dragged one.
  ##   So bounds are stated once (repository issue 632).
  clamp(degrees, DEGREES_FIELD_OF_VIEW_LEAST, DEGREES_FIELD_OF_VIEW_MOST)


func motorFacing*(eye, pivot: Position): Motor =
  ## Build rigid motion carrying reference stance to eye at `eye`, facing `pivot`, level.
  ##   Level: across axis horizontal, up axis on world up's side. Heading alone names no
  ##   roll, and level is roll view named by where it stands is read with.
  ##   Three motions, rightmost first, since motors compose right to left.
  ##     Pitch about line through reference eye along `RIGHT_REFERENCE`, by heading's rise.
  ##     Yaw about line through reference eye along `UP_WORLD`, by heading's bearing.
  ##     Slide reference eye to `eye`.
  ##   Heading is difference of two points, weightless point.
  ##     Rise and bearing are read out of its inner products with reference axes.
  ##   Heading along world up has no bearing, and yaws by none.
  ##     Frame stays orthonormal, and there is no pole to clamp.
  ##   Eye on pivot names no heading, and keeps reference sight.
  let
    origin = EYE_REFERENCE.toMultivector
    heading = subtract(pivot.toMultivector, eye.toMultivector)
    ahead = inner(heading, FORWARD_REFERENCE.toMultivector)
    across = inner(heading, RIGHT_REFERENCE.toMultivector)
    rise = inner(heading, UP_WORLD.toMultivector)
    slid = motorSliding(subtract(eye.toMultivector, origin))
  # Reference forward yaws to bearing `atan2(-across, ahead)`, and pitches up by `rise`.
  let
    turn_yaw = turnAbout(origin ∧ UP_WORLD.toMultivector, arctan2(-across, ahead))
    turn_pitch = turnAbout(
      origin ∧ RIGHT_REFERENCE.toMultivector, arctan2(rise, sqrt(ahead * ahead + across * across))
    )
  # Fall back to slide alone where either axis carries no direction.
  #   Cannot happen: axis is join of point with direction, and `turnAbout` refuses only
  #   line with none.
  if turn_yaw.isNone or turn_pitch.isNone: return slid.toMotor
  wedgeDotAnti(wedgeDotAnti(slid, turn_yaw.get), turn_pitch.get).toMotor


func initCamera*(eye, pivot: Position): Camera =
  ## Construct camera standing at `eye`, facing `pivot`, level, through 45 degree lens.
  ##   Distance to pivot is held inside both bounds; see `stanceFacing`.
  ##   Point zoom out reads its reach from is pivot; see `pointTaken`.
  let stance = stanceFacing(eye, pivot)
  result = Camera(motor: stance.motor, depth_pivot: stance.distance, degrees_field_of_view: 45.0)
  result.point_taken = result.pivot


func initCameraDefault*(width, height: int): Camera =
  ## Place camera where both front-ends open on `width` x `height` frame, and where `home`
  ##   puts it back.
  ##   One statement: stance written out in each front-end and key returning to it
  ##   would be three copies.
  ##   Shows seed scene whole, from above its plane, so plane reads as plane rather than
  ##   line. Eye stands 19 units from pivot on frame wide enough, since 10² + 15² + 6²
  ##   is 19².
  ##   Frame narrower than that stands eye farther out along same line.
  ##     Eye goes out until sphere of `RADIUS_OPENING` spans `FRACTION_OPENING` of width.
  ##     Upright phone opens about 50 units out.
  ##     Across alone: field of view is vertical, so frame narrower than tall is what cuts
  ##     scene off. Seed scene is flat and seen from above, so it fits down at 19 units on
  ##     every frame suite tries.
  ##     Sphere's tangent condition, `sin`, as `distanceFitting` solves it.
  ##   Frame is read at open and at `home`, never between; frame with no size keeps 19.
  let
    pivot = Position(x: 0, y: 0, z: 1)
    out_to = Direction(x: 10, y: 15, z: 6)
    least = initCamera(eye = pointAlong(pivot, out_to, 1.0), pivot = pivot)
  if width <= 0 or height <= 0: return least
  let
    tangent_across = FRACTION_OPENING * tan(0.5 * degToRad(least.degrees_field_of_view)) *
        float(width) / float(height)
    reach = RADIUS_OPENING / sin(arctan(tangent_across))
  if reach <= least.distance: return least
  initCamera(eye = pointAlong(pivot, out_to, reach / least.distance), pivot = pivot)


func speedOpening*(width, height: int): float =
  ## Read ship's own speed both front-ends open at, in units per second.
  ##   Opening's distance to pivot each second, on frame opening was fitted to.
  ##   Read once, at open.
  ##   From then on speed is reader's alone, and only plus and minus change it.
  ##   `home` returns stance and leaves speed, as it leaves lens.
  initCameraDefault(width, height).distance


func rollHeld*(camera: Camera): Option[float] =
  ## Read camera's roll about its sight, against `UP_WORLD`, or none near pole.
  ##   Positive `roll` lowers this reading.
  ##   Read by suite, which holds free flight's drag in `interaction.turnFollowing` to leaving it.
  let
    frame = camera.frame
    up = UP_WORLD.toMultivector
  if abs(inner(frame.forward.toMultivector, up)) >= COSINE_POLE_ROLL: return none(float)
  some(arctan2(inner(frame.axis_right.toMultivector, up), inner(frame.axis_up.toMultivector, up)))


func tangentHalfView*(camera: Camera): float =
  ## Read half of view's height per unit of depth.
  tan(0.5 * degToRad(camera.degrees_field_of_view))


func scaleLocal*(camera: Camera): float =
  ## Read distance frustum and furniture take their scale from.
  ##   Reach to nearest object that view holds where one is stamped, and distance to pivot where
  ##   none is.
  ##     Distance to pivot alone kept scale of stance reader set off from.
  ##       Near clip is one four-hundredth of it.
  ##       Camera flying from opening stance at planet met that plane long before planet.
  ##     Never pointer's own depth.
  ##       Pointer figure would move grid and `depthLogScale` at every pointer move while camera
  ##           stood still.
  ##   Held off zero, since every reader divides or scales by it.
  if camera.reach_near > 0.0: camera.reach_near else: max(camera.distance, DISTANCE_LIMIT_NEAR)


func distanceFar*(camera: Camera, reach_scene: float): float =
  ## Read far bound off camera alone, reading its eye once; see form taking eye.
  camera.distanceFar(camera.eye, reach_scene)


func distanceFar*(camera: Camera, eye: Position, reach_scene: float): float =
  ## Read far bound depth's logarithm spans and horizon stands within; see `distanceNear`
  ##   for why derived. Nothing clips at it: see `initMatrixProjection`.
  ##   Twenty orbit distances, or eye's distance to origin plus scene's reach where that is farther.
  ##     So logarithm spans whole scene; see `FACTOR_CLIP_FAR`.
  ##     `reach_scene` is how far farthest finite object stands from world origin.
  ##       Disc's own reach is included: `framing.reachFar`, zero for empty scene.
  ##     Caller's rather than camera's.
  ##       Every path replacing camera value dropped field stamped on it.
  ##       Far clip then cut scene away.
  ##   `eye` is camera's own, about view origin, read once for frame by caller; see
  ##   `drawExtentFor`. Its reach is from world origin, which scene's reach is measured from.
  ##   Ratio to near is unbounded; `depthClip` is what makes that affordable.
  let
    world = eye.toWorld(camera.origin_view)
    away = sqrt(world.x * world.x + world.y * world.y + world.z * world.z)
  max(camera.scaleLocal * FACTOR_CLIP_FAR, away + reach_scene * MARGIN_REACH_FAR)


func distanceNear*(camera: Camera): float =
  ## Read nearest depth clip volume keeps.
  ##   Derived from local scale rather than stored, so it cannot go stale through dolly.
  ##   One four-hundredth of that scale; see `FACTOR_CLIP_NEAR` and `scaleLocal`.
  camera.scaleLocal * FACTOR_CLIP_NEAR


func scaleLogOver(far, near: float): float = 2.0 / log2(far / near)
  ## Scale depth's logarithm by span from `near` to `far`; see `depthClip`.


func depthLogScale*(camera: Camera, reach_scene: float): float =
  ## Read scale depth's logarithm is mapped by this frame; see `depthClip`.
  scaleLogOver(camera.distanceFar(reach_scene), camera.distanceNear)


func depthClip*(camera: Camera; depth, reach_scene: float): float =
  ## Map view depth to clip depth, in -1 .. 1, as every shader does.
  ##   Logarithmic: `log2(depth/near)` over `log2(far/near)`.
  ##     So buffer's steps are spread evenly over decades.
  ##     Resolution is fixed fraction of distance at every distance.
  ##     Linear depth spends nearly all of its steps inside first few orbit distances.
  ##       Far stood at scene's reach, millions of units out.
  ##       So whole star field and sky dome fell into buffer's last steps.
  ##       On device with coarse depth, every object past few hundred thousand units failed test
  ##           and vanished.
  ##       Sixteen-bit buffer could not hold moon before its planet at same time.
  ##   Reference of every fragment shader on both front-ends.
  ##     Each writes this of its own view depth, through `EXT_frag_depth` or GL 3.3's
  ##         `gl_FragDepth`.
  ##     Page without extension keeps linear depth.
  ##   Suite pins this against sixteen-bit step for moon before planet, and star before sky.
  ##     Suite also pins it monotone across every decade scene spans.
  ##   Fragment only, never clip position.
  ##     Clipper interpolates clip coordinates linearly and cuts where interpolated depth meets
  ##         plane.
  ##     So corner behind eye mapped far past far plane had its triangle cut beside its front
  ##         corner.
  ##     Plane's disc ended at hard chord under camera standing inside it.
  ##     Projective clip depth keeps near cut where it belongs and never far clips.
  ##     Driven check reads disc under camera.
  log2(depth / camera.distanceNear) * camera.depthLogScale(reach_scene) - 1.0


func distance*(camera: Camera): float = camera.depth_pivot
  ## Read eye's distance to pivot.
  ##   Read-only: see `Camera.depth_pivot` for why no spelling assigns to it.


func pointTaken*(camera: Camera): Position = camera.point_taken
  ## Read world point free flight's zoom out reads its reach from.
  ##   What last zoom took, or pivot where camera was last placed. `placed` writes pivot,
  ##   `takePoint` writes what zoom took, and nothing else writes it.


func takePoint*(camera: var Camera, point: Position) =
  ## Note world `point` as what zoom took; see `pointTaken`.
  camera.point_taken = point


func reachTaken*(camera: Camera): float =
  ## Read how far eye stands from point free flight's zoom out reads; see `pointTaken`.
  norm(camera.eye.toWorld(camera.origin_view) - camera.point_taken)


# Three carries below write their answer field by field, into `result` or into target.
#   Frame carries eye and three axes once.
#     Each `Option`, `Position` or `Direction` returned and assigned is copy on JS backend.
#       Read in emitted JS.
func eyeCarriedInto(motion: Multivector, eye: var Position) =
  ## Carry reference stance's own eye through lifted motion, into `eye`.
  ##   Unit motor carries unit-weight point to unit-weight point, so read cannot refuse.
  ##   Read as assembled point, never as `position` reads one against its bulk.
  ##     Eye billion units from origin would read as direction there, and end program.
  ##       Zoom out held for sixteen seconds came to it (repository issue 1999).
  ##     Eye still comes so far out: object can stand almost that far, and eye beyond it.
  EYE_REFERENCE.toMultivector.carried(motion).pointFromInto(eye)


func eyeCarried(motion: Multivector): Position =
  ## Carry reference stance's own eye through lifted motion; see `eyeCarriedInto`.
  motion.eyeCarriedInto(result)


func borneInto(motion: Multivector; d: Direction; toward: var Direction) =
  ## Carry reference direction through lifted motion, and read back weightless result.
  d.toMultivector.carried(motion).directionFromInto(toward)


func borne(motion: Multivector; d: Direction): Direction =
  ## Carry reference direction through lifted motion; see `borneInto`.
  borneInto(motion, d, result)


func frameCarriedInto(motion: Multivector, frame: var FrameCamera) =
  ## Carry reference stance's three axes through lifted motion, into `frame`.
  ##   Motor is rigid, so three carried directions stay orthonormal and stay weightless:
  ##   no join to refuse, no antidual sign to pin, and no clamp to keep them defined.
  borneInto(motion, RIGHT_REFERENCE, frame.axis_right)
  borneInto(motion, UP_REFERENCE, frame.axis_up)
  borneInto(motion, FORWARD_REFERENCE, frame.forward)


func frameCarried(motion: Multivector): FrameCamera =
  ## Carry reference stance's three axes through lifted motion; see `frameCarriedInto`.
  motion.frameCarriedInto(result)


func eye*(camera: Camera): Position =
  ## Place eye about view origin, by carrying reference stance's own eye through motion.
  ##   Held equal to eye `initCamera` names by suite case.
  eyeCarried(camera.motor.toMultivector)


func frame*(camera: Camera): FrameCamera =
  ## Derive camera's orthonormal axes by carrying reference stance's three through motion.
  frameCarried(camera.motor.toMultivector)


func sight*(camera: Camera): (Position, FrameCamera) =
  ## Read eye and frame together, off one lift of motor.
  ##   Caller wanting both reads this rather than `eye` and `frame`, which lift motor once
  ##   each. Per event on finger's and mouse's turn.
  let motion = camera.motor.toMultivector
  (eyeCarried(motion), frameCarried(motion))


func pivot*(camera: Camera): Position =
  ## Place point orbit turns about, about view origin, on sight line at `distance` from eye.
  ##   Derived where it was stored before, so dolly cannot leave it stale.
  ##   Carries eye and forward alone: other two axes do not place it.
  let
    motion = camera.motor.toMultivector
    (eye, forward) = (eyeCarried(motion), borne(motion, FORWARD_REFERENCE))
  Position(
    x: eye.x + camera.depth_pivot * forward.x,
    y: eye.y + camera.depth_pivot * forward.y,
    z: eye.z + camera.depth_pivot * forward.z,
  )


func depthAlong*(eye: Position, forward: Direction, place: Position): float =
  ## Measure signed depth of `place` along sight, positive ahead.
  ##   Depth is its height over plane through eye square to `forward`.
  ##   `objects.depthAgainst` on `objects.planeThrough`.
  ##   For camera's own geometry: which way it turns, how far it repivots, what it frames.
  ##   Depth that only clips or sizes picture is picture's, and stays there.
  depthAgainst(planeThrough(eye.toMultivector, forward.toMultivector), place.toMultivector)


func azimuthElevationFor(heading: Direction): (float, float) =
  ## Read orbit angles of unit `heading`: bearing about world up, and rise above horizon.
  ##   Readings alone, for panel; nothing names stance by them.
  ##   Each component is inner product with world axis, written as algebra's own basis point.
  let
    sight = heading.toMultivector
    elevation = arcsin(clamp(-inner(sight, 1.0.e3), -1.0, 1.0))
    azimuth = arctan2(-inner(sight, 1.0.e2), -inner(sight, 1.0.e1))
  (azimuth, elevation)


func azimuth*(camera: Camera): float = camera.frame.forward.azimuthElevationFor[0]
  ## Read angle about world up, in radians.
  ##   Read off sight direction rather than stored; see `Camera`.


func elevation*(camera: Camera): float = camera.frame.forward.azimuthElevationFor[1]
  ## Read angle above horizon, in radians.
  ##   Read off sight direction rather than stored; see `Camera`.


func slideBy*(camera: var Camera, offset: Multivector) =
  ## Slide whole camera by weightless `offset` point, leaving which way it faces alone.
  ##   World slide composed on left, so it moves eye and leaves every axis.
  ##     Slide carries weightless direction unchanged.
  ##   Every caller assembles its offset as multivector sum.
  ##     So nothing reads coefficients out and back in on this path.
  camera.motor = wedgeDotAnti(motorSliding(offset), camera.motor.toMultivector).toMotor


func turnedAboutPivot(camera: Camera, pivot: Position, along: Direction, radians: float): Motor =
  ## Turn stance about line through `pivot` along `along`, leaving pivot where it stands.
  ##   Sibling of `turnedAboutEye`, with pivot where eye was: that is what makes this
  ##   orbit rather than look.
  ##   Composed on left, so angle is read in world rather than in reference stance.
  ##   Pivot comes from caller, which has read it off this same stance with frame it needs.
  let
    axis = pivot.toMultivector ∧ along.toMultivector
    turn = turnAbout(axis, radians)
  if turn.isNone: return camera.motor
  wedgeDotAnti(turn.get, camera.motor.toMultivector).toMotor


func orbit*(camera: var Camera; turn, rise: float) =
  ## Turn eye about pivot by given angles, about camera's own axes.
  ##   Composed rather than rebuilt from four turntable numbers, which carry no roll.
  ##     Sphere about bare point has no pole, so there is no clamp either.
  ##   Arguments read as `look`'s do, and with same signs, so one drag feeds either verb.
  ##   Pivot and distance to it both survive, because both axes run through pivot.
  ##   Frame is read again between two turns, for reason `look` gives.
  block:
    let (eye, frame) = camera.sight
    camera.motor = camera.turnedAboutPivot(
      eye + camera.depth_pivot * frame.forward, frame.axis_up, turn
    )
  block:
    let (eye, frame) = camera.sight
    camera.motor = camera.turnedAboutPivot(
      eye + camera.depth_pivot * frame.forward, frame.axis_right, -rise
    )


func acrossLevel(frame: FrameCamera): Direction =
  ## Read level axis at right angles to sight, signed to agree with camera's own across.
  ##   Normal to pencil sight and world up span: their join is horizon line, and
  ##   `directionNormalHorizon` reads its normal. Unit.
  ##   Camera's own across where sight runs along world up.
  ##     There pencil collapses, and no level axis is named.
  ##     Judged against scale one, as both directions are unit.
  let level = directionNormalHorizon(
    frame.forward.toMultivector ∧ UP_WORLD.toMultivector, scale = 1.0
  )
  if level.isNone: return frame.axis_right
  if inner(level.get.toMultivector, frame.axis_right.toMultivector) >= 0.0: level.get
  else: -level.get


func dolly*(camera: var Camera, factor: float) =
  ## Scale eye's distance to pivot, holding it inside both bounds.
  ##   Eye slides along sight line and pivot stands, which is what dolly means.
  ##     Pivot is derived now.
  ##     So holding it means sliding eye by what distance to pivot gave up, then naming new
  ##         distance.
  let settled = distanceHeld(camera.depth_pivot * factor)
  camera.slideBy wedge(camera.depth_pivot - settled, camera.frame.forward.toMultivector)
  camera.depth_pivot = settled


func dollyTo*(camera: var Camera, distance: float) =
  ## Set eye's distance to pivot outright, holding it inside both bounds.
  ##   For reader typing figure into numeric field, where `dolly` takes factor.
  ##   Through `dolly`, so one statement says what holding pivot means.
  if camera.depth_pivot <= 0.0: return
  camera.dolly(distanceHeld(distance) / camera.depth_pivot)


func repivotToDepth*(camera: var Camera, depth: float) =
  ## Move pivot along sight line to `depth` from eye, leaving picture unchanged.
  ##   Eye and sight direction stay; only distance to pivot moves, so nothing on screen shifts.
  ##   What turntable revolves about then follows what reader looks at.
  ##     So does what every rate scaled by orbit distance reads.
  ##     Zoom carried eye up to planet while pivot stayed on Sol far behind.
  ##       That left every orbit swinging planet across frame.
  ##   Held off near floor as every distance is.
  ##   One assignment now: pivot is read off sight line at this depth.
  ##     So naming depth moves it and moves nothing else.
  ##     Eye and every axis live in `motor`, which stands.
  camera.depth_pivot = distanceHeld(depth)



#[ Camera Flight ]#

func turnedAboutEye(camera: Camera, along: Direction, radians: float): Motor =
  ## Turn stance about line through eye along `along`, leaving eye where it stands.
  ##   Axis is join of eye with direction, so turn fixes eye and carries every axis.
  ##     Same construction `turnedAboutPivot` turns about, with eye where pivot was.
  ##   Composed on left, so angle is read in world rather than in reference stance.
  ##   Falls back to stance standing where direction is weightless, which carried axis
  ##   never is.
  let
    axis = camera.eye.toMultivector ∧ along.toMultivector
    turn = turnAbout(axis, radians)
  if turn.isNone: return camera.motor
  wedgeDotAnti(turn.get, camera.motor.toMultivector).toMotor


func turnAboutEye*(camera: var Camera, along: Direction, radians: float) =
  ## Turn camera about line through eye along `along`, leaving eye where it stands.
  ##   For caller whose axis is neither of camera's own.
  ##     Horizon bounds turn about axis solved from where star stands.
  ##     Nothing about frame names it.
  camera.motor = camera.turnedAboutEye(along, radians)


func look*(camera: var Camera; turn, rise: float) =
  ## Turn which way eye faces, leaving eye where it stands.
  ##   Arguments read as `orbit`'s do, so one drag feeds either verb unchanged.
  ##     `turn` swings sight as azimuth does, `rise` raises eye's own reading as elevation does.
  ##     Signs match `azimuth` and `elevation` readings, which `turn` and `rise` raise.
  ##   Axes are camera's own, never world's, so there is no pole and no clamp.
  ##     Yaw about world up would tip sight as roll accumulated, and would stall at pole.
  ##   Pivot rides along, since it is read off sight line.
  ##     Free flight turns about eye, and nothing anchors what `distance` separates from.
  ##   Frame is read again between two turns.
  ##     Across axis after yaw is not across axis before it.
  ##     Pitching about stale one tips up axis off sight: that is roll nobody asked for.
  camera.motor = camera.turnedAboutEye(camera.frame.axis_up, turn)
  camera.motor = camera.turnedAboutEye(camera.frame.axis_right, -rise)


func wrapAngle*(radians: float): float =
  ## Bring angle into half-open turn about zero, so smaller of two turns reads smaller.
  floorMod(radians + PI, 2.0 * PI) - PI


func turnsCarrying(frame: FrameCamera; held, under: Direction): (Direction, float, float) =
  ## Solve turntable's turn that carries `under` onto `held`: level axis, pitch, yaw.
  ##   Pitch about level across axis first, by what lifts `under` to `held`'s height.
  ##   Then yaw about world up, by what closes their bearings.
  ##   Neither changes roll.
  ##     Two pitches reach that height, and each has its yaw.
  ##     Pair that turns least is taken.
  ##       Other one flips sight half turn about world up, and carries just as exactly.
  ##   Height out of pitch's reach takes nearest height it reaches, as for pixel far off middle
  ##       near pole.
  ##     What finger holds slips under it there.
  ##   Neither direction needs to be unit. Directions only: where turn stands is caller's.
  ##   Geometry is algebra's: directions are weightless points.
  ##     `ahead` is normal to pencil of world up and `across`.
  ##     Heights are inner products, and lift is sandwich through `turnAbout`'s motor.
  ##   Angles are read out of what those return.
  let
    across = frame.acrossLevel
    up = UP_WORLD.toMultivector
    level = across.toMultivector
    ahead = directionNormalHorizon(up ∧ level, scale = 1.0).get(frame.forward).toMultivector
    toward = ^∙under.toMultivector
    target = ^∙held.toMultivector
    along_ahead = inner(toward, ahead)
    along_up = inner(toward, up)
    reach = hypot(along_ahead, along_up)
    axis = 1.0.e4 ∧ level

  func lifted(pitch: float): Multivector =
    ## Carry `toward` about `across` by `pitch`, as right hand turns.
    let turn = turnAbout(axis, pitch)
    if turn.isNone: return toward
    let motor = turn.get
    toward.carried(motor)

  func bearing(pitch: float): float =
    ## Solve yaw about world up that closes bearing of lifted `toward` on `target`'s.
    let raised = lifted(pitch)
    let
      (raised_x, raised_y) = (raised[Basis.E1], raised[Basis.E2])
      (target_x, target_y) = (target[Basis.E1], target[Basis.E2])
    if hypot(raised_x, raised_y) <= 1.0e-12 or hypot(target_x, target_y) <= 1.0e-12:
      return 0.0
    wrapAngle(arctan2(target_y, target_x) - arctan2(raised_y, raised_x))

  # Turning by `pitch` about `across` takes `ahead` toward `UP_WORLD`, so height becomes
  #   `reach*cos(pitch - phase)`.
  #   Each pitch's bearing is one sandwich, so each is taken once and kept.
  if reach <= 1.0e-12: return (across, 0.0, bearing(0.0))
  let
    phase = arctan2(along_ahead, along_up)
    spread = arccos(clamp(inner(target, up) / reach, -1.0, 1.0))
    rising = wrapAngle(phase + spread)
    falling = wrapAngle(phase - spread)
    (bearing_rising, bearing_falling) = (bearing(rising), bearing(falling))
  if rising^2 + bearing_rising^2 <= falling^2 + bearing_falling^2:
    (across, rising, bearing_rising)
  else:
    (across, falling, bearing_falling)


func lookCarrying*(camera: var Camera; held, under: Direction) =
  ## Turn which way eye faces as turntable does, so `held` comes to be seen where `under` is.
  ##   Finger's free aim: `held` runs through pixel finger left, `under` through pixel it reached.
  ##     Both are read off this frame.
  ##   So sky under finger moves with finger, pixel for pixel.
  ##   Drag that comes back brings camera back.
  ##   See `turnsCarrying`.
  let (across, pitch, bearing) = camera.frame.turnsCarrying(held, under)
  camera.motor = camera.turnedAboutEye(across, pitch)
  camera.motor = camera.turnedAboutEye(UP_WORLD, bearing)


func radiusHeld*(camera: Camera; width, height: int; reach_selection: float): float =
  ## Choose radius of sphere about pivot that finger's orbit holds.
  ##   Selection's own reach from pivot, so what is picked follows finger over its extent.
  ##   No smaller than `FRACTION_HELD_CANVAS` of short side at pivot's depth.
  ##     So single point still gives finger something to hold.
  ##   Inside `FRACTION_HELD_INSIDE` of distance to pivot, so eye stays outside it.
  let
    half_height = tan(0.5 * degToRad(camera.degrees_field_of_view))
    per_pixel = 2.0 * camera.distance * half_height / float(height)
    least = FRACTION_HELD_CANVAS * per_pixel * float(min(width, height))
  min(max(reach_selection, least), FRACTION_HELD_INSIDE * camera.distance)


func reachAimed*(tween: CameraTween, camera: Camera): float =
  ## Read reach of what is picked from camera's pivot, off aim standing offer framed it with.
  ##   What `radiusHeld` takes, so what is picked follows pointer over its extent.
  ##   Every drag of both front-ends reads it here, so one statement says where it comes from.
  ##   Aim is world's, so its centre is read about camera's view origin, as pivot is.
  ##   Zero where nothing finite is aimed.
  if tween.goal.isNone or tween.goal.get.sphere.isNone: return 0.0
  let bound = tween.goal.get.sphere.get
  distanceBetween(
    bound.centre.toView(camera.origin_view).toMultivector, camera.pivot.toMultivector
  ) + bound.radius


func pointHeld*(eye, pivot: Position; heading: Direction; radius: float): Position =
  ## Place point finger's orbit holds along sight `heading` from `eye`.
  ##   On sphere of `radius` about `pivot`, nearer side, where ray passes within
  ##       `radius/sqrt(2)` of pivot.
  ##   Beyond, on sheet that ray's miss sets: lifted toward eye by `radius^2/(2*miss)`.
  ##     Sheet meets sphere at that bound with same slope.
  ##     Sphere alone runs out at its rim, where tiny drag asks for whole quarter turn.
  ##     Sheet carries on past it, and finger off sphere still turns view.
  ##   Always on ray, so point held is under pixel exactly.
  ##     Only its distance from pivot leaves sphere.
  ##     There turn carries direction and lets distance slip.
  ##   Eye and pivot passed in, not camera: per finger event, twice, and each is sandwich.
  ##   Algebra's: ray is join of eye with heading.
  ##     `nearest` is pivot's depth over plane through eye square to it.
  ##     `miss` is pivot's distance from its orthogonal projection onto ray.
  ##   Point held is eye plus weightless heading, scaled.
  let
    eye_place = eye.toMultivector
    pivot_place = pivot.toMultivector
    along = ^∙heading.toMultivector
    ray = eye_place ∧ along
    nearest = depthAgainst(planeThrough(eye_place, along), pivot_place)
    miss = distanceBetween(^projectOrthogonal(pivot_place, ray), pivot_place)
    back =
      if miss <= radius / sqrt(2.0): sqrt(radius * radius - miss * miss)
      else: radius * radius / (2.0 * miss)
  position(eye_place + (nearest - back) * along).get(eye)


func turnCarrying(held, under: Direction): Option[(Direction, float)] =
  ## Solve trackball's turn that carries `under` onto `held`: least turn, about axis square
  ##   to both.
  ##   Axis is normal to pencil of two directions.
  ##   Angle is read off their inner product and size of their wedge.
  ##     So it holds from least turn to nearly half turn.
  ##   None where two name one direction or opposite ones: no turn, or no one axis for it.
  ##   Geometry is algebra's, as in `turnsCarrying`: directions are weightless points.
  ##     Their wedge is horizon line, whose pencil's normal is axis.
  ##     Neither needs to be unit.
  let
    toward = ^∙under.toMultivector
    target = ^∙held.toMultivector
    pencil = toward ∧ target
    axis = directionNormalHorizon(pencil)
  if axis.isNone: return
  let sine = hypot(hypot(pencil[Basis.E23], pencil[Basis.E31]), pencil[Basis.E12])
  some((axis.get, arctan2(sine, inner(toward, target))))


func orbitCarrying*(camera: var Camera; held, under: Direction; pivot: Position) =
  ## Turn eye about `pivot` as trackball does, so `held` comes to be seen where `under` is seen now.
  ##   Both are points off pivot.
  ##   Finger's orbit: both are points `pointHeld` places under pixel finger left and pixel
  ##     it reached, less pivot.
  ##     Turn about pivot keeps sphere they lie on, so point finger took moves with finger,
  ##       pixel for pixel.
  ##     See `turnCarrying`.
  ##   Caller reads pivot off stance once for both pixels it maps, so stance is read once
  ##     per event.
  ##   Least turn, about axis square to both, by ruling of 2026-10-18.
  ##     Drag turns view alike at every height, over top too, as camera itself sees it.
  ##     Not turntable about world up and level across.
  ##       Near pole it spins picture about middle and lets point held slip.
  ##       Suite case trips on it.
  ##     Cost: loop of drag leaves roll by solid angle it encloses, as held keys' `orbit` does.
  ##       Keys Q, E and Home set it.
  let turn = turnCarrying(held, under)
  if turn.isNone: return
  camera.motor = camera.turnedAboutPivot(pivot, turn.get[0], turn.get[1])


func roll*(camera: var Camera, radians: float) =
  ## Turn camera about its own sight axis, leaving eye and sight direction alone.
  ##   Positive tips up axis toward across axis, which reader reads as clockwise roll.
  ##   Only verb reaching sixth degree of freedom.
  camera.motor = camera.turnedAboutEye(camera.frame.forward, radians)


func travel*(camera: var Camera; ahead, across, rise: float) =
  ## Slide camera along its own three axes, leaving which way it faces alone.
  ##   World units, unlike drag rates, which take fractions of distance to pivot.
  ##     Caller scales: free flight reads its own speed curve, which has no distance to
  ##     pivot in it; see `speedTravelling`.
  ##   `ahead` dives where sight dives: fly reading, not map one.
  ##   Pivot rides along at its own depth, so distance to pivot stays as it was.
  let axes = camera.frame
  camera.slideBy add(
    add(
      wedge(ahead, axes.forward.toMultivector),
      wedge(across, axes.axis_right.toMultivector),
    ),
    wedge(rise, axes.axis_up.toMultivector),
  )


func travelToward*(camera: var Camera, factor: float, anchor: Position, floor_reach: float) =
  ## Carry eye along its own line to `anchor`, scaling what separates them by `factor`.
  ##   Whatever stands at `anchor` keeps its pixel: sight direction never moves.
  ##     Eye stays on its line to `anchor`, so point on view ray is still on it afterwards.
  ##   Floor is reach caller names, where point stands there its fill.
  ##     So wheel stops where nearer shows nothing more of it; see `picking.AnchorZoom`.
  ##     Floor never pushes eye out: it applies only where eye is already further out.
  ##   Zoom out stops at `DISTANCE_LIMIT_FAR` from `anchor`, and eye already further stays.
  ##   Distance to pivot is left to caller, which knows anchor's own depth.
  let
    (anchor_place, eye_place) = (anchor.toMultivector, camera.eye.toMultivector)
    reach = distanceBetween(anchor_place, eye_place)
  if reach <= 0.0: return
  let settled = max(
    min(reach * factor, max(reach, DISTANCE_LIMIT_FAR)),
    min(max(floor_reach, DISTANCE_LIMIT_NEAR), reach),
  )
  # Difference of two unit points is weightless point running from one to other.
  camera.slideBy wedge((reach - settled) / reach, anchor_place - eye_place)


func speedTravelling*(seconds_held, cap: float): float =
  ## Read speed hold of `seconds_held` has climbed to, in units per second.
  ##   Cap times `1 - exp(-t/SECONDS_SPEED_RISE)`, so cap is approached and never reached.
  ##   Panel's reading, and nothing else: `distanceTravelled` is what moves camera.
  cap*(1.0 - exp(-max(seconds_held, 0.0) / SECONDS_SPEED_RISE))


func distanceTravelled*(seconds_before, seconds_after, cap: float): float =
  ## Read distance one hold covers between two of its own ages, in units.
  ##   Integral of `speedTravelling` across that span, written out rather than sampled.
  ##     Speed at one end times frame's length is wrong by square of frame's length.
  ##     So 144 Hz reader would part from 60 Hz one over same hold.
  ##     Same rule `dolly` compounds under; see `FACTOR_DOLLY_SECOND`.
  ##   Suite holds sum of halves equal to whole.
  ##   It holds long hold to cap times span less cap times time constant.
  let (before, after) = (max(seconds_before, 0.0), max(seconds_after, 0.0))
  cap*((after - before) + SECONDS_SPEED_RISE * (
    exp(-after / SECONDS_SPEED_RISE) - exp(-before / SECONDS_SPEED_RISE)
  ))



#[ View Origin ]#

func originView*(camera: Camera): Position = camera.origin_view
  ## Read view origin, as world position: point camera's stance and frame are held about.


func originViewInto*(camera: Camera, origin: var Position) = origin.setTo(camera.origin_view)
  ## Read view origin into `origin`; see `originView`, whose return is copy on JS backend.


func moveOriginViewInto*(camera: var Camera; eye: var Position; frame: var FrameCamera) =
  ## Move view origin to double nearest eye, and read eye and frame about it off one lift.
  ##   Front-ends call it once for each frame, in place of `sight`; nothing else moves it.
  ##   Eye rather than pivot: free flight turns about eye.
  ##     So pivot swings through whole arc while eye stands.
  ##     What reader is about to reach stands near eye.
  ##   Followed every frame rather than held: still camera leaves it where it stands.
  ##     Eye is then within half world step of it.
  ##     Moving one rebuilds every record anyway.
  ##   New origin is old plus eye, rounded once to world's doubles.
  ##   Motor slides back by step between two, which is exact for nearby doubles.
  ##     So eye keeps remainder world double cannot hold.
  ##   One lift, as `sight`: slide composes onto motion already lifted (counted by
  ##   `driveStanceReadOnce`).
  ##   Slides by zero step too, where camera holds still.
  ##     So still frame asks reference library what moving one asks; page is its benchmark.
  ##     `counted.ts` holds library calls of still and turning frame equal.
  ##     Zero step slides by identity motor, each of whose terms adds zero: eye keeps its value.
  ##       Held bit for bit by `test_camera`, with motor, origin and frame.
  ##     Cost: one antiproduct, one carry of eye and two copies on JS, on each still frame.
  ##       Rule against work for nobody (VII.3) would skip all three.
  ##   Writes field by field, as each carry does: front-end moves it each frame.
  ##     Tuple returned or motor assigned is copy on JS backend (read in emitted JS).
  let motion = camera.motor.toMultivector
  motion.eyeCarriedInto(eye)
  let
    origin = camera.origin_view
    moved = eye.toWorld(origin)
    step = moved - origin
    slid = wedgeDotAnti(motorSliding(toMultivector(-step)), motion)
  slid.toMotorInto(camera.motor)
  camera.origin_view.setTo(moved)
  slid.eyeCarriedInto(eye)
  slid.frameCarriedInto(frame)


func moveOriginView*(camera: var Camera): (Position, FrameCamera) =
  ## Move view origin to eye, and read eye and frame about it; see `moveOriginViewInto`.
  camera.moveOriginViewInto(result[0], result[1])


func rebasedTo(stance: CameraStance, origin: Position): CameraStance =
  ## Read `stance` about `origin` rather than its own, sliding motor by step between two.
  ##   Unchanged where two are one, so stance read where it stands keeps every bit.
  ##   Step is exact for nearby doubles; far apart, rounding is world step of larger.
  let step = stance.origin - origin
  if step.x == 0.0 and step.y == 0.0 and step.z == 0.0: return stance
  CameraStance(
    origin: origin,
    motor: wedgeDotAnti(motorSliding(step.toMultivector), stance.motor.toMultivector).toMotor,
    distance: stance.distance,
  )


func stanceWorld*(camera: Camera): CameraStance =
  ## Read where camera stands about world origin, for what stores or shows stance.
  ##   History's steps, panel's motor and drive's readings are world's, as storage is.
  ##   Cost: far out, world's doubles step, so stance restored from this lands on that step.
  camera.stance.rebasedTo(ORIGIN_WORLD)


func eyeWorld*(camera: Camera): Position = camera.eye.toWorld(camera.origin_view)
  ## Place eye as world position, for reading out; rounds to world's step far out.


func pivotWorld*(camera: Camera): Position = camera.pivot.toWorld(camera.origin_view)
  ## Place pivot as world position, for reading out; rounds to world's step far out.



#[ Camera Frame ]#

func rulerFor*(camera: Camera, height_pixels: int): tuple[span, pixels: float] =
  ## Choose scale bar for this frame: world length it claims, and pixels it is drawn over.
  ##   Measured at depth of `scaleLocal`, what frustum and furniture take their scale from:
  ##   nearest object that view holds, or distance to pivot where none is. Not pointer's depth,
  ##   which would change what bar claims as pointer moved over still view.
  ##   Off that depth and view's angle alone, since page asks in each frame that moves view.
  ##   Zero span where nothing is measured, which each front-end reads as no bar.
  let
    world_per_pixel = camera.scaleLocal * radiansPerPixel(camera.tangentHalfView, height_pixels)
    span = spanRulerFor(world_per_pixel)
  if span <= 0.0: return (0.0, 0.0)
  (span, span / world_per_pixel)


func drawExtentFor*(camera: Camera, height_pixels: int, reach_scene: float): DrawExtent =
  ## Derive draw scale from camera alone, off one read of its stance; see form taking eye.
  let (eye, frame) = camera.sight
  camera.drawExtentFor(eye, frame, height_pixels, reach_scene)


func drawExtentInto*(
  extent: var DrawExtent;
  camera: Camera;
  eye: Position;
  frame: FrameCamera;
  height_pixels: int;
  reach_scene: float;
) =
  ## Derive this frame's draw scale from camera, into `extent`.
  ##   How far geometry reaches, where from, and everything ribbon needs to hold constant
  ##   width on screen.
  ##   One constructor: literal copies in each front-end drifted.
  ##     Here rather than `tessellate` because it reads `Camera`, and `camera` imports
  ##     `tessellate`.
  ##   `eye` and `frame` are read off camera's stance once by caller (`moveOriginView`, or `sight`).
  ##     They are handed to every reader of its frame.
  ##     Each read of either lifts motor and carries reference stance through it again.
  ##       Figures in PROVENANCE.md, Camera.
  ##   Extent is about view origin, which it carries.
  ##     So reader of world position reads it about that origin (`euclid.toView`).
  ##   `height_pixels` is framebuffer's, not window's: ribbon's width is measured in
  ##   pixels actually drawn.
  ##   `reach_scene` is scene's, and only far bound reads it; see `distanceFar`.
  ##   Writes field by field: front-end derives it each frame.
  ##     `DrawExtent` assigned from call is copy on JS backend, of every field and twin.
  ##       Read in emitted JS, where overlay assigns `drawExtentFor`.
  let far = camera.distanceFar(eye, reach_scene)
  # Furniture follows local scale, not scene's reach; see `mesh.extentFurnitureFor`.
  extent.scale.extent_furniture = extentFurnitureFor(camera.scaleLocal * FACTOR_CLIP_FAR)
  extent.scale.origin.setTo(camera.origin_view)
  extent.scale.eye.setTo(eye)
  extent.scale.radius_horizon = radiusHorizonFor(far)
  extent.scale.forward.setTo(frame.forward)
  extent.scale.axis_right.setTo(frame.axis_right)
  extent.scale.axis_up.setTo(frame.axis_up)
  extent.scale.tangent_half_view = camera.tangentHalfView
  extent.scale.height_pixels = height_pixels
  extent.scale.depth_near = camera.distanceNear
  extent.scale.depth_log = scaleLogOver(far, camera.distanceNear)
  # Derive four multivector twins through `algebraFill`.
  #   One derivation point shared with every hand-built extent.
  extent.algebraFill


func drawExtentFor*(
  camera: Camera, eye: Position, frame: FrameCamera, height_pixels: int, reach_scene: float
): DrawExtent =
  ## Derive this frame's draw scale from camera; see `drawExtentInto`.
  result.drawExtentInto(camera, eye, frame, height_pixels, reach_scene)


func atHeight*(scale: DrawExtent, height_pixels: int): DrawExtent =
  ## Read same extent at another pixel height: overlay's, at CSS height, off frame's.
  ##   Height is only field `drawExtentFor` takes from viewport.
  ##   So rest is camera's and stands as derived; four algebra twins are not derived again.
  result = scale
  result.scale.height_pixels = height_pixels


func viewSidesInto*(
  sides: var ViewSides;
  camera: Camera;
  eye: Position;
  frame: FrameCamera;
  aspect: float;
  height_pixels: int;
) =
  ## Derive sides of view, once per frame, before `framing.reachNear` reads its depths' scale.
  ##   Margin is least on-screen radius and one pixel more, as tangent per unit of depth.
  ##     So smallest disc straddling edge is still emitted whatever GPU does with centre just
  ##         outside.
  ##     Point's own radius is added per point by `tessellate.isWithinSides`.
  ##   `eye` and `frame` are read off camera's stance once for frame by caller; see
  ##   `drawExtentFor`.
  ##   `aspect` is framebuffer's width over height, which `drawExtentFor` never needs.
  ##   Writes field by field, as `drawExtentInto` does.
  let
    tangent = camera.tangentHalfView
    margin = (0.5 * float(DIAMETER_POINT_LEAST) + 1.0) * radiansPerPixel(tangent, height_pixels)
  sides.origin.setTo(camera.origin_view)
  sides.eye.setTo(eye)
  sides.forward.setTo(frame.forward)
  sides.right.setTo(frame.axis_right)
  sides.up.setTo(frame.axis_up)
  sides.bound_width = tangent * aspect + margin
  sides.bound_height = tangent + margin


func viewSidesFor*(
  camera: Camera; eye: Position; frame: FrameCamera; aspect: float; height_pixels: int
): ViewSides =
  ## Derive sides of view, once per frame; see `viewSidesInto`.
  result.viewSidesInto(camera, eye, frame, aspect, height_pixels)


func viewDepthsInto*(
  bounds: var ViewBounds; camera: Camera; eye: Position; reach_scene: float
) =
  ## Derive both depths of frustum, once per frame, after nearest reach is on camera.
  bounds.depth_near = camera.distanceNear * (1.0 - TOLERANCE_CULL_CLIP)
  bounds.depth_far = camera.distanceFar(eye, reach_scene) * (1.0 + TOLERANCE_CULL_CLIP)


func viewBoundsFor*(
  camera: Camera;
  eye: Position;
  frame: FrameCamera;
  aspect: float;
  height_pixels: int;
  reach_scene: float;
): ViewBounds =
  ## Derive frustum points are culled against, once per frame; see `tessellate.isPointInView`.
  ##   Front-end that reads sides before depths derives each on its own.
  result.sides.viewSidesInto(camera, eye, frame, aspect, height_pixels)
  result.viewDepthsInto(camera, eye, reach_scene)


func initMatrixViewProjection*(camera: Camera, aspect: float): Matrix4 =
  ## Compose whole transform from camera alone, off one read of its stance; see form taking eye.
  let (eye, frame) = camera.sight
  camera.initMatrixViewProjection(eye, frame, aspect)


func initMatrixViewProjection*(
  camera: Camera, eye: Position, frame: FrameCamera, aspect: float
): Matrix4 =
  ## Compose whole transform from view origin's space to clip space.
  ##   `eye` and `frame` are read off camera's stance once for frame by caller; see
  ##   `drawExtentFor`.
  ##   One transform for GPU, picking and outlines alike.
  ##     Records, and every position each reader projects, stand about view origin.
  ##     Translation is eye's remainder about it, under half world step: about zero at world scale.
  ##       It is what keeps metre-wide orbit far out from snapping to that step.
  initMatrixProjection(camera.degrees_field_of_view, aspect, camera.distanceNear) *
      initMatrixView(eye, frame)



#[ Aiming And Easing ]#

func `==`*(a, b: SphereWorld): bool =
  ## Compare two bounds exactly; see `CameraAim`'s `==` for why exactly.
  a.centre.x == b.centre.x and a.centre.y == b.centre.y and a.centre.z == b.centre.z and
      a.radius == b.radius


func centroid*(aim: CameraAim): Option[Position] =
  ## Read middle of what was picked, as place to point camera at.
  ##   Sum's weight is count, so read-out's division is averaging; see `centroid_sum`.
  ##   None where nothing finite was picked.
  if aim.centroid_sum.isNone: return
  position(aim.centroid_sum.get)


func `==`*(a, b: CameraAim): bool =
  ## Compare two aims exactly, where reason for comparison is stated.
  ##   Exact, not approximate: answers whether this is same request already given.
  ##     So caller offering same selection every frame does not restart ease.
  ##   Selection moved by hair should restart it.
  if a.sphere.isSome != b.sphere.isSome: return false
  if a.sphere.isSome and not (a.sphere.get == b.sphere.get): return false
  if a.is_bound_by_fitted != b.is_bound_by_fitted: return false
  if a.centroid_sum.isSome != b.centroid_sum.isSome: return false
  # Compare sum's four coefficients, not place it reads to.
  #   Weight is count, so this is same middle *and* same number of things in one field.
  #   Sum of points is grade 1.
  if a.centroid_sum.isSome:
    let (m, n) = (a.centroid_sum.get, b.centroid_sum.get)
    for handle in [Basis.E1, Basis.E2, Basis.E3, Basis.E4]:
      if m[handle] != n[handle]: return false

  func isSameWay(one, other: Option[Direction]): bool =
    ## Compare two optional directions coefficient by coefficient.
    if one.isSome != other.isSome: return false
    if one.isNone: return true
    let (d, e) = (one.get, other.get)
    d.x == e.x and d.y == e.y and d.z == e.z

  isSameWay(a.heading, b.heading) and isSameWay(a.normal_crossing, b.normal_crossing)


func widened*(bound: SphereWorld, place: Position, reach: float): SphereWorld =
  ## Grow bound just enough to contain one more ball.
  ##   Point where `reach` is zero, plane's whole disc where it is
  ##   `tessellate.EXTENT_PLANE_F`.
  ##   Incremental rather than fit over whole set, so caller folding selection allocates
  ##   nothing.
  ##     Result depends on arrival order and can be little wider than tightest sphere.
  ##     Always true bound, which is all framing needs.
  let
    centre_point = bound.centre.toMultivector
    place_point = place.toMultivector
    away = distanceBetween(centre_point, place_point)
  if away + reach <= bound.radius: return bound
  # Handle new ball swallowing old one apart.
  #   Arithmetic below would slide centre past `place`, and concentric pair has no
  #   direction to slide along.
  if away + bound.radius <= reach: return SphereWorld(centre: place, radius: reach)
  let
    radius = 0.5 * (away + bound.radius + reach)
    # Slide centre toward new ball by exactly what far side gives up.
    #   Old sphere then stays enclosed.
    slid = position(add(
      centre_point,
      wedge((radius - bound.radius) / away, subtract(place_point, centre_point)),
    ))
  SphereWorld(
    centre: (if slid.isSome: slid.get else: place),
    radius: radius,
  )


func aimIncluding*(aim: Option[CameraAim], placed: Placement): Option[CameraAim] =
  ## Fold one more placed object into aim, or start one where there was none.
  ##   World's, as geometry is: aim compares equal frame to frame, while view origin moves
  ##   with camera. Readers take its places about view origin (`euclid.toView`).
  ##   `placed` is object's placement, plane's creation anchor applied.
  ##     Frame's own where object is handle, so aim classifies nothing again.
  ##     Read in place (read in emitted JS).
  ##   Unchanged by geometry drawing nothing, and by horizon plane, in view from every
  ##   camera.
  ##   Horizon point is fixed star, faced along own direction.
  ##   Horizon line keeps its circle's normal instead.
  ##     Crossing frame is what seeing it means.
  ##     `framing.headingFacing` reads which way to face from either.
  ##   Everything finite widens sphere about its place, as `anchorFor` reads it.
  ##     Finite plane widens it by whole disc round that place.
  ##     Except first object that has to *fit* throws away whatever lines contributed.
  ##       Lines contribute nothing thereafter; see `CameraAim.is_bound_by_fitted`.
  ##     Which objects contribute does not depend on order.
  ##   Horizon objects widen nothing.
  ##     Star is drawn about eye.
  ##     Goal built from where camera stands would stop comparing equal frame to frame.
  ##     Twice over for centroid: middle moving with eye would re-aim camera every frame.

  # Merge directions as sum of horizon points, read back through horizon reader.
  #   Reader also refuses cancelling pair, judged against scale one of two unit directions.
  #   First one standing is kept then: neither turn shows both.
  func folded(held: Option[Direction], one: Direction): Option[Direction] =
    ## Merge `one` into `held` as sum of horizon points, or keep `held` where pair cancels.
    if held.isNone: return some(one)
    let merged = directionHorizon(add(held.get.toMultivector, one.toMultivector), scale = 1.0)
    if merged.isSome: merged else: held

  if placed.kind == Case.Nothing: return aim
  var grown = if aim.isSome: aim.get else: CameraAim()

  # Fold horizon shapes by direction alone.
  #   Line's own normal, and not one axis of its circle.
  #   Circle crossing frame is what seeing it means, and only normal states that.
  case placed.kind
  of Case.PointToward:
    grown.heading = folded(grown.heading, placed.toward)
    return some(grown)
  of Case.LineAcross:
    grown.normal_crossing = folded(grown.normal_crossing, placed.axes.normal)
    return some(grown)
  of Case.PlaneEverywhere: return some(grown)
  of Case.Nothing, Case.PointAt, Case.LineThrough, Case.PlaneOn: discard

  let
    is_plane = placed.kind == Case.PlaneOn
    # Fit whole ball plane's disc is drawn as, not anchor alone.
    reach = if is_plane: EXTENT_PLANE_F else: 0.0
    does_fit = placed.kind in {Case.PointAt, Case.PlaneOn}
  if grown.is_bound_by_fitted and not does_fit: return some(grown)
  # Start bound afresh at first object that has to fit, discarding lines that only cross.
  if does_fit and not grown.is_bound_by_fitted:
    return some(CameraAim(
      sphere: some(SphereWorld(centre: placed.at, radius: reach)),
      is_bound_by_fitted: true, heading: grown.heading,
      # Restart middle with bound: centre still holding lines would sit off everything left.
      centroid_sum: some(placed.at.toMultivector),
    ))
  grown.sphere =
    if grown.sphere.isNone: some(SphereWorld(centre: placed.at, radius: reach))
    else: some(grown.sphere.get.widened(placed.at, reach))
  # Fold middle through algebra's reading of one (`objects.centroidFolded`).
  #   Plane folds in by disc's centre, not whole ball. Nothing is read out or scaled here.
  grown.centroid_sum =
    if grown.centroid_sum.isNone: some(placed.at.toMultivector)
    else: some(centroidFolded(grown.centroid_sum.get, placed.at.toMultivector))
  some(grown)


func aimIncluding*(
  aim: Option[CameraAim], m: Multivector, anchor_override = none(Position)
): Option[CameraAim] =
  ## Fold one more object into aim, placing it first; see placement twin above.
  ##   For object no frame placed: staged preview, storyboard's step, suite.
  ##   `anchor_override` centres plane's disc there instead of on support.
  ##     It is read as `tessellate.placeObject` reads it; ignored for every other kind.
  aimIncluding(aim, toPlacement(m, anchor_override))


func aimFor*(m: Multivector, anchor_override = none(Position)): Option[CameraAim] =
  ## Resolve what camera has been asked to show for one object alone.
  ##   None where it draws nothing. One-object case of `aimIncluding`.
  aimIncluding(none(CameraAim), m, anchor_override)


func reachCentred*(width, height: int; inset: float): (float, float) =
  ## Measure centred box, across and down, in pixels of `width` x `height` frame.
  ##   One statement of box's shape: `picking` turns it into pixel margins.
  ##     `halfAngleCentred` turns it into cone `distanceFitting` solves.
  ##     Written twice, two drifted.
  ##   Width is capped at height.
  ##     Field of view is vertical, so fraction of width is `aspect` times as much *world*.
  ##     On wide desktop window picking object then almost never moved camera.
  ##     Capping makes reach same in angle both ways.
  ##   Cap is one-sided: on frame taller than wide width is already shorter side.
  ##     So touch keeps behaviour it had.
  ##     `min` on both axes would tighten phone's vertical band to under third of frame.
  ##   `inset` pulls box in by that many pixels on every side.
  ##     `framing` passes room point's dot takes.
  ##     So distance solved here satisfies pixel test in `picking`, which insets by same amount.
  ##     Box inset past nothing collapses to middle rather than turning inside out.
  (
    max(FRACTION_VIEW_CENTRED * float(min(width, height)) - 2.0 * inset, 0.0),
    max(FRACTION_VIEW_CENTRED * float(height) - 2.0 * inset, 0.0),
  )


func halfAngleCentred*(camera: Camera; width, height: int; inset: float): float =
  ## Measure half-angle, from sight axis, centred box covers.
  ##   Narrower of its two, so anything inside that cone is inside box both ways.
  ##   Box is fraction of frame *in projection plane*, not in angle.
  ##     So its half-angles come from scaling tangents.
  ##     Both scale by frame's height, dimension vertical field of view sizes.
  ##     Box's width already carries what aspect did to it.
  let
    tangent_half = tan(0.5 * degToRad(camera.degrees_field_of_view))
    (reach_across, reach_down) = reachCentred(width, height, inset)
    tangent_down = max(reach_down / float(height), 1.0e-6) * tangent_half
    tangent_across = max(reach_across / float(height), 1.0e-6) * tangent_half
  arctan(min(tangent_down, tangent_across))


func stepOutTo*(eye, centre: Position; heading: Direction; reach: float): float =
  ## Solve least step along `heading` carrying `eye` out to `reach` from `centre`.
  ##   `|offset + r*heading| = reach` with `offset` from centre to eye and unit `heading`.
  ##     That is one quadratic in `r`: `r² + 2r(offset·heading) + (|offset|² − reach²) = 0`.
  ##   Both coefficients are algebra's.
  ##     `offset·heading` is eye's depth over plane through centre square to heading.
  ##     `|offset|` is distance between them.
  ##   Positive root is answer, and it always exists where offset falls short.
  ##     Term under root is `along² − outside`, and `outside` is negative exactly then.
  ##     So root exceeds `|along|` and difference is positive whichever way `along` points.
  ##   Zero where offset already reaches that far, which is what makes frame rule floor
  ##   rather than fit.
  ##   Replaced bisection over `framing.isShownAll`, about 25 projections of every watched
  ##   object for each pick.
  let
    (eye_place, centre_place) = (eye.toMultivector, centre.toMultivector)
    along = depthAgainst(planeThrough(centre_place, heading.toMultivector), eye_place)
    gap = distanceBetween(eye_place, centre_place)
    outside = gap * gap - reach * reach
  if outside >= 0.0: return 0.0
  sqrt(along * along - outside) - along


func distanceFitting*(radius: float; camera: Camera; width, height: int; inset: float): float =
  ## Solve how far eye must stand from sphere's centre for whole of it to fit centred box.
  ##   Sphere's tangent condition, `sin`, not flat one, `tan`.
  ##     Near side stands as far off sight axis as far side while closer, so subtends more.
  ##   Held inside both bounds, as user's dolly is.
  ##     So selection wider than far bound shows is not framed whole, and eye stops there.
  ##   Solves centred box, what point is held to and stricter than plane's rim
  ##   (`picking.isPlaneShownCentrally` holds that to frame).
  ##     Keeps this valid *upper bracket* for `framing.stanceFor`'s bisection, never
  ##     answer.
  let sine = sin(halfAngleCentred(camera, width, height, inset))
  distanceHeld(radius / max(sine, 1.0e-6))


func depthSpanning*(diameter, fraction: float; camera: Camera): float =
  ## Solve depth along sight line at which world `diameter` spans `fraction` of frame's height.
  ##   Flat projection: span in pixels is diameter over world-per-pixel at that depth
  ##       (`mesh.worldPerPixelAt`).
  ##   Disc's projected major axis is its diameter whatever its tilt.
  ##     So one formula sizes point's ball and plane's disc alike.
  ##   Held off near floor as every depth is.
  ##   For pointer pick's approach; see `framing.stanceApproaching`.
  let tangent_half = tan(0.5 * degToRad(camera.degrees_field_of_view))
  distanceHeld(diameter / (2.0 * max(fraction, 1.0e-6) * max(tangent_half, 1.0e-6)))


func isGoalHeld*(tween: CameraTween, goal: CameraAim): bool =
  ## Report whether `goal` is one this tween already holds, and would ignore.
  ##   For caller whose preparation is worth skipping.
  ##     `framing.offerAim` projects every selected object several times over.
  ##     It re-offers same goal every frame.
  tween.goal.isSome and tween.goal.get == goal


func stanceFacing*(eye, pivot: Position; origin: Position = ORIGIN_WORLD): CameraStance =
  ## Build stance standing at `eye`, facing `pivot`, level; see `motorFacing`.
  ##   Both points are about `origin`, which stance is then held about.
  ##     World origin for world points, camera's view origin for what frame reads.
  ##   Distance to pivot is held inside both bounds.
  CameraStance(
    origin: origin,
    motor: motorFacing(eye, pivot),
    distance: distanceHeld(distanceBetween(eye.toMultivector, pivot.toMultivector)),
  )


func stance*(camera: Camera): CameraStance =
  ## Read where `camera` already stands as stance of its own, about its view origin.
  CameraStance(origin: camera.origin_view, motor: camera.motor, distance: camera.distance)


func stanceDollied*(camera: Camera, stance: CameraStance, distance: float): CameraStance =
  ## Read `stance` with its distance to pivot set to `distance`, pivot standing.
  ##   Distance to pivot is depth of pivot along sight now, so naming it alone moves pivot
  ##   and leaves eye. Dolly is what moves eye and holds pivot; see `dollyTo`.
  ##     Four turntable numbers named stance before, and distance to pivot was one of them.
  ##     So writing it rebuilt eye.
  ##     Whoever wrote it now writes this.
  var held = camera.placed(stance)
  held.dollyTo(distance)
  held.stance


func stanceRepivoted*(camera: Camera, pivot: Position): CameraStance =
  ## Read stance camera would stand at with its pivot moved to `pivot`.
  ##   Whole camera slides by step between two pivots.
  ##     So eye follows exactly as far as turntable rebuild moved it, and roll survives.
  ##   Sight direction and distance to pivot both stand, so nothing turns and nothing zooms.
  ##   `pivot` is about camera's view origin, as `camera.pivot` is, and stance is held there.
  CameraStance(
    origin: camera.origin_view,
    motor: toMotor(
      wedgeDotAnti(
        motorSliding(subtract(pivot.toMultivector, camera.pivot.toMultivector)),
        camera.motor.toMultivector,
      ),
    ),
    distance: camera.distance,
  )


func stanceRepivotedAt*(camera: Camera, pivot: Position): CameraStance =
  ## Read stance camera would stand at with its pivot moved to world position `pivot`.
  ##   Same slide as `stanceRepivoted`, held about `pivot` itself rather than view origin.
  ##     Not about view origin: millions of units off, pivot rounds on its doubles.
  ##       Orbit swings what pick landed on; suite case trips on it.
  ##   Slide composes onto copy whose view origin `moveOriginView` carries to eye, so no
  ##   number far out enters it. Turn crosses whole, roll with it.
  var near = camera
  let
    (eye, frame) = near.moveOriginView
    # Pivot is stance's origin, so eye stands its distance to pivot back along sight from zero.
    eye_wanted = Position() + -camera.distance * frame.forward
  CameraStance(
    origin: pivot,
    motor: toMotor(
      wedgeDotAnti(
        motorSliding(subtract(eye_wanted.toMultivector, eye.toMultivector)),
        near.motor.toMultivector,
      ),
    ),
    distance: camera.distance,
  )


func placed*(camera: Camera, stance: CameraStance): Camera =
  ## Put copy of `camera` at `stance`, lens untouched.
  ##   Whole motion crosses, so roll crosses with it, and origin it is held about with it:
  ##   next frame's `moveOriginView` carries that origin to eye.
  result = camera
  result.origin_view = stance.origin
  result.motor = stance.motor
  result.depth_pivot = distanceHeld(stance.distance)
  # Placed camera has zoomed toward nothing yet, so zoom out reads reach from its pivot.
  result.point_taken = result.pivot.toWorld(result.origin_view)


func motorRigid*(m: Multivector): Option[Motor] =
  ## Read rigid motion `m` names, for coefficients reader types into panel.
  ##   Odd grades name no rigid motion, and drop.
  ##   Even part is read by bases of library's `MultivectorEven`.
  ##   It is carried through `log`, which unitizes it, and `exp`.
  ##     Their round trip lands on unit motor meeting rigid condition whatever was typed.
  ##     That is its turn, and slide consistent with that turn.
  ##     `unitize` alone leaves slide that turn does not allow.
  ##       That slide carries eye off orthonormal frame rather than moving it.
  ##   Library's own `unitize`, which `log` takes; nothing here normalises.
  ##   None where weight of even part is no more than `TOLERANCE_ABS` of its bulk.
  ##     Weight zero names no motion, and less than that slides eye two billion units.
  ##     Judged against its own bulk, as `isHorizon` judges object, so at any scale.
  ##   None too where any coefficient of it is not finite. No field of either front-end takes such.
  ##   Motion is read off `scaleFree` copy: `log` squares what it takes.
  ##     Copy is zero, and names none, where every coefficient of it is subnormal.
  var even: Multivector
  for b in MultivectorEven.bases: even[b] = m[b]
  if not even.isFinite: return
  let scaled = even.scaleFree
  if scaled.isHorizon: return
  some(exp(log(scaled)).toMotor)


func placedAtMotor*(camera: Camera, motor: Motor): Camera =
  ## Put copy of `camera` at rigid motion `motor`, keeping its distance to pivot and its lens.
  ##   `motor` is about world origin, as panel shows and takes it; see `stanceWorld`.
  camera.placed CameraStance(origin: ORIGIN_WORLD, motor: motor, distance: camera.distance)


func placedAtDistance*(camera: Camera, distance: float): Camera =
  ## Put copy of `camera` at same stance but this distance to pivot, pivot standing.
  ##   Same reading as `dolly`, which reaches it by factor; roll survives.
  result = camera
  result.dollyTo(distance)


func toward*(from_stance, to_stance: CameraStance; progress: float): CameraStance =
  ## Step `progress` of way from one stance to another.
  ##   Motion eases as one screw, and distance to pivot eases geometrically beside it.
  ##   Screw rather than four numbers eased apart.
  ##     Roll survives, which four turntable numbers cannot carry.
  ##       Rolling and then framing snapped view upright.
  ##     Turn takes short way round without being told to.
  ##       `motors.log` flips sign of motion whose antiscalar is negative.
  ##       That is same motion by shorter arc.
  ##       So destination just past -pi stays next door to camera short of +pi.
  ##     One path, rather than pivot linear and distance to pivot geometric pulling apart
  ##     mid-ease.
  ##   Distance to pivot is multiplicative.
  ##     Linear ease from 12 to 300 covers most visible change in first few frames then crawls.
  ##     Held off zero by `distanceHeld`, floor of every distance to pivot.
  ##       So ease lands on destination's own: pointer pick of star at least radius asks 2.4e-7.
  ##     Not fixed millionth, which stood pivot 7.6e-7 past that star; suite case trips on it.
  ##   Eased about destination's own origin; where two origins differ, start is read about
  ##   it (`rebasedTo`).
  ##   Progress 1 is destination itself, bit for bit.
  ##     Not screw at 1: from millions of units off, `exp` of `log` of step rounds off destination.
  ##       Orbit swings what pick landed on; suite case trips on it.
  if progress >= 1.0: return to_stance
  let
    (near, far) = (distanceHeld(from_stance.distance), distanceHeld(to_stance.distance))
    held = from_stance.rebasedTo(to_stance.origin).motor.toMultivector
    # Motion carrying one stance to other, logged, scaled, and put back on.
    step = wedgeDotAnti(to_stance.motor.toMultivector, reverseAnti(held))
    eased = exp(wedge(progress, log(step)))
  CameraStance(
    origin: to_stance.origin,
    motor: wedgeDotAnti(eased, held).toMotor,
    distance: near * pow(far / near, progress),
  )


func `==`*(a, b: CameraStance): bool =
  ## Compare two stances exactly, for caller asking whether camera would move at all.
  ##   Motor and its origin are stored state.
  ##     So two stances agreeing here agree on eye, every axis, pivot and both angles.
  ##   Two about different origins compare unequal, as rounding would make them anyway.
  a.origin.x == b.origin.x and a.origin.y == b.origin.y and a.origin.z == b.origin.z and
      a.motor == b.motor and a.distance == b.distance


func aimAt*(
  tween: var CameraTween;
  camera: Camera;
  goal: CameraAim;
  destination: CameraStance;
  now, duration: float;
  is_renewed = false;
) =
  ## Set camera watching `goal` and ease it to `destination`, from where it stands now.
  ##   Requirement and stance, not one thing twice.
  ##     `goal` is what re-offer is recognised by.
  ##     `destination` is where that puts camera once resolved.
  ##   Start is read off live camera rather than previous goal, so moving goal stays smooth.
  ##     `advance` has already eased partway, and next ease continues motion.
  ##   Re-aiming at goal already set is ignored.
  ##     So caller may offer same goal every frame without ease restarting forever.
  ##     Holds after arrival too, keeping standing offer from taking camera back off user
  ##     each frame. `release` withdraws offer; only then does same goal aim camera again.
  ##     `is_renewed` overrides: pointer pick of object already held aims afresh.
  ##       Reader who clicks again means to be taken there again.
  if tween.isGoalHeld(goal) and not is_renewed: return
  tween.goal = some(goal)
  tween.destination = destination
  # Mark arrived outright where camera already stands on destination.
  #   Easing through whole duration would write reading it holds and fight user who
  #   orbits.
  tween.is_arrived = destination == camera.stance
  tween.started = now
  tween.duration = duration
  tween.stance_from = camera.stance
  tween.progress_last = 0.0
  tween.is_yielded = false


func slideOwed(tween: CameraTween, camera: Camera, progress: float): Multivector =
  ## Read slide carrying pivot from where ease last stood it to where `progress` stands it.
  ##   Both read off ease's own path.
  ##   So pivot held by reader follows same track ease would have, and lands where it would have.
  let
    was = camera.placed(tween.stance_from.toward(tween.destination, tween.progress_last))
    now_at = camera.placed(tween.stance_from.toward(tween.destination, progress))
  subtract(now_at.pivot.toMultivector, was.pivot.toMultivector)


func advance*(
  tween: var CameraTween,
  camera: var Camera,
  now: float,
  ease: proc(t: float): float {.noSideEffect.},
) =
  ## Carry camera one frame further toward destination, and mark it arrived there.
  ##   `ease` is passed in rather than imported so module stays independent of where
  ##   project keeps easing curve.
  ##     Callers hand `tessellate.easeOutCubic`, same curve and duration freshly added
  ##     object grows in with.
  ##   Held by reader, it slides camera by this frame's share of pivot's path and does nothing else.
  ##     So their turn and their distance stand; see `abandon`.
  if tween.goal.isNone or tween.is_arrived: return
  let progress = ease(clamp((now - tween.started) / max(tween.duration, 1.0e-6), 0.0, 1.0))
  if tween.is_yielded: camera.slideBy(tween.slideOwed(camera, progress))
  else: camera = camera.placed(tween.stance_from.toward(tween.destination, progress))
  tween.progress_last = progress
  if now - tween.started >= tween.duration: tween.is_arrived = true


func settle*(tween: var CameraTween, camera: var Camera) =
  ## Put camera on destination at once.
  ##   For caller that must not show half-finished pan, such as storyboard frame about to
  ##   be captured.
  ##   Held by reader, only pivot's remaining slide is put on, as `advance` would.
  if tween.goal.isNone or tween.is_arrived: return
  if tween.is_yielded: camera.slideBy(tween.slideOwed(camera, 1.0))
  else: camera = camera.placed(tween.destination)
  tween.progress_last = 1.0
  tween.is_arrived = true


func release*(tween: var CameraTween) =
  ## Withdraw whatever camera was aimed at, leaving it wherever it stands.
  ##   For whoever offers aim, once it has nothing to offer: selection cleared, edit
  ##   session closed.
  ##   Clearing goal outright lets picking same object again aim afresh.
  ##   Not for camera *user* just moved: see `abandon`.
  ##   Goal held none is left as it stands: offer with nothing to offer releases each frame.
  ##     `none` assigned is two copies on JS backend (read in emitted JS).
  if tween.goal.isSome: tween.goal = none(CameraAim)
  tween.is_arrived = false
  tween.is_adopting = false


func abandon*(tween: var CameraTween) =
  ## Yield camera to reader mid-ease, and let pivot alone finish arriving.
  ##   For path turning or scaling camera about pivot it already has.
  ##     Orbit, look, roll, plain dolly and keys are such paths.
  ##     So are selection's wheel, right drag and two fingers; see `interaction.yieldOrHalt`.
  ##   Reader wins way round and distance outright.
  ##     `advance` carries pivot rest of its path underneath.
  ##     So what they turn about is still what was picked.
  ##     Stopping outright left pivot partway, and nothing aimed again.
  ##       Reader who added object and turned at once turned about empty point short of group's
  ##           middle.
  ##   Path placing pivot itself halts instead; see `halt`.
  ##   Deliberately not `release`.
  ##     Aim is standing offer re-made every frame.
  ##     So goal cleared here is offered again next frame and camera is taken straight back
  ##         off user.
  ##     Keeping goal makes standing offer read as already answered.
  if tween.goal.isSome and not tween.is_arrived: tween.is_yielded = true


func halt*(tween: var CameraTween) =
  ## Stop carrying camera where it stands, and remember what it was carrying it toward.
  ##   For path placing pivot itself.
  ##     Free flight's pan, and its zoom landing pivot on what pointer is over.
  ##     Figure typed into view fields, and placement undo restores.
  ##   Pivot still arriving would slide camera off what reader set.
  ##   Not `release`, for reason `abandon` gives.
  if tween.goal.isSome: tween.is_arrived = true


func adoptNext*(tween: var CameraTween) =
  ## Halt, and take whatever next offer aims at as delivered where camera then stands.
  ##   For placement undo and redo restore, along with selection kept across it.
  ##   Aim that restored scene reads is new wherever step changed what is picked.
  ##     New aim eases camera off stance just restored, framed or not.
  ##   Frame rule alone moves camera then.
  ##     Restored stance that breaks it eases back into range, as resized window does.
  ##     See `framing.offerAim`.
  tween.halt()
  tween.is_adopting = true
