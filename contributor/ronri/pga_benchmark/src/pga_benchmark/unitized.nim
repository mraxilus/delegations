## Measure time of point operations of Lengyel's code in homogeneous form against unitized form:
##   `unitized <output.json>`, run by driver's `unitized` verb.
##   Lengyel's `Unitize` divides point by signed weight and returns `Point3D`, three floats with
##     implicit w = 1. His operations on that type skip each product with w. Library keeps
##     book's rule, which keeps sign of weight. So this program measures what that rule forgoes.
##   Each pair transcribes scalar path of `TSRigid3D.h` and `TSMotor3D.cpp` into 64-bit floats,
##     as references here are. It copies no code, and counts in each doc are those of that path.
##   Forms and their types are exported, so suites hold each form to its pair and read its C.
##   Three layouts stand, so saved arithmetic shows apart from smaller layout:
##     - homogeneous point of four floats;
##     - his unitized point of three;
##     - unitized point padded to four.
##   Two pool sizes: one that cache holds, and one that streams from memory.
##   Each operation runs behind call that optimiser does not inline. It writes its result in
##     place, as return value optimisation of C++ does. Returned by value, result passes through
##     temporary whose copy reloads stores callee just made. That stall swamps arithmetic.
##   Layouts alternate within each pass, rotated pass by pass, `PASSES` times. Median of rounds
##     is one pass, and median of passes is figure. Null pair times homogeneous form against
##     itself. So spread of unchanged code stands beside each ratio (Article VII.9).
##   Clock of processor stays in these times, where `bench` divides it out (`clock.nim`). Passes
##     rotate layouts, so clock that one lowers lands on others too. Layout that lowers clock reads
##     slower by that much, and null pair does not show it. Largest pool waits for memory, whose
##     time no clock of core sets.
##
##   Cost: pools of largest size hold about 400 MB; seeded once, never on timed path.

{.experimental: "strictFuncs".}

when compileOption("profiler"): import std/nimprof

import std/[algorithm, json, math, monotimes, os, random, strformat, times]

import ./report


const  # Fix passes, seed, sizes, rounds and alignment of pools timed.
  PASSES = 7
    ## Count alternating passes per pair; median of passes is figure.
    ##   Odd, so median is one pass that ran. With three slowed, it is still one that was not.
    ##   Takes in `baseline/unitized.json` ran so, and other count needs both again.
  SEED = 0  ## Fix seed of pools, so every run times same operands.
  SIZES = [1024, 1_048_576]  ## Count objects per pool: cache-resident, then streamed from memory.
  ROUNDS_FEWEST = 5
    ## Count rounds of largest pool; smaller pools take more, to time similar spans.
    ##   Chosen by hand: each round of million objects takes long enough to time by itself.
  SHARE_SMALL = 128
    ## Divide rounds of smaller pool by this, as it would else take as many objects as larger one.
    ##   Smaller pool sits in cache, so 40 rounds of it settle median. Chosen by hand.
  ALIGNMENT = 64  ## Count bytes of cache line each pool starts on.


type  # Define each layout of point, and line, plane and motor that operations read.
  PointHomogeneous* {.byref.} = object  ## Define point x e1 + y e2 + z e3 + w e4, as `FlatPoint3D`.
    x*, y*, z*, w*: float
  PointUnitized* {.byref.} = object  ## Define point with implicit w = 1, as `Point3D`.
    x*, y*, z*: float
  PointPadded* {.byref.} = object  ## Define unitized point padded to four floats; pad unread.
    x*, y*, z*, pad*: float
  Line* {.byref.} = object  ## Define line: direction v on e41 e42 e43, moment m on e23 e31 e12.
    vx*, vy*, vz*, mx*, my*, mz*: float
  Plane* {.byref.} = object  ## Define plane x e423 + y e431 + z e412 + w e321.
    x*, y*, z*, w*: float
  Motor* {.byref.} = object  ## Define motor: v on e41 e42 e43 𝟙, m on e23 e31 e12 𝟏.
    vx*, vy*, vz*, vw*, mx*, my*, mz*, mw*: float
  Unitized* = PointUnitized | PointPadded  ## Define either layout of unitized point.



