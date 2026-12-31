# Trial on a page

One page moves and draws one scene, from five builds of the library. It answers what
[the trial page (#2171)](https://github.com/mraxilus/delegations/issues/2171) asks: whether a reader
sees the gain that `report.md` measured on single kernels. That issue links the page, which holds
its script and its styles. This file holds the figures, the builds and the scene.

**The port passes the bound of the trial, and builds without Nimony pass it too.** The bound was a
gain of 1.5 times on the whole frame, and a page that opens no later than today's. It was set before
the first figure.

## Figures

Each time is the median of 4 rounds of 240 frames, in ms. Each round starts a new browser, and the
builds take turns. A whole frame is the processor time of the main thread, so it holds the work of
the browser too. The library is the time of `moveScene`, which makes each call of `pga`.

| Build | Whole frame, 128 | 512 | 2 048 | Library, 512 | Whole frame at rest, 512 |
| --- | ---: | ---: | ---: | ---: | ---: |
| Nim 2, JavaScript | 3.32 | 7.20 | 25.01 | 5.13 | 2.84 |
| Nim 2, JavaScript, with P04 | 2.24 | 3.44 | 7.47 | 1.26 | 2.33 |
| Nimony, WebAssembly | 1.94 | 2.69 | 4.88 | 0.57 | 2.18 |
| Nim 2, WebAssembly | 2.11 | 2.30 | 3.91 | 0.26 | 2.24 |
| Nim 2, WebAssembly, with P04 | 1.94 | 2.22 | 3.06 | 0.10 | 2.11 |

The head of each column gives the count of satellites. At rest, the eye alone moves, and the page
reads the place of each satellite.

| Build | Slowest script of 100, 512 | Opens | Opens, 4 times slower | Bytes | By gzip |
| --- | ---: | ---: | ---: | ---: | ---: |
| Nim 2, JavaScript | 9.70 | 95 | 399 | 56 743 | 6 886 |
| Nim 2, JavaScript, with P04 | 3.05 | 66 | 246 | 72 386 | 10 775 |
| Nimony, WebAssembly | 1.60 | 55 | 227 | 57 545 | 17 764 |
| Nim 2, WebAssembly | 1.30 | 52 | 205 | 60 679 | 24 974 |
| Nim 2, WebAssembly, with P04 | 0.95 | 55 | 213 | 78 330 | 38 809 |

The first column is the slowest script of 100 frames, at 512 satellites. A page opens once its first
frame is drawn, and the next column slows the processor 4 times. Both are medians of 21 pages, in
ms. Each of those pages holds one build and no font faces. No file is minified.

The runs used Chromium 159.0.8154.112 on `linux amd64, 4 cores` on 2026-12-31, with graphics in
software. All five builds write the same vertices, bit for bit, at 16, 640 and 4 096 satellites. The
largest count ran 40 frames in Node, and the others 500.

## What the figures say

- **The port gains 2.7 times on the whole frame at 512 satellites,** and 5.1 times at 2 048. The
  slowest script of 100 frames falls from 9.70 to 1.60 ms. The page also opens sooner.
- **The same library gains more without the port.** `clang` compiles it to WebAssembly as it is, and
  its part of the frame takes 0.45 times that of the port.
- **JavaScript gains 2.1 times with P04 alone.** That needs no new tool on any page.
- **A page that calls the library little gains little.** At rest, the port gains 1.3 times, which is
  under the bound. In `pga_visualiser`, the library takes 22 to 31% of the script at the largest
  demo. So a faster library alone could make that script at most 1.28 to 1.45 times as fast.

## Why the JavaScript of today is slow

**An array of more than 64 bytes costs about 0.5 µs to allocate in Chromium.** One of 64 bytes costs
0.03 to 0.06 µs. The step falls between 8 and 9 doubles, and between 16 and 17 narrow floats. A
multivector at 4D takes 128 bytes, and each operator makes a new one.

- **P04** gives a point 4 numbers and a motor 8, so each value of the scene fits in 64 bytes.
- **32-bit floats** make the whole multivector fit. With `-d:pga.float_width=32`, a frame at 512
  satellites took 3.32 ms, in 2 rounds. But places then move by up to 0.2% after 500 frames. The
  page leaves that build out, since P04 gains as much and keeps each bit.
- **The other cost is a copy.** The JavaScript of Nim 2 copies most results, as `report.md` says.
  Nobody split the two costs here.

## What a page needs beside the port

- **Two functions of the page.** The module asks for `nim_write` and `nim_exit`, and calls neither
  in this scene.
- **Leave for its globals.** An exported routine cannot touch a global of its module, without
  `{.feature: "assumeSync".}`. A page has one thread, so the scene takes that feature.
- **Storage with no default.** A large global with a default breaks memory in silence (Y55 of
  `upstream.md`). So each array of the scene takes `{.noinit.}`.
- **A faster module.** `wasm-opt -O3` of Binaryen 123 took the library from 0.49 to 0.42 ms in Node,
  and the rest of the frame from 0.10 to 0.24 ms. So the page takes the module as Nimony writes it.
- **No C compiler.** That is what the port gives here, and the route through C lacks. That route
  needs `clang`, `wasm-ld` and a C library for WebAssembly.

## Builds

Each build compiles `scene.nim` below. `<pin>` is the library at pin, `<typed>` is a copy of it with
P14 and P04 applied, and `<port>` holds the files of `change.md`. The tools are Nim 2.4.4, Nimony
6.0.0, `clang` 18.1.3, and `wasi-libc` of Ubuntu 24.04.

```sh
nim js -d:danger --path:<pin> -o:nim2.js scene.nim
nim js -d:danger -d:typed --path:<typed> -o:typed_nim2.js scene.nim
nimony -d:danger --path:<port> w scene.nim
nim c -d:danger --mm:arc -d:useMalloc --threads:off --panics:on --noMain:on --cpu:wasm32 \
  --os:linux --cc:clang --clang.linkerexe:clang --passC:"--target=wasm32-wasi -O3 \
  -D_WASI_EMULATED_SIGNAL -D_WASI_EMULATED_MMAN" --passL:"--target=wasm32-wasi -O3 \
  -mexec-model=reactor -lwasi-emulated-signal -lwasi-emulated-mman -Wl,--strip-all \
  -Wl,--export=NimMain,--export=startScene,--export=moveScene,--export=drawScene \
  -Wl,--export=vertices,--export=view" --path:<pin> -o:nim2.wasm scene.nim
```

The fifth build is the last command with `-d:typed` and `<typed>`. The page calls `_initialize`,
`NimMain` and `_start` of a module, where it exports them, and then `startScene`.

**How the frame was timed.** Each page holds one build. A loop of `requestAnimationFrame` runs 180
frames first, and then the 240 that count. `Performance.getMetrics` of the DevTools protocol gives
`TaskDuration` before and after them, with `timeDomain` set to `threadTicks`. Its wall time read
about 14 ms for each build, since the main thread waits there for graphics in software.

**What no figure here shows.** This delegate wrote the scene, so the share of the library in it is a
choice. No run used a graphics card, a phone or another browser.

## Scene

```nim
## Move one scene of points, lines and planes with `pga`, and write vertices that page draws.
##   One source for each build: Nim 2 to JavaScript, Nim 2 through C to WebAssembly, and Nimony
##     to WebAssembly. So builds differ in their compiler and in library alone.
##   Rings of satellites turn about axes of their own, and each satellite has its own motor.
##     Each one joins next one of its ring, and that line meets ground.
##     Its foot is its orthogonal projection onto ground.
##   `moveScene` holds each call of library, and `drawScene` holds none, so page times each alone.
##   Cost: places pass between two through plain arrays, one write and one read for each.

when defined(nimony):
  {.feature: "assumeSync".}  # Scene runs on one thread of page, so nothing shares its globals.
else:
  {.experimental: "strictFuncs".}

import std/math

import pga


type  # Name each object of scene: by its own bases where build is typed, and else as whole.
  Point = (when defined(typed): Multivector1 else: Multivector)
  Plane = (when defined(typed): Multivector3 else: Multivector)
  Motor = (when defined(typed): MultivectorEven else: Multivector)

type
  Place = array[3, float64]  ## Define place in space as page draws it.
  Vertex = enum  ## Define what each vertex holds: its place, its normal and colour of its ring.
    PlaceX, PlaceY, PlaceZ, NormalX, NormalY, NormalZ, Tint

const  # Bound scene, and shape it.
  COUNT_MAX = 4096  ## Bound satellites, as many as 256 rings hold.
  COUNT_RING = 16  ## Count satellites of one ring.
  FACES = 8  ## Count faces of one satellite, which is octahedron.
  VERTICES_SATELLITE = 3 * FACES + 12
    ## Count corners of satellite, of its shadow, and of mark where its line meets ground.
  VERTICES_THREAD = 4  ## Count ends of two threads: to foot, and to next one of ring.
  FLOATS = COUNT_MAX * (VERTICES_SATELLITE + VERTICES_THREAD) * (Vertex.high.ord + 1)
    ## Bound numbers that page draws.
  HEIGHT_GROUND = -1.6  ## Place ground below each ring of small scene.
  SIZE = 0.045  ## Set reach of one satellite from its middle.
  REACH_MARK = 2.4  ## Keep each mark near scene; one farther out is drawn with no size.
  GOLDEN = 2.399963229728653  ## Turn each ring from last one by golden angle, so none align.

var  # Hold scene between frames, in fixed storage that `startScene` fills.
  COUNT = 0  ## Count satellites that move.
  GROUND = default(Plane)  ## Hold plane that takes each shadow.
  STANCE = default(Motor)  ## Hold motor that carries eye.
  STEP_STANCE = default(Motor)  ## Hold turn of eye in one frame.
  STEPS {.noinit.}: array[COUNT_MAX div COUNT_RING, Motor]  ## Hold turn of each ring.
  RESTS {.noinit.}: array[COUNT_MAX, Point]  ## Hold each satellite as scene starts.
  TURNS {.noinit.}: array[COUNT_MAX, Motor]  ## Hold motor of each satellite.
  POINTS {.noinit.}: array[COUNT_MAX, Point]  ## Hold each satellite as it stands.
  PLACES {.noinit.}: array[COUNT_MAX, Place]  ## Hold place of each satellite.
  FEET {.noinit.}: array[COUNT_MAX, Place]  ## Hold foot of each satellite.
  MEETS {.noinit.}: array[COUNT_MAX, Place]  ## Hold where line to next satellite meets ground.
  VIEW = default(array[16, float32])  ## Hold matrix that takes world to eye, by columns.
  VERTICES {.noinit.}: array[FLOATS, float32]  ## Hold what page draws, faces before threads.



#[ Construction ]#

func initPoint(x, y, z, w: float64): Point =
  ## Build point at `x`, `y`, `z`, or direction where `w` is zero.
  result = default(Point)
  result[Basis.E1] = x
  result[Basis.E2] = y
  result[Basis.E3] = z
  result[Basis.E4] = w


func initTurn(origin, toward: Point, radians: float64): Motor =
  ## Build motor that turns `radians` about line from `origin` along `toward`.
  ##   I.e. 𝐋̂ sin(θ/2) + 𝟙 cos(θ/2).
  let axis = ^(origin ∧ toward)
  result = default(Motor)
  for b in [Basis.E41, Basis.E42, Basis.E43, Basis.E23, Basis.E31, Basis.E12]:
    result[b] = sin(0.5 * radians) * axis[b]
  result[Basis.E1234] = cos(0.5 * radians)


template carried(m: Point, motor: Motor): Point =
  ## Carry point `m` through `motor`, i.e. 𝐐 ⟇ 𝐦 ⟇ ~∘𝐐, which leaves it point.
  when defined(typed): toMultivectorOf[MultivectorOdd.B, Point.B]((motor ⟇ m) ⟇ ~∘motor)
  else: (motor ⟇ m) ⟇ ~∘motor


proc startScene(count: int32) {.exportc.} =
  ## Place `count` satellites at rest, each with its motor, and set eye.
  COUNT = min(int(count), COUNT_MAX)
  let origin = initPoint(0.0, 0.0, 0.0, 1.0)

  # Lay ground, and turn eye about line upwards through origin.
  GROUND = initPoint(0.0, 0.0, HEIGHT_GROUND, 1.0) ∧ initPoint(1.0, 0.0, 0.0, 0.0) ∧
    initPoint(0.0, 1.0, 0.0, 0.0)
  STEP_STANCE = initTurn(origin, initPoint(0.0, 0.0, 1.0, 0.0), 0.002)
  STANCE = default(Motor)
  STANCE[Basis.E1234] = 1.0

  # Tilt each ring by golden angle, and spread its satellites over full turn.
  for i in 0..<COUNT:
    let
      ring = i div COUNT_RING
      rings = max(1, COUNT div COUNT_RING)
      height = 1.0 - (2.0 * float64(ring) + 1.0) / float64(rings)
      reach = sqrt(max(0.0, 1.0 - height * height))
      swing = GOLDEN * float64(ring)
      toward = initPoint(reach * cos(swing), reach * sin(swing), height, 0.0)
      radius = 0.7 + 0.75 * float64((ring * 7) mod rings) / float64(rings)
      along = initPoint(-sin(swing), cos(swing), 0.0, 0.0)
      spread = initTurn(origin, toward, 2.0 * PI * float64(i mod COUNT_RING) / float64(COUNT_RING))
    if i mod COUNT_RING == 0:
      STEPS[ring] = initTurn(origin, toward, 0.004 + 0.006 / radius)
    RESTS[i] = carried(origin + radius ∧ along, spread)
    TURNS[i] = STANCE
    POINTS[i] = RESTS[i]



#[ Motion ]#

func readPlace(m: Point, place: var Place) =
  ## Read place of point `m`, or leave `place` where `m` has no weight and so no place.
  if abs(m[Basis.E4]) < 1.0e-9: return
  let point = ^m
  place[0] = point[Basis.E1]
  place[1] = point[Basis.E2]
  place[2] = point[Basis.E3]


proc turnEye() =
  ## Carry eye one step, and write matrix that takes world to it.
  STANCE = ^(STEP_STANCE ⟇ STANCE)
  var place = default(Place)
  readPlace(carried(initPoint(0.0, -5.4, 1.35, 1.0), STANCE), place)

  # Write each axis of eye as row, and its distance from origin along that axis as last column.
  for row in 0..2:
    let
      rest = case row
        of 0: initPoint(1.0, 0.0, 0.0, 0.0)
        of 1: initPoint(0.0, 0.31, 0.95, 0.0)
        else: initPoint(0.0, -0.95, 0.31, 0.0)
      axis = carried(rest, STANCE)
      (x, y, z) = (axis[Basis.E1], axis[Basis.E2], axis[Basis.E3])
    VIEW[row] = float32(x)
    VIEW[4 + row] = float32(y)
    VIEW[8 + row] = float32(z)
    VIEW[12 + row] = float32(-(x * place[0] + y * place[1] + z * place[2]))
  VIEW[15] = 1.0'f32


proc moveScene(is_moving: int32) {.exportc.} =
  ## Take scene one frame on: eye always, and satellites where `is_moving` is one.
  ##   Still scene reads place of each satellite alone, as viewer of still objects does.
  turnEye()
  if is_moving == 0:
    for i in 0..<COUNT: readPlace(POINTS[i], PLACES[i])
    return

  # Turn each motor by step of its ring, then carry satellite with it from where it rests.
  for i in 0..<COUNT:
    TURNS[i] = ^(STEPS[i div COUNT_RING] ⟇ TURNS[i])
    POINTS[i] = carried(RESTS[i], TURNS[i])
    readPlace(POINTS[i], PLACES[i])

  # Join each satellite to next of its ring, meet that line with ground, and drop its foot.
  for i in 0..<COUNT:
    let
      next = if i mod COUNT_RING == COUNT_RING - 1: i + 1 - COUNT_RING else: i + 1
      line = POINTS[i] ∧ POINTS[next]
    readPlace(line ∨ GROUND, MEETS[i])
    readPlace(projectOrthogonal(POINTS[i], GROUND), FEET[i])



#[ Drawing ]#

proc writeVertex(at: var int; x, y, z, normal_x, normal_y, normal_z, tint: float64) {.inline.} =
  ## Write one vertex behind last one.
  VERTICES[at] = float32(x)
  VERTICES[at + 1] = float32(y)
  VERTICES[at + 2] = float32(z)
  VERTICES[at + 3] = float32(normal_x)
  VERTICES[at + 4] = float32(normal_y)
  VERTICES[at + 5] = float32(normal_z)
  VERTICES[at + 6] = float32(tint)
  at += 7


proc writeSquare(at: var int, middle: Place, reach, tint: float64) =
  ## Write square on ground as two faces around `middle`.
  let (x, y, z) = (middle[0], middle[1], middle[2])
  writeVertex(at, x - reach, y - reach, z, 0.0, 0.0, 1.0, tint)
  writeVertex(at, x + reach, y - reach, z, 0.0, 0.0, 1.0, tint)
  writeVertex(at, x + reach, y + reach, z, 0.0, 0.0, 1.0, tint)
  writeVertex(at, x - reach, y - reach, z, 0.0, 0.0, 1.0, tint)
  writeVertex(at, x + reach, y + reach, z, 0.0, 0.0, 1.0, tint)
  writeVertex(at, x - reach, y + reach, z, 0.0, 0.0, 1.0, tint)


proc drawScene(): int32 {.exportc.} =
  ## Write faces of each satellite, its shadow and its mark, then its threads; count vertices.
  var at = 0
  for i in 0..<COUNT:
    let
      (x, y, z) = (PLACES[i][0], PLACES[i][1], PLACES[i][2])
      tint = float64((i div COUNT_RING) mod 6)

    # Lay face across each octant, whose signs give its three corners and its normal.
    for face in 0..<FACES:
      let
        side_x = if (face and 1) == 0: 1.0 else: -1.0
        side_y = if (face and 2) == 0: 1.0 else: -1.0
        side_z = if (face and 4) == 0: 1.0 else: -1.0
        (normal_x, normal_y, normal_z) = (0.577 * side_x, 0.577 * side_y, 0.577 * side_z)
      writeVertex(at, x + SIZE * side_x, y, z, normal_x, normal_y, normal_z, tint)
      writeVertex(at, x, y + SIZE * side_y, z, normal_x, normal_y, normal_z, tint)
      writeVertex(at, x, y, z + SIZE * side_z, normal_x, normal_y, normal_z, tint)

    # Lay shadow as square on ground, and mark as smaller one where line lands.
    writeSquare(at, FEET[i], SIZE, 6.0)
    let is_near = MEETS[i][0] * MEETS[i][0] + MEETS[i][1] * MEETS[i][1] < REACH_MARK * REACH_MARK
    writeSquare(at, MEETS[i], (if is_near: 0.4 * SIZE else: 0.0), tint)

  # Draw thread from each satellite to next one of its ring, and one to its foot.
  for i in 0..<COUNT:
    let
      next = if i mod COUNT_RING == COUNT_RING - 1: i + 1 - COUNT_RING else: i + 1
      tint = float64((i div COUNT_RING) mod 6)
    writeVertex(at, PLACES[i][0], PLACES[i][1], PLACES[i][2], 0.0, 0.0, 1.0, tint)
    writeVertex(at, PLACES[next][0], PLACES[next][1], PLACES[next][2], 0.0, 0.0, 1.0, tint)
    writeVertex(at, PLACES[i][0], PLACES[i][1], PLACES[i][2], 0.0, 0.0, 1.0, 7.0)
    writeVertex(at, FEET[i][0], FEET[i][1], FEET[i][2], 0.0, 0.0, 1.0, 7.0)
  int32(at div 7)


when defined(js):
  proc vertices(): array[FLOATS, float32] {.exportc.} = {.emit: [result, " = ", VERTICES, ";"].}
    ## Hand page array that `drawScene` fills, and no copy of it.
  proc view(): array[16, float32] {.exportc.} = {.emit: [result, " = ", VIEW, ";"].}
    ## Hand page matrix that `moveScene` fills, and no copy of it.
else:
  proc vertices(): int32 {.exportc.} = cast[int32](addr VERTICES[0])
    ## Hand page place in memory of numbers that `drawScene` fills.
  proc view(): int32 {.exportc.} = cast[int32](addr VIEW[0])
    ## Hand page place in memory of matrix that `moveScene` fills.
```
