## Measure limits of one unitize rule over long chains of moves and over frames
##   (`unitize-general`).
##   Evaluation compiles this against changed library at each algebra its claim names.
##   Exit code is verdict:
##     - chain of million moves never passes tolerance of grade test;
##     - in CGA unitize leaves each moved round object at round weight one;
##     - pattern of one frame holds within its bound.
##   Library at pin passes same gates; figures measure limits of rule.
##   Each move is product of two nearby reflections, as animation steps.
##     Reflections are planes for rigid moves, spheres or planes for conformal moves.
##   Residue is largest coefficient outside grade of object, over largest coefficient.
##     Rounding leaves it, and grade test must ignore it.
##   Figures it prints beyond those two gates are evidence:
##     - first move past each tolerance;
##     - residue with and without grade selection;
##     - composed motion operator against step by step;
##     - kept motion operator with its antidot square before each unitize;
##     - kept motion operator unitized each frame against same motion operator never unitized;
##     - pose drift of motor stored at 32 bits.
##   Helpers `dotAntiSelf`, `moved`, `samplePoint` and `unitizeAntidot` mirror those of
##     `laws.nim`. Helper `largest` here also reads NaN as infinity. Fix to one reaches each.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, random, strformat]

import pga


const  # Fix chains, tolerances, depths and frames of each limit, and name algebra.
  MOVES = 1_000_000  ## Count moves in each chain.
  CHAINS = 4  ## Count chains of each kind, each from its own objects.
  SEED = 0  ## Fix seed of sample generator, so every run reads same moves.
  TOLERANCES = [1e-13, 1e-12, 1e-11, 1e-10, 1e-9]  ## List tolerances of grade test, relative.
  TOLERANCE_GRADE = TOLERANCE_ABS  ## Hold tolerance P11 sets: chains must stay under it.
  STEP = 0.01  ## Set size of each move: distance between its two reflections.
  DEPTHS = [1, 16, 64, 256]  ## List depths of hierarchy composed in one frame.
  FRAMES_HOUR = 216_000  ## Count frames in one hour at 60 frames each second.
  FRAMES_POSE = [3_600, 216_000, 1_296_000]
    ## Count frames of one minute, one hour and six hours at 60 fps.
  OBJECTS_FRAME = 16  ## Count objects each frame moves.
  NAME_ALGEBRA = (when IS_CONFORMAL: "cga" else: "rga") & $DIMENSIONS & "d"
    ## Name algebra of build.


func largest(m: Multivector): float =
  ## Get largest absolute coefficient of multivector; infinity where any coefficient is NaN.
  for b in Basis:
    if m[b] != m[b]: return Inf
    result = max(result, abs(m[b]))


func dotAntiSelf(m: Multivector): float =
  ## Get antiscalar part of antidot product of multivector with itself.
  (m ∘ m)[Basis.scalarAnti]


func residue(m: Multivector, grade: Grade): float =
  ## Get largest coefficient outside grade, over largest coefficient.
  for b in Basis:
    if b.grade != grade: result = max(result, abs(m[b]))
  result /= m.largest


proc samplePoint(deviation = 1.0): Multivector =
  ## Sample point at random position: round point of radius zero in CGA, unit point in RGA.
  var distance_squared = 0.0
  for b in Basis.scalar.succ..Basis.origin.pred:
    result[b] = gauss() * deviation
    distance_squared += result[b]^2
  result[Basis.origin] = 1
  when IS_CONFORMAL: result[Basis.infinity] = distance_squared / 2


proc sampleReflector(as_plane: bool): Multivector =
  ## Sample random element of antigrade one: plane where asked, else sphere or plane in CGA.
  if as_plane:
    result = samplePoint()
    when IS_CONFORMAL:
      for _ in 2 ..< DIMENSIONS - 1: result = result ∧ samplePoint()
      result = result ∧ initElement(Basis.infinity)
    else:
      for _ in 2..<DIMENSIONS: result = result ∧ samplePoint()
  else:
    for b in Basis:
      if b.grade == Grade.high.pred: result[b] = gauss()


func unitizeAntidot(element: Multivector): Multivector =
  ## Scale element so that its antidot square is ±𝟙: unit motion, reflection or flat weight.
  element * (1 / sqrt(abs(element.dotAntiSelf)))


proc sampleMove(as_rigid: bool, size: float): Multivector =
  ## Sample unit motion operator of two reflections size apart: near identity where size is small.
  ##   Rigid move keeps second reflector plane: in CGA, part without infinity stays zero.
  let first = unitizeAntidot(sampleReflector(as_plane = as_rigid))
  var second = first
  for b in Basis:
    when IS_CONFORMAL:
      if as_rigid and (initElement(b) ∧ initElement(Basis.infinity)).largest != 0: continue
    if b.grade == Grade.high.pred: second[b] += gauss() * size
  unitizeAntidot(unitizeAntidot(second) ⟇ first)