#[ Operations ]#

func join*(p, q: PointHomogeneous, line: var Line) {.noinline.} =
  ## Join two points into line, i.e. 𝐩 ∧ 𝐪; 12 mul, 6 sub.
  line = Line(
    vx: p.w * q.x - p.x * q.w, vy: p.w * q.y - p.y * q.w, vz: p.w * q.z - p.z * q.w,
    mx: p.y * q.z - p.z * q.y, my: p.z * q.x - p.x * q.z, mz: p.x * q.y - p.y * q.x,
  )


func join*[U: Unitized](p, q: U, line: var Line) {.noinline.} =
  ## Join two unitized points into line, i.e. 𝐩 ∧ 𝐪 with w = 1; 6 mul, 6 sub.
  line = Line(
    vx: q.x - p.x, vy: q.y - p.y, vz: q.z - p.z,
    mx: p.y * q.z - p.z * q.y, my: p.z * q.x - p.x * q.z, mz: p.x * q.y - p.y * q.x,
  )


func join*(l: Line, p: PointHomogeneous, plane: var Plane) {.noinline.} =
  ## Join line and point into plane, i.e. 𝐥 ∧ 𝐩; 12 mul, 8 add.
  plane = Plane(
    x: l.vy * p.z - l.vz * p.y + l.mx * p.w,
    y: l.vz * p.x - l.vx * p.z + l.my * p.w,
    z: l.vx * p.y - l.vy * p.x + l.mz * p.w,
    w: -l.mx * p.x - l.my * p.y - l.mz * p.z,
  )


func join*[U: Unitized](l: Line, p: U, plane: var Plane) {.noinline.} =
  ## Join line and unitized point into plane, i.e. 𝐥 ∧ 𝐩 with w = 1; 9 mul, 8 add.
  plane = Plane(
    x: l.vy * p.z - l.vz * p.y + l.mx,
    y: l.vz * p.x - l.vx * p.z + l.my,
    z: l.vx * p.y - l.vy * p.x + l.mz,
    w: -l.mx * p.x - l.my * p.y - l.mz * p.z,
  )


func meet*(p: PointHomogeneous, g: Plane): float {.noinline.} =
  ## Meet point and plane, i.e. 𝐩 ∨ 𝐠, weighted distance; 4 mul, 3 add.
  p.x * g.x + p.y * g.y + p.z * g.z + p.w * g.w


func meet*[U: Unitized](p: U, g: Plane): float {.noinline.} =
  ## Meet unitized point and plane, i.e. 𝐩 ∨ 𝐠 with w = 1, signed distance; 3 mul, 3 add.
  p.x * g.x + p.y * g.y + p.z * g.z + g.w


func antisupport*(p: PointHomogeneous, plane: var Plane) {.noinline.} =
  ## Get plane through point, normal to its direction from origin; 6 mul, 2 add.
  plane = Plane(x: -p.x * p.w, y: -p.y * p.w, z: -p.z * p.w, w: p.x * p.x + p.y * p.y + p.z * p.z)


func antisupport*[U: Unitized](p: U, plane: var Plane) {.noinline.} =
  ## Get plane through unitized point, normal to its direction from origin; 3 mul, 2 add.
  plane = Plane(x: -p.x, y: -p.y, z: -p.z, w: p.x * p.x + p.y * p.y + p.z * p.z)


