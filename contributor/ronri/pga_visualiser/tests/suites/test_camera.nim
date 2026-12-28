## Run `Camera` suite: one module of shared suite, which `../suites.nim` imports in order.

{.experimental: "strictFuncs".}

import ./fixtures
# Opened with `{.all.}`, so suite holds private `eyeCarried` to failing where it cannot read.
import ../../src/pga_visualiser/camera {.all.}


func pointOnRay(camera: Camera; width, height: int; cursor: ScreenPosition): Position =
  ## Place point on cursor's sight ray at camera's own distance to pivot along sight.
  ##   Stand-in for something under cursor, where case asks only that zoom hold it.
  let
    heading = headingThrough(camera, camera.frame, width, height, cursor)
    along = dot(heading, camera.frame.forward)
  camera.eye + (camera.distance / along) * heading


const METRE = 1.0 / 149_597_870_700.0
  ## Hold one metre in world units, at one astronomical unit to unit.


const ASPECT_REACH = 16.0 / 9.0
  ## Hold width of view over its height, where suite reads nearest reach.


const PLACE_FAR = Position(x: 1.7e6, y: -1.2e6, z: 0.6e6)
  ## Place pivot two million units out, among demo's far stars.


const PLACES_FAR = [
  Position(x: 0.3e6, y: 0.26e6, z: -0.1e6),
  PLACE_FAR,
  Position(x: -3.8e6, y: 2.6e6, z: 1.0e6),
]
  ## Sample far pivots: 0.41 million units out, two million, and 4.7 million, demo's farthest.


func cameraFarAt(place: Position, distance: float): Camera =
  ## Build camera `distance` from pivot at `place`, view origin moved as frame moves it.
  ##   Built at 19 units, where world's doubles hold stance, then dollied in about view origin.
  ##     Far pivot named alone by world points carries their step.
  result = cameraAround(place, 19.0, Direction(x: 3, y: -2, z: 1))
  discard result.moveOriginView
  result.dollyTo(distance)
  discard result.moveOriginView


func stepWorld(coordinate: float): float =
  ## Measure step between world's doubles at `coordinate`, i.e. its unit in last place.
  pow(2.0, floor(log2(abs(coordinate))) - 52.0)


template countLiftsIn(body: untyped): int =
  ## Run `body`, and report how many motors it lifted into algebra; see `setCountingLifts`.
  setCountingLifts(true)
  body
  setCountingLifts(false)
  countLifts()