func moved(element, product: Multivector): Multivector =
  ## Move element by motion or reflection operator through antisandwich, i.e. 𝐯 ⟇ 𝐮 ⟇ ~∘𝐯.
  (product ⟇ element) ⟇ ~∘product


proc sampleObjects(): seq[tuple[element: Multivector, grade: Grade]] =
  ## Sample point and largest object: sphere in CGA, plane in RGA, with grade of each.
  var object_largest = samplePoint()
  for _ in 2..<DIMENSIONS: object_largest = object_largest ∧ samplePoint()
  @[(samplePoint(), Grade.low.succ), (object_largest, Grade.high.pred)]


func drift(point: Multivector): float =
  ## Get drift of round point from radius zero, over its scale squared.
  abs(point.dotAntiSelf) / point.largest^2


proc moveChains(as_rigid, should_unitize: bool) =
  ## Move objects million times; print first move past each tolerance, and drift.
  var
    moves_first: array[TOLERANCES.len, seq[int]]
    residue_worst, residue_selected, residue_composed, drift_moved, drift_selected = 0.0
  for _ in 1..CHAINS:
    let objects_start = sampleObjects()
    var
      objects = objects_start
      objects_selected = objects_start
      composed: Multivector
      moves_found: array[TOLERANCES.len, int]
    composed[Basis.scalarAnti] = 1
    for move in 1..MOVES:
      let operator_motion = sampleMove(as_rigid = as_rigid, size = STEP)
      composed = operator_motion ⟇ composed
      if should_unitize: composed = ^composed
      for i in 0..<objects.len:
        objects[i].element = objects[i].element.moved(operator_motion)
        objects_selected[i].element =
          objects_selected[i].element.moved(operator_motion).selectGrade(objects[i].grade)
        if should_unitize:
          objects[i].element = ^objects[i].element
          objects_selected[i].element = ^objects_selected[i].element
          when IS_CONFORMAL:
            doAssert abs(sqrt((`|∘²`objects[i].element)[Basis.scalarAnti]) - 1) < TOLERANCE_GRADE,
              "moved round object unitizes to round weight one."
        let found = objects[i].element.residue(objects[i].grade)
        residue_worst = max(residue_worst, found)
        for t, tolerance in TOLERANCES:
          if moves_found[t] == 0 and found > tolerance: moves_found[t] = move
    for t in 0..<TOLERANCES.len: moves_first[t].add moves_found[t]
    for i in 0..<objects.len:
      let once = objects_start[i].element.moved(composed)
      residue_composed = max(residue_composed, once.residue(objects[i].grade))
      residue_selected =
        max(residue_selected, objects_selected[i].element.residue(objects[i].grade))
    when IS_CONFORMAL:
      drift_moved = max(drift_moved, objects[0].element.drift)
      drift_selected = max(drift_selected, objects_selected[0].element.drift)
  let kind = (if as_rigid: "rigid moves" else: "conformal moves") &
      (if should_unitize: ", unitized each move" else: ", never unitized")
  echo &"{NAME_ALGEBRA}: {kind}: worst residue {residue_worst:.1e} in {MOVES} moves, " &
      &"composed and applied once {residue_composed:.1e}, selected each move " &
      &"{residue_selected:.1e}"
  when IS_CONFORMAL:
    echo &"{NAME_ALGEBRA}: {kind}: round point drift from null, moved {drift_moved:.1e}, " &
        &"selected each move {drift_selected:.1e}"
  for t, tolerance in TOLERANCES:
    var line = &"{NAME_ALGEBRA}: {kind}: first move past {tolerance:.0e}:"
    for found in moves_first[t]: line &= (if found == 0: " never" else: &" {found}")
    echo line
  doAssert residue_worst < TOLERANCE_GRADE,
    &"chain stays under tolerance of grade test; got `{residue_worst}`."