func transform*(p: PointHomogeneous, q: Motor, moved: var PointHomogeneous) {.noinline.} =
  ## Move point by motor, i.e. 𝐐 ⟇ 𝐩 ⟇ 𝐐̰; 25 mul, 18 add.
  let
    ax = q.vy * p.z - q.vz * p.y + q.mx * p.w
    ay = q.vz * p.x - q.vx * p.z + q.my * p.w
    az = q.vx * p.y - q.vy * p.x + q.mz * p.w
    weighted = q.mw * p.w
    ux = q.vy * az - q.vz * ay + ax * q.vw - q.vx * weighted
    uy = q.vz * ax - q.vx * az + ay * q.vw - q.vy * weighted
    uz = q.vx * ay - q.vy * ax + az * q.vw - q.vz * weighted
  moved = PointHomogeneous(x: p.x + 2 * ux, y: p.y + 2 * uy, z: p.z + 2 * uz, w: p.w)


func transform*[U: Unitized](p: U, q: Motor, moved: var U) {.noinline.} =
  ## Move unitized point by motor, i.e. 𝐐 ⟇ 𝐩 ⟇ 𝐐̰ with w = 1; 21 mul, 18 add.
  let
    ax = q.vy * p.z - q.vz * p.y + q.mx
    ay = q.vz * p.x - q.vx * p.z + q.my
    az = q.vx * p.y - q.vy * p.x + q.mz
    ux = q.vy * az - q.vz * ay + ax * q.vw - q.vx * q.mw
    uy = q.vz * ax - q.vx * az + ay * q.vw - q.vy * q.mw
    uz = q.vx * ay - q.vy * ax + az * q.vw - q.vz * q.mw
  moved.x = p.x + 2 * ux
  moved.y = p.y + 2 * uy
  moved.z = p.z + 2 * uz


func unitizeBook*(p: PointHomogeneous, unit: var PointHomogeneous) {.noinline.} =
  ## Unitize point by size of weight, as book does, so sign of w stays; 1 abs, 1 div, 4 mul.
  let n = 1 / abs(p.w)
  unit = PointHomogeneous(x: p.x * n, y: p.y * n, z: p.z * n, w: p.w * n)


func unitizeCode*[U: Unitized](p: PointHomogeneous, unit: var U) {.noinline.} =
  ## Unitize point by signed weight, as Lengyel's code does, so w = 1 and drops; 1 div, 3 mul.
  let n = 1 / p.w
  unit.x = p.x * n
  unit.y = p.y * n
  unit.z = p.z * n



#[ Pools ]#

type  # Define pool of objects that starts on cache line.
  Pool[T] = object  ## Define objects of one type, first on cache line, so no layout starts split.
    storage: seq[byte]
    items: ptr UncheckedArray[T]


proc initPool[T](count: int): Pool[T] =
  ## Make pool of count objects on cache line; proc, since its address is allocator's choice.
  result.storage = newSeq[byte](count * sizeof(T) + ALIGNMENT)
  let address = cast[uint](result.storage[0].addr)
  result.items = cast[ptr UncheckedArray[T]](
    (address + uint(ALIGNMENT - 1)) and not uint(ALIGNMENT - 1)
  )


template `[]`[T](pool: Pool[T], index: int): var T =
  ## Get object at index of pool.
  pool.items[index]


type  # Define operands and results of timed calls, apart so Nim sees no alias.
  Operands = object  ## Define operands of every operation at one size, which timed calls read.
    homogeneous: Pool[PointHomogeneous]
    unitized: Pool[PointUnitized]
    padded: Pool[PointPadded]
    lines: Pool[Line]
    planes: Pool[Plane]
    motors: Pool[Motor]
  Results = object
    ## Define results of every operation at one size, which timed calls write.
    ##   Apart from operands, so Nim sees no alias and passes each operand in place. In one
    ##     object, it copied each operand to temporary. Vectorised form then read across two
    ##     stores of that copy, which no store forwards.
    homogeneous: Pool[PointHomogeneous]
    unitized: Pool[PointUnitized]
    padded: Pool[PointPadded]
    lines: Pool[Line]
    planes: Pool[Plane]
    distances: Pool[float]