suite "Camera":
  test "a motion that carries the reference eye to no place fails, and names its motor":
    # Fault: motion that is no unit motor fell back to reference eye in silence (repository
    #   issue 970).
    check eyeCarried(MOTOR_IDENTITY) =~ EYE_REFERENCE
    expect AssertionDefect:
      discard eyeCarried(Multivector())


  test "a stance named by eye and pivot stands at the eye, faces the pivot, and is level":
    # Whole claim of stance held as rigid motion: eye and pivot name it, and nothing else.
    #   416 cases.
    #   Distance to pivot spans five decades.
    #   Eye stands off pivot along every one of 26 lattice directions.
    #     Straight above and straight below are included: no pole.
    var count = 0
    for i_pivot in 0..3:
      for distance in [0.001, 1.0, 19.0, 4000.0]:
        for i in -1..1:
          for j in -1..1:
            for k in -1..1:
              if i == 0 and j == 0 and k == 0: continue
              let
                pivot = Position(
                  x: -7.0 + 5.0 * float(i_pivot),
                  y: 2.0 * float(i_pivot) - 3.0,
                  z: 1.5 * float(i_pivot),
                )
                out_to = Direction(x: float(i), y: float(j), z: float(k))
                eye = pivot + (distance / norm(out_to)) * out_to
                camera = initCamera(eye = eye, pivot = pivot)
                axes = camera.frame
              check camera.eye =~ eye
              check axes.forward =~ (-1.0 / norm(out_to)) * out_to
              # Level: across axis horizontal, up on world up's side of it.
              check abs(axes.axis_right.z) <= TOLERANCE_TEST
              check axes.axis_up.z >= -TOLERANCE_TEST
              # Orthonormal, and right-handed as reference stance is.
              check norm(axes.axis_right) =~ 1.0
              check norm(axes.axis_up) =~ 1.0
              check abs(dot(axes.axis_right, axes.axis_up)) <= TOLERANCE_TEST
              check abs(dot(axes.axis_up, axes.forward)) <= TOLERANCE_TEST
              check cross(axes.axis_right, axes.axis_up) =~ -axes.forward
              # Pivot and distance to it come back out of what carried them in.
              check camera.pivot =~ pivot
              check camera.distance =~ max(distance, DISTANCE_LIMIT_NEAR)
              inc count
    check count == 416


  test "one read of the stance gives the eye, the frame and the pivot that three reads give":
    # `sight` lifts motor and takes its antireverse once for eye and frame together.
    #   `eye`, `frame` and `pivot` read apart are reference; stances rolled and steep.
    for i in 0..<COUNT_GENERAL:
      var camera = cameraAround(
        PLACES[i],
        0.5 + 3.0 * float(i),
        Direction(x: 1.0, y: 0.3 * float(i) - 1.5, z: 0.4 * float(i) - 2.2),
      )
      camera.roll(0.3 * float(i) - 1.0)
      let (eye, frame) = camera.sight
      check eye =~ camera.eye
      check frame.axis_right =~ camera.frame.axis_right
      check frame.axis_up =~ camera.frame.axis_up
      check frame.forward =~ camera.frame.forward
      check eye + camera.distance * frame.forward =~ camera.pivot


  test "a reader handed the camera alone reads its stance once":
    # Eye and frame are each read off stance through its motor, so each read lifts motor again.
    #   Extent and transform read both, and far bound reads eye once more.
    #   `sight` reads both off one lift (PROVENANCE.md, Camera).
    #   Counted rather than timed: count never moves with load.
    #   Moving view origin reads both as `sight` does, sliding motor already lifted.
    var moved = cameraAround(PLACES[1], 7.0, Direction(x: 1.0, y: -0.4, z: 0.6))
    let
      camera = cameraAround(PLACES[0], 7.0, Direction(x: 1.0, y: -0.4, z: 0.6))
      lifts_sight = countLiftsIn:
        discard camera.sight
      lifts_extent = countLiftsIn:
        discard camera.drawExtentFor(900, 50.0)
      lifts_transform = countLiftsIn:
        discard camera.initMatrixViewProjection(16.0 / 9.0)
      lifts_follow = countLiftsIn:
        discard moved.moveOriginView
    check lifts_sight == 1
    check lifts_extent == 1
    check lifts_transform == 1
    check lifts_follow == 1
    check moved.originView =~ PLACES[1] + (7.0 / norm(Direction(x: 1.0, y: -0.4, z: 0.6))) *
        Direction(x: 1.0, y: -0.4, z: 0.6)


  test "the readers of a frame handed its eye and frame read the stance no more":
    # Each front-end reads `sight` once for each frame and hands eye and frame on.
    #   So extent, frustum, transform, far bound and view origin lift nothing more.
    #   Page's driven check counts its whole frame build.
    #   Desktop's frame is held by this and by reading.
    let
      camera = cameraAround(PLACES[2], 11.0, Direction(x: -0.3, y: 1.0, z: 0.5))
      (eye, frame) = camera.sight
      lifts = countLiftsIn:
        let scale = camera.drawExtentFor(eye, frame, 900, 50.0)
        discard camera.viewBoundsFor(eye, frame, 16.0 / 9.0, scale.scale.heightPixels, 50.0)
        discard camera.initMatrixViewProjection(eye, frame, 16.0 / 9.0)
        discard camera.distanceFar(eye, 50.0)
        discard camera.originView
    check lifts == 0


  test "the camera's depths and held points agree with their classical forms":
    # Camera reads depth over plane through eye and projects onto finger's ray in algebra.
    #   Dot products and Pythagoras are reference it is held to, here and nowhere else.
    for i in 0..<COUNT_GENERAL:
      let
        eye = PLACES[i]
        pivot = PLACES[(i+3) mod SAMPLES]
        toward = PLACES[(i+5) mod SAMPLES]
        forward = normalize(Direction(x: toward.x, y: toward.y, z: toward.z)).get
        place = PLACES[(i+7) mod SAMPLES]
      let reference_depth =
          (place.x - eye.x) * forward.x + (place.y - eye.y) * forward.y +
          (place.z - eye.z) * forward.z
      check depthAlong(eye, forward, place) =~ reference_depth
      # Held point: on ray, `back` short of foot of pivot, whichever branch radius takes.
      for radius in [0.5, 3.0, 40.0]:
        let
          heading = Direction(x: forward.x + 0.1, y: forward.y - 0.2, z: forward.z)
          along = normalize(heading).get
          offset = Direction(x: pivot.x - eye.x, y: pivot.y - eye.y, z: pivot.z - eye.z)
          nearest = offset.x * along.x + offset.y * along.y + offset.z * along.z
          miss = sqrt(max(offset.x^2 + offset.y^2 + offset.z^2 - nearest^2, 0.0))
          back =
            if miss <= radius / sqrt(2.0): sqrt(radius * radius - miss * miss)
            else: radius * radius / (2.0 * miss)
        check pointHeld(eye, pivot, heading, radius) =~ eye + (nearest - back) * along


  test "an orbit repeated many times lands where the sum of its steps says":
    # `orbit` composes motion now, so loss accumulates over steps rather than being
    #   rebuilt away. Pivot and distance to it must survive every one, because both axes it
    #   turns about run through pivot.
    #   Axis is camera's own up, which its own turn leaves standing.
    #     So many steps and one turn of their sum are one motion.
    const (steps, turn) = (2000, 0.004)
    let pivot = Position(x: 2.0, y: -1.0, z: 0.5)
    var stepped = cameraAround(pivot, 19.0, Direction(x: 19, y: 6, z: 4))
    for _ in 1..steps: stepped.orbit(turn, 0.0)
    var once = cameraAround(pivot, 19.0, Direction(x: 19, y: 6, z: 4))
    once.orbit(float(steps) * turn, 0.0)
    check stepped.eye =~ once.eye
    check stepped.frame.forward =~ once.frame.forward
    check stepped.frame.axis_up =~ once.frame.axis_up
    check stepped.pivot =~ pivot
    check abs(stepped.distance - 19.0) < 1.0e-9
    # Roll survives orbit now, which four turntable numbers could not carry.
    var rolled = cameraAround(pivot, 19.0, Direction(x: 19, y: 6, z: 4))
    rolled.roll(0.6)
    let axis_up_rolled = rolled.frame.axis_up
    rolled.orbit(0.4, 0.0)
    check dot(rolled.frame.axis_up, UP_WORLD) < dot(axis_up_rolled, UP_WORLD) + TOLERANCE_TEST
    check abs(rolled.frame.axis_right.z) > TOLERANCE_TEST
    check rolled.pivot =~ pivot


  test "an orbit a metre wide far from the world origin keeps its pivot to a micrometre":
    # As found (repository issue 535), two million units out:
    #   Orbit asked 1.0 m held 149.6 m, and its pivot drifted up to 872.86 m over 2,000 steps.
    #   World's doubles step by 17 to 35 m there.
    #     So orbit 150 m wide about far object broke on that step.
    #     And one metre wide could not be named at all.
    #   Stance is held about view origin, moved after each step as each frame moves it.
    #     So every motion composes near eye.
    #   Metre and 150 m, floor orbit had before, at each of `PLACES_FAR`.
    #     Domain is any pivot far from world origin, out to demo's farthest.
    const (steps, turn) = (2000, 0.004)
    for (place, distance) in [
        (PLACES_FAR[0], METRE), (PLACES_FAR[1], METRE), (PLACES_FAR[2], METRE),
        (PLACES_FAR[0], 150.0 * METRE), (PLACES_FAR[1], 150.0 * METRE),
        (PLACES_FAR[2], 150.0 * METRE),
    ]:
      var
        stepped = cameraFarAt(place, distance)
        once = stepped
      let (origin_start, pivot_start, eye_start) = (stepped.originView, stepped.pivot, stepped.eye)
      for _ in 1..steps:
        stepped.orbit(turn, 0.0)
        discard stepped.moveOriginView
      once.orbit(float(steps) * turn, 0.0)
      discard once.moveOriginView
      let
        pivot = stepped.pivot.rebased(stepped.originView, origin_start)
        eye = stepped.eye.rebased(stepped.originView, origin_start)
        eye_once = once.eye.rebased(once.originView, origin_start)
      check norm(pivot - pivot_start) <= 1.0e-6 * distance
      check abs(stepped.distance - distance) <= 1.0e-6 * distance
      check abs(norm(eye - pivot) - distance) <= 1.0e-6 * distance
      check norm(eye - eye_once) <= 1.0e-6 * distance
      # Eye went round, half distance to pivot or more from where it began.
      check norm(eye - eye_start) >= 0.5 * distance


  test "the view origin carries the eye's remainder over exactly, out and back":
    # Ten thousand moves out, each under world's step there, then ten thousand back.
    #   View origin moved after each as frames move it.
    #   World's doubles alone swallow every one.
    #   Eye about view origin keeps each, and comes back to where it began.
    const
      moves = 10_000
      step = 0.3 * METRE
    var camera = cameraFarAt(PLACE_FAR, METRE)
    let
      (origin_start, eye_start, world_start) = (camera.originView, camera.eye, camera.eyeWorld)
      forward = camera.frame.forward
    for _ in 1..moves:
      camera.travel(step, 0.0, 0.0)
      discard camera.moveOriginView
    let gone = camera.eye.rebased(camera.originView, origin_start)
    check norm(gone - (eye_start + (float(moves) * step) * forward)) <= 1.0e-6 * step
    for _ in 1..moves:
      camera.travel(-step, 0.0, 0.0)
      discard camera.moveOriginView
    check norm(camera.eye.rebased(camera.originView, origin_start) - eye_start) <=
        1.0e-6 * step
    # As world reads it, eye stands within world's own step of where it began.
    let world = camera.eyeWorld
    for (now, began) in [(world.x, world_start.x), (world.y, world_start.y),
        (world.z, world_start.z)]:
      check abs(now - began) <= stepWorld(began)


  test "a metre-wide object two million units out fills the frame, with depth to spare":
    # Floor of orbit is 1.5 cm.
    #   So camera comes in until metre-wide object fills frame, as it does with any other.
    #   Near clip and logarithmic depth span that close-up out to far bound millions of units off.
    #     They are monotone across it.
    #     They keep object's near and far sides apart by more than sixteen-bit step.
    const
      (wide, tall) = (1440, 900)
      reach = 6.5e6
      step_sixteen_bit = 2.0 / 65535.0
      radius = 0.5 * METRE
    var camera = cameraFarAt(PLACE_FAR, 19.0)
    let filling = depthFilling(radius, camera.drawExtentFor(tall, reach), wide, tall)
    check filling > DISTANCE_LIMIT_NEAR
    camera.dollyTo(filling)
    check abs(camera.distance - filling) <= 1.0e-9 * filling
    check camera.distanceNear < filling - radius
    let far = camera.distanceFar(reach)
    check camera.depthClip(camera.distanceNear, reach) =~ -1.0
    check camera.depthClip(far, reach) =~ 1.0
    check camera.depthClip(filling + radius, reach) - camera.depthClip(filling - radius, reach) >
        step_sixteen_bit
    var last = -2.0
    for exponent in -14..6:
      let depth = pow(10.0, float(exponent))
      if depth <= camera.distanceNear or depth >= far: continue
      let z = camera.depthClip(depth, reach)
      check z > last and z > -1.0 and z < 1.0
      last = z


  test "the flat motor and the multivector say one motion, and it is unit":
    # `Camera` holds eight floats rather than multivector, so crossing must lose nothing.
    for i in 0..<COUNT_GENERAL:
      let camera = cameraAround(
        PLACES[i], 1.0 + float(i), Direction(x: 1.0, y: 0.2 * float(i) - 1.0, z: 0.1 * float(i))
      )
      let lifted = camera.motor.toMultivector
      check lifted.toMotor == camera.motor
      check normWeight(lifted)[Basis.scalarAnti] =~ 1.0


  test "looking turns sight about the camera's own axes, and leaves the eye standing":
    # Free flight's whole claim: orientation moves and placement does not.
    let
      start = cameraAround(Position(x: 2.0, y: -1.0, z: 0.5), 19.0, Direction(x: 10, y: 3, z: 0))
      (eye_start, axes_start) = (start.eye, start.frame)
    # Yaw at level horizon turns azimuth by exactly what was asked.
    #   It does so, since camera's own up is world up there.
    var turned = start
    turned.look(0.4, 0.0)
    check turned.eye =~ eye_start
    check abs(turned.azimuth - (start.azimuth + 0.4)) < TOLERANCE_TEST
    check abs(turned.elevation) < TOLERANCE_TEST
    check turned.distance =~ start.distance
    # Pitch leaves across axis alone, and raises reading `orbit` would raise.
    var pitched = start
    pitched.look(0.0, 0.35)
    check pitched.eye =~ eye_start
    check pitched.frame.axis_right =~ axes_start.axis_right
    check abs(pitched.elevation - 0.35) < TOLERANCE_TEST
    # Frame stays orthonormal through turn no clamp guards.
    var steep = start
    steep.look(0.0, 1.5)
    let axes_steep = steep.frame
    check abs(dot(axes_steep.axis_right, axes_steep.axis_up)) < TOLERANCE_TEST
    check abs(dot(axes_steep.axis_up, axes_steep.forward)) < TOLERANCE_TEST
    check abs(norm(axes_steep.forward) - 1.0) < TOLERANCE_TEST


  test "a look and an orbit both pass the pole that the panel's own field stops short of":
    # What rotor buys: neither verb has clamp, because neither rebuilds from angles.
    var
      flown = cameraAround(ORIGIN, 19.0, Direction(x: 1, y: 0, z: 0))
      orbited = flown
    for _ in 1..8:
      flown.look(0.0, 0.25)
      orbited.orbit(0.0, 0.25)
    # Eight quarter-radian pitches compose to exactly two radians of turn.
    #   Two radians is past straight down, where old frame's joins collapsed.
    let forward_start = cameraAround(ORIGIN, 19.0, Direction(x: 1, y: 0, z: 0)).frame.forward
    check abs(dot(flown.frame.forward, forward_start) - cos(2.0)) < TOLERANCE_TEST
    check abs(dot(orbited.frame.forward, forward_start) - cos(2.0)) < TOLERANCE_TEST
    check flown.frame.forward.x > 0.0
    check abs(norm(flown.frame.forward) - 1.0) < TOLERANCE_TEST


  test "a look and an orbit turn sight the same way, so one drag reads the same in either":
    # One left drag feeds either verb as selection comes and goes. Signs that disagreed
    #   would reverse gesture moment reader selected something.
    let start = cameraAround(ORIGIN, 19.0, Direction(x: 1, y: 0, z: 0))
    for step in [0.2, -0.2]:
      var
        looked = start
        orbited = start
      looked.look(step, 0.0)
      orbited.orbit(step, 0.0)
      check dot(looked.frame.forward, orbited.frame.forward) > 0.0
      check dot(looked.frame.axis_right, orbited.frame.axis_right) > 0.0
      var
        raised = start
        risen = start
      raised.look(0.0, step)
      risen.orbit(0.0, step)
      check raised.elevation =~ risen.elevation


  test "roll turns about the sight axis alone, and a whole turn returns every axis":
    var camera = cameraAround(
      Position(x: 1.0, y: 2.0, z: -0.5), 7.0, Direction(x: 18, y: 19, z: -8)
    )
    let (eye_start, axes_start) = (camera.eye, camera.frame)
    camera.roll(0.5)
    # Sight and placement stand; only two axes across it move.
    check camera.eye =~ eye_start
    check camera.frame.forward =~ axes_start.forward
    check camera.distance =~ 7.0
    # Positive roll tips up axis toward across axis, which reads as clockwise.
    check dot(camera.frame.axis_up, axes_start.axis_right) > 0.0
    # Whole turn in steps lands back on frame it started from.
    var whole = cameraAround(Position(x: 1.0, y: 2.0, z: -0.5), 7.0, Direction(x: 18, y: 19, z: -8))
    for _ in 1..64: whole.roll(TAU / 64.0)
    check whole.frame.axis_up =~ axes_start.axis_up
    check whole.frame.axis_right =~ axes_start.axis_right


  test "travel moves along the camera's own axes, whatever roll it carries":
    var camera = cameraAround(Position(x: -3.0, y: 4.0, z: 2.0), 11.0, Direction(x: 5, y: 13, z: 6))
    camera.roll(0.9)
    let (eye_start, axes_start) = (camera.eye, camera.frame)
    camera.travel(2.0, -0.5, 0.25)
    # Every axis stands: travel slides and never turns.
    check camera.frame.forward =~ axes_start.forward
    check camera.frame.axis_up =~ axes_start.axis_up
    # Step is exactly sum asked for, read back against rolled frame.
    let step = camera.eye - eye_start
    check abs(dot(step, axes_start.forward) - 2.0) < TOLERANCE_TEST
    check abs(dot(step, axes_start.axis_right) + 0.5) < TOLERANCE_TEST
    check abs(dot(step, axes_start.axis_up) - 0.25) < TOLERANCE_TEST
    # Forward dives where sight dives, unlike `slideGround`, which holds height.
    check abs(step.z) > TOLERANCE_TEST


  test "the speed climbs toward its cap, and never reaches it":
    const cap = 12.0
    check speedTravelling(0.0, cap) =~ 0.0
    var before = 0.0
    for i in 1..40:
      let speed = speedTravelling(0.1 * float(i), cap)
      check speed > before
      check speed < cap
      before = speed
    # One time constant is 63 percent of cap, three are 95 percent.
    check abs(speedTravelling(SECONDS_SPEED_RISE, cap) / cap - 0.6321) < 1.0e-4
    check abs(speedTravelling(3.0 * SECONDS_SPEED_RISE, cap) / cap - 0.9502) < 1.0e-4


  test "distance travelled is the integral, so halves sum to the whole":
    # What keeps 144 Hz reader beside 60 Hz one over one hold.
    const cap = 12.0
    check distanceTravelled(0.0, 0.0, cap) =~ 0.0
    for span in [0.5, 1.0, 4.0]:
      var
        walked = 0.0
        age = 0.0
      # Same span in 120 frames must equal same span in one.
      for _ in 1..120:
        walked += distanceTravelled(age, age + span / 120.0, cap)
        age += span / 120.0
      check abs(walked - distanceTravelled(0.0, span, cap)) < TOLERANCE_TEST
    # Long hold is cap times span, less cap times one time constant of lag.
    check abs(distanceTravelled(0.0, 20.0, cap) - cap * (20.0 - SECONDS_SPEED_RISE)) < 1.0e-6


  test "the far clip reaches the scene's farthest object however close the orbit is":
    var camera = cameraAround(Position(x: 0, y: 0, z: 0), 10.0, Direction(x: 1, y: 0, z: 0))
    check abs(camera.distanceFar(0.0) - 10.0 * FACTOR_CLIP_FAR) < 1.0e-9
    let eye = camera.eye
    check camera.distanceFar(3000.0) >= norm(eye - Position(x: 0, y: 0, z: 0)) + 3000.0
    # Near stays scaled whatever far reaches: depth is logarithmic, so ratio costs nothing.
    check camera.distanceNear =~ camera.distance * FACTOR_CLIP_NEAR
    var close = cameraAround(Position(x: 0, y: 0, z: 0), 0.05, Direction(x: 1, y: 0, z: 0))
    check close.distanceNear =~ close.distance * FACTOR_CLIP_NEAR
    check close.distanceFar(3000.0) / close.distanceNear > 1.0e6
    # Reach is measured from what scene holds, point's own radius included.
    var scene = initScene()
    scene.addObject(Position(x: 300, y: 0, z: 0).toMultivector, "p", Ink.Rose, radius = 2.5)
    check abs(reachFar(scene) - 302.5) < 1.0e-6


  test "the frustum takes its scale from the nearest object in view, not the distance to the pivot":
    # Distance to pivot alone kept scale of stance reader set off from.
    #   Near clip is one four-hundredth of it.
    #   So camera flying from opening stance at planet met that plane long before planet.
    var camera = cameraAround(ORIGIN, 19.0, Direction(x: 12, y: 5, z: 4))
    check camera.scaleLocal =~ 19.0
    check camera.distanceNear =~ 19.0 * FACTOR_CLIP_NEAR
    # Stamped reach takes over, and near clip follows it down by four decades.
    camera.reach_near = 0.002
    check camera.scaleLocal =~ 0.002
    check camera.distanceNear =~ 0.002 * FACTOR_CLIP_NEAR
    # Far clip still reaches whole scene, since scene's own reach is its other term.
    check camera.distanceFar(6.5e6) >= norm(camera.eye - ORIGIN) + 6.5e6
    # Depth stays logarithmic across that range, and both ends still land where they must.
    check camera.depthClip(camera.distanceNear, 6.5e6) =~ -1.0
    check camera.depthClip(camera.distanceFar(6.5e6), 6.5e6) =~ 1.0
    # Zero hands scale back, so empty scene is unchanged.
    camera.reach_near = 0.0
    check camera.scaleLocal =~ 19.0
    # Floored, since every reader scales by it.
    var floored = cameraAround(ORIGIN, DISTANCE_LIMIT_NEAR, Direction(x: 1, y: 0, z: 0))
    check floored.scaleLocal > 0.0


  test "a point beside the view sets no scale, and one whose disc the view holds does":
    # Fault: any point ahead of plane of eye set reach, by depth that runs to nothing beside eye
    #   (repository issue 1779). Point 57 units aside took grid, axes and scale bar with it.
    let
      camera = cameraAround(Position(x: 1, y: 2, z: 3), 10.0, Direction(x: 12, y: 5, z: 4))
      (eye, frame) = camera.sight
      sides = camera.viewSidesFor(eye, frame, ASPECT_REACH, 900)
    proc reachWith(place: Position; radius = RADIUS_OBJECT_DEFAULT): float =
      ## Read nearest reach of point 30 units ahead, and one at `place` about view origin.
      var scene = initScene()
      for each in [eye + 30.0 * frame.forward, place]:
        let handle = scene.addObject(
          each.toWorld(camera.originView).toMultivector, "point", Ink.Rose
        )
        PLACEMENTS[handle] = placeObject(scene.geometryAt(handle), scene.anchorOverrideAt(handle))
      scene.setRadius(1, radius)
      reachNear(PLACEMENTS, scene, sides)
    for (side, bound) in [
      (frame.axis_right, sides.bound_width), (-frame.axis_right, sides.bound_width),
      (frame.axis_up, sides.bound_height), (-frame.axis_up, sides.bound_height),
    ]:
      for depth in [1.0e-9, 0.01, 1.0, 20.0]:
        # Far aside of eye, and just outside side at that depth, by more than its own disc.
        check reachWith(eye + depth * frame.forward + 57.0 * side) =~ 30.0
        check reachWith(
          eye + depth * frame.forward + (depth * bound + 1.01 * RADIUS_OBJECT_DEFAULT) * side
        ) =~ 30.0
      # Just inside side, point sets reach by its depth, and so does one whose disc reaches in.
      check reachWith(eye + 5.0 * frame.forward + (0.99 * 5.0 * bound) * side) =~ 5.0
      check reachWith(eye + 5.0 * frame.forward + (5.0 * bound + 1.0) * side, 1.01) =~ 5.0


  proc checkTurned(scene: Scene; start: Camera) =
    ## Turn view once about eye, and hold scale of each step to nearest object.
    ##   Depth of what view holds is over its distance times cosine of view's corner.
    ##     So scale never falls under least distance of any object, by more than that cosine.
    const steps = 360
    var camera = start
    PLACEMENTS.placeEvery(scene)
    let corner = block:
      let sides = camera.viewSidesFor(camera.eye, camera.frame, ASPECT_REACH, 900)
      1.0 / sqrt(1.0 + sides.bound_width^2 + sides.bound_height^2)
    var nearest = camera.distance
    for handle in 0..<scene.bound:
      if not scene.isAlive(handle) or not scene.isVisible(handle): continue
      template place: untyped = PLACEMENTS[handle]
        ## Read placement of `handle` in place.
      var off = place.at - camera.eyeWorld
      case place.kind
      of Case.PointAt: nearest = min(nearest, norm(off) - 2.0 * scene.radiusAt(handle))
      of Case.PlaneOn: nearest = min(nearest, norm(off))
      of Case.LineThrough:
        let slide = dot(off, place.toward) / dot(place.toward, place.toward)
        off = off + (-slide) * place.toward
        if norm(off) >= DISTANCE_LIMIT_NEAR: nearest = min(nearest, norm(off))
      else: discard
    check nearest > 0.0
    for step in 0..<steps:
      camera.look(TAU / float(steps), 0.0)
      let (eye, frame) = camera.sight
      camera.reach_near =
        reachNear(PLACEMENTS, scene, camera.viewSidesFor(eye, frame, ASPECT_REACH, 900))
      check camera.scaleLocal >= corner * nearest * (1.0 - 1.0e-9)


  test "a turn of the view never runs the scale down, whatever passes beside the eye":
    # Fault: depth of point beside eye set scale, and it runs to nothing as view turns past.
    var opening = initScene()
    opening.addSeeds
    checkTurned(opening, initCameraDefault(1440, 900))


  test "a turn of the view keeps the scale among the planets of the demo":
    if OBJECTS_MAX < countObjects(ScaleOrrery.Nearest):
      skip()
    else:
      const span_eyes = 20.0  # Stand among planets of demo, and no nearer one than its radius.
      var (demo, camera) = (initScene(), initCameraDefault(1440, 900))
      showOrrery(demo, camera, 1440, 900, ScaleOrrery.Nearest)
      checkTurned(demo, camera)
      var generator = initRand(1779)
      for sample in 0..<SAMPLES:
        let eye = Position(
          x: generator.rand(-span_eyes..span_eyes),
          y: generator.rand(-span_eyes..span_eyes),
          z: generator.rand(0.5..span_eyes),
        )
        checkTurned(demo, camera.placed(stanceFacing(eye, POSITION_ORRERY)))


  test "a plane keeps its reach while the view holds its disc, its middle beside or behind":
    # Fault: plane whose middle passed behind eye set no reach, and next object put near clip
    #     past part of disc that stands in view.
    var scene = initScene()
    let handle_plane = scene.addObject(
      planeThrough(ORIGIN.toMultivector, UP_WORLD.toMultivector), "plane", Ink.Jade
    )
    scene.addObject(Position(x: 4000.0, y: 0.0, z: 0.0).toMultivector, "far", Ink.Rose)
    PLACEMENTS.placeEvery(scene)
    check norm(PLACEMENTS[handle_plane].at - ORIGIN) =~ 0.0
    var
      generator = initRand(17790)
      seen = 0
    for sample in 0..<(16 * SAMPLES):
      # Stand over disc and look any way, down more than up.
      let
        eye = Position(
          x: generator.rand(-7.0..7.0), y: generator.rand(-7.0..7.0), z: generator.rand(0.2..6.0)
        )
        toward = Direction(
          x: generator.rand(-1.0..1.0), y: generator.rand(-1.0..1.0), z: generator.rand(-1.0..0.3)
        )
      var camera = cameraAround(ORIGIN, 1.0, Direction(x: 1, y: 0, z: 0))
      camera = camera.placed(stanceFacing(eye, eye + toward))
      let
        (at, frame) = camera.sight
        sides = camera.viewSidesFor(at, frame, ASPECT_REACH, 900)
      camera.reach_near = reachNear(PLACEMENTS, scene, sides)
      # Read disc over grid of its rings, and hold each place that view shows to near clip.
      var is_seen = false
      for ring in 1..8:
        for turn in 0..<24:
          let
            angle = TAU * float(turn) / 24.0
            place = Position(x: float(ring) * cos(angle), y: float(ring) * sin(angle), z: 0.0)
            off = place - camera.eyeWorld
            depth = dot(off, frame.forward)
          if depth <= 0.0 or not sides.isWithinSides(off.x, off.y, off.z, depth, 0.0): continue
          is_seen = true
          check depth > camera.distanceNear
      if is_seen:
        inc seen
        check camera.reach_near =~ norm(camera.eyeWorld - ORIGIN)
    check seen > 8 * SAMPLES


  test "the nearest reach of a point is read ahead of the eye, and never behind it":
    var scene = initScene()
    # Camera at origin looking along -x; one object ahead, one behind, one further ahead.
    let camera = cameraAround(ORIGIN, 1.0, Direction(x: 1, y: 0, z: 0))
    check camera.frame.forward =~ Direction(x: -1.0, y: 0.0, z: 0.0)
    scene.addObject(Position(x: -4.0, y: 0.0, z: 0.0).toMultivector, "ahead", Ink.Rose)
    scene.addObject(Position(x: 9.0, y: 0.0, z: 0.0).toMultivector, "behind", Ink.Jade)
    scene.addObject(Position(x: -30.0, y: 0.0, z: 0.0).toMultivector, "far", Ink.Cobalt)
    for handle in 0..<scene.bound:
      if scene.isAlive(handle):
        PLACEMENTS[handle] = placeObject(scene.geometryAt(handle), scene.anchorOverrideAt(handle))
    template placed: untyped = PLACEMENTS
      ## Read frame's placements in place.
    let sides = camera.viewSidesFor(camera.eye, camera.frame, ASPECT_REACH, 900)
    # Nearest ahead answers, and one behind is passed over however near it stands.
    #   Eye stands one unit out at +x, so depths are five and thirty one.
    check reachNear(placed, scene, sides) =~ 5.0
    # Hidden objects are not drawn, so they set no scale.
    scene.setVisible(0, false)
    check reachNear(placed, scene, sides) =~ 31.0
    # Nothing ahead at all reads zero, which hands scale back to distance to pivot.
    scene.setVisible(2, false)
    check reachNear(placed, scene, sides) =~ 0.0


  test "a line reaches as near as it passes the eye, and one through it or square behind none":
    # Fault: line reached where it passes nearest pivot (repository issue 929).
    #   Near clip that this set cut away its part nearer eye.
    #   No point of line stands nearer eye than line's own distance.
    #   So clip at four-hundredth of that distance cuts none of it.
    # Camera at origin looking along -x, as above: eye stands one unit out at +x.
    let camera = cameraAround(ORIGIN, 1.0, Direction(x: 1, y: 0, z: 0))
    proc reachLines(lines: openArray[(Position, Direction)]): float =
      ## Read nearest reach ahead of scene holding these lines, each through place along way.
      var scene = initScene()
      for (place, way) in lines:
        discard scene.addObject(
          place.toMultivector ∧ (place + way).toMultivector, "line", Ink.Rose
        )
      for handle in 0..<scene.bound:
        PLACEMENTS[handle] = placeObject(scene.geometryAt(handle), scene.anchorOverrideAt(handle))
      let sides = camera.viewSidesFor(camera.eye, camera.frame, ASPECT_REACH, 900)
      reachNear(PLACEMENTS, scene, sides)
    let
      beside = (Position(x: 1.0, y: 0.0, z: 0.25), Direction(x: -1.0, y: 0.5, z: 0.0))
      through = (Position(x: 1.0, y: 0.0, z: 0.0), Direction(x: -1.0, y: 1.0, z: 0.0))
      behind = (Position(x: 3.0, y: 0.0, z: 0.0), Direction(x: 0.0, y: 1.0, z: 0.0))
      slanted = (Position(x: 3.0, y: 0.0, z: 0.0), Direction(x: -1.0, y: 1.0, z: 0.0))
      limit_under = (
        Position(x: 1.0, y: 0.0, z: 0.5 * DISTANCE_LIMIT_NEAR), Direction(x: -1.0, y: 0.5, z: 0.0)
      )
      limit_over = (
        Position(x: 1.0, y: 0.0, z: 2.0 * DISTANCE_LIMIT_NEAR), Direction(x: -1.0, y: 0.5, z: 0.0)
      )
    # Line 0.25 above eye reaches 0.25, not 0.8, depth where it passes nearest pivot.
    check reachLines([beside]) =~ 0.25
    # Line through eye shows as one point, and line square to sight behind eye shows nothing.
    check reachLines([through]) =~ 0.0
    check reachLines([behind]) =~ 0.0
    check reachLines([through, behind, beside]) =~ 0.25
    # Slanted line nearest eye behind it still runs ahead, so it reaches its distance.
    check reachLines([slanted]) =~ sqrt(2.0)
    # Nearer than least orbit reads as through eye; just past it, line reaches its distance.
    check reachLines([limit_under]) == 0.0
    check abs(reachLines([limit_over]) - 2.0 * DISTANCE_LIMIT_NEAR) <= 1.0e-3 * DISTANCE_LIMIT_NEAR


  test "a moved camera carries the view origin to its eye, and a still one keeps every read":
    # Front-ends move origin once for each frame.
    #   Eye stands where it stood, now about origin at it.
    #   Frame whose camera stood still slides by zero step, and keeps every read bit for bit.
    #     So every record stays about same origin, and still frame asks library what moving does.

    func isSameBits(a, b: Position | Direction): bool =
      ## Compare two triples exactly: slide by zero step adds zero to each term alone.
      a.x == b.x and a.y == b.y and a.z == b.z

    var camera = cameraAround(ORIGIN, 19.0, Direction(x: 1, y: 0, z: 0))
    for step in [0.5, 1.0e5, 3.0e-7, 2.5e6]:
      camera.travel(step, 0.3 * step, -0.2 * step)
      let
        eye_world = camera.eyeWorld
        (eye_moved, frame_moved) = camera.moveOriginView
      check camera.eyeWorld =~ eye_world
      check camera.originView =~ eye_world
      check norm(camera.eye - ORIGIN) <= 1.0e-15 * norm(eye_world - ORIGIN)
      let
        (origin, motor) = (camera.originView, camera.motor)
        (eye_still, frame_still) = camera.moveOriginView
      check isSameBits(camera.originView, origin)
      check camera.motor == motor
      check isSameBits(eye_still, eye_moved)
      check isSameBits(frame_still.axis_right, frame_moved.axis_right)
      check isSameBits(frame_still.axis_up, frame_moved.axis_up)
      check isSameBits(frame_still.forward, frame_moved.forward)


  test "a point is culled only where the frustum, sprite margin included, does not reach":
    # Bounds are camera's own frame; what is checked is test against them.
    let
      camera = cameraAround(Position(x: 1, y: 2, z: 3), 10.0, Direction(x: 12, y: 5, z: 4))
      bounds = camera.viewBoundsFor(camera.eye, camera.frame, 16.0 / 9.0, 900, 0.0)
    const radius = RADIUS_OBJECT_DEFAULT
    check isPointInView(placeObject(camera.pivot.toMultivector), radius, bounds)
    check not isPointInView(
      placeObject(toMultivector(bounds.sides.eye - 1.0 * bounds.sides.forward)), radius, bounds
    )
    # Sideways at pivot's depth: just inside half-width stays, just outside goes.
    let
      reach_across = camera.distance * bounds.sides.bound_width
      reach_above = camera.distance * bounds.sides.bound_height
    check isPointInView(
      placeObject(toMultivector(camera.pivot + (0.9 * reach_across) * bounds.sides.right)),
      radius,
      bounds,
    )
    check not isPointInView(
      placeObject(toMultivector(camera.pivot + (1.1 * reach_across) * bounds.sides.right)),
      radius,
      bounds,
    )
    check isPointInView(
      placeObject(toMultivector(camera.pivot + (0.9 * reach_above) * bounds.sides.up)),
      radius,
      bounds,
    )
    check not isPointInView(
      placeObject(toMultivector(camera.pivot + (1.1 * reach_above) * bounds.sides.up)),
      radius,
      bounds,
    )
    # Point's own radius widens margin.
    #   Same centre just past edge stays once its disc reaches back in.
    #     Disc reaches exactly as far as radius says.
    let just_out = placeObject(
      toMultivector(camera.pivot + (1.1 * reach_across) * bounds.sides.right)
    )
    check isPointInView(just_out, 0.2 * reach_across, bounds)
    check not isPointInView(just_out, 0.05 * reach_across, bounds)
    # Horizon point is tested by direction alone; every other kind passes untested.
    check isPointInView(
      Placement(kind: Case.PointToward, toward: bounds.sides.forward), radius, bounds
    )
    check not isPointInView(
      Placement(kind: Case.PointToward, toward: -bounds.sides.forward), radius, bounds
    )
    check isPointInView(Placement(kind: Case.LineThrough), radius, bounds)


  test "the angles read off the sight name the eye's own place about the pivot":
    # `camera.eye` places point as multivector sum; spherical closed form of readings
    #   lives HERE. Readings are parametrization -- what is checked is placement.
    var seed = 27.0
    proc pseudo(): float =
      ## Step seeded scatter, and report its next value, between -20.5 and 20.5.
      seed = (seed * 97.31 + 33.77) mod 41.0
      seed - 20.5
    const count_trials = 100
      #  Count seeded stances: pivots, distances and directions across sphere, off poles.
    for trial in 0..<count_trials:
      let
        pivot = Position(x: pseudo(), y: pseudo(), z: pseudo())
        distance = 1.0 + abs(pseudo())
        out_to = Direction(x: pseudo(), y: pseudo(), z: pseudo() / 3.0)
        camera = cameraAround(pivot, distance, out_to)
        radius = distance * cos(camera.elevation)
        classical = pivot + Direction(
          x: radius * cos(camera.azimuth),
          y: radius * sin(camera.azimuth),
          z: distance * sin(camera.elevation),
        )
      check camera.eye =~ classical


  test "frame is orthonormal and perpendicular to sight axis":
    for i in 0..<SAMPLES:
      let
        camera = cameraAround(PLACES[i], 2.0 + rand(20.0), randomOutTo())
        axes = camera.frame
      check norm(axes.axis_right) =~ 1.0
      check norm(axes.axis_up) =~ 1.0
      check norm(axes.forward) =~ 1.0
      check dot(axes.axis_right, axes.axis_up) =~ 0
      check dot(axes.axis_right, axes.forward) =~ 0
      check dot(axes.axis_up, axes.forward) =~ 0
      check dot(axes.axis_up, UP_WORLD) > 0


  test "eye stands at orbit distance from pivot, and looks back at it":
    for i in 0..<SAMPLES:
      let camera = cameraAround(PLACES[i], 7.0, randomOutTo())
      check norm(camera.eye - camera.pivot) =~ camera.distance
      let heading = normalize(camera.pivot - camera.eye)
      check heading.isSome
      check dot(heading.get, camera.frame.forward) =~ 1.0


  test "view transform carries eye to origin and pivot down its own negative z":
    let
      camera = cameraAround(Position(x: 1, y: -2, z: 0.5), 9.0, Direction(x: 12, y: 10, z: 5))
      view = initMatrixView(camera.eye, camera.frame)
      (at_eye, at_pivot) = (
        transform(view, camera.eye, 1.0), transform(view, camera.pivot, 1.0)
      )
    check isNear(at_eye[0], 0) and isNear(at_eye[1], 0) and isNear(at_eye[2], 0)
    check isNear(at_pivot[0], 0) and isNear(at_pivot[1], 0)
    check isNear(at_pivot[2], -camera.distance)


  test "projection carries near plane to -1 and every depth beyond it under far plane":
    const near = 0.25
    let
      projection = initMatrixProjection(45.0, 1.6, near)
      at_near = transform(projection, Position(x: 0, y: 0, z: -near), 1.0)
    check isNear(at_near[3], near) and isNear(at_near[2] / at_near[3], -1.0)
    # No far plane: depth climbs toward `1 - SLACK_CLIP_FAR` and never reaches it.
    var below = -1.0
    for depth in [1.0, 60.0, 1.0e3, 1.0e6, 1.0e9, 1.0e12]:
      let
        clipped = transform(projection, Position(x: 0, y: 0, z: -depth), 1.0)
        mapped = clipped[2] / clipped[3]
      check mapped > below and mapped < 1.0 - 0.5 * SLACK_CLIP_FAR
      below = mapped


  test "nothing far clips: the farthest star and the sky dome keep a float32 margin":
    # Bug this guards: far plane stood at star field's reach.
    #   There `(far + near)/(far - near)` put farthest stars within two `float32` ulps of far plane.
    #     It put dome, at 0.9 of far, there too.
    #   Android GPU's rounding clipped them.
    #     Points flickered as camera moved, and dome was drawn in patches.
    #   Read as GPU reads: flattened `float32` matrix, row dotted in `float32`.
    #     Read at demo's reach and four orbit distances down to one unit.
    when not defined(js):
      const reach = 268557.0
      for distance in [122.0, 36.6, 5.0, 1.0]:
        var camera = cameraAround(
          Position(x: 0, y: 0, z: 0), distance, Direction(x: 12, y: 5, z: 4)
        )
        let
          flat = camera.initMatrixViewProjection(1.6).flattened
          eye = camera.eye
          forward = camera.frame.forward
        for (depth, name) in [(reach, "star"), (0.9 * camera.distanceFar(reach), "dome")]:
          let at = eye + depth * forward
          var (z, w) = (0.0'f32, 0.0'f32)
          for (column, coordinate) in [(0, at.x), (1, at.y), (2, at.z)]:
            z += flat[column*4+2] * float32(coordinate)
            w += flat[column*4+3] * float32(coordinate)
          z += flat[14]
          w += flat[15]
          check w > 0.0'f32
          check w - z > float32(0.5 * SLACK_CLIP_FAR) * w


  test "whole transform carries pivot to centre of view":
    for i in 0..<SAMPLES:
      let
        camera = cameraAround(PLACES[i], 11.0, randomOutTo())
        clipped = transform(camera.initMatrixViewProjection(1.6), camera.pivot, 1.0)
      check clipped[3] > 0
      check isNear(clipped[0] / clipped[3], 0)
      check isNear(clipped[1] / clipped[3], 0)


  test "a transform about the view origin agrees with the world one, and keeps a far close-up":
    # Records are stored about view origin (`tessellate`).
    #   GPU takes transform built about same point.
    #   So position about origin lands where world transform puts world position.
    #   Storing relative to view origin is invisible on screen.
    for i in 0..<SAMPLES:
      var moved = cameraAround(PLACES[i], 3.0, randomOutTo())
      let camera = moved
      discard moved.moveOriginView
      let
        place = camera.pivot +
            Direction(x: rand(-1.0..1.0), y: rand(-1.0..1.0), z: rand(-1.0..1.0))
        about_world = transform(camera.initMatrixViewProjection(1.6), place, 1.0)
        about_view = transform(
          moved.initMatrixViewProjection(1.6), place.toView(moved.originView), 1.0
        )
      for k in 0..3:
        check abs(about_world[k] - about_view[k]) <= 1.0e-9 * max(1.0, abs(about_world[k]))
    # Far out is where it matters:
    #   Pivot million units off and moon thousandth of unit from it, as demo's moons are.
    #   Float32 of world position steps by sixteenth there, so moon's whole offset is lost.
    #   `float32` about view origin carries what close-up needs.
    var moved = cameraAround(
      Position(x: 1.0e6, y: -2.0e6, z: 3.0e5), 0.004, Direction(x: 16, y: 5, z: 7)
    )
    let far = moved
    discard moved.moveOriginView
    let
      moon = far.pivot + Direction(x: 0.001, y: 0.0, z: 0.0)
      stored_world = Position(
        x: float(float32(moon.x)),
        y: float(float32(moon.y)),
        z: float(float32(moon.z)),
      )
      about = moon.toView(moved.originView)
      stored_view = Position(x: float(float32(about.x)), y: float(float32(about.y)),
          z: float(float32(about.z)))
    # C backend alone: JS backend keeps `float32` as double, and page's typed arrays round
    #   outside suite's reach.
    when not defined(js):
      check norm(stored_world - moon) > 0.5e-3
      check norm(stored_view.toWorld(moved.originView) - moon) < 1.0e-9
    let
      seen_world = transform(far.initMatrixViewProjection(1.6), moon, 1.0)
      seen_view = transform(moved.initMatrixViewProjection(1.6), stored_view, 1.0)
    for k in 0..1:
      check abs(seen_world[k] / seen_world[3] - seen_view[k] / seen_view[3]) < 1.0e-6


  test "the clip planes follow the orbit distance, rather than where they were built":
    # Bug this guards: pair was stored at construction and kept its value through every dolly.
    #   So far plane sat at fixed 400 while orbit could reach 500.
    #   Dollying past it clipped whole scene away.
    #   Well before that, line's own far end came back inside frame and read as stopping in mid-air.
    #   Deriving both is also what let orbit ceiling go, so this is load-bearing twice over.
    var camera = initCameraDefault(WIDTH_OPENED, HEIGHT_OPENED)
    let (near_opened, far_opened) = (camera.distanceNear, camera.distanceFar(0.0))
    camera.dolly(4.0)
    check camera.distanceNear =~ 4.0 * near_opened
    check camera.distanceFar(0.0) =~ 4.0 * far_opened
    # Scale together, so frustum keeps its shape and depth buffer its precision.
    #   Precision is function of far-to-near ratio, however far camera stands.
    check camera.distanceFar(0.0) / camera.distanceNear =~ far_opened / near_opened


  test "depth is logarithmic, so a moon before its planet and the sky behind a star stay apart":
    # Linear depth spent nearly all of buffer inside first few orbit distances.
    #   With far at star field's reach, whole field and sky fell into its last steps.
    #   On device with coarse depth every star past few hundred thousand units failed test.
    #     It vanished from beside far star.
    #   Pinned against sixteen-bit step, coarsest buffer WebGL may hand out.
    #     Pinned at demo's own camera and at moon's.
    const
      step_sixteen_bit = 2.0 / 65535.0
      reach = 6.5e6
    var camera = cameraAround(ORIGIN, 122.0, Direction(x: 2, y: 3, z: 5))
    let far = camera.distanceFar(reach)
    check camera.depthClip(camera.distanceNear, reach) =~ -1.0
    check camera.depthClip(far, reach) =~ 1.0
    # Star at million units stands clear of sky dome at nine tenths of far.
    #   It stands clear too of star at fifth of its distance.
    check camera.depthClip(0.9 * far, reach) - camera.depthClip(1.0e6, reach) > step_sixteen_bit
    check camera.depthClip(1.0e6, reach) - camera.depthClip(2.0e5, reach) > step_sixteen_bit
    # Io before Jupiter, from where occlusion check stands: three spans out, moon one in.
    var near = cameraAround(ORIGIN, 0.0085, Direction(x: 7, y: 11, z: 4))
    check near.depthClip(0.0085, reach) - near.depthClip(0.0085 - 0.0028, reach) > step_sixteen_bit
    # Monotone across every decade scene spans, and clipping planes still clip.
    var last = -2.0
    for exponent in -8..6:
      let depth = pow(10.0, float(exponent))
      if depth <= camera.distanceNear or depth >= far: continue
      let z = camera.depthClip(depth, reach)
      check z > last and z > -1.0 and z < 1.0
      last = z
    check camera.depthClip(0.5 * camera.distanceNear, reach) < -1.0
    check camera.depthClip(2.0 * far, reach) > 1.0
    check camera.depthLogScale(reach) =~ 2.0 / log2(far / camera.distanceNear)


  test "a field of view is held inside 10 to 120 degrees, typed or dragged":
    # Both front-ends' fields write it through `fieldOfViewHeld` (repository issue 632).
    check fieldOfViewHeld(200.0) =~ DEGREES_FIELD_OF_VIEW_MOST
    check fieldOfViewHeld(1.0) =~ DEGREES_FIELD_OF_VIEW_LEAST
    check fieldOfViewHeld(-30.0) =~ DEGREES_FIELD_OF_VIEW_LEAST
    for degrees in [10.0, 45.0, 90.0, 120.0]:
      check fieldOfViewHeld(degrees) =~ degrees


  test "an orbit distance has a floor and no ceiling":
    # Floor is geometry: at zero eye coincides with its pivot.
    #   There every direction derived from line joining them collapses.
    #   Ceiling was round number.
    #     Reader who dollied out to look at something kilometre across simply stopped.
    check distanceHeld(0.0) =~ DISTANCE_LIMIT_NEAR
    check distanceHeld(-5.0) =~ DISTANCE_LIMIT_NEAR
    for distance in [1.0, 500.0, 5_000.0, 1.0e6]:
      check distanceHeld(distance) =~ distance
      check cameraAround(ORIGIN, distance, Direction(x: 12, y: 10, z: 5)).distance =~ distance

    # Holding dolly out walks straight past where limit used to sit.
    var camera = initCameraDefault(WIDTH_OPENED, HEIGHT_OPENED)
    for _ in 1..6: camera.dolly(FACTOR_DOLLY_SECOND)
    check camera.distance > 5_000.0


  test "the opening shows every seed object whole, on a phone as on a desktop":
    # Bug this guards: opening stood 19 units out on every screen.
    #   Upright phone cut ground's disc off both sides, point `a` with it.
    #   Six frames, upright phones through wide desktop; rim sampled as picking samples it.
    var scene = initScene()
    addSeeds(scene)
    for (width, height) in [
      (393, 852), (360, 780), (768, 1024), (1200, 800), (1920, 1080), (852, 393)
    ]:
      let
        camera = initCameraDefault(width, height)
        view_projection = initMatrixViewProjection(camera, float(width) / float(height))
      # Frame wider than tall keeps 19 units it opened at; narrower one stands eye out.
      if width > height: check camera.distance =~ 19.0
      else: check camera.distance > 19.0
      proc isInFrame(at: Position): bool =
        ## Report whether `at` projects in front of eye and inside frame.
        let seen = projectToScreen(view_projection, width, height, at)
        seen.isInFront and seen.x in 0.0..float(width) and seen.y in 0.0..float(height)
      for handle, one in scene.pairs:
        let placed = placeObject(one.geometry, one.anchorOverride)
        case placed.kind
        of Case.PointAt:
          check isInFrame(placed.at)
        of Case.PlaneOn:
          let
            centre = placed.at.toMultivector
            arm_first = wedge(EXTENT_PLANE_F, placed.axes.axis_first.toMultivector)
            arm_second = wedge(EXTENT_PLANE_F, placed.axes.axis_second.toMultivector)
          for i in 0..<SEGMENTS_CIRCLE_HORIZON:
            let turn = (2.0 * PI * float(i)) / float(SEGMENTS_CIRCLE_HORIZON)
            check isInFrame(pointFrom(add(centre,
              add(wedge(cos(turn), arm_first), wedge(sin(turn), arm_second)))))
        else: discard


  test "the camera still derives a frame and a transform a thousand kilometres out":
    # Nothing downstream of distance has ceiling of its own: both clip planes are fractions of it.
    #   So frustum keeps its shape however far eye stands.
    let camera = cameraAround(ORIGIN, 1.0e6, Direction(x: 12, y: 15, z: 8))
    check camera.distance =~ 1.0e6
    let axes = camera.frame
    check isNear(norm(axes.axis_right), 1.0)
    check isNear(norm(axes.axis_up), 1.0)
    check isNear(norm(axes.forward), 1.0)
    check camera.distanceNear > 0.0
    check camera.distanceFar(0.0) > camera.distanceNear
    let clipped = transform(camera.initMatrixViewProjection(1.6), camera.pivot, 1.0)
    check clipped[3] > 0
    check isNear(clipped[0] / clipped[3], 0)
    check isNear(clipped[1] / clipped[3], 0)


  test "a travel aimed at the cursor keeps what is under it under it":
    # Map reading of free flight's wheel: reader points at something and arrives there.
    #   Reader does not zoom at middle of frame and pan afterwards.
    #   Checked where it has to hold -- in pixels, against transform frame is actually drawn with.
    const (width_zoom, height_zoom) = (1440, 900)
    for cursor in [
      ScreenPosition(x: 200.0, y: 700.0), ScreenPosition(x: 1300.0, y: 120.0),
      ScreenPosition(x: 720.0, y: 450.0),
    ]:
      for factor in [0.5, 2.0]:
        var camera = initCameraDefault(WIDTH_OPENED, HEIGHT_OPENED)
        let
          anchor = pointOnRay(camera, width_zoom, height_zoom, cursor)
          reach = norm(camera.eye - anchor)
          before = projectToScreen(
            camera.initMatrixViewProjection(float(width_zoom) / float(height_zoom)),
            width_zoom,
            height_zoom,
            anchor,
          )
        camera.travelToward(factor, anchor, 0.0)
        let after = projectToScreen(
          camera.initMatrixViewProjection(float(width_zoom) / float(height_zoom)),
          width_zoom,
          height_zoom,
          anchor,
        )
        check after.isInFront
        check abs(after.x - before.x) <= 0.5  # Half pixel: what reader could not see.
        check abs(after.y - before.y) <= 0.5
        check norm(camera.eye - anchor) =~ reach * factor
        # Angles are what keep anchor on its own ray; travel must not turn.
        check camera.azimuth =~ initCameraDefault(WIDTH_OPENED, HEIGHT_OPENED).azimuth
        check camera.elevation =~ initCameraDefault(WIDTH_OPENED, HEIGHT_OPENED).elevation


  test "travelling in and back out returns the camera exactly where it stood":
    # Wheel notch each way has to be round trip.
    #   Else reader who overshoots and corrects ends up somewhere they never chose.
    var camera = initCameraDefault(WIDTH_OPENED, HEIGHT_OPENED)
    let
      opening = camera
      anchor = pointOnRay(camera, 1440, 900, ScreenPosition(x: 300.0, y: 640.0))
    camera.travelToward(0.5, anchor, 0.0)
    check not (camera.eye =~ opening.eye)  # It really did move view, not just in.
    camera.travelToward(2.0, anchor, 0.0)
    check camera.eye =~ opening.eye
    check camera.pivot =~ opening.pivot


  test "a zoom with nothing under the cursor falls back to zooming at the middle":
    # Over sky there is no object, so there is no point to aim at. Answer is plain
    #   dolly, not refusal to zoom.
    var
      interaction = Interaction(is_enabled: true)
      camera = cameraAround(ORIGIN, 12.0, Direction(x: 18, y: 10, z: 1))
      scene = initScene()
    let cursor = ScreenPosition(x: 720.0, y: 60.0)  # High in frame, on empty sky.
    interaction.updateCursor(cursor.x, cursor.y)
    interaction.dollyAtCursor(
      camera,
      scene,
      2.0,
      camera.drawExtentFor(900, 0.0),
      camera.initMatrixViewProjection(1440.0 / 900.0),
      1440,
      900,
      has_selection = true,
    )
    check camera.distance =~ 24.0
    check camera.pivot =~ ORIGIN


  test "one notch scales the distance to the pivot alike on both front-ends, and notches compose":
    # Fault: page zoomed by `exp(0.0012 × travel)`, 1.155 for 120 px, and desktop by 1.12 per notch.
    #   Both front-ends now read `factorWheel`: desktop in SDL's notches, page in its travel
    #   over `PIXELS_NOTCH`. Composition lets page sum frame's notches into one dolly.
    check factorWheel(0.0) =~ 1.0
    check factorWheel(1.0) =~ 1.0 / FACTOR_DOLLY_NOTCH
    check factorWheel(-PIXELS_NOTCH / PIXELS_NOTCH) =~ FACTOR_DOLLY_NOTCH
    for (a, b) in [(0.25, 0.75), (1.0, 2.0), (-3.0, 1.5), (0.1, -0.1)]:
      check factorWheel(a + b) =~ factorWheel(a) * factorWheel(b)


  test "free flight's wheel does nothing on empty sky, and a pinch keeps the distance to the pivot":
    # Fault: wheel carried eye along pointer's ray at camera's own scale (repository issue 535).
    #   That scale was distance to pivot, and wheel scaled it by each notch.
    #   Over empty sky, 200 notches took it to near floor while nearest object stood 0.26 ahead.
    #   Wheel refers to object under pointer, and with none there it has nothing to come in to.
    const (wide, tall) = (1440, 900)
    let cursor = ScreenPosition(x: 260.0, y: 720.0)
    var camera = cameraAround(ORIGIN, 12.0, Direction(x: 11, y: 6, z: 4))
    let stance = camera.stance
    var interaction = Interaction(is_enabled: true)
    interaction.updateCursor(cursor.x, cursor.y)
    for _ in 1..200:
      interaction.dollyAtCursor(
        camera,
        initScene(),
        0.5,
        camera.drawExtentFor(tall, 0.0),
        camera.initMatrixViewProjection(float(wide) / float(tall)),
        wide,
        tall,
        has_selection = false,
      )
    check camera.stance == stance
    # Two fingers there hold places at frame's own scale, and slide carries pivot along:
    #   spread flies eye toward them, and distance to pivot holds however far it flies.
    let facing = camera.frame
    var grip = gripFingers(
      camera,
      initScene(),
      camera.drawExtentFor(tall, 0.0),
      camera.initMatrixViewProjection(float(wide) / float(tall)),
      wide,
      tall,
      [ScreenPosition(x: 1000.0, y: 240.0), ScreenPosition(x: 1200.0, y: 240.0)],
      has_selection = false,
    )
    for step in 1..200:
      let spread = 100.0 * (1.0 + 0.01 * float(step))
      grip.carryGrip(
        camera,
        [
          ScreenPosition(x: 1100.0 - spread, y: 240.0),
          ScreenPosition(x: 1100.0 + spread, y: 240.0),
        ],
        wide,
        tall,
      )
    let (eye, frame) = camera.sight
    check camera.distance =~ 12.0
    check norm(frame.forward + -facing.forward) < 1.0e-9
    # Gap held went from 200 to 600, counted from slop's edge at 212.
    check abs(
      depthAlong(eye, frame.forward, grip.fingers[0].place.toView(camera.originView)) -
      12.0 * 212.0 / 600.0,
    ) < 1.0e-4


  test "with no selection the wheel comes in to an object at any depth, and with one dollies":
    # Point on sight line eight times as far as pivot, which free flight's wheel comes in to.
    #   Selection's wheel dollies about pivot, so orbit stays on what is picked.
    const (wide, tall) = (1440, 900)
    let
      opened = cameraAround(ORIGIN, 10.0, Direction(x: 10, y: 0, z: 3))
      star = Position(x: -7.0 * opened.eye.x, y: 0.0, z: -7.0 * opened.eye.z)
      middle = ScreenPosition(x: float(wide) / 2.0, y: float(tall) / 2.0)
    var scene = initScene()
    scene.addObject(star.toMultivector, "star", Ink.Rose)
    var
      flying = opened
      interaction = Interaction(is_enabled: true)
    interaction.updateCursor(middle.x, middle.y)
    interaction.dollyAtCursor(
      flying,
      scene,
      0.5,
      flying.drawExtentFor(tall, 0.0),
      flying.initMatrixViewProjection(float(wide) / float(tall)),
      wide,
      tall,
      has_selection = false,
    )
    # Halfway to star, along its own line, and pivot at its depth.
    check norm(flying.eye - star) =~ 0.5 * norm(opened.eye - star)
    check flying.distance =~ norm(flying.eye - star)
    # Selection passes star over, and zoom dollies about pivot instead.
    var held = opened
    interaction.dollyAtCursor(
      held,
      scene,
      0.5,
      held.drawExtentFor(tall, 0.0),
      held.initMatrixViewProjection(float(wide) / float(tall)),
      wide,
      tall,
      has_selection = true,
    )
    check held.distance =~ 5.0
    check held.pivot =~ opened.pivot


  test "with no selection a zoom out over a far star holds the pivot's distance on its ray":
    # Fault: zoom out took far star under pointer at any depth (repository issue 846).
    #   It carried eye out by notch's share of star's depth, out of solar system in one notch.
    #   Past twice distance to point last zoom took, zoom out holds that distance on pointer's
    #       ray instead.
    #   That point is pivot, where nothing has zoomed since placing.
    const (wide, tall) = (1440, 900)
    let
      opened = cameraAround(ORIGIN, 19.0, Direction(x: 10, y: 15, z: 6))
      pixel = ScreenPosition(x: 720.0, y: 200.0)
      heading = headingThrough(opened, opened.frame, wide, tall, pixel)
      star = opened.eye + 2.0e6 * heading
      held = opened.eye + 19.0 * heading
    var scene = initScene()
    scene.addObject(ORIGIN.toMultivector, "sun", Ink.Rose)
    scene.addObject(star.toMultivector, "far star", Ink.Rose)
    var
      camera = opened
      interaction = Interaction(is_enabled: true)
    interaction.updateCursor(pixel.x, pixel.y)
    interaction.dollyAtCursor(
      camera,
      scene,
      FACTOR_DOLLY_NOTCH,
      camera.drawExtentFor(tall, 0.0),
      camera.initMatrixViewProjection(float(wide) / float(tall)),
      wide,
      tall,
      has_selection = false,
    )
    check norm(camera.eye - held) =~ FACTOR_DOLLY_NOTCH * norm(opened.eye - held)
    # Eye stays by sun: it backs off along pointer's ray, by notch's share of reach.
    check norm(camera.eye - ORIGIN) < 1.2 * norm(opened.eye - ORIGIN)


  test "after key flight a zoom out reads its distance from the point the last zoom took":
    # Held `s` carries pivot along, so distance to pivot stays as home left it while eye
    #   flies out. Point last zoom took stays, and zoom out reads distance from it. Then
    #   three notches in toward far star and three out bring eye back where it stood.
    const (wide, tall) = (1440, 900)
    var flown = cameraAround(ORIGIN, 19.0, Direction(x: 10, y: 15, z: 6))
    flown.travel(-190.0, 0.0, 0.0)
    check flown.distance =~ 19.0
    check norm(flown.eye - ORIGIN) =~ 209.0
    let
      pixel = ScreenPosition(x: 720.0, y: 200.0)
      heading = headingThrough(flown, flown.frame, wide, tall, pixel)
      star = flown.eye + 2.0e6 * heading
      held = flown.eye + 209.0 * heading
    var scene = initScene()
    scene.addObject(ORIGIN.toMultivector, "sun", Ink.Rose)
    scene.addObject(star.toMultivector, "far star", Ink.Rose)
    var interaction = Interaction(is_enabled: true)
    interaction.updateCursor(pixel.x, pixel.y)
    proc notch(camera: var Camera, factor: float) =
      ## Dolly `camera` about cursor by `factor`, with no selection, as wheel's notch does.
      interaction.dollyAtCursor(
        camera,
        scene,
        factor,
        camera.drawExtentFor(tall, 0.0),
        camera.initMatrixViewProjection(float(wide) / float(tall)),
        wide,
        tall,
        has_selection = false,
      )
    var camera = flown
    camera.notch(FACTOR_DOLLY_NOTCH)
    check norm(camera.eye - held) =~ FACTOR_DOLLY_NOTCH * norm(flown.eye - held)
    var trip = flown
    for _ in 1..3: trip.notch(1.0 / FACTOR_DOLLY_NOTCH)
    check norm(trip.eye - star) =~ pow(FACTOR_DOLLY_NOTCH, -3.0) * norm(flown.eye - star)
    for _ in 1..3: trip.notch(FACTOR_DOLLY_NOTCH)
    check norm(trip.eye - flown.eye) < 1.0e-9 * norm(flown.eye - star)


  test "with no selection a pinch in over far stars holds the pivot's distance":
    # Pinch takes places as second finger lands, before it knows its direction.
    #   Fingers that then close past slop hold no place past twice distance to point last zoom took.
    #   So pinch in over far stars backs eye off by fingers' ratio, as wheel's notch does.
    const (wide, tall) = (1440, 900)
    let
      opened = cameraAround(ORIGIN, 19.0, Direction(x: 10, y: 15, z: 6))
      landed = [ScreenPosition(x: 620.0, y: 200.0), ScreenPosition(x: 820.0, y: 200.0)]
    var scene = initScene()
    scene.addObject(ORIGIN.toMultivector, "sun", Ink.Rose)
    for finger in landed:
      let heading = headingThrough(opened, opened.frame, wide, tall, finger)
      scene.addObject((opened.eye + 2.0e6 * heading).toMultivector, "far star", Ink.Rose)
    var
      camera = opened
      grip = gripFingers(
        camera,
        scene,
        camera.drawExtentFor(tall, 0.0),
        camera.initMatrixViewProjection(float(wide) / float(tall)),
        wide,
        tall,
        landed,
        has_selection = false,
      )
    for step in 1..10:
      let spread = 100.0 * (1.0 - 0.06 * float(step))
      grip.carryGrip(
        camera,
        [ScreenPosition(x: 720.0 - spread, y: 200.0), ScreenPosition(x: 720.0 + spread, y: 200.0)],
        wide,
        tall,
      )
    let scaled = norm(camera.eye - ORIGIN) / norm(opened.eye - ORIGIN)
    check scaled > 1.5
    check scaled < 3.0


  test "the wheel comes in to what the pointer is over, and stops where a point fills the frame":
    const (wide, tall) = (1440, 900)
    let planet = Position(x: 3.0, y: 1.0, z: 0.0)
    var scene = initScene()
    scene.addObject(planet.toMultivector, "planet", Ink.Cobalt)
    let radius = scene.radiusAt(0)
    check radius > 0.0
    # Camera aimed straight at it, so middle of frame is over it.
    var camera = cameraAround(planet, 20.0, Direction(x: 12, y: 5, z: 7))
    let cursor = ScreenPosition(x: float(wide) / 2.0, y: float(tall) / 2.0)
    var interaction = Interaction(is_enabled: true)
    interaction.updateCursor(cursor.x, cursor.y)
    # What is under pointer keeps its pixel through notch.
    let before = projectToScreen(
      camera.initMatrixViewProjection(float(wide) / float(tall)),
      wide,
      tall,
      planet,
    )
    interaction.dollyAtCursor(
      camera,
      scene,
      0.5,
      camera.drawExtentFor(tall, 0.0),
      camera.initMatrixViewProjection(float(wide) / float(tall)),
      wide,
      tall,
      has_selection = false,
    )
    let after = projectToScreen(
      camera.initMatrixViewProjection(float(wide) / float(tall)),
      wide,
      tall,
      planet,
    )
    check after.isInFront
    check abs(after.x - before.x) <= 0.5
    check abs(after.y - before.y) <= 0.5
    check norm(camera.eye - planet) =~ 10.0
    # Notch after notch stops where point's sphere reaches every corner of frame.
    #   Nearer shows nothing more of it.
    #   Its drawn radius was floor before.
    #     Eye came on into it until it filled screen and went past.
    for _ in 1..40:
      interaction.dollyAtCursor(
        camera,
        scene,
        0.5,
        camera.drawExtentFor(tall, 0.0),
        camera.initMatrixViewProjection(float(wide) / float(tall)),
        wide,
        tall,
        has_selection = false,
      )
    let filling = radius * float(tall) / (
      tan(0.5 * degToRad(camera.degrees_field_of_view)) * hypot(float(wide), float(tall))
    )
    check filling > radius
    check norm(camera.eye - planet) =~ filling
    # Floor never pushes eye out again, however many notches follow.
    check dot(camera.eye - planet, camera.frame.forward) < 0.0


  test "a wheel with a selection stops where the point in the middle fills the frame":
    # Fault: turntable's wheel had no floor.
    #   So notch after notch onto point in middle carried eye into it.
    #   Eye went past where its sphere reached every corner.
    const (wide, tall) = (1440, 900)
    let planet = Position(x: 3.0, y: 1.0, z: 0.0)
    var scene = initScene()
    scene.addObject(planet.toMultivector, "planet", Ink.Cobalt)
    var
      camera = cameraAround(planet, 20.0, Direction(x: 12, y: 5, z: 7))
      interaction = Interaction(is_enabled: true)
    interaction.updateCursor(float(wide) / 2.0, float(tall) / 2.0)
    for _ in 1..40:
      interaction.dollyAtCursor(
        camera,
        scene,
        0.5,
        camera.drawExtentFor(tall, 0.0),
        camera.initMatrixViewProjection(float(wide) / float(tall)),
        wide,
        tall,
        has_selection = true,
      )
    let filling = scene.radiusAt(0) * float(tall) / (
      tan(0.5 * degToRad(camera.degrees_field_of_view)) * hypot(float(wide), float(tall))
    )
    check norm(camera.eye - planet) =~ filling


  test "free flight's wheel onto a line or a plane comes in past its radius, as neither draws one":
    # Fault: floor of line or plane was its radius, 0.08 where nothing chose one.
    #   Yet line is drawn at fixed width and plane at fixed extent.
    #   Wheel stopped 0.08 off empty place on either.
    const (wide, tall) = (1440, 900)
    let
      opened = cameraAround(ORIGIN, 2.0, Direction(x: 1, y: -3, z: 2))
      (_, frame) = opened.sight
      right = ORIGIN + frame.axis_right
      up = ORIGIN + frame.axis_up
    var
      lone_line = initScene()
      lone_plane = initScene()
    lone_line.addObject(ORIGIN.toMultivector ∧ right.toMultivector, "line", Ink.Jade)
    lone_plane.addObject(
      ORIGIN.toMultivector ∧ right.toMultivector ∧ up.toMultivector, "plane", Ink.Jade
    )
    check lone_line.radiusAt(0) == RADIUS_OBJECT_DEFAULT
    check lone_plane.radiusAt(0) == RADIUS_OBJECT_DEFAULT
    for scene in [lone_line, lone_plane]:
      var
        camera = opened
        interaction = Interaction(is_enabled: true)
      interaction.updateCursor(float(wide) / 2.0, float(tall) / 2.0)
      for _ in 1..40:
        interaction.dollyAtCursor(
          camera,
          scene,
          0.5,
          camera.drawExtentFor(tall, 0.0),
          camera.initMatrixViewProjection(float(wide) / float(tall)),
          wide,
          tall,
          has_selection = false,
        )
      check norm(camera.eye - ORIGIN) < 0.01 * RADIUS_OBJECT_DEFAULT


  test "free flight's wheel onto a point off the middle stops at the depth where it fills":
    # Fault: floor was reach from eye, and fill is depth along sight. Off middle, reach runs
    #   longer than depth, so wheel stopped nearer than fill. Selection's wheel dollies about
    #   pivot, wherever pointer stands, so this is free flight's alone.
    const (wide, tall) = (1440, 900)
    let planet = Position(x: 3.0, y: 1.0, z: 0.0)
    var scene = initScene()
    scene.addObject(planet.toMultivector, "planet", Ink.Cobalt)
    # Pivot 6 units across sight from planet, so planet stands 17 degrees off middle.
    var
      camera = cameraAround(Position(x: 5.31, y: -4.54, z: 0.0), 20.0, Direction(x: 12, y: 5, z: 7))
      interaction = Interaction(is_enabled: true)
    let at = projectToScreen(
      camera.initMatrixViewProjection(float(wide) / float(tall)),
      wide,
      tall,
      planet,
    )
    interaction.updateCursor(at.x, at.y)
    for _ in 1..40:
      interaction.dollyAtCursor(
        camera,
        scene,
        0.5,
        camera.drawExtentFor(tall, 0.0),
        camera.initMatrixViewProjection(float(wide) / float(tall)),
        wide,
        tall,
        has_selection = false,
      )
    let
      filling = scene.radiusAt(0) * float(tall) / (
        tan(0.5 * degToRad(camera.degrees_field_of_view)) * hypot(float(wide), float(tall))
      )
      (eye, frame) = camera.sight
      held = projectToScreen(
        camera.initMatrixViewProjection(float(wide) / float(tall)),
        wide,
        tall,
        planet,
      )
    check depthAlong(eye, frame.forward, planet) =~ filling
    check norm(camera.eye - planet) > 1.04 * filling
    check abs(held.x - at.x) <= 0.5
    check abs(held.y - at.y) <= 0.5


  test "with a selection the wheel dollies about the pivot, wherever the pointer stands":
    # Fault: selection's wheel came in to object under pointer.
    #   So eye slid along its line to it, and sight, with pivot on it, left what is picked.
    #   Notches in and out over scene carried pivot off point picked.
    const (wide, tall) = (1440, 900)
    let
      picked = Position(x: 3.0, y: 1.0, z: 0.0)
      opened = cameraAround(picked, 20.0, Direction(x: 12, y: 5, z: 7))
      aspect = float(wide) / float(tall)
      other = picked + 4.0 * opened.frame.axis_right + 2.0 * opened.frame.axis_up
      over_other = projectToScreen(opened.initMatrixViewProjection(aspect), wide, tall, other)
    var scene = initScene()
    scene.addObject(picked.toMultivector, "picked", Ink.Cobalt)
    scene.addObject(other.toMultivector, "other", Ink.Rose)
    var
      camera = opened
      interaction = Interaction(is_enabled: true)
    # In over other object, out over sky, then in over other object again.
    for (cursor, factor, notches) in [
      (ScreenPosition(x: over_other.x, y: over_other.y), 0.8, 10),
      (ScreenPosition(x: 100.0, y: 100.0), 1.25, 20),
      (ScreenPosition(x: over_other.x, y: over_other.y), 0.8, 10),
    ]:
      interaction.updateCursor(cursor.x, cursor.y)
      for _ in 1..notches:
        interaction.dollyAtCursor(
          camera,
          scene,
          factor,
          camera.drawExtentFor(tall, 0.0),
          camera.initMatrixViewProjection(aspect),
          wide,
          tall,
          has_selection = true,
        )
      check camera.pivot =~ picked
      check norm(camera.frame.forward + -opened.frame.forward) < 1.0e-12
    check camera.distance =~ opened.distance
    # Far in over other object stops where point in middle, which is point picked, fills frame.
    interaction.updateCursor(over_other.x, over_other.y)
    for _ in 1..40:
      interaction.dollyAtCursor(
        camera,
        scene,
        0.5,
        camera.drawExtentFor(tall, 0.0),
        camera.initMatrixViewProjection(aspect),
        wide,
        tall,
        has_selection = true,
      )
    let filling = scene.radiusAt(0) * float(tall) / (
      tan(0.5 * degToRad(camera.degrees_field_of_view)) * hypot(float(wide), float(tall))
    )
    check camera.pivot =~ picked
    check camera.distance =~ filling


  test "free flight's zoom onto a point brings the pivot to its depth, and a selection's stands":
    # Free flight follows what reader looks at.
    #   Eye carried up to planet while pivot stayed far behind left scale of frame behind too.
    #   With selection, wheel dollies about pivot, which leaves it where it stands.
    const (wide, tall) = (1440, 900)
    let planet = Position(x: 3.0, y: 1.0, z: 0.0)
    var scene = initScene()
    scene.addObject(planet.toMultivector, "planet", Ink.Cobalt)
    # Middle of frame over planet, camera aimed at it from afar.
    let aimed = cameraAround(planet, 20.0, Direction(x: 12, y: 5, z: 7))
    # Eye twenty units off planet, pivot ten units past it.
    var camera = initCamera(eye = aimed.eye, pivot = planet + 10.0 * aimed.frame.forward)
    let eye_before = camera.eye
    dollyAt(
      camera,
      scene,
      0.5,
      camera.drawExtentFor(tall, 0.0),
      camera.initMatrixViewProjection(float(wide) / float(tall)),
      wide,
      tall,
      ScreenPosition(x: float(wide) / 2.0, y: float(tall) / 2.0),
      has_selection = false,
    )
    # Eye moved halfway to planet, and pivot now stands on it.
    check camera.pivot =~ planet
    check abs(camera.distance - 10.0) < 1.0e-6
    check camera.eye =~ (planet + 0.5 * (eye_before - planet))
    # Over empty sky nothing answers: distance scales alone.
    var
      level = cameraAround(ORIGIN, 12.0, Direction(x: 18, y: 10, z: 1))
      interaction = Interaction(is_enabled: true)
    interaction.updateCursor(720.0, 200.0)
    dollyAt(
      level,
      initScene(),
      0.5,
      level.drawExtentFor(tall, 0.0),
      level.initMatrixViewProjection(float(wide) / float(tall)),
      wide,
      tall,
      ScreenPosition(x: 720.0, y: 200.0),
      has_selection = true,
    )
    check abs(level.distance - 6.0) < 1.0e-6
    check abs(level.pivot.z) < 1.0e-6
    # Low in frame, where ground stood under raised pivot, nothing answers either.
    #   World has no ground, so pivot stands and distance scales alone.
    var over_ground = cameraAround(
      Position(x: 0.0, y: 0.0, z: 1.0), 12.0, Direction(x: 11, y: 6, z: 7)
    )
    let under = ScreenPosition(x: 720.0, y: 700.0)
    dollyAt(
      over_ground,
      initScene(),
      0.5,
      over_ground.drawExtentFor(tall, 0.0),
      over_ground.initMatrixViewProjection(float(wide) / float(tall)),
      wide,
      tall,
      under,
      has_selection = true,
    )
    check abs(over_ground.distance - 6.0) < 1.0e-6
    check over_ground.pivot =~ Position(x: 0.0, y: 0.0, z: 1.0)


  test "a zoom aims at the object under the cursor, and at nothing else":
    # Reader pointing at object means that object, at depth it actually stands at.
    #   Anchored on plane through pivot instead, zoom crept past or short of it.
    #   What was under cursor slid away as wheel turned.
    const (wide, tall) = (1440, 900)
    let
      camera = cameraAround(ORIGIN, 20.0, Direction(x: 12, y: 5, z: 7))
      view_projection = camera.initMatrixViewProjection(float(wide) / float(tall))
      # Point standing well above ground.
      #   So aiming at *it* and aiming at ground under cursor are different answers.
      #     Test can tell them apart.
      raised = Position(x: 2.0, y: -1.0, z: 6.0)
      on_screen = projectToScreen(view_projection, wide, tall, raised)
    var scene = initScene()
    scene.addObject(raised.toMultivector, "raised", inkCycled(0))

    # Over point: its own place, not ground below it nor pivot's level.
    let at_object = anchorZoomAt(
      scene,
      camera,
      camera.drawExtentFor(tall, 0.0),
      view_projection,
      wide,
      tall,
      ScreenPosition(x: on_screen.x, y: on_screen.y),
    )
    check at_object.isSome
    check at_object.get.at =~ raised
    check at_object.get.is_standing

    # Cursor little off it finds nothing: no ground below it and no level through pivot.
    #   Lower in frame and toward horizon alike.
    let
      camera_raised = camera.placed(camera.stanceRepivoted(Position(x: 0.0, y: 0.0, z: 5.0)))
      elsewhere = ScreenPosition(x: on_screen.x + 200.0, y: on_screen.y + 400.0)
    for cursor in [elsewhere, ScreenPosition(x: on_screen.x + 200.0, y: on_screen.y + 60.0)]:
      check anchorZoomAt(
        scene,
        camera_raised,
        camera_raised.drawExtentFor(tall, 0.0),
        camera_raised.initMatrixViewProjection(float(wide) / float(tall)),
        wide,
        tall,
        cursor,
      ).isNone

    # Plane under cursor is crossing, not place: anchored where ray meets it.
    #   But it is not followed to depth, which is not plane's depth at middle of frame.
    var scene_floor = initScene()
    scene_floor.addObject(
      planeThrough(ORIGIN.toMultivector, Direction(x: 0, y: 0, z: 1).toMultivector),
      "floor",
      inkCycled(1),
    )
    let at_plane = anchorZoomAt(
      scene_floor,
      camera_raised,
      camera_raised.drawExtentFor(tall, 0.0),
      camera_raised.initMatrixViewProjection(float(wide) / float(tall)),
      wide,
      tall,
      elsewhere,
    )
    check at_plane.isSome
    check abs(at_plane.get.at.z) <= 1.0e-6
    check not at_plane.get.is_standing


  test "a line is aimed at where the cursor crosses it, not at its stored support":
    # Cursor is ray and line is line, so in three dimensions two miss.
    #   Point of line nearest ray is only answer both on line and under cursor.
    #   It moves along line as cursor slides down it.
    let
      anchor = Position(x: 0.0, y: 0.0, z: 0.0)
      axis = Direction(x: 1.0, y: 0.0, z: 0.0)
      # Ray crossing that line from above, four units along it.
      found = positionOnLineNearest(
        anchor,
        axis,
        Position(x: 4.0, y: 0.0, z: 3.0),
        Direction(x: 0, y: 0, z: -1),
      )
    check found.isSome
    check found.get =~ Position(x: 4.0, y: 0.0, z: 0.0)
    # Ray running along line has whole direction of nearest points, not one.
    check positionOnLineNearest(anchor, axis, Position(x: 0.0, y: 1.0, z: 0.0), axis).isNone


  test "the algebra's nearest point on a line agrees with the closed form":
    # `positionOnLineNearest` answers through joins and meet.
    #   Classical two-dot closed form lives HERE, in test.
    #     Checking algebra against it is project's purpose.
    #   Deterministic scatter of line/ray pairs, comfortably away from parallel.
    #     So failure names same pair on every run.
    var seed = 9.0
    proc pseudo(): float =
      ## Step seeded scatter, and report its next value, between -20.5 and 20.5.
      seed = (seed * 97.31 + 33.77) mod 41.0
      seed - 20.5
    proc someway(): Direction =
      ## Draw seeded direction of unit length, drawing again while it nears zero.
      var d = Direction(x: 0, y: 0, z: 0)
      while norm(d) < 0.1: d = Direction(x: pseudo(), y: pseudo(), z: pseudo())
      normalize(d).get
    for trial in 0..<100:
      let
        anchor = Position(x: pseudo(), y: pseudo(), z: pseudo())
        axis = someway()
        ray_from = Position(x: pseudo(), y: pseudo(), z: pseudo())
        ray_along = someway()
        between = anchor - ray_from
        along_both = dot(axis, ray_along)
        denominator = 1.0 - along_both * along_both
      if abs(denominator) <= 1.0e-3: continue  # Near-parallel pair proves nothing here.
      let
        step = (along_both * dot(ray_along, between) - dot(axis, between)) / denominator
        classical = anchor + step * axis
        answered = positionOnLineNearest(anchor, axis, ray_from, ray_along)
      check answered.isSome
      if answered.isSome:
        check answered.get =~ classical


  test "the algebra's near clip agrees with the componentwise clip":
    # `clipToEyeSide` clips by plane depths and meet.
    #   Componentwise interpolation lives HERE as reference.
    #     It is very formula `mesh.addSegment`'s boundary packing still performs.
    #     It also pins two clips to each other, so deliberate boundary asymmetry cannot drift.
    var seed = 17.0
    proc pseudo(): float =
      ## Step seeded scatter, and report its next value, between -20.5 and 20.5.
      seed = (seed * 97.31 + 33.77) mod 41.0
      seed - 20.5
    proc someway(): Direction =
      ## Draw seeded direction of unit length, drawing again while it nears zero.
      var d = Direction(x: 0, y: 0, z: 0)
      while norm(d) < 0.1: d = Direction(x: pseudo(), y: pseudo(), z: pseudo())
      normalize(d).get
    for trial in 0..<100:
      let
        tail = Position(x: pseudo(), y: pseudo(), z: pseudo())
        head = Position(x: pseudo(), y: pseudo(), z: pseudo())
        eye = Position(x: pseudo(), y: pseudo(), z: pseudo())
        forward = someway()
        near = 0.05 + abs(pseudo()) / 10.0
        plane_near = planeThrough(
          add(eye.toMultivector, wedge(near, forward.toMultivector)),
          forward.toMultivector,
        )
        answered = clipToEyeSide(tail, head, plane_near)
        # Componentwise reference, exactly as boundary's own packing clips.
        depth_tail = dot(tail - eye, forward)
        depth_head = dot(head - eye, forward)
      if depth_tail <= near and depth_head <= near:
        check answered.isNone
        continue
      check answered.isSome
      if answered.isNone: continue
      var (expected_tail, expected_head) = (tail, head)
      if depth_tail <= near:
        expected_tail =
          tail + ((near - depth_tail) / (depth_head - depth_tail)) * (head - tail)
      elif depth_head <= near:
        expected_head =
          head + ((near - depth_head) / (depth_tail - depth_head)) * (tail - head)
      check answered.get[0] =~ expected_tail
      check answered.get[1] =~ expected_head


  test "a right drag in free flight carries the point it holds under the pointer":
    # Fault: rate stood here, share of distance to pivot for each pixel.
    #   It matched cursor at one canvas height alone and ran 1.74 times it on 900 px.
    #   Held at three depths, since grab holds whatever depth it took:
    #     Nearer than pivot, at it and far past it.
    const (wide, tall) = (1440, 900)
    let
      before = ScreenPosition(x: 700.0, y: 560.0)
      after = ScreenPosition(x: 940.0, y: 660.0)
    for depth in [2.5, 19.0, 4000.0]:
      var camera =
        cameraAround(Position(x: 0, y: 0, z: 1), 19.0, Direction(x: 8, y: 14, z: 7))
      let
        (eye, axes) = camera.sight
        # Heading carries unit depth along sight, so point stands at `depth` exactly.
        held = eye + depth * camera.headingThrough(axes, wide, tall, before)
      camera.panAcross(before, after, wide, tall, has_selection = false, depth_held = depth)
      let seen = projectToScreen(
        camera.initMatrixViewProjection(float(wide) / float(tall)),
        wide,
        tall,
        held,
      )
      check seen.isInFront
      check abs(seen.x - after.x) < 0.01
      check abs(seen.y - after.y) < 0.01
      # Slide is square to sight, so held depth stays held, and nothing turns.
      check abs(dot(camera.eye - eye, axes.forward)) < TOLERANCE_TEST * depth
      check camera.frame.forward =~ axes.forward
      check camera.distance =~ 19.0


  test "a right drag holds the depth under the pointer, or the reach last zoom took over nothing":
    let camera = cameraAround(ORIGIN, 19.0, Direction(x: 8, y: 14, z: 7))
    var interaction = Interaction(is_enabled: true)
    interaction.depth_pointer = some(7.5)
    interaction.grabPan(camera, 1440, 900, has_selection = false)
    check interaction.depth_pan =~ 7.5
    check interaction.point_pan.isNone
    interaction.depth_pointer = none(float)
    interaction.grabPan(camera, 1440, 900, has_selection = false)
    check interaction.depth_pan =~ camera.reachTaken


  test "with no selection a right drag over empty sky keeps what the last zoom took under it":
    # Fault: drag over nothing held pivot's depth (repository issue 910).
    #   Key flight carries that depth along.
    #   So after flight ten home distances back pan moved sun tenth of pointer.
    #   It holds reach of point last zoom took, as zoom out and pinch do.
    const (wide, tall) = (1440, 900)
    let
      before = ScreenPosition(x: 720.0, y: 450.0)
      after = ScreenPosition(x: 960.0, y: 560.0)
    var
      camera = cameraAround(ORIGIN, 19.0, Direction(x: 8, y: 14, z: 7))
      interaction = Interaction(is_enabled: true)
    camera.travel(-190.0, 0.0, 0.0)
    interaction.grabPan(camera, wide, tall, has_selection = false)
    camera.panAcross(
      before, after, wide, tall, has_selection = false, depth_held = interaction.depth_pan
    )
    let seen = projectToScreen(
      camera.initMatrixViewProjection(float(wide) / float(tall)),
      wide,
      tall,
      ORIGIN.toView(camera.originView),
    )
    check seen.isInFront
    check abs(seen.x - after.x) < 0.01
    check abs(seen.y - after.y) < 0.01


  test "a right drag with a selection zooms by the pointer's heights, and turns along the row":
    # Fault: rates stood here, fixed angle and fixed factor for each pixel, which matched
    #   cursor nowhere. Point held is one left drag's orbit holds, on sphere about pivot.
    #   Across turns as left drag along pivot's row turns.
    #   Then point's height over row, where that turn left it, scales as pointer's does.
    #     So away from row zooms in.
    const (wide, tall) = (1440, 900)
    let
      row = 0.5 * float(tall)
      opening = cameraAround(ORIGIN, 19.0, Direction(x: 8, y: 14, z: 7))
      steps = [
        # Above row and away from it, off middle column, so dolly spreads point across.
        (ScreenPosition(x: 760.0, y: 330.0), ScreenPosition(x: 760.0, y: 260.0), 1),
        # Above row, toward it and across.
        (ScreenPosition(x: 800.0, y: 280.0), ScreenPosition(x: 700.0, y: 360.0), -1),
        # Below row and away from it.
        (ScreenPosition(x: 650.0, y: 560.0), ScreenPosition(x: 690.0, y: 640.0), 1),
        # Level, outside band and inside it: no zoom.
        (ScreenPosition(x: 700.0, y: 300.0), ScreenPosition(x: 800.0, y: 300.0), 0),
        (ScreenPosition(x: 700.0, y: 440.0), ScreenPosition(x: 760.0, y: 430.0), 0),
      ]
    for (before, after, way) in steps:
      var camera = opening
      let
        (eye, axes) = camera.sight
        held = pointHeld(
          eye,
          camera.pivot,
          camera.headingThrough(axes, wide, tall, before),
          camera.radiusHeld(wide, tall, 0.0),
        )
      var left = opening
      left.turnFollowing(
        ScreenPosition(x: before.x, y: row),
        ScreenPosition(x: after.x, y: row),
        wide,
        tall,
        has_selection = true,
      )
      camera.panAcross(before, after, wide, tall, has_selection = true, depth_held = 19.0)
      let
        aspect = float(wide) / float(tall)
        turned = projectToScreen(left.initMatrixViewProjection(aspect), wide, tall, held)
        seen = projectToScreen(camera.initMatrixViewProjection(aspect), wide, tall, held)
        least = FRACTION_STRETCH_LEAST * float(tall)
        side = if before.y <= row: 1.0 else: -1.0
        spread = max(side * (row - after.y), least) / max(side * (row - before.y), least)
      check seen.isInFront
      check camera.frame.forward =~ left.frame.forward
      check abs((row - seen.y) - (row - turned.y) * spread) < 0.01
      check camera.pivot =~ opening.pivot
      case way
      of 1: check camera.distance < opening.distance
      of -1: check camera.distance > opening.distance
      else: check camera.distance =~ opening.distance


  test "a right drag with a selection keeps the point it took at the press":
    # Point asked again at each step lies on sphere zoom resizes, so it is other point.
    #   Zoom then turned on how many steps pointer sent.
    #   Taken once, path matters little.
    const (wide, tall) = (1440, 900)
    let opening = cameraAround(ORIGIN, 19.0, Direction(x: 8, y: 14, z: 7))
    proc dragged(
      steps: int, press: ScreenPosition, ends: openArray[ScreenPosition]
    ): (Camera, Position) =
      ## Drag from `press` through `ends` in `steps` even steps each, holding what press took.
      var
        camera = opening
        interaction = Interaction(is_enabled: true, cursor: press)
        at = press
      interaction.grabPan(camera, wide, tall, has_selection = true)
      for reached in ends:
        for step in 1..steps:
          let next = ScreenPosition(
            x: at.x + (reached.x - at.x) / float(steps - step + 1),
            y: at.y + (reached.y - at.y) / float(steps - step + 1),
          )
          camera.panAcross(at, next, wide, tall, has_selection = true, depth_held = 19.0,
            point_held = interaction.point_pan)
          at = next
      (camera, interaction.point_pan.get)
    # Slant: twelve steps turn as one left drag along row.
    #   They leave point within 0.5 px of height released at.
    #   Measured 0.21.
    let
      (slant_press, slant_release) =
        (ScreenPosition(x: 760.0, y: 330.0), ScreenPosition(x: 700.0, y: 240.0))
      (slanted, held) = dragged(12, slant_press, [slant_release])
      seen = projectToScreen(
        slanted.initMatrixViewProjection(float(wide) / float(tall)),
        wide,
        tall,
        held,
      )
    var left = opening
    left.turnFollowing(
      ScreenPosition(x: slant_press.x, y: 0.5 * float(tall)),
      ScreenPosition(x: slant_release.x, y: 0.5 * float(tall)),
      wide,
      tall,
      has_selection = true,
    )
    check slanted.distance < opening.distance
    check slanted.frame.forward =~ left.frame.forward
    check abs(seen.y - slant_release.y) < 0.5
    # Middle column: dolly alone moves camera, so one step and twelve land alike.
    #   Out and back returns exactly.
    let
      (column_press, column_release) =
        (ScreenPosition(x: 720.0, y: 330.0), ScreenPosition(x: 720.0, y: 200.0))
      (once, _) = dragged(1, column_press, [column_release])
      (twelve, _) = dragged(12, column_press, [column_release])
      (returned, _) = dragged(12, column_press, [column_release, column_press])
    check once.distance =~ twelve.distance
    check once.frame.forward =~ opening.frame.forward
    check returned.eye =~ opening.eye
    check returned.distance =~ opening.distance
    # Slant out and back: sight returns, and distance to pivot takes trace of dollies read
    #   at two depths. Measured 0.0017 at distance 19 from pivot.
    let (slant_back, _) = dragged(12, slant_press, [slant_release, slant_press])
    check slant_back.frame.forward =~ opening.frame.forward
    check norm(slant_back.eye - opening.eye) < 0.0025


  test "a vertical right drag with a selection zooms, and turns nothing":
    # Fault: turn chased point's column after dolly spread it.
    #   Point stood near line above pivot, where column asks for great yaw.
    #   One drag out, 80 px off middle, swung azimuth 1.14 radians.
    #     It sank elevation from 0.32 to 0.06.
    const (wide, tall) = (1440, 900)
    let opening = cameraAround(ORIGIN, 19.0, Direction(x: 8, y: 14, z: 7))
    for (press, release) in [
      # Out, toward row, and in, away from it.
      (ScreenPosition(x: 800.0, y: 50.0), ScreenPosition(x: 800.0, y: 400.0)),
      (ScreenPosition(x: 800.0, y: 390.0), ScreenPosition(x: 800.0, y: 70.0)),
    ]:
      var
        camera = opening
        interaction = Interaction(is_enabled: true, cursor: press)
        at = press
      interaction.grabPan(camera, wide, tall, has_selection = true)
      for step in 1..20:
        let next = ScreenPosition(x: press.x, y: at.y + (release.y - at.y) / float(20 - step + 1))
        camera.panAcross(at, next, wide, tall, has_selection = true, depth_held = 19.0,
          point_held = interaction.point_pan)
        at = next
      let seen = projectToScreen(
        camera.initMatrixViewProjection(float(wide) / float(tall)),
        wide,
        tall,
        interaction.point_pan.get,
      )
      check camera.frame.forward =~ opening.frame.forward
      check camera.frame.axis_up =~ opening.frame.axis_up
      check camera.pivot =~ opening.pivot
      check not (camera.distance =~ opening.distance)
      check abs(seen.y - release.y) < 0.01


  test "a right drag with a selection turns across as a left drag along the pivot's row":
    # Fault: turn carried point press took across.
    #   Point taken near top of frame stands near line above pivot.
    #     There each pixel across asks for great yaw.
    #   Drag down from top with hand's drift of few pixels swung azimuth 0.17 radians for each step.
    const (wide, tall) = (1440, 900)
    let
      opening = cameraAround(ORIGIN, 19.0, Direction(x: 8, y: 14, z: 7))
      press = ScreenPosition(x: 723.0, y: 6.0)
      row = 0.5 * float(tall)
    var
      camera = opening
      interaction = Interaction(is_enabled: true, cursor: press)
      at = press
    interaction.grabPan(camera, wide, tall, has_selection = true)
    for step in 1..24:
      let next = ScreenPosition(
        x: 723.0 + (if step mod 2 == 1: 4.0 else: -2.0) + 0.5 * float(step),
        y: 6.0 + 16.0 * float(step),
      )
      var left = camera
      left.turnFollowing(
        ScreenPosition(x: at.x, y: row),
        ScreenPosition(x: next.x, y: row),
        wide,
        tall,
        has_selection = true,
      )
      camera.panAcross(at, next, wide, tall, has_selection = true, depth_held = 19.0,
        point_held = interaction.point_pan)
      check camera.frame.forward =~ left.frame.forward
      check camera.frame.axis_up =~ left.frame.axis_up
      at = next
    check camera.pivot =~ opening.pivot


  test "a travel is held off the near floor, and stays a placement while it is":
    # Floor of zero still leaves `DISTANCE_LIMIT_NEAR`, so eye never lands on anchor.
    var camera = cameraAround(ORIGIN, 0.1, Direction(x: 12, y: 5, z: 7))
    let anchor = pointOnRay(camera, 1440, 900, ScreenPosition(x: 400.0, y: 600.0))
    # Factor far past floor, which is tiny; see `DISTANCE_LIMIT_NEAR`.
    #   Reach of 0.1 by 1e-15 is thousandth of floor, so floor alone stops it.
    camera.travelToward(1.0e-15, anchor, 0.0)
    # Ratio, not `=~`, whose absolute tolerance passes anything under it.
    #   Rounding of eye 0.1 out is 5% of floor.
    check abs(norm(camera.eye - anchor) / DISTANCE_LIMIT_NEAR - 1.0) < 0.1
    check norm(camera.eye - camera.pivot) =~ camera.distance


  test "framing a selection wider than the old ceiling pulls back past it":
    # `distanceFitting` used to be clamped to same 500.
    #   So anything larger than frame could hold at that distance was framed by giving up.
    #     It was not framed by moving.
    let camera = cameraAround(ORIGIN, 19.0, Direction(x: 5, y: 8, z: 4))
    check distanceFitting(4_000.0, camera, 1440, 900, 0.0) > 500.0


  test "a typed motor settles on the rigid motion it names":
    # Panel shows motor as whole multivector, and every coefficient is typed.
    #   Whatever is typed, camera stands on rigid motion: eye and orthonormal frame.
    let camera = cameraAround(Position(x: 1.0, y: -2.0, z: 0.5), 7.0, Direction(x: 4, y: 5, z: 2))
    var rolled = camera
    rolled.roll(0.4)
    for held in [camera, rolled]:
      let motor = held.motor.toMultivector
      # Unit motor lands on same motion: every coefficient, since it turns under half turn.
      let settled = motorRigid(motor)
      check settled.isSome
      check settled.get.toMultivector =~ motor
      # Weight scaled, odd grades typed: both drop away, and same motion is named.
      var typed = 3.0 * motor
      typed[Basis.E1] = 0.7
      typed[Basis.E423] = -0.2
      let rescaled = held.placedAtMotor(motorRigid(typed).get)
      check rescaled.eye =~ held.eye
      check rescaled.frame.forward =~ held.frame.forward
      check rescaled.frame.axis_up =~ held.frame.axis_up
      # One slide coefficient pushed off: turn stands, and frame stays orthonormal.
      var pushed = motor
      pushed[Basis.E23] = pushed[Basis.E23] + 1.5
      let
        moved = held.placedAtMotor(motorRigid(pushed).get)
        axes = moved.frame
      check moved.frame.forward =~ held.frame.forward
      check abs(dot(axes.forward, axes.axis_up)) < TOLERANCE_TEST
      check abs(dot(axes.forward, axes.axis_right)) < TOLERANCE_TEST
      check norm(axes.axis_up) =~ 1.0 and norm(axes.axis_right) =~ 1.0
      check not (moved.eye =~ held.eye)
      # Distance to pivot and lens are camera's, and motor names neither.
      check moved.distance =~ held.distance
      check moved.degrees_field_of_view =~ held.degrees_field_of_view
    # Weight zero names no motion: camera stays where it stood.
    var weightless = camera.motor.toMultivector
    for basis in [Basis.E41, Basis.E42, Basis.E43, Basis.E1234]: weightless[basis] = 0.0
    check motorRigid(weightless).isNone


  test "any number typed into a motor stands the camera, or leaves it where it stood":
    # Fault: 1e9 in coefficient that slides, and 1e155 in one that turns, ended program
    #   (repository issue 1999).
    const typed_standing_floor = 300  # Bound below how many typed numbers name motion.
    let camera = cameraAround(Position(x: 1.0, y: -2.0, z: 0.5), 7.0, Direction(x: 4, y: 5, z: 2))
    var count_standing = 0
    for b in MultivectorEven.bases:
      for exponent in countup(-308, 308, 4):
        for sign in [-1.0, 1.0]:
          checkpoint &"{b} at {sign}e{exponent}"
          var typed = camera.motor.toMultivector
          typed[b] = sign * pow(10.0, float(exponent))
          let settled = motorRigid(typed)
          if settled.isNone: continue
          inc count_standing
          var moved = camera.placedAtMotor(settled.get)
          let (eye, frame) = moved.moveOriginView
          check norm(eye - Position()) <= norm(moved.eyeWorld - Position()) + 1.0
          check norm(frame.forward) =~ 1.0 and norm(frame.axis_up) =~ 1.0
          check abs(dot(frame.forward, frame.axis_up)) < TOLERANCE_TEST
    check count_standing >= typed_standing_floor
    # Window's field reads 1e999 as infinity, and nan as itself.
    #   Odd grade drops with whatever stands in it.
    for b in Basis:
      for value in [Inf, NegInf, NaN]:
        checkpoint &"{b} at {value}"
        var typed = camera.motor.toMultivector
        typed[b] = value
        check motorRigid(typed).isSome == (int(b.grade) mod 2 == 1)
    # Weight alone names motion that moves nothing, down to where doubles lose their digits.
    for exponent in [-323, -320, -309, -300, 0, 300]:
      checkpoint &"weight alone at 1e{exponent}"
      let settled = motorRigid(initElement(Basis.scalarAnti, pow(10.0, float(exponent))))
      check settled.isSome == (exponent >= -300)
      if settled.isSome: check settled.get.toMultivector =~ initElement(Basis.scalarAnti, 1.0)


  test "zooming out never ends, and an orbit turns about the pivot from any distance":
    # Fault: eye billion units from view origin read as direction, and ended program.
    #   Key held out for sixteen seconds came to it (repository issue 1999).
    # Reference of orbit is chord: eye turned by `angle` moves `2·sin(angle/2)` of distance.
    const
      steps = 1_000  # Carry camera past far bound, which 1.1 to each step meets at 180.
      angle = 0.5
      error_orbit = 1.0e-9  # Bound error of place far out, as share of distance to pivot.
    let out_to = Direction(x: 4, y: 5, z: 2)
    var
      dollied = cameraAround(ORIGIN, 19.0, out_to)
      flown = dollied
    for step in 1..steps:
      let distance = dollied.distance
      dollied.dolly(1.1)
      discard dollied.moveOriginView
      check dollied.distance >= distance
      flown.travelToward(1.1, ORIGIN.toView(flown.originView), 0.0)
      discard flown.moveOriginView
    check abs(dollied.distance / DISTANCE_LIMIT_FAR - 1.0) < error_orbit
    check abs(norm(flown.eyeWorld - ORIGIN) / DISTANCE_LIMIT_FAR - 1.0) < error_orbit
    # Eye already further from anchor than bound stays on way out, and travels on way in.
    let far = 1.6 * DISTANCE_LIMIT_FAR
    for (factor, settled) in [(1.1, far), (0.9, 0.9 * far)]:
      var beyond = cameraAround(ORIGIN, 19.0, out_to)
      let anchor = beyond.eye - far * out_to.normalize.get
      beyond.travelToward(factor, anchor, 0.0)
      check abs(norm(beyond.eye - anchor) / settled - 1.0) < error_orbit
    for distance in [1.0e-12, 1.0e-6, 1.0, 1.0e6, 1.0e8, DISTANCE_LIMIT_FAR]:
      checkpoint &"distance {distance}"
      var camera = cameraAround(ORIGIN, distance, out_to)
      discard camera.moveOriginView
      let (eye, pivot, held) = (camera.eye, camera.pivot, camera.distance)
      camera.orbit(angle, 0.0)
      check norm(camera.pivot - pivot) <= error_orbit * distance
      check abs(norm(camera.eye - eye) / distance - 2.0 * sin(0.5 * angle)) < error_orbit
      check camera.distance == held


  test "a stance past a billion units is put back where it stood, as undo does":
    # Object can stand almost billion units out, and eye beyond it.
    #   Stance is stored about world origin, so eye that far from it is read again there.
    const error_stance = 1.0e-9  # Bound error of eye put back, as share of how far out it is.
    let pivot = Position(x: 9.0e8, y: 0.0, z: 0.0)
    for out_to in [Direction(x: 1, y: 0, z: 0), Direction(x: 1, y: 2, z: -1)]:
      let camera = cameraAround(pivot, DISTANCE_LIMIT_FAR, out_to)
      var back = initCamera(Position(x: 9, y: 7, z: 5), ORIGIN).placed(camera.stanceWorld)
      let (_, frame) = back.moveOriginView
      check norm(camera.eyeWorld - ORIGIN) > 1.0e9
      check norm(back.eyeWorld - camera.eyeWorld) <= error_stance * norm(camera.eyeWorld - ORIGIN)
      check frame.forward =~ camera.frame.forward