proc composeFrames() =
  ## Compose hierarchy in one frame, apply once, unitize once; then carry motion operator one hour.
  var points: array[OBJECTS_FRAME, Multivector]
  for point in points.mitems: point = samplePoint(10)
  for depth in DEPTHS:
    var
      error = 0.0
      size = 0.0
      operators_motion: seq[Multivector]
      composed: Multivector
    composed[Basis.scalarAnti] = 1
    for _ in 1..depth:
      operators_motion.add unitizeAntidot(sampleReflector(as_plane = IS_RIGID) ⟇
        sampleReflector(as_plane = IS_RIGID))
      composed = operators_motion[^1] ⟇ composed
    size = composed.largest
    for point in points:
      let once = ^point.moved(composed)
      var stepped = point
      for operator_motion in operators_motion: stepped = ^stepped.moved(operator_motion)
      var difference = 0.0
      for b in Basis: difference = max(difference, abs(once[b] - stepped[b]))
      error = max(error, difference / stepped.largest)
    echo &"{NAME_ALGEBRA}: one frame of depth {depth}: composed, applied once and unitized " &
        &"once, against step by step {error:.1e}, largest coefficient of composed {size:.1e}"
    doAssert error < 1e-6, &"one frame holds against step by step; got `{error}`."
  var halves: array[bool, Multivector]  # Kept at half hour, by whether pass unitizes.
  for should_unitize in [true, false]:
    randomize(SEED + 1)  # Same moves in both passes, so pass differs in unitize alone.
    var
      operator_motion: Multivector
      size_worst = 0.0
      square_worst = 0.0
      frame_overflow = 0
    operator_motion[Basis.scalarAnti] = 1
    for frame in 1..FRAMES_HOUR:
      operator_motion = sampleMove(as_rigid = IS_RIGID, size = STEP) ⟇ operator_motion
      if should_unitize:
        square_worst = max(square_worst, abs(abs(operator_motion.dotAntiSelf) - 1))
        operator_motion = ^operator_motion
      size_worst = max(size_worst, operator_motion.largest)
      if frame_overflow == 0 and not (operator_motion.largest < 1e300): frame_overflow = frame
      if frame == FRAMES_HOUR div 2: halves[should_unitize] = operator_motion
    var
      error = 0.0
      is_lost = false
    for i in 0 ..< OBJECTS_FRAME - 1:
      let
        a_moved = ^points[i].moved(operator_motion)
        b_moved = ^points[i+1].moved(operator_motion)
      if a_moved.largest in [0.0, Inf] or b_moved.largest in [0.0, Inf]: is_lost = true
      when IS_CONFORMAL:
        error = max(error, a_moved.drift)
      else:
        var (distance, distance_start) = (0.0, 0.0)
        for b in Basis.scalar.succ..Basis.origin.pred:
          distance += (a_moved[b] - b_moved[b])^2
          distance_start += (points[i][b] - points[i+1][b])^2
        error = max(error, abs(sqrt(distance) / sqrt(distance_start) - 1))
    let
      tag = (if should_unitize: "unitized each frame" else: "never unitized")
      found =
        if is_lost: "points lost to overflow" else: &"error of points it moves {error:.1e}"
    echo &"{NAME_ALGEBRA}: motion operator carried one hour, {tag}: {found}, " &
        &"largest coefficient {size_worst:.1e}" &
        (if frame_overflow > 0: &", past 1e300 at frame {frame_overflow}" else: "") &
        (if should_unitize: &", antidot square before unitize off 1 by {square_worst:.1e}" else: "")
  var difference_half = 0.0
  for point in points:
    let (kept, raw) = (^point.moved(halves[true]), ^point.moved(halves[false]))
    var difference = 0.0
    for b in Basis: difference = max(difference, abs(kept[b] - raw[b]))
    difference_half = max(difference_half, difference / raw.largest)
  echo &"{NAME_ALGEBRA}: motion operator kept half hour, unitized each frame against never " &
      &"unitized: points it moves differ by {difference_half:.1e}, never unitized largest " &
      &"coefficient {halves[false].largest:.1e}"


when IS_RIGID:
  func stored32(m: Multivector): Multivector =
    ## Round every coefficient to 32 bits, as frame stores state.
    for b in Basis: result[b] = float(float32(m[b]))


  proc carryPoses() =
    ## Carry motor at 32 bits and at 64 bits through same steps; print pose drift.
    var points: array[OBJECTS_FRAME, Multivector]
    for point in points.mitems: point = samplePoint(10)
    for should_unitize in [false, true]:
      var
        motor_wide, motor_narrow: Multivector
        checkpoint = 0
      motor_wide[Basis.scalarAnti] = 1
      motor_narrow[Basis.scalarAnti] = 1
      for frame in 1..FRAMES_POSE[^1]:
        let step = sampleMove(as_rigid = true, size = STEP)
        motor_wide = step ⟇ motor_wide
        motor_narrow = step ⟇ motor_narrow
        if should_unitize:
          motor_wide = ^motor_wide
          motor_narrow = ^motor_narrow
        motor_narrow = motor_narrow.stored32
        if frame == FRAMES_POSE[checkpoint]:
          var drift = 0.0
          for point in points:
            let (wide, narrow) = (^point.moved(motor_wide), ^point.moved(motor_narrow))
            for b in Basis: drift = max(drift, abs(wide[b] - narrow[b]) / 10)
          let tag = (if should_unitize: "unitized each frame" else: "never unitized")
          echo &"{NAME_ALGEBRA}: motor stored at 32 bits, {tag}, after {frame} frames: " &
              &"pose drift over scene size {drift:.1e}"
          inc checkpoint


proc main() =
  ## Run chains, frames and poses; print figures; stop on any bound passed.
  randomize(SEED)
  moveChains(as_rigid = true, should_unitize = false)
  when IS_CONFORMAL: moveChains(as_rigid = false, should_unitize = true)
  composeFrames()
  when IS_RIGID: carryPoses()


when isMainModule: main()