proc initResults(count: int): Results =
  ## Make room for results of every operation.
  Results(
    homogeneous: initPool[PointHomogeneous](count),
    unitized: initPool[PointUnitized](count),
    padded: initPool[PointPadded](count),
    lines: initPool[Line](count),
    planes: initPool[Plane](count),
    distances: initPool[float](count),
  )


proc initOperands(count: int): Operands =
  ## Draw operands: weight near one, as bench draws it, and same points in every layout.
  result = Operands(
    homogeneous: initPool[PointHomogeneous](count),
    unitized: initPool[PointUnitized](count),
    padded: initPool[PointPadded](count),
    lines: initPool[Line](count),
    planes: initPool[Plane](count),
    motors: initPool[Motor](count),
  )
  for i in 0..<count:
    let
      weight = gauss(1.0, 0.25)
      (x, y, z) = (gauss(0.0, 1.0), gauss(0.0, 1.0), gauss(0.0, 1.0))
      angle = rand(PI)
    result.homogeneous[i] = PointHomogeneous(x: x, y: y, z: z, w: weight)
    result.unitized[i] = PointUnitized(x: x / weight, y: y / weight, z: z / weight)
    result.padded[i] = PointPadded(x: x / weight, y: y / weight, z: z / weight)
    result.lines[i] = Line(
      vx: gauss(0.0, 1.0), vy: gauss(0.0, 1.0), vz: gauss(0.0, 1.0),
      mx: gauss(0.0, 1.0), my: gauss(0.0, 1.0), mz: gauss(0.0, 1.0),
    )
    result.planes[i] = Plane(
      x: gauss(0.0, 1.0), y: gauss(0.0, 1.0), z: gauss(0.0, 1.0), w: gauss(0.0, 1.0)
    )
    result.motors[i] = Motor(vx: sin(angle), vw: cos(angle), mx: 0.1, my: 0.2, mz: 0.3)



#[ Timing ]#

type  # Define layouts each row times, and row of one operation.
  Layout {.pure.} = enum  ## Define what one figure of row times.
    Homogeneous, Null, Unitized, Padded
  Row = object  ## Define one operation: name, multiplies its unitized form saves, figures.
    name: string
    saved: int
    figures: array[Layout, seq[float]]


template timed(count, rounds: int, body: untyped): float =
  ## Measure time of body over every element of pool `rounds` times; median nanoseconds per object.
  ##   Operands pair element i with element j = (7i + 3) mod count, as bench pairs them.
  var spans = newSeq[int64](rounds)
  for round in 0..<rounds:
    let started = getMonoTime()
    for i {.inject.} in 0..<count:
      let j {.inject.} = (i * 7 + 3) mod count
      body
    spans[round] = (getMonoTime() - started).inNanoseconds
  spans.sort
  float(spans[rounds div 2]) / float(count)


proc pass(operands: Operands, results: var Results, count, rounds, order: int, rows: var seq[Row]) =
  ## Measure time of every operation once in each layout, layouts rotated by order.
  template each(index: int, name_row: string, saved_row: int, h, u, p: untyped) =
    ## Measure time of operation in each layout, rotated by order, and add figures to its row.
    if rows.len <= index: rows.add Row(name: name_row, saved: saved_row)
    for step in 0..3:
      case Layout((step + order) mod 4)
      of Layout.Homogeneous: rows[index].figures[Layout.Homogeneous].add timed(count, rounds, h)
      of Layout.Null: rows[index].figures[Layout.Null].add timed(count, rounds, h)
      of Layout.Unitized: rows[index].figures[Layout.Unitized].add timed(count, rounds, u)
      of Layout.Padded: rows[index].figures[Layout.Padded].add timed(count, rounds, p)
  each(0, "join two points", 6,
    join(operands.homogeneous[i], operands.homogeneous[j], results.lines[i]),
    join(operands.unitized[i], operands.unitized[j], results.lines[i]),
    join(operands.padded[i], operands.padded[j], results.lines[i]))
  each(1, "join line and point", 3,
    join(operands.lines[i], operands.homogeneous[j], results.planes[i]),
    join(operands.lines[i], operands.unitized[j], results.planes[i]),
    join(operands.lines[i], operands.padded[j], results.planes[i]))
  each(2, "meet point and plane", 1,
    (results.distances[i] = meet(operands.homogeneous[i], operands.planes[j])),
    (results.distances[i] = meet(operands.unitized[i], operands.planes[j])),
    (results.distances[i] = meet(operands.padded[i], operands.planes[j])))
  each(3, "antisupport", 3,
    antisupport(operands.homogeneous[i], results.planes[i]),
    antisupport(operands.unitized[i], results.planes[i]),
    antisupport(operands.padded[i], results.planes[i]))
  each(4, "transform by motor", 4,
    transform(operands.homogeneous[i], operands.motors[j], results.homogeneous[i]),
    transform(operands.unitized[i], operands.motors[j], results.unitized[i]),
    transform(operands.padded[i], operands.motors[j], results.padded[i]))
  each(5, "unitize, book against code", 1,
    unitizeBook(operands.homogeneous[i], results.homogeneous[i]),
    unitizeCode(operands.homogeneous[i], results.unitized[i]),
    unitizeCode(operands.homogeneous[i], results.padded[i]))


func median(figures: seq[float]): float =
  ## Get median of figures.
  var sorted = figures
  sorted.sort
  sorted[sorted.len div 2]



#[ Entry Point ]#

proc take*(count, rounds, passes: int, sink: var float): JsonNode =
  ## Measure time of every pair at one size, print medians and ratios, and get them as JSON.
  ##   Exported, so suites run one small take and read C of its timed loops.
  let operands = initOperands(count)
  var
    results = initResults(count)
    rows: seq[Row]
  for order in 0..<passes: pass(operands, results, count, rounds, order, rows)
  echo &"{count} objects, {rounds} rounds, {passes} passes; median ns per object"
  echo "operation                    saved  homog   null unitized padded  ×unit  ×pad ×null"
  var named = newJObject()
  for row in rows:
    let
      homogeneous = row.figures[Layout.Homogeneous].median
      null = row.figures[Layout.Null].median
      unitized = row.figures[Layout.Unitized].median
      padded = row.figures[Layout.Padded].median
    echo &"{row.name:<28} {row.saved:5} {homogeneous:6.2f} {null:6.2f} {unitized:8.2f} " &
      &"{padded:6.2f} {unitized / homogeneous:6.2f} {padded / homogeneous:5.2f} " &
      &"{null / homogeneous:5.2f}"
    named[row.name] = %*{
      "saved": row.saved, "homogeneous": homogeneous, "null": null, "unitized": unitized,
      "padded": padded,
    }
  for i in 0..<count:
    sink += results.lines[i].vx + results.planes[i].w + results.distances[i] +
      results.homogeneous[i].x + results.unitized[i].y + results.padded[i].z
  %*{"rounds": rounds, "rows": named}


proc main(): int =
  ## Measure time of every pair at every size, write takes as JSON, then print sink.
  randomize(SEED)
  var
    sink = 0.0
    sizes = newJObject()
  for count in SIZES:
    let rounds = max(ROUNDS_FEWEST, ROUNDS_FEWEST * SIZES[^1] div (count * SHARE_SMALL))
    sizes[$count] = take(count, rounds, PASSES, sink)
  echo &"sink {sink:.6f}"
  var taken = takenNow()
  taken.delete("pga")  # program imports no library code, so no library commit bears on it
  taken["passes"] = %PASSES
  if paramCount() >= 1:
    writeFile(paramStr(1), pretty(%*{
      "schema": SCHEMA, "kind": "unitized", "taken": taken, "sizes": sizes,
    }) & "\n")
  0


when isMainModule:
  quit main()
